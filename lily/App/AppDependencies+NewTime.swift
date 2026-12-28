import SwiftUI

/// What the page where a session's new time is picked takes from the composition root.
extension AppDependencies {
    /// The page of the starts a booking could move to, read from the bookings boundary. It is built for the
    /// entry on top of the Coaches path. When it leaves, the booking as it then stands goes to the session's
    /// page it was pushed over, by the way back its destination carries, and then that entry is popped, so the
    /// session's page shows what happened before any read of its own; a path that moved on meanwhile (the caller
    /// went back, a landing took the stack) is left as it is, and the session's page still takes the booking.
    func makeNewTimeViewModel(for destination: NewTimeDestination) -> NewTimeViewModel {
        let standing = navigation.coachesPath
        return NewTimeViewModel(destination: destination,
                                bookings: bookingRepository,
                                writer: bookingWriter,
                                changes: coachChanges,
                                errorCenter: errorCenter,
                                logger: logger,
                                stay: { [stays] in stays.current },
                                onLeave: { [navigation] booking in
                                    destination.handOver?.hand(booking)
                                    navigation.popCoaches(from: standing)
                                })
    }
}
