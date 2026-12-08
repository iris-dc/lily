import Foundation

/// `BookingWriting` over the bookings boundary. A request goes through `CreateFlow` under its `clientBookingId` (a
/// lost answer is settled by looking the booking up); an answer, a cancel and a review go through `WriteGate` (one
/// `TRY_AGAIN` repeat) and `LostAnswer` (the booking read back after a lost answer, and after a refusal a stale
/// screen earned, so the screen agrees with the backend). Every booking the backend answered reaches the caller's
/// bookings when they booked it, and the change counter either way.
final class BookingWriter: BookingWriting {
    private let repository: any BookingRepository
    private let store: any BookingsStore
    private let changes: ChangeTracker
    private let identity: any IdentityProvider
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let tryAgainDelay: Duration
    private let gate: WriteGate

    init(repository: any BookingRepository,
         store: any BookingsStore,
         changes: ChangeTracker,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.repository = repository
        self.store = store
        self.changes = changes
        self.identity = identity
        self.errorCenter = errorCenter
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
        gate = WriteGate(category: .coaches,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0.isBookingRefusal })
    }

    func request(_ request: BookingRequest) async -> Booking? {
        guard let userID = identity.currentUserID else { return nil }
        var refusal: AppError?
        let flow = CreateFlow<Booking>(noun: "booking",
                                       category: .coaches,
                                       logger: logger,
                                       tryAgainDelay: tryAgainDelay,
                                       report: { [errorCenter] error in
                                           refusal = error as? AppError
                                           errorCenter.report(error)
                                       },
                                       isExpected: { $0.isBookingRefusal },
                                       leavesOutcomeUnknown: { $0 == .network || $0 == .bookingRequestFailed },
                                       notFound: .bookingNotFound,
                                       lookup: { [repository] in try await repository.booking(id: $0) },
                                       isOurs: { $0.bookerId == userID })
        let booking = await flow.submit(clientID: request.clientBookingId,
                                        describing: { "(requested of coach \($0.coachId), offer \($0.offer.id))" },
                                        send: { [repository] in try await repository.request(request) },
                                        // A booking has no update; the route never answers `.createIdReused`.
                                        update: { throw AppError.bookingAlreadyRequested })
        guard identity.isStillCaller(userID, orDrop: "Booking request answer", logger: logger) else { return nil }
        if let booking { keep(booking, for: userID) }
        await noteRefusal(refusal)
        return booking
    }

    func cancel(_ booking: Booking) async -> Booking? {
        let side = booking.role(of: identity.currentUserID)
        let cancelled = await write("Cancelling",
                                    booking,
                                    landedWhen: { $0.status == .cancelled && $0.cancelledBy == side },
                                    { [repository] in try await repository.cancel(id: booking.id) })
        if let cancelled {
            logger.info(.coaches, "Booking \(booking.id) cancelled by the \(cancelled.cancelledBy?.wireName ?? "caller")")
        }
        return cancelled
    }

    func approve(_ booking: Booking) async -> Booking? {
        let approved = await write("Approving",
                                   booking,
                                   landedWhen: { $0.status == .approved },
                                   { [repository] in try await repository.approve(id: booking.id) })
        if approved != nil { logger.info(.coaches, "Booking \(booking.id) approved") }
        return approved
    }

    func decline(_ booking: Booking) async -> Booking? {
        let declined = await write("Declining",
                                   booking,
                                   landedWhen: { $0.status == .declined },
                                   { [repository] in try await repository.decline(id: booking.id) })
        if declined != nil { logger.info(.coaches, "Booking \(booking.id) declined") }
        return declined
    }

    func review(_ booking: Booking, _ draft: ReviewDraft) async -> Bool {
        guard let userID = identity.currentUserID else { return false }
        var fresh: Booking?
        let what = "Reviewing booking \(booking.id)"
        let readBack = bookingReadBack(of: booking) { fresh = $0 }
        let posted = await gate.run(what,
                                    settling: { error in await readBack.settle(what, despite: error) { $0.reviewed }.isLanded },
                                    { [repository] in _ = try await repository.review(bookingID: booking.id, draft) })
        guard identity.isStillCaller(userID, orDrop: "Review answer", logger: logger) else { return false }
        if let kept = fresh ?? (posted ? booking.markingReviewed() : nil) { keep(kept, for: userID) }
        if posted {
            logger.info(.coaches, "Review posted for booking \(booking.id) of coach \(booking.coachId)")
        }
        return posted
    }

    /// One answer or cancel through the gate. The booking the backend answered, directly or on a read-back, is kept
    /// whether the write landed or was refused; the answer is `nil` unless it landed.
    private func write(_ verb: String,
                       _ booking: Booking,
                       landedWhen intent: (Booking) -> Bool,
                       _ send: () async throws -> Booking) async -> Booking? {
        guard let userID = identity.currentUserID else { return nil }
        var fresh: Booking?
        let what = "\(verb) booking \(booking.id)"
        let readBack = bookingReadBack(of: booking) { fresh = $0 }
        let landed = await gate.run(what,
                                    settling: { error in await readBack.settle(what, despite: error) { intent($0) }.isLanded },
                                    { fresh = try await send() })
        guard let fresh, identity.isStillCaller(userID, orDrop: "\(what) answer", logger: logger) else { return nil }
        keep(fresh, for: userID)
        return landed ? fresh : nil
    }

    /// The booking is the authority on its own state, so it is read back after a lost answer and after the refusals
    /// a stale screen earns.
    private func bookingReadBack(of booking: Booking, onFresh: @escaping (Booking) -> Void) -> LostAnswer<Booking> {
        LostAnswer(category: .coaches,
                   logger: logger,
                   leavesOutcomeUnknown: { $0 == .network || $0 == .bookingActionFailed || $0 == .reviewFailed },
                   isWorthAnotherLook: { $0.saysTheBookingMoved },
                   refetch: { [repository] in try await repository.booking(id: booking.id) },
                   apply: onFresh)
    }

    /// The booking as the backend now holds it: into the caller's bookings when they booked it (which tells the
    /// siblings), else the siblings alone (the coach's dashboard and schedule reload on the counter).
    private func keep(_ booking: Booking, for userID: String) {
        if booking.bookerId == userID {
            store.apply(booking)
        } else {
            changes.recordChange()
        }
    }

    /// What a refused request leaves stale: the grid behind a start that was just taken, the coach and the grid
    /// behind an offer that was edited or removed or a coach who paused or left, and the caller's bookings when
    /// the earlier request under this id is the one that stands.
    private func noteRefusal(_ refusal: AppError?) async {
        switch refusal {
        case .slotUnavailable, .offerChanged, .offerNotFound, .coachNotFound:
            changes.recordChange()
        case .bookingAlreadyRequested:
            await store.reload()
        default:
            break
        }
    }
}

extension AppError {
    /// What the backend answers a booking write that the booking's own state, or the caller's standing, refuses: a
    /// product state the screen shows, logged at warning.
    var isBookingRefusal: Bool {
        switch self {
        case .bookingNotFound, .notYourBooking, .slotUnavailable, .bookingLimit, .bookingAlreadyRequested, .cannotBookSelf,
             .offerChanged, .offerNotFound, .coachNotFound, .rateLimited:
            true
        default:
            saysTheBookingMoved
        }
    }

    /// The refusals that mean the screen held an older state of the booking than the backend: worth reading it
    /// back. A coach who is gone refuses a review; the booking read back says so (`coachDeleted`).
    var saysTheBookingMoved: Bool {
        switch self {
        case .bookingNotPending, .bookingStarted, .bookingNotActive, .reviewNotAllowed, .coachNotFound: true
        default: false
        }
    }
}
