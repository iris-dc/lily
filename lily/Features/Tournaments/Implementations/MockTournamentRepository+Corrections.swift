import Foundation

#if DEBUG
/// The organiser's correction of a result that stands, with the backend's refusals in the backend's order: a signed-in
/// caller who may read the tournament, its organiser (`NOT_ORGANIZER`), a tournament that runs or ended within the
/// window (`MATCH_NOT_READY`), a match the id names (`MATCH_NOT_FOUND`) that holds a result somebody entered
/// (`MATCH_NOT_READY`: never a bye, never an open or merely reported match), a result the match can take, and then
/// what follows from another winner. The same result again answers the detail without a write.
extension MockTournamentRepository {
    func correct(id: String, matchID: String, _ correction: MatchCorrection) async throws -> TournamentDetail {
        try requireWellFormed(correction)
        try requireCaller()
        let detail = try readable(id)
        try requireOrganizer(of: detail)
        guard detail.tournament.takesCorrections(now: now()) else { throw AppError.matchNotReady }
        guard let match = detail.match(id: matchID) else { throw AppError.matchNotFound }
        guard match.holdsEnteredResult else { throw AppError.matchNotReady }
        try requireTakeable(correction, by: match, in: detail)
        if correction.isStanding(on: match) { return replayed(detail, "correction", matchID) }
        let corrected = correction.applied(to: match, by: MockTournamentFixtures.callerMarker, at: now())
        try requireNextMatchUntouched(after: corrected, replacing: match, in: detail)
        let outcome = "\(corrected.status.wireName), winner entry \(corrected.winnerEntryId ?? "none")"
        logger.info(.tournaments, "Mock match \(matchID) of \(id) corrected: \(outcome)")
        let stored = store(detail.correcting(corrected, at: now()))
        if stored.tournament.winnerEntryId != detail.tournament.winnerEntryId {
            logger.info(.tournaments, "Mock tournament \(id) has another winner after a correction")
        }
        return resolved(stored)
    }

    /// The request's own shape, judged before anything is read: a score in range.
    private func requireWellFormed(_ correction: MatchCorrection) throws {
        guard case let .score(scoreA, scoreB) = correction else { return }
        let range = AppConfig.Tournaments.scoreRange
        guard range.contains(scoreA), range.contains(scoreB) else { throw AppError.tournamentActionFailed }
    }

    /// A walkover goes to one of the match's two sides; a level score only where the tournament takes a draw.
    private func requireTakeable(_ correction: MatchCorrection, by match: TournamentMatch, in detail: TournamentDetail) throws {
        switch correction {
        case let .walkover(winnerEntryID):
            guard match.contains(entryID: winnerEntryID) else { throw AppError.tournamentActionFailed }
        case let .score(scoreA, scoreB):
            guard scoreA != scoreB || detail.tournament.permitsDraws else { throw AppError.drawNotAllowed }
        }
    }

    /// Another winner takes the old one's place in the next match of a bracket only while nothing was entered
    /// against that match: a report or a result there means it was played on the result being replaced.
    private func requireNextMatchUntouched(after corrected: TournamentMatch,
                                           replacing match: TournamentMatch,
                                           in detail: TournamentDetail) throws {
        guard corrected.winnerEntryId != match.winnerEntryId, let nextID = match.nextMatchId else { return }
        guard detail.match(id: nextID)?.status.isOpen == true else { throw AppError.overtaken(.laterMatchPlayed) }
    }
}
#endif
