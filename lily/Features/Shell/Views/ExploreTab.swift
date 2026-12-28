import SwiftUI

/// The Explore tab: the upcoming games as a list or a map, with the public groups and tournaments to discover in
/// carousels above the list, both narrowed by the sports and the radius of the screen's filter. The list and the
/// carousels draw the app-lifetime view models of `ShellLists`, which `ShellSync` loads right after launch, so the
/// tab's first frame has content (the last run's snapshot at the least); the appearance tasks here keep them fresh:
/// Discover searches again after a group changed anywhere (a join, a leave, a create), the tournaments reload on a
/// tournament change, and both carousels ask for the position, since the backend orders what they show by distance
/// and the tiles show it. The carousels keep a failure to themselves because the list reports its own.
struct ExploreTab: View {
    let dependencies: AppDependencies

    private var events: EventListViewModel { dependencies.lists.exploreEvents }
    private var discover: DiscoverGroupsViewModel { dependencies.lists.discover }
    private var tournaments: TournamentListViewModel { dependencies.lists.exploreTournaments }

    /// The filter is the screen's: its sports and radius narrow the carousels as they narrow the games.
    private var shownGroups: [SportGroup] { events.narrowed(discover.groups) }
    private var shownTournaments: [Tournament] { events.narrowed(tournaments.visibleTournaments) }

    private var showsGroups: Bool { AppConfig.FeatureFlags.groups && !shownGroups.isEmpty }
    private var showsTournaments: Bool { AppConfig.FeatureFlags.tournaments && !shownTournaments.isEmpty }

    @ViewBuilder
    private func carousels() -> some View {
        if AppConfig.FeatureFlags.groups {
            GroupCarousel(viewModel: discover, groups: shownGroups)
        }
        if AppConfig.FeatureFlags.tournaments {
            TournamentCarousel(tournaments: shownTournaments)
        }
    }

    private func refreshCarousels() async {
        if AppConfig.FeatureFlags.groups { await discover.search() }
        if AppConfig.FeatureFlags.tournaments { await tournaments.load() }
    }

    var body: some View {
        EventListView(listTitle: showsGroups || showsTournaments ? AppBranding.Events.eventsSection : nil,
                      viewModel: events,
                      dependencies: dependencies,
                      refreshHeader: refreshCarousels,
                      header: carousels)
        .task(id: dependencies.groupChanges.version) {
            if AppConfig.FeatureFlags.groups { await discover.loadIfStaleNearTheUser() }
        }
        .task(id: dependencies.tournamentChanges.version) {
            if AppConfig.FeatureFlags.tournaments { await tournaments.loadIfStaleNearTheUser() }
        }
    }
}

#if DEBUG
#Preview {
    ExploreTab(dependencies: .makeMock())
}
#endif
