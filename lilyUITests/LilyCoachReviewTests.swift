import XCTest

/// The review sheet's and the booking notices' identifiers, mirrored by hand from
/// `AccessibilityIdentifiers+Coaches.swift`.
enum CoachReviewIDs {
    static let text = "coach-review-text"
    static let post = "coach-review-post"
    static let notNow = "coach-review-not-now"
    static let punctual = "coach-review-tag-punctual"
    static let write = "coach-write-review"
    static let report = "coach-review-report"
    static let requestCardPrefix = "booking-request-"
    static let coachingChatPrefix = "coaching-chat-"
    /// The mock coach's inbox notice of Piotr's request (`MockInboxFixtures`).
    static let requestNotice = "inbox-item-01J8MOCKNA0000000000000004"

    static func star(_ stars: Int) -> String { "coach-review-star-\(stars)" }
}

/// Reviews and booking notices against the mock world: the prompt of a finished session (`-mock-review-prompt`),
/// the two other ways to the same sheet, a review's report, and, as the mock coach (`-mock-coach`), a request's
/// card in the inbox and in the conversation, each opening the session's own page.
final class LilyCoachReviewTests: LilyUITestCase {
    private static let question = "How was your session with Marta Kowalska?"
    private static let words = "On time and to the point."

    /// The shell asks about the finished session once; "Rate", on the session's card under "Past", opens the
    /// same sheet, and a review posted there shows on the coach's page, which then offers no other.
    @MainActor
    func testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage() {
        relaunch(appending: "-mock-review-prompt")
        tapSignInWithApple()
        let star = app.buttons[CoachReviewIDs.star(1)]
        XCTAssertTrue(star.waitForExistence(timeout: 20), "the shell asks about the finished session")
        XCTAssertTrue(labelled(Self.question).exists, "naming the coach")
        XCTAssertFalse(app.buttons[CoachReviewIDs.post].exists, "nothing to post before a star is chosen")
        app.buttons[CoachReviewIDs.notNow].tap()
        XCTAssertTrue(star.waitForNonExistence(timeout: 5), "Not now closes it")

        openCoachesTab()
        showCoachPane(.mySessions)
        openSessionsFold(SessionFoldIDs.past)
        let rate = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachBookingIDs.ratePrefix)).firstMatch
        XCTAssertTrue(rate.waitForExistence(timeout: 10), "the finished session offers Rate")
        XCTAssertFalse(star.exists, "a session asked about is not asked about again")
        scrollUntilHittable(rate, maxSwipes: 6)
        rate.tap()
        XCTAssertTrue(star.waitForExistence(timeout: 5), "Rate opens the sheet the prompt showed")

        app.buttons[CoachReviewIDs.star(4)].tap()
        let post = app.buttons[CoachReviewIDs.post]
        XCTAssertTrue(post.waitForExistence(timeout: 5), "a star grows the sheet to the form")
        app.buttons[CoachReviewIDs.punctual].tap()
        enter(Self.words, into: reviewText)
        XCTAssertTrue(app.keyboards.firstMatch.exists, "the text is being typed")
        XCTAssertTrue(waitUntil(post, holds: "isHittable == true"), "the keyboard lifts the submit into view")
        XCTAssertLessThan(post.frame.maxY, app.keyboards.firstMatch.frame.minY + 1, "above the keyboard, not under it")
        post.tap()
        XCTAssertTrue(star.waitForNonExistence(timeout: 10), "a posted review closes the sheet")
        XCTAssertTrue(rate.waitForNonExistence(timeout: 10), "a rated session offers no Rate")

        scrollUntilHittable(coachPanes, direction: .down, maxSwipes: 4)
        showCoachPane(.find)
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
        dragUpUntilExists(labelled(Self.words), maxDrags: 10)
        XCTAssertFalse(app.buttons[CoachReviewIDs.write].exists, "with no session left to review the page offers none")
    }

    /// "Write a review" on the coach's page opens the sheet "Rate" opens, and a review's menu offers its report.
    @MainActor
    func testWriteAReviewOpensTheSheetAndAReviewCanBeReported() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
        let write = app.buttons[CoachReviewIDs.write]
        dragUpUntilExists(write, maxDrags: 10)
        dragToMiddle(write)
        write.tap()
        let star = app.buttons[CoachReviewIDs.star(1)]
        XCTAssertTrue(star.waitForExistence(timeout: 5), "Write a review opens the review sheet")
        XCTAssertTrue(labelled(Self.question).exists, "for the session with this coach")
        app.buttons[CoachReviewIDs.notNow].tap()
        XCTAssertTrue(star.waitForNonExistence(timeout: 5), "Not now closes it")
        XCTAssertTrue(write.waitForExistence(timeout: 5), "a session not reviewed can still be")

        let card = app.descendants(matching: .any)[CoachIDs.martaFirstReview]
        dragUpUntilExists(card, maxDrags: 6)
        dragToMiddle(card)
        let report = app.buttons[CoachReviewIDs.report]
        openContextMenu(on: card, until: report)
        report.tap()
        XCTAssertTrue(app.navigationBars["Report review"].waitForExistence(timeout: 5), "the report flow opens for the review")
    }

    /// A coach's inbox card of a request opens the session's own page, where the request is answered, over the
    /// Coaching pane; the conversation with the booker carries the request as a card, which leads to that page
    /// too.
    @MainActor
    func testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest() {
        relaunch(appending: "-mock-coach")
        tapSignInWithApple()
        openInbox()
        let notice = app.buttons[CoachReviewIDs.requestNotice]
        tapAfterScrolling(notice, "the inbox holds the request's notice", direction: .down)
        assertTheRequestsSessionIsOpen("the notice opens the session it speaks of")
        XCTAssertTrue(labelled("Second session, still the serve").exists, "with the note that came with the request")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(coachPanes.waitForExistence(timeout: 10), "Back leads to the Coaches tab's root")
        assertCoachPaneIsShown(.coaching, "with Coaching showing")
        let requests = app.descendants(matching: .any)[CoachingIDs.requests]
        XCTAssertTrue(requests.waitForExistence(timeout: 10), "where the request waits for its answer")

        let chat = app.buttons[CoachReviewIDs.coachingChatPrefix + CoachingIDs.piotrRequest]
        scrollUntilHittable(chat, maxSwipes: 4)
        chat.tap()
        let cards = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", CoachReviewIDs.requestCardPrefix))
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 10), "the conversation carries the request as a card")
        let homeTab = app.tabBars.buttons["Home"]
        XCTAssertTrue(homeTab.waitForNonExistence(timeout: 5), "the conversation covers the tab bar")
        let newest = cards.element(boundBy: cards.count - 1)
        XCTAssertTrue(newest.label.contains("Piotr asks for Lesson"), "saying who asked for what: \(newest.label)")
        XCTAssertTrue(newest.label.contains("Second session, still the serve"), "with the note: \(newest.label)")
        scrollUntilHittable(newest, maxSwipes: 4)
        newest.tap()
        assertTheRequestsSessionIsOpen("the card leads to the session it speaks of")
        // The conversation was opened from the Coaching pane: the landing must leave it behind with its hold on
        // the tab bar, so the root under the session comes back with one.
        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForNonExistence(timeout: 5),
                      "the conversation is left behind")
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(requests.waitForExistence(timeout: 10), "Back leads to the Coaching pane")
        assertCoachPaneIsShown(.coaching, "which is still the one the picker shows")
        XCTAssertTrue(homeTab.waitForExistence(timeout: 5), "and the tab bar is back")
        XCTAssertTrue(waitUntil(homeTab, holds: "isHittable == true"), "whole, with its other tabs to tap")
        homeTab.tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 5), "which lead where they say")
    }

    /// The session's page of the request, as its coach sees it: titled, with the two answers.
    @MainActor
    private func assertTheRequestsSessionIsOpen(_ message: String) {
        XCTAssertTrue(app.navigationBars["Session"].waitForExistence(timeout: 10), message)
        XCTAssertTrue(app.buttons[SessionPageIDs.approve].waitForExistence(timeout: 10), "where the coach answers it")
        XCTAssertTrue(app.buttons[SessionPageIDs.decline].exists, "either way")
    }

    /// The review's text, which a growing field exposes as a text view.
    @MainActor
    private var reviewText: XCUIElement {
        let view = app.textViews[CoachReviewIDs.text]
        return view.waitForExistence(timeout: 2) ? view : app.textFields[CoachReviewIDs.text]
    }
}
