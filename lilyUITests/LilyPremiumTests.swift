import XCTest

/// iskra Premium, over the mock store and the mock backend: Profile's card leads through the offer's story and
/// plans to a purchase, the welcome and the founding member's mark; a registration is followed by the welcome
/// offer once (`-mock-premium welcome`); another member's chip opens its small sheet and then the offer; Home
/// thanks the caller at their tenth joined game (`-mock-premium milestone`) and says once that a trial ended
/// (`-mock-premium lapsed`). Identifiers mirror `AccessibilityIdentifiers+Premium`.
final class LilyPremiumTests: LilyUITestCase {
    private var offer: XCUIElement { app.descendants(matching: .any)["premium-offer"] }

    /// Steps the story to its end, which is the plans.
    @MainActor
    private func walkStoryToPlans() {
        let proceed = app.buttons["premium-continue"]
        XCTAssertTrue(proceed.waitForExistence(timeout: 10), "the offer opens on its story")
        XCTAssertTrue(labelled("Your mark, seen by everyone you play with").waitForExistence(timeout: 5))
        proceed.tap()
        XCTAssertTrue(labelled("New Premium features first").waitForExistence(timeout: 5))
        proceed.tap()
        XCTAssertTrue(labelled("You keep iskra growing").waitForExistence(timeout: 5))
        proceed.tap()
        XCTAssertTrue(labelled("Choose your plan").waitForExistence(timeout: 5), "the story ends on the plans")
    }

    @MainActor
    func testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let card = app.buttons["profile-premium"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Become a founding member"), "the card is the offer's door: \(card.label)")
        XCTAssertFalse(app.descendants(matching: .any)["premium-member-chip"].exists, "nobody wears the mark yet")
        card.tap()

        walkStoryToPlans()
        let buy = app.buttons["premium-buy"]
        XCTAssertTrue(buy.waitForExistence(timeout: 5))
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
        XCTAssertTrue(welcome.label.contains("Welcome, founding member"), welcome.label)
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
        app.buttons["premium-skip"].tap()
        let buy = app.buttons["premium-buy"]
        XCTAssertTrue(buy.waitForExistence(timeout: 5))
        buy.tap()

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
        app.buttons["premium-skip"].tap()
        XCTAssertTrue(app.buttons["premium-buy"].waitForExistence(timeout: 5), "Skip leads to the plans")
        app.buttons["premium-close"].tap()

        XCTAssertTrue(offer.waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.buttons["profile-corner"].waitForExistence(timeout: 10), "the shell is there once it is closed")
        openProfileSheet()
        XCTAssertTrue(app.buttons["profile-premium"].waitForExistence(timeout: 5), "the offer stays reachable on Profile")
    }

    /// Marta is a founding member in the fixtures.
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

        let chip = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Founding member'")).firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "her mark shows once her profile answered")
        chip.tap()
        XCTAssertTrue(labelled("Marta is a founding member").waitForExistence(timeout: 5))
        app.buttons["member-mark-open"].tap()

        XCTAssertTrue(offer.waitForExistence(timeout: 10), "the sheet's button leads to the offer")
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
        app.buttons["premium-close"].tap()
        XCTAssertTrue(app.navigationBars["Home"].waitForExistence(timeout: 10))
        XCTAssertTrue(card.waitForNonExistence(timeout: 5), "the card said its piece")
    }
}
