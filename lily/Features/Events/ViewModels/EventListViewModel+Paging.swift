import Foundation

/// Where a list of the caller's own games stands between pages.
nonisolated struct OwnGamesPaging: Equatable, Sendable {
    /// A game the caller just joined, made or left, and when the list took it.
    struct OwnWrite: Equatable, Sendable {
        let event: SportEvent
        let at: Date
    }

    /// The `nextCursor` of the last page read: `nil` once the list was read to its end, and for a whole list.
    var nextCursor: String?
    /// The generation the page that is out was asked for; `nil` while none is.
    var pageOutFor: Int?
    /// The last row showed while its page could not be asked for: a load was out, or a page of a list read again
    /// since. The row will not show a second time by itself, so the ask is made once that settles.
    var owesNextPage = false
    /// Moves with every first page and every clearing: a page asked for before either continues a list that is gone.
    var generation = 0
    /// The caller's last writes by event id, each standing over an answer for `AppConfig.Events.ownWriteGrace`.
    var ownWrites: [String: OwnWrite] = [:]

    var isLoadingMore: Bool { pageOutFor != nil }

    /// The session ended, or the list was cleared: nothing of the pages read is the next list's.
    mutating func startOver() {
        self = OwnGamesPaging(generation: generation + 1)
    }
}

/// The caller's own games come a page at a time (`scope=joined`: from now on, soonest first). A load reads the first
/// page and the list asks for the next one when its last row shows, never for everything at once. A page may be
/// short, or empty, and still name a next one, and a game whose start moved may come on two: the list ends where a
/// page names no next, and a repeat is dropped by its id. Every other scope is one whole list, as it was.
extension EventListViewModel {
    /// More of the list stands on the backend than is held here.
    var hasMore: Bool { paging.nextCursor != nil }

    /// How many games the list shows when it holds them all; `nil` while more stand on the backend, when the
    /// number would be the rows read so far and no total.
    var totalCount: Int? { hasMore ? nil : visibleEvents.count }

    /// What a load asks for: the first page of a paged scope, the whole list of any other.
    func firstAnswer(near position: Coordinate?) async throws -> Page<SportEvent> {
        guard scope.isPaged else { return Page(items: try await repository.events(in: scope, near: position)) }
        return try await ask(from: nil)
    }

    /// A load's answer as the list holds it: the cursor is kept for the next page, repeats go, and what the caller
    /// wrote a moment ago stands over an answer that has not caught up with it.
    func settled(_ answer: Page<SportEvent>) -> [SportEvent] {
        paging.nextCursor = answer.nextCursor
        paging.generation += 1
        var seen: Set<String> = []
        return applyingOwnWrites(to: answer.items.filter { seen.insert($0.id).inserted })
    }

    /// The next page, asked for when the list's last row shows. One at a time, none while a load is out (its first
    /// page starts the list over), and an answer for a list that was read again or cleared meanwhile is dropped. An
    /// ask that has to wait for either is remembered and made when it settles (`loadMoreIfOwed`); one made while
    /// this list's own page is out is that page's. A failure reaches the popup and keeps the cursor: the row
    /// showing again asks again, and a cursor the backend refuses for good goes with the next load, which starts
    /// over.
    func loadMore() async {
        let waitsForAnotherList = paging.isLoadingMore && paging.pageOutFor != paging.generation
        guard !isLoading, !waitsForAnotherList else { return noteOwedPage() }
        guard let cursor = paging.nextCursor, !paging.isLoadingMore else { return }
        let generation = paging.generation
        paging.pageOutFor = generation
        await readPage(after: cursor)
        // A list cleared meanwhile may have a page of its own out: its mark is not this one's to take down.
        if paging.pageOutFor == generation { paging.pageOutFor = nil }
        await loadMoreIfOwed()
    }

    /// Makes the ask that had to wait, now that the load or the page it waited for has settled.
    func loadMoreIfOwed() async {
        guard paging.owesNextPage else { return }
        paging.owesNextPage = false
        await loadMore()
    }

    private func noteOwedPage() {
        guard !paging.owesNextPage else { return }
        paging.owesNextPage = true
        logger.debug(.events, "The next page of scope \(scope) waits for the read that is out")
    }

    /// One page appended to the list, or its failure reported.
    private func readPage(after cursor: String) async {
        let (generation, userID) = (paging.generation, identity.currentUserID)
        do {
            let page = try await ask(from: cursor)
            guard paging.generation == generation, identity.currentUserID == userID else {
                logger.debug(.cache, "More events for scope \(scope) answered for a list read again meanwhile; dropped")
                return
            }
            var next = events
            for event in page.items where !next.contains(where: { $0.id == event.id }) {
                if scope == .joined { Self.insertByStart(event, into: &next) } else { next.append(event) }
            }
            paging.nextCursor = page.nextCursor
            // A later page is an answer like the first: a game left a moment ago may still stand on it.
            keep(applyingOwnWrites(to: next), for: userID)
            logger.info(.events, "Loaded \(page.items.count) more events for scope \(scope); more remain: \(hasMore)")
        } catch {
            guard !AppError.isCancellation(error), paging.generation == generation, identity.currentUserID == userID else {
                logger.debug(.events, "Loading more events for scope \(scope) ended without an answer to show")
                return
            }
            logger.error(.events, "Loading more events failed for scope \(scope): \(error)")
            errorCenter.report(error)
        }
    }

    /// Into a local copy where a change has more than one step, so the list (and its snapshot) is written once.
    static func insertByStart(_ event: SportEvent, into events: inout [SportEvent]) {
        events.insert(event, at: events.firstIndex { $0.startsAt > event.startsAt } ?? events.endIndex)
    }

    /// The list took a game the caller just joined, made or left, or is told of one written on a screen no list of
    /// theirs stands behind. The backend's index of a person's games follows a write a moment late, so for a short
    /// while that game stands over what a list read answers.
    func noteOwnWrite(_ event: SportEvent) {
        guard scope == .joined else { return }
        paging.ownWrites[event.id] = OwnGamesPaging.OwnWrite(event: event, at: now())
    }

    /// One ask of a paged list: the page from `cursor`, and the pages after it while what was read holds no game
    /// and a next page is named, up to `AppConfig.Events.pageRequestsPerAsk` requests.
    private func ask(from cursor: String?) async throws -> Page<SportEvent> {
        var (items, next, requests) = ([SportEvent](), cursor, 0)
        repeat {
            let page = try await repository.page(of: scope, after: next)
            items += page.items
            next = page.nextCursor
            requests += 1
        } while items.isEmpty && next != nil && requests < AppConfig.Events.pageRequestsPerAsk
        if requests > 1 { logger.debug(.events, "Asked \(requests) pages of scope \(scope) for \(items.count) events") }
        return Page(items: items, nextCursor: next)
    }

    /// The caller's own games are those whose start is not past, the listing's own rule: one that began is the
    /// history's, and an answer that lacks it lags nothing.
    func startsAhead(_ event: SportEvent) -> Bool { event.startsAt >= now() }

    /// The answer with the caller's recent writes over it: a game ahead that they are in and the answer lacks is
    /// put in by its start, one they left that the answer still holds is taken out. Writes older than the grace
    /// are let go.
    private func applyingOwnWrites(to items: [SportEvent]) -> [SportEvent] {
        let cutoff = now().addingTimeInterval(-AppConfig.Events.ownWriteGrace)
        paging.ownWrites = paging.ownWrites.filter { $0.value.at >= cutoff }
        guard scope == .joined, !paging.ownWrites.isEmpty else { return items }
        var next = items
        for write in paging.ownWrites.values.sorted(by: { $0.at < $1.at }) {
            let held = next.firstIndex { $0.id == write.event.id }
            if write.event.participates, held == nil, startsAhead(write.event) {
                Self.insertByStart(write.event, into: &next)
                logger.debug(.cache, "Event \(write.event.id) kept in scope \(scope): the answer lags the caller's join")
            } else if !write.event.participates, let held {
                next.remove(at: held)
                logger.debug(.cache, "Event \(write.event.id) kept out of scope \(scope): the answer lags the caller's leave")
            }
        }
        return next
    }
}
