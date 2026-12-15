import XCTest

/// The system's share sheet as the accessibility tree shows it. None of its marks is public, so no one of them
/// is leaned on: the sheet is up when any of them is in the tree.
enum SystemShareMarks {
    /// The sheet's list of activities and its own bar, as the runtimes so far name them.
    static let identifiers = ["ActivityListView", "UIActivityContentView"]
    /// What the system offers for a link whatever is installed, in the system's English. In the sheet each is a
    /// cell, which no control of the app's that says the same is.
    static let activities = ["Copy", "Add to Reading List"]
}

/// What every class that raises the system's share does with it. In its own file because the base file is at
/// its length limit.
extension LilyUITestCase {
    /// The system's share sheet, by whichever of its marks the runtime carries.
    @MainActor
    var systemShare: XCUIElement {
        let marks = NSPredicate(format: "identifier IN %@ OR (elementType == %d AND label IN %@)",
                                SystemShareMarks.identifiers,
                                Int(XCUIElement.ElementType.cell.rawValue),
                                SystemShareMarks.activities)
        return app.descendants(matching: .any).matching(marks).firstMatch
    }

    @MainActor
    func assertTheSystemShareIsUp(_ message: String) {
        XCTAssertTrue(systemShare.waitForExistence(timeout: 10), message)
    }

    /// The system's sheet has no Close of its own on every runtime: a tap outside it, on the region that
    /// dismisses it, takes it down. On a phone that is above the sheet; where the sheet is a popover the caller
    /// names a point clear of it.
    @MainActor
    func closeTheSystemShare(tappingAt outside: CGVector = CGVector(dx: 0.5, dy: 0.08)) {
        app.coordinate(withNormalizedOffset: outside).tap()
        XCTAssertTrue(systemShare.waitForNonExistence(timeout: 10), "a tap outside the system's share closes it")
    }
}
