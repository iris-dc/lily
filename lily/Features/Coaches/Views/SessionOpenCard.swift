import SwiftUI

/// A session's card as one tap target: a tap anywhere on it that is not one of its buttons opens the session's
/// page, so nothing on the card leads anywhere else by mistake. The card is the app's glass card as one button
/// (`OpenableCard`), which answers the finger; its lines are what assistive technology reads as the way there.
/// Under them stands the card's last row (`CardActionsRow`), whose buttons are their own.
struct SessionOpenCard<Lines: View, Actions: View, Chat: View>: View {
    /// The card's own identifier.
    let identifier: String
    /// The identifier of the button that opens the session.
    let openIdentifier: String
    /// The room between the lines and the last row.
    var spacing = DesignTokens.Spacing.sm
    /// Set apart by an accent hairline: the one card that says "this one first".
    var standsApart = false
    let onOpen: () -> Void
    @ViewBuilder let lines: () -> Lines
    @ViewBuilder let actions: () -> Actions
    @ViewBuilder let chat: () -> Chat

    /// The card's last row, as the room it keeps and as the controls laid over that room.
    private typealias LastRow = CardActionsRow<Actions, Chat>

    var body: some View {
        OpenableCard(identifier: openIdentifier,
                     inset: DesignTokens.Layout.cardInset,
                     onOpen: onOpen) { (room: CardControlsRoom<LastRow>) in
            GlassCard {
                VStack(alignment: .leading, spacing: spacing) {
                    lines()
                        .frame(maxWidth: .infinity, alignment: .leading)
                    room
                }
            }
            .overlay {
                if standsApart { rim }
            }
        } controls: {
            CardActionsRow(actions: actions, chat: chat)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
    }

    /// Part of the card, so it is held and let go with it.
    private var rim: some View {
        RoundedRectangle(cornerRadius: DesignTokens.Radius.card)
            .strokeBorder(Color.lilyAccent.opacity(DesignTokens.Opacity.nextSessionRim),
                          lineWidth: DesignTokens.Layout.nextSessionRim)
    }
}

extension SessionOpenCard where Chat == EmptyView {
    /// A card without the circle that opens a conversation.
    init(identifier: String,
         openIdentifier: String,
         spacing: CGFloat = DesignTokens.Spacing.sm,
         standsApart: Bool = false,
         onOpen: @escaping () -> Void,
         @ViewBuilder lines: @escaping () -> Lines,
         @ViewBuilder actions: @escaping () -> Actions) {
        self.init(identifier: identifier,
                  openIdentifier: openIdentifier,
                  spacing: spacing,
                  standsApart: standsApart,
                  onOpen: onOpen,
                  lines: lines,
                  actions: actions,
                  chat: { EmptyView() })
    }
}

/// A card's last row: what the card says and offers from its leading edge, and at its trailing end the circle
/// that opens the conversation with the person the card is about, in that one place on every card that has it,
/// its edge on the card's content edge. At the accessibility type sizes a row cannot hold both: the circle
/// joins the stack of what the card offers, as its last, and leaves the card's whole width to what stands
/// over it.
struct CardActionsRow<Actions: View, Chat: View>: View {
    @ViewBuilder let actions: () -> Actions
    @ViewBuilder let chat: () -> Chat
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Layout.cardControlStackGap) {
                actions()
                chat()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .center, spacing: DesignTokens.Layout.cardControlGap) {
                actions()
                    .frame(maxWidth: .infinity, alignment: .leading)
                chat()
            }
        }
    }
}

/// The circle on a card that opens the conversation with the person the card is about. It keeps its look while
/// the conversation opens; a second tap is dropped by whoever opens it.
struct CardChatButton: View {
    let identifier: String
    let open: () async -> Void

    var body: some View {
        AsyncButton(action: open, label: { Image(systemName: DesignTokens.Symbols.chat) })
            .lilyCardIconButton()
            .accessibilityLabel(AppBranding.People.message)
            .accessibilityIdentifier(identifier)
    }
}
