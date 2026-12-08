import Foundation

/// The session requests of a mock conversation (`booking_requested` rows), split from `MockChatRepository.swift`
/// under the type-body limit.
extension MockChatRepository {
    /// The backend posts one `booking_requested` row per request into the conversation of the two, as the booker,
    /// with the note as its text. Here the row is added when the conversation is read: once per booking, after
    /// every row the room already holds and never stamped earlier than the row before it, since a room's rows
    /// run forward in time.
    func addRequestRows(to group: SportGroup) {
        guard let bookings, group.isDirect, let counterpart = group.counterpart else { return }
        let known = Set((rooms[group.id] ?? []).compactMap(\.booking?.bookingId))
        let requests = bookings.requests(with: counterpart.userId).sorted { $0.createdAt < $1.createdAt }
        for booking in requests where !known.contains(booking.id) {
            let byCaller = booking.bookerId == MockCoachFixtures.callerMarker
            let lastSentAt = rooms[group.id]?.last?.sentAt ?? booking.createdAt
            let row = ChatMessage(id: nextID(in: group.id),
                                  groupId: group.id,
                                  senderUserId: byCaller ? callerID : booking.bookerId,
                                  senderName: byCaller ? callerName : booking.bookerName,
                                  kind: .bookingRequested,
                                  text: booking.note,
                                  sentAt: max(booking.createdAt, lastSentAt),
                                  booking: BookingRef(bookingId: booking.id,
                                                      offerName: booking.offer.name,
                                                      minutes: booking.offer.minutes,
                                                      startsAt: booking.startsAt))
            rooms[group.id, default: []].append(row)
            logger.debug(.chat, "Mock request row added to conversation \(group.id) for booking \(booking.id)")
        }
    }
}
