import SwiftUI

/// My sessions: first "To answer", while a coach proposed a new time the caller has yet to answer, each a row
/// that leads to its session's page, where the answer is given; then the next confirmed session, on a card of
/// its own with the ways to write to the coach and to find the place; then "My packs", the caller's approved
/// packs and the requests for one that wait (`MyPacksSection`), read with the pane and again whenever anything
/// of coaches changed (a pack the backend no longer has leaves with that read), and asking before a close or a
/// withdrawal in a question this pane hosts, which stays whatever the packs do; then the caller's bookings as an
/// agenda in four sections. What waits for the coach comes first, each request with its way to withdraw it; then
/// the confirmed sessions with their cancel, and either asks first (`SessionCancelQuestion`); then, folded to
/// their headings until the caller opens one (`FoldedSessions`), what was called off before its time came and
/// everything that is over, each with how it stands, the mark of its coach's notes, and "Rate" on a finished
/// session not reviewed yet, which raises the review sheet. A card opens the session's own page wherever it is
/// tapped (a real button, which answers the finger: `SessionOpenCard`), says when a new time is proposed for
/// it and carries the way to the conversation with its coach; the coaches of the cards drawn are fetched ahead,
/// so a coach's page, two taps further, opens whole. A card that leaves its section (a cancel, a withdrawal, an
/// answer) fades while the ones under it close the gap, and so does a pack's (`cardsSettle(on:)`). A caller with
/// packs and no session yet sees the packs, not the empty state. A guest is asked to sign in instead. The first
/// answer fades in where it was awaited. Scrolling and pull-to-refresh are the root's. A landing made for a
/// request that went through has the page show that request: the heading of the section its card stands in
/// is brought to the top of the page's room, once (`SentRequest`); any other visit starts where the root does.
struct MySessionsView: View {
    @State private var viewModel: MySessionsViewModel
    @State private var packs: MyPacksViewModel
    @Environment(\.motion) private var motion
    @Environment(\.scenePhase) private var scenePhase
    /// Asks the page to move in the frame an opened section's cards start moving in.
    @State private var frameAfter = FrameAfter()
    private let dependencies: AppDependencies

    private typealias Copy = AppBranding.Coaches.Sessions

    init(dependencies: AppDependencies) {
        _viewModel = State(initialValue: dependencies.makeMySessionsViewModel())
        _packs = State(initialValue: dependencies.makeMyPacksViewModel())
        self.dependencies = dependencies
    }

    /// What the pane shows, the sessions and the packs together.
    private var paneState: ListState { packs.paneState(over: viewModel.state) }

    private var packsKey: PacksKey {
        PacksKey(userID: dependencies.sessionController.state.user?.id,
                 version: dependencies.coachChanges.version,
                 isActive: scenePhase == .active)
    }

    var body: some View {
        let packsKey = packsKey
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
                .task(id: packsKey) {
                    guard packsKey.isActive else { return }
                    await loadPacks()
                }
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
        let agenda = viewModel.agenda
        return ScrollViewReader { page in
            sections(of: agenda, revealing: { reveal($0, on: page) })
                .landingShows(landedSection(in: agenda), on: page, then: dependencies.navigation.coachesRequestShown)
        }
    }

    /// The section a landing made for a request has the page show, from when the request's card stands in
    /// it until the page was asked; `nil` on every other visit.
    private func landedSection(in agenda: SessionsAgenda) -> SessionsLandingSection? {
        dependencies.navigation.coachesLandedFor?.section(waiting: agenda.waiting, packs: packs.listings.map(\.id))
    }

    /// The pane's column. A card that leaves its section, or comes into one, moves the ones under it; so do the
    /// packs, whose answer lands after the sessions', and the cards a folding section shows or stops showing.
    /// Where the column grows shorter, the page it stands on is not pulled down with it in one frame
    /// (`cardsSettle(on:)`).
    private func sections(of agenda: SessionsAgenda, revealing reveal: @escaping (FoldedSessions) -> Void) -> some View {
        @Bindable var viewModel = viewModel
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            SessionsToAnswerSection(bookings: agenda.toAnswer, moment: viewModel.moment)
            if let next = agenda.next {
                NextSessionCard(booking: next,
                                moment: viewModel.moment,
                                onOpen: { viewModel.open(next) },
                                onMessage: nextMessageAction(for: next))
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .readableColumn()
                    // Another session taking the card is another card: the one that was next fades out of it.
                    .id(next.id)
                    .transition(.opacity)
            }
            if hasPacks {
                MyPacksSection(viewModel: packs)
                    .landingPlace(.packs)
                    .transition(.opacity)
            }
            section(Copy.waiting, agenda.waiting, identifier: AccessibilityIdentifiers.sessionsWaiting)
                .landingPlace(.waiting)
            section(Copy.upcoming, agenda.upcoming, identifier: AccessibilityIdentifiers.sessionsUpcoming)
            ForEach(FoldedSessions.allCases, id: \.self) { folded in
                FoldedSessionsSection(section: folded, agenda: agenda, viewModel: viewModel, reveal: reveal, card: card)
            }
        }
        .cardsSettle(on: [packs.listings.map(\.id)] + agenda.cards + viewModel.foldedCards(in: agenda))
        // Offered again whenever the cards change; only a coach the session does not hold is asked for.
        .onChange(of: agenda, initial: true) { viewModel.preloadCoaches() }
        .alert(item: $viewModel.confirmation,
               title: { SessionCancelQuestion(for: $0).title },
               actions: { booking in
                   let question = SessionCancelQuestion(for: booking)
                   Button(question.confirmTitle, role: .destructive) {
                       Task { await viewModel.cancel(booking) }
                   }
                   Button(question.keepTitle, role: .cancel) {}
               },
               message: { Text(SessionCancelQuestion(for: $0).message) })
    }

    /// An opened section's first card, brought whole into view by the least the page can move, and not at all
    /// for a card already in sight. Where things may move, the page is asked in the frame after the one that
    /// builds the cards, the frame they start moving in (`FrameAfter`), so the page and the section it rises
    /// for run as one. Where nothing moves the page cuts in the frame the section does.
    private func reveal(_ section: FoldedSessions, on page: ScrollViewProxy) {
        guard motion.allowsMovement else {
            page.scrollTo(FirstFoldedCard(section: section))
            return
        }
        frameAfter.run {
            guard viewModel.fold(of: section).isOpen else { return }
            withAnimation(.cardsSettle) {
                page.scrollTo(FirstFoldedCard(section: section))
            }
        }
    }

    private var hasPacks: Bool { !packs.listings.isEmpty }

    @ViewBuilder
    private func section(_ title: String, _ bookings: [Booking], identifier: String) -> some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: title)
                cards(bookings)
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
            .transition(.opacity)
        }
    }

    /// One card per booking, each its own by the booking's id: the one that leaves the list fades out of it.
    private func cards(_ bookings: [Booking]) -> some View {
        ForEach(bookings) { card($0) }
    }

    private func card(_ booking: Booking) -> some View {
        SessionCard(booking: booking,
                    moment: viewModel.moment,
                    onOpen: { viewModel.open(booking) },
                    onMessage: messageAction(for: booking),
                    actions: { actions(for: booking) })
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .transition(.opacity)
    }

    /// What a card offers under its lines: a request its withdrawal, a confirmed session its mark and its cancel,
    /// one that is over how it stands, the mark of its notes and, when it may be reviewed, the way to rate it,
    /// which is then the card's one call to action.
    @ViewBuilder
    private func actions(for booking: Booking) -> some View {
        let now = viewModel.moment
        if booking.isOver(now: now) {
            SessionActionRow {
                // Side by side while both fit whole; the second goes under the first before either breaks.
                FlowLayout(spacing: DesignTokens.Spacing.sm, rowSpacing: DesignTokens.Spacing.sm) {
                    SessionMark(booking: booking, now: now)
                    if booking.notes != nil { SessionNotesMark(bookingID: booking.id) }
                }
            } action: {
                if booking.canReview {
                    Button {
                        dependencies.reviewPrompt.open(booking)
                    } label: {
                        Label(Copy.rate, systemImage: DesignTokens.Symbols.starEmpty)
                    }
                    .lilyCardButton(.primary)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionRate(booking.id))
                }
            }
        } else if booking.status == .approved {
            SessionActionRow {
                SessionMark(booking: booking, now: now)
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

    /// Either cancel asks first. The button stays as it is while the cancel is out; the view model drops a
    /// second tap.
    private func cancelButton(_ title: String, _ booking: Booking) -> some View {
        Button(title) { viewModel.askToCancel(booking) }
            .lilyCardButton()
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

/// What one read of the caller's packs on My sessions is for: a new caller, a change to anything of coaches or
/// the app coming back to the pane starts another, and the store reads only what is stale by its own rules.
private struct PacksKey: Hashable {
    let userID: String?
    let version: Int
    let isActive: Bool
}
