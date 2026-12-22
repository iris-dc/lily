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
    /// Where to PUT a coach photo and its small copy; needs no coach yet, so the become-a-coach flow uploads
    /// before the coach exists.
    func requestPhotoUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket
    /// The uploaded photo becomes the coach's last one; a repeat of an upload already added answers the coach as
    /// stored. `.photo(.limitReached)` for a coach who holds as many as one may.
    func addPhoto(_ payload: AddCoachPhotoPayload) async throws -> Coach
    /// Sets the order of the photos the coach holds; `ids` must be exactly theirs, or the backend names the race.
    func orderPhotos(_ ids: [String]) async throws -> Coach
    /// Removes one photo; an id the coach does not hold answers the coach as stored.
    func removePhoto(id: String) async throws -> Coach
}
