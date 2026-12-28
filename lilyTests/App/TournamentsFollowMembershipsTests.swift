import Foundation
import Testing
@testable import lily

/// A private group takes its private tournaments with it, as it takes its games: what leaves Mine tells the
/// tournament lists and the detail on screen, and the mock world settles a leave as the backend's departure pass
/// does (an open tournament the leaver organises is cancelled, an entry still in registration is withdrawn).
@MainActor
struct TournamentsFollowMembershipsTests {
    private let climbing = MockGroupFixtures.climbingID
    private let crew = EventGroupRef(id: "g-crew", name: "Crew", visibility: .private, isDeleted: false)

    /// The root's rule: a private group leaving Mine drops its private tournaments from the detail cache and their
    /// rooms from Mine and moves the tournaments tracker; a public group and a game's room move nothing here.
    @Test func aPrivateGroupLeavingMineTakesItsPrivateTournamentsWithIt() async {
        let dependencies = await makeSignedInMockDependencies()
        let (mine, cache) = (dependencies.myGroups, dependencies.groups.tournamentDetails)
        let other = EventGroupRef(id: "g-other", name: "Other", visibility: .private, isDeleted: false)
        cache.store(.fixture(tournament: .fixture(id: "t-private", visibility: .private, group: crew)))
        cache.store(.fixture(tournament: .fixture(id: "t-public", group: crew)))
        cache.store(.fixture(tournament: .fixture(id: "t-other", visibility: .private, group: other)))
        cache.store(.fixture(tournament: .fixture(id: "t-alone", visibility: .private)))
        ["t-private", "t-public", "t-other"].forEach { mine.add(.tournamentRoomFixture(id: $0)) }
        mine.add(.fixture(id: "g-open", role: .member))
        mine.add(.eventRoomFixture(id: "e-room", role: .member))
        let before = dependencies.tournamentChanges.version
        mine.remove(id: "g-open")
        mine.remove(id: "e-room")
        #expect(dependencies.tournamentChanges.version == before && cache.detail(id: "t-private") != nil)

        mine.add(.fixture(id: "g-crew", visibility: .private, role: .member))
        mine.replace(.fixture(id: "g-crew", visibility: .private, role: nil))

        #expect(dependencies.tournamentChanges.version == before + 1, "every tournament list reads again")
        #expect(cache.detail(id: "t-private") == nil, "no first frame from a tournament that is not there any more")
        #expect(cache.detail(id: "t-public") != nil && cache.detail(id: "t-other") != nil && cache.detail(id: "t-alone") != nil)
        let rooms = Set(mine.groups.map(\.id))
        #expect(!rooms.contains("t-private") && rooms.isSuperset(of: ["t-public", "t-other"]))
    }

    /// The mock run end to end: the caller accepts the invite into Climbing Buddies, sets up a private tournament
    /// there, and leaves the group from its detail. The tournament is cancelled and no longer there for them:
    /// Mine's list drops it, its room leaves the chats, and its detail, still open, closes without a popup.
    @Test func leavingAPrivateGroupTakesItsTournamentsOffEveryScreen() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let inbox = dependencies.makeInboxViewModel()
        await inbox.appear()
        await inbox.accept(try #require(dependencies.inbox.items.first { $0.invite != nil }))
        let group = try #require(dependencies.myGroups.groups.first { $0.id == climbing })
        var draft = TournamentDraft.fixture(clientId: "5d1c0a52-7c0e-4d55-9b7e-2f6a1f0f4e12")
        draft.group = MockGroupFixtures.ref(for: climbing)
        draft.visibility = .private
        let created = try await dependencies.tournamentRepository.create(draft)
        let own = dependencies.makeTournamentListViewModel(scope: .mine)
        await own.load()
        #expect(own.tournaments.contains { $0.id == created.id })
        let destination = TournamentDestination(id: created.id, name: created.tournament.name)
        let detail = dependencies.makeTournamentDetailViewModel(for: destination, onChange: { _ in })
        await detail.loadIfNeeded()
        #expect(detail.detail?.id == created.id)
        await dependencies.myGroups.reload()
        #expect(dependencies.myGroups.groups.contains { $0.id == created.id }, "the organiser is in the tournament's room")
        let before = dependencies.tournamentChanges.version

        let groupDetail = dependencies.makeGroupDetailViewModel(for: group, context: .standalone)
        await groupDetail.leave()

        #expect(dependencies.errorCenter.current == nil && dependencies.tournamentChanges.version > before)
        await #expect(throws: AppError.tournamentNotFound) {
            try await dependencies.tournamentRepository.tournament(id: created.id)
        }
        #expect(!dependencies.myGroups.groups.contains { $0.id == created.id }, "its room left the chats with it")
        await own.loadIfStale()
        #expect(!own.tournaments.contains { $0.id == created.id }, "Mine drops the row")
        await detail.loadIfNeeded()
        #expect(detail.isGone && dependencies.errorCenter.current == nil, "the open detail closes without a popup")
        let mock = try #require(dependencies.tournamentRepository as? MockTournamentRepository)
        #expect(mock.details[created.id]?.tournament.status == .cancelled, "nobody else could run it")
    }
}
