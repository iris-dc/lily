import Foundation
import Testing
@testable import lily

/// Laurel's own JSON for the booking notices, copied from its strict-JSON suites (each sample names the suite it
/// is from): the booking request's body, the nine booking inbox items, the conversation's request row, the booking
/// pushes and the two refusals the app gained a code for.
extension ContractSamples {
    /// A body `POST /api/coaches/{coachId}/bookings` accepts, with a priced offer (`BookingControllerIt`).
    static let bookingRequestBody = #"""
    {"clientBookingId":"B00C1E00-0000-4000-8000-000000000001","offerId":"0A1B2C3D-4E5F-4A6B-8C7D-9E0F1A2B3C4D",\#
    "startsAt":"2026-12-08T17:00:00Z","note":"  First session. I would like to work on my backhand. ",\#
    "minutes":60,"price":{"amount":45,"currencyCode":"EUR"}}
    """#
    /// The same for a free offer without a note: no `price`, no `note`.
    static let freeBookingRequestBody = #"""
    {"clientBookingId":"b00c1e00-0000-4000-8000-000000000001","offerId":"0a1b2c3d-4e5f-4a6b-8c7d-9e0f1a2b3c4d",\#
    "startsAt":"2026-12-08T17:00:00Z","minutes":45}
    """#
    /// `booking_requested` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_REQUESTED_JSON`).
    static let inboxBookingRequested = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB2","kind":"booking_requested","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"coach"}}
    """#
    /// `booking_approved` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_APPROVED_JSON`).
    static let inboxBookingApproved = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB3","kind":"booking_approved","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker"}}
    """#
    /// `booking_declined` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_DECLINED_JSON`).
    static let inboxBookingDeclined = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB4","kind":"booking_declined","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker"}}
    """#
    /// `booking_cancelled` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_CANCELLED_JSON`).
    static let inboxBookingCancelled = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB5","kind":"booking_cancelled","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker","cancelledBy":"coach"}}
    """#
    /// `booking_reminder` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_REMINDER_JSON`).
    static let inboxBookingReminder = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB6","kind":"booking_reminder","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"coach"}}
    """#
    /// `booking_time_proposed` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_TIME_PROPOSED_JSON`):
    /// the session's start, and the start that is proposed.
    static let inboxBookingTimeProposed = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB7","kind":"booking_time_proposed","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"coach","proposedStartsAt":"2026-09-27T16:00:00Z"}}
    """#
    /// `booking_time_accepted` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_TIME_ACCEPTED_JSON`).
    static let inboxBookingTimeAccepted = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB8","kind":"booking_time_accepted","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker","proposedStartsAt":"2026-09-27T16:00:00Z"}}
    """#
    /// `booking_time_accepted` as the accept announces it: the booking has moved by then, so its start is the
    /// proposed one too. The fixture above keeps the old start beside it.
    static let inboxBookingTimeAcceptedMoved = inboxBookingTimeAccepted
        .replacingOccurrences(of: #""startsAt":"2026-09-26T16:00:00Z""#, with: #""startsAt":"2026-09-27T16:00:00Z""#)
    /// `booking_time_declined` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_TIME_DECLINED_JSON`).
    static let inboxBookingTimeDeclined = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FB9","kind":"booking_time_declined","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker","proposedStartsAt":"2026-09-27T16:00:00Z"}}
    """#
    /// `booking_notes` as `GET /api/me/inbox` answers it (`InboxControllerIt.BOOKING_NOTES_JSON`): the booking's
    /// payload alone, none of the notes.
    static let inboxBookingNotes = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FBA","kind":"booking_notes","createdAt":"2026-09-25T10:00:00Z",\#
    "booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001","coachId":"sub-7",\#
    "coachName":"Marta Kowalska","bookerId":"sub-1","bookerName":"Piotr","offerName":"Private lesson",\#
    "minutes":60,"startsAt":"2026-09-26T16:00:00Z","locationName":"Tennis Club Tiergarten",\#
    "recipientRole":"booker"}}
    """#
    /// The `booking_requested` row of a conversation, with the note as its text (`ChatControllerIt.BOOKING_REQUESTED_ROW_JSON`).
    static let bookingRequestedRow = #"""
    {"id":"01ARYZ6S41TSV4RRFFQ69G5FAV","groupId":"d1","senderUserId":"sub-2","senderName":"Piotr",\#
    "kind":"booking_requested","text":"First session","sentAt":"2026-09-25T10:00:00Z",\#
    "isDeleted":false,"booking":{"bookingId":"b00c1e00-0000-4000-8000-000000000001",\#
    "offerName":"Private lesson","minutes":60,"startsAt":"2026-09-26T16:00:00Z"}}
    """#
    /// The APNs body of `booking_update.requested.toCoach`, as `ApnsPushSender.payload` builds it.
    static let pushBookingRequested = #"""
    {"aps":{"alert":{"title":"New session request","body":"Piotr · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of `booking_update.approved.toBooker`, as `ApnsPushSender.payload` builds it.
    static let pushBookingApproved = #"""
    {"aps":{"alert":{"title":"Session confirmed","body":"Marta Kowalska · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"booker",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of `booking_update.cancelled.toCoach`, as `ApnsPushSender.payload` builds it.
    static let pushBookingCancelledToCoach = #"""
    {"aps":{"alert":{"title":"Session cancelled","body":"Piotr · Private lesson"},"sound":"default",\#
    "thread-id":"bookings"},"kind":"booking_update","recipientRole":"coach","bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of a new time proposed, to the booker: the kind and the data are a booking update's.
    static let pushBookingTimeProposed = #"""
    {"aps":{"alert":{"title":"New time proposed","body":"Marta Kowalska · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"booker",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of the session's notes written, to the booker.
    static let pushBookingNotes = #"""
    {"aps":{"alert":{"title":"Session notes added","body":"Marta Kowalska · Private lesson"},\#
    "sound":"default","thread-id":"bookings"},"kind":"booking_update","recipientRole":"booker",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of `booking_reminder.toBooker`, as `ApnsPushSender.payload` builds it.
    static let pushBookingReminder = #"""
    {"aps":{"alert":{"title":"Marta Kowalska · Private lesson","body":"Starts in an hour at Tennis Club Tiergarten"},\#
    "sound":"default","thread-id":"reminders"},"kind":"booking_reminder","recipientRole":"booker",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The APNs body of `booking_reminder.toCoach`, as `ApnsPushSender.payload` builds it.
    static let pushBookingReminderToCoach = #"""
    {"aps":{"alert":{"title":"Piotr · Private lesson","body":"Starts in an hour at Tennis Club Tiergarten"},\#
    "sound":"default","thread-id":"reminders"},"kind":"booking_reminder","recipientRole":"coach",\#
    "bookingId":"b00c1e00-0000-4000-8000-000000000001"}
    """#
    /// The body of `409 OFFER_CHANGED`.
    static let offerChangedRefusal = #"""
    {"code":"OFFER_CHANGED","message":"This offer has changed; check it and ask again"}
    """#
    /// The body of `409 DISPLAY_NAME_REQUIRED`, what `PUT /api/me/coach` answers a caller under the default name.
    static let displayNameRequiredRefusal = #"""
    {"code":"DISPLAY_NAME_REQUIRED","message":"Set your display name before you save a coach profile"}
    """#
    /// The body of `404 REVIEW_NOT_FOUND`.
    static let reviewNotFoundRefusal = #"""
    {"code":"REVIEW_NOT_FOUND","message":"No review with id 01ARYZ6S41TSV4RRFFQ69G5FAV"}
    """#

    /// A sample read as plain JSON, so a test compares the wire's keys and values with what the app encodes.
    static func jsonObject(from json: String, sourceLocation: SourceLocation = #_sourceLocation) throws -> [String: Any] {
        let object = try JSONSerialization.jsonObject(with: Data(json.utf8))
        return try #require(object as? [String: Any], sourceLocation: sourceLocation)
    }
}
