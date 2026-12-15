import Foundation

/// The panel the map pulls up for a selected pin (`PullUpPanel`, `EventMapPanel`).
nonisolated extension DesignTokens.Layout {
    /// The panel's corners, close to the floating tab bar's.
    static let mapPanelRadius: CGFloat = 28
    /// The panel's distance from the screen's sides, and its greatest width on a wide map.
    static let mapPanelMargin: CGFloat = 8
    static let mapPanelMaxWidth: CGFloat = 420
    /// The panel's column on a wide map: its greatest width and its margins.
    static let mapPanelColumnWidth: CGFloat = mapPanelMaxWidth + 2 * mapPanelMargin
    /// Between two pages of a spot that holds several, and how much of the neighbour's edge shows beside the page.
    static let mapPanelPageSpacing: CGFloat = 8
    static let mapPanelPagePeek: CGFloat = 24
    /// How far past its own bounds the row of pages may draw where nothing cuts it: further than any screen reaches.
    static let mapPanelOverdraw: CGFloat = 4_000
    /// The grabber on the panel's top edge.
    static let mapPanelGrabberWidth: CGFloat = 36
    static let mapPanelGrabberHeight: CGFloat = 5
    /// How far a drag must travel before the panel reads it as one, and how far to pull it up, fold it or send it
    /// away.
    static let mapPanelDragSlop: CGFloat = 12
    static let mapPanelDragThreshold: CGFloat = 40
    /// The share of the finger's travel the panel follows where the drag leads nowhere at once.
    static let mapPanelDragResistance: CGFloat = 0.2
    /// The sport mark heading the panel.
    static let mapPanelMarkSize: CGFloat = 44
    /// The short how-full meter beside the spots.
    static let mapPanelMeterWidth: CGFloat = 48
    /// The close button's circle.
    static let mapPanelCloseSize: CGFloat = 30
    /// From the panel's top edge to the layout box of the floating "+" riding above it (`FloatingButtonLift`); the
    /// drawn circle overhangs its box by about 3 pt, so about 9 pt of air shows.
    static let floatingButtonPanelGap: CGFloat = 12
    /// The room kept free under the top of the map, for the location button the "+" must not ride into, and the
    /// same room beside the map's trailing edge, which the filter's section keeps clear of it.
    static let floatingButtonTopClearance: CGFloat = 64
    static let mapControlsReserve: CGFloat = floatingButtonTopClearance
    /// A panel title wraps to this many lines before it is cut; so do the description and the host's wish once the
    /// panel is pulled up.
    static let mapPanelTitleLines = 2
    static let mapPanelDescriptionLines = 4
    static let mapPanelWishLines = 2
}

nonisolated extension DesignTokens.Opacity {
    /// The grabber, and the ink wash under the panel's chips and its close button: plain fills, since glass on the
    /// panel's glass reads muddy.
    static let mapPanelGrabber: Double = 0.3
    static let mapPanelWash: Double = 0.1
    /// The rule between the panel's summary and its details.
    static let mapPanelRule: Double = 0.12
}

nonisolated extension DesignTokens.Symbols {
    /// The panel's way to the place in Maps.
    static let directions = "arrow.triangle.turn.up.right.diamond"
    /// The step back between the events of one spot; the step on is the app's one chevron.
    static let previous = "chevron.left"
}
