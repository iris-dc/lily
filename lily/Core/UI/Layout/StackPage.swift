import SwiftUI

/// Whether a stack builds a page it is asked for. A pure rule, so tests pin it.
nonisolated enum StackPageRule {
    /// A page is built for an entry the path holds, and stays while it is popped. A stack that has just taken
    /// another's place is also asked, once, for the page that stood on top of the old one, with the path already
    /// empty: that page never stood on this stack and is not built.
    static func builds(pathHoldsPages: Bool, hasStood: Bool) -> Bool {
        pathHoldsPages || hasStood
    }
}

/// A page a stack's destination builds only for an entry its path holds (`StackPageRule`). Built for the stack
/// that took another's place, the old stack's top page would start with state of its own and load everything
/// again for a screen that is gone a moment later.
struct StackPage<Page: View>: View {
    /// Whether the stack's bound path holds any page right now; read in the body, so the page follows the path.
    let pathHoldsPages: () -> Bool
    @ViewBuilder let page: () -> Page
    @State private var hasStood = false

    var body: some View {
        if StackPageRule.builds(pathHoldsPages: pathHoldsPages(), hasStood: hasStood) {
            page()
                .onAppear { hasStood = true }
        }
    }
}
