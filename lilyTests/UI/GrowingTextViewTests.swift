import SwiftUI
import Testing
import UIKit
@testable import lily

/// The pure parts of the composer's field: how tall it is for its text, and how a UIKit key's modifiers read in SwiftUI.
struct GrowingTextViewTests {
    @Test func theHeightSpansOneLineToTheLineLimit() {
        let height = { GrowingTextView.Metrics.height(fitting: $0, lineHeight: 22, maxLines: 5) }
        #expect(height(0) == 22, "an empty field is one line tall")
        #expect(height(10) == 22)
        #expect(height(66) == 66, "three lines take three lines")
        #expect(height(400) == 110, "past the limit the field scrolls")
        #expect(GrowingTextView.Metrics.height(fitting: 400, lineHeight: 22, maxLines: 0) == 22, "a limit under one line is one")
    }

    /// The transcript answers a tap on the status bar; UIKit ignores the tap while a second scroll view claims it too.
    @MainActor
    @Test func theFieldLeavesTheStatusBarTapToTheTranscript() {
        #expect(PlaceholderTextView().scrollsToTop == false)
    }

    /// A focus asked for and withdrawn before the deferred turn (a cover opening over the composer) leaves the
    /// keyboard down: the turn looks at what is wanted then.
    @MainActor
    @Test func aFocusWithdrawnBeforeTheDeferredTurnIsNotTaken() {
        let view = PlaceholderTextView()
        #expect(!view.takeFocusIfWanted(), "nothing was asked")

        view.wantsFocus = true
        view.wantsFocus = false
        #expect(!view.takeFocusIfWanted() && !view.isFirstResponder)

        view.wantsFocus = true
        #expect(view.takeFocusIfWanted(), "a focus still wanted is taken")
    }

    /// A field over `owner`'s text, wired as the composer wires them.
    @MainActor
    private func makeField(for owner: OwnedText) -> (view: PlaceholderTextView, coordinator: GrowingTextView.Coordinator) {
        let binding = Binding(get: { owner.text }, set: { owner.text = $0 })
        return (PlaceholderTextView(), GrowingTextView.Coordinator(text: binding, isFocused: .constant(true)))
    }

    /// The user's keystroke: the field holds `text` and reports it, as the text view's delegate does.
    @MainActor
    private func type(_ text: String, into field: (view: PlaceholderTextView, coordinator: GrowingTextView.Coordinator)) {
        field.view.text = text
        field.coordinator.textViewDidChange(field.view)
    }

    /// A text the owner set is taken inside the update: a draft is on screen in the room's first frame, and a
    /// sent draft empties the field at once, whatever it holds.
    @MainActor
    @Test func aTextTheOwnerSetIsTakenAtOnce() {
        let owner = OwnedText("a draft")
        let field = makeField(for: owner)

        field.coordinator.settle(field.view, on: "a draft")
        #expect(field.view.text == "a draft")

        type("a draft, longer", into: field)
        field.coordinator.settle(field.view, on: "a draft, longer")
        owner.text = ""
        field.coordinator.settle(field.view, on: "")

        #expect(field.view.text.isEmpty)
    }

    /// Inside an update a binding answers the text it was made with, which can be older than a keystroke the
    /// field has reported since: an earlier report of its own, or the text the last update saw. Neither is
    /// taken: the keystroke stays, in the field and with its owner.
    @MainActor
    @Test func aFieldKeepsTheKeystrokeAnUpdateHasNotSeenYet() async {
        let owner = OwnedText("")
        let field = makeField(for: owner)
        type("L", into: field)
        type("Li", into: field)

        field.coordinator.settle(field.view, on: "L")
        #expect(field.view.text == "Li", "the field's own earlier report is not taken over what it holds")
        type("Lin", into: field)
        field.coordinator.settle(field.view, on: "L")
        #expect(field.view.text == "Lin", "nor is the text the last update saw")
        await drain()

        #expect(field.view.text == "Lin" && owner.text == "Lin")
    }

    /// Where the owner did set the field's own earlier text again (a keystroke it refused), the update cannot
    /// tell: the field takes it once the update is over, when the binding answers what the owner holds.
    @MainActor
    @Test func anOwnersReturnToAnEarlierTextIsTakenOnceTheUpdateIsOver() async {
        let owner = OwnedText("")
        let field = makeField(for: owner)
        type("L", into: field)
        type("Li", into: field)
        owner.text = "L"

        field.coordinator.settle(field.view, on: "L")
        #expect(field.view.text == "Li")
        await drain()

        #expect(field.view.text == "L")
    }

    @Test func uiKitModifiersMapToSwiftUIOnes() {
        #expect(EventModifiers(UIKeyModifierFlags()).isEmpty)
        #expect(EventModifiers(.shift) == .shift)
        #expect(EventModifiers([.shift, .command]) == [.shift, .command])
        #expect(EventModifiers([.control, .alternate, .alphaShift, .numericPad]) == [.control, .option, .capsLock, .numericPad])
    }
}

/// The text the field's owner holds, read through the binding as the composer's draft is.
@MainActor
private final class OwnedText {
    var text: String

    init(_ text: String) {
        self.text = text
    }
}
