# Inbox Implementations

Source: `lily/Features/Inbox/Implementations/`

## Overview

The two concrete `InboxRepository` types and the fixture builder the mock uses. `RemoteInboxRepository` maps each
protocol method to one `APIRequest` under `/api/me/inbox` through `APIClient.send(_:failingWith:)`.
`MockInboxRepository` keeps the fixture items in memory (five since the event invite, 2026-11-15; seven with the deletion notices under
`-mock-deleted-user`; since 2026-12-07 the booking notices it is given on top, four in a mock run of the app and
five when the mock caller is a coach, `-mock-coach`), mirrors the backend's monotonic read marker and invite refusals, and delegates admission to the
group, tournament and event mocks; `MockInboxFixtures` builds those items from the
other features' fixtures, so previews, UI tests and `-mock-events` runs need no backend.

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
  zero-padded 16-digit index, 1 to 5) and `bookingNotices(coaches: [String: Coach], bookings: [String: Booking],
  now:) -> [InboxItem]`, the booking notices of a mock inbox written from the mock coaches world as stored (the
  caller under its marker): private `snapshot(_:_:with:startsAt:at:)` (a notice to the caller as the booker about a
  session the world no longer holds) and `stored(_:_:_:for:at:)` (a notice about a booking the world holds, written
  for one role).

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
  (`MockInboxFixtures.bookingNotices(coaches: coaching.storedCoaches, bookings: coaching.storedBookings, now:)`)
  and passes none when there is no such world. They answer nothing: `accept` and `decline` on one throw
  `inviteNotPending` like any item without an invite payload
  `[lily/Features/Inbox/Implementations/MockInboxRepository.swift:init]`,
  `[lily/App/AppDependencies+GroupMocks.swift:bookingNotices]`.
- `bookingNotices(coaches:bookings:now:)` answers up to five items, one of each booking kind. Three are snapshots
  written for the caller as the booker, of sessions the world does not hold (as an inbox keeps them): a reminder of
  a session with Marta (the session at 18:00 Berlin time six days ago, the notice an hour before it), Jonas
  declining (five days old) and Tomasz cancelling (four days old, `cancelledBy: .coach`); each takes the coach's
  name, place and first offer from `coaches` and is dropped when the world has no such coach or the coach no
  offer. Two are about bookings the world holds: Piotr's request written for the coach
  (`MockCoachFixtures.piotrRequestID`, two days and an hour old), present only when the mock caller is a coach,
  and Aylin's approval of the caller's upcoming session written for the booker
  (`MockCoachFixtures.callerUpcomingBookingID`, two days old); either is dropped when `bookings` has no such
  booking. Every id starts with `01J8MOCKNA`, which sorts before the other fixtures' `01J8MOCKNB`, and no notice
  is newer than any of them (the approval is as old as the tournament invite, two days; the rest are older), so
  the booking notices are the oldest items of the page and the cards the inbox opens on stay where they were (the
  newest is still the event invite)
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:bookingNotices]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:snapshot]`,
  `[lily/Features/Inbox/Implementations/MockInboxFixtures+Bookings.swift:stored]`.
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
  `AppDependenciesInboxTests.theInboxClearsOnSignOut` (nine items: five fixtures and four booking notices) and
  `AppDependenciesInboxTests.theMockInboxWorksThroughTheFactories` (nine cards, the four oldest items
  `bookingReminder`, `bookingDeclined`, `bookingCancelled`, `bookingApproved` in that order, the newest still
  `MockInboxFixtures.eventInviteID`);
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes`
  (under `-mock-coach` the inbox holds one notice of each of the five kinds; the request's names
  `MockCoachFixtures.piotrRequestID`, is written for the coach and captions "Piotr asks for Lesson"). No unit test
  calls `MockInboxFixtures.bookingNotices` directly.
