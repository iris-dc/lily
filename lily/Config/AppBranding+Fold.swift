import Foundation

nonisolated extension AppBranding {
    /// What the heading of a folding section (`FoldHeading`) says of itself to assistive technology.
    enum Fold {
        static var expanded: String { localized("Expanded") }
        static var collapsed: String { localized("Collapsed") }
    }
}
