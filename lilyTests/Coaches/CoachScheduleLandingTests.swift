import Foundation
import Testing
@testable import lily

/// A request that went through with its sheet already down: the page that closed the sheet (its start was
/// taken, its coach paused) has nothing to say it on, and the caller is led on at once, with no sheet up.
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

    /// The coach paused while the request was out and the page closed, its sheet with it. The request went
    /// through all the same, and its answer leads on at once.
    @Test func aRequestThatWentThroughAfterItsPageClosedLeadsOnAtOnce() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        harness.repository.coaches[harness.coach.id] = .fixture(offers: [Harness.lesson], listed: false)
        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(viewModel.isClosed && viewModel.request == nil && harness.sheet.presented == nil)
        #expect(harness.booked.values.isEmpty)

        harness.writes.requestHold.release()
        await submit.value
        #expect(harness.booked.values.count == 1 && harness.ledOnUnderSheet.values.isEmpty)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "sheet of request \(id) was down when it went through") == 1)
    }

    /// The grid shows the start taken and closes the sheet while the request is still out, so its answer has no
    /// sheet to say it on: the caller is led on at once, and once. The page, which is being left, opens no
    /// other request.
    @Test func aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce() async throws {
        let viewModel = await makeRequesting()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        #expect(viewModel.isRequesting && bookings.requests.count == 1)

        harness.coaching.changes.recordChange()
        harness.answer([CoachSlot(startsAt: Harness.tuesdayAtFour, free: false),
                        CoachSlot(startsAt: Harness.saturdayAtNine, free: true)])
        await viewModel.load()
        #expect(viewModel.request == nil && viewModel.selectedStart == nil, "the grid closed the sheet under the request")
        #expect(harness.sheet.presented == nil && harness.booked.values.isEmpty && viewModel.sent == nil)

        harness.writes.requestHold.release()
        await submit.value

        #expect(viewModel.request == nil && viewModel.sent == nil && !viewModel.isRequesting && !viewModel.isClosed)
        #expect(harness.booked.values.count == 1 && harness.coaching.myBookings.booking(id: id)?.status == .pending)
        #expect(harness.ledOnUnderSheet.values.isEmpty && harness.sheet.sent == nil)
        let logger = harness.coaching.logger
        #expect(logger.count(in: .coaches, at: .info, mentioning: "sheet of request \(id) was down when it went through") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "sent page of request"), "no page said it was sent")
        #expect(harness.presentedError == nil)

        viewModel.tap(Harness.saturdayAtNine)
        viewModel.beginRequest()
        #expect(viewModel.selectedStart == Harness.saturdayAtNine && viewModel.request == nil && harness.sheet.presented == nil,
                "another start chosen meanwhile opens no second request: the page is being left")
        harness.coaching.changes.recordChange()
        await viewModel.load()
        await harness.tapDone()
        harness.sheet.sheetGone()
        await drain()
        #expect(harness.booked.values.count == 1, "nothing leads on a second time")
    }

    /// One sheet stands at a time: a request asked for while another's sheet is up is let go, so the page's
    /// next Continue is not turned away by a request that has no sheet.
    @Test func aRequestTheSheetCannotBeRaisedForIsLetGo() async throws {
        let first = await makeRequesting()
        let second = await harness.makeLoadedViewModel()
        second.tap(Harness.saturdayAtNine)

        second.beginRequest()
        #expect(second.request == nil && harness.sheet.presented?.form === first)
        let refused = harness.coaching.logger.count(in: .coaches, at: .warning, mentioning: "No sheet raised for request")
        #expect(refused == 1, "said once, by the ids of the two requests")

        harness.sheet.dismissed()
        second.beginRequest()
        #expect(second.request != nil && harness.sheet.presented?.form === second)
    }
}
