import XCTest

/// A card's control as a walk measures it. Its accessibility frame is its tap room, a full control round a
/// capsule that is lower than one; what a walk says of the capsule or the circle as drawn it reads from the
/// label inside the control, which has the drawn frame.
extension LilyUITestCase {
    /// The frame `control` is drawn in: its capsule or its circle, without the room round it.
    @MainActor
    func drawnFrame(ofCardControl control: XCUIElement) -> CGRect {
        let labelled = NSPredicate(format: "label == %@", control.label)
        let drawn = control.children(matching: .any).matching(labelled).firstMatch
        XCTAssertTrue(drawn.exists, "\(control.identifier) carries its label inside its room")
        return drawn.frame
    }

    /// Taps `distance` over what `control` draws, at its middle: beside the capsule and inside its room.
    @MainActor
    func tapJustOver(cardControl control: XCUIElement, by distance: CGFloat) {
        let drawn = drawnFrame(ofCardControl: control)
        let point = CGVector(dx: drawn.midX, dy: drawn.minY - distance)
        app.coordinate(withNormalizedOffset: .zero).withOffset(point).tap()
    }
}
