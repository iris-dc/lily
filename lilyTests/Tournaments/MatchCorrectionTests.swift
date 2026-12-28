import Foundation
import Testing
@testable import lily

/// The organiser's correction in the models: who is offered it and until when, what a corrected match looks like,
/// what follows from it in the detail, and what the wire carries.
struct MatchCorrectionTests {
    private let me = TestFixtures.user.id
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let entries = (1...4).map {
        TournamentEntry.fixture(id: "e\($0)", name: "Team \($0)", captainUserId: "u-\($0)", seed: $0)
    }

    private func tournament(_ status: TournamentStatus = .inProgress,
                            format: TournamentFormat = .singleElimination,
                            organizer: String = TestFixtures.user.id,
                            completedAt: Date? = nil,
                            winner: String? = nil) -> Tournament {
        Tournament(id: "t",
                   name: "Cup",
                   type: .football,
                   format: format,
                   status: status,
                   visibility: .public,
                   teamSize: 1,
                   maxEntries: 8,
                   entryCount: 4,
                   allowsDraws: format == .roundRobin,
                   startsAt: now,
                   location: EventLocation(name: "Hall", coordinate: AppConfig.Location.mockCenter),
                   organizerUserId: organizer,
                   organizerName: "Marta",
                   winnerEntryId: winner,
                   completedAt: completedAt,
                   createdAt: now)
    }

    /// The first semi-final: Team 1 beat Team 4 by 3–1 unless told otherwise, and its winner goes on to the final.
    private func match(_ status: MatchStatus = .confirmed, scoreA: Int? = 3, scoreB: Int? = 1) -> TournamentMatch {
        TournamentMatch(id: "r01p001",
                        tournamentId: "t",
                        round: 1,
                        position: 1,
                        entryAId: "e1",
                        entryBId: "e4",
                        status: status,
                        scoreA: scoreA,
                        scoreB: scoreB,
                        winnerEntryId: "e1",
                        confirmedBy: "org",
                        nextMatchId: "r02p001",
                        nextSlot: .a)
    }

    private func actions(_ tournament: Tournament, _ match: TournamentMatch, as userID: String?) -> MatchActions {
        MatchActions(detail: .fixture(tournament: tournament, entries: entries), match: match, userID: userID, now: now)
    }

    // MARK: Who is offered it

    @Test func theOrganiserCorrectsAConfirmedScoreOrAWalkoverAndNothingElse() {
        let walkover = match(.walkover, scoreA: nil, scoreB: nil)
        for standing in [match(), walkover] {
            let offered = actions(tournament(), standing, as: me)
            #expect(offered.canCorrect && offered.takesScore && offered.offersWalkover, "\(standing.status)")
            #expect(!offered.canRecord && !offered.canWalkover && !offered.canConfirm && !offered.canSchedule)
        }
        for other in [MatchStatus.pending, .scheduled, .reported, .bye] {
            #expect(!actions(tournament(), match(other), as: me).canCorrect, "\(other) holds no entered result")
        }
        #expect(actions(tournament(.registration), match(), as: me) == .none)
        #expect(actions(tournament(.cancelled), match(), as: me) == .none)
    }

    @Test func aSideAndAGuestAreNeverOfferedIt() {
        var played = tournament(organizer: "org")
        played = played.updatingEntries(count: 4, myEntryId: "e1", at: now)
        #expect(actions(played, match(), as: me) == .none, "a decided match is final for a side")
        #expect(actions(tournament(), match(), as: nil) == .none)
        #expect(actions(tournament(organizer: "org"), match(), as: me) == .none, "an outsider")
    }

    /// A tournament that is over takes corrections for a week after its end, and no other action at all.
    @Test func aTournamentThatIsOverTakesCorrectionsForAWeek() {
        let window = AppConfig.Tournaments.correctionWindow
        let fresh = tournament(.completed, completedAt: now.addingTimeInterval(-window + 1), winner: "e1")
        let offered = actions(fresh, match(), as: me)
        #expect(offered.canCorrect && !offered.canRecord && !offered.canSchedule)
        #expect(fresh.takesCorrections(now: now))

        let old = tournament(.completed, completedAt: now.addingTimeInterval(-window), winner: "e1")
        #expect(!old.takesCorrections(now: now) && actions(old, match(), as: me) == .none)
        #expect(!tournament(.completed).takesCorrections(now: now), "an end nobody stamped is no window")
        #expect(window == 7 * .day, "Laurel's tournaments.correction-window")
    }

    // MARK: The corrected match

    @Test func aCorrectionAppliesAsTheOrganisersRecordOrWalkover() {
        let scored = MatchCorrection.score(scoreA: 1, scoreB: 3).applied(to: match(), by: me, at: now)
        #expect(scored.status == .confirmed && scored.scoreA == 1 && scored.scoreB == 3 && scored.winnerEntryId == "e4")
        #expect(scored.confirmedBy == me && scored.confirmedAt == now)

        let walked = MatchCorrection.walkover(winnerEntryID: "e4").applied(to: match(), by: me, at: now)
        #expect(walked.status == .walkover && walked.scoreA == nil && walked.scoreB == nil && walked.winnerEntryId == "e4")

        let back = MatchCorrection.score(scoreA: 2, scoreB: 0).applied(to: walked, by: me, at: now)
        #expect(back.status == .confirmed && back.winnerEntryId == "e1")
    }

    @Test func whatStandsIsNothingToCorrect() {
        #expect(MatchCorrection.score(scoreA: 3, scoreB: 1).isStanding(on: match()))
        #expect(!MatchCorrection.score(scoreA: 3, scoreB: 0).isStanding(on: match()))
        #expect(!MatchCorrection.walkover(winnerEntryID: "e1").isStanding(on: match()), "a walkover is another kind of result")
        let walkover = match(.walkover, scoreA: nil, scoreB: nil)
        #expect(MatchCorrection.walkover(winnerEntryID: "e1").isStanding(on: walkover))
        #expect(MatchCorrection.walkoverSides(of: walkover) == ["e4"], "the side that holds it is not offered it again")
        #expect(MatchCorrection.walkoverSides(of: match()) == ["e1", "e4"])

        var draft = MatchScoreDraft(match: match())
        #expect(draft.restates(match()), "the sheet opens on the score that stands")
        draft.scoreB = "2"
        #expect(!draft.restates(match()) && draft.canSubmit(permitsDraws: false))
        #expect(!MatchScoreDraft(match: walkover).restates(walkover), "a walkover opens empty")
    }

    @Test func aLostAnswerIsReadOffTheCorrectedMatch() {
        let correction = MatchCorrection.score(scoreA: 1, scoreB: 3)
        let corrected = correction.applied(to: match(), by: me, at: now)
        #expect(MatchWrite.correction(correction).landed(on: corrected, callerID: me))
        #expect(!MatchWrite.correction(correction).landed(on: match(), callerID: me), "the old result still stands")
        #expect(!MatchWrite.correction(correction).landed(on: corrected, callerID: "someone-else"))
    }

    // MARK: What follows in the detail

    private var bracket: TournamentDetail {
        let semi = match()
        let other = TournamentMatch(id: "r01p002",
                                    tournamentId: "t",
                                    round: 1,
                                    position: 2,
                                    entryAId: "e2",
                                    entryBId: "e3",
                                    nextMatchId: "r02p001",
                                    nextSlot: .b)
        let final = TournamentMatch(id: "r02p001", tournamentId: "t", round: 2, position: 1, entryAId: "e1")
        return .fixture(tournament: tournament(), entries: entries, matches: [semi, other, final])
    }

    @Test func anotherWinnerStandsInTheNextMatchAndTheSameOneMovesNothing() throws {
        let semi = try #require(bracket.match(id: "r01p001"))

        let kept = bracket.correcting(MatchCorrection.score(scoreA: 5, scoreB: 0).applied(to: semi, by: me, at: now), at: now)
        #expect(kept.match(id: "r02p001") == bracket.match(id: "r02p001") && kept.match(id: "r01p001")?.scoreA == 5)

        let turned = bracket.correcting(MatchCorrection.walkover(winnerEntryID: "e4").applied(to: semi, by: me, at: now), at: now)
        #expect(turned.match(id: "r02p001")?.entryAId == "e4" && turned.match(id: "r02p001")?.entryBId == nil)
        #expect(turned.tournament == bracket.tournament, "a tournament under way is not touched")

        let stranger = TournamentMatch(id: "r07p001", tournamentId: "t", round: 7, position: 1)
        #expect(bracket.correcting(stranger, at: now) == bracket, "a match the detail does not hold changes nothing")
    }

    @Test func theFinalOfATournamentThatIsOverNamesItsWinnerAgainAndKeepsItsEnd() throws {
        let ended = now.addingTimeInterval(-.day)
        let final = TournamentMatch(id: "r02p001",
                                    tournamentId: "t",
                                    round: 2,
                                    position: 1,
                                    entryAId: "e1",
                                    entryBId: "e2",
                                    status: .confirmed,
                                    scoreA: 2,
                                    scoreB: 1,
                                    winnerEntryId: "e1",
                                    confirmedBy: "org")
        let over = TournamentDetail.fixture(tournament: tournament(.completed, completedAt: ended, winner: "e1"),
                                            entries: entries,
                                            matches: [final])

        let same = over.correcting(MatchCorrection.score(scoreA: 4, scoreB: 1).applied(to: final, by: me, at: now), at: now)
        #expect(same.tournament == over.tournament, "the winner stays, so the tournament is as it was")

        let turned = over.correcting(MatchCorrection.score(scoreA: 1, scoreB: 2).applied(to: final, by: me, at: now), at: now)
        #expect(turned.tournament.winnerEntryId == "e2" && turned.tournament.status == .completed)
        #expect(turned.tournament.completedAt == ended && turned.tournament.updatedAt == now)
    }

    // MARK: The wire

    @Test func theBodyCarriesAScoreOrAWinnerNeverBoth() throws {
        let score = try ContractSamples.jsonObject(of: MatchCorrectionPayload(.score(scoreA: 1, scoreB: 3)))
        #expect(Set(score.keys) == ["scoreA", "scoreB"] && score["scoreA"] as? Int == 1 && score["scoreB"] as? Int == 3)

        let walkover = try ContractSamples.jsonObject(of: MatchCorrectionPayload(.walkover(winnerEntryID: "e4")))
        #expect(Set(walkover.keys) == ["winnerEntryId"] && walkover["winnerEntryId"] as? String == "e4")
        let path = AppConfig.API.Paths.matchCorrection(id: "t", matchID: "r01p001")
        #expect(path == "/api/tournaments/t/matches/r01p001/correction")
    }
}
