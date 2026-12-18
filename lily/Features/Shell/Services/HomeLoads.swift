import Foundation

/// What Home reads when it shows: the caller's games, groups and tournaments and the bookings behind the next
/// session's card, alongside, so the screen's wait lasts one round trip and not four. Home asks on every
/// occasion it has (a new caller, a game, a tournament or a booking changed elsewhere), and one occasion often
/// follows another before the first one's reads have answered. Run in the view's own task, a list's read is
/// cancelled with its occasion and ends with nothing, and the read the next occasion asks for is dropped while
/// the cancelled one is still on its way out: the list keeps its old rows, or its wait, until some later
/// occasion. So the reads run in a task of their own (`SingleFlight`): an occasion that comes while they are
/// out takes none of them down, waits for them, and then reads what is stale by then, which each list and
/// store decides by its own rules.
final class HomeLoads {
    private let session: SessionController
    private let lists: ShellLists
    private let myGroups: MyGroupsStore
    private let bookings: any BookingsStore
    private let flight = SingleFlight()

    init(session: SessionController, lists: ShellLists, myGroups: MyGroupsStore, bookings: any BookingsStore) {
        self.session = session
        self.lists = lists
        self.myGroups = myGroups
        self.bookings = bookings
    }

    /// One occasion's reads; `occasion` says what it is for. Asked again for the same one while its reads are
    /// out, the call shares them; asked for another, it waits them out and reads for that one after. The
    /// position follows in the caller's own task.
    func loadIfStale(for occasion: some Hashable) async {
        await flight.run(key: AnyHashable(occasion)) { [self] in await load() }
        await loadPositions()
    }

    /// The caller's games and groups are theirs alone, so a guest asks for nothing, and nothing is asked before
    /// the pool confirmed the cached user (the requests need the token that check obtains anyway).
    private func load() async {
        await session.restore()
        guard HomeContent(for: session.state) == .overview else { return }
        async let games: Void = lists.homeEvents.loadIfStale()
        async let groups: Void = loadGroupsIfStale()
        async let mine: Void = loadTournamentsIfStale()
        async let sessions: Void = loadBookingsIfStale()
        _ = await (games, groups, mine, sessions)
    }

    /// The position the cards say their distance from. It may wait on a first fix, or on the permission's
    /// prompt, for seconds: outside the reads' task, so the occasion that follows reads without waiting for
    /// it, and ended with the caller that asked.
    private func loadPositions() async {
        guard !Task.isCancelled, HomeContent(for: session.state) == .overview else { return }
        await lists.homeEvents.loadUserLocation()
        if AppConfig.FeatureFlags.tournaments { await lists.homeTournaments.loadUserLocation() }
    }

    private func loadGroupsIfStale() async {
        if AppConfig.FeatureFlags.groups { await myGroups.loadIfStale() }
    }

    private func loadTournamentsIfStale() async {
        if AppConfig.FeatureFlags.tournaments { await lists.homeTournaments.loadIfStale() }
    }

    /// The store keeps an answer that is fresh, so a return to Home costs no request.
    private func loadBookingsIfStale() async {
        if AppConfig.FeatureFlags.coaches { await bookings.loadIfStale() }
    }
}
