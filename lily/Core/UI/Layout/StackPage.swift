import SwiftUI

/// Whether a stack builds a page it is asked for. A pure rule, so tests pin it.
nonisolated enum StackPageRule {
    /// What a stack's bound path says when the stack is asked for a page.
    nonisolated struct Path {
        /// Whether the path holds any page.
        let holdsPages: Bool
        /// The one page a landing left on the path, while the path is still as the landing left it.
        let landing: AnyHashable?
    }

    /// A page is built for an entry the path holds, and stays while it is popped. A stack that has just taken
    /// another's place is also asked, once, for the page that stood on top of the old one: that page never
    /// stood on this stack and is not built, neither with the path empty nor while the path holds the one page
    /// a landing left on it, which is then the only page built.
    static func builds(_ page: AnyHashable, on path: Path, hasStood: Bool) -> Bool {
        if hasStood { return true }
        guard path.holdsPages else { return false }
        guard let landing = path.landing else { return true }
        return landing == page
    }
}

/// A page a stack's destination builds only for an entry its path holds (`StackPageRule`). Built for the stack
/// that took another's place, the old stack's top page would start with state of its own and load everything
/// again for a screen that is gone a moment later.
struct StackPage<Page: View>: View {
    /// The destination the stack asked a page for.
    let destination: AnyHashable
    /// What the stack's bound path says right now; read in the body, so the page follows the path.
    let path: () -> StackPageRule.Path
    @ViewBuilder let page: () -> Page
    @State private var hasStood = false

    var body: some View {
        if StackPageRule.builds(destination, on: path(), hasStood: hasStood) {
            page()
                .onAppear { hasStood = true }
        }
    }
}
