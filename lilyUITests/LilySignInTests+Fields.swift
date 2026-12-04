import XCTest

/// The email form's fields: the eye that shows the password, and the half sheet that scrolls. A test declared in an
/// extension is discovered by XCTest only when it is `@objc`.
extension LilySignInTests {
    /// The eye shows the password as typed and hides it again over the one field, which keeps the focus and the
    /// keyboard through both and, typed on after either, everything typed before (a masked field that regains the
    /// focus wipes itself at the next key, so the eye never moves the focus).
    @objc @MainActor
    func testTheEyeShowsThePasswordAndKeepsTheKeyboard() {
        openEmailForm()
        let field = app.secureTextFields["auth-password"]
        enter("long-enough", into: field)
        let eye = app.buttons["auth-password-reveal"]
        let shown = app.staticTexts["auth-password-shown"]
        XCTAssertEqual(eye.label, "Show password")
        XCTAssertFalse(shown.exists, "nothing shows the password until the eye is tapped")
        eye.tap()

        XCTAssertTrue(shown.waitForExistence(timeout: 5), "the eye shows the password")
        XCTAssertEqual(shown.label, "long-enough", "what was typed reads as typed")
        XCTAssertEqual(eye.label, "Hide password")
        XCTAssertTrue(waitForKeyboardFocus(field), "the field keeps the focus, so the keyboard never goes")
        field.typeText("!")
        XCTAssertTrue(shown.wait(for: \.label, toEqual: "long-enough!", timeout: 5), "typing goes on while it shows")

        eye.tap()
        XCTAssertTrue(shown.waitForNonExistence(timeout: 5), "the eye hides the password again")
        XCTAssertTrue(waitForKeyboardFocus(field), "and the field still has the focus")
        field.typeText("?")
        eye.tap()
        XCTAssertTrue(shown.wait(for: \.label, toEqual: "long-enough!?", timeout: 5),
                      "typing on after hiding keeps what was typed before")
    }

    /// The sign-up form with its footnote is taller than the half sheet: a swipe scrolls it there, where it once grew
    /// the sheet and left the last lines out of reach at that size.
    @objc @MainActor
    func testTheSignUpFormScrollsInTheHalfSheet() {
        openEmailForm()
        app.buttons["auth-mode-toggle"].tap()
        let title = app.staticTexts["Create your account"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        // The mode change focuses the email field; Return on the password ends the editing, and the sheet rests half.
        let password = app.secureTextFields["auth-password"]
        password.tap()
        XCTAssertTrue(waitForKeyboardFocus(password))
        password.typeText("\n")
        XCTAssertTrue(app.keyboards.firstMatch.waitForNonExistence(timeout: 5), "Return drops the keyboard")
        let back = app.buttons["auth-back"]
        waitUntilHittableAndStill(back)
        let restY = back.frame.minY
        XCTAssertGreaterThan(restY, app.frame.height * 0.3, "the sheet is back at its half size")

        let footnote = app.staticTexts["auth-agreement"]
        XCTAssertGreaterThan(footnote.frame.maxY, app.frame.maxY, "the footnote starts below the half sheet's fold")
        // From the sheet's lower half: a swipe that starts on the title, under the bar, is the bar's.
        let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8))
        let mid = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        low.press(forDuration: 0.05, thenDragTo: mid, withVelocity: .fast, thenHoldForDuration: 0)
        waitUntilHittableAndStill(footnote)
        XCTAssertEqual(back.frame.minY, restY, accuracy: 1, "the swipe scrolls the form; the sheet keeps its size")
        XCTAssertTrue(footnote.isHittable, "the footnote scrolls into view in the half sheet")
        XCTAssertLessThanOrEqual(footnote.frame.maxY, app.frame.maxY, "all of it")
    }

    /// A mode change hides a shown password again: the code step and the way back to sign in never open on it.
    @objc @MainActor
    func testAChangeOfStepHidesTheShownPassword() {
        openEmailForm()
        enter("long-enough", into: app.secureTextFields["auth-password"])
        app.buttons["auth-password-reveal"].tap()
        let shown = app.staticTexts["auth-password-shown"]
        XCTAssertTrue(shown.waitForExistence(timeout: 5))

        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        XCTAssertTrue(shown.waitForNonExistence(timeout: 5), "the new step masks the password")
        XCTAssertEqual(app.buttons["auth-password-reveal"].label, "Show password")
    }

    /// The keyboard's Go drops the focus while the sign-up is out. The sheet keeps its size through that wait and
    /// into the code step, where it once shrank and then grew again under the keyboard coming back.
    @objc @MainActor
    func testTheSheetKeepsItsSizeFromGoToTheCodeStep() {
        relaunch(appending: "-mock-auth-confirm")
        openEmailForm()
        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter("jane.doe@example.com", into: app.textFields["auth-email"])
        let password = app.secureTextFields["auth-password"]
        enter("long-enough", into: password)
        let back = app.buttons["auth-back"]
        waitUntilHittableAndStill(back)
        let grown = back.frame.minY
        password.typeText("\n")

        var rows: [CGFloat] = []
        let deadline = Date().addingTimeInterval(3)
        while Date() < deadline {
            rows.append(back.frame.minY)
            usleep(50_000)
        }
        XCTAssertTrue(rows.allSatisfy { abs($0 - grown) <= 1 }, "the sheet stays large from Go to the code step: \(rows)")
        XCTAssertTrue(app.staticTexts["Check your email"].waitForExistence(timeout: 10), "the sign-up leads to the code step")
        XCTAssertTrue(waitForKeyboardFocus(app.textFields["auth-confirmation-code"]), "the code field takes the focus")
    }

    /// The code step keeps the whole sheet only while it is up: Back returns to the options in the half sheet.
    @objc @MainActor
    func testBackFromTheCodeStepRestsTheSheetHalf() {
        relaunch(appending: "-mock-auth-confirm")
        openSignInSheet()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(apple)
        let restY = apple.frame.minY
        app.buttons["Continue with Email"].tap()
        let email = app.textFields["auth-email"]
        XCTAssertTrue(email.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(email)
        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter("jane.doe@example.com", into: email)
        enter("long-enough", into: app.secureTextFields["auth-password"])
        app.buttons["auth-submit"].tap()
        XCTAssertTrue(app.staticTexts["Check your email"].waitForExistence(timeout: 10))

        app.buttons["auth-back"].tap()
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "back to the options")
        waitUntilHittableAndStill(apple)
        XCTAssertEqual(apple.frame.minY, restY, accuracy: 1, "the options are back in the half sheet, where they were")
    }
}
