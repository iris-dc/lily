import Foundation

/// Where a notice about a booking leads, whichever way it arrived: an inbox card, a tapped notification or the
/// request card in a conversation. A coach's notice lands on the Coaching pane, a booker's on My sessions.
protocol BookingNoticeOpening {
    /// `role` is the side the notice was addressed to; `source` names what asked, for the log.
    func open(for role: BookingRole, bookingID: String, from source: String) async
}
