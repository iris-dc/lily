import SwiftUI
import Testing
@testable import lily

/// Home's card of the caller's next session: which booking of the store's list it shows at the moment Home names,
/// who sees none, and where its two actions lead. The conversation goes through the real session messenger over
/// a scripted starter.
@MainActor
struct HomeNextSessionViewModelTests {
    /// Sunday 6 December 2026, 10:00 in Berlin.
    private static let now = MockCoachWorld.start
    private let store = SpyBookingsStore()
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let conversations = FakeConversationStarter()
    private let navigation = AppNavigation()
    private let logger = SpyLogger()

    private func makeViewModel(navigation: AppNavigation? = nil) -> HomeNextSessionViewModel {
        let navigation = navigation ?? self.navigation
        return HomeNextSessionViewModel(store: store,
                                        identity: identity,
                                        messaging: SessionMessenger(conversations: conversations, logger: logger),
                                        places: ShellPlaceKeeper(identity: identity, navigation: navigation, logger: logger),
                                        navigation: navigation,
                                        logger: logger)
    }

    /// An hour the caller booked with the fixture coach: confirmed a day before the suite's moment, or still waiting.
    private func booking(_ id: String, _ day: String, _ time: String, approved: Bool = true) -> Booking {
        let request = Booking.fixture(id: id, startsAt: CoachTime.instant(day, time))
        return approved ? request.approving(at: Self.now - .day) : request
    }

    /// The conversation held until the test lets it answer, with the message that asked for it.
    private func heldMessage(_ booking: Booking, from viewModel: HomeNextSessionViewModel) async -> Task<Void, Never> {
        let conversations = conversations
        conversations.holdsRequests = true
        let message = Task { await viewModel.message(booking) }
        await settle(until: { conversations.isHolding })
        return message
    }

    /// The store's list is the card's: the earliest confirmed session that has not ended at the moment asked for.
    /// One that ended gives way from the instant of its end, with nothing read for it.
    @Test func theCardShowsTheEarliestConfirmedSessionThatHasNotEnded() {
        let over = booking("over", "2026-12-06", "08:00")
        let running = booking("running", "2026-12-06", "09:30")
        let waiting = booking("waiting", "2026-12-06", "11:00", approved: false)
        let saturday = booking("saturday", "2026-12-12", "09:00")
        let viewModel = makeViewModel()
        #expect(viewModel.booking(at: Self.now) == nil, "no booking, no card")

        store.bookings = [over, running, waiting, saturday]
        #expect(viewModel.booking(at: Self.now) == running, "one under way is still the next; a request is no session")
        #expect(viewModel.booking(at: running.endsAt - 1) == running)
        #expect(viewModel.booking(at: running.endsAt) == saturday, "the one that ended gives way")
        #expect(viewModel.booking(at: saturday.endsAt) == nil, "and after the last there is none")
        #expect(store.loadIfStaleCount == 0 && store.reloadCount == 0)

        store.bookings = [over, saturday.cancelling(by: .coach)]
        #expect(viewModel.booking(at: Self.now) == nil, "a session called off is none")
    }

    /// A list left over from a session is nobody's, and a build without the Coaches tab has no page to open.
    @Test func aGuestAndABuildWithoutCoachesSeeNoCard() {
        let saturday = booking("saturday", "2026-12-12", "09:00")
        store.bookings = [saturday]
        #expect(makeViewModel().booking(at: Self.now) == saturday)

        let withoutCoaches = AppNavigation(tabs: [.home, .explore, .chat])
        let hidden = makeViewModel(navigation: withoutCoaches)
        #expect(hidden.booking(at: Self.now) == nil)
        hidden.open(saturday)
        #expect(withoutCoaches.selectedTab == .explore && withoutCoaches.coachesPath.isEmpty, "nothing moves")

        identity.currentUserID = nil
        #expect(makeViewModel().booking(at: Self.now) == nil)
    }

    /// The card lands on My sessions with the session's page alone over it, whatever the Coaches stack held before.
    @Test func theCardOpensTheSessionsPageOverMySessions() {
        let saturday = booking("saturday", "2026-12-12", "09:00")
        navigation.selectedTab = .home
        navigation.isProfilePresented = true
        navigation.pushOnCoaches(CoachingDestination.offers)
        navigation.pushOnCoaches(CoachOfferRoute(offerID: nil))

        makeViewModel().open(saturday)

        #expect(navigation.selectedTab == .coaches && navigation.coachesSegment == .mySessions)
        #expect(navigation.coachesPath.count == 1, "the session's page alone stands over the root")
        #expect(!navigation.isProfilePresented && navigation.homePath.isEmpty)
        #expect(logger.count(in: .coaches, at: .info, mentioning: "saturday", "opened from Home") == 1)
    }

    /// Message is offered where the coach can be written to, and opens the conversation with them as a page on
    /// Home; a second tap while one is opening is dropped.
    @Test func messageOpensTheConversationWithTheCoachOnHomesStack() async {
        let saturday = booking("saturday", "2026-12-12", "09:00")
        let gone = Booking.fixture(id: "gone", coach: .fixture(deleted: true), startsAt: saturday.startsAt)
        navigation.selectedTab = .home
        let viewModel = makeViewModel()
        #expect(viewModel.offersMessage(for: saturday) && !viewModel.offersMessage(for: gone))

        let first = await heldMessage(saturday, from: viewModel)
        await viewModel.message(saturday)
        conversations.releaseRequests()
        await first.value

        #expect(conversations.startedWith == [saturday.coachId])
        #expect(navigation.selectedTab == .home && navigation.homePath.count == 1, "the chat is a page on Home")
        #expect(navigation.chatPath.isEmpty && navigation.coachesPath.isEmpty)
    }

    /// A conversation that answers after the caller moved on from the card opens nothing: it would pull them back
    /// to Home, lower the profile they opened, or land over the page they went to. It stands in Chats.
    @Test func aConversationThatAnswersAfterTheCallerMovedOnOpensNothing() async {
        let saturday = booking("saturday", "2026-12-12", "09:00")
        navigation.selectedTab = .home
        let viewModel = makeViewModel()

        let toAnotherTab = await heldMessage(saturday, from: viewModel)
        navigation.selectedTab = .explore
        conversations.releaseRequests()
        await toAnotherTab.value
        #expect(navigation.selectedTab == .explore && navigation.homePath.isEmpty, "nobody is pulled back to Home")

        navigation.selectedTab = .home
        let underTheProfile = await heldMessage(saturday, from: viewModel)
        navigation.isProfilePresented = true
        conversations.releaseRequests()
        await underTheProfile.value
        #expect(navigation.isProfilePresented && navigation.homePath.isEmpty, "the profile stays up")

        navigation.isProfilePresented = false
        let underAPage = await heldMessage(saturday, from: viewModel)
        navigation.homePath.append(saturday.id)
        conversations.releaseRequests()
        await underAPage.value
        #expect(navigation.homePath.count == 1, "nothing lands over the page they went to")

        #expect(conversations.startedWith.count == 3)
        #expect(logger.count(in: .ui, at: .debug, mentioning: "booking saturday", "after the caller moved on") == 3)
    }

    /// A start that failed was reported by the starter; a coach whose account is gone is not asked for; an
    /// answer that lands after the caller left opens nothing for whoever comes next. Each while Home is what the
    /// caller looks at, where a conversation that can open does.
    @Test func aFailedStartADeletedCoachAndACallerWhoLeftOpenNothing() async {
        let saturday = booking("saturday", "2026-12-12", "09:00")
        let gone = Booking.fixture(id: "gone", coach: .fixture(deleted: true), startsAt: saturday.startsAt)
        navigation.selectedTab = .home
        let viewModel = makeViewModel()

        conversations.result = nil
        await viewModel.message(saturday)
        #expect(conversations.startedWith.count == 1 && navigation.homePath.isEmpty)

        await viewModel.message(gone)
        #expect(conversations.startedWith.count == 1, "nobody is asked for")

        conversations.result = .conversationFixture()
        let late = await heldMessage(saturday, from: viewModel)
        identity.currentUserID = nil
        conversations.releaseRequests()
        await late.value
        #expect(conversations.startedWith.count == 2 && navigation.homePath.isEmpty)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "previous caller dropped") == 1)

        identity.currentUserID = TestFixtures.user.id
        await viewModel.message(saturday)
        #expect(navigation.homePath.count == 1, "the same tap opens the chat once nothing stands in its way")
    }
}
