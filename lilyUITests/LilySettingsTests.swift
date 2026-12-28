import XCTest

/// The Settings screen pushed from the profile root: a signed-in user finds the language, currency and contact rows,
/// the two legal rows and Sign out at the end; the privacy and terms rows push their documents in place; a guest
/// keeps the three rows inline on Profile and gets no Settings link; a language picked inside Settings relabels the screen in place
/// without popping it; and Sign out from Settings returns to the landing.
final class LilySettingsTests: LilyUITestCase {
    @MainActor
    func testSettingsFromProfileListsEveryRow() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        XCTAssertTrue(app.buttons["profile-settings"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["Sign out"].exists, "Sign out moved off the profile root into Settings")
        XCTAssertFalse(app.buttons["profile-language"].exists, "the preference rows moved into Settings")

        openSettings()
        XCTAssertTrue(app.buttons["profile-language"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-currency"].exists)
        XCTAssertTrue(app.buttons["profile-feedback"].exists)
        XCTAssertTrue(app.buttons["settings-notifications"].exists)
        XCTAssertTrue(app.buttons["settings-privacy"].exists)
        XCTAssertTrue(app.buttons["settings-terms"].exists)
        XCTAssertTrue(app.buttons["settings-sign-out"].exists, "Sign out ends the list")
    }

    @MainActor
    func testGuestProfileKeepsItsRowsInlineAndGetsNoSettings() {
        relaunchAsGuest()
        openProfileSheet()

        XCTAssertTrue(app.buttons["profile-language"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-currency"].exists)
        XCTAssertTrue(app.buttons["profile-feedback"].exists)
        XCTAssertFalse(app.buttons["profile-settings"].exists, "a guest gets no Settings screen")
        XCTAssertFalse(app.buttons["settings-sign-out"].exists)
    }

    /// The pick applies to the pushed screen in place: the push survives and relabels, and English comes back the same
    /// way. `-reset-session` in the shared launch forgets the choice, so no later test inherits it.
    @MainActor
    func testPickingALanguageInSettingsRelabelsItInPlace() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()

        app.buttons["profile-language"].tap()
        let russian = app.buttons["Русский"]
        XCTAssertTrue(russian.waitForExistence(timeout: 5), "the menu lists every language by its own name")
        russian.tap()

        XCTAssertTrue(app.navigationBars["Настройки"].waitForExistence(timeout: 5),
                      "the pushed screen relabels without popping")
        let currency = app.buttons["profile-currency"]
        XCTAssertTrue(waitUntil(currency, holds: "label CONTAINS %@", "Валюта"),
                      "every row relabels in place: \(currency.label)")

        app.buttons["profile-language"].tap()
        let english = app.buttons["English"]
        XCTAssertTrue(english.waitForExistence(timeout: 5))
        english.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    /// The delete flow end to end on the mock backend: the Settings row pushes the page, the summary shows the mock
    /// counts with the zero-count line dropped and the unconditional messages sentence, the destructive dialog's
    /// confirm runs the locked wait, the one-time acknowledgment shows, and acknowledging lands signed out on the
    /// landing (the pinned teardown order: nothing ends before that tap).
    @MainActor
    func testDeletingTheAccountWalksToTheSignedOutLanding() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()
        tapAfterScrolling(app.buttons["settings-delete-account"])

        XCTAssertTrue(labelled("2 groups will pass to another member").waitForExistence(timeout: 5),
                      "the mock plan's counts compose the plural lines")
        XCTAssertTrue(labelled("1 group will be deleted").exists, "one is singular")
        XCTAssertTrue(labelled("Your messages will show as Deleted user.").exists, "the always-true sentence renders")
        XCTAssertFalse(labelled("organize will be cancelled").exists, "a zero count's line is dropped")
        XCTAssertTrue(labelled("2 coaching sessions and requests will be cancelled").exists, "coaching has its line")

        app.buttons["delete-account-confirm"].tap()
        let dialogConfirm = app.buttons["Delete my account"]
        XCTAssertTrue(dialogConfirm.waitForExistence(timeout: 5), "the destructive dialog asks once more")
        dialogConfirm.tap()

        let acknowledge = app.buttons["delete-account-acknowledge"]
        XCTAssertTrue(acknowledge.waitForExistence(timeout: 15), "the poll settles on the mock's tombstone 401")
        XCTAssertTrue(labelled("Your account was deleted").exists)
        assertTheDeletePageHasNoWayOut(but: acknowledge)
        acknowledge.tap()
        XCTAssertTrue(app.buttons["Explore events"].waitForExistence(timeout: 10),
                      "only the acknowledge tap ends the session, over the landing")
        XCTAssertTrue(app.tabBars.firstMatch.waitForNonExistence(timeout: 5))
        XCTAssertFalse(labelled("Session expired").waitForExistence(timeout: 2),
                       "the account-deleted end suppresses the expired-session popup over the landing")
    }

    /// Past the confirm the flow owns the page and the profile sheet around it: no back button, no swipe back from
    /// the edge, no drag on the sheet. Leaving here would strand a deleted account in a shell that looks signed in.
    @MainActor
    private func assertTheDeletePageHasNoWayOut(but acknowledge: XCUIElement) {
        XCTAssertEqual(app.navigationBars["Delete account"].buttons.count, 0, "the bar offers no way back")
        let edge = app.coordinate(withNormalizedOffset: CGVector(dx: 0.01, dy: 0.5))
        edge.press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)))
        let grabber = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08))
        grabber.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        waitUntilHittableAndStill(acknowledge)
        XCTAssertTrue(app.navigationBars["Delete account"].exists, "neither the edge swipe nor the sheet's drag left the page")
    }

    /// `-mock-deleted-user`: the Kickers room carries a line whose sender deleted their account, rendered under the
    /// localized tombstone name instead of the stored placeholder.
    @MainActor
    func testADeletedSendersMessageShowsTheTombstone() {
        relaunch(appending: "-mock-deleted-user")
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openRoom(MockIDs.kickersRow, titled: "Kreuzberg Kickers")

        XCTAssertTrue(app.staticTexts["Deleted user"].waitForExistence(timeout: 10),
                      "the deleted sender's bubble carries the localized name, not the stored placeholder")
        XCTAssertFalse(app.staticTexts["Player"].exists, "the stored placeholder never shows on a flagged row")
    }

    /// The privacy row pushes the policy in place; the first section renders without a backend, and the served
    /// page's date line stays off the screen.
    @MainActor
    func testThePrivacyRowPushesThePolicyInApp() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()

        tapAfterScrolling(app.buttons["settings-privacy"])
        XCTAssertTrue(app.navigationBars["Privacy policy"].waitForExistence(timeout: 5), "the policy opens in the app")
        XCTAssertTrue(app.otherElements["settings-privacy-policy"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Who we are"].exists, "the first section's heading renders")
        XCTAssertFalse(app.staticTexts["Last updated 8 November 2026."].exists,
                       "the date line stays on the served page alone")
    }

    /// The terms row pushes the terms in place (agreement is by use, so the terms are reading content like the
    /// privacy policy, with no version stamp and nothing to accept).
    @MainActor
    func testTheTermsRowPushesTheTermsInApp() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()

        tapAfterScrolling(app.buttons["settings-terms"])
        XCTAssertTrue(app.navigationBars["Terms of use"].waitForExistence(timeout: 5), "the terms open in the app")
        XCTAssertTrue(app.otherElements["settings-terms-of-use"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["The service"].exists, "the first section's heading renders")
        XCTAssertFalse(app.buttons["I agree"].exists, "nothing asks for acceptance")
    }

    @MainActor
    func testSigningOutFromSettingsReturnsToTheLanding() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()

        tapAfterScrolling(app.buttons["settings-sign-out"])
        XCTAssertTrue(app.buttons["Explore events"].waitForExistence(timeout: 10), "a sign-out returns to the landing")
        XCTAssertTrue(app.tabBars.firstMatch.waitForNonExistence(timeout: 5), "the shell's bar goes once the landing covers it")
    }

    /// The Notifications screen: the mock run grants the permission on entering the app, so the switches show; a flip
    /// sticks and is flipped back, so no later run inherits it (the mutes persist in the simulator's defaults).
    @MainActor
    func testNotificationSwitchesFlipInSettings() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()
        let row = app.buttons["settings-notifications"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(app.navigationBars["Notifications"].waitForExistence(timeout: 5))
        let toggle = app.switches["notifications-toggle-event_reminder"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5), "granted, so the switches show")
        for kind in ["booking_update", "booking_reminder"] {
            XCTAssertTrue(app.switches["notifications-toggle-\(kind)"].exists, "coaching has its switch: \(kind)")
        }
        let before = toggle.value as? String ?? "1"
        let flipped = before == "1" ? "0" : "1"
        toggle.tap()
        XCTAssertTrue(waitUntil(toggle, holds: "value == %@", flipped), "the switch flips: \(String(describing: toggle.value))")
        toggle.tap()
        XCTAssertTrue(waitUntil(toggle, holds: "value == %@", before), "and back")
    }
}
