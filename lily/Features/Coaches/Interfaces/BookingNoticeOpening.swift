import Foundation

/// Where a notice about a booking leads, whichever way it arrived: an inbox card, a tapped notification or the
/// session's card in a conversation. It opens the session's own page over the pane of the side it was written
/// for: the Coaching pane for a coach's notice, My sessions for a booker's.
protocol BookingNoticeOpening {
    /// `role` is the side the notice was addressed to; `source` names what asked, for the log. `tellingTheLists`
    /// says whether the booking moved, so the coaches' lists are to read again: a notice is such news, a card
    /// that stands in a conversation is not.
    func open(for role: BookingRole, bookingID: String, from source: String, tellingTheLists: Bool) async
    /// A row that drew `booking` leads to the session's page, which opens on what the row showed: the caller's
    /// bookings hold only what they booked, so a session they gave has no other copy for the first frame. A
    /// row is no news, as a conversation's card is none.
    func openRow(of booking: Booking, as role: BookingRole, from source: String) async
}

extension BookingNoticeOpening {
    /// A notice that says a booking moved.
    func open(for role: BookingRole, bookingID: String, from source: String) async {
        await open(for: role, bookingID: bookingID, from: source, tellingTheLists: true)
    }

    /// The tap on a session's card in a conversation, read from `role`'s side. The card stands there whatever
    /// became of the session since: it is no news, and the coaches' lists are left as they are.
    func openCard(for role: BookingRole, bookingID: String) async {
        await open(for: role, bookingID: bookingID, from: "a conversation", tellingTheLists: false)
    }
}
