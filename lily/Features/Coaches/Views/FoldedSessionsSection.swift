import SwiftUI

/// A section of My sessions that stands folded to its heading until the caller opens it ("Called off", "Past"):
/// the heading with how many sessions the section holds, then, once it is open, a batch of their cards at a
/// time with "Show more" under them. How the section stands is the view model's; the bookings are the pane's
/// own agenda, laid out once a render. No section while it holds no session. Opened, the section brings its
/// first card into view where it landed under the foot of the screen (`reveal`), the heading still in sight
/// over it; one that arrives because a session was just called off fades in as the cards settle
/// (`withCardsSettle`).
struct FoldedSessionsSection<Card: View>: View {
    let section: FoldedSessions
    /// The pane's bookings as it laid them out for this render.
    let agenda: SessionsAgenda
    let viewModel: MySessionsViewModel
    /// Scrolls the page the least that shows the view of that name whole.
    let reveal: (FoldedSessions) -> Void
    /// The card of a session that is shown, as the pane draws every session's card.
    @ViewBuilder let card: (Booking) -> Card
    @Environment(\.motion) private var motion

    var body: some View {
        let count = agenda.bookings(in: section).count
        if count >= 1 {
            let fold = viewModel.fold(of: section)
            let shown = viewModel.shown(section, in: agenda)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                FoldHeading(title: section.title,
                            count: count,
                            isOpen: fold.isOpen,
                            identifier: section.foldIdentifier) {
                    viewModel.toggle(section)
                }
                ForEach(shown) { booking in
                    card(booking)
                        .background {
                            // The first card's name on the page, which an opened section brings into view. It
                            // lies behind the card, so the card is its section's own whichever card is first.
                            if booking.id == shown.first?.id {
                                Color.clear.id(FirstFoldedCard(section: section))
                            }
                        }
                }
                ShowMoreControls(hasMore: fold.hasMore(of: count),
                                 canShowLess: fold.canShowLess,
                                 moreIdentifier: section.moreIdentifier,
                                 lessIdentifier: section.lessIdentifier,
                                 onMore: { viewModel.showMore(of: section) },
                                 onLess: { viewModel.showLess(of: section) })
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(section.identifier)
            .transition(motion.allowsMovement ? .withCardsSettle : .opacity)
            .onChange(of: fold.isOpen) { _, isOpen in
                if isOpen { reveal(section) }
            }
        }
    }
}

/// The name of a folding section's first card on the page: where the page goes when the section is opened.
nonisolated struct FirstFoldedCard: Hashable {
    let section: FoldedSessions
}

private extension FoldedSessions {
    var title: String {
        switch self {
        case .calledOff: AppBranding.Coaches.Sessions.calledOff
        case .past: AppBranding.Coaches.Sessions.past
        }
    }

    /// The section itself.
    var identifier: String {
        switch self {
        case .calledOff: AccessibilityIdentifiers.sessionsCalledOff
        case .past: AccessibilityIdentifiers.sessionsPast
        }
    }

    /// The heading that opens and folds it.
    var foldIdentifier: String {
        switch self {
        case .calledOff: AccessibilityIdentifiers.sessionsCalledOffFold
        case .past: AccessibilityIdentifiers.sessionsPastFold
        }
    }

    var moreIdentifier: String {
        switch self {
        case .calledOff: AccessibilityIdentifiers.sessionsCalledOffMore
        case .past: AccessibilityIdentifiers.sessionsPastMore
        }
    }

    var lessIdentifier: String {
        switch self {
        case .calledOff: AccessibilityIdentifiers.sessionsCalledOffLess
        case .past: AccessibilityIdentifiers.sessionsPastLess
        }
    }
}
