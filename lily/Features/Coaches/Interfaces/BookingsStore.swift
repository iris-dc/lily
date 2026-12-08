import Foundation
import Observation

/// The caller's bookings as the person who booked, kept for the app's lifetime: the one source for My sessions, the
/// review prompt and "Write a review" on a coach's page. Observable, so a screen redraws when a load or a write
/// changes it; cleared when the session ends.
protocol BookingsStore: AnyObject, Observable {
    /// By start, earliest first, as the backend answers them.
    var bookings: [Booking] { get }
    /// What My sessions shows: the spinner before the first answer, the content, or why there is none.
    var listState: ListState { get }
    var isLoading: Bool { get }
    /// True from a failed load until the next successful one.
    var loadFailed: Bool { get }
    /// An answer landed since the last sign-in.
    var hasLoaded: Bool { get }

    func booking(id: String) -> Booking?
    /// The first session with this coach the caller may review now: what "Write a review" on the coach's page opens.
    func bookingToReview(coachID: String) -> Booking?
    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when a booking changed anywhere or the caller changed.
    /// A guest has no bookings: the list is cleared without a request.
    func loadIfStale() async
    /// Always asks the backend (pull-to-refresh).
    func reload() async
    /// A booking as a write just answered it: replaced in place, or put where its start belongs. One the caller did
    /// not book is left out. Sibling screens learn of the change.
    func apply(_ booking: Booking)
}
