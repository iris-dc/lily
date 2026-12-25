import XCTest

/// Reaching an element by scrolling until it can be hit, in its own file so the base class stays under the
/// file-length limit. Every ask goes through `isOnScreenAndHittable`.
extension LilyUITestCase {
    /// `dragUpUntilExists` for a row that already counts as existing while the keyboard covers it (so that
    /// helper runs no drag): the same upper-half drags until the element is hittable, with the `Form`
    /// dismissing the keyboard on the scroll. Hittability is asked only once the keyboard is down, and only of an
    /// element that is on the screen (`isOnScreenAndHittable`), and each ask carries a short settle wait, so a
    /// mid-deceleration read on a slow runner never triggers an overshoot drag.
    @MainActor
    func dragUpUntilHittable(_ element: XCUIElement, maxDrags: Int = 6) {
        var drags = 0
        while (app.keyboards.firstMatch.exists || !isHittableSoon(element)) && drags < maxDrags {
            dragUpOnce()
            drags += 1
        }
        XCTAssertTrue(isHittableSoon(element, timeout: 3), "element never dragged into a hittable position")
    }

    /// Whether the element settles hittable within the wait: `waitForExistence`'s shape for hittability, as a
    /// loop of guarded reads. A predicate expectation over `hittable` asks XCTest about the element wherever it is.
    @MainActor
    private func isHittableSoon(_ element: XCUIElement, timeout: TimeInterval = 1) -> Bool {
        holdsSoon(timeout: timeout) { isOnScreenAndHittable(element) }
    }

    /// Whether `condition` comes to hold within the wait, asked again every tenth of a second: for what a
    /// predicate cannot read of an element, its frame for one.
    @MainActor
    func holdsSoon(timeout: TimeInterval = 5, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            usleep(100_000)
        } while Date() < deadline
        return false
    }

    /// Whether the element can be hit right now, asked of XCTest only when its middle is on the screen and clear of
    /// the keyboard. Asked about an element that is not (below the fold, under the keyboard), XCTest can fail to
    /// determine it ("activation point invalid and no suggested hit points") and records that as a test failure
    /// instead of answering false.
    @MainActor
    func isOnScreenAndHittable(_ element: XCUIElement) -> Bool {
        guard element.exists else { return false }
        let frame = element.frame
        let middle = CGPoint(x: frame.midX, y: frame.midY)
        guard !frame.isEmpty, app.frame.contains(middle) else { return false }
        let keyboard = app.keyboards.firstMatch
        if keyboard.exists, keyboard.frame.contains(middle) { return false }
        return element.isHittable
    }

    /// The way a scroll-until loop moves the content: `up` reaches content further down, `down` content above.
    enum ScrollDirection {
        case up
        case down
    }

    /// Swipes in `direction` until `element` is in the accessibility tree and hittable, at most `maxSwipes` times, and
    /// fails when it never is. Kept as an explicit `while`: a `for … where` guard does not reliably run its check or
    /// its swipe here.
    @MainActor
    func scrollUntilHittable(_ element: XCUIElement,
                             _ message: String = "element never scrolled into a hittable position",
                             direction: ScrollDirection = .up,
                             maxSwipes: Int = 8) {
        var swipes = 0
        while !isOnScreenAndHittable(element) && swipes < maxSwipes {
            switch direction {
            case .up: app.swipeUp()
            case .down: app.swipeDown()
            }
            swipes += 1
        }
        XCTAssertTrue(isOnScreenAndHittable(element), message)
    }

    /// Whether the element comes to stand within the wait, wherever that is, on screen or below the fold: its
    /// frame is the same a quarter of a second on, and `holds` by then.
    @MainActor
    func waitUntilStill(_ element: XCUIElement, timeout: TimeInterval = 5, and holds: () -> Bool = { true }) -> Bool {
        var previous = element.frame
        for _ in 0..<Int(timeout * 4) {
            usleep(250_000)
            let current = element.frame
            if current == previous && holds() { return true }
            previous = current
        }
        return false
    }

    /// Taps `element` once it stands clear over the keyboard: a tap aimed at something the keyboard covers, or
    /// at its edge, types a key instead. With no keyboard up it is scrolled into reach like any other.
    @MainActor
    func tapOverTheKeyboard(_ element: XCUIElement) {
        let keyboard = app.keyboards.firstMatch
        var drags = 0
        while keyboard.exists, element.frame.maxY > keyboard.frame.minY - 50, drags < 6 {
            dragUpOnce()
            drags += 1
        }
        if !keyboard.exists { scrollUntilHittable(element) }
        element.tap()
    }

    /// The map camera animates to frame every pin; tapping before it settles hits a stale frame.
    @MainActor
    func waitUntilHittableAndStill(_ element: XCUIElement, timeout: TimeInterval = 10) {
        XCTAssertTrue(waitUntilStill(element, timeout: timeout, and: { isOnScreenAndHittable(element) }),
                      "element never settled into a hittable position")
    }

    /// A week slides in under an arrow's tap: a cell of it is judged once it has come to stand.
    @MainActor
    func waitUntilTheWeekStands(_ cell: XCUIElement) {
        XCTAssertTrue(waitUntilStill(cell), "the week never came to stand")
    }

    /// Brings an element that has content above and below it to the middle of the screen with measured drags that
    /// carry no momentum, judged by its frame alone: a flick sized for a row at the end of a page takes a mid-page
    /// target past the top, and XCTest is never asked whether a control under a bar can be hit. The element must be in
    /// the tree already (a plain stack reports the frames of what is below the fold); content that stops moving is at
    /// its end, where the element rests clear of the bars or the drags failed. A drag starts where the page takes
    /// it (`dragStart()`).
    @MainActor
    func dragToMiddle(_ element: XCUIElement, maxDrags: Int = 6) {
        let screen = app.frame
        let reach = screen.height * 0.3
        var offset = element.frame.midY - screen.midY
        var drags = 0
        while abs(offset) > screen.height * 0.15 && drags < maxDrags {
            let distance = max(-reach, min(reach, offset))
            let start = dragStart()
            let end = start.withOffset(CGVector(dx: 0, dy: -distance))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
            drags += 1
            let reached = element.frame.midY - screen.midY
            guard reached != offset else { break }
            offset = reached
        }
        XCTAssertTrue(abs(element.frame.midY - screen.midY) <= screen.height * 0.35,
                      "element never dragged clear of the bars")
    }

    /// The heights a measured drag may start at, as parts of the screen's: the middle first, then ever further
    /// over and under it, each near enough for the longest drag to end on the screen.
    private static let dragStartHeights: [CGFloat] = [0.5, 0.45, 0.55, 0.4, 0.6, 0.35, 0.65]
    /// How far over and under a text input a drag keeps clear: the field's own glass round its text.
    private static let dragStartClearance: CGFloat = 12

    /// Where a measured drag starts: the screen's middle, or the nearest height over or under it where no text
    /// input stands. A press that rests on a text field is the field's, which UIKit does not take back from a
    /// control for the scroll view: a slow drag that starts on one moves nothing, where a finger's flick scrolls.
    @MainActor
    private func dragStart() -> XCUICoordinate {
        let screen = app.frame
        let inputs = textInputFrames().map { $0.insetBy(dx: 0, dy: -Self.dragStartClearance) }
        let height = Self.dragStartHeights.first { height in
            let point = CGPoint(x: screen.midX, y: screen.minY + screen.height * height)
            return !inputs.contains { $0.contains(point) }
        }
        return app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: height ?? 0.5))
    }

    @MainActor
    private func textInputFrames() -> [CGRect] {
        let types: [XCUIElement.ElementType] = [.textField, .secureTextField, .searchField, .textView]
        return types.flatMap { app.descendants(matching: $0).allElementsBoundByIndex.map(\.frame) }
    }
}
