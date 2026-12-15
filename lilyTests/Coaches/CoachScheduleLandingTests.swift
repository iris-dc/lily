import Foundation
import Testing
@testable import lily

/// When a request that went through leads the caller on: once its sheet has gone from the screen, never under
/// it, whoever closed the sheet and whenever the answer came.
@MainActor
struct CoachScheduleLandingTests {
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

    /// A swipe down on "Request sent" clears the sheet's request as Done does, and the caller is led on all the
    /// same; the system may clear the request and say the sheet has gone in one update, and the landing is not
    /// within it. The page, which is being left, opens no other request.
    @Test func aSwipeDownOnRequestSentLeadsOnToo() async {
        let viewModel = await makeRequesting()
        await viewModel.submitRequest()

        viewModel.request = nil
        viewModel.requestSheetGone()
        #expect(harness.booked.values.isEmpty, "not within the update that cleared the sheet's request")
        await drain()
        #expect(harness.booked.values.count == 1)

        viewModel.beginRequest()
        #expect(viewModel.request == nil && harness.booked.values.count == 1)
    }

    /// Cancel, then Continue before the form's sheet has gone: the sheet is raised again, and the word that
    /// the first one has gone does not forget it. A request sent from it leads on once its own sheet has gone.
    @Test func aSheetRaisedAgainBeforeTheFirstHadGoneIsNotForgotten() async throws {
        let viewModel = await makeRequesting()
        viewModel.request = nil
        viewModel.beginRequest()
        let id = try #require(viewModel.request?.clientBookingId)
        viewModel.requestSheetGone()

        await viewModel.submitRequest()
        viewModel.finishRequest()
        await drain()
        #expect(viewModel.request == nil && harness.booked.values.isEmpty, "the sheet that was raised again is leaving")
        viewModel.requestSheetGone()
        await drain()
        #expect(harness.booked.values.map(\.id) == [id])
    }

    /// The coach paused while the request was out and the page closed, its sheet with it: nobody says that
    /// sheet has gone. The request went through all the same, and its answer leads on at once.
    @Test func aRequestThatWentThroughAfterItsPageClosedLeadsOnWithoutTheSheetsWord() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        harness.repository.coaches[harness.coach.id] = .fixture(offers: [Harness.lesson], listed: false)
        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(viewModel.isClosed && viewModel.request == nil && harness.booked.values.isEmpty)

        harness.writes.requestHold.release()
        await submit.value
        #expect(harness.booked.values.map(\.id) == [id])
    }

    /// The grid shows the start taken and closes the sheet while the request is still out, so its answer has no
    /// sheet to say it on: with the sheet gone the caller is led on at once, and once.
    @Test func aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        #expect(viewModel.isRequesting && bookings.requests.count == 1)

        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false)])
        await viewModel.load()
        #expect(viewModel.request == nil && viewModel.selectedStart == nil, "the grid closed the sheet under the request")
        #expect(harness.booked.values.isEmpty && viewModel.sent == nil)
        viewModel.requestSheetGone()

        harness.writes.requestHold.release()
        await submit.value

        #expect(viewModel.request == nil && viewModel.sent == nil && !viewModel.isRequesting && !viewModel.isClosed)
        #expect(harness.booked.values.map(\.id) == [id] && harness.coaching.myBookings.booking(id: id)?.status == .pending)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Request \(id) went through after its sheet closed") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "sent page of request"), "no page said it was sent")
        #expect(harness.presentedError == nil)

        harness.coaching.changes.recordChange()
        await viewModel.load()
        viewModel.finishRequest()
        viewModel.requestSheetGone()
        await drain()
        #expect(harness.booked.values.count == 1, "nothing leads on a second time")
    }

    /// The same answer while the sheet the grid closed is still on its way off the screen: the caller is led
    /// on when it has gone, not under it.
    @Test func aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()

        harness.writes.requestHold.release()
        await submit.value
        await drain()
        #expect(viewModel.request == nil && harness.booked.values.isEmpty, "the sheet is still leaving")
        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        #expect(viewModel.selectedStart == Harness.saturdayAtNine && viewModel.request == nil,
                "another start chosen meanwhile opens no second request: the page is being left")

        viewModel.requestSheetGone()
        await drain()
        #expect(harness.booked.values.map(\.id) == [id])
    }
}
