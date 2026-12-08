import SwiftUI

/// The Coaching pane, a coach's own side of the tab: the requests to answer first, each on a card that says who
/// asks, for what, when and where; then the confirmed sessions of this week and of the weeks after, each with its
/// cancel; a quiet line of numbers; and the ways to the schedule, the offers and the coach profile. Declining and
/// cancelling ask first. Scrolling and pull-to-refresh are the root's, which also owns the view model.
struct CoachingDashboardView: View {
    @Bindable var viewModel: CoachingDashboardViewModel
    let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        let agenda = viewModel.agenda
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            requests(agenda.requests)
            sessions(Copy.thisWeek, agenda.thisWeek, identifier: AccessibilityIdentifiers.coachingThisWeek)
            sessions(Copy.later, agenda.later, identifier: AccessibilityIdentifiers.coachingLater)
            stats(agenda)
            links
        }
        // Every appearance and every change to anything of coaches reads the list again.
        .task(id: dependencies.coachChanges.version) { await viewModel.loadIfStale() }
        .alert(item: $viewModel.cancelling,
               title: { _ in AppBranding.Coaches.Sessions.cancelTitle },
               actions: { booking in
                   Button(AppBranding.Coaches.Sessions.cancelSession, role: .destructive) {
                       Task { await viewModel.cancel(booking) }
                   }
                   Button(AppBranding.Coaches.Sessions.keepSession, role: .cancel) {}
               },
               message: { _ in Text(Copy.answerMessage) })
    }

    /// The bookings route's fallback copy, whatever cause the popup named: it says how to try again here.
    private static var failure: ErrorMessage { ErrorMessageMapper.message(for: .bookingsUnavailable) }

    @ViewBuilder
    private func requests(_ requests: [Booking]) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionTitle(text: requests.isEmpty ? Copy.requests : Copy.requests(requests.count))
            switch viewModel.state {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, DesignTokens.Spacing.xl)
            case .failed:
                EmptyStateView.loadFailed(title: Self.failure.title,
                                          message: AppBranding.Groups.loadFailedMessage,
                                          actionTitle: AppBranding.Groups.tryAgain) {
                    Task { await viewModel.reload() }
                }
            case .empty, .content:
                if requests.isEmpty {
                    noRequests
                }
                ForEach(requests) { booking in
                    CoachingRequestCard(booking: booking, moment: viewModel.moment, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
        }
        .readableColumn()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingRequests)
        .alert(item: $viewModel.declining,
               title: { _ in Copy.declineTitle },
               actions: { booking in
                   Button(Copy.decline, role: .destructive) {
                       Task { await viewModel.decline(booking) }
                   }
                   Button(Copy.keepRequest, role: .cancel) {}
               },
               message: { _ in Text(Copy.answerMessage) })
    }

    private var noRequests: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(Copy.noRequestsTitle)
                    .font(LilyTheme.Fonts.itemTitle)
                Text(Copy.noRequestsMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingNoRequests)
    }

    @ViewBuilder
    private func sessions(_ title: String, _ bookings: [Booking], identifier: String) -> some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: title)
                ForEach(bookings) { booking in
                    CoachingSessionCard(booking: booking, moment: viewModel.moment, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        }
    }

    /// How many sessions the week holds and the coach's rating, side by side while they fit; a coach who paused
    /// is told so under them.
    private func stats(_ agenda: CoachingAgenda) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    sessionCount(agenda)
                    Text(AppBranding.Events.separatorGlyph)
                        .foregroundStyle(.secondary)
                    rating
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    sessionCount(agenda)
                    rating
                }
            }
            if viewModel.isPaused {
                ValidationHint(Copy.paused)
            }
        }
        .font(LilyTheme.Fonts.caption)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, DesignTokens.Layout.screenMargin + DesignTokens.Spacing.xs)
        .readableColumn()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingStats)
    }

    /// The coach's own rating: the stars with the average and the count, or that nobody reviewed them yet.
    @ViewBuilder private var rating: some View {
        if let average = viewModel.rating.average {
            RatingLine(average: average, count: viewModel.rating.count)
        } else {
            Text(AppBranding.Coaches.Find.noReviews)
                .foregroundStyle(.secondary)
        }
    }

    private func sessionCount(_ agenda: CoachingAgenda) -> some View {
        Text(Copy.sessionsThisWeek(agenda.sessionsThisWeek))
            .foregroundStyle(.secondary)
    }

    private var links: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            GlassNavigationRow(title: Copy.schedule,
                               subtitle: Copy.scheduleSubtitle,
                               systemImage: DesignTokens.Symbols.game,
                               value: CoachingDestination.schedule,
                               identifier: AccessibilityIdentifiers.coachingSchedule)
            GlassNavigationRow(title: AppBranding.Coaches.Offers.title,
                               subtitle: Copy.offersSubtitle,
                               systemImage: DesignTokens.Symbols.coachOffers,
                               value: CoachingDestination.offers,
                               identifier: AccessibilityIdentifiers.coachingOffers)
            GlassNavigationRow(title: Copy.profile,
                               subtitle: Copy.profileSubtitle,
                               systemImage: DesignTokens.Symbols.profile,
                               value: CoachingDestination.profile,
                               identifier: AccessibilityIdentifiers.coachingProfile)
        }
        // One column for the three glyphs, so the titles start on one line whatever the glyph's width.
        .labelStyle(.iconColumn)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            ScrollView {
                CoachingDashboardView(viewModel: dependencies.makeCoachingDashboardViewModel(), dependencies: dependencies)
            }
        }
    }
}
