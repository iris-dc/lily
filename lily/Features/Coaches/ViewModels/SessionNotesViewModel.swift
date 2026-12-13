import Foundation
import Observation

/// The sheet a coach writes a finished session's notes on. It opens on the notes the booking carries, or empty
/// for the first write, and offers Save once the draft is valid and says something the booking does not hold
/// already. Notes that exist can also be removed, which asks first. Both go through `BookingWriting`, which
/// runs the write as every booking write is run, reports a failure itself and tells the screens behind; what
/// it answers is handed to the section that raised the sheet, and the sheet is done. Without an answer the
/// sheet stays as it was, for another try. One write is out at a time: a tap on either while one is out is
/// dropped.
@Observable
final class SessionNotesViewModel: DraftSubmitting {
    let booking: Booking
    /// The two fields as they are typed.
    var draft: SessionNotesDraft
    /// The notes whose removal waits for the coach's word.
    var removalAsked: BookingNotes?
    /// A write is out, the save or the removal: the sheet is locked until it answers.
    private(set) var isSubmitting = false
    private(set) var isDone = false

    private let writer: any BookingWriting
    private let logger: any Logging
    private let onWritten: (SessionNotesWrite) -> Void
    private var hasLoggedOpen = false

    /// `onWritten` takes what a write left of the notes: the booking as it was answered, with the notes of a
    /// save or without any after a removal.
    init(booking: Booking,
         writer: any BookingWriting,
         logger: any Logging,
         onWritten: @escaping (SessionNotesWrite) -> Void) {
        self.booking = booking
        draft = SessionNotesDraft(notes: booking.notes)
        self.writer = writer
        self.logger = logger
        self.onWritten = onWritten
    }

    var issues: [SessionNotesDraft.Issue] { draft.issues }

    /// The sheet opened on notes that were written before.
    var isEdit: Bool { booking.notes != nil }

    /// Nothing to save until the draft is valid and differs from the notes the sheet opened on.
    var canSubmit: Bool { !isSubmitting && draft.isValid && !isUnchanged }

    /// Only notes that exist can be removed, and not while a write is out.
    var canRemove: Bool { isEdit && !isSubmitting }

    private var isUnchanged: Bool { booking.notes.map(draft.describes) ?? false }

    /// One line per sheet, however often its task restarts.
    func prepare() async {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.coaches, "Notes sheet opened for booking \(booking.id): \(isEdit ? "an edit" : "a first write")")
    }

    func submit() async {
        guard canSubmit else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        guard let saved = await writer.saveNotes(booking, draft) else {
            logger.debug(.coaches, "Notes of booking \(booking.id) were not saved; the sheet keeps its draft")
            return
        }
        finish(with: saved)
    }

    /// A removal cannot be taken back, so it asks first.
    func askToRemove() {
        guard canRemove else { return }
        removalAsked = booking.notes
    }

    /// The coach's word on the removal: the notes go for both sides, whatever the draft says by now.
    func remove() async {
        guard canRemove else { return }
        isSubmitting = true
        defer { isSubmitting = false }
        guard let bare = await writer.removeNotes(booking) else {
            logger.debug(.coaches, "Notes of booking \(booking.id) were not removed; the sheet keeps them")
            return
        }
        finish(with: bare)
    }

    /// Hands the write's answer on, beside the notes the sheet opened on, and closes the sheet.
    private func finish(with answer: Booking) {
        onWritten(SessionNotesWrite(answer: answer, replaced: booking.notes))
        isDone = true
    }
}
