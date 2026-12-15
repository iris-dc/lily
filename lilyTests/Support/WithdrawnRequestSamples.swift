import Foundation
@testable import lily

/// Laurel's JSON for a request its author took back while it still waited, which is told as a withdrawal and
/// never as a cancelled session: the inbox kind, to the coach, the conversation's `withdrawn` row, sent as the
/// person who asked, and the push.
extension ContractSamples {
    /// `booking_withdrawn`: the payload the other booking kinds carry, written for the coach, with who took the
    /// request back.
    static let inboxBookingWithdrawn = inboxBookingCancelled
        .replacingOccurrences(of: "01ARYZ6S41TSV4RRFFQ69G5FB5", with: "01ARYZ6S41TSV4RRFFQ69G5FBJ")
        .replacingOccurrences(of: "booking_cancelled", with: "booking_withdrawn")
        .replacingOccurrences(of: #""recipientRole":"booker","cancelledBy":"coach""#,
                              with: #""recipientRole":"coach","cancelledBy":"booker""#)
    /// The same from a backend that leaves the side out.
    static let inboxBookingWithdrawnBySomeone = inboxBookingWithdrawn
        .replacingOccurrences(of: #","cancelledBy":"booker""#, with: "")

    /// The `withdrawn` row of a conversation: the row is the booker's and names no side, since only the person
    /// who asked can take a request back.
    static let bookingWithdrawnRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FBK","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_update","sentAt":"2026-09-25T12:00:00Z","isDeleted":false,\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","offerName":"Private lesson","minutes":60,\#
    "startsAt":"2026-09-26T16:00:00Z","event":"withdrawn","endsAt":"2026-09-26T17:00:00Z"}}
    """#

    /// The APNs body of a request taken back, to the coach: a booking update's kind and data.
    static let pushBookingWithdrawn = #"""
    {"aps":{"alert":{"title":"Request withdrawn","body":"Piotr · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
}
