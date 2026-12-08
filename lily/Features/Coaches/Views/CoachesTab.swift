import SwiftUI

/// The Coaches tab. Its root is the one `NavigationStack` bound to `AppNavigation.coachesPath`: a coach's page and
/// what it opens are pushed there by value, and the root fades the tab bar away with them. The stack knows the group
/// and event screens too, since a coach's chat is pushed here and a chat leads on to profiles, groups and games.
struct CoachesTab: View {
    let dependencies: AppDependencies

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        NavigationStack(path: $navigation.coachesPath) {
            CoachesView(dependencies: dependencies)
                .coachDestinations(dependencies: dependencies)
                .groupDestinations(dependencies: dependencies)
                .navigationDestination(for: SportEvent.self) { event in
                    EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for: event) { _ in
                        dependencies.eventChanges.recordChange()
                    }, dependencies: dependencies)
                }
        }
        .animatesTabBar(depth: navigation.coachesPath.count)
        // A landing that left pages behind gets a new stack, whose root comes up at rest under a large title;
        // the bar's fade goes with it, since a bar hidden by the old stack stays hidden under a fade that is kept.
        .id(navigation.coachesStack)
    }
}

#Preview {
    CoachesTab(dependencies: .makeMock())
}
