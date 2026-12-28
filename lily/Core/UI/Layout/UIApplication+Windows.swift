import UIKit

extension UIApplication {
    /// Every window of the scenes the app has on screen.
    var sceneWindows: [UIWindow] {
        connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
    }

    /// The window the person is in, among them.
    var keySceneWindow: UIWindow? {
        sceneWindows.first(where: \.isKeyWindow)
    }
}
