import SwiftUI

/// Find: the way into coaching oneself as a card that stands first, until the caller puts it away; then the search
/// field, the filter's section while it narrows the list, the coach cards, each opening its coach's page, and last
/// the quiet way into coaching for a caller who put the card away. A coach is offered neither. The list's states
/// stand under the field and one fades into the next; the door, card or row, stands only with the coaches or
/// where there are none yet. Scrolling and pull-to-refresh are the root's.
struct CoachFindView: View {
    @Bindable var viewModel: CoachListViewModel
    /// How the way into coaching is offered: not to a coach, and not before the backend said the caller is none.
    let door: CoachDoorPlacement
    /// Opens the way into coaching: the flow, or the sign-in sheet for a guest.
    let onBecomeCoach: () -> Void
    /// The card's "Not now".
    let onNotNow: () -> Void
    /// Shows the filter's form, as the toolbar's button does: what the section that says the filter is on opens.
    let onOpenFilter: () -> Void
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Coaches.Find

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            if showsCard {
                CoachDoorCard(onStart: onBecomeCoach, onNotNow: onNotNow)
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .readableColumn()
            }
            TypeSearchField(query: $viewModel.query,
                            identifier: AccessibilityIdentifiers.coachesSearch,
                            prompt: Copy.searchPrompt)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .readableColumn()
            if let line = viewModel.filterLine {
                ActiveFilterSection(text: line, onOpen: onOpenFilter, onReset: viewModel.clearFilter)
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .readableColumn()
                    .transition(.opacity)
            }
            content
                .arrivalFade(on: viewModel.state)
        }
        // The card comes and goes over the field: the field and the list move for it, never jump.
        .animation(motion.allowsMovement ? .arrival : nil, value: showsCard)
        // So does the filter's section, which its Reset has taken away before the list closes over its place.
        .animation(motion.allowsMovement ? .arrival : nil, value: viewModel.filterLine != nil)
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .list:
            withBecomeCoach { cards }
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        case .failed:
            state(.loadFailed(title: Self.failure.title, message: Self.failure.body))
        case .empty:
            withBecomeCoach {
                state(EmptyStateView(symbolName: DesignTokens.Symbols.coaches,
                                     title: Copy.emptyTitle,
                                     message: Copy.emptyMessage))
            }
        case .nothingMatches:
            state(EmptyStateView(symbolName: DesignTokens.Symbols.filter,
                                 title: Copy.nothingMatchesTitle,
                                 message: Copy.nothingMatchesMessage,
                                 actionTitle: Copy.showAll,
                                 action: viewModel.showEverything))
        }
    }

    /// The list route's fallback copy, whatever cause the popup named: it says how to try again here.
    private static var failure: ErrorMessage { ErrorMessageMapper.message(for: .coachesUnavailable) }

    /// The card stands in the states the quiet row stands in: with the coaches, or where there are none yet.
    private var showsCard: Bool {
        guard door == .card else { return false }
        return switch viewModel.state {
        case .list, .empty: true
        case .loading, .failed, .nothingMatches: false
        }
    }

    /// One column on a compact width, as many as fit on a regular one.
    private var cards: some View {
        AdaptiveCardGrid(data: viewModel.visibleCoaches) { coach in
            NavigationLink(value: CoachDestination(coach: coach)) {
                CoachCard(coach: coach, distance: viewModel.distanceText(for: coach))
            }
            .buttonStyle(.plain)
            .lilyHoverable()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachRow(coach.id))
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
    }

    /// What a state shows with the quiet way into coaching under it, at the spacing the screen's own stack keeps.
    private func withBecomeCoach(@ViewBuilder _ shown: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            shown()
            becomeCoach
        }
    }

    @ViewBuilder private var becomeCoach: some View {
        if door == .row {
            GlassNavigationRow(title: Copy.becomeTitle,
                               subtitle: Copy.becomeSubtitle,
                               systemImage: DesignTokens.Symbols.coaches,
                               identifier: AccessibilityIdentifiers.coachBecome,
                               action: onBecomeCoach)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .readableColumn()
        }
    }

    private func state(_ view: EmptyStateView) -> some View {
        view
            .readableColumn()
            .padding(.top, DesignTokens.Spacing.xl)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            ScrollView {
                CoachFindView(viewModel: dependencies.lists.coaches,
                              door: .card,
                              onBecomeCoach: {},
                              onNotNow: {},
                              onOpenFilter: {})
            }
        }
        .task { await dependencies.lists.coaches.load() }
    }
}
#endif
