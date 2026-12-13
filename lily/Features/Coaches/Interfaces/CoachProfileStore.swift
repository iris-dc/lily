import Foundation
import Observation

/// The caller's own coach, kept for the app's lifetime: the one source for whether the Coaching segment shows and
/// for the profile, offers and hours editors, and where their writes go. Observable; cleared when the session ends.
protocol CoachProfileStore: AnyObject, Observable {
    /// The caller's coach with its general hours; `nil` for someone who is no coach, a guest, or before any answer
    /// or snapshot.
    var coach: Coach? { get }
    /// Whether the Coaching segment shows.
    var isCoach: Bool { get }
    var isLoading: Bool { get }
    /// True from a failed load until the next successful one.
    var loadFailed: Bool { get }
    /// The backend answered for the signed-in caller, coach or not; until then `coach` is the last run's snapshot.
    var hasLoaded: Bool { get }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when the caller changed or the caller's coach
    /// changed where the store did not get the answer (`markStale()`). An answer of "no coach" is held as long as
    /// any other; somebody's booking, cancel or review says nothing about the caller's own coach and costs no
    /// read. A guest has no coach: the store is cleared without a request.
    func loadIfStale() async
    func reload() async
    /// The caller's coach changed where this store did not get the answer (the account was renamed, and the
    /// coach is listed under its name): the next `loadIfStale` asks. Nothing is read now, since a save that
    /// follows a rename brings the answer itself. Nothing for someone who is no coach.
    func markStale()
    /// Creates the caller's coach from the become-a-coach flow's draft, once the backend has answered that the
    /// caller has none: a draft made before the device heard of the caller's coach must never take a stored
    /// profile's place, nor give its offers new ids. `prepare` runs between that answer and the save (the flow
    /// writes the account's name there, which must not happen for someone who is a coach already); answering
    /// false, having reported why, it ends the create. Answers the stored coach; `.existing` when the caller
    /// turned out to be a coach (`coach` then holds it and nothing was sent); `.nameRequired` when the backend
    /// wants a display name first, reported; `.notStored` when whether the caller is a coach could not be read,
    /// when `prepare` refused, or after a failed save, each reported.
    func create(_ draft: CoachDraft, after prepare: () async -> Bool) async -> CoachSaveOutcome
    /// Replaces everything a coach may set with a draft made from the stored coach. Answers the stored coach,
    /// `.nameRequired` when the backend wants a display name first, or `.notStored` after any other failure;
    /// both were reported.
    func save(_ draft: CoachDraft) async -> CoachSaveOutcome
    /// Gives one date hours of its own; answers whether it landed, a failure having been reported.
    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool
    /// Returns a date to the general hours; answers whether it landed, a failure having been reported.
    func resetHours(on day: CalendarDay) async -> Bool
    /// Keeps `text` as what the coach usually sends with an approval, and `coach` in step with it; a blank text
    /// or none clears it. Answers whether it landed, a failure having been reported; nothing is sent for someone
    /// who is no coach.
    func saveInvitation(_ text: String?) async -> Bool
}

extension CoachProfileStore {
    /// Whether the way into coaching is offered: to a guest, who signs in first, and to a caller the backend has
    /// answered is no coach. Not while that read is out or failed: the caller may be a coach this device has not
    /// heard of.
    func offersBecomingCoach(signedIn: Bool) -> Bool {
        !signedIn || (hasLoaded && !loadFailed && !isCoach)
    }
}
