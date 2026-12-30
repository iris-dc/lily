import Foundation
import Testing
@testable import lily

/// The mock settles a departure from a private group as the backend's pass does, game by game: one ahead loses the
/// leaver or is cancelled with its host, one that began keeps its roster and loses the leaver's row in its room,
/// the host's too, and somebody in the group again is given nothing back and loses nothing more.
@MainActor
struct MockPrivateGroupGamesTests {
    private let me = TestFixtures.user.id
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let climbing = MockGroupFixtures.climbingID
    private let groups: MockGroupRepository
    private let events: MockEventRepository

    init() throws {
        let moment = now
        groups = MockGroupRepository(identity: identity, logger: logger) { moment }
        events = MockEventRepository(now: moment, identity: identity, logger: logger)
        events.rooms = groups
        _ = try groups.admit(id: climbing)
    }

    /// A game of Climbing Buddies and its room: the caller is on the roster and holds a row unless `joined` is false.
    private func seed(_ id: String, players: Int, startsAt: Date, hostedByMe: Bool = false, joined: Bool = true) throws {
        let group: EventGroupRef = try #require(MockGroupFixtures.ref(for: climbing))
        let game = SportEvent.fixture(id: id,
                                      capacity: 8,
                                      participants: players,
                                      startsAt: startsAt,
                                      hostUserId: hostedByMe ? me : "u-noor",
                                      isJoined: joined,
                                      group: group)
        events.events.append(game)
        groups.registerEventRoom(for: game, role: hostedByMe ? .owner : joined ? .member : nil)
    }

    private func game(_ id: String) throws -> SportEvent {
        try #require(events.events.first { $0.id == id })
    }

    private func room(_ id: String) throws -> SportGroup {
        try #require(groups.find(id))
    }

    @Test func aGameAheadLosesTheLeaverAndItsRoomMovesOn() async throws {
        try seed("ahead", players: 3, startsAt: now + .day)
        let before = try room("ahead")

        _ = try await groups.leave(id: climbing)

        let left = try game("ahead")
        #expect(!left.participates && left.participantCount == 2, "the place is free")
        let after = try room("ahead")
        #expect(!after.isMember && after.memberCount == 2 && after.channelEpoch == before.channelEpoch + 1)
        #expect(left.channelEpoch == after.channelEpoch, "the game mirrors its room's epoch")
        await #expect(throws: AppError.eventNotFound) { try await events.event(id: "ahead") }
        #expect(logger.count(in: .events, at: .info, mentioning: "left", "ahead", climbing) == 1)
    }

    @Test func aHostedGameAheadIsCancelledWithItsRoom() async throws {
        try seed("mine-ahead", players: 2, startsAt: now + .day, hostedByMe: true)

        _ = try await groups.leave(id: climbing)

        #expect(!events.events.contains { $0.id == "mine-ahead" } && groups.find("mine-ahead") == nil)
        #expect(logger.count(in: .events, at: .info, mentioning: "cancelled", "mine-ahead", climbing) == 1)
    }

    /// However long ago the game began: the roster is history and stays, the row in its room goes, and the room
    /// is one member fewer and one epoch on, which the game mirrors. A second pass changes nothing.
    @Test(arguments: [TimeInterval.hour, 35 * TimeInterval.day])
    func aBegunGameKeepsItsRosterAndItsRoomLosesTheLeaversRow(age: TimeInterval) async throws {
        try seed("begun", players: 3, startsAt: now - age)
        let before = try room("begun")
        #expect(before.isMember && before.memberCount == 3)

        _ = try await groups.leave(id: climbing)

        let kept = try game("begun")
        #expect(kept.participates && kept.participantCount == 3, "a started game's roster is history")
        let after = try room("begun")
        #expect(!after.isMember && after.memberCount == 2 && after.channelEpoch == before.channelEpoch + 1)
        #expect(kept.channelEpoch == after.channelEpoch, "the game mirrors its room's epoch")
        await #expect(throws: AppError.eventNotFound) { try await events.event(id: "begun") }
        await #expect(throws: AppError.groupNotFound) { try await groups.group(id: "begun") }
        #expect(try await !events.events(in: .past, near: nil).contains { $0.id == "begun" })
        #expect(logger.count(in: .events, at: .info, mentioning: "keeps its roster", "begun", climbing) == 1)

        events.withdrawFromGames(ofGroup: climbing)
        let again = try (game: game("begun"), room: room("begun"))
        #expect(again.game == kept && again.room == after, "a second pass finds no row to take")
    }

    /// The host of a game that began keeps the game, and no row that puts them in its room.
    @Test func aHostedBegunGameStaysTheHostsAndItsRoomLosesThem() async throws {
        try seed("mine-begun", players: 2, startsAt: now - .hour, hostedByMe: true)
        let before = try room("mine-begun")
        #expect(before.role == .owner && before.memberCount == 2)

        _ = try await groups.leave(id: climbing)

        let kept = try game("mine-begun")
        #expect(kept.isHosted(by: me) && kept.participates && kept.participantCount == 2, "the game stays theirs")
        let after = try room("mine-begun")
        #expect(!after.isMember && after.memberCount == 1 && after.channelEpoch == before.channelEpoch + 1)
        #expect(after.ownerName == before.ownerName && !after.isDeleted, "the room stays, for whoever is in it")
        #expect(kept.channelEpoch == after.channelEpoch)
        await #expect(throws: AppError.eventNotFound) { try await events.event(id: "mine-begun") }
        #expect(!events.gamesOfCaller().contains { $0.id == "mine-begun" })

        events.withdrawFromGames(ofGroup: climbing)
        let again = try (game: game("mine-begun"), room: room("mine-begun"))
        #expect(again.game == kept && again.room == after, "a second pass changes nothing")
    }

    /// The pass takes what the leaver holds: a begun game whose room has no row of theirs, a game ahead they are
    /// not in and the games of other groups stay as they are.
    @Test func whatTheLeaverHoldsNoPlaceInIsLeftAlone() async throws {
        try seed("no-row", players: 3, startsAt: now - .hour)
        try seed("not-in", players: 3, startsAt: now + .day, joined: false)
        let rowless = try room("no-row").updatingMembership(nil, memberCount: 3)
        groups.store(rowless)
        let games = try [game("no-row"), game("not-in")]
        let untouched = try room("not-in")
        let sunset = MockEventFixtures.sunsetEventID
        let elsewhere = try room(sunset)

        _ = try await groups.leave(id: climbing)

        let after = try (games: [game("no-row"), game("not-in")], rooms: [room("no-row"), room("not-in"), room(sunset)])
        #expect(after.games == games, "no count and no epoch moved")
        #expect(after.rooms == [rowless, untouched, elsewhere])
        #expect(elsewhere.isMember, "a game of another group keeps the caller")
        #expect(logger.count(in: .events, at: .info, mentioning: climbing) == 0)
    }

    /// Back in the group, the games are there again as the pass left them: nothing gives a begun game's room row
    /// back, a game ahead is to be joined again, and a pass for somebody who is in again touches nothing.
    @Test func somebodyInTheGroupAgainGetsNothingBackAndLosesNothingMore() async throws {
        try seed("begun", players: 3, startsAt: now - .hour)
        try seed("ahead", players: 3, startsAt: now + .day)
        _ = try await groups.leave(id: climbing)
        let taken = try room("begun")

        _ = try groups.admit(id: climbing)

        let begun = try await events.event(id: "begun")
        #expect(begun.participates && begun.participantCount == 3, "the roster names them still")
        await #expect(throws: AppError.alreadyJoined) { try await events.join(eventId: "begun") }
        let stillTaken = try room("begun")
        #expect(stillTaken == taken, "what the pass took stays taken")
        await #expect(throws: AppError.groupNotFound) { try await groups.group(id: "begun") }
        #expect(try await events.join(eventId: "ahead").participantCount == 3)
        let joinedAgain = try room("ahead")
        #expect(joinedAgain.isMember)

        let games = events.events
        let rooms = groups.groups
        events.withdrawFromGames(ofGroup: climbing)
        #expect(events.events == games && groups.groups == rooms, "a pass for a member takes nothing")
        #expect(logger.count(in: .events, at: .info, mentioning: "in it again", climbing) == 1)

        let left = try await events.leave(eventId: "begun")
        #expect(!left.participates && left.participantCount == 2)
        #expect(left.channelEpoch == begun.channelEpoch, "no row went with the leave, so no epoch moved")
        let settled = try room("begun")
        #expect(settled.memberCount == 2 && settled.channelEpoch == left.channelEpoch)
    }
}
