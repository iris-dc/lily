import Foundation

/// The caller's bookings as My sessions lays them out at one moment: what waits for the caller's own answer, what
/// waits for the coach, what is confirmed and still ahead, what was called off before its time, and everything
/// whose time has passed. A booking is judged by how it reads at `now`, so a request whose start passed unanswered
/// is already among the past ones and a proposed time that has passed is nothing to answer, whatever the list
/// loaded earlier still says.
nonisolated struct SessionsAgenda: Equatable, Sendable {
    /// Bookings whose coach proposed a new time the caller has yet to answer, the nearest start first. The list
    /// points at them: each still stands in its own section below.
    let toAnswer: [Booking]
    /// Requests the coach has not answered, the nearest start first.
    let waiting: [Booking]
    /// Confirmed sessions that have not ended, the nearest start first.
    let upcoming: [Booking]
    /// Declined and cancelled ones whose time is still ahead, the nearest start first: they will not take place,
    /// and a date next week is not past.
    let calledOff: [Booking]
    /// Everything over whose time has passed, the latest start first: finished, expired, and the declined and
    /// cancelled ones of earlier dates.
    let past: [Booking]

    /// `bookings` in the backend's order, by start.
    init(bookings: [Booking], now: Date) {
        toAnswer = bookings.filter { $0.mustAnswerProposal(as: .booker, now: now) }
        waiting = bookings.filter { $0.status(now: now) == .pending }
        upcoming = bookings.filter { $0.status == .approved && !$0.hasEnded(now: now) }
        let over = bookings.filter { $0.isOver(now: now) }
        calledOff = over.filter { $0.isCalledOffAhead(now: now) }
        past = over.filter { !$0.isCalledOffAhead(now: now) }.reversed()
    }

    var isEmpty: Bool { waiting.isEmpty && upcoming.isEmpty && calledOff.isEmpty && past.isEmpty }

    /// The confirmed session that comes first, one under way included: what stands above the sections, and on Home.
    var next: Booking? {
        upcoming.min { ($0.startsAt, $0.id) < ($1.startsAt, $1.id) }
    }

    /// The bookings of a section that folds to its heading.
    func bookings(in section: FoldedSessions) -> [Booking] {
        switch section {
        case .calledOff: calledOff
        case .past: past
        }
    }

    /// Which cards stand where, by the bookings' ids: what a card's leaving a section, or its arrival in one, is
    /// animated on. The same while the same bookings stand in the same places, whatever else changed on them.
    var cards: [[String]] {
        [toAnswer, next.map { [$0] } ?? [], waiting, upcoming, calledOff, past].map { $0.map(\.id) }
    }
}

/// The sections of My sessions that stand folded to their heading until it is opened: what will not take place
/// and what is over, neither of which asks anything of the caller.
nonisolated enum FoldedSessions: Hashable, CaseIterable, Sendable {
    case calledOff
    case past
}

nonisolated extension Booking {
    /// Nothing more can come of the booking: a confirmed session that ended, or a request that was declined,
    /// cancelled, left unanswered past its start, or stands in a way this build cannot name.
    func isOver(now: Date) -> Bool {
        switch status(now: now) {
        case .pending: false
        case .approved: hasEnded(now: now)
        case .declined, .cancelled, .expired, .unknown: true
        }
    }

    /// Declined or cancelled while its start is still ahead.
    func isCalledOffAhead(now: Date) -> Bool {
        (status == .declined || status == .cancelled) && startsAt > now
    }

    /// How a booking that is over stands, as its row's quiet mark: a confirmed session that took place is finished,
    /// anything else reads as its status.
    func standing(now: Date) -> String {
        let status = status(now: now)
        return status == .approved ? AppBranding.Coaches.Sessions.finished : status.displayName
    }

    /// The coach's name as every row shows it: the localized "Deleted user" once the account behind it is gone.
    var shownCoachName: String { Tombstone.displayName(coachName, deleted: coachDeleted) }
}
