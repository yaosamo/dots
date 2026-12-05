import AppKit

/// The menu bar icon: show or hide the bubble, its size, shape, effect, camera and microphone,
/// Blob Camera Pro, About and Quit.
@MainActor
final class StatusMenuController: NSObject, NSMenuDelegate {
    private let coordinator: AppCoordinator
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let menu = NSMenu()

    private var camera: CameraController { coordinator.camera }

    init(coordinator: AppCoordinator) {
        self.coordinator = coordinator
        super.init()
        item.button?.image = Self.icon
        item.button?.toolTip = "Blob Camera"
        menu.delegate = self
        item.menu = menu
    }

    nonisolated func menuNeedsUpdate(_ menu: NSMenu) {
        MainActor.assumeIsolated { rebuild(menu) }
    }

    private func rebuild(_ menu: NSMenu) {
        menu.removeAllItems()
        let model = camera.model
        let isPro = ProStore.shared.isPro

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
            let isLocked = effect.isPro && !isPro
            let action = MenuAction(effect.title, isOn: isPro ? model.effect == effect : effect == .none) { [weak self] in
                if isLocked {
                    UnlockController.shared.show()
                } else {
                    self?.showing { $0.model.select(effect) }
                }
            }
            action.image = NSImage(systemSymbolName: isLocked ? "lock.fill" : effect.symbol, accessibilityDescription: nil)
            return action
        }))
        let devices = NSMenu()
        model.addDeviceItems(to: devices)
        let deviceItem = NSMenuItem(title: "Camera and Microphone", action: nil, keyEquivalent: "")
        deviceItem.submenu = devices
        menu.addItem(deviceItem)
        menu.addItem(.separator())

        if isPro {
            let pro = NSMenuItem(title: "Blob Camera Pro", action: nil, keyEquivalent: "")
            pro.state = .on
            pro.isEnabled = false
            menu.addItem(pro)
        } else {
            menu.addItem(MenuAction("Unlock Blob Camera Pro…") { UnlockController.shared.show() })
        }
        #if DEBUG
        menu.addItem(MenuAction("Pretend Pro (Debug)", isOn: isPro) {
            ProStore.shared.debugOverride = !ProStore.shared.isPro
        })
        #endif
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

    /// A blob, the bubble's own outline frozen mid-wobble, drawn as a template so it follows the
    /// menu bar's appearance.
    private static let icon: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 16), flipped: false) { rect in
            let side: CGFloat = 14
            let blob = BlobOutline.path(size: CGSize(width: side, height: side), cornerRadius: side / 2,
                                        amount: 1.6, time: 1.2)
            var shift = CGAffineTransform(translationX: (rect.width - side) / 2, y: (rect.height - side) / 2)
            guard let context = NSGraphicsContext.current?.cgContext,
                  let path = blob.copy(using: &shift) else { return false }
            context.addPath(path)
            context.setFillColor(NSColor.black.cgColor)
            context.fillPath()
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
