# Inbox Models

Source: `lily/Features/Inbox/Models/`

## Overview

Plain `nonisolated`, `Sendable` value types for the inbox: the `InboxItem` envelope with its eight payloads (group
invite, event reminder, tournament invite, match reminder, event invite (2026-11-15), event cancelled, group
ownership transferred and, since 2026-12-07, the booking notice the five booking kinds share), the wire shapes for
a page, an acceptance, a declination
and the read marker, the `InviteAnswer` protocol the three invite payloads share, and two pure helpers: `InboxTimeline`
(items to list rows with day separators) and `InboxTimeCaption` (a reminder's time text). Every type decodes with the
backend's key names; nothing here performs I/O.

## Interface

- `InboxItem: Identifiable, Hashable, Codable, Sendable` `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem]`:
  `id`, `kind: InboxItemKind`, `createdAt: Date`, optional `invite: InvitePayload?`, `reminder: ReminderPayload?`,
  `tournamentInvite: TournamentInvitePayload?`, `eventInvite: EventInvitePayload?` (2026-11-15), `matchReminder: MatchReminderPayload?`,
  `eventCancelled: EventCancelledPayload?`, `groupOwnershipTransferred: GroupOwnershipTransferredPayload?`,
  `booking: BookingNoticePayload?` (2026-12-07, what the five booking kinds carry; the last parameter of the
  memberwise `init`, default `nil`); synthesized `Codable`;
  `isVisible` (kind known and its payload present, of a feature the build carries: it is
  `isVisible(coaches: AppConfig.FeatureFlags.coaches)`), `isVisible(coaches: Bool) -> Bool` (2026-12-07, the same
  rule with the coaches flag as a parameter), `inviteAnswer: (any InviteAnswer)?` (`invite ?? tournamentInvite ?? eventInvite`),
  `responding(_:at:) -> InboxItem` (a copy with the invite payload answered).
- `InboxItemKind: WireNamedKind` `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`: `.groupInvite`
  (`group_invite`), `.eventReminder` (`event_reminder`), `.tournamentInvite` (`tournament_invite`), `.matchReminder`
  (`match_reminder`), `.eventInvite` (`event_invite`, 2026-11-15), `.eventCancelled` (`event_cancelled`), `.groupOwnershipTransferred`
  (`group_ownership_transferred`), since 2026-12-07 the five notices about a coach's booking, `.bookingRequested`
  (`booking_requested`), `.bookingApproved` (`booking_approved`), `.bookingDeclined` (`booking_declined`),
  `.bookingCancelled` (`booking_cancelled`) and `.bookingReminder` (`booking_reminder`), and `.unknown(String)`;
  `known` (twelve kinds), `wireName` (the lookup is `WireNamedKind`'s default).
- `InviteStatus: WireNamedKind` `[lily/Features/Inbox/Models/InboxItem.swift:InviteStatus]`: `pending`, `accepted`,
  `declined`, `.unknown(String)`; `known`, `wireName`.
- `InvitePayload: Hashable, Codable, Sendable, InviteAnswer` `[lily/Features/Inbox/Models/InboxItem.swift:InvitePayload]`:
  `groupId`, `groupName`, `groupVisibility: GroupVisibility`, `inviterUserId`, `inviterName`, `status` (default
  `.pending`), `expiresAt`, `respondedAt?`; `responding(_:at:)`.
- `ReminderPayload` `[lily/Features/Inbox/Models/InboxItem.swift:ReminderPayload]`: `eventId`, `title`,
  `locationName`, `startsAt`, `groupName?`.
- `TournamentInvitePayload: Hashable, Codable, Sendable, InviteAnswer`
  `[lily/Features/Inbox/Models/TournamentInboxPayloads.swift:TournamentInvitePayload]`: `tournamentId`,
  `tournamentName`, `type: EventType`, `format: TournamentFormat`, `teamSize`, `inviterUserId`, `inviterName`,
  `status`, `expiresAt`, `respondedAt?`; `isTeam` (`teamSize > 1`), `details` (through
  `AppBranding.Tournaments.inviteDetails(type:format:teamSize:)`), `responding(_:at:)`.
- `EventInvitePayload: Hashable, Codable, Sendable, InviteAnswer`
  `[lily/Features/Inbox/Models/EventInvitePayload.swift:EventInvitePayload]` (2026-11-15): `eventId`, `title`,
  `type: EventType`, `startsAt`, `locationName`, `inviterUserId`, `inviterName`, `status` (default `.pending`),
  `expiresAt`, `respondedAt?`; `responding(_:at:)`; `startsAtCaption(now:calendar:)` and `details(now:calendar:)`
  (type · start) in `InboxItem+Caption.swift`.
- `MatchReminderPayload` `[lily/Features/Inbox/Models/TournamentInboxPayloads.swift:MatchReminderPayload]`:
  `tournamentId`, `tournamentName`, `matchId`, `opponentName`, `scheduledAt`, `locationName?`;
  `destination: TournamentDestination` (id, name and `matchID`).
- `EventCancelledPayload` `[lily/Features/Inbox/Models/DeletionNoticePayloads.swift:EventCancelledPayload]`: `eventId`,
  `title`, `startsAt` — the snapshot of an upcoming game its host's account deletion removed; the event behind it is
  gone (delete-plus-notify), so the card opens nothing.
- `GroupOwnershipTransferredPayload`
  `[lily/Features/Inbox/Models/DeletionNoticePayloads.swift:GroupOwnershipTransferredPayload]`: `groupId`, `groupName` —
  the group the deletion job handed to the caller. Neither notice is answerable (`inviteAnswer` stays `nil`).
- `BookingNoticePayload: Hashable, Codable, Sendable`
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload]` (2026-12-07): the `booking` payload
  of the five booking kinds, a snapshot of the session and of both sides' names, written for one side. `bookingId`,
  `coachId`, `coachName`, `bookerId`, `bookerName`, `offerName`, `minutes: Int`, `startsAt`, `locationName`,
  `recipientRole: BookingRole` (the side the notice was written for; `BookingRole` is
  `lily/Features/Coaches/Models/Booking.swift`'s tolerant kind), `cancelledBy: BookingRole?` (only on a
  cancellation; default `nil` in the memberwise `init`). Derived: `endsAt` (`startsAt` plus `minutes`),
  `counterpartName`, `cancellerName`, `static title(for: InboxItemKind) -> String?`,
  `sentence(for: InboxItemKind) -> String?`, `sentence(for:person:offer:) -> String?` (the same line with stand-ins
  for the person and the offer), `personName(for: InboxItemKind) -> String`,
  `sessionLine(now:format: SessionTimeFormat = SessionTimeFormat()) -> String`. A notice, not an invite:
  `inviteAnswer` stays `nil` and nothing is answered.
- `protocol InviteAnswer` `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer]`: `status`, `expiresAt`;
  extension `isOpen(now:)` (pending and before its deadline, the one rule) and `statusCaption(now:) -> String?`
  (`nil` through `isOpen`, else `AppBranding.Inbox.joined`, `.declined`, `.expired`; `nil` for an unknown status).
- `InboxItem.caption: String?` `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxItem.caption]`: the one-line
  caption per kind, `nil` for `.unknown` or a missing payload; for the five booking kinds it is the payload's
  `sentence(for: kind)` ("Piotr asks for Lesson", 2026-12-07). `InboxTimeCaption.text(for:now:calendar:)`
  `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxTimeCaption]`; `ReminderPayload.startsAtCaption(now:calendar:)`,
  `MatchReminderPayload.startsAtCaption(now:calendar:)` and `EventCancelledPayload.startsAtCaption(now:calendar:)`
  delegate to it.
- Page and answers `[lily/Features/Inbox/Models/InboxPage.swift]`: `InboxPage` (`items`, `hasMore`, `nextBefore?`,
  `lastReadId?`), `InviteAcceptance` (`item`, `group: SportGroup?`, `tournament: Tournament?`, `event: SportEvent?` (2026-11-15)), `InviteDeclination`
  (`item`), `InboxReadPayload: Encodable` (`itemId`, the PUT body), `InboxReadMarker` (`lastReadId`).
- `InboxTimelineRow: Identifiable, Hashable, Sendable` `[lily/Features/Inbox/Models/InboxTimeline.swift:InboxTimelineRow]`:
  `.day(Date)` (id `day-<epoch seconds>` through `ChatDayLabel.rowID(for:)`, shared with `ChatRow`) and
  `.item(InboxItem)` (id = the item's id);
  `InboxTimeline.rows(_:calendar:) -> [InboxTimelineRow]` `[lily/Features/Inbox/Models/InboxTimeline.swift:InboxTimeline]`.
- `InboxDestination: Hashable, Sendable {}` `[lily/Features/Inbox/Models/InboxDestination.swift:InboxDestination]`:
  the empty navigation value that pushes the inbox on the Chats stack.

## Invariants

- An unknown wire name never fails decoding: it becomes `.unknown(name)` and round-trips through `wireName`, for the
  kind and for an invite's status alike; an invite with an unknown status is visible, `isOpen` is false and
  `statusCaption` is `nil`; the card decides by `statusCaption == nil` alone, so it shows no caption and still offers
  Accept and Decline (recorded 2026-11-02, owner's call whether the card should read `isOpen`). `GroupVisibility` stays strict on
  purpose (a binary access rule), so an unknown visibility still fails the page
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`, `[lily/Features/Inbox/Models/InboxItem.swift:InviteStatus]`,
  `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer.statusCaption]`.
- An item is drawable only when `kind` is known and that kind's payload is present; `.unknown` is never visible.
  The five booking kinds share one payload and belong to the coaches feature: each is visible iff
  `coaches && booking != nil` (2026-12-07), so in a build with `AppConfig.FeatureFlags.coaches` off a booking notice
  is hidden like a kind the build does not know (no card, and nothing that asks `isVisible` counts or captions it);
  the flag changes no other kind. `caption` itself does not read the flag: it is the callers' `isVisible` that
  hides it `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.isVisible]`.
- `responding(_:at:)` answers `self` unchanged for an item with none of the invite payloads; answering never mutates, it
  returns a new value with `respondedAt` set to the given date and `expiresAt` kept
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.responding]`,
  `[lily/Features/Inbox/Models/InboxItem.swift:InvitePayload.responding]`,
  `[lily/Features/Inbox/Models/TournamentInboxPayloads.swift:TournamentInvitePayload.responding]`. The copy carries
  `booking` over unchanged, as it does the reminders and the deletion notices.
- An invite is open only while `status == .pending && expiresAt > now`; a pending invite past `expiresAt` captions as
  expired; `now` is always a parameter, never the wall clock
  `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer.isOpen]`,
  `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer.statusCaption]`.
- `InboxTimeline.rows` emits only `isVisible` items, inserts a `.day` row before the first item of each new calendar
  day, and keeps the input order (no sorting) `[lily/Features/Inbox/Models/InboxTimeline.swift:InboxTimeline.rows]`.
- `InboxTimeCaption.text` is determined by `(date, now, calendar)` alone: locale `calendar.locale ?? AppLocale.locale`,
  the relative distance anchored on the event and formatted on `now`
  `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxTimeCaption.text]`.
- A tournament invite is a team invite iff `teamSize > 1`
  `[lily/Features/Inbox/Models/TournamentInboxPayloads.swift:TournamentInvitePayload.isTeam]`.
- A booking notice names people by the side it was written for (2026-12-07). `counterpartName` is the booker's
  name when `recipientRole == .coach`, else the coach's (a role this build does not know names the coach too).
  `cancellerName` is the coach's name for `cancelledBy == .coach`, the booker's for `.booker`, and the counterpart's
  when the notice does not say or names a side this build does not know; an unknown `recipientRole` or
  `cancelledBy` decodes as `.unknown(name)` and never fails the page
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.counterpartName]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.cancellerName]`.
- The notice's copy is `AppBranding.Coaches.Notice`'s (`lily/Config/AppBranding+CoachReviews.swift`), by kind.
  `title(for:)`: "Session request", "Session confirmed", "Request declined", "Session cancelled", "Session
  reminder". `sentence(for:)`: a request names the booker ("Piotr asks for Private lesson"), an approval and a
  declination the coach ("Private lesson with Marta Kowalska is confirmed", "Marta Kowalska can't take Private
  lesson"), a cancellation whoever called it off ("Marta Kowalska cancels Private lesson"), a reminder the
  counterpart ("Private lesson with Piotr"). `personName(for:)` is the name that sentence puts in the person's
  place, and `sentence(for:person:offer:)` takes stand-ins for the two so a card can set them in bold wherever a
  language puts them. `title(for:)` and both `sentence` forms answer `nil` for a kind that is no booking notice
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.title]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.sentence]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.personName]`.
- `sessionLine(now:format:)` is the session's day and hours through `SessionTimeFormat.session(from:to:relativeTo:)`
  ("Tomorrow, 18:00 – 19:00"); `now` is a parameter, and the format carries the locale and the calendar
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.sessionLine]`.
- Every type is `nonisolated`, `Sendable` and `let`-only; `InboxReadPayload` is encode-only
  `[lily/Features/Inbox/Models/InboxPage.swift:InboxReadPayload]`.

## Side Effects

- None: pure value types and formatting.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxItemCodingTests.swift`, `InboxTimeCaptionTests.swift`,
  `DeletionNoticeTests.swift`).
- The booking notices (2026-12-07): `lilyTests/Coaches/BookingNoticeTests.swift`, suite `BookingNoticeTests`, over
  Laurel's five items in `lilyTests/Support/CoachNoticeSamples.swift`.
  `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame` (each kind decodes key for key, is visible, has no
  `inviteAnswer` and encodes the same `booking` object), `eachNoticeIsWrittenForOneSide` (`recipientRole`,
  `cancelledBy` only on a cancellation, a side a newer backend names decoding as `.unknown`),
  `theCardSaysWhoAndWhat` (the title, the sentence and `caption` per kind and per side, `nil` for another kind),
  `theSentenceTakesStandInsForItsBoldRuns`, `theSessionsDayAndHoursFollowTheClock`,
  `aNoticeWithoutItsBookingAndAnUnknownKindStayHidden` (a known kind without its payload is neither visible nor
  captioned; `InboxItemKind.known.count == 12`).
- The coaches flag: `lilyTests/Coaches/CoachesFlagTests.swift`, `CoachesFlagTests.theInboxHidesEveryBookingNotice`
  (each of Laurel's five items is visible with `coaches: true` and hidden with `coaches: false`).
