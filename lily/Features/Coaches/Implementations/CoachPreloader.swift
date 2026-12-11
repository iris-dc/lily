import Foundation

/// Fetches ahead the coaches the cards of My sessions open, so a tapped card opens on the whole page: only a coach
/// the cache lacks, never one whose request is out or failed this session, and a bounded few out at a time.
/// A guest has no bookings and asks for nothing; a coach whose account is gone has no page. An answer is dropped
/// when its caller signed out meanwhile, when anything of coaches changed meanwhile (a page may have just found
/// the coach gone), and when a page read the coach meanwhile, which is the newer of the two. A coach whose answer
/// a change overtook is asked for once more, since the list may not be offered again. A failure is logged and not
/// tried again this session: the page reads the coach itself when it opens.
final class CoachPreloader: CoachPreloading, SessionObserver {
    private let repository: any CoachRepository
    private let cache: any CoachCache
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let logger: any Logging
    /// The requests that are out, by coach.
    private var tasks: [String: Task<Void, Never>] = [:]
    /// The coaches whose request failed this session. A success needs no note: the cache holds it, and a coach
    /// the cache let go is fetched ahead again.
    private var failed: Set<String> = []

    init(repository: any CoachRepository,
         cache: any CoachCache,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         logger: any Logging) {
        self.repository = repository
        self.cache = cache
        self.identity = identity
        self.changes = changes
        self.logger = logger
    }

    func preload(coachesOf bookings: [Booking]) {
        guard let userID = identity.currentUserID else { return }
        let version = changes.version
        for booking in bookings where hasRoom && needsCoach(of: booking) {
            let id = booking.coachId
            tasks[id] = Task { [weak self] in
                await self?.fetch(id, for: userID, at: version)
            }
        }
    }

    /// The requests still out end with the session, and the next caller's coaches are theirs to ask for; the
    /// cache sweeps itself.
    func sessionDidEnd() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
        failed.removeAll()
    }

    /// The bound is on what is out, however often a list is offered; what finds no room waits for the next list.
    private var hasRoom: Bool { tasks.count < AppConfig.Coaches.pagePreloadLimit }

    private func needsCoach(of booking: Booking) -> Bool {
        let id = booking.coachId
        return !booking.isCoachDeleted && tasks[id] == nil && !failed.contains(id) && cache.coach(id: id) == nil
    }

    /// `version` is the count of changes to coaches the list was offered at. An answer a change overtook is asked
    /// for again once, in the same place among the requests that are out; a second one waits for the next list.
    private func fetch(_ id: String, for userID: String, at version: Int) async {
        // A fetch the session's end cancelled leaves the table alone: the next session may be asking for this id.
        defer { if !Task.isCancelled { tasks[id] = nil } }
        guard await ask(for: id, by: userID, at: version) == .overtaken else { return }
        logger.debug(.cache, "Coach \(id) fetched ahead before a change to coaches; dropped and asked for again")
        guard await ask(for: id, by: userID, at: changes.version) == .overtaken else { return }
        logger.debug(.cache, "Coach \(id) fetched ahead before a change to coaches again; left to the next list")
    }

    private enum Outcome {
        /// Kept, failed, or nobody's any more: nothing to ask again.
        case settled
        /// The caller's still, and older than a change to coaches: not kept.
        case overtaken
    }

    /// One request, sent at `version` of the changes to coaches.
    private func ask(for id: String, by userID: String, at version: Int) async -> Outcome {
        do {
            let coach = try await repository.coach(id: id)
            guard isStillAsked(by: userID) else { return .settled }
            guard changes.version == version else { return .overtaken }
            guard cache.coach(id: id) == nil else {
                logger.debug(.cache, "Coach \(id) fetched ahead was read by a page meanwhile; dropped")
                return .settled
            }
            cache.store(coach)
            logger.debug(.cache, "Coach \(id) fetched ahead for their page")
        } catch {
            guard !AppError.isCancellation(error), isStillAsked(by: userID) else { return .settled }
            failed.insert(id)
            // A coach who is gone is a refusal an old booking's card expects; anything else is a fault.
            let isGone = error as? AppError == .coachNotFound
            logger.log(isGone ? .warning : .error, .coaches, "Coach \(id) could not be fetched ahead: \(error)")
        }
        return .settled
    }

    /// Whether an answer is still the asker's: their session has not ended, and nobody else took their place.
    private func isStillAsked(by userID: String) -> Bool {
        !Task.isCancelled && identity.currentUserID == userID
    }
}
