import SwiftUI

/// A coach's page: who they are (the initials, the name, the headline, the sports), three numbers, what they wrote
/// about themselves, the prices, the place with its map, and the reviews. The pinned bar holds the chat circle and
/// "Book a session"; a guest tapping either is asked to sign in. The view model decides what is offered; this draws
/// it. The chat is pushed on this stack, so Back returns here.
struct CoachPageView: View {
    @State private var viewModel: CoachPageViewModel
    @State private var isSigningIn = false
    /// The review the report sheet is up for.
    @State private var reporting: ReportTarget?
    @Environment(\.dismiss) private var dismiss
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.Page

    init(viewModel: CoachPageViewModel, dependencies: AppDependencies) {
        _viewModel = State(initialValue: viewModel)
        self.dependencies = dependencies
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        return ContentScreen {
            content
        }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar { actionBar }
        // Every appearance and every change to anything of coaches reads the page again.
        .task(id: dependencies.coachChanges.version) { await viewModel.load() }
        // Deleted or suspended: there is nothing left to show here.
        .onChange(of: viewModel.isGone) {
            if viewModel.isGone { dismiss() }
        }
        .chatDestination(item: $viewModel.openedConversation, dependencies: dependencies)
        .sheet(isPresented: $isSigningIn) {
            SignInSheet(session: dependencies.sessionController,
                        errorCenter: dependencies.errorCenter,
                        language: dependencies.language.language)
        }
        .sheet(item: $reporting) { target in
            ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: AppBranding.Coaches.Review.report),
                        errorCenter: dependencies.errorCenter)
        }
    }

    /// The page once there is a coach to draw; before that the spinner, or the retry after a failed read.
    @ViewBuilder private var content: some View {
        if let coach = viewModel.coach {
            ScrollView {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
                    CoachHero(coach: coach)
                    CoachStatsRow(coach: coach)
                    if !coach.about.isEmpty {
                        DetailSection(title: AppBranding.People.aboutSection) {
                            GlassCard { Text(coach.about).font(.body) }
                        }
                    }
                    CoachPricesSection(offers: coach.offers)
                    CoachPlaceSection(coach: coach, distance: distance(to: coach))
                    CoachReviewsSection(rating: coach.rating,
                                        reviews: viewModel.shownReviews,
                                        hasLoaded: viewModel.hasLoadedReviews,
                                        onRetry: retryReviews,
                                        seeAll: viewModel.reviewsDestination,
                                        onWrite: writeReview,
                                        reportAction: reportAction(for:))
                }
                .padding(DesignTokens.Layout.detailMargin)
                .readableColumn()
            }
        } else if viewModel.loadFailed {
            loadFailed
        } else {
            ProgressView()
        }
    }

    /// The popup said what went wrong; the screen offers the retry, so its line names that and not Find's pull.
    private var loadFailed: some View {
        EmptyStateView.loadFailed(title: ErrorMessageMapper.message(for: .coachesUnavailable).title,
                                  message: AppBranding.Groups.loadFailedMessage,
                                  actionTitle: AppBranding.Groups.tryAgain) {
            Task { await viewModel.load() }
        }
        .readableColumn()
    }

    /// The reviews' read failed and nothing is out: the section's retry reads the page again.
    private var retryReviews: (() -> Void)? {
        guard viewModel.reviewsFailed else { return nil }
        return { Task { await viewModel.load() } }
    }

    /// The review of the caller's finished session with this coach, on the shell's one review sheet; `nil` while
    /// there is no such session.
    private var writeReview: (() -> Void)? {
        guard let booking = viewModel.sessionToReview else { return nil }
        return { dependencies.reviewPrompt.open(booking) }
    }

    private func reportAction(for review: CoachReview) -> (() -> Void)? {
        guard viewModel.canReport(review) else { return nil }
        return { reporting = .review(review) }
    }

    /// The distance from the position Find's list holds: the page asks for none of its own.
    private func distance(to coach: Coach) -> String? {
        dependencies.lists.coaches.distanceText(for: coach)
    }

    /// The chat as a quiet circle beside "Book a session"; where no booking is offered (a coach who paused) the
    /// chat takes the primary slot, and nothing mounts on the caller's own page.
    @ViewBuilder private var actionBar: some View {
        let primary = DetailBarPrimary(offersAction: viewModel.booking != .none,
                                       canOpenChat: viewModel.chat != .none,
                                       canInvite: false)
        if primary != .none {
            DetailActionBar {
                if viewModel.chat != .none, primary != .chat {
                    AsyncButton(action: openChat, label: { Image(systemName: DesignTokens.Symbols.chat) })
                        .lilyGlassIconButton()
                        .accessibilityLabel(AppBranding.People.message)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachActionChat)
                }
            } primary: {
                if primary == .chat {
                    AsyncButton(action: openChat, label: {
                        DetailBarPrimaryLabel(title: AppBranding.People.message, systemImage: DesignTokens.Symbols.chat)
                    })
                    .lilyProminentButton()
                    .accessibilityLabel(AppBranding.People.message)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachActionChat)
                } else {
                    bookButton
                }
            }
        }
    }

    /// A signed-in caller is taken to the coach's schedule, pushed on whatever stack the page is on; a guest signs
    /// in first.
    @ViewBuilder private var bookButton: some View {
        if viewModel.booking == .open, let coach = viewModel.coach {
            NavigationLink(value: CoachScheduleDestination(coach: coach)) { bookLabel }
                .lilyProminentButton()
                .accessibilityLabel(Copy.bookSession)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachActionBook)
        } else {
            Button {
                askToSignIn(for: "book a session")
            } label: {
                bookLabel
            }
            .lilyProminentButton()
            .accessibilityLabel(Copy.bookSession)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachActionBook)
        }
    }

    /// The title while it fits on one line, the glyph alone otherwise (the largest type sizes), so the capsule
    /// never wraps over the page; the button carries the title for VoiceOver either way.
    private var bookLabel: some View {
        ViewThatFits(in: .horizontal) {
            Text(Copy.bookSession)
                .lineLimit(1)
            Image(systemName: DesignTokens.Symbols.addEvent)
        }
    }

    private func openChat() async {
        if viewModel.chat == .signIn {
            askToSignIn(for: "message the coach")
        } else {
            await viewModel.message()
        }
    }

    private func askToSignIn(for what: String) {
        dependencies.logger.info(.auth, "Guest asked to \(what) on a coach's page; showing sign-in")
        isSigningIn = true
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        CoachPageView(viewModel: dependencies.makeCoachPageViewModel(for: CoachDestination(id: MockCoachFixtures.martaID)),
                      dependencies: dependencies)
    }
}
