import Foundation

/// The caller's own coach: the profile with its offers and general hours, and the schedule with its per-date hours.
protocol MyCoachRepository {
    /// The caller's coach with `weeklyHours`, or `nil` for someone who is no coach (the backend's `COACH_NOT_FOUND`).
    func coach() async throws -> Coach?
    /// Creates the caller's coach or replaces everything a coach may set; the rating and the counts stay.
    func save(_ draft: CoachDraft) async throws -> Coach
    /// The effective hours of `days` dates (1 to 14) from `day` in the coach's zone, with the pending and approved
    /// bookings in the range as the coach reads them.
    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule
    /// Gives one date hours of its own (none closes the day). Existing bookings are never touched. Refused for a
    /// date in the past or beyond the booking horizon.
    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws
    /// Returns a date to the general hours; a date without an override is fine.
    func resetHours(on day: CalendarDay) async throws
    /// Keeps `text` as what the coach usually sends with an approval; a blank text or none clears it. Throws
    /// `.coachNotFound` for someone who is no coach.
    func saveInvitation(_ text: String?) async throws
}
