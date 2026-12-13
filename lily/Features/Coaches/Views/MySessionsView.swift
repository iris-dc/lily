import SwiftUI

/// My sessions: first "To answer", while a coach proposed a new time the caller has yet to answer, each a row
/// that leads to its session's page, where the answer is given; then the next confirmed session, on a card of
/// its own with the ways to write to the coach and to find the place; then "My packs", the caller's approved
/// packs and the requests for one that wait (`MyPacksSection`), read with the pane and again whenever anything
/// of coaches changed (a pack the backend no longer has leaves with that read), fading in where their first
/// answer lands after the sessions', and asking before a close or a withdrawal in a question this pane hosts,
/// which stays whatever the packs do; then the caller's bookings as an agenda in four sections. What waits for
/// the coach comes first, each request with its way to withdraw it; then the confirmed sessions, whose cancel asks first; then what was called off before its time came; then everything
/// that is over, each with how it stands, the mark of its coach's notes, and "Rate" on a finished session not
/// reviewed yet, which raises the review sheet. A card opens the session's own page, says when a new time is
/// proposed for it and carries the way to the conversation with its coach; the coaches are fetched ahead once
/// the cards are known, so a coach's page, one tap further, opens whole. A caller with packs and no session yet
/// sees the packs, not the empty state. A guest is asked to sign in instead. The first answer fades in where it
/// was awaited. Scrolling and pull-to-refresh are the root's.
struct MySessionsView: View {
    @State private var viewModel: MySessionsViewModel
    @State private var packs: MyPacksViewModel
    @Environment(\.motion) private var motion
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.Sessions

    /// What one read of the caller's packs is for: a new caller or a change to anything of coaches starts another.
    private struct PacksKey: Hashable {
        let userID: String?
        let version: Int
    }

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: dependencies.makeMySessionsViewModel())
        _packs = State(initialValue: dependencies.makeMyPacksViewModel())
        self.dependencies = dependencies
    }

    /// What the pane shows, the sessions and the packs together.
    private var paneState: ListState { packs.paneState(over: viewModel.state) }

    private var packsKey: PacksKey {
        PacksKey(userID: dependencies.sessionController.state.user?.id, version: dependencies.coachChanges.version)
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
                .arrivalFade(on: paneState)
                .packQuestion(of: packs)
                .task(id: packsKey) { await loadPacks() }
        }
    }

    /// The packs are the caller's alone, so their read waits for the pool to confirm the cached user, as the
    /// root's read of the bookings does.
    private func loadPacks() async {
        await dependencies.sessionController.restore()
        guard !Task.isCancelled else { return }
        await packs.load()
    }

    @ViewBuilder private var content: some View {
        switch paneState {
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
            SessionsToAnswerSection(bookings: agenda.toAnswer, moment: viewModel.moment)
            if let next = agenda.next {
                NextSessionCard(booking: next,
                                moment: viewModel.moment,
                                onOpen: { viewModel.open(next) },
                                onMessage: nextMessageAction(for: next))
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .readableColumn()
            }
            if hasPacks {
                MyPacksSection(viewModel: packs)
                    .transition(.opacity)
            }
            section(Copy.waiting, agenda.waiting, identifier: AccessibilityIdentifiers.sessionsWaiting)
            section(Copy.upcoming, agenda.upcoming, identifier: AccessibilityIdentifiers.sessionsUpcoming)
            section(Copy.calledOff, agenda.calledOff, identifier: AccessibilityIdentifiers.sessionsCalledOff)
            section(Copy.past, agenda.past, identifier: AccessibilityIdentifiers.sessionsPast)
        }
        // Packs whose answer lands after the sessions' fade in while the sections under them make room: on the
        // phase of their load, so a card that comes or goes later moves nothing.
        .animation(motion.allowsMovement ? .arrival : nil, value: packs.phase)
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

    private var hasPacks: Bool { !packs.listings.isEmpty }

    @ViewBuilder
    private func section(_ title: String, _ bookings: [Booking], identifier: String) -> some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: title)
                ForEach(bookings) { booking in
                    SessionCard(booking: booking, moment: viewModel.moment, onMessage: messageAction(for: booking)) {
                        actions(for: booking)
                    }
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
        }
    }

    /// What a card offers under its lines: a request its withdrawal, a confirmed session its mark and its cancel,
    /// one that is over how it stands, the mark of its notes and, when it may be reviewed, the way to rate it.
    @ViewBuilder
    private func actions(for booking: Booking) -> some View {
        let now = viewModel.moment
        if booking.isOver(now: now) {
            SessionActionRow {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    SessionMark(text: booking.standing(now: now))
                    if booking.notes != nil { SessionNotesMark(bookingID: booking.id) }
                }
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

    /// What a card's circle does; `nil` where the view model offers no conversation.
    private func messageAction(for booking: Booking) -> (() async -> Void)? {
        guard viewModel.offersMessage(for: booking) else { return nil }
        return { await viewModel.message(booking) }
    }

    /// The same for the next session's Message, which starts its own task.
    private func nextMessageAction(for booking: Booking) -> (() -> Void)? {
        guard viewModel.offersMessage(for: booking) else { return nil }
        return { Task { await viewModel.message(booking) } }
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
