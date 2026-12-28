import Foundation

#if DEBUG
/// The rows a mock conversation carries for the sessions and the packs of sessions asked between its two people
/// (`booking_requested`, `booking_update` and `pack_update` rows, and the coach's invitation), split from
/// `MockChatRepository.swift` under the type-body limit. Which rows a booking has earned is `MockBookingRows`,
/// which a pack `MockPackRows`.
extension MockChatRepository {
    /// The backend posts a row into the conversation of the two when a session is asked for, as the booker with
    /// the note as its text, and one for what becomes of it, as whoever acted: the coach's approval, then the
    /// coach's invitation as an ordinary message when the approval carried one, the coach's decline, a new time
    /// proposed and what became of it, a cancellation by either side, the booker's withdrawal of a request that
    /// still waited, the coach's notes. A request that reaches its start unanswered gets one in the booker's
    /// name, since nobody acted. It posts one for what becomes of a pack of sessions too: the request, the
    /// coach's answer, the request taken back, a close.
    /// Here the rows are added when the conversation is read, for every booking and every pack with that person
    /// as the coaches world has them by then, on the world's own clock, which is the one a request reads
    /// expired by: each row once (`postedBookingRows`), in the order they happened across the bookings and the
    /// packs, after every row the room already holds and never stamped earlier than the row before it, since a
    /// room's rows run forward in time.
    /// A row added this way is not posted, so three things the backend's row does are not mirrored: it neither
    /// starts the conversation nor moves it up Mine, it marks nothing unread (a lapse's row is unread for both
    /// sides on the backend), and it does not arrive live in a chat that is open.
    func addBookingRows(to group: SportGroup) {
        guard let bookings, group.isDirect, let counterpart = group.counterpart else { return }
        let moment = bookings.now()
        let ofPacks = bookings.packs(with: counterpart.userId)
            .flatMap { MockPackRows(pack: $0).postings(at: moment) }
            .map(MockCoachingPosting.pack)
        let ofBookings = bookings.requests(with: counterpart.userId).flatMap { booking in
            MockBookingRows(booking: booking,
                            invitation: bookings.invitationMessage(for: booking.id),
                            ended: bookings.endedProposals[booking.id] ?? [])
                .postings(at: moment)
                .map(MockCoachingPosting.booking)
        }
        let missing = (ofPacks + ofBookings).filter { !postedBookingRows.contains($0.key) }
        // By moment; two rows of one moment keep the order they were earned in: a pack's before a session's
        // (a session is taken from a pack that stands), the older booking's first.
        let inOrder = missing.enumerated().sorted { ($0.element.at, $0.offset) < ($1.element.at, $1.offset) }
        for (_, posting) in inOrder {
            switch posting {
            case .pack(let row): append(row, to: group.id)
            case .booking(let row): append(row, to: group.id)
            }
        }
    }

    /// The id the coach's invitation is stored under, derived from its booking as the backend derives it, so a
    /// repeat stores nothing new.
    static func invitationClientID(for bookingID: String) -> String {
        "invitation-\(bookingID)"
    }

    /// The row is sent as the side that acted; the caller's side is stored as a marker and reads as the caller.
    private func append(_ posting: MockBookingPosting, to groupID: String) {
        let (row, booking) = (posting.row, posting.booking)
        let byCoach = row.actor(of: booking) == .coach
        let (senderID, senderName) = byCoach ? (booking.coachId, booking.coachName) : (booking.bookerId, booking.bookerName)
        let byCaller = senderID == MockCoachFixtures.callerMarker
        let lastSentAt = rooms[groupID]?.last?.sentAt ?? booking.createdAt
        let message = ChatMessage(id: nextID(in: groupID),
                                  groupId: groupID,
                                  senderUserId: byCaller ? callerID : senderID,
                                  senderName: byCaller ? callerName : senderName,
                                  kind: row.kind,
                                  text: row.text(of: booking),
                                  clientMessageId: row.isInvitation ? Self.invitationClientID(for: booking.id) : nil,
                                  sentAt: max(posting.at, lastSentAt),
                                  booking: posting.payload)
        rooms[groupID, default: []].append(message)
        postedBookingRows.insert(posting.key)
        logger.debug(.chat, "Mock \(row.name) row added to conversation \(groupID) for booking \(booking.id)")
    }

    /// A pack's row is sent as the side that acted. The pack is the caller's reading of it, so the caller's
    /// seat already carries their id; their name is the one every row of theirs is sent under.
    private func append(_ posting: MockPackPosting, to groupID: String) {
        let pack = posting.pack
        let byCoach = posting.by == .coach
        let (senderID, senderName) = byCoach ? (pack.coachId, pack.coachName) : (pack.bookerId, pack.bookerName)
        let lastSentAt = rooms[groupID]?.last?.sentAt ?? pack.createdAt
        let message = ChatMessage(id: nextID(in: groupID),
                                  groupId: groupID,
                                  senderUserId: senderID,
                                  senderName: senderID == callerID ? callerName : senderName,
                                  kind: .packUpdate,
                                  sentAt: max(posting.at, lastSentAt),
                                  pack: posting.payload)
        rooms[groupID, default: []].append(message)
        postedBookingRows.insert(posting.key)
        logger.debug(.chat, "Mock \(posting.event.wireName) row added to conversation \(groupID) for pack \(pack.id)")
    }
}
#endif
