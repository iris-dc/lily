import Foundation
import Testing
@testable import lily

/// An offer's packs on a coach's page: who is offered "Get a pack", and what the page read again does to a sheet
/// that still asks for one.
@MainActor
struct CoachPagePacksTests {
    private let repository = FakeCoachRepository()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let lesson = PlayerPackHarness.lesson

    private func makeViewModel(_ coach: Coach) -> CoachPageViewModel {
        CoachPageViewModel(destination: CoachDestination(coach: coach),
                           repository: repository,
                           bookings: SpyBookingsStore(),
                           identity: identity,
                           conversations: FakeConversationStarter(),
                           changes: ChangeTracker(),
                           errorCenter: ErrorCenter(logger: logger),
                           recorder: SpyInteractionRecorder(),
                           logger: logger,
                           geocoder: MockGeocodingService())
    }

    /// A guest's ask is logged by the model, where a test reaches it, in what was asked for and no more.
    @Test(arguments: [CoachGuestAsk.bookSession, .message, .pack])
    func aGuestsAskIsLoggedByWhatWasAskedFor(ask: CoachGuestAsk) {
        makeViewModel(.fixture()).noteGuestAsk(ask)

        #expect(logger.count(in: .auth, at: .info, mentioning: "Guest asked to", ask.rawValue, "showing sign-in") == 1)
    }

    /// A pack is asked of whom a session is, by the same people: a signed-in caller gets the sheet, a guest
    /// signs in first, and the rows are plain lines on the coach's own page, for a coach who paused and for
    /// one whose account is gone.
    @Test func aPackIsOfferedToWhomABookingIs() {
        let listed = Coach.fixture(offers: [lesson])
        #expect(makeViewModel(listed).packs == .open && makeViewModel(listed).booking == .open)

        identity.currentUserID = nil
        #expect(makeViewModel(listed).packs == .signIn, "a guest signs in first")

        identity.currentUserID = "coach-1"
        #expect(makeViewModel(listed).packs == .none, "nobody asks themselves for a pack")

        identity.currentUserID = TestFixtures.user.id
        #expect(makeViewModel(Coach.fixture(offers: [lesson], listed: false)).packs == .none, "a coach who paused takes none")
        #expect(listed.takesBookings, "one rule for the page, the sheet and a pack's card")
        #expect(!Coach.fixture(listed: false).takesBookings)
    }

    /// The page reads the coach again after a refused request (`OFFER_CHANGED` tells the lists): the coach as
    /// then read no longer lists the pack, and a sheet that still asks for it closes on that.
    @Test func thePageReadAgainClosesASheetWhosePackTheOfferNoLongerLists() async {
        let page = makeViewModel(Coach.fixture(offers: [lesson]))
        let sheet = PlayerPackHarness().makeRequestViewModel()
        #expect(!sheet.isOutdated(by: page.coach), "the page's copy lists the pack")

        repository.coaches = ["coach-1": Coach.fixture(offers: [.fixture()])]
        await page.load()

        #expect(page.coach?.offers.first?.listedPacks.isEmpty == true && sheet.isOutdated(by: page.coach))
    }
}
