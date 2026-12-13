import Foundation
import Testing
@testable import lily

/// What the booking writes answer for the caller as a coach, and how the Coaching pane takes it: the ledger that
/// keeps the answers, the writer that fills it, and the pane's list with an answer standing in for its own copy.
@MainActor
struct CoachSideAnswersTests {
    private typealias Harness = CoachingDashboardHarness

    private let harness = Harness()
    private var repository: FakeBookingRepository { harness.repository }

    /// An answer stands for its booking only against a list read before the write that gave it; the latest
    /// answer is the one kept, and the session's end clears them all.
    @Test func anAnswerIsNewerOnlyThanAListReadBeforeItsWrite() {
        let ledger = CoachAnswerLedger(logger: harness.logger)
        let request = harness.seed("piotr", "2026-12-08", "18:00")
        let approved = request.approving(at: harness.clock.now)

        ledger.keep(approved, at: 3)
        #expect(ledger.answer(to: "piotr", after: 2) == approved)
        #expect(ledger.answer(to: "piotr", after: 3) == nil, "a list read at the write's count holds it already")
        #expect(ledger.answer(to: "piotr", after: 4) == nil && ledger.answer(to: "sara", after: 0) == nil)

        let cancelled = approved.cancelling(by: .coach)
        ledger.keep(cancelled, at: 5)
        #expect(ledger.answer(to: "piotr", after: 3) == cancelled, "the latest answer is the one kept")

        ledger.sessionDidEnd()
        #expect(ledger.answer(to: "piotr", after: 0) == nil)
    }

    /// The writer every screen writes through keeps an answer for the booking's coach only: a booking the caller
    /// booked goes to their bookings as before, and a write that was refused answers nothing to keep.
    @Test func theScreensWriterKeepsWhatItAnswersForTheCoachsSideAlone() async throws {
        let coached = harness.seed("coached", "2026-12-08", "18:00")
        let booked = Booking.fixture(id: "booked", startsAt: CoachTime.instant("2026-12-09", "18:00"))
        repository.stored["booked"] = booked

        let answer = await harness.screensWriter.approve(coached)
        let approved = try #require(answer)
        #expect(approved.status == .approved && harness.answers.answer(to: "coached", after: 0) == approved)

        let withdrawn = await harness.screensWriter.cancel(booked)
        #expect(withdrawn?.status == .cancelled && harness.answers.answer(to: "booked", after: 0) == nil)
        #expect(harness.coaching.myBookings.booking(id: "booked") == withdrawn, "the caller's bookings took it")

        repository.writeError = AppError.bookingStarted
        let refused = await harness.screensWriter.cancel(approved)
        #expect(refused == nil && harness.answers.answer(to: "coached", after: 0) == approved, "a refusal keeps nothing new")
    }

    /// The pane's own write goes through the same writer: its answer takes the card's place once, with nothing
    /// read, and a list read after a later change is the newer word, whatever was kept.
    @Test func aPanesOwnWriteShowsOnceAndALaterReadIsTheNewerWord() async throws {
        harness.seed("piotr", "2026-12-08", "18:00")
        harness.seed("sara", "2026-12-10", "17:00")
        let viewModel = harness.makeViewModel(writer: harness.screensWriter)
        await viewModel.loadIfStale()
        let piotr = try #require(viewModel.agenda.requests.first)

        await viewModel.approve(piotr)
        #expect(viewModel.bookings.map(\.id) == ["piotr", "sara"] && viewModel.bookings.map(\.status) == [.approved, .pending])
        #expect(repository.listedRoles.count == 1, "the answer is the booking: nothing is read for it")

        repository.stored["piotr"] = repository.stored["piotr"]?.cancelling(by: .booker)
        harness.coaching.changes.recordChange()
        await viewModel.loadIfStale()
        #expect(viewModel.bookings.map(\.status) == [.cancelled, .pending], "the list read since holds what came after")
    }

    /// An answer that carries another start stands where that start belongs: the pane keeps the backend's order.
    @Test func anAnswerAtAnotherStartStandsWhereThatStartBelongs() async throws {
        repository.stored["felix"] = harness.seed("felix", "2026-12-15", "19:00", approved: true).proposed(by: .booker)
        harness.seed("mia", "2026-12-16", "10:00", approved: true)
        let viewModel = harness.makeViewModel()
        await viewModel.loadIfStale()
        let felix = try #require(viewModel.agenda.proposals.first)
        #expect(viewModel.agenda.later.map(\.id) == ["felix", "mia"])

        _ = await harness.screensWriter.acceptProposal(felix)

        #expect(viewModel.agenda.later.map(\.id) == ["mia", "felix"], "Felix's session now starts after Mia's")
        #expect(viewModel.agenda.proposals.isEmpty && repository.listedRoles.count == 1)
    }
}
