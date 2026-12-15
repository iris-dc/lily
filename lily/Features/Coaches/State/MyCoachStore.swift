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
    /// Internal, not private, with the repository, the caller, the own changes and the logger, so the
    /// `+Invitation` file can reach them.
    let loader: StoreLoader

    let repository: any MyCoachRepository
    let identity: any IdentityProvider
    /// What the lists and pages of coaches reload on; this store tells them of its writes and does not listen.
    private let changes: ChangeTracker
    /// Counts what changed the caller's coach beside a load: where this store did not get the answer
    /// (`markStale()`), and a write of the usual invitation, which a read that was out may have missed.
    let ownChanges: ChangeTracker
    private let snapshots: any ListSnapshotStore
    private let errorCenter: ErrorCenter
    let logger: any Logging
    private let tryAgainDelay: Duration

    /// What the device keeps between launches: the answer, coach or not.
    nonisolated private struct Snapshot: Codable {
        let coach: Coach?
    }

    /// How a write of a date's hours names itself in the log, and what that date reads once it landed.
    private struct HoursWrite {
        let what: String
        let done: String
        let landed: (ScheduleDay) -> Bool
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
        // recorded until then. The lists and the coach's page behind reload.
        loader.acknowledge(version: asked)
        changes.recordChange()
        let verb = isFirst ? "created" : "saved"
        let state = saved.listed ? "listed" : "paused"
        logger.info(.coaches, "Coach profile \(verb) for user \(userID) (\(saved.offers.count) offers, \(state))")
        return .stored(saved)
    }

    func setHours(_ hours: [HoursInterval], on day: CalendarDay) async -> Bool {
        let wanted = hours.merged
        let write = HoursWrite(what: "Setting the hours of \(day.wireText)",
                               done: "Hours of \(day.wireText) set (\(wanted.count) intervals)",
                               landed: { $0.overridden && $0.hours.merged == wanted })
        return await writeHours(write, on: day) { [repository] in try await repository.setHours(hours, on: day) }
    }

    func resetHours(on day: CalendarDay) async -> Bool {
        let write = HoursWrite(what: "Resetting the hours of \(day.wireText)",
                               done: "Hours of \(day.wireText) reset to the general ones",
                               landed: { !$0.overridden })
        return await writeHours(write, on: day) { [repository] in try await repository.resetHours(on: day) }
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

    /// One write of a date's hours: a lost answer is read off that date's schedule. The coach itself holds no
    /// per-date hours, so nothing is kept or read here; the slots behind it changed, which the siblings learn
    /// from the change counter.
    private func writeHours(_ write: HoursWrite, on day: CalendarDay, _ send: () async throws -> Void) async -> Bool {
        guard identity.currentUserID != nil else { return false }
        let readBack = LostAnswer<CoachSchedule>(category: .coaches,
                                                 logger: logger,
                                                 leavesOutcomeUnknown: { $0 == .network || $0 == .availabilityUpdateFailed },
                                                 refetch: { [repository] in try await repository.schedule(from: day, days: 1) },
                                                 apply: { _ in })
        let gate = writeGate()
        let landed = await gate.run(write.what,
                                    settling: { error in
                                        let settlement = await readBack.settle(write.what, despite: error) { fresh in
                                            fresh.day(day).map(write.landed)
                                        }
                                        return settlement.isLanded
                                    },
                                    send)
        guard landed else { return false }
        changes.recordChange()
        logger.info(.coaches, write.done)
        return true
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

    private func fetchMine() async throws -> Coach? {
        try await repository.coach()
    }

    private func applyMine(_ loaded: Coach?) {
        guard let userID = identity.currentUserID else { return }
        keep(loaded, for: userID)
        logger.info(.coaches, loaded == nil ? "The caller is no coach" : "Loaded the caller's coach")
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
