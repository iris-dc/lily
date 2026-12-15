import Foundation

/// One confirmed session on the Coaching pane's line of today's hours: the booking, whether it is over by now,
/// which dims its row, and the new time that stands for it, if one does.
nonisolated struct CoachingTodayRow: Identifiable, Equatable, Sendable {
    let booking: Booking
    let hasEnded: Bool
    /// A new time proposed for the session and not answered yet, as the coach reads it.
    let proposal: ListedProposal?

    init(booking: Booking, hasEnded: Bool, proposal: ListedProposal? = nil) {
        self.booking = booking
        self.hasEnded = hasEnded
        self.proposal = proposal
    }

    var id: String { booking.id }

    /// "Ola · Lesson · Park Tennis Club": who comes, what for and where, after the start; a session without a
    /// venue says who and what for.
    var facts: String {
        AppBranding.Groups.caption([booking.shownBookerName, booking.offer.name] + (booking.venueName.map { [$0] } ?? []))
    }

    /// Whether the coach's notes on the session are written: a row that is over then carries their mark.
    var hasNotes: Bool { hasEnded && booking.notes != nil }

    /// What a row that is over reads aloud after its facts: that the session is finished, and that it has notes.
    var standing: String? {
        guard hasEnded else { return nil }
        let notes = hasNotes ? [AppBranding.Coaches.Notes.cardMark] : []
        return AppBranding.Groups.caption([AppBranding.Coaches.Sessions.finished] + notes)
    }
}
