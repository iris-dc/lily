import Foundation
import Testing
@testable import lily

@MainActor
@Suite("TournamentPanelAction")
struct TournamentPanelActionTests {
    private let now = Date(timeIntervalSince1970: 1_750_000_000)
    private let me = TestFixtures.user.id

    private func action(_ tournament: Tournament, userID: String?) -> TournamentPanelAction {
        TournamentPanelAction(tournament: tournament, userID: userID, now: now)
    }

    @Test("An individual joins from the panel; a team is sent to the page for its name")
    func entering() {
        #expect(action(.fixture(), userID: me) == .join)
        #expect(action(.fixture(teamSize: 5), userID: me) == .team)
    }

    @Test("A guest's join is drawn as an entrant-to-be's, so signing in swaps nothing; every other offer as itself")
    func drawn() {
        #expect(TournamentPanelAction.signIn.drawn == .join)
        for action in [TournamentPanelAction.join, .team, .entered, .full, .closed, .none] {
            #expect(action.drawn == action)
        }
    }

    @Test("An entrant is told they are in, whether or not registration is still open")
    func entered() {
        #expect(action(.fixture(myEntryId: "entry"), userID: me) == .entered)
        #expect(action(.fixture(registrationClosesAt: now.addingTimeInterval(-60), myEntryId: "entry"), userID: me) == .entered)
    }

    @Test("A full tournament and one whose registration closed say so")
    func noRoom() {
        #expect(action(.fixture(maxEntries: 2, entryCount: 2), userID: me) == .full)
        #expect(action(.fixture(registrationClosesAt: now.addingTimeInterval(-60)), userID: me) == .closed)
        #expect(action(.fixture(status: .inProgress), userID: me) == .closed)
    }

    @Test("A guest is offered the join of a tournament they could enter, which leads to sign-in")
    func guest() {
        #expect(action(.fixture(), userID: nil) == .signIn)
        #expect(action(.fixture(teamSize: 5), userID: nil) == .signIn)
    }

    @Test("A guest is offered nothing where nobody could enter")
    func guestWithNoRoom() {
        #expect(action(.fixture(maxEntries: 2, entryCount: 2), userID: nil) == .none)
        #expect(action(.fixture(registrationClosesAt: now.addingTimeInterval(-60)), userID: nil) == .none)
    }

    @Test("The view model offers what the rule says for the tournament it holds, and takes the list's newer copy quietly")
    func throughTheViewModel() async {
        let harness = TournamentHarness()
        let listed = Tournament.fixture()
        let viewModel = harness.makeDetailViewModel(for: listed.destination)
        #expect(viewModel.panelAction == .join)

        viewModel.show(.fixture(myEntryId: "entry"))
        #expect(viewModel.panelAction == .entered)
        #expect(harness.sink.tournaments.isEmpty, "the list is not told about its own copy")

        viewModel.show(.fixture(id: "other"))
        #expect(viewModel.tournament?.id == listed.id, "another tournament's copy is not this page's")

        let loaded = await harness.loadedDetailViewModel(listed, for: listed.destination)
        loaded.show(.fixture(myEntryId: "entry"))
        #expect(loaded.panelAction == .entered)
        #expect(loaded.detail?.entries.count == 1, "what is loaded under the tournament stays")
    }
}
