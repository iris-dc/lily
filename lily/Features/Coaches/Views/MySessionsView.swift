import SwiftUI

/// My sessions: the caller's bookings as an agenda in four sections. What waits for the coach comes first, each
/// request with its way to withdraw it; then the confirmed sessions, whose cancel asks first; then what was called
/// off before its time came; then everything that is over, each with how it stands, and "Rate" on a finished
/// session not reviewed yet, which raises the review sheet. A card opens its coach's page, whose coach is fetched
/// ahead once the cards are known. A guest is asked to sign in instead. The first answer fades in where it was
/// awaited. Scrolling and pull-to-refresh are the root's.
struct MySessionsView: View {
    @State private var viewModel: MySessionsViewModel
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.Sessions

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: dependencies.makeMySessionsViewModel())
        self.dependencies = dependencies
    }

    var body: some View {
        switch HomeContent(for: dependencies.sessionController.state) {
        case .signInPrompt:
            GuestSignInPrompt(symbolName: DesignTokens.Symbols.coaches,
                              message: Copy.guestMessage,
                              dependencies: dependencies)
                .padding(.top, DesignTokens.Spacing.xl)
        case .overview:
            content
                .arrivalFade(on: viewModel.state)
        }
    }

    @ViewBuilder private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xxl)
        case .failed:
            state(.loadFailed(title: Self.failure.title, message: Self.failure.body))
        case .empty:
            state(EmptyStateView(symbolName: DesignTokens.Symbols.coaches,
                                 title: Copy.emptyTitle,
                                 message: Copy.emptyMessage,
                                 actionTitle: Copy.findCoach) {
                dependencies.navigation.coachesSegment = .find
            })
        case .content:
            agenda
        }
    }

    /// The bookings route's fallback copy, whatever cause the popup named: it says how to try again here.
    private static var failure: ErrorMessage { ErrorMessageMapper.message(for: .bookingsUnavailable) }

    private var agenda: some View {
        @Bindable var viewModel = viewModel
        let agenda = viewModel.agenda
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            section(Copy.waiting, agenda.waiting, identifier: AccessibilityIdentifiers.sessionsWaiting)
            section(Copy.upcoming, agenda.upcoming, identifier: AccessibilityIdentifiers.sessionsUpcoming)
            section(Copy.calledOff, agenda.calledOff, identifier: AccessibilityIdentifiers.sessionsCalledOff)
            section(Copy.past, agenda.past, identifier: AccessibilityIdentifiers.sessionsPast)
        }
        // Offered again whenever the cards change; only a coach the session does not hold is asked for.
        .onChange(of: agenda, initial: true) { viewModel.preloadCoaches() }
        .alert(item: $viewModel.confirmation,
               title: { _ in Copy.cancelTitle },
               actions: { booking in
                   Button(Copy.cancelSession, role: .destructive) {
                       Task { await viewModel.cancel(booking) }
                   }
                   Button(Copy.keepSession, role: .cancel) {}
               },
               message: { _ in Text(Copy.cancelMessage) })
    }

    @ViewBuilder
    private func section(_ title: String, _ bookings: [Booking], identifier: String) -> some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: title)
                ForEach(bookings) { booking in
                    SessionCard(booking: booking, moment: viewModel.moment) { actions(for: booking) }
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        }
    }

    /// What a card offers under its lines: a request its withdrawal, a confirmed session its mark and its cancel,
    /// one that is over how it stands and, when it may be reviewed, the way to rate it.
    @ViewBuilder
    private func actions(for booking: Booking) -> some View {
        let now = viewModel.moment
        if booking.isOver(now: now) {
            SessionActionRow {
                SessionMark(text: booking.standing(now: now))
            } action: {
                if booking.canReview {
                    Button {
                        dependencies.reviewPrompt.open(booking)
                    } label: {
                        Label(Copy.rate, systemImage: DesignTokens.Symbols.starEmpty)
                    }
                    .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionRate(booking.id))
                }
            }
        } else if booking.status == .approved {
            SessionActionRow {
                SessionMark(text: booking.status.displayName, isConfirmed: true)
            } action: {
                if booking.canCancel(now: now) { cancelButton(Copy.cancelSession, booking) }
            }
        } else {
            SessionActionRow {
                EmptyView()
            } action: {
                cancelButton(Copy.cancelRequest, booking)
            }
        }
    }

    /// The button stays as it is while the cancel is out; the view model drops a second tap.
    private func cancelButton(_ title: String, _ booking: Booking) -> some View {
        AsyncButton(title) { await viewModel.askToCancel(booking) }
            .lilyTextButton(font: LilyTheme.Fonts.caption)
            .accessibilityIdentifier(AccessibilityIdentifiers.sessionCancel(booking.id))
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
                MySessionsView(dependencies: dependencies)
            }
        }
        .task { await dependencies.myBookings.reload() }
    }
}
