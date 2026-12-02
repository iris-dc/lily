import Foundation

nonisolated extension DesignTokens.Symbols {
    static let groups = "person.3"
    static let publicGroup = "globe"
    static let privateGroup = "lock"
    static let chat = "message"
    static let send = "paperplane.fill"
    /// Inviting a person directly (no links or codes).
    static let invite = "person.badge.plus"
    /// The invite sheet's name search.
    static let search = "magnifyingglass"
    static let report = "flag"
    static let block = "hand.raised"
    static let admin = "star.fill"
    static let owner = "crown.fill"
    static let more = "ellipsis.circle"
    static let info = "info.circle"
    static let failed = "exclamationmark.circle"
    static let edit = "pencil"
    static let leave = "rectangle.portrait.and.arrow.right"
    static let delete = "trash"
    /// Clearing a chat for the caller alone.
    static let clearChat = "eraser"
    static let copy = "doc.on.doc"
    static let reply = "arrowshape.turn.up.left"
    /// A group chat's mark on its Chats row and its info screen.
    static let groupChat = "bubble.left.and.bubble.right"
    /// The Chats tab's compose button.
    static let newChat = "square.and.pencil"
    /// Putting people into a group chat: the invite's glyph, since both bring a person in.
    static let addPeople = invite
    /// A group chat's invite link: its action on the info screen, and the mark of a link that no longer works.
    static let inviteLink = "link"
    /// Copy, once the link is on the pasteboard.
    static let copied = "checkmark"
    /// A picked and a pickable row of a people picker, as a poll marks its choices.
    static let picked = pollChosen
    static let pickable = pollChoice
}

nonisolated extension DesignTokens.Layout {
    static let avatarSmall: CGFloat = 28
    static let avatarMedium: CGFloat = 40
    /// The People card's stack (`AvatarStack`): how many circles stand for the list and how far each overlaps the
    /// one before it (a share of the diameter).
    static let peopleStackCount = 3
    static let avatarStackOverlap: CGFloat = 0.33
    /// Initials in an avatar are this share of its diameter, so every size reads the same.
    static let avatarInitialsFraction: CGFloat = 0.4
    /// A chat bubble grows to this share of the list's width before it wraps.
    static let bubbleMaxWidthFraction: CGFloat = 0.78
    static let unreadDotSize: CGFloat = 8
    static let groupBadgeMaxWidth: CGFloat = 140
    /// A tile in the Explore groups carousel, and how many rows of them scroll together.
    static let groupTileWidth: CGFloat = 250
    /// Three lines beside the mark: the name, the caption and the place.
    static let groupTileHeight: CGFloat = 84
    static let groupCarouselRows = 2
    /// Lines the preview card gives its title and caption once the row has become a column at accessibility sizes.
    static let accessibilityPreviewLines = 2
    /// Description lines on a Discover card.
    static let cardDescriptionLines = 2
    /// Within this many points of the end the chat list counts as scrolled to the bottom and follows new messages.
    static let atBottomThreshold: CGFloat = 24
    /// A fall of the transcript's bottom within this of what the composer said a sent draft gives back is the
    /// composer's, and the room is kept under the arriving row; any other fall is the keyboard's or the window's.
    static let composerGiveBackTolerance: CGFloat = 1
    /// Fixed slot above the oldest loaded message; the older-page spinner shows in it, so loading never shifts the rows.
    static let olderPageSlotHeight: CGFloat = 28
    /// Scrolling to within this many points of the top asks for the page before the oldest loaded message.
    static let olderPageTriggerDistance: CGFloat = 200
    /// Text inset inside a chat bubble.
    static let bubbleHorizontalPadding: CGFloat = DesignTokens.Spacing.md
    static let bubbleVerticalPadding: CGFloat = DesignTokens.Spacing.sm
    /// The coloured bar at the leading edge of a quote (in a bubble and in the composer's preview), and how many lines
    /// of the quoted text a bubble shows.
    static let quoteBarWidth: CGFloat = 3
    static let quoteExcerptLines = 2
}

nonisolated extension DesignTokens.Radius {
    static let bubble: CGFloat = 18
    /// The quote block inside a bubble: tighter than the bubble so it reads as an inset, not a second bubble.
    static let quote: CGFloat = 10
}

nonisolated extension DesignTokens.Opacity {
    /// The quote block's fill inside a bubble (white on the accent, ink on the surface), faint so the bubble stays one.
    static let quoteFill: Double = 0.16
    /// The accent wash on a message a tapped quote scrolled to.
    static let messageHighlight: Double = 0.22
}

nonisolated extension DesignTokens.Duration {
    /// How long the message a quote scrolled to stays washed in the accent.
    static let messageHighlight: TimeInterval = 1.2
}

nonisolated extension DesignTokens {
    /// How a row arriving in a transcript moves: a spring up from the bottom with a little bounce, grown from the
    /// sender's corner, as if it left the composer; what leaves (a discarded bubble) only fades and shrinks.
    enum MessageArrival {
        static let duration: TimeInterval = 0.25
        static let bounce: Double = 0.25
        static let scale: CGFloat = 0.8
    }

    /// The spring UIKit drives the keyboard with (mass 3, stiffness 1000, damping 500, its documented constants):
    /// the transcript's glide to the bottom runs on the same curve, so the rows travel with the keyboard instead of
    /// jumping under it.
    enum KeyboardSpring {
        static let mass: Double = 3
        static let stiffness: Double = 1_000
        static let damping: Double = 500
    }
}
