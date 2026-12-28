import SwiftUI

/// A notice about a booking: the coaches' glyph for the mark, what happened as the caption, who and what in one line
/// with the person and the offer in bold (of a request that reached its start unanswered, what became of it, as
/// the side that reads it is told; of one taken back, who took it back), the day and hours it is about (the
/// session's, or the proposed ones over the time they would replace on a new time proposed), and the venue
/// where the session has one. A tap opens the session's own page, over the Coaching pane for the booking's coach
/// and over My sessions for the person who booked.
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
                if let venue = booking.venueName {
                    Label(venue, systemImage: DesignTokens.Symbols.location)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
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

#if DEBUG
#Preview("Lapsed and taken back") {
    let dependencies = AppDependencies.makeMock()
    let viewModel = dependencies.makeInboxViewModel()
    let start = Date.now - .hour
    let session = BookingNoticePayload(bookingId: "b1",
                                       coachId: "coach",
                                       coachName: "Marta Kowalska",
                                       bookerId: "booker",
                                       bookerName: "Piotr",
                                       offerName: "Private lesson",
                                       minutes: 60,
                                       startsAt: start,
                                       locationName: "Park Tennis Club",
                                       recipientRole: .booker,
                                       proposedStartsAt: start + .day)
    let pack = PackNoticePayload(packId: "p1",
                                 coachId: "coach",
                                 bookerId: "booker",
                                 coachName: "Marta Kowalska",
                                 bookerName: "Piotr",
                                 offerName: "Private lesson",
                                 sessions: 5,
                                 price: Price(amount: 210, currencyCode: "EUR"),
                                 recipientRole: .coach)
    let items = [
        InboxItem(id: "i1", kind: .bookingExpired, createdAt: start, booking: session),
        InboxItem(id: "i2", kind: .bookingTimeWithdrawn, createdAt: start, booking: session),
        InboxItem(id: "i3", kind: .packCancelled, createdAt: start, pack: pack),
        InboxItem(id: "i4", kind: .bookingWithdrawn, createdAt: start, booking: session),
    ]
    ContentScreen {
        ScrollView {
            VStack(spacing: DesignTokens.Spacing.md) {
                ForEach(items) { InboxItemRow(item: $0, viewModel: viewModel) }
            }
            .padding()
        }
    }
}
#endif
