import Foundation
import Testing
@testable import lily

/// A coach or an offer that is gone: the coach's page reads once, says so and closes; the schedule page reads the
/// coach again and shows what they offer now, or closes with them; a request refused for either marks the coach
/// stale, so the page behind it does the same.
@MainActor
struct CoachGoneTests {
    private typealias Harness = CoachScheduleHarness

    private let harness = Harness()
    private static let dead = CoachOffer.fixture(id: "0c0ac4e5-0000-4000-8000-00000000dead", name: "Old", minutes: 30, euros: 10)

    private func makePage() -> CoachPageViewModel {
        CoachPageViewModel(destination: CoachDestination(coach: harness.coach),
                           repository: harness.repository,
                           bookings: harness.coaching.myBookings,
                           identity: harness.coaching.identity,
                           conversations: FakeConversationStarter(),
                           changes: harness.coaching.changes,
                           errorCenter: harness.coaching.errorCenter,
                           recorder: SpyInteractionRecorder(),
                           logger: harness.coaching.logger,
                           geocoder: MockGeocodingService())
    }

    /// The page's task is keyed on the change counter the gone coach bumps: the second run must ask nothing.
    @Test func aCoachWhoIsGoneIsReadOnceHoweverOftenThePageIsAskedToLoad() async {
        harness.repository.coaches = [:]
        let page = makePage()

        await page.load()
        await page.load()
        await page.load()

        #expect(page.isGone && harness.repository.fetchedIDs.count == 1 && harness.coaching.changes.version == 1)
        #expect(harness.coaching.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)
        #expect(harness.coaching.logger.count(in: .coaches, at: .error, mentioning: "Loading coach") == 0,
                "a coach who is gone is a state the page expects")
    }

    /// The page was opened on a copy of the coach that names an offer they no longer have (a card kept from the
    /// last launch): the slots read is refused, the coach is read again and their first offer's starts show.
    @Test func aScheduleOpenedOnAnOfferThatIsGoneShowsWhatTheCoachOffersNow() async {
        harness.repository.slotsErrors[Self.dead.id] = .offerNotFound
        let viewModel = harness.makeViewModel(coach: .fixture(offers: [Self.dead]))
        viewModel.showNextWeek()

        await viewModel.load()

        #expect(viewModel.offer == Harness.lesson && viewModel.coach == harness.coach)
        #expect(viewModel.grid != nil && harness.presentedError == nil)
        #expect(harness.repository.slotRequests.map(\.offerID) == [Self.dead.id, Harness.lesson.id])
    }

    /// The request sheet is up when the coach removes the offer: the refusal reads the coach again, and the sheet
    /// closes over the offers they have now.
    @Test func anOfferRemovedUnderARequestClosesTheSheetOverWhatTheCoachOffersNow() async {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        harness.repository.coaches[harness.coach.id] = .fixture(offers: [Harness.extended])
        harness.bookings.writeError = AppError.offerNotFound

        await viewModel.submitRequest()
        await viewModel.load()

        #expect(viewModel.request == nil && viewModel.selectedStart == nil && !viewModel.isClosed)
        #expect(viewModel.offer == Harness.extended && harness.presentedError == .offerNotFound)
    }

    /// A paused coach refuses a request as not found while their page still answers: the schedule closes, and
    /// the page behind it says they take no bookings.
    @Test func aCoachWhoPausedClosesTheScheduleWithItsRequest() async {
        let viewModel = await harness.makeLoadedViewModel()
        viewModel.tap(Harness.tuesdayAtFour)
        viewModel.beginRequest()
        harness.repository.coaches[harness.coach.id] = .fixture(offers: [Harness.lesson, Harness.extended], listed: false)
        harness.bookings.writeError = AppError.coachNotFound

        await viewModel.submitRequest()
        await viewModel.load()

        #expect(viewModel.isClosed && viewModel.request == nil && viewModel.selectedStart == nil)
        #expect(harness.presentedError == .coachNotFound, "the writer's popup, once")
        #expect(harness.coaching.logger.count(in: .ui, at: .info, mentioning: "Presenting error") == 1)
    }

    @Test func aCoachWhoIsGoneClosesTheScheduleAndIsNotAskedForAgain() async {
        let viewModel = await harness.makeLoadedViewModel()
        harness.repository.coaches = [:]
        harness.coaching.changes.recordChange()

        await viewModel.load()
        let asked = harness.repository.fetchedIDs.count
        await viewModel.load()

        #expect(viewModel.isClosed && harness.presentedError == .coachNotFound)
        #expect(harness.repository.fetchedIDs.count == asked && harness.repository.slotRequests.count == 1)
    }

    @Test(arguments: [AppError.offerNotFound, AppError.coachNotFound])
    func aRequestRefusedBecauseTheOfferOrTheCoachIsGoneMarksTheCoachStale(refusal: AppError) async {
        harness.bookings.writeError = refusal
        let before = harness.coaching.changes.version

        #expect(await harness.coaching.writer.request(.fixture()) == nil)

        #expect(harness.presentedError == refusal && harness.coaching.changes.version == before + 1)
    }
}
