import XCTest

/// Shared launch and helpers of the UI test classes. The app starts on the landing with the session reset, mock
/// location, mock auth and mock events (mirroring `AppConfig.LaunchArguments`; the test target cannot import the app
/// module), so no run depends on the Cognito pool or a running backend. The app is pinned to English, which keeps the
/// copy assertions independent of the Mac's language list, which the simulator inherits (`AppleLanguages`); the region
/// stays the simulator's, so distances and currency symbols follow it. The aurora is frozen on its first frame: its
/// 30 fps redraw kept the simulator's compositor at two fifths of a core on a Mac and starved the GitHub runner, which
/// renders in software, into launch and snapshot timeouts.
class LilyUITestCase: XCTestCase {
    /// The app under test, launched by the first line that asks for it: a test that needs another mock scene names
    /// its arguments first (`relaunch(appending:)`) and the app then starts once, in that scene.
    var app: XCUIApplication {
        if !isLaunched { launch() }
        return application
    }

    private let application = XCUIApplication()
    private var isLaunched = false

    /// What every launch passes; a relaunch that replaces the arguments starts from here.
    static let launchArguments = ["-reset-session", "-mock-location", "-mock-auth", "-mock-events", "-freeze-aurora",
                                  "-app-language", "en"]

    override func setUpWithError() throws {
        continueAfterFailure = false
        application.launchArguments = Self.launchArguments
    }

    private func launch() {
        isLaunched = true
        application.launch()
    }

    /// Relaunches with one more argument, for a launch that needs another mock behaviour.
    @MainActor
    func relaunch(appending argument: String) {
        relaunch(appendingArguments: [argument])
    }

    /// Relaunches with more arguments, for a flag that takes a value (`-mock-user-id <sub>`).
    @MainActor
    func relaunch(appendingArguments arguments: [String]) {
        relaunch(withArguments: application.launchArguments + arguments)
    }

    /// Launches with exactly `arguments`: again when the app runs, for the first time when nothing has asked for it yet.
    @MainActor
    func relaunch(withArguments arguments: [String]) {
        if isLaunched { application.terminate() }
        application.launchArguments = arguments
        launch()
    }

    /// Opens the Home tab and waits for its root.
    @MainActor
    func openHomeTab() {
        openTab(titled: "Home")
    }

    /// Opens the Chats tab (the inbox row and the caller's rooms) and waits for its root.
    @MainActor
    func openChatsTab() {
        openTab(titled: "Chats")
    }

    @MainActor
    func openExploreTab() {
        openTab(titled: "Explore")
    }

    /// Opens the Coaches tab (Find's search field over the coach cards) and waits for its root.
    @MainActor
    func openCoachesTab() {
        openTab(titled: "Coaches")
    }

    /// Tab titles double as the roots' navigation titles, so one name finds both.
    @MainActor
    private func openTab(titled title: String) {
        selectTab(title)
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 5))
    }

    /// Selects a tab and asserts nothing about the screen it shows: for a tab whose stack is not at its root (the
    /// Chats stack under the inbox, which hides the tab bar), where the root's title is not what appears. The iPhone's
    /// bar is a `tabBar`; the iPad's top bar exposes each tab as a plain button nested in another with the same label
    /// and no `tabBar` around them, so the fallback takes the first button with that exact label.
    @MainActor
    func selectTab(_ title: String) {
        let inBar = app.tabBars.buttons[title]
        var isInBar = inBar.waitForExistence(timeout: 3)
        if !isInBar, expandMinimisedTabBar() {
            isInBar = inBar.waitForExistence(timeout: 3)
        }
        let tab = isInBar ? inBar : app.buttons.matching(NSPredicate(format: "label == %@", title)).firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 10))
        tab.tap()
    }

    /// A screen scrolled down has minimised the tab bar (iOS 26 `tabBarMinimizeBehavior`): the bar keeps only the
    /// selected tab, a pill whose value reads "Collapsed", and the other tabs' buttons leave the hierarchy. A scroll
    /// back up restores the bar only while the content is taller than the screen (a detail that shrank after a write
    /// fits a tall simulator and stays put), so the pill is tapped instead, which expands the bar either way. Asked
    /// only once the wanted tab was not found: right after a sign-in the appearing bar reports a pill for a moment
    /// and a tap on it misses. Answers whether a pill was there.
    @MainActor
    private func expandMinimisedTabBar() -> Bool {
        let pill = app.tabBars.buttons.matching(NSPredicate(format: "value == %@", "Collapsed")).firstMatch
        guard pill.exists else { return false }
        pill.tap()
        XCTAssertTrue(pill.waitForNonExistence(timeout: 5), "a tap on the minimised tab bar expands it")
        return true
    }

    /// The first element whose label contains `text`; for texts that a control folds into its own label.
    @MainActor
    func labelled(_ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Drags the content up until `element` is in the accessibility tree, for a `Form` row below the fold while a field
    /// has the keyboard: an off-screen row is not in the tree at all, and `swipeUp()` starts 100 pt under the window's
    /// centre, which on a 6.1-inch phone is the keyboard's predictive bar, where a swipe scrolls nothing. The drag runs
    /// through the upper half instead, and a `Form` dismisses the keyboard on the scroll.
    @MainActor
    func dragUpUntilExists(_ element: XCUIElement, maxDrags: Int = 4) {
        var drags = 0
        while !element.waitForExistence(timeout: 1) && drags < maxDrags {
            dragUpOnce()
            drags += 1
        }
        XCTAssertTrue(element.exists, "element never scrolled into the accessibility tree")
    }

    /// One upper-half drag: the screen's centre may be keyboard, where a swipe scrolls nothing.
    @MainActor
    func dragUpOnce() {
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.15))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45))
            .press(forDuration: 0.05, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
    }

    /// Pulls the content down, slowly, from the upper half of the screen so a `.refreshable` fires: a quick
    /// `swipeDown()` may not pass its threshold, and the pull ends above the tab bar.
    @MainActor
    func pullToRefresh() {
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.3))
            .press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Waits for `element` to become enabled: a CI runner can be two to three times slower than a developer Mac, so an
    /// `isEnabled` read right after typing or a tap must wait.
    @MainActor
    func assertBecomesEnabled(_ element: XCUIElement, _ message: String = "", timeout: TimeInterval = 5) {
        XCTAssertTrue(element.wait(for: \.isEnabled, toEqual: true, timeout: timeout), message)
    }

    @MainActor
    func relaunchAsGuest() {
        relaunch(appending: "-start-as-guest")
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 5))
    }

    /// Taps the floating "+" on Explore (AccessibilityIdentifiers.eventsCreate): a debug build offers every kind, so
    /// the tap opens the menu of "New ..." items, whoever is signed in; `tapCreateMenuItem(_:)` picks one by title.
    @MainActor
    func tapCreateButton() {
        let create = app.buttons["events-create"]
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.tap()
    }

    /// Focuses a text field and types into it. A field that already has keyboard focus is not tapped first:
    /// `XCUIElement.tap()` resolves its target through the accessibility tree, and with the keyboard up over a scrolled
    /// transcript a row under the glass composer wins the hit and pushes its event. A coordinate touch is no answer
    /// either: a form field under the keyboard needs `tap()`, which brings it into view. A field not yet in the tree is
    /// dragged into it first (`dragUpUntilExists`): a `Form` row below the fold is not in the accessibility tree at all,
    /// and a row that shows on one phone model can be below the fold on another.
    @MainActor
    func enter(_ text: String, into field: XCUIElement) {
        if !field.waitForExistence(timeout: 5) { dragUpUntilExists(field) }
        if !field.hasKeyboardFocus {
            field.tap()
            // On the runner the focus arrives after the tap has returned, and a `typeText` before it fails with "Neither
            // element nor any descendant has keyboard focus"; a tap that scrolled the row instead of focusing it is
            // repeated once.
            if !waitForKeyboardFocus(field) {
                field.tap()
                XCTAssertTrue(waitForKeyboardFocus(field), "the field must take the keyboard focus before typing")
            }
        }
        field.typeText(text)
        if field.elementType == .secureTextField { dismissStrongPasswordPromptIfShown(retyping: text, into: field) }
    }

    /// iOS offers a strong password over a new-password field and, on a device that has never answered it, puts up
    /// "Use Strong Password?" at the first keystroke; the sheet takes the rest of the typing. Its Close (the system
    /// `xmark`; our own close buttons carry their own identifiers) keeps what landed, which is then replaced whole.
    @MainActor
    private func dismissStrongPasswordPromptIfShown(retyping text: String, into field: XCUIElement) {
        let prompt = app.staticTexts["Use Strong Password?"]
        guard prompt.waitForExistence(timeout: 1) else { return }
        app.buttons["xmark"].firstMatch.tap()
        XCTAssertTrue(prompt.waitForNonExistence(timeout: 5), "the strong-password prompt must close")
        replaceText(in: field, with: text)
    }

    /// How far inside a field's trailing edge the cursor is put. A field's capsule pads its text by 16 points
    /// (`lilyField()`), and a tap on that padding focuses nothing: a share of the width lands there on a narrow
    /// field (a match's score, 88 points wide).
    private static let fieldEdgeInset: CGFloat = 24

    /// Puts the cursor at the end of the field's text, deletes it and types the replacement; the only way to replace a
    /// field's text that does not depend on the edit menu. The focus arrives after the tap has returned, as in
    /// `enter(_:into:)`: the typing waits for it, and a tap that did not take is repeated once.
    @MainActor
    func replaceText(in field: XCUIElement, with text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), "missing text field")
        let current = field.value as? String ?? ""
        // A text view's text ends on its last line: the middle of one that holds two is the gap between them.
        let line: CGFloat = field.elementType == .textView ? 0.9 : 0.5
        let end = field.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: line))
            .withOffset(CGVector(dx: -Self.fieldEdgeInset, dy: 0))
        end.tap()
        if !waitForKeyboardFocus(field) {
            end.tap()
            XCTAssertTrue(waitForKeyboardFocus(field), "the field must take the keyboard focus before its text is replaced")
        }
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count))
        field.typeText(text)
    }

    /// Whether `field` takes the keyboard focus within `timeout`; the focus is a private attribute, so it is polled.
    @MainActor
    @discardableResult
    func waitForKeyboardFocus(_ field: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        waitUntil(field, holds: "hasKeyboardFocus == true", timeout: timeout)
    }

    /// Long-presses `row` until its context menu offers `item`, up to three times: the runner turned one press into a
    /// scroll, and waited longer for the menu than a Mac does (a second press while the menu was still opening found no
    /// row under it, so each press is given a long wait before the next).
    @MainActor
    func openContextMenu(on row: XCUIElement, until item: XCUIElement) {
        scrollUntilHittable(row)
        var presses = 0
        while !item.exists && presses < 3 {
            row.press(forDuration: 1.2)
            _ = item.waitForExistence(timeout: 8)
            presses += 1
        }
        XCTAssertTrue(item.exists, "the row's menu must offer the action")
    }

    @MainActor
    func showMap() {
        // Segments expose their SF Symbol name as identifier (DesignTokens.Symbols.map).
        app.segmentedControls["events-presentation"].buttons["map"].tap()
        XCTAssertTrue(app.maps.firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor
    func attachScreenshot(named name: String) {
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = name
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

private extension XCUIElement {
    /// The "Keyboard Focused" attribute the hierarchy dump prints; not surfaced as a property on iOS.
    var hasKeyboardFocus: Bool { (value(forKey: "hasKeyboardFocus") as? Bool) ?? false }
}
