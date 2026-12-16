import SwiftUI

extension View {
    /// Names this section's place on the page for a landing made for a request: its heading's top, with a
    /// gap over it. The name lies behind the section, which stays its column's own.
    func landingPlace(_ section: SessionsLandingSection) -> some View {
        background {
            Color.clear
                .id(section)
                .padding(.top, -DesignTokens.Spacing.md)
        }
    }

    /// On My sessions' column: brings the heading of `section`, the one a landing was made for, to the top of
    /// the page's room, or as near as the page's length lets it, and says `then` that it did. `nil` asks for
    /// nothing: the page stays where it is, the folds' and the settle's alone.
    func landingShows(_ section: SessionsLandingSection?,
                      on page: ScrollViewProxy,
                      then shown: @escaping () -> Void) -> some View {
        modifier(SessionsLandingReveal(section: section, page: page, shown: shown))
    }
}

/// The page is asked in the frame after the one that laid the section out, as for an opened section's card
/// (`FrameAfter`). A pane that comes to stand with the section already there stands under the sheet that led
/// here: the page cuts to it, and the sheet uncovers it in place. For a card that arrives later the page moves
/// along the settle that makes room for the card, where things may move.
private struct SessionsLandingReveal: ViewModifier {
    let section: SessionsLandingSection?
    let page: ScrollViewProxy
    let shown: () -> Void
    @Environment(\.motion) private var motion
    @State private var frame = FrameAfter()

    func body(content: Content) -> some View {
        content.onChange(of: section, initial: true) { before, section in
            if let section { show(section, moving: before != section) }
        }
    }

    private func show(_ section: SessionsLandingSection, moving: Bool) {
        frame.run {
            shown()
            if moving, motion.allowsMovement {
                withAnimation(.cardsSettle) { page.scrollTo(section, anchor: .top) }
            } else {
                page.scrollTo(section, anchor: .top)
            }
        }
    }
}
