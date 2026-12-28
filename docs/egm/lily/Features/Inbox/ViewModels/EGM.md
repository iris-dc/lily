# Inbox ViewModels

Source: `lily/Features/Inbox/ViewModels/`

## Overview

`InboxViewModel` is the inbox screen's model: the store's items as timeline rows, Accept and Decline on an invite, the
event behind an event reminder, the tournament behind a match reminder, the group behind an ownership notice and,
since 2026-12-07, what a booking notice speaks of on the Coaches tab (since 2026-12-11 the session's own page
over a pane, the pane alone before; since 2026-12-12, Phase 3, the pane of the caller's own side of the booking,
read off the notice's two parties, where it was the side the notice was written for until then: a new time is
proposed and answered by either side). It
holds no copy of the items; they live in
`InboxStore` ([State](../State/EGM.md)), which the realtime controller and the Chats row share.

Since 2026-12-12 (Phase 4, session packs) it also opens what a notice about a pack of sessions speaks of: the
pane of the Coaches root the pack stands on for the caller, Coaching for the pack's coach and My sessions for
the person who asked, and nothing over it, since a pack has no page of its own. The three members for it
(`pane(for:)`, `openLabel(for:)`, `openPack(for:)`) are an extension in the same file (superseded 2026-12-18, the
fixes before the merge: in `InboxViewModel+Notices.swift`, with `openBooking(for:)` and `openGroup(for:)`), under the
type-body limit, and go through a second opener the model is handed, `PackNoticeOpening`
([Interfaces](../Interfaces/EGM.md)).

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/inbox-people-and-push.md`, the entry of that
date; the entries above that the fixes changed say so with the date). What an answer leads to is for the caller who
tapped. An acceptance, or the reload behind an ownership notice, that answered after the caller's session used to put
a private room into the emptied Mine, select Chats and push the room's chat for whoever entered next; the model is now
handed the shell's place check (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`) and an answer for a previous caller
changes no card, places no room, opens nothing and reports nothing of a missing group. The directory holds two files:
the notices that lead somewhere without an answer (a booking's, a pack's, a group's change of owner) moved to
`InboxViewModel+Notices.swift`, the main file being at the type-body limit, and the members they read went internal
for it.

## Interface

- `@Observable final class InboxViewModel` `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel]`;
  `init(store: InboxStore, repository: any InboxRepository, opener: EventOpener, myGroups: MyGroupsStore, groupRepository: any GroupRepository (2026-11-15), tournamentChanges: ChangeTracker, eventChanges: ChangeTracker (2026-11-15), bookingNotices: any BookingNoticeOpening (2026-12-07), identity: any IdentityProvider (2026-12-12, Phase 3: whose inbox it is), navigation: AppNavigation, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration = AppConfig.API.tryAgainDelay, now: @escaping () -> Date = { .now })` (since 2026-12-18, the fixes before the merge, also `places: any PlaceKeeping`, after `identity`; the entry of that date).
- State: `store`, `busyItemIDs: Set<String>` (answers in flight), `openingItemID: String?` (the reminder whose game
  is being fetched, the ownership notice or the booking notice being opened), `now`; derived `rows: [InboxTimelineRow]` (`InboxTimeline.rows(store.items)`), `hasOlder`,
  `isLoadingOlder`, `loadFailed`, `isInitialLoad` (`!store.hasLoaded && !store.loadFailed`), `listState: ListState`
  (2026-12-10; `lily/Core/Changes/ListState.swift`), `newestID`;
  `isBusy(_ item: InboxItem) -> Bool`.
- Actions: `appear() async`, `refresh() async`, `loadOlder() async` (answers nothing; the store's Bool is dropped),
  `noteNewItems() async`,
  `accept(_:) async`, `decline(_:) async`, `openEvent(for:) async`, `openTournament(for:)`, `openGroup(for:) async`,
  `openBooking(for:) async` (2026-12-07).
- Pack notices (2026-12-12, Phase 4), in `extension InboxViewModel` of the same file (superseded 2026-12-18, the fixes
  before the merge: of `InboxViewModel+Notices.swift`, where every citation of `pane`, `openLabel`, `openPack`,
  `openBooking` and `openGroup` under `InboxViewModel.swift` now reads; the entry of that date). The `init` gained
  `packNotices: any PackNoticeOpening` after `bookingNotices` (stored private, internal since 2026-12-18, the fixes
  before the merge, for the `+Notices` file; the composition root passes
  `AppDependencies.packNotices`, `lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel`).
  `pane(for pack: PackNoticePayload) -> CoachesSegment`
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel.pane]`,
  `openLabel(for pack: PackNoticePayload) -> String`
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openLabel]` and
  `openPack(for item: InboxItem) async`
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openPack]`. `openingItemID` is also the
  pack notice being opened.
- Private: `answer(_:verb:wanting:_:)`, `noteLanded(_:of:)`, `syncRoom(forEvent:)` (2026-11-15;
  `syncRoom(forEvent:while:)` since 2026-12-18, the fixes before the merge),
  `inviteReadBack: LostAnswer<[InboxItem]>`,
  `restated(_:for:)`, `AppError.isInviteVerdict` (`inviteNotPending` or `inviteExpired`)
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:isInviteVerdict]`.
- `init` (2026-12-18, the fixes before the merge): `places: any PlaceKeeping` stands after `identity` and before
  `navigation`; the composition root passes `AppDependencies.places`
  `[lily/App/AppDependencies+Inbox.swift:AppDependencies.makeInboxViewModel]`,
  `[lily/App/AppDependencies+Places.swift:AppDependencies.places]`,
  `[lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping]`.
- `extension InboxViewModel` in `InboxViewModel+Notices.swift` (2026-12-18, the fixes before the merge; a new file,
  the members moved out of the main one unchanged in signature): `openBooking(for item: InboxItem) async`
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openBooking]`, `openGroup(for item:
  InboxItem) async` `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openGroup]`,
  `pane(for pack: PackNoticePayload) -> CoachesSegment`
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.pane]`, `openLabel(for pack:
  PackNoticePayload) -> String`
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openLabel]` and `openPack(for item:
  InboxItem) async` `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openPack]`. `accept`,
  `decline`, `openEvent(for:)` and `openTournament(for:)` stay in the main file.
- Access (2026-12-18, the fixes before the merge), for that file: `openingItemID` is `var` (it was `private(set)`),
  and `myGroups`, `bookingNotices`, `packNotices`, `identity`, `places`, `navigation`, `errorCenter` and `logger` are
  internal `let`s (they were private). Still private: `repository`, `opener`, `groupRepository`, `tournamentChanges`,
  `eventChanges`, `tryAgainDelay`, and `syncRoom(forEvent eventID: String, while isStillTheirs: () -> Bool) async`,
  which gained its second parameter `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:syncRoom]`.
- Since 2026-12-25: `InboxViewModel.statusCaption(for:)`
  [`lily/Features/Inbox/ViewModels/InboxViewModel+Verdicts.swift:InboxViewModel.statusCaption`].

- **2026-12-26** (LD-03). `InboxViewModel.init` takes `blocks: BlockListStore? = nil` and
  `makeReport: ((ReportTarget) -> ReportViewModel?)? = nil` after `logger`; `reporting: ReportTarget?`,
  `blocking: InviteSender?`; `canModerate(_:)`, `canBlock(_:)`, `askToReport(_:)`, `askToBlock(_:)`,
  `reportViewModel(for:)`, `block(_:) async`
  [`lily/Features/Inbox/ViewModels/InboxViewModel+Moderation.swift:InboxViewModel.block(_:)`].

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
  naming none reloads Mine, opens nothing and shows no popup (since 2026-12-18, the fixes before the merge, all of it
  only for the caller who accepted: answered after their session it changes no card, puts no room into Mine and opens
  nothing; the entry of that date) `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`.
- `openEvent(for:)` and `openGroup(for:)` run one at a time (`openingItemID`) and only for an item with their payload;
  `openTournament(for:)` needs a `matchReminder` and fetches nothing. `openGroup` finds the group in Mine (reloading it
  once when not yet held — the caller owns the group now, so Mine is where it surfaces) and opens it on Home; a group
  Mine never learns logs a warning and reports `AppError.groupNotFound` (since 2026-12-18, the fixes before the merge,
  neither the group nor that popup is for anyone but the caller who tapped, and a game fetched for a reminder opens
  only for them; the entry of that date) `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openEvent]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openTournament]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:openGroup]`.
- `openBooking(for:)` (2026-12-07) runs only for an item with a `booking` payload and one at a time
  (`openingItemID`, the same gate as `openEvent` and `openGroup`). It fetches nothing and reports nothing itself:
  it hands a role and the payload's `bookingId` to the injected `BookingNoticeOpening`
  (`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift`) with the source `"notice <item id>"`, and the
  opener picks the pane (Coaching for the role `.coach`, My sessions for `.booker`), has it read its list again
  and, since 2026-12-11, puts the session's own page over it, which reads its booking itself
  (`AppNavigation.showCoaches(_:pushing:)` with `SessionDestination(bookingID:role:)`). The role is, since
  2026-12-12 (Phase 3), the caller's own side of the booking, `booking.side(of: identity.currentUserID)`
  (`lily/Features/Inbox/Models/BookingNoticePayload.swift:side`); until then it was the payload's `recipientRole`,
  the side the notice was written for
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:openBooking]`. In a build with
  `AppConfig.FeatureFlags.coaches` off no row is a booking notice (`rows` goes through `InboxTimeline.rows`, which
  asks `InboxItem.isVisible`), and the opener itself opens nothing when the Coaches tab is not shown (a warning,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:open`).
- Where a booking notice lands, by kind (2026-12-12, Phase 3). The side is never read off the kind: all nine
  kinds (twelve since 2026-12-13, with a request that lapsed, a new time taken back and a request taken back;
  this model's code did not change for them) take the same line, and the role is `.coach` when the caller is the booking's `coachId`, `.booker` when
  they are its `bookerId`, and the payload's `recipientRole` when they are neither (a mock's notice names the
  caller by a marker) or when `identity.currentUserID` is `nil`. So `booking_time_proposed`, which goes to the
  side that answers, and `booking_time_accepted` and `booking_time_declined`, which go to the side that proposed,
  open the session's page over Coaching for the booking's coach and over My sessions for the person who booked,
  whichever of the two proposed; `booking_notes`, which goes to the person who booked, opens it over My sessions
  (over Coaching for a caller who is the booking's coach, whatever `recipientRole` says). The opener's own rules
  apply to the role it is handed: a `.coach` whose caller turns out to be no coach, and a role this build does
  not know, land on My sessions (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:open`). The lists are
  told for every kind: the model calls the three-argument `open(for:bookingID:from:)`, which is
  `tellingTheLists: true` (`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:open`: a notice is news
  of its booking), so the opener marks everything of coaches stale before the landing; the model records no
  change itself `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:openBooking]`.
- `openPack(for:)` (2026-12-12, Phase 4) runs only for an item with a `pack` payload and one at a time: while
  any item is being opened (`openingItemID`) a second tap is dropped, and the id is cleared when the opener
  returns. It hands the opener the reader's side, `pack.side(of: identity.currentUserID)` (the side the notice
  was written for where the backend names one this build knows, else the coach's exactly when the caller is
  the pack's coach: [Models](../Models/EGM.md)), the pack's `packId` and the source `"notice <item id>"`,
  through the three-argument `open(for:packID:from:)`, which is `tellingTheLists: true`: a notice is news of
  its pack, so the opener marks everything of coaches stale before the landing. The model fetches nothing,
  records no change itself, reports nothing to the popup and logs nothing; a kind without its payload opens
  nothing `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openPack]`.
- Where a pack's notice lands is the opener's to settle, not the model's (2026-12-12, Phase 4): the pane's
  root, Coaching for the coach's side while the caller is a coach, My sessions for everyone else and for a
  side this build cannot name (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener`,
  `lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane`). It is the pane and not
  the pack: nothing is scrolled to or marked, and a pack that ended is listed on neither pane, so a
  `pack_declined` or a `pack_closed` notice lands on a pane that does not show its pack (the owner's open
  call: `docs/notes/inbox-people-and-push.md`, 2026-12-12).
- What a pack's card says of its tap is what the tap would do now (2026-12-12, Phase 4): `pane(for:)` and
  `openLabel(for:)` ask the same opener for the same side `openPack(for:)` would hand it, so the card reads
  "Open my coaching" exactly when the landing would show Coaching and "Open my sessions" otherwise, and follows
  the caller's coach as the store holds it at the moment the card is drawn
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel.pane]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openLabel]`.
- Main-actor isolated by the target's default.
- `accept` (2026-12-18, the fixes before the merge) is the word of the caller who tapped. The place is taken before
  the request (`places.stand()`) and `places.isStillCaller(at:orDrop:)` is asked, naming "The acceptance of invite
  <id>", each time something would be kept or opened after a wait. Straight after `repository.accept` answers: for a
  caller whose session ended since (a sign-out, another account, the same person in a new session) the card is not
  replaced, no group goes into Mine, no change is recorded and nothing opens. A tournament's acceptance asks again
  after Mine's reload, before the tournament opens; an event's asks inside `syncRoom(forEvent:while:)`, where the room
  fetched after Mine's reload is placed only while the caller is still theirs, and again before the event opens. Only
  the caller is asked, not where they stand: an acceptance is a landing and takes the caller from wherever they are.
  The check stands on the answered path alone: an accept that fails after the caller's session still goes through the
  read-back and the popup as before `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:syncRoom]`,
  `[lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping.isStillCaller]`.
- `openGroup(for:)` (2026-12-18, the fixes before the merge) takes the place before Mine's reload and asks
  `isStillCaller`, naming "Group <group id> behind notice <item id>", before it looks the group up: for a caller whose
  session ended during the reload the group is not opened, and a group Mine does not hold is neither logged as missing
  nor reported, since that popup would be the next person's. For the caller who tapped it reads as before
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openGroup]`.
- The other ways out (2026-12-18, the fixes before the merge): `openEvent(for:)` hands the reminder to `EventOpener`,
  which now holds the same check, so a game fetched for a reminder opens, and a game that is gone is reported, only
  for the caller who tapped (`lily/Features/Events/Services/EventOpener.swift:open`); `openBooking(for:)` and
  `openPack(for:)` hand on to the notices' opener, which checks the landing it makes after a wait
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift`); `openTournament(for:)` waits for nothing.
- An invite the backend no longer honours (2026-12-25). An accept answered `.inviteExpired`, or an event invite's
  accept answered the group's `BANNED` (restated as `.eventRemoval(.removedByHost)`; a group invite's `BANNED`
  keeps its meaning), shows its popup, is a verdict like `.inviteNotPending` (no retry is offered) and notes
  the item refused in the store. `statusCaption(for:)` reads `AppBranding.Inbox.expired` for a pending invite so
  noted and the invite's own caption otherwise.

- **2026-12-26.** `canModerate` holds for a signed-in caller, with the block list and the report factory wired, about
  a sender who is not the caller; `canBlock` also needs the sender not blocked yet. `block` calls
  `BlockListStore.block`, then `InboxStore.dropItems(of:)`, one info line and `InboxStore.reload()`; a refusal
  is reported to the popup, logged at warning for a full block list or a rate limit and at error otherwise,
  and drops nothing; a cancellation is quiet
  [`lily/Features/Inbox/ViewModels/InboxViewModel+Moderation.swift:InboxViewModel.block(_:)`].
- **2026-12-26.** A tournament invite's accept refused as `BANNED` is `.tournamentRemoval(.byOrganizer)`, which ends
  the invite: its card reads expired [`lily/Features/Inbox/ViewModels/InboxViewModel.swift:InboxViewModel`].

## Side Effects

- `repository.accept(itemID:)` and `repository.decline(itemID:)`; `store.loadIfStale()`, `store.reload()`,
  `store.loadOlder()`, `store.markRead()`, `store.replace(_:)` `[lily/Features/Inbox/ViewModels/InboxViewModel.swift]`.
- `myGroups.add(group)` and `myGroups.reload()` (an accept's, and `openGroup`'s for a group not yet held);
  `groupRepository.group(id:)` and `myGroups.add(room)` on an accepted event invite's `syncRoom` (2026-11-15);
  `tournamentChanges.recordChange()`; `eventChanges.recordChange()` (2026-11-15) `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:openGroup]`.
- Navigation: `navigation.open(chat:)`, `navigation.open(tournament:)`, `navigation.open(event:)` (an accepted event
  invite, 2026-11-15), `navigation.open(group:)` (an ownership
  notice), `navigation.openInChat(_:)` (a match
  reminder's `TournamentDestination`); `opener.open(eventID:from:)` pushes the game or reports one that is gone
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openEvent]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:openTournament]`.
- `bookingNotices.open(for:bookingID:from:)` on a booking notice's tap (2026-12-07): the navigation, the change
  counter's bump and the log line are the opener's ([Coaches Services](../../Coaches/Services/EGM.md)), none are
  this model's. Since 2026-12-12 (Phase 3) the tap first reads `identity.currentUserID` to pick the role (a
  property read, no network); the four new kinds bring no log line of this model's
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:openBooking]`.
- `packNotices.open(for:packID:from:)` on a pack notice's tap (2026-12-12, Phase 4), after one read of
  `identity.currentUserID`: the navigation, the bump of the coach-changes counter, the read of the caller's own
  coach and the log lines are the opener's ([Coaches Services](../../Coaches/Services/EGM.md)), none are this
  model's. `pane(for:)` and `openLabel(for:)` read the identity and ask the opener's `pane(for:)`, which reads
  the own-coach store's `isCoach`; nothing is requested, written or logged for them
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openPack]`.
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
- The place check (2026-12-18, the fixes before the merge): `places.stand()` once per `accept` and per `openGroup`,
  and `places.isStillCaller(at:orDrop:)` up to three times in an `accept` and once in `openGroup`; the debug line that
  says an answer was dropped is the keeper's (`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift`), not this
  model's. For a caller whose session had ended when the acceptance answered, `store.replace(_:)`, `myGroups.add(_:)`,
  the change counters and every `navigation.open` are not reached; for one who left during a later wait (Mine's
  reload, the room's fetch) the room is not placed and nothing opens, the counter having been moved while they were
  still the caller. In `openGroup` neither the warning nor `errorCenter.report` is reached for them. A
  `myGroups.reload()` that is out by then is Mine's own, whose loader drops an answer for a caller who left
  (`lily/Core/Changes/StoreLoader.swift`) `[lily/Features/Inbox/ViewModels/InboxViewModel.swift:accept]`,
  `[lily/Features/Inbox/ViewModels/InboxViewModel+Notices.swift:InboxViewModel.openGroup]`.

- **2026-12-26.** Network: `PUT` of a block through `BlockListStore.block(userID:)`, then the inbox's newest page
  [`lily/Features/Inbox/ViewModels/InboxViewModel+Moderation.swift:InboxViewModel.block(_:)`].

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
  `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes` (the tab and the pane; the session's page over
  the pane, 2026-12-11, is pinned at the opener, in the same file's suite `BookingNoticeOpenerTests`,
  `aBookersNoticeOpensTheSessionOverMySessionsAndMarksTheListsStale` and
  `aCoachsNoticeOpensTheSessionOverCoachingOnceTheCoachIsKnown`, and on a simulator by
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`). In
  `aTapOpensThePaneOfTheSideItWasWrittenFor` neither party of Laurel's samples is the harness's caller, so since
  2026-12-12 it pins the fall-back to `recipientRole`.
- The reader's own side (2026-12-12, Phase 3): `lilyTests/Coaches/BookingSessionChangeNoticeTests.swift`,
  `BookingSessionChangeNoticeTests.aTapOpensTheSessionOnTheReadersOwnSide`, over `GroupHarness` and its
  `SpyBookingNoticeOpener`: seven notices of the four new kinds. In five the caller is the booking's coach or
  its booker and the notice is written for that side, one is written for a role this build does not know with
  the caller as its coach, one names neither party as the caller; the roles handed on are `.coach`, `.booker`,
  `.coach`, `.booker`, `.booker`, `.coach`, `.coach` in that order, each with the booking's id, the source
  `notice <id>` and `tellingTheLists` true; no popup, nothing left busy. Through the composition root with the
  real opener and the mock world, under
  `-mock-coach`: `lilyTests/App/AppDependenciesCoachNoticeTests.swift`,
  `AppDependenciesCoachNoticeTests.theNoticesOfANewTimeAndOfTheNotesOpenTheirSessions` (Felix's proposal opens
  his session over Coaching as the coach, Marta's over My sessions, the notes' notice the noted session as the
  booker; the mock names the caller by a marker, so these three land by `recipientRole`). On a simulator, run
  with `./scripts/ci.sh ui` (or `ui-shard 5`): `lilyUITests/LilyCoachBookingTests+NewTimeTold.swift`,
  `LilyCoachBookingTests.testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession` (the card
  `inbox-item-01J8MOCKNA0000000000000007` is tapped in the inbox, the "Session" page names Marta Kowalska, and
  Back leads to the Coaches tab's root).
- Pack notices (2026-12-12, Phase 4), under `./scripts/ci.sh unit`: `lilyTests/Inbox/PackNoticeTests.swift`,
  suite `PackNoticeTests`, over `GroupHarness` and its `SpyPackNoticeOpener`
  (`lilyTests/Support/PackNoticeDoubles.swift`). `aTapLandsOnThePaneOfTheReadersSide`: six notices (a request
  to the caller as coach, an approval to the caller as booker, a close and a decline that name no side, a close
  written for the coach of a pack whose parties are both someone else, a close written for a role this build
  does not know with the caller as its coach); the roles handed on are `.coach`, `.booker`, `.coach`,
  `.booker`, `.coach`, `.coach` in that order, each with the pack's id, the source `notice <id>` and
  `tellingTheLists` true; a pack kind without its payload opens nothing; the booking opener is not called, no
  popup, nothing left busy; `pane(for:)` answers Coaching, My sessions, Coaching, My sessions, Coaching,
  Coaching. `theCardSaysWhereItsTapLandsAsTheOpenerWouldLandIt`: `openLabel(for:)` and `pane(for:)` for a
  notice to the coach and one to the booker, and both again once the spy says the caller is no coach (My
  sessions, the same words as the booker's). `aLiveNoticeIsUnreadAndIsHandedOn` is the store's
  ([State](../State/EGM.md)): a live pack notice counts as unread and reaches `onLiveItem`. Through the
  composition root with the real opener and the mock world: `lilyTests/App/AppDependenciesPackNoticeTests.swift`,
  `AppDependenciesPackNoticeTests.theMockInboxTellsOfThePacksAndTheirNoticesLandOnTheirPanes` (under
  `-mock-coach` Piotr's request lands on Coaching at the tab's root with a page that was pushed there gone,
  Marta's approval on My sessions, each bumping the coach-changes counter and showing no popup; the two labels
  say "coaching" and "sessions"). On a simulator, `./scripts/ci.sh ui`:
  `LilyCoachBookingTests.testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`
  (`lilyUITests/LilyCoachBookingTests+PackCards.swift`, the card `inbox-item-01J8MOCKNA0000000000000009`) and
  `LilyCoachingTests.testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`
  (`lilyUITests/LilyCoachingTests+PackCards.swift`, the card `inbox-item-01J8MOCKNA0000000000000010`). Not
  pinned: that a second tap is dropped while a pack notice is being opened (the spy returns at once), and a
  tap with no user id through the model. Nothing here was run after the review's fixes of the evening of
  2026-12-12: no simulator could be reached (`docs/notes/build-test-and-simulator.md`, same date); the tree
  compiles for all three targets and lints, and the unit and UI numbers are owed.
- Not walked: a tap with no user id through the model (`side(of: nil)` is pinned on the payload alone); on a
  simulator, the notes' notice and the mock coach's notice of Felix's proposal (no UI test taps
  `inbox-item-01J8MOCKNA0000000000000006` or `inbox-item-01J8MOCKNA0000000000000008`), and which pane shows
  after Back from a notice of a new time (the UI test asks only for the panes' picker).
- The kinds of 2026-12-13 through this model, which did not change for them:
  `UntoldChangeNoticeOpeningTests.aTapLeadsToTheSessionOrThePaneOnTheReadersSide`
  (`lilyTests/Inbox/UntoldChangeNoticeOpeningTests.swift`: a lapse and a time taken back open the session as the
  coach or as the booker by the notice's two parties, each from `notice <id>` and as news of its booking; a pack
  request taken back lands on the Coaching pane), `aLiveNoticeIsUnreadAndIsHandedOn` in the same suite, and
  `BookingWithdrawnNoticeTests.aTapOpensTheSessionForTheCoachAndThePushRoutesAsEveryCoachingUpdate`
  (`lilyTests/Inbox/BookingWithdrawnNoticeTests.swift`). No run of these is recorded here.
- The caller behind an answer (2026-12-18, the fixes before the merge), under `./scripts/ci.sh unit`:
  `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`, suite `AwaitedAnswerCallerTests`.
  `anAcceptanceAnsweredAfterTheCallersSessionKeepsAndOpensNothing`,
  `aTournamentsAcceptanceOpensNothingOnceTheCallerLeftDuringMinesReload`,
  `anEventsAcceptancePlacesNoRoomAndOpensNothingOnceTheCallerLeftDuringTheRoomsFetch` and
  `theGroupBehindANoticeIsNotOpenedNorMissedForTheNextCaller` are this model's;
  `aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped` and `aGameThatIsGoneIsNotReportedToTheNextCaller` pin the
  game opener a reminder goes through. The suites named above build the model with a place keeper. Not pinned by a
  test: an accept that fails after the caller's session (the read-back and the popup are not guarded). The gate:
  the merge gate of 2026-12-18.
- 2026-12-25: `lilyTests/Inbox/InboxViewModelVerdictTests.swift`.

- **2026-12-26**: `lilyTests/Inbox/InboxViewModelModerationTests.swift` (6:
  `theMenuIsOfferedAboutSomebodyElseToASignedInCaller`, `aScreenWithoutTheBlockListOffersNoMenu`,
  `askingRaisesTheSheetForThePersonAndTheAlertForTheSender`, `blockingAnInviterDropsTheirCards`,
  `theCardsLeaveBeforeTheReloadAnswers`, `aRefusedBlockReachesThePopupAndKeepsTheCards`).
