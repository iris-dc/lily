import XCTest

/// My sessions as the booking walks and the sessions' walks both reach it: the pane, and a booking's card and
/// its cancel in one of the agenda's sections.
extension LilyUITestCase {
    /// Opens the Coaches tab on My sessions. The pane's title counts what waits for the caller's answer once
    /// their bookings are read ("My sessions · 1"), so the segment is found by the pane, not by one label.
    @MainActor
    func openMySessions() {
        openCoachesTab()
        showCoachPane(.mySessions)
    }

    /// The card of the session with `coach` in one of the agenda's sections: the part of it that opens the session.
    @MainActor
    func session(with coach: String, in section: String) -> XCUIElement {
        let cards = NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", CoachBookingIDs.openPrefix, coach)
        return app.descendants(matching: .any)[section].buttons.matching(cards).firstMatch
    }

    /// The card of the session with `coach` among the ones called off, whose section is opened by its heading
    /// first: it stands folded until then.
    @MainActor
    func calledOffSession(with coach: String) -> XCUIElement {
        openSessionsFold(SessionFoldIDs.calledOff)
        return session(with: coach, in: CoachBookingIDs.calledOff)
    }

    /// The cancel of the booking whose card `session` is: the two carry the booking's id.
    @MainActor
    func cancelButton(of session: XCUIElement) -> XCUIElement {
        let id = session.identifier.replacingOccurrences(of: CoachBookingIDs.openPrefix, with: "")
        return app.buttons[CoachBookingIDs.cancelPrefix + id]
    }
}
