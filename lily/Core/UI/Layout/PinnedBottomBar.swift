import SwiftUI

/// The rules of a page that stands on the window's own bottom inset (`standsOnTheWindow()`).
nonisolated enum WindowFoot {
    /// Only where a tab bar comes and goes under the page: a compact stack whose root fades the bar away. Not the
    /// profile sheet's stack, nor a regular width, where the tabs are not at the foot.
    static func applies(onAnimatedStack: Bool, layoutMode: LayoutMode) -> Bool {
        onAnimatedStack && !layoutMode.isRegular
    }

    /// What the window's inset still adds over the inset already at the page's foot: all of it where nothing
    /// stands there, nothing under a keyboard, whose inset reaches the screen's edge and so holds the window's.
    static func room(windowInset: CGFloat, over inset: CGFloat) -> CGFloat {
        max(windowInset - inset, 0)
    }
}

/// Lays a screen that hides the tab bar out against the window's own bottom inset. On a stack whose root fades the
/// tab bar away (`animatesTabBar`) the bar keeps its room in the safe area for the first moment of the push, so
/// what stands on that safe area (a pinned bar, a composer, a list anchored at its end) would stand the tab bar's
/// room higher and drop when the bar hides. Here the page's bottom safe area is the window's own from the first
/// frame, whatever room the tab bar holds, or the keyboard's under a keyboard.
private struct StandsOnTheWindow: ViewModifier {
    @Environment(\.tabBarHiding) private var tabBarHiding
    @Environment(\.layoutMode) private var layoutMode
    @Environment(\.windowBottomInset) private var windowBottomInset

    /// One tree for both cases: a branch would rebuild the screen when a window changes width.
    private var applies: Bool {
        WindowFoot.applies(onAnimatedStack: tabBarHiding != nil, layoutMode: layoutMode)
    }

    func body(content: Content) -> some View {
        // Read and applied in one layout pass, under whatever animation moves the inset (the keyboard's). The
        // reader's own foot is the screen's edge with the container's inset ignored, and the keyboard's top under
        // a keyboard, which ends that ignoring: its inset is then the keyboard's whole height.
        GeometryReader { proxy in
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                // An inset, not `safeAreaPadding`: with the padding, UI-test typing lost the key typed as a bar
                // inside grew (the composer taking a line).
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Color.clear
                        .frame(height: applies ? room(over: proxy.safeAreaInsets.bottom) : 0)
                        .allowsHitTesting(false)
                }
        }
        .ignoresSafeArea(.container, edges: applies ? .bottom : [])
    }

    private func room(over inset: CGFloat) -> CGFloat {
        WindowFoot.room(windowInset: windowBottomInset, over: inset)
    }
}

extension View {
    /// Goes on a screen with `hidesTabBarOnCompact()` whose content stands on the bottom safe area. An overlay or a
    /// background that stands with the content goes before it: one added after is laid out on the container's
    /// safe area and moves when the tab bar gives up its room.
    func standsOnTheWindow() -> some View {
        modifier(StandsOnTheWindow())
    }

    /// Goes on a screen with `hidesTabBarOnCompact()` in place of `safeAreaInset(edge: .bottom)`: pins `bar` at the
    /// screen's foot, where it stands from the first frame of the push (`standsOnTheWindow()`).
    func pinnedBottomBar(@ViewBuilder _ bar: () -> some View) -> some View {
        safeAreaInset(edge: .bottom, content: bar)
            .standsOnTheWindow()
    }
}
