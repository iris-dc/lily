import CoreGraphics
import Testing
@testable import lily

@MainActor
@Suite("WindowFoot")
struct WindowFootTests {
    @Test("A page stands on the window only on a compact stack whose root fades the tab bar away")
    func appliesOnACompactAnimatedStack() {
        #expect(WindowFoot.applies(onAnimatedStack: true, layoutMode: .compact))
        #expect(!WindowFoot.applies(onAnimatedStack: false, layoutMode: .compact), "the profile sheet's stack")
        #expect(!WindowFoot.applies(onAnimatedStack: true, layoutMode: .regular))
        #expect(!WindowFoot.applies(onAnimatedStack: true, layoutMode: .wide))
        #expect(!WindowFoot.applies(onAnimatedStack: false, layoutMode: .wide))
    }

    @Test("With no inset at the page's foot the window's whole inset is added")
    func noKeyboard() {
        #expect(WindowFoot.room(windowInset: 34, over: 0) == 34)
    }

    @Test("Under a keyboard, whose inset reaches the screen's edge, nothing is added")
    func keyboard() {
        #expect(WindowFoot.room(windowInset: 34, over: 336) == 0)
        #expect(WindowFoot.room(windowInset: 34, over: 34) == 0, "a keyboard on its way, at the window's inset")
        #expect(WindowFoot.room(windowInset: 34, over: 20) == 14, "and below it, the two meet without a hop")
    }

    @Test("A window with no inset of its own adds none")
    func homeButton() {
        #expect(WindowFoot.room(windowInset: 0, over: 0) == 0)
        #expect(WindowFoot.room(windowInset: 0, over: 260) == 0)
    }
}
