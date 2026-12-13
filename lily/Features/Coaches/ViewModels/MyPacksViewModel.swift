import Foundation
import Observation

/// "My packs" on My sessions: the caller's packs as the person who asked for them, laid out as the section lists
/// them (the approved ones, then the requests that wait); closing an approved pack and taking a request back,
/// each after its question; and the way from a pack to the booking of its next session. The packs store is the
/// truth and reloads on its own rules; a write goes through the pack writer, which puts the answer back into the
/// store, so a card changes or leaves without a reload, and which records a change where the backend no longer
/// has the pack, so the pane's next read, keyed on that counter, takes the card away. "Book a session" reads
/// the pack's coach, from the session's cache where it holds them, and pushes that coach's schedule on the
/// tab's stack with the pack's offer chosen; a coach who takes no bookings any more gets their page instead,
/// which says so.
@Observable
final class MyPacksViewModel {
    /// What "Book a session" runs on: where a pack's coach is read, whose packs they are, and the stack the
    /// schedule goes on.
    struct Routes {
        let coaches: any CoachRepository
        let cache: any CoachCache
        let identity: any IdentityProvider
        let navigation: AppNavigation
    }

    /// The question that waits for the caller's word.
    var question: PackQuestion?
    /// The packs a write is out for. Their cards stay as they are; a second tap is dropped.
    private(set) var writing: Set<String> = []
    /// The pack whose coach is being read for the schedule; another tap meanwhile is dropped.
    private(set) var opening: String?

    private let store: any PacksStore
    private let writer: any PackWriting
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    /// `nil` for a list that leads nowhere: its cards open nothing.
    private let routes: Routes?

    init(store: any PacksStore,
         writer: any PackWriting,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         routes: Routes? = nil) {
        self.store = store
        self.writer = writer
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        self.routes = routes
    }

    /// The cards of the section: the approved packs first, then the requests that wait, each group newest
    /// first as the store holds it. A pack that ended is not among them.
    var listings: [MyPackListing] {
        let listed = store.packs(as: .booker).compactMap(MyPackListing.init)
        return listed.filter { !$0.isWaiting } + listed.filter(\.isWaiting)
    }

    /// How far the first read of the caller's packs has come, whatever it answered: what the section's arrival
    /// is animated on, so a card that comes or goes afterwards is no arrival.
    var phase: LoadPhase {
        if store.hasLoaded(as: .booker) { return .arrived }
        return store.loadFailed(as: .booker) ? .failed : .waiting
    }

    /// What My sessions shows, the caller's sessions and packs together. The sessions speak first; where there
    /// are none, packs to list are content of their own, and packs still awaited keep the pane waiting, so "No
    /// sessions yet" never stands for a moment over a pack that is about to arrive.
    func paneState(over sessions: ListState) -> ListState {
        guard sessions == .empty else { return sessions }
        if !listings.isEmpty { return .content }
        return store.listState(as: .booker) == .loading ? .loading : .empty
    }

    /// Reads the caller's packs unless the store holds an answer that is still good.
    func load() async {
        await store.loadIfStale(as: .booker)
    }

    /// "Close" on an approved pack: asked first, since no session can be booked from a closed pack.
    func askToClose(_ pack: SessionPack) {
        guard pack.canClose(as: .booker), !writing.contains(pack.id) else { return }
        question = .close(pack)
    }

    /// "Withdraw" on a request: asked first, since the coach may be about to answer.
    func askToWithdraw(_ pack: SessionPack) {
        guard pack.canWithdraw(as: .booker), !writing.contains(pack.id) else { return }
        question = .withdraw(pack)
    }

    /// The caller said yes. The writer reports a failure and keeps the store right either way.
    func confirm(_ question: PackQuestion) async {
        let pack = question.pack
        guard !writing.contains(pack.id) else { return }
        writing.insert(pack.id)
        defer { writing.remove(pack.id) }
        let answer: SessionPack?
        switch question {
        case .close: answer = await writer.close(pack)
        case .withdraw: answer = await writer.cancel(pack)
        }
        if answer == nil {
            logger.debug(.coaches, "Pack \(pack.id) was not changed; its card stays as the store has it")
        }
    }

    /// "Book a session" on an approved pack with a session left: the schedule of its coach, on the tab's path,
    /// with the pack's offer chosen. Nothing opens for a pack that has none left, while another is opening,
    /// after a failed read of the coach, which was reported, or for a caller who left meanwhile.
    func book(_ pack: SessionPack) async {
        guard let routes, pack.canBook, opening == nil, let userID = routes.identity.currentUserID else { return }
        opening = pack.id
        defer { opening = nil }
        guard let coach = await coach(of: pack, through: routes),
              routes.identity.isStillCaller(userID, orDrop: "The schedule of a pack's coach", logger: logger) else {
            return
        }
        routes.cache.store(coach)
        guard coach.takesBookings else {
            logger.info(.coaches, "Coach \(coach.id) of pack \(pack.id) takes no bookings; their page says so")
            routes.navigation.pushOnCoaches(CoachDestination(coach: coach))
            return
        }
        logger.info(.coaches, "Booking from pack \(pack.id): the schedule of coach \(coach.id), offer \(pack.offer.id)")
        routes.navigation.pushOnCoaches(CoachScheduleDestination(coach: coach, offerID: pack.offer.id))
    }

    /// The pack's coach: the session's copy where it holds one, else as the backend answers. A coach who is
    /// gone takes their packs along, so the lists are told.
    private func coach(of pack: SessionPack, through routes: Routes) async -> Coach? {
        if let held = routes.cache.coach(id: pack.coachId) { return held }
        do {
            return try await routes.coaches.coach(id: pack.coachId)
        } catch {
            guard !AppError.isCancellation(error) else { return nil }
            if error as? AppError == .coachNotFound {
                logger.warning(.coaches, "Coach \(pack.coachId) of pack \(pack.id) is gone")
                changes.recordChange()
            } else {
                logger.error(.coaches, "Reading coach \(pack.coachId) for pack \(pack.id) failed: \(error)")
            }
            errorCenter.report(error)
            return nil
        }
    }
}
