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
        button.toolTip = String(localized: "Blob Camera: click to show or hide, right-click for options")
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

        let toggle = MenuAction(camera.isVisible ? String(localized: "Hide Camera") : String(localized: "Show Camera"), key: AppCoordinator.shortcutKey) {
            [weak self] in self?.camera.toggle()
        }
        // Shown for reference; the global hot key does the work even when the menu is closed.
        toggle.keyEquivalentModifierMask = HotKeyCenter.modifierFlags
        menu.addItem(toggle)
        menu.addItem(.separator())

        menu.addItem(submenu(String(localized: "Size"), items: CameraModel.Size.allCases.map { size in
            MenuAction(size.title, isOn: model.size == size) { [weak self] in
                self?.showing { $0.morph(to: $0.model.shape, size: size) }
            }
        }))
        menu.addItem(submenu(String(localized: "Shape"), items: CameraModel.Shape.allCases.map { shape in
            MenuAction(shape.title, isOn: model.shape == shape) { [weak self] in
                self?.showing { $0.morph(to: shape, size: $0.model.size) }
            }
        }))
        menu.addItem(submenu(String(localized: "Effect"), items: CameraModel.Effect.allCases.map { effect in
            let action = MenuAction(effect.title, isOn: model.effect == effect) { [weak self] in
                self?.showing { $0.model.select(effect) }
            }
            action.image = NSImage(systemSymbolName: effect.symbol, accessibilityDescription: nil)
            return action
        }))
        let devices = NSMenu()
        model.addDeviceItems(to: devices)
        let deviceItem = NSMenuItem(title: String(localized: "Camera and Microphone"), action: nil, keyEquivalent: "")
        deviceItem.submenu = devices
        menu.addItem(deviceItem)
        menu.addItem(.separator())

        menu.addItem(MenuAction(String(localized: "About Blob Camera")) { [weak self] in self?.showAbout() })
        let quit = NSMenuItem(title: String(localized: "Quit Blob Camera"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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
            string: String(localized: "Your camera in a floating bubble.\n\nShow and hide it  \(AppCoordinator.shortcutLabel)"),
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: paragraph,
            ]
        )
        NSApp.activate()
        NSApp.orderFrontStandardAboutPanel(options: [.applicationName: "Blob Camera", .credits: credits])
    }

    /// "Blob Lens": a blob with a camera lens cut into it (MenuBarIcon in the asset catalog, a
    /// vector template drawn on a 22 pt grid), shown at the menu bar's 18 pt so it follows its
    /// appearance.
    private static let icon: NSImage = {
        let image = NSImage(named: "MenuBarIcon") ?? NSImage()
        image.size = NSSize(width: 18, height: 18)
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
