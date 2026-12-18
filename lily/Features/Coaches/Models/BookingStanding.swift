import Foundation

/// A screen's own copy of a booking and the stay of the app it was read in (`AppStays`).
nonisolated struct BookingCopy: Equatable, Sendable {
    let booking: Booking
    /// `nil` for a copy the screen was handed and has not read itself: whoever handed it over read it in a
    /// stay the screen does not know, so it counts as older than any.
    let stay: Int?

    /// Whether the copy was read in `stay` or after it.
    func isNoOlder(than stay: Int) -> Bool {
        self.stay.map { $0 >= stay } ?? false
    }
}

/// How a booking stands for a word the caller gave on it (`BookingWordGating`).
nonisolated enum BookingStanding: Equatable, Sendable {
    /// As the caller saw it: the word is written on this copy, which is no older than the word.
    case stands(Booking)
    /// Otherwise than the caller saw it, as given here: nothing is written on their word.
    case moved(Booking)
    /// The screen holds no copy any more: nothing to judge the word against, so nothing is written.
    case gone
    /// The copy is older than the word and could not be read, which was reported: nothing is written on it.
    case unread
}

/// A list of bookings as the backend answered it, with the stay of the app it was asked for in.
nonisolated struct BookingsRead: Equatable, Sendable {
    let bookings: [Booking]
    let stay: Int
}

/// The stay of the app each copy in a list of bookings was read in: the list's own, and the bookings read or
/// answered one at a time since.
nonisolated struct BookingStamps: Equatable, Sendable {
    private var list = 0
    private var single: [String: Int] = [:]

    /// The whole list was read in `stay`.
    mutating func listRead(in stay: Int) {
        (list, single) = (stay, [:])
    }

    /// One booking was read, or answered by a write, in `stay`.
    mutating func bookingRead(_ bookingID: String, in stay: Int) {
        single[bookingID] = stay
    }

    func stay(of bookingID: String) -> Int {
        single[bookingID] ?? list
    }
}
