import SwiftUI
import UIKit

/// Sets the opacity of the system's tab bar, the one thing about it SwiftUI does not reach: the bar is UIKit's, found
/// from this view's place in the hierarchy through the tab bar controller its stack sits in (public API all the way). Opacity alone: whether
/// the bar is there, and the room it takes, stay the system's (`toolbarVisibility`).
struct TabBarFade: UIViewRepresentable {
    let isFaded: Bool

    func makeUIView(context: Context) -> TabBarFadeAnchor {
        TabBarFadeAnchor()
    }

    func updateUIView(_ anchor: TabBarFadeAnchor, context: Context) {
        anchor.setFaded(isFaded)
    }
}

/// A view that draws nothing and takes no touch; it is here for its responder chain, which leads to the tab bar.
final class TabBarFadeAnchor: UIView {
    private var isFaded = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not used")
    }

    func setFaded(_ faded: Bool) {
        guard faded != isFaded else { return }
        isFaded = faded
        apply(animated: true)
    }

    /// The app has one bar and every tab's stack its own wish: a tab that comes on screen puts the bar where its
    /// stack has it, so an opacity another tab left behind never stands.
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { apply(animated: false) }
    }

    /// Only from a view on screen: the bar is shared, and a stack whose tab is not the selected one has no say
    /// until it is (`didMoveToWindow`).
    private func apply(animated: Bool) {
        guard window != nil, let bar = tabBar else { return }
        let alpha: CGFloat = isFaded ? 0 : 1
        guard animated else {
            bar.alpha = alpha
            return
        }
        UIView.animate(withDuration: DesignTokens.Duration.tabBarFade,
                       delay: 0,
                       options: [.beginFromCurrentState, .curveEaseInOut]) { bar.alpha = alpha }
    }

    /// The bar of the tab bar controller the nearest view controller sits in.
    private var tabBar: UITabBar? {
        sequence(first: self as UIResponder, next: \.next)
            .lazy
            .compactMap { $0 as? UIViewController }
            .first?
            .tabBarController?
            .tabBar
    }
}
