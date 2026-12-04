import CoreGraphics

/// Whether a tap on the events map landed clear of the pins, judged from where the pins stand. MapKit selects a pin
/// from a margin around it and from the title it writes under it, neither of which is in the view tree, and says so
/// only once a double-tap zoom is ruled out, half a second after the tap. A tap clear of both can only be the map's,
/// so the selection may clear at once; one inside them is left to MapKit.
nonisolated enum MapTap {
    /// `anchors` are the points the pins stand on: each pin's bottom centre.
    static func isClearOfPins(_ location: CGPoint, anchors: [CGPoint]) -> Bool {
        !anchors.contains { pinArea(on: $0).contains(location) || titleArea(under: $0).contains(location) }
    }

    /// The pin at its selected size and MapKit's margin around it.
    private static func pinArea(on anchor: CGPoint) -> CGRect {
        let side = DesignTokens.Layout.mapPinSize * DesignTokens.Layout.mapPinSelectedScale
        return CGRect(x: anchor.x - side / 2, y: anchor.y - side, width: side, height: side)
            .insetBy(dx: -DesignTokens.Layout.mapPinTapMargin, dy: -DesignTokens.Layout.mapPinTapMargin)
    }

    /// The room the title may take under the pin.
    private static func titleArea(under anchor: CGPoint) -> CGRect {
        CGRect(x: anchor.x - DesignTokens.Layout.mapPinTitleWidth / 2,
               y: anchor.y,
               width: DesignTokens.Layout.mapPinTitleWidth,
               height: DesignTokens.Layout.mapPinTitleHeight)
    }
}
