import AppKit
import SwiftUI

/// Stacking order of Blob Camera's windows, all above regular app windows.
enum PanelLevel {
    private static let base = NSWindow.Level.statusBar.rawValue
    static let camera = NSWindow.Level(rawValue: base + 3)
    /// The Pro card opens from the bubble, so it sits over it.
    static let unlock = NSWindow.Level(rawValue: base + 6)
}

/// Borderless, transparent, non-activating panel that follows the user across Spaces.
final class FloatingPanel: NSPanel {
    var onCancel: (() -> Void)?
    /// Whether it can take keyboard focus.
    var keyable: Bool

    init(level: NSWindow.Level, keyable: Bool) {
        self.keyable = keyable
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        self.level = level
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    }

    override var canBecomeKey: Bool { keyable }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

/// Hosting view that reacts to the first click even when its window isn't key.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    required init(rootView: Content) {
        super.init(rootView: rootView)
        sizingOptions = []
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

extension NSScreen {
    /// The screen that owns the menu bar.
    static var primary: NSScreen? { screens.first }

    static var underMouse: NSScreen? {
        let mouse = NSEvent.mouseLocation
        return screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? primary
    }
}
