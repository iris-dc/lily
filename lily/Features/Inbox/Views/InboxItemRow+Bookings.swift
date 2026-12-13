import SwiftUI

/// A notice about a booking: the coaches' glyph for the mark, what happened as the caption, who and what in one line
/// with the person and the offer in bold, the day and hours it is about (the session's, or the proposed ones over
/// the time they would replace on a new time proposed), and the place. A tap opens the session's own page, over
/// the Coaching pane for the booking's coach and over My sessions for the person who booked.
struct BookingNoticeCard: View {
    let item: InboxItem
    let booking: BookingNoticePayload
    let viewModel: InboxViewModel

    var body: some View {
        InboxOpenCard(item: item,
                      isBusy: viewModel.isBusy(item),
                      symbol: DesignTokens.Symbols.coaches,
                      openLabel: AppBranding.Coaches.SessionPage.open) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                if let title = BookingNoticePayload.title(for: item.kind) {
                    Text(title)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
                BookingNoticeSentence(kind: item.kind, booking: booking)
                    .font(.body)
                Label(booking.sessionLine(for: item.kind, now: viewModel.now()), systemImage: DesignTokens.Symbols.time)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let replaced = booking.replacedTimeLine(for: item.kind) {
                    Text(replaced)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Label(booking.locationName, systemImage: DesignTokens.Symbols.location)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } action: {
            Task { await viewModel.openBooking(for: item) }
        }
    }
}

/// "**Piotr** asks for **Lesson**": the person and the offer in bold inside the localized copy, wherever a
/// language puts them, as a conversation's card sets them (`BookingCardSentence`).
struct BookingNoticeSentence: View {
    let kind: InboxItemKind
    let booking: BookingNoticePayload

    var body: Text {
        BookingCardSentence.text(person: booking.personName(for: kind), offer: booking.offerName) { person, offer in
            booking.sentence(for: kind, person: person, offer: offer) ?? ""
        }
    }
}
