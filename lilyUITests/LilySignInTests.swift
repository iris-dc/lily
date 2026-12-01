import XCTest

/// The sign-in sheet and the email form against the mock auth service.
final class LilySignInTests: LilyUITestCase {
    @MainActor
    func testMockAppleSignInFromSheetLandsInApp() {
        tapSignInWithApple()

        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
    }

    /// The popup is held open for the run: it fades after four seconds on its own, which on the runner was before the
    /// test had looked.
    @MainActor
    func testSignInFailureShowsThePopupAboveTheSheet() {
        relaunch(appendingArguments: ["-mock-auth-fail", "-hold-popups"])
        let apple = tapSignInWithApple()

        // The popup combines its children into one element, so match on the label.
        let popup = labelled("You're offline")
        XCTAssertTrue(popup.waitForExistence(timeout: 10), "a failed sign-in must show the shared error popup")
        waitUntilHittableAndStill(popup)
        XCTAssertTrue(popup.isHittable, "the popup must sit above the sheet, not behind it")
        XCTAssertTrue(apple.exists, "the sheet stays open after a failed sign-in")
    }

    @MainActor
    func testSignInFromProfileDismissesTheSheet() {
        relaunchAsGuest()
        openProfileSheet()
        let apple = tapSignInWithApple()

        XCTAssertTrue(apple.waitForNonExistence(timeout: 10), "the sheet must close once the guest is signed in")
        XCTAssertTrue(app.staticTexts["apple@example.com"].waitForExistence(timeout: 5), "Profile shows the account")
    }

    /// A guest's corner glyph on Explore opens the profile sheet with the sign-in prompt.
    @MainActor
    func testGuestCornerOnExploreOpensTheProfileSheetWithSignIn() {
        relaunchAsGuest()
        openProfileSheet()

        XCTAssertTrue(app.staticTexts["You're browsing as a guest"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Sign in"].exists, "the guest sheet leads with sign-in")
    }

    /// With `-mock-auth-confirm` the mock behaves like the pool: sign-up asks for the emailed code (123456 here), and
    /// confirming it signs the new user in. The step's fields, buttons and copy are what this walks through.
    @MainActor
    func testEmailSignUpConfirmsWithTheCodeAndLandsInApp() {
        relaunch(appending: "-mock-auth-confirm")
        openEmailForm()

        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter("jane.doe@example.com", into: app.textFields["auth-email"])
        let grownTitleY = app.staticTexts["Create your account"].frame.minY
        enter("long-enough", into: app.secureTextFields["auth-password"])
        app.buttons["auth-submit"].tap()

        let codeTitle = app.staticTexts["Check your email"]
        XCTAssertTrue(codeTitle.waitForExistence(timeout: 10), "sign-up must lead to the code step")
        XCTAssertTrue(waitForKeyboardFocus(app.textFields["auth-confirmation-code"]), "the code field takes the focus")
        sleep(1)
        XCTAssertEqual(codeTitle.frame.minY, grownTitleY, accuracy: 1, "the sheet stays large through the code step")
        XCTAssertTrue(app.staticTexts["We sent a code to jane.doe@example.com"].exists)
        XCTAssertTrue(app.buttons["auth-resend-code"].exists)
        XCTAssertEqual(app.buttons["auth-mode-toggle"].label, "Back to sign in")
        let code = app.textFields["auth-confirmation-code"]
        XCTAssertTrue(code.exists)
        XCTAssertFalse(app.buttons["auth-submit"].isEnabled, "Confirm waits for a complete code")
        attachScreenshot(named: "confirm-code")

        enter("123456", into: code)
        assertBecomesEnabled(app.buttons["auth-submit"], "a complete code enables Confirm")
        app.buttons["auth-submit"].tap()

        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10), "a confirmed sign-up must sign the user in")
    }

    /// The sign-up form carries the agreement footnote (owner decision 2026-11-08: agreement is by use, the app
    /// never prompts to accept terms), and its two names open the in-app documents as sheets over the form.
    @MainActor
    func testSignUpShowsTheAgreementFootnoteWithWorkingLinks() {
        openEmailForm()
        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))

        let footnote = app.staticTexts["auth-agreement"]
        XCTAssertTrue(footnote.waitForExistence(timeout: 5), "the sign-up form carries the agreement footnote")
        XCTAssertTrue(footnote.label.contains("Terms of use") && footnote.label.contains("Privacy policy"),
                      "the sentence names both documents")
        attachScreenshot(named: "signup-agreement")

        let termsLink = app.links["Terms of use"]
        XCTAssertTrue(termsLink.waitForExistence(timeout: 5), "the document names are tappable links")
        termsLink.tap()
        XCTAssertTrue(app.otherElements["settings-terms-of-use"].waitForExistence(timeout: 5), "the terms open in the app")
        app.buttons["legal-close"].tap()
        XCTAssertTrue(footnote.waitForExistence(timeout: 5), "Close returns to the form")
    }
}

/// The sheet's layout: a bar with Close over the title, the email form's title where the sheet's is, and the landing left
/// as it was once the sheet goes.
extension LilySignInTests {
    @objc @MainActor
    func testTheCloseButtonDismissesTheSheet() {
        openSignInSheet()
        let close = app.buttons["sign-in-close"]
        XCTAssertTrue(close.waitForExistence(timeout: 5), "the sheet's bar carries Close")
        close.tap()
        XCTAssertTrue(app.buttons["Continue with Apple"].waitForNonExistence(timeout: 5), "Close takes the sheet away")
        XCTAssertTrue(app.buttons["Sign in"].waitForExistence(timeout: 5), "the landing is back")
    }

    /// The form's title sits where the sheet's did, and stays there: with the bar on the form alone it sat a bar lower
    /// and dropped another 16 pt half a second after the push.
    @objc @MainActor
    func testTheEmailFormKeepsTheTitleWhereTheSheetHadIt() {
        openSignInSheet()
        let sheetSubtitle = app.staticTexts["Sign in to create events, join and chat."]
        XCTAssertTrue(sheetSubtitle.waitForExistence(timeout: 5))
        let sheetY = sheetSubtitle.frame.minY
        app.buttons["Continue with Email"].tap()
        let formSubtitle = app.staticTexts["Use your email and a password."]
        XCTAssertTrue(formSubtitle.waitForExistence(timeout: 5))
        let pushedY = formSubtitle.frame.minY
        sleep(1)
        XCTAssertEqual(pushedY, sheetY, accuracy: 1, "the form's title block starts where the sheet's did")
        XCTAssertEqual(formSubtitle.frame.minY, pushedY, accuracy: 0.5, "nothing moves after the push")
    }

    /// Back from the form with the keyboard up, the providers sit where they sat before: the keyboard pushes the sheet
    /// up and extends it to the screen's bottom behind it, and buttons centred in that height used to jump to their
    /// places when the keyboard went.
    @objc @MainActor
    func testTheProvidersKeepTheirPlacesAfterTheKeyboardAndTheWayBack() {
        openSignInSheet()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5))
        let restY = apple.frame.minY
        app.buttons["Continue with Email"].tap()
        let email = app.textFields["auth-email"]
        XCTAssertTrue(email.waitForExistence(timeout: 5))
        email.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the field brings the keyboard")
        app.buttons["auth-back"].tap()
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "back to the providers")
        sleep(1)
        XCTAssertEqual(apple.frame.minY, restY, accuracy: 1, "the buttons are where they were, with nothing to jump to")
    }

    /// The sheet's keyboard is the window's: it used to shrink the landing's pages under the sheet, and the pager came
    /// back caught between two slides once the sheet was swiped away with the keyboard up.
    @objc @MainActor
    func testTheLandingKeepsItsSlideAfterTheKeyboardAndTheSheetsDismissal() {
        let pager = app.scrollViews["intro-pager"]
        XCTAssertTrue(pager.waitForExistence(timeout: 5))
        pager.swipeUp()
        let headline = app.staticTexts["Join a group"]
        XCTAssertTrue(headline.waitForExistence(timeout: 5), "the second slide is up")
        sleep(1)
        let before = headline.frame
        openEmailForm()
        app.textFields["auth-email"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the field brings the keyboard")
        let grabber = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        let bottom = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98))
        grabber.press(forDuration: 0.1, thenDragTo: bottom, withVelocity: .default, thenHoldForDuration: 0)
        XCTAssertTrue(app.textFields["auth-email"].waitForNonExistence(timeout: 5), "the swipe takes the sheet away")
        sleep(1)
        XCTAssertTrue(headline.exists, "the landing shows the slide it showed before")
        XCTAssertEqual(headline.frame.minY, before.minY, accuracy: 1, "the slide sits where it sat, not between pages")
    }

    /// A tap on a field grows the sheet to its large detent and then brings the keyboard, so the keyboard never pushes
    /// the sheet; the focus moving between the fields then moves nothing, though the keyboard's bar (the password
    /// manager's suggestions, on both fields) is dropped and rebuilt at every change. With a half sheet pushed by the
    /// keyboard, that rebuild dipped the sheet about 18 pt and eased it back on every change of focus.
    @objc @MainActor
    func testTheSheetGrowsOnceForTheKeyboardAndStaysThroughTheFocusChanges() {
        openEmailForm()
        let title = app.staticTexts["Welcome back"]
        let atRest = title.frame.minY
        let email = app.textFields["auth-email"]
        email.tap()
        XCTAssertTrue(waitForKeyboardFocus(email))
        sleep(1)
        let grown = title.frame.minY
        XCTAssertLessThan(grown, atRest - 250, "the sheet grows to the large detent for the keyboard")

        let password = app.secureTextFields["auth-password"]
        password.tap()
        XCTAssertTrue(waitForKeyboardFocus(password))
        let toPassword = sampleTitleRows(title)
        XCTAssertTrue(isStill(toPassword, at: grown), "the title stays through the focus moving to the password: \(toPassword)")

        email.tap()
        XCTAssertTrue(waitForKeyboardFocus(email))
        let toEmail = sampleTitleRows(title)
        XCTAssertTrue(isStill(toEmail, at: grown), "the title stays through the focus moving back: \(toEmail)")
    }

    /// The title's top edge about every 50 ms for a second, from the first sample on.
    @MainActor
    private func sampleTitleRows(_ title: XCUIElement) -> [CGFloat] {
        let deadline = Date().addingTimeInterval(1)
        var rows: [CGFloat] = []
        while Date() < deadline {
            rows.append(title.frame.minY)
            usleep(50_000)
        }
        return rows
    }

    private func isStill(_ rows: [CGFloat], at row: CGFloat) -> Bool {
        rows.allSatisfy { abs($0 - row) <= 1 }
    }
}

/// The interests page: with `-mock-interests` a new account's profile has never said what it is into, as on the
/// backend, so signing in raises the page over the shell.
extension LilySignInTests {
    /// Continue waits for a pick, the page closes on the answer and stays closed, and Profile's card names the choice.
    @MainActor
    func testANewAccountPicksItsInterestsAndFindsThemOnProfile() {
        relaunch(appending: "-mock-interests")
        let apple = tapSignInWithApple()
        XCTAssertTrue(apple.waitForNonExistence(timeout: 10), "the sign-in sheet closes first")

        let question = app.staticTexts["What are you into?"]
        XCTAssertTrue(question.waitForExistence(timeout: 10), "an account never asked sees the page after signing in")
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
        let apple = tapSignInWithApple()
        XCTAssertTrue(apple.waitForNonExistence(timeout: 10), "the sign-in sheet closes first")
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
}
