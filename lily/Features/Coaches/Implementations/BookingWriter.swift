import Foundation

/// `BookingWriting` over the bookings boundary. A request goes through `CreateFlow` under its `clientBookingId` (a
/// lost answer is settled by looking the booking up, and the booking found counts as this request only where it
/// carries what this request asks: an earlier sending with another note or pay choice is the one that stands,
/// which the caller is told as the backend tells the same resend); an answer, a cancel, a new time with its answers, the notes
/// and a review go through `WriteGate` (one `TRY_AGAIN` repeat) and `LostAnswer` (the booking read back after a
/// lost answer, and after a refusal a stale screen earned, so the screen agrees with the backend). Every booking
/// the backend answered reaches the caller's bookings when they booked it, and the change counter either way;
/// one that is a pack's session also moves that pack's count in the caller's packs, on whichever side they
/// hold it, where the write is known to have made the booking so (`keep`); any other leaves the pack to be
/// read. The writes about a new time and the notes are in `+SessionChanges`; the frame one write runs in is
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
    /// The bookings a write from here may have changed with nobody the wiser: its answer was lost, and so
    /// was the look for what became of it. What is answered under such an id next may be that write's doing.
    private var unsettled: Set<String> = []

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
        let sent = packs?.listAnswers(as: .booker)
        let outcome = RequestOutcome()
        let flow = requestFlow(for: request, by: userID, noting: outcome)
        let booking = await flow.submit(clientID: request.clientBookingId,
                                        describing: { "(requested of coach \($0.coachId), offer \($0.offer.id))" },
                                        send: { [repository] in try await repository.request(request) },
                                        // A booking has no update; the route never answers `.createIdReused`.
                                        update: { throw AppError.bookingAlreadyRequested })
        guard identity.isStillCaller(userID, orDrop: "Booking request answer", logger: logger) else { return nil }
        if outcome.standsOtherwise {
            let id = request.clientBookingId
            logger.warning(.coaches, "Booking \(id) stands as an earlier sending with other details; this one is no replay")
        }
        if let booking {
            keep(booking, from: nil, for: userID, sentAfter: outcome.isFound ? nil : sent)
        } else if outcome.isOpen || outcome.refusal == nil {
            // A look that failed, or a sending that was cancelled: the request may stand all the same.
            unsettled.insert(request.clientBookingId)
        }
        await noteRefusal(outcome.refusal)
        return booking
    }

    /// What became of one sending of a request: what the caller was told, and what the look for the booking
    /// under its id came to.
    private final class RequestOutcome {
        var refusal: AppError?
        /// The look answered a booking under the id.
        var isFound = false
        /// The look failed otherwise than by finding nothing: the request may stand.
        var isOpen = false
        /// The booking the look answered is the caller's and carries other details: an earlier sending under
        /// this id, which is the one that stands.
        var standsOtherwise = false
    }

    /// The one send of `request`. A lost answer is settled by the booking under its id, which counts as this
    /// request only where it carries what this request asks (`BookingRequest.describes`); the caller's own with
    /// other details is told as the backend tells the same resend once its answer arrives.
    private func requestFlow(for request: BookingRequest,
                             by userID: String,
                             noting outcome: RequestOutcome) -> CreateFlow<Booking> {
        CreateFlow<Booking>(noun: "booking",
                            category: .coaches,
                            logger: logger,
                            tryAgainDelay: tryAgainDelay,
                            report: { [errorCenter] error in
                                let told: any Error = outcome.standsOtherwise ? AppError.bookingAlreadyRequested : error
                                outcome.refusal = told as? AppError
                                errorCenter.report(told)
                            },
                            isExpected: { $0.isBookingRefusal },
                            leavesOutcomeUnknown: { $0 == .network || $0 == .bookingRequestFailed },
                            notFound: .bookingNotFound,
                            lookup: { [repository] id in
                                do {
                                    let found = try await repository.booking(id: id)
                                    outcome.isFound = true
                                    outcome.standsOtherwise = found.bookerId == userID && !request.describes(found)
                                    return found
                                } catch {
                                    outcome.isOpen = error as? AppError != .bookingNotFound
                                    throw error
                                }
                            },
                            isOurs: { $0.bookerId == userID && request.describes($0) })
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
        let sent = sentMark(for: booking)
        var fresh: Booking?
        let what = "Reviewing booking \(booking.id)"
        let readBack = bookingReadBack(of: booking) { fresh = $0 }
        let posted = await gate.run(what,
                                    settling: { error in await readBack.settle(what, despite: error) { $0.reviewed }.isLanded },
                                    { [repository] in _ = try await repository.review(bookingID: booking.id, draft) })
        guard identity.isStillCaller(userID, orDrop: "Review answer", logger: logger) else { return false }
        if let kept = fresh ?? (posted ? booking.markingReviewed() : nil) {
            keep(kept, from: booking, for: userID, sentAfter: fresh == nil ? sent : nil)
        }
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
        let sent = sentMark(for: booking)
        let frame = AnsweredWrite<Booking>(
            gate: gate,
            identity: identity,
            logger: logger,
            readBack: { [self] in bookingReadBack(of: booking, repeatRefusal: repeatRefusal, onFresh: $0) },
            keep: { [self] fresh, isOwn, userID in keep(fresh, from: booking, for: userID, sentAfter: isOwn ? sent : nil) },
            lost: { [self] in unsettled.insert(booking.id) })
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

    /// What the caller's side of the packs had been answered as a write on `booking` is sent; `nil` for a
    /// writer without packs, and for someone who is no party to the booking.
    private func sentMark(for booking: Booking) -> Int? {
        booking.role(of: identity.currentUserID).flatMap { packs?.listAnswers(as: $0) }
    }

    /// The booking as the backend now holds it: into the caller's bookings when they booked it (which tells the
    /// siblings), else the siblings alone (the coach's dashboard and schedule reload on the counter). The pack
    /// it is a session of counts the difference to the booking as it was, and stays fresh for the one change
    /// recorded here, when this write is known to have made the booking so: its own sending answered it
    /// (`answers`, the packs' list answers as it was sent, `nil` for a booking read back, looked up, or
    /// answered as someone else left it) and no earlier write on it went unanswered. Any other booking says
    /// how it stands and not since when, and the packs' lists are read apart from the bookings': the pack may
    /// count it already, so its side is left stale for the change recorded here and reads again. As it was
    /// is what the caller's bookings hold of it, which an answer repeated to them has in already, else what
    /// the write started from, `started`, which is nothing for a request.
    private func keep(_ booking: Booking, from started: Booking?, for userID: String, sentAfter answers: Int?) {
        let previous = changes.version
        let before = store.booking(id: booking.id) ?? started
        if booking.bookerId == userID {
            store.apply(booking)
        } else {
            changes.recordChange()
        }
        let wasOpen = unsettled.remove(booking.id) != nil
        guard let answers, !wasOpen else {
            if booking.packId != nil {
                logger.debug(.cache, "Booking \(booking.id) may not be this write's doing; its pack is left to the next read")
            }
            return
        }
        packs?.countSession(booking, was: before, sentAfter: answers, recordedAfter: previous)
    }

    /// What a refused request leaves stale: the grid behind a start that was just taken, the coach and the grid
    /// behind an offer that was edited or removed or a coach who paused or left, the caller's packs behind one
    /// that has ended or has no session left, the lists and the grid behind a request whose outcome nobody
    /// learnt, which shows at the next look if it landed after all, and the caller's bookings when the earlier
    /// request under this id is the one that stands.
    private func noteRefusal(_ refusal: AppError?) async {
        switch refusal {
        case .slotUnavailable, .offerChanged, .offerNotFound, .coachNotFound, .packNotFound, .packNotActive, .packExhausted,
             .network, .bookingRequestFailed:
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
    /// session was to come from or a link in a request's note or a review refuses: a product state the screen
    /// shows, logged at warning.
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
