import Foundation
import Observation

/// The caller's own coach (`GET /api/me/coach`), kept for the app's lifetime: whether the Coaching segment shows is
/// asked before any coaching screen exists, and the profile, offers and hours editors all write the same coach.
/// Loads through `StoreLoader` on the lists' staleness rules, judged against what can change the caller's coach
/// alone (`ownChanges`): a booking somebody asks for, cancels or reviews moves the coach-changes counter the lists
/// reload on and says nothing about the caller's own coach, so it costs no read here. "No coach" is an answer, not
/// a failure, and is held as long as any other. The last answer is kept on the device (`ListSnapshotStore`, swept
/// with the session) and is the first frame of the next launch, so the segment does not arrive a moment late; a
/// hint only, the load still runs. Its writes run through `WriteGate`, read a lost answer back and are logged with
/// ids only, never a text.
@Observable
final class MyCoachStore: CoachProfileStore, SessionObserver {
    private(set) var coach: Coach?
    /// Internal, not private, with the repository, the caller, both change counters and the logger, so the
    /// `+Invitation` and `+Hours` files can reach them.
    let loader: StoreLoader

    let repository: any MyCoachRepository
    let identity: any IdentityProvider
    /// What the lists and pages of coaches reload on; this store tells them of its writes and does not listen.
    let changes: ChangeTracker
    /// Counts what changed the caller's coach beside a load: where this store did not get the answer
    /// (`markStale()`), and a save or a write of the usual invitation, which a read that was out may have missed.
    let ownChanges: ChangeTracker
    private let snapshots: any ListSnapshotStore
    private let errorCenter: ErrorCenter
    let logger: any Logging
    private let tryAgainDelay: Duration

    /// What the device keeps between launches: the answer, coach or not.
    nonisolated private struct Snapshot: Codable {
        let coach: Coach?
    }

    /// A read's answer with the count of own changes it was asked at: one asked before a change made here
    /// (a save, the usual invitation) may answer the coach as it was before it.
    private struct Answer {
        let coach: Coach?
        let askedAt: Int
    }

    init(repository: any MyCoachRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         snapshots: any ListSnapshotStore = NoOpListSnapshotStore(),
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.snapshots = snapshots
        self.logger = logger
        let ownChanges = ChangeTracker()
        self.ownChanges = ownChanges
        loader = StoreLoader(noun: "the caller's coach",
                             category: .coaches,
                             identity: identity,
                             errorCenter: errorCenter,
                             logger: logger,
                             now: now,
                             version: { ownChanges.version })
        self.errorCenter = errorCenter
        self.tryAgainDelay = tryAgainDelay
        coach = identity.currentUserID.flatMap(snapshot(for:))
    }

    var isCoach: Bool { coach != nil }
    var isLoading: Bool { loader.isLoading }
    var loadFailed: Bool { loader.loadFailed }
    var hasLoaded: Bool { loader.hasLoaded }

    func loadIfStale(quietly: Bool) async {
        guard let userID = identity.currentUserID else {
            clear()
            return
        }
        // A user who signed in after launch finds their snapshot here, for the frames the load takes.
        if coach == nil, !hasLoaded { coach = snapshot(for: userID) }
        await loader.loadIfStale(quietly: quietly, fetch: fetchMine, apply: applyMine)
    }

    func reload(quietly: Bool) async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.reload(quietly: quietly, fetch: fetchMine, apply: applyMine)
    }

    @discardableResult
    func takeUntoldFailure() -> (any Error)? {
        loader.takeUntoldFailure()
    }

    func markStale() {
        guard coach != nil else { return }
        ownChanges.recordChange()
        logger.debug(.cache, "The caller's coach changed elsewhere; marked stale")
    }

    func create(_ draft: CoachDraft, after prepare: () async -> Bool) async -> CoachSaveOutcome {
        guard identity.currentUserID != nil else { return .notStored }
        // Asked now, whatever the snapshot or an earlier answer said: only "no coach" makes this a create.
        await loader.reload(fetch: fetchMine, apply: applyMine)
        guard hasLoaded, !loadFailed else {
            logger.warning(.coaches, "Coach profile not created: whether the caller is a coach could not be read")
            return .notStored
        }
        if let coach {
            logger.warning(.coaches, "Coach profile not created: the caller is a coach already; nothing was sent")
            return .existing(coach)
        }
        guard await prepare() else { return .notStored }
        return await save(draft)
    }

    func save(_ draft: CoachDraft) async -> CoachSaveOutcome {
        guard let userID = identity.currentUserID else { return .notStored }
        let isFirst = coach == nil
        let asked = ownChanges.version
        var saved: Coach?
        var refusal: AppError?
        let what = "Saving the coach profile of user \(userID)"
        let readBack = LostAnswer<Coach?>(category: .coaches,
                                          logger: logger,
                                          leavesOutcomeUnknown: { $0 == .network || $0 == .coachUpdateFailed },
                                          refetch: { [repository] in try await repository.coach() },
                                          apply: { saved = $0 })
        let gate = writeGate { refusal = $0 }
        let landed = await gate.run(what,
                                    settling: { error in
                                        await readBack.settle(what, despite: error) { $0.map(draft.matches) ?? false }.isLanded
                                    },
                                    { [repository] in saved = try await repository.save(draft) })
        guard landed, let saved, identity.isStillCaller(userID, orDrop: "Coach profile answer", logger: logger) else {
            if refusal == .offerHasPacks { showWhatHoldsTheOffer() }
            return refusal == .displayNameRequired ? .nameRequired : .notStored
        }
        keep(saved, for: userID)
        // The answer is the whole coach as the backend held it when the save was sent: current for everything
        // recorded until then. A read of the own coach that was out meanwhile may have left before the save and
        // answer after it, so the save counts as a change of its own: that read's answer is dropped
        // (`applyMine`) and the read runs once more; with none out the store stays current. The lists and the
        // coach's page behind reload.
        loader.acknowledge(version: asked)
        let before = ownChanges.version
        ownChanges.recordChange()
        loader.acknowledge(version: ownChanges.version, after: before)
        changes.recordChange()
        let verb = isFirst ? "created" : "saved"
        let state = saved.listed ? "listed" : "paused"
        logger.info(.coaches, "Coach profile \(verb) for user \(userID) (\(saved.offers.count) offers, \(state))")
        return .stored(saved)
    }

    func sessionDidEnd() {
        clear()
        logger.debug(.cache, "The caller's coach cleared on sign-out")
    }

    /// A save refused because a pack holds an offer: the request or the pack that holds it may have arrived
    /// since the Coaching pane last read, so everything of coaches is marked changed and the pane reads the
    /// packs asked of the coach again, where the refusal sends the coach to answer or close it.
    private func showWhatHoldsTheOffer() {
        changes.recordChange()
        logger.info(.coaches, "A pack holds an offer of the caller's coach; the packs asked of them are read again")
    }

    /// The frame of one write: a failure is reported to the popup and handed to `note`, since a save leads on
    /// from a name the backend asks for first; that refusal is a state the screens show, logged at warning, as
    /// is whatever else `isExpected` names for the write.
    func writeGate(_ note: @escaping (AppError?) -> Void = { _ in },
                   expecting isExpected: @escaping (AppError) -> Bool = {
                       // A name the backend asks for first, and an offer a live pack names, are answers.
                       $0 == .displayNameRequired || $0 == .offerHasPacks
                   }) -> WriteGate {
        WriteGate(category: .coaches,
                  logger: logger,
                  tryAgainDelay: tryAgainDelay,
                  report: { [errorCenter] error in
                      note(error as? AppError)
                      errorCenter.report(error)
                  },
                  isExpected: isExpected)
    }

    private func fetchMine() async throws -> Answer {
        let askedAt = ownChanges.version
        return Answer(coach: try await repository.coach(), askedAt: askedAt)
    }

    /// An answer asked before a change made here is never put over it, in the store or on the device: the
    /// loader, which saw the counter move, reads once more, and what the store holds stands meanwhile and
    /// if that read fails.
    private func applyMine(_ answer: Answer) {
        guard let userID = identity.currentUserID else { return }
        guard answer.askedAt == ownChanges.version else {
            logger.debug(.cache, "An answer for the caller's coach was asked before a change made here; dropped")
            return
        }
        keep(answer.coach, for: userID)
        logger.info(.coaches, answer.coach == nil ? "The caller is no coach" : "Loaded the caller's coach")
    }

    /// The backend's answer becomes the store's and the next launch's first frame.
    func keep(_ loaded: Coach?, for userID: String) {
        coach = loaded
        snapshots.save(Snapshot(coach: loaded), for: snapshotKey(for: userID))
    }

    private func snapshotKey(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.myCoachSnapshot, userID: userID)
    }

    private func snapshot(for userID: String) -> Coach? {
        snapshots.load(Snapshot.self, for: snapshotKey(for: userID))?.coach
    }

    private func clear() {
        coach = nil
        loader.reset()
    }
}
