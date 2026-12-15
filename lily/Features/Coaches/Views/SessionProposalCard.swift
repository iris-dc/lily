import SwiftUI

/// The card of a new time that waits for an answer, directly under a session page's header: who proposes, the
/// proposed time, and under it the time the session has, named as what it would replace, so the change reads at
/// a glance; both name their day by its date. The side that answers gets Accept, the card's call to action,
/// which asks nothing, and Decline, which asks first; the side that proposed reads whose answer it waits for,
/// in the mark a pack's request says the same in (`SessionMark`), which goes on to a second line where the
/// card is too narrow for it, and may withdraw, which asks first too. The buttons are a card's
/// (`lilyCardButton(_:)`), as on the lists. The accent is on the mark, never on the words.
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

    /// Who proposes, the proposed time in full and the time it would replace.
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
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
    }

    /// The buttons stay as they are while an answer is out; the view model drops a second tap.
    @ViewBuilder private var answers: some View {
        switch proposed.part {
        case .answers:
            CardButtonsRow {
                AsyncButton(Copy.accept) { await viewModel.acceptProposal() }
                    .lilyCardButton(.primary)
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalAccept)
                Button(Copy.decline) { viewModel.askToDeclineProposal() }
                    .lilyCardButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalDecline)
            }
        case .waits:
            SessionActionRow {
                if let waiting = proposed.waitingLine {
                    SessionMark(standing: .waiting(waiting))
                        .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalWaiting)
                }
            } action: {
                Button(Copy.withdraw) { viewModel.askToWithdrawProposal() }
                    .lilyCardButton()
                    .accessibilityIdentifier(AccessibilityIdentifiers.sessionProposalWithdraw)
            }
        case .reads:
            EmptyView()
        }
    }
}
