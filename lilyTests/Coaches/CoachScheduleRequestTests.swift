import Foundation
import Testing
@testable import lily

/// The request for the chosen session: what is sent, what each outcome does to the sheet and the choice, and that a
/// repeat never asks for a second booking.
@MainActor
struct CoachScheduleRequestTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }

    /// The view model on the loaded week with Tuesday 16:00 chosen and its request open.
    private func makeRequesting() async -> CoachScheduleViewModel {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        return viewModel
    }

    @Test func continueOpensTheRequestForTheChosenStart() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.beginRequest()
        #expect(viewModel.request == nil, "nothing chosen, nothing to ask for")

        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()

        let request = try #require(viewModel.request)
        #expect(request.coachID == "coach-1" && request.offerID == Harness.lesson.id && request.startsAt == Harness.tuesdayAtFour)
        #expect(request.note.isEmpty && viewModel.canSubmitRequest && !viewModel.isNoteTooLong)
        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == request.clientBookingId, "an open request is not replaced")
    }

    /// The request goes out with the note trimmed; with the booking in hand the sheet closes, the caller's bookings
    /// hold it and the caller is led on.
    @Test func aRequestThatLandsClosesTheSheetAndLeadsOn() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        viewModel.note = "  I would like to work on my backhand.  "

        await viewModel.submitRequest()

        #expect(bookings.requests.count == 1 && bookings.requests.first?.trimmedNote == "I would like to work on my backhand.")
        #expect(viewModel.request == nil && !viewModel.isRequesting)
        #expect(harness.booked.values.map(\.id) == [id] && harness.coaching.myBookings.booking(id: id)?.status == .pending)
        #expect(harness.presentedError == nil)
    }

    /// Someone got there first: the popup says so and the grid is told to reload; once it shows the start taken,
    /// the choice goes and the sheet with it.
    @Test func aStartTakenMeanwhileClosesTheSheetOnceTheGridSaysSo() async {
        let viewModel = await makeRequesting()
        let before = viewModel.loadKey
        bookings.writeError = AppError.slotUnavailable

        await viewModel.submitRequest()
        #expect(harness.presentedError == .slotUnavailable && harness.booked.values.isEmpty)
        #expect(viewModel.loadKey != before, "the writer made the grid stale, so the view's task reads it again")
        #expect(viewModel.request != nil, "the sheet stays until the grid says the start is gone")

        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()

        #expect(viewModel.selectedStart == nil && viewModel.request == nil)
        #expect(viewModel.grid?.cell(day: 1, row: CoachTime.time("16:00")) == .taken(startsAt: Harness.tuesdayAtFour))
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "no longer free") == 1)
    }

    /// A reload that still offers the start leaves the choice and the sheet alone.
    @Test func aRereadThatStillOffersTheStartKeepsTheChoice() async {
        let viewModel = await makeRequesting()
        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour && viewModel.request != nil)
    }

    /// Any other refusal is the popup's to tell; the sheet stays, and the next try is the same request.
    @Test func anotherRefusalKeepsTheSheetAndTheNextTryIsTheSameRequest() async throws {
        let viewModel = await makeRequesting()
        bookings.writeError = AppError.bookingLimit

        await viewModel.submitRequest()
        #expect(harness.presentedError == .bookingLimit && viewModel.request != nil && harness.booked.values.isEmpty)
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour)

        bookings.writeError = nil
        await viewModel.submitRequest()
        #expect(bookings.requests.count == 2 && bookings.requests[0].clientBookingId == bookings.requests[1].clientBookingId)
        #expect(viewModel.request == nil && harness.booked.values.count == 1)
    }

    /// The sheet swiped away after an answer that never came, then Continue again: the same id, so the backend
    /// answers the stored booking instead of making a second. Another start is another request.
    @Test func aRequestStartedAgainForTheSameSessionKeepsItsId() async throws {
        let viewModel = await makeRequesting()
        let first = try #require(viewModel.request)
        viewModel.note = "Backhand"
        viewModel.request = nil

        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == first.clientBookingId && viewModel.note == "Backhand")

        viewModel.request = nil
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        let other = try #require(viewModel.request)
        #expect(other.clientBookingId != first.clientBookingId && other.startsAt == Harness.saturdayAtNine && other.note.isEmpty)
    }

    /// The earlier request under this id went through with other words: the writer says so and reads the caller's
    /// bookings again, and since the booking is there the caller is led on as after any request that landed.
    @Test func anEarlierRequestThatStandsCountsAsBooked() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        bookings.stored[id] = .fixture(id: id, startsAt: Harness.tuesdayAtFour)
        bookings.writeError = AppError.bookingAlreadyRequested
        viewModel.note = "Changed my mind about the note"

        await viewModel.submitRequest()

        #expect(harness.presentedError == .bookingAlreadyRequested, "the popup says where the request is")
        #expect(viewModel.request == nil && harness.booked.values.map(\.id) == [id])
    }

    /// A lost answer is settled by the writer's lookup under the id the device chose: one booking, one way on.
    @Test func aLostAnswerIsFoundAndLeadsOn() async throws {
        let viewModel = await makeRequesting()
        bookings.lostAnswerError = AppError.network

        await viewModel.submitRequest()

        #expect(bookings.requests.count == 1 && bookings.lookedUpIDs.count == 1)
        #expect(viewModel.request == nil && harness.booked.values.count == 1 && harness.presentedError == nil)
    }

    @Test func aNoteOverTheLimitIsNotSent() async {
        let viewModel = await makeRequesting()
        viewModel.note = String(repeating: "a", count: AppConfig.Coaches.noteMaxLength + 1)
        #expect(viewModel.isNoteTooLong && !viewModel.canSubmitRequest)

        await viewModel.submitRequest()
        #expect(bookings.requests.isEmpty && viewModel.request != nil)

        viewModel.note = String(repeating: "a", count: AppConfig.Coaches.noteMaxLength)
        #expect(!viewModel.isNoteTooLong && viewModel.canSubmitRequest)
    }

    /// A guest never reaches the sheet; should the session end under it, nothing is sent and nothing is claimed.
    @Test func withoutACallerNothingIsSent() async {
        let viewModel = await makeRequesting()
        harness.coaching.identity.currentUserID = nil

        await viewModel.submitRequest()
        #expect(bookings.requests.isEmpty && harness.booked.values.isEmpty && viewModel.request != nil)
    }
}
