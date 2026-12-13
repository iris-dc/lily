import Foundation
import Testing
@testable import lily

/// The request for a session against the caller's packs as they are read and as they move: a request begun
/// before the packs answered, the switch while a request is out, the pack a refused request goes on to, and
/// what a pack has left once a session was booked from it.
@MainActor
struct CoachSchedulePackReadTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private var bookings: FakeBookingRepository { harness.bookings }
    private var logger: SpyLogger { harness.coaching.logger }

    /// The caller's approved pack of five lessons with the page's coach, `used` of them taken, as the backend
    /// holds it.
    @discardableResult
    private func seedPack(used: Int = 3) -> SessionPack {
        let pack = SessionPack.active(coach: harness.coach, used: used)
        harness.packs.stored[pack.id] = pack
        return pack
    }

    /// The page that reads the caller's packs, on the loaded week with Tuesday 16:00 chosen.
    private func makeChosen() async -> CoachScheduleViewModel {
        let viewModel = harness.makeViewModel(withPacks: true)
        viewModel.showNextWeek()
        await viewModel.load()
        viewModel.tap(Harness.tuesdayAtFour)
        return viewModel
    }

    /// Continue is tapped while the caller's packs are still being read: the request opens without a pack,
    /// since none is known, and is not sent while what it is paid from is open. Once the packs answer it is
    /// taken from the pack, as one begun after them is, and goes out with it.
    @Test func aRequestBegunBeforeThePacksAnsweredIsTakenFromThePackOnceTheyDo() async {
        let pack = seedPack()
        let viewModel = harness.makeViewModel(withPacks: true)
        viewModel.showNextWeek()
        harness.packs.hold.isEnabled = true
        let load = Task { await viewModel.load() }
        await settle { harness.packs.hold.isHolding && viewModel.grid != nil }
        viewModel.tap(Harness.tuesdayAtFour)
        #expect(viewModel.awaitsPacks && viewModel.chosenSessionPack == nil, "nothing is known of a pack yet")

        viewModel.beginRequest()
        #expect(viewModel.request != nil && viewModel.request?.packID == nil && !viewModel.offersPackChoice)
        #expect(!viewModel.canSubmitRequest, "what the session is paid from is still open")
        await viewModel.submitRequest()
        #expect(bookings.requests.isEmpty, "nothing goes out on a decision the read may change")

        harness.packs.hold.release()
        await load.value

        #expect(!viewModel.awaitsPacks && viewModel.request?.packID == pack.id && viewModel.requestPack == pack)
        #expect(viewModel.offersPackChoice && !viewModel.paysSingly && viewModel.chosenSessionPack == pack)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "is taken from pack \(pack.id)") == 1)
        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.packID } == [pack.id] && harness.presentedError == nil)
    }

    /// A request begun before the coach approved the pack, its sheet closed: taken up again once the pack is
    /// there, it is taken from the pack. One the caller chose to pay for by itself stays at the price, whatever
    /// the packs say later.
    @Test func aKeptRequestTakesThePackThatArrivedSinceUnlessTheCallerChoseThePrice() async throws {
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        let id = try #require(viewModel.request?.clientBookingId)
        #expect(viewModel.request?.packID == nil && !viewModel.offersPackChoice)
        viewModel.request = nil

        let pack = seedPack()
        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour && viewModel.chosenSessionPack == pack)
        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == id && viewModel.request?.packID == pack.id && !viewModel.paysSingly)

        viewModel.paysSingly = true
        viewModel.request = nil
        harness.coaching.changes.recordChange()
        await viewModel.load()
        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == id && viewModel.paysSingly && viewModel.offersPackChoice)
        #expect(viewModel.chosenSessionPack == nil, "the bar says what the request says")
    }

    /// The switch is not live while the request is out: the request goes, and is repeated, as it was sent.
    @Test func theSwitchDoesNothingWhileTheRequestIsOut() async {
        let pack = seedPack()
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        harness.writes.requestHold.isEnabled = true
        let submit = Task { await viewModel.submitRequest() }
        await settle { harness.writes.requestHold.isHolding }
        #expect(viewModel.isRequesting)

        viewModel.paysSingly = true

        #expect(viewModel.request?.packID == pack.id && !viewModel.paysSingly && viewModel.chosenSessionPack == pack)
        harness.writes.requestHold.release()
        await submit.value
        #expect(bookings.requests.map { $0.packID } == [pack.id] && viewModel.sent != nil)

        viewModel.paysSingly = true
        #expect(viewModel.sent?.booking.id == viewModel.request?.clientBookingId && viewModel.request?.packID == pack.id)
    }

    /// The caller holds two packs of the offer. The older one, which the request named, turned out to have no
    /// session left: the popup says so, the packs are read again and the request goes on to the next pack,
    /// not to the price.
    @Test func aRefusedPackLeavesTheRequestToTheCallersNextPackOfTheOffer() async {
        let older = seedPack(used: 4)
        let newer = SessionPack.fixture(id: "9ac4e700-0000-4000-8000-000000000009",
                                        coach: harness.coach,
                                        createdAt: older.createdAt + .day)
            .approving(at: older.createdAt + 2 * .day)
        harness.packs.stored[newer.id] = newer
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        #expect(viewModel.request != nil && viewModel.request?.packID == older.id, "one pack is used up before the next")
        harness.packs.stored[older.id] = older.counting(used: 5)
        bookings.writeError = AppError.packExhausted

        await viewModel.submitRequest()

        #expect(harness.presentedError == .packExhausted && viewModel.sent == nil && viewModel.request != nil)
        #expect(viewModel.request?.packID == newer.id && viewModel.requestPack?.remaining == 5 && viewModel.offersPackChoice)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack \(older.id)", "goes on to the caller's next pack") == 1)

        bookings.writeError = nil
        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.packID } == [older.id, newer.id] && viewModel.sent != nil)
    }

    /// A session booked from the pack is one fewer left at once, before any read: the bar and the sheet of the
    /// next request read the count the writer moved in the caller's packs.
    @Test func whatThePackHasLeftFollowsTheSessionBookedFromIt() async {
        let pack = seedPack()
        bookings.packSizes[pack.id] = pack.sessions
        let viewModel = await makeChosen()
        #expect(viewModel.chosenSessionPack?.remaining == 2)
        viewModel.beginRequest()
        #expect(viewModel.requestPack?.remaining == 2)

        await viewModel.submitRequest()

        #expect(viewModel.sent?.booking.packId == pack.id && harness.myPacks.pack(id: pack.id)?.remaining == 1)
        #expect(harness.packs.listedRoles == [.booker], "the count moved with the write, not with a read")
        #expect(viewModel.bookablePack?.remaining == 1 && viewModel.chosenSessionPack?.remaining == 1)
    }
}
