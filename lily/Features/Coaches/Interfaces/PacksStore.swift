import Foundation
import Observation

/// The caller's packs on each side, kept for the app's lifetime: the ones they asked coaches for (`.booker`: My
/// sessions, a coach's page, the request sheet) and the ones asked of them as a coach (`.coach`: the Coaching
/// pane). Observable, so a screen redraws when a load or a write changes a side; cleared when the session ends.
/// What a pack has left is the backend's count of its sessions: a write on one of its sessions that this
/// device knows to be its own doing moves the count with it, and a side is read again whenever a booking
/// changed anywhere else, or changed here in a way the device cannot tell the list from.
protocol PacksStore: AnyObject, Observable {
    /// The caller's packs on one side, newest first, as the backend answers them; none for a side this build
    /// cannot name.
    func packs(as role: BookingRole) -> [SessionPack]
    /// What a list of that side shows: nothing before the first answer, the content, or why there is none.
    func listState(as role: BookingRole) -> ListState
    func isLoading(as role: BookingRole) -> Bool
    /// True from a failed load of that side until its next successful one.
    func loadFailed(as role: BookingRole) -> Bool
    /// An answer for that side landed since the last sign-in.
    func hasLoaded(as role: BookingRole) -> Bool
    /// One pack of the caller's, on whichever side they hold it.
    func pack(id: String) -> SessionPack?
    /// The pack the caller books their next session of this coach's offer from: approved, with a session left,
    /// the oldest first, so one pack is used up before the next is begun. `nil` when they hold none.
    func bookablePack(coachID: String, offerID: String) -> SessionPack?
    /// Loads one side once per `AppConfig.Lists.staleAfter`, or sooner when a booking or a pack changed anywhere
    /// or the caller changed. A guest has no packs: both sides are cleared without a request. A read made
    /// `quietly`, for a title or beside a screen that shows something else, reports no failure: the side's next
    /// read that is not quiet tells it, unless one answered first.
    func loadIfStale(as role: BookingRole, quietly: Bool) async
    /// Always asks the backend for one side (pull-to-refresh); `quietly` as for `loadIfStale`.
    func reload(as role: BookingRole, quietly: Bool) async
    /// A pack as a write just answered it: replaced in place on the side the caller holds it, or put where its
    /// age belongs. One the caller is no party to is left out. Sibling screens learn of the change.
    func apply(_ pack: SessionPack)
    /// How many list answers that side has taken in: what a write on a session notes before it is sent.
    func listAnswers(as role: BookingRole) -> Int
    /// A booking as its own write just made it, beside the booking as it was (`nil` for a request the caller's
    /// bookings did not hold): the pack its session came from, on the side the caller holds it, counts the
    /// session as the booking now stands. `answers` is that side's `listAnswers` when the write was sent: a
    /// list taken in since may hold the session already, so the count is left alone and the side owes a
    /// read. `previous` is the change counter before the write's answer was recorded; a side whose count
    /// was settled here stays fresh for that one change, so its own booking costs it no read.
    func countSession(_ booking: Booking, was before: Booking?, sentAfter answers: Int, recordedAfter previous: Int)
}

extension PacksStore {
    /// A screen that shows the side reads it aloud: a failure is reported.
    func loadIfStale(as role: BookingRole) async {
        await loadIfStale(as: role, quietly: false)
    }

    func reload(as role: BookingRole) async {
        await reload(as: role, quietly: false)
    }
}
