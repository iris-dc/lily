import SwiftUI

/// The Coaches root: one pane at a time behind a segmented picker in Home's style, which is drawn only while the
/// caller is offered more than one pane; a pane's title carries the number of things that wait on it for the
/// caller's answer (`CoachPaneCounts`): on My sessions the new times their coaches proposed, on Coaching the
/// requests, the new times clients proposed and the packs asked of the coach. The titles are drawn against the
/// minute it is, the clock the Coaching pane is drawn on, so a title's number goes with the row it counted. Find
/// draws the app-lifetime list of `ShellLists`, My sessions the bookings store and Coaching, which only a coach
/// is offered, the dashboard and the packs this root keeps, so the tab keeps its content. Two tasks keep it
/// fresh: the caller's bookings and own coach whenever the caller or anything of coaches changed (and with them
/// a coach's bookings, quietly, and the packs asked of the coach, for the Coaching pane's title, while that pane
/// is not the one on screen), and Find's list only while Find is the pane on screen, so a booking made or
/// answered on another pane costs no read of a list nobody is looking at. The caller's task also runs each
/// time the app comes back to the root: a request that arrived while the app was away reaches it by no notice,
/// and the stores read only what is stale by their own rules. The titles' numbers are read off
/// those lists; nothing more is asked for them. Find draws the way into coaching where the tab's door places it
/// (`CoachDoor`); the flow and the sign-in sheet behind it are the tab's to present, since a landing makes this
/// root again.
struct CoachesView: View {
    let dependencies: AppDependencies
    /// The ways into coaching, owned by the tab: where the door stands on Find, and what a tap on it comes to.
    let door: CoachDoor
    /// The Coaching pane's model, kept here so the pane keeps its list across a change of pane, pull-to-refresh
    /// can reach it and the pane's title can count what waits on it.
    @State private var coaching: CoachingDashboardViewModel
    /// The Coaching pane's packs, kept here for the same reasons: a write that is out outlives a change of pane.
    @State private var coachingPacks: CoachingPacksViewModel
    /// Find's filter form: the toolbar's button and the section that says the filter is on both show it, and
    /// it goes with the pane.
    @State private var filterForm = FindFilterForm()
    @Environment(\.scenePhase) private var scenePhase

    init(dependencies: AppDependencies, door: CoachDoor) {
        self.dependencies = dependencies
        self.door = door
        _coaching = State(initialValue: dependencies.makeCoachingDashboardViewModel())
        _coachingPacks = State(initialValue: dependencies.makeCoachingPacksViewModel())
    }

    private var coaches: CoachListViewModel { dependencies.lists.coaches }
    private var segments: [CoachesSegment] { CoachesSegment.offered(isCoach: dependencies.myCoach.isCoach) }
    /// What waits on each pane, for its title.
    private var counts: CoachPaneCounts { dependencies.makeCoachPaneCounts(coaching: coaching) }

    /// What one run of the caller's loads is for; a new caller, a change to anything of coaches or the app
    /// coming back to the root starts another.
    private struct CallerKey: Hashable {
        let userID: String?
        let version: Int
        let isActive: Bool
    }

    /// What one run of the list's load is for: Find coming on screen, a change to anything of coaches while it
    /// is, or another sport in the filter.
    private struct ListKey: Hashable {
        let showsFind: Bool
        let version: Int
        let sport: EventType?
    }

    private var callerKey: CallerKey {
        CallerKey(userID: dependencies.sessionController.state.user?.id,
                  version: dependencies.coachChanges.version,
                  isActive: scenePhase == .active)
    }

    private var listKey: ListKey {
        ListKey(showsFind: dependencies.navigation.coachesSegment == .find,
                version: dependencies.coachChanges.version,
                sport: coaches.filter.sport)
    }

    var body: some View {
        @Bindable var navigation = dependencies.navigation
        let callerKey = callerKey
        return ContentScreen {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                    if segments.count > 1 {
                        // On the Coaching pane's clock: a request whose start passes leaves the title at the
                        // minute it leaves the pane.
                        TimelineView(.everyMinute) { timeline in
                            CoachPanePicker(segments: segments,
                                            counts: counts,
                                            selection: $navigation.coachesSegment,
                                            moment: timeline.date)
                        }
                    }
                    pane(navigation.coachesSegment)
                        .segmentFade(on: navigation.coachesSegment)
                }
                .padding(.top, DesignTokens.Spacing.sm)
                // What `cardsSettle` counts under a pane's column: the two read one token.
                .padding(.bottom, DesignTokens.Layout.paneFoot)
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
                    CoachFilterButton(viewModel: coaches,
                                      errorCenter: dependencies.errorCenter,
                                      isPresented: $filterForm.isPresented)
                }
            }
        }
        // The form's presenter stands on Find alone: with another pane on screen none is left up, or pending.
        // So does what the Coaching pane presents on that pane alone.
        .onChange(of: navigation.coachesSegment) { _, pane in
            filterForm.paneChanged(to: pane)
            if pane != .coaching { coaching.paneLeft() }
        }
        // A landing shows the root anew, whatever pane it names: what a pane presented does not stand over it.
        .onChange(of: navigation.coachesLanding) { coaching.paneLeft() }
        // A segment that is no longer offered (a sign-out while on it) must not leave the root without a pane.
        .onChange(of: segments) { _, segments in
            if !segments.contains(navigation.coachesSegment) { navigation.coachesSegment = .find }
        }
        .task(id: listKey) { await loadListIfStale() }
        .task(id: callerKey) {
            guard callerKey.isActive else { return }
            await loadCallerIfStale()
        }
    }

    @ViewBuilder
    private func pane(_ segment: CoachesSegment) -> some View {
        switch segment {
        case .find:
            CoachFindView(viewModel: coaches,
                          door: door.placement,
                          onBecomeCoach: door.open,
                          onNotNow: door.putCardAway,
                          onOpenFilter: { filterForm.isPresented = true })
                .environment(\.filterFormIsUp, filterForm.isPresented)
        case .mySessions: MySessionsView(dependencies: dependencies)
        case .coaching: CoachingDashboardView(viewModel: coaching, packs: coachingPacks, dependencies: dependencies)
        }
    }

    /// Pull-to-refresh reloads the visible pane alone. A pane that reads more than one list refreshes them as
    /// one, so a refresh that failed is told once.
    private func refresh(_ segment: CoachesSegment) async {
        switch segment {
        case .find: await coaches.load()
        case .mySessions: await dependencies.refreshMySessions()
        // With the pane's lists, the own coach: its rating stands in the week's line.
        case .coaching: await dependencies.makeCoachingPaneReads(coaching: coaching, packs: coachingPacks).refresh()
        }
    }

    /// The list is anyone's and loads at once, the position first, while Find is the pane on screen.
    private func loadListIfStale() async {
        guard dependencies.navigation.coachesSegment == .find else { return }
        await coaches.loadIfStaleNearTheUser()
    }

    /// The caller's bookings and own coach are theirs alone, so they wait for the pool to confirm the cached user;
    /// a guest's are cleared without a request. The bookings are also what My sessions' title counts. A coach's
    /// bookings are read with them while another pane shows, for the Coaching pane's title, and quietly: a
    /// failure there is no news about a pane nobody is looking at. The packs asked of the coach are read beside
    /// them, by their store's rules and as quietly. On screen the pane reads both itself, and tells.
    private func loadCallerIfStale() async {
        await dependencies.sessionController.restore()
        guard !Task.isCancelled else { return }
        let (myBookings, myCoach) = (dependencies.myBookings, dependencies.myCoach)
        async let bookings: Void = myBookings.loadIfStale()
        async let ownCoach: Void = myCoach.loadIfStale()
        _ = await (bookings, ownCoach)
        guard !Task.isCancelled, myCoach.isCoach, dependencies.navigation.coachesSegment != .coaching else { return }
        let (coaching, packs) = (coaching, dependencies.myPacks)
        async let list: Void = coaching.preload()
        async let asked: Void = packs.loadIfStale(as: .coach, quietly: true)
        _ = await (list, asked)
    }
}

/// The panes' picker, each title with the number that waits on its pane at `moment`. The titles are worded in
/// this view's body, so the lists the numbers are read off are observed where they are read.
private struct CoachPanePicker: View {
    let segments: [CoachesSegment]
    let counts: CoachPaneCounts
    @Binding var selection: CoachesSegment
    /// The minute the titles count at.
    let moment: Date

    var body: some View {
        let titles = Dictionary(uniqueKeysWithValues: segments.map { ($0, counts.title(of: $0, at: moment)) })
        Picker(AppBranding.Home.segmentPicker, selection: $selection) {
            ForEach(segments, id: \.self) { segment in
                Text(titles[segment] ?? segment.title).tag(segment)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachesSegment)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        CoachesView(dependencies: dependencies, door: dependencies.makeCoachDoor())
    }
}
