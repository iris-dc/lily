import Foundation

#if DEBUG
/// The coaches world in memory, for previews, UI tests and `-mock-events` runs: one instance behind the four
/// boundaries (`CoachRepository` here, `MyCoachRepository` in `+MyCoach`, `BookingRepository` in `+Bookings`,
/// `PackRepository` in `+Packs`, with what its rows read as in `+PackRules`), so a request holds its time on the
/// coach's slots, an approval moves the count, a review moves the rating and a session booked from a pack is one
/// fewer left in it, as on the backend. The rules are the backend's (`SlotCalendar`, expiry and review
/// eligibility on read, the pending cap, the message an approval carries and the coach's usual text for it, a
/// proposed new time with the half hours it holds and the starts a booking may move to, the coach's notes on a
/// finished session, an offer's packs and the packs people hold).
/// The caller is `MockCoachFixtures.callerMarker` in every stored row and whoever `identity` names on the way out,
/// so one set of fixtures serves any mock sign-in. Blocks are not mirrored, nor the reserved names and the link rule.
final class MockCoachRepository: CoachRepository {
    /// Stored state is internal, not private, so the `+MyCoach` and `+Bookings` files can reach it. Coaches are
    /// stored with their general hours; the caller's own, when there is one, under the marker.
    var storedCoaches: [String: Coach]
    var storedBookings: [String: Booking]
    /// Newest first, by coach.
    var storedReviews: [String: [CoachReview]]
    /// Each coach's per-date hours.
    var storedOverrides: [String: [CalendarDay: [HoursInterval]]] = [:]
    /// When a request was declined, or withdrawn before an answer, by booking id: such a request leaves the lists
    /// `AppConfig.Coaches.requestRetention` later.
    var withdrawnAt: [String: Date] = [:]
    /// What a coach wrote with an approval, by booking id.
    var sentInvitations: [String: String] = MockCoachFixtures.seededInvitations
    /// The last new time of a booking that was taken and the side that took it, by booking id: how a repeated
    /// accept is told from an accept with nothing to accept, or of another proposal.
    var acceptedProposals: [String: AcceptedProposal] = [:]
    /// When each side proposed a new time for a booking, by booking id and side (`proposalKey`), whatever became
    /// of the proposal: what the day's cap counts.
    var proposalTimes: [String: [Date]] = [:]
    /// The caller's earlier reviews of a coach that a later one of theirs replaced, by review id: kept so the
    /// session stays reviewed and a repeat of its review answers what was written, counted and listed no more.
    var supersededReviews: [String: CoachReview] = [:]
    /// The start a booking was first asked for, by booking id, once its session moved: what a replay of its
    /// request is held against.
    var requestedStarts: [String: Date] = [:]
    /// The new times of a booking that no longer wait for an answer, oldest first, by booking id: what the
    /// conversation of the two tells of each.
    var endedProposals: [String: [EndedProposal]] = [:]
    /// The packs people asked for, by id, without what they have used: a read counts that from the bookings.
    var storedPacks: [String: SessionPack]
    /// How often a pack's row or its sessions changed, by pack id: what a booking request from the pack is
    /// written against, so two that race for one session cannot both take it.
    var packVersions: [String: Int] = [:]
    let identity: any IdentityProvider
    /// Where the caller's display name is read for a save of their coach; a world built without one (a test of
    /// something else) asks for no name.
    let profiles: (any ProfileRepository)?
    /// The mock world's bucket: the caller's coach's photos live there, and every coach's circle is read from it.
    var photos = MockPhotoStore()
    let logger: any Logging
    let now: () -> Date

    /// `callerIsCoach` seeds the caller's own coach and its bookings (`-mock-coach`).
    init(identity: any IdentityProvider,
         logger: any Logging,
         profiles: (any ProfileRepository)? = nil,
         callerIsCoach: Bool = false,
         now: @escaping () -> Date = { .now }) {
        self.profiles = profiles
        let moment = now()
        let coaches = MockCoachFixtures.coaches(now: moment, callerIsCoach: callerIsCoach)
        storedCoaches = coaches
        storedBookings = MockCoachFixtures.bookings(coaches: coaches, now: moment, callerIsCoach: callerIsCoach)
        storedReviews = MockCoachFixtures.reviews(now: moment)
        storedPacks = MockCoachFixtures.packs(coaches: coaches, now: moment, callerIsCoach: callerIsCoach)
        self.identity = identity
        self.logger = logger
        self.now = now
    }

    /// Nearest first around a position, like the backend's ranked answer, and the newest coach first without one.
    func coaches(near position: Coordinate?, type: EventType?) async throws -> [Coach] {
        logger.debug(.coaches, "Mock coaches served")
        let listed = storedCoaches.values.filter { coach in coach.listed && (type == nil || coach.types.contains { $0 == type }) }
        let ordered = listed.sorted { lhs, rhs in
            guard let position else { return lhs.createdAt > rhs.createdAt }
            let (left, right) = (lhs.coordinate.distance(to: position), rhs.coordinate.distance(to: position))
            return left == right ? lhs.createdAt > rhs.createdAt : left < right
        }
        return ordered.prefix(AppConfig.Coaches.listLimit).map { read($0) }
    }

    func coach(id: String) async throws -> Coach {
        logger.debug(.coaches, "Mock coach \(id) served")
        return read(try stored(id))
    }

    /// Like the backend: the days outside 1 to 14 are a bare `400`, which reads as the route's fallback; a paused
    /// coach's starts are all taken.
    func slots(coachID: String, offerID: String, from day: CalendarDay, days: Int) async throws -> CoachSlots {
        guard AppConfig.Coaches.daysPerRequestRange.contains(days) else { throw AppError.coachesUnavailable }
        let coach = try stored(coachID)
        guard let offer = coach.offer(id: offerID) else { throw AppError.offerNotFound }
        let calendar = calendar(of: coach)
        let slots = calendar.slots(from: day, days: days, minutes: offer.minutes, now: now())
        logger.debug(.coaches, "Mock slots of coach \(coachID) served for \(days) days from \(day.wireText)")
        return CoachSlots(timeZone: coach.timeZone,
                          stepMinutes: calendar.stepMinutes,
                          from: day,
                          days: days,
                          slots: coach.listed ? slots : slots.map { CoachSlot(startsAt: $0.startsAt, free: false) })
    }

    /// The cursor is the id of the last review of the page before.
    func reviews(coachID: String, cursor: String?) async throws -> Page<CoachReview> {
        let coach = try stored(coachID)
        let all = storedReviews[coach.id] ?? []
        let start = cursor.flatMap { last in all.firstIndex { $0.id == last } }.map { $0 + 1 } ?? 0
        let page = all.dropFirst(start).prefix(AppConfig.Coaches.reviewsPageSize)
        let hasMore = start + page.count < all.count
        logger.debug(.coaches, "Mock reviews of coach \(coachID) served: \(page.count) from \(start)")
        let signedIn = identity.currentUserID != nil
        return Page(items: page.map { $0.read(signedIn: signedIn) }, nextCursor: hasMore ? page.last?.id : nil)
    }

    /// Every session asked between the caller and one other person, on either side, oldest first: what their
    /// conversation shows a card for.
    func requests(with userID: String) -> [Booking] {
        let marker = MockCoachFixtures.callerMarker
        return storedBookings.values
            .filter { ($0.coachId == userID && $0.bookerId == marker) || ($0.coachId == marker && $0.bookerId == userID) }
            .sorted { ($0.createdAt, $0.id) < ($1.createdAt, $1.id) }
    }

    /// What the coach sent with the approval of a booking: the message that follows the confirmation in the
    /// conversation of the two. `nil` for an approval without one.
    func invitationMessage(for bookingID: String) -> String? {
        sentInvitations[bookingID]
    }

    /// Whether the coach has a review under this id, for a report of it; a coach who is not there is
    /// `COACH_NOT_FOUND`.
    func holdsReview(_ reviewID: String, ofCoach coachID: String) throws -> Bool {
        let coach = try stored(coachID)
        return storedReviews[coach.id]?.contains { $0.id == reviewID } ?? false
    }

    /// Whether the coach holds a photo under this id, for a report of it; a coach who is not there is
    /// `COACH_NOT_FOUND`.
    func holdsPhoto(_ photoID: String, ofCoach coachID: String) throws -> Bool {
        try stored(coachID).photos.contains { $0.id == photoID }
    }

    /// The backend's 401 on everything signed in; the four reads above stay anonymous.
    @discardableResult
    func requireCaller() throws -> String {
        guard let caller = identity.currentUserID else { throw AppError.sessionExpired }
        return caller
    }

    /// The key a coach is stored under: the marker for the caller's own.
    func key(for coachID: String) -> String {
        coachID == identity.currentUserID ? MockCoachFixtures.callerMarker : coachID
    }

    /// The stored coach, hours and all; a coach that is not there is `COACH_NOT_FOUND`.
    func stored(_ coachID: String) throws -> Coach {
        guard let coach = storedCoaches[key(for: coachID)] else { throw AppError.coachNotFound }
        return coach
    }

    /// The backend's slot rules over the coach's hours, overrides and the half hours its bookings hold right now:
    /// each booking's own, and the ones proposed for it while that proposal stands. `bookingID` leaves one
    /// booking's half hours out, so a new time for it is judged as if it held nothing.
    func calendar(of coach: Coach, leavingOut bookingID: String? = nil) -> SlotCalendar {
        let moment = now()
        let held = storedBookings.values
            .filter { $0.coachId == coach.id && $0.id != bookingID }
            .flatMap { $0.heldHalfHours(now: moment) }
        return SlotCalendar(zone: coach.zone,
                            weeklyHours: coach.weeklyHours ?? [],
                            overrides: storedOverrides[coach.id] ?? [:],
                            held: Set(held))
    }

    /// The coach as a reader gets it: `nextFreeAt` for the shortest offer (none while paused), the general hours
    /// and the usual invitation for the owner alone, the marker swapped for the caller.
    func read(_ coach: Coach, asOwner: Bool = false) -> Coach {
        let nextFree = coach.listed
            ? coach.shortestOffer.flatMap { calendar(of: coach).nextFree(minutes: $0.minutes, now: now()) }
            : nil
        let shown = asOwner ? coach : coach.settingInvitationText(nil)
        var answered = shown.read(nextFreeAt: nextFree, includingHours: asOwner)
            .replacingUser(MockCoachFixtures.callerMarker, with: identity.currentUserID)
        // The circle is the account's photo, read when the coach is answered, as the backend does.
        answered.avatar = photos.avatar(of: answered.id, caller: identity.currentUserID)
        return answered
    }
}
#endif
