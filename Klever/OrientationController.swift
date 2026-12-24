import UIKit

enum OrientationController {
    static var desktop: Bool = false

    static var currentMask: UIInterfaceOrientationMask {
        desktop ? .landscape : .all
    }

    static func update(desktop: Bool, rotate: Bool) {
        Self.desktop = desktop
        guard rotate else { return }
        DispatchQueue.main.async {
            guard let scene = activeScene() else { return }
            let orientations: UIInterfaceOrientationMask = desktop ? .landscapeRight : .portrait
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: orientations)) { _ in }
            for window in scene.windows {
                window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            }
        }
    }

    private static func activeScene() -> UIWindowScene? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first
    }
}
