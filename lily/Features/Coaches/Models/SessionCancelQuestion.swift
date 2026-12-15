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

nonisolated extension Booking {
    /// Whether the booking still stands as `asked` did when a question about it was raised: the same booking,
    /// answered no further and at the same start. The caller's word on a question holds for what the question
    /// named, so one that was approved, called off or moved behind it is asked about again.
    func standsAs(_ asked: Booking) -> Bool {
        id == asked.id && status == asked.status && startsAt == asked.startsAt
    }
}
