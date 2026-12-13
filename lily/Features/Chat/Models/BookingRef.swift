import Foundation

/// The `booking` a booking's row carries: which session it is about. A `booking_requested` row says no more (the
/// note, when the booker wrote one, is the row's `text`; the two names are the conversation's own). A
/// `booking_update` row also says what happened: where the two meet once the session's time is settled (an
/// approval, a new time accepted), which side called the session off on a cancellation, and the time that was
/// proposed on a row about a new time that is not the session's (one proposed, declined or taken back; the
/// session's own start is then the time it keeps). Each of those is absent on a request and on a row of a
/// backend that does not send it.
nonisolated struct BookingRef: Hashable, Codable, Sendable {
    let bookingId: String
    let offerName: String
    let minutes: Int
    /// The session's start as the row's event left it: the new one on a row that says a new time was accepted.
    let startsAt: Date
    let event: BookingEvent?
    let locationName: String?
    let latitude: Double?
    let longitude: Double?
    /// Where exactly the two meet at the place, in the coach's words.
    let meetingPoint: String?
    let cancelledBy: BookingRole?
    let proposedStartsAt: Date?
    let proposedEndsAt: Date?

    init(bookingId: String,
         offerName: String,
         minutes: Int,
         startsAt: Date,
         event: BookingEvent? = nil,
         locationName: String? = nil,
         latitude: Double? = nil,
         longitude: Double? = nil,
         meetingPoint: String? = nil,
         cancelledBy: BookingRole? = nil,
         proposedStartsAt: Date? = nil,
         proposedEndsAt: Date? = nil) {
        self.bookingId = bookingId
        self.offerName = offerName
        self.minutes = minutes
        self.startsAt = startsAt
        self.event = event
        self.locationName = locationName
        self.latitude = latitude
        self.longitude = longitude
        self.meetingPoint = meetingPoint
        self.cancelledBy = cancelledBy
        self.proposedStartsAt = proposedStartsAt
        self.proposedEndsAt = proposedEndsAt
    }

    var endsAt: Date { startsAt.addingTimeInterval(length) }

    /// The proposed time from its start to its end; the end is the row's, or the session's length after the
    /// proposed start where the row names the start alone. `nil` on a row that names no proposed time.
    var proposedTime: DateInterval? {
        guard let proposedStartsAt else { return nil }
        let end = proposedEndsAt ?? proposedStartsAt.addingTimeInterval(length)
        return DateInterval(start: proposedStartsAt, end: max(proposedStartsAt, end))
    }

    /// The place of the session, once the row names it with its spot: what Maps and the calendar are handed.
    var place: EventLocation? {
        guard let name = locationName.nonBlankTrimmed, let latitude, let longitude else { return nil }
        return EventLocation(name: name, coordinate: Coordinate(latitude: latitude, longitude: longitude))
    }

    private var length: TimeInterval { TimeInterval(minutes) * .minute }
}
