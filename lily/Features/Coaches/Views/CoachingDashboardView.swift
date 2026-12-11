import SwiftUI

/// The Coaching pane, a coach's own side of the tab: the requests to answer first, each on a card that says who
/// asks, for what, when and where; then the confirmed sessions of this week and of the weeks after, each with its
/// cancel; a quiet line of numbers; and the ways to the schedule, the offers and the coach profile. Declining and
/// cancelling ask first. The headings, the rating and the ways on stand from the first frame; the bookings and
/// the week's count fade in when they answer, and what stands under the bookings makes room. Scrolling and
/// pull-to-refresh are the root's, which also owns the view model.
struct CoachingDashboardView: View {
    @Bindable var viewModel: CoachingDashboardViewModel
    let dependencies: AppDependencies
    @Environment(\.motion) private var motion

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
        // The sessions arrive between the requests and the numbers on the requests' clock, and the numbers
        // slide down for them; where nothing may move they stand lower at once.
        .animation(motion.allowsMovement ? .arrival : nil, value: phase)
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

    /// What the pane's fade and its slide are keyed on. A list with no booking and one with some draw the same
    /// views here, so they are one phase: the first booking ever, or the last one going, swaps nothing.
    private var phase: ListState { viewModel.state == .empty ? .content : viewModel.state }

    @ViewBuilder
    private func requests(_ requests: [Booking]) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionTitle(text: requests.isEmpty ? Copy.requests : Copy.requests(requests.count))
            requestCards(requests)
                .arrivalFade(on: phase)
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

    /// What stands under the heading: the space the first answer is awaited in, the retry after a failed read,
    /// else the requests, or that there are none.
    @ViewBuilder
    private func requestCards(_ requests: [Booking]) -> some View {
        switch viewModel.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xl)
        case .failed:
            EmptyStateView.loadFailed(title: Self.failure.title,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { await viewModel.reload() }
            }
        case .empty, .content:
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                if requests.isEmpty {
                    noRequests
                }
                ForEach(requests) { booking in
                    CoachingRequestCard(booking: booking, moment: viewModel.moment, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
        }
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
    /// is told so under them. The rating is the coach's own and known at once; the count is the first answer's.
    private func stats(_ agenda: CoachingAgenda) -> some View {
        let count = Copy.sessionsThisWeek(agenda.sessionsThisWeek)
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    awaited(count)
                    awaited(AppBranding.Events.separatorGlyph)
                    rating
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    awaited(count)
                    rating
                }
            }
            // Nothing moves for the count, so it fades in under either motion preference.
            .animation(.arrival, value: viewModel.hasLoaded)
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

    /// A quiet line the first answer decides. Until then a hidden copy keeps its room, so the rating beside it
    /// stands where it will: a count drawn from no bookings would read as a fact.
    @ViewBuilder
    private func awaited(_ text: String) -> some View {
        if viewModel.hasLoaded {
            Text(text)
                .foregroundStyle(.secondary)
        } else {
            Text(text)
                .hidden()
        }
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
