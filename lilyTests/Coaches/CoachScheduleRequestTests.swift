import Foundation
import Testing
@testable import lily

/// The request for the chosen session: what is sent, what each outcome does to the sheet and the choice, that a
/// repeat never asks for a second booking, and that a request that went through says so on its sheet before the
/// caller is led on.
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

    /// The request goes out with the note trimmed. With the booking in hand the caller's bookings hold it, and
    /// the page hands its sheet what it then says: the sheet stays, and the caller is led on from there, by the
    /// sheet's host. The page asks for no other request.
    @Test func aRequestThatLandsSaysSoOnItsSheet() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        viewModel.note = "  I would like to work on my backhand.  "

        await viewModel.submitRequest()

        #expect(bookings.requests.count == 1 && bookings.requests.first?.trimmedNote == "I would like to work on my backhand.")
        #expect(harness.sheet.presented?.id == id && !viewModel.isRequesting, "the sheet stays to say it was sent")
        #expect(viewModel.sent?.booking.id == id && viewModel.sent?.moment == harness.clock.now)
        #expect(harness.sheet.sent === viewModel.sent, "what the sheet says is its host's from here on")
        #expect(harness.booked.values.isEmpty && harness.coaching.myBookings.booking(id: id)?.status == .pending)
        #expect(harness.presentedError == nil && !viewModel.canSubmitRequest)
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "Request \(id) went through") == 1)

        await harness.tapDone()
        viewModel.beginRequest()
        #expect(harness.sheet.presented == nil, "Continue, on the page that is being left, opens no second request")
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
    }

    /// "Say hello" on the sheet of a request that went through writes to its coach, and the sheet stays while a
    /// message is on its way: the swipe is locked by the host's `isHeld`, and a Done tapped meanwhile is
    /// dropped.
    @Test func doneWaitsForAFirstMessageThatIsOnItsWay() async throws {
        let viewModel = await makeRequesting()
        await viewModel.submitRequest()
        let sent = try #require(viewModel.sent)
        #expect(sent.offersHello && !harness.sheet.isHeld)

        harness.sender.holdsRequests = true
        let hello = Task { await sent.send(.firstSession) }
        await settle { harness.sender.isHolding }
        #expect(harness.sheet.isHeld)
        await harness.tapDone()
        #expect(harness.sheet.presented != nil && harness.ledOnUnderSheet.values.isEmpty && harness.booked.values.isEmpty)

        harness.sender.releaseRequests()
        await hello.value
        #expect(sent.isSent(.firstSession) && !harness.sheet.isHeld && harness.conversations.startedWith == ["coach-1"])
        await harness.tapDone()
        #expect(harness.sheet.presented == nil && harness.ledOnUnderSheet.values.count == 1)
    }

    /// A read of the page that answers after the request went through shows its start taken, by that very
    /// request: the sheet that says it was sent stays, and so does the page under it.
    @Test func aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet() async {
        let viewModel = await makeRequesting()
        harness.coaching.changes.recordChange()
        harness.repository.coachHold.isEnabled = true
        let read = Task { await viewModel.load() }
        await settle { harness.repository.coachHold.isHolding }

        await viewModel.submitRequest()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        harness.repository.coachHold.release()
        await read.value

        #expect(viewModel.sent != nil && !viewModel.isClosed)
        #expect(harness.sheet.presented != nil && harness.sheet.sent != nil, "nothing closed the sheet behind the caller's back")
    }

    /// The other order: the backend stored the request, and a read of the page answers before the request does.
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
        #expect(viewModel.sent != nil && harness.sheet.sent != nil && harness.ledOnUnderSheet.values.isEmpty)
        await harness.tapDone()
        #expect(harness.sheet.presented == nil && harness.ledOnUnderSheet.values.count == 1)
    }

    /// The sheet swiped away after an answer that never came, then Continue again: the same id, so the backend
    /// answers the stored booking instead of making a second. Another start is another request.
    @Test func aRequestStartedAgainForTheSameSessionKeepsItsId() async throws {
        let viewModel = await makeRequesting()
        let first = try #require(viewModel.request)
        viewModel.note = "Backhand"
        harness.sheet.dismissed()
        #expect(viewModel.request == nil && harness.sheet.presented == nil, "the sheet tells the page it closed unsent")

        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == first.clientBookingId && viewModel.note == "Backhand")
        #expect(harness.sheet.presented?.id == first.clientBookingId)

        harness.sheet.dismissed()
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        let other = try #require(viewModel.request)
        #expect(other.clientBookingId != first.clientBookingId && other.startsAt == Harness.saturdayAtNine && other.note.isEmpty)
    }

    /// The earlier request under this id went through with other words: the writer says so and reads the caller's
    /// bookings again, and since the booking is there the sheet says it was sent as after any request that landed.
    @Test func anEarlierRequestThatStandsCountsAsBooked() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        bookings.stored[id] = .fixture(id: id, startsAt: Harness.tuesdayAtFour)
        bookings.writeError = AppError.bookingAlreadyRequested
        viewModel.note = "Changed my mind about the note"

        await viewModel.submitRequest()

        #expect(harness.presentedError == .bookingAlreadyRequested, "the popup says where the request is")
        #expect(viewModel.sent?.booking.id == id && harness.ledOnUnderSheet.values.isEmpty)
        await harness.tapDone()
        #expect(harness.sheet.presented == nil && harness.ledOnUnderSheet.values.count == 1)
    }

    /// A lost answer is settled by the writer's lookup under the id the device chose: one booking, one way on.
    @Test func aLostAnswerIsFoundAndLeadsOn() async throws {
        let viewModel = await makeRequesting()
        bookings.lostAnswerError = AppError.network

        await viewModel.submitRequest()

        #expect(bookings.requests.count == 1 && bookings.lookedUpIDs.count == 1)
        #expect(viewModel.sent != nil && harness.presentedError == nil)
        await harness.tapDone()
        #expect(harness.sheet.presented == nil && harness.ledOnUnderSheet.values.count == 1)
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
