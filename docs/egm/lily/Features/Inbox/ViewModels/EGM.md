# Inbox ViewModels

Source: `lily/Features/Inbox/ViewModels/`

## Overview

`InboxViewModel` is the inbox screen's model: the store's items as timeline rows, Accept and Decline on an invite, the
event behind an event reminder, the tournament behind a match reminder, the group behind an ownership notice and,
since 2026-12-07, the pane of the Coaches tab a booking notice speaks of. It
holds no copy of the items; they live in
`InboxStore` ([State](../State/EGM.md)), which the realtime controller and the Chats row share.

## Interface

- `@Observable final class InboxViewModel` `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel]`;
  `init(store: InboxStore, repository: any InboxRepository, opener: EventOpener, myGroups: MyGroupsStore, groupRepository: any GroupRepository (2026-11-15), tournamentChanges: ChangeTracker, eventChanges: ChangeTracker (2026-11-15), bookingNotices: any BookingNoticeOpening (2026-12-07), navigation: AppNavigation, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, now: @escaping () -> Date = { .now })`.
- State: `store`, `busyItemIDs: Set<String>` (answers in flight), `openingItemID: String?` (the reminder whose game
  is being fetched, the ownership notice or the booking notice being opened), `now`; derived `rows: [InboxTimelineRow]` (`InboxTimeline.rows(store.items)`), `hasOlder`,
  `isLoadingOlder`, `loadFailed`, `isInitialLoad` (`!store.hasLoaded && !store.loadFailed`), `listState: ListState`
  (2026-12-10; `lily/Core/Changes/ListState.swift`), `newestID`;
  `isBusy(_ item: InboxItem) -> Bool`.
- Actions: `appear() async`, `refresh() async`, `loadOlder() async` (answers nothing; the store's Bool is dropped),
  `noteNewItems() async`,
  `accept(_:) async`, `decline(_:) async`, `openEvent(for:) async`, `openTournament(for:)`, `openGroup(for:) async`,
  `openBooking(for:) async` (2026-12-07).
- Private: `answer(_:verb:wanting:_:)`, `noteLanded(_:of:)`, `syncRoom(forEvent:)` (2026-11-15),
  `inviteReadBack: LostAnswer<[InboxItem]>`,
  `restated(_:for:)`, `AppError.isInviteVerdict` (`inviteNotPending` or `inviteExpired`)
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:isInviteVerdict]`.

## Invariants

- `appear()` and `refresh()` load (if stale, or always) and then mark read; `noteNewItems()` marks a live arrival read
  while the screen is open `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:appear]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:refresh]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:noteNewItems]`.
- `isInitialLoad` waits on the store's first answer or failure, not on `isLoading`, so the empty state never shows for
  one commit before the wait `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:isInitialLoad]`.
- `listState` (2026-12-10) is `ListState(isInitialLoad:isEmpty:loadFailed:)` over `isInitialLoad`, `rows.isEmpty`
  and `loadFailed`: `.content` whenever a card is drawn, whatever a later load did; else `.loading` before the
  first answer; else `.failed` or `.empty`. Emptiness is judged on the rows, so items of kinds this build cannot
  draw are no content. The screen's fades are keyed by it
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:listState]`.
- One answer per invite at a time: `answer` returns at once while the item is in `busyItemIDs`; a `TRY_AGAIN` is
  repeated once through `LostRace.attemptTwice` after `tryAgainDelay` (400 ms by default)
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:answer]`, `[lily/Config/AppConfig.swift:AppConfig.API.tryAgainDelay]`.
- An outcome left unknown (`.network`, `.inviteActionFailed`) is read back through `LostAnswer` before any popup:
  `store.reload()` is the refetch (a failed reload throws `.inboxUnavailable` into the read-back), and the card's
  `inviteAnswer.status` equal to the wanted status means the tap went through: nothing is reported and an accept
  reloads Mine and, for a tournament invite, bumps `tournamentChanges`, for an event invite `eventChanges`
  (2026-11-15; the page names no group, tournament or event, so nothing opens); a card still pending is reported. A verdict
  on the invite (`inviteNotPending`, `inviteExpired`) is a stale card, not a fault: the same read-back runs
  (`isWorthAnotherLook`), then a warning and the report, so the card shows the invite as the backend has it; any other
  failure logs at error and is reported; a cancellation is silent
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:answer]`, `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:inviteReadBack]`.
- `membershipLimitReached` on a tournament invite is restated as `AppError.tournamentMembershipLimit`, since the inbox
  route answers the groups cap and the tournaments cap under one code
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:restated]`.
- Accept: the answered item replaces the held one; a group goes into Mine at once and its chat opens; a tournament
  bumps `tournamentChanges`, reloads Mine first when the caller has entered, then opens the tournament; an event
  bumps `eventChanges` and, when the fresh event says the caller participates (the room rode the acceptance
  transaction), runs `syncRoom(forEvent:)` — Mine reloads, then the room fetched by the event's id is placed only
  when it answers with the membership, else a debug line and Mine's reload stands (the event detail's join recipe) —
  and opens the event's detail on Home (2026-11-15); an acceptance
  naming none reloads Mine, opens nothing and shows no popup `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`.
- `openEvent(for:)` and `openGroup(for:)` run one at a time (`openingItemID`) and only for an item with their payload;
  `openTournament(for:)` needs a `matchReminder` and fetches nothing. `openGroup` finds the group in Mine (reloading it
  once when not yet held — the caller owns the group now, so Mine is where it surfaces) and opens it on Home; a group
  Mine never learns logs a warning and reports `AppError.groupNotFound`
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openEvent]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openTournament]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openGroup]`.
- `openBooking(for:)` (2026-12-07) runs only for an item with a `booking` payload and one at a time
  (`openingItemID`, the same gate as `openEvent` and `openGroup`). It fetches nothing and reports nothing itself:
  it hands the payload's `recipientRole` and `bookingId` to the injected `BookingNoticeOpening`
  (`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift`) with the source `"notice <item id>"`, and the
  opener picks the pane (Coaching for a coach's notice, My sessions for a booker's) and has it read its list again
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openBooking]`. In a build with
  `AppConfig.FeatureFlags.coaches` off no row is a booking notice (`rows` goes through `InboxTimeline.rows`, which
  asks `InboxItem.isVisible`), and the opener itself opens nothing when the Coaches tab is not shown (a warning,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:open`).
- Main-actor isolated by the target's default.

## Side Effects

- `repository.accept(itemID:)` and `repository.decline(itemID:)`; `store.loadIfStale()`, `store.reload()`,
  `store.loadOlder()`, `store.markRead()`, `store.replace(_:)` `[lily/Features/Inbox/ViewModels/InboxViewModel.swift]`.
- `myGroups.add(group)` and `myGroups.reload()` (an accept's, and `openGroup`'s for a group not yet held);
  `groupRepository.group(id:)` and `myGroups.add(room)` on an accepted event invite's `syncRoom` (2026-11-15);
  `tournamentChanges.recordChange()`; `eventChanges.recordChange()` (2026-11-15) `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openGroup]`.
- Navigation: `navigation.open(chat:)`, `navigation.open(tournament:)`, `navigation.open(event:)` (an accepted event
  invite, 2026-11-15), `navigation.open(group:)` (an ownership
  notice), `navigation.openInChat(_:)` (a match
  reminder's `TournamentDestination`); `opener.open(eventID:from:)` pushes the game or reports one that is gone
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openEvent]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openTournament]`.
- `bookingNotices.open(for:bookingID:from:)` on a booking notice's tap (2026-12-07): the navigation, the change
  counter's bump and the log line are the opener's ([Coaches Services](../../Coaches/Services/EGM.md)), none are
  this model's `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openBooking]`.
- `errorCenter.report(failure)` for every failed answer the read-back did not find landed
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:answer]`.
- Logging under `.inbox`: info on an accept (group, or tournament with its entry), a decline, a reminder opening a
  game or a match, an ownership notice opening its group; debug "Event <id> has no fetchable room yet; Mine's reload
  stands" when `syncRoom` cannot place the room (2026-11-15); warning on an acceptance into nothing this build knows,
  on a verdict and on an ownership notice naming a group Mine does not hold; error on other failures;
  the `LostAnswer` lines with `what` = "Invite <id> <verb>": warning "Invite <id> <verb> outcome unknown (<error>);
  reading back", info "Reading back after <error> on Invite <id> <verb>" and "Invite <id> <verb> landed despite
  <error>; nothing to report", warning "Could not read back after Invite <id> <verb>: <error>"
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift]`, `[lily/Core/Networking/LostAnswer.swift:LostAnswer]`.
- No disk, timers or tasks of its own (the views wrap its async methods in `Task`).

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxViewModelTests.swift`, `InboxViewModelTournamentTests.swift`,
  `DeletionNoticeTests.swift`). `listState` (2026-12-10) has a suite of its own,
  `lilyTests/Inbox/InboxListStateTests.swift`: `aNeverLoadedInboxWaitsFirst`
  (`.loading` before the view's task asked, `.empty` once an empty page answered),
  `aFailingFirstLoadShowsTheFailureNotTheWait` (`.failed`), `theListStateFollowsTheCardsOnScreen` (`.content`,
  kept through a reload that fails) and `anInboxOfNothingThisBuildCanDrawIsEmpty` (the store holds an item of an
  unknown kind, no row is drawn, `.empty`).
- `openBooking(for:)` (2026-12-07): `lilyTests/Coaches/BookingNoticeTests.swift`,
  `BookingNoticeTests.aTapOpensThePaneOfTheSideItWasWrittenFor` (a request's notice opens with `.coach`, an
  approval's with `.booker`, each with the booking's id and the source `notice <id>`; an item without its payload
  opens nothing; no popup, nothing left busy), over `GroupHarness`'s `SpyBookingNoticeOpener`; through the
  composition root with the real opener, `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes`.
