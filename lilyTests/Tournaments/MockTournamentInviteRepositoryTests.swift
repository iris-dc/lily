import Foundation
import Testing
@testable import lily

/// The mock's invites into a tournament: who may be invited into the fixture tournaments, and the backend's refusals.
@MainActor
struct MockTournamentInviteRepositoryTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let cup = MockTournamentFixtures.kickersCupID
    private let tableTennis = MockTournamentFixtures.tableTennisID
    private let padelOpen = MockTournamentFixtures.padelOpenID

    private func makeRepositories() -> (tournaments: MockTournamentRepository, invites: MockTournamentInviteRepository) {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        let invites = MockTournamentInviteRepository(groups: groups,
                                                     tournaments: tournaments,
                                                     identity: identity,
                                                     logger: logger) { now }
        return (tournaments, invites)
    }

    /// Once in Noor's Padel Open, the caller may invite the people of their communities and the game hosts who are not
    /// among its players; Noor, Aiko, Sam and Tom are out. The Kickers Cup has nobody left to invite: every fixture
    /// person the caller knows plays in one of its teams.
    @Test func candidatesAreThePoolMinusEveryoneInTheTournament() async throws {
        let (tournaments, invites) = makeRepositories()
        tournaments.noteInvitee(of: padelOpen)
        _ = try await tournaments.join(id: padelOpen, teamName: nil)

        let candidates = try await invites.candidates(groupID: padelOpen)

        #expect(!candidates.isEmpty && candidates.map(\.displayName) == candidates.map(\.displayName).sorted())
        #expect(!candidates.contains { MockTournamentFixtures.padelOpenPlayers.contains($0.displayName) }, "nobody in is offered")
        #expect(candidates.contains { $0.displayName == "Marta" } && !candidates.contains { $0.userId == TestFixtures.user.id })
        #expect(candidates.allSatisfy { !$0.isInvited })
        #expect(try await invites.candidates(groupID: cup).isEmpty, "the cup's teams hold everyone the caller knows")
    }

    @Test func invitingMarksTheCandidateInvitedAndReplaysTheSameInvite() async throws {
        let (tournaments, invites) = makeRepositories()
        tournaments.noteInvitee(of: padelOpen)
        _ = try await tournaments.join(id: padelOpen, teamName: nil)
        let candidate = try #require(try await invites.candidates(groupID: padelOpen).first)

        let sent = try await invites.invite(groupID: padelOpen, userID: candidate.userId)

        #expect(sent.tournamentId == padelOpen && sent.groupId == nil && sent.inviteeUserId == candidate.userId)
        #expect(sent.status == .pending && sent.createdAt == now)
        #expect(try await invites.candidates(groupID: padelOpen).first { $0.userId == candidate.userId }?.isInvited == true)
        #expect(try await invites.invite(groupID: padelOpen, userID: candidate.userId) == sent, "a repeat replays it")
        #expect(logger.messages(in: .tournaments, at: .info)
            .contains("Mock invite \(sent.id) into tournament \(padelOpen) sent to \(candidate.userId)"))
    }

    /// Only entrants and the organiser invite, while registration is open; someone in already is no invitee. The
    /// list of people is answered after the start too: the invite is what the window closes.
    @Test func theBackendsRefusals() async throws {
        let (_, invites) = makeRepositories()

        await #expect(throws: AppError.inviteeAlreadyEntered) {
            try await invites.invite(groupID: cup, userID: MockGroupFixtures.memberID(for: "Marta"))
        }
        await #expect(throws: AppError.overtaken(.personOutOfReach)) { try await invites.invite(groupID: cup, userID: "nobody") }
        await #expect(throws: AppError.inviteUnavailable, "the backend's 400 for a self-invite, before any read") {
            try await invites.invite(groupID: "nope", userID: TestFixtures.user.id)
        }
        let afterTheStart = try #require(try await invites.candidates(groupID: tableTennis).first)
        await #expect(throws: AppError.registrationClosed) {
            try await invites.invite(groupID: tableTennis, userID: afterTheStart.userId)
        }
        await #expect(throws: AppError.inviteeAlreadyEntered) {
            try await invites.invite(groupID: tableTennis, userID: MockGroupFixtures.memberID(for: "Marta"))
        }
        await #expect(throws: AppError.tournamentNotFound) { try await invites.candidates(groupID: padelOpen) }
        await #expect(throws: AppError.tournamentNotFound) { try await invites.candidates(groupID: "nope") }

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await invites.candidates(groupID: cup) }
    }

    /// The organiser's candidates carry the players they took out, as met in the tournament itself, and the
    /// organiser reaches them whatever else the two share: their invite is the only way back. A player of
    /// somebody else's tournament is offered nobody its organiser took out, and cannot reach them.
    @Test func theOrganiserIsOfferedWhomTheyTookOut() async throws {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        let invites = MockTournamentInviteRepository(groups: groups,
                                                     tournaments: tournaments,
                                                     identity: identity,
                                                     logger: logger) { now }
        let sevens = MockTournamentFixtures.tempelhofSevensID
        // Somebody the caller shares nothing with: named by the roster of a group the caller is not in.
        let stranger = "mock-user-zofia"
        groups.rosters[MockGroupFixtures.climbingID, default: []]
            .append(GroupMember(userId: stranger, displayName: "Zofia", role: .member, joinedAt: now))
        await #expect(throws: AppError.overtaken(.personOutOfReach), "the premise: the two share nothing") {
            try await invites.invite(groupID: cup, userID: stranger)
        }

        tournaments.removeAsOrganizer(stranger, from: cup)
        tournaments.removeAsOrganizer(stranger, from: sevens)

        let offered = try #require(try await invites.candidates(groupID: cup).first { $0.userId == stranger })
        #expect(offered.via == .tournament && offered.caption == "Played in Kickers Cup" && !offered.isInvited)
        let sent = try await invites.invite(groupID: cup, userID: stranger)
        #expect(sent.inviteeUserId == stranger && sent.tournamentId == cup)
        #expect(!tournaments.isRemoved(stranger, from: cup), "the organiser's invite lets them back")

        #expect(try await invites.candidates(groupID: sevens).contains { $0.userId == stranger } == false)
        await #expect(throws: AppError.overtaken(.personOutOfReach)) {
            try await invites.invite(groupID: sevens, userID: stranger)
        }
        #expect(tournaments.isRemoved(stranger, from: sevens))
    }

    /// What the invite sheet draws under each name once the organiser removed an entry, read off the view model
    /// its rows are made of. A removed player the caller shares a group with keeps that group's caption, as the
    /// backend keeps the pool's word for somebody both lists name; one the caller shares nothing else with reads
    /// where the two met, the tournament itself.
    @Test func theSheetCaptionsARemovedPlayerByWhatTheCallerSharesWithThem() async throws {
        let groups = MockGroupRepository(identity: identity, logger: logger) { now }
        let tournaments = MockTournamentRepository(groups: groups, identity: identity, logger: logger) { now }
        let invites = MockTournamentInviteRepository(groups: groups,
                                                     tournaments: tournaments,
                                                     identity: identity,
                                                     logger: logger) { now }
        groups.rosters[MockGroupFixtures.climbingID, default: []]
            .append(GroupMember(userId: "mock-user-zofia", displayName: "Zofia", role: .member, joinedAt: now))
        // Görli Giants: Marta, Jonas, Dev, Ayşe and Sam, all of them in the caller's own group.
        try await tournaments.removeEntry(id: cup, entryID: MockTournamentFixtures.entryID(tournamentID: cup, index: 0))
        tournaments.removeAsOrganizer("mock-user-zofia", from: cup)
        let sheet = InvitePeopleViewModel(target: .tournament(id: cup),
                                          repository: invites,
                                          errorCenter: ErrorCenter(logger: logger),
                                          logger: logger)

        await sheet.load()

        let captions = Dictionary(uniqueKeysWithValues: sheet.visible.map { ($0.displayName, $0.caption) })
        #expect(captions["Jonas"] == "In Kreuzberg Kickers")
        #expect(captions["Zofia"] == "Played in Kickers Cup")
        #expect(sheet.visible.map(\.displayName) == ["Ayşe", "Dev", "Jonas", "Marta", "Sam", "Zofia"], "by name, unmarked")
    }

    /// An invitee who has not entered yet reads the tournament but may not invite into it.
    @Test func anInviteeWhoIsNotInCannotInvite() async throws {
        let (tournaments, invites) = makeRepositories()
        tournaments.noteInvitee(of: padelOpen)

        _ = try await tournaments.tournament(id: padelOpen)
        await #expect(throws: AppError.cannotInviteToTournament) { try await invites.candidates(groupID: padelOpen) }
    }
}
