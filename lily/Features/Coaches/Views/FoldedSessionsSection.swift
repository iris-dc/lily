import SwiftUI

/// A section of My sessions that stands folded to its heading until the caller opens it ("Called off", "Past"):
/// the heading with how many sessions the section holds, then, once it is open, a batch of their cards at a
/// time with "Show more" under them. How the section stands is the view model's; the bookings are the pane's
/// own agenda, laid out once a render. No section while it holds no session. Opened, the section brings its
/// first card into view where it landed under the foot of the screen (`reveal`), the heading still in sight
/// over it; one that arrives because a session was just called off fades in as the cards settle
/// (`withCardsSettle`). What the section shows more or less of (its heading's tap, "Show more", "Show less")
/// is a change to the cards of the pane's column, which moves it as it moves every card (`cardsSettle(on:)`):
/// the cards that arrive are uncovered from the heading down as they fade in, the ones that go are drawn in,
/// and what stands under them travels with the edge that covers them. The heading's tap asks for no animation
/// of its own: a page that is asked to scroll while its content changes on one does not move, and an opened
/// section could not bring its first card into view.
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
            VStack(alignment: .leading, spacing: 0) {
                FoldHeading(title: section.title,
                            count: count,
                            isOpen: fold.isOpen,
                            identifier: section.foldIdentifier,
                            turn: motion.allowsMovement ? .cardsSettle : nil) {
                    viewModel.toggle(section)
                }
                // What stands under the heading keeps its place while the section is folded, as nothing: its
                // bounds are what a change moves, and what they clip is what is uncovered or drawn in.
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                    cards(of: fold)
                    ShowMoreControls(hasMore: fold.hasMore(of: count),
                                     canShowLess: fold.canShowLess,
                                     moreIdentifier: section.moreIdentifier,
                                     lessIdentifier: section.lessIdentifier,
                                     onMore: { settling { viewModel.showMore(of: section) } },
                                     onLess: { settling { viewModel.showLess(of: section) } })
                        // One piece of geometry, which travels on the edge that covers the cards: the words
                        // that go fade on it, not where they stood, over a card.
                        .geometryGroup()
                }
                .clippedWithRoom(under: DesignTokens.Layout.foldClipRoom)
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

    /// The cards that are shown, a gap under the heading: clipped on their own, so the edge that uncovers a
    /// card or draws it in is the one "Show more" travels on, never a card showing through its words.
    private func cards(of fold: ListFold) -> some View {
        let shown = viewModel.shown(section, in: agenda)
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            ForEach(shown) { booking in
                card(booking)
                    .background {
                        // The first card's name on the page, which an opened section brings into view.
                        // It lies behind the card, so the card is its section's own whichever is first.
                        if booking.id == shown.first?.id {
                            Color.clear.id(FirstFoldedCard(section: section))
                        }
                    }
            }
        }
        .padding(.top, fold.isOpen ? DesignTokens.Spacing.md : 0)
        .clippedWithRoom(under: DesignTokens.Layout.foldClipRoom)
    }

    /// "Show more" and "Show less" ask for their change in one frame (`ShowMoreControls`), which stops the
    /// column's animation with it: where things may move, the change asks for the settle by name.
    private func settling(_ change: () -> Void) {
        if motion.allowsMovement {
            withAnimation(.cardsSettle, change)
        } else {
            change()
        }
    }
}

private extension View {
    /// As wide as its column whatever it holds, and clipped to that, its height and `room` more under it. An
    /// empty list has no width, and bounds that grew from none would uncover a card from its corner; what a
    /// card draws just outside itself stays whole at rest, and nothing shows further while the bounds move.
    func clippedWithRoom(under room: CGFloat) -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, room)
            .clipped()
            .padding(.bottom, -room)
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
