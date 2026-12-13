import Foundation
import SwiftUI
import Testing
@testable import lily

/// The coaches wiring per launch argument, and what a coaching screen takes from the composition root.
@MainActor
struct AppDependenciesCoachTests {
    @Test func mockEventsSelectOneMockWorldAndTheDefaultTheRemoteRepositories() {
        let mocked = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: makeTestDefaults())
        let world = mocked.coachRepository as? MockCoachRepository
        #expect(world != nil && mocked.myCoachRepository as? MockCoachRepository === world)
        #expect(mocked.bookingRepository as? MockCoachRepository === world, "one instance behind the three boundaries")
        #expect(AppDependencies.makeMock().coachRepository is MockCoachRepository)

        let remote = AppDependencies.makeDefault(arguments: [], defaults: makeTestDefaults())
        #expect(remote.coachRepository is RemoteCoachRepository && remote.myCoachRepository is RemoteMyCoachRepository)
        #expect(remote.bookingRepository is RemoteBookingRepository)
    }

    /// `-mock-coach` makes the mock caller a coach; without it the Coaching segment has nothing to show.
    @Test func theMockCallerIsACoachOnlyWithTheLaunchArgument() async {
        let plain = await makeSignedInMockDependencies()
        await plain.myCoach.loadIfStale()
        #expect(!plain.myCoach.isCoach && plain.myCoach.hasLoaded)

        let coaching = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await coaching.myCoach.loadIfStale()
        #expect(coaching.myCoach.isCoach && coaching.myCoach.coach?.headline == "Club coach for adults, beginners welcome")
        #expect(coaching.myCoach.coach?.id == coaching.identity.currentUserID)
    }

    /// The stores, the writer and the screens' lists share one change counter, and a request made through the
    /// writer shows in the caller's bookings at once.
    @Test func theStoresAndTheWriterWorkOnOneWorld() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        #expect(dependencies.myBookings.bookings.count == 5 && dependencies.myBookings.bookings.contains { $0.canReview })
        #expect(dependencies.coachChanges === dependencies.coaches.changes)

        let marta = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        let offer = try #require(marta.shortestOffer)
        let request = BookingRequest(coachID: marta.id, offer: offer, startsAt: try #require(marta.nextFreeAt))
        let version = dependencies.coachChanges.version

        let booking = try #require(await dependencies.bookingWriter.request(request))
        #expect(dependencies.myBookings.booking(id: booking.id)?.status == .pending)
        #expect(dependencies.coachChanges.version == version + 1)
        let after = try await dependencies.coachRepository.coach(id: MockCoachFixtures.martaID)
        #expect(after.nextFreeAt != marta.nextFreeAt, "the request holds its time")
    }

    /// The schedule page as the composition root wires it: a start chosen on the mock coach's grid and asked for
    /// lands the caller on the tab's root with My sessions showing, the request waiting there and its time held.
    @Test func aRequestFromTheSchedulePageLandsOnMySessions() async throws {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myBookings.loadIfStale()
        let lena = try await dependencies.coachRepository.coach(id: MockCoachFixtures.lenaID)
        let schedule = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachDestination(coach: lena))
        dependencies.navigation.coachesPath.append(CoachScheduleDestination(coach: lena))

        schedule.showNextWeek()
        await schedule.load()
        let start = try #require(Self.firstFreeStart(in: schedule))
        schedule.select(.free(startsAt: start))
        schedule.beginRequest()
        await schedule.submitRequest()
        schedule.finishRequest()

        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesPath.isEmpty)
        #expect(dependencies.navigation.coachesSegment == .mySessions)
        let sessions = dependencies.makeMySessionsViewModel()
        let request = try #require(sessions.agenda.waiting.first { $0.coachId == lena.id })
        #expect(request.startsAt == start && sessions.state == .content)
        // The page that sent the request is being left and reads nothing more; opened again, it shows the hold.
        let reopened = dependencies.makeCoachScheduleViewModel(for: CoachScheduleDestination(coach: lena))
        reopened.showNextWeek()
        await reopened.load()
        #expect(Self.firstFreeStart(in: reopened) != start, "the request holds its time on the grid")

        await sessions.askToCancel(request)
        #expect(sessions.agenda.waiting.allSatisfy { $0.coachId != lena.id }, "a withdrawn request no longer waits")
        #expect(sessions.agenda.calledOff.contains { $0.id == request.id && $0.status == .cancelled })
    }

    /// The first start of the week on screen that can be asked for.
    private static func firstFreeStart(in schedule: CoachScheduleViewModel) -> Date? {
        guard case .grid(let grid) = schedule.state else { return nil }
        for day in grid.days.indices {
            for row in grid.rows {
                if case .free(let start) = grid.cell(day: day, row: row) { return start }
            }
        }
        return nil
    }

    /// Find's list is the app-lifetime one of `ShellLists`; a coach's page hands the coach it read back to it.
    @Test func findsListIsTheShellsAndTheirPageFeedsIt() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let find = dependencies.lists.coaches
        await find.loadIfStale()
        #expect(find.coaches.count == MockCoachFixtures.coachIDs.count && find.state == .list)
        let listed = try #require(find.coaches.first { $0.id == MockCoachFixtures.martaID })

        let page = dependencies.makeCoachPageViewModel(for: CoachDestination(coach: listed))
        #expect(page.coach == listed && page.chat == .open && page.booking == .open)
        await page.load()

        #expect(page.shownReviews.count == AppConfig.Coaches.pageReviewCount && page.reviewsDestination != nil)
        let all = dependencies.makeCoachReviewsViewModel(for: try #require(page.reviewsDestination))
        #expect(all.reviews.count == AppConfig.Coaches.reviewsPageSize && all.canLoadMore)
        await all.loadMore()
        #expect(all.reviews.count == listed.rating.count && !all.canLoadMore)
    }

    /// Find starts from the stored filter and keeps its changes; `-reset-session` forgets it, and previews store none.
    @Test func findsFilterComesBackBetweenLaunchesAndAResetForgetsIt() {
        let defaults = makeTestDefaults()
        let stored = UserDefaultsCoachFilterStore(defaults: defaults, logger: SpyLogger())
        stored.save(CoachFilter(sport: .tennis, minRating: 4.5))

        let next = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.mockEvents], defaults: defaults)
        #expect(next.lists.coaches.filter == CoachFilter(sport: .tennis, minRating: 4.5))
        next.lists.coaches.updateFilter { $0.days = [6] }
        #expect(stored.load()?.days == [6])

        let reset = AppDependencies.makeDefault(arguments: [AppConfig.LaunchArguments.resetSession,
                                                            AppConfig.LaunchArguments.mockEvents],
                                                defaults: defaults,
                                                apply: { _ in })
        #expect(!reset.lists.coaches.filter.isActive && stored.load() == nil)
        #expect(AppDependencies.makeMock().coachFilterStore is NoOpCoachFilterStore, "previews store nothing")
    }

    /// A coach's chat circle and a booker's name lead to a person: the people mock knows everyone the coaches world names.
    @Test func theCoachesPeopleHaveProfilesAndConversations() async throws {
        let dependencies = await makeSignedInMockDependencies()
        let users = dependencies.groups.repositories.users

        #expect(try await users.profile(userID: MockCoachFixtures.martaID).displayName == "Marta Kowalska")
        #expect(try await users.profile(userID: MockCoachFixtures.personID("Piotr")).displayName == "Piotr")
        let conversation = try await users.startConversation(with: MockCoachFixtures.martaID)
        #expect(conversation.isDirect)
        #expect(conversation.id == MockGroupFixtures.directConversationID(for: MockCoachFixtures.martaID))
        await #expect(throws: AppError.userNotFound) { try await users.profile(userID: "nobody") }
    }

    /// Becoming a coach through the mock: the wizard's draft is stored as the caller's coach, and the caller lands
    /// on the tab's root with Coaching showing.
    @Test func becomingACoachLandsOnTheCoachingPane() async {
        let dependencies = await makeSignedInMockDependencies()
        await dependencies.myCoach.loadIfStale()
        let wizard = dependencies.makeCoachWizardModel()
        dependencies.navigation.coachesPath.append(CoachDestination(id: MockCoachFixtures.martaID))
        #expect(wizard.editor.isNew && !wizard.canSubmit && !dependencies.myCoach.isCoach)

        wizard.editor.draft.toggle(.tennis)
        wizard.editor.draft.displayName = "Ada Lovelace"
        wizard.editor.draft.headline = "Club coach for adults"
        wizard.editor.draft.put(CoachOffer(name: "Lesson", minutes: 60))
        wizard.editor.draft.locationName = "Tennisplätze Monbijoupark"
        wizard.editor.draft.pickSpot(AppConfig.Location.mockCenter)
        await wizard.submit()

        #expect(wizard.isDone && dependencies.myCoach.isCoach && dependencies.errorCenter.current == nil)
        #expect(dependencies.myCoach.coach?.headline == "Club coach for adults")
        #expect(dependencies.myCoach.coach?.id == dependencies.identity.currentUserID)
        #expect(dependencies.navigation.selectedTab == .coaches && dependencies.navigation.coachesPath.isEmpty)
        #expect(dependencies.navigation.coachesSegment == .coaching)
    }

    /// The Coaching pane as the composition root wires it, over the mock coach: Piotr's and Sara's requests wait,
    /// Mia's session is agreed, and an approval moves a request into the agenda.
    @Test func theMockCoachsPaneListsTheRequestsAndAnApprovalMovesOne() async throws {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myCoach.loadIfStale()
        let pane = dependencies.makeCoachingDashboardViewModel()

        await pane.loadIfStale()
        let waiting = Set(pane.agenda.requests.map(\.id))
        #expect(waiting == [MockCoachFixtures.piotrRequestID, MockCoachFixtures.saraRequestID])
        let confirmed = (pane.agenda.thisWeek + pane.agenda.later).map(\.id)
        #expect(confirmed == [MockCoachFixtures.miaSessionID, MockCoachFixtures.felixSessionID])
        let piotr = try #require(pane.agenda.requests.first { $0.id == MockCoachFixtures.piotrRequestID })
        #expect(piotr.sessionsTogether == 2 && piotr.note == MockCoachFixtures.piotrRequestNote)

        await pane.approve(piotr)

        #expect(pane.agenda.requests.map(\.id) == [MockCoachFixtures.saraRequestID])
        let agreed = Set((pane.agenda.thisWeek + pane.agenda.later).map(\.id))
        #expect(agreed == [MockCoachFixtures.piotrRequestID, MockCoachFixtures.miaSessionID, MockCoachFixtures.felixSessionID])
        #expect(dependencies.errorCenter.current == nil && !pane.isPaused)
    }

    /// The new times of the mock world as the composition root wires the panes: Marta's is the caller's one
    /// thing to answer on My sessions, Felix's stands beside the coach's two requests and the pack Piotr asks
    /// for, and each pane's title counts them once the lists it is read off have answered.
    @Test func theMockWorldsNewTimesAreToAnswerAndCountedInThePanesTitles() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myCoach.loadIfStale()
        let pane = dependencies.makeCoachingDashboardViewModel()
        let packs = dependencies.makeCoachingPacksViewModel()
        let counts = dependencies.makeCoachPaneCounts(coaching: pane)
        let before = CoachesSegment.allCases.map { counts.title(of: $0, at: .now) }
        #expect(before == ["Find", "My sessions", "Coaching"], "nothing read yet")

        await dependencies.myBookings.loadIfStale()
        await pane.preload()
        await packs.loadIfStale()

        let sessions = dependencies.makeMySessionsViewModel()
        #expect(sessions.agenda.toAnswer.map(\.id) == [MockCoachFixtures.callerNewTimeBookingID])
        #expect(sessions.agenda.upcoming.map(\.id).contains(MockCoachFixtures.callerNewTimeBookingID), "where it stood")
        #expect(pane.agenda.proposals.map(\.id) == [MockCoachFixtures.felixSessionID] && pane.agenda.toAnswerCount == 3)
        #expect(pane.agenda.later.map(\.id).contains(MockCoachFixtures.felixSessionID), "where it stood")
        #expect(packs.layout.requests.map(\.id) == [MockCoachFixtures.piotrPackRequestID] && packs.layout.toAnswerCount == 1)
        let titles = CoachesSegment.allCases.map { counts.title(of: $0, at: .now) }
        #expect(titles == ["Find", "My sessions · 1", "Coaching · 4"], "two requests, a new time and a pack asked for")
        #expect(dependencies.errorCenter.current == nil)
    }

    /// The session's end clears what the stores held for the user; a guest loads nothing.
    @Test func signingOutClearsTheCoachStores() async {
        let dependencies = await makeSignedInMockDependencies(extraArguments: [AppConfig.LaunchArguments.mockCoach])
        await dependencies.myBookings.loadIfStale()
        await dependencies.myCoach.loadIfStale()
        #expect(!dependencies.myBookings.bookings.isEmpty && dependencies.myCoach.isCoach)

        await dependencies.sessionController.signOut()
        #expect(dependencies.myBookings.bookings.isEmpty && !dependencies.myBookings.hasLoaded)
        #expect(!dependencies.myCoach.isCoach && !dependencies.myCoach.hasLoaded)

        await dependencies.myBookings.loadIfStale()
        await dependencies.myCoach.loadIfStale()
        #expect(dependencies.myBookings.bookings.isEmpty && !dependencies.myCoach.isCoach)
    }

    /// The session's coach cache as the composition root wires it: Find fills it, a page opened by id alone draws
    /// from it, My sessions' fetch-ahead reads what it lacks, and the session's end empties it.
    @Test func theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession() async {
        let dependencies = await makeSignedInMockDependencies()
        let cache = dependencies.coachCache
        let find = dependencies.lists.coaches
        await find.loadIfStale()
        #expect(!find.coaches.isEmpty && find.coaches.allSatisfy { cache.coach(id: $0.id) != nil }, "Find's answer is kept")
        let page = dependencies.makeCoachPageViewModel(for: CoachDestination(id: MockCoachFixtures.martaID))
        #expect(page.coach?.id == MockCoachFixtures.martaID && page.state == .content, "a page starts from the cache")

        await dependencies.myBookings.loadIfStale()
        let booked = Set(dependencies.myBookings.bookings.map(\.coachId))
        #expect(booked == [MockCoachFixtures.martaID, MockCoachFixtures.aylinID])
        booked.forEach { cache.remove(id: $0) }
        #expect(page.coach == nil)
        dependencies.makeMySessionsViewModel().preloadCoaches()
        await settle(until: { booked.allSatisfy { cache.coach(id: $0) != nil } })
        #expect(page.coach?.id == MockCoachFixtures.martaID, "a page already open draws the coach fetched ahead")

        let preloader = dependencies.coaches.preloader
        #expect(dependencies.coaches.sessionObservers.contains { $0 === preloader }, "the fetch-ahead ends with the session")
        await dependencies.sessionController.signOut()
        #expect(MockCoachFixtures.coachIDs.allSatisfy { cache.coach(id: $0) == nil }, "the next caller reads for themselves")
    }
}
