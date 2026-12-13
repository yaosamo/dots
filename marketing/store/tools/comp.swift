// Sets the camera bubble on a desktop for the store: a backdrop, a macOS-style menu bar with Blob
// Camera's own icon, the bubble where its window was, and the system's arrow pointer where the
// pointer was. Writes a still PNG, or raw BGRA frames to stdout for ffmpeg. See
// docs/marketing-assets.md.
//
//   swiftc -O comp.swift -o /tmp/comp
//   /tmp/comp still <backdrop> <window.png> <wx,wy> <pointer x,y|none> <region x,y,w,h> <width> <out.png>
//   /tmp/comp video <backdrop> <rec dir> <from,to seconds> <region x,y,w,h> <width>  | ffmpeg -f rawvideo …
//
// Points are the screen's (2560×1440, top-left origin). The region is the part of the screen shown,
// scaled to <width> pixels wide. The menu bar's Blob Camera icon sits at x = Layout.trayX.
import AppKit
import Foundation

enum Layout {
    static let screen = CGSize(width: 2560, height: 1440)
    static let menuBarHeight: CGFloat = 30
    /// The Blob Camera icon's center in the menu bar, left of Wi-Fi; the pointer goes here to
    /// "click" it (`comp tray` prints it).
    static let trayX: CGFloat = 2560 - 318
}

let args = CommandLine.arguments
func rect(_ s: String) -> CGRect { let v = s.split(separator: ",").map { CGFloat(Double($0)!) }; return CGRect(x: v[0], y: v[1], width: v[2], height: v[3]) }
func point(_ s: String) -> CGPoint? { s == "none" ? nil : { let v = s.split(separator: ",").map { CGFloat(Double($0)!) }; return CGPoint(x: v[0], y: v[1]) }() }
func image(_ path: String) -> CGImage { NSImage(contentsOfFile: path)!.cgImage(forProposedRect: nil, context: nil, hints: nil)! }

/// Draws in screen points with a top-left origin.
final class Canvas {
    let ctx: CGContext
    let width: Int, height: Int
    let region: CGRect
    let scale: CGFloat

    init(region: CGRect, width: Int) {
        self.region = region
        self.width = width
        scale = CGFloat(width) / region.width
        height = Int((region.height * scale).rounded())
        ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!,
                        bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
        ctx.interpolationQuality = .high
        // Screen points, top-left origin.
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: scale, y: -scale)
        ctx.translateBy(x: -region.minX, y: -region.minY)
    }

    /// Draws an image into a top-left-origin rect (images draw upright).
    func draw(_ image: CGImage, in r: CGRect) {
        ctx.saveGState()
        ctx.translateBy(x: r.minX, y: r.maxY)
        ctx.scaleBy(x: 1, y: -1)
        ctx.draw(image, in: CGRect(origin: .zero, size: r.size))
        ctx.restoreGState()
    }

    func cover(_ image: CGImage) {
        let s = max(Layout.screen.width / CGFloat(image.width), Layout.screen.height / CGFloat(image.height))
        let size = CGSize(width: CGFloat(image.width) * s, height: CGFloat(image.height) * s)
        draw(image, in: CGRect(x: (Layout.screen.width - size.width) / 2, y: (Layout.screen.height - size.height) / 2,
                               width: size.width, height: size.height))
    }

    func withAppKit(_ body: () -> Void) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        body()
        NSGraphicsContext.restoreGraphicsState()
    }

    func pngData() -> Data {
        NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
    }

    var bytes: UnsafeRawBufferPointer { UnsafeRawBufferPointer(start: ctx.data, count: width * height * 4) }
}

/// macOS 26's menu bar: no bar, white items over the wallpaper with a soft shadow.
enum MenuBar {
    static let font = NSFont.systemFont(ofSize: 15, weight: .regular)
    static let bold = NSFont.systemFont(ofSize: 15, weight: .bold)

    static func symbol(_ name: String, _ size: CGFloat, weight: NSFont.Weight = .regular) -> NSImage {
        let config = NSImage.SymbolConfiguration(pointSize: size, weight: weight).applying(.init(paletteColors: [.white]))
        return NSImage(systemSymbolName: name, accessibilityDescription: nil)!.withSymbolConfiguration(config)!
    }

    static let trayIcon: NSImage = {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../../BlobCamera/Assets.xcassets/MenuBarIcon.imageset/blob-lens.svg").standardized
        let svg = NSImage(contentsOf: url)!
        let size = NSSize(width: 21, height: 21)
        // A template image, as macOS shows it on a dark menu bar: white.
        return NSImage(size: size, flipped: false) { r in
            svg.draw(in: r)
            NSColor.white.set()
            r.fill(using: .sourceAtop)
            return true
        }
    }()

    static func draw(on canvas: Canvas, trayPressed: Bool = false) {
        let h = Layout.menuBarHeight
        canvas.withAppKit {
            let shadow = NSShadow()
            shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
            shadow.shadowBlurRadius = 3
            shadow.shadowOffset = NSSize(width: 0, height: -0.5)
            shadow.set()
            let text: (String, NSFont) -> NSAttributedString = { NSAttributedString(string: $0, attributes: [.font: $1, .foregroundColor: NSColor.white]) }
            // Left: the Apple menu and Finder's menus.
            var x: CGFloat = 22
            let apple = symbol("apple.logo", 16, weight: .medium)
            apple.put(in: NSRect(x: x, y: (h - apple.size.height) / 2, width: apple.size.width, height: apple.size.height))
            x += apple.size.width + 22
            for (i, item) in ["Finder", "File", "Edit", "View", "Go", "Window", "Help"].enumerated() {
                let s = text(item, i == 0 ? bold : font)
                s.draw(at: NSPoint(x: x, y: (h - s.size().height) / 2))
                x += s.size().width + 22
            }
            // Right, from the right edge: the clock, Control Center, Wi-Fi, then Blob Camera.
            var r: CGFloat = Layout.screen.width - 20
            let clock = text("Fri Dec 12  9:41 AM", font)
            r -= clock.size().width
            clock.draw(at: NSPoint(x: r, y: (h - clock.size().height) / 2))
            for name in ["switch.2", "magnifyingglass", "wifi"] {
                let s = symbol(name, 15)
                r -= 26 + s.size.width / 2
                s.put(in: NSRect(x: r - s.size.width / 2, y: (h - s.size.height) / 2, width: s.size.width, height: s.size.height))
                r -= s.size.width / 2
            }
            let icon = trayIcon
            let cx = Layout.trayX
            if trayPressed {
                NSShadow().set()
                NSColor.white.withAlphaComponent(0.25).setFill()
                NSBezierPath(roundedRect: NSRect(x: cx - 17, y: 3, width: 34, height: h - 6), xRadius: 7, yRadius: 7).fill()
                shadow.set()
            }
            icon.put(in: NSRect(x: cx - icon.size.width / 2, y: (h - icon.size.height) / 2, width: icon.size.width, height: icon.size.height))
        }
    }
}

extension NSImage {
    /// Draws upright in the flipped (top-left origin) context.
    func put(in r: NSRect) { draw(in: r, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil) }
}

/// The system's arrow pointer, drawn at its hot spot.
enum Pointer {
    static func draw(on canvas: Canvas, at p: CGPoint) {
        let cursor = NSCursor.arrow
        let image = cursor.image
        let hot = cursor.hotSpot
        canvas.withAppKit {
            image.put(in: NSRect(x: p.x - hot.x, y: p.y - hot.y, width: image.size.width, height: image.size.height))
        }
    }
}

_ = NSApplication.shared
let mode = args[1]
if mode == "tray" { print(Layout.trayX, Layout.menuBarHeight / 2); exit(0) }
let backdrop = image(args[2])
if mode == "still" {
    let window = image(args[3])
    let origin = point(args[4])!
    let canvas = Canvas(region: rect(args[6]), width: Int(args[7])!)
    canvas.cover(backdrop)
    MenuBar.draw(on: canvas)
    canvas.draw(window, in: CGRect(x: origin.x, y: origin.y, width: CGFloat(window.width) / 2, height: CGFloat(window.height) / 2))
    if let p = point(args[5]) { Pointer.draw(on: canvas, at: p) }
    try! canvas.pngData().write(to: URL(fileURLWithPath: args[8]))
} else {
    let dir = URL(fileURLWithPath: args[3])
    let span = args[4].split(separator: ",").map { Double($0)! }
    let canvas = Canvas(region: rect(args[5]), width: Int(args[6])!)
    let rows = { (name: String) in try! String(contentsOf: dir.appendingPathComponent(name), encoding: .utf8)
        .split(separator: "\n").dropFirst().map { $0.split(separator: ",").map { Double($0)! } } }
    let frames = rows("log.csv")            // frame, t
    let track = rows("track.csv")           // t, shown, x, y, w, h, mx, my
    let presses = (args.count > 7 ? args[7] : "").split(separator: ",").compactMap { Double($0) }
    var cache: (Int, CGImage)?
    let out = FileHandle.standardOutput
    var t = span[0]
    while t < span[1] {
        canvas.ctx.clear(CGRect(x: -1e5, y: -1e5, width: 2e5, height: 2e5))
        canvas.cover(backdrop)
        MenuBar.draw(on: canvas, trayPressed: presses.contains { t >= $0 && t < $0 + 0.18 })
        let s = track.last(where: { $0[0] <= t }) ?? track[0]
        if s[1] == 1, let f = frames.last(where: { $0[1] <= t }) {
            let n = Int(f[0])
            if cache?.0 != n { cache = (n, image(dir.appendingPathComponent(String(format: "f%05d.png", n)).path)) }
            let img = cache!.1
            canvas.draw(img, in: CGRect(x: s[2], y: s[3], width: CGFloat(img.width) / 2, height: CGFloat(img.height) / 2))
        }
        Pointer.draw(on: canvas, at: CGPoint(x: s[6], y: s[7]))
        out.write(Data(canvas.bytes))
        t += 1.0 / 30
    }
}
