# Inbox Implementations

Source: `lily/Features/Inbox/Implementations/`

## Overview

The two concrete `InboxRepository` types and the fixture builder the mock uses. `RemoteInboxRepository` maps each
protocol method to one `APIRequest` under `/api/me/inbox` through `APIClient.send(_:failingWith:)`.
`MockInboxRepository` keeps the fixture items in memory (five since the event invite, 2026-11-15; seven with the deletion notices under
`-mock-deleted-user`; since 2026-12-07 the booking notices it is given on top: since 2026-12-12 (Phase 3) six in
a mock run of the app and eight when the mock caller is a coach, `-mock-coach`, with the notes' notice and the
two of a new time proposed; four and five until then), mirrors the backend's monotonic read marker and invite
refusals, and delegates admission to the
group, tournament and event mocks; `MockInboxFixtures` builds those items from the
other features' fixtures, so previews, UI tests and `-mock-events` runs need no backend.

Since 2026-12-12 (Phase 4, session packs) the booking notices the mock is given are followed by the notices
about a pack of sessions, read off the packs the mock coaches world holds as the run starts: Marta's approval
of the caller's pack of five and, when the mock caller is a coach, Piotr's request for one. A mock run of the
app therefore holds seven such notices (six about bookings and one about a pack) and ten under `-mock-coach`
(eight and two). There is no fixture of a pack declined or closed. `RemoteInboxRepository` did not change: the
four pack kinds and their `pack` payload are decoded by the models ([Models](../Models/EGM.md)).

## Interface

- `final class RemoteInboxRepository: InboxRepository`
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:RemoteInboxRepository]`: `init(client: any APIClient)`;
  `page(before:limit:)`, `markRead(itemID:)` (answers `InboxReadMarker.lastReadId`), `accept(itemID:)`,
  `decline(itemID:)` (answers `InviteDeclination.item`).
- `final class MockInboxRepository: InboxRepository`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository]`:
  `init(groups: MockGroupRepository, tournaments: MockTournamentRepository, events: MockEventRepository (2026-11-15), identity: any IdentityProvider, logger: any Logging, deletedUser: Bool = false, bookingNotices: [InboxItem] = [] (2026-12-07), now: @escaping () -> Date = { .now })`;
  private `items: [InboxItem]` (sorted by id at init, so a fixture built out of order keeps the wire's ascending
  order; 2026-11-15), `lastReadID: String?`; helpers `admittance(for:entering:)`, `invite(at:)`,
  `requireUser()`.
- `nonisolated enum MockInboxFixtures` `[lily/Features/Inbox/Implementations/MockInboxFixtures.swift:MockInboxFixtures]`:
  `tournamentInviteID`, `reminderID`, `matchReminderID`, `inviteID`, `eventCancelledID`, `ownershipID`,
  `eventInviteID` (`itemID(index:)` 1 to 7; the event invite is 7, the newest, 2026-11-15), `inviterName`
  (`"Noor"`), `itemID(index:)` (prefix `01J8MOCKNB` plus a zero-padded 16-digit index), `make(now:) -> [InboxItem]`
  (oldest first: tournament invite, event reminder, match reminder, group invite, event invite — Noor into the
  "Doubles, all levels" game, 2026-11-15) and `deletionNotices(now:)` (the
  cancelled "Friday 5-a-side" snapshot, no event behind it, and Sunday Padel Crew handed to the caller), built from
  `MockTournamentFixtures`, `MockEventFixtures` and `MockGroupFixtures`.
- `nonisolated extension MockInboxFixtures` (2026-12-07)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:bookingNotices]`: `bookingReminderID`,
  `bookingDeclinedID`, `bookingCancelledID`, `bookingRequestedID`, `bookingApprovedID` (prefix `01J8MOCKNA` plus a
  zero-padded 16-digit index, 1 to 5), since 2026-12-12 (Phase 3) `bookingNotesID`, `bookingTimeProposedID` and
  `clientTimeProposedID` (the mock coach's notice of the new time a client proposes; indices 6 to 8) and
  `bookingNotices(coaches: [String: Coach], bookings: [String: Booking],
  now:) -> [InboxItem]`, the booking notices of a mock inbox written from the mock coaches world as stored (the
  caller under its marker): private `snapshot(_:_:with:startsAt:at:)` (a notice to the caller as the booker about a
  session the world no longer holds), `stored(_:_:_:for:proposing:at:)` (a notice about a booking the world holds,
  written for one role; `proposing`, the proposed start of a notice about a new time, default `nil`, since
  2026-12-12) and, since 2026-12-12 (Phase 3), `noted(_:_:at:)` (the notice of the coach's notes on a stored
  booking) and `proposed(_:_:at:)` (the notice that a new time is proposed for one). Since 2026-12-12
  (Phase 4): `packApprovedID` and `packRequestedID` (the notice that Marta approved the caller's pack, and the
  mock coach's notice of the pack Piotr asks for; indices 9 and 10); the builder's signature is
  `bookingNotices(coaches: [String: Coach], bookings: [String: Booking], packs: [String: SessionPack], now:) ->
  [InboxItem]` (it had no `packs` until then); private `packNotices(packs:now:)` (the notices about a pack, in
  the order approval, request) and `told(_:_:_:for:at:)` (a notice about a pack the world holds, written for
  one role)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:MockInboxFixtures.packNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:MockInboxFixtures.told]`.

## Invariants

- Remote: `before` is sent only when non-nil, `limit` always; reads and the marker fall back to
  `AppError.inboxUnavailable`, accept and decline to `AppError.inviteActionFailed`
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:RemoteInboxRepository]`.
- Mock: every method first requires `identity.currentUserID`, else throws `AppError.sessionExpired`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:requireUser]`.
- Mock paging compares ids as strings (`id < before`) and answers `suffix(limit)`, so the ascending fixture order is
  kept; `hasMore` when more remain, `nextBefore = page.first?.id` only then, `lastReadId` echoes the marker
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:page]`.
- Mock marker is monotonic: `lastReadID = max(lastReadID ?? "", itemID)` and the result is returned; no existence
  check `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:markRead]`.
- An unknown id or an item without an invite payload throws `AppError.inviteNotPending`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:invite(at:)]`.
- Accept: `.declined` or an `.unknown` status throws `inviteNotPending` (Laurel refuses a non-pending invite);
  `.accepted` replays the same shape without re-joining; `.pending`
  past `expiresAt` throws `AppError.inviteExpired`; otherwise admission runs before the item turns accepted, so a
  refused admission leaves it pending; an event invite's admittance reads the event once — entering a caller not yet
  in joins through the event mock and the acceptance answers the join's own return, a replay answers the read event
  (2026-11-15) `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:accept]`.
- Decline: `.accepted` or an `.unknown` status throws `inviteNotPending`; `.declined` answers the same item; `.pending` is declined at
  `now()`; expiry is not checked `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:decline]`.
- Admission: a group invite calls `groups.admit(id:)` on every accept, replay included; a tournament invite calls
  `tournaments.join(id:teamName: nil)` only when entering and `!invite.isTeam`, and always answers
  `tournaments.invited(id)`; an item with neither payload throws `inviteNotPending`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:admittance]`.
- Fixtures are built once from `now()` at init — `deletionNotices` appended only under `deletedUser` — and each
  pending tournament invite is registered with `tournaments.noteInvitee(of:)`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`.
- The booking notices are not built by the repository: `init` takes them as `bookingNotices` (default none, so a
  repository built without the coaches world holds the five fixtures as before) and adds them to `make(now:)`
  before the sort by id. The composition root writes them from the one mock coaches world the run has
  (`MockInboxFixtures.bookingNotices(coaches: coaching.storedCoaches, bookings: coaching.storedBookings, now:)`;
  since 2026-12-12, Phase 4, with `packs: coaching.storedPacks` between the bookings and the clock)
  and passes none when there is no such world. They answer nothing: `accept` and `decline` on one throw
  `inviteNotPending` like any item without an invite payload
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`,
  `[lily/App/AppDependencies+GroupMocks.swift:bookingNotices]`.
- `bookingNotices(coaches:bookings:now:)` (`bookingNotices(coaches:bookings:packs:now:)` since 2026-12-12, Phase
  4, when up to two notices about a pack follow these: the pack bullet below) answers up to eight items about
  bookings since 2026-12-12 (Phase 3; up to five, one of
  each booking kind of 2026-12-07, until then): the five below and the three of the next bullet. Three are snapshots
  written for the caller as the booker, of sessions the world does not hold (as an inbox keeps them): a reminder of
  a session with Marta (the session at 18:00 Berlin time six days ago, the notice an hour before it), Jonas
  declining (five days old) and Tomasz cancelling (four days old, `cancelledBy: .coach`); each takes the coach's
  name, place and first offer from `coaches` and is dropped when the world has no such coach or the coach no
  offer. Two are about bookings the world holds: Piotr's request written for the coach
  (`MockCoachFixtures.piotrRequestID`, two days and an hour old), present only when the mock caller is a coach,
  and Aylin's approval of the caller's upcoming session written for the booker
  (`MockCoachFixtures.callerUpcomingBookingID`, two days old); either is dropped when `bookings` has no such
  booking. Every id starts with `01J8MOCKNA`, which sorts before the other fixtures' `01J8MOCKNB`, and no notice
  is newer than any of them (the approval and, since 2026-12-12, the three notices about a session's change are as
  old as the tournament invite, two days; the rest are older), so
  the booking notices are the oldest items of the page and the cards the inbox opens on stay where they were (the
  newest is still the event invite)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:bookingNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:snapshot]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:stored]`.
- The three notices about a session's change (2026-12-12, Phase 3) are written from bookings the world holds, as
  the run starts. `bookingNotesID` is a `booking_notes` written for the booker about the caller's session with
  Marta six days ago (`MockCoachFixtures.callerNotedBookingID`); it is dropped when `bookings` has no such booking
  or nothing is written on it. `bookingTimeProposedID` is a `booking_time_proposed` about the caller's later
  Saturday session with Marta (`MockCoachFixtures.callerNewTimeBookingID`), for which she proposes a start an
  hour later; `clientTimeProposedID` is one about the mock coach's session with Felix
  (`MockCoachFixtures.felixSessionID`), present only when the mock caller is a coach. Each of the two is dropped
  when `bookings` has no such booking or nothing is proposed for it, is written for the side that answers
  (`.booker` when the coach proposed, else `.coach`: the first for the booker, the second for the coach) and
  carries the proposal's `startsAt` as `proposedStartsAt` beside the booking's own `startsAt`. All three are
  stamped `now` minus `changeAge`, which is the approval's age (two days), not the hour the world says the notes
  were written (two hours after the session's end) or the time proposed (three and five hours ago): a booking
  notice may be no newer than the approval, or the cards the inbox opens on would move. The mock has no notice of
  a new time accepted or declined
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:noted]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:proposed]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:changeAge]`,
  `[lily/Features/Coaches/Implementations/MockCoachFixtures+Bookings.swift:callerNotedBookingID]`.
- The mock inbox is filled once, from the world as the run starts (2026-12-12, Phase 3): the notes' notice stays
  when the notes are taken down later, as the backend's does, and a proposal's notice stays when the proposal is
  answered or withdrawn in the run. Nothing the run does to a booking adds a notice: the mock coaches world
  ([Coaches Implementations](../../Coaches/Implementations/EGM.md)) never writes to the mock inbox, so a new time
  proposed, accepted or declined, or notes written, during a run are not told there
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:noted]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`.
- The notices about a pack (2026-12-12, Phase 4) are read off the packs the world holds, not written from the
  fixtures over again: `packNotices(packs:now:)` answers a `pack_approved` item (`packApprovedID`) for the pack
  stored under `MockCoachFixtures.callerActivePackID`, written for the booker, and a `pack_requested` item
  (`packRequestedID`) for the one under `MockCoachFixtures.piotrPackRequestID`, written for the coach, and
  leaves out either when the world holds no such pack: a run that is no coach's has no request of Piotr's, a
  world without packs tells of none, and the bookings' notices stand alone then. `told` copies the stored
  pack into a `PackNoticePayload`: its id, `coachId`, `bookerId`, both names, the offer's name, `sessions`,
  `price` and the role it is written for; `closedBy` is never set. Both are stamped `changeAge` before `now`,
  as old as the approval's notice and the three about a session's change, and their ids (indices 9 and 10
  under the booking prefix) sort after those and before every other fixture, so the cards the inbox opens on
  stay where they were and each day keeps one chip. They follow the bookings' notices in the array and answer
  nothing: `accept` and `decline` on one throw `inviteNotPending`, as on any item without an invite payload
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:MockInboxFixtures.packNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:MockInboxFixtures.told]`,
  `[lily/Features/Coaches/Implementations/MockCoachFixtures+Packs.swift:MockCoachFixtures]`.
- No fixture tells of a pack declined or closed, and the filled-once rule above holds for packs (2026-12-12,
  Phase 4): approving or declining Piotr's request, withdrawing the request that waits with Aylin or closing
  the pack with Marta during a run adds no notice, and the approval's notice stays when the pack is closed
  later. A `pack_declined` and a `pack_closed` card can be drawn in no mock run; those events show only as
  rows of the conversation ([Chat Implementations](../../Chat/Implementations/EGM.md)). Recorded as a gap in
  `docs/notes/inbox-people-and-push.md` (2026-12-12)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:MockInboxFixtures.packNotices]`.
- Fixture ids order lexically as created; ages are 2 days, 10 min, 5 min, 60 s and (the notices) 40 s and 30 s
  before `now`; a builder answering
  `nil` (a missing group, event or match fixture) is dropped; invites expire after `AppConfig.Inbox.mockInviteExpiry`
  (7 days) and the event reminder starts after `AppConfig.Inbox.mockReminderLead` (1 hour)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures.swift:make]`, `[lily/Config/AppConfig+Inbox.swift:AppConfig.Inbox]`.
- Both classes are main-actor isolated by the target's default; the mock's mutable state has no other protection
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository]`.

## Side Effects

- `GET /api/me/inbox?before=<id>&limit=<n>` decoding `InboxPage`
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:page]`,
  `[lily/Config/AppConfig+Inbox.swift:AppConfig.API.Paths.inbox]`.
- `PUT /api/me/inbox/read` with body `InboxReadPayload { itemId }` decoding `InboxReadMarker`
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:markRead]`,
  `[lily/Config/AppConfig+Inbox.swift:AppConfig.API.Paths.inboxRead]`.
- `POST /api/me/inbox/{itemId}/accept` decoding `InviteAcceptance` and `POST /api/me/inbox/{itemId}/decline`
  decoding `InviteDeclination`, no body
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:accept]`,
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:decline]`,
  `[lily/Config/AppConfig+Inbox.swift:AppConfig.API.Paths.inboxAccept(id:)]`,
  `[lily/Config/AppConfig+Inbox.swift:AppConfig.API.Paths.inboxDecline(id:)]`.
- Mock logging under `.inbox`: debug on a page served, info on a decline and on an accept into a group or a
  tournament `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:page]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:decline]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:admittance]`.
- Mock mutates the sibling mocks: `groups.admit(id:)`, `tournaments.join(id:teamName:)`, `tournaments.invited(_:)`,
  `tournaments.noteInvitee(of:)` `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:admittance]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`.
- In-memory `items` and `lastReadID` only; no disk, UserDefaults, timers, spawned tasks or delays in either
  implementation.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/MockInboxRepositoryTests.swift`, `RemoteInboxRepositoryTests.swift`).
- The booking notices (2026-12-07), through the composition root: `lilyTests/App/AppDependenciesInboxTests.swift`,
  `AppDependenciesInboxTests.theInboxClearsOnSignOut` (eleven items since 2026-12-12: five fixtures and six
  booking notices; nine and four until then; twelve since Phase 4 of the same day, with the pack's) and
  `AppDependenciesInboxTests.theMockInboxWorksThroughTheFactories` (eleven cards since 2026-12-12, twelve since
  Phase 4 of the same day with `packApproved` the seventh oldest; the six oldest
  items `bookingReminder`, `bookingDeclined`, `bookingCancelled`, `bookingApproved`, `bookingNotes`,
  `bookingTimeProposed` in that order, the items' `createdAt` ascending as their ids are, the newest still
  `MockInboxFixtures.eventInviteID`; nine cards and the first four until then);
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes`
  (under `-mock-coach` the inbox's booking notices are of seven kinds since 2026-12-12, the five of 2026-12-07,
  `bookingNotes` and `bookingTimeProposed`; the request's names
  `MockCoachFixtures.piotrRequestID`, is written for the coach and captions "Piotr asks for Lesson"). No unit test
  calls `MockInboxFixtures.bookingNotices` directly.
- The three notices about a session's change (2026-12-12, Phase 3), through the composition root under
  `-mock-coach`: `AppDependenciesCoachNoticeTests.theNoticesOfANewTimeAndOfTheNotesOpenTheirSessions` (the two
  `bookingTimeProposed` items are `bookingTimeProposedID` then `clientTimeProposedID`, about
  `MockCoachFixtures.callerNewTimeBookingID` and `felixSessionID`, captioned "Marta Kowalska proposes a new time
  for Private lesson" and "Felix proposes a new time for Lesson"; the first carries the stored booking's
  `startsAt` and its proposal's `startsAt` as `proposedStartsAt`; the notes' item is `bookingNotesID`, about
  `callerNotedBookingID`, captioned "Marta Kowalska leaves notes on Private lesson"; where each opens is the view
  model's, [ViewModels](../ViewModels/EGM.md)). No test takes the notes down or answers a proposal and then reads
  the mock inbox again, and none builds the fixtures from a world without the notes or the proposals (the `nil`
  branches of `noted` and `proposed`, beyond the run that is no coach's having no Felix).
- The notices about a pack (2026-12-12, Phase 4), under `./scripts/ci.sh unit`, through the composition root:
  `lilyTests/App/AppDependenciesPackNoticeTests.swift`, suite `AppDependenciesPackNoticeTests`.
  `theMockInboxTellsOfThePacksAndTheirNoticesLandOnTheirPanes` (a player's inbox holds one item with a `pack`,
  `packApprovedID`, of kind `packApproved`; under `-mock-coach` two, `packApprovedID` then `packRequestedID`;
  the approval names `MockCoachFixtures.callerActivePackID`, is written for the booker, holds five sessions and
  captions with "Marta Kowalska" and "Private lesson"; the request names `piotrPackRequestID`, is written for
  the coach and captions with "Piotr" and "Lesson"; the items' `createdAt` ascend as their ids do and the
  newest is still `MockInboxFixtures.eventInviteID`; where each lands is the view model's,
  [ViewModels](../ViewModels/EGM.md)) and `theMockInboxReadsItsPacksOffTheWorld`, which calls
  `MockInboxFixtures.bookingNotices` directly over `MockCoachWorld` (`lilyTests/Support/MockCoachWorld.swift`):
  with `packs: [:]` no item carries a `pack` and the bookings' notices stand; with the caller's stored pack
  alone exactly one more item is told, naming that pack and its `sessions`, and Piotr's request is not. The
  count of a mock run: `AppDependenciesInboxTests` above (twelve). Not pinned: that the two are stamped
  `changeAge` before `now` (only the order of the stamps is), and that `closedBy` is left unset. No test acts
  on a pack and then reads the mock inbox again. Nothing here was run after the review's fixes of the evening
  of 2026-12-12: no simulator could be reached (`docs/notes/build-test-and-simulator.md`, same date); the tree
  compiles for all three targets and lints, and the unit and UI numbers are owed.
