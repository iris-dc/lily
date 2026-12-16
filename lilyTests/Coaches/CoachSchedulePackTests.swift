import Foundation
import Testing
@testable import lily

/// A session booked from a pack on the schedule page: the pack is the default where the caller holds one of the
/// chosen offer, the switch pays for the session by itself, the request carries what was chosen, and a pack that
/// can give no session any more is reported, read again and left for the price.
@MainActor
struct CoachSchedulePackTests {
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

    /// The packs are read with the starts. The bar says the chosen session comes from the pack, the request
    /// names the pack, the sheet says what the pack has left, and the request goes out with the pack.
    @Test func aSessionOfAnOfferTheCallerHoldsAPackOfIsTakenFromItByDefault() async {
        let pack = seedPack()
        let viewModel = await makeChosen()
        #expect(harness.packs.listedRoles == [.booker] && viewModel.bookablePack == pack)
        #expect(viewModel.chosenSessionPack == pack && !viewModel.offersPackChoice, "the bar says so before the sheet is up")

        viewModel.beginRequest()
        #expect(viewModel.request != nil && viewModel.request?.packID == pack.id && viewModel.requestPack?.remaining == 2)
        #expect(viewModel.offersPackChoice && !viewModel.paysSingly)

        await viewModel.submitRequest()

        #expect(bookings.requests.map { $0.packID } == [pack.id] && harness.presentedError == nil)
        #expect(viewModel.sent != nil && !viewModel.offersPackChoice, "a request that went through offers no choice")
    }

    /// "Pay for this one instead" takes the pack off the request and puts it back; what the switch says when
    /// the sheet closes is what Continue takes up again, under the same id, and what goes out.
    @Test func theSwitchPaysForThisOneInsteadAndBack() async throws {
        let pack = seedPack()
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        let id = try #require(viewModel.request?.clientBookingId)

        viewModel.paysSingly = true
        #expect(viewModel.request != nil && viewModel.request?.packID == nil && viewModel.requestPack == nil)
        #expect(viewModel.offersPackChoice && viewModel.chosenSessionPack == nil)
        viewModel.paysSingly = false
        #expect(viewModel.request?.packID == pack.id && viewModel.chosenSessionPack == pack)

        viewModel.paysSingly = true
        viewModel.request = nil
        #expect(viewModel.chosenSessionPack == nil, "the bar says what Continue takes up again")
        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == id && viewModel.paysSingly)

        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.packID } == [nil] && viewModel.sent?.booking.id == id)
    }

    /// Another offer of the coach, a pack with nothing left and a page that reads no packs: each session is
    /// asked for by itself and nothing of a pack is offered.
    @Test func withoutAPackOfTheOfferASessionIsBookedByItself() async {
        seedPack()
        let viewModel = await makeChosen()
        viewModel.chooseOffer(id: Harness.extended.id)
        await viewModel.load()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        #expect(viewModel.bookablePack == nil && viewModel.request != nil && viewModel.request?.packID == nil)
        #expect(!viewModel.offersPackChoice && viewModel.chosenSessionPack == nil && viewModel.requestPack == nil)
        // One sheet stands at a time: each page's request is closed before the next page asks.
        harness.sheet.dismissed()

        seedPack(used: 5)
        await harness.myPacks.reload(as: .booker)
        let spent = await makeChosen()
        spent.beginRequest()
        #expect(spent.bookablePack == nil && spent.request != nil && spent.request?.packID == nil)
        harness.sheet.dismissed()

        let plain = await harness.makeLoadedViewModel()
        plain.tap(Harness.tuesdayAtFour)
        plain.beginRequest()
        #expect(plain.bookablePack == nil && plain.request != nil && plain.request?.packID == nil && !plain.offersPackChoice)
    }

    @Test func aPackWithNoSessionLeftIsReportedReadAgainAndTheRequestFallsBackToThePrice() async {
        await expectTheFallBack(after: .packExhausted) { $0.counting(used: 5) }
    }

    @Test func aPackThatIsNoLongerActiveIsReportedReadAgainAndTheRequestFallsBackToThePrice() async {
        await expectTheFallBack(after: .packNotActive) { $0.closing(by: .coach, at: .now) }
    }

    /// A pack that went with its coach's account is not there any more.
    @Test func aPackThatIsGoneIsReportedReadAgainAndTheRequestFallsBackToThePrice() async {
        await expectTheFallBack(after: .packNotFound) { _ in nil }
    }

    /// The backend refuses the session because of its pack, which `moved` since the page read it (`nil`: it
    /// is gone). The popup says why and the sheet stays; the packs are read again, the request names no pack
    /// any more and the choice is gone, so the next try asks for the session by itself, under the same id.
    private func expectTheFallBack(after refusal: AppError, _ moved: (SessionPack) -> SessionPack?) async {
        let pack = seedPack()
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        let id = viewModel.request?.clientBookingId
        harness.packs.stored[pack.id] = moved(pack)
        bookings.writeError = refusal

        await viewModel.submitRequest()

        #expect(harness.presentedError == refusal && viewModel.sent == nil && viewModel.request != nil, "the sheet stays")
        #expect(harness.packs.listedRoles == [.booker, .booker], "the packs are read again")
        #expect(viewModel.request?.packID == nil && viewModel.requestPack == nil && !viewModel.offersPackChoice)
        #expect(viewModel.chosenSessionPack == nil && viewModel.request?.clientBookingId == id)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "Pack \(pack.id)", "falls back to the price") == 1)

        bookings.writeError = nil
        await viewModel.submitRequest()
        #expect(bookings.requests.map { $0.packID } == [pack.id, nil] && viewModel.sent != nil)
    }

    /// A refusal that is not about the pack (the start was just taken) leaves the pack on the request.
    @Test func aRefusalThatIsNotThePacksKeepsThePackOnTheRequest() async {
        let pack = seedPack()
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        bookings.writeError = AppError.bookingLimit

        await viewModel.submitRequest()

        #expect(harness.presentedError == .bookingLimit && viewModel.request?.packID == pack.id && viewModel.offersPackChoice)
    }

    /// A request kept from a sheet that closed is taken up again; when its pack ended meanwhile, at the price.
    @Test func aKeptRequestWhosePackEndedIsTakenUpAgainAtThePrice() async throws {
        let pack = seedPack()
        let viewModel = await makeChosen()
        viewModel.beginRequest()
        let id = try #require(viewModel.request?.clientBookingId)
        viewModel.request = nil

        harness.packs.stored[pack.id] = pack.closing(by: .booker, at: .now)
        harness.coaching.changes.recordChange()
        await viewModel.load()
        #expect(viewModel.selectedStart == Harness.tuesdayAtFour && viewModel.chosenSessionPack == nil)

        viewModel.beginRequest()
        #expect(viewModel.request?.clientBookingId == id && viewModel.request?.packID == nil && !viewModel.offersPackChoice)
    }

    /// A pack's card opens the page on the pack's offer; an offer the coach no longer has, or none, opens on
    /// the coach's first.
    @Test func thePageOpensOnTheOfferItWasOpenedFor() {
        #expect(harness.makeViewModel(offerID: Harness.extended.id).offer == Harness.extended)
        #expect(harness.makeViewModel(offerID: "gone").offer == Harness.lesson && harness.makeViewModel().offer == Harness.lesson)
    }
}
