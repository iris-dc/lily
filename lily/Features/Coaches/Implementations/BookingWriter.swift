import Foundation

/// `BookingWriting` over the bookings boundary. A request goes through `CreateFlow` under its `clientBookingId` (a
/// lost answer is settled by looking the booking up); an answer, a cancel, a new time with its answers, the notes
/// and a review go through `WriteGate` (one `TRY_AGAIN` repeat) and `LostAnswer` (the booking read back after a
/// lost answer, and after a refusal a stale screen earned, so the screen agrees with the backend). Every booking
/// the backend answered reaches the caller's bookings when they booked it, and the change counter either way;
/// one that is a pack's session also moves that pack's count in the caller's packs, on whichever side they
/// hold it. The writes about a new time and the notes are in `+SessionChanges`; the frame one write runs in is
/// `AnsweredWrite`, which the pack writer runs its writes in too.
final class BookingWriter: BookingWriting {
    /// Internal, not private, with `identity` and `logger`: the `+SessionChanges` file reaches them.
    let repository: any BookingRepository
    private let store: any BookingsStore
    /// The caller's packs, whose counts follow the sessions written here; a writer built without them (a test
    /// of something else) moves none.
    private let packs: (any PacksStore)?
    private let changes: ChangeTracker
    let identity: any IdentityProvider
    private let errorCenter: ErrorCenter
    let logger: any Logging
    private let tryAgainDelay: Duration
    private let gate: WriteGate

    init(repository: any BookingRepository,
         store: any BookingsStore,
         packs: (any PacksStore)? = nil,
         changes: ChangeTracker,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.repository = repository
        self.store = store
        self.packs = packs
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
        if let booking { keep(booking, from: nil, for: userID) }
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

    /// A lost race repeats the approval with its message; the backend sends the message once, with the approval
    /// that lands. A request the person who booked confirmed first, by taking the time its coach proposed, is
    /// answered again where it moved and sends nothing: told apart by its start, and logged as what it was.
    func approve(_ booking: Booking, message: String?) async -> Booking? {
        let invitation = message.nonBlankTrimmed
        let approved = await write("Approving",
                                   booking,
                                   landedWhen: { $0.status == .approved },
                                   { [repository] in try await repository.approve(id: booking.id, message: invitation) })
        guard let approved else { return nil }
        if approved.startsAt == booking.startsAt {
            logger.info(.coaches, "Booking \(booking.id) approved \(invitation == nil ? "without" : "with") a message")
        } else {
            logger.warning(.coaches, "Approval of booking \(booking.id) was overtaken: it stands confirmed at its proposed time")
        }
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
        if let kept = fresh ?? (posted ? booking.markingReviewed() : nil) { keep(kept, from: booking, for: userID) }
        if posted {
            logger.info(.coaches, "Review posted for booking \(booking.id) of coach \(booking.coachId)")
        }
        return posted
    }

    /// One write on a booking through the gate. The booking the backend answered, directly or on a read-back, is
    /// kept whether the write landed or was refused; the answer is `nil` unless it landed. `repeatRefusal` is
    /// what the backend answers a second sending of this write when it has no repeat that answers again: it says
    /// no more of the outcome than a lost answer does, so the booking read back decides.
    func write(_ verb: String,
               _ booking: Booking,
               landedWhen intent: (Booking) -> Bool,
               repeatedAs repeatRefusal: AppError? = nil,
               _ send: () async throws -> Booking) async -> Booking? {
        let frame = AnsweredWrite<Booking>(
            gate: gate,
            identity: identity,
            logger: logger,
            readBack: { [self] in bookingReadBack(of: booking, repeatRefusal: repeatRefusal, onFresh: $0) },
            keep: { [self] in keep($0, from: booking, for: $1) })
        return await frame.run("\(verb) booking \(booking.id)", landedWhen: intent, send)
    }

    /// The booking is the authority on its own state, so it is read back after a lost answer, after the refusal
    /// a repeat of the write would earn, and after the refusals a stale screen earns.
    private func bookingReadBack(of booking: Booking,
                                 repeatRefusal: AppError? = nil,
                                 onFresh: @escaping (Booking) -> Void) -> LostAnswer<Booking> {
        LostAnswer(category: .coaches,
                   logger: logger,
                   leavesOutcomeUnknown: {
                       $0 == .network || $0 == .bookingActionFailed || $0 == .reviewFailed || $0 == repeatRefusal
                   },
                   isWorthAnotherLook: { $0.saysTheBookingMoved },
                   refetch: { [repository] in try await repository.booking(id: booking.id) },
                   apply: onFresh)
    }

    /// The booking as the backend now holds it: into the caller's bookings when they booked it (which tells the
    /// siblings), else the siblings alone (the coach's dashboard and schedule reload on the counter). The pack
    /// it is a session of counts the difference to the booking as it was, and stays fresh for the one change
    /// recorded here. As it was is what the caller's bookings hold of it, since their packs were read with
    /// them: a list read while the write was out has the session already, and it is not counted twice. A
    /// booking they do not hold (one the caller coaches, a request just made) was as the write started from
    /// it, `started`, which is nothing for a request.
    private func keep(_ booking: Booking, from started: Booking?, for userID: String) {
        let previous = changes.version
        let before = store.booking(id: booking.id) ?? started
        if booking.bookerId == userID {
            store.apply(booking)
        } else {
            changes.recordChange()
        }
        packs?.countSession(booking, was: before, recordedAfter: previous)
    }

    /// What a refused request leaves stale: the grid behind a start that was just taken, the coach and the grid
    /// behind an offer that was edited or removed or a coach who paused or left, the caller's packs behind one
    /// that has ended or has no session left, and the caller's bookings when the earlier request under this id
    /// is the one that stands.
    private func noteRefusal(_ refusal: AppError?) async {
        switch refusal {
        case .slotUnavailable, .offerChanged, .offerNotFound, .coachNotFound, .packNotFound, .packNotActive, .packExhausted:
            changes.recordChange()
        case .bookingAlreadyRequested:
            await store.reload()
        default:
            break
        }
    }
}

extension AppError {
    /// What the backend answers a booking write that the booking's own state, the caller's standing, the pack a
    /// session was to come from or the word filter refuses: a product state the screen shows, logged at warning.
    var isBookingRefusal: Bool {
        switch self {
        case .bookingNotFound, .notYourBooking, .slotUnavailable, .bookingLimit, .bookingAlreadyRequested, .cannotBookSelf,
             .offerChanged, .offerNotFound, .coachNotFound, .rateLimited, .contentRejected, .packNotFound, .packNotActive,
             .packExhausted:
            true
        default:
            saysTheBookingMoved
        }
    }

    /// The refusals that mean the screen held an older state of the booking than the backend: worth reading it
    /// back. A coach who is gone refuses a review; the booking read back says so (`coachDeleted`). A proposal
    /// that stands already or is no longer there, and a session that has not ended after all, are news of the
    /// booking too.
    var saysTheBookingMoved: Bool {
        switch self {
        case .bookingNotPending, .bookingStarted, .bookingNotActive, .reviewNotAllowed, .coachNotFound,
             .proposalExists, .proposalNotFound, .bookingNotEnded:
            true
        default:
            false
        }
    }
}
