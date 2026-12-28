import Foundation
import Observation

/// The caller's inbox (the pinned conversation on the Chats tab), kept for the app's lifetime because the tab badge
/// and the Chats row need it before the screen was ever opened. Loads its newest page through `StoreLoader` like
/// `MyGroupsStore` (the lists' staleness rules, one request at a time, answers for a previous caller dropped), judged
/// against one fixed version because no sibling screen changes the inbox; everything is cleared on sign-out. Items are
/// ascending by id (server ULIDs), so the newest is the last.
@Observable
final class InboxStore: SessionObserver {
    private(set) var items: [InboxItem] = []
    /// An earlier page exists before the oldest item held.
    private(set) var hasOlder = false
    private(set) var isLoadingOlder = false
    /// The newest item the caller has seen, as the backend holds it or as `markRead()` just moved it.
    private(set) var lastReadID: String?
    /// The newest item the backend is known to hold as read: its own marker on a page, or a marker it answered.
    /// `lastReadID` runs ahead of it while a marker is out or was lost, and the next visit sends it again.
    @ObservationIgnored private var confirmedReadID: String?
    /// The marker on its way, so a second visit while it is out sends no second one.
    @ObservationIgnored private var sendingReadID: String?
    /// The invites whose accept the backend refused as no longer valid (`noteRefused`).
    private var refusedInviteIDs: Set<String> = []
    private let loader: StoreLoader
    /// The id to page before for the earlier page, when the last page named one.
    private var olderCursor: String?
    /// Told of every item that arrives live, so what the item is about can be read again (a booking's notice makes
    /// the coaches lists stale). Not observed: it is wiring, set once by the composition root.
    @ObservationIgnored var onLiveItem: ((InboxItem) -> Void)?

    private let repository: any InboxRepository
    private let identity: any IdentityProvider
    private let errorCenter: ErrorCenter
    private let logger: any Logging

    init(repository: any InboxRepository,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.repository = repository
        self.identity = identity
        self.errorCenter = errorCenter
        self.logger = logger
        loader = StoreLoader(noun: "the inbox",
                             category: .inbox,
                             identity: identity,
                             errorCenter: errorCenter,
                             logger: logger,
                             now: now,
                             version: { 0 })
    }

    /// True from a failed load until the next successful one.
    var loadFailed: Bool { loader.loadFailed }
    /// A page answered since the last sign-in; the screen waits until then, whether or not its task has started the
    /// load.
    var hasLoaded: Bool { loader.hasLoaded }
    /// The newest item, whatever its kind.
    var newest: InboxItem? { items.last }
    /// The newest item this build can draw, for the Chats row's caption.
    var newestVisible: InboxItem? { items.last(where: \.isVisible) }
    /// Whether the newest item this build can draw is newer than the read marker; drives the row's dot and the tab
    /// badge. An item of a kind this build does not know lights nothing, because the screen (`InboxTimeline.rows`)
    /// would show nothing new for it; `markRead()` still sends `newest.id`, hidden or not.
    var hasUnread: Bool { newestVisible.map { $0.id > (lastReadID ?? "") } ?? false }

    /// Loads once per `AppConfig.Lists.staleAfter`, or sooner when the caller changed; after a failed load it
    /// waits `AppConfig.Lists.retryAfterFailure`. A guest has no inbox: it is cleared without a request.
    func loadIfStale() async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.loadIfStale(fetch: fetchNewestPage, apply: applyNewestPage)
    }

    /// Always asks the backend (pull-to-refresh). A call made while one is in flight joins it (one for another user
    /// waits it out and then loads for them); an answer for a caller who signed out or changed is dropped.
    func reload() async {
        guard identity.currentUserID != nil else {
            clear()
            return
        }
        await loader.reload(fetch: fetchNewestPage, apply: applyNewestPage)
    }

    private func fetchNewestPage() async throws -> InboxPage {
        try await repository.page(before: nil, limit: AppConfig.Inbox.pageSize)
    }

    /// The newest page replaces what is held: the inbox is small, and older pages come back on demand.
    private func applyNewestPage(_ page: InboxPage) {
        items = page.items
        hasOlder = page.hasMore
        olderCursor = page.nextBefore
        lastReadID = Self.newer(lastReadID, page.lastReadId)
        confirmedReadID = Self.newer(confirmedReadID, page.lastReadId)
        logger.info(.inbox, "Loaded \(items.count) inbox items")
    }

    /// The page before the oldest item held; answers whether items not held before arrived. Failures reach the popup.
    /// A reload landing while the page was out (pull-to-refresh, the Chats row, the shell's sync) replaced the items
    /// wholesale, so a page before the old anchor would leave a hole and point the cursor past it: it is dropped, and
    /// Load earlier asks again before the new anchor.
    @discardableResult
    func loadOlder() async -> Bool {
        guard hasOlder, !isLoadingOlder, let userID = identity.currentUserID else { return false }
        guard let anchor = olderCursor ?? items.first?.id else { return false }
        isLoadingOlder = true
        defer { isLoadingOlder = false }
        do {
            let page = try await repository.page(before: anchor, limit: AppConfig.Inbox.pageSize)
            guard identity.isStillCaller(userID, orDrop: "Inbox page", logger: logger) else { return false }
            guard (olderCursor ?? items.first?.id) == anchor else {
                logger.debug(.inbox, "Earlier inbox page dropped: the newest page moved meanwhile")
                return false
            }
            let held = Set(items.map(\.id))
            let fresh = page.items.filter { !held.contains($0.id) }
            items = (fresh + items).sorted { $0.id < $1.id }
            hasOlder = page.hasMore
            olderCursor = page.nextBefore
            logger.debug(.inbox, "Loaded \(fresh.count) earlier inbox items")
            return !fresh.isEmpty
        } catch {
            guard !AppError.isCancellation(error) else { return false }
            logger.error(.inbox, "Loading earlier inbox items failed: \(error)")
            errorCenter.report(error)
            return false
        }
    }

    /// The caller blocked `userID`: what came from them (their invites, the notices of a booking or a pack with
    /// them) leaves the inbox at once, as the backend leaves it out of the next page.
    func dropItems(of userID: String) {
        let kept = items.filter { $0.counterpartUserID != userID }
        guard kept.count != items.count else { return }
        logger.info(.inbox, "Dropped \(items.count - kept.count) items of a blocked person from the inbox")
        items = kept
    }

    /// The backend refused the accept of an invite as no longer valid although its dates still stand: its sender
    /// lost the right to invite, an admin withdrew it, or the host took the caller out of the game. The card reads
    /// expired from now on (`isRefused`), whatever a later page says of the item, until the session ends.
    func noteRefused(_ itemID: String) {
        refusedInviteIDs.insert(itemID)
        logger.info(.inbox, "Invite \(itemID) is no longer valid; its card reads expired")
    }

    func isRefused(_ itemID: String) -> Bool {
        refusedInviteIDs.contains(itemID)
    }

    /// A live `inbox_item`: replaces the item when held (a status the backend moved), inserts it in id order otherwise.
    func apply(_ item: InboxItem) {
        if let index = items.firstIndex(where: { $0.id == item.id }) {
            items[index] = item
            logger.debug(.inbox, "Inbox item \(item.id) updated live")
        } else {
            items.insert(item, at: items.firstIndex { $0.id > item.id } ?? items.endIndex)
            logger.debug(.inbox, "Inbox item \(item.id) arrived (\(item.kind.wireName))")
        }
        onLiveItem?(item)
    }

    /// The item as an accept or a decline just answered it; one not held (a page that moved on) is left out.
    func replace(_ item: InboxItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
    }

    /// The caller has seen the inbox: the dot goes at once, and the backend hears once per newest id it has not
    /// confirmed. A refused PUT is a warning, never a popup, and a cancelled one is silent; either leaves the
    /// marker unconfirmed, so the next visit sends it again and the badge does not come back on the next launch
    /// or on another device.
    func markRead() async {
        guard let newest, let userID = identity.currentUserID else { return }
        lastReadID = Self.newer(lastReadID, newest.id)
        guard newest.id > (confirmedReadID ?? ""), sendingReadID != newest.id else { return }
        sendingReadID = newest.id
        defer { if sendingReadID == newest.id { sendingReadID = nil } }
        do {
            let marker = try await repository.markRead(itemID: newest.id)
            guard identity.isStillCaller(userID, orDrop: "Inbox read marker", logger: logger) else { return }
            lastReadID = Self.newer(lastReadID, marker)
            confirmedReadID = Self.newer(confirmedReadID, marker)
            logger.debug(.inbox, "Inbox read marker moved to \(newest.id)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.inbox, "Inbox read marker failed: \(error)")
        }
    }

    func sessionDidEnd() {
        clear()
        logger.debug(.cache, "Inbox cleared on sign-out")
    }

    private func clear() {
        items = []
        refusedInviteIDs = []
        hasOlder = false
        olderCursor = nil
        lastReadID = nil
        confirmedReadID = nil
        sendingReadID = nil
        loader.reset()
    }

    /// The later of two ids in ULID order; `nil` only when both are.
    private static func newer(_ lhs: String?, _ rhs: String?) -> String? {
        switch (lhs, rhs) {
        case (let lhs?, let rhs?): max(lhs, rhs)
        default: lhs ?? rhs
        }
    }
}
