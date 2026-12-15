import Foundation
import Observation

/// The caller's finished coach sessions as Activity needs them: the ones they took and, for a coach, the ones
/// they gave, and the way to a session's own page. Observable, so the section redraws when a list behind it
/// changes.
protocol SessionHistoryReading: AnyObject, Observable {
    /// The confirmed sessions that have ended by `now` on both sides, the latest start first, as far back as the
    /// backend keeps bookings (`AppConfig.Coaches.bookingsLookback`).
    func sessions(now: Date) -> [ActivitySession]
    /// Reads what is stale behind the history. The caller's bookings are their store's, loaded by its rules and
    /// quietly: beside a list that answered before, a failure of that read is told where the bookings are shown.
    /// Thrown, for the screen to tell, and told by nobody else: a failed read of the sessions a coach gave, and
    /// `AppError.bookingsUnavailable` when a list has never answered for the caller (their bookings, or whether
    /// they are a coach), which is unread and no empty history. The load after such a failure is the screen's
    /// retry: it asks for the unread list again at once.
    func load() async throws
    /// Shows the session's own page on the Coaches tab, over the pane of the side the caller was on.
    func open(_ session: ActivitySession) async
}
