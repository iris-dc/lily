import Foundation

/// One finished session under "Recent sessions" on the Coaching pane: the booking, and whether the coach may
/// still write its notes at the moment the pane is read.
nonisolated struct CoachingRecentRow: Identifiable, Equatable, Sendable {
    let booking: Booking
    /// The coach may write the session's notes.
    let canWriteNotes: Bool

    init(booking: Booking, now: Date) {
        self.booking = booking
        canWriteNotes = booking.canWriteNotes(as: .coach, now: now)
    }

    var id: String { booking.id }

    /// The coach's notes on the session are written: the row carries their mark.
    var hasNotes: Bool { booking.notes != nil }

    /// Nothing is written yet and the coach may write: the row says so, quietly.
    var invitesNotes: Bool { !hasNotes && canWriteNotes }

    /// "Lesson · Sat 5 Dec": what the session was and its day, "Yesterday" for the day before `moment`.
    func facts(_ format: SessionTimeFormat, relativeTo moment: Date) -> String {
        AppBranding.Groups.caption([booking.offer.name, format.day(booking.startsAt, relativeTo: moment)])
    }

    /// What the row says of the notes, which it reads aloud after its facts: their mark, the invitation to write
    /// them, or nothing where there are none and none may be written.
    var notesLine: String? {
        if hasNotes { return AppBranding.Coaches.Notes.cardMark }
        return invitesNotes ? AppBranding.Coaches.Notes.write : nil
    }
}
