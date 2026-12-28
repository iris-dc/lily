import SwiftUI
import Testing
@testable import lily

/// The screens of the coaches feature that open a screen on an answer they waited for: a coach's page and a
/// session's page (their conversation), My sessions (a card's conversation), My packs (the schedule of a pack's
/// coach) and the Coaching pane (the conversation with whoever booked, or asked for a pack). Each takes the
/// caller and the place before the wait and opens nothing unless both still stand: not over what the caller
/// moved on to, not for whoever signed in next, and not for the same person in a new session.
@MainActor
struct CoachesAwaitedPlaceTests {
    private typealias Leave = (AppNavigation) -> Void

    /// The ways a caller leaves the place they asked from while the answer is out, each on the Coaches tab.
    private static let leaves: [(name: String, leave: Leave)] = [
        ("went back", { $0.popCoachesToRoot() }),
        ("opened another page", { $0.pushOnCoaches(CoachDestination(id: "another")) }),
        ("chose another tab", { $0.selectedTab = .home }),
        ("signed out and in again", { $0.sessionDidEnd() })
    ]

    /// Asks through `ask` with the answer held by `hold`, lets `leave` happen and then lets the answer in.
    private func answer(heldBy hold: RequestHold, after leave: () -> Void, to ask: @escaping () async -> Void) async {
        hold.isEnabled = true
        let asked = Task { await ask() }
        await settle { hold.isHolding }
        leave()
        hold.release()
        await asked.value
    }

    /// The Coaches tab with `page` on its stack: where a pushed page asks from.
    private func stand(_ navigation: AppNavigation, on page: some Hashable) {
        navigation.selectedTab = .coaches
        navigation.popCoachesToRoot()
        navigation.pushOnCoaches(page)
    }

    /// The chat circle on a coach's page.
    @Test func aCoachPagesConversationOpensOnlyOverThePageItWasAskedOn() async {
        let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
        let (logger, navigation) = (SpyLogger(), AppNavigation())
        let (conversations, opened, coach) = (FakeConversationStarter(), Recorded<SportGroup>(), Coach.fixture())
        let page = CoachPageViewModel(destination: CoachDestination(coach: coach),
                                      repository: FakeCoachRepository(),
                                      bookings: SpyBookingsStore(),
                                      identity: identity,
                                      conversations: conversations,
                                      changes: ChangeTracker(),
                                      errorCenter: ErrorCenter(logger: logger),
                                      recorder: SpyInteractionRecorder(),
                                      logger: logger,
                                      geocoder: MockGeocodingService(),
                                      places: ShellPlaceKeeper(over: navigation, identity: identity, logger: logger),
                                      onConversation: opened.record)

        for (name, leave) in Self.leaves {
            stand(navigation, on: CoachDestination(coach: coach))
            await answer(heldBy: conversations.hold, after: { leave(navigation) }, to: page.message)
            #expect(opened.values.isEmpty, "the caller \(name)")
        }
        #expect(conversations.startedWith.count == Self.leaves.count, "each was asked for")
        #expect(logger.count(in: .ui, at: .debug, mentioning: "coach \(coach.id)", "after the caller moved on") == 3)
        #expect(logger.count(in: .cache, at: .debug, mentioning: "coach \(coach.id)", "session that ended dropped") == 1)

        stand(navigation, on: CoachDestination(coach: coach))
        await answer(heldBy: conversations.hold, after: {}, to: page.message)
        #expect(opened.values == [.conversationFixture()], "over the page that still stands it opens")
    }

    /// Message on a session's page.
    @Test func aSessionPagesConversationOpensOnlyOverThePageItWasAskedOn() async {
        let harness = SessionPageHarness()
        let session = harness.seed(approved: true)
        let page = harness.makeViewModel(for: session)
        let destination = SessionDestination(booking: session, role: .booker)

        for (name, leave) in Self.leaves {
            stand(harness.navigation, on: destination)
            await answer(heldBy: harness.conversations.hold, after: { leave(harness.navigation) }, to: page.message)
            #expect(harness.opened.values.isEmpty, "the caller \(name)")
        }
        #expect(harness.conversations.startedWith.count == Self.leaves.count)

        stand(harness.navigation, on: destination)
        let signOut = { harness.coaches.identity.currentUserID = nil }
        await answer(heldBy: harness.conversations.hold, after: signOut, to: page.message)
        #expect(harness.opened.values.isEmpty, "nor for whoever comes after the caller")
        #expect(harness.coaches.logger.count(in: .cache, at: .debug, mentioning: "booking session", "previous caller") == 1)
    }

    /// A card's chat circle on My sessions: the pane is the stack's root.
    @Test func aSessionCardsConversationOpensOnlyOnThePaneItWasAskedOn() async {
        let (harness, conversations) = (CoachHarness(), FakeConversationStarter())
        let navigation = harness.navigation
        let messenger = SessionMessenger(conversations: conversations, logger: harness.logger, chatIsOn: true)
        let routes = MySessionsViewModel.Routes(messaging: messenger, places: harness.places, navigation: navigation)
        let viewModel = MySessionsViewModel(store: harness.myBookings,
                                            writer: harness.writer,
                                            words: harness.words,
                                            logger: harness.logger,
                                            routes: routes)
        let session = Booking.fixture(id: "session").approving(at: .now)
        let leaves: [(name: String, leave: Leave)] = [
            ("opened the session's page", { $0.pushOnCoaches(SessionDestination(booking: session, role: .booker)) }),
            ("chose another pane", { $0.coachesSegment = .find }),
            ("opened the profile", { $0.isProfilePresented = true }),
            ("signed out and in again", { $0.sessionDidEnd() })
        ]

        for (name, leave) in leaves {
            navigation.sessionDidEnd()
            navigation.showCoaches(.mySessions)
            await answer(heldBy: conversations.hold, after: { leave(navigation) }, to: { await viewModel.message(session) })
            let pages = navigation.coachesPath.count
            #expect(pages == (name == "opened the session's page" ? 1 : 0), "the caller \(name)")
        }
        #expect(conversations.startedWith.count == leaves.count)
        #expect(harness.logger.count(in: .ui, at: .debug, mentioning: "booking session", "after the caller moved on") == 3)

        navigation.showCoaches(.mySessions)
        await viewModel.message(session)
        let chat = ChatDestination(group: .conversationFixture())
        #expect(navigation.coachesPath == NavigationPath([chat]), "on the pane that still stands it opens")
    }

    /// "Book a session" on a pack: the schedule of its coach, read first.
    @Test func aPacksScheduleOpensOnlyOnThePaneItWasAskedOn() async {
        let harness = PlayerPackHarness()
        let active = harness.activePack()
        harness.seed(active)
        let viewModel = harness.makeMyPacksViewModel()
        await viewModel.load()
        let leaves: [(name: String, leave: Leave)] = [
            ("opened a session's page", { $0.pushOnCoaches(SessionDestination(bookingID: "b1", role: .booker)) }),
            ("chose another pane", { $0.coachesSegment = .find }),
            ("chose another tab", { $0.selectedTab = .explore }),
            ("signed out and in again", { $0.sessionDidEnd() })
        ]

        for (name, leave) in leaves {
            harness.navigation.sessionDidEnd()
            harness.navigation.showCoaches(.mySessions)
            let (before, book) = (harness.navigation.coachesPath.count, { await viewModel.book(active) })
            await answer(heldBy: harness.coaches.coachHold, after: { leave(harness.navigation) }, to: book)
            let opened = harness.navigation.coachesPath.count - before
            #expect(opened == (name == "opened a session's page" ? 1 : 0), "the caller \(name)")
            #expect(harness.cache.coach(id: active.coachId) == nil && viewModel.opening == nil, "nothing is kept of the read")
        }
        #expect(harness.coaches.fetchedIDs.count == leaves.count)

        harness.navigation.showCoaches(.mySessions)
        await viewModel.book(active)
        let schedule = CoachScheduleDestination(coach: harness.coach, offerID: active.offer.id)
        #expect(harness.navigation.coachesPath == NavigationPath([schedule]), "on the pane that still stands it opens")
    }

    /// The Coaching pane's two chat circles, a session's and a pack request's, through its one messenger.
    @Test func theCoachingPanesConversationsOpenOnlyOnThePaneTheyWereAskedOn() async {
        let harness = CoachingDashboardHarness()
        let viewModel = harness.makeViewModel()
        let piotr = harness.seed("piotr", "2026-12-08", "10:00")
        let asker = CoachingPackRow(harness.seedPackRequest("pack")).client
        let asks: [() async -> Void] = [{ await viewModel.openChat(with: piotr) }, { await viewModel.openChat(with: asker) }]
        let leaves: [(name: String, leave: Leave)] = [
            ("opened a session's page", { $0.pushOnCoaches(SessionDestination(booking: piotr, role: .coach)) }),
            ("chose another pane", { $0.coachesSegment = .mySessions }),
            ("signed out and in again", { $0.sessionDidEnd() })
        ]

        let navigation = harness.coaching.navigation
        for ask in asks {
            for (name, leave) in leaves {
                navigation.showCoaches(.coaching)
                await answer(heldBy: harness.conversations.hold, after: { leave(navigation) }, to: ask)
                #expect(harness.opened.values.isEmpty, "the caller \(name)")
            }
        }
        #expect(harness.conversations.startedWith.count == asks.count * leaves.count)
        #expect(harness.logger.count(in: .ui, at: .debug, mentioning: "after the caller moved on") == 4)
        #expect(harness.logger.count(in: .cache, at: .debug, mentioning: "session that ended dropped") == 2)
        #expect(harness.logger.count(in: .ui, at: .debug, mentioning: "user \(Harness.piotrID)") == 2, "by the id alone")
    }

    private typealias Harness = CoachingDashboardHarness
}
