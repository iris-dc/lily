import XCTest

/// The card a conversation carries for what became of a session and the two controls of a confirmed one, mirrored
/// by hand from `AccessibilityIdentifiers+BookingUpdates.swift`, with the conversation's composer, the next
/// session's way to it (`AccessibilityIdentifiers+Session.swift`) and a Coaching card's
/// (`AccessibilityIdentifiers+Coaches.swift`).
enum BookingCardIDs {
    static let updatePrefix = "booking-update-"
    static let directionsPrefix = "booking-directions-"
    static let calendarPrefix = "booking-calendar-"
    static let composer = "chat-composer"
    static let nextSessionMessage = "next-session-message"
    static let coachingChatPrefix = "coaching-chat-"
}

/// What the player's and the coach's walks to a confirmed session's card share.
extension LilyUITestCase {
    /// The conversation on screen carries a confirmed session as a card that names the offer and the place, with
    /// the way there and the calendar standing on it as controls of their own. Answers the card, at rest.
    @MainActor
    func assertTheConversationShowsAConfirmedSessionsCard(offer: String, place: String) -> XCUIElement {
        XCTAssertTrue(app.descendants(matching: .any)[BookingCardIDs.composer].waitForExistence(timeout: 10),
                      "the conversation with the other side opens")
        let card = bookingCardElement(BookingCardIDs.updatePrefix)
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the conversation carries what became of the session as a card")
        for part in ["Session confirmed", offer, place] {
            XCTAssertTrue(card.label.contains(part), "the card says \"\(part)\": \(card.label)")
        }
        let directions = bookingCardElement(BookingCardIDs.directionsPrefix)
        let calendar = bookingCardElement(BookingCardIDs.calendarPrefix)
        XCTAssertTrue(directions.waitForExistence(timeout: 5), "the way there is an element of its own")
        XCTAssertTrue(calendar.waitForExistence(timeout: 5), "and so is the calendar")
        XCTAssertEqual(directions.label, "Directions")
        XCTAssertEqual(calendar.label, "Add to calendar")
        waitUntilHittableAndStill(card)
        XCTAssertTrue(card.frame.contains(directions.frame) && card.frame.contains(calendar.frame),
                      "both stand on the card: \(card.frame), \(directions.frame), \(calendar.frame)")
        XCTAssertTrue(isOnScreenAndHittable(directions) && isOnScreenAndHittable(calendar), "each to be tapped by itself")
        return card
    }

    /// Taps the card's own surface, above the controls that stand along its lower edge.
    @MainActor
    func tapTheSurface(of card: XCUIElement) {
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
    }

    /// The first button of the conversation on screen whose identifier begins with `prefix`: the identifiers end
    /// in the message's id, which the mock mints per run.
    @MainActor
    private func bookingCardElement(_ prefix: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", prefix)).firstMatch
    }
}
