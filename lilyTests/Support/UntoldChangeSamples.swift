import Foundation
@testable import lily

/// Laurel's JSON for the changes that used to be told to nobody: the three inbox kinds as `InboxControllerIt`
/// writes them (`BOOKING_EXPIRED_JSON`, `BOOKING_TIME_WITHDRAWN_JSON`, `PACK_CANCELLED_JSON`), the conversation's
/// `expired` row and the three pushes. An inbox sample is one of an older kind under its own id and kind: the
/// payloads are the ones those kinds carry.
extension ContractSamples {
    /// `booking_expired`, the copy of the person who asked: the booking and the side it was written for.
    static let inboxBookingExpired = inboxBookingApproved
        .replacingOccurrences(of: "01ARYZ6S41TSV4RRFFQ69G5FB3", with: "01ARYZ6S41TSV4RRFFQ69G5FBF")
        .replacingOccurrences(of: "booking_approved", with: "booking_expired")
    /// The coach's copy of the same lapse.
    static let inboxBookingExpiredToCoach = inboxBookingExpired
        .replacingOccurrences(of: #""recipientRole":"booker""#, with: #""recipientRole":"coach""#)
    /// The lapse of a request whose coach names no venue.
    static let inboxBookingExpiredWithoutVenue = inboxBookingExpired
        .replacingOccurrences(of: #""locationName":"Tennis Club Tiergarten","#, with: "")
    /// `booking_time_withdrawn`: to the side that was asked, with the start that had been proposed.
    static let inboxBookingTimeWithdrawn = inboxBookingTimeProposed
        .replacingOccurrences(of: "01ARYZ6S41TSV4RRFFQ69G5FB7", with: "01ARYZ6S41TSV4RRFFQ69G5FBG")
        .replacingOccurrences(of: "booking_time_proposed", with: "booking_time_withdrawn")
    /// `pack_cancelled`: to the coach, the pack's payload with no `closedBy`.
    static let inboxPackCancelled = inboxPackRequested
        .replacingOccurrences(of: "01ARYZ6S41TSV4RRFFQ69G5FBB", with: "01ARYZ6S41TSV4RRFFQ69G5FBH")
        .replacingOccurrences(of: "pack_requested", with: "pack_cancelled")

    /// The `expired` row of a conversation: the request reached its start unanswered. Nobody posted it; it
    /// stands in the name of the person who asked.
    static let bookingExpiredRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB8","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_update","sentAt":"2026-09-26T16:00:30Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","endsAt":"2026-09-26T17:00:00Z","event":"expired"}}
    """#

    /// The APNs body of a request that lapsed, to the coach: a booking update's kind and data.
    static let pushBookingExpired = #"""
    {"aps":{"alert":{"title":"Session request expired","body":"Piotr · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of a new time taken back, to the person who booked.
    static let pushBookingTimeWithdrawn = #"""
    {"aps":{"alert":{"title":"New time withdrawn","body":"Marta Kowalska · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"booker",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of a pack request taken back, to the coach: the pack in place of a booking.
    static let pushPackCancelled = #"""
    {"aps":{"alert":{"title":"Pack request withdrawn","body":"Piotr · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach",\#
    "packId":"9ac00000-0000-4000-8000-000000000001","coachId":"sub-7"}
    """#
}
