import Foundation

/// Decodes the backend's `Message` directly: same keys, same optionality, except that missing `attachments` read as
/// none (the field arrived after the first rooms shipped). A `poll` message carries its poll instead of words; a
/// `message_pinned` note carries the pinned message's quote in `replyTo`; a `booking_requested` row carries the
/// session asked for in `booking` and the booker's note as its `text`. Ids are server ULIDs, so their string order is their time
/// order; every store sorts by `id`.
nonisolated struct ChatMessage: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let groupId: String
    let senderUserId: String
    /// The sender's name when the message was sent; the timeline prefers the current one from the roster.
    let senderName: String
    /// The sender's account was deleted (the deletion contract's tombstone, mapped by `Tombstone`); distinct from
    /// `isDeleted`, this message's own deletion. Absent unless true.
    let deleted: Bool?
    let kind: MessageKind
    /// Absent on system rows, on deleted messages and on a message that is its pictures alone.
    let text: String?
    /// The game an `event_created` row points at.
    let eventId: String?
    /// The tournament a tournament note points at, and the match a result or a dispute names.
    let tournamentId: String?
    let matchId: String?
    /// The id the sender chose, echoed so the optimistic bubble can be replaced; absent on system rows.
    let clientMessageId: String?
    let sentAt: Date
    let isDeleted: Bool
    /// The message this one answers, as snapshotted when it was stored; absent on plain messages and on tombstones.
    let replyTo: ReplyQuote?
    /// The pictures (later videos and files) sent with the message, with presigned links; empty on a tombstone.
    let attachments: [Attachment]
    /// The question, options and counts of a `poll` message as of the answer it came in; absent on a tombstone.
    let poll: Poll?
    /// The session a `booking_requested` row is about; absent on every other row and on a tombstone.
    let booking: BookingRef?

    private enum CodingKeys: String, CodingKey {
        case id, groupId, senderUserId, senderName, deleted, kind, text, eventId, tournamentId, matchId, clientMessageId
        case sentAt, isDeleted, replyTo, attachments, poll, booking
    }

    init(id: String,
         groupId: String,
         senderUserId: String,
         senderName: String,
         deleted: Bool? = nil,
         kind: MessageKind = .text,
         text: String? = nil,
         eventId: String? = nil,
         tournamentId: String? = nil,
         matchId: String? = nil,
         clientMessageId: String? = nil,
         sentAt: Date,
         isDeleted: Bool = false,
         replyTo: ReplyQuote? = nil,
         attachments: [Attachment] = [],
         poll: Poll? = nil,
         booking: BookingRef? = nil) {
        self.id = id
        self.groupId = groupId
        self.senderUserId = senderUserId
        self.senderName = senderName
        self.deleted = deleted
        self.kind = kind
        self.text = text
        self.eventId = eventId
        self.tournamentId = tournamentId
        self.matchId = matchId
        self.clientMessageId = clientMessageId
        self.sentAt = sentAt
        self.isDeleted = isDeleted
        self.replyTo = replyTo
        self.attachments = attachments
        self.poll = poll
        self.booking = booking
    }

    /// Key for key like the synthesized decoder, except that missing `attachments` are none: every fixture and
    /// contract sample from before attachments must keep decoding.
    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(id: try container.decode(String.self, forKey: .id),
                  groupId: try container.decode(String.self, forKey: .groupId),
                  senderUserId: try container.decode(String.self, forKey: .senderUserId),
                  senderName: try container.decode(String.self, forKey: .senderName),
                  deleted: try container.decodeIfPresent(Bool.self, forKey: .deleted),
                  kind: try container.decode(MessageKind.self, forKey: .kind),
                  text: try container.decodeIfPresent(String.self, forKey: .text),
                  eventId: try container.decodeIfPresent(String.self, forKey: .eventId),
                  tournamentId: try container.decodeIfPresent(String.self, forKey: .tournamentId),
                  matchId: try container.decodeIfPresent(String.self, forKey: .matchId),
                  clientMessageId: try container.decodeIfPresent(String.self, forKey: .clientMessageId),
                  sentAt: try container.decode(Date.self, forKey: .sentAt),
                  isDeleted: try container.decode(Bool.self, forKey: .isDeleted),
                  replyTo: try container.decodeIfPresent(ReplyQuote.self, forKey: .replyTo),
                  attachments: try container.decodeIfPresent([Attachment].self, forKey: .attachments) ?? [],
                  poll: try container.decodeIfPresent(Poll.self, forKey: .poll),
                  booking: try container.decodeIfPresent(BookingRef.self, forKey: .booking))
    }

    var isSystem: Bool { !kind.isWrittenByMember }
    var hasAttachments: Bool { !attachments.isEmpty }
    /// A member's message still on screen: what Reply, Pin and Delete act on.
    var isLiveMemberMessage: Bool { !isDeleted && !isSystem }
    /// The pictures and videos in the gallery's order; files are cards.
    var media: [Attachment] { GalleryLayout.partition(attachments.map(\.kind)).media.map { attachments[$0] } }

    func isSent(by userID: String?) -> Bool {
        userID != nil && senderUserId == userID
    }

    /// The same message with `poll` as its state: a vote's answer or a refresh replacing the counts held.
    func replacingPoll(_ poll: Poll) -> ChatMessage {
        ChatMessage(id: id,
                    groupId: groupId,
                    senderUserId: senderUserId,
                    senderName: senderName,
                    deleted: deleted,
                    kind: kind,
                    text: text,
                    eventId: eventId,
                    tournamentId: tournamentId,
                    matchId: matchId,
                    clientMessageId: clientMessageId,
                    sentAt: sentAt,
                    isDeleted: isDeleted,
                    replyTo: replyTo,
                    attachments: attachments,
                    poll: poll,
                    booking: booking)
    }

    /// The same row after a delete: the text, the quote, the pictures, the poll and the booking are gone, the bubble
    /// stays as a tombstone.
    func markingDeleted() -> ChatMessage {
        ChatMessage(id: id,
                    groupId: groupId,
                    senderUserId: senderUserId,
                    senderName: senderName,
                    deleted: deleted,
                    kind: kind,
                    eventId: eventId,
                    tournamentId: tournamentId,
                    matchId: matchId,
                    clientMessageId: clientMessageId,
                    sentAt: sentAt,
                    isDeleted: true)
    }
}
