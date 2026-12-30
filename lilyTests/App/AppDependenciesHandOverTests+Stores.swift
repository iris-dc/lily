import Foundation
import Testing
@testable import lily

/// Every store and cache of the root that holds something of the signed-in account, as the hand-over tests fill
/// and read them. The list follows the root's session observers (`AppDependencies.finishWiring` and the
/// `sessionObservers` of its groups, coaches, packs and Premium). Left out, each with its own suite over an
/// injected folder or double: the attachment loader, its disk cache and the unsent files (`AttachmentHandOverTests`;
/// the root's folders are the process's, which another suite's sign-out sweeps), the realtime connection, the two
/// fetch-aheads and the interaction recorder, which hold requests, not answers.
extension AppDependenciesHandOverTests {
    /// The mock composition root over a scripted pool, so a test decides when the pool answers a sign-out. Its
    /// world gives every store something to hold: the caller is a coach, their profile has no answer about
    /// interests, and Premium is one game short of a milestone and offers its welcome. The list snapshots are
    /// files in a folder of the test's own, as on a device.
    func makeRoot(over auth: FakeAuthService) -> AppDependencies {
        let logger = SpyLogger()
        let identity = SessionIdentityProvider()
        let repositories = Repositories.mock(identity: identity,
                                             logger: logger,
                                             asksInterests: true,
                                             coaching: MockCoachOptions(callerIsCoach: true))
        var premium = PremiumWiring.mock(identity: identity, logger: logger, scene: .milestone)
        premium.offersWelcome = true
        return AppDependencies(logger: logger,
                               sessionStore: InMemorySessionStore(),
                               authService: auth,
                               identity: identity,
                               eventRepository: repositories.events,
                               profileRepository: repositories.profile,
                               feedbackRepository: repositories.feedback,
                               interactionRecorder: repositories.interactions,
                               locationService: MockLocationService(),
                               geocoder: MockGeocodingService(),
                               groupRepositories: repositories.groups,
                               coachRepositories: repositories.coaches,
                               pushRegistrar: repositories.pushRegistrar,
                               deviceRepository: repositories.devices,
                               premium: premium,
                               photos: .mock(store: MockPhotoStore(), logger: logger),
                               listSnapshots: FileListSnapshotStore(directory: snapshotFolder, logger: logger),
                               defaults: makeTestDefaults())
    }

    /// The first account registers on this device, which is what the interests page and the welcome offer ask.
    func registerFirstAccount(on dependencies: AppDependencies, over auth: FakeAuthService) async throws -> AuthUser {
        auth.signInResult = .success(AuthSession(user: MockUsers.user(for: .apple)))
        let credentials = TestFixtures.credentials
        await dependencies.sessionController.signUp(email: credentials.email, password: credentials.password)
        return try #require(dependencies.sessionController.state.user)
    }

    /// Whoever is signed in uses the rest of the app: the inbox, their profile and account, a block, their
    /// bookings, coach and packs, Find, a review sheet, a photo on its way up, Premium, a tournament's page, an
    /// invite link the app was opened with, and a game joined, which registers the device and raises Home's card.
    /// Answers the booking whose coach-side answer is kept.
    func fillStores(of dependencies: AppDependencies) async throws -> String {
        await dependencies.interestsPrompt.refresh()
        await dependencies.inbox.reload()
        await dependencies.profile.loadIfNeeded()
        await dependencies.me.loadIfNeeded()
        try await dependencies.blocks.block(userID: MockGroupFixtures.memberID(for: "Dev"))
        await dependencies.myBookings.loadIfStale()
        await dependencies.myCoach.loadIfStale()
        await dependencies.myPacks.loadIfStale(as: .booker)
        await dependencies.lists.coaches.loadIfStale()
        let booking = try #require(dependencies.myBookings.bookings.first)
        dependencies.coaches.coachAnswers.keep(booking, at: 1)
        dependencies.coachPhotos.pending = [PendingCoachPhoto(id: UUID(), state: .ready)]
        try await dependencies.premium.store.load()
        let tournaments = dependencies.groups.repositories.tournaments
        dependencies.groups.tournamentDetails.store(try await tournaments.tournament(id: MockTournamentFixtures.tableTennisID))
        let opened = try #require(GroupChatInviteLink.url(carrying: MockGroupChatFixtures.fridayPadelToken))
        dependencies.inviteLinks.receive(opened)
        let game = try #require(try await dependencies.eventRepository.events(in: .upcoming, near: nil)
            .first { !$0.participates && !$0.isFull })
        await dependencies.makeEventDetailViewModel(for: game) { _ in }.join()
        dependencies.premium.moments.noteJoinedGame(game.id)
        // Last: an opened link lowers whatever sheet stands over the shell.
        dependencies.reviewPrompt.presented = booking
        return booking.id
    }

    /// Each store by name, and whether it holds something of an account right now.
    func stores(of traces: Traces, in dependencies: AppDependencies) -> [(name: String, holds: Bool)] {
        let lists = dependencies.lists
        let (coaches, groups, premium) = (dependencies.coaches, dependencies.groups, dependencies.premium)
        let snapshots = (try? FileManager.default.contentsOfDirectory(atPath: snapshotFolder.diskPath)) ?? []
        return [
            ("chat cache", !dependencies.chatHistory.cachedGroupIDs.isEmpty),
            ("unread marks", !dependencies.unreadCenter.unreadGroupIDs.isEmpty),
            ("unsent bubbles", !dependencies.outbox.messages(in: traces.room).isEmpty),
            ("Explore's events", !lists.exploreEvents.events.isEmpty || lists.exploreEvents.hasLoaded),
            ("Home's events", !lists.homeEvents.events.isEmpty || lists.homeEvents.hasLoaded),
            ("Find's coaches", !lists.coaches.coaches.isEmpty),
            ("Mine", !dependencies.myGroups.groups.isEmpty),
            ("held invite link", groups.heldInviteLinks.link(of: traces.chat) != nil),
            ("opened invite link", dependencies.inviteLinks.pending != nil),
            ("inbox", !dependencies.inbox.items.isEmpty),
            ("profile", dependencies.profile.profile != nil),
            ("account", dependencies.me.account != nil),
            ("block list", !dependencies.blocks.blockedUserIDs.isEmpty),
            ("bookings", !dependencies.myBookings.bookings.isEmpty || dependencies.myBookings.hasLoaded),
            ("own coach", dependencies.myCoach.isCoach || dependencies.myCoach.hasLoaded),
            ("packs", !dependencies.myPacks.packs(as: .booker).isEmpty || dependencies.myPacks.hasLoaded(as: .booker)),
            ("coach's answers", coaches.coachAnswers.answer(to: traces.booking, after: 0) != nil),
            ("coach cache", coaches.cache.coach(id: MockCoachFixtures.martaID) != nil),
            ("review sheet", dependencies.reviewPrompt.presented != nil),
            ("coach's photos", !dependencies.coachPhotos.pending.isEmpty),
            ("Premium", premium.store.state != nil),
            ("Premium's Home card", premium.moments.card != nil),
            ("welcome offer", premium.welcome.isDue),
            ("interests page", dependencies.interestsPrompt.coversShell),
            ("tournament's page", groups.tournamentDetails.detail(id: MockTournamentFixtures.tableTennisID) != nil),
            ("device registration", dependencies.pushCoordinator.registered != nil),
            ("list snapshots on disk", !snapshots.isEmpty)
        ]
    }

    /// The stores that still hold something of an account; none once its session has ended.
    func leftovers(of traces: Traces, in dependencies: AppDependencies) -> [String] {
        stores(of: traces, in: dependencies).filter(\.holds).map(\.name)
    }

    /// The account's choices that are the device's and stay for whoever signs in next, by the app's design: a
    /// guest has them too. Checked here so that a change to any of them is a decision, not an accident.
    func expectTheDevicesChoicesStay(in dependencies: AppDependencies, sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(!dependencies.notificationPreferences.isEnabled(.eventReminder),
                "a mute is the device's, like the permission it refines",
                sourceLocation: sourceLocation)
    }
}
