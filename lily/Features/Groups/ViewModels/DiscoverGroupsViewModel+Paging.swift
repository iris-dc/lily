import Foundation

/// How Discover reads on through its list. The backend filters a page after cutting it, so with a type chosen
/// a page may come back short, or empty, with matching groups still behind its cursor: only a page without a
/// cursor is the end. One ask (a search, the last card appearing, "Keep looking") follows the cursor past pages
/// that show nothing new, a few requests at most, and where it ends short of anything new the screen offers
/// the next ask itself.
extension DiscoverGroupsViewModel {
    /// Whether the screen offers to look further itself: more of the list is unread, and the pages asked for last
    /// showed nothing that would ask for the next.
    var canLookFurther: Bool { endedShort && nextCursor != nil && !isLoading }

    /// Nothing to show and the list not at its end: what stands where "nothing found" would not be true yet.
    var foundNothingSoFar: Bool { groups.isEmpty && canLookFurther }

    /// One ask of the list: the page under `cursor`, then the next while a page shows nothing new and carries a
    /// cursor, `AppConfig.Groups.pageRequestsPerAsk` requests at most. The backend filters a page after cutting
    /// it, so a page may come back short or empty with matching groups still behind its cursor: only a page
    /// without a cursor is the end. Answers the groups not on screen yet and the cursor after them; `nil` once a
    /// newer search began, which also ends the asking.
    func ask(_ scope: GroupScope,
             from cursor: String?,
             near position: Coordinate?,
             generation: Int) async throws -> Page<SportGroup>? {
        let known = cursor == nil ? [] : Set(groups.map(\.id))
        var cursor = cursor
        var requests = 0
        while true {
            let page = try await repository.groups(in: scope, cursor: cursor, near: position)
            requests += 1
            guard generation == searchGeneration else { return nil }
            let new = page.items.filter { !known.contains($0.id) }
            guard new.isEmpty, let next = page.nextCursor, requests < AppConfig.Groups.pageRequestsPerAsk else {
                return Page(items: new, nextCursor: page.nextCursor)
            }
            cursor = next
        }
    }

    /// Keeps where an ask ended: its cursor, and whether it stopped short of anything new with more to read.
    func noteEnd(of page: Page<SportGroup>) {
        nextCursor = page.nextCursor
        endedShort = page.items.isEmpty && page.nextCursor != nil
        if endedShort { logger.info(.groups, "Discover looked through its pages for one ask and found nothing new; more remain") }
    }
}
