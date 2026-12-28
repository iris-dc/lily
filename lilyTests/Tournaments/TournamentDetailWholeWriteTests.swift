import Foundation
import Testing
@testable import lily

/// Start and Cancel, the two organiser writes with the widest effect, settle a lost answer as every entry and match
/// write does: the backend commits before it answers, so the detail is read back before anything is reported. And
/// a read-back that finds the tournament gone says so on the screen, whatever write it followed.
@MainActor
struct TournamentDetailWholeWriteTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")

    /// A cup of four teams in registration that the caller organises and captains Team 1 in.
    private func openCup() async -> TournamentDetailViewModel {
        let teams = (1...4).map { seed in
            TournamentEntry.fixture(id: "e\(seed)",
                                    name: "Team \(seed)",
                                    captainUserId: seed == 1 ? TestFixtures.user.id : "u-\(seed)",
                                    seed: seed)
        }
        let cup = Tournament.fixture(id: "t",
                                     format: .singleElimination,
                                     teamSize: 5,
                                     entryCount: 4,
                                     organizerUserId: TestFixtures.user.id,
                                     myEntryId: "e1")
        return await harness.loadedDetailViewModel(cup, entries: teams, for: destination)
    }

    @Test func aLostAnswerToAStartThatLandedIsNotReported() async {
        let viewModel = await openCup()
        let fetches = harness.repository.fetchedIDs.count
        harness.repository.lostAnswerError = AppError.network

        await viewModel.start()

        #expect(viewModel.tournament?.status == .inProgress && viewModel.hasMatches && !viewModel.permissions.showsStart)
        #expect(harness.repository.startedIDs == ["t"] && harness.repository.fetchedIDs.count == fetches + 1, "read back once")
        #expect(harness.presentedError == nil && harness.logs(.error).isEmpty)
        #expect(harness.logs(.info).mentioning("Start for tournament t landed", "\(AppError.network)").count == 1)
        #expect(harness.sink.tournaments.last?.status == .inProgress, "the lists behind learn of the start")
    }

    @Test func aLostAnswerToACancelThatLandedIsNotReported() async {
        let viewModel = await openCup()
        let fetches = harness.repository.fetchedIDs.count
        harness.repository.lostAnswerError = AppError.tournamentActionFailed

        await viewModel.cancel()

        #expect(viewModel.tournament?.status == .cancelled && !viewModel.permissions.canCancel)
        #expect(harness.repository.cancelledIDs == ["t"] && harness.repository.fetchedIDs.count == fetches + 1)
        #expect(harness.presentedError == nil && harness.logs(.error).isEmpty)
        #expect(harness.logs(.info).mentioning("Cancel for tournament t landed").count == 1)
        #expect(harness.sink.tournaments.last?.status == .cancelled)
    }

    /// The read-back is the authority: a start that did not land is reported, with the screen as the backend has it.
    @Test func aStartThatDidNotLandIsReportedAfterTheReadBack() async {
        let viewModel = await openCup()
        let fetches = harness.repository.fetchedIDs.count
        harness.repository.actionError = AppError.network

        await viewModel.start()

        #expect(harness.repository.fetchedIDs.count == fetches + 1)
        #expect(viewModel.tournament?.status == .registration && !viewModel.hasMatches)
        #expect(harness.presentedError == .network)
        #expect(harness.logs(.error).mentioning("Start for tournament t failed", "\(AppError.network)").count == 1)
    }

    /// A read-back that fails leaves the screen as it was and the write's own error on the popup.
    @Test func aStartWhoseReadBackFailsIsReportedAsItWas() async {
        let viewModel = await openCup()
        harness.repository.lostAnswerError = AppError.network
        harness.repository.detailError = AppError.tournamentsUnavailable

        await viewModel.start()

        #expect(harness.presentedError == .network && viewModel.tournament?.status == .registration)
        #expect(!viewModel.isGone)
    }

    /// An operator deleted the tournament while it was open: the write is refused as not found, the read-back
    /// finds nothing, and the screen goes with the room instead of offering the same control again.
    @Test func aWriteRefusedAsNotFoundDismissesTheScreen() async {
        await harness.loadGroups([.tournamentRoomFixture(id: "t")])
        let viewModel = await harness.loadedDetailViewModel(.fixture(entryCount: 1), for: destination)
        harness.repository.details["t"] = nil
        harness.repository.actionError = AppError.tournamentNotFound
        let version = harness.changes.version

        await viewModel.join()

        #expect(viewModel.isGone && viewModel.state == .notFound)
        #expect(harness.presentedError == .tournamentNotFound, "the popup says why")
        #expect(harness.groups.groups.isEmpty && harness.changes.version > version)
        #expect(harness.logs(.info).mentioning("Tournament t is gone by the read after a write").count == 1)
    }

    /// The same for the organiser's writes and for a match write: every read-back routes a 404 to the screen.
    @Test func aStartAndAMatchWriteRefusedAsNotFoundDismissTheScreenToo() async throws {
        let organiser = await openCup()
        harness.repository.details["t"] = nil
        harness.repository.actionError = AppError.tournamentNotFound
        await organiser.start()
        #expect(organiser.isGone && harness.presentedError == .tournamentNotFound)

        harness.repository.actionError = nil
        let side = await openCup()
        harness.repository.details["t"] = try await harness.repository.start(id: "t")
        await side.load()
        let match = try #require(side.detail?.matches.first { $0.contains(entryID: "e1") })
        harness.repository.details["t"] = nil
        harness.repository.actionError = AppError.tournamentNotFound

        #expect(await side.report(match, scoreA: 2, scoreB: 1) == false)
        #expect(side.isGone && side.state == .notFound)
    }

    /// A leave of a private tournament whose answer was lost: the leave landed, so the caller may no longer read
    /// it. The read-back's 404 takes the screen and the room away; the request's own failure is still said.
    @Test func aLostLeaveWhoseReadBackFindsNothingTakesTheScreenAway() async {
        await harness.loadGroups([.tournamentRoomFixture(id: "t")])
        let entered = Tournament.fixture(visibility: .private, entryCount: 1, myEntryId: "e1")
        let mine = TournamentEntry.fixture(id: "e1", captainUserId: TestFixtures.user.id)
        let viewModel = await harness.loadedDetailViewModel(entered, entries: [mine], for: destination)
        harness.repository.lostAnswerError = AppError.network
        harness.repository.detailError = AppError.tournamentNotFound

        await viewModel.leave()

        #expect(viewModel.isGone && viewModel.state == .notFound && harness.groups.groups.isEmpty)
        #expect(harness.presentedError == .network)
    }
}
