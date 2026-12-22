import XCTest

/// A coach's photos on their page, in the mock world: Marta holds three, Daniel none. A test in an extension is
/// discovered only when `@objc`.
extension LilyCoachesTests {
    /// The first photo stands behind the top of the page and the others in a row under the numbers; a tap opens
    /// them full screen, where a swipe moves on and the menu reports the one shown.
    @objc @MainActor
    func testACoachsPhotosOpenFullScreenAndOneIsReported() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        XCTAssertTrue(app.navigationBars["Marta Kowalska"].waitForExistence(timeout: 5), "the card opens the coach's page")
        XCTAssertTrue(app.descendants(matching: .any)[PhotoIDs.pageCover].waitForExistence(timeout: 10),
                      "the first photo is the page's cover")
        let second = app.buttons[PhotoIDs.pagePhoto(1)]
        XCTAssertTrue(second.waitForExistence(timeout: 5), "the others stand in a row")
        XCTAssertFalse(app.buttons[PhotoIDs.pagePhoto(0)].exists, "which does not repeat the cover")

        second.tap()
        let count = app.staticTexts[PhotoIDs.viewerCount]
        XCTAssertTrue(count.waitForExistence(timeout: 5), "a tap opens the photos full screen")
        XCTAssertEqual(count.label, "2 of 3", "at the photo tapped")
        let viewer = app.descendants(matching: .any)[PhotoIDs.viewer]
        let shown = viewer.images["Photo 2 of 3"]
        XCTAssertTrue(shown.waitForExistence(timeout: 5), "whose page is in the viewer")
        XCTAssertEqual(shown.frame.minX, 0, accuracy: 1, "and is the one on screen")
        viewer.pinch(withScale: 2.5, velocity: 2)
        app.swipeLeft()
        XCTAssertFalse(waitUntil(count, holds: "label != '2 of 3'", timeout: 2), "a swipe moves a magnified photo, not the pages")
        viewer.doubleTap()
        app.swipeLeft()
        XCTAssertTrue(waitUntil(count, holds: "label == '3 of 3'"), "back at its own size, a swipe moves on")
        let next = viewer.images["Photo 3 of 3"]
        XCTAssertTrue(next.waitForExistence(timeout: 5), "to the next photo's page")
        XCTAssertEqual(next.frame.minX, 0, accuracy: 1, "which is the one on screen")

        app.buttons[PhotoIDs.viewerMenu].tap()
        let report = app.buttons[PhotoIDs.viewerReport]
        XCTAssertTrue(report.waitForExistence(timeout: 5), "the menu offers the report")
        report.tap()
        XCTAssertTrue(app.navigationBars["Report photo"].waitForExistence(timeout: 10), "the report flow opens for the photo")
    }

    /// The circle on a coach's page holds their profile photo: a hold on it offers the report.
    @objc @MainActor
    func testACoachsProfilePhotoIsReportedFromTheCircle() {
        tapSignInWithApple()
        openCoachesTab()
        XCTAssertTrue(app.buttons[CoachIDs.lenaRow].waitForExistence(timeout: 10), "Find lists the coaches")
        tapAfterScrolling(app.buttons[CoachIDs.martaRow])
        let circle = app.descendants(matching: .any)[PhotoIDs.pageAvatar]
        XCTAssertTrue(circle.waitForExistence(timeout: 10), "the page shows the coach's photo in the circle")
        let report = app.buttons[PhotoIDs.pageAvatarReport]
        openContextMenu(on: circle, until: report)
        report.tap()
        XCTAssertTrue(app.navigationBars["Report photo"].waitForExistence(timeout: 10), "the report flow opens for the photo")
    }

    /// A coach without photos has a page as before: no cover, no row, the numbers under the header.
    @objc @MainActor
    func testACoachWithoutPhotosHasNoCover() {
        relaunchAsGuest()
        openCoachesTab()
        let daniel = app.buttons[CoachIDs.danielRow]
        scrollUntilHittable(daniel, maxSwipes: 8)
        daniel.tap()
        XCTAssertTrue(app.descendants(matching: .any)[CoachIDs.stats].waitForExistence(timeout: 10), "the page shows the coach")
        XCTAssertFalse(app.descendants(matching: .any)[PhotoIDs.pageCover].exists, "with no cover")
        XCTAssertFalse(app.buttons[PhotoIDs.pagePhoto(1)].exists, "and no row of photos")
    }
}
