import Foundation

#if DEBUG
/// The caller's own coach in the mock: the profile, the schedule and the per-date hours, by the backend's rules.
extension MockCoachRepository: MyCoachRepository {
    func coach() async throws -> Coach? {
        try requireCaller()
        logger.debug(.coaches, "Mock own coach served")
        return storedCoaches[MockCoachFixtures.callerMarker].map { read($0, asOwner: true) }
    }

    /// Like the backend: a draft its validation refuses, an offer's packs among it, is a bare `400`, which reads
    /// as the route's fallback (a draft without a spot is one: the area is required, the venue is not), and an
    /// account still under the default name is `DISPLAY_NAME_REQUIRED`; an offer that a pack holds can be
    /// neither removed nor given another length (`+PackRules`); a save creates the coach under the caller's id
    /// or replaces what a coach may set (the venue, the meeting point, which is taken only together with a
    /// venue, and each offer's packs among it), stores the account's name with it and keeps the rating, the
    /// counts and the usual invitation, which has a route of its own.
    func save(_ draft: CoachDraft) async throws -> Coach {
        let caller = try requireCaller()
        guard draft.issues.isEmpty, draft.offers.allSatisfy(\.hasValidPacks), let coordinate = draft.coordinate else {
            throw AppError.coachUpdateFailed
        }
        let name = try await callerName()
        try requireHeldOffersStay(in: draft.offers)
        let marker = MockCoachFixtures.callerMarker
        let saved = (storedCoaches[marker] ?? newCoach(in: draft.timeZone, at: coordinate))
            .saving(draft, at: coordinate, named: name)
        storedCoaches[marker] = saved
        logger.info(.coaches, "Mock coach of user \(caller) saved (\(saved.offers.count) offers)")
        return read(saved, asOwner: true)
    }

    /// The name the caller's coach is stored under: the profile's, which must be one the caller chose. `nil`
    /// leaves the stored name, in a world without profiles.
    private func callerName() async throws -> String? {
        guard let profiles else { return nil }
        let name = try await profiles.profile().displayName
        guard name != AppConfig.DisplayName.backendDefault else {
            logger.debug(.coaches, "Mock coach save refused: the account has no display name")
            throw AppError.displayNameRequired
        }
        return name
    }

    /// Each date's effective hours, and the coach's bookings that hold time in the range, as the coach reads them.
    func schedule(from day: CalendarDay, days: Int) async throws -> CoachSchedule {
        let own = try ownCoach()
        guard AppConfig.Coaches.daysPerRequestRange.contains(days) else { throw AppError.scheduleUnavailable }
        let calendar = calendar(of: own)
        let dates = (0..<days).map(day.adding(days:))
        let range = day.start(in: own.zone)..<day.adding(days: days).start(in: own.zone)
        let moment = now()
        let held = storedBookings.values
            .filter { $0.coachId == own.id && $0.holdsTime(in: range, now: moment) }
            .sorted { $0.startsAt < $1.startsAt }
        logger.debug(.coaches, "Mock schedule served for \(days) days from \(day.wireText)")
        return CoachSchedule(timeZone: own.timeZone,
                             stepMinutes: calendar.stepMinutes,
                             days: dates.map { date in
                                 ScheduleDay(date: date, hours: calendar.hours(on: date), overridden: calendar.isOverridden(date))
                             },
                             bookings: held.map { read($0, as: .coach) })
    }

    /// Like the backend: more than six intervals, an invalid one, a date in the past or beyond the horizon are a
    /// bare `400`. Existing bookings are never touched.
    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async throws {
        let own = try ownCoach()
        let moment = now()
        let today = CalendarDay(moment, in: own.zone)
        let last = CalendarDay(moment.addingTimeInterval(AppConfig.Coaches.bookingHorizon), in: own.zone)
        guard hours.count <= AppConfig.Coaches.maxOverrideIntervals, hours.allSatisfy(\.isValid), day >= today, day <= last else {
            throw AppError.availabilityUpdateFailed
        }
        storedOverrides[own.id, default: [:]][day] = hours
        logger.info(.coaches, "Mock hours of \(day.wireText) set (\(hours.count) intervals)")
    }

    func resetHours(on day: CalendarDay) async throws {
        let own = try ownCoach()
        storedOverrides[own.id]?[day] = nil
        logger.info(.coaches, "Mock hours of \(day.wireText) reset")
    }

    /// Like the backend: a guest is refused first; a text over its length is a bare `400`, before it matters
    /// whether the caller is a coach; a blank one or none clears what is stored.
    func saveInvitation(_ text: String?) async throws {
        try requireCaller()
        let usual = text.nonBlankTrimmed
        guard (usual?.codePointCount ?? 0) <= AppConfig.Coaches.invitationLimit else { throw AppError.coachUpdateFailed }
        let own = try ownCoach()
        storedCoaches[MockCoachFixtures.callerMarker] = own.settingInvitationText(usual)
        logger.info(.coaches, "Mock usual invitation \(usual == nil ? "cleared" : "saved")")
    }

    /// The caller's coach before its first save: theirs by id and name, nothing set, nobody coached or reviewing yet.
    private func newCoach(in timeZone: String, at coordinate: Coordinate) -> Coach {
        Coach(id: MockCoachFixtures.callerMarker,
              displayName: AppBranding.Groups.Create.mockOwnerName,
              headline: "",
              types: [],
              coordinate: coordinate,
              timeZone: timeZone,
              offers: [],
              createdAt: now())
    }

    /// The caller's stored coach; a guest is refused first, someone who is no coach is `COACH_NOT_FOUND`.
    func ownCoach() throws -> Coach {
        try requireCaller()
        guard let own = storedCoaches[MockCoachFixtures.callerMarker] else { throw AppError.coachNotFound }
        return own
    }
}
#endif
