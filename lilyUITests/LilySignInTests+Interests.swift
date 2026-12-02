import XCTest

/// The interests page: with `-mock-interests` a mock profile has never said what it is into, as on the backend, so
/// registering raises the page over the shell; an account that existed and signs in is not asked.
extension LilySignInTests {
    /// Registers a new account through the email form (the mock pool asks for no code) and waits for the sheet to go.
    @MainActor
    private func registerWithEmail() {
        openEmailForm()
        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter("jane.doe@example.com", into: app.textFields["auth-email"])
        enter("long-enough", into: app.secureTextFields["auth-password"])
        let submit = app.buttons["auth-submit"]
        submit.tap()
        XCTAssertTrue(submit.waitForNonExistence(timeout: 10), "the sign-in sheet closes first")
    }

    /// Continue waits for a pick, the page closes on the answer and stays closed, and Profile's card names the choice.
    @MainActor
    func testANewAccountPicksItsInterestsAndFindsThemOnProfile() {
        relaunch(appending: "-mock-interests")
        registerWithEmail()

        let question = app.staticTexts["What are you into?"]
        XCTAssertTrue(question.waitForExistence(timeout: 10), "a new account sees the page after registering")
        let proceed = app.buttons["interests-continue"]
        XCTAssertTrue(proceed.waitForExistence(timeout: 5))
        XCTAssertFalse(proceed.isEnabled, "nothing to continue with until a sport is picked")
        XCTAssertTrue(app.buttons["profile-corner"].waitForNonExistence(timeout: 2), "the shell is out of reach under the page")

        app.buttons["interest-padel"].tap()
        app.buttons["interest-football"].tap()
        assertBecomesEnabled(proceed, "a pick enables Continue")
        proceed.tap()

        XCTAssertTrue(question.waitForNonExistence(timeout: 10), "the page closes on the answer")
        openProfileSheet()
        let card = app.buttons["profile-interests"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil(card, holds: "label CONTAINS %@ AND label CONTAINS %@", "Football", "Padel"),
                      "the card names the picked sports: \(card.label)")
        closeProfileSheet()
        XCTAssertFalse(question.waitForExistence(timeout: 2), "the page is not raised again in the session")
    }

    /// Skip is an answer too: the page closes, Profile's card nudges, and its editor saves a changed choice only.
    @MainActor
    func testSkippingTheInterestsPageLeavesThemToProfile() {
        relaunch(appending: "-mock-interests")
        registerWithEmail()
        let skip = app.buttons["interests-skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 10))
        skip.tap()
        XCTAssertTrue(skip.waitForNonExistence(timeout: 10), "the page closes on Skip")

        openProfileSheet()
        let card = app.buttons["profile-interests"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil(card, holds: "label CONTAINS %@", "Pick the sports you are into"),
                      "the card nudges while nothing is chosen: \(card.label)")
        card.tap()
        XCTAssertTrue(app.navigationBars["Interests"].waitForExistence(timeout: 5))
        let save = app.buttons["profile-interests-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "nothing to save until the choice changed")
        app.buttons["interest-tennis"].tap()
        assertBecomesEnabled(save, "a pick enables Save")
        save.tap()

        XCTAssertTrue(app.navigationBars["Interests"].waitForNonExistence(timeout: 10), "the sheet closes on the answer")
        XCTAssertTrue(waitUntil(card, holds: "label CONTAINS %@", "Tennis"), "the card names the sport: \(card.label)")
    }

    /// An account that existed is not asked, though its profile holds no answer: it lands in the shell, and Profile's
    /// card is where it may say.
    @MainActor
    func testAnAccountThatExistedIsNotAskedItsInterests() {
        relaunch(appending: "-mock-interests")
        let apple = tapSignInWithApple()
        XCTAssertTrue(apple.waitForNonExistence(timeout: 10), "the sign-in sheet closes first")

        XCTAssertTrue(app.buttons["profile-corner"].waitForExistence(timeout: 10), "the shell is what follows the sign-in")
        XCTAssertFalse(app.buttons["interests-continue"].waitForExistence(timeout: 3), "no page for an account that existed")
        openProfileSheet()
        let card = app.buttons["profile-interests"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(waitUntil(card, holds: "label CONTAINS %@", "Pick the sports you are into"),
                      "the card nudges while nothing is chosen: \(card.label)")
    }
}
