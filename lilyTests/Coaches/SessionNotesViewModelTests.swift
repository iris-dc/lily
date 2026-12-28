import Foundation
import Testing
@testable import lily

/// The sheet a coach writes a finished session's notes on: what it opens on, when Save is offered, what a save
/// that lands hands on, and what a refusal leaves on the sheet.
@MainActor
struct SessionNotesViewModelTests {
    private static let draft = SessionNotesHarness.draft

    private let harness = SessionNotesHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.logger }

    /// The sheet for a session nothing is written about yet, with the suites' draft typed in.
    private func makeFilledViewModel(for id: String = "c1") -> SessionNotesViewModel {
        let viewModel = harness.makeViewModel(for: harness.seedCoached(id))
        viewModel.draft = Self.draft
        return viewModel
    }

    @Test func aFirstWriteOpensEmptyAndWaitsForWhatWasWorkedOn() {
        let viewModel = harness.makeViewModel(for: harness.seedCoached())

        #expect(viewModel.draft == SessionNotesDraft() && !viewModel.isEdit)
        #expect(viewModel.issues == [.summaryMissing] && !viewModel.canSubmit)

        viewModel.draft.homework = "Fifty tosses a day."
        #expect(!viewModel.canSubmit, "the homework alone is no notes")
        viewModel.draft.summary = "Serve toss"
        #expect(viewModel.issues.isEmpty && viewModel.canSubmit && !viewModel.isSubmitting && !viewModel.isDone)
    }

    /// An edit opens on what was written and has nothing to save until something of it changes; blanks around
    /// the words change nothing.
    @Test func anEditOpensOnTheStoredNotesAndSaveWaitsForAChange() {
        let session = harness.seedCoached(notes: Self.draft)
        let viewModel = harness.makeViewModel(for: session)

        #expect(viewModel.isEdit && viewModel.draft.summary == "We worked on the serve toss.")
        #expect(viewModel.draft.homework == "Fifty tosses a day." && viewModel.issues.isEmpty)
        #expect(!viewModel.canSubmit, "nothing was edited yet")

        viewModel.draft.summary += "  \n"
        #expect(!viewModel.canSubmit, "the same words as they would be sent")
        viewModel.draft.homework = ""
        #expect(viewModel.canSubmit, "taking the homework out is an edit")
    }

    @Test func saveWritesTheNotesHandsThemToTheSectionAndCloses() async throws {
        let viewModel = makeFilledViewModel()

        await viewModel.submit()

        let write = try #require(harness.written.values.first)
        let handed = write.answer
        #expect(viewModel.isDone && !viewModel.isSubmitting && harness.written.values.count == 1)
        #expect(write.replaced == nil, "a first write replaced nothing")
        #expect(handed.notes?.summary == "We worked on the serve toss." && handed.notes?.homework == "Fifty tosses a day.")
        #expect(handed.notes?.updatedAt == nil && handed.id == "c1" && repository.stored["c1"] == handed)
        #expect(repository.sessionChanges == [.noted(id: "c1", Self.draft)] && harness.presentedError == nil)
        #expect(harness.coaches.changes.version == 1, "the writer told the screens behind")

        // What the section draws from then on, while the page still holds the booking without its notes.
        let drawn = viewModel.booking.holdingLatestNotes(against: write)
        let notes = try #require(drawn.notes)
        #expect(drawn == handed && viewModel.booking.notes == nil)
        #expect(SessionNotesContent(booking: drawn, role: .coach, now: drawn.endsAt) == .notes(notes, canEdit: true))
    }

    /// A refusal (one write too many) was reported by the writer; the sheet stays with every word for another
    /// try. The words themselves are never a reason: the notes are stored as written.
    @Test func aRefusedSaveKeepsTheSheetAndTheWords() async {
        let viewModel = makeFilledViewModel()
        repository.writeError = AppError.rateLimited(retryAfter: 60)

        await viewModel.submit()

        #expect(!viewModel.isDone && !viewModel.isSubmitting && viewModel.draft == Self.draft)
        #expect(harness.presentedError == .rateLimited(retryAfter: 60) && harness.written.values.isEmpty)
        #expect(repository.stored["c1"]?.notes == nil && viewModel.canSubmit, "Save is offered again")
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "c1", "were not saved") == 1)

        repository.writeError = nil
        await viewModel.submit()
        #expect(viewModel.isDone && harness.answers.first?.notes?.summary == "We worked on the serve toss.")
    }

    /// A save that fails for any other reason leaves the sheet as a refusal does: a session that has not ended
    /// by the backend's clock, a network that dropped with nothing stored.
    @Test func aSaveThatDidNotLandKeepsTheSheet() async {
        let viewModel = makeFilledViewModel()

        for failure in [AppError.bookingNotEnded, .network] {
            repository.writeError = failure
            await viewModel.submit()
            #expect(harness.presentedError == failure && !viewModel.isDone && viewModel.draft == Self.draft, "\(failure)")
        }
        #expect(harness.written.values.isEmpty && harness.writer.savedDrafts.count == 2)
    }

    /// The backend commits before it answers: a save whose answer was lost is read off the booking, and the
    /// sheet closes on it as on an answer.
    @Test func aSaveWhoseAnswerWasLostStillClosesTheSheetOnTheStoredNotes() async {
        let viewModel = makeFilledViewModel()
        repository.lostAnswerError = AppError.bookingActionFailed

        await viewModel.submit()

        #expect(viewModel.isDone && harness.presentedError == nil)
        #expect(harness.answers.first?.notes?.summary == "We worked on the serve toss.")
    }

    @Test func aDraftOverItsLimitsIsNotSent() async {
        let viewModel = makeFilledViewModel()

        viewModel.draft.summary = String(repeating: "s", count: AppConfig.Coaches.notesSummaryLimit + 1)
        #expect(viewModel.issues == [.summaryTooLong] && !viewModel.canSubmit)
        await viewModel.submit()

        viewModel.draft.summary = String(repeating: "🎾", count: AppConfig.Coaches.notesSummaryLimit)
        viewModel.draft.homework = String(repeating: "h", count: AppConfig.Coaches.notesHomeworkLimit + 1)
        #expect(viewModel.issues == [.homeworkTooLong] && !viewModel.canSubmit)
        await viewModel.submit()

        viewModel.draft.summary = "   "
        #expect(viewModel.issues == [.summaryMissing, .homeworkTooLong])
        await viewModel.submit()
        #expect(harness.writer.savedDrafts.isEmpty && !viewModel.isDone, "nothing reached the writer")

        viewModel.draft = SessionNotesDraft(summary: String(repeating: "🎾", count: AppConfig.Coaches.notesSummaryLimit),
                                            homework: String(repeating: "h", count: AppConfig.Coaches.notesHomeworkLimit))
        #expect(viewModel.canSubmit, "the limits themselves are within them, counted in code points")
    }

    /// While the save is out the sheet is locked, and a second tap sends nothing.
    @Test func aSecondTapWhileTheSaveIsOutIsDropped() async {
        let viewModel = makeFilledViewModel()
        harness.writer.holdsRequests = true

        let first = Task { await viewModel.submit() }
        await settle(until: { harness.writer.isHolding })
        #expect(viewModel.isSubmitting && !viewModel.canSubmit && !viewModel.isDone)
        await viewModel.submit()
        #expect(harness.writer.savedDrafts.count == 1 && repository.sessionChanges.isEmpty)

        harness.writer.releaseRequests()
        await first.value
        #expect(viewModel.isDone && !viewModel.isSubmitting)
        #expect(repository.sessionChanges.count == 1 && harness.written.values.count == 1)
    }

    /// A save replaces both parts, so an edit of one sends the other as it was written; when the notes were
    /// first written stays.
    @Test func anEditKeepsWhatWasNotTouchedAndWhenTheNotesWereWritten() async throws {
        let session = harness.seedCoached(notes: Self.draft)
        let written = try #require(session.notes)
        let viewModel = harness.makeViewModel(for: session)
        viewModel.draft.summary = "Serve toss, higher"

        await viewModel.submit()

        let edited = try #require(harness.answers.first?.notes)
        #expect(viewModel.isDone && edited.summary == "Serve toss, higher" && edited.homework == written.homework)
        #expect(edited.writtenAt == written.writtenAt && edited.updatedAt != nil)
        #expect(repository.stored["c1"]?.notes == edited && harness.presentedError == nil)
        #expect(repository.sessionChanges == [.noted(id: "c1", viewModel.draft)], "one save, both parts in it")
        #expect(harness.written.values.first?.replaced == written, "handed on beside the notes the sheet opened on")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 edited") == 1)
    }

    /// One line when the sheet opens, however often its task runs, and never a word of the notes.
    @Test func theSheetLogsIdsAndNeverTheNotes() async {
        let viewModel = makeFilledViewModel()

        await viewModel.prepare()
        await viewModel.prepare()
        await viewModel.submit()

        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes sheet opened", "c1", "a first write") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 written") == 1)
        #expect(!logger.entries.contains { $0.message.contains("toss") }, "ids only: the notes are not for the log")

        let edit = harness.makeViewModel(for: harness.seedCoached("c2", notes: Self.draft))
        await edit.prepare()
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes sheet opened", "c2", "an edit") == 1)
    }
}
