import Foundation

/// What a session's page shows of the coach's notes to one side at one moment: nothing, the way to write them,
/// or the notes. Notes the booking carries are shown whatever the device's clock says of the session's end,
/// since the backend took them once it was over; what the caller may still do goes by the booking's own rule at
/// that moment, which offers nothing once the account of the person who booked is gone.
nonisolated enum SessionNotesContent: Hashable, Sendable {
    /// The person who booked while nothing is written, and anyone before the session ended.
    case nothing
    /// The coach of a finished session nothing is written about, yet or any more.
    case invitation
    /// The notes, for both sides to read; `canEdit` for the coach who may write.
    case notes(BookingNotes, canEdit: Bool)

    init(booking: Booking, role: BookingRole, now: Date) {
        let canWrite = booking.canWriteNotes(as: role, now: now)
        if let notes = booking.notes {
            self = .notes(notes, canEdit: canWrite)
        } else {
            self = canWrite ? .invitation : .nothing
        }
    }
}

nonisolated extension BookingNotes {
    /// When the notes last changed: at their edit, else when they were written.
    var changedAt: Date { updatedAt ?? writtenAt }
}

/// What the sheet's last write left of a session's notes: the booking as the backend answered it, with the notes
/// of a save or without any after a removal, beside the notes the sheet opened on, which that write replaced or
/// took down. A page draws the answer while its own copy of the booking is behind it.
nonisolated struct SessionNotesWrite: Hashable, Sendable {
    let answer: Booking
    /// The notes the sheet opened on; `nil` for a first write.
    let replaced: BookingNotes?

    /// The latest change of the notes the answer is known to follow: the save's own, or after a removal that of
    /// the notes it took down, since a booking without notes says nothing of when they went.
    private var followsChangeAt: Date? { (answer.notes ?? replaced)?.changedAt }

    /// The copy to draw of `page`, a session page's own copy of the booking: the answer, unless the page's copy
    /// shows the same of the notes or is ahead. Without notes it dates from before a save. With notes it is ahead
    /// only when they changed after the ones this write stored or took down; anything else it carries is what
    /// stood before the write, and words that differ at the very instant of a save are taken for older.
    func latest(over page: Booking) -> Booking {
        guard page.id == answer.id, page.notes != answer.notes else { return page }
        guard let held = page.notes else { return answer }
        guard let followed = followsChangeAt else { return page }
        return held.changedAt > followed ? page : answer
    }

    /// Whether `page` carries what a save stored, or notes that changed after it: the page has caught up, and its
    /// copy counts alone from then on, also when it later comes without notes. A removal is never caught up with
    /// by sight: a copy without notes may as well date from before they were written.
    func isReached(by page: Booking) -> Bool {
        guard page.id == answer.id, let saved = answer.notes, let held = page.notes else { return false }
        return held == saved || held.changedAt > saved.changedAt
    }
}

nonisolated extension Booking {
    /// The copy of the booking that carries the later word on its notes: this one, which a page holds, unless
    /// `write`, the sheet's last write of them, is ahead of it. The page reads the booking again behind a write.
    func holdingLatestNotes(against write: SessionNotesWrite?) -> Booking {
        write?.latest(over: self) ?? self
    }
}
