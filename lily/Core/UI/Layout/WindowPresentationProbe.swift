import UIKit

/// `PresentationProbing` read off the windows: SwiftUI's sheets, covers and alerts are view controllers presented
/// from a window's root, wherever in the tree their modifier stands.
struct WindowPresentationProbe: PresentationProbing {
    var isPresenting: Bool {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { $0.rootViewController?.presentedViewController != nil }
    }
}
