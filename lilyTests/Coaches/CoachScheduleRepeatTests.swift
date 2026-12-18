import Foundation
import Testing
@testable import lily

/// A session asked for again under the id its request kept, when the backend holds the earlier request as one
/// that has ended (turned down, or cancelled, with its answer never seen on this device): that is no request
/// sent. The request is asked anew under an id of its own, on the sheet it stands on, and goes on under that id.
@MainActor
struct CoachScheduleRepeatTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.coaching.logger }

    /// The earlier request under `id`, as the backend holds it after its coach turned it down.
    private func storeDeclined(_ id: String) {
        bookings.stored[id] = Booking.fixture(id: id, startsAt: Harness.tuesdayAtFour).declining(at: harness.clock.now)
    }

    @Test func aRepeatThatFindsTheEarlierRequestDeclinedAsksAnew() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        let kept = try #require(viewModel.request?.clientBookingId)
        storeDeclined(kept)

        await viewModel.submitRequest()

        let sent = try #require(viewModel.sent)
        #expect(sent.booking.id != kept && sent.booking.status == .pending && sent.booking.startsAt == Harness.tuesdayAtFour)
        #expect(bookings.requests.map { $0.clientBookingId } == [kept, sent.booking.id], "asked again, under an id of its own")
        #expect(harness.sheet.presented?.id == kept && harness.sheet.sent === sent, "the sheet it stands on says so")
        #expect(viewModel.request?.clientBookingId == sent.booking.id && harness.presentedError == nil)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Request \(kept) had ended") == 1)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Request \(sent.booking.id) went through") == 1)

        await harness.letTheSheetStandWhole()
        #expect(harness.ledOnUnderSheet.values == [.session(id: sent.booking.id)], "led on to the request that waits")
    }

    /// The request asked anew is refused: the sheet stays, the request keeps the id it was asked anew under,
    /// so the next try is that request and not a third, and the caller's choice to pay for it by itself, made
    /// under the first id, still holds.
    @Test func aRequestAskedAnewKeepsItsNewIdAndTheChoiceOfThePrice() async throws {
        let pack = SessionPack.active(coach: harness.coach, used: 3)
        harness.packs.stored[pack.id] = pack
        let viewModel = harness.makeViewModel(withPacks: true)
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        viewModel.paysSingly = true
        let kept = try #require(viewModel.request?.clientBookingId)
        storeDeclined(kept)

        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        bookings.writeError = AppError.bookingLimit
        harness.writes.requestHold.isEnabled = false
        harness.writes.requestHold.release()
        await submit.value

        let anew = try #require(viewModel.request?.clientBookingId)
        #expect(anew != kept && viewModel.sent == nil && harness.presentedError == .bookingLimit)
        #expect(harness.sheet.presented?.id == kept && viewModel.paysSingly && viewModel.request?.packID == nil)

        bookings.writeError = nil
        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.clientBookingId } == [kept, anew, anew] && viewModel.sent?.booking.id == anew)
        #expect(bookings.requests.allSatisfy { $0.packID == nil }, "paid for by itself, as chosen")
    }

    /// A note typed while the first sending was out is in the request that is asked anew, and stays on the
    /// sheet.
    @Test func whatWasTypedWhileTheFirstSendingWasOutGoesWithTheRequestAskedAnew() async throws {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        storeDeclined(try #require(viewModel.request?.clientBookingId))

        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        viewModel.note = "Backhand, please"
        harness.writes.requestHold.isEnabled = false
        harness.writes.requestHold.release()
        await submit.value

        #expect(bookings.requests.map { $0.trimmedNote } == [nil, "Backhand, please"] && viewModel.note == "Backhand, please")
        #expect(viewModel.sent?.booking.note == "Backhand, please")
    }
}
