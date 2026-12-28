import XCTest

/// A sign-in to an account the pool holds switched off (suspended, or being deleted), against the mock pool: the
/// popup says the account cannot sign in and names the address a suspension is appealed at, the contact form
/// being out of reach without a session.
extension LilySignInTests {
    /// The popup is held open for the run; the form stays on sign-in with the address kept.
    @objc @MainActor
    func testASignInToASwitchedOffAccountNamesWhereToAppeal() {
        relaunch(appending: "-hold-popups")
        openEmailForm()
        enter(AuthIDs.disabledEmail, into: app.textFields[AuthIDs.email])
        enter("long-enough", into: app.secureTextFields[AuthIDs.password])
        app.buttons[AuthIDs.submit].tap()

        XCTAssertTrue(labelled("This account can't sign in").waitForExistence(timeout: 10), "the popup says it is refused")
        XCTAssertTrue(labelled("write to \(AuthIDs.supportEmail)").exists, "and names where a suspension is appealed")
        XCTAssertTrue(app.buttons[AuthIDs.forgotPassword].waitForExistence(timeout: 5), "the form stays on sign-in")
        XCTAssertEqual(app.textFields[AuthIDs.email].value as? String, AuthIDs.disabledEmail, "with the address kept")
    }
}
