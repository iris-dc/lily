import Foundation
import Testing
@testable import lily

/// Where the way into coaching stands on Find: the card first, the quiet row once the caller put the card away on
/// this device, and neither for a coach, while nobody knows whether the caller is one, or before the device was
/// asked what it kept for them (`recall()`, the tab's word as it appears and for every new caller).
@MainActor
struct CoachDoorPlacementTests {
    private let harness = CoachDoorHarness()
    private let userID = TestFixtures.user.id
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])

    /// The card stands first until the caller says "Not now"; from then on, and in every later shell on this
    /// device, the quiet row under the list.
    @Test func theDoorIsTheCardUntilItIsPutAwayAndTheRowFromThenOn() {
        harness.answer()
        let door = harness.makeDoor()
        door.recall()
        #expect(door.placement == .card)

        door.putCardAway()
        door.putCardAway()
        #expect(door.placement == .row && harness.hints.putAway == [userID])
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "card put away") == 1)

        let later = harness.makeDoor()
        later.recall()
        later.recall()
        #expect(later.placement == .row, "what the device kept is read as the tab appears")
        #expect(harness.hints.reads == [userID, userID], "once per door and caller")
    }

    /// Find draws the door and reads nothing: until the tab had the door recall the caller's answer the door is
    /// not offered, so a card put away never shows, and a door the tab made again and did not keep costs no file.
    @Test func drawingTheDoorReadsNothingFromTheDevice() {
        harness.answer()
        harness.hints.putAway = [userID]
        let door = harness.makeDoor()

        #expect(door.placement == .hidden)
        door.settle()
        door.open()
        #expect(door.sheet == .wizard && door.placement == .hidden && harness.hints.reads.isEmpty)

        door.recall()
        #expect(door.placement == .row && harness.hints.reads == [userID])
    }

    /// A guest who put the card away and then signs in is another caller: the hint is read again, for them.
    @Test func theHintIsEachCallersOwn() {
        let door = harness.makeGuestDoor()
        #expect(door.placement == .card, "a guest is offered the way to sign in")
        door.putCardAway()
        #expect(door.placement == .row)

        harness.identity.currentUserID = userID
        harness.answer()
        #expect(door.placement == .hidden, "the guest's answer is not the new caller's")
        door.recall()
        door.settle()

        #expect(door.placement == .card && harness.hints.reads == [nil, userID])
        #expect(harness.hints.putAway == [nil], "the guest's answer stays the guest's")
    }

    /// Neither card nor row for a coach, nor while nobody knows whether the caller is one.
    @Test func theDoorIsOfferedOnlyOnceTheBackendSaidNoCoach() {
        let door = harness.makeDoor()
        door.recall()
        #expect(door.placement == .hidden, "the own-coach read has not answered")

        harness.store.loadFailed = true
        #expect(door.placement == .hidden, "nor after it failed")

        harness.answer()
        #expect(door.placement == .card)

        harness.answer(coach: own)
        #expect(door.placement == .hidden, "a coach has the Coaching pane instead")
    }
}
