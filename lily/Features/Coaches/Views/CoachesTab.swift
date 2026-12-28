import SwiftUI

/// The Coaches tab. Its root is the one `NavigationStack` bound to `AppNavigation.coachesPath`: a coach's page and
/// what it opens are pushed there by value, and the root fades the tab bar away with them. The stack knows the group
/// and event screens too, since a coach's chat is pushed here and a chat leads on to profiles, groups and games.
/// The ways into coaching (`CoachDoor`: Find's card or row, and an ask made on the profile) are the tab's, not the
/// root's: the door, the become-a-coach flow it opens (a full-screen cover on a compact width, a form sheet
/// elsewhere) and the sign-in sheet a guest gets first stand outside the stack's identity, so a landing that
/// replaces the stack under the flow leaves the flow up. So do the sheet of a session request and "Get a pack"
/// (`RequestSheetHost`), which a page of the stack raises: a request that went through leads the caller on
/// under its sheet, and the sheet then leaves over My sessions.
struct CoachesTab: View {
    let dependencies: AppDependencies
    /// The ways into coaching and the flow behind them, owned above the stack's identity and above both
    /// presenters, so neither a new stack nor a width-class change mid-flow makes another flow.
    @State private var door: CoachDoor

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _door = State(initialValue: dependencies.makeCoachDoor())
    }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        @Bindable var door = door
        // Read here, not in the presenter's closure: the body must run again when the flow's model is set, or the
        // cover is built from the closure of a body that never saw it.
        let wizardModel = door.wizard
        NavigationStack(path: $navigation.coachesPath) {
            CoachesView(dependencies: dependencies, door: door)
                .coachDestinations(dependencies: dependencies)
                .groupDestinations(dependencies: dependencies)
                .navigationDestination(for: SportEvent.self) { event in
                    EventDetailView(viewModel: dependencies.makeEventDetailViewModel(for: event) { _ in
                        dependencies.eventChanges.recordChange()
                    }, dependencies: dependencies)
                }
        }
        .animatesTabBar(depth: navigation.coachesPath.count)
        .pushesByValue(onto: $navigation.coachesPath)
        // A landing that left pages behind gets a new stack, whose root comes up at rest under a large title;
        // the bar's fade goes with it, since a bar hidden by the old stack stays hidden under a fade that is kept.
        .id(navigation.coachesStack)
        // The caller's answer to Find's card is read from the device here, before an ask is settled by who the
        // caller now is and by what the backend said of them. The card stood where it stands all along, so
        // what the device kept is no arrival for Find to animate.
        .onChange(of: door.occasion, initial: true) {
            withoutAnimation { door.recall() }
            door.settle()
        }
        .wizardPresenter(item: $door.sheet,
                         onDismissed: door.sheetDismissed,
                         wizard: {
                             if let wizardModel {
                                 CoachWizardView(model: wizardModel, errorCenter: dependencies.errorCenter)
                             }
                         },
                         sheetContent: { _ in
                             SignInSheet(session: dependencies.sessionController,
                                         errorCenter: dependencies.errorCenter,
                                         language: dependencies.language.language)
                         })
        .requestSheet(of: dependencies.requestSheet) { standing in
            CoachRequestSheet(host: dependencies.requestSheet, standing: standing, errorCenter: dependencies.errorCenter)
        }
        .requestSheet(of: dependencies.packSheet) { request in
            PackRequestSheet(host: dependencies.packSheet, viewModel: request, errorCenter: dependencies.errorCenter)
        }
    }
}

#if DEBUG
#Preview {
    CoachesTab(dependencies: .makeMock())
}
#endif
