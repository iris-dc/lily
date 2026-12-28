import Foundation
import Testing
@testable import lily

/// A private group takes its games with it, and a game's room is the caller's place in that game: what leaves Mine
/// tells the lists of games, through the mock root end to end and through the store alone.
@MainActor
struct GamesFollowMembershipsTests {
    private let climbing = MockGroupFixtures.climbingID

    /// Mine tells what left it, as it held it: a removal and a replace with a copy the caller is out of; a group
    /// it never held, and one the caller is still in, say nothing.
    @Test func mineTellsWhatLeftIt() {
        let logger = SpyLogger()
        let store = MyGroupsStore(repository: FakeGroupRepository(),
                                  identity: FakeIdentityProvider(currentUserID: TestFixtures.user.id),
                                  changes: ChangeTracker(),
                                  errorCenter: ErrorCenter(logger: logger),
                                  logger: logger)
        var left: [SportGroup] = []
        store.onLeft = { left.append($0) }
        let crew = SportGroup.fixture(id: "g-crew", visibility: .private, role: .member)
        let room = SportGroup.eventRoomFixture(id: "e1", role: .member)
        store.add(crew)
        store.add(room)

        store.remove(id: "unknown")
        store.replace(.fixture(id: "g-crew", name: "Renamed", visibility: .private, role: .admin))
        #expect(left.isEmpty)

        store.remove(id: "e1")
        store.replace(.fixture(id: "g-crew", visibility: .private, role: nil))
        #expect(left.map(\.id) == ["e1", "g-crew"] && left.last?.name == "Renamed", "as Mine held it")
        #expect(store.groups.isEmpty)
    }

    /// The root's rule: a game's room and a private group move the events tracker when they leave Mine; a public
    /// group, a conversation and a tournament's room do not.
    @Test func aRoomOrPrivateGroupLeavingMineMovesTheEventsTracker() async {
        let dependencies = await makeSignedInMockDependencies()
        let mine = dependencies.myGroups
        let quiet: [SportGroup] = [.fixture(id: "g-open", role: .member),
                                   .fixture(id: "dm", visibility: .private, role: .member, kind: .direct),
                                   .fixture(id: "t1", role: .member, kind: .tournament),
                                   .fixture(id: "gc", visibility: .private, role: .member, kind: .groupChat)]
        quiet.forEach(mine.add)
        let before = dependencies.eventChanges.version
        quiet.forEach { mine.remove(id: $0.id) }
        #expect(dependencies.eventChanges.version == before)

        mine.add(.eventRoomFixture(id: "e-room", role: .member))
        mine.remove(id: "e-room")
        #expect(dependencies.eventChanges.version == before + 1, "the host took the caller out, or they left")
        mine.add(.fixture(id: "g-crew", visibility: .private, role: .member))
        mine.replace(.fixture(id: "g-crew", visibility: .private, role: nil))
        #expect(dependencies.eventChanges.version == before + 2, "a private group takes its games with it")
    }

    /// The mock run end to end: the caller accepts the invite into Climbing Buddies, hosts a game there, and
    /// leaves the group from its detail. The game is cancelled, Home's list reads again without it, and its detail,
    /// still open, closes.
    @Test func leavingAPrivateGroupTakesItsGamesOffEveryScreen() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let inbox = dependencies.makeInboxViewModel()
        await inbox.appear()
        await inbox.accept(try #require(dependencies.inbox.items.first { $0.invite != nil }))
        let group = try #require(dependencies.myGroups.groups.first { $0.id == climbing })
        var draft = EventDraft.fixture(clientId: "5d1c0a52-7c0e-4d55-9b7e-2f6a1f0f4e11")
        draft.group = MockGroupFixtures.ref(for: climbing)
        let game = try await dependencies.eventRepository.create(draft)
        let home = dependencies.lists.homeEvents
        await home.load()
        #expect(home.events.contains { $0.id == game.id })
        let detail = dependencies.makeEventDetailViewModel(for: game, onChange: home.replace)
        await detail.followChanges()
        let before = dependencies.eventChanges.version

        let groupDetail = dependencies.makeGroupDetailViewModel(for: group, context: .standalone)
        await groupDetail.leave()

        #expect(dependencies.errorCenter.current == nil && !dependencies.myGroups.groups.contains { $0.id == climbing })
        #expect(dependencies.eventChanges.version > before, "the lists of games were told")
        await #expect(throws: AppError.eventNotFound) { try await dependencies.eventRepository.event(id: game.id) }
        await home.loadIfStale()
        #expect(!home.events.contains { $0.id == game.id }, "Home drops the row")
        await detail.followChanges()
        #expect(detail.isGone && dependencies.errorCenter.current == nil, "the open detail closes without a popup")
    }

    /// `-mock-hosted-game` through the factories: the host takes Sam out on the roster page, and the detail under
    /// it follows the tracker to the game with one player fewer.
    @Test func theHostsRemovalReachesTheDetailThroughTheTracker() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockHostedGame])
        let game = try await dependencies.eventRepository.event(id: MockEventFixtures.hostedGameID)
        let detail = dependencies.makeEventDetailViewModel(for: game, onChange: { _ in })
        await detail.followChanges()
        await detail.loadParticipants()
        #expect(detail.participants.count == 4 && detail.canEdit)
        let people = dependencies.makeEventPeopleViewModel(for: game)
        await people.load()
        let sam = try #require(people.going.first { $0.displayName == "Sam" })
        #expect(people.canRemove(sam) && people.hosting.allSatisfy { !people.canRemove($0) })

        await people.remove(sam)
        #expect(people.going.map(\.displayName) == ["Aiko", "Noor"] && dependencies.errorCenter.current == nil)

        await detail.followChanges()
        #expect(detail.event.participantCount == 3 && detail.participants.map(\.displayName) == ["You", "Aiko", "Noor"])
        let plain = makePreviewDependencies().eventRepository as? MockEventRepository
        #expect(plain?.owesHostedGame == false, "the game is there only when the launch asks for it")
    }
}
