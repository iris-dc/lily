import Foundation
import Observation

/// The bookings a write just answered for the caller as their coach. The Coaching pane reads its list and keeps it
/// in no store, so a write made on another screen (a new time answered on the session's page) reaches the pane
/// here: it draws the answer in place of the older copy its list holds, until the list is read again. Observable,
/// so the pane and its title redraw when an answer arrives.
protocol CoachSideAnswers: AnyObject, Observable {
    /// The booking as a write answered it after the change counter stood at `version`: newer than a list read
    /// at that count. `nil` when no write has answered the booking since.
    func answer(to bookingID: String, after version: Int) -> Booking?
    /// Keeps `booking` as a write answered it; `version` is the count that write brought the change counter to.
    func keep(_ booking: Booking, at version: Int)
}
