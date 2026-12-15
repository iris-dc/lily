import SwiftUI

/// The Coaching pane, a coach's own side of the tab, read top-down by what needs the coach: first "To answer"
/// with its count, each request on a card that says who asks, for what, when and where, under the session
/// requests each request for a pack, and under those each new time a client proposed, as a row that leads to its
/// session's page, where it is answered (`CoachingToAnswer`: the packs stand by their own read, whatever the
/// bookings' came to); then "Today" as a line of hours; the chips that lead to the hours, the offers and the
/// coach profile; the week in one line; the confirmed sessions of the rest of this week and of the weeks after,
/// each with its cancel; "Packs", the approved packs clients hold, each with what it has left and its close;
/// and last "Recent sessions", the ones that are over, each a row that leads to its page and its notes. A card,
/// wherever it is tapped, and a row of today open the session's page and say when a new time is proposed for
/// the session; a pack's card opens nothing. Approving a session goes through the invitation's sheet, which this
/// view presents; declining, cancelling and closing a pack ask first. What was answered, cancelled or closed
/// fades out of its section while what stands under it closes the gap (`cardsSettle(on:)`).
/// The pane is drawn against the minute it is, the one clock it has: a session that ended dims, a request whose
/// start passed and a proposed time that has passed leave "To answer", and at midnight today is another day,
/// with nothing read for any of it. The list itself, and with it the packs asked of the coach, is read on every
/// appearance, on every return to the app and whenever anything of coaches changed, unless what is held is still
/// fresh; the two are one look, which says a failure once (`CoachingPaneReads`). Scrolling and pull-to-refresh
/// are the root's, which also owns the two view models.
struct CoachingDashboardView: View {
    let viewModel: CoachingDashboardViewModel
    /// The pane's packs: the requests for one among what is to answer, and the ones clients hold.
    let packs: CoachingPacksViewModel
    let dependencies: AppDependencies
    @Environment(\.scenePhase) private var scenePhase

    private var reads: CoachingPaneReads { dependencies.makeCoachingPaneReads(coaching: viewModel, packs: packs) }

    /// What one look at the list is for: a change to anything of coaches, or the app coming back to the pane.
    private struct Occasion: Hashable {
        let version: Int
        let isActive: Bool
    }

    private var occasion: Occasion {
        Occasion(version: dependencies.coachChanges.version, isActive: scenePhase == .active)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        let (occasion, reads) = (occasion, reads)
        return TimelineView(.everyMinute) { timeline in
            CoachingDashboardSections(viewModel: viewModel, packs: packs, reads: reads, moment: timeline.date)
        }
        .task(id: occasion) {
            guard occasion.isActive else { return }
            await reads.loadIfStale()
        }
        .sheet(item: $viewModel.inviting) { booking in
            let invite = dependencies.makeApproveInviteViewModel(for: booking) { message in
                await viewModel.approve(booking, message: message)
            }
            ApproveInviteSheet(viewModel: invite, errorCenter: dependencies.errorCenter)
        }
    }
}

/// The pane's sections as they read at one moment, on the coach's own clock; a device on another clock is told
/// whose times these are. The headings, the chips and the week's card stand from the first frame; the bookings
/// and what is counted from them fade in when they answer, and what stands under them makes room, as it does
/// for the packs when they answer.
private struct CoachingDashboardSections: View {
    @Bindable var viewModel: CoachingDashboardViewModel
    let packs: CoachingPacksViewModel
    /// The pane's reads, for the retry after a failed one.
    let reads: CoachingPaneReads
    /// The minute the pane's timeline is at.
    let moment: Date
    @Environment(\.motion) private var motion

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        let agenda = viewModel.agenda(at: moment)
        let asked = packs.layout
        let format = SessionTimeFormat(calendar: viewModel.calendar)
        let waiting = CoachingToAnswer(agenda: agenda,
                                       packs: asked,
                                       bookings: viewModel.state,
                                       packsAnswered: packs.hasAnswered)
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
            if viewModel.isOnAnotherClock(at: moment) {
                CoachingQuietLine(text: Copy.zoneNote(format.zoneName),
                                  identifier: AccessibilityIdentifiers.coachingZoneNote)
                    .readableColumn()
            }
            toAnswer(waiting, format)
            CoachingTodaySection(rows: agenda.today, format: format, hasLoaded: viewModel.hasLoaded)
            CoachingToolChips {
                if let coach = viewModel.ownCoach { CoachShareChip(coach: coach) }
            }
            CoachingWeekCard(line: CoachingWeekLine(agenda: agenda, rating: viewModel.rating),
                             hasLoaded: viewModel.hasLoaded,
                             isPaused: viewModel.isPaused)
            sessions(Copy.thisWeek, agenda.thisWeek, format, identifier: AccessibilityIdentifiers.coachingThisWeek)
            sessions(Copy.later, agenda.later, format, identifier: AccessibilityIdentifiers.coachingLater)
            CoachingPacksSection(rows: asked.held, viewModel: packs)
            CoachingRecentSection(rows: agenda.recent, moment: moment, format: format)
        }
        // The bookings arrive on the requests' clock, and what stands under them slides down for them; where
        // nothing may move it stands lower at once. The packs make room for themselves the same way.
        .animation(motion.allowsMovement ? .arrival : nil, value: phase)
        .animation(motion.allowsMovement ? .arrival : nil, value: packs.hasAnswered)
        // A card that leaves its section, or comes into one, moves the ones under it.
        .cardsSettle(on: waiting.cards + agenda.cards + [asked.held.map(\.id)])
        .coachingPackConfirmations(packs)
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

    /// "To answer": the heading with how many things wait, then what the bookings' own read puts under it, the
    /// requests for a pack, which stand by their own read whatever the bookings' came to, and the proposed
    /// times. What the heading counts is drawn.
    @ViewBuilder
    private func toAnswer(_ waiting: CoachingToAnswer, _ format: SessionTimeFormat) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionTitle(text: Copy.toAnswer) {
                if waiting.count >= 1 {
                    ToAnswerCount(count: waiting.count, identifier: AccessibilityIdentifiers.coachingRequestsCount)
                }
            }
            if waiting.lead != nil || !waiting.requests.isEmpty {
                sessionRequests(waiting, format)
                    .arrivalFade(on: phase)
            }
            ForEach(waiting.packRequests) { row in
                // The chat circle goes the bookings' way to a conversation: one at a time for the whole pane.
                CoachingPackRequestCard(row: row, moment: moment, format: format, viewModel: packs, coaching: viewModel)
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .transition(.opacity)
            }
            ForEach(waiting.proposals) { booking in
                ProposalToAnswerRow(booking: booking, role: .coach, moment: moment, format: format)
                    .padding(.horizontal, DesignTokens.Layout.screenMargin)
                    .transition(.opacity)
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

    /// What the bookings' own read puts under the heading: the space their first answer is awaited in, the
    /// retry after a failed read, which reads both lists the block draws, the one quiet line that nothing
    /// waits, or the requests for a session.
    @ViewBuilder
    private func sessionRequests(_ waiting: CoachingToAnswer, _ format: SessionTimeFormat) -> some View {
        switch waiting.lead {
        case .waiting:
            LoadingSpace()
                .frame(maxWidth: .infinity)
                .padding(.vertical, DesignTokens.Spacing.xl)
        case .failed:
            EmptyStateView.loadFailed(title: Self.failure.title,
                                      message: AppBranding.Groups.loadFailedMessage,
                                      actionTitle: AppBranding.Groups.tryAgain) {
                Task { _ = await reads.reload() }
            }
        case .nothing:
            CoachingQuietLine(text: Copy.nothingToAnswer, identifier: AccessibilityIdentifiers.coachingNoRequests)
        case nil:
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                ForEach(waiting.requests) { booking in
                    CoachingRequestCard(booking: booking, moment: moment, format: format, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .transition(.opacity)
                }
            }
        }
    }

    @ViewBuilder
    private func sessions(_ title: String,
                          _ bookings: [Booking],
                          _ format: SessionTimeFormat,
                          identifier: String) -> some View {
        if !bookings.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: title)
                ForEach(bookings) { booking in
                    CoachingSessionCard(booking: booking, moment: moment, format: format, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .transition(.opacity)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(identifier)
            .transition(.opacity)
        }
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    NavigationStack {
        ContentScreen {
            ScrollView {
                CoachingDashboardView(viewModel: dependencies.makeCoachingDashboardViewModel(),
                                      packs: dependencies.makeCoachingPacksViewModel(),
                                      dependencies: dependencies)
            }
        }
    }
}
