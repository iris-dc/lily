import Foundation
import Testing
@testable import lily

/// The mock corrects a result the way the backend does: the organiser alone, a confirmed score or a walkover, the
/// winner kept or moved on while the next match is untouched, a tournament that is over for a week after its end.
@MainActor
struct MockTournamentCorrectionTests {
    let clock = DateClock()
    let identity = FakeIdentityProvider(currentUserID: "mock-apple")
    let logger = SpyLogger()
    let repository: MockTournamentRepository
    let cup = "cup"
    let league = "league"

    init() {
        let clock = clock
        let groups = MockGroupRepository(identity: identity, logger: logger, now: { clock.now })
        repository = MockTournamentRepository(groups: groups, identity: identity, logger: logger, now: { clock.now })
    }

    /// A started bracket of four the caller organises without playing: two semi-finals and the final.
    func startedCup(entries count: Int = 4) async throws -> TournamentDetail {
        let entries = (1...count).map { seed in
            TournamentEntry.fixture(id: "e\(seed)",
                                    tournamentId: cup,
                                    name: "Team \(seed)",
                                    captainUserId: "seed-\(seed)",
                                    seed: seed)
        }
        let tournament = Tournament.fixture(id: cup,
                                            format: .singleElimination,
                                            entryCount: count,
                                            organizerUserId: MockTournamentFixtures.callerMarker)
        repository.details[cup] = .fixture(tournament: tournament, entries: entries)
        return try await repository.start(id: cup)
    }

    func semiFinals(of detail: TournamentDetail) -> [TournamentMatch] {
        detail.matches.filter { $0.round == 1 && $0.hasBothSides }
    }

    func final(of detail: TournamentDetail) throws -> TournamentMatch {
        try #require(detail.matches.first { $0.nextMatchId == nil })
    }

    /// A recorded semi-final with the side that won it and the side that lost it.
    struct RecordedSemi {
        let match: TournamentMatch
        let winner: String
        let loser: String
    }

    /// The semi-final recorded 3–1 for its first side.
    func recordedSemi() async throws -> RecordedSemi {
        let semi = try #require(semiFinals(of: try await startedCup()).first)
        let recorded = try await repository.report(id: cup, matchID: semi.id, scoreA: 3, scoreB: 1)
        let match = try #require(recorded.match(id: semi.id))
        return RecordedSemi(match: match, winner: try #require(match.entryAId), loser: try #require(match.entryBId))
    }

    // MARK: The winner kept

    @Test func aCorrectionThatKeepsTheWinnerChangesThatMatchAlone() async throws {
        let recorded = try await recordedSemi()
        let (semi, winner) = (recorded.match, recorded.winner)
        let before = try final(of: try await repository.tournament(id: cup))

        let corrected = try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 5, scoreB: 2))

        let match = try #require(corrected.match(id: semi.id))
        #expect(match.status == .confirmed && match.scoreA == 5 && match.scoreB == 2 && match.winnerEntryId == winner)
        #expect(match.confirmedBy == "mock-apple" && corrected.tournament.status == .inProgress)
        #expect(try final(of: corrected) == before, "nothing else moves")
        #expect(logger.hasLine(in: .tournaments, at: .info, mentioning: "corrected", semi.id))
    }

    /// Whatever was played since: the final is decided and the semi-final's score is still corrected.
    @Test func theWinnerKeptAScoreIsCorrectedAfterTheNextMatchWasPlayed() async throws {
        let recorded = try await recordedSemi()
        let (semi, winner) = (recorded.match, recorded.winner)
        let other = try #require(semiFinals(of: try await repository.tournament(id: cup)).first { $0.id != semi.id })
        _ = try await repository.report(id: cup, matchID: other.id, scoreA: 2, scoreB: 0)
        let last = try final(of: try await repository.tournament(id: cup))
        let over = try await repository.report(id: cup, matchID: last.id, scoreA: 1, scoreB: 0)
        #expect(over.tournament.status == .completed)

        let corrected = try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 4, scoreB: 0))

        #expect(corrected.match(id: semi.id)?.scoreA == 4 && corrected.match(id: semi.id)?.winnerEntryId == winner)
        #expect(corrected.tournament.winnerEntryId == over.tournament.winnerEntryId)
        #expect(corrected.tournament.completedAt == over.tournament.completedAt)
    }

    // MARK: Another winner

    @Test func anotherWinnerTakesTheOldOnesPlaceInTheNextMatchWhileItIsUntouched() async throws {
        let recorded = try await recordedSemi()
        let (semi, winner, loser) = (recorded.match, recorded.winner, recorded.loser)
        let before = try final(of: try await repository.tournament(id: cup))
        #expect(before.contains(entryID: winner))

        let corrected = try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 1, scoreB: 3))

        let after = try final(of: corrected)
        #expect(corrected.match(id: semi.id)?.winnerEntryId == loser)
        #expect(after.contains(entryID: loser) && !after.contains(entryID: winner), "the same slot, the other side")

        let timed = MatchSchedule(scheduledAt: clock.now.addingTimeInterval(.day))
        _ = try await repository.schedule(id: cup, matchID: after.id, timed)
        let back = try await repository.correct(id: cup, matchID: semi.id, .walkover(winnerEntryID: winner))
        #expect(try final(of: back).contains(entryID: winner), "a time set on the next match is nothing played")
        #expect(back.match(id: semi.id)?.status == .walkover && back.match(id: semi.id)?.scoreA == nil)
    }

    /// A report or a result against the next match means it was played on the old result: nothing is written.
    @Test func anotherWinnerIsRefusedOnceTheNextMatchWasPlayed() async throws {
        let recorded = try await recordedSemi()
        let (semi, winner, loser) = (recorded.match, recorded.winner, recorded.loser)
        let other = try #require(semiFinals(of: try await repository.tournament(id: cup)).first { $0.id != semi.id })
        _ = try await repository.report(id: cup, matchID: other.id, scoreA: 2, scoreB: 0)
        let last = try final(of: try await repository.tournament(id: cup))
        let stored = try #require(repository.details[cup])
        repository.details[cup] = stored.replacing(match: last.reporting(1, 0, by: "seed-1", at: clock.now))

        for correction in [MatchCorrection.score(scoreA: 0, scoreB: 2), .walkover(winnerEntryID: loser)] {
            await #expect(throws: AppError.overtaken(.laterMatchPlayed)) {
                try await repository.correct(id: cup, matchID: semi.id, correction)
            }
        }
        #expect(try await repository.tournament(id: cup).match(id: semi.id)?.winnerEntryId == winner)

        _ = try await repository.report(id: cup, matchID: last.id, scoreA: 1, scoreB: 0)
        await #expect(throws: AppError.overtaken(.laterMatchPlayed), "a settled next match makes the winner final") {
            try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 0, scoreB: 2))
        }
    }

    // MARK: A tournament that is over

    @Test func theFinalOfATournamentThatIsOverNamesTheOtherWinnerWithinAWeek() async throws {
        for semi in semiFinals(of: try await startedCup()) {
            _ = try await repository.report(id: cup, matchID: semi.id, scoreA: 3, scoreB: 0)
        }
        let last = try final(of: try await repository.tournament(id: cup))
        let over = try await repository.report(id: cup, matchID: last.id, scoreA: 2, scoreB: 1)
        let (champion, runnerUp) = (try #require(last.entryAId), try #require(last.entryBId))
        #expect(over.tournament.status == .completed && over.tournament.winnerEntryId == champion)

        clock.advance(by: AppConfig.Tournaments.correctionWindow - 1)
        let corrected = try await repository.correct(id: cup, matchID: last.id, .score(scoreA: 1, scoreB: 2))

        #expect(corrected.tournament.status == .completed && corrected.tournament.winnerEntryId == runnerUp)
        #expect(corrected.tournament.completedAt == over.tournament.completedAt, "its end stays when it was")
        #expect(logger.hasLine(in: .tournaments, at: .info, mentioning: "another winner"))

        clock.advance(by: 1)
        await #expect(throws: AppError.matchNotReady, "a week after its end the results stand") {
            try await repository.correct(id: cup, matchID: last.id, .score(scoreA: 2, scoreB: 1))
        }
    }

    /// A league once over: the table is recomputed and its leader is the winner.
    @Test func aLeagueOnceOverTurnsTheTableAndTheWinner() async throws {
        repository.seedLeague(id: league)
        let started = try await repository.start(id: league)
        for match in started.matches {
            _ = try await repository.report(id: league, matchID: match.id, scoreA: 2, scoreB: 0)
        }
        let over = try await repository.tournament(id: league)
        let leader = try #require(over.tournament.winnerEntryId)
        #expect(over.tournament.status == .completed && over.standings.first?.entryId == leader)
        let won = try #require(over.matches.first { $0.winnerEntryId == leader })
        let turned: MatchCorrection = won.entryAId == leader ? .score(scoreA: 0, scoreB: 9) : .score(scoreA: 9, scoreB: 0)

        let corrected = try await repository.correct(id: league, matchID: won.id, turned)

        #expect(corrected.standings.first?.entryId != leader, "the table turned")
        #expect(corrected.tournament.winnerEntryId == corrected.standings.first?.entryId)
        #expect(corrected.tournament.status == .completed)
    }

    /// A league under way: a draw is a correction where the tournament takes one, and nothing else follows.
    @Test func aLeagueUnderWayTakesADrawAndOnlyTheTableFollows() async throws {
        repository.seedLeague(id: league)
        let first = try #require(try await repository.start(id: league).matches.first)
        _ = try await repository.report(id: league, matchID: first.id, scoreA: 2, scoreB: 0)

        let corrected = try await repository.correct(id: league, matchID: first.id, .score(scoreA: 1, scoreB: 1))

        let match = try #require(corrected.match(id: first.id))
        #expect(match.status == .confirmed && match.winnerEntryId == nil && corrected.tournament.status == .inProgress)
        #expect(corrected.standings.filter { $0.drawn == 1 }.count == 2)
    }

    // MARK: Refusals and the repeat

    @Test func theSameResultAgainAnswersTheDetailAndWritesNothing() async throws {
        let recorded = try await recordedSemi()
        let (semi, winner) = (recorded.match, recorded.winner)
        let standing = try await repository.tournament(id: cup)

        #expect(try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 3, scoreB: 1)) == standing)
        #expect(logger.hasLine(in: .tournaments, mentioning: semi.id, "correction", "repeated"))

        let walked = try await repository.correct(id: cup, matchID: semi.id, .walkover(winnerEntryID: winner))
        #expect(try await repository.correct(id: cup, matchID: semi.id, .walkover(winnerEntryID: winner)) == walked)
    }

    @Test func refusalsComeInTheBackendsOrder() async throws {
        let semi = try await recordedSemi().match
        let open = try #require(semiFinals(of: try await repository.tournament(id: cup)).first { $0.id != semi.id })
        let score = MatchCorrection.score(scoreA: 2, scoreB: 1)

        await #expect(throws: AppError.tournamentActionFailed, "a score out of range is the body's own fault") {
            try await repository.correct(id: cup, matchID: "no-such-match", .score(scoreA: 1_000, scoreB: 0))
        }
        await #expect(throws: AppError.matchNotFound) { try await repository.correct(id: cup, matchID: "r09p009", score) }
        await #expect(throws: AppError.matchNotReady, "an open match holds nothing to correct") {
            try await repository.correct(id: cup, matchID: open.id, score)
        }
        await #expect(throws: AppError.tournamentActionFailed, "a walkover goes to one of the two sides") {
            try await repository.correct(id: cup, matchID: semi.id, .walkover(winnerEntryID: "someone-else"))
        }
        await #expect(throws: AppError.drawNotAllowed) {
            try await repository.correct(id: cup, matchID: semi.id, .score(scoreA: 2, scoreB: 2))
        }
        #expect(try await repository.tournament(id: cup).match(id: semi.id) == semi, "none of them wrote")

        identity.currentUserID = nil
        await #expect(throws: AppError.sessionExpired) { try await repository.correct(id: cup, matchID: semi.id, score) }
    }
}
