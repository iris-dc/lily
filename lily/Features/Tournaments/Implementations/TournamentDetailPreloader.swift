import Foundation

/// Fetches ahead the details whose first frame would otherwise jump: the open team tournaments the caller entered
/// (in registration or in progress, which the backend caps per user, well under the cache's size), whose detail draws
/// their team above the fold. Only what the cache lacks, or holds older than the list's copy, is asked for, a bounded
/// few per list answer and never one id twice at a time; an answer for a caller who signed out meanwhile is dropped,
/// and one older than what the cache took meanwhile is too. Failures are logged and forgotten: the detail screen
/// loads for itself when it opens.
final class TournamentDetailPreloader: TournamentDetailPreloading, SessionObserver {
    private let repository: any TournamentRepository
    private let cache: any TournamentDetailCache
    private let identity: any IdentityProvider
    private let logger: any Logging
    private var tasks: [String: Task<Void, Never>] = [:]

    init(repository: any TournamentRepository,
         cache: any TournamentDetailCache,
         identity: any IdentityProvider,
         logger: any Logging) {
        self.repository = repository
        self.cache = cache
        self.identity = identity
        self.logger = logger
    }

    func preload(_ tournaments: [Tournament]) {
        guard let userID = identity.currentUserID else { return }
        let wanted = tournaments.filter(needsDetail).prefix(AppConfig.Tournaments.detailPreloadLimit)
        for tournament in wanted where tasks[tournament.id] == nil {
            tasks[tournament.id] = Task { [weak self] in
                await self?.fetch(tournament.id, for: userID)
            }
        }
    }

    /// The requests still out end with the session; the cache sweeps itself.
    func sessionDidEnd() {
        tasks.values.forEach { $0.cancel() }
        tasks.removeAll()
    }

    /// The caller's own open team tournaments, when the cache holds nothing for one or a copy older than the list's.
    /// A finished or cancelled one is cached when it is first opened, never fetched ahead.
    private func needsDetail(_ tournament: Tournament) -> Bool {
        guard tournament.isTeam, tournament.hasEntered, !tournament.status.isOver else { return false }
        guard let cached = cache.detail(id: tournament.id)?.tournament else { return true }
        return cached.lastChangedAt < tournament.lastChangedAt
    }

    private func fetch(_ id: String, for userID: String) async {
        // A fetch the session's end cancelled leaves the table alone: the next session may hold this id already.
        defer { if !Task.isCancelled { tasks[id] = nil } }
        do {
            let detail = try await repository.tournament(id: id)
            guard !Task.isCancelled, identity.currentUserID == userID else { return }
            // The detail screen may have stored a newer answer while this one was out (a write made there).
            if let cached = cache.detail(id: id)?.tournament, cached.lastChangedAt > detail.tournament.lastChangedAt {
                logger.debug(.cache, "Tournament \(id) fetched ahead is older than the cached detail; dropped")
                return
            }
            cache.store(detail)
            logger.debug(.cache, "Tournament \(id) fetched ahead for its detail")
        } catch {
            logger.debug(.cache, "Tournament \(id) could not be fetched ahead: \(error)")
        }
    }
}

/// The preloader of a list built without one (previews, tests): fetches nothing.
final class NoOpTournamentDetailPreloader: TournamentDetailPreloading {
    func preload(_ tournaments: [Tournament]) {}
}
