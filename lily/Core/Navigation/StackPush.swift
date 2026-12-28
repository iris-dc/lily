import SwiftUI

/// Pushes a page by value onto the path of the stack a view stands on. A screen that opens another in place
/// (a detail's "Open chat") goes through it instead of an item binding: a page pushed by an item is not on the
/// path, and a value link inside it resolves under it, where nobody sees the page it opened.
struct StackPush {
    let path: Binding<NavigationPath>
    /// The stack is a sheet's own. A sheet never presents another, so a form a page on it would raise as a sheet
    /// is a page pushed here instead.
    var standsInSheet = false

    func callAsFunction(_ page: some Hashable) {
        path.wrappedValue.append(page)
    }
}

extension EnvironmentValues {
    /// Set by every stack that binds a path (`pushesByValue(onto:)`); `nil` on a stack without one.
    @Entry var stackPush: StackPush?
}

extension View {
    /// Goes on a `NavigationStack` itself, so every page it holds can push onto its path; `inSheet` for the stack
    /// a sheet owns.
    func pushesByValue(onto path: Binding<NavigationPath>, inSheet: Bool = false) -> some View {
        environment(\.stackPush, StackPush(path: path, standsInSheet: inSheet))
    }
}
