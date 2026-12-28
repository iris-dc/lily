import Foundation

/// The result the organiser puts in place of one that stands: another score, or a walkover for one of the two
/// sides. The backend takes exactly one of the two, which the cases make the only thing that can be said.
nonisolated enum MatchCorrection: Hashable, Sendable {
    case score(scoreA: Int, scoreB: Int)
    case walkover(winnerEntryID: String)

    /// The match as the correction leaves it, the organiser stamped as on a record or a walkover of theirs.
    func applied(to match: TournamentMatch, by userID: String, at date: Date) -> TournamentMatch {
        switch self {
        case let .score(scoreA, scoreB): match.recording(scoreA, scoreB, by: userID, at: date)
        case let .walkover(winnerEntryID): match.walkover(winnerEntryId: winnerEntryID, by: userID, at: date)
        }
    }

    /// The sides a walkover may go to: both, less the one that holds a walkover already.
    static func walkoverSides(of match: TournamentMatch) -> [String] {
        [match.entryAId, match.entryBId].compactMap { $0 }.filter { !walkover(winnerEntryID: $0).isStanding(on: match) }
    }

    /// Whether `match` already stands exactly so: the same kind of result, score and winner.
    func isStanding(on match: TournamentMatch) -> Bool {
        switch self {
        case let .score(scoreA, scoreB):
            match.status == .confirmed && match.scoreA == scoreA && match.scoreB == scoreB
        case let .walkover(winnerEntryID):
            match.status == .walkover && match.winnerEntryId == winnerEntryID
        }
    }
}

nonisolated extension TournamentMatch {
    /// A result somebody entered, which the organiser may replace; a bye was never played.
    var holdsEnteredResult: Bool { status == .confirmed || status == .walkover }
}

nonisolated extension Tournament {
    /// Whether results may still be corrected: while the tournament runs, and for
    /// `AppConfig.Tournaments.correctionWindow` after its end.
    func takesCorrections(now: Date) -> Bool {
        switch status {
        case .inProgress:
            true
        case .completed:
            completedAt.map { now < $0.addingTimeInterval(AppConfig.Tournaments.correctionWindow) } ?? false
        default:
            false
        }
    }
}
