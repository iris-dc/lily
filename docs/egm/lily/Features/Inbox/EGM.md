# Inbox

Source: `lily/Features/Inbox/`

## Overview

The inbox feature: the "iskra" conversation pinned as the first row of the Chats tab, holding group, tournament and event (2026-11-15)
invites (Accept / Decline), event and match reminders (open the event or the tournament), the account-deletion
notices (an event cancelled, a group handed to the caller) and, since 2026-12-07, the notices about a coach's
booking: five until 2026-12-12 (requested, approved, declined, cancelled, a reminder), nine since (Phase 3: a new
time proposed, accepted or declined, and the coach's notes written), twelve since 2026-12-13 (a request that
reached its start unanswered, a new time taken back, a request taken back while it waited). They have nothing to answer; a tap opens the
session's own page on the Coaches tab (the pane alone until 2026-12-11), over Coaching for the booking's coach
and over My sessions for the person who booked (the caller's own side of the booking since 2026-12-12; the side
the notice was written for until then). Since 2026-12-12 (Phase 4, session packs) four notices about a pack of
sessions stand beside them (a pack requested, approved, declined, closed; a request taken back told nobody
here until 2026-12-13, since when it is a fifth notice, `pack_cancelled`, to the coach). They have nothing to answer either, and a pack has no page: a tap lands on the pane the pack stands on
for the reader, Coaching for the pack's coach and My sessions for the person who asked, not at the pack (an
ended pack is listed on neither pane: the owner's open call, `docs/notes/inbox-people-and-push.md`, same
date). Data flows from
`InboxRepository` (the `/api/me/inbox` routes) into `InboxStore`, the one source of the inbox kept for the app's
lifetime and cleared on sign-out, then through `InboxViewModel` to the views. Wire types keep the backend's key names
and `InboxItemKind` tolerates kinds this build does not know (`.unknown`, drawn as nothing and never lighting the
badge); a build with `AppConfig.FeatureFlags.coaches` off treats the booking kinds (nine since 2026-12-12,
twelve since 2026-12-13) and, since Phase 4 of the same day, the four pack kinds (five since 2026-12-13) the
same way
(`InboxItem.isVisible(coaches:)`: no card, no caption on the Chats row, no badge). No source files live at this
level; the six subdirectories below hold them.

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `InboxRepository` with `page(before:limit:)`,
  `markRead(itemID:)`, `accept(itemID:)`, `decline(itemID:)`; doc-comment contract: ascending pages, monotonic marker,
  idempotent replay. Since 2026-12-12 (Phase 4) also `PackNoticeOpening`, where a notice, a tapped notification
  or a conversation's card about a pack of sessions leads (`pane(for:)`, `open(for:packID:from:tellingTheLists:)`,
  and in its extension `openCard(of:readBy:)` and `openLabel(for:)`); its one implementer is
  `BookingNoticeOpener` under `lily/Features/Coaches/Services/` (a recorded gap: the protocol stands here, its
  implementer and the booking's protocol under Coaches).
- Models: [./Models/EGM.md](./Models/EGM.md) - `nonisolated` values: `InboxItem` and `InboxItemKind`, the payloads
  `InvitePayload`, `ReminderPayload`, `TournamentInvitePayload`, `MatchReminderPayload`, `EventCancelledPayload`,
  `GroupOwnershipTransferredPayload`, `BookingNoticePayload` (2026-12-07, shared by the booking kinds: five then,
  nine since 2026-12-12, when it gained `proposedStartsAt` and the file `BookingNoticePayload+SessionChanges.swift`
  with what the four new kinds say and which time a notice shows; twelve since 2026-12-13, when its
  `locationName` became optional, the venue only where the session has one), `PackNoticePayload` (2026-12-12,
  Phase 4, shared by the four pack kinds, five since 2026-12-13: only its three ids are counted on; with
  `InboxItemKind.packEvent`), the
  `InviteAnswer` protocol,
  `InboxPage`, `InviteAcceptance`, `InviteDeclination`, `InboxReadPayload`, `InboxReadMarker`, the pure
  `InboxTimeline` and `InboxTimeCaption`, and the `InboxDestination` navigation value.
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemoteInboxRepository` (`GET /api/me/inbox`,
  `PUT /api/me/inbox/read`, `POST /api/me/inbox/{id}/accept` and `/decline`), `MockInboxRepository` mirroring the
  backend's refusals and the monotonic marker (the two deletion notices under `-mock-deleted-user`), `MockInboxFixtures`
  and, since 2026-12-07, the booking notices it writes from the mock coaches world (since 2026-12-12 the notes'
  notice and the new time proposed, to the caller and to the mock coach, among them; since Phase 4 of the same
  day followed by the notices about a pack the world holds: Marta's approval of the caller's pack and, for the
  mock coach, Piotr's request; none of a pack declined or closed; since 2026-12-13 `MockCoachingNotices`, what
  the coaches world has earned the caller during the run, a request that lapsed and what the other person took
  back, filed by the mock on each read of a page and never sent live).
- State: [./State/EGM.md](./State/EGM.md) - `InboxStore: SessionObserver`: the newest page through `StoreLoader`,
  earlier pages on demand, live items applied in id order and handed on to `onLiveItem` (2026-12-07), the read
  marker, `hasUnread`, cleared on sign-out.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `InboxViewModel`: timeline rows, one answer per invite
  with one `TRY_AGAIN` retry, a lost answer read back from the inbox before the popup, verdicts reloaded as stale
  cards, acceptance into a group or tournament opening it,
  reminders opening their game or match, an ownership notice opening its group, a booking notice opening its
  session's own page over its pane of the Coaches tab through `BookingNoticeOpening` (2026-12-07; the page
  since 2026-12-11, the pane alone before; since 2026-12-12 the pane of the caller's own side of the booking,
  read off the notice's two parties through the injected `IdentityProvider`), and, since 2026-12-12 (Phase 4), a
  pack's notice landing on the pane of the reader's side through `PackNoticeOpening`, with what its card says of that
  tap (`openPack(for:)`, `pane(for:)`, `openLabel(for:)`). Since 2026-12-18, the fixes before the merge, two files:
  the notices that lead somewhere without an answer are in `InboxViewModel+Notices.swift`, and what an acceptance or
  an ownership notice leads to is kept and opened only for the caller who tapped, by the shell's place check
  (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`): answered after their session, it changes no card, puts no room
  into Mine and opens nothing.
- Views: [./Views/EGM.md](./Views/EGM.md) - `InboxView` (the cards in a plain stack that opens on its newest card
  and follows its end, `restsOnItsEnd(marker:)`, 2026-12-07), `InboxRow`, `InboxItemRow` with the per-kind cards
  (`TournamentInviteCard`, `MatchReminderCard`, `EventCancelledCard`, `GroupOwnershipCard`, `BookingNoticeCard`
  and, since 2026-12-12, Phase 4, `PackNoticeCard`) and
  the shared card parts; plain fills, never glass.
