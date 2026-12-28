import XCTest

/// The system's photo library as the profile's photo page opens it: without the stand-in pick, so the page
/// itself is met. What is picked in it is the system's own, out of process, and no walk reaches it; this one
/// holds to the app's side, where the page stands and where its way back leads.
extension LilyProfileTests {
    /// The library is a page of the profile sheet's own stack, never a sheet over the sheet: it stands under its
    /// title with a way back, nothing is framed while nothing is picked, Back leads to the photo's page, which
    /// still has no photo, and the library opens from there again.
    @MainActor
    func testTheLibraryIsAPageOverThePhotosPageAndBackReturnsToIt() {
        tapSignInWithApple()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 10))
        openProfileSheet()
        let circle = app.buttons[PhotoIDs.profilePhoto]
        XCTAssertTrue(circle.waitForExistence(timeout: 10), "the profile's circle is the way to the photo")
        circle.tap()
        let photoPage = app.navigationBars["Photo"]
        XCTAssertTrue(photoPage.waitForExistence(timeout: 5), "the photo has a page of its own")

        let chooseFromLibrary = app.buttons[PhotoIDs.profileLibrary]
        XCTAssertTrue(chooseFromLibrary.waitForExistence(timeout: 5))
        chooseFromLibrary.tap()
        let library = app.navigationBars["Library"]
        XCTAssertTrue(library.waitForExistence(timeout: 10), "the library is a page pushed on the sheet's stack")
        XCTAssertFalse(app.navigationBars["Move and pinch"].exists, "nothing is framed while nothing is picked")
        library.buttons.firstMatch.tap()

        XCTAssertTrue(photoPage.waitForExistence(timeout: 5), "Back leads to the photo's page")
        XCTAssertFalse(app.buttons[PhotoIDs.profileRemove].exists, "which still has no photo to remove")
        XCTAssertTrue(chooseFromLibrary.waitForExistence(timeout: 5))
        chooseFromLibrary.tap()
        XCTAssertTrue(library.waitForExistence(timeout: 10), "and the library opens from there again")
    }
}
