import Foundation

/// One match as the backend answers it: `round` and `position` are 1-based and the id is `r<round>p<position>` with
/// two- and three-digit padding; a side is absent until its feeder match decided it; in single elimination the next
/// pointers say where the winner goes, and a bye carries its one entry as the winner already.
nonisolated struct TournamentMatch: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let tournamentId: String
    let round: Int
    let position: Int
    private(set) var entryAId: String?
    private(set) var entryBId: String?
    private(set) var status: MatchStatus
    private(set) var scoreA: Int?
    private(set) var scoreB: Int?
    private(set) var winnerEntryId: String?
    private(set) var isDisputed: Bool
    private(set) var scheduledAt: Date?
    private(set) var location: EventLocation?
    private(set) var reportedBy: String?
    private(set) var reportedAt: Date?
    private(set) var confirmedBy: String?
    private(set) var confirmedAt: Date?
    let nextMatchId: String?
    let nextSlot: MatchSlot?

    init(id: String,
         tournamentId: String,
         round: Int,
         position: Int,
         entryAId: String? = nil,
         entryBId: String? = nil,
         status: MatchStatus = .pending,
         scoreA: Int? = nil,
         scoreB: Int? = nil,
         winnerEntryId: String? = nil,
         isDisputed: Bool = false,
         scheduledAt: Date? = nil,
         location: EventLocation? = nil,
         reportedBy: String? = nil,
         reportedAt: Date? = nil,
         confirmedBy: String? = nil,
         confirmedAt: Date? = nil,
         nextMatchId: String? = nil,
         nextSlot: MatchSlot? = nil) {
        self.id = id
        self.tournamentId = tournamentId
        self.round = round
        self.position = position
        self.entryAId = entryAId
        self.entryBId = entryBId
        self.status = status
        self.scoreA = scoreA
        self.scoreB = scoreB
        self.winnerEntryId = winnerEntryId
        self.isDisputed = isDisputed
        self.scheduledAt = scheduledAt
        self.location = location
        self.reportedBy = reportedBy
        self.reportedAt = reportedAt
        self.confirmedBy = confirmedBy
        self.confirmedAt = confirmedAt
        self.nextMatchId = nextMatchId
        self.nextSlot = nextSlot
    }

    /// A match the mock builds from the schedule's pairing, under its tournament.
    init(pairing: TournamentSchedule.Pairing, tournamentId: String) {
        self.init(id: pairing.id,
                  tournamentId: tournamentId,
                  round: pairing.round,
                  position: pairing.position,
                  entryAId: pairing.entryAId,
                  entryBId: pairing.entryBId,
                  status: pairing.status,
                  winnerEntryId: pairing.winnerEntryId,
                  nextMatchId: pairing.nextMatchId,
                  nextSlot: pairing.nextSlot)
    }

    var hasBothSides: Bool { entryAId != nil && entryBId != nil }
    var isDecided: Bool { status.isDecided }
    /// A dispute nobody has answered yet: the match is open again and no fresh score is in. `isDisputed` itself stays
    /// set for good once a result was disputed, as the backend keeps it, so the screens read this.
    var isOpenDispute: Bool { isDisputed && status.isOpen }
    /// Whether a result may be taken: both sides known, not decided, the tournament's state being the caller's check.
    var isReadyForResult: Bool { hasBothSides && (status.isOpen || status == .reported) }
    var hasSchedule: Bool { scheduledAt != nil || location != nil }

    /// What one side reads off this match; only a side of a decided match is judged, anyone else reads `undecided`.
    /// A decided match without a winner is a draw, as Laurel's `MatchSides.winnerOf` answers null for a level score.
    func outcome(for entryID: String?) -> MatchOutcome {
        guard let entryID, contains(entryID: entryID), isDecided else { return .undecided }
        guard let winnerEntryId else { return .drew }
        return winnerEntryId == entryID ? .won : .lost
    }

    func contains(entryID: String?) -> Bool {
        entryID != nil && (entryAId == entryID || entryBId == entryID)
    }

    /// The side a winner's feeder match sends it into; a slot this build cannot name places nobody.
    func placing(_ entryID: String, in slot: MatchSlot) -> TournamentMatch {
        var copy = self
        switch slot {
        case .a: copy.entryAId = entryID
        case .b: copy.entryBId = entryID
        case .unknown: break
        }
        return copy
    }

    /// A side's provisional score: `reported`, the reporter stamped; a report before it is replaced.
    func reporting(_ scoreA: Int, _ scoreB: Int, by userID: String, at date: Date) -> TournamentMatch {
        var copy = self
        copy.status = .reported
        copy.scoreA = scoreA
        copy.scoreB = scoreB
        copy.reportedBy = userID
        copy.reportedAt = date
        return copy
    }

    /// The organiser's score: final at once, the organiser stamped as reporter and confirmer alike.
    func recording(_ scoreA: Int, _ scoreB: Int, by userID: String, at date: Date) -> TournamentMatch {
        var copy = settled(scoreA, scoreB, by: userID, at: date)
        copy.reportedBy = userID
        copy.reportedAt = date
        return copy
    }

    /// The other side, or the organiser, stands behind the reported score; the reporter stays as stamped.
    func confirming(by userID: String, at date: Date) -> TournamentMatch {
        guard let scoreA, let scoreB else { return self }
        return settled(scoreA, scoreB, by: userID, at: date)
    }

    /// The report rejected: open again (`scheduled` when the match has a time), the score and the reporter dropped,
    /// the flag set for good.
    func disputing() -> TournamentMatch {
        var copy = droppingReport
        copy.status = openStatus
        copy.isDisputed = true
        return copy
    }

    /// A no-show: the named side wins without a score, and any report is dropped.
    func walkover(winnerEntryId: String, by userID: String, at date: Date) -> TournamentMatch {
        var copy = droppingReport
        copy.status = .walkover
        copy.winnerEntryId = winnerEntryId
        copy.confirmedBy = userID
        copy.confirmedAt = date
        return copy
    }

    /// What a match without a result is called: `scheduled` with a time, `pending` without.
    private var openStatus: MatchStatus { scheduledAt == nil ? .pending : .scheduled }

    /// The stored report gone: no score, no reporter.
    private var droppingReport: TournamentMatch {
        var copy = self
        copy.scoreA = nil
        copy.scoreB = nil
        copy.reportedBy = nil
        copy.reportedAt = nil
        return copy
    }

    /// A score that stands: `confirmed`, the winner from the score (none for a draw), the confirmer stamped.
    private func settled(_ scoreA: Int, _ scoreB: Int, by userID: String, at date: Date) -> TournamentMatch {
        var copy = self
        copy.status = .confirmed
        copy.scoreA = scoreA
        copy.scoreB = scoreB
        copy.winnerEntryId = scoreA == scoreB ? nil : (scoreA > scoreB ? entryAId : entryBId)
        copy.confirmedBy = userID
        copy.confirmedAt = date
        return copy
    }

    /// The match with `marker` read as `userID` wherever it reported or confirmed; the mock stores the caller as a marker.
    func replacingUser(_ marker: String, with userID: String?) -> TournamentMatch {
        guard let userID, reportedBy == marker || confirmedBy == marker else { return self }
        var copy = self
        copy.reportedBy = reportedBy == marker ? userID : reportedBy
        copy.confirmedBy = confirmedBy == marker ? userID : confirmedBy
        return copy
    }

    func scheduling(_ schedule: MatchSchedule) -> TournamentMatch {
        var copy = self
        copy.scheduledAt = schedule.scheduledAt
        copy.location = schedule.location
        if copy.status.isOpen {
            copy.status = copy.openStatus
        }
        return copy
    }
}

/// What one side reads off a match: it won, it lost, the match was a confirmed draw, or nothing is decided yet.
nonisolated enum MatchOutcome: Hashable, Sendable {
    case won, lost, drew, undecided
}

/// A match's time and place, as `PUT .../schedule` takes them; both absent clears the schedule. Never on the wire
/// itself: the body is `MatchSchedulePayload`, the answer a `TournamentMatch`.
nonisolated struct MatchSchedule: Hashable, Sendable {
    let scheduledAt: Date?
    let location: EventLocation?

    init(scheduledAt: Date? = nil, location: EventLocation? = nil) {
        self.scheduledAt = scheduledAt
        self.location = location
    }

    /// Both absent, which `PUT .../schedule` reads as clearing the schedule.
    var isEmpty: Bool { scheduledAt == nil && location == nil }

    /// Where the organiser's schedule form opens: the match's own time and place when set, else the tournament's start
    /// (or the first full hour at or after `now` in the calendar's zone, when the start has passed) at the tournament's
    /// venue. A proposed time never lies further ahead than the backend takes a new one.
    static func proposal(for match: TournamentMatch,
                         in tournament: Tournament,
                         now: Date,
                         calendar: Calendar = .autoupdatingCurrent) -> MatchSchedule {
        let proposed = min(max(tournament.startsAt, calendar.nextFullHour(after: now)), InstantWindow.forms.latest(now: now))
        return MatchSchedule(scheduledAt: match.scheduledAt ?? proposed, location: match.location ?? tournament.location)
    }
}

/// One row of a round robin's table, computed by the backend on every read.
nonisolated struct TournamentStanding: Identifiable, Hashable, Codable, Sendable {
    let entryId: String
    let rank: Int
    let played: Int
    let won: Int
    let drawn: Int
    let lost: Int
    let scored: Int
    let conceded: Int
    let points: Int

    var id: String { entryId }
    var scoreDifference: Int { scored - conceded }
}
