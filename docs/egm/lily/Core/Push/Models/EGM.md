# Push Models

Source: `lily/Core/Push/Models/`

## Overview

The wire and state values of push notifications: the device registration body and answers, what this device last told
the backend, the permission and registration-error enums, the APNs environment, the push kinds a device may mute
(five since 2026-12-07, when slice Y5 of the coaches plan added the two about bookings), and the reader of a tapped
notification's payload. Every type is `nonisolated` and `Sendable`; none performs I/O.

Phase 3 of the coaches round (2026-12-12) added no push kind and no payload key: the pushes of a new time
proposed, accepted or declined and of a session's notes go out under the existing `booking_update`. In this
directory only the doc comment of `NotificationKind.bookingUpdate` changed, to name them.

Phase 4 of the round (2026-12-12, session packs) added no push kind either, and one payload key the reader
knows: what becomes of a pack of sessions (asked for, approved, declined, closed) goes out under
`booking_update` too, with `packId` where a booking's push has `bookingId`, and no `bookingId`. `PushTap` gained
`.pack(id:role:)`, and `PushPayload.tap(from:coaches:)` no longer needs a `bookingId` under the two booking
kinds: it reads the side first and then the booking or, failing that, the pack. The key is
`AppConfig.Push.Payload.packID` (`lily/Config/AppConfig+PackNotices.swift`). The record is
`docs/notes/inbox-people-and-push.md`, 2026-12-12.

The corrections of 2026-12-13 added no push kind and no payload key either. The backend now tells both sides of
four changes it told nobody of before (a request that reached its start unanswered, a request taken back while
it waited, a proposed time taken back, a pack request taken back), and their pushes go out under
`booking_update` with the keys a booking's or a pack's push already has. In this directory only the doc comment
of `NotificationKind.bookingUpdate` changed, to name them. The record is `docs/notes/inbox-people-and-push.md`,
2026-12-13.

## Interface

- `nonisolated struct DeviceRegistrationPayload: Encodable, Equatable, Sendable`: `token`, `platform`,
  `environment: PushEnvironment`, `appVersion`, `locale` (all `String` but the environment) and
  `mutedKinds: [String]` (sorted, empty when everything may come, 2026-11-26); the body of
  `PUT /api/me/devices` per its doc comment [`lily/Core/Push/Models/DeviceRegistration.swift:DeviceRegistrationPayload`].
- `nonisolated struct DeviceRegistration: Decodable, Equatable, Sendable`: `token`, `environment: PushEnvironment`,
  `registeredAt: Date` [`lily/Core/Push/Models/DeviceRegistration.swift:DeviceRegistration`].
- `nonisolated struct DeviceRemoval: Decodable, Equatable, Sendable`: `token`, `removed: Bool`
  [`lily/Core/Push/Models/DeviceRegistration.swift:DeviceRemoval`].
- `nonisolated struct LastDeviceRegistration: Codable, Equatable, Sendable`: `token`, `userID`, `locale: String?`,
  `mutedKinds: [String]?` (2026-11-26), `registeredAt: Date`;
  `func isCurrent(for payload: DeviceRegistrationPayload, userID:now:within interval: TimeInterval) -> Bool`
  [`lily/Core/Push/Models/DeviceRegistration.swift:LastDeviceRegistration`].
- `nonisolated enum NotificationKind: String, CaseIterable, Sendable` (2026-11-26): `.eventReminder`,
  `.matchReminder`, `.eventCancelled` and, since 2026-12-07 (slice Y5), `.bookingUpdate` (`booking_update`: a
  session was asked for, confirmed, declined or cancelled; since 2026-12-12, Phase 3, anything that happens to a
  session but its reminder, so also a new time proposed or answered and notes written: the case and its raw
  value are as they were, its doc comment names the new events; since Phase 4 of the same day what becomes of
  a pack of sessions goes out under it too, again a change of the doc comment alone; since 2026-12-13 the doc
  comment also names a request taken back or left unanswered at its start, a new time taken back and a pack
  request taken back) and `.bookingReminder`
  (`booking_reminder`: an hour
  before a confirmed session, to the coach and to the person who booked); `wireName` = the raw value, Laurel's
  payload kinds; `static var offered: [NotificationKind]` (the kinds Settings offers a switch for) and
  `var isAboutBookings: Bool` (2026-12-07)
  [`lily/Core/Push/Models/NotificationKind.swift:NotificationKind`,
  `lily/Core/Push/Models/NotificationKind.swift:NotificationKind.offered`,
  `lily/Core/Push/Models/NotificationKind.swift:NotificationKind.isAboutBookings`].
- `nonisolated enum PushAuthorization: Sendable`: `.notDetermined`, `.denied`, `.authorized`
  [`lily/Core/Push/Models/PushAuthorization.swift:PushAuthorization`].
- `nonisolated enum PushRegistrationError: Error, Equatable, Sendable`: `.refused(String)`, `.timedOut`
  [`lily/Core/Push/Models/PushAuthorization.swift:PushRegistrationError`].
- `nonisolated enum PushEnvironment: String, Codable, Sendable`: `.sandbox`, `.production`; `static var current`;
  `static func forBuild(_ configuration: AppConfig.Build.Configuration) -> PushEnvironment`
  [`lily/Core/Push/Models/PushEnvironment.swift:PushEnvironment`].
- `nonisolated enum PushTap: Hashable, Sendable`: `.event(id: String)`, `.match(tournamentID: String, matchID: String)`
  and, since 2026-12-07 (slice Y5), `.booking(id: String, role: BookingRole)` (a notice or a reminder about a
  booking; `BookingRole` is `lily/Features/Coaches/Models/Booking.swift:BookingRole`) and, since 2026-12-12
  (Phase 4), `.pack(id: String, role: BookingRole)` (a notice about a pack of sessions: the pane the pack stands
  on, Coaching for its coach, My sessions for the person who asked);
  `var logName: String` (ids only: `event <id>`, `match <id> of tournament <id>`, `booking <id> as the <role's wire
  name>`, `pack <id> as the <role's wire name>`) [`lily/Core/Push/Models/PushPayload.swift:PushTap`,
  `lily/Core/Push/Models/PushPayload.swift:PushTap.logName`].
- `nonisolated enum PushPayload`:
  `static func tap(from userInfo: [AnyHashable: Any], coaches: Bool = AppConfig.FeatureFlags.coaches) -> PushTap?`
  (`coaches` since 2026-12-07: whether this build carries the coaches feature; the one caller,
  `LilyAppDelegate`, passes nothing) [`lily/Core/Push/Models/PushPayload.swift:PushPayload`,
  `lily/Core/Push/Models/PushPayload.swift:PushPayload.tap(from:coaches:)`].
- `nonisolated struct OwedDeviceRemoval: Codable, Equatable, Sendable` (2026-12-25): `token` (lower case),
  `account` (`String.sha256Hex` of the user id the device is registered under, never the id), `since`;
  `init(token:userID:since:)`, `static func account(of userID: String) -> String`, `func isOwed(by userID: String) -> Bool`,
  `func isSameDebt(as other: OwedDeviceRemoval) -> Bool` (the same token and account, whenever each came to be
  owed) [`lily/Core/Push/Models/DeviceRegistration.swift:OwedDeviceRemoval`].

## Invariants

- `LastDeviceRegistration.isCurrent` is true only when the stored `token`, `locale` and mutes equal the payload's,
  `userID` equals the argument and `now - registeredAt < interval`; `locale` and `mutedKinds` are optional because
  rows stored by older builds lack them — a `nil` locale never compares equal to a current one, while `nil` mutes
  read as none (2026-11-26)
  [`DeviceRegistration.swift:LastDeviceRegistration.isCurrent(for:userID:now:within:)`].
- `PushEnvironment.forBuild` is `.production` for `.release` alone and `.sandbox` for `.debug` and `.staging` (every
  build run from Xcode is development-signed and holds a sandbox token); `current` is
  `forBuild(AppConfig.Build.configuration)` [`PushEnvironment.swift:PushEnvironment.forBuild(_:)`].
- `PushPayload.tap(from:coaches:)` reads `AppConfig.Push.Payload.kind`; `eventReminder` needs `AppConfig.Push.Payload.eventID`,
  `matchReminder` needs both `tournamentID` and `matchID`; an empty string counts as missing; any other kind or a
  missing id answers `nil`. Only strings are read, so the result can cross to the main actor
  [`PushPayload.swift:PushPayload.tap(from:coaches:)`, `PushPayload.swift:PushPayload.value(_:_:)`].
- Since 2026-12-07 (slice Y5) the kinds `bookingUpdate` and `bookingReminder` (`AppConfig.Push.Payload`, the same
  strings as the two mute names) both need `bookingID` (`bookingId`) and `recipientRole` (`recipientRole`)
  (superseded 2026-12-12, Phase 4: `recipientRole` is still needed, `bookingId` no longer is; a payload without
  one that names a `packId` is a pack's tap, see the Phase 4 bullet below) and
  answer `.booking(id:role:)` with the role read through `BookingRole(wireName:)`: `booker`, `coach`, or
  `.unknown(name)` for a role a newer backend sends, which is still a tap (where it leads is the opener's rule,
  [`../../../Features/Coaches/Services/EGM.md`](../../../Features/Coaches/Services/EGM.md)). A payload missing the
  id or the role, or carrying an empty one, answers `nil` (since 2026-12-12, Phase 4, unless it names a pack).
  The payload has no `inboxItemId`: the booking's id and
  the side it was addressed to are all the app reads
  [`PushPayload.swift:PushPayload.tap(from:coaches:)`, `lily/Config/AppConfig+Push.swift:Payload`].
- With `coaches` false both booking kinds answer `nil` whatever they carry (2026-12-07): the pane the tap leads
  to is not in that build, so no `.booking` tap (and, since 2026-12-12, Phase 4, no `.pack` tap) is ever made
  there; `eventReminder` and `matchReminder` are read
  as before [`PushPayload.swift:PushPayload.tap(from:coaches:)`].
- `NotificationKind.offered` is `allCases` without the two booking kinds unless `AppConfig.FeatureFlags.coaches`
  is on, so Settings shows no switch for a feature the build does not carry; `isAboutBookings` is true for
  `.bookingUpdate` and `.bookingReminder` alone. The mute itself is not filtered: a kind muted earlier stays in
  `NotificationPreferences.mutedKinds` and in the registration payload whatever the flag says
  [`NotificationKind.swift:NotificationKind.offered`, `NotificationKind.swift:NotificationKind.isAboutBookings`].
- The pushes of Phase 3 are booking updates (2026-12-12): a new time proposed, accepted or declined and a
  session's notes arrive with the kind `booking_update` and the same `bookingId` and `recipientRole` beside
  `aps`, so `tap(from:coaches:)`, unchanged, answers `.booking(id:role:)` for them, the tap goes where every
  booking notification goes, and the one switch of `.bookingUpdate` mutes them (its caption in Settings names
  them since 2026-12-12, `lily/Config/AppBranding+Notifications.swift:caption`). `NotificationKind` keeps its five
  cases. The role of the tap is the payload's `recipientRole`: the payload names no parties, so the reader's side
  is not worked out here as the inbox's card works it out since 2026-12-12
  (`lily/Features/Inbox/Models/BookingNoticePayload.swift:side`)
  [`NotificationKind.swift:NotificationKind`, `PushPayload.swift:PushPayload.tap(from:coaches:)`].
- A pack's push names a pack and no booking (2026-12-12, Phase 4). Laurel sends `{kind, packId, coachId,
  recipientRole}` beside `aps`, with the kind `booking_update`. Under either booking kind
  `tap(from:coaches:)` now reads, in this order: `coaches` (false answers `nil`); `recipientRole`, without which
  nothing opens, read through `BookingRole(wireName:)`, so a side a newer backend names is still a tap, as
  `.unknown(name)`; `bookingId`, which makes the tap `.booking(id:role:)` as before; and only without one
  `packId` (`AppConfig.Push.Payload.packID`), which makes it `.pack(id:role:)`. So a payload that names both a
  booking and a pack is the booking's; one that names neither, or whose id is an empty string, answers `nil`;
  `coachId` and the alert are not read: three keys make a pack's tap. A kind this build does not know
  (`pack_reminder`) still answers `nil`. The code reads the two booking kinds in one `case`, so a
  `booking_reminder` that named a pack and no booking would be a pack's tap as well; Laurel sends none. Where
  the tap leads is the opener's rule: the pane of that side, not a page
  ([`../EGM.md`](../EGM.md), [`../../../Features/Coaches/Services/EGM.md`](../../../Features/Coaches/Services/EGM.md))
  [`PushPayload.swift:PushPayload.tap(from:coaches:)`, `lily/Config/AppConfig+PackNotices.swift:packID`].
- An older build and a pack's push (2026-12-12, Phase 4): a build from before this phase needs `bookingId`
  under `booking_update`, finds none, and takes no tap from the payload, so the notification opens the app and
  nothing more. The kind was kept on purpose: `booking_update` is the one name a device mutes a session's
  updates and a pack's by, so `NotificationKind` keeps its five cases, `.bookingUpdate`'s switch in Settings
  mutes both, and its caption names packs since this phase ("Session and pack requests and their answers,
  cancellations, new times and notes", `lily/Config/AppBranding+Notifications.swift:caption`; the title,
  "Coaching updates", was left, and its six translations still speak of sessions only: a recorded gap)
  [`NotificationKind.swift:NotificationKind`, `PushPayload.swift:PushPayload.tap(from:coaches:)`].
- The pushes of the corrections of 2026-12-13 are coaching updates: a request that lapsed, a request taken back
  and a proposed time taken back arrive with the kind `booking_update`, a `bookingId` and a `recipientRole`
  beside `aps`, a pack request taken back with a `packId` and a `recipientRole`, so `tap(from:coaches:)`,
  unchanged, answers `.booking(id:role:)` or `.pack(id:role:)` for them and `nil` in a build without the coaches
  feature; the one switch of `.bookingUpdate` mutes them, and `NotificationKind` keeps its five cases. The
  switch's caption in Settings was not reworded for them (`lily/Config/AppBranding+Notifications.swift:caption`
  is unchanged by this round)
  [`NotificationKind.swift:NotificationKind`, `PushPayload.swift:PushPayload.tap(from:coaches:)`].
- `PushRegistrationError.refused` is `didFailToRegisterForRemoteNotifications`; `.timedOut` means neither callback came
  within `AppConfig.Push.tokenTimeout` [`PushAuthorization.swift:PushRegistrationError`].

## Side Effects

- None (pure values).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Push`)
- The booking kinds and tap (2026-12-07): `lilyTests/Push/BookingPushTests.swift`:
  `BookingPushTests.laurelsPayloadsRouteByTheRecipientsRole` (Laurel's five sample payloads of
  `lilyTests/Support/CoachNoticeSamples.swift` become `.booking` with the recipient's role, and the log name),
  `BookingPushTests.aBookingPayloadMissingAnIdOrARoleOpensNothing` (a missing or empty id, a missing role, and an
  unknown role kept as `.unknown`), `BookingPushTests.theTwoKindsAreMutedByTheirWireNames` (the two wire names,
  `offered == allCases` with five cases while the flag is on, `isAboutBookings`, the mutes stored and registered).
- The pushes of a new time and of the notes (2026-12-12, Phase 3):
  `lilyTests/Coaches/BookingSessionChangeNoticeTests.swift`,
  `BookingSessionChangeNoticeTests.theirPushesRouteAsEveryBookingUpdate` (the samples `pushBookingTimeProposed`
  and `pushBookingNotes` of `lilyTests/Support/CoachNoticeSamples.swift` become `.booking` with the booker's
  role, and their `kind` is `NotificationKind.bookingUpdate.wireName`). The switch's caption, which is the Config
  contract's: `lilyTests/Coaches/BookingSessionChangeNoticeTimeTests.swift`,
  `BookingSessionChangeNoticeTimeTests.theSwitchThatMutesThemNamesThem`.
  `BookingPushTests.theTwoKindsAreMutedByTheirWireNames` still counts five cases. Not walked: there is no sample
  push of a new time accepted or declined, and neither of the two samples is addressed to a coach.
- A pack's push (2026-12-12, Phase 4): `lilyTests/Push/PackPushTests.swift`, suite `PackPushTests`, over the
  samples `pushPackRequested` and `pushPackApproved` of `lilyTests/Support/PackUpdateSamples.swift`.
  `laurelsPayloadsRouteByTheRecipientsRole` (the request becomes `.pack` as the coach, the approval `.pack` as
  the booker; the log name; `nil` with `coaches: false`), `theTapIsReadFromLaurelsKindPackAndSide` (the
  sample's `kind` is `NotificationKind.bookingUpdate`'s raw value, which is among `offered`; without the kind,
  the `packId` or the `recipientRole` nothing opens; without `coachId` and `aps` the three keys left still make
  the tap; the kind `pack_reminder` opens nothing; a `bookingId` beside the pack makes it `.booking`) and
  `aPayloadMissingItsSideOrItsSubjectOpensNothing` (no side, no subject, an empty `packId`; a role a newer
  backend names kept as `.unknown`; both ids named is the booking's; Laurel's `pushBookingApproved` reads as
  before). The two tests of that suite that drive the coordinator are in [`../EGM.md`](../EGM.md). Not pinned:
  that the switch's caption names packs (`theSwitchThatMutesThemNamesThem` asks for the older words alone), and
  there is no sample push of a pack declined or closed. `BookingPushTests.theTwoKindsAreMutedByTheirWireNames`
  still counts five cases. Nothing here was run after the review's fixes of the evening of 2026-12-12: no
  simulator could be reached (`docs/notes/build-test-and-simulator.md`, same date); the tree compiles for all
  three targets and lints, and the unit and UI numbers are owed.
- The reader without the feature: `CoachesFlagTests.aBookingNotificationAsksForNothing`
  (`lilyTests/Coaches/CoachesFlagTests.swift`: both booking kinds answer `.booking` with `coaches: true` and `nil`
  with `coaches: false`, and a game reminder is still an `.event` tap).
- The pushes of the corrections of 2026-12-13, under the same command:
  `UntoldChangeNoticeOpeningTests.theirPushesRouteAsEveryCoachingUpdate`
  (`lilyTests/Inbox/UntoldChangeNoticeOpeningTests.swift`, over the samples `pushBookingExpired`,
  `pushBookingTimeWithdrawn` and `pushPackCancelled` of `lilyTests/Support/UntoldChangeSamples.swift`: the first
  becomes `.booking` as the coach, the second `.booking` as the booker, the third `.pack` as the coach; each
  sample's `kind` is `NotificationKind.bookingUpdate.wireName`; each opens nothing with `coaches: false`) and,
  for a request taken back, `BookingWithdrawnNoticeTests.aTapOpensTheSessionForTheCoachAndThePushRoutesAsEveryCoachingUpdate`
  (`lilyTests/Inbox/BookingWithdrawnNoticeTests.swift`, the sample `pushBookingWithdrawn` of
  `lilyTests/Support/WithdrawnRequestSamples.swift`). The samples are hand-written to the wire the backend's
  brief fixes; no run of either suite is recorded here, and no push is ever tapped on a simulator.
- `OwedDeviceRemoval` (2026-12-25) is pinned through the coordinator: `PushSessionEndTests.theMarkNamesNoAccount`
  (the stored JSON holds neither the user id nor the address; `account` is the id's digest) and the suite's
  other tests ([`../EGM.md`](../EGM.md), same date).
