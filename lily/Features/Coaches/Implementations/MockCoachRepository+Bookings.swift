import Foundation

#if DEBUG
/// Bookings in the mock, by the backend's rules: a request holds every half hour it covers until it is declined,
/// cancelled or its start passes; an unanswered request past its start reads expired; a repeat of a write that
/// landed answers it again; an approval keeps the message the coach sent with it; a review moves the coach's
/// rating once per session; a request declined, or withdrawn before an answer, leaves the lists a week later.
/// An answer or a cancel takes a proposed new time with it (`+SessionChanges`); the starts a booking may move to
/// are in `+MoveSlots`; a request may take its session from a pack the caller holds (`+PackRules`).
extension MockCoachRepository: BookingRepository {
    /// A stored id answers first, as the backend judges a replay before anything else, so a repeat is never refused
    /// by the cap or by the half hours its own request holds. Then the note, the coach (a paused one is not found),
    /// the offer, the offer as the caller saw it, oneself, the pack the session is to come from (`+PackRules`), the
    /// start, the caller's waiting requests and the requests they made within a day.
    func request(_ request: BookingRequest) async throws -> Booking {
        try requireCaller()
        let packVersion = await packVersionRead(for: request)
        if let existing = storedBookings[request.clientBookingId] { return try replay(of: existing, for: request) }
        guard !request.isNoteTooLong else { throw AppError.bookingRequestFailed }
        guard let coach = storedCoaches[key(for: request.coachID)], coach.listed else { throw AppError.coachNotFound }
        guard let offer = coach.offer(id: request.offerID) else { throw AppError.offerNotFound }
        guard request.agrees(with: offer) else { throw AppError.offerChanged }
        guard coach.id != MockCoachFixtures.callerMarker else { throw AppError.cannotBookSelf }
        let pack = try claimedPack(for: request, of: coach, readAt: packVersion)
        let moment = now()
        let calendar = calendar(of: coach)
        guard calendar.isStart(request.startsAt, minutes: offer.minutes),
              calendar.isFree(request.startsAt, minutes: offer.minutes, now: moment) else {
            throw AppError.slotUnavailable
        }
        guard waitingCount(at: moment) < AppConfig.Coaches.maxPendingPerBooker else { throw AppError.bookingLimit }
        if let wait = waitForTheDaysCap(at: moment) { throw AppError.rateLimited(retryAfter: wait) }
        let asked = Booking(id: request.clientBookingId,
                            coach: coach,
                            bookerId: MockCoachFixtures.callerMarker,
                            bookerName: AppBranding.Groups.Create.mockOwnerName,
                            offer: offer,
                            startsAt: request.startsAt,
                            note: request.trimmedNote,
                            createdAt: moment)
        let booking = pack.map { asked.takenFromPack(id: $0.id, sessions: $0.sessions) } ?? asked
        storedBookings[booking.id] = booking
        if let pack { noteSessionTaken(from: pack) }
        logger.info(.coaches, "Mock booking \(booking.id) requested of coach \(coach.id)")
        return read(booking, as: .booker)
    }

    /// By start, from the lookback onwards; the coach's side is for a coach alone.
    func bookings(as role: BookingRole) async throws -> [Booking] {
        try requireCaller()
        let marker = MockCoachFixtures.callerMarker
        let mine: [Booking]
        switch role {
        case .booker:
            mine = storedBookings.values.filter { $0.bookerId == marker }
        case .coach:
            _ = try ownCoach()
            mine = storedBookings.values.filter { $0.coachId == marker }
        case .unknown:
            throw AppError.bookingsUnavailable
        }
        let moment = now()
        let earliest = moment.addingTimeInterval(-AppConfig.Coaches.bookingsLookback)
        logger.debug(.coaches, "Mock bookings served for the \(role.wireName)")
        return mine.filter { $0.startsAt >= earliest && !isRetired($0, at: moment) }
            .sorted { ($0.startsAt, $0.id) < ($1.startsAt, $1.id) }
            .map { read($0, as: role) }
    }

    func booking(id: String) async throws -> Booking {
        let (booking, role) = try party(to: id)
        return read(booking, as: role)
    }

    /// Like the backend: a guest is refused first; a message over its length is a bare `400`, before the
    /// booking is looked at; a blank one counts as none; the message is kept with the approval that lands, and
    /// a repeat keeps nothing more.
    func approve(id: String, message: String?) async throws -> Booking {
        try requireCaller()
        let invitation = message.nonBlankTrimmed
        guard (invitation?.codePointCount ?? 0) <= AppConfig.Coaches.invitationLimit else {
            throw AppError.bookingActionFailed
        }
        let approved = try answered(id, with: .approved)
        if storedBookings[id] != approved {
            storedBookings[id] = approved
            countSessions(of: approved.coachId, 1)
            sentInvitations[id] = invitation
            logger.info(.coaches, "Mock booking \(id) approved \(invitation == nil ? "without" : "with") a message")
        }
        return read(approved, as: .coach)
    }

    func decline(id: String) async throws -> Booking {
        let declined = try answered(id, with: .declined)
        if storedBookings[id] != declined {
            storedBookings[id] = declined
            withdrawnAt[id] = now()
            logger.info(.coaches, "Mock booking \(id) declined")
        }
        return read(declined, as: .coach)
    }

    /// Like the backend: a repeat on a cancelled one answers it again; a declined or expired one is not active; a
    /// confirmed session that started is too late.
    func cancel(id: String) async throws -> Booking {
        let (booking, role) = try party(to: id)
        let moment = now()
        if booking.status == .cancelled { return read(booking, as: role) }
        guard booking.status(now: moment) == .pending || booking.status == .approved else { throw AppError.bookingNotActive }
        guard !booking.hasStarted(now: moment) else { throw AppError.bookingStarted }
        let cancelled = booking.cancelling(by: role)
        storedBookings[id] = cancelled
        if booking.status == .approved {
            countSessions(of: booking.coachId, -1)
        } else {
            withdrawnAt[id] = moment
        }
        logger.info(.coaches, "Mock booking \(id) cancelled by the \(role.wireName)")
        return read(cancelled, as: role)
    }

    /// Like the backend: the booker alone; a repeat answers the stored review; a review the validation refuses is
    /// a bare `400`; then the session must be approved, over, and inside the window. The rating counts one review
    /// per person and coach, the newest.
    func review(bookingID: String, _ draft: ReviewDraft) async throws -> CoachReview {
        let (booking, role) = try party(to: bookingID)
        guard role == .booker else { throw AppError.notYourBooking }
        let reviewID = "\(bookingID)-review"
        let signedIn = identity.currentUserID != nil
        if let stored = storedReviews[booking.coachId]?.first(where: { $0.id == reviewID }) ?? supersededReviews[reviewID] {
            return stored.read(signedIn: signedIn)
        }
        guard draft.isValid else { throw AppError.reviewFailed }
        let moment = now()
        guard booking.read(by: .booker, now: moment).canReview else { throw AppError.reviewNotAllowed }
        let review = CoachReview(id: reviewID,
                                 coachId: booking.coachId,
                                 authorName: booking.bookerName,
                                 stars: draft.stars,
                                 tags: draft.tags,
                                 text: draft.trimmedText,
                                 offerName: booking.offer.name,
                                 createdAt: moment,
                                 mine: true)
        // One counted and listed review per person and coach, the newest: a later one takes the earlier one's
        // place in the list and its stars in the rating, so the count stays where it was.
        let earlier = storedReviews[booking.coachId]?.first(where: \.isMine)
        if let earlier {
            storedReviews[booking.coachId]?.removeAll { $0.id == earlier.id }
            supersededReviews[earlier.id] = earlier
        }
        storedReviews[booking.coachId, default: []].insert(review, at: 0)
        storedBookings[bookingID] = booking.markingReviewed()
        storedCoaches[booking.coachId] = storedCoaches[booking.coachId].map { coach in
            let without = earlier.map { coach.rating.removing(stars: $0.stars) } ?? coach.rating
            return coach.rated(without.adding(stars: draft.stars))
        }
        logger.info(.coaches, "Mock review posted for booking \(bookingID) of coach \(booking.coachId)")
        return review.read(signedIn: signedIn)
    }

    /// The booking as one side reads it now: expiry and review eligibility judged on the read, the coach's side
    /// with the earlier sessions together, the marker swapped for the caller.
    func read(_ booking: Booking, as role: BookingRole) -> Booking {
        let moment = now()
        let together = storedBookings.values.filter {
            $0.coachId == booking.coachId && $0.bookerId == booking.bookerId && $0.status == .approved
                && $0.hasEnded(now: moment) && $0.startsAt < booking.startsAt
        }.count
        return booking.read(by: role, now: moment, sessionsTogether: together)
            .replacingUser(MockCoachFixtures.callerMarker, with: identity.currentUserID)
    }

    /// The stored booking and the caller's side of it: a guest is refused first, anyone else is `BOOKING_NOT_FOUND`,
    /// and so is a request that left the lists.
    func party(to id: String) throws -> (Booking, BookingRole) {
        try requireCaller()
        guard let booking = storedBookings[id], let role = booking.role(of: MockCoachFixtures.callerMarker),
              !isRetired(booking, at: now()) else {
            throw AppError.bookingNotFound
        }
        return (booking, role)
    }

    /// A request declined, or withdrawn before an answer, is kept `AppConfig.Coaches.requestRetention` and no longer.
    private func isRetired(_ booking: Booking, at moment: Date) -> Bool {
        withdrawnAt[booking.id].map { moment >= $0.addingTimeInterval(AppConfig.Coaches.requestRetention) } ?? false
    }

    /// The seconds until the caller may ask again, once they made `AppConfig.Coaches.maxRequestsPerDay` requests
    /// within a day. `nil` under the cap.
    private func waitForTheDaysCap(at moment: Date) -> TimeInterval? {
        let made = storedBookings.values.filter { $0.bookerId == MockCoachFixtures.callerMarker }.map(\.createdAt)
        return Self.waitForADaysCap(of: AppConfig.Coaches.maxRequestsPerDay, made: made, at: moment)
    }

    /// The seconds until another request may be made, once `cap` of them were made within a day of `moment`,
    /// whatever became of them: until the oldest of those is a day old. `nil` under the cap. `made` is when
    /// each of the caller's requests was made; a session's and a pack's day are counted apart.
    static func waitForADaysCap(of cap: Int, made: [Date], at moment: Date) -> TimeInterval? {
        let today = made.filter { $0 > moment.addingTimeInterval(-.day) }.sorted(by: >)
        guard today.count >= cap else { return nil }
        return today[cap - 1].addingTimeInterval(.day).timeIntervalSince(moment)
    }

    /// Another person's id is `BOOKING_ID_TAKEN`, which reads as the request's fallback; the caller's own with the
    /// same details is the stored booking again, with other details `BOOKING_ID_REUSED`. The start compared is
    /// the one the booking was asked for, which a session that moved to a proposed time since still keeps.
    private func replay(of existing: Booking, for request: BookingRequest) throws -> Booking {
        guard existing.bookerId == MockCoachFixtures.callerMarker else { throw AppError.bookingRequestFailed }
        let stored = read(existing, as: .booker)
        guard request.describes(stored, askedFor: requestedStarts[existing.id]) else {
            throw AppError.bookingAlreadyRequested
        }
        logger.info(.coaches, "Mock booking \(existing.id) request replayed")
        return stored
    }

    /// The request as the coach's answer leaves it: the coach alone; a repeat of the same answer is the stored
    /// booking unchanged; one answered otherwise or cancelled is not pending; one whose start passed is too late.
    private func answered(_ id: String, with status: BookingStatus) throws -> Booking {
        let (booking, role) = try party(to: id)
        guard role == .coach else { throw AppError.notYourBooking }
        if booking.status == status { return booking }
        guard booking.status == .pending else { throw AppError.bookingNotPending }
        let moment = now()
        guard !booking.hasStarted(now: moment) else { throw AppError.bookingStarted }
        return status == .approved ? booking.approving(at: moment) : booking.declining(at: moment)
    }

    /// The caller's requests still waiting for an answer, against `AppConfig.Coaches.maxPendingPerBooker`.
    private func waitingCount(at moment: Date) -> Int {
        storedBookings.values.filter { $0.bookerId == MockCoachFixtures.callerMarker && $0.canAnswer(now: moment) }.count
    }

    func countSessions(of coachKey: String, _ delta: Int) {
        storedCoaches[coachKey] = storedCoaches[coachKey]?.countingSessions(delta)
    }
}
#endif
