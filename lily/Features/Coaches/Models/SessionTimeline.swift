import Foundation

/// One line of "Where it stands" on a session's page.
nonisolated struct SessionStep: Equatable, Identifiable, Sendable {
    nonisolated enum Kind: Hashable, Sendable {
        case requested
        /// The coach has not answered yet.
        case awaitingAnswer
        /// The coach answered the request with another time: the person who booked has yet to answer that.
        case awaitingBooker
        /// The session is agreed, by the coach's approval or by the taking of a time the coach proposed for
        /// the request. The booking does not say which, so the step names nobody.
        case confirmed
        /// The reminder both sides get ahead of the start.
        case reminder
        /// The person who booked may still review the session.
        case review
        case ended(Ending)
    }

    /// How a booking that is over came to its end.
    nonisolated enum Ending: Hashable, Sendable {
        case finished
        case declined
        case cancelled(by: BookingRole?)
        case expired
        /// A standing a newer backend names.
        case other(String)
    }

    let kind: Kind
    /// It has happened; a step still ahead is drawn quietly.
    let isDone: Bool
    /// When it happened or is due; `nil` where the booking does not say.
    let date: Date?

    var id: Kind { kind }
}

/// "Where it stands": what has happened to a booking and what is still to come, in order, judged at one moment
/// as My sessions judges it, so a request whose start passed unanswered already reads expired.
nonisolated enum SessionTimeline {
    static func steps(for booking: Booking, role: BookingRole, now: Date) -> [SessionStep] {
        var steps = [SessionStep(kind: .requested, isDone: true, date: booking.createdAt)]
        switch booking.status(now: now) {
        case .pending:
            steps.append(SessionStep(kind: awaited(for: booking, now: now), isDone: false, date: nil))
        case .approved:
            steps.append(confirmed(booking))
            steps += booking.hasEnded(now: now) ? afterTheSession(booking, role: role) : beforeTheSession(booking, now: now)
        case .declined:
            steps.append(ended(.declined, at: booking.answeredAt))
        case .cancelled:
            // A cancel is no answer: only a session that had been confirmed carries the approval's time.
            if booking.answeredAt != nil { steps.append(confirmed(booking)) }
            steps.append(ended(.cancelled(by: booking.cancelledBy), at: nil))
        case .expired:
            steps.append(ended(.expired, at: booking.startsAt))
        case .unknown(let name):
            steps.append(ended(.other(name), at: nil))
        }
        return steps
    }

    /// Whose answer a request waits for: the coach's, or the booker's while a time the coach proposed for it
    /// stands, which is theirs to accept or decline.
    private static func awaited(for booking: Booking, now: Date) -> SessionStep.Kind {
        booking.mustAnswerProposal(as: .booker, now: now) ? .awaitingBooker : .awaitingAnswer
    }

    private static func confirmed(_ booking: Booking) -> SessionStep {
        SessionStep(kind: .confirmed, isDone: true, date: booking.answeredAt)
    }

    private static func ended(_ ending: SessionStep.Ending, at date: Date?) -> SessionStep {
        SessionStep(kind: .ended(ending), isDone: true, date: date)
    }

    /// The reminder, only while it is still to come.
    private static func beforeTheSession(_ booking: Booking, now: Date) -> [SessionStep] {
        let reminder = booking.startsAt.addingTimeInterval(-AppConfig.Coaches.reminderLead)
        return now < reminder ? [SessionStep(kind: .reminder, isDone: false, date: reminder)] : []
    }

    /// That it took place and, for the person who booked while the review is open, the way to rate it.
    private static func afterTheSession(_ booking: Booking, role: BookingRole) -> [SessionStep] {
        let finished = ended(.finished, at: booking.endsAt)
        let offersReview = role != .coach && booking.canReview
        return offersReview ? [finished, SessionStep(kind: .review, isDone: false, date: nil)] : [finished]
    }
}

nonisolated extension SessionStep {
    private typealias Copy = AppBranding.Coaches.SessionPage

    /// The line's words for the side `role` is on: whoever is waited for reads "you" where the other side
    /// reads their name.
    func title(for booking: Booking, role: BookingRole) -> String {
        switch kind {
        case .requested: Copy.requested
        case .awaitingAnswer: role == .coach ? Copy.awaitingYou : Copy.awaiting(booking.shownCoachName)
        case .awaitingBooker: role == .booker ? Copy.awaitingYou : Copy.awaitingClient(booking.shownBookerName)
        case .confirmed: BookingStatus.approved.displayName
        case .reminder: Copy.reminder
        case .review: Copy.rate
        case .ended(let ending): ending.title(for: role)
        }
    }
}

nonisolated extension SessionStep.Ending {
    /// The end in the words the booking's chip uses, and for a cancel who called it off.
    func title(for role: BookingRole) -> String {
        switch self {
        case .finished: AppBranding.Coaches.Sessions.finished
        case .declined: BookingStatus.declined.displayName
        case .cancelled(let side): AppBranding.Coaches.SessionPage.cancelled(by: side, for: role)
        case .expired: BookingStatus.expired.displayName
        case .other(let name): name
        }
    }
}

nonisolated extension SessionTimeFormat {
    /// "Tue 9 Dec, 18:02", or "Today, 18:02": the moment a step happened or is due.
    func moment(_ date: Date, relativeTo now: Date) -> String {
        [day(date, relativeTo: now), time(date)].joined(separator: AppBranding.Coaches.Schedule.dayTimeSeparator)
    }
}
