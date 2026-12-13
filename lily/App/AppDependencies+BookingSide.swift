import Foundation

extension AppDependencies {
    /// How a booking's row of a conversation places its reader: by the room's rows, then by the caller's own
    /// bookings and coach as the stores hold them.
    var bookingSides: BookingSideReader {
        BookingSideReader(identity: identity, bookings: myBookings, coach: myCoach, logger: logger)
    }
}
