# Push Models

Source: `lily/Core/Push/Models/`

## Overview

The wire and state values of push notifications: the device registration body and answers, what this device last told
the backend, the permission and registration-error enums, the APNs environment, the push kinds a device may mute
(five since 2026-12-07, when slice Y5 of the coaches plan added the two about bookings), and the reader of a tapped
notification's payload. Every type is `nonisolated` and `Sendable`; none performs I/O.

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
  session was asked for, confirmed, declined or cancelled) and `.bookingReminder` (`booking_reminder`: an hour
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
  booking; `BookingRole` is `lily/Features/Coaches/Models/Booking.swift:BookingRole`);
  `var logName: String` (ids only: `event <id>`, `match <id> of tournament <id>`, `booking <id> as the <role's wire
  name>`) [`lily/Core/Push/Models/PushPayload.swift:PushTap`,
  `lily/Core/Push/Models/PushPayload.swift:PushTap.logName`].
- `nonisolated enum PushPayload`:
  `static func tap(from userInfo: [AnyHashable: Any], coaches: Bool = AppConfig.FeatureFlags.coaches) -> PushTap?`
  (`coaches` since 2026-12-07: whether this build carries the coaches feature; the one caller,
  `LilyAppDelegate`, passes nothing) [`lily/Core/Push/Models/PushPayload.swift:PushPayload`,
  `lily/Core/Push/Models/PushPayload.swift:PushPayload.tap(from:coaches:)`].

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
  strings as the two mute names) both need `bookingID` (`bookingId`) and `recipientRole` (`recipientRole`) and
  answer `.booking(id:role:)` with the role read through `BookingRole(wireName:)`: `booker`, `coach`, or
  `.unknown(name)` for a role a newer backend sends, which is still a tap (where it leads is the opener's rule,
  [`../../../Features/Coaches/Services/EGM.md`](../../../Features/Coaches/Services/EGM.md)). A payload missing the
  id or the role, or carrying an empty one, answers `nil`. The payload has no `inboxItemId`: the booking's id and
  the side it was addressed to are all the app reads
  [`PushPayload.swift:PushPayload.tap(from:coaches:)`, `lily/Config/AppConfig+Push.swift:Payload`].
- With `coaches` false both booking kinds answer `nil` whatever they carry (2026-12-07): the pane the tap leads
  to is not in that build, so no `.booking` tap is ever made there; `eventReminder` and `matchReminder` are read
  as before [`PushPayload.swift:PushPayload.tap(from:coaches:)`].
- `NotificationKind.offered` is `allCases` without the two booking kinds unless `AppConfig.FeatureFlags.coaches`
  is on, so Settings shows no switch for a feature the build does not carry; `isAboutBookings` is true for
  `.bookingUpdate` and `.bookingReminder` alone. The mute itself is not filtered: a kind muted earlier stays in
  `NotificationPreferences.mutedKinds` and in the registration payload whatever the flag says
  [`NotificationKind.swift:NotificationKind.offered`, `NotificationKind.swift:NotificationKind.isAboutBookings`].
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
- The reader without the feature: `CoachesFlagTests.aBookingNotificationAsksForNothing`
  (`lilyTests/Coaches/CoachesFlagTests.swift`: both booking kinds answer `.booking` with `coaches: true` and `nil`
  with `coaches: false`, and a game reminder is still an `.event` tap).
