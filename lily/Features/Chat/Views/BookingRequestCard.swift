import SwiftUI

/// A session asked of a coach, in the conversation of the two: a system card on the surface colour (a plain fill,
/// as every row of a transcript) saying who asked for which offer, when the session would be, and the booker's
/// note when they wrote one. Its whole surface is the tap, and no button stands for it: it opens the session's
/// own page on the Coaches tab, over the Coaching pane for the coach and over My sessions for the person who
/// asked. The surface is the one an update's card stands on (`BookingCardSurface`), so the two read as one family.
struct BookingRequestCard: View {
    let message: ChatMessage
    let booking: BookingRef
    /// The reader is the one who asked.
    let isOwn: Bool
    let now: Date
    let onOpen: () -> Void

    private typealias Copy = AppBranding.Coaches.Notice

    var body: some View {
        BookingCardSurface(identifier: AccessibilityIdentifiers.bookingRequestCard(message.id), onOpen: onOpen) {
            BookingCardHead(title: Copy.requestedTitle, sentence: sentence, booking: booking, now: now)
            if let note = message.text {
                Text(AppBranding.Coaches.Dashboard.quoted(note))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// "**Piotr** asks for **Lesson**" for the coach, "You asked for **Private lesson**" for the one who asked:
    /// the names in bold wherever a language puts them.
    private var sentence: Text {
        BookingCardSentence.text(person: message.shownSenderName, offer: booking.offerName) { person, offer in
            isOwn ? Copy.youRequested(offer: offer) : Copy.requested(by: person, offer: offer)
        }
    }
}
