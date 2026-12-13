// Records the camera bubble's window, transparent around the bubble, as a PNG sequence at 30 fps,
// and logs where the window and the pointer were for every frame, so comp.swift can set the
// bubble on a backdrop under a menu bar with a cursor. See docs/marketing-assets.md.
//
//   swiftc -O rec.swift -o /tmp/rec
//   /tmp/rec <pid> <out dir> <seconds>
//
// <out dir>/f00000.png … with log.csv (frame, seconds), and track.csv, sampled 60 times a second
// whether or not the window changed: seconds, whether the window is on screen, its x, y, width,
// height (points, top-left origin), and the pointer's x, y. Seconds count from the same moment.
import AVFoundation
import CoreImage
import Foundation
import ScreenCaptureKit
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count == 4, let pid = pid_t(args[1]), let seconds = Double(args[3]) else {
    FileHandle.standardError.write("usage: rec <pid> <out dir> <seconds>\n".data(using: .utf8)!)
    exit(2)
}
let dir = URL(fileURLWithPath: args[2], isDirectory: true)
try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

func bounds(of id: CGWindowID) -> CGRect? {
    guard let info = (CGWindowListCopyWindowInfo([.optionIncludingWindow], id) as? [[String: Any]])?.first,
          let b = info[kCGWindowBounds as String] as? [String: Any],
          (info[kCGWindowIsOnscreen as String] as? Bool) == true
    else { return nil }
    return CGRect(x: b["X"] as! Double, y: b["Y"] as! Double, width: b["Width"] as! Double, height: b["Height"] as! Double)
}

final class Frames: NSObject, SCStreamOutput {
    let windowID: CGWindowID
    let context = CIContext()
    let io = DispatchQueue(label: "png", attributes: .concurrent)
    let group = DispatchGroup()
    var log = "frame,t\n"
    var track = "t,shown,x,y,w,h,mx,my\n"
    var count = 0
    let start = CMClockGetTime(CMClockGetHostTimeClock())
    var timer: DispatchSourceTimer?

    func sample() {
        let t = CMTimeGetSeconds(CMTimeSubtract(CMClockGetTime(CMClockGetHostTimeClock()), start))
        let b = bounds(of: windowID)
        let r = b ?? .zero
        let m = CGEvent(source: nil)!.location
        track += "\(t),\(b == nil ? 0 : 1),\(r.minX),\(r.minY),\(r.width),\(r.height),\(m.x),\(m.y)\n"
    }

    init(windowID: CGWindowID) { self.windowID = windowID }

    func stream(_ stream: SCStream, didOutputSampleBuffer buffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, buffer.isValid, let pixels = buffer.imageBuffer,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(buffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete
        else { return }
        let t = CMTimeGetSeconds(CMTimeSubtract(buffer.presentationTimeStamp, start))
        let n = count
        count += 1
        log += "\(n),\(t)\n"
        guard let image = context.createCGImage(CIImage(cvPixelBuffer: pixels), from: CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(pixels), height: CVPixelBufferGetHeight(pixels))) else { return }
        let url = dir.appendingPathComponent(String(format: "f%05d.png", n))
        group.enter()
        io.async {
            let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
            CGImageDestinationAddImage(dest, image, nil)
            CGImageDestinationFinalize(dest)
            self.group.leave()
        }
    }
}

Task {
    do {
        let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: true)
        guard let window = content.windows.filter({ $0.owningApplication?.processID == pid })
            .max(by: { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height })
        else { throw NSError(domain: "rec", code: 1, userInfo: [NSLocalizedDescriptionKey: "no window for pid \(pid)"]) }
        let c = SCStreamConfiguration()
        c.width = Int(window.frame.width * 2)
        c.height = Int(window.frame.height * 2)
        c.pixelFormat = kCVPixelFormatType_32BGRA
        c.showsCursor = false
        c.shouldBeOpaque = false
        c.ignoreShadowsSingleWindow = false
        c.captureResolution = .best
        c.minimumFrameInterval = CMTime(value: 1, timescale: 30)
        c.queueDepth = 8
        let frames = Frames(windowID: window.windowID)
        let stream = SCStream(filter: SCContentFilter(desktopIndependentWindow: window), configuration: c, delegate: nil)
        let queue = DispatchQueue(label: "rec")
        try stream.addStreamOutput(frames, type: .screen, sampleHandlerQueue: queue)
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: 1.0 / 60)
        timer.setEventHandler { frames.sample() }
        frames.timer = timer
        timer.resume()
        try await stream.startCapture()
        print("recording window \(window.windowID) \(c.width)x\(c.height)")
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
        try await stream.stopCapture()
        timer.cancel()
        await withCheckedContinuation { done in frames.group.notify(queue: .main) { done.resume() } }
        try frames.log.write(to: dir.appendingPathComponent("log.csv"), atomically: true, encoding: .utf8)
        try frames.track.write(to: dir.appendingPathComponent("track.csv"), atomically: true, encoding: .utf8)
        print("\(frames.count) frames in \(dir.path)")
        exit(0)
    } catch {
        FileHandle.standardError.write("\(error.localizedDescription)\n".data(using: .utf8)!)
        exit(1)
    }
}
RunLoop.main.run()
