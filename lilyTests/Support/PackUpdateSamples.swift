import Foundation
@testable import lily

/// What a conversation, the inbox and a push tell of a pack of sessions, as the Phase 4 contract words it
/// (`coaches-contact-plan.md`, section 4.2 "Told") and Laurel writes it: the `pack_update` rows of
/// `ChatControllerIt.packRowJson`, the four inbox kinds of `InboxControllerIt.packJson` and the push data of
/// `PackUpdatePush`. Five private lessons for 200 euros; a row's sender is whoever acted.
extension ContractSamples {
    static let packID = "9ac00000-0000-4000-8000-000000000001"

    /// The person who asked: the row is theirs, and carries the pack, its coach, the offer, the size, the price
    /// and what happened.
    static let packRequestedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FC1","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"pack_update","sentAt":"2026-09-25T10:00:00Z","isDeleted":false,\#
    "pack":{"packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-9","offerName":"Private lesson",\#
    "sessions":5,"price":{"amount":200,"currencyCode":"EUR"},"event":"requested"}}
    """#
    /// The coach approved.
    static let packApprovedRow = packRow(of: "approved", by: coachSender)
    /// The coach declined.
    static let packDeclinedRow = packRow(of: "declined", by: coachSender)
    /// The person who asked took the request back.
    static let packCancelledRow = packRow(of: "cancelled", by: bookerSender)
    /// The coach closed a pack that ran: the row says which side closed it.
    static let packClosedRow = packRow(of: "closed", by: coachSender)
        .replacingOccurrences(of: #""event":"closed""#, with: #""event":"closed","closedBy":"coach""#)
    /// The person who asked closed it.
    static let packClosedByBookerRow = packRow(of: "closed", by: bookerSender)
        .replacingOccurrences(of: #""event":"closed""#, with: #""event":"closed","closedBy":"booker""#)
    /// An update a later phase names: an event this build does not know.
    static let packNewerUpdateRow = packRow(of: "paused", by: coachSender)
    /// A row of a backend that names the pack alone.
    static let packBareRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FC2","groupId":"d1","senderUserId":"sub-9","senderName":"Marta",\#
    "kind":"pack_update","sentAt":"2026-09-25T10:00:00Z","isDeleted":false,\#
    "pack":{"packId":"9ac00000-0000-4000-8000-000000000001"}}
    """#

    private static let bookerSender = #""senderUserId":"sub-2","senderName":"Piotr""#
    private static let coachSender = #""senderUserId":"sub-9","senderName":"Marta""#

    /// The request's row as `sender` posting `event`.
    private static func packRow(of event: String, by sender: String) -> String {
        packRequestedRow
            .replacingOccurrences(of: bookerSender, with: sender)
            .replacingOccurrences(of: #""event":"requested""#, with: #""event":"\#(event)""#)
    }

    /// `pack_requested` as `GET /api/me/inbox` answers it (`InboxControllerIt.PACK_REQUESTED_JSON`): to the coach.
    static let inboxPackRequested = inboxPack("01ARYZ6S41TSV4RRFFQ69G5FBB", "pack_requested", #""recipientRole":"coach""#)
    /// `pack_approved`: to the person who asked.
    static let inboxPackApproved = inboxPack("01ARYZ6S41TSV4RRFFQ69G5FBC", "pack_approved", #""recipientRole":"booker""#)
    /// `pack_declined`: to the person who asked.
    static let inboxPackDeclined = inboxPack("01ARYZ6S41TSV4RRFFQ69G5FBD", "pack_declined", #""recipientRole":"booker""#)
    /// `pack_closed`: to the coach, the person who asked having closed it.
    static let inboxPackClosed = inboxPack("01ARYZ6S41TSV4RRFFQ69G5FBE",
                                           "pack_closed",
                                           #""recipientRole":"coach","closedBy":"booker""#)
    /// A notice of a backend that names the three ids alone.
    static let inboxPackBare = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FBF","kind":"pack_approved","createdAt":"2026-09-25T10:00:00Z",\#
    "pack":{"packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-7","bookerId":"sub-1"}}
    """#

    /// The item's JSON: the pack's fixed part, then `tail` (the role, who closed).
    private static func inboxPack(_ id: String, _ kind: String, _ tail: String) -> String {
        #"""
        {"id":"\#(id)","kind":"\#(kind)","createdAt":"2026-09-25T10:00:00Z",\#
        "pack":{"packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-7","coachName":"Marta Kowalska",\#
        "bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson","sessions":5,\#
        "price":{"amount":200,"currencyCode":"EUR"},\#(tail)}}
        """#
    }

    /// The APNs body of a pack asked for, to the coach: the bookings' kind, the pack and its coach in place of
    /// a booking, and the side the device's user is on.
    static let pushPackRequested = #"""
    {"aps":{"alert":{"title":"New pack request","body":"Piotr · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach",\#
    "packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-7"}
    """#
    /// The APNs body of a pack approved, to the person who asked.
    static let pushPackApproved = #"""
    {"aps":{"alert":{"title":"Pack confirmed","body":"Marta Kowalska · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"booker",\#
    "packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-7"}
    """#
}
