import Foundation
import Testing
@testable import lily

/// The weeks of the page where a session's new time is picked, as pages: which there are, what is read ahead of
/// the week on screen and when, what a failed read ahead says, the choice that is judged by its own week, and
/// the reads as the page's own: a move takes none down, and nobody is held by a read ahead.
@MainActor
struct NewTimeWeeksTests {
    private typealias Harness = NewTimeHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var hold: RequestHold { harness.bookings.moveSlotsHold }

    private func asked(_ booking: String = "session", from day: String, days: Int = 7) -> MoveSlotRequest {
        MoveSlotRequest(bookingID: booking, from: CoachTime.day(day), days: days)
    }

    /// The pages run from this week, one before the week the session stands in, to the horizon. The week after
    /// the one on screen is read with it, and the week before, a page in as the page opens, right after: the
    /// way back does not slide in empty. Once, as the page opens: a change anywhere reads the week on screen
    /// again, and the week before only when it is shown.
    @Test func theWeekAfterIsReadWithTheOneOnScreenAndTheWeekBeforeOnceAsThePageOpens() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        #expect(viewModel.weeks.count == 10 && viewModel.weeks.first?.first == CoachTime.day("2026-11-30"))
        #expect(viewModel.weeks[1] == viewModel.week)
        let opening = [asked(from: "2026-12-07", days: 14), asked(from: "2026-11-30")]
        #expect(bookings.moveSlotRequests == opening)
        #expect(viewModel.state(of: viewModel.week.next) == .empty, "read ahead: none of the answer's starts falls in it")
        #expect(viewModel.state(of: viewModel.week.previous) == .empty, "and so is the week before")

        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(bookings.moveSlotRequests == opening + [asked(from: "2026-12-07", days: 14)], "the week before is not read again")

        viewModel.showPreviousWeek()
        #expect(viewModel.state == .empty, "what it held stays up")
        await viewModel.load()
        #expect(bookings.moveSlotRequests.last == asked(from: "2026-11-30") && bookings.moveSlotRequests.count == 4)
    }

    /// A page that opens on the first of its weeks has no week before to read, and a week behind any other is
    /// read when it is shown, by itself beside a next that is in hand.
    @Test func noWeekIsReadBehindAPageThatOpensOnItsFirstAndAWeekBehindIsReadWhenItIsShown() async {
        let today = harness.seedSession("today", startsAt: CoachTime.instant("2026-12-06", "18:00"))
        let viewModel = await harness.makeLoadedViewModel(for: today)
        #expect(bookings.moveSlotRequests == [asked("today", from: "2026-11-30", days: 14)])

        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.showNextWeek()
        await viewModel.load()
        harness.coaching.changes.recordChange()
        await viewModel.load()
        viewModel.showPreviousWeek()
        await viewModel.load()

        #expect(Array(bookings.moveSlotRequests.dropFirst()) == [asked("today", from: "2026-12-14"),
                                                                 asked("today", from: "2026-12-21"),
                                                                 asked("today", from: "2026-12-14", days: 14),
                                                                 asked("today", from: "2026-12-07")])
    }

    /// A read ahead that fails is told to nobody and marks nothing: a fault is logged as an error, a booking
    /// that is gone as a warning, and that one does not end the picking: that is for the read of a week on
    /// screen to say.
    @Test func aFailedReadAheadIsQuiet() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.showNextWeek()
        bookings.moveSlotsError = .network

        await viewModel.load()

        #expect(harness.presentedError == nil && viewModel.state != .failed && !viewModel.hasLeft)
        #expect(viewModel.state(of: viewModel.week.next) == .loading)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reading ahead", "booking session", "failed") == 1, "a fault")
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Reading ahead") == 0)

        bookings.moveSlotsError = .bookingNotFound
        await viewModel.load()
        #expect(!viewModel.hasLeft && harness.presentedError == nil && harness.left.values.isEmpty)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Reading ahead", "booking session", "failed") == 1)
        #expect(logger.count(in: .coaches, at: .error, mentioning: "Reading ahead") == 1, "a refusal is no fault")
    }

    /// A page draws an answer once the pages stand, so a tap can land on a start the newest answer took away:
    /// that answer is asked, and the start is no choice. One it still offers is.
    @Test func aStartTheNewestAnswerHoldsAsTakenIsNoChoice() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtSix, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()

        viewModel.select(.free(startsAt: Harness.tuesdayAtSix))
        #expect(viewModel.selectedStart == nil, "the cell a page still drew as free")
        viewModel.select(.free(startsAt: Harness.saturdayAtNine))
        #expect(viewModel.selectedStart == Harness.saturdayAtNine)
    }

    /// A start chosen a page away is proposed from the week on screen. Refused because somebody took it, its
    /// own week is read again beside the one on screen, and the choice goes with the start.
    @Test func aStartChosenAPageAwayIsReadAgainAfterARefusal() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.tap(Harness.tuesdayAtSix)
        viewModel.showNextWeek()
        await viewModel.load()
        bookings.writeError = AppError.slotUnavailable
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtSix, free: false)])

        let refused = await viewModel.propose()

        #expect(!refused && harness.presentedError == .slotUnavailable && !viewModel.hasLeft)
        #expect(viewModel.selectedStart == nil && viewModel.week.first == CoachTime.day("2026-12-14"))
        #expect(Array(bookings.moveSlotRequests.suffix(2)) == [asked(from: "2026-12-14", days: 14), asked(from: "2026-12-07")])
    }

    /// The read ahead of the week after is out when the pages move on to that week: nothing is asked for it
    /// again. The page waits for the read that is out and shows its grid when it answers.
    @Test func aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice() async {
        let nextTuesday = CoachTime.instant("2026-12-22", "09:00")
        harness.answer([CoachSlot(startsAt: nextTuesday, free: true)])
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.showNextWeek()
        hold.isEnabled = true
        let shown = Task { await viewModel.load() }
        await settle { hold.isHolding }
        let out = [asked(from: "2026-12-07", days: 14), asked(from: "2026-11-30"), asked(from: "2026-12-21")]
        #expect(bookings.moveSlotRequests == out)

        viewModel.showNextWeek()
        shown.cancel()
        let moved = Task { await viewModel.load() }
        await drain()
        #expect(viewModel.state == .loading && bookings.moveSlotRequests == out, "the read that is out is waited for")

        hold.release()
        await shown.value
        await moved.value

        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("09:00")) == .free(startsAt: nextTuesday))
        #expect(bookings.moveSlotRequests == out + [asked(from: "2026-12-28")])
    }

    /// A device west of the coach reads the week after by itself. A refused proposal reads the week on screen
    /// again and lets the button go: the week the pages lead on to is read behind it, with nobody held.
    @Test func aRefusedProposalIsNotHeldByTheReadAhead() async {
        let viewModel = harness.makeViewModel(for: harness.seedSession(), in: CoachTime.newYork)
        await viewModel.load()
        let opening = bookings.moveSlotRequests
        #expect(opening == ["2026-12-07", "2026-12-14", "2026-11-30"].map { asked(from: $0, days: 8) })
        viewModel.tap(Harness.tuesdayAtSix)
        bookings.writeError = AppError.slotUnavailable

        hold.isEnabled = true
        let answered = Recorded<Bool>()
        let proposal = Task { answered.record(await viewModel.propose()) }
        await settle { hold.isHolding }
        #expect(viewModel.isProposing && bookings.moveSlotRequests == opening + [opening[0]])
        hold.release()
        hold.isEnabled = true
        await settle { !answered.values.isEmpty }
        #expect(answered.values == [false] && !viewModel.isProposing, "the button is let go")
        await settle { hold.isHolding }
        #expect(bookings.moveSlotRequests == opening + [opening[0], opening[1]], "while the week after is read behind it")

        hold.release()
        await proposal.value
        await viewModel.load()
        #expect(bookings.moveSlotRequests.count == 5 && !viewModel.hasLeft)
    }

    /// The page that is left ends the read that is out: what becomes of it is nobody's failure.
    @Test func thePageThatLeavesTheScreenEndsWhatIsOut() async {
        let viewModel = harness.makeViewModel(for: harness.seedSession())
        bookings.moveSlotsError = .network
        hold.isEnabled = true
        let opening = Task { await viewModel.load() }
        await settle { hold.isHolding }

        viewModel.endReads()
        hold.release()
        await opening.value

        #expect(viewModel.state == .loading && harness.presentedError == nil && bookings.moveSlotRequests.count == 1)
    }
}
