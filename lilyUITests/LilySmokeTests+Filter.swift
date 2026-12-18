import XCTest

/// Explore's filter beyond the sheet: what it leaves after the app was closed, how the screen says it is on, and
/// what it narrows beside the games.
extension LilySmokeTests {
    /// A launch that keeps what the last one stored: the same mocks, no reset.
    @MainActor
    private func relaunchKeepingTheStores() {
        app.terminate()
        app.launchArguments = Self.launchArguments.filter { $0 != "-reset-session" }
        app.launch()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10), "the guest session is kept too")
    }

    /// The sport chosen in the filter narrows the list again after the app was closed and opened, and the screen
    /// says so from the first frame.
    @MainActor
    func testTheFilterSurvivesARelaunch() {
        relaunchAsGuest()
        XCTAssertTrue(app.staticTexts["Pickup at the Cage"].waitForExistence(timeout: 5))
        chooseSport("football")
        XCTAssertTrue(app.staticTexts["Pickup at the Cage"].waitForNonExistence(timeout: 5))

        relaunchKeepingTheStores()

        XCTAssertTrue(app.staticTexts["Sunset 5-a-side"].waitForExistence(timeout: 10), "football stays")
        XCTAssertFalse(app.staticTexts["Pickup at the Cage"].exists, "the basketball game is still filtered out")
        XCTAssertTrue(app.buttons["active-filter-open"].label.contains("Football"), "the section names what is on")
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "On")
    }

    /// While the filter narrows Explore the screen says so, above the list and over the map, where its words open
    /// the filter's form as they do on the list, and the line's Reset lifts it.
    @MainActor
    func testTheFilterLineSaysWhatIsOnAndResets() {
        relaunchAsGuest()
        let line = app.buttons["active-filter-open"]
        XCTAssertTrue(app.staticTexts["Pickup at the Cage"].waitForExistence(timeout: 5))
        XCTAssertFalse(line.exists, "nothing is said at the defaults")
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "Off")

        chooseSport("football")
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the list says the filter is on")
        XCTAssertTrue(line.label.contains("Football"))
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "On")
        attachScreenshot(named: "filter-line-list")

        showMap()
        XCTAssertTrue(app.staticTexts["Sunset 5-a-side"].waitForNonExistence(timeout: 5), "the list has gone")
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the map says it too")
        XCTAssertEqual(line.frame.minX, 16, accuracy: 0.5, "from the screen's margin, like the bar's controls over it")
        attachScreenshot(named: "filter-line-map")
        line.tap()
        let form = app.navigationBars["Filters"]
        XCTAssertTrue(form.waitForExistence(timeout: 5), "over the map the section's words open the filter too")
        app.buttons["Done"].tap()
        XCTAssertTrue(form.waitForNonExistence(timeout: 5))
        XCTAssertTrue(line.waitForExistence(timeout: 5), "nothing was changed in the form")
        app.buttons["active-filter-reset"].tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 5), "Reset lifts the filter")
        XCTAssertTrue(app.descendants(matching: .any)["Pickup at the Cage"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons["events-filter"].value as? String, "Off")
    }

    /// The badminton tournament's tile in Explore's carousel (`AccessibilityIdentifiers.tournamentRow`).
    private static let badmintonOpenRow = "tournament-row-mock-tournament-badminton-open"

    /// Whether a tile stands anywhere in Explore's tournaments carousel. The row is lazy, so a tile beyond the
    /// screen's edge is looked for by swiping the carousel towards its end.
    @MainActor
    private func tournamentsCarouselHolds(_ identifier: String) -> Bool {
        let carousel = app.scrollViews["tournament-carousel"]
        XCTAssertTrue(carousel.waitForExistence(timeout: 5), "the tournaments stand in a carousel")
        let tile = app.buttons[identifier]
        var swipes = 0
        while !tile.waitForExistence(timeout: 1), swipes < 3 {
            carousel.swipeLeft()
            swipes += 1
        }
        return tile.exists
    }

    /// The filter is the screen's: a sport chosen there leaves the groups and the tournaments of that sport, in the
    /// carousels and on the map.
    @MainActor
    func testTheFilterNarrowsGroupsAndTournamentsToo() {
        relaunchAsGuest()
        let kickers = app.buttons[MockIDs.kickersRow]
        let runners = app.buttons[MockIDs.runnersRow]
        XCTAssertTrue(kickers.waitForExistence(timeout: 5))
        XCTAssertTrue(runners.waitForExistence(timeout: 5), "a running group stands in the carousel at the defaults")
        XCTAssertTrue(app.buttons[MockIDs.kickersCupRow].waitForExistence(timeout: 5))
        XCTAssertTrue(tournamentsCarouselHolds(Self.badmintonOpenRow),
                      "and a badminton tournament in the tournaments' carousel")

        showMap()
        let badminton = mapPin("Moabit Badminton Open")
        XCTAssertTrue(badminton.waitForExistence(timeout: 10), "every tournament taking entries stands on the map")
        chooseSport("football")
        XCTAssertTrue(badminton.waitForNonExistence(timeout: 5), "a tournament of another sport leaves the map")
        XCTAssertTrue(mapPin("Kickers Cup").waitForExistence(timeout: 5), "a football tournament stays")

        app.segmentedControls["events-presentation"].buttons["list.bullet"].tap()
        XCTAssertTrue(kickers.waitForExistence(timeout: 5), "the football group stays in the carousel")
        XCTAssertTrue(runners.waitForNonExistence(timeout: 5), "the running group is filtered out")
        XCTAssertTrue(app.buttons[MockIDs.kickersCupRow].waitForExistence(timeout: 5), "and so stays the football tournament")
        XCTAssertFalse(tournamentsCarouselHolds(Self.badmintonOpenRow),
                       "the badminton tournament is filtered out of the carousel, to its end")
    }
}
