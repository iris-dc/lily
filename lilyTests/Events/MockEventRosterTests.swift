import Foundation
import Testing
@testable import lily

/// The mock mirrors what the backend does to a game's roster: the host takes somebody out with the backend's
/// refusals, whoever was taken out is kept out, and a private group's games follow the caller's membership.
@MainActor
struct MockEventRosterTests {
    private let me = TestFixtures.user.id
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let hosted = MockEventFixtures.hostedGameID
    private let climbing = MockGroupFixtures.climbingID

    private func makeRepositories(hostedGame: Bool = true) -> (groups: MockGroupRepository, events: MockEventRepository) {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let events = MockEventRepository(now: now,
                                         identity: identity,
                                         logger: logger,
                                         hostedGame: hostedGame ? .upcoming : nil)
        events.rooms = groups
        return (groups, events)
    }

    private func userID(_ name: String) -> String { MockGroupFixtures.memberID(for: name) }

    // MARK: The game the caller hosts

    /// `-mock-hosted-game`: one game the caller hosts, three others in it, with a room the caller owns; a run
    /// without the flag has none, and a guest's read adds none.
    @Test func theHostedGameIsThereForWhoeverIsSignedIn() async throws {
        let (groups, events) = makeRepositories()

        let game = try await events.event(id: hosted)
        #expect(game.isHosted(by: me) && game.participates && game.participantCount == 4 && game.isListed)
        let roster = try await events.participants(eventId: hosted)
        #expect(roster.map(\.displayName) == ["You", "Aiko", "Sam", "Noor"])
        #expect(roster.map(\.isHost) == [true, false, false, false])
        #expect(groups.find(hosted)?.role == .owner)
        #expect(try await events.events(in: .joined, near: nil).contains { $0.id == hosted })

        let (_, plain) = makeRepositories(hostedGame: false)
        await #expect(throws: AppError.eventNotFound) { try await plain.event(id: hosted) }
        identity.currentUserID = nil
        let (_, guests) = makeRepositories()
        await #expect(throws: AppError.eventNotFound) { try await guests.event(id: hosted) }
        identity.currentUserID = me
        #expect(try await guests.event(id: hosted).isHosted(by: me), "added once somebody is signed in")
    }

    // MARK: The host takes somebody out

    @Test func theHostTakesAParticipantOut() async throws {
        let (groups, events) = makeRepositories()
        let before = try await events.event(id: hosted)

        let after = try await events.removeParticipant(eventId: hosted, userId: userID("Sam"))

        #expect(after.participantCount == 3 && after.participates && after.channelEpoch == before.channelEpoch + 1)
        #expect(try await events.participants(eventId: hosted).map(\.displayName) == ["You", "Aiko", "Noor"])
        #expect(groups.find(hosted)?.memberCount == 3 && groups.find(hosted)?.channelEpoch == after.channelEpoch)
        #expect(logger.count(in: .events, at: .info, mentioning: "removed from event", hosted, userID("Sam")) == 1)

        let again = try await events.removeParticipant(eventId: hosted, userId: userID("Sam"))
        #expect(again == after, "a repeat for somebody this host took out answers the game as it is")
        #expect(try await events.removeParticipant(eventId: hosted, userId: userID("Aiko")).participantCount == 2)
        #expect(try await events.participants(eventId: hosted).map(\.displayName) == ["You", "Noor"])
    }

    /// The backend's refusals, in its order: no caller, a game that is not there, not the host, the host
    /// themselves, somebody who is not in.
    @Test func aRemovalOutsideTheRulesIsRefused() async throws {
        let (_, events) = makeRepositories()
        let sunset = MockEventFixtures.sunsetEventID
        _ = try await events.event(id: hosted)

        await #expect(throws: AppError.eventNotFound) {
            try await events.removeParticipant(eventId: "nothing", userId: userID("Sam"))
        }
        await #expect(throws: AppError.notHost, "Marta hosts it") {
            try await events.removeParticipant(eventId: sunset, userId: userID("Jonas"))
        }
        await #expect(throws: AppError.hostCannotLeave) { try await events.removeParticipant(eventId: hosted, userId: me) }
        await #expect(throws: AppError.eventRemoval(.alreadyOut), "Marta is not in the game") {
            try await events.removeParticipant(eventId: hosted, userId: userID("Marta"))
        }
        #expect(try await events.event(id: hosted).participantCount == 4, "nothing was written")

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) {
            try await events.removeParticipant(eventId: hosted, userId: userID("Sam"))
        }
    }

    /// Like the backend: nobody is taken out of a game that has begun. The start is judged after the person, so a
    /// repeat for somebody already taken out still answers the game and somebody who is not in is still told so.
    @Test func nobodyIsTakenOutOfAGameThatBegan() async throws {
        let clock = DateClock(now)
        let events = MockEventRepository(now: now,
                                         clock: { clock.now },
                                         identity: identity,
                                         logger: logger,
                                         hostedGame: .upcoming)
        let ahead = try await events.removeParticipant(eventId: hosted, userId: userID("Sam"))
        clock.now = ahead.startsAt

        await #expect(throws: AppError.eventRemoval(.gameBegan), "at its start the game has begun") {
            try await events.removeParticipant(eventId: hosted, userId: userID("Aiko"))
        }
        #expect(try await events.removeParticipant(eventId: hosted, userId: userID("Sam")) == ahead)
        await #expect(throws: AppError.eventRemoval(.alreadyOut)) {
            try await events.removeParticipant(eventId: hosted, userId: userID("Marta"))
        }
        #expect(try await events.participants(eventId: hosted).map(\.displayName) == ["You", "Aiko", "Noor"])
    }

    /// Somebody the host took out is out of the game, kept out of a later join, and nothing else about the game
    /// is judged first.
    @Test func whoeverTheHostTookOutCannotJoinAgain() async throws {
        let (groups, events) = makeRepositories(hostedGame: false)
        let sunset = MockEventFixtures.sunsetEventID
        let joined = try await events.event(id: sunset)
        #expect(joined.participates, "the stride joins the caller into the first fixture")

        events.noteRemovedByHost(me, from: sunset)

        let left = try await events.event(id: sunset)
        #expect(!left.participates && left.participantCount == joined.participantCount - 1)
        #expect(groups.find(sunset)?.isMember == false)
        #expect(try await !events.events(in: .joined, near: nil).contains { $0.id == sunset })
        await #expect(throws: AppError.eventRemoval(.removedByHost)) { try await events.join(eventId: sunset) }
        #expect(try await !events.participants(eventId: sunset).contains { $0.userId == me })
    }

    // MARK: A private group's games

    /// The caller's games in Climbing Buddies: one they host, one they joined, one that started.
    private func seedClimbingGames(_ groups: MockGroupRepository, _ events: MockEventRepository) throws -> [String] {
        _ = try groups.admit(id: climbing)
        let ref = try #require(MockGroupFixtures.ref(for: climbing))
        func game(_ id: String, _ players: Int, startsAt: Date, host: String) -> SportEvent {
            .fixture(id: id, participants: players, startsAt: startsAt, hostUserId: host, isJoined: true, group: ref)
        }
        let games = [game("c-hosted", 1, startsAt: now + .day, host: me),
                     game("c-joined", 3, startsAt: now + .day, host: "u-noor"),
                     game("c-started", 3, startsAt: now - .hour, host: "u-noor")]
        for game in games {
            events.events.append(game)
            groups.registerEventRoom(for: game, role: game.isHosted(by: me) ? .owner : .member)
        }
        return games.map(\.id)
    }

    /// Leaving a private group: the upcoming game the caller hosts there is cancelled with its room, the one they
    /// joined loses them, the one that started keeps its roster, and none of them is there for the caller any more.
    @Test func leavingAPrivateGroupTakesItsGamesWithIt() async throws {
        let (groups, events) = makeRepositories(hostedGame: false)
        let ids = try seedClimbingGames(groups, events)
        let ahead = try await events.events(in: .joined, near: nil).map(\.id).filter { ids.contains($0) }
        #expect(ahead == ["c-hosted", "c-joined"], "the caller's own games are the ones that have not started")
        #expect(try await events.events(in: .past, near: nil).contains { $0.id == "c-started" }, "the history's")

        _ = try await groups.leave(id: climbing)

        for id in ids {
            await #expect(throws: AppError.eventNotFound) { try await events.event(id: id) }
            await #expect(throws: AppError.eventNotFound) { try await events.participants(eventId: id) }
            await #expect(throws: AppError.eventNotFound) { try await events.leave(eventId: id) }
            #expect(groups.find(id)?.isMember != true, "no place in the room of \(id)")
        }
        #expect(try await !events.events(in: .joined, near: nil).contains { ids.contains($0.id) })
        #expect(try await !events.events(in: .past, near: nil).contains { ids.contains($0.id) })
        #expect(!events.events.contains { $0.id == "c-hosted" } && groups.find("c-hosted") == nil, "cancelled with its room")
        let joined = try #require(events.events.first { $0.id == "c-joined" })
        #expect(!joined.participates && joined.participantCount == 2)
        #expect(events.events.first { $0.id == "c-started" }?.participantCount == 3, "a started game keeps its roster")
        #expect(logger.count(in: .events, at: .info, mentioning: "cancelled", "c-hosted", climbing) == 1)
    }

    /// Out of a private group its list of games is refused like the group; back in by a new invite, the games are
    /// there again. A public group's games never left.
    @Test func theGamesFollowTheMembership() async throws {
        let (groups, events) = makeRepositories(hostedGame: false)
        _ = try seedClimbingGames(groups, events)
        _ = try await groups.leave(id: climbing)

        await #expect(throws: AppError.groupNotFound) { try await events.events(in: .group(id: climbing), near: nil) }

        _ = try groups.admit(id: climbing)
        #expect(try await events.event(id: "c-joined").participates == false, "there again, and to be joined again")
        #expect(try await events.events(in: .group(id: climbing), near: nil).contains { $0.id == "c-joined" })

        let kickers = MockGroupFixtures.kickersID
        let sunset = MockEventFixtures.sunsetEventID
        _ = try await groups.leave(id: kickers)
        #expect(try await events.event(id: sunset).participates, "a public group's game keeps its people")
        #expect(try await events.events(in: .joined, near: nil).contains { $0.id == sunset })
        #expect(try await events.events(in: .group(id: kickers), near: nil).contains { $0.id == sunset }, "listed for anyone")
    }
}
