import XCTest

/// The password reset on the email form, against the mock pool: any address resets with the code the mock mails.
extension LilySignInTests {
    /// Opens the email form, types `address` and asks for the reset; returns on the reset step with its code focused.
    @MainActor
    private func openResetStep(for address: String) {
        openEmailForm()
        enter(address, into: app.textFields[AuthIDs.email])
        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "the sign-in step offers the reset")
        forgot.tap()
        XCTAssertTrue(app.staticTexts["Reset your password"].waitForExistence(timeout: 10),
                      "Forgot password? leads to the reset step")
        XCTAssertTrue(waitForKeyboardFocus(app.textFields[AuthIDs.code]), "the code field takes the focus")
    }

    /// "Forgot password?" asks for a code for the address typed, and the step that follows takes the code and the new
    /// password on one page, the confirmation step's sibling; setting the password signs the user in.
    @objc @MainActor
    func testAForgottenPasswordIsResetWithTheCodeAndSignsIn() {
        let address = "jane.doe@example.com"
        openResetStep(for: address)

        XCTAssertTrue(app.staticTexts["If \(address) has an account, we sent it a code."].exists,
                      "the step says what was mailed")
        let code = app.textFields[AuthIDs.code]
        let password = app.secureTextFields[AuthIDs.password]
        let submit = app.buttons[AuthIDs.submit]
        XCTAssertTrue(password.exists, "the new password is asked for under the code")
        XCTAssertFalse(app.textFields[AuthIDs.email].exists, "the address is the one the code went to")
        XCTAssertFalse(app.buttons[AuthIDs.forgotPassword].exists, "the reset is asked for from sign-in alone")
        XCTAssertEqual(submit.label, "Set new password")
        XCTAssertFalse(submit.isEnabled, "the submit waits for the code and a password")
        let resend = app.buttons[AuthIDs.resend]
        let backToSignIn = app.buttons[AuthIDs.toggle]
        XCTAssertTrue(resend.label.hasPrefix("Resend code in "), "a code was mailed a moment ago: \(resend.label)")
        XCTAssertFalse(resend.isEnabled, "so the next one waits, and says for how long")
        XCTAssertEqual(backToSignIn.label, "Back to sign in")
        XCTAssertEqual(backToSignIn.frame.minY, resend.frame.maxY, accuracy: 1, "the two text actions stack as one group")
        XCTAssertTrue(app.staticTexts[AuthIDs.codeHelp].exists, "the step says what to do when no code comes")
        attachScreenshot(named: "reset-step")

        enter(AuthIDs.mailedCode, into: code)
        enter("brand-new-password", into: password)
        assertBecomesEnabled(submit, "a whole code and a password of the length enable the submit")
        submit.tap()

        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10), "the reset signs the user in")
    }

    /// A code the pool refuses shows the shared popup and keeps the step with what was typed: one that does not
    /// match, then one past its time, then the mailed one, which still sets the password. The popups are held open
    /// for the run; each refusal replaces the one before.
    @objc @MainActor
    func testARefusedResetCodeShowsThePopupAndKeepsTheStep() {
        relaunch(appending: "-hold-popups")
        openResetStep(for: "jane.doe@example.com")
        let title = app.staticTexts["Reset your password"]
        let code = app.textFields[AuthIDs.code]
        let submit = app.buttons[AuthIDs.submit]

        enter("111111", into: code)
        enter("brand-new-password", into: app.secureTextFields[AuthIDs.password])
        assertBecomesEnabled(submit)
        submit.tap()
        XCTAssertTrue(labelled("That code didn't match").waitForExistence(timeout: 10), "a wrong code shows the popup")
        XCTAssertTrue(title.exists, "and the step stays")
        XCTAssertEqual(code.value as? String, "111111", "with the code as typed")

        replaceText(in: code, with: AuthIDs.expiredCode)
        assertBecomesEnabled(submit, "the same fields can be sent again")
        submit.tap()
        XCTAssertTrue(labelled("That code has expired").waitForExistence(timeout: 10), "an expired code says so")
        XCTAssertTrue(title.exists, "and the step stays for a new code")

        replaceText(in: code, with: AuthIDs.mailedCode)
        assertBecomesEnabled(submit)
        submit.tap()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10), "the mailed code still sets the password")
    }

    /// The action is never disabled for want of an address: the popup says what is missing and nothing changes.
    @objc @MainActor
    func testForgotPasswordWithoutAnAddressSaysSoAndStaysOnSignIn() {
        relaunch(appending: "-hold-popups")
        openEmailForm()
        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "the sign-in step offers the reset")
        XCTAssertEqual(forgot.label, "Forgot password?")
        XCTAssertTrue(forgot.isEnabled, "with no address typed too")
        forgot.tap()

        XCTAssertTrue(labelled("Enter your email first").waitForExistence(timeout: 10), "the popup says what is missing")
        XCTAssertTrue(app.textFields[AuthIDs.email].exists, "the form stays on sign-in")
        XCTAssertFalse(app.textFields[AuthIDs.code].exists, "and no code step opens")
    }

    /// "Forgot password?" stands trailing on the rule's line under the password and costs the step no row: its
    /// words are on that line, right of the rule and as high as it; its tap room is a full control's and reaches
    /// over and under the line by less than the gaps there; and a tap under the words, inside the room, is the
    /// action's. Read with the sheet whole, where it is drawn at its own size.
    @objc @MainActor
    func testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn() {
        relaunch(appending: "-hold-popups")
        openEmailForm()
        let email = app.textFields[AuthIDs.email]
        email.tap()
        XCTAssertTrue(waitForKeyboardFocus(email), "the sheet is whole once a field has the focus")
        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "the sign-in step offers the reset")
        XCTAssertTrue(waitUntilStill(forgot), "the sheet has grown")
        let rule = app.staticTexts["At least 8 characters"].frame
        let words = drawnFrame(ofRoomedControl: forgot)
        XCTAssertEqual(words.midY, rule.midY, accuracy: 1, "the action's words are on the rule's line")
        XCTAssertGreaterThan(words.minX, rule.maxX, "trailing, right of the rule")
        XCTAssertEqual(words.height, rule.height, accuracy: 1, "as high as the rule, so the line is no taller for it")

        let room = forgot.frame
        XCTAssertGreaterThanOrEqual(room.height, 44, "a full control's tap room")
        XCTAssertLessThan(rule.minY - room.minY, 12, "which stays clear of the field over the line")
        XCTAssertLessThan(room.maxY, app.buttons[AuthIDs.submit].frame.minY, "and of the submit under it")

        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: words.midX, dy: words.maxY + 10)).tap()
        XCTAssertTrue(labelled("Enter your email first").waitForExistence(timeout: 10),
                      "a tap under the words, inside the room, asks for the reset")
    }

    /// "Back to sign in" leaves the reset step for the sign-in step with the address kept, and the code and the new
    /// password that was never set dropped; the reset can be asked for again from there.
    @objc @MainActor
    func testBackToSignInFromTheResetStepKeepsTheAddressAndDropsTheCode() {
        let address = "jane.doe@example.com"
        openResetStep(for: address)
        let code = app.textFields[AuthIDs.code]
        enter("123", into: code)
        enter("a-new-password", into: app.secureTextFields[AuthIDs.password])
        tapOverTheKeyboard(app.buttons[AuthIDs.toggle])

        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "Back to sign in returns to the sign-in step")
        XCTAssertEqual(app.textFields[AuthIDs.email].value as? String, address, "the address is kept")
        XCTAssertTrue(code.waitForNonExistence(timeout: 5), "the code's boxes go with the step")
        XCTAssertFalse(app.staticTexts[AuthIDs.codeHelp].exists, "and so does its word on a missing code")
        XCTAssertFalse(app.buttons[AuthIDs.submit].isEnabled, "the password that was never set is gone: Sign in waits for one")

        forgot.tap()
        XCTAssertTrue(app.staticTexts["Reset your password"].waitForExistence(timeout: 10), "the reset can be asked for again")
        XCTAssertTrue(code.waitForExistence(timeout: 5))
        XCTAssertNotEqual(code.value as? String, "123", "the code typed before is dropped")
    }

    /// The reset step keeps the whole sheet only while it is up, like the confirmation step: Back returns to the
    /// options in the half sheet.
    @objc @MainActor
    func testBackFromTheResetStepRestsTheSheetHalf() {
        openSignInSheet()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(apple)
        let restY = apple.frame.minY
        app.buttons["Continue with Email"].tap()
        let email = app.textFields[AuthIDs.email]
        XCTAssertTrue(email.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(email)
        enter("jane.doe@example.com", into: email)
        app.buttons[AuthIDs.forgotPassword].tap()
        XCTAssertTrue(app.staticTexts["Reset your password"].waitForExistence(timeout: 10))

        app.buttons[AuthIDs.back].tap()
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "back to the options")
        waitUntilHittableAndStill(apple)
        XCTAssertEqual(apple.frame.minY, restY, accuracy: 1, "the options are back in the half sheet, where they were")
    }

    /// A pool that does not answer the new password in time: nobody leaves the page while a caller waits, and
    /// at the step's deadline one popup says it is taking long, the page is free again and the step stays for
    /// another try. The popup is held open for the run.
    @objc @MainActor
    func testACodeStepNeverAnsweredIsReleasedAtItsDeadlineWithAPopup() {
        relaunch(appending: "-hold-popups")
        openResetStep(for: "jane.doe@example.com")
        let submit = app.buttons[AuthIDs.submit]
        let back = app.buttons[AuthIDs.back]
        enter(AuthIDs.stalledCode, into: app.textFields[AuthIDs.code])
        enter("brand-new-password", into: app.secureTextFields[AuthIDs.password])
        assertBecomesEnabled(submit)
        submit.tap()

        XCTAssertTrue(back.wait(for: \.isEnabled, toEqual: false, timeout: 5), "the page is held while the call is out")
        let popup = labelled("Taking longer than usual")
        XCTAssertTrue(popup.waitForExistence(timeout: 40), "the deadline ends the wait with a popup")
        XCTAssertTrue(back.wait(for: \.isEnabled, toEqual: true, timeout: 5), "and the page is free again")
        XCTAssertTrue(app.staticTexts["Reset your password"].exists, "on the step it was on")
        assertBecomesEnabled(submit, "with the fields kept for another try")
    }
}
