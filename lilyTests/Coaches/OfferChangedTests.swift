import Foundation
import Testing
@testable import lily

/// A request carries the offer as the person saw it, and an offer the coach changed since is refused: nothing is
/// booked, the writer says what went stale, and the schedule page reads the coach again and lets the request go.
@MainActor
struct OfferChangedTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = CoachScheduleHarness()
    private var bookings: FakeBookingRepository { harness.bookings }

    /// The view model with Tuesday 16:00 chosen and its request sheet up.
    private func makeRequesting() async -> CoachScheduleViewModel {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        return viewModel
    }

    @Test func aRequestCarriesTheOffersTermsAsShown() throws {
        let priced = BookingRequest(coachID: "c", offer: Harness.extended, startsAt: Harness.tuesdayAtFour)
        #expect(priced.offerID == Harness.extended.id && priced.minutes == 90)
        #expect(priced.price == Price(amount: 60, currencyCode: "EUR"))
        #expect(priced.agrees(with: Harness.extended))
        let renamed = CoachOffer.fixture(id: Harness.extended.id, name: "Renamed", minutes: 90, euros: 60)
        #expect(priced.agrees(with: renamed), "a name is no term")
        #expect(!priced.agrees(with: .fixture(id: Harness.extended.id, minutes: 60, euros: 60)))
        #expect(!priced.agrees(with: .fixture(id: Harness.extended.id, minutes: 90, euros: 65)))
        #expect(!priced.agrees(with: .fixture(id: Harness.extended.id, minutes: 90, euros: nil)))
        #expect(!priced.agrees(with: Harness.lesson), "another offer")
    }

    /// The body as Laurel's suites accept it: `minutes` always, `price` only for an offer that has one.
    @Test func theBodyIsTheOneTheBackendAccepts() throws {
        let sample = try ContractSamples.jsonObject(from: ContractSamples.bookingRequestBody)
        let offer = CoachOffer.fixture(id: "0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d", minutes: 60, euros: 45)
        let request = BookingRequest(coachID: "c",
                                     offer: offer,
                                     startsAt: CoachTime.instant("2026-12-08", "18:00"),
                                     note: "First session. I would like to work on my backhand.",
                                     clientBookingId: "b00c1e00-0000-4000-8000-000000000001")
        let body = try ContractSamples.jsonObject(of: BookingRequestPayload(request: request))
        #expect(Set(body.keys) == Set(sample.keys))
        #expect(body["minutes"] as? Int == sample["minutes"] as? Int)
        #expect(body["price"] as? [String: AnyHashable] == sample["price"] as? [String: AnyHashable])
        #expect(body["startsAt"] as? String == sample["startsAt"] as? String)

        let freeSample = try ContractSamples.jsonObject(from: ContractSamples.freeBookingRequestBody)
        let free = BookingRequest(coachID: "c", offer: .fixture(minutes: 45, euros: nil), startsAt: request.startsAt)
        #expect(Set(try ContractSamples.jsonObject(of: BookingRequestPayload(request: free)).keys) == Set(freeSample.keys))
    }

    /// The refusal is a product state, told once; the writer marks everything of coaches stale, since the coach
    /// and the grid behind are no longer right.
    @Test func theWriterReportsTheRefusalAndMarksTheCoachStale() async {
        bookings.writeError = AppError.offerChanged

        #expect(await harness.coaching.writer.request(.fixture()) == nil)
        #expect(harness.presentedError == .offerChanged && harness.coaching.changes.version == 1)
        #expect(bookings.lookedUpIDs.isEmpty && harness.coaching.myBookings.bookings.isEmpty, "nothing was written")
        #expect(AppError.offerChanged.isBookingRefusal && !AppError.offerChanged.saysTheBookingMoved)
    }

    /// The coach made the lesson longer: the page reads the coach again, shows the offer as it now is, lets the
    /// choice and the sheet go, and asks for the starts of the new length. The next request is a new one.
    @Test func theSchedulePageReadsTheCoachAgainAndClosesTheSheet() async throws {
        let viewModel = await makeRequesting()
        let first = try #require(viewModel.request)
        let edited = CoachOffer.fixture(id: Harness.lesson.id, minutes: 90, euros: 45)
        harness.repository.coaches[harness.coach.id] = Coach.fixture(offers: [edited, Harness.extended])
        bookings.writeError = AppError.offerChanged
        let slotReads = harness.repository.slotRequests.count

        await viewModel.submitRequest()
        #expect(harness.presentedError == .offerChanged && viewModel.request != nil, "the sheet stays until the page has read")
        await viewModel.load()

        #expect(harness.repository.fetchedIDs == [harness.coach.id])
        #expect(viewModel.coach.offers.first == edited && viewModel.offer == edited)
        #expect(viewModel.request == nil && viewModel.selectedStart == nil)
        #expect(harness.repository.slotRequests.count == slotReads + 1)
        #expect(harness.coaching.logger.count(in: .coaches, at: .info, mentioning: "changed; the choice is dropped") == 1)

        bookings.writeError = nil
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        let second = try #require(viewModel.request)
        #expect(second.clientBookingId != first.clientBookingId && second.minutes == 90)
    }

    /// A change that left the chosen offer's terms alone (its name, another offer) keeps the choice and the sheet.
    @Test func aChangeThatLeavesTheTermsAloneKeepsTheSheet() async {
        let viewModel = await makeRequesting()
        let renamed = CoachOffer.fixture(id: Harness.lesson.id, name: "Private hour", minutes: 60, euros: 45)
        harness.repository.coaches[harness.coach.id] = Coach.fixture(offers: [renamed])
        harness.coaching.changes.recordChange()

        await viewModel.load()
        #expect(viewModel.offer == renamed && viewModel.request != nil && viewModel.selectedStart == Harness.tuesdayAtFour)
    }

    /// A coach that cannot be read again is no second popup: the starts' read speaks for the page. (A coach who
    /// is gone is another matter: `CoachGoneTests`.)
    @Test func aCoachThatCannotBeReadAgainLeavesThePageAsItIs() async {
        let viewModel = await makeRequesting()
        harness.repository.coachError = .network
        harness.coaching.changes.recordChange()

        await viewModel.load()
        #expect(harness.presentedError == nil && viewModel.offer == Harness.lesson && viewModel.request != nil)
        #expect(harness.coaching.logger.count(in: .coaches, at: .warning, mentioning: "again for the schedule failed") == 1)
    }

    /// A request that went through says so and then leads on: the bump it caused costs no read on a page being
    /// left, while its sheet stands and after it.
    @Test func aRequestThatLandedReadsNothingMore() async {
        let viewModel = await makeRequesting()
        await viewModel.submitRequest()
        let reads = (harness.repository.fetchedIDs.count, harness.repository.slotRequests.count)

        await viewModel.load()
        await harness.tapDone()
        await viewModel.load()
        harness.sheet.sheetGone()
        await drain()
        #expect(harness.ledOnUnderSheet.values.count == 1 && harness.booked.values.isEmpty)
        #expect((harness.repository.fetchedIDs.count, harness.repository.slotRequests.count) == reads)
    }
}
