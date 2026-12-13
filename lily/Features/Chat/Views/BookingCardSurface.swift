import SwiftUI

/// The card a row of the coaches feature is drawn on in a conversation, shared by a session's request, what became
/// of it and what became of a pack: the coaches mark, the card's lines and a chevron on the surface colour (a
/// plain fill, as every row of a transcript). The whole surface is one button that opens what the card is about
/// (the session's own page, or the pane a pack stands on), and VoiceOver reads it as one element, ending in
/// `openLabel`, which says where the tap leads in words. A card with controls keeps their room under its lines and stands them over it as buttons of their
/// own, so a tap on one is never the card's. In a transcript wider than a readable column (a conversation pushed
/// on a regular width) the card keeps to that column.
struct BookingCardSurface<Lines: View, Controls: View>: View {
    let identifier: String
    /// What the chevron says the tap opens.
    let openLabel: String
    let onOpen: () -> Void
    private let lines: () -> Lines
    private let controls: (() -> Controls)?

    init(identifier: String,
         openLabel: String = AppBranding.Coaches.SessionPage.open,
         onOpen: @escaping () -> Void,
         @ViewBuilder lines: @escaping () -> Lines,
         @ViewBuilder controls: @escaping () -> Controls) {
        self.identifier = identifier
        self.openLabel = openLabel
        self.onOpen = onOpen
        self.lines = lines
        self.controls = controls
    }

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                    AvatarCircle(systemImage: DesignTokens.Symbols.coaches, size: DesignTokens.Layout.avatarMedium)
                    VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs, content: lines)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: DesignTokens.Spacing.sm)
                    Image(systemName: DesignTokens.Symbols.chevron)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(openLabel)
                }
                // The room of the controls: drawn over it, outside the button, they are their own hit targets.
                if let controls {
                    controls()
                        .hidden()
                        .accessibilityHidden(true)
                }
            }
            .inboxCard()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(identifier)
        .overlay(alignment: .bottomLeading) {
            if let controls {
                controls().padding(DesignTokens.Layout.bookingCardInset)
            }
        }
        .readableColumn()
    }
}

extension BookingCardSurface where Controls == EmptyView {
    /// A card that is its lines alone.
    init(identifier: String,
         openLabel: String = AppBranding.Coaches.SessionPage.open,
         onOpen: @escaping () -> Void,
         @ViewBuilder lines: @escaping () -> Lines) {
        self.identifier = identifier
        self.openLabel = openLabel
        self.onOpen = onOpen
        self.lines = lines
        controls = nil
    }
}

/// The lines every booking card begins with: what happened as the caption, who and what in one sentence, and the
/// day and hours the card is about (`BookingRef.timeLine`: the session's, or the proposed ones on a proposal).
/// They join the card's column one by one, so a card adds its own lines after them.
struct BookingCardHead: View {
    let title: String
    let sentence: Text
    let booking: BookingRef
    let now: Date

    var body: some View {
        Text(title)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(.secondary)
        sentence
            .font(.body)
        Label(booking.timeLine(now: now), systemImage: DesignTokens.Symbols.time)
            .font(.subheadline)
            .foregroundStyle(.secondary)
    }
}

/// A booking card's sentence with the person and the offer in bold, wherever a language puts them: a
/// conversation's card and the inbox's notice of a booking.
enum BookingCardSentence {
    private static let personMarker = "\u{FFFC}1"
    private static let offerMarker = "\u{FFFC}2"

    /// `copy` words the sentence round the two stand-ins it is handed, which the names then replace.
    static func text(person: String, offer: String, copy: (_ person: String, _ offer: String) -> String) -> Text {
        var text = AttributedString(copy(personMarker, offerMarker))
        SentenceEmphasis.replace(personMarker, with: person, in: &text)
        SentenceEmphasis.replace(offerMarker, with: offer, in: &text)
        return Text(text)
    }
}
