import CoreGraphics

/// Where the system's share sheet points when it was asked for in the top bar (`barShareAnchor(_:)`).
nonisolated extension DesignTokens {
    enum Sharing {
        /// The mark under the bar's trailing item: as wide as the item, a hairline tall.
        static let barAnchorSize = CGSize(width: Layout.controlHeight, height: 1)
        /// What the bar keeps between its trailing item and the screen's edge.
        static let barAnchorInset: CGFloat = Layout.screenMargin
    }
}
