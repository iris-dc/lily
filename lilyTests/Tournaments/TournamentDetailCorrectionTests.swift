import Foundation
import Testing
@testable import lily

/// A confirmation that names its score, and the organiser's correction, from the detail: a report that changed is
/// read back and said, never repeated; a correction's answer replaces the detail, and its refusals and its lost
/// answer are read back like any match write's.
@MainActor
struct TournamentDetailCorrectionTests {
    private let harness = TournamentHarness()
    private let destination = TournamentDestination(id: "t", name: "Kickers Cup")

    private static func captain(_ seed: Int) -> String {
        seed == 1 ? TestFixtures.user.id : "u-\(seed)"
    }

    /// A started round robin of three the caller plays in as `p1`, with the other side's 3–1 report on the
    /// caller's first match loaded onto the screen.
    private func leagueWithAReport() async throws -> (viewModel: TournamentDetailViewModel, reported: TournamentMatch) {
        let players = (1...3).map { seed in
            TournamentEntry.fixture(id: "p\(seed)", name: "P\(seed)", captainUserId: Self.captain(seed), seed: seed)
        }
        let league = Tournament.fixture(id: "t",
                                        format: .roundRobin,
                                        entryCount: 3,
                                        organizerUserId: "seed-marta",
                                        myEntryId: "p1")
        let viewModel = await harness.loadedDetailViewModel(league, entries: players, for: destination)
        let started = try await harness.repository.start(id: "t")
        let mine = try #require(started.matches.first { $0.contains(entryID: "p1") })
        let otherSide = try #require([mine.entryAId, mine.entryBId].compactMap { $0 }.first { $0 != "p1" })
        let reporter = try #require(started.entry(id: otherSide)?.captainUserId)
        harness.repository.details["t"] = started.replacing(match: mine.reporting(3, 1, by: reporter, at: .now))
        await viewModel.load()
        return (viewModel, try #require(viewModel.detail?.match(id: mine.id)))
    }

    /// A started cup of four the caller organises, its first semi-final recorded 3–1.
    private func cupWithAResult() async throws -> (viewModel: TournamentDetailViewModel, settled: TournamentMatch) {
        let teams = (1...4).map { seed in
            TournamentEntry.fixture(id: "e\(seed)", name: "Team \(seed)", captainUserId: "u-\(seed)", seed: seed)
        }
        let cup = Tournament.fixture(id: "t", format: .singleElimination, entryCount: 4, organizerUserId: TestFixtures.user.id)
        let viewModel = await harness.loadedDetailViewModel(cup, entries: teams, for: destination)
        await viewModel.start()
        let semi = try #require(viewModel.detail?.match(id: "r01p001"))
        #expect(await viewModel.report(semi, scoreA: 3, scoreB: 1))
        return (viewModel, try #require(viewModel.detail?.match(id: "r01p001")))
    }

    // MARK: The confirmation

    @Test func aConfirmationNamesTheScoreOnScreen() async throws {
        let (viewModel, reported) = try await leagueWithAReport()

        #expect(await viewModel.confirm(reported))

        #expect(harness.repository.confirmedScores == [.init(matchID: reported.id, scoreA: 3, scoreB: 1)])
        #expect(viewModel.detail?.match(id: reported.id)?.status == .confirmed && harness.presentedError == nil)
    }

    /// The other side reported again while the sheet was open: the confirmation is refused, the fresh report goes
    /// on screen, the popup says the score changed, and the confirmation is not sent a second time.
    @Test func aReportThatChangedIsReadBackAndSaidNotRepeated() async throws {
        let (viewModel, reported) = try await leagueWithAReport()
        let stored = try #require(harness.repository.details["t"])
        let reporter = try #require(reported.reportedBy)
        harness.repository.details["t"] = stored.replacing(match: reported.reporting(1, 3, by: reporter, at: .now))

        #expect(await viewModel.confirm(reported) == false)

        #expect(harness.presentedError == .overtaken(.reportChanged))
        #expect(harness.repository.confirmedMatchIDs == [reported.id], "one request: a changed report is no race to rerun")
        let shown = try #require(viewModel.detail?.match(id: reported.id))
        #expect(shown.status == .reported && shown.scoreA == 1 && shown.scoreB == 3, "the sheet now offers the new score")
        #expect(harness.logs(.warning).mentioning("Confirm result for tournament t failed").count == 1)
        #expect(harness.logs(.error).isEmpty)
    }

    /// The refusal with the named score still standing was a write that crossed this one: the gate repeats it once,
    /// and the repeat settles the match.
    @Test func theSameScoreStillStandingIsARaceTheGateRepeats() async throws {
        let (viewModel, reported) = try await leagueWithAReport()
        harness.repository.transientErrors = [.overtaken(.reportChanged)]

        #expect(await viewModel.confirm(reported))

        #expect(harness.repository.confirmedMatchIDs == [reported.id, reported.id])
        #expect(viewModel.detail?.match(id: reported.id)?.status == .confirmed && harness.presentedError == nil)
    }

    @Test func aMatchWithoutAScoreIsNotConfirmed() async throws {
        let (viewModel, reported) = try await leagueWithAReport()
        let open = try #require(viewModel.detail?.matches.first { $0.id != reported.id })

        #expect(await viewModel.confirm(open) == false)
        #expect(harness.repository.confirmedMatchIDs.isEmpty && harness.presentedError == nil)
    }

    @Test func theMessagesSayWhatChanged() {
        let changed = ErrorMessageMapper.message(for: .overtaken(.reportChanged))
        #expect(changed.title == "The score changed")
        #expect(changed.body == "A different score was reported meanwhile. Check it before you confirm.")
        let played = ErrorMessageMapper.message(for: .overtaken(.laterMatchPlayed))
        #expect(played.title == "The winner can't change" && played.body == "The next match was already played on this result.")
        #expect(AppError.overtaken(.reportChanged).isTournamentRefusal)
        #expect(AppError.overtaken(.laterMatchPlayed).isWorthAFreshDetail)
        #expect(!AppError.overtaken(.reportChanged).asksForAnotherTry, "nothing repeats it by itself")
    }

    // MARK: The correction

    @Test func theOrganiserCorrectsAResultAndTheDetailShowsIt() async throws {
        let (viewModel, settled) = try await cupWithAResult()
        #expect(viewModel.actions(for: settled).canCorrect)

        #expect(await viewModel.correct(settled, .score(scoreA: 1, scoreB: 3)))

        let corrected = try #require(viewModel.detail?.match(id: settled.id))
        #expect(corrected.scoreA == 1 && corrected.scoreB == 3 && corrected.winnerEntryId == settled.entryBId)
        #expect(viewModel.detail?.match(id: "r02p001")?.contains(entryID: settled.entryBId) == true, "the other side moved on")
        #expect(harness.repository.corrections.map(\.matchID) == [settled.id])
        #expect(harness.repository.corrections.first?.correction == .score(scoreA: 1, scoreB: 3))
        #expect(harness.logs(.info).mentioning(settled.id, "result corrected").count == 1)
        #expect(harness.sink.tournaments.last?.id == "t", "the lists behind learn of it")
    }

    @Test func aWalkoverInPlaceOfAScoreGoesThroughTheCorrection() async throws {
        let (viewModel, settled) = try await cupWithAResult()
        let other = try #require(settled.entryBId)

        #expect(await viewModel.correct(settled, .walkover(winnerEntryID: other)))

        #expect(viewModel.detail?.match(id: settled.id)?.status == .walkover && harness.repository.walkovers.isEmpty)
    }

    /// The next match was played meanwhile: the fresh detail goes on screen before the popup says why not.
    @Test func aLaterMatchPlayedIsReadBackAndSaid() async throws {
        let (viewModel, settled) = try await cupWithAResult()
        harness.repository.actionError = AppError.overtaken(.laterMatchPlayed)
        let fetches = harness.repository.fetchedIDs.count

        #expect(await viewModel.correct(settled, .score(scoreA: 1, scoreB: 3)) == false)

        #expect(harness.presentedError == .overtaken(.laterMatchPlayed))
        #expect(harness.repository.fetchedIDs.count == fetches + 1, "read back once")
        #expect(harness.repository.corrections.count == 1, "never repeated")
        #expect(viewModel.detail?.match(id: settled.id)?.scoreA == 3, "the result stands")
        #expect(harness.logs(.warning).mentioning("Correct result for tournament t failed").count == 1)
        #expect(harness.logs(.error).isEmpty)
    }

    @Test func aLostAnswerToACorrectionIsReadOffTheMatch() async throws {
        let (viewModel, settled) = try await cupWithAResult()
        harness.repository.lostAnswerError = AppError.network

        #expect(await viewModel.correct(settled, .score(scoreA: 0, scoreB: 2)))

        #expect(viewModel.detail?.match(id: settled.id)?.scoreB == 2 && harness.presentedError == nil)
        #expect(harness.logs(.info).mentioning("Correct result landed", settled.id).count == 1)
    }

    // MARK: A player added by hand

    /// The first add's answer is lost though it landed; the sheet's second tap carries the same id, so the team
    /// holds the player once and the sheet closes.
    @Test func anAddSentAgainUnderItsIdAddsNobodyTwice() async throws {
        let captain = EntryMember(userId: TestFixtures.user.id, displayName: "You")
        let team = TournamentEntry.fixture(id: "e-mine", name: "Us", captainUserId: captain.userId, members: [captain])
        let cup = Tournament.fixture(id: "t", teamSize: 5, entryCount: 1, myEntryId: "e-mine")
        let viewModel = await harness.loadedDetailViewModel(cup, entries: [team], for: destination)
        let entry = try #require(viewModel.detail?.entry(id: "e-mine"))
        let chosen = UUID().uuidString
        harness.repository.lostAnswerError = AppError.network
        harness.repository.detailError = AppError.network

        #expect(await viewModel.addPlayer(named: "Ola", to: entry, clientMemberID: chosen) == false, "nothing could be read back")
        harness.repository.detailError = nil
        #expect(await viewModel.addPlayer(named: "Ola", to: entry, clientMemberID: chosen))

        let members = try #require(viewModel.detail?.entry(id: "e-mine")?.members)
        #expect(members.filter { $0.displayName == "Ola" }.map(\.userId) == [EntryMember.manualID(forClientMemberID: chosen)])
        #expect(harness.repository.addedMembers.map(\.clientMemberID) == [chosen, chosen])
        #expect(EntryMember.manualID(forClientMemberID: "3F2504E0-4F89-11D3-9A0C-0305E82C3301")
            == "manual#3f2504e0-4f89-11d3-9a0c-0305e82c3301", "the backend stores the id lower-cased")
    }
}
