import SwiftUI

/// Find: the search field, the filter's line while it narrows the list, the coach cards, each opening its coach's
/// page, and last the quiet way into coaching oneself, which a coach no longer needs. The list's states stand
/// under the field, which stays put through all of them, and one fades into the next. Scrolling and
/// pull-to-refresh are the root's.
struct CoachFindView: View {
    @Bindable var viewModel: CoachListViewModel
    /// Whether the way into coaching is offered: not to a coach, and not before the backend said the caller is none.
    let offersCoaching: Bool
    /// Opens the way into coaching: the wizard, or the sign-in sheet for a guest.
    let onBecomeCoach: () -> Void

    private typealias Copy = AppBranding.Coaches.Find

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            TypeSearchField(query: $viewModel.query,
                            identifier: AccessibilityIdentifiers.coachesSearch,
                            prompt: Copy.searchPrompt)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
                .readableColumn()
            if let line = viewModel.filterLine {
                FilterLineBar(text: line, onReset: viewModel.clearFilter)
                    .readableColumn()
            }
            content
                .arrivalFade(on: viewModel.state)
        }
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

    /// What a state shows with the way into coaching under it, at the spacing the screen's own stack keeps.
    private func withBecomeCoach(@ViewBuilder _ shown: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            shown()
            becomeCoach
        }
    }

    @ViewBuilder private var becomeCoach: some View {
        if offersCoaching {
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

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            ScrollView {
                CoachFindView(viewModel: dependencies.lists.coaches, offersCoaching: true) {}
            }
        }
        .task { await dependencies.lists.coaches.load() }
    }
}
