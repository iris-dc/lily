import Foundation

/// What is asked before a booking is called off, from its card on My sessions and at the foot of its own page,
/// in words: what is asked, what a yes means, and the two answers. A confirmed session and a request that still
/// waits are asked about by their own names; a yes means the same for both, and says who is told.
nonisolated struct SessionCancelQuestion: Equatable, Sendable {
    let title: String
    let message: String
    /// The answer that writes.
    let confirmTitle: String
    /// The answer that leaves the booking as it is.
    let keepTitle: String
}

nonisolated extension SessionCancelQuestion {
    private typealias Copy = AppBranding.Coaches.Sessions

    /// The question before `cancel`, as the side `role` is on is asked it: the coach hears that the person is
    /// told, anyone else that the coach is.
    init(for cancel: SessionCancel, as role: BookingRole) {
        let isSession = cancel == .session
        self.init(title: isSession ? Copy.cancelTitle : Copy.cancelRequestTitle,
                  message: role == .coach ? AppBranding.Coaches.Dashboard.answerMessage : Copy.cancelMessage,
                  confirmTitle: isSession ? Copy.cancelSession : Copy.cancelRequest,
                  keepTitle: isSession ? Copy.keepSession : Copy.keepRequest)
    }

    /// The question for `booking` as it stands, asked of the person who booked it: a confirmed session's
    /// cancel, or else a request's withdrawal.
    init(for booking: Booking) {
        self.init(for: booking.status == .approved ? .session : .request, as: .booker)
    }
}

/// What the caller's word on a booking is about.
nonisolated enum BookingWord: Equatable, Sendable {
    /// The booking itself: its cancel, a request's approval or decline.
    case booking
    /// The new time proposed for it: its accept, its decline or its withdrawal.
    case proposal
}

nonisolated extension SessionConfirmation {
    /// What the question's yes is about.
    var word: BookingWord {
        switch self {
        case .cancelSession, .cancelRequest, .declineRequest: .booking
        case .declineProposal, .withdrawProposal: .proposal
        }
    }
}

nonisolated extension Booking {
    /// Whether the booking still stands as `asked` did when the caller gave their word about it, at a tap or
    /// when a question was raised: the same booking, answered no further and at the same start. The word holds
    /// for what the caller saw, so a booking that was approved, called off or moved behind it is not written
    /// on that word. A word about the new time proposed for it holds for that proposal alone: the other side
    /// may take theirs back and propose another behind the question.
    func standsAs(_ asked: Booking, about word: BookingWord = .booking) -> Bool {
        guard id == asked.id, status == asked.status, startsAt == asked.startsAt else { return false }
        return word == .booking || proposal?.id == asked.proposal?.id
    }
}
