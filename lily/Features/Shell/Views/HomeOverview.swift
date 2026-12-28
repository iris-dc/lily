import SwiftUI

/// The signed-in Home content: a segmented picker (Events | Tournaments | Groups) under the title showing one of the
/// caller's lists at a time, a prominent full-width create button at the top of every segment seeding the wizard with
/// the segment's kind, the caller's next session with a coach on every segment while there is one at the minute the
/// screen names, a subtle count line over the list, and pull-to-refresh reloading the visible segment alone. An empty
/// segment keeps the create button and shows a friendly hint.
struct HomeOverview: View {
    let groups: MyGroupsStore
    let events: EventListViewModel
    let tournaments: TournamentListViewModel
    let dependencies: AppDependencies
    /// The minute the screen's timeline is at: the one clock the next session's card is judged by.
    let moment: Date
    /// The create button's choice, handed up so the screen decides how the wizard is presented.
    let onCreate: (CreationKind) -> Void
    @State private var segment: HomeSegment = .events
    @State private var nextSession: HomeNextSessionViewModel
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Home

    init(groups: MyGroupsStore,
         events: EventListViewModel,
         tournaments: TournamentListViewModel,
         dependencies: AppDependencies,
         moment: Date,
         onCreate: @escaping (CreationKind) -> Void) {
        self.groups = groups
        self.events = events
        self.tournaments = tournaments
        self.dependencies = dependencies
        self.moment = moment
        self.onCreate = onCreate
        _nextSession = State(initialValue: dependencies.makeHomeNextSessionViewModel())
    }

    var body: some View {
        let session = nextSession.booking(at: moment)
        ScrollView {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                picker
                // Clear air under the picker: a tap meant for a segment must never land on the button, nor the reverse.
                createButton
                    .padding(.top, DesignTokens.Spacing.xl)
                if let session {
                    HomeNextSession(booking: session, moment: moment, viewModel: nextSession)
                }
                if let card = dependencies.premium.moments.card {
                    PremiumHomeCardView(card: card,
                                        onOpen: { openPremium(from: card) },
                                        onClose: { dependencies.premium.moments.close(card) })
                        .transition(.opacity)
                }
                segmentContent
                    .segmentFade(on: segment)
            }
            .padding(.top, DesignTokens.Spacing.sm)
            .padding(.bottom, DesignTokens.Spacing.xxl)
            // A segment switch is not the user's own drag, so the move is judged by the motion preference.
            .animation(motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil, value: segment)
            // The next session's card comes, goes or gives way to the one after it, and the list makes room.
            .animation(motion.allowsMovement ? .arrival : nil, value: session?.id)
            // Premium's card comes with the caller's state and goes when it is closed.
            .animation(motion.allowsMovement ? .arrival : nil, value: dependencies.premium.moments.card)
        }
        .refreshable { await refreshVisible() }
    }

    /// The card's offer: the card has said its piece, so it goes as the offer comes up.
    private func openPremium(from card: PremiumHomeCard) {
        dependencies.premium.moments.close(card)
        let offer: PremiumOffer = switch card {
        case .milestone: .milestone
        case .lapsed: .lapsed
        }
        Task { await dependencies.navigation.offerPremium(offer) }
    }

    private var picker: some View {
        Picker(Copy.segmentPicker, selection: $segment) {
            ForEach(HomeSegment.offered(), id: \.self) { segment in
                Text(segment.title).tag(segment)
            }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier(AccessibilityIdentifiers.homeSegment)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }

    /// The label reads as ink and the accent stays on the plus, the mark beside it, as everywhere below headline size.
    private var createButton: some View {
        Button {
            onCreate(segment.creationKind)
        } label: {
            Label {
                Text(segment.createTitle)
            } icon: {
                Image(systemName: DesignTokens.Symbols.create)
                    .foregroundStyle(Color.lilyAccent)
            }
        }
        .lilyGlassButton(labelColor: .lilyInk)
        .accessibilityIdentifier(AccessibilityIdentifiers.homeCreate)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }

    @ViewBuilder private var segmentContent: some View {
        switch segment {
        case .events:
            slot(state: events.listState, count: events.totalCount) {
                // The caller's games come a page at a time: the last card showing asks for the next page. The
                // list is told every time, so an ask it cannot make yet is made when it can.
                EventCardList(events: events.visibleEvents, distance: events.distanceText, onReachEnd: {
                    Task { await events.loadMore() }
                })
            }
        case .tournaments:
            slot(state: tournaments.listState, count: tournaments.visibleTournaments.count) {
                TournamentCardList(tournaments: tournaments.visibleTournaments, distance: tournaments.distanceText)
            }
        case .groups:
            slot(state: groups.listState, count: groups.communities.count) {
                groupsList
            }
        }
    }

    /// A row (a tile in the regular-width grid) opens the group's detail, the place to manage a membership.
    @ViewBuilder private var groupsList: some View {
        if sizeClass == .regular {
            GroupTileGrid(groups: groups.communities, distance: groupDistance)
        } else {
            GroupRowList(groups: groups.communities) { dependencies.navigation.open(group: $0) }
        }
    }

    /// The tiles take the position the events list loads (`HomeView.loadIfStale` asks for it).
    private func groupDistance(_ group: SportGroup) -> String? {
        group.distance(from: events.userLocation)?.roadText()
    }

    /// One segment's pane under the create button: the list with its count line, or the segment's own state. What
    /// a load brings fades into the pane, as does the hint once the last row left. A list that is not read to its
    /// end has no total to name (`count` is `nil`): the line keeps its room, so the rows under it do not move when
    /// the number goes or comes, and says nothing.
    private func slot(state: ListState, count: Int?, @ViewBuilder content: () -> some View) -> some View {
        Group {
            switch state {
            case .content:
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    Text(segment.countLine(count ?? 0))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .readableColumn()
                        .opacity(count == nil ? 0 : 1)
                        .accessibilityHidden(count == nil)
                    content()
                }
            case .loading:
                LoadingSpace()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.xxl)
            case .failed:
                note(segment.failedMessage)
            case .empty:
                EmptyStateView(symbolName: segment.symbolName, title: segment.emptyTitle, message: segment.emptyMessage)
                    .readableColumn()
                    .padding(.top, DesignTokens.Spacing.xl)
            }
        }
        .arrivalFade(on: state)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .padding(.top, DesignTokens.Spacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableColumn()
    }

    /// Pull-to-refresh reloads the visible segment alone.
    private func refreshVisible() async {
        switch segment {
        case .events: await events.load()
        case .tournaments: await tournaments.load()
        case .groups: await groups.reload()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            HomeOverview(groups: dependencies.myGroups,
                         events: dependencies.lists.homeEvents,
                         tournaments: dependencies.lists.homeTournaments,
                         dependencies: dependencies,
                         moment: .now,
                         onCreate: { _ in })
        }
    }
}
#endif
