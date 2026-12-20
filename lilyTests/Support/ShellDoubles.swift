import Foundation
@testable import lily

extension ShellSync {
    /// The sync over the harnesses' stores and coordinators, with the tabs' lists over the realtime harness' fakes
    /// (`events`, `tournaments`, `groups`), so a run's Explore loads are observable there. Without `interests` the
    /// account has answered what it is into, so no page holds the run's permission offer back. Without `coaching` the
    /// caller's bookings and own coach are spies nobody reads; without `premium` the build has none.
    @MainActor
    static func make(session: SessionController,
                     realtime: RealtimeHarness,
                     push: PushHarness,
                     interests: InterestsPrompt? = nil,
                     coaching: ShellSync.Coaching? = nil,
                     premium: ShellSync.Premium? = nil) -> ShellSync {
        let answered = FakeProfileRepository()
        answered.profileResult = .success(.fixture(interests: []))
        let interests = interests
            ?? InterestsPrompt.make(profiles: answered, identity: realtime.identity, logger: realtime.logger)
        // As the root wires it: a tapped notification joins the session's own check.
        push.confirmSession = { await session.restore() }
        return ShellSync(session: session,
                         me: realtime.me,
                         realtime: realtime.controller,
                         myGroups: realtime.store,
                         inbox: realtime.inbox,
                         blocks: realtime.blocks,
                         push: push.coordinator,
                         lists: ShellLists.make(realtime: realtime),
                         interests: interests,
                         coaching: coaching ?? Coaching(bookings: SpyBookingsStore(), coach: SpyCoachProfileStore()),
                         premium: premium)
    }
}

extension ShellLists {
    /// Home's and Explore's lists over the realtime harness' fakes.
    @MainActor
    static func make(realtime: RealtimeHarness) -> ShellLists {
        ShellLists(homeEvents: makeEvents(scope: .joined, realtime: realtime),
                   homeTournaments: makeTournaments(scope: .mine, realtime: realtime),
                   exploreEvents: makeEvents(scope: .upcoming, realtime: realtime),
                   discover: DiscoverGroupsViewModel(changes: realtime.changes,
                                                     repository: realtime.groups,
                                                     identity: realtime.identity,
                                                     locationService: MockLocationService(),
                                                     errorCenter: realtime.errorCenter,
                                                     recorder: realtime.recorder,
                                                     logger: realtime.logger),
                   exploreTournaments: makeTournaments(scope: .upcoming, realtime: realtime),
                   coaches: CoachListHarness(identity: realtime.identity).makeViewModel())
    }

    @MainActor
    private static func makeEvents(scope: EventScope, realtime: RealtimeHarness) -> EventListViewModel {
        makeEventListViewModel(scope: scope, repository: realtime.events, identity: realtime.identity)
    }

    @MainActor
    private static func makeTournaments(scope: TournamentScope, realtime: RealtimeHarness) -> TournamentListViewModel {
        TournamentListViewModel(scope: scope,
                                repository: realtime.tournaments,
                                identity: realtime.identity,
                                locationService: MockLocationService(),
                                changes: realtime.tournamentChanges,
                                errorCenter: realtime.errorCenter,
                                logger: realtime.logger)
    }
}
