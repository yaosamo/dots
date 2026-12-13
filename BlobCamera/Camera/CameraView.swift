import AVFoundation
import SwiftUI

/// SwiftUI only draws the hover controls; the bubble itself is a Core Animation layer tree.
struct CameraView: View {
    @ObservedObject var model: CameraModel
    let bubble: CameraBubbleView

    @State private var isHovering = false

    var body: some View {
        let size = model.contentSize

        ZStack {
            BubbleHost(view: bubble)
            if model.isShown, effect == .cloud {
                CloudRim(size: size)
                    .transition(.opacity)
            }
            if model.isShown, let brush = effect.brush {
                EffectRim(brush: brush, size: size, cornerRadius: model.cornerRadius,
                          blob: model.shape == .blob ? 1 : 0)
                    .transition(.opacity)
            }

            if model.isIntroducing {
                // Centered above the bubble, which opens in the middle of the screen.
                Color.clear
                    .frame(width: size.width, height: size.height)
                    .overlay(alignment: .top) {
                        IntroHint()
                            .fixedSize()
                            .alignmentGuide(.top) { $0[.bottom] + 12 }
                    }
                    .allowsHitTesting(false)
                    .transition(.opacity)
            }

            // Sized like the bubble; Spacer and the message don't take clicks, so drags reach the bubble.
            VStack {
                if model.isDenied {
                    Spacer()
                    deniedMessage.allowsHitTesting(false)
                }
                Spacer()
                if isHovering || model.isIntroducing {
                    controls
                        .padding(.bottom, model.shape == .portrait ? 12 : size.height * 0.12)
                        .transition(.opacity)
                }
            }
            .frame(width: size.width, height: size.height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // Hover counts only over the bubble, not the window's transparent margin.
        .onContinuousHover { phase in
            let isInside: Bool
            switch phase {
            case .active(let location): isInside = bubbleRect.contains(location)
            case .ended: isInside = false
            }
            guard isInside != isHovering else { return }
            // The first launch's hint has done its job once the pointer has been over the bubble.
            if !isInside, model.isIntroducing { model.onIntroSeen?() }
            withAnimation(.easeOut(duration: 0.15)) { isHovering = isInside }
        }
        .environment(\.colorScheme, .dark)
    }

    private var effect: CameraModel.Effect { model.effect }

    private var bubbleRect: CGRect {
        let window = CameraModel.windowSize
        let size = model.contentSize
        return CGRect(x: (window.width - size.width) / 2, y: (window.height - size.height) / 2,
                      width: size.width, height: size.height)
    }

    private var controls: some View {
        HStack(spacing: 2) {
            ControlButton(
                symbol: model.size == .large ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                help: model.size == .large ? String(localized: "Make small") : String(localized: "Make bigger"),
                action: model.stepSize
            )
            ControlButton(
                symbol: model.shape.next.symbol,
                help: model.shape.next.title,
                action: model.toggleShape
            )
            ControlButton(symbol: model.effect.symbol, help: model.effect.help) {
                withAnimation(.easeOut(duration: 0.2)) { model.stepEffect() }
            }
            ControlButton(symbol: "web.camera", help: String(localized: "Camera and microphone")) {
                // After the click finishes, so the menu doesn't open inside the button's action.
                DispatchQueue.main.async { model.showDeviceMenu() }
            }
            ControlButton(symbol: "xmark", help: String(localized: "Close")) { model.onClose?() }
        }
        .padding(3)
        .background(.ultraThinMaterial, in: Capsule())
    }

    private var deniedMessage: some View {
        VStack(spacing: 6) {
            Image(systemName: "video.slash.fill").font(.title2)
            Text("Allow camera in\nSystem Settings › Privacy")
                .font(.caption)
                .multilineTextAlignment(.center)
        }
        .foregroundStyle(.white.opacity(0.8))
        .padding()
    }
}

/// The first launch's two lines over the bubble.
private struct IntroHint: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Drag me anywhere. Hover for controls.")
                .font(.system(size: 12, weight: .semibold))
            Text("\(AppCoordinator.shortcutLabel) hides me. More in the menu bar.")
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.75))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct ControlButton: View {
    let symbol: String
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                // The symbol flips inside the morph's animation; swap it instantly so the old glyph
                // doesn't linger at the old spot while the panel moves.
                .contentTransition(.identity)
                .frame(width: 24, height: 24)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .help(help)
        .accessibilityLabel(Text(help))
    }
}

/// The rim effect (RimEffect.swift) drawn as a ring on the bubble's edge: a white stroke the shader
/// turns into light, with room around it for the glow and flames. Its size and radius come from the
/// model, so it morphs with the bubble on the same curve.
private struct EffectRim: View {
    let brush: RimBrush
    let size: CGSize
    let cornerRadius: CGFloat
    /// 0…1 into the blob; animates with the morph.
    let blob: CGFloat

    private let tuning = ShaderTuning.values
    @State private var start = Date()

    var body: some View {
        var values = tuning
        // Tighter than the pen's screen-wide rainbow it came from, so every hue shows around a bubble.
        values.rainbowScale *= 3
        // The fire rages: taller, faster and wilder than the pen's it came from.
        values.fireHeight *= 1.8
        values.fireSpeed *= 1.6
        values.fireWobble *= 1.4
        let margin = brush.layerMargin(values)
        // 30 fps: the flames and sparks read the same, at a quarter of ProMotion's redraws.
        return TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            let time = Float(timeline.date.timeIntervalSince(start))
            let ring = RimShape(cornerRadius: cornerRadius, blob: blob, time: BlobOutline.now,
                                pull: BlobPull.shared.current(at: CACurrentMediaTime()))
                .stroke(.white, lineWidth: brush.lineWidth)
                .frame(width: size.width, height: size.height)
                .padding(.horizontal, margin.width)
                .padding(.vertical, margin.height)
            ring.rimEffect(brush, time: time, tuning: values)
        }
        .allowsHitTesting(false)
    }
}

/// The camera sitting in a cloud (CameraShaders.metal): a fluffy bank across the bubble's lower part,
/// spilling out past its sides and bottom into the window's margin. Sized from the bubble, so it
/// follows the morphs.
private struct CloudRim: View {
    let size: CGSize

    @State private var start = Date()

    var body: some View {
        // Room for the outer puffs, within the window's margin.
        let side = min(size.width * 0.28, CameraModel.padding)
        // The billows hang about a quarter of the width below (squashed to fit the margin when the
        // bubble is big); the bumps reach a third of it above.
        let below = min(size.width * 0.3, CameraModel.padding)
        let layer = CGSize(width: size.width + side * 2, height: size.width * 0.4 + below)
        TimelineView(.animation(minimumInterval: 1.0 / 30)) { timeline in
            Rectangle()
                .fill(.white)
                .colorEffect(ShaderLibrary.cameraCloud(
                    .float2(layer), .float2(size), .float(Float(side)), .float(Float(below)),
                    .float(Float(timeline.date.timeIntervalSince(start)))
                ))
        }
        .frame(width: layer.width, height: layer.height)
        // Bottom-aligned with the bubble's bottom, plus the spill below it.
        .offset(y: size.height / 2 + below - layer.height / 2)
        .allowsHitTesting(false)
    }
}

/// The bubble's outline for the rim: its rounded rectangle, or the blob (the same one the video is
/// masked to), with the radius and the blob's amount animating on the morph.
private struct RimShape: Shape {
    var cornerRadius: CGFloat
    var blob: CGFloat
    let time: TimeInterval
    let pull: CGVector

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(cornerRadius, blob) }
        set { (cornerRadius, blob) = (newValue.first, newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        guard blob > 0.001 else { return Path(roundedRect: rect, cornerRadius: cornerRadius, style: .circular) }
        let outline = BlobOutline.path(size: rect.size, cornerRadius: cornerRadius, amount: blob, time: time,
                                       pull: pull, flipped: true)
        return Path(outline).offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

private struct BubbleHost: NSViewRepresentable {
    let view: CameraBubbleView

    func makeNSView(context: Context) -> CameraBubbleView { view }
    func updateNSView(_ nsView: CameraBubbleView, context: Context) {}
}

/// Mirrored live preview clipped to a rounded rect, or a wobbling blob, centered in the view.
/// Dragging it moves the window.
final class CameraBubbleView: NSView {
    private let shadowLayer = CALayer()
    private let clipLayer = CALayer()
    /// The blob (BlobOutline): the video's mask and its hairline, redrawn every frame while it's on.
    private let blobMask = CAShapeLayer()
    private let blobOutline = CAShapeLayer()
    private var blobLink: CADisplayLink?
    private var blobFrom: CGFloat = 0
    private var blobTo: CGFloat = 0
    private var blobStart: TimeInterval = 0
    private var blobDuration: TimeInterval = 0
    /// The camera frame's width over height (from the tracker's frames).
    private var videoAspect: CGFloat = 16 / 9
    private var voiceLevel: CGFloat = 0
    private let previewLayer: AVCaptureVideoPreviewLayer
    #if DEBUG
    private var stillLayer = CALayer()
    private var stillLooper: AVPlayerLooper?
    #endif
    private func setVideoFrame(_ frame: CGRect) {
        previewLayer.frame = frame
        #if DEBUG
        stillLayer.frame = frame
        #endif
    }
    private var startObserver: NSObjectProtocol?
    /// Off for previews embedded in another window (Welcome), which shouldn't move with the bubble.
    var dragsWindow = true

    init(session: AVCaptureSession) {
        previewLayer = AVCaptureVideoPreviewLayer(session: session)
        super.init(frame: .zero)
        wantsLayer = true

        shadowLayer.backgroundColor = NSColor.black.cgColor
        shadowLayer.shadowColor = NSColor.black.cgColor
        shadowLayer.shadowOpacity = 0.35
        shadowLayer.shadowRadius = 8
        shadowLayer.shadowOffset = CGSize(width: 0, height: -3)

        clipLayer.masksToBounds = true
        clipLayer.cornerCurve = .circular
        clipLayer.backgroundColor = NSColor.black.cgColor
        clipLayer.borderWidth = 1
        clipLayer.borderColor = NSColor.white.withAlphaComponent(0.25).cgColor

        previewLayer.videoGravity = .resizeAspectFill
        clipLayer.addSublayer(previewLayer)
        #if DEBUG
        // Store screenshots: BLOB_CAMERA_STILL=/path/to/16x9.png shows that picture over the video.
        // BLOB_CAMERA_VIDEO=/path/to/16x9.mp4 plays that clip, looping, instead.
        if let path = ProcessInfo.processInfo.environment["BLOB_CAMERA_VIDEO"] {
            let player = AVQueuePlayer()
            player.isMuted = true
            stillLooper = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: URL(fileURLWithPath: path)))
            let video = AVPlayerLayer(player: player)
            video.videoGravity = .resizeAspectFill
            stillLayer = video
            clipLayer.addSublayer(video)
            player.play()
        } else if let path = ProcessInfo.processInfo.environment["BLOB_CAMERA_STILL"],
           let image = NSImage(contentsOfFile: path)?.cgImage(forProposedRect: nil, context: nil, hints: nil) {
            stillLayer.contents = image
            stillLayer.contentsGravity = .resizeAspectFill
            clipLayer.addSublayer(stillLayer)
        }
        #endif
        layer?.addSublayer(shadowLayer)
        layer?.addSublayer(clipLayer)

        blobOutline.fillColor = nil
        blobOutline.strokeColor = NSColor.white.withAlphaComponent(0.25).cgColor
        blobOutline.lineWidth = 1
        blobOutline.isHidden = true
        layer?.addSublayer(blobOutline)

        startObserver = NotificationCenter.default.addObserver(
            forName: AVCaptureSession.didStartRunningNotification, object: session, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.mirror() }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Size and radius animate together; circle ↔ rectangle and small ↔ big are the same morph.
    func setBubble(size: CGSize, cornerRadius: CGFloat, duration: TimeInterval, completion: (() -> Void)? = nil) {
        CATransaction.begin()
        if duration > 0 {
            CATransaction.setAnimationDuration(duration)
            let curve = CameraModel.morphCurve
            CATransaction.setAnimationTimingFunction(
                CAMediaTimingFunction(controlPoints: Float(curve.0), Float(curve.1), Float(curve.2), Float(curve.3))
            )
        } else {
            CATransaction.setDisableActions(true)
        }
        CATransaction.setCompletionBlock(completion)
        let bounds = CGRect(origin: .zero, size: size)
        for layer in [shadowLayer, clipLayer] {
            layer.bounds = bounds
            layer.cornerRadius = cornerRadius
        }
        // An explicit shadow shape (animating along): without one, Core Animation works it out from
        // the pixels, offscreen, every time the window redraws, which with live video is every frame.
        if clipLayer.mask == nil { shadowLayer.shadowPath = Self.roundedPath(bounds, cornerRadius) }
        setVideoFrame(bounds)
        CATransaction.commit()
    }

    /// Grows the wobble in (or smooths it away) on the morph's curve, alongside `setBubble`.
    func setBlob(_ isOn: Bool, duration: TimeInterval) {
        blobFrom = currentBlobAmount
        blobTo = isOn ? 1 : 0
        blobStart = CACurrentMediaTime()
        blobDuration = duration
        if blobLink == nil, blobFrom > 0 || blobTo > 0 {
            let link = displayLink(target: self, selector: #selector(stepBlob))
            // The wobble is slow; 30 fps is smooth and a quarter of ProMotion's redraws.
            link.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30)
            link.add(to: .main, forMode: .common)
            blobLink = link
        }
        stepBlob()
    }

    private var currentBlobAmount: CGFloat {
        guard blobDuration > 0 else { return blobTo }
        let progress = (CACurrentMediaTime() - blobStart) / blobDuration
        let eased = BlobOutline.ease(progress, curve: CameraModel.morphCurve)
        return blobFrom + (blobTo - blobFrom) * CGFloat(eased)
    }

    /// Redraws the blob from where the bubble's morph is right now, so the two move as one.
    @objc private func stepBlob() {
        // Hidden camera: stop redrawing (CameraController restarts the blob when it's shown again).
        if window?.isVisible == false {
            blobLink?.invalidate()
            blobLink = nil
            return
        }
        let amount = currentBlobAmount
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        guard amount > 0.001 || blobTo > 0 else {
            // Back to the plain rounded rectangle.
            clipLayer.mask = nil
            clipLayer.masksToBounds = true
            setVideoFrame(clipLayer.bounds)
            shadowLayer.shadowPath = Self.roundedPath(clipLayer.bounds, clipLayer.cornerRadius)
            shadowLayer.backgroundColor = NSColor.black.cgColor
            blobOutline.isHidden = true
            applyVoiceLevel()
            blobLink?.invalidate()
            blobLink = nil
            return
        }
        let current = clipLayer.presentation() ?? clipLayer
        let bounds = CGRect(origin: .zero, size: current.bounds.size)
        let pull = BlobPull.shared.current(at: CACurrentMediaTime())
        let path = BlobOutline.path(size: bounds.size, cornerRadius: current.cornerRadius, amount: amount,
                                    time: BlobOutline.now, pull: pull)
        // Where the blob grows past the bubble (sideways), show the camera's frame uncropped: the same
        // scale as filling the bubble, just not cut to its width, so nothing zooms.
        let natural = max(bounds.width, bounds.height * videoAspect)
        setVideoFrame(CGRect(x: (bounds.width - natural) / 2, y: 0, width: natural, height: bounds.height))
        let reach = BlobOutline.reach(for: bounds.size) * amount
        var shift = CGAffineTransform(translationX: reach, y: 0)
        blobMask.frame = bounds.insetBy(dx: -reach, dy: 0)
        blobMask.path = path.copy(using: &shift)
        clipLayer.masksToBounds = false
        clipLayer.mask = blobMask
        clipLayer.borderWidth = 0
        // The shadow takes the blob's shape; its black fill would show past the wobble.
        shadowLayer.backgroundColor = nil
        shadowLayer.shadowPath = path
        blobOutline.bounds = bounds
        blobOutline.position = clipLayer.position
        blobOutline.path = path
        blobOutline.isHidden = false
    }

    /// Head and hand tracking: your hand, or else your head, off the bubble's center pulls the blob
    /// that way. `point` is 0…1 across and up the unmirrored frame; the preview is mirrored and fills
    /// the bubble.
    func trackedMoved(to point: CGPoint?, videoSize: CGSize) {
        guard let face = point, videoSize.width > 0, videoSize.height > 0 else {
            BlobPull.shared.target = .zero
            return
        }
        videoAspect = videoSize.width / videoSize.height
        let bubble = clipLayer.bounds.size
        let scale = max(bubble.width / videoSize.width, bubble.height / videoSize.height)
        // From the bubble's center, in points, as the (mirrored, cropped) preview shows it.
        let dx = (0.5 - face.x) * videoSize.width * scale
        let dy = (face.y - 0.5) * videoSize.height * scale
        let offset = CGVector(dx: dx / (bubble.width / 2), dy: dy / (bubble.height / 2))
        let distance = hypot(offset.dx, offset.dy)
        // A little lean does nothing; half-way to the edge reaches all the way.
        let strength = min(max((distance - 0.12) / 0.45, 0), 1)
        BlobPull.shared.target = distance > 0 ? CGVector(dx: offset.dx / distance * strength,
                                                         dy: offset.dy / distance * strength) : .zero
    }

    override func layout() {
        super.layout()
        // Keep the bubble centered in the (fixed-size) window, without animating.
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let center = CGPoint(x: bounds.midX, y: bounds.midY)
        shadowLayer.position = center
        clipLayer.position = center
        blobOutline.position = center
        CATransaction.commit()
    }

    private static func roundedPath(_ rect: CGRect, _ radius: CGFloat) -> CGPath {
        let radius = min(radius, rect.width / 2, rect.height / 2)
        return CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        guard dragsWindow else { return }
        window?.performDrag(with: event)
    }

    /// The microphone's level, 0…1: the bubble's hairline edge turns green and thickens as you speak,
    /// like a call's speaking ring. It stays the plain hairline at 0, with no microphone.
    func setVoiceLevel(_ level: CGFloat) {
        guard abs(level - voiceLevel) > 0.01 || (level == 0 && voiceLevel != 0) else { return }
        voiceLevel = level
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        applyVoiceLevel()
        CATransaction.commit()
    }

    private func applyVoiceLevel() {
        let color = (NSColor.white.withAlphaComponent(0.25).blended(withFraction: voiceLevel, of: .systemGreen)
            ?? .white).cgColor
        let width = 1 + 2 * voiceLevel
        // The blob draws its own edge; the rounded rectangle's is the clip's border.
        clipLayer.borderWidth = clipLayer.mask == nil ? width : 0
        clipLayer.borderColor = color
        blobOutline.strokeColor = color
        blobOutline.lineWidth = width
    }

    /// Selfie cameras should feel like a mirror; Desk View looks down at the desk, so it isn't
    /// flipped. The connection only exists once capture has an input; runs again when it changes.
    func mirror() {
        guard let connection = previewLayer.connection, connection.isVideoMirroringSupported else { return }
        let device = connection.inputPorts.lazy.compactMap { $0.input as? AVCaptureDeviceInput }.first?.device
        connection.automaticallyAdjustsVideoMirroring = false
        connection.isVideoMirrored = device?.deviceType != .deskViewCamera
    }
}
