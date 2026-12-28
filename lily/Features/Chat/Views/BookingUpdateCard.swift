import SwiftUI

/// What became of a session, in the conversation of the two, on the request card's surface: the caption says
/// what happened ("Session confirmed", "Request declined", "Session cancelled", "New time proposed", "New time
/// confirmed", "New time declined" or "New time withdrawn", "Session notes", "Request expired", "Request
/// withdrawn"), the line under it who and what as the reader sees it, then the day and hours: the session's
/// own, or on a proposal the proposed ones over the time they would replace. A session whose time is settled
/// (an approval, a new time accepted) also says where the two meet, and while it has neither ended nor been
/// called off or moved by a later row offers the way there and the calendar as controls of their own. A
/// proposed time that came to nothing is said in a lower voice. A tap anywhere else opens the session's own
/// page; no button stands for that.
struct BookingUpdateCard: View {
    let message: ChatMessage
    let booking: BookingRef
    /// The reader is whoever the row was posted as: the one who answered, cancelled, withdrew, proposed or
    /// wrote, and the person who asked on a request that reached its start unanswered, which nobody posted.
    let isOwn: Bool
    /// The conversation holds a later row that called this session off or moved it.
    var isSuperseded = false
    let now: Date
    let onOpen: () -> Void
    let onCalendar: () -> Void

    private var identifier: String { AccessibilityIdentifiers.bookingUpdateCard(message.id) }

    var body: some View {
        if !isSuperseded, let place = booking.wayThere(at: now) {
            BookingCardSurface(identifier: identifier, onOpen: onOpen) {
                lines
            } controls: {
                BookingUpdateControls(messageID: message.id, onDirections: { place.openInMaps() }, onCalendar: onCalendar)
            }
        } else {
            BookingCardSurface(identifier: identifier, onOpen: onOpen) { lines }
        }
    }

    @ViewBuilder private var lines: some View {
        BookingCardHead(title: booking.updateTitle ?? AppBranding.Coaches.BookingUpdate.updated,
                        sentence: sentence,
                        booking: booking,
                        now: now)
        if let replaced = booking.replacedTimeLine() {
            Text(replaced)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        if let placeLine = booking.placeLine {
            Label(placeLine, systemImage: DesignTokens.Symbols.location)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    /// The offer in bold, and the other person's name where the line names them.
    private var sentence: Text {
        let text = BookingCardSentence.text(person: message.shownSenderName, offer: booking.offerName) { person, offer in
            booking.updateSentence(isOwn: isOwn, person: person, offer: offer)
        }
        guard booking.keepsTheSessionAsItWas else { return text }
        return text.foregroundStyle(.secondary)
    }
}

/// The two things one does ahead of a confirmed session, on its card: the way there and the calendar. A
/// card's quiet capsules (`lilyCardButton(_:)`), as the same session's card on the lists has for its way there,
/// side by side while both fit on one line and under each other otherwise (`CardButtonsRow`: a longer language,
/// a large type size).
struct BookingUpdateControls: View {
    let messageID: String
    let onDirections: () -> Void
    let onCalendar: () -> Void

    var body: some View {
        CardButtonsRow {
            Button(action: onDirections) {
                Label(AppBranding.Coaches.SessionPage.directions, systemImage: DesignTokens.Symbols.directions)
            }
            .lilyCardButton()
            .accessibilityIdentifier(AccessibilityIdentifiers.bookingUpdateDirections(messageID))
            Button(action: onCalendar) {
                Label(AppBranding.Coaches.BookingUpdate.calendar, systemImage: DesignTokens.Symbols.addEvent)
            }
            .lilyCardButton()
            .accessibilityLabel(AppBranding.Coaches.SessionPage.addToCalendar)
            .accessibilityIdentifier(AccessibilityIdentifiers.bookingUpdateCalendar(messageID))
        }
    }
}

#if DEBUG
#Preview {
    let spot = AppConfig.Location.mockCenter
    let start = Date.now.addingTimeInterval(.day)
    let approved = BookingRef(bookingId: "b1",
                              offerName: "Lesson",
                              minutes: 60,
                              startsAt: start,
                              event: .approved,
                              locationName: "Park Tennis Club",
                              latitude: spot.latitude,
                              longitude: spot.longitude,
                              meetingPoint: "clubhouse door, court 3")
    let proposed = BookingRef(bookingId: "b1",
                              offerName: "Lesson",
                              minutes: 60,
                              startsAt: start,
                              event: .timeProposed,
                              proposedStartsAt: start.addingTimeInterval(.hour))
    let kept = BookingRef(bookingId: "b1", offerName: "Lesson", minutes: 60, startsAt: start, event: .timeDeclined)
    let lapsed = BookingRef(bookingId: "b2", offerName: "Lesson", minutes: 60, startsAt: start, event: .expired)
    let withdrawn = BookingRef(bookingId: "b3", offerName: "Lesson", minutes: 60, startsAt: start, event: .withdrawn)
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.md) {
            ForEach(Array([approved, proposed, kept, lapsed, withdrawn].enumerated()), id: \.offset) { index, booking in
                let message = ChatMessage(id: "m\(index)",
                                          groupId: "d1",
                                          senderUserId: "coach",
                                          senderName: "Marta",
                                          kind: .bookingUpdate,
                                          sentAt: .now,
                                          booking: booking)
                BookingUpdateCard(message: message, booking: booking, isOwn: false, now: .now, onOpen: {}, onCalendar: {})
            }
        }
        .padding()
    }
}
#endif
