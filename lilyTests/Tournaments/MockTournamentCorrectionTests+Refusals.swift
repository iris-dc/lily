import Foundation
import Testing
@testable import lily

/// Who corrects, what holds nothing to correct, and the score a confirmation names. Split from the main file to
/// keep the suite's body under SwiftLint's limit.
extension MockTournamentCorrectionTests {
    /// Marta organises the table tennis; the caller plays in it and corrects nothing, whatever the match.
    @Test func onlyTheOrganiserCorrects() async throws {
        let id = MockTournamentFixtures.tableTennisID
        let settled = try #require(MockTournamentFixtures.tableTennisResults.first)

        await #expect(throws: AppError.notOrganizer) {
            try await repository.correct(id: id, matchID: settled.matchID, .score(scoreA: 0, scoreB: 3))
        }
        await #expect(throws: AppError.notOrganizer, "who asks is judged before the match is looked for") {
            try await repository.correct(id: id, matchID: "r09p009", .score(scoreA: 0, scoreB: 3))
        }
    }

    /// A bye was never played, a report is not a result yet, and a tournament still in registration has no result.
    @Test func aByeAReportAndAnUnstartedTournamentHoldNothingToCorrect() async throws {
        let started = try await startedCup(entries: 3)
        let bye = try #require(started.matches.first { $0.status == .bye })
        await #expect(throws: AppError.matchNotReady) {
            try await repository.correct(id: cup, matchID: bye.id, .walkover(winnerEntryID: bye.winnerEntryId ?? ""))
        }

        let played = try #require(semiFinals(of: started).first)
        let stored = try #require(repository.details[cup])
        repository.details[cup] = stored.replacing(match: played.reporting(2, 1, by: "seed-2", at: clock.now))
        await #expect(throws: AppError.matchNotReady) {
            try await repository.correct(id: cup, matchID: played.id, .score(scoreA: 1, scoreB: 2))
        }

        repository.seedLeague(id: league)
        await #expect(throws: AppError.matchNotReady) {
            try await repository.correct(id: league, matchID: "r01p001", .score(scoreA: 1, scoreB: 2))
        }
    }

    // MARK: The confirmation's score

    /// Jonas reported 3–2 against the caller: a confirmation that names another score is refused with nothing
    /// written, and the one that names it settles the match.
    @Test func aConfirmationNamesTheScoreItConfirms() async throws {
        let id = MockTournamentFixtures.tableTennisID
        let report = MockTournamentFixtures.tableTennisReport

        await #expect(throws: AppError.overtaken(.reportChanged)) {
            try await repository.confirm(id: id, matchID: report.matchID, scoreA: 2, scoreB: 3)
        }
        #expect(try await repository.tournament(id: id).match(id: report.matchID)?.status == .reported)
        await #expect(throws: AppError.tournamentActionFailed, "a score over the range is the body's own fault") {
            try await repository.confirm(id: id, matchID: report.matchID, scoreA: 1_000, scoreB: 2)
        }

        let confirmed = try await repository.confirm(id: id,
                                                     matchID: report.matchID,
                                                     scoreA: report.scoreA,
                                                     scoreB: report.scoreB)
        #expect(confirmed.match(id: report.matchID)?.status == .confirmed)
    }
}
