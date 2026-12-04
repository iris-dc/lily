import CoreGraphics

/// Which pin a tap on the Explore map is for, judged from where the pins stand: the map answers every tap itself,
/// as the finger lifts (`MapTapGesture`), where MapKit would answer half a second later, once a double-tap zoom is
/// ruled out. A pin takes a tap on itself, on the title MapKit writes under it and in a margin around it, as it does for
/// MapKit; the title is not in the view tree, so its room is reckoned from its length. Where pins crowd, a tap on a
/// pin's body counts before one on a title, and a title before a margin; of equals the nearest pin wins.
/// Anywhere else is bare map.
nonisolated enum MapTap {
    /// A pin as the map draws it: the stack it stands for, the point it stands on (its bottom centre) and how many
    /// characters its title has.
    struct Pin: Equatable {
        let id: EventMapStack.ID
        let anchor: CGPoint
        let titleLength: Int
    }

    /// The pin the tap is for; `nil` for bare map.
    static func pin(at location: CGPoint, pins: [Pin]) -> EventMapStack.ID? {
        pins.compactMap { pin in rank(of: location, on: pin).map { (pin: pin, rank: $0) } }
            .min { first, second in
                if first.rank != second.rank { return first.rank < second.rank }
                return distance(from: location, to: first.pin) < distance(from: location, to: second.pin)
            }?
            .pin.id
    }

    /// How directly the tap is on the pin: its body, its title, the margin around it; `nil` when it is on none.
    private static func rank(of location: CGPoint, on pin: Pin) -> Int? {
        let body = body(of: pin)
        if body.contains(location) { return 0 }
        if titleArea(of: pin).contains(location) { return 1 }
        let margin = DesignTokens.Layout.mapPinTapMargin
        return body.insetBy(dx: -margin, dy: -margin).contains(location) ? 2 : nil
    }

    private static func center(of pin: Pin) -> CGPoint {
        CGPoint(x: pin.anchor.x, y: pin.anchor.y - DesignTokens.Layout.mapPinSize / 2)
    }

    private static func distance(from location: CGPoint, to pin: Pin) -> CGFloat {
        let center = center(of: pin)
        return hypot(location.x - center.x, location.y - center.y)
    }

    /// The pin at its selected size, which it grows to about its centre.
    private static func body(of pin: Pin) -> CGRect {
        let side = DesignTokens.Layout.mapPinSize * DesignTokens.Layout.mapPinSelectedScale
        let center = center(of: pin)
        return CGRect(x: center.x - side / 2, y: center.y - side / 2, width: side, height: side)
    }

    /// The room the title takes under the pin: as wide as its characters up to the width MapKit wraps at, and two
    /// lines tall once it is long enough to wrap.
    private static func titleArea(of pin: Pin) -> CGRect {
        let layout = DesignTokens.Layout.self
        let width = min(CGFloat(pin.titleLength) * layout.mapPinTitleCharacterWidth + layout.mapPinTitlePadding,
                        layout.mapPinTitleMaxWidth)
        let height = pin.titleLength > layout.mapPinTitleWrapLength ? layout.mapPinTitleTwoLineHeight : layout.mapPinTitleHeight
        return CGRect(x: pin.anchor.x - width / 2, y: pin.anchor.y, width: width, height: height)
    }
}
