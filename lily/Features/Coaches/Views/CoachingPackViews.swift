import SwiftUI

/// One request for a pack on the Coaching pane, under "To answer" beside the session requests: who asks (their
/// initials and name, opening their profile, with the line that this is a pack they ask for), which offer, the
/// pack's terms beside the pack's mark, and how long ago they asked; under those Approve, Decline, which asks
/// first, and the chat circle that opens the conversation with them, where a session's request has its own.
struct CoachingPackRequestCard: View {
    let row: CoachingPackRow
    /// The moment the request's age is worded against.
    let moment: Date
    /// The pane's wording of times, on the coach's own clock.
    let format: SessionTimeFormat
    let viewModel: CoachingPacksViewModel
    /// The pane's bookings, whose way to a conversation the chat circle takes.
    let coaching: CoachingDashboardViewModel

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(person: row.client,
                                     caption: AppBranding.Coaches.CoachPacks.asksForPack,
                                     identifier: AccessibilityIdentifiers.coachingPackPerson(row.id))
                facts
                actions
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackRequest(row.id))
    }

    /// What is asked for, in the lines a pack's card has on either side, and when it was asked.
    private var facts: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
            PackFactLines(offerLine: row.offerLine, countLine: row.terms)
            Text(Copy.asked(format.ago(row.pack.createdAt, relativeTo: moment)))
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }

    /// The two answers side by side with the chat at the trailing edge; the chat under them where they do not
    /// fit, as on a session's request.
    private var actions: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: DesignTokens.Spacing.md) {
                answers
                Spacer(minLength: DesignTokens.Spacing.sm)
                CoachingChatButton(packRequest: row, viewModel: coaching)
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                answers
                CoachingChatButton(packRequest: row, viewModel: coaching)
            }
        }
        .padding(.top, DesignTokens.Spacing.xs)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { _ = await viewModel.approve(row.pack) }
            .lilyProminentButton(sizing: .fitted, controlSize: .regular)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackApprove(row.id))
        Button(Copy.decline) { viewModel.askToDecline(row.pack) }
            .lilyGlassButton(sizing: .fitted, controlSize: .regular, labelColor: .lilyInk)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackDecline(row.id))
    }
}

/// "Packs" on the Coaching pane, after the sessions still to come: the approved packs clients hold with the
/// coach, the newest first, each on a card. No section while nobody holds one.
struct CoachingPacksSection: View {
    let rows: [CoachingPackRow]
    let viewModel: CoachingPacksViewModel

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: AppBranding.Coaches.CoachPacks.title)
                ForEach(rows) { row in
                    CoachingPackCard(row: row, viewModel: viewModel)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPacks)
        }
    }
}

/// One approved pack a client holds: who holds it, opening their profile; then the offer and what the pack has
/// left, in the lines the pack's card under "My packs" has for the person who holds it (the count's words beside
/// the pack's mark, then the small meter of the same), and the quiet close, which asks first.
struct CoachingPackCard: View {
    let row: CoachingPackRow
    let viewModel: CoachingPacksViewModel

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPersonHeader(person: row.client,
                                     caption: nil,
                                     identifier: AccessibilityIdentifiers.coachingPackPerson(row.id))
                PackFactLines(offerLine: row.offerLine,
                              countLine: row.left,
                              leftShare: row.pack.leftShare,
                              countIdentifier: AccessibilityIdentifiers.coachingPackLeft(row.id))
                SessionActionRow {
                    EmptyView()
                } action: {
                    Button(AppBranding.Coaches.CoachPacks.close) { viewModel.askToClose(row.pack) }
                        .lilyTextButton(font: LilyTheme.Fonts.caption)
                        .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackClose(row.id))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingPack(row.id))
    }
}

extension View {
    /// The two questions the Coaching pane's packs ask before a write that cannot be taken back: the decline of
    /// a request and the close of an approved pack, each a centered alert that says what the write means.
    func coachingPackConfirmations(_ viewModel: CoachingPacksViewModel) -> some View {
        modifier(CoachingPackConfirmations(viewModel: viewModel))
    }
}

private struct CoachingPackConfirmations: ViewModifier {
    @Bindable var viewModel: CoachingPacksViewModel

    private typealias Copy = AppBranding.Coaches.CoachPacks

    func body(content: Content) -> some View {
        content
            .alert(item: $viewModel.declining,
                   title: { _ in Copy.declineTitle },
                   actions: { pack in
                       Button(AppBranding.Coaches.Dashboard.decline, role: .destructive) {
                           Task { await viewModel.decline(pack) }
                       }
                       Button(AppBranding.Coaches.Dashboard.keepRequest, role: .cancel) {}
                   },
                   message: { _ in Text(Copy.declineMessage) })
            .alert(item: $viewModel.closing,
                   title: { _ in Copy.closeTitle },
                   actions: { pack in
                       Button(Copy.close, role: .destructive) {
                           Task { await viewModel.close(pack) }
                       }
                       Button(Copy.keepPack, role: .cancel) {}
                   },
                   message: { _ in Text(Copy.closeMessage) })
    }
}

#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    let packs = MockCoachFixtures.packs(coaches: coaches, now: .now, callerIsCoach: true)
    let asked = [MockCoachFixtures.piotrPackRequestID, MockCoachFixtures.miaPackID].compactMap { packs[$0] }
    let layout = CoachingPacks(packs: asked)
    let viewModel = dependencies.makeCoachingPacksViewModel()
    let coaching = dependencies.makeCoachingDashboardViewModel()
    NavigationStack {
        ContentScreen {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.lg) {
                ForEach(layout.requests) { row in
                    CoachingPackRequestCard(row: row,
                                            moment: .now,
                                            format: SessionTimeFormat(),
                                            viewModel: viewModel,
                                            coaching: coaching)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                }
                CoachingPacksSection(rows: layout.held, viewModel: viewModel)
            }
        }
    }
}
