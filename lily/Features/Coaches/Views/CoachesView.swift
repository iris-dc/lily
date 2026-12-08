import SwiftUI

/// What the Coaches root presents over itself: the become-a-coach flow, or the sign-in sheet a guest gets instead.
enum CoachesSheet: String, Identifiable, WizardPresentable {
    case wizard
    case signIn

    var id: String { rawValue }
    var isWizard: Bool { self == .wizard }
}

/// The Coaches root: one pane at a time behind a segmented picker in Home's style, which is drawn only while the
/// caller is offered more than one pane. Find draws the app-lifetime list of `ShellLists`, My sessions the
/// bookings store and Coaching, which only a coach is offered, the dashboard this root keeps, so the tab keeps its
/// content. Two tasks keep it fresh: the caller's bookings and own coach whenever the caller or anything of
/// coaches changed, and Find's list only while Find is the pane on screen, so a booking made or answered on
/// another pane costs no read of a list nobody is looking at. The way into coaching under Find's list opens the
/// become-a-coach flow here (a full-screen cover on a compact width, a form sheet elsewhere).
struct CoachesView: View {
    let dependencies: AppDependencies
    /// The Coaching pane's model, kept here so the pane keeps its list across a change of pane and
    /// pull-to-refresh can reach it.
    @State private var coaching: CoachingDashboardViewModel
    /// The flow behind "Coach on iskra", made once per presentation and owned above both presenters, so a
    /// width-class change mid-flow re-hosts the same flow.
    @State private var wizardModel: CoachWizardModel?
    @State private var presentedSheet: CoachesSheet?

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _coaching = State(initialValue: dependencies.makeCoachingDashboardViewModel())
    }

    private var coaches: CoachListViewModel { dependencies.lists.coaches }
    private var segments: [CoachesSegment] { CoachesSegment.offered(isCoach: dependencies.myCoach.isCoach) }
    /// The card under Find's list: for a guest, and for a caller the backend answered is no coach.
    private var offersCoaching: Bool {
        dependencies.myCoach.offersBecomingCoach(signedIn: dependencies.sessionController.state.isSignedIn)
    }

    /// What one run of the caller's loads is for; a new caller or a change to anything of coaches starts another.
    private struct CallerKey: Hashable {
        let userID: String?
        let version: Int
    }

    /// What one run of the list's load is for: Find coming on screen, a change to anything of coaches while it
    /// is, or another sport in the filter.
    private struct ListKey: Hashable {
        let showsFind: Bool
        let version: Int
        let sport: EventType?
    }

    private var callerKey: CallerKey {
        CallerKey(userID: dependencies.sessionController.state.user?.id, version: dependencies.coachChanges.version)
    }

    private var listKey: ListKey {
        ListKey(showsFind: dependencies.navigation.coachesSegment == .find,
                version: dependencies.coachChanges.version,
                sport: coaches.filter.sport)
    }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        // Read here, not in the presenter's closure: the body must run again when the flow's model is set, or the
        // cover is built from the closure of a body that never saw it.
        let wizardModel = wizardModel
        ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    if segments.count > 1 {
                        picker(selection: $navigation.coachesSegment)
                    }
                    pane(navigation.coachesSegment)
                        .segmentFade(on: navigation.coachesSegment)
                }
                .padding(.top, DesignTokens.Spacing.sm)
                .padding(.bottom, DesignTokens.Spacing.xxl)
            }
            .scrollDismissesKeyboard(.immediately)
            .refreshable { await refresh(navigation.coachesSegment) }
            .onScrollPhaseChange { _, phase in
                if phase == .interacting { navigation.letTabBarMinimize() }
            }
            // A landing asked for from elsewhere (a request just sent) is a new scroll view: the panes share
            // this one, and the pane landed on would otherwise open as far down as the one before was left.
            .id(navigation.coachesLanding)
        }
        .navigationTitle(AppTab.coaches.title)
        .toolbar {
            ProfileCornerButton(dependencies: dependencies)
            if navigation.coachesSegment == .find {
                ToolbarItem(placement: .topBarTrailing) {
                    CoachFilterButton(viewModel: coaches, errorCenter: dependencies.errorCenter)
                }
            }
        }
        // A segment that is no longer offered (a sign-out while on it) must not leave the root without a pane.
        .onChange(of: segments) { _, segments in
            if !segments.contains(navigation.coachesSegment) { navigation.coachesSegment = .find }
        }
        .task(id: listKey) { await loadListIfStale() }
        .task(id: callerKey) { await loadCallerIfStale() }
        .wizardPresenter(item: $presentedSheet,
                         onDismissed: wizardDismissed,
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
    }

    /// The way into coaching: the paged flow for someone signed in, the sign-in sheet for a guest.
    private func becomeCoach() {
        guard dependencies.sessionController.state.isSignedIn else {
            dependencies.logger.info(.auth, "Sign-in asked for to become a coach")
            presentedSheet = .signIn
            return
        }
        // The card was drawn before the caller's coach answered: a coach goes to the pane they have, not the flow.
        guard !dependencies.myCoach.isCoach else {
            dependencies.navigation.coachesSegment = .coaching
            return
        }
        wizardModel = dependencies.makeCoachWizardModel()
        presentedSheet = .wizard
    }

    /// A real dismissal is where the flow's close is booked: the abandoned log, once and never after a save.
    private func wizardDismissed() {
        wizardModel?.noteClosed()
        wizardModel = nil
    }

    private func picker(selection: Binding<CoachesSegment>) -> some View {
        Picker(AppBranding.Home.segmentPicker, selection: selection) {
            ForEach(segments, id: \.self) { segment in
                Text(segment.title).tag(segment)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachesSegment)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }

    @ViewBuilder
    private func pane(_ segment: CoachesSegment) -> some View {
        switch segment {
        case .find: CoachFindView(viewModel: coaches, offersCoaching: offersCoaching, onBecomeCoach: becomeCoach)
        case .mySessions: MySessionsView(dependencies: dependencies)
        case .coaching: CoachingDashboardView(viewModel: coaching, dependencies: dependencies)
        }
    }

    /// Pull-to-refresh reloads the visible pane alone.
    private func refresh(_ segment: CoachesSegment) async {
        switch segment {
        case .find: await coaches.load()
        case .mySessions: await dependencies.myBookings.reload()
        case .coaching:
            // The rating in the stats line is the own coach's.
            let (coaching, myCoach) = (coaching, dependencies.myCoach)
            async let list: Void = coaching.reload()
            async let ownCoach: Void = myCoach.reload()
            _ = await (list, ownCoach)
        }
    }

    /// The list is anyone's and loads at once, the position first, while Find is the pane on screen.
    private func loadListIfStale() async {
        guard dependencies.navigation.coachesSegment == .find else { return }
        await coaches.loadIfStaleNearTheUser()
    }

    /// The caller's bookings and own coach are theirs alone, so they wait for the pool to confirm the cached user;
    /// a guest's are cleared without a request.
    private func loadCallerIfStale() async {
        await dependencies.sessionController.restore()
        guard !Task.isCancelled else { return }
        let (myBookings, myCoach) = (dependencies.myBookings, dependencies.myCoach)
        async let bookings: Void = myBookings.loadIfStale()
        async let ownCoach: Void = myCoach.loadIfStale()
        _ = await (bookings, ownCoach)
    }
}

#Preview {
    NavigationStack {
        CoachesView(dependencies: .makeMock())
    }
}
