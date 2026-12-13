import Foundation
import Testing
@testable import lily

/// The ask a guest left at the door, once signed in, while the backend has not said whether they are a coach:
/// it opens nothing under another presentation, and it waits a moment and no longer. The wait is a held sleep,
/// so no test waits on a clock. Log lines are pinned by count plus fragment.
@MainActor
struct CoachDoorWaitTests {
    private let harness = CoachDoorHarness()
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])

    /// A door whose guest asked and signed in, as the tab learns of it: the caller changed, the sheet has gone
    /// and the ask waits for the backend's answer.
    private func makeWaitingDoor() -> CoachDoor {
        let door = harness.makeGuestDoor()
        door.open()
        harness.identity.currentUserID = TestFixtures.user.id
        door.recall()
        door.settle()
        harness.dismissSheet(of: door)
        #expect(door.ask == .answer)
        return door
    }

    /// The wait is being slept on.
    private func untilTheWaitIsHeld() async {
        await settle { harness.clock.held == [AppConfig.Coaches.doorAskWait] }
    }

    private func dropped(for reason: String) -> Int {
        harness.logger.count(in: .coaches, at: .info, mentioning: "ask dropped", reason)
    }

    // MARK: Nothing else is presented

    /// The caller opened something over the root (the filter, a question, the review) and the answer lands
    /// under it: neither the flow nor the pane opens there, and the ask is over, so nothing opens later either.
    @Test(arguments: [false, true])
    func anAnswerThatFindsSomethingElsePresentedOpensNothing(isCoach: Bool) {
        let door = makeWaitingDoor()
        harness.probe.isPresenting = true

        harness.answer(coach: isCoach ? own : nil)
        door.settle()

        #expect(door.ask == nil && door.sheet == nil && harness.wizards.values.isEmpty)
        #expect(harness.navigation.coachesSegment == .find && dropped(for: "something else is presented") == 1)

        harness.probe.isPresenting = false
        door.settle()
        #expect(door.sheet == nil && harness.navigation.coachesSegment == .find, "the ask does not come back")
    }

    /// What is presented is asked when the answer is in, not before: a sheet that came and went while the read
    /// was out is no obstacle.
    @Test func aPresentationThatWentBeforeTheAnswerIsNoObstacle() {
        let door = makeWaitingDoor()
        harness.probe.isPresenting = true
        door.settle()
        #expect(door.ask == .answer, "nothing would open yet, so nothing is given up")

        harness.probe.isPresenting = false
        harness.answer()
        door.settle()

        #expect(door.sheet == .wizard && door.ask == nil && dropped(for: "something else is presented") == 0)
    }

    /// A read that failed opens nothing wherever the caller stands, and is logged as what it is.
    @Test func aFailedReadIsLoggedAsSuchUnderAnotherPresentation() {
        let door = makeWaitingDoor()
        harness.probe.isPresenting = true

        harness.store.loadFailed = true
        door.settle()

        #expect(door.ask == nil && dropped(for: "something else is presented") == 0)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "could not be read") == 1)
    }

    /// The door's own sign-in sheet, still reported as it goes, is no other presentation: the flow follows it.
    @Test func theDoorsOwnSheetGoingIsNoObstacle() {
        let door = harness.makeGuestDoor()
        door.open()
        harness.identity.currentUserID = TestFixtures.user.id
        harness.answer()
        harness.probe.isPresenting = true

        harness.dismissSheet(of: door)

        #expect(door.sheet == .wizard && door.ask == nil)
    }

    // MARK: The wait has an end

    /// No answer in time: the ask is given up, and the answer that comes later opens nothing by itself.
    @Test func anAskWaitsForTheAnswerOnlySoLong() async {
        let door = makeWaitingDoor()
        await untilTheWaitIsHeld()

        harness.clock.release()
        await settle { door.ask == nil }
        #expect(dropped(for: "no answer in time") == 1)

        harness.answer()
        door.settle()
        #expect(door.sheet == nil && harness.wizards.values.isEmpty)
        #expect(door.placement == .card, "the door is there for a tap")
    }

    /// The answer came in time: the flow opens, the wait is over, and nothing is given up after it.
    @Test func anAnswerInTimeEndsTheWait() async {
        let door = makeWaitingDoor()
        await untilTheWaitIsHeld()

        harness.answer()
        door.settle()
        #expect(door.sheet == .wizard)
        await settle { harness.clock.held.isEmpty }
        await drain()

        #expect(door.sheet == .wizard && door.wizard != nil && dropped(for: "no answer in time") == 0)
    }

    /// The wait runs from the ask: settling the door again while the read is out starts no other.
    @Test func settlingAgainDoesNotProlongTheWait() async {
        let door = makeWaitingDoor()
        await untilTheWaitIsHeld()

        door.settle()
        door.settle()
        await drain()
        #expect(harness.clock.requested == [AppConfig.Coaches.doorAskWait] && door.ask == .answer)

        harness.clock.release()
        await settle { door.ask == nil }
    }

    /// An ask given up for another reason takes its wait with it, and the next ask waits anew, on its own.
    @Test func anAskThatIsDroppedEndsItsWaitAndTheNextWaitsAnew() async {
        let door = makeWaitingDoor()
        await untilTheWaitIsHeld()

        harness.navigation.selectedTab = .home
        door.settle()
        await settle { harness.clock.held.isEmpty }
        #expect(door.ask == nil && dropped(for: "moved on") == 1)

        harness.navigation.selectedTab = .coaches
        door.open()
        #expect(door.ask == .answer)
        await untilTheWaitIsHeld()
        #expect(harness.clock.requested.count == 2)

        harness.clock.release()
        await settle { door.ask == nil }
        #expect(dropped(for: "no answer in time") == 1)
    }

    /// A door that goes (the shell made again) leaves no wait behind.
    @Test func aDoorThatGoesTakesItsWaitWithIt() async {
        var door: CoachDoor? = makeWaitingDoor()
        await untilTheWaitIsHeld()
        weak let gone = door

        door = nil

        #expect(gone == nil)
        await settle { harness.clock.held.isEmpty }
    }
}
