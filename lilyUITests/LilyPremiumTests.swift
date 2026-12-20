import XCTest

/// iskra Premium, over the mock store and the mock backend: Profile's card leads straight to the plans, a
/// purchase, the welcome and the subscriber's mark; a registration is followed once by the offer that says what
/// Premium adds (`-mock-premium welcome`); another member's chip opens its small sheet and then that offer; Home
/// thanks the caller at their tenth joined game (`-mock-premium milestone`) and says once that a trial ended
/// (`-mock-premium lapsed`), which leads back to the plans. Identifiers mirror `AccessibilityIdentifiers+Premium`.
final class LilyPremiumTests: LilyUITestCase {
    private var offer: XCUIElement { app.descendants(matching: .any)["premium-offer"] }

    private var plansButton: XCUIElement { app.buttons["premium-continue"] }
    private var buyButton: XCUIElement { app.buttons["premium-buy"] }

    /// The offer says what Premium adds, and its one button leads to the plans.
    @MainActor
    private func walkAdvantagesToPlans() {
        XCTAssertTrue(plansButton.waitForExistence(timeout: 10), "the offer opens on what Premium adds")
        XCTAssertTrue(app.descendants(matching: .any)["premium-advantages"].exists)
        XCTAssertTrue(labelled("A Premium mark on your profile").waitForExistence(timeout: 5))
        XCTAssertFalse(buyButton.exists, "nothing is sold on this page")
        plansButton.tap()
        XCTAssertTrue(buyButton.waitForExistence(timeout: 5), "its button leads to the plans")
        XCTAssertTrue(labelled("Choose your plan").exists)
    }

    @MainActor
    func testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let card = app.buttons["profile-premium"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("See plans"), "the card is the way to the plans: \(card.label)")
        XCTAssertFalse(app.descendants(matching: .any)["premium-member-chip"].exists, "nobody wears the mark yet")
        card.tap()

        let buy = buyButton
        XCTAssertTrue(buy.waitForExistence(timeout: 10), "someone who asked to subscribe gets the plans at once")
        XCTAssertFalse(plansButton.exists, "with nothing to read first")
        XCTAssertTrue(labelled("Choose your plan").waitForExistence(timeout: 5))
        XCTAssertEqual(buy.label, "Start free trial", "the yearly plan leads, with its trial")
        let billed = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'a year' AND label CONTAINS 'Save'"))
        XCTAssertTrue(billed.firstMatch.waitForExistence(timeout: 5), "what is billed, and what it saves, lead the page")
        app.buttons["Monthly"].tap()
        let monthly = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'a month. Cancel any time.'")).firstMatch
        XCTAssertTrue(monthly.waitForExistence(timeout: 5), "the picker changes the plan in view")
        app.buttons["Yearly"].tap()
        buy.tap()

        let welcome = app.descendants(matching: .any)["premium-welcome"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 10), "the mock store sells at once")
        XCTAssertTrue(welcome.label.contains("Welcome to iskra Premium"), welcome.label)
        XCTAssertTrue(welcome.label.contains("0001"), "the first member of a mock run: \(welcome.label)")
        app.buttons["premium-see-profile"].tap()

        XCTAssertTrue(app.descendants(matching: .any)["premium-member-chip"].waitForExistence(timeout: 10),
                      "the profile comes up with the mark")
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Manage subscription"), "a member's card leads to the store: \(card.label)")
    }

    /// Registers on the landing in the scene where a registration is followed by the welcome offer.
    @MainActor
    private func registerIntoTheWelcomeOffer() {
        relaunch(appendingArguments: ["-mock-premium", "welcome"])
        openEmailForm()
        app.buttons["auth-mode-toggle"].tap()
        XCTAssertTrue(app.staticTexts["Create your account"].waitForExistence(timeout: 5))
        enter("jane.doe@example.com", into: app.textFields["auth-email"])
        enter("long-enough", into: app.secureTextFields["auth-password"])
        let submit = app.buttons["auth-submit"]
        submit.tap()
        XCTAssertTrue(submit.waitForNonExistence(timeout: 10), "the sign-in sheet closes first")
        XCTAssertTrue(offer.waitForExistence(timeout: 10), "a new account is shown the offer")
    }

    @MainActor
    func testSubscribingOnTheWelcomeOfferEndsWithItsWelcome() {
        registerIntoTheWelcomeOffer()
        walkAdvantagesToPlans()
        buyButton.tap()

        let welcome = app.descendants(matching: .any)["premium-welcome"]
        XCTAssertTrue(welcome.waitForExistence(timeout: 10), "the page stays for the welcome of who subscribed on it")
        app.buttons["premium-see-profile"].tap()
        XCTAssertTrue(offer.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["premium-member-chip"].waitForExistence(timeout: 10),
                      "the profile comes up over the shell, with the mark")
    }

    @MainActor
    func testARegistrationIsFollowedByTheWelcomeOfferOnce() {
        registerIntoTheWelcomeOffer()
        XCTAssertTrue(labelled("Welcome to iskra").waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-corner"].waitForNonExistence(timeout: 2), "the shell is out of reach under it")
        walkAdvantagesToPlans()
        app.buttons["premium-close"].tap()

        XCTAssertTrue(offer.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-corner"].waitForExistence(timeout: 10), "the shell is there once it is closed")
        openProfileSheet()
        XCTAssertTrue(app.buttons["profile-premium"].waitForExistence(timeout: 5), "the offer stays reachable on Profile")
    }

    /// Marta has Premium in the fixtures.
    @MainActor
    func testAnotherMembersMarkOpensItsSheetAndThenTheOffer() {
        tapSignInWithApple()
        let sunset = card(containing: "Sunset 5-a-side")
        XCTAssertTrue(sunset.waitForExistence(timeout: 10))
        sunset.tap()
        let going = app.buttons["people-row"]
        XCTAssertTrue(going.waitForExistence(timeout: 10))
        going.tap()
        let marta = app.buttons[MockIDs.martaRow]
        XCTAssertTrue(marta.waitForExistence(timeout: 10))
        tapAfterScrolling(marta)
        XCTAssertTrue(app.navigationBars["Marta"].waitForExistence(timeout: 10))

        let chip = app.buttons.matching(NSPredicate(format: "label == 'Premium'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "her mark shows once her profile answered")
        chip.tap()
        XCTAssertTrue(labelled("Marta has iskra Premium").waitForExistence(timeout: 5))
        app.buttons["member-mark-open"].tap()

        XCTAssertTrue(offer.waitForExistence(timeout: 10), "the sheet's button leads to the offer")
        walkAdvantagesToPlans()
        app.buttons["premium-close"].tap()
        XCTAssertTrue(app.navigationBars["Marta"].waitForExistence(timeout: 10), "closing it returns to her profile")
    }

    @MainActor
    func testTheTenthJoinedGameIsThankedOnHomeOnce() {
        relaunch(appendingArguments: ["-mock-premium", "milestone"])
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        tapAfterScrolling(card(containing: "Bouldering intro"))
        let join = app.buttons["Join"]
        XCTAssertTrue(join.waitForExistence(timeout: 5))
        assertBecomesEnabled(join, "the game can be joined")
        join.tap()
        XCTAssertTrue(app.buttons["Leave"].waitForExistence(timeout: 10), "the join landed")
        // The detail hides the tab bar; the way to Home leads back through Explore.
        app.navigationBars.buttons.firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 5))

        openHomeTab()
        let card = app.descendants(matching: .any)["home-premium-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the tenth game raises the card")
        XCTAssertTrue(labelled("10 games with iskra").waitForExistence(timeout: 5))
        app.buttons["home-premium-close"].tap()
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "Not now closes it for good")
    }

    @MainActor
    func testAnEndedTrialIsSaidOnHomeAndLeadsBackToTheOffer() {
        relaunch(appendingArguments: ["-mock-premium", "lapsed"])
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openHomeTab()

        let card = app.descendants(matching: .any)["home-premium-card"]
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the state is read at the end of the shell's run")
        XCTAssertTrue(labelled("Your trial has ended").waitForExistence(timeout: 5))
        app.buttons["home-premium-open"].tap()

        XCTAssertTrue(offer.waitForExistence(timeout: 10))
        XCTAssertTrue(buyButton.waitForExistence(timeout: 5), "coming back leads straight to the plans")
        app.buttons["premium-close"].tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10))
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "the card said its piece")
    }
}
