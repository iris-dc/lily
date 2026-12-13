import SwiftUI

/// The card of a new time that waits for an answer, directly under a session page's header: who proposes, the
/// proposed time, and under it the time the session has, named as what it would replace, so the change reads at
/// a glance; both name their day by its date. The side that answers gets Accept, which asks nothing, and
/// Decline, which asks first; the side that proposed reads whose answer it waits for and may withdraw, which
/// asks first too. The accent is on the mark, never on the words.
struct SessionProposalCard: View {
    let proposed: ProposedTime
    let viewModel: SessionPageViewModel

    private typealias Copy = AppBranding.Coaches.NewTime

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                Label {
                    lines(SessionTimeFormat())
                } icon: {
                    SessionProposalMark()
                }
                .labelStyle(.iconColumn)
                answers
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposal)
    }

    /// Who proposes, the proposed time in full, the time it would replace, and for the proposer whose answer
    /// is awaited.
    private func lines(_ format: SessionTimeFormat) -> some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(proposed.title)
                .font(LilyTheme.Fonts.itemTitle)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalTitle)
            Text(proposed.proposedLine(format))
                .font(.subheadline.weight(.semibold))
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalTime)
            Text(proposed.replacedLine(format))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalInstead)
            if let waiting = proposed.waitingLine {
                Text(waiting)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, DesignTokens.Spacing.xs)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalWaiting)
            }
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap.
    @ViewBuilder private var answers: some View {
        switch proposed.part {
        case .answers:
            SessionButtonRow {
                AsyncButton(Copy.accept) { await viewModel.acceptProposal() }
                    .lilyProminentButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalAccept)
                Button(Copy.decline) { viewModel.askToDeclineProposal() }
                    .lilyGlassButton(labelColor: .lilyInk)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalDecline)
            }
        case .waits:
            Button(Copy.withdraw) { viewModel.askToWithdrawProposal() }
                .lilyGlassButton(labelColor: .lilyInk)
                .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalWithdraw)
        case .reads:
            EmptyView()
        }
    }
}
