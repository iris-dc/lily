import Foundation

#if DEBUG
/// The starts a booking could move to in the mock, by the rules its new time is judged by (`propose`): the
/// coach's hours for the booking's own length, whether or not the coach still takes new requests, since a coach
/// who paused keeps the sessions they have. A start is free when it lies ahead, inside the horizon, and nobody
/// holds it: the half hours of the booking itself do not count, those of every other booking do, and so do the
/// ones a proposal holds, this booking's own standing one included. No lead is owed. The start the session has
/// is no new time, and a booking that is over or has started has nowhere to move, so those read taken.
extension MockCoachRepository {
    /// Like the backend: a guest is refused first; the days outside 1 to 14 are a bare `400`, which reads as
    /// the route's fallback; then the booking is its two parties' alone.
    func moveSlots(bookingID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        try requireCaller()
        guard AppConfig.Coaches.daysPerRequestRange.contains(days) else { throw AppError.bookingsUnavailable }
        let (booking, _) = try party(to: bookingID)
        let coach = try stored(booking.coachId)
        let moment = now()
        let calendar = calendar(of: coach, around: booking, at: moment)
        let minutes = booking.offer.minutes
        let canMove = booking.canCancel(now: moment)
        let slots = (0..<days).flatMap { calendar.starts(on: day.adding(days: $0), minutes: minutes) }.map { start in
            let isNewTime = canMove && start != booking.startsAt
            return CoachSlot(startsAt: start, free: isNewTime && calendar.isOpen(start, minutes: minutes, now: moment))
        }
        logger.debug(.coaches, "Mock move slots of booking \(bookingID) served for \(days) days from \(day.wireText)")
        return CoachSlots(timeZone: coach.timeZone, stepMinutes: calendar.stepMinutes, from: day, days: days, slots: slots)
    }

    /// The coach's calendar as `booking` meets it when it looks for a new time: without the half hours of its
    /// own session, with the ones its standing proposal holds.
    private func calendar(of coach: Coach, around booking: Booking, at moment: Date) -> SlotCalendar {
        var calendar = calendar(of: coach, leavingOut: booking.id)
        calendar.held.formUnion(booking.proposedHalfHours(now: moment))
        return calendar
    }
}
#endif
