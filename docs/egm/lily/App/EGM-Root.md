# App: the root, the entry and the data layer

Source: `lily/App/` (14 of its files). Part of the directory's contract; the index and the rules all parts share
are in [EGM.md](EGM.md).

`AppDependencies` itself, how a launch builds it (`makeDefault`, the launch-argument factories, the data layer as a
set), the scene (`LilyApp`), the UIKit callbacks (`LilyAppDelegate`), the root view (`AppRootView`) and the menu
commands (`ShellCommands`).

This part must never restore a session, load a list or decide an order itself: `AppRootView` ties `ShellSync` to the
scene phase and the user, and `ShellSync` does the work. It must never build a composition root in the unit tests'
host, nor read a launch argument without logging it.

## Interface

### `AppDependencies` (`lily/App/AppDependencies.swift:AppDependencies`)

- Built by `lily/App/AppDependencies.swift:makeDefault(arguments:defaults:apply:)` (a launch),
  `lily/App/AppDependencies+Mock.swift:makeMock(defaults:)` (previews and tests, debug builds) or the designated
  `init`, which takes every boundary as a protocol.
- Stored collaborators other directories read: `logger`, `errorCenter`, `authService`, `tokenProvider`,
  `sessionController`, `identity`, `eventRepository`, `profileRepository`, `profile` (`ProfileStore`),
  `interestsPrompt`, `feedbackRepository`, `premium`, `photos`, `interactionRecorder`, `locationService`,
  `geocoder`, `eventFilterStore`, `coachFilterStore`, `freezesAurora`, `language`, `currency`, `eventChanges`,
  `stays`, `groups`, `coachRepositories`, `coaches`, `coachPhotos`, `packs`, `push`, `listSnapshots`,
  `navigation`, `inviteLinks`, `lists` (`ShellLists`), `homeLoads`, `sharePresenter`, `cameraAccess`
  (`lily/App/AppDependencies.swift:AppDependencies`).

### The data layer

- `lily/App/AppDependencies+Repositories.swift:Repositories`: every boundary of one run:
  `remote(baseURL:realtimeEndpoint:identity:tokenProvider:logger:)` over one `URLSessionAPIClient`, or (debug)
  `mock(...)` over one mock world.
- `lily/App/AppDependencies+Repositories.swift:AuthWiring`: who signs the user in, hands out the token, reports
  a refused refresh token and knows of device sweeps owed: Cognito for all four, or the mock and nobody.
- `lily/App/AppDependencies+Repositories.swift:makeAuthService(arguments:store:language:defaults:logger:)`,
  `lily/App/AppDependencies+Repositories.swift:makeRepositories(arguments:identity:tokenProvider:logger:)`,
  `lily/App/AppDependencies+Repositories.swift:makeLocationService(arguments:logger:)`,
  `lily/App/AppDependencies+Repositories.swift:makeGeocoder(arguments:logger:)`: the factories `makeDefault` reads
  the arguments through; `mockAuthBehavior(from:)` and `mockPremiumScene(from:)` are their debug helpers.
- `lily/App/AppDependencies+Mock.swift:MockCoachOptions`: what a mock run asks of the coaches world (debug).

### Launch-argument factories

- `lily/App/AppDependencies+Session.swift:startsFresh(arguments:logger:)`,
  `lily/App/AppDependencies+Session.swift:makeSessionStore(arguments:startsFresh:defaults:logger:)`,
  `lily/App/AppDependencies+Session.swift:makeInstallRecord(defaults:logger:)`,
  `lily/App/AppDependencies+Session.swift:wireSessionExpiry(_:)`.
- `lily/App/AppDependencies+Localization.swift:makeLanguageStore(arguments:startsFresh:defaults:logger:apply:)`.
- `lily/App/AppDependencies+Currency.swift:makeCurrencyStore(startsFresh:defaults:logger:)`.
- `lily/App/AppDependencies+Knobs.swift:makeErrorCenter(arguments:logger:)`,
  `lily/App/AppDependencies+Knobs.swift:freezesAurora(arguments:logger:)`.
- `lily/App/AppDependencies+LaunchArguments.swift:apiBaseURL(from:logger:)`,
  `lily/App/AppDependencies+LaunchArguments.swift:url(following:in:logger:)`.
- `lily/App/AppDependencies+Shell.swift:makeListSnapshotStore(arguments:startsFresh:directory:logger:)`.

### The shell's wiring

- `lily/App/AppDependencies+Shell.swift:makeShellSync()`: the shell's restore and per-user sync over the stores
  built here.
- `lily/App/AppDependencies+Shell.swift:makeShellLists()`: the Home and Explore lists and Find's coaches over
  the snapshot store.
- `lily/App/AppDependencies+Shell.swift:makeHomeLoads()`: Home's reads.
- `lily/App/AppDependencies+Places.swift:places` and
  `lily/App/AppDependencies+Places.swift:makePlaces(identity:navigation:logger:)`: the check around a wait whose
  answer opens a screen (`PlaceKeeping`).

### The entry

- `lily/App/LilyApp.swift:LilyApp`: the `@main` scene: one `WindowGroup` with `AppRootView`, tinted with the
  accent, and the commands.
- `lily/App/LilyAppDelegate.swift:LilyAppDelegate`: the APNs token or its refusal and notification taps, relayed
  to `PushEventRelay`; the launch's animation freeze.
- `lily/App/AppRootView.swift:AppRootView`: the landing over the shell, the interests page and the Premium
  welcome offer over it, the environment every screen reads, the popup's root mount.
- `lily/App/ShellCommands.swift:ShellCommands`: ⌘1 onward select the shown tabs; ⌘N, ⌘⇧N and ⌘⇧T ask Explore
  for a new game, group or tournament. `probe` is the `PresentationProbing` it asks.

## Invariants

### Building the root

- `init` builds the session controller, then sets `identity.session`, then builds the stores: the repositories
  are built round the identity before the controller exists, and the stores read the caller for the snapshot they
  start from (`lily/App/AppDependencies.swift:AppDependencies`).
- `finishWiring` sets the start tab from the cached session state, so the shell's first frame is on it
  (`lily/App/AppDependencies.swift:finishWiring(recorder:expiry:)`).
- The session observers are registered in this order: the groups' observers, the coaches', the packs',
  Premium's, then the navigation, the invite links, the push coordinator, the recorder, the profile, the coach's
  photos, the interests prompt, the tabs' lists and, last, the snapshots, after the stores wrote their cleared
  lists (`lily/App/AppDependencies.swift:finishWiring(recorder:expiry:)`).
- Premium's store starts listening to the App Store only under `AppConfig.FeatureFlags.premium`
  (`lily/App/AppDependencies.swift:finishWiring(recorder:expiry:)`).
- A session that loses its token mid-run ends through `SessionController.endExpiredSession()`, from a `Task`,
  with the controller held weakly (`lily/App/AppDependencies+Session.swift:wireSessionExpiry(_:)`).
- `makeDefault` ends in `openingLaunchURL(from:)`: a release build's argument list is empty, so nothing opens
  (`lily/App/AppDependencies.swift:makeDefault(arguments:defaults:apply:)`).
- `makeMock` gives a preview a `UserDefaults` suite of its own, so a mock session never reaches the real app
  (`lily/App/AppDependencies+Mock.swift:makeMock(defaults:)`).

### Launch arguments

- `-reset-session` is judged once and handed to the session, language, currency, filter and snapshot store
  factories, each of which clears its own store (`lily/App/AppDependencies.swift:makeDefault(arguments:defaults:apply:)`).
- `-start-as-guest` stores the guest choice after any clear
  (`lily/App/AppDependencies+Session.swift:makeSessionStore(arguments:startsFresh:defaults:logger:)`).
- Mock auth is chosen in the order `-mock-auth-fail`, `-mock-auth-confirm`, `-mock-auth`; `-mock-user-id` counts
  only with the mock; the mock has no token provider
  (`lily/App/AppDependencies+Repositories.swift:mockAuthBehavior(from:)`).
- `-mock-events` selects the whole mock set; what narrows it (`-mock-chat-replies`,
  `-mock-attachment-picker`, `-system-push`, `-mock-events-fail`, `-mock-deleted-user`, `-mock-shared-venue`,
  the hosted game, `-mock-interests`, `-mock-coach`, `-mock-review-prompt`, `-mock-premium`) is read only then
  (`lily/App/AppDependencies+Repositories.swift:makeMockRepositories(arguments:identity:logger:)`).
- The geocoder follows `-mock-location` alone, like the location service
  (`lily/App/AppDependencies+Repositories.swift:makeGeocoder(arguments:logger:)`).
- A mock run keeps no list snapshots; a run against a backend keeps them in files and clears them on a fresh
  start (`lily/App/AppDependencies+Shell.swift:makeListSnapshotStore(arguments:startsFresh:directory:logger:)`).
- `-app-language <code>` overrides the language for this run alone and never writes the stored choice
  (`lily/App/AppDependencies+Localization.swift:makeLanguageStore(arguments:startsFresh:defaults:logger:apply:)`).
- `-hold-popups` builds the error centre with no auto-dismiss delay; the root's centre always speaks to the
  screen reader (`lily/App/AppDependencies+Knobs.swift:makeErrorCenter(arguments:logger:)`).
- A value flag's URL counts only with a scheme and a host; a malformed value is ignored with a warning
  (`lily/App/AppDependencies+LaunchArguments.swift:url(following:in:logger:)`).

### The mock world

- One mock world per mock run: one `MockPhotoStore`, one coaches world built over the mock profiles (a coach is
  listed under the account's name), and the group mocks built over both
  (`lily/App/AppDependencies+Repositories.swift:Repositories`).
- A mock run records no interaction (`NoOpInteractionRecorder`) and registers no device with the system unless
  `-system-push` keeps the real registrar (`lily/App/AppDependencies+Repositories.swift:Repositories`).

### The entry

- The unit tests' host builds no composition root: `LilyApp.dependencies` is `nil` when
  `AppConfig.TestHost.isHosting()`, asked in debug builds alone (`lily/App/LilyApp.swift:makeDependencies`).
- A launch sweeps the unsent attachment files before the root view is built (`lily/App/LilyApp.swift:makeDependencies`).
- The delegate freezes UIKit's animations at launch (`LaunchAnimations.freeze()`); the root view resumes them
  after its first frame (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`, `lily/App/AppRootView.swift:AppRootView`).
- Only a `PushTap` crosses to the main actor from a notification's tap; a notification that arrives while the
  app is open shows as a banner (`lily/App/LilyAppDelegate.swift:LilyAppDelegate`).

### The root view

- The shell is built once, under the landing, keyed by `AppNavigation.shellGeneration`; its tabs hold nothing
  while the landing or an entry page covers it (`lily/App/AppRootView.swift:AppRootView`).
- The landing shows while the session does not show the shell, while the interests prompt holds it, and while
  the shell is leaving (`lily/App/AppRootView.swift:showsLanding`).
- The interests page shows only inside the app while it is due; the Premium welcome offer only once that page
  has gone; both are drawn over the shell, not presented (`lily/App/AppRootView.swift:showsWelcomeOffer`).
- The landing is keyed by the language; over a live session it takes no touch and is hidden from assistive
  technology (`lily/App/AppRootView.swift:AppRootView`).
- `sync.restore()` runs once; `sync.run(active:user:)` runs in a task keyed by the scene phase, the user id and
  the language, so a new key cancels the run for the old one (`lily/App/AppRootView.swift:SyncKey`).
- The interaction recorder is flushed when the scene reaches the background
  (`lily/App/AppRootView.swift:AppRootView`).
- `myGroupsDidChange()` follows a change of Mine and `myGroupsDidLoad()` a change of its load version
  (`lily/App/AppRootView.swift:AppRootView`).
- The environment writes (`sharePresenter`, `photoLoader`, `cameraAccess`, `locale`, `auroraFrozen`) and the
  invite link's sheets stand under `layoutModeProvider()`; `motionProvider()` is outermost, so every sheet reads
  the motion preference (`lily/App/AppRootView.swift:AppRootView`).
- The root mounts `.errorPopup` and `countsStays` (`lily/App/AppRootView.swift:AppRootView`).

### The commands

- A command acts only while `ShellCommandGate.allows`, built when the command is picked: the session shows the
  shell, the shell is not leaving, no entry page covers it, it holds no sheet of its own and nothing is presented
  over the window (`lily/App/ShellCommands.swift:gate`).
- The commands only touch `AppNavigation`; the group and tournament commands exist only under their feature
  flags (`lily/App/ShellCommands.swift:ShellCommands`).

## Side Effects

- Logs, at info unless noted: "Launch argument requested mock auth: ...", "Launch argument set the mock user id
  to ...", "Launch argument requested a fresh start: ...", "Launch argument requested guest mode", one line per
  mock option, "Launch argument holds error popups until dismissed", "Launch argument freezes the aurora on its
  first frame", "API base URL overridden: ...", and at warning "Ignoring <flag>: not a URL with a scheme and a
  host".
- Disk: `UserDefaults` reads and clears; the snapshot folder under `Caches/`; the unsent files' sweep at launch.
- System: `UNUserNotificationCenter.current().delegate` is set; `PushEventRelay.shared` is told tokens,
  failures and taps; UIKit's animations are frozen and resumed.
- `AppRootView` starts tasks for the restore, the sync and the recorder's flush.

## Verification

- `./scripts/ci.sh unit`, under `lilyTests/App/`: `AppDependenciesTests.swift` (the session arguments, shared
  instances, the mock and the remote set, stores cleared on sign-out), `AppDependenciesRealWiringTests.swift`
  (the default root's real services, a mock run keeps to itself), `AppDependenciesSessionTests.swift` (the start
  tab, a dead refresh token), `AppDependenciesKnobsTests.swift`, `AppDependenciesLanguageTests.swift`,
  `AppDependenciesCurrencyTests.swift`, `AppDependenciesSnapshotTests.swift`,
  `AppDependenciesOpenedLinkTests.swift` (a link is routed after the session check),
  `LilyAppHostTests.swift` (the test host builds no root), `AppRootStaysHostedTests.swift` (a stay is counted at
  the background), `SignedInRequestTokenTests.swift` (a token refused mid-session), `PrivacyManifestTests.swift`
  (the manifest ships at the bundle root).
- Elsewhere: `lilyTests/Navigation/ShellCommandGateTests.swift` (the commands' gate),
  `lilyTests/UI/LaunchAnimationsTests.swift`, `lilyTests/Shell/ShellSyncTests.swift` (what the root view ties to
  the scene).
- `AppRootView`, `LilyApp`, `LilyAppDelegate` and `ShellCommands` have no unit test of their own; every UI test
  walks the root, and `lilyUITests/LilySignInTests+Interests.swift` and `lilyUITests/LilyPremiumTests.swift` the
  two entry pages.
