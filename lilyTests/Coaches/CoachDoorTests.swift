import Foundation
import Testing
@testable import lily

/// The ways into coaching on the Coaches root: what a tap on the door comes to for a guest, a caller who is no
/// coach and a coach, the ask that waits through a sign-in and for the backend's answer, and the ask made on the
/// profile. Log lines are pinned by count plus fragment. Where the door stands is `CoachDoorPlacementTests`; how
/// long an ask waits, and what it never opens under, is `CoachDoorWaitTests`.
@MainActor
struct CoachDoorTests {
    private let harness = CoachDoorHarness()
    private let userID = TestFixtures.user.id
    private let own = Coach.fixture(id: TestFixtures.user.id, weeklyHours: [.fixture()])

    /// The guest's sign-in landed, as the root learns of it: the caller changed, the sheet closed itself.
    private func signIn(through door: CoachDoor) {
        harness.identity.currentUserID = userID
        door.settle()
        harness.dismissSheet(of: door)
    }

    // MARK: A tap on the door

    @Test func aCallerWhoIsNoCoachGetsTheFlow() {
        harness.answer()
        let door = harness.makeDoor()
        door.settle()

        door.open()

        #expect(door.sheet == .wizard && door.ask == nil && harness.wizards.values.count == 1)
        #expect(door.wizard === harness.wizards.values.first)
    }

    /// The card was drawn before the caller's coach answered: a coach goes to the pane they have, not the flow.
    @Test func aCoachIsShownTheirPaneInstead() {
        harness.answer(coach: own)
        let door = harness.makeDoor()

        door.open()

        #expect(door.sheet == nil && door.wizard == nil && harness.navigation.coachesSegment == .coaching)
    }

    /// One sheet at a time: a second ask over a sheet that is up opens nothing and loses nothing.
    @Test func nothingOpensOverASheetThatIsUp() {
        let door = harness.makeGuestDoor()
        door.open()

        door.open()

        #expect(door.sheet == .signIn && door.ask == .signIn)
        #expect(harness.logger.count(in: .coaches, at: .debug, mentioning: "a sheet is already up") == 1)
        #expect(harness.logger.count(in: .auth, at: .info, mentioning: "Sign-in asked for") == 1)
    }

    /// The flow's close is booked with the flow, once, and the next tap makes a new one.
    @Test func closingTheFlowBooksItsCloseAndTheNextTapMakesANewFlow() {
        harness.answer()
        let door = harness.makeDoor()
        door.open()

        harness.dismissSheet(of: door)
        #expect(door.wizard == nil && door.ask == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "wizard abandoned") == 1)

        door.open()
        #expect(harness.wizards.values.count == 2 && door.wizard === harness.wizards.values.last)
    }

    // MARK: The ask that waits

    /// A guest signs in and the flow opens by itself, once the backend has said they are no coach: the answer
    /// arrives after the sign-in, and nothing is guessed before it.
    @Test func aGuestsAskIsKeptThroughTheSignInAndOpensTheFlowOnceTheBackendAnswered() {
        let door = harness.makeGuestDoor()
        door.open()
        #expect(door.sheet == .signIn && door.ask == .signIn && door.wizard == nil)

        signIn(through: door)
        #expect(door.ask == .answer && door.sheet == nil, "signed in, but nobody knows yet whether they coach")
        #expect(door.placement == .hidden, "and nothing is offered meanwhile")
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "kept through the sign-in") == 1)

        harness.answer()
        door.settle()

        #expect(door.sheet == .wizard && door.ask == nil && harness.wizards.values.count == 1)
        door.settle()
        #expect(harness.wizards.values.count == 1, "the ask is answered once")
    }

    /// The answer was there before the sheet had gone: the flow follows the sheet at once.
    @Test func anAnswerThatCameBeforeTheSheetWentOpensTheFlowAsItGoes() {
        let door = harness.makeGuestDoor()
        door.open()
        harness.identity.currentUserID = userID
        harness.answer()
        door.settle()
        #expect(door.sheet == .signIn && harness.wizards.values.isEmpty, "never over the sheet that is still up")

        harness.dismissSheet(of: door)

        #expect(door.sheet == .wizard && door.ask == nil)
    }

    @Test func aGuestWhoTurnsOutToBeACoachLandsOnTheirPane() {
        let door = harness.makeGuestDoor()
        door.open()
        signIn(through: door)

        harness.answer(coach: own)
        door.settle()

        #expect(door.sheet == nil && door.ask == nil && harness.wizards.values.isEmpty)
        #expect(harness.navigation.coachesSegment == .coaching)
    }

    /// Closed without a sign-in, the ask goes with the sheet: a later sign-in opens nothing by itself.
    @Test func theAskIsDroppedWhenTheSignInSheetIsClosed() {
        let door = harness.makeGuestDoor()
        door.open()

        harness.dismissSheet(of: door)
        #expect(door.ask == nil && door.sheet == nil)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "the sign-in was closed") == 1)

        harness.identity.currentUserID = userID
        harness.answer()
        door.settle()
        #expect(door.sheet == nil && harness.wizards.values.isEmpty)
    }

    /// The read failed: nobody knows whether the caller is a coach, so nothing opens, now or on a later answer.
    @Test func theAskIsDroppedWhenTheBackendsAnswerFails() {
        let door = harness.makeGuestDoor()
        door.open()
        signIn(through: door)

        harness.store.loadFailed = true
        door.settle()
        #expect(door.ask == nil && door.sheet == nil)
        #expect(harness.logger.count(in: .coaches, at: .warning, mentioning: "could not be read") == 1)

        harness.answer()
        door.settle()
        #expect(door.sheet == nil && harness.wizards.values.isEmpty)
    }

    /// The ways a caller turns away from the Coaches root while an ask waits.
    enum Turn: CaseIterable {
        case anotherTab, aPushedPage, theProfile
    }

    /// The flow is presented over the tab's root: a caller who went elsewhere before the answer, or raised the
    /// profile over the root, is not followed. The occasion moves with each, so the tab settles the door at once.
    @Test(arguments: Turn.allCases)
    func theAskIsDroppedWhenTheCallerLeavesTheRootBeforeTheAnswer(turn: Turn) {
        let door = harness.makeGuestDoor()
        door.open()
        signIn(through: door)
        #expect(!door.occasion.hasLeftRoot)

        switch turn {
        case .anotherTab: harness.navigation.selectedTab = .home
        case .aPushedPage: harness.navigation.pushOnCoaches(CoachDestination(id: "coach-1"))
        case .theProfile: harness.navigation.isProfilePresented = true
        }
        #expect(door.occasion.hasLeftRoot)
        door.settle()
        harness.answer()
        door.settle()

        #expect(door.ask == nil && door.sheet == nil && harness.wizards.values.isEmpty)
        #expect(harness.logger.count(in: .coaches, at: .info, mentioning: "moved on before the answer") == 1)
    }

    @Test func theAskIsDroppedWhenTheSessionEndsBeforeTheAnswer() {
        let door = harness.makeGuestDoor()
        door.open()
        signIn(through: door)

        harness.identity.currentUserID = nil
        door.settle()

        #expect(door.ask == nil && door.sheet == nil)
    }

    // MARK: The ask made elsewhere

    /// The profile's row asks through the navigation; the root's door takes the ask once and answers it as a tap.
    @Test func anAskMadeOnTheProfileIsTakenOnceAndOpensTheFlow() {
        harness.answer()
        let door = harness.makeDoor()
        door.settle()
        harness.navigation.selectedTab = .home

        harness.navigation.requestCoachWizard()
        #expect(door.occasion.isAskedFromElsewhere && harness.navigation.selectedTab == .coaches)
        door.settle()

        #expect(door.sheet == .wizard && !harness.navigation.pendingCoachWizard)
        harness.dismissSheet(of: door)
        door.settle()
        #expect(door.sheet == nil && harness.wizards.values.count == 1, "the ask leaves nothing behind")
    }

    @Test func anAskMadeElsewhereShowsACoachTheirPane() {
        harness.answer(coach: own)
        let door = harness.makeDoor()

        harness.navigation.requestCoachWizard()
        door.settle()

        #expect(door.sheet == nil && harness.wizards.values.isEmpty)
        #expect(harness.navigation.coachesSegment == .coaching && !harness.navigation.pendingCoachWizard)
    }

    /// What the root watches: the door is settled again whenever the caller, the backend's answer or an ask from
    /// elsewhere changes, and, only while an ask waits, when the caller leaves the root.
    @Test func theOccasionMovesWithEverythingAnAskIsJudgedBy() {
        let door = harness.makeGuestDoor()
        door.open()
        var seen = [door.occasion]
        let steps: [() -> Void] = [
            { harness.identity.currentUserID = userID },
            { harness.navigation.pushOnCoaches(CoachDestination(id: "coach-1")) },
            { harness.dismissSheet(of: door) },
            { harness.navigation.pendingCoachWizard = true },
            { harness.store.loadFailed = true },
            { harness.answer() },
            { harness.answer(coach: own) },
        ]

        for step in steps {
            step()
            seen.append(door.occasion)
        }

        #expect(seen[1] == seen[2], "with no ask waiting for an answer, where the caller stands moves nothing")
        #expect(seen[3].hasLeftRoot && Set(seen).count == steps.count, "every other step is another occasion")
    }
}
