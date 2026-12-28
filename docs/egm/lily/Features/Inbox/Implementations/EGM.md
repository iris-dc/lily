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

Since 2026-12-13 one more file, `MockCoachingNotices.swift`, and the mock inbox is no longer filled once: on
each read of a page `MockInboxRepository` files what the mock coaches world has earned the caller since, for
the four changes the backend tells of since that date (a request that reached its start unanswered, a request
or a proposed time or a pack request the other person took back). The fixtures the run starts with are
unchanged, and `RemoteInboxRepository` did not change: the four new kinds are decoded by the models. The record
is `docs/notes/inbox-people-and-push.md`, 2026-12-13.

## Interface

- `final class RemoteInboxRepository: InboxRepository`
  `[lily/Features/Inbox/Implementations/RemoteInboxRepository.swift:RemoteInboxRepository]`: `init(client: any APIClient)`;
  `page(before:limit:)`, `markRead(itemID:)` (answers `InboxReadMarker.lastReadId`), `accept(itemID:)`,
  `decline(itemID:)` (answers `InviteDeclination.item`).
- `final class MockInboxRepository: InboxRepository`
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository]`:
  `init(groups: MockGroupRepository, tournaments: MockTournamentRepository, events: MockEventRepository (2026-11-15), identity: any IdentityProvider, logger: any Logging, deletedUser: Bool = false, bookingNotices: [InboxItem] = [] (2026-12-07), coaching: MockCoachRepository? = nil (2026-12-13), now: @escaping () -> Date = { .now })`;
  private `items: [InboxItem]` (sorted by id at init, so a fixture built out of order keeps the wire's ascending
  order; 2026-11-15), `lastReadID: String?`; helpers `admittance(for:entering:)`, `invite(at:)`,
  `requireUser()`; since 2026-12-13 also private `coaching` (the coaches world, when the run has one),
  `filedNotices: Set<String>` and `filedCount: Int` (the once keys of the notices filed from that world, and how
  many there are) and the helper `fileCoachingNotices()`.
- `nonisolated struct MockCoachingNotices` (2026-12-13)
  `[lily/Features/Inbox/Implementations/MockCoachingNotices.swift:MockCoachingNotices]`: `bookings: [Booking]`,
  `packs: [SessionPack]`, `endedProposals: [String: [EndedProposal]]`, `withdrawnAt: [String: Date]` (the mock
  coaches world's own state, `lily/Features/Coaches/Implementations/MockCoachRepository.swift`);
  `earned(at now: Date) -> [MockCoachingNotice]`. `nonisolated struct MockCoachingNotice: Hashable, Sendable`
  `[lily/Features/Inbox/Implementations/MockCoachingNotices.swift:MockCoachingNotice]`: `key: String`,
  `recipientID: String`, `kind: InboxItemKind`, `at: Date`, `booking: BookingNoticePayload?`, `pack:
  PackNoticePayload?`; `item(id:createdAt:) -> InboxItem`. Same file: `MockInboxFixtures.filedItemID(_ sequence:
  Int) -> String` `[lily/Features/Inbox/Implementations/MockCoachingNotices.swift:MockInboxFixtures.filedItemID]`.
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

- **2026-12-26.** `MockInboxRepository.blockedUsers: () -> Set<String>` (settable; nobody by default)
  [`lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository.blockedUsers`].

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
- The mock inbox is filled once, from the world as the run starts (2026-12-12, Phase 3; since 2026-12-13 true of
  the fixtures alone: four changes are filed during the run, see the bullets of that date below): the notes' notice stays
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
- What the coaches world has earned is read off it as it stands (2026-12-13). `MockCoachingNotices.earned(at:)`
  answers, in the order things happened (by `at`, then by `key`): for every booking whose
  `status(now:)` is `.expired`, two `booking_expired` notices, one to its coach and one to the person who asked,
  both stamped at the start the request reached, under the keys `<booking id>#expired#coach` and `#booker`; for
  every booking that `isWithdrawnRequest` (cancelled by the booker, never answered), one `booking_withdrawn`
  notice to its coach with `cancelledBy: .booker`, stamped at the world's `withdrawnAt` for it (else `now`),
  under `<booking id>#withdrawn`: a withdrawal, never a cancelled session; for every entry of `endedProposals`
  whose event is `time_withdrawn` by a side this build knows, one `booking_time_withdrawn` notice to the side
  that was asked, with the time the session keeps as `startsAt` and the proposed one as `proposedStartsAt`,
  under `<booking id>#time_withdrawn#<proposal id>`; for every pack whose status is `.cancelled`, one
  `pack_cancelled` notice to its coach, stamped at the pack's `closedAt` (else `now`), under
  `pack-<pack id>#cancelled`. Each notice names whom it is written for (`recipientID`, the world's stored id, the
  caller under its marker). The world runs no timer and keeps no list of these: a lapse is met where
  `Booking.status(now:)` already reads it, by the first look after the start. What the backend told before
  these (an answer, a confirmed session called off, a close) is the fixtures' to show and is not read here
  `[lily/Features/Inbox/Implementations/MockCoachingNotices.swift:MockCoachingNotices.earned(at:)]`,
  `[lily/Features/Chat/Implementations/MockBookingRows.swift:Booking.isWithdrawnRequest]`.
- The mock inbox files them on each read of a page (2026-12-13). `page(before:limit:)` calls
  `fileCoachingNotices()` after the user check: with a coaches world it builds `MockCoachingNotices` from
  `coaching.storedBookings`, `storedPacks`, `endedProposals` and `withdrawnAt`, asks what is earned at
  `coaching.now()` (the world's clock, which a request reads expired by), and appends each notice whose
  `recipientID` is `MockCoachFixtures.callerMarker` and whose key is not in `filedNotices`: once, at the end of
  `items`, under `MockInboxFixtures.filedItemID(filedCount)` (index 1,000 plus the sequence, so past every
  fixture's id and every earlier filed one, as the backend's ULIDs sort) and stamped `max(the notice's moment,
  the last item's createdAt)`, never earlier than the item before it. A notice written for the other person is
  theirs and is left out: in a mock run the caller is told only where nobody acted or the other person did, and
  what the caller does is told to the other side, whose inbox no run shows. Without a coaches world nothing is
  filed. A notice filed this way is not sent: no envelope goes out on the mock realtime bus, so it does not
  arrive live, `InboxStore.onLiveItem` is not called for it and the inbox shows it from its next read
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:fileCoachingNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:page]`,
  `[lily/Features/Inbox/Implementations/MockCoachingNotices.swift:MockInboxFixtures.filedItemID]`,
  `[lily/App/AppDependencies+GroupMocks.swift:bookingNotices]`.
- Fixture ids order lexically as created; ages are 2 days, 10 min, 5 min, 60 s and (the notices) 40 s and 30 s
  before `now`; a builder answering
  `nil` (a missing group, event or match fixture) is dropped; invites expire after `AppConfig.Inbox.mockInviteExpiry`
  (7 days) and the event reminder starts after `AppConfig.Inbox.mockReminderLead` (1 hour)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures.swift:make]`, `[lily/Config/AppConfig+Inbox.swift:AppConfig.Inbox]`.
- Both classes are main-actor isolated by the target's default; the mock's mutable state has no other protection
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository]`.
- 2026-12-25: the mock's accept of a group invite throws `.inviteExpired` unless its sender is still in the group (not
  banned) and is an admin or the owner, or the group lets members invite; the invite stays pending, as on the
  backend [`lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository.senderMayStillInvite`].
  Verified by `lilyTests/Inbox/MockInboxSenderRightTests.swift`.

- **2026-12-26.** `page` leaves out every item whose `counterpartUserID` is in `blockedUsers()` and carries it again
  once the block is lifted, as Laurel's page does [`lily/Features/Inbox/Implementations/MockInboxRepository.swift:MockInboxRepository.page(before:limit:)`].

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
  tournament and, since 2026-12-13, info per notice filed from the coaches world ("Mock <kind's wire name>
  notice <id> filed from the coaches world"; the kind and the item's id, nothing of the notice)
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:page]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:fileCoachingNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:decline]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:admittance]`.
- Mock mutates the sibling mocks: `groups.admit(id:)`, `tournaments.join(id:teamName:)`, `tournaments.invited(_:)`,
  `tournaments.noteInvitee(of:)` `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:admittance]`,
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`.
- In-memory `items` and `lastReadID` only (since 2026-12-13 also `filedNotices` and `filedCount`, and a read of
  a page may append to `items`); no disk, UserDefaults, timers, spawned tasks or delays in either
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
- The notices filed from the coaches world (2026-12-13), under `./scripts/ci.sh unit`:
  `lilyTests/Inbox/MockCoachingNoticesTests.swift`, suite `MockCoachingNoticesTests`, over `MockCoachWorld` and a
  `MockInboxRepository` built with `coaching:`. `aRunStartsWithNothingToFile`,
  `aRequestThatReachesItsStartUnansweredIsToldToBothSidesAndFiledOnceForTheCaller`,
  `aLapseBetweenTwoOtherPeopleIsNotTheCallers`, `whatTheCallerTookBackIsTheOtherPersonsToRead`,
  `whatTheOtherPersonTookBackIsFiledForTheCallerOnce` and `aTimeTakenBackIsToldToTheSideThatWasAsked`. The
  world's own side of a lapse is `MockLapseRulesTests` (`lilyTests/Coaches/MockLapseRulesTests.swift`). What a
  mock run cannot show: a filed notice arriving live or lighting the unread state as it arrives, the other
  side's inbox (what the caller withdrew is told there), and a lapse without a read after the start, since the
  world runs no timer. No UI test opens the inbox on one of the four kinds. No run of the suite is recorded
  here.

- **2026-12-26**: `lilyTests/Inbox/MockInboxSenderRightTests.swift`
  (`aPageLeavesOutABlockedSendersInvitesWhileTheBlockStands`).

### The follow-up after the merge, 2026-12-26 (part 11)

- The four `Mock*.swift` files of this directory are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world; `ci.sh lint` refuses a `Mock*.swift` file or a `#Preview` outside one.
