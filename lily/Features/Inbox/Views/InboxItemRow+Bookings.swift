import SwiftUI

/// A notice about a booking: the stopwatch for the mark, what happened as the caption, who and what in one line
/// with the person and the offer in bold, the session's day and hours, and the place. A tap opens the Coaching
/// pane for a coach's notice and My sessions for a booker's.
struct BookingNoticeCard: View {
    let item: InboxItem
    let booking: BookingNoticePayload
    let viewModel: InboxViewModel

    private typealias Copy = AppBranding.Coaches.Notice

    var body: some View {
        InboxOpenCard(item: item,
                      isBusy: viewModel.isBusy(item),
                      symbol: DesignTokens.Symbols.coaches,
                      openLabel: booking.recipientRole == .coach ? Copy.openCoaching : Copy.openSessions) {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                if let title = BookingNoticePayload.title(for: item.kind) {
                    Text(title)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
                BookingNoticeSentence(kind: item.kind, booking: booking)
                    .font(.body)
                Label(booking.sessionLine(now: viewModel.now()), systemImage: DesignTokens.Symbols.time)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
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
/// language puts them.
struct BookingNoticeSentence: View {
    let kind: InboxItemKind
    let booking: BookingNoticePayload

    private static let personMarker = "\u{FFFC}1"
    private static let offerMarker = "\u{FFFC}2"

    var body: Text {
        let copy = booking.sentence(for: kind, person: Self.personMarker, offer: Self.offerMarker) ?? ""
        var text = AttributedString(copy)
        SentenceEmphasis.replace(Self.personMarker, with: booking.personName(for: kind), in: &text)
        SentenceEmphasis.replace(Self.offerMarker, with: booking.offerName, in: &text)
        return Text(text)
    }
}
