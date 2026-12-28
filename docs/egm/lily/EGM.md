# lily (the app target)

Source: `lily/`

## Overview

The iOS app target of iskra (module, scheme and bundle id `iris.lily` keep the code name `lily`). The folder holds
only Swift sources, `Assets.xcassets`, the two string catalogs (`Localizable.xcstrings`, `InfoPlist.xcstrings`) and
`PrivacyInfo.xcprivacy` (the privacy manifest, which must ship at the bundle root): Xcode's synchronized folder groups
ship every other file inside the app bundle, which is why these contracts live
under `docs/egm/` and not beside the code. Four top-level folders: `App` is the composition root and the only place
that knows concrete types; `Config` holds every constant, string, token and identifier as `nonisolated` enum
namespaces; `Core` is the shared machinery (auth, networking, realtime, changes and freshness, localisation, UI
components); `Features` holds the fifteen user-facing features, each split by layer; the ten that own a data layer
keep protocols in `Interfaces/` and concrete types in `Implementations/` (Landing, Shell, SignIn and Interests have
neither; Interests reads and writes through Profile's store). Since 2026-12-19 there is a sixteenth, Premium,
which keeps both folders too.

The target compiles with default `@MainActor` isolation; plain data types are `nonisolated` so they stay `Sendable`,
and every `extension AppConfig/AppBranding/DesignTokens/AccessibilityIdentifiers/ErrorMessageMapper/String` in its
own file is a `nonisolated extension`. Groups, chat and tournaments keep named switches in `AppConfig.FeatureFlags`,
plain `true` in every configuration since the AppSync transport landed; `coaches` joined them 2026-12-06 with the
feature's data layer and, since the Coaches tab of the same day (slice Y2), is read by the shell, which shows the
tab and loads the caller's bookings and own coach behind it, and since 2026-12-07 by `NotificationKind.offered`
(the booking switches in Settings) and, as the default of a parameter, by `PushPayload.tap(from:coaches:)`,
`InboxItem.isVisible` and `ChatTimeline.Input.showsBookings`, so a build without the feature opens nothing from a
booking notification, hides the booking notices of the inbox and draws no request card in a conversation (nor,
since 2026-12-11, the card of an approval, a decline or a cancellation, nor, since 2026-12-12, those of a new
time and of the coach's notes, which are rows of the same kind and four more inbox kinds). Since Phase 4 of the
coaches round (2026-12-12) the same holds for a pack of sessions: a notification about one opens nothing, its
four inbox kinds are hidden and its conversation row, of the new kind `pack_update`, is not drawn.
Since 2026-12-19 a fifth flag, `premium`, is the one that is not plain `true`: on in Debug and Staging, off in
Release, where the app neither listens to the App Store nor reads who is Premium, and shows no offer, card or
mark.
Everything runs without AWS credentials behind the mock set that
`-mock-auth -mock-events` selects. Unit suites: `lilyTests/` (`./scripts/ci.sh unit`); end-to-end: `lilyUITests/`
(`./scripts/ci.sh ui`, `ui-ipad`).

## Subdirectories & Boundaries

- App: [`./App/EGM.md`](./App/EGM.md) - `LilyApp` (`@main`) builds one `AppDependencies` through `makeDefault()`,
  installs `LilyAppDelegate` for the UIKit push callbacks (token and taps to `PushEventRelay.shared`,
  `LaunchAnimations.freeze()` at launch), mounts `AppRootView` (one task per scene phase and user drives `ShellSync`)
  and attaches `ShellCommands`. `AppDependencies` binds every protocol to the remote set over one
  `URLSessionAPIClient` or the in-memory mock set, reads the debug-only launch arguments once, and its `+Area`
  extensions hold the store and view-model factories.
- Config: [`./Config/EGM.md`](./Config/EGM.md) - `AppConfig` (API paths and base URLs, limits mirrored from Laurel,
  `LaunchArguments`, `FeatureFlags`, `Cognito`), `AppBranding` (every user-facing string as a computed `static var` or
  `static func` through `localized(_:)`, the English text being the catalog key), `DesignTokens` (spacing, radii,
  durations, layout, opacity, aurora tuning, SF Symbol names) and `AccessibilityIdentifiers` (a UI test that reads one
  mirrors the literal by hand). Nothing holds state; the only runtime read is `Bundle.main.bundleIdentifier`.
- Core: [`./Core/EGM.md`](./Core/EGM.md) - nineteen single-purpose areas (eighteen until 2026-12-22, when
  Media joined them: photos, how a picked picture is made small and uploaded and how a stored one is kept and
  drawn): `SessionController` and the session state
  machine (Auth), `AppError` and `ErrorCenter` (Errors), the networking seam and its retry and idempotency rules
  (Networking), freshness and change tracking (Changes), the concurrency helpers, `RealtimeSessionController`
  (Realtime), `PushCoordinator` (Push), `AppNavigation`, `AppLocale` and `localized(_:)` (Localization), the
  currency and preference stores, location, logging, statistics, validation, the `Foundation` string helpers, system
  seams, and the shared SwiftUI layer (UI: `ContentScreen`, `LayoutMode`, the aurora).
- Features: [`./Features/EGM.md`](./Features/EGM.md) - Landing, SignIn, Shell, Events, Create, Groups, GroupChats,
  Chat, Inbox, People, Tournaments, Coaches (2026-12-06: the data layer, and the tab with Find, a coach's page and
  the reviews list; 2026-12-07: booking, with the schedule page, the request and My sessions, and the coach's
  side, with becoming a coach in the creation wizard's chrome, the Coaching pane and the coach's schedule,
  offers and profile, and reviews and notifications, with the review sheet and its prompt, a review's report and
  a booking's notices in the inbox, as a notification and as a card in a conversation), Profile, Interests,
  Feedback, Premium (2026-12-19: the subscription through the App Store, who is Premium read from Laurel, the
  offer and where it comes up, the founding member's mark, since 2026-12-20 the subscriber's mark, worded
  "Premium"); since 2026-12-22 Profile sets the caller's photo, Coaches manage up to ten photos of a coach and
  show them on the coach's page, and every feature that draws a person draws their photo; data flows Views -> ViewModels -> Interfaces -> Implementations ->
  Laurel, with Models shared by every layer; the feature flags are read by the callers that show or route to a
  gated feature (Shell, Groups, Events, Create, Landing, `ShellCommands`, `AppNavigation`, `InviteLinkRouter`) and, for the chat flag,
  by `GroupDetailViewModel`, `EventDetailViewModel`, `TournamentDetailViewModel` and, since 2026-12-06, `CoachPageViewModel`,
  by People's `UserProfileViewModel` and, as a parameter's default, by `SessionMessenger` in Coaches (the list named
  `CoachingDashboardViewModel` until 2026-12-26; it reads no flag); the coaches flag also by `NotificationKind.offered`
  and `PushPayload` in Core, by `InboxItem` (Inbox) and `ChatTimeline` (Chat) (2026-12-07), and as a default by
  `AppBranding.Activity.rowSubtitle(coaches:)` and `AppDependencies.makeActivityViewModel(coaches:)`; the
  premium flag by `AppDependencies`, `ProfileView`, `UserProfileView`, `PremiumWelcome` and `PremiumMoments`.
