import Foundation

/// Coaches as anyone may read them, signed in or not: the list, a coach's page, the starts of an offer and the
/// reviews. Failures arrive as `AppError`, ready for the popup.
protocol CoachRepository {
    /// Listed coaches ranked around the position (or a signed-in caller's home area), at most
    /// `AppConfig.Coaches.listLimit`, each with `nextFreeAt`; `type` narrows on the server, everything else is
    /// filtered on the device.
    func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach]
    /// Also a paused coach, so a client with a booking can still open the page. Throws `AppError.coachNotFound` for
    /// one that is gone, deleted or suspended.
    func coach(id: String) async throws -> Coach
    /// The starts of one offer over `days` dates (1 to 14) from `day`, both in the coach's zone; a paused coach's are
    /// all taken. Throws `.coachNotFound` or `.offerNotFound`.
    func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots
    /// A page of reviews, newest first; `cursor` is the last page's `nextCursor`, `nil` for the first.
    func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview>
}
