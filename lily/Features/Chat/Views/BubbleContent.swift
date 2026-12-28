import SwiftUI

/// What a bubble holds: the quoted original above, the attachments between, the words below, each only when there is
/// one, stacked by `QuoteStack` so a short message still hugs its words. Pictures and videos alone are the bubble
/// themselves (no fill, no padding, the bubble's own corner radius; `BubbleFill.standsAlone` decides), a file card sits
/// on the fill. Web addresses in the words are links (`MessageLinks`); where a tap leads is the transcript's
/// (`MessageLinkOpener`). Plain fills, never glass: a chat scrolls dozens of these at once.
struct BubbleContent<Media: View>: View {
    let text: String
    let quote: ReplyQuote?
    let isQuoteDeleted: Bool
    let own: Bool
    /// The kinds of the message's attachments in their order; `media` draws them all, tiles and cards alike.
    let attachmentKinds: [AttachmentKind]
    let onTapQuote: (ReplyQuote) -> Void
    @ViewBuilder let media: () -> Media

    var body: some View {
        if isMediaOnly {
            media()
                .clipShape(.rect(cornerRadius: DesignTokens.Radius.bubble))
        } else {
            QuoteStack {
                if let quote {
                    QuoteBlock(quote: quote, isDeleted: isQuoteDeleted, own: own)
                        .onTapGesture { onTapQuote(quote) }
                }
                if hasAttachments {
                    media()
                        .environment(\.galleryCornerRadius, DesignTokens.Radius.quote)
                        .clipShape(.rect(cornerRadius: DesignTokens.Radius.quote))
                }
                if !text.isEmpty {
                    // A link is underlined in the bubble's own ink: the accent would vanish on the caller's fill.
                    Text(MessageLinks.shared.attributed(text))
                        .tint(BubbleInk(own: own).primary)
                }
            }
            .bubbleFill(own: own)
        }
    }

    private var hasAttachments: Bool { !attachmentKinds.isEmpty }

    private var isMediaOnly: Bool {
        BubbleFill.standsAlone(kinds: attachmentKinds, hasText: !text.isEmpty, hasQuote: quote != nil)
    }
}

extension View {
    /// Body text on a plain rounded fill: accent with white text for the caller, surface with ink for the others.
    func bubbleFill(own: Bool) -> some View {
        let ink = BubbleInk(own: own)
        return font(.body)
            .foregroundStyle(ink.primary)
            .padding(.horizontal, DesignTokens.Layout.bubbleHorizontalPadding)
            .padding(.vertical, DesignTokens.Layout.bubbleVerticalPadding)
            .background(ink.background, in: .rect(cornerRadius: DesignTokens.Radius.bubble))
    }

    /// A row of the transcript: the content may take `bubbleMaxWidthFraction` of the list and hugs its side. Lifted
    /// under its menu the row keeps its square corners: the system's rounded ones cut what stands in one, the last
    /// character of the line under the bubble.
    func bubbleRow(side: Alignment) -> some View {
        frame(maxWidth: .infinity, alignment: side)
            .transcriptFraction(DesignTokens.Layout.bubbleMaxWidthFraction, alignment: side)
            .frame(maxWidth: .infinity, alignment: side)
            .contentShape(.contextMenuPreview, .rect)
    }
}

/// The time under the last bubble of a sender's run, an unsent bubble's included.
struct MessageTimestamp: View {
    let date: Date

    var body: some View {
        Text(date, format: .dateTime.hour().minute())
            .font(.caption2)
            .foregroundStyle(.secondary)
    }
}
