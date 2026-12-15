import Foundation
import Observation

/// The load bookkeeping the app-lifetime stores share: freshness through `ContentFreshness`, one request at a time
/// through `SingleFlight`, an answer for a caller who signed out or changed meanwhile dropped, a cancellation quiet, a
/// failure logged under `category` and reported. A load made `quietly` (for a title, or beside a screen that shows
/// something else) is logged the same and reports nothing: its failure is kept, and told by the next call that is
/// not quiet, unless a load succeeded first or the screen that asked took it to tell it itself. The store keeps what an answer means (`apply`) and clears itself for a
/// guest.
@Observable
final class StoreLoader {
    private let load = SingleFlight()
    private var freshness = ContentFreshness.standard
    /// The failure of a quiet load, and the caller it was made for, that nobody has been told of yet. No screen
    /// draws from it.
    @ObservationIgnored private var untold: (failure: any Error, userID: String)?
    /// Names the content in the log lines ("groups", "the inbox"), which read "Loading <noun> cancelled".
    private let noun: String
    private let category: LogCategory
    private let identity: any IdentityProvider
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let now: () -> Date
    /// The change counter the content reflects; a store whose content changes nowhere else answers a constant.
    private let version: () -> Int

    init(noun: String,
         category: LogCategory,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date,
         version: @escaping () -> Int) {
        self.noun = noun
        self.category = category
        self.identity = identity
        self.errorCenter = errorCenter
        self.logger = logger
        self.now = now
        self.version = version
    }

    var isLoading: Bool { load.isRunning }
    /// True from a failed load until the next successful one.
    var loadFailed: Bool { freshness.loadFailed }
    var hasLoaded: Bool { freshness.hasLoaded }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when the version or the caller changed; after a failed
    /// load it waits `AppConfig.Lists.retryAfterFailure` unless one of those happened. A guest is asked nothing.
    /// A call that is not quiet tells the failure a quiet one kept, also while it waits.
    func loadIfStale<Fetched>(quietly: Bool = false,
                              fetch: @escaping () async throws -> Fetched,
                              apply: @escaping (Fetched) -> Void) async {
        guard let userID = identity.currentUserID else { return }
        switch freshness.decision(now: now(), version: version(), userID: userID) {
        case .waitAfterFailure:
            logger.debug(.cache, "Not retrying \(noun) yet: a load failed recently")
            if !quietly { tellUntoldFailure(to: userID) }
        case .fresh:
            logger.debug(.cache, "Reusing \(noun): fresh")
        case .stale(let reason):
            logger.debug(.cache, "Reloading \(noun): \(reason)")
            await reload(quietly: quietly, fetch: fetch, apply: apply)
        }
    }

    /// Always asks the backend (pull-to-refresh, the resume protocol). A call made while one is in flight for the same
    /// user joins it; one for another user waits it out and then loads for them. A change recorded while the request was
    /// out means the answer predates it: the answer is still applied, so the screen is never empty, and the load runs
    /// once more, exactly once, inside the same `SingleFlight` task, so `isLoading` stays true through the repeat.
    /// A call that is not quiet and joined a quiet load tells the failure that load kept.
    func reload<Fetched>(quietly: Bool = false,
                         fetch: @escaping () async throws -> Fetched,
                         apply: @escaping (Fetched) -> Void) async {
        guard let userID = identity.currentUserID else { return }
        await load.run(key: userID) { [self] in
            guard await loadOnce(for: userID, quietly: quietly, fetch: fetch, apply: apply) else { return }
            logger.debug(.cache, "Version moved while loading \(noun); loading once more")
            _ = await loadOnce(for: userID, quietly: quietly, fetch: fetch, apply: apply)
        }
        if !quietly { tellUntoldFailure(to: userID) }
    }

    /// The content was changed in place to match a change recorded at `version`, so it is current for it.
    func acknowledge(version: Int) {
        freshness.acknowledge(version: version)
    }

    /// The same for the one change that moved the counter from `previous` to `version`: content that was not
    /// current before stays stale, so a change made elsewhere meanwhile is still read.
    func acknowledge(version: Int, after previous: Int) {
        freshness.acknowledge(version: version, after: previous)
    }

    /// Hands over the failure a quiet load kept for the signed-in caller, which no later call then tells: for a
    /// screen that read quietly and tells what the failure means itself. `nil` where none is kept for them.
    @discardableResult
    func takeUntoldFailure() -> (any Error)? {
        guard let kept = untold, kept.userID == identity.currentUserID else { return nil }
        untold = nil
        logger.debug(category, "The failure a quiet load of \(noun) kept was taken by the screen that tells it")
        return kept.failure
    }

    /// Forgets every load, and a failure nobody was told of; the next `loadIfStale` asks again.
    func reset() {
        freshness.reset()
        untold = nil
    }

    /// One request, applied for the caller it was made for. Answers whether `version()` moved while it was out;
    /// `false` after a dropped answer, a cancellation or a failure. A failure is reported, or kept untold when
    /// the load is quiet; an answer leaves nothing to tell.
    private func loadOnce<Fetched>(for userID: String,
                                   quietly: Bool,
                                   fetch: () async throws -> Fetched,
                                   apply: (Fetched) -> Void) async -> Bool {
        let before = version()
        do {
            let fetched = try await fetch()
            guard identity.isStillCaller(userID, orDrop: "Answer for \(noun)", logger: logger) else { return false }
            apply(fetched)
            freshness.recordSuccess(at: now(), version: before, userID: userID)
            untold = nil
            return version() != before
        } catch {
            guard !AppError.isCancellation(error) else {
                logger.debug(category, "Loading \(noun) cancelled")
                return false
            }
            guard identity.isStillCaller(userID, orDrop: "Answer for \(noun)", logger: logger) else { return false }
            freshness.recordFailure(at: now(), version: before, userID: userID)
            logger.error(category, "Loading \(noun) failed: \(error)")
            if quietly {
                untold = (failure: error, userID: userID)
            } else {
                untold = nil
                errorCenter.report(error)
            }
            return false
        }
    }

    /// Reports the failure a quiet load kept, once, to the caller it was made for; a caller who left meanwhile
    /// (the screen dismissed) is told nothing, and the failure waits for the next one.
    private func tellUntoldFailure(to userID: String) {
        guard let untold, untold.userID == userID, !Task.isCancelled else { return }
        self.untold = nil
        logger.debug(category, "Telling the failure a quiet load of \(noun) kept")
        errorCenter.report(untold.failure)
    }
}
