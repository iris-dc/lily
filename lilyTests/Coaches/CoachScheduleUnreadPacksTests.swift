import Foundation
import Testing
@testable import lily

/// A request made while the caller's packs have not answered in this launch: their read beside the page failed,
/// quietly, and "unread" is not "no pack". Send reads them first, aloud: without an answer nothing goes out,
/// and an answer that takes the session from a pack is shown before it is sent.
@MainActor
struct CoachScheduleUnreadPacksTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.coaching.logger }

    /// The page with Tuesday 16:00 chosen and its request open, the caller's packs having failed to answer.
    private func makeRequestingUnread() async -> CoachScheduleViewModel {
        harness.packs.listError = AppError.network
        let viewModel = harness.makeViewModel(withPacks: true)
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        return viewModel
    }

    @Test func aPackHoldersSessionIsNotAskedForAtThePriceWhileTheirPacksAreUnread() async {
        let pack = SessionPack.active(coach: harness.coach, used: 3)
        harness.packs.stored[pack.id] = pack
        let viewModel = await makeRequestingUnread()
        #expect(harness.presentedError == nil && !harness.myPacks.hasLoaded(as: .booker), "the read failed quietly")
        #expect(viewModel.request?.packID == nil && viewModel.canSubmitRequest, "the sheet shows the price")

        harness.packs.listError = nil
        await viewModel.submitRequest()
        #expect(bookings.requests.isEmpty, "nothing goes out on a tap made before the pack was shown")
        #expect(viewModel.request?.packID == pack.id && viewModel.offersPackChoice && viewModel.sent == nil)
        #expect(harness.presentedError == nil && !viewModel.awaitsPacks)

        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.packID } == [pack.id] && viewModel.sent != nil)
    }

    @Test func withoutAnAnswerFromThePacksNothingIsSentAndTheFailureIsTold() async {
        let viewModel = await makeRequestingUnread()

        await viewModel.submitRequest()

        #expect(bookings.requests.isEmpty && viewModel.sent == nil && viewModel.request != nil)
        #expect(harness.presentedError == .network && !viewModel.awaitsPacks && viewModel.canSubmitRequest)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "packs did not answer") == 1)
    }

    /// The packs answer that the caller holds none: what the sheet showed stands, and the request goes out on
    /// the same tap.
    @Test func aCallerWhoHoldsNoPackSendsOnTheSameTap() async {
        let viewModel = await makeRequestingUnread()
        harness.packs.listError = nil

        await viewModel.submitRequest()

        #expect(bookings.requests.count == 1 && bookings.requests.first?.packID == nil && viewModel.sent != nil)
        #expect(harness.packs.listedRoles == [.booker, .booker], "read once beside the page and once for the request")
    }

    /// Send waits on the packs, and the wait is part of the sending: the sheet is locked as while the request
    /// is out, and no other request is begun. Its sheet goes down under it all the same (a screen shown under
    /// it): once the packs answer nothing is sent, since the request that was submitted no longer stands, and
    /// the caller, who tapped Send, is told so once.
    @Test func aSendThatWaitsOnThePacksSendsItsOwnRequestOrNone() async {
        let viewModel = await makeRequestingUnread()
        harness.packs.listError = nil
        harness.packs.hold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.packs.hold.isHolding }
        #expect(viewModel.isRequesting && !viewModel.canSubmitRequest, "Cancel and the swipe are locked on this")

        harness.sheet.yield()
        viewModel.beginRequest()
        #expect(viewModel.request == nil && harness.sheet.presented == nil && viewModel.awaitsItsRequest)

        harness.packs.hold.release()
        await submit.value
        #expect(bookings.requests.isEmpty && !viewModel.isRequesting && viewModel.sent == nil && !viewModel.hasBooked)
        #expect(harness.presentedError == .bookingRequestFailed, "a tapped Send is not lost without a word")
        #expect(logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)

        viewModel.beginRequest()
        await viewModel.submitRequest()
        #expect(bookings.requests.count == 1 && viewModel.sent != nil, "sent by a Send on its own sheet")
    }

    /// The sheet is lowered for another screen while Send waits on the packs. When they answer, the request is
    /// not sent without its sheet: the popup says it could not be sent, the log names it, and the bar's word
    /// that it is still being sent goes at that moment. It is kept for the next Continue.
    @Test func aSheetLoweredDuringTheWaitLeavesItsRequestUnsentAndSaysSo() async throws {
        let viewModel = await makeRequestingUnread()
        let id = try #require(viewModel.request?.clientBookingId)
        harness.packs.listError = nil
        harness.packs.hold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.packs.hold.isHolding }

        harness.sheet.yield()
        #expect(viewModel.awaitsItsRequest && harness.presentedError == nil, "nothing is known yet")
        harness.packs.hold.release()
        await submit.value

        #expect(bookings.requests.isEmpty && harness.presentedError == .bookingRequestFailed && !viewModel.awaitsItsRequest)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "Request \(id) was not sent", "sheet went down") == 1)
        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == id && harness.sheet.presented != nil, "the same request, taken up")
    }

    /// The same for a request that showed a pack, one a write placed with the caller's packs while their own
    /// read had not answered: lowered during the wait, it is not sent, and that is told.
    @Test func aSheetLoweredDuringTheWaitSaysSoWhateverItsRequestIsPaidFrom() async {
        let pack = SessionPack.active(coach: harness.coach, used: 3)
        harness.packs.stored[pack.id] = pack
        harness.packs.listError = AppError.network
        let viewModel = harness.makeViewModel(withPacks: true)
        viewModel.showNextWeek()
        await viewModel.load()
        harness.myPacks.apply(pack)
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        #expect(viewModel.request?.packID == pack.id && !harness.myPacks.hasLoaded(as: .booker), "the premise")
        harness.packs.listError = nil
        harness.packs.hold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.packs.hold.isHolding }

        harness.sheet.yield()
        harness.packs.hold.release()
        await submit.value

        #expect(bookings.requests.isEmpty && harness.presentedError == .bookingRequestFailed && !viewModel.awaitsItsRequest)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "was not sent", "sheet went down") == 1)
    }

    /// Whatever request stands when the packs answer, only the one that was submitted goes out; that it did
    /// not is told.
    @Test func aRequestThatCameToStandDuringTheWaitIsNotSent() async {
        let viewModel = await makeRequestingUnread()
        harness.packs.listError = nil
        harness.packs.hold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.packs.hold.isHolding }

        viewModel.request = BookingRequest(coachID: harness.coach.id, offer: Harness.lesson, startsAt: Harness.saturdayAtNine)
        harness.packs.hold.release()
        await submit.value

        #expect(bookings.requests.isEmpty && viewModel.sent == nil && !viewModel.isRequesting)
        #expect(harness.presentedError == .bookingRequestFailed)
    }
}
