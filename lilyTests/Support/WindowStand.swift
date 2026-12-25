import SwiftUI
import Testing
import UIKit

/// A view stood in a window of the host app's scene and laid out as the app lays it out, so a test reads what
/// UIKit holds of it: a form's pickers, their labels, the list under the rows.
@MainActor
final class WindowStand {
    let window: UIWindow

    init(_ content: some View, size: CGSize = CGSize(width: 390, height: 844)) throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: size)
        window.rootViewController = UIHostingController(rootView: content)
        window.isHidden = false
        window.layoutIfNeeded()
    }

    /// Every view of the kind in the window, in the order the tree holds them.
    func views<Kind: UIView>(_ kind: Kind.Type) -> [Kind] {
        Self.views(kind, under: window)
    }

    /// The words every label under `view` draws.
    func texts(under view: UIView) -> [String] {
        Self.views(UILabel.self, under: view).compactMap(\.text).filter { !$0.isEmpty }
    }

    private static func views<Kind: UIView>(_ kind: Kind.Type, under view: UIView) -> [Kind] {
        let own = (view as? Kind).map { [$0] } ?? []
        return own + view.subviews.flatMap { views(kind, under: $0) }
    }
}
