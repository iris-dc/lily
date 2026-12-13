import Foundation

/// A session's own page, pushed by value: the booking's id, the side the opener says the caller is on, and the
/// booking as the opener holds it for the first frame.
nonisolated struct SessionDestination: Hashable, Sendable {
    let bookingID: String
    let role: BookingRole
    /// The booking as the list that opened the page holds it; `nil` when the opener knows the id alone (a notice).
    let preview: Booking?

    init(bookingID: String, role: BookingRole, preview: Booking? = nil) {
        self.bookingID = bookingID
        self.role = role
        self.preview = preview
    }

    /// From a card that draws the booking, so the page opens on what the card showed.
    init(booking: Booking, role: BookingRole) {
        self.init(bookingID: booking.id, role: role, preview: booking)
    }
}
