import Observation
import SwiftUI

/// The screens of one navigation stack that hide the tab bar, each by its depth in the stack. A pushed screen's own
/// visibility leaves with the screen the moment a pop starts, so the bar would reappear in one frame; the stack's root
/// reads this instead and changes the bar as the path changes, which is what lets the bar fade away and back with
/// the push and the pop (`AnimatesTabBar`). Once a screen hides the bar, every screen pushed over it hides it too: a
/// profile or a game opened from a room is still inside the room's flow, and a bar that comes back over them can only
/// leave again once the swipe back to the room has ended.
@Observable
final class TabBarHiding {
    /// The depth of every screen on this stack that hides the bar, by the screen's own token, so two screens at one
    /// depth (one replacing the other) do not cancel each other out.
    private var depths: [AnyHashable: Int] = [:]

    /// Registers the screen at its depth, once: a screen appearing again after the pop of what covered it may read a
    /// stale depth, and its place in the stack has not changed.
    func hide(_ token: AnyHashable, at depth: Int) {
        if depths[token] == nil {
            depths[token] = depth
        }
    }

    /// Forgets every screen deeper than `depth`, the ones a shrinking path popped; a screen covered by a push keeps
    /// its place, so the bar hides again when the cover is popped.
    func prune(above depth: Int) {
        depths = depths.filter { $0.value <= depth }
    }

    /// Forgets the screen. Called by an item push's presenter when its item binding clears — the one pop signal an
    /// item push gives, since it never moves the bound path. SwiftUI clears the binding on the pop alone, never on a
    /// tab switch, never under a cover, so no guard is needed; after a path pop's prune this is a no-op.
    func release(_ token: AnyHashable) {
        depths[token] = nil
    }

    /// Whether the bar is hidden with the screen at `depth` on top: by that screen, or by one under it.
    func hides(at depth: Int) -> Bool {
        depths.values.contains { $0 <= depth }
    }
}

extension EnvironmentValues {
    /// The registry of the stack a screen is pushed on; `nil` on a stack whose root does not animate the bar.
    @Entry var tabBarHiding: TabBarHiding?
    /// The number of screens pushed on the stack a screen is in: its own depth while it is the top.
    @Entry var navigationDepth = 0
    /// Set by an item push's presenter (`chatDestination`) on the pushed screen: the screen registers its hide under
    /// this token, and the presenter releases it when the item binding clears. `nil` on a path-pushed screen, whose
    /// hide the shrinking path prunes.
    @Entry var tabBarHideToken: AnyHashable?
}

/// Goes on a `NavigationStack` bound to a path: owns the tab bar's visibility for the whole stack and changes it
/// whenever the top screen's wish (`hidesTabBarOnCompact()`) or the width changes. The system's own hide is a cut,
/// so the bar goes by its opacity first (`TabBarFade`) and is hidden once it no longer shows; on the way back it is
/// shown transparent and fades in. The dark band the bar floats over (`TabBarUnderlay`) goes and comes with it. The
/// bar never hides on a regular width, where the screen sits under the tabs' top bar. The path is only ever appended
/// to or shrunk, never replaced at the same count, which is what lets a registration stand for the screen at its depth.
private struct AnimatesTabBar: ViewModifier {
    let depth: Int
    @Environment(\.layoutMode) private var layoutMode
    @State private var hiding = TabBarHiding()
    /// The system's visibility of the bar, which decides the room the screens get.
    @State private var isHidden = false
    /// The bar's opacity: gone before the system hides it, back after the system shows it.
    @State private var isFaded = false
    /// The hide that waits for the fade; a pop in that time calls it off.
    @State private var pendingHide: Task<Void, Never>?

    private var fade: Animation { .easeInOut(duration: DesignTokens.Duration.tabBarFade) }

    func body(content: Content) -> some View {
        content
            .toolbarVisibility(isHidden ? .hidden : .automatic, for: .tabBar)
            .overlay(alignment: .bottom) {
                if !layoutMode.isRegular {
                    TabBarUnderlay()
                        .opacity(isFaded ? 0 : 1)
                        .animation(fade, value: isFaded)
                }
            }
            .background { TabBarFade(isFaded: isFaded) }
            .environment(\.tabBarHiding, hiding)
            .environment(\.navigationDepth, depth)
            .onChange(of: depth) { _, depth in hiding.prune(above: depth) }
            .onChange(of: hiding.hides(at: depth) && !layoutMode.isRegular, initial: true) { _, hides in
                if hides {
                    fadeOutThenHide()
                } else {
                    showThenFadeIn()
                }
            }
    }

    private func fadeOutThenHide() {
        isFaded = true
        pendingHide?.cancel()
        pendingHide = Task {
            try? await Task.sleep(for: .seconds(DesignTokens.Duration.tabBarFade))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: DesignTokens.Duration.normal)) { isHidden = true }
        }
    }

    private func showThenFadeIn() {
        pendingHide?.cancel()
        withAnimation(.easeInOut(duration: DesignTokens.Duration.normal)) { isHidden = false }
        isFaded = false
    }
}

extension View {
    /// `depth` is the bound path's count; a stack without one cannot tell which screen is on top.
    func animatesTabBar(depth: Int) -> some View {
        modifier(AnimatesTabBar(depth: depth))
    }
}
