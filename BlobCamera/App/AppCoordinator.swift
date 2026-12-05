import AppKit
import Carbon.HIToolbox

/// Wires the camera bubble to the menu bar icon and the global shortcut.
@MainActor
final class AppCoordinator {
    /// ⌃⇧1 shows and hides the bubble from any app (the shortcut Dots gave the camera, kept).
    static let shortcutKeyCode = kVK_ANSI_1
    static let shortcutKey = "1"
    static let shortcutLabel = "⌃⇧1"

    private static let launchedKey = "blob.hasLaunched"

    private(set) var camera: CameraController!
    private var statusMenu: StatusMenuController?

    func start() {
        ProStore.shared.start()
        camera = CameraController()
        statusMenu = StatusMenuController(coordinator: self)
        HotKeyCenter.shared.register(keyCode: Self.shortcutKeyCode, label: Self.shortcutLabel) { [weak self] in
            self?.camera.toggle()
        }

        // Launching a camera app shows the camera. The very first time, it also says how it works.
        let isFirstLaunch = !UserDefaults.standard.bool(forKey: Self.launchedKey)
        UserDefaults.standard.set(true, forKey: Self.launchedKey)
        camera.show(introducing: isFirstLaunch)
    }

    func showCamera() {
        camera.show()
    }
}
