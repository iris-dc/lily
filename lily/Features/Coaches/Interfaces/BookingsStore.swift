import Foundation
import Observation

/// The caller's bookings as the person who booked, kept for the app's lifetime: the one source for My sessions, the
/// review prompt and "Write a review" on a coach's page. Observable, so a screen redraws when a load or a write
/// changes it; cleared when the session ends. It holds each copy with the stay of the app it was read in and
/// reads one again where a word on it asks (`BookingHolding`).
protocol BookingsStore: AnyObject, Observable, BookingHolding {
    /// By start, earliest first, as the backend answers them.
    var bookings: [Booking] { get }
    /// What My sessions shows: nothing before the first answer, the content, or why there is none.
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
    /// A guest has no bookings: the list is cleared without a request. A read made `quietly`, beside a screen that
    /// shows something else, reports no failure: the next read that is not quiet tells it, unless one answered
    /// first.
    func loadIfStale(quietly: Bool) async
    /// Always asks the backend, also within the wait after a failed load (pull-to-refresh, a screen's retry);
    /// `quietly` as for `loadIfStale`.
    func reload(quietly: Bool) async
    /// Hands over the failure a quiet read kept for the next reader, which is then told by no later read: for a
    /// screen that tells what the failure means itself. `nil` where none is kept.
    @discardableResult
    func takeUntoldFailure() -> (any Error)?
    /// A booking as a write just answered it: replaced in place, or put where its start belongs. One the caller did
    /// not book is left out. Sibling screens learn of the change.
    func apply(_ booking: Booking)
}

extension BookingsStore {
    /// A screen that shows the bookings reads them aloud: a failure is reported.
    func loadIfStale() async {
        await loadIfStale(quietly: false)
    }

    func reload() async {
        await reload(quietly: false)
    }
}
