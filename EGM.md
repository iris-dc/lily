# iskra (lily) Blueprint

This file is the Elephant-and-Goldfish Model (EGM) root contract of the repository: the architectural boundaries,
the invariants that cross them and the side effects that leave the process. `README.md` is the human introduction,
`AGENTS.md` the engineering rules for every session, `docs/notes/` the dated engineering notes. Per-directory
contracts live beside the code for `scripts/` and, for everything under `lily/`, mirrored under `docs/egm/lily/`
(the app folder may hold only Swift sources, catalogs and the privacy manifest; Xcode ships every other file in the
app bundle).

## System Overview

iskra is a meetup-style iOS app for sport events: find events near you, join one in a tap, run a group with its own
chat, enter or set up a tournament and, since 2026-12-06, find a coach and ask for a session, or coach yourself.
iOS 26+, SwiftUI, Liquid Glass, dark only. This repository is the app; business
logic and data live in the Spring Boot backend Laurel (`https://api.iskra.red`, repository `iris-dc/laurel`) and the
AWS resources are defined in the CDK repository rose (`iris-dc/rose`, eu-central-1). Identity stays in Amazon
Cognito (user pool `lily-users`, client `lily-ios`, email + password through Amplify Swift): the app sends the Cognito
access token as `Authorization: Bearer <token>`, the backend validates it and reads the user id from `sub`; the app
keeps no credentials of its own. Anonymous reads are the routes Laurel's `SecurityConfig` permits (corrected
2026-11-02, deep-review finding L002, `docs/notes/auth-and-backend.md`): `GET /api/events` with `scope=upcoming` and
`GET /api/events/{id}`, `GET /api/groups`, `/api/groups/{id}`, `/api/groups/{id}/events`,
`/api/groups/{id}/tournaments`, `GET /api/tournaments` and `/api/tournaments/{id}` (a guest gets the root alone, with
`entries`, `matches` and `standings` empty), with the coaches feature (2026-12-06; on Laurel's `main` since `161af0f`, 2026-12-08)
`GET /api/coaches`, `/api/coaches/{id}`, `/api/coaches/{id}/slots` and `/api/coaches/{id}/reviews` (what
`CoachRepository` reads; the caller's own coach and every booking need a token), and the legal pages `/terms` and
`/privacy`; everything else answers 401 without a token, and a bad token on a public route is still a 401.

```
 LilyApp (@main) -> AppDependencies (composition root, lily/App)
   |- Config: AppConfig, AppBranding, DesignTokens, AccessibilityIdentifiers   (constants, no state)
   |- Core:   SessionController (Cognito via Amplify) . URLSessionAPIClient -> Laurel (HTTPS, Bearer)
   |          RealtimeSessionController over RealtimeTransport (AppSyncRealtimeTransport in production, the
   |            documented Events WebSocket protocol over URLSessionEventsSocket; the mock bus in debug) . PushCoordinator (APNs)
   |          ErrorCenter / AppError . ContentFreshness / ChangeTracker / ListSnapshotStore (Caches/)
   |          AppLocale / localized(_:) . AppNavigation . LayoutMode and the shared SwiftUI components
   |          Media: PhotoSender -> ticket (Laurel) + presigned PUT (S3) . CachedPhotoLoader over
   |            URLSessionPhotoFetcher (the media CDN) and DiskPhotoCache (Caches/Photos) . the camera, the library
   '- Features: Landing, SignIn, Shell -> Events, Create, Groups, GroupChats, Chat, Inbox, People, Tournaments,
                Coaches, Profile, Interests, Feedback, Premium   (Views -> ViewModels -> Interfaces -> Implementations -> Laurel)
 scripts/ci.sh: lint, build, unit, release-build, ui, ui-ipad, all, build-and-unit, archive-products,
                restore-products, ui-shard N|ipad, release-archive N   (GitHub Actions: build-and-unit and
                archive-products in one job, release-build in a job beside it, then restore-products and
                ui-shard in every shard job)
```

## Subdirectories & System Boundaries

- lily (the app target): [`./docs/egm/lily/EGM.md`](./docs/egm/lily/EGM.md) - the whole app: `App` (composition
  root, the only place that knows concrete types), `Config` (every constant and string), `Core` (nineteen shared
  areas) and `Features` (fifteen features split by layer; sixteen since 2026-12-19, with Premium, the
  subscription through the App Store: [`Premium`](./docs/egm/lily/Features/Premium/EGM.md)). Child contracts: [`App`](./docs/egm/lily/App/EGM.md),
  [`Config`](./docs/egm/lily/Config/EGM.md), [`Core`](./docs/egm/lily/Core/EGM.md),
  [`Features`](./docs/egm/lily/Features/EGM.md).
- scripts: [`./scripts/EGM.md`](./scripts/EGM.md) - `ci.sh` (the local and CI entry point: lint, build-for-testing,
  unit, UI and iPad stages, `UI_SHARDS`, `require_executed_tests`, logs and `.xcresult` bundles under
  `build/results/`), `l10n-check.py` (validates the two string catalogs against every `localized(...)` literal and the
  pbxproj usage descriptions), `package-updates.py` (names every Swift package with a newer release than
  `Package.resolved` pins; run monthly by `.github/workflows/package-updates.yml`), `make-app-icon.swift` (renders
  the app icon).
- lilyTests, lilyUITests: test targets (Swift Testing suites by area with fakes in `lilyTests/Support`; XCUITest
  classes by area with `LilyUITestCase`), not contracted here. docs: `docs/notes/` holds the dated engineering notes
  and `docs/egm/` these contracts.

## Global Invariants

- **Composition root.** Only `lily/App/AppDependencies` (+ its `+Area` files) names concrete types; every other
  caller depends on a protocol in an `Interfaces/` folder, with implementations in `Implementations/`. The exceptions
  are `PushEventRelay`, the process-wide relay that `LilyAppDelegate`, `SystemPushRegistrar` and `PushCoordinator`
  share by design, and the push openers (`EventOpener`, `TournamentOpener`) the coordinator owns; its third, where
  a booking's notice leads, is handed in by the root behind `BookingNoticeOpening` (2026-12-07), and since
  2026-12-12 (Phase 4) a fourth, where a notice about a pack of sessions leads, behind `PackNoticeOpening`.
- **One owner per state.** `SessionController` owns `SessionState` (signedOut, guest, signedIn) and is the one place
  that mutates it; `ErrorCenter` is the one funnel for user-facing errors and `AppError` the one typed failure, mapped
  to copy only in `ErrorMessageMapper`; `MyGroupsStore` is the one source of the caller's groups (conversations,
  tournament and event rooms and group chats are groups of kind `direct`, `tournament`, `event` and `group_chat`;
  its `communities` leave them out), `InboxStore` of the
  inbox, `ProfileStore` of the caller's own profile (the display name, chosen by the user, never derived from the
  email; the bio; the interests), `InterestsPrompt` of whether the interests page is due (once, for an account that
  registers on this device and whose profile has no `interests`, never for one that existed; raised only while the
  shell is not in use), `ChatHistoryCache` the room truth the realtime controller and `ChatViewModel` both write;
  `MyBookingsStore` of the caller's bookings as the person who booked, `MyCoachStore` of the caller's own coach,
  `BookingWriter` the one place a booking is written from (since 2026-12-12 the screens reach it through
  `CoachSideBookingWriter`, which passes every write on and keeps what one answered for the caller as a coach,
  `CoachAnswerLedger`, so the Coaching pane shows it before its list is read again) and `ReviewPrompt` of the
  review sheet's one presentation (2026-12-06 and 2026-12-07); since 2026-12-12 (Phase 4) `MyPacksStore` of the
  caller's packs of sessions, one list per side (the packs asked for, the packs to coach), and `PackWriter` the one
  place a pack is written from; `AppNavigation` the
  one navigation state, and since 2026-12-18 `PlaceKeeping` (`ShellPlaceKeeper`, one built by the composition
  root) the one check around a wait whose answer opens a screen: the answer is dropped unless the caller,
  the shell's generation and, for a push, the place still stand; `AppLocale` the one process-wide locale.
- **Session first.** The first frame shows the cached session from `SessionStore`; `restore()` verifies it with Cognito
  once per process, and `ShellSync.run` and the tab loads join that check before loading anything for a user;
  since 2026-12-18 a link the app is opened with (`AppDependencies.openLink(_:)`) and a tapped notification
  (`PushCoordinator.handleTap(_:)`) join it too before they open anything.
  Sign-out clears every `SessionObserver` (stores, caches, paths, snapshots) before the pool is told. A refresh token
  the pool refuses mid-session ends it like a sign-out (`CognitoAuthService.onSessionExpired` ->
  `SessionController.endExpiredSession()`), once, with the shared popup. Since 2026-12-25 so does a pool that
  holds no session for the user and a backend that refuses the token the pool had just refreshed.
  Since 2026-12-25 too: a fresh install starts signed out and ends the pool session the keychain kept
  (`InstallRecord`; an update and a restored device keep theirs); every session's end tells the system to
  deliver no more notifications and removes those delivered, and a device removal the backend never heard of
  is owed until that account's next session here pays it (`PushCoordinator+SessionEnd.swift`); and no session
  the app builds has a URL cache, so what an account downloads lies only where its sign-out sweeps.
- **Backend rules on every call.** Repositories build an `APIRequest` and call `send(_:failingWith:)`; backend
  `{code, message}` bodies map to `AppError` (`BackendErrorCode` exhaustive), 401 to `.sessionExpired`, 429 to
  `.rateLimited`; every request carries `X-App-Version`; debug builds may send `X-Local-User-Id` to a local Laurel.
  Since 2026-12-25 a signed-in user's request is sent only with a token (none to be had: nothing is sent, and
  the caller reads `.network` or `.sessionExpired` by why), and a 401 on a request that carried one is repeated
  once with a token renewed at the pool before it counts (`URLSessionAPIClient+Token.swift`).
  Writes repeat one `TRY_AGAIN` (`LostRace.attemptTwice`, `WriteGate`), a write with an unknown outcome refetches
  before any popup (`LostAnswer`), creates are idempotent by client id (`CreateFlow`, `clientEventId`,
  `clientMessageId` and, for a session request, `clientBookingId`; since 2026-12-12, Phase 4, `clientPackId` for a
  request for a pack).
  Repositories themselves send exactly once; the repeat lives in the callers.
- **Cache before network.** Lists reload only on `ContentFreshness` rules and `ChangeTracker` bumps, start from the
  last answer on disk (`ListSnapshotStore`, a hint, never the truth) and never poll; the first Explore request waits
  up to `AppConfig.Location.firstFixWait` for the position (`HeadStart`).
- **Wire tolerance.** Wire types keep the backend's key names, omit optionals, read and write ISO-8601 instants and
  tolerate new enum values through `WireNamedKind` with `case unknown(String)`: the seventeen conformers are
  `EventType`, `SkillLevel`, `MessageKind`, `GroupKind`, `InboxItemKind`, `AttachmentKind`, `TournamentFormat`,
  `TournamentStatus`, `EntryStatus`, `MatchStatus`, `MatchSlot`, `InviteStatus`, `InviteCandidateSource`,
  `MembershipChange.Kind` and, since 2026-12-06, `BookingStatus`, `BookingRole` and `ReviewTag` (twenty since
  2026-12-12: `BookingEvent` joined on 2026-12-11, and Phase 4 added `PackStatus` and `PackEvent`; twenty-one
  since 2026-12-19, with Premium's `PremiumSource`). This is the list `AGENTS.md` points at: a new wire enum
  joins it here.
  `GroupVisibility` and `MemberRole` stay strict on purpose: a binary access rule and a
  permission ladder the app also writes, and Laurel refuses an unknown value of either, so neither grows without a
  wire version on both sides (judged 2026-11-02, `docs/notes/groups.md`).
- **Isolation.** The app target compiles with default `@MainActor` isolation; data types are `nonisolated` and
  `Sendable`; every `extension AppConfig/AppBranding/DesignTokens/AccessibilityIdentifiers/ErrorMessageMapper/String`
  in its own file is a `nonisolated extension`; generated asset symbols are main-actor only.
- **Copy and constants.** Every string is read through `localized(...)` in `AppBranding` or `ErrorMessageMapper`
  (seven languages: en, ru, es, fr, uk, pl, pt; keys are the English text); numbers live in `AppConfig` and
  `DesignTokens`; identifiers in `AccessibilityIdentifiers`, mirrored by hand in the UI tests.
- **Feature flags and launch arguments.** Groups, chat, tournaments and coaches (2026-12-06; read by the shell
  since the Coaches tab of the same day: the tab list, the tab and the caller's coaching loads in `ShellSync`) are
  plain `true` in every configuration
  (`AppConfig.FeatureFlags`, named switches kept so a feature can be pulled in one line), read by the callers that show or route to them (Shell, Groups, Events, Create's
  `CreationWizardPolicy.Flags.current`, the Landing intro slides, `ShellCommands`, `AppNavigation`, `InviteLinkRouter`). The chat flag is read, beside the shell and `AppNavigation`,
  by `GroupDetailViewModel`, by `EventDetailViewModel` and `TournamentDetailViewModel` (the `chatEnabled` they hand
  their standing), by `CoachPageViewModel`, by People's `UserProfileViewModel` (the profile's Message) and, as a
  parameter's default, by `SessionMessenger` (`chatIsOn`); `CoachingDashboardViewModel` reads no flag (it was named
  here until 2026-12-26; the list is `grep -rn "FeatureFlags\." lily` of that day).
  The coaches flag is read also by `NotificationKind.offered` (2026-12-07: Settings offers the booking switches only with
  the feature on) and, as a parameter's default, by `PushPayload.tap(from:coaches:)`, `InboxItem.isVisible` and
  `ChatTimeline.Input.showsBookings` (2026-12-07: without the feature a booking notification opens nothing, the
  inbox hides the booking notices and a conversation draws no request card nor, since 2026-12-11, an update
  card), by `AppBranding.Activity.rowSubtitle(coaches:)` and `AppDependencies.makeActivityViewModel(coaches:)`;
  `premium` (2026-12-19) is the one flag that is not plain `true`: on in Debug and Staging, off in
  Release, where the app neither listens to the App Store nor reads who is Premium and shows no offer, card or
  mark (read by `AppDependencies` and its `+Premium` and `+Profile` files, by `ProfileView` and `UserProfileView`,
  and as a default by `PremiumWelcome` and `PremiumMoments`); launch arguments
  (`AppConfig.LaunchArguments`) are read in debug builds only.
- **Folder hygiene.** `lily/` holds only Swift sources, `Assets.xcassets`, the two string catalogs and
  `PrivacyInfo.xcprivacy` (the privacy manifest, which must ship at the bundle root; `ci.sh lint`'s `check_app_folder`
  fails on any other file); new files join their target through synchronized folder groups with no `.pbxproj` edit.
- **Export compliance.** The app declares that it uses no encryption beyond the exempt kind (TLS and the
  system's own): `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` in each of the app target's three
  configurations (Debug, Release, Staging), so an upload is not held for the answer; `ci.sh lint`'s
  `check_export_compliance` fails unless every configuration that carries the app's bundle id sets it.

## Global Side Effects

- **Network.** HTTPS to Laurel (`AppConfig.API.baseURL`: `http://localhost:8080` for a debug simulator run,
  `https://api.iskra.red` otherwise) through one `URLSessionAPIClient`; Cognito through Amplify
  (`CognitoAuthService` over `AmplifyCognitoClient`, the only file importing Amplify); attachment bytes PUT to and GET from presigned S3 URLs
  (`URLSessionAttachmentUploader`, `AttachmentLoader`); profile photos and a coach's photos, each as two JPEG
  files PUT to presigned S3 URLs that a ticket from Laurel names (`PhotoSender` over `URLSessionPhotoUploader`,
  the shared `PresignedPut`), and fetched by their public address on the media CDN over a session with no
  cookies, credentials or URL cache (`URLSessionPhotoFetcher`); the realtime seam (`RealtimeSessionController` over
  `RealtimeTransport`: production binds `AppSyncRealtimeTransport` over `URLSessionEventsSocket`, a WebSocket to the
  AppSync Events API whose endpoint `GET /api/me` names — `AppConfig.Realtime.productionEndpoint` stays `nil` until the
  rose stack is deployed, so the socket only opens once the backend answers an endpoint; the mock bus runs in debug);
  usage statistics posted in batches
  (`RemoteInteractionRecorder`, flushed when the scene goes to the background). Since 2026-12-19, in a build with
  Premium, the App Store through StoreKit 2 (`StoreKitPremiumPurchaser`, the only file importing StoreKit: the
  products, the system's purchase and subscriptions sheets, the store account's transactions), with who is
  Premium read from Laurel (`GET /api/me/premium`, once a session and again once the record ran out) and a purchase handed to it
  (`POST /api/me/premium/apple`); a mock run uses neither.
- **Device.** Caches under `Caches/` (`FileListSnapshotStore` list snapshots, `DiskAttachmentCache` within a byte
  limit, both cleared with the session; `DiskPhotoCache` under `Caches/Photos`, least recently used first out
  past `AppConfig.Media.diskCacheBytes`, which a sign-out does NOT clear: a stored photo's address is public and
  names nothing of the account that saw it); UserDefaults for the session cache and the Profile choices
  (`UserDefaultsChoiceStore`), Explore's filter (`UserDefaultsEventFilterStore`), the Coaches tab's
  (`UserDefaultsCoachFilterStore`, 2026-12-06), the last push registration and, since 2026-12-25, the device
  removals still owed and the note that this install has run
  (`PushCoordinator`, `UserDefaultsInstallRecord`); the `tmp/AttachmentPreviews` QuickLook copies; CoreLocation one-shot fixes; the
  pasteboard; APNs registration and `UNUserNotificationCenter` permission through `SystemPushRegistrar`, the
  `PushRegistrar` that `PushCoordinator` drives (`MockPushRegistrar` in mock runs); the attachment viewer's share
  sheet can write a picture to Photos in-process under the add-only permission (`NSPhotoLibraryAddUsageDescription`);
  the camera, for a chat's attachment and for a profile or coach photo (`NSCameraUsageDescription`), opened
  through `CameraScreen` alone, which asks for the person's leave first (`CameraGate` over `SystemCameraAccess`);
  the system's photo picker (`PhotosPicker`, out of process, no library permission) for the same three.
- **Process-wide state.** `UIView.setAnimationsEnabled(false)` from launch until the shell's first frame commits
  (`LaunchAnimations`, with a fallback timer); `AppLocale.current` behind a `Mutex`; `PushEventRelay.shared`;
  `os.Logger` lines by `LogCategory`, ids only, never secrets, names, query text or tokens.
- **Tooling.** `scripts/ci.sh` writes logs and `.xcresult` bundles under `build/results/`, boots and warms up
  simulators, switches the simulator's hardware keyboard off before UI stages, and runs SwiftLint and the Python
  checks; `ci.sh release-archive <n>` writes `$ARCHIVE_PATH` (`build/lily.xcarchive`) through the one signed xcodebuild run.
  `.github/workflows/package-updates.yml` runs `scripts/package-updates.py` on the 3rd of every month and by
  hand, with `contents: read` and no secret: it lists the packages' tags at their hosts over https and writes
  nothing; a newer release fails the run, which is how it is told.

## System Verification

- Run: `./scripts/ci.sh all` (what CI runs: lint, build for testing, unit, release-build, ui, ui-ipad; the UI
  stages take about 90 minutes on a Mac, so the run needs a shell that is not cut off and a Mac kept awake)
- Run: `./scripts/ci.sh unit` (lilyTests, Swift Testing, about four minutes) and `./scripts/ci.sh lint` (SwiftLint strict, the
  l10n check, the UI-shard check, the test-gate self-check)
