import CoreGraphics

/// How tall a dropdown panel may stand, so that it ends above what stands at the screen's foot (the tab bar).
nonisolated enum DropdownPanelRoom {
    /// The system lays the panel over the button it drops from, `filterPanelDrop` under that button's top, and
    /// would let it reach the window's own inset, under the tab bar's top. The room is what is left between that
    /// and the foot, less the gap the panel keeps over it; none before the window is measured, or where nothing
    /// is left to give.
    static func height(windowHeight: CGFloat?, footInset: CGFloat, sourceTop: CGFloat) -> CGFloat? {
        guard let windowHeight else { return nil }
        let top = sourceTop + DesignTokens.Layout.filterPanelDrop
        let room = windowHeight - footInset - DesignTokens.Layout.filterPanelFootGap - top
        return room > 0 ? room : nil
    }
}
