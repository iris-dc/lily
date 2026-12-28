# Inbox State

Source: `lily/Features/Inbox/State/`

## Overview

`InboxStore` is the one source of the caller's inbox, kept for the app's lifetime because the Chats tab badge and the
inbox row need it before the screen is ever opened. It loads the newest page through the shared `StoreLoader` (the
lists' staleness rules, one request at a time, answers for a previous caller dropped), pages earlier items on demand,
applies live items the realtime controller hands it, keeps the read marker, and clears everything on sign-out as a
`SessionObserver`. Items are ascending by id (server ULIDs), so the newest is last. Since 2026-12-07 every live
item is also handed on to one listener (`onLiveItem`), which the composition root uses to mark the coaches lists
stale when a booking notice arrives.

## Interface

- `@Observable final class InboxStore: SessionObserver` `[lily/Features/Inbox/State/InboxStore.swift:InboxStore]`;
  `init(repository: any InboxRepository, identity: any IdentityProvider, errorCenter: ErrorCenter, logger: any Logging, now: @escaping () -> Date = { .now })`.
- Read-only state: `items: [InboxItem]`, `hasOlder`, `isLoadingOlder`, `lastReadID: String?`; derived `loadFailed`,
  `hasLoaded` (from the loader; there is no `isLoading`), `newest`, `newestVisible` (the last `isVisible` item), `hasUnread`
  `[lily/Features/Inbox/State/InboxStore.swift:InboxStore]`.
- `func loadIfStale() async`, `func reload() async`, `@discardableResult func loadOlder() async -> Bool` (whether
  items not held before arrived), `func apply(_ item: InboxItem)` (a live `inbox_item`), `func replace(_ item: InboxItem)`
  (an answered invite), `func markRead() async`, `func sessionDidEnd()` `[lily/Features/Inbox/State/InboxStore.swift]`.
- `@ObservationIgnored var onLiveItem: ((InboxItem) -> Void)?` (2026-12-07): told of every item `apply(_:)` takes.
  Wiring, not state: set once by the composition root, `nil` until then
  `[lily/Features/Inbox/State/InboxStore.swift:onLiveItem]`.
- `SessionObserver` requires `sessionWillEnd() async`, `sessionDidEnd()` and `sessionDidRestore()`
  `[lily/Core/Auth/Interfaces/SessionObserver.swift:SessionObserver]`; `InboxStore` defines `sessionDidEnd()`.
- Consumers: [ViewModels](../ViewModels/EGM.md) and the `InboxRow` in [Views](../Views/EGM.md).
- Since 2026-12-25: `InboxStore.noteRefused(_:)`, `isRefused(_:)` [`lily/Features/Inbox/State/InboxStore.swift:InboxStore`].

- **2026-12-26.** `InboxStore.dropItems(of userID: String)` [`lily/Features/Inbox/State/InboxStore.swift:InboxStore.dropItems(of:)`].

## Invariants

- A guest has no inbox: `loadIfStale()` and `reload()` clear the store without a request when
  `identity.currentUserID` is `nil` `[lily/Features/Inbox/State/InboxStore.swift:loadIfStale]`,
  `[lily/Features/Inbox/State/InboxStore.swift:reload]`.
- Loads go through one `StoreLoader` (noun "the inbox", category `.inbox`, `version: { 0 }` because no sibling
  screen changes the inbox): once per `AppConfig.Lists.staleAfter` (60 s), `AppConfig.Lists.retryAfterFailure` (10 s)
  after a failure `[lily/Features/Inbox/State/InboxStore.swift:init]`, `[lily/Core/Changes/StoreLoader.swift:StoreLoader]`,
  `[lily/Config/AppConfig.swift:AppConfig.Lists]`.
- The newest page replaces what is held; `lastReadID` only moves forward (`newer`, the greater ULID)
  `[lily/Features/Inbox/State/InboxStore.swift:applyNewestPage]`, `[lily/Features/Inbox/State/InboxStore.swift:newer]`.
- `loadOlder()` runs only when `hasOlder`, none is in flight and a user is signed in; it pages before
  `olderCursor ?? items.first?.id` with `AppConfig.Inbox.pageSize` (50); the answer is dropped if the caller changed
  (`identity.isStillCaller`) or the anchor moved meanwhile (a reload replaced the items, so the page would leave a
  hole); fresh items are merged by id and the list re-sorted ascending
  `[lily/Features/Inbox/State/InboxStore.swift:loadOlder]`, `[lily/Config/AppConfig+Inbox.swift:AppConfig.Inbox.pageSize]`.
- `apply(_:)` replaces a held item by id or inserts it in id order; `replace(_:)` touches only a held item
  `[lily/Features/Inbox/State/InboxStore.swift:apply]`, `[lily/Features/Inbox/State/InboxStore.swift:replace]`.
- `apply(_:)` calls `onLiveItem` once per live item, after the item is placed, whether it replaced a held item or
  was inserted, and whatever its kind (the listener filters). A page (`loadIfStale`, `reload`, `loadOlder`) and
  `replace(_:)` never call it: only what arrives live is handed on. The closure is not observed and is not cleared
  with the session: it is the app's wiring, not the caller's data. The composition root's listener bumps the
  coach-changes counter for an item with a `booking` payload and leaves any other alone
  `[lily/Features/Inbox/State/InboxStore.swift:apply]`, `[lily/Features/Inbox/State/InboxStore.swift:onLiveItem]`,
  `[lily/App/AppDependencies+Coaches.swift:wireBookingNotices]`.
- `hasUnread` compares the newest visible item's id with the read marker: an item of a kind this build cannot draw
  lights nothing, while `markRead()` still sends `newest.id`, hidden or not. `newestVisible` and `hasUnread` ask
  `InboxItem.isVisible`, which hides the five booking kinds in a build with `AppConfig.FeatureFlags.coaches` off
  (2026-12-07): such a notice then captions no Chats row and lights neither the dot nor the tab badge
  `[lily/Features/Inbox/State/InboxStore.swift:hasUnread]`, `[lily/Features/Inbox/State/InboxStore.swift:newestVisible]`,
  `[lily/Features/Inbox/State/InboxStore.swift:markRead]`, `[lily/Features/Inbox/Models/InboxItem.swift:isVisible]`.
- `markRead()` sends once per newer newest id: the marker moves locally first, the answer is merged with `newer`, a
  refused PUT is a warning and never a popup, a cancellation is silent
  `[lily/Features/Inbox/State/InboxStore.swift:markRead]`.
- `sessionDidEnd()` clears items, cursor, marker and the loader
  `[lily/Features/Inbox/State/InboxStore.swift:sessionDidEnd]`, `[lily/Features/Inbox/State/InboxStore.swift:clear]`.
- Main-actor isolated by the target's default; observed through `@Observable`.
- 2026-12-25: the ids of invites whose accept the backend refused as no longer valid are kept in memory for the
  session, survive a reload of the inbox and are emptied by `clear()`. One info line a refusal: "Invite <id> is
  no longer valid; its card reads expired".

- **2026-12-26.** `dropItems(of:)` removes every held item whose `counterpartUserID` is that person and writes one info
  line with the count; with nothing of theirs held it changes and logs nothing
  [`lily/Features/Inbox/State/InboxStore.swift:InboxStore.dropItems(of:)`].

## Side Effects

- `repository.page(before: nil, limit: 50)` on `loadIfStale` and `reload`; `repository.page(before: anchor, limit: 50)`
  on `loadOlder`; `repository.markRead(itemID:)` on `markRead`
  `[lily/Features/Inbox/State/InboxStore.swift:fetchNewestPage]`, `[lily/Features/Inbox/State/InboxStore.swift:loadOlder]`,
  `[lily/Features/Inbox/State/InboxStore.swift:markRead]`.
- `errorCenter.report(error)` when an earlier page fails; the loader is given the same `errorCenter` for the newest
  page `[lily/Features/Inbox/State/InboxStore.swift:loadOlder]`, `[lily/Features/Inbox/State/InboxStore.swift:init]`.
- Logging under `.inbox`: info "Loaded N inbox items"; debug on an earlier page loaded or dropped, a live item updated
  or arrived, the marker moved; warning on a refused marker; error on a failed earlier page; `.cache` debug on the
  sign-out clearing `[lily/Features/Inbox/State/InboxStore.swift]`.
- `onLiveItem?(item)` on every `apply(_:)` (2026-12-07); what the listener does is its own (in the app, a
  `ChangeTracker.recordChange()` on the coach-changes counter for a booking notice)
  `[lily/Features/Inbox/State/InboxStore.swift:apply]`.
- No disk, UserDefaults, timers or spawned tasks of its own.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxStoreTests.swift`, `InboxStoreReadingTests.swift`,
  `InboxStoreConcurrencyTests.swift`).
- `onLiveItem` (2026-12-07): `lilyTests/Coaches/BookingNoticeTests.swift`,
  `BookingNoticeTests.aLiveNoticeIsUnreadAndIsHandedOn` (a live booking notice lights `hasUnread`, is the newest
  visible item and reaches the listener once); through the composition root,
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.aLiveBookingNoticeMarksTheCoachesListsStale` (an event reminder arriving live
  leaves the coach-changes counter alone, a booking notice moves it by one).

- **2026-12-26**: `lilyTests/Inbox/InboxViewModelModerationTests.swift`
  (`theStoreDropsWhatABlockedPersonSentAndLogsItOnce`).

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: none changed.
- Invariants: `InboxStore.markRead()` sends when the newest card is newer than what the backend confirmed
  (`confirmedReadID`, taken from each page's `lastReadId` and from a mark's answer), not than what the device
  marked, and one request at a time; `clear()` forgets both, so a mark whose request failed is sent again on the
  next visit [`lily/Features/Inbox/State/InboxStore.swift:InboxStore.markRead`].
- Side Effects: at most one `PUT` of the read marker in flight.
- Verification: `lilyTests/Inbox/InboxStoreReadingTests.swift` (+2; written, not run).
