import Foundation
@testable import lily

/// The `booking_update` rows of a conversation as the Phase 2 contract words them
/// (`coaches-contact-plan.md`, section 2.2): today's four `booking` keys with `endsAt` and `event`, the place and
/// the meeting point on an approval, `cancelledBy` on a cancellation; the sender is whoever acted.
extension ContractSamples {
    /// The coach approved: the row carries where the two meet.
    static let bookingApprovedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB0","groupId":"d1","senderUserId":"sub-7","senderName":"Marta Kowalska",\#
    "kind":"booking_update","sentAt":"2026-09-25T11:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","endsAt":"2026-09-26T17:00:00Z","event":"approved",\#
    "locationName":"Tennis Club Tiergarten","latitude":52.5183,"longitude":13.3398,\#
    "meetingPoint":"clubhouse door, court 3"}}
    """#
    /// The coach declined: no place, nobody cancelled.
    static let bookingDeclinedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB1","groupId":"d1","senderUserId":"sub-7","senderName":"Marta Kowalska",\#
    "kind":"booking_update","sentAt":"2026-09-25T11:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","endsAt":"2026-09-26T17:00:00Z","event":"declined"}}
    """#
    /// The booker called it off: the row is theirs and says which side they are.
    static let bookingCancelledRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB2","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_update","sentAt":"2026-09-25T12:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","endsAt":"2026-09-26T17:00:00Z","event":"cancelled","cancelledBy":"booker"}}
    """#

    /// The coach called it off: the same row, posted by the coach as the coach.
    static let bookingCancelledByCoachRow = bookingCancelledRow
        .replacingOccurrences(of: #""cancelledBy":"booker""#, with: #""cancelledBy":"coach""#)
        .replacingOccurrences(of: #""senderUserId":"sub-2","senderName":"Piotr""#,
                              with: #""senderUserId":"sub-7","senderName":"Marta Kowalska""#)
    /// A side a newer backend names called it off.
    static let bookingCancelledByOperatorRow = bookingCancelledRow
        .replacingOccurrences(of: #""cancelledBy":"booker""#, with: #""cancelledBy":"operator""#)
    /// A cancellation that does not say which side it was.
    static let bookingCancelledBySomeoneRow = bookingCancelledRow
        .replacingOccurrences(of: #","cancelledBy":"booker""#, with: "")
    /// An update a later phase names (a pack of sessions approved): an event this build does not know.
    static let bookingNewerUpdateRow = bookingDeclinedRow
        .replacingOccurrences(of: #""event":"declined""#, with: #""event":"pack_approved""#)
}

/// The rows about a new time and about the notes as the Phase 3 contract words them (`coaches-contact-plan.md`,
/// section 3.1 "Told" and 3.2; the keys in the order Laurel's `ChatControllerIt` writes them): the session's
/// start and end as the event left them; the proposed start and end on a time proposed, declined or taken back;
/// the place and the meeting point on a time accepted, whose start is the new one; nothing more on the notes.
/// The sender is whoever acted, and no key says which side that is.
extension ContractSamples {
    /// The booker proposed the same hour a day later.
    static let bookingTimeProposedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB3","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_update","sentAt":"2026-09-25T13:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","event":"time_proposed","endsAt":"2026-09-26T17:00:00Z",\#
    "proposedStartsAt":"2026-09-27T16:00:00Z","proposedEndsAt":"2026-09-27T17:00:00Z"}}
    """#
    /// The coach took it: the session stands at the new time, and the row says where the two meet.
    static let bookingTimeAcceptedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB4","groupId":"d1","senderUserId":"sub-7","senderName":"Marta Kowalska",\#
    "kind":"booking_update","sentAt":"2026-09-25T14:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-27T16:00:00Z","event":"time_accepted","endsAt":"2026-09-27T17:00:00Z",\#
    "locationName":"Tennis Club Tiergarten","latitude":52.5183,"longitude":13.3398,\#
    "meetingPoint":"clubhouse door, court 3"}}
    """#
    /// The coach turned it down: the session keeps its time.
    static let bookingTimeDeclinedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB5","groupId":"d1","senderUserId":"sub-7","senderName":"Marta Kowalska",\#
    "kind":"booking_update","sentAt":"2026-09-25T14:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","event":"time_declined","endsAt":"2026-09-26T17:00:00Z",\#
    "proposedStartsAt":"2026-09-27T16:00:00Z","proposedEndsAt":"2026-09-27T17:00:00Z"}}
    """#
    /// The booker took their proposal back.
    static let bookingTimeWithdrawnRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB6","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_update","sentAt":"2026-09-25T14:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","event":"time_withdrawn","endsAt":"2026-09-26T17:00:00Z",\#
    "proposedStartsAt":"2026-09-27T16:00:00Z","proposedEndsAt":"2026-09-27T17:00:00Z"}}
    """#
    /// The coach wrote the session's notes: the row carries none of their text.
    static let bookingNotesRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB7","groupId":"d1","senderUserId":"sub-7","senderName":"Marta Kowalska",\#
    "kind":"booking_update","sentAt":"2026-09-26T19:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","event":"notes","endsAt":"2026-09-26T17:00:00Z"}}
    """#

    /// The coach proposed: the same row, posted by the coach.
    static let bookingTimeProposedByCoachRow = bookingTimeProposedRow
        .replacingOccurrences(of: #""senderUserId":"sub-2","senderName":"Piotr""#,
                              with: #""senderUserId":"sub-7","senderName":"Marta Kowalska""#)
    /// A proposal that names its start alone.
    static let bookingTimeProposedWithoutItsEndRow = bookingTimeProposedRow
        .replacingOccurrences(of: #","proposedEndsAt":"2026-09-27T17:00:00Z""#, with: "")
    /// A proposal from a backend that names no proposed time at all.
    static let bookingTimeProposedBareRow = bookingTimeProposedWithoutItsEndRow
        .replacingOccurrences(of: #","proposedStartsAt":"2026-09-27T16:00:00Z""#, with: "")
}
