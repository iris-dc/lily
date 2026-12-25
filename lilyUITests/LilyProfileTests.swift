import XCTest

/// The rows behind the profile sheet (opened from the corner button on every tab root). The contact form (on Settings once signed in; a guest's inline row signs them in
/// first): a user picks what the message is about, writes it and is thanked; the mock accepts the send, so no backend
/// is needed. The currency row on Settings: a pick changes the currency the create form's price and the filter's cap
/// are typed in. The display name: a new account starts as the backend's "Player" and chooses a name on the card; the
/// "About you" card writes the bio. The row into coaching starts the become-a-coach flow on the Coaches tab. And
/// Sign out, at the end of Settings: it returns to the landing and forgets the session.
final class LilyProfileTests: LilyUITestCase {
    /// The symbol the en_US simulator shows for złoty is the code itself; a Polish device shows "zł".
    private static let zlotySymbols: Set<String> = ["PLN", "zł"]

    @MainActor
    func testPickingACurrencyOnProfileChangesThePriceFieldsSymbol() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        openSettings()

        let picker = app.buttons["profile-currency"]
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        XCTAssertTrue(picker.label.contains("System"), "the row starts by following the region: \(picker.label)")
        picker.tap()
        let zloty = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'PLN'")).firstMatch
        XCTAssertTrue(zloty.waitForExistence(timeout: 5), "the menu names each currency by code and name")
        zloty.tap()
        let picked = app.buttons
            .matching(NSPredicate(format: "identifier == 'profile-currency' AND label CONTAINS 'PLN'")).firstMatch
        XCTAssertTrue(picked.waitForExistence(timeout: 5), "the row reads its title and the choice")

        closeProfileSheet()
        openExploreTab()
        tapCreateMenuItem("New event")
        walkEventWizardToPlayers(title: "Price check", place: "Canal Path")
        continueToDetails()
        // The price card heads the Details step; the scroll keeps the read safe wherever the fold falls.
        let symbol = app.descendants(matching: .any)["create-price-currency"]
        scrollUntilHittable(symbol)
        XCTAssertTrue(Self.zlotySymbols.contains(symbol.label), "the price field is in złoty now: \(symbol.label)")
        discardWizard()
    }

    @MainActor
    func testSendingFeedbackFromProfileThanksTheUser() {
        relaunchAsGuest()
        openProfileSheet()

        let row = app.buttons["profile-feedback"]
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        let apple = app.buttons["Continue with Apple"]
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "a guest is offered to sign in first")
        apple.tap()
        XCTAssertTrue(app.buttons["profile-settings"].waitForExistence(timeout: 10), "the signed-in root offers Settings")

        openSettings()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the contact row lives on Settings now")
        row.tap()
        XCTAssertTrue(app.navigationBars["Contact us"].waitForExistence(timeout: 5))
        let send = app.buttons["feedback-submit"]
        XCTAssertTrue(send.waitForExistence(timeout: 5))
        XCTAssertFalse(send.isEnabled, "nothing goes out without a message")
        let email = app.textFields["feedback-email"].value as? String ?? ""
        XCTAssertTrue(email.contains("@"), "the email starts as the account's, not as the placeholder")

        app.buttons["Bug"].tap()
        enter("The map shows no pins after I change the radius.", into: app.descendants(matching: .any)["feedback-message"])
        assertBecomesEnabled(send, "a message enables Send")
        send.tap()

        XCTAssertTrue(app.staticTexts["Thanks for writing"].waitForExistence(timeout: 5))
        app.buttons["feedback-done"].tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5))
    }

    /// A new account's public name is the backend's default until the user picks one: the card says so, the editor saves
    /// a changed name only, and the header shows the backend's answer.
    @MainActor
    func testChoosingADisplayNameOnProfileShowsIt() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        XCTAssertTrue(app.staticTexts["Player"].waitForExistence(timeout: 5), "a new account starts as the backend's default")
        let nudge = app.staticTexts["Choose a name other players will see"]
        XCTAssertTrue(nudge.waitForExistence(timeout: 5), "the card nudges while the default stands")

        app.buttons["profile-name"].tap()
        XCTAssertTrue(app.navigationBars["Display name"].waitForExistence(timeout: 5))
        let save = app.buttons["profile-name-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "nothing to save until the name changed")
        replaceText(in: app.textFields["profile-name-field"], with: "Alex Kim")
        assertBecomesEnabled(save, "a changed valid name enables Save")
        save.tap()

        XCTAssertTrue(app.navigationBars["Display name"].waitForNonExistence(timeout: 10), "the page pops on the answer")
        XCTAssertTrue(app.staticTexts["Alex Kim"].waitForExistence(timeout: 5), "the header shows the backend's answer")
        XCTAssertTrue(app.staticTexts["What other players see"].waitForExistence(timeout: 5), "the nudge is over")
        XCTAssertFalse(app.staticTexts["Player"].exists)
    }

    /// A new account has nothing written about itself: the card nudges, the editor saves a changed text only, and the
    /// card then shows what was written.
    @MainActor
    func testWritingAboutYouOnProfileShowsIt() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let card = app.buttons["profile-about"]
        XCTAssertTrue(card.waitForExistence(timeout: 5))
        XCTAssertTrue(card.label.contains("Tell other players about yourself"), "the card nudges while nothing is written")

        card.tap()
        XCTAssertTrue(app.navigationBars["About you"].waitForExistence(timeout: 5))
        let save = app.buttons["profile-about-save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5))
        XCTAssertFalse(save.isEnabled, "nothing to save until something was written")
        enter("Padel on Sundays, football when it rains.", into: app.descendants(matching: .any)["profile-about-field"])
        assertBecomesEnabled(save, "a written text enables Save")
        save.tap()

        XCTAssertTrue(app.navigationBars["About you"].waitForNonExistence(timeout: 10), "the page pops on the answer")
        XCTAssertTrue(waitUntil(card, holds: "label CONTAINS %@", "Padel on Sundays, football when it rains."),
                      "the card shows what was written: \(card.label)")
    }

    /// Everything a profile card opens is a page pushed on the sheet's own stack, with the bar's back button as the
    /// way out: never a second sheet over the profile.
    @MainActor
    func testProfileCardsPushTheirPagesOnTheSheet() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let pages = [("profile-name", "Display name"), ("profile-about", "About you"), ("profile-interests", "Interests")]
        let root = app.navigationBars["Profile"]
        for (card, title) in pages {
            let button = app.buttons[card]
            XCTAssertTrue(button.waitForExistence(timeout: 5))
            waitUntilHittableAndStill(button)
            button.tap()
            let bar = app.navigationBars[title]
            XCTAssertTrue(bar.waitForExistence(timeout: 5), "\(card) pushes \(title)")
            XCTAssertTrue(root.waitForNonExistence(timeout: 5), "the page took the root's place; a sheet would leave it up")
            XCTAssertFalse(app.buttons["Cancel"].exists, "a pushed page has the back button, not Cancel")
            goBack(from: bar)
            XCTAssertTrue(root.waitForExistence(timeout: 5), "Back returns to the profile root")
        }

        openSettings()
        let settings = app.navigationBars["Settings"]
        for (row, title) in [("profile-feedback", "Contact us"), ("settings-delete-account", "Delete account")] {
            tapAfterScrolling(app.buttons[row])
            let bar = app.navigationBars[title]
            XCTAssertTrue(bar.waitForExistence(timeout: 5), "\(row) pushes \(title)")
            XCTAssertTrue(settings.waitForNonExistence(timeout: 5), "the page took Settings' place on the stack")
            goBack(from: bar)
            XCTAssertTrue(settings.waitForExistence(timeout: 5), "Back returns to Settings")
        }
    }

    /// The bar's back button: the leading one, whatever stands at the bar's other end.
    @MainActor
    private func goBack(from bar: XCUIElement) {
        let buttons = bar.buttons.allElementsBoundByIndex
        let back = buttons.min { $0.frame.minX < $1.frame.minX }
        XCTAssertNotNil(back, "a pushed page has a back button")
        back?.tap()
    }

    /// A guest's Sign in on the profile pushes the sign-in options on the sheet's stack; signing in with the email
    /// form two pages deep lands back on the root, now the account's own profile.
    @MainActor
    func testAGuestSignsInOnPagesPushedOnTheProfileSheet() {
        relaunchAsGuest()
        openProfileSheet()
        openSignInSheet()
        let email = app.buttons["Continue with Email"]
        XCTAssertTrue(email.waitForExistence(timeout: 5), "Sign in pushes the options")
        XCTAssertFalse(app.buttons["sign-in-close"].exists, "a pushed page has the back button, not Close")
        let apple = app.buttons["Continue with Apple"]
        waitUntilHittableAndStill(apple)
        let restY = apple.frame.minY
        email.tap()
        let field = app.textFields[AuthIDs.email]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(field)
        field.tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 5), "the field brings the keyboard")
        app.buttons[AuthIDs.back].tap()
        XCTAssertTrue(apple.waitForExistence(timeout: 5), "back to the providers")
        waitUntilHittableAndStill(apple)
        XCTAssertEqual(apple.frame.minY, restY, accuracy: 1, "the providers are where they were before the keyboard")

        email.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        waitUntilHittableAndStill(field)
        enter("jane.doe@example.com", into: field)
        enter("long-enough", into: app.secureTextFields[AuthIDs.password])
        app.buttons[AuthIDs.submit].tap()

        XCTAssertTrue(app.buttons["profile-settings"].waitForExistence(timeout: 10), "the stack is back on the root, signed in")
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields[AuthIDs.email].waitForNonExistence(timeout: 5), "the sign-in pages are gone")
    }

    /// Sign out at the end of Settings returns to the landing and forgets the session: the next way in is a guest's.
    @MainActor
    func testSigningOutReturnsToTheLanding() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        XCTAssertTrue(app.staticTexts["apple@example.com"].waitForExistence(timeout: 5))
        openSettings()

        tapAfterScrolling(app.buttons["settings-sign-out"])
        let enter = app.buttons["Explore events"]
        XCTAssertTrue(enter.waitForExistence(timeout: 10), "a sign-out returns to the landing")
        XCTAssertTrue(app.tabBars.firstMatch.waitForNonExistence(timeout: 5), "the shell's bar goes once the landing covers it")

        enter.tap()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 5))
        openHomeTab()
        XCTAssertTrue(app.staticTexts["You're browsing as a guest"].waitForExistence(timeout: 5), "the session was forgotten")
        XCTAssertFalse(app.buttons[MockIDs.kickersRow].exists)
    }

    /// The profile's "Activity" row opens the caller's past games; no tournament has finished in the mock, so the
    /// tournaments section says none yet.
    @MainActor
    func testActivityOnProfileListsPastGames() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let row = app.buttons["profile-activity"]
        XCTAssertTrue(row.waitForExistence(timeout: 5), "the signed-in profile root offers the history")
        row.tap()
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: 5))
        let game = app.descendants(matching: .any)["shared-event-row-mock-event-past-0"]
        XCTAssertTrue(game.waitForExistence(timeout: 5), "the latest past game leads the list")
        XCTAssertTrue(game.label.contains("Thursday futsal"), "the row shows the game: \(game.label)")
        XCTAssertTrue(game.label.contains("Ended"), "a history row says the game is over: \(game.label)")
        XCTAssertTrue(app.staticTexts["No past tournaments yet"].waitForExistence(timeout: 5))

        game.tap()
        XCTAssertTrue(app.buttons["Open chat"].waitForExistence(timeout: 5), "a past game opens its full detail")
        XCTAssertFalse(app.buttons["Join"].exists, "an ended game offers nothing to join")
        XCTAssertFalse(app.buttons["Leave"].exists, "an ended game offers nothing to leave")
    }
}
