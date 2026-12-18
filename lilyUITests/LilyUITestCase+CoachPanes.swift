import XCTest

/// The panes of the Coaches root, each by the name its title in the picker begins with (`CoachesSegment.title`).
enum CoachPane: String {
    case find = "Find"
    case mySessions = "My sessions"
    case coaching = "Coaching"

    /// The pane's title while `count` things wait on it for the caller's answer: the name alone for none, else
    /// the name, the caption's dot and the number ("My sessions · 1").
    func title(counting count: Int) -> String {
        count >= 1 ? rawValue + Self.countSeparator + String(count) : rawValue
    }

    /// What stands between a pane's name and its count (`AppBranding.Events.captionSeparator`).
    static let countSeparator = " · "
}

/// How every class finds a pane of the Coaches root. A pane's title carries the number of things that wait on it
/// ("My sessions · 1" for a new time a coach proposed, "Coaching · 3" for requests and new times of clients), and
/// that number arrives with the lists and goes with each answer, so a pane is never looked up by one exact label.
extension LilyUITestCase {
    /// The Coaches root's picker.
    @MainActor
    var coachPanes: XCUIElement { app.segmentedControls[CoachBookingIDs.segment] }

    /// The segment of `pane` in the picker, whatever its title counts: the one titled by the pane's name alone or
    /// by its name and a count after the dot.
    @MainActor
    func coachPane(_ pane: CoachPane) -> XCUIElement {
        let counted = pane.rawValue + CoachPane.countSeparator
        let titled = NSPredicate(format: "label == %@ OR label BEGINSWITH %@", pane.rawValue, counted)
        return coachPanes.buttons.matching(titled).firstMatch
    }

    /// Shows `pane`: waits for the picker and for the pane to be offered, then taps its segment.
    @MainActor
    func showCoachPane(_ pane: CoachPane) {
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "the root offers its panes")
        let segment = coachPane(pane)
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "\(pane.rawValue) is offered")
        segment.tap()
    }

    /// Waits until `pane` is the one the picker shows.
    @MainActor
    func assertCoachPaneIsShown(_ pane: CoachPane, _ message: String) {
        XCTAssertTrue(waitUntil(coachPane(pane), holds: "isSelected == true", timeout: 10), message)
    }

    /// Waits until the title of `pane` counts exactly `count` things that wait for the caller's answer; none is
    /// the pane's name alone.
    @MainActor
    func assertCoachPane(_ pane: CoachPane, counts count: Int, _ message: String) {
        let segment = coachPane(pane)
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "\(pane.rawValue) is offered")
        let title = pane.title(counting: count)
        XCTAssertTrue(waitUntil(segment, holds: "label == %@", title, timeout: 10), "\(message): \(segment.label)")
    }

    /// Signs in as the mock coach and shows the Coaching pane. The pane's title carries the number of things
    /// that wait for the coach's answer once they are read ("Coaching · 4"), so the segment is found by the pane.
    @MainActor
    func openCoaching() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openCoachesTab()
        showCoachPane(.coaching)
        XCTAssertTrue(app.descendants(matching: .any)[CoachingIDs.requests].waitForExistence(timeout: 10),
                      "the pane opens on what is to answer")
    }
}
