import XCTest

/// The iPad layouts, run on an iPad simulator by `ci.sh ui-ipad`; the same launch as every other UI test class. On a
/// phone (the `ui` stage runs every class) the whole class is skipped: it asserts regular-width layouts.
final class LilyIPadTests: LilyUITestCase {
    // Mirrors `DesignTokens.Layout.wideMinWidth`/`cardMinWidth`/`cardMaxWidth`/`readableWidth` and `Spacing.md`, the
    // grid's spacing; the test target cannot import the app module. Internal for the class's other files.
    let wideMinWidth: CGFloat = 1000
    let cardMinWidth: CGFloat = 340
    let cardMaxWidth: CGFloat = 520
    let cardSpacing: CGFloat = 12
    let readableWidth: CGFloat = 720

    override func setUpWithError() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "regular-width layouts need an iPad")
        // A rotation test that failed mid-way leaves the device in landscape; every case starts upright.
        XCUIDevice.shared.orientation = .portrait
        try super.setUpWithError()
    }

    /// Explore on a wide window: the map is a pane beside the content, the list/map picker is gone, and in landscape
    /// on the 13-inch two cards share a row of the grid. On a narrower iPad only the grid and the picker are asserted.
    @MainActor
    func testExploreShowsTwoCardsSideBySideAndTheMapPane() {
        relaunchAsGuest()
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        // The card, not the map pin of the same title: only the card's label carries the place.
        let sunset = card(containing: "Sunset 5-a-side", "Riverside Pitch 2")
        let pickup = card(containing: "Pickup at the Cage", "Westside Courts")
        XCTAssertTrue(sunset.waitForExistence(timeout: 10) && pickup.waitForExistence(timeout: 10), app.debugDescription)
        // The rotation is asynchronous: the window turns first and the layout follows, so wait for both.
        waitForOrientation(landscape: true)
        waitUntilHittableAndStill(sunset)
        let width = app.windows.firstMatch.frame.width
        if width >= wideMinWidth {
            XCTAssertTrue(app.otherElements["explore-map-pane"].waitForExistence(timeout: 5), "the map is a pane")
            XCTAssertFalse(app.segmentedControls["events-presentation"].exists, "no list/map switch beside a pane")
        } else {
            XCTAssertTrue(app.segmentedControls["events-presentation"].exists, "a narrower iPad keeps the switch")
        }
        // The column the cards get is what lies between the first card and the scroll view's right edge: in landscape
        // on the 13-inch that is two cards, on a narrower iPad one.
        let usable = app.scrollViews.firstMatch.frame.maxX - sunset.frame.minX
        if usable >= 2 * cardMinWidth + cardSpacing {
            XCTAssertEqual(sunset.frame.minY, pickup.frame.minY, accuracy: 2, "two cards share a row")
            XCTAssertNotEqual(sunset.frame.minX, pickup.frame.minX, "side by side, not stacked")
        } else {
            XCTAssertGreaterThan(pickup.frame.minY, sunset.frame.maxY - 1, "one card per row in a narrow column")
            XCTAssertLessThanOrEqual(sunset.frame.width, cardMaxWidth, "a lone card stops at the grid's maximum")
        }
        XCUIDevice.shared.orientation = .portrait
        waitForOrientation(landscape: false)
        XCTAssertTrue(sunset.waitForExistence(timeout: 5))
        if width >= wideMinWidth {
            XCTAssertTrue(app.otherElements["explore-map-pane"].waitForExistence(timeout: 5), "the pane survives a rotation")
        }
    }

    /// Polls the window until it is wider than tall (or the reverse), for up to five seconds.
    @MainActor
    func waitForOrientation(landscape: Bool) {
        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            let frame = app.windows.firstMatch.frame
            if (frame.width > frame.height) == landscape { return }
            usleep(200_000)
        }
        XCTFail("the window never turned to \(landscape ? "landscape" : "portrait")")
    }

    /// Discover's cards fill the width as a grid: the first two share a row.
    @MainActor
    func testDiscoverGroupsUsesAGrid() {
        relaunchAsGuest()
        showDiscover()
        let rows = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'group-row-'"))
        XCTAssertTrue(rows.element(boundBy: 1).waitForExistence(timeout: 10), app.debugDescription)
        let first = rows.element(boundBy: 0), second = rows.element(boundBy: 1)
        XCTAssertEqual(first.frame.minY, second.frame.minY, accuracy: 2, "two cards share a row")
        XCTAssertNotEqual(first.frame.minX, second.frame.minX)
    }

    /// Home's Groups segment on a regular width draws the caller's groups as tiles, each captioned with its place and
    /// the distance from the mock position.
    @MainActor
    func testHomeTilesShowTheDistanceToEachGroup() {
        tapSignInWithApple()
        openHomeTab()
        selectHomeSegment("Groups")
        let tile = app.buttons[MockIDs.kickersRow]
        XCTAssertTrue(tile.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(waitForDistance(to: "Görlitzer Park", on: tile),
                      "the tile shows the distance from the mock position: \(tile.label)")
    }

    /// The corner profile button sits in each root's toolbar on the iPad's top bar and opens the profile sheet.
    @MainActor
    func testCornerButtonIsReachableOnEveryTabRoot() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        let corner = app.buttons["profile-corner"]
        XCTAssertTrue(corner.waitForExistence(timeout: 10), "Explore's root carries the corner button")
        openHomeTab()
        XCTAssertTrue(corner.waitForExistence(timeout: 10), "Home's root carries the corner button")
        openChatsTab()
        XCTAssertTrue(corner.waitForExistence(timeout: 10), "the Chats sidebar carries the corner button")
        openProfileSheet()
        XCTAssertTrue(app.staticTexts["apple@example.com"].waitForExistence(timeout: 5), "the corner opens the profile sheet")
    }

    /// On a regular width Chats is a split view: the list stays beside the room, through a rotation and back.
    @MainActor
    func testChatsSplitShowsListAndRoomTogether() {
        tapSignInWithApple()
        openChatsTab()
        let sidebar = app.otherElements["chats-sidebar"]
        XCTAssertTrue(sidebar.waitForExistence(timeout: 10), app.debugDescription)
        XCTAssertTrue(app.otherElements["chats-nothing-chosen"].waitForExistence(timeout: 5),
                      "nothing is chosen yet, so the detail says so")

        let kickers = app.buttons[MockIDs.kickersRow]
        XCTAssertTrue(kickers.waitForExistence(timeout: 10))
        kickers.tap()
        let composer = app.descendants(matching: .any)["chat-composer"]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), "the room opens in the detail column")
        XCTAssertTrue(sidebar.exists && kickers.exists, "the list stays beside the room")
        XCTAssertFalse(app.otherElements["chats-nothing-chosen"].exists)

        XCUIDevice.shared.orientation = .landscapeLeft
        waitForOrientation(landscape: true)
        XCTAssertTrue(composer.waitForExistence(timeout: 5), "the room survives a rotation")
        XCTAssertTrue(kickers.waitForExistence(timeout: 5))
        XCUIDevice.shared.orientation = .portrait
        waitForOrientation(landscape: false)
        XCTAssertTrue(composer.waitForExistence(timeout: 5))
    }

    /// The split view's list carries the compose button too: the chat it creates opens in the detail column, with
    /// the list, now naming it, still beside it.
    @MainActor
    func testANewChatFromTheSplitListOpensInTheDetailColumn() {
        tapSignInWithApple()
        openChatsTab()
        let compose = app.buttons["chats-new-chat"]
        XCTAssertTrue(compose.waitForExistence(timeout: 10), "the split view's list starts a chat")
        compose.tap()
        let marta = app.buttons["people-pick-mock-user-marta"]
        XCTAssertTrue(marta.waitForExistence(timeout: 10))
        marta.tap()
        app.buttons["people-pick-mock-user-jonas"].tap()
        enter("Sunday five", into: app.textFields["new-chat-name"])
        let create = app.buttons["new-chat-create"]
        assertBecomesEnabled(create, "a name and two people make a chat")
        create.tap()

        XCTAssertTrue(app.descendants(matching: .any)["chat-composer"].waitForExistence(timeout: 10),
                      "the chat opens in the detail column")
        XCTAssertTrue(app.otherElements["chats-sidebar"].exists, "the list stays beside it")
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'group-row-' AND label CONTAINS 'Sunday five'"))
        XCTAssertTrue(row.firstMatch.waitForExistence(timeout: 10), "and names the new chat")
    }

    /// The inbox is a conversation like the rooms: picked in the list, read in the detail column.
    @MainActor
    func testInboxOpensInTheDetailColumn() {
        tapSignInWithApple()
        openInbox()
        let inbox = app.buttons["inbox-row"]
        let accept = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'inbox-accept-'")).firstMatch
        XCTAssertTrue(accept.waitForExistence(timeout: 10), "the inbox's cards are in the detail column")
        XCTAssertTrue(inbox.exists && app.buttons[MockIDs.kickersRow].exists, "the list stays beside it")
    }

    /// A sheet that is a form is a centred form sheet on an iPad, not a page as wide as the screen; the "+" menu's
    /// "New event" opens the wizard in it on its Name step, whose title field measures the sheet.
    @MainActor
    func testCreateSheetIsAFormOnIPad() {
        tapSignInWithApple()
        openExploreTab()
        tapCreateMenuItem("New event")
        XCTAssertTrue(app.navigationBars["Event name"].waitForExistence(timeout: 10), "the wizard opens on its Name step")
        let title = app.textFields["create-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), app.debugDescription)
        let window = app.windows.firstMatch.frame
        XCTAssertLessThan(title.frame.width, window.width - 200, "the field spans a form sheet, not the window")
        XCTAssertGreaterThan(title.frame.minX, 100, "the sheet is centred")
    }

    /// Home's create button on a regular width presents the wizard as a centred form sheet too, never the compact
    /// cover; the default Events segment seeds the event flow, whose Name step's title field measures the sheet.
    @MainActor
    func testHomeCreateOpensAFormSheetOnIPad() {
        tapSignInWithApple()
        openHomeTab()
        let create = app.buttons[HomeIDs.create]
        XCTAssertTrue(create.waitForExistence(timeout: 10), "the create button heads the segment")
        create.tap()
        XCTAssertTrue(app.navigationBars["Event name"].waitForExistence(timeout: 10), "the wizard opens on its Name step")
        let title = app.textFields["create-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), app.debugDescription)
        let window = app.windows.firstMatch.frame
        XCTAssertLessThan(title.frame.width, window.width - 200, "the field spans a form sheet, not the window")
        XCTAssertGreaterThan(title.frame.minX, 100, "the sheet is centred")
    }

    /// The landing on a regular width puts the miniature beside its caption: the headline starts well into the page
    /// (on a phone it starts at the margin).
    @MainActor
    func testLandingPlacesTheMiniatureBesideTheCopyOnIPad() {
        let headline = app.staticTexts["near you."]
        XCTAssertTrue(headline.waitForExistence(timeout: 10))
        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(headline.frame.minX, window.width * 0.3, "the caption sits right of the miniature")
        XCTAssertTrue(app.buttons["Explore events"].isHittable)
        XCTAssertLessThan(app.buttons["Explore events"].frame.width, window.width - 200, "the capsules are capped")
    }
}
