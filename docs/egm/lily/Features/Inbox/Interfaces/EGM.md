# Inbox Interfaces

Source: `lily/Features/Inbox/Interfaces/`

## Overview

The boundary between the inbox feature and whatever serves it: one protocol, `InboxRepository`, naming the four
operations the inbox needs (a page of items, the read marker, accepting and declining an invite). `InboxStore` and
`InboxViewModel` depend on this protocol only; the concrete remote and mock types live in `../Implementations/`.

Since 2026-12-12 (Phase 4, session packs) a second protocol lives here: `PackNoticeOpening`, where a notice
about a pack of sessions leads, whichever way it arrived: an inbox card, a tapped notification or the pack's
card in a conversation. A pack has no page of its own, so the notice lands on the pane the pack stands on for
its reader, the Coaching pane for the pack's coach and My sessions for the person who asked. `InboxViewModel`
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), `PushCoordinator`
([`../../../Core/Push/EGM.md`](../../../Core/Push/EGM.md)) and the conversation's pack row
([`../../Chat/Views/EGM.md`](../../Chat/Views/EGM.md)) depend on it. Its one implementer is not in this
feature: `BookingNoticeOpener`, under `lily/Features/Coaches/Services/`
([`../../Coaches/Services/EGM.md`](../../Coaches/Services/EGM.md)), the object that also meets
`BookingNoticeOpening`, which is declared under `lily/Features/Coaches/Interfaces/`; the composition root hands
that one object out under both protocols (`lily/App/AppDependencies+PackNotices.swift:AppDependencies.packNotices`).
That the protocol stands here while its implementer and its sibling stand under Coaches is a recorded gap
(`docs/notes/coaches.md` and `docs/notes/inbox-people-and-push.md`, 2026-12-12, "Phase 4").

## Interface

- `protocol InboxRepository` `[lily/Features/Inbox/Interfaces/InboxRepository.swift:InboxRepository]`: not
  `nonisolated`, so main-actor isolated under the app target's default isolation; four `async throws` requirements:
  - `func page(before itemID: String?, limit: Int) async throws -> InboxPage`: the newest `limit` items when
    `before` is `nil`, otherwise the `limit` items before that id.
  - `func markRead(itemID: String) async throws -> String`: answers where the read marker now stands.
  - `func accept(itemID: String) async throws -> InviteAcceptance`.
  - `func decline(itemID: String) async throws -> InboxItem`.
- The types named here are in [Models](../Models/EGM.md); the implementations in
  [Implementations](../Implementations/EGM.md).
- `protocol PackNoticeOpening` (2026-12-12, Phase 4)
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening]`: not `nonisolated`, so
  main-actor isolated under the app target's default isolation; two requirements:
  - `func pane(for role: BookingRole) -> CoachesSegment`: the pane a tap lands on for a reader on `role`'s
    side, as the caller's coach stands now.
  - `func open(for role: BookingRole, packID: String, from source: String, tellingTheLists: Bool) async`:
    `role` is the reader's side of the pack, `source` names what asked, for the log, and `tellingTheLists` says
    whether the pack moved, so the coaches' lists and the packs are to read again.
- The protocol's extension (2026-12-12, Phase 4), three members with a body:
  `open(for:packID:from:) async` (a notice that says a pack moved: `tellingTheLists: true`)
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.open]`;
  `openCard(of pack: PackRef, readBy userID: String?) async` (the tap on a pack's card in the conversation
  `userID` reads) `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.openCard]`;
  `openLabel(for role: BookingRole) -> String` (what VoiceOver says a tap opens for a reader on that side)
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.openLabel]`. `BookingRole` and
  `CoachesSegment` are Coaches models ([`../../Coaches/Models/EGM.md`](../../Coaches/Models/EGM.md)), `PackRef`
  a Chat model ([`../../Chat/Models/EGM.md`](../../Chat/Models/EGM.md)).

## Invariants

- The protocol carries no executable guards; its doc comments state the contract every implementation keeps
  `[lily/Features/Inbox/Interfaces/InboxRepository.swift:InboxRepository]`: every page is ascending by id; failures
  surface as `AppError`; `markRead` is monotonic (an older id leaves the marker where it is, and the returned id is
  the marker's real position); a repeated `accept` of an accepted invite and a repeated `decline` of a declined one
  answer the same shape (idempotent replay).
- `PackNoticeOpening` (2026-12-12, Phase 4) states its contract in doc comments too, and its extension keeps
  three rules in code. A notice is news: `open(for:packID:from:)` passes `tellingTheLists: true`
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.open]`. A card that stands in a
  conversation is not, whatever became of the pack since: `openCard(of:readBy:)` opens for
  `pack.side(of: userID)` under the pack's `packId`, from the source `"a conversation"`, with
  `tellingTheLists: false` `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.openCard]`.
  What a card says of its tap is where the tap would land now: `openLabel(for:)` is
  `AppBranding.Coaches.PackUpdate.open(pane(for: role))`, "Open my coaching" for the Coaching pane and "Open my
  sessions" for any other (`lily/Config/AppBranding+PackUpdates.swift`), read off the same `pane(for:)` the
  landing asks once it has settled the caller's coach (since 2026-12-14 a card's landing, which is no news,
  asks it without reading the coach first where the store holds one, and reads the coach behind the landing;
  a notice's still settles the coach first:
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`)
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening.openLabel]`.
- What the one implementation makes of the two requirements (2026-12-12, Phase 4;
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener`): `pane(for:)` is
  `role.noticePane(callerIsCoach:)` over the caller's coach as the store holds it, Coaching for the coach's
  side of a caller who is a coach and My sessions for everyone else
  (`lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane`); `open` lands on that
  pane's root (`AppNavigation.showCoaches(_:)`), never "at the pack": `packID` reaches the log and nothing
  else, and a pack that ended is listed on neither pane (the owner's open call, recorded in the notes above).

## Side Effects

- None: a protocol declaration only.
- `PackNoticeOpening` (2026-12-12, Phase 4): the declaration and its extension do nothing by themselves but
  call the two requirements and read one string of `AppBranding`; the navigation, the change recorded on the
  coach-changes counter, the read of the caller's own coach and the log lines are the implementer's
  ([`../../Coaches/Services/EGM.md`](../../Coaches/Services/EGM.md)).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/Inbox` exercises both implementations through
  this protocol).
- `PackNoticeOpening` (2026-12-12, Phase 4), under the same command. The extension over a spy,
  `SpyPackNoticeOpener` (`lilyTests/Support/PackNoticeDoubles.swift`): `PackNoticeTests`
  (`lilyTests/Inbox/PackNoticeTests.swift`) `aTapLandsOnThePaneOfTheReadersSide` (a notice's tap is opened with
  `tellingTheLists` set) and `theCardSaysWhereItsTapLandsAsTheOpenerWouldLandIt` (`openLabel(for:)` follows
  `pane(for:)`, in words and never as a bare pane name). The extension over the real opener:
  `PackNoticeOpenerTests` (`lilyTests/Inbox/PackNoticeOpenerTests.swift`)
  `whatACardSaysOfItsTapIsWhereTheTapLands`, `aCoachTheStoreLearnsOfAtTheTapLandsOnCoachingAndTheLabelFollows`,
  `aConversationsCardLandsOnThePaneAndMarksNothingStale` and `theCardsTapIsNoNewsOfItsPack` (`openCard` records
  no change), beside the landing itself (`aPlayersNoticeLandsOnMySessionsAtTheRootAndMarksTheListsStale`,
  `aCoachsNoticeLandsOnCoachingAtTheRoot`, `withoutTheCoachesTabANoticeOpensNothing`). Through the composition
  root: `AppDependenciesPackNoticeTests.theOpenerAndTheCounterAreTheCoachesOwn`
  (`lilyTests/App/AppDependenciesPackNoticeTests.swift`: `packNotices` and `bookingNotices` are one object).
  Nothing here was run after the review's fixes of the evening of 2026-12-12: no simulator could be reached
  (`docs/notes/build-test-and-simulator.md`, same date); the tree compiles for all three targets and lints, and
  the unit and UI numbers are owed.
