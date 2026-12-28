import SwiftUI

/// What "Get a pack" turns into once the request went through, in the frame a session request's page has: that
/// it was sent and that the coach approves each pack, the pack as a card with how the request stands, and Done.
/// A pack that turned out to be the caller's already says that instead, with what it has left, and its button
/// names where it leads: nothing was asked. Drawn from the pack as it was answered.
struct PackRequestSentPage: View {
    /// What the page says over the pack's card and on its button.
    nonisolated struct Words: Equatable {
        let title: String
        let caption: String
        let done: String

        /// A pack that is approved was approved before it was asked for here: the caller holds it. Any other
        /// is the request that was sent.
        init(for pack: SessionPack) {
            let copy = AppBranding.Coaches.PlayerPacks.self
            if pack.canClose(as: .booker) {
                title = copy.alreadyYours
                caption = MyPackListing(pack)?.countLine ?? copy.left(pack.remaining, of: pack.sessions)
                done = copy.sectionTitle
            } else {
                title = AppBranding.Coaches.RequestSent.title
                caption = copy.approval(pack.coachName)
                done = AppBranding.done
            }
        }
    }

    let pack: SessionPack
    let onDone: () -> Void

    var body: some View {
        let words = Words(for: pack)
        RequestSentFrame(title: words.title,
                         caption: words.caption,
                         identifier: AccessibilityIdentifiers.packRequestSent,
                         doneTitle: words.done,
                         onDone: onDone) {
            summary
        }
    }

    /// The pack as its card under "My packs" will show it: the coach, the offer, how many sessions for how
    /// much, and how the request stands.
    private var summary: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                InitialsBeside(name: pack.coachName) {
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                        Text(pack.coachName)
                            .font(LilyTheme.Fonts.itemTitle)
                        PackFactLines(offerLine: MyPackListing.offerLine(of: pack), countLine: pack.terms.termsLine)
                    }
                    .multilineTextAlignment(.leading)
                }
                standing
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier(AccessibilityIdentifiers.packRequestSentStatus)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.packRequestSentSummary)
    }

    /// A request waits; one whose answer was lost and found again may have been approved meanwhile. By the
    /// pack's own rules: what can be closed is approved, what can be taken back still waits.
    @ViewBuilder private var standing: some View {
        if pack.canClose(as: .booker) {
            SessionMark(text: AppBranding.Coaches.statusApproved, isConfirmed: true)
        } else if pack.canWithdraw(as: .booker) {
            SessionMark(standing: .waiting(AppBranding.Coaches.statusPending))
        }
    }
}

/// What a pack is of and what it holds, in the quiet lines a session's card has, on either side's card of a
/// pack: the offer with its length, then the pack's terms or what it has left, each beside its mark, and after
/// the count of an approved pack the meter of what is left.
struct PackFactLines: View {
    let offerLine: String
    let countLine: String
    /// The share of the pack's sessions still to book; `nil` draws no meter.
    var leftShare: Double?
    /// Names the count's line on a card whose lines are read one by one; `nil` where they are read as one.
    var countIdentifier: String?

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Label(offerLine, systemImage: DesignTokens.Symbols.coachOffers)
            countLabel
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
        .labelStyle(.iconColumn)
        .multilineTextAlignment(.leading)
    }

    /// A named line is one element that reads the count's words: the meter says the same and is not read.
    @ViewBuilder private var countLabel: some View {
        let label = Label {
            count
        } icon: {
            Image(systemName: DesignTokens.Symbols.playerPack)
        }
        if let countIdentifier {
            label
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(countLine)
                .accessibilityIdentifier(countIdentifier)
        } else {
            label
        }
    }

    /// The meter beside the words while both fit on one line, under them otherwise (a longer language, a
    /// large type size).
    @ViewBuilder private var count: some View {
        if let leftShare {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: DesignTokens.Spacing.sm) {
                    Text(countLine)
                    PackLeftMeter(share: leftShare)
                }
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(countLine)
                    // On a line of its own the meter stands in a line of the words, so what follows the
                    // lines is as far from it as from words.
                    Text(verbatim: AppBranding.lineHolder)
                        .hidden()
                        .accessibilityHidden(true)
                        .overlay(alignment: .leading) { PackLeftMeter(share: leftShare) }
                }
            }
        } else {
            Text(countLine)
        }
    }
}

#if DEBUG
#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    let packs = MockCoachFixtures.packs(coaches: coaches, now: .now, callerIsCoach: false)
    ContentScreen {
        if let pack = packs[MockCoachFixtures.callerPendingPackID] {
            PackRequestSentPage(pack: pack) {}
        }
    }
}
#endif
