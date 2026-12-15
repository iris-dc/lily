import Foundation
import Testing
@testable import lily

/// The page where a session's new time is picked, when the backend refuses: a start somebody took meanwhile
/// keeps the page and reads its starts again; a booking that can take no new time any more, or is gone, ends the
/// picking, and the page is left for the session's own with the booking as it stands. No refusal leaves a
/// button that could only earn the same popup again.
@MainActor
struct NewTimeRefusalTests {
    private typealias Harness = NewTimeHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.coaching.logger }

    /// Somebody took the start meanwhile: the refusal is reported, the booking read back can still take a new
    /// time, so the page stays and the starts are read again, which drops a choice the new answer no longer
    /// offers. Another start can then be proposed.
    @Test func aStartTakenMeanwhileIsReportedAndTheStartsAreReadAgain() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.tap(Harness.tuesdayAtSix)
        bookings.writeError = AppError.slotUnavailable
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtSix, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])

        let refused = await viewModel.propose()

        #expect(!refused && !viewModel.hasLeft && !viewModel.isProposing && harness.left.values.isEmpty)
        #expect(harness.presentedError == .slotUnavailable)
        #expect(bookings.moveSlotRequests.count == 3, "the starts are read again")
        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("18:00")) == .taken(startsAt: Harness.tuesdayAtSix))
        #expect(viewModel.selectedStart == nil, "the choice went with the start")
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "one popup")

        bookings.writeError = nil
        viewModel.tap(Harness.saturdayAtNine)
        let landed = await viewModel.propose()
        #expect(landed && harness.handed.first?.proposal?.startsAt == Harness.saturdayAtNine)
    }

    /// The other side proposed meanwhile: the writer reports it, and since the booking can take no second
    /// proposal the page is left with the booking as it stands, the other side's proposal on it. Nothing here
    /// is read or sent after that: no "Propose this time" that could only earn the same popup.
    @Test func aProposalThatMeetsAnotherOneIsReportedAndThePageIsLeft() async throws {
        let stale = harness.seedSession()
        let viewModel = await harness.makeLoadedViewModel(for: stale)
        bookings.stored["session"] = stale.proposed(by: .coach)
        bookings.writeError = AppError.proposalExists
        viewModel.tap(Harness.tuesdayAtSix)

        let refused = await viewModel.propose()

        #expect(!refused && harness.presentedError == .proposalExists && viewModel.hasLeft && !viewModel.isProposing)
        let handed = try #require(harness.handed.first)
        #expect(harness.left.values.count == 1 && handed.proposal?.by == .coach, "the session's page gets the other side's card")
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "one popup")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "can take no new time any more") == 1)

        await viewModel.load()
        let again = await viewModel.propose()
        #expect(!again && bookings.moveSlotRequests.count == 2 && bookings.sessionChanges.count == 1)
    }

    /// The session was called off meanwhile, or its start passed while the page stood open: either refusal
    /// leaves the page for the session's own.
    @Test func aBookingThatIsCalledOffOrHasBegunLeavesThePage() async {
        let cancelled = harness.seedSession()
        let first = await harness.makeLoadedViewModel(for: cancelled)
        bookings.stored["session"] = cancelled.cancelling(by: .coach)
        bookings.writeError = AppError.bookingNotActive
        first.tap(Harness.tuesdayAtSix)
        await first.propose()
        #expect(first.hasLeft && harness.presentedError == .bookingNotActive)
        #expect(harness.handed.first?.status == .cancelled && harness.left.values.count == 1)

        let begun = await harness.makeLoadedViewModel(for: harness.seedSession("begun"))
        begun.tap(Harness.saturdayAtNine)
        bookings.writeError = AppError.bookingStarted
        harness.clock.now = Harness.sessionStart
        await begun.propose()
        #expect(begun.hasLeft && harness.presentedError == .bookingStarted)
        #expect(harness.handed.last?.id == "begun" && harness.left.values.count == 2)
    }

    /// The backend no longer has the booking: the refusal is reported and the page is left with nothing to hand
    /// on, which tells the session's page that the booking is gone.
    @Test func aBookingThatIsGoneLeavesThePageWithNothing() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.tap(Harness.tuesdayAtSix)
        bookings.stored["session"] = nil

        let refused = await viewModel.propose()

        #expect(!refused && viewModel.hasLeft && harness.presentedError == .bookingNotFound)
        #expect(harness.left.values == [nil] && bookings.moveSlotRequests.count == 2)
    }

    /// The same when the starts themselves answer that the booking is gone: reported, and the page is left;
    /// it never stands on a "Try again" that could not pass.
    @Test func startsThatFindTheBookingGoneLeaveThePage() async {
        bookings.moveSlotsError = .bookingNotFound
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())

        #expect(viewModel.hasLeft && viewModel.state != .failed && harness.presentedError == .bookingNotFound)
        #expect(harness.left.values == [nil])

        await viewModel.reload()
        #expect(bookings.moveSlotRequests.count == 1 && harness.left.values.count == 1, "left once, and nothing is read after")
    }

    /// A refusal after which the booking cannot be read says nothing of the booking: the page stays, as after
    /// a start that was taken.
    @Test func aRefusalWhoseBookingCannotBeReadKeepsThePage() async {
        let viewModel = await harness.makeLoadedViewModel(for: harness.seedSession())
        viewModel.tap(Harness.tuesdayAtSix)
        bookings.writeError = AppError.slotUnavailable
        bookings.lookupError = AppError.network

        let refused = await viewModel.propose()

        #expect(!refused && !viewModel.hasLeft && harness.left.values.isEmpty)
        #expect(harness.presentedError == .slotUnavailable && bookings.moveSlotRequests.count == 3)
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1, "the read after a refusal is quiet")
    }
}
