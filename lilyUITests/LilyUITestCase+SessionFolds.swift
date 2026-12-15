import XCTest

/// The headings of the two sections of My sessions that stand folded until they are opened, mirrored by hand
/// from `AccessibilityIdentifiers+SessionCards.swift`.
enum SessionFoldIDs {
    static let calledOff = "sessions-called-off-fold"
    static let past = "sessions-past-fold"
    /// What a heading says of itself, in English.
    static let collapsed = "Collapsed"
    static let expanded = "Expanded"
}

extension LilyUITestCase {
    /// Opens a folded section of My sessions by its heading, which is a button that says whether it is open; a
    /// section that is open already is left so. A walk that looks for a card of "Called off" or "Past" opens
    /// the section first: a folded one draws no card.
    @MainActor
    func openSessionsFold(_ heading: String) {
        let fold = app.buttons[heading]
        XCTAssertTrue(fold.waitForExistence(timeout: 10), "\(heading) stands as a heading")
        scrollUntilHittable(fold, maxSwipes: 8)
        guard (fold.value as? String) == SessionFoldIDs.collapsed else { return }
        fold.tap()
        XCTAssertTrue(waitUntil(fold, holds: "value == %@", SessionFoldIDs.expanded), "the heading opens its section")
    }
}
