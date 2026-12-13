import Foundation

/// The page where another start is picked for a session, pushed by value over the session's own page: the
/// booking as that page holds it, whose starts are read, the side the caller is on, and the way back for the
/// booking as the page of starts leaves it. Which page this is the booking and the side say alone: the way back
/// is how the two pages meet, and no part of the value.
nonisolated struct NewTimeDestination: Hashable, Sendable {
    let booking: Booking
    let role: BookingRole
    /// Where the page of starts hands the booking when it leaves; `nil` for one opened over no session's page.
    let handOver: SessionHandOver?

    init(booking: Booking, role: BookingRole, handOver: SessionHandOver? = nil) {
        self.booking = booking
        self.role = role
        self.handOver = handOver
    }

    static func == (lhs: NewTimeDestination, rhs: NewTimeDestination) -> Bool {
        lhs.booking == rhs.booking && lhs.role == rhs.role
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(booking)
        hasher.combine(role)
    }
}

/// The way back from a page pushed over a session's page: the booking as that page's write left it reaches the
/// session's page at once, before any read of its own. The route's value carries it, since a pushed page is
/// built from that value alone; whoever makes one holds the session's page weakly. Bound to the main actor, so
/// the value that carries it stays `Sendable`.
@MainActor final class SessionHandOver {
    private let take: (Booking?) -> Void

    init(_ take: @escaping (Booking?) -> Void) {
        self.take = take
    }

    /// Hands `booking` to the session's page: the booking as it now stands, or `nil` for one the backend no
    /// longer has for the caller.
    func hand(_ booking: Booking?) {
        take(booking)
    }
}
