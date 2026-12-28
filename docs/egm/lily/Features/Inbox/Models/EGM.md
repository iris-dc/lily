# Inbox Models

Source: `lily/Features/Inbox/Models/`

## Overview

Plain `nonisolated`, `Sendable` value types for the inbox: the `InboxItem` envelope with its eight payloads (group
invite, event reminder, tournament invite, match reminder, event invite (2026-11-15), event cancelled, group
ownership transferred and, since 2026-12-07, the booking notice the booking kinds share: five kinds until
2026-12-12, nine since, twelve since 2026-12-13), the wire shapes for a page, an acceptance, a declination
and the read marker, the `InviteAnswer` protocol the three invite payloads share, and two pure helpers: `InboxTimeline`
(items to list rows with day separators) and `InboxTimeCaption` (a reminder's time text). Every type decodes with the
backend's key names; nothing here performs I/O.

Since 2026-12-12 (Phase 3) four more kinds carry the booking notice: `booking_time_proposed`,
`booking_time_accepted` and `booking_time_declined` (a new time for a session proposed, taken or turned down) and
`booking_notes` (the coach wrote the session's notes). The payload gained `proposedStartsAt`, and what the four
say, which time their card shows and which side of the booking a reader is on are in
`BookingNoticePayload+SessionChanges.swift` and `BookingNoticePayload.swift`. A withdrawn proposal had no inbox
kind until 2026-12-13: the contract told nobody of it in the inbox (since that date it is
`booking_time_withdrawn`, see the last paragraph).

Since 2026-12-12 (Phase 4, session packs) the envelope has a ninth payload, `PackNoticePayload`
(`PackNoticePayload.swift`), which four more kinds share: `pack_requested` (someone asked a coach for a pack of
sessions; to the coach), `pack_approved` and `pack_declined` (the coach's answer; to the person who asked) and
`pack_closed` (one side closed a pack that ran; to the other). It is a snapshot of the pack and of both sides'
names of which only the three ids are counted on; what its card says is the line the conversation's card of
the same event has for the side that did not act (`PackRef`, `PackEvent`:
[`../../Chat/Models/EGM.md`](../../Chat/Models/EGM.md)). A notice, not an invite: nothing is answered here, and a
pack has no page of its own, so its card lands on a pane of the Coaches root
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A request taken back had a row in the conversation and no
inbox kind until 2026-12-13 (since that date it is `pack_cancelled`, see the next paragraph). The feature's record is
`docs/notes/coaches.md` ("Phase 4") and `docs/notes/inbox-people-and-push.md`, both 2026-12-12.

Since 2026-12-13 (the corrections after the owner tried the round on a phone: "every status change tells both
sides", decided as "close the gaps only") four more kinds, each for a change the backend told nobody of before.
Three carry the booking notice: `booking_expired` (a request reached its start unanswered; to both sides, each
in its own words, since neither acted), `booking_time_withdrawn` (the proposer took a new time back; to the side
that was asked) and `booking_withdrawn` (the person who asked took a request back while it still waited; to the
coach, as a withdrawal and no cancelled session). One carries the pack's: `pack_cancelled` (the person who
asked took a pack request back; to the coach). The booking notice's `locationName` became optional the same
day: a session whose coach named no venue has none. The record is `docs/notes/inbox-people-and-push.md`,
2026-12-13.

## Interface

- `InboxItem: Identifiable, Hashable, Codable, Sendable` `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem]`:
  `id`, `kind: InboxItemKind`, `createdAt: Date`, optional `invite: InvitePayload?`, `reminder: ReminderPayload?`,
  `tournamentInvite: TournamentInvitePayload?`, `eventInvite: EventInvitePayload?` (2026-11-15), `matchReminder: MatchReminderPayload?`,
  `eventCancelled: EventCancelledPayload?`, `groupOwnershipTransferred: GroupOwnershipTransferredPayload?`,
  `booking: BookingNoticePayload?` (2026-12-07, what the booking kinds carry, five until 2026-12-12, nine
  since and twelve since 2026-12-13; the last parameter of the memberwise `init` until 2026-12-12, Phase 4, default `nil`),
  `pack: PackNoticePayload?` (2026-12-12, Phase 4, what the pack kinds carry, four then and five since
  2026-12-13; the last parameter of the
  memberwise `init` since, default `nil`); synthesized `Codable`;
  `isVisible` (kind known and its payload present, of a feature the build carries: it is
  `isVisible(coaches: AppConfig.FeatureFlags.coaches)`), `isVisible(coaches: Bool) -> Bool` (2026-12-07, the same
  rule with the coaches flag as a parameter), `inviteAnswer: (any InviteAnswer)?` (`invite ?? tournamentInvite ?? eventInvite`),
  `responding(_:at:) -> InboxItem` (a copy with the invite payload answered).
- `InboxItemKind: WireNamedKind` `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`: `.groupInvite`
  (`group_invite`), `.eventReminder` (`event_reminder`), `.tournamentInvite` (`tournament_invite`), `.matchReminder`
  (`match_reminder`), `.eventInvite` (`event_invite`, 2026-11-15), `.eventCancelled` (`event_cancelled`), `.groupOwnershipTransferred`
  (`group_ownership_transferred`), since 2026-12-07 the five notices about a coach's booking, `.bookingRequested`
  (`booking_requested`), `.bookingApproved` (`booking_approved`), `.bookingDeclined` (`booking_declined`),
  `.bookingCancelled` (`booking_cancelled`) and `.bookingReminder` (`booking_reminder`), since 2026-12-12
  (Phase 3) the four about a session's change, `.bookingTimeProposed` (`booking_time_proposed`: one side proposed
  another time for the session; to the side that answers), `.bookingTimeAccepted` (`booking_time_accepted`) and
  `.bookingTimeDeclined` (`booking_time_declined`: the proposed time was taken, or turned down; to the side that
  proposed) and `.bookingNotes` (`booking_notes`: the coach wrote the session's notes; to the person who booked),
  since Phase 4 of the same day the four about a pack of sessions, `.packRequested` (`pack_requested`: someone
  asked for a pack; to the coach), `.packApproved` (`pack_approved`) and `.packDeclined` (`pack_declined`: the
  coach's answer; to the person who asked) and `.packClosed` (`pack_closed`: one side closed a pack that ran; to
  the other), since 2026-12-13 `.bookingExpired` (`booking_expired`: a request reached its start unanswered; to
  both sides), `.bookingTimeWithdrawn` (`booking_time_withdrawn`: the proposer took a new time back; to the side
  that was asked), `.packCancelled` (`pack_cancelled`: the person who asked took a pack request back; to the
  coach) and `.bookingWithdrawn` (`booking_withdrawn`: the person who asked took a request back while it still
  waited; to the coach), and `.unknown(String)`; `known` (twenty-four kinds since 2026-12-13, those four last
  in that order; twenty since 2026-12-12, Phase 4, the four pack kinds last then;
  sixteen after Phase 3 of the same day, its four new ones last then; twelve until then),
  `wireName` (the lookup is `WireNamedKind`'s default).
- `InboxItemKind.bookingEvent: BookingEvent?` (2026-12-12, Phase 3)
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:bookingEvent]`: what a booking notice
  says happened, in the word a conversation's `booking_update` row has for the same thing (`BookingEvent` is
  `lily/Features/Chat/Models/BookingEvent.swift`'s tolerant kind); `nil` for a kind no such row tells.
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
  of the booking kinds (five until 2026-12-12, nine since), a snapshot of the session and of both sides' names,
  written for one side. `bookingId`,
  `coachId`, `coachName`, `bookerId`, `bookerName`, `offerName`, `minutes: Int`, `startsAt` (the session's start as
  what happened left it: the new one once a proposed time was accepted), `locationName` (`String?` since
  2026-12-13, the venue by name, absent for a session whose coach named none, default `nil` in the memberwise
  `init`; a required `String` until then),
  `recipientRole: BookingRole` (the side the notice was written for; `BookingRole` is
  `lily/Features/Coaches/Models/Booking.swift`'s tolerant kind), `cancelledBy: BookingRole?` (only on a
  cancellation and, since 2026-12-13, on a request taken back; default `nil` in the memberwise `init`) and,
  since 2026-12-12 (Phase 3),
  `proposedStartsAt: Date?` (only on the notices about a new time, three then and four since 2026-12-13: the
  start that was proposed; the last
  parameter of the memberwise `init`, default `nil`). Derived: `length: TimeInterval` (`minutes` as seconds,
  2026-12-12), `venueName: String?` (2026-12-13: `locationName`, a blank one reading as none), `endsAt`
  (`startsAt` plus `length`),
  `counterpartName`, `cancellerName`, `static title(for: InboxItemKind) -> String?`,
  `sentence(for: InboxItemKind) -> String?`, `sentence(for:person:offer:) -> String?` (the same line with stand-ins
  for the person and the offer), `personName(for: InboxItemKind) -> String` and, since 2026-12-12 (Phase 3),
  `side(of userID: String?) -> BookingRole` (the side of the booking that user is on, by the two parties the
  notice names: where the session's page opens for them). `sessionLine(now:format:)` stood here until 2026-12-12;
  it takes the kind now and lives in the extension below. A notice, not an invite:
  `inviteAnswer` stays `nil` and nothing is answered.
- `nonisolated extension BookingNoticePayload` (2026-12-12, Phase 3)
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:changeSentence]`: what the four notices
  about a session's change say and which time a notice shows.
  `changeSentence(for: InboxItemKind, person: String, offer: String) -> String?` (the sentence of the four new
  kinds, which `sentence(for:person:offer:)` calls for them), `shownStart(for: InboxItemKind) -> Date` (the start
  the notice's clock line shows),
  `sessionLine(for: InboxItemKind, now: Date, format: SessionTimeFormat = SessionTimeFormat()) -> String` (the day
  and hours the notice is about; `sessionLine(now:format:)` without the kind until 2026-12-12) and
  `replacedTimeLine(for: InboxItemKind, format: SessionTimeFormat = SessionTimeFormat()) -> String?` (the time a
  proposed one would replace). Private: `setsTwoTimes(for:)`.
- `protocol InviteAnswer` `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer]`: `status`, `expiresAt`;
  extension `isOpen(now:)` (pending and before its deadline, the one rule) and `statusCaption(now:) -> String?`
  (`nil` through `isOpen`, else `AppBranding.Inbox.joined`, `.declined`, `.expired`; `nil` for an unknown status).
- `InboxItem.caption: String?` `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxItem.caption]`: the one-line
  caption per kind, `nil` for `.unknown` or a missing payload; for the booking kinds it is the payload's
  `sentence(for: kind)` ("Piotr asks for Lesson", 2026-12-07), the four of 2026-12-12 (Phase 3) in the same
  `case` ("Marta proposes a new time for Lesson"); for the four pack kinds (2026-12-12, Phase 4) it is the
  pack payload's `sentence(for: kind)` ("Marta Kowalska confirms the Private lesson pack" since 2026-12-13;
  "… confirms the pack of Private lesson" until then) and, where the
  notice names no person or no offer, the caption `PackNoticePayload.title(for: kind)` alone ("Pack
  confirmed"). `InboxTimeCaption.text(for:now:calendar:)`
  `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxTimeCaption]`; `ReminderPayload.startsAtCaption(now:calendar:)`,
  `MatchReminderPayload.startsAtCaption(now:calendar:)` and `EventCancelledPayload.startsAtCaption(now:calendar:)`
  delegate to it.
- Page and answers `[lily/Features/Inbox/Models/InboxPage.swift]`: `InboxPage` (`items`, `hasMore`, `nextBefore?`,
  `lastReadId?`; since 2026-12-23 a hand-written `init(from:)` reads `items` row by row through
  `decodeRows(_:forKey:)` (`lily/Core/Networking/Models/LossyRows.swift`), so an item this build cannot read, a
  notice about a game or a match with an instant the app cannot parse for one, is left out of the page and the
  page's `hasMore`, `nextBefore` and `lastReadId` are kept as answered; `hasMore` stays required. Pinned by
  `lilyTests/Networking/LossyRowsTests.anInboxPageLeavesOutTheNoticeTheAppCannotRead`), `InviteAcceptance` (`item`, `group: SportGroup?`, `tournament: Tournament?`, `event: SportEvent?` (2026-11-15)), `InviteDeclination`
  (`item`), `InboxReadPayload: Encodable` (`itemId`, the PUT body), `InboxReadMarker` (`lastReadId`).
- `InboxTimelineRow: Identifiable, Hashable, Sendable` `[lily/Features/Inbox/Models/InboxTimeline.swift:InboxTimelineRow]`:
  `.day(Date)` (id `day-<epoch seconds>` through `ChatDayLabel.rowID(for:)`, shared with `ChatRow`) and
  `.item(InboxItem)` (id = the item's id);
  `InboxTimeline.rows(_:calendar:) -> [InboxTimelineRow]` `[lily/Features/Inbox/Models/InboxTimeline.swift:InboxTimeline]`.
- `InboxDestination: Hashable, Sendable {}` `[lily/Features/Inbox/Models/InboxDestination.swift:InboxDestination]`:
  the empty navigation value that pushes the inbox on the Chats stack.
- `nonisolated struct PackNoticePayload: Hashable, Codable, Sendable` (2026-12-12, Phase 4)
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload]`: the `pack` object of the four pack
  kinds. `packId`, `coachId`, `bookerId` (required), `coachName: String?`, `bookerName: String?`,
  `offerName: String?`, `sessions: Int?` (how many sessions the pack holds), `price: Price?` (the whole
  pack's), `recipientRole: BookingRole?` (the side the notice was written for), `closedBy: BookingRole?` (only
  on a close); a memberwise `init` whose optionals default to `nil`; synthesized `Codable`. `side(of userID:
  String?) -> BookingRole` (the reader's side of the pack), `counterpartName: String?` (the other side as the
  reader sees it), `closerName: String?`, `static title(for: InboxItemKind) -> String?` (the card's caption),
  `personName(for: InboxItemKind) -> String?` (whom the sentence names), `sentence(for:person:offer:) ->
  String?` (the line with stand-ins for the person and the offer), `sentence(for: InboxItemKind) -> String?`
  (the same with the names in it) and `termsLine: String?` ("5 sessions for €210" since 2026-12-13; "5
  sessions · €210" until then).
- `InboxItemKind.packEvent: PackEvent?` (2026-12-12, Phase 4)
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:InboxItemKind.packEvent]`: what a pack's notice says
  happened, in the word a conversation's `pack_update` row has for the same thing (`PackEvent` is
  `lily/Features/Chat/Models/PackEvent.swift`): `.requested`, `.approved`, `.declined`, `.closed` for the four
  pack kinds of Phase 4 and, since 2026-12-13, `.cancelled` for `.packCancelled`; `nil` for every other kind
  and for `.unknown`.

- **2026-12-26.** `struct InviteSender: Hashable, Identifiable, Sendable` (`id`, `name`); `InboxItem.inviteSender:
  InviteSender?`; `InboxItem.counterpartUserID: String?` [`lily/Features/Inbox/Models/InviteSender.swift:InviteSender`].

## Invariants

- An unknown wire name never fails decoding: it becomes `.unknown(name)` and round-trips through `wireName`, for the
  kind and for an invite's status alike; an invite with an unknown status is visible, `isOpen` is false and
  `statusCaption` is `nil`; the card decides by `statusCaption == nil` alone, so it shows no caption and still offers
  Accept and Decline (recorded 2026-11-02, owner's call whether the card should read `isOpen`). `GroupVisibility` stays strict on
  purpose (a binary access rule), so an unknown visibility still fails the page
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`, `[lily/Features/Inbox/Models/InboxItem.swift:InviteStatus]`,
  `[lily/Features/Inbox/Models/InviteAnswer.swift:InviteAnswer.statusCaption]`.
- An item is drawable only when `kind` is known and that kind's payload is present; `.unknown` is never visible.
  The booking kinds (five until 2026-12-12, nine since: the four of Phase 3 joined the same `case`; twelve since
  2026-12-13, when the three new ones and `pack_cancelled` joined it too) share one
  payload and belong to the coaches feature: each is visible iff
  `coaches && booking != nil` (2026-12-07; since 2026-12-12, Phase 4, the four pack kinds stand in the same
  `case` and the rule reads `coaches && carriesItsCoachingPayload`, which is the same thing for a booking kind:
  see the pack bullets below), so in a build with `AppConfig.FeatureFlags.coaches` off a booking notice
  is hidden like a kind the build does not know (no card, and nothing that asks `isVisible` counts or captions it);
  the flag changes no other kind. `caption` itself does not read the flag: it is the callers' `isVisible` that
  hides it `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.isVisible]`.
- A booking kind a newer backend names still decodes beside the nine (pinned 2026-12-12, Phase 3; beside the
  twelve since 2026-12-13, `UntoldChangeNoticeTests.aKindThisBuildCannotNameIsStillTolerated`): it becomes
  `.unknown(name)` with its `booking` payload kept, is not visible, has no caption and no title, and goes back out
  under its name; the rest of the page is untouched by it
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`,
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.isVisible]`.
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
- `InboxTimeCaption.text` is determined by `(date, now, calendar)` and the app's language: the day and the zone are
  the calendar's, the words (the clock time's and the distance's) follow `AppLocale.locale` and never the calendar's
  own locale (2026-12-27: the system calendar's locale is the phone's language, so the distance read "in 59
  minutes" in an app set to Russian); the relative distance is anchored on the event and formatted on `now`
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
- The copy of the five kinds of 2026-12-07 is `AppBranding.Coaches.Notice`'s
  (`lily/Config/AppBranding+CoachReviews.swift`), by kind.
  `title(for:)`: "Session request", "Session confirmed", "Request declined", "Session cancelled", "Session
  reminder". Since 2026-12-12 (Phase 3) `title(for:)` reads only the request's and the reminder's caption from
  `Notice` itself; every other booking kind is captioned as the conversation's card of the same event is, through
  `kind.bookingEvent?.title` (`lily/Features/Chat/Models/BookingEvent.swift:title`), which for an approval, a
  declination and a cancellation answers the same three `Notice` captions as before.
  `sentence(for:)`: a request names the booker ("Piotr asks for Private lesson"), an approval and a
  declination the coach ("Private lesson with Marta Kowalska is confirmed", "Marta Kowalska can't take Private
  lesson"), a cancellation whoever called it off ("Marta Kowalska cancels Private lesson"), a reminder the
  counterpart ("Private lesson with Piotr"). `personName(for:)` is the name that sentence puts in the person's
  place, and `sentence(for:person:offer:)` takes stand-ins for the two so a card can set them in bold wherever a
  language puts them. `title(for:)` and both `sentence` forms answer `nil` for a kind that is no booking notice
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.title]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.sentence]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.personName]`.
- A booking notice is named by the event its conversation row tells (2026-12-12, Phase 3). `bookingEvent` is
  `.approved`, `.declined` and `.cancelled` for the three answers of 2026-12-07, `.timeProposed`, `.timeAccepted`,
  `.timeDeclined` and `.notes` for the four new kinds, and `nil` for a request and a reminder (no update's row
  tells them), for every kind that is no booking's and for `.unknown`. Until 2026-12-13 no kind answered
  `.timeWithdrawn`: a withdrawal had no inbox item. Since that date `.bookingTimeWithdrawn` answers
  `.timeWithdrawn`, `.bookingExpired` answers `.expired` and `.bookingWithdrawn` answers `.withdrawn`
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:InboxItemKind.bookingEvent]`.
- The copy of the four kinds of 2026-12-12 (Phase 3) is `AppBranding.Coaches.BookingUpdate`'s
  (`lily/Config/AppBranding+BookingUpdates.swift`), which the conversation's cards read too. `title(for:)`: "New
  time proposed", "New time confirmed", "New time declined", "Session notes". `sentence(for:)` hands the four to
  `changeSentence(for:person:offer:)`: a proposal names whoever proposed ("Piotr proposes a new time for Private
  lesson"), an acceptance whoever accepted ("Marta Kowalska accepts the new time for Private lesson"), a
  declination the other side of the session ("Private lesson with Marta Kowalska keeps its time"), the notes the
  coach ("Marta Kowalska leaves notes on Private lesson"). `personName(for:)` is `counterpartName` for the three
  about a new time (a proposal goes to the side that answers and its answer to the side that proposed, so the
  other side is whoever acted) and `coachName` for the notes. `changeSentence` answers `nil` for any other kind.
  The payload has no field for the notes' text: a `booking_notes` item carries the booking's own fields alone
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.changeSentence]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.sentence]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.personName]`.
- The copy of the three booking kinds of 2026-12-13 is `AppBranding.Coaches.BookingUpdate`'s too. `title(for:)`,
  through `kind.bookingEvent?.title`: "Request expired", "New time withdrawn", "Request withdrawn".
  `changeSentence(for:person:offer:)`: a lapse is worded by the side the notice was written for and blames
  nobody, `requestExpired(of:offer:)` ("Piotr's request for Lesson was not answered in time") when
  `recipientRole == .coach` and `yourRequestExpired(to:offer:)` ("Your request to Marta Kowalska for Private
  lesson was not answered in time") for everyone else, a side this build cannot name included; a time taken back
  reads as one turned down, `keepsItsTime(offer:with:)` ("Private lesson with Piotr keeps its time"); a request
  taken back names who took it back, `requestWithdrawn(by:offer:)` ("Piotr withdraws the request for Lesson"),
  and never speaks of a cancellation, since no session was called off. `personName(for:)` is `bookerName` for
  `.bookingWithdrawn` (whoever acted) and `counterpartName` for `.bookingExpired` and `.bookingTimeWithdrawn`:
  a notice of something nobody did names the other side of the session. `shownStart(for:)` is `startsAt` for
  all three, the time that was asked for or the time the session keeps, and none sets two times
  (`replacedTimeLine(for:format:)` is `nil`), though a time taken back may carry `proposedStartsAt`
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.changeSentence]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.shownStart]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.personName]`.
- The venue of a booking notice is optional (2026-12-13). `locationName` is decoded and encoded only where the
  notice names it (omitted, never `null`), and `venueName` is its trimmed, non-blank form: a notice about a
  session whose coach named no venue decodes and says no place
  (`SessionVenueTests.aNoticeNamesTheVenueOnlyWhereThereIsOne`,
  `CoachVenueCodingTests.aNoticeAndARowWithoutAVenueDecodeAndSayNoPlace`). A build of `6674ffa` or older
  requires the key and cannot decode such a notice: the round's roll-out order puts the new app on every phone
  before a coach is saved without a venue (`docs/notes/coaches.md`, 2026-12-13)
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.locationName]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.venueName]`.
- `proposedStartsAt` is optional and omitted when absent (2026-12-12, Phase 3): the three notices about a new time
  carry it (since 2026-12-13 a time taken back may carry it too), the notes and the five kinds of 2026-12-07 do not, and a notice without it reads as before. `startsAt`
  is the session's start as the event left it, so an acceptance may arrive with `startsAt` already at the proposed
  start (the booking has moved by then) or with the old start beside `proposedStartsAt`; both read the same
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.proposedStartsAt]`.
- `side(of:)` (2026-12-12, Phase 3) reads the reader's side off the notice's two parties, never off its kind: a
  new time is proposed and answered by either side. It is `.coach` when `coachId` is the user's id (asked first),
  `.booker` when `bookerId` is, and `recipientRole` when neither party is theirs (a mock's notice names the caller
  by a marker) or when there is no user id (a guest)
  `[lily/Features/Inbox/Models/BookingNoticePayload.swift:BookingNoticePayload.side]`.
- Which time a notice shows (2026-12-12, Phase 3). `shownStart(for:)` is `proposedStartsAt ?? startsAt` on a new
  time proposed or accepted and `startsAt` on every other kind, a declined proposal included (the time the session
  keeps). `sessionLine(for:now:format:)` is the day and hours from that start for the session's `length`, through
  `SessionTimeFormat.session(from:to:relativeTo:)` ("Tomorrow, 18:00 – 19:00"); `now` is a parameter, and the
  format carries the locale and the calendar. The day is named as an agenda names it, relative to `now`, except on
  a `booking_time_proposed` that carries `proposedStartsAt`: there the date is spelled (`relativeTo: nil`),
  because `replacedTimeLine(for:format:)` stands under it and the card's two lines name their days the same way.
  `replacedTimeLine` answers "Instead of Sat 19 Dec, 12:00 – 13:00"
  (`AppBranding.Coaches.SessionProposals.insteadOf` over the session's own `startsAt` to `endsAt`, the date
  spelled, never "Tomorrow") on that notice alone and `nil` on every other: an accepted or a declined proposal, a
  proposal that names no time, the notes. Until 2026-12-12 the line was `sessionLine(now:format:)` in
  `BookingNoticePayload.swift` and always showed the session's own start
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.shownStart]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.sessionLine]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.replacedTimeLine]`,
  `[lily/Features/Inbox/Models/BookingNoticePayload+SessionChanges.swift:BookingNoticePayload.setsTwoTimes]`.
- A pack's notice is judged by its pack (2026-12-12, Phase 4). The four pack kinds (five since 2026-12-13, with
  `pack_cancelled`) are of the coaches feature
  as the booking kinds are: each is visible iff the build carries coaches and the item carries `pack`; a pack
  kind that came with a `booking` in place of its `pack` draws nothing, as a booking kind with a `pack` and no
  `booking` draws nothing (`carriesItsCoachingPayload`: `pack != nil` when `kind.packEvent` is set, `booking !=
  nil` otherwise). A pack kind a newer backend names (`pack_expired`) becomes `.unknown(name)` with its `pack`
  kept, is not visible, has no caption and no title, and goes back out under its name
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.isVisible]`,
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItemKind]`.
- Only the three ids of a pack's payload are required (2026-12-12, Phase 4): an item whose `pack` is
  `{packId, coachId, bookerId}` alone decodes, is visible and encodes those three keys and no other (every
  optional is left off when absent, never written as `null`). `recipientRole` and `closedBy` are `BookingRole`,
  a `WireNamedKind`: a side a newer backend names decodes as `.unknown(name)`
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload]`.
- The reader's side of a pack (2026-12-12, Phase 4): `side(of:)` is the side the notice was written for
  whenever `recipientRole` is one this build knows, whoever `userID` is; where the notice names none, or one
  this build cannot name, it is `.coach` exactly when `userID` is not `nil` and equals `coachId`, and `.booker`
  for everyone else (the booker, a stranger, no id): the pane everyone has. A booking's notice reads the other
  way round, the caller's id against its two parties first and `recipientRole` second
  (`BookingNoticePayload.side(of:)`, above)
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.side]`.
- A pack's notice is named by the event its conversation row tells (2026-12-12, Phase 4): `packEvent` is set
  for the four pack kinds and no other (since 2026-12-13 for `.packCancelled` as well, which answers
  `.cancelled`: its caption is `PackEvent.cancelled.title`, "Request withdrawn", its sentence
  `AppBranding.Coaches.PackUpdate.withdrawn(by:offer:)`, "Piotr withdraws the request for the Lesson pack", and
  the name it puts in the person's place the booker's, `bookerName`; until then a request taken back had a row
  and no notice, and `sentence` answered `nil` for it), and no kind has both a `packEvent` and a `bookingEvent`; the switch is
  exhaustive over `InboxItemKind`, so a kind added later does not compile until it is placed. `title(for:)` is
  `PackEvent.title` of that event ("Pack requested", "Pack confirmed", "Pack declined", "Pack closed";
  `AppBranding.Coaches.PackUpdate`, `lily/Config/AppBranding+PackUpdates.swift`) and `nil` for a kind that is
  no pack's; `BookingNoticePayload.title(for:)`, `sentence(for:person:offer:)` and `personName(for:)` list the
  four pack kinds with the kinds they do not speak for (`nil`, and the counterpart's name in `personName`)
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:InboxItemKind.packEvent]`,
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.title]`.
- Whom a pack's sentence names (2026-12-12, Phase 4): `personName(for:)` is `bookerName` on a request,
  `coachName` on an approval and on a decline, `closerName` on a close, and `nil` for any other kind.
  `closerName` is `coachName` or `bookerName` by `closedBy` and, where the notice does not say who closed (or
  names a side this build does not know), `counterpartName`, since a close is told to the side that did not
  close. `counterpartName` is `bookerName` for a notice written for the coach, `coachName` for one written for
  the booker, and `nil` where `recipientRole` is absent or unknown
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.personName]`,
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.closerName]`,
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.counterpartName]`.
- A pack's sentence is the notice's own (since 2026-12-13; 2026-12-12, Phase 4, as the conversation's):
  `sentence(for:person:offer:)` switches on `kind.packEvent` over `AppBranding.Coaches.PackUpdate`:
  `requested(by:offer:)` ("Piotr asks for the Lesson pack"), `approved(by:offer:)` ("Marta Kowalska confirms
  the Private lesson pack"), `declined(by:offer:)` ("… declines the … pack") and `closed(by:offer:)` ("…
  closes the … pack"), and `nil` for a withdrawal, an unknown event and a kind that is no pack's. The
  sentence is worded as a session's notice words its own, the offer's name before the word "pack", never "a
  pack of" it: an offer's name is no count. Until 2026-12-13 it was
  `PackRef(packId:event:).updateSentence(isOwn: false, person:offer:)`, the line the conversation's card had
  for the side that did not act ("Piotr asks for a pack of Lesson", "… confirms the pack of …"); that
  function is gone with the card's sentence ([`../../Chat/Models/EGM.md`](../../Chat/Models/EGM.md)). The
  stand-ins it is handed stay whole, so a card can set the person and the offer in bold wherever a language
  puts them. `sentence(for:)` fills in `personName(for:)` and `offerName`, each trimmed, and is `nil` when
  either is absent or blank, as it is for a kind that is no pack's. `termsLine` is, since 2026-12-13,
  `OfferPack.termsLine(sessions:price:)` ([`../../Coaches/Models/EGM.md`](../../Coaches/Models/EGM.md)): "5
  sessions for €210" where the notice names the size and the price, "5 sessions" or the price alone where it
  names one, and `nil` with neither (until then `AppBranding.Coaches.PackUpdate.terms(sessions:price:)`, the
  two joined as a caption). `InboxItem.caption` for a pack kind is the sentence, else `title(for:)`, and
  `nil` without the payload
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.sentence]`,
  `[lily/Features/Inbox/Models/PackNoticePayload.swift:PackNoticePayload.termsLine]`,
  `[lily/Features/Inbox/Models/InboxItem+Caption.swift:InboxItem.caption]`.
- `responding(_:at:)` carries `pack` over unchanged, as it carries `booking` (2026-12-12, Phase 4)
  `[lily/Features/Inbox/Models/InboxItem.swift:InboxItem.responding]`.
- Every type is `nonisolated`, `Sendable` and `let`-only; `InboxReadPayload` is encode-only
  `[lily/Features/Inbox/Models/InboxPage.swift:InboxReadPayload]`.

- **2026-12-26.** `inviteSender` is the inviter of a group, tournament or event invite and `nil` for every other
  item. `counterpartUserID` is what the backend judges a block by: a booking's or a pack's other side (the
  booker for a notice written for the coach, else the coach), else the invite's sender, `nil` for what the app
  wrote [`lily/Features/Inbox/Models/InviteSender.swift:InboxItem.counterpartUserID`].

## Side Effects

- None: pure value types and formatting.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxItemCodingTests.swift`, `InboxTimeCaptionTests.swift`,
  `DeletionNoticeTests.swift`). Since 2026-12-27 `InboxTimeCaptionTests` reads in a language of its own
  (`AppLocale.scoped`) over a calendar that speaks another: `theWholeLineIsInTheAppsLanguage`,
  `aCardOnTheSystemsCalendarIsWordedInTheAppsLanguage`.
- The booking notices (2026-12-07): `lilyTests/Coaches/BookingNoticeTests.swift`, suite `BookingNoticeTests`, over
  Laurel's five items in `lilyTests/Support/CoachNoticeSamples.swift`.
  `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame` (each kind decodes key for key, is visible, has no
  `inviteAnswer` and encodes the same `booking` object), `eachNoticeIsWrittenForOneSide` (`recipientRole`,
  `cancelledBy` only on a cancellation, a side a newer backend names decoding as `.unknown`),
  `theCardSaysWhoAndWhat` (the title, the sentence and `caption` per kind and per side, `nil` for another kind),
  `theSentenceTakesStandInsForItsBoldRuns`, `theSessionsDayAndHoursFollowTheClock` (an approval's line through
  `sessionLine(for:now:format:)` since 2026-12-12),
  `aNoticeWithoutItsBookingAndAnUnknownKindStayHidden` (a known kind without its payload is neither visible nor
  captioned; `InboxItemKind.known.count == 20` since 2026-12-12, Phase 4; `== 16` after Phase 3 of the same
  day, `== 12` until then).
- The four notices about a session's change (2026-12-12, Phase 3):
  `lilyTests/Coaches/BookingSessionChangeNoticeTests.swift`, suite `BookingSessionChangeNoticeTests`, over
  Laurel's four items in `lilyTests/Support/CoachNoticeSamples.swift` (`inboxBookingTimeProposed`,
  `inboxBookingTimeAccepted`, `inboxBookingTimeDeclined`, `inboxBookingNotes`).
  `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame` (each kind decodes key for key, is visible, hidden with
  `coaches: false`, has no `inviteAnswer` and encodes the same `booking` object; the four wire names are the last
  four of `known` before the packs' since 2026-12-12, Phase 4 (the last four until then), and each reads back
  as its kind), `eachNoticeSaysWhatWasProposedAndWhomItIsFor`
  (`proposedStartsAt` and `recipientRole` per kind; none on the notes or on an approval),
  `theCardSaysWhoAndWhat` (the title, the sentence and `caption` per kind, the proposal and the acceptance read
  from either side, the stand-ins, `personName(for:)`, `changeSentence` answering `nil` for an approval),
  `aNoticeIsNamedByTheEventItsRowTells` (`bookingEvent` over every known kind and an unknown one; the captions
  an approval and a request had), `eachNoticeShowsTheTimeItIsAbout` (`shownStart`, `sessionLine` and
  `replacedTimeLine` per kind, a proposal that names no time), `aKindThisBuildCannotNameIsStillTolerated`
  (`booking_pack_approved` with a `booking` payload stays hidden and goes back out under its name; a known kind
  without its payload draws nothing), and `side(of:)` at the foot of `aTapOpensTheSessionOnTheReadersOwnSide`
  (no id, the booker's id, a stranger's id).
- The day a notice names (2026-12-12, Phase 3): `lilyTests/Coaches/BookingSessionChangeNoticeTimeTests.swift`,
  suite `BookingSessionChangeNoticeTimeTests`: `aProposalsNoticeNamesBothItsDaysByTheDate` (the proposal's two
  lines spell their dates, with neither "Tomorrow" nor "Today"; a proposal that names no time and an acceptance
  say the day as an agenda does) and `aNewTimeAcceptedIsReadOffTheSessionThatMoved` (the sample
  `inboxBookingTimeAcceptedMoved`, whose `startsAt` is the proposed start already: the same line as the sample
  that keeps the old start, no replaced line, and the `booking` object goes back out as it came).
- The coaches flag: `lilyTests/Coaches/CoachesFlagTests.swift`, `CoachesFlagTests.theInboxHidesEveryBookingNotice`
  (each of Laurel's five items of 2026-12-07 is visible with `coaches: true` and hidden with `coaches: false`; the
  four of 2026-12-12 are checked the same way in
  `BookingSessionChangeNoticeTests.everyKindDecodesLaurelsItemAndGoesBackOutAsItCame`).
- The four notices about a pack (2026-12-12, Phase 4): `lilyTests/Inbox/PackNoticeTests.swift`, suite
  `PackNoticeTests`, over Laurel's items in `lilyTests/Support/PackUpdateSamples.swift` (`inboxPackRequested`,
  `inboxPackApproved`, `inboxPackDeclined`, `inboxPackClosed`, and `inboxPackBare`, an approval with the three
  ids alone). `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame` (each kind decodes key for key, is visible,
  hidden with `coaches: false`, has no `inviteAnswer` and no `booking`, and encodes the same `pack` object; the
  four wire names are the last four of `known`, `known.count == 20`, and each reads back as its kind),
  `aNoticeIsReadWithAndWithoutTheSideItWasWrittenFor` (`recipientRole` and `closedBy` per kind; `side(of:)`
  with a side sent, with none and with one a newer backend names; the bare item's three keys going back out),
  `theCardSaysWhoAndWhat` (per kind the title, the sentence word for word ("Piotr asks for the Private lesson
  pack", "Marta Kowalska confirms the Private lesson pack", "… declines …", "Piotr closes …"), that it
  begins with whoever acted and holds no "pack of", `caption` and `termsLine` ("5 sessions for" the price on
  one line); that no kind is a withdrawal's; a close that does not say who closed; the stand-ins; until
  2026-12-13 it pinned that the sentence equalled the conversation's line for the side that did not act;
  `personName(for:)` and `title(for:)` answering `nil` for a kind that is no pack's),
  `aNoticeThatNamesNobodyReadsAsItsCaption` (the bare item is visible and captioned "Pack confirmed", with no
  sentence, no terms and no counterpart), `aNoticeIsNamedByTheEventItsRowTells` (`packEvent` over every known
  kind and an unknown one, never beside a `bookingEvent`; `BookingNoticePayload.title(for: .packApproved)` is
  `nil`) and `aKindThisBuildCannotNameIsStillTolerated` (`pack_expired` keeps its `pack`, stays hidden and goes
  back out under its name; a pack kind without its payload, or with a booking in its place, draws nothing;
  `InboxTimeline.rows` over the three and the four known ones is a day chip and four cards). The rest of that
  suite pins the view model ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Not pinned: `responding(_:at:)`
  carrying `pack` over. Nothing here was run after the review's fixes of the evening of 2026-12-12: no
  simulator could be reached (`docs/notes/build-test-and-simulator.md`, same date); the tree compiles for all
  three targets and lints, and the unit and UI numbers are owed.
- Not walked: every expected sentence and time line above is English (`en_GB` for the times); no test reads the
  four kinds' sentences or time lines in another language (`lilyTests/Localization/LocalizedCatalogTests.swift`,
  `everyLanguageShipsAFolderAndEveryKey`, checks only that each language ships every key).
- The four kinds of 2026-12-13, under `./scripts/ci.sh unit`. `lilyTests/Inbox/UntoldChangeNoticeTests.swift`,
  suite `UntoldChangeNoticeTests`, over the samples of `lilyTests/Support/UntoldChangeSamples.swift`
  (`inboxBookingExpired`, `inboxBookingExpiredToCoach`, `inboxBookingExpiredWithoutVenue`,
  `inboxBookingTimeWithdrawn`, `inboxPackCancelled`; hand-written to the wire the backend's brief fixes):
  `eachKindDecodesLaurelsItemAndGoesBackOutAsItCame`, `eachKindIsReadWithoutItsOptionalKeys`,
  `aLapseIsWordedForEachSideAndBlamesNobody`, `aTimeTakenBackSaysTheSessionKeepsItsTime`,
  `aPackRequestTakenBackNamesWhoTookItBack`, `eachKindIsNamedByTheEventItsRowTells` and
  `aKindThisBuildCannotNameIsStillTolerated`. `lilyTests/Inbox/BookingWithdrawnNoticeTests.swift`, suite
  `BookingWithdrawnNoticeTests`, over `lilyTests/Support/WithdrawnRequestSamples.swift`:
  `theKindDecodesLaurelsItemAndGoesBackOutAsItCame`, `theNoticeIsReadWithoutTheSide`,
  `theCoachReadsAWithdrawalAndNoCancellation`, `theKindIsNamedByTheEventItsRowTells` and
  `aKindThisBuildCannotNameIsStillTolerated`. Re-pinned, not dropped: `PackNoticeTests`
  (`lilyTests/Inbox/PackNoticeTests.swift`) and `BookingNoticeTests` (`lilyTests/Coaches/BookingNoticeTests.swift`)
  now count twenty-four known kinds, `BookingSessionChangeNoticeTests`
  (`lilyTests/Coaches/BookingSessionChangeNoticeTests.swift`) finds its four before the last eight, and
  `PackNoticeTests` expects `InboxItemKind.packCancelled.packEvent == .cancelled` where it pinned that no kind
  answered it. The optional venue: `SessionVenueTests.aNoticeNamesTheVenueOnlyWhereThereIsOne` and
  `CoachVenueCodingTests.aNoticeAndARowWithoutAVenueDecodeAndSayNoPlace` (`lilyTests/Coaches/`). Not pinned: the
  sentences of the four kinds in another language. No run of these is recorded here.

- **2026-12-26**: `lilyTests/Inbox/InboxViewModelModerationTests.swift` (`InboxItemSenderTests`:
  `everyInviteNamesItsSenderAndNothingElseDoes`, `theCounterpartIsTheSenderOrTheBookingsOtherSide`).
