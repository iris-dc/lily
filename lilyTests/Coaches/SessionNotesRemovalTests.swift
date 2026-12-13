import Foundation
import Testing
@testable import lily

/// Removing a session's notes on the sheet they are written on: for which notes it is offered, that it asks
/// first, what a removal that lands hands on, what a failure leaves, and that it never runs beside a save.
@MainActor
struct SessionNotesRemovalTests {
    private static let draft = SessionNotesHarness.draft

    private let harness = SessionNotesHarness()
    private var repository: FakeBookingRepository { harness.repository }
    private var logger: SpyLogger { harness.logger }

    /// A first write has nothing to remove: no question is raised and nothing is sent, however it is asked.
    @Test func nothingIsRemovedWhereNothingIsWritten() async {
        let viewModel = harness.makeViewModel(for: harness.seedCoached())
        viewModel.draft = Self.draft

        #expect(!viewModel.isEdit && !viewModel.canRemove)
        viewModel.askToRemove()
        #expect(viewModel.removalAsked == nil)
        await viewModel.remove()

        #expect(harness.writer.removedIDs.isEmpty && !viewModel.isDone && viewModel.canSubmit)
    }

    /// The tap on "Remove notes" only raises the question; until the coach's word nothing is sent.
    @Test func theRemovalOfNotesThatExistAsksFirst() throws {
        let session = harness.seedCoached(notes: Self.draft)
        let notes = try #require(session.notes)
        let viewModel = harness.makeViewModel(for: session)

        #expect(viewModel.isEdit && viewModel.canRemove && viewModel.removalAsked == nil)
        viewModel.askToRemove()

        #expect(viewModel.removalAsked == notes && !viewModel.isSubmitting && !viewModel.isDone)
        #expect(harness.writer.removedIDs.isEmpty && repository.stored["c1"]?.notes == notes)
    }

    /// The coach's word removes the notes through the writer; the sheet hands on the booking without them,
    /// beside the notes it took down, and closes. The section then draws the invitation again, also while the
    /// page still holds the booking with its notes.
    @Test func theCoachsWordRemovesTheNotesHandsTheAnswerOnAndCloses() async throws {
        let session = harness.seedCoached(notes: Self.draft)
        let viewModel = harness.makeViewModel(for: session)
        viewModel.draft.summary = "Something typed before the removal"

        await viewModel.remove()

        let write = try #require(harness.written.values.first)
        #expect(viewModel.isDone && !viewModel.isSubmitting && harness.written.values.count == 1)
        #expect(write.answer.notes == nil && write.answer.id == "c1" && write.replaced == session.notes)
        #expect(repository.stored["c1"] == write.answer && harness.presentedError == nil)
        #expect(repository.sessionChanges == [.removedNotes(id: "c1")] && harness.writer.savedDrafts.isEmpty)
        #expect(harness.coaches.changes.version == 1, "the writer told the screens behind")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Notes of booking c1 removed") == 1)

        let drawn = session.holdingLatestNotes(against: write)
        #expect(drawn == write.answer && session.notes != nil)
        #expect(SessionNotesContent(booking: drawn, role: .coach, now: drawn.endsAt) == .invitation)
    }

    /// A removal the backend refuses, or that did not reach it, was reported by the writer: the sheet stays
    /// open on its notes and its draft, the booking keeps its notes, and both ways are offered again.
    @Test func aRemovalThatDidNotLandIsReportedAndChangesNothing() async throws {
        let session = harness.seedCoached(notes: Self.draft)
        let viewModel = harness.makeViewModel(for: session)
        viewModel.draft.homework = "Sixty tosses a day."

        for failure in [AppError.notYourBooking, .network] {
            repository.writeError = failure
            await viewModel.remove()
            #expect(harness.presentedError == failure && !viewModel.isDone && !viewModel.isSubmitting, "\(failure)")
            #expect(repository.stored["c1"]?.notes == session.notes && harness.written.values.isEmpty, "\(failure)")
        }
        #expect(viewModel.draft.homework == "Sixty tosses a day." && viewModel.canRemove && viewModel.canSubmit)
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "c1", "were not removed") == 2)

        repository.writeError = nil
        await viewModel.remove()
        #expect(viewModel.isDone && harness.answers.count == 1 && harness.writer.removedIDs.count == 3)
        #expect(repository.stored["c1"]?.notes == nil, "the next try removes them")
    }

    /// The backend commits before it answers: a removal whose answer was lost is read off the booking, and the
    /// sheet closes on it as on an answer.
    @Test func aRemovalWhoseAnswerWasLostStillClosesTheSheet() async throws {
        let session = harness.seedCoached(notes: Self.draft)
        let viewModel = harness.makeViewModel(for: session)
        repository.lostAnswerError = AppError.bookingActionFailed

        await viewModel.remove()

        let write = try #require(harness.written.values.first)
        #expect(viewModel.isDone && harness.presentedError == nil)
        #expect(write.answer.notes == nil && write.replaced == session.notes)
    }

    /// While the removal is out the sheet is locked: a second word, another question and a save are dropped.
    @Test func whileTheRemovalIsOutNothingElseIsSent() async {
        let viewModel = harness.makeViewModel(for: harness.seedCoached(notes: Self.draft))
        viewModel.draft.summary = "Serve toss, higher"
        #expect(viewModel.canSubmit && viewModel.canRemove)
        harness.writer.holdsRequests = true

        let first = Task { await viewModel.remove() }
        await settle(until: { harness.writer.isHolding })
        #expect(viewModel.isSubmitting && !viewModel.canSubmit && !viewModel.canRemove && !viewModel.isDone)
        await viewModel.remove()
        await viewModel.submit()
        viewModel.askToRemove()
        #expect(harness.writer.removedIDs == ["c1"] && harness.writer.savedDrafts.isEmpty)
        #expect(viewModel.removalAsked == nil && repository.sessionChanges.isEmpty)

        harness.writer.releaseRequests()
        await first.value
        #expect(viewModel.isDone && !viewModel.isSubmitting)
        #expect(repository.sessionChanges == [.removedNotes(id: "c1")] && harness.written.values.count == 1)
    }

    /// And while a save is out no removal is asked or sent: the two are never out together.
    @Test func whileTheSaveIsOutNoRemovalIsAskedOrSent() async {
        let viewModel = harness.makeViewModel(for: harness.seedCoached(notes: Self.draft))
        viewModel.draft.summary = "Serve toss, higher"
        harness.writer.holdsRequests = true

        let first = Task { await viewModel.submit() }
        await settle(until: { harness.writer.isHolding })
        #expect(viewModel.isSubmitting && !viewModel.canRemove)
        viewModel.askToRemove()
        await viewModel.remove()
        #expect(viewModel.removalAsked == nil && harness.writer.removedIDs.isEmpty)

        harness.writer.releaseRequests()
        await first.value
        #expect(viewModel.isDone && repository.sessionChanges == [.noted(id: "c1", viewModel.draft)])
        #expect(harness.answers.first?.notes?.summary == "Serve toss, higher")
    }
}
