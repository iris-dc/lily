import Foundation

/// What the caller may do with one match, decided in one place from the tournament's state, the match's status and
/// who the caller is, so the sheet, the cells and the tests agree. Nothing is offered before the start, to guests,
/// outsiders or an entrant whose match it is not, and after the end only the organiser's correction is. The
/// organiser records (confirmed at once), gives a walkover, confirms a reported score and sets the time and place of
/// any match not yet decided (a later round's before its sides are known), and corrects a result that stands, for
/// as long as the tournament takes corrections; a side reports until the other side has reported, then confirms
/// or disputes.
nonisolated struct MatchActions: Equatable, Sendable {
    let canReport: Bool
    let canConfirm: Bool
    let canDispute: Bool
    let canRecord: Bool
    let canWalkover: Bool
    let canSchedule: Bool
    /// A confirmed score or a walkover the organiser may replace with another score or another walkover.
    let canCorrect: Bool
    /// The caller's side reported and the other side has not answered yet: a caption, no action.
    let awaitsOtherSide: Bool

    static let none = MatchActions(canReport: false,
                                   canConfirm: false,
                                   canDispute: false,
                                   canRecord: false,
                                   canWalkover: false,
                                   canSchedule: false,
                                   canCorrect: false,
                                   awaitsOtherSide: false)

    var isEmpty: Bool { self == .none }
    /// Whether the sheet shows score fields: a report, a record or a correction is on offer.
    var takesScore: Bool { canReport || canRecord || canCorrect }
    /// Whether the sheet offers a walkover: for a match still to decide, or in place of the result that stands.
    var offersWalkover: Bool { canWalkover || canCorrect }
}

/// The rule itself; in an extension so the memberwise init above stays synthesized.
nonisolated extension MatchActions {
    init(detail: TournamentDetail, match: TournamentMatch, userID: String?, now: Date) {
        guard let userID else {
            self = .none
            return
        }
        let tournament = detail.tournament
        switch TournamentRole(tournament: tournament, userID: userID) {
        case .organizer:
            self = .organizer(match, in: tournament, now: now)
        case .entrant(let entryID):
            guard tournament.status == .inProgress, match.contains(entryID: entryID),
                  let entry = detail.entry(id: entryID) else {
                self = .none
                return
            }
            self = .side(match, entry: entry)
        case .guest, .outsider:
            self = .none
        }
    }

    /// The organiser's word is final: a record confirms at once, a reported score is confirmed with one tap; the time
    /// and place may be set until the match is decided (the backend refuses a schedule on a confirmed match alone).
    /// All of that while the tournament runs; a correction also for a while after its end.
    private static func organizer(_ match: TournamentMatch, in tournament: Tournament, now: Date) -> MatchActions {
        let isRunning = tournament.status == .inProgress
        return MatchActions(canReport: false,
                            canConfirm: isRunning && match.status == .reported,
                            canDispute: false,
                            canRecord: isRunning && match.isReadyForResult,
                            canWalkover: isRunning && match.isReadyForResult,
                            canSchedule: isRunning && !match.isDecided,
                            canCorrect: match.holdsEnteredResult && tournament.takesCorrections(now: now),
                            awaitsOtherSide: false)
    }

    /// A side reports until the other side has reported; then it confirms or disputes that report, and a report of
    /// its own waits for the other side.
    private static func side(_ match: TournamentMatch, entry: TournamentEntry) -> MatchActions {
        let reportedByMySide = match.reportedBy.map { entry.contains(userID: $0) } ?? false
        let otherSideReported = match.status == .reported && !reportedByMySide
        return MatchActions(canReport: match.isReadyForResult && !otherSideReported,
                            canConfirm: otherSideReported,
                            canDispute: otherSideReported,
                            canRecord: false,
                            canWalkover: false,
                            canSchedule: false,
                            canCorrect: false,
                            awaitsOtherSide: match.status == .reported && reportedByMySide)
    }
}
