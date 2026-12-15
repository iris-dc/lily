import SwiftUI

extension Animation {
    /// The curve of a card leaving a list while the cards under it close the gap.
    static var cardsSettle: Animation { .easeInOut(duration: DesignTokens.Duration.cardsSettle) }
}

extension AnyTransition {
    /// For a section that arrives where cards are on their way to their places: it takes its room at once, waits
    /// while they are still close and fades in over the rest of their way, whole when they stand. Nothing of it
    /// shows through a card that passes over where it will be, and its room is not left empty once they rest.
    static var withCardsSettle: AnyTransition {
        let arrival = Animation.easeInOut(duration: DesignTokens.Duration.cardsSettleArrival)
            .delay(DesignTokens.Duration.cardsSettleArrivalDelay)
        return .asymmetric(insertion: .opacity.animation(arrival), removal: .opacity)
    }
}

extension View {
    /// On a column of cards in a scrolling page: when `cards` changes, the card that leaves fades out while the
    /// ones under it close the gap, and one that arrives fades in while room is made for it. `cards` names which
    /// cards stand where, by their identity, so a card whose words change moves nothing. Where nothing may move,
    /// the column stands as it will at once. Whatever makes the column shorter (a card that leaves, a section
    /// folded, a list shown shorter), its page never drops in one frame and never rests on empty room
    /// (`FootHold`): the column keeps what the page needs and gives it up along the settle, so the page glides
    /// to its new end; where nothing may move it cuts there. `foot` is what the page keeps under the column.
    func cardsSettle(on cards: some Equatable, over foot: CGFloat = DesignTokens.Layout.paneFoot) -> some View {
        modifier(CardsSettle(cards: cards, foot: foot))
    }
}

private struct CardsSettle<Cards: Equatable>: ViewModifier {
    let cards: Cards
    let foot: CGFloat
    @Environment(\.motion) private var motion
    /// How tall the column must be for its foot to stand at the foot of the scroll view, as it is scrolled now.
    @State private var reach: CGFloat?
    /// How much of a held height the column has given up: animated to all of it once the column is shorter.
    @State private var given: CGFloat = 0
    @State private var releases = FootReleases()

    func body(content: Content) -> some View {
        HeldFootLayout(reach: motion.allowsMovement ? reach : nil, under: foot, given: given) {
            content
                .animation(motion.allowsMovement ? .cardsSettle : nil, value: cards)
                .onGeometryChange(for: CGFloat.self) { proxy in
                    proxy.size.height
                } action: { stood, height in
                    if height < stood { release() }
                }
        }
        .onGeometryChange(for: CGFloat?.self) { proxy in
            // The scroll view's foot, seen from the column's top; in whole points, so the column is laid out
            // again only when the page has moved by one.
            proxy.bounds(of: .scrollView)?.maxY.rounded(.up)
        } action: { reach in
            self.reach = reach
        }
    }

    /// Gives up, along the settle, what the column kept when what it holds grew shorter.
    private func release() {
        guard motion.allowsMovement else { return }
        releases.begin()
        withAnimation(.cardsSettle) {
            given = 1
        } completion: {
            if releases.end() { given = 0 }
        }
    }
}
