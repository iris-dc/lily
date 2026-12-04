import Foundation
import Testing
@testable import lily

@MainActor
@Suite("EventPanelAction")
struct EventPanelActionTests {
    private let now = EventDetailHarness.now
    private let me = TestFixtures.user.id
    private var soon: Date { now.addingTimeInterval(3_600) }

    private func action(_ event: SportEvent, userID: String?) -> EventPanelAction {
        EventPanelAction(event: event, userID: userID, now: now)
    }

    @Test("A signed-in caller gets the detail's own offers")
    func signedIn() {
        #expect(action(.fixture(startsAt: soon), userID: me) == .join)
        #expect(action(.fixture(startsAt: soon, isJoined: true), userID: me) == .leave)
        #expect(action(.fixture(capacity: 2, participants: 2, startsAt: soon), userID: me) == .full)
        #expect(action(.fixture(startsAt: soon, hostUserId: me, isJoined: true), userID: me) == .hosting)
    }

    @Test("A guest is offered the join of a game with room, which leads to sign-in")
    func guest() {
        #expect(action(.fixture(startsAt: soon), userID: nil) == .signIn)
        #expect(action(.fixture(capacity: nil, participants: 30, startsAt: soon), userID: nil) == .signIn)
    }

    @Test("A guest's join is drawn as a member's, so signing in swaps nothing; every other offer is drawn as itself")
    func drawn() {
        #expect(EventPanelAction.signIn.drawn == .join)
        for action in [EventPanelAction.join, .leave, .full, .hosting, .none] {
            #expect(action.drawn == action)
        }
    }

    @Test("A guest is offered nothing on a full game")
    func guestOnAFullGame() {
        #expect(action(.fixture(capacity: 2, participants: 2, startsAt: soon), userID: nil) == .none)
    }

    @Test("A started game offers nothing to anyone but its host", arguments: [TestFixtures.user.id, nil])
    func started(userID: String?) {
        let started = SportEvent.fixture(startsAt: now.addingTimeInterval(-60))
        #expect(action(started, userID: userID) == .none)
    }

    @Test("The view model offers what the rule says for the event it holds, and takes the list's newer copy quietly")
    func throughTheViewModel() {
        let listed = SportEvent.fixture(id: "e", startsAt: soon)
        let harness = EventDetailHarness(event: listed)
        #expect(harness.viewModel.panelAction == .join)

        harness.viewModel.show(.fixture(id: "e", startsAt: soon, isJoined: true))
        #expect(harness.viewModel.panelAction == .leave)
        #expect(harness.replaced.isEmpty, "the list is not told about its own copy")

        harness.viewModel.show(.fixture(id: "other", startsAt: soon))
        #expect(harness.viewModel.event.id == "e", "another event's copy is not this page's")
    }
}
