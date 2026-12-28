import Foundation

/// Fetches a tournament by id and pushes its detail through `AppNavigation.openFromNotification`, with a match's sheet
/// up when one is named: a tapped match reminder goes through it (the inbox's reminder card carries the name and needs
/// no fetch). The detail it fetched for the name is kept (`TournamentDetailCache`), so the screen it pushes draws
/// whole at once instead of the name over an empty page. A tournament that is gone or unreachable reaches the
/// popup; cancellation stays quiet. Both are for the caller who tapped: an answer that comes after their session
/// opens nothing, keeps nothing and says nothing.
final class TournamentOpener {
    private let tournaments: any TournamentRepository
    private let navigation: AppNavigation
    /// Whether what was fetched is still the caller's to be taken to: not after their session.
    private let places: any PlaceKeeping
    private let cache: any TournamentDetailCache
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(tournaments: any TournamentRepository,
         navigation: AppNavigation,
         places: any PlaceKeeping,
         cache: any TournamentDetailCache,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.tournaments = tournaments
        self.navigation = navigation
        self.places = places
        self.cache = cache
        self.errorCenter = errorCenter
        self.logger = logger
    }

    /// `source` names what asked (a notification) in the warning when the tournament cannot be opened.
    @discardableResult
    func open(tournamentID: String, matchID: String?, from source: String) async -> Bool {
        let asked = places.stand()
        let what = "Tournament \(tournamentID) behind \(source)"
        do {
            let detail = try await tournaments.tournament(id: tournamentID)
            guard places.isStillCaller(at: asked, orDrop: what) else { return false }
            cache.store(detail)
            let destination = TournamentDestination(id: tournamentID,
                                                    name: detail.tournament.name,
                                                    matchID: matchID,
                                                    preview: detail.tournament)
            navigation.openFromNotification(destination)
            return true
        } catch {
            guard !AppError.isCancellation(error), places.isStillCaller(at: asked, orDrop: what) else { return false }
            logger.warning(.tournaments, "Tournament \(tournamentID) behind \(source) is unavailable: \(error)")
            errorCenter.report(error)
            return false
        }
    }
}
