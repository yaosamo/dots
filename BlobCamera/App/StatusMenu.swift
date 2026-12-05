import AppKit

/// The menu bar icon. A click shows the bubble right away (or hides it); a right-click or
/// Control-click opens the menu: show or hide, size, shape, effect, camera and microphone, About
/// and Quit.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    private let coordinator: AppCoordinator
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()

    private var camera: CameraController { coordinator.camera }

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        super.init()
        menu.delegate = self
        guard let button = item.button else { return }
        button.image = Self.icon
        button.toolTip = "Blob Camera: click to show or hide, right-click for options"
        button.target = self
        button.action = #selector(clicked)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    /// No menu set on the item, so a plain click reaches here; the menu is attached only for the
    /// moment it opens, so the next click toggles the camera again.
    @objc private func clicked() {
        let event = NSApp.currentEvent
        let wantsMenu = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        guard wantsMenu else {
            camera.toggle()
            return
        }
        item.menu = menu
        item.button?.performClick(nil)
        item.menu = nil
    }

    nonisolated func menuNeedsUpdate(_ menu: NSMenu) {
        MainActor.assumeIsolated { rebuild(menu) }
    }

    private func rebuild(_ menu: NSMenu) {
        menu.removeAllItems()
        let model = camera.model

        let toggle = MenuAction(camera.isVisible ? "Hide Camera" : "Show Camera", key: AppCoordinator.shortcutKey) {
            [weak self] in self?.camera.toggle()
        }
        // Shown for reference; the global hot key does the work even when the menu is closed.
        toggle.keyEquivalentModifierMask = HotKeyCenter.modifierFlags
        menu.addItem(toggle)
        menu.addItem(.separator())

        menu.addItem(submenu("Size", items: CameraModel.Size.allCases.map { size in
            MenuAction(size.title, isOn: model.size == size) { [weak self] in
                self?.showing { $0.morph(to: $0.model.shape, size: size) }
            }
        }))
        menu.addItem(submenu("Shape", items: CameraModel.Shape.allCases.map { shape in
            MenuAction(shape.title, isOn: model.shape == shape) { [weak self] in
                self?.showing { $0.morph(to: shape, size: $0.model.size) }
            }
        }))
        menu.addItem(submenu("Effect", items: CameraModel.Effect.allCases.map { effect in
            let action = MenuAction(effect.title, isOn: model.effect == effect) { [weak self] in
                self?.showing { $0.model.select(effect) }
            }
            action.image = NSImage(systemSymbolName: effect.symbol, accessibilityDescription: nil)
            return action
        }))
        let devices = NSMenu()
        model.addDeviceItems(to: devices)
        let deviceItem = NSMenuItem(title: "Camera and Microphone", action: nil, keyEquivalent: "")
        deviceItem.submenu = devices
        menu.addItem(deviceItem)
        menu.addItem(.separator())

        menu.addItem(MenuAction("About Blob Camera") { [weak self] in self?.showAbout() })
        let quit = NSMenuItem(title: "Quit Blob Camera", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)
    }

    /// Changes from the menu show the bubble too, so you see what you picked.
    private func showing(_ change: (CameraController) -> Void) {
        camera.show()
        change(camera)
    }

    private func submenu(_ title: String, items: [NSMenuItem]) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        items.forEach(submenu.addItem)
        item.submenu = submenu
        return item
    }

    private func showAbout() {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let credits = NSAttributedString(
            string: "Your camera in a floating bubble.\n\nShow and hide it  \(AppCoordinator.shortcutLabel)",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: paragraph,
            ]
        )
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "Blob Camera", .credits: credits])
    }

    /// A video camera whose body is a blob (the bubble's own outline, frozen mid-wobble), with the
    /// lens fin on the right, like the system's video icon. A template, so it follows the menu bar's
    /// appearance.
    private static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let body = CGSize(width: 12, height: 11)
            let blob = BlobOutline.path(size: body, cornerRadius: body.height / 2, amount: 1.3, time: 1.2)
            var shift = CGAffineTransform(translationX: 0.5, y: (rect.height - body.height) / 2)
            guard let path = blob.copy(using: &shift) else { return false }
            context.setFillColor(NSColor.black.cgColor)
            context.setStrokeColor(NSColor.black.cgColor)
            context.addPath(path)
            context.fillPath()
            // The fin: a small trapezoid, wider away from the body, its corners rounded by the stroke.
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: 13.6, y: 6.6))
            fin.addLine(to: CGPoint(x: 16.8, y: 4.6))
            fin.addLine(to: CGPoint(x: 16.8, y: 11.4))
            fin.addLine(to: CGPoint(x: 13.6, y: 9.4))
            fin.closeSubpath()
            context.addPath(fin)
            context.setLineWidth(1.2)
            context.setLineJoin(.round)
            context.drawPath(using: .fillStroke)
            return true
        }
        image.isTemplate = true
        return image
    }()
}

/// A menu item that runs a closure, checked when `isOn`.
private final class MenuAction: NSMenuItem {
    private let run: () -> Void

    init(_ title: String, key: String = "", isOn: Bool = false, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(runAction), keyEquivalent: key)
        target = self
        state = isOn ? .on : .off
    }

    @available(*, unavailable)
    required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    @objc private func runAction() { run() }
}
