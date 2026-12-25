import XCTest

/// A sign-up for an address that already has an account, against the mock pool: whoever made that account and
/// whether or not it was ever confirmed, the popup says the address has one and the form returns to sign-in, where
/// the reset is offered; whoever made it and knows its password is led to its code from there.
extension LilySignInTests {
    /// Types a sign-up for `address` on the email form and submits it.
    @MainActor
    private func signUp(with address: String) {
        openEmailForm()
        app.buttons[AuthIDs.toggle].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter(address, into: app.textFields[AuthIDs.email])
        enter("long-enough", into: app.secureTextFields[AuthIDs.password])
        app.buttons[AuthIDs.submit].tap()
    }

    /// The popup says the address has an account, names both ways in and when an unfinished sign-up frees it; the
    /// form returns to sign-in with the address kept, one tap from the reset, and no code step opens. The popup is
    /// held open for the run.
    @objc @MainActor
    func testASignUpForATakenAddressReturnsToSignInWhereTheResetIs() {
        relaunch(appending: "-hold-popups")
        let address = AuthIDs.takenEmail
        signUp(with: address)

        XCTAssertTrue(labelled("Email already in use").waitForExistence(timeout: 10), "the popup says the address has an account")
        XCTAssertTrue(labelled("Sign in, or reset your password.").exists, "names both ways in")
        XCTAssertTrue(labelled("frees up in about a day").exists, "and says when an unfinished sign-up frees the address")
        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "the form is back on sign-in, where the reset is offered")
        XCTAssertEqual(app.textFields[AuthIDs.email].value as? String, address, "with the address kept")
        XCTAssertFalse(app.textFields[AuthIDs.code].exists, "no code step: nothing was mailed")

        forgot.tap()
        XCTAssertTrue(app.staticTexts["Reset your password"].waitForExistence(timeout: 10), "the reset is one tap away")
        XCTAssertTrue(app.staticTexts["If \(address) has an account, we sent it a code."].exists,
                      "and says what was mailed")
    }

    /// A sign-up left at its code step holds its address: a second sign-up for it is refused like any taken one,
    /// and the sign-in with the password it was made with leads back to its code, which signs in. The mock asks
    /// for the code here as the pool does; the popup is held open for the run.
    @objc @MainActor
    func testAnUnfinishedSignUpIsRefusedAsTakenAndItsOwnPasswordLeadsToItsCode() {
        relaunch(appendingArguments: ["-mock-auth-confirm", "-hold-popups"])
        let address = "jane.doe@example.com"
        signUp(with: address)
        let codeTitle = app.staticTexts["Check your email"]
        let code = app.textFields[AuthIDs.code]
        XCTAssertTrue(codeTitle.waitForExistence(timeout: 10), "the sign-up leads to its code step")
        XCTAssertTrue(waitForKeyboardFocus(code), "the code field takes the focus")
        tapOverTheKeyboard(app.buttons[AuthIDs.toggle])

        let forgot = app.buttons[AuthIDs.forgotPassword]
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "left unfinished: back on sign-in with the fields kept")
        tapOverTheKeyboard(app.buttons[AuthIDs.toggle])
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        tapOverTheKeyboard(app.buttons[AuthIDs.submit])
        XCTAssertTrue(labelled("Email already in use").waitForExistence(timeout: 10),
                      "a second sign-up for the address is refused like any taken one")
        XCTAssertTrue(forgot.waitForExistence(timeout: 5), "and the form is back on sign-in")
        XCTAssertFalse(code.exists, "with no code step")

        tapOverTheKeyboard(app.buttons[AuthIDs.submit])
        XCTAssertTrue(codeTitle.waitForExistence(timeout: 10), "the account's own password leads to its code step")
        XCTAssertTrue(app.staticTexts["We sent a code to \(address)"].exists)
        enter(AuthIDs.mailedCode, into: code)
        let confirm = app.buttons[AuthIDs.submit]
        assertBecomesEnabled(confirm, "a whole code enables Confirm")
        confirm.tap()

        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10), "the code signs the account's maker in")
    }
}
