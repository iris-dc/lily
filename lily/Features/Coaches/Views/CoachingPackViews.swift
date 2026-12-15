import SwiftUI

/// One request for a pack on the Coaching pane, under "To answer" beside the session requests: who asks (their
/// initials and name, with the line that this is a pack they ask for), which offer, the pack's terms beside the
/// pack's mark, and how long ago they asked; under those Approve, the card's call to action, Decline, which asks
/// first, and at the row's end the circle that opens the conversation with them, where a session's request has
/// its own. A pack has no page, so the card itself opens nothing; who asks leads to their profile, the one
/// place a coach can look a stranger up from before answering.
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
                CoachingPackPerson(row: row, caption: AppBranding.Coaches.CoachPacks.asksForPack)
                facts
                CardActionsRow {
                    CardButtonsRow {
                        answers
                    }
                } chat: {
                    CoachingChatButton(packRequest: row, viewModel: coaching)
                }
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

    /// The buttons stay as they are while an answer is out; the view model drops a second tap.
    @ViewBuilder private var answers: some View {
        AsyncButton(Copy.approve) { _ = await viewModel.approve(row.pack) }
            .lilyCardButton(.primary)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackApprove(row.id))
        Button(Copy.decline) { viewModel.askToDecline(row.pack) }
            .lilyCardButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackDecline(row.id))
    }
}

/// Who a pack's card on the Coaching pane is about, as the way to their profile: a pack has no page that
/// would lead there. One button to assistive technology, which reads the header's lines; someone whose account
/// is gone opens nothing.
private struct CoachingPackPerson: View {
    let row: CoachingPackRow
    let caption: String?

    var body: some View {
        NavigationLink(value: UserProfileDestination(userId: row.client.id, displayName: row.client.name)) {
            CoachingPersonHeader(person: row.client, caption: caption)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(row.client.isDeleted)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingPackPerson(row.id))
    }
}

/// "Packs" on the Coaching pane, after the sessions still to come: the approved packs clients hold with the
/// coach, the newest first, each on a card of its own by the pack's id, so one that is closed fades out of the
/// list. No section while nobody holds one.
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
                        .transition(.opacity)
                }
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingPacks)
            .transition(.opacity)
        }
    }
}

/// One approved pack a client holds: who holds it; then the offer and what the pack has left, in the lines the
/// pack's card under "My packs" has for the person who holds it (the count's words beside the pack's mark, then
/// the small meter of the same), and the quiet close, which asks first. The card itself opens nothing; who
/// holds the pack leads to their profile.
struct CoachingPackCard: View {
    let row: CoachingPackRow
    let viewModel: CoachingPacksViewModel

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                CoachingPackPerson(row: row, caption: nil)
                PackFactLines(offerLine: row.offerLine,
                              countLine: row.left,
                              leftShare: row.pack.leftShare,
                              countIdentifier: AccessibilityIdentifiers.coachingPackLeft(row.id))
                SessionActionRow {
                    EmptyView()
                } action: {
                    Button(AppBranding.Coaches.CoachPacks.close) { viewModel.askToClose(row.pack) }
                        .lilyCardButton()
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
