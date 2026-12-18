import Foundation
import Testing
@testable import lily

/// The session request's sheet when the caller goes elsewhere: a sheet that yields to a screen shown under it
/// leads nowhere, whatever becomes of its request, and the page the request was made on stands again; a
/// session that ended moves nobody; what one sheet owed is not paid by the next.
@MainActor
struct RequestSheetYieldTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var sheet: SessionRequestSheetHost { harness.sheet }
    private var logger: SpyLogger { harness.coaching.logger }

    /// The view model on the loaded week with `start` chosen and its request open.
    private func makeRequesting(_ start: Date? = nil) async -> CoachScheduleViewModel {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(start ?? Harness.tuesdayAtFour)
        viewModel.beginRequest()
        return viewModel
    }

    /// The request of `viewModel` on its way, parked at the backend; the task that sent it.
    private func send(_ viewModel: CoachScheduleViewModel) async -> Task<Void, Never> {
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        return submit
    }

    /// The request is out when a notice is tapped: the sheet yields and the caller is where the notice took
    /// them. The answer is in the list all the same, moves nobody, and the page they left stands again: it
    /// reads anew, shows the start taken, and takes another request.
    @Test func aRequestAnsweredAfterItsSheetYieldedLeadsNowhereAndItsPageStandsAgain() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        let submit = await send(viewModel)

        sheet.yield()
        sheet.sheetGone()
        #expect(sheet.presented == nil && viewModel.request == nil)
        harness.writes.requestHold.release()
        await submit.value
        sheet.sheetGone()
        await drain()

        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty, "the caller stays where they went")
        #expect(harness.coaching.myBookings.booking(id: id)?.status == .pending && harness.presentedError == nil)
        #expect(!viewModel.hasBooked && viewModel.sent == nil && sheet.sent == nil && viewModel.selectedStart == nil)
        #expect(viewModel.loadKey.returns == 1, "the page's task reads again while it is on screen")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "request \(id) had yielded to another screen") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "led nowhere; the schedule stands again") == 1)

        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        #expect(sheet.presented?.form === viewModel && viewModel.request?.startsAt == Harness.saturdayAtNine)
    }

    /// The request is out and its sheet has yielded when the caller comes back and continues with another
    /// start: no second request is begun while the first is still to answer, so that answer finds no other
    /// request's sheet to speak on. Once it has answered, the start chosen since is still the choice, and
    /// Continue asks for it.
    @Test func noSecondRequestIsBegunWhileTheFirstIsOut() async throws {
        let viewModel = await makeRequesting()
        let first = try #require(viewModel.request?.clientBookingId)
        let submit = await send(viewModel)
        sheet.yield()
        sheet.sheetGone()

        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        #expect(viewModel.request == nil && sheet.presented == nil, "the answer still to come is the first request's")
        #expect(viewModel.awaitsItsRequest, "Continue is off, and the bar says why")

        harness.writes.requestHold.release()
        await submit.value
        await drain()
        #expect(sheet.sent == nil && viewModel.sent == nil && !viewModel.hasBooked && harness.booked.values.isEmpty)
        #expect(harness.coaching.myBookings.booking(id: first)?.startsAt == Harness.tuesdayAtFour)
        #expect(viewModel.selectedStart == Harness.saturdayAtNine && !viewModel.awaitsItsRequest, "the choice stays")

        viewModel.beginRequest()
        let second = try #require(viewModel.request)
        #expect(second.clientBookingId != first && second.startsAt == Harness.saturdayAtNine)
        #expect(sheet.presented?.form === viewModel && harness.bookings.requests.count == 1, "one request went out")
    }

    /// The request is out and its sheet has yielded when a request is begun on another page: the first
    /// request's answer still leads nowhere, and leaves the sheet that stands by then alone.
    @Test func aYieldedRequestsAnswerLeavesAnotherPagesSheetAlone() async {
        let first = await makeRequesting()
        let submit = await send(first)
        sheet.yield()
        sheet.sheetGone()
        let other = await makeRequesting(Harness.saturdayAtNine)
        #expect(sheet.presented?.form === other)

        harness.writes.requestHold.release()
        await submit.value
        await drain()
        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty, "the caller stays where they are")
        #expect(sheet.presented?.form === other && sheet.sent == nil && !first.hasBooked && other.request != nil)
    }

    /// Two pages each have a request out whose sheet yielded: each is remembered by itself, and neither
    /// answer leads the caller anywhere.
    @Test func twoRequestsThatYieldedAreEachOwedTheirOwnAnswer() async {
        let first = await makeRequesting()
        let submitFirst = await send(first)
        sheet.yield()
        let second = await makeRequesting(Harness.saturdayAtNine)
        let submitSecond = Task { await second.submitRequest() }
        await settle { second.isRequesting }
        sheet.yield()
        #expect(sheet.presented == nil && first.request == nil && second.request == nil)

        harness.writes.requestHold.isEnabled = false
        harness.writes.requestHold.release()
        await submitFirst.value
        await submitSecond.value
        await drain()

        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty, "the caller stays where they went")
        #expect(!first.hasBooked && !second.hasBooked && harness.bookings.requests.count == 2)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "had yielded to another screen") == 2)
    }

    /// A request that is refused after its sheet yielded is owed no answer any more: the host lets go of what
    /// stood on that sheet, and with it of the page's model.
    @Test func aYieldedRequestThatIsRefusedIsLetGo() async {
        weak var page: CoachScheduleViewModel?
        do {
            let viewModel = await makeRequesting()
            page = viewModel
            harness.bookings.writeError = AppError.bookingLimit
            let submit = await send(viewModel)
            sheet.yield()
            harness.writes.requestHold.release()
            await submit.value
            await drain()
            #expect(harness.presentedError == .bookingLimit && !viewModel.isRequesting)
        }
        await drain()
        #expect(page == nil, "nothing keeps the page whose request came to nothing")
    }

    /// A form that yields with nothing out is owed no answer: the host keeps nothing of it, nor of its page.
    @Test func aFormThatYieldsWithNothingOutIsLetGo() async {
        weak var page: CoachScheduleViewModel?
        do {
            let viewModel = await makeRequesting()
            page = viewModel
            sheet.yield()
            sheet.sheetGone()
            #expect(sheet.presented == nil && viewModel.request == nil && !viewModel.isRequesting)
        }
        await drain()
        #expect(page == nil, "nothing keeps the page of a request that was never sent")
    }

    /// A refusal that comes after the sheet yielded is still the popup's, once, and moves nobody either.
    @Test func aRefusalAfterItsSheetYieldedIsStillToldOnce() async {
        let viewModel = await makeRequesting()
        harness.bookings.writeError = AppError.bookingLimit
        let submit = await send(viewModel)

        sheet.yield()
        harness.writes.requestHold.release()
        await submit.value
        await drain()

        #expect(harness.presentedError == .bookingLimit && logger.count(in: .ui, mentioning: "Presenting error") == 1)
        #expect(harness.booked.values.isEmpty && !viewModel.hasBooked && viewModel.request == nil)
    }

    /// "Request sent" yields while the sheet is still growing, before the caller was led on: nobody is led
    /// anywhere, and the page under it is not left refusing Continue and every read.
    @Test func aSentPageThatYieldsBeforeTheCallerWasLedOnLeavesAPageThatWorks() async throws {
        let viewModel = await makeRequesting()
        await viewModel.submitRequest()
        #expect(viewModel.hasBooked && sheet.sent != nil)

        sheet.yield()
        sheet.sheetGone()
        await drain()
        await settle { harness.growth.held.isEmpty }

        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
        #expect(!viewModel.hasBooked && viewModel.request == nil && viewModel.selectedStart == nil)
        #expect(viewModel.loadKey.returns == 1)
        let reads = harness.repository.slotRequests.count
        await viewModel.load()
        #expect(harness.repository.slotRequests.count > reads, "the page reads again")
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        #expect(sheet.presented?.form === viewModel, "and takes another request")
    }

    /// Once the caller was led on, the page is the one they left: a sheet that yields then tells it nothing.
    @Test func aSentPageThatYieldsAfterTheCallerWasLedOnTellsItsPageNothing() async throws {
        let viewModel = await makeRequesting()
        await viewModel.submitRequest()
        await harness.letTheSheetStandWhole()

        sheet.yield()
        sheet.sheetGone()
        await drain()

        #expect(viewModel.hasBooked && viewModel.loadKey.returns == 0)
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
    }

    /// The session ended with the request out: the sheet went with it, and the answer that still comes moves
    /// nobody on a shell that has no caller.
    @Test func anAnswerAfterTheSessionEndedLandsNobody() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        let submit = await send(viewModel)

        sheet.sessionDidEnd()
        harness.writes.requestHold.release()
        await submit.value
        sheet.sheetGone()
        await drain()

        #expect(sheet.presented == nil && sheet.sent == nil)
        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "session had ended when request \(id) went through") == 1)
    }

    /// A swipe before the sheet stood whole owes the caller the landing once the sheet has gone. Should that
    /// word never come, the next sheet does not pay for it: its Cancel leads nowhere.
    @Test func whatASheetOwedIsNotPaidByTheNext() async {
        let first = await makeRequesting()
        await first.submitRequest()
        sheet.dismissed()

        _ = await makeRequesting(Harness.saturdayAtNine)
        #expect(sheet.presented != nil && sheet.sent == nil)
        sheet.dismissed()
        sheet.sheetGone()
        await drain()

        #expect(harness.booked.values.isEmpty && harness.ledOnUnderSheet.values.isEmpty)
    }
}
