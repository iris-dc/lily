import Foundation
import Testing
@testable import lily

/// The Your team card's rules and writes: who manages the caller's team, adding a player by hand, the captaincy
/// moving and a removal, each settled by the fresh detail like every entry write.
@MainActor
struct TournamentTeamTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")

    private func teamDetail(myEntryId: String? = "e-mine",
                            captain: String = TestFixtures.user.id,
                            status: TournamentStatus = .registration,
                            organizerUserId: String = "seed-marta") -> TournamentDetail {
        let you = EntryMember(userId: TestFixtures.user.id, displayName: "You")
        let mate = EntryMember(userId: "m2", displayName: "Jonas")
        let mine = TournamentEntry.fixture(id: "e-mine", captainUserId: captain, members: [you, mate])
        return .fixture(tournament: .fixture(id: "t",
                                             status: status,
                                             teamSize: 3,
                                             organizerUserId: organizerUserId,
                                             myEntryId: myEntryId),
                        entries: [mine])
    }

    /// The card is the caller's own team's alone: never an individual entry, never someone else's tournament.
    @Test func myTeamIsTheCallersOwnTeamOnATeamTournament() async {
        harness.repository.details["t"] = teamDetail(myEntryId: nil)
        let outsider = harness.makeDetailViewModel(for: destination)
        await outsider.load()
        #expect(outsider.myTeam == nil, "no entry, no card")

        harness.repository.details["t"] = teamDetail()
        let entrant = harness.makeDetailViewModel(for: destination)
        await entrant.load()
        #expect(entrant.myTeam?.id == "e-mine")
    }

    /// The captain and the organiser manage; anyone else does not, and nobody once registration closed.
    @Test func theCaptainAndTheOrganiserManageWhileRegistrationIsOpen() async throws {
        harness.repository.details["t"] = teamDetail()
        let asCaptain = harness.makeDetailViewModel(for: destination)
        await asCaptain.load()
        let entry = try #require(asCaptain.detail?.entry(id: "e-mine"))
        #expect(asCaptain.mayManage(entry), "the captain runs their team")

        harness.repository.details["t"] = teamDetail(captain: "m2")
        let asMember = harness.makeDetailViewModel(for: destination)
        await asMember.load()
        let underM2 = try #require(asMember.detail?.entry(id: "e-mine"))
        #expect(!asMember.mayManage(underM2), "a plain member manages nothing")

        harness.repository.details["t"] = teamDetail(captain: "m2", organizerUserId: TestFixtures.user.id)
        let asOrganiser = harness.makeDetailViewModel(for: destination)
        await asOrganiser.load()
        let underOrganiser = try #require(asOrganiser.detail?.entry(id: "e-mine"))
        #expect(asOrganiser.mayManage(underOrganiser), "the organiser manages every team")

        harness.repository.details["t"] = teamDetail(status: .inProgress)
        let late = harness.makeDetailViewModel(for: destination)
        await late.load()
        let frozen = try #require(late.detail?.entry(id: "e-mine"))
        #expect(!late.mayManage(frozen) && !late.mayRemovePlayers(from: frozen), "a started tournament freezes its teams")
    }

    /// Past the deadline and before the start the captain may still take a player out (the backend's leave asks for
    /// the status alone), but no longer add one or hand the captaincy over.
    @Test func removalOutlivesTheDeadlineWhileAddingAndTheCaptaincyDoNot() async throws {
        let closed = TournamentHarness.now.addingTimeInterval(-60)
        let start = TournamentHarness.now.addingTimeInterval(86_400)
        let you = EntryMember(userId: TestFixtures.user.id, displayName: "You")
        let mine = TournamentEntry.fixture(id: "e-mine", captainUserId: you.userId, members: [you])
        let tournament = Tournament.fixture(id: "t",
                                            teamSize: 3,
                                            startsAt: start,
                                            registrationClosesAt: closed,
                                            myEntryId: "e-mine")
        harness.repository.details["t"] = .fixture(tournament: tournament, entries: [mine])
        let viewModel = harness.makeDetailViewModel(for: destination)
        await viewModel.load()
        let entry = try #require(viewModel.detail?.entry(id: "e-mine"))

        #expect(viewModel.mayRemovePlayers(from: entry), "the status alone gates a removal")
        #expect(!viewModel.mayManage(entry), "the deadline closes adding and the captaincy")
    }

    /// The name goes out trimmed, the sheet's closure runs on the landed write, and the fresh detail lists the
    /// hand-added player as manual.
    @Test func addPlayerSendsTheTrimmedNameAndClosesOnTheFreshDetail() async throws {
        harness.repository.details["t"] = teamDetail()
        let viewModel = harness.makeDetailViewModel(for: destination)
        await viewModel.load()
        let entry = try #require(viewModel.detail?.entry(id: "e-mine"))
        var closed = false

        let added = await viewModel.addPlayer(named: "  Ola Zimna  ", to: entry) { closed = true }

        #expect(added && closed)
        #expect(harness.repository.addedMembers.map(\.name) == ["Ola Zimna"])
        #expect(viewModel.myTeam?.members.contains { $0.displayName == "Ola Zimna" && $0.isManual } == true)
    }

    /// Make captain shows on the teammates who can take it: never the captain, a hand-added player or a deleted
    /// account, and on nobody for a caller who manages nothing.
    @Test func theCaptaincyCanGoToARealTeammateOnly() async throws {
        let members = [EntryMember(userId: TestFixtures.user.id, displayName: "You"),
                       EntryMember(userId: "m2", displayName: "Jonas"),
                       EntryMember(userId: "manual#1", displayName: "Ola", manual: true),
                       EntryMember(userId: "m3", displayName: "Gone", deleted: true)]
        let team = TournamentEntry.fixture(id: "e-mine", captainUserId: TestFixtures.user.id, members: members)
        let tournament = Tournament.fixture(id: "t", teamSize: 5, organizerUserId: "seed-marta", myEntryId: "e-mine")
        harness.repository.details["t"] = .fixture(tournament: tournament, entries: [team])
        let asCaptain = harness.makeDetailViewModel(for: destination)
        await asCaptain.load()
        #expect(team.members.filter { asCaptain.mayMakeCaptain($0, in: team) }.map(\.userId) == ["m2"])

        harness.repository.details["t"] = teamDetail(captain: "m2")
        let asMember = harness.makeDetailViewModel(for: destination)
        await asMember.load()
        let underM2 = try #require(asMember.detail?.entry(id: "e-mine"))
        #expect(!underM2.members.contains { asMember.mayMakeCaptain($0, in: underM2) }, "a plain member hands nothing over")
    }

    /// The captaincy moves to the member, who leads the roster; a removal drops them from the fresh detail.
    @Test func theCaptaincyMovesAndARemovedPlayerLeavesTheRoster() async throws {
        harness.repository.details["t"] = teamDetail()
        let viewModel = harness.makeDetailViewModel(for: destination)
        await viewModel.load()
        let entry = try #require(viewModel.detail?.entry(id: "e-mine"))
        let mate = try #require(entry.members.first { $0.userId == "m2" })

        await viewModel.makeCaptain(mate, in: entry)
        #expect(harness.repository.captainChanges.map(\.userID) == ["m2"])
        #expect(viewModel.myTeam?.captainUserId == "m2" && viewModel.myTeam?.members.first?.userId == "m2")

        await viewModel.removePlayer(mate, from: entry)
        #expect(harness.repository.leaves.last == .init(id: "t", entryID: "e-mine", userID: "m2"))
        #expect(viewModel.myTeam?.contains(userID: "m2") == false)
    }

    /// The captaincy never lands on a hand-added member: with only placeholders left the entry is gone whole, and a
    /// real member is preferred over an earlier manual one.
    @Test func aLeavingCaptainNeverHandsTheTeamToAHandAddedPlayer() {
        let captain = EntryMember(userId: TestFixtures.user.id, displayName: "You")
        let manual = EntryMember(userId: "manual#1", displayName: "Ola", manual: true)
        let mate = EntryMember(userId: "m2", displayName: "Jonas")

        let placeholders = TournamentEntry.fixture(id: "e", captainUserId: captain.userId, members: [captain, manual])
        #expect(placeholders.removing(userID: captain.userId) == nil, "a team of placeholders has no owner")

        let mixed = TournamentEntry.fixture(id: "e", captainUserId: captain.userId, members: [captain, manual, mate])
        let remaining = mixed.removing(userID: captain.userId)
        #expect(remaining?.captainUserId == "m2", "the captaincy skips the hand-added member")
    }
}
