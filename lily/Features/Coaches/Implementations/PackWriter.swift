import Foundation

/// `PackWriting` over the packs boundary, run as `BookingWriter` runs a booking's writes. A request goes through
/// `CreateFlow` under its `clientPackId` (a lost answer is settled by looking the pack up); an answer, a
/// withdrawal and a close go through the frame the booking writer's own writes run in (`AnsweredWrite`: one
/// `TRY_AGAIN` repeat through `WriteGate`, the pack read back through `LostAnswer` after a lost answer and after
/// a refusal a stale screen earned). Every pack the backend answered reaches the caller's packs on the side they
/// hold it, which records the change the sibling screens reload on. A write that leaves the lists behind the
/// backend without an answer to keep (a pack that is gone, a request nobody learnt the outcome of) records the
/// change itself.
final class PackWriter: PackWriting {
    private let repository: any PackRepository
    private let store: any PacksStore
    private let changes: ChangeTracker
    private let identity: any IdentityProvider
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let tryAgainDelay: Duration

    init(repository: any PackRepository,
         store: any PacksStore,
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
    }

    func request(_ request: PackRequest) async -> SessionPack? {
        guard let userID = identity.currentUserID else { return nil }
        var refusal: AppError?
        let flow = CreateFlow<SessionPack>(noun: "pack",
                                           category: .coaches,
                                           logger: logger,
                                           tryAgainDelay: tryAgainDelay,
                                           report: { [errorCenter] error in
                                               refusal = error as? AppError
                                               errorCenter.report(error)
                                           },
                                           isExpected: { $0.isPackRefusal },
                                           leavesOutcomeUnknown: { $0 == .network || $0 == .bookingRequestFailed },
                                           notFound: .packNotFound,
                                           lookup: { [repository] in
                                               try await repository.pack(coachID: request.coachID, id: $0)
                                           },
                                           isOurs: { $0.bookerId == userID })
        let pack = await flow.submit(clientID: request.clientPackId,
                                     describing: { "(\($0.sessions) sessions of coach \($0.coachId), offer \($0.offer.id))" },
                                     send: { [repository] in try await repository.request(request) },
                                     // A pack has no update; the route never answers `.createIdReused`.
                                     update: { throw AppError.packIDReused })
        guard identity.isStillCaller(userID, orDrop: "Pack request answer", logger: logger) else { return nil }
        if let pack { store.apply(pack) }
        await noteRefusal(refusal)
        return pack
    }

    func approve(_ pack: SessionPack) async -> SessionPack? {
        let approved = await write("Approving",
                                   pack,
                                   landedWhen: { $0.status == .active },
                                   { [repository] in try await repository.approve(coachID: pack.coachId, id: pack.id) })
        if approved != nil { logger.info(.coaches, "Pack \(pack.id) approved") }
        return approved
    }

    func decline(_ pack: SessionPack) async -> SessionPack? {
        let declined = await write("Declining",
                                   pack,
                                   landedWhen: { $0.status == .declined },
                                   { [repository] in try await repository.decline(coachID: pack.coachId, id: pack.id) })
        if declined != nil { logger.info(.coaches, "Pack \(pack.id) declined") }
        return declined
    }

    func cancel(_ pack: SessionPack) async -> SessionPack? {
        let withdrawn = await write("Withdrawing",
                                    pack,
                                    landedWhen: { $0.status == .cancelled },
                                    { [repository] in try await repository.cancel(coachID: pack.coachId, id: pack.id) })
        if withdrawn != nil { logger.info(.coaches, "Pack \(pack.id) withdrawn before an answer") }
        return withdrawn
    }

    func close(_ pack: SessionPack) async -> SessionPack? {
        let closed = await write("Closing",
                                 pack,
                                 landedWhen: { $0.status == .closed },
                                 { [repository] in try await repository.close(coachID: pack.coachId, id: pack.id) })
        guard let closed else { return nil }
        if let side = closed.closedBy {
            logger.info(.coaches, "Pack \(pack.id) closed by the \(side.wireName)")
        } else {
            // The backend ends a pack by itself once every session of it took place: nobody closed it.
            logger.info(.coaches, "Pack \(pack.id) had ended already; nobody closed it")
        }
        return closed
    }

    /// One write on a pack through the frame every booking write runs in. The pack the backend answered,
    /// directly or on a read-back, is kept whether the write landed or was refused; the answer is `nil` unless
    /// it landed. A pack the backend no longer has leaves nothing to keep: the lists are told to read again,
    /// so its row goes instead of earning the same refusal at every tap.
    private func write(_ verb: String,
                       _ pack: SessionPack,
                       landedWhen intent: (SessionPack) -> Bool,
                       _ send: () async throws -> SessionPack) async -> SessionPack? {
        var refusal: AppError?
        let frame = AnsweredWrite<SessionPack>(
            gate: gate { refusal = $0 },
            identity: identity,
            logger: logger,
            readBack: { [self] in packReadBack(of: pack, onFresh: $0) },
            keep: { [store] fresh, _, _ in store.apply(fresh) })
        let answer = await frame.run("\(verb) pack \(pack.id)", landedWhen: intent, send)
        if refusal == .packNotFound {
            changes.recordChange()
            logger.info(.coaches, "Pack \(pack.id) is gone; the lists it stood on are read again")
        }
        return answer
    }

    /// The gate of one write: a failure is reported to the popup and handed to `note`, since a pack that is
    /// gone leads on to a read of the lists.
    private func gate(_ note: @escaping (AppError?) -> Void) -> WriteGate {
        WriteGate(category: .coaches,
                  logger: logger,
                  tryAgainDelay: tryAgainDelay,
                  report: { [errorCenter] error in
                      note(error as? AppError)
                      errorCenter.report(error)
                  },
                  isExpected: { $0.isPackRefusal })
    }

    /// The pack is the authority on its own state, so it is read back after a lost answer and after the
    /// refusals a stale screen earns.
    private func packReadBack(of pack: SessionPack, onFresh: @escaping (SessionPack) -> Void) -> LostAnswer<SessionPack> {
        LostAnswer(category: .coaches,
                   logger: logger,
                   leavesOutcomeUnknown: { $0 == .network || $0 == .packActionFailed },
                   isWorthAnotherLook: { $0.saysThePackMoved },
                   refetch: { [repository] in try await repository.pack(coachID: pack.coachId, id: pack.id) },
                   apply: onFresh)
    }

    /// What a request that did not go through leaves stale: the coach's page behind an offer that was edited or
    /// removed or a coach who paused or left; the caller's packs behind a request whose outcome nobody learnt,
    /// which shows at the next look if it landed after all; and the caller's packs when the earlier request
    /// under this id is the one that stands or more of them wait than this device knew. That read is quiet:
    /// the refusal is on the popup, and a failed read must not take its place.
    private func noteRefusal(_ refusal: AppError?) async {
        switch refusal {
        case .offerChanged, .offerNotFound, .coachNotFound, .network, .bookingRequestFailed:
            changes.recordChange()
        case .packIDReused, .tooManyPackRequests:
            await store.reload(as: .booker, quietly: true)
        default:
            break
        }
    }
}

extension AppError {
    /// What the backend answers a pack write that the pack's own state or the caller's standing refuses: a
    /// product state the screen shows, logged at warning.
    var isPackRefusal: Bool {
        switch self {
        case .packNotFound, .notYourPack, .packIDReused, .tooManyPackRequests, .cannotBookSelf, .offerChanged,
             .offerNotFound, .coachNotFound, .rateLimited:
            true
        default:
            saysThePackMoved
        }
    }

    /// The refusals that mean the screen held an older state of the pack than the backend: worth reading it
    /// back.
    var saysThePackMoved: Bool {
        self == .packNotPending || self == .packNotActive
    }
}
