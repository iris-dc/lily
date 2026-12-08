import SwiftUI

/// A session asked of a coach, in the conversation of the two: a system card on the surface colour (a plain fill,
/// as every row of a transcript) saying who asked for which offer, when the session would be, and the booker's
/// note when they wrote one. A tap opens the Coaching pane for the coach and My sessions for the person who asked.
/// In a transcript wider than a readable column (a conversation pushed on a regular width) it keeps to that column.
struct BookingRequestCard: View {
    let message: ChatMessage
    let booking: BookingRef
    /// The reader is the one who asked.
    let isOwn: Bool
    let now: Date
    let onOpen: () -> Void

    private typealias Copy = AppBranding.Coaches.Notice

    private static let personMarker = "\u{FFFC}1"
    private static let offerMarker = "\u{FFFC}2"

    var body: some View {
        Button(action: onOpen) {
            HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
                AvatarCircle(systemImage: DesignTokens.Symbols.coaches, size: DesignTokens.Layout.avatarMedium)
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    Text(Copy.requestedTitle)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                    sentence
                        .font(.body)
                    Label(SessionTimeFormat().session(from: booking.startsAt, to: booking.endsAt, relativeTo: now),
                          systemImage: DesignTokens.Symbols.time)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let note = message.text {
                        Text(AppBranding.Coaches.Dashboard.quoted(note))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: DesignTokens.Spacing.sm)
                Image(systemName: DesignTokens.Symbols.chevron)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(isOwn ? Copy.openSessions : Copy.openCoaching)
            }
            .inboxCard()
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(AccessibilityIdentifiers.bookingRequestCard(message.id))
        .readableColumn()
    }

    /// "**Piotr** asks for **Lesson**" for the coach, "You asked for **Private lesson**" for the one who asked:
    /// the names in bold wherever a language puts them.
    private var sentence: Text {
        let copy = isOwn
            ? Copy.youRequested(offer: Self.offerMarker)
            : Copy.requested(by: Self.personMarker, offer: Self.offerMarker)
        var text = AttributedString(copy)
        SentenceEmphasis.replace(Self.personMarker, with: message.senderName, in: &text)
        SentenceEmphasis.replace(Self.offerMarker, with: booking.offerName, in: &text)
        return Text(text)
    }
}
