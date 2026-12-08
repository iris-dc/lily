import Foundation

/// The `booking` a `booking_requested` row carries: which session was asked for. The note, when the booker wrote
/// one, is the row's `text`; the two names are the conversation's own.
nonisolated struct BookingRef: Hashable, Codable, Sendable {
    let bookingId: String
    let offerName: String
    let minutes: Int
    let startsAt: Date

    var endsAt: Date { startsAt.addingTimeInterval(TimeInterval(minutes) * .minute) }
}
