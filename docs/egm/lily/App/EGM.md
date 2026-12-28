# App

Source: `lily/App/`

The composition root and the app's entry: `AppDependencies` with its extension files (the only place that knows
concrete types), `LilyApp` (the scene), `LilyAppDelegate` (the UIKit callbacks SwiftUI has no modifier for),
`AppRootView` (the landing over the shell; wiring only) and `ShellCommands` (the menu commands). Everything else in
the app takes protocols; here a protocol meets the type that implements it, once. The directory's contract is in
parts; this file holds the rules they share and the index.

This directory must never hold business logic (what a run of the sync does is `ShellSync`'s, what a write does is
its view model's or store's), name a concrete implementation outside itself, read a launch argument in a release
build, or build a second instance of something the app keeps for its lifetime.

## The parts

| Part | Files | What it holds |
|---|---|---|
| [EGM-Root.md](EGM-Root.md) | 14 | `AppDependencies` itself (stored collaborators, `init`, `makeDefault`, `makeMock`), the data layer as a set (`Repositories`, `AuthWiring`), the launch-argument factories, the shell's wiring, `LilyApp`, `LilyAppDelegate`, `AppRootView`, `ShellCommands`. |
| [EGM-Features.md](EGM-Features.md) | 14 | The groups, chat, push, photos and Premium collaborators held as values (`GroupDependencies`, `PushDependencies`, ...) and the view-model factories of events, groups, chat, group chats, the inbox, people, tournaments, the creation wizard, the profile and feedback. |
| [EGM-Coaches.md](EGM-Coaches.md) | 15 | The coaches and packs collaborators (`CoachRepositories`, `CoachDependencies`, `PackDependencies`) and the factories of every coaching screen, the links to a coach's page and the notices about a booking. |

Each part is whole by itself: Interface, Invariants, Side Effects, Verification.

## Interface

The interface is each part's. The shape every part follows:

- A stored collaborator of the app's lifetime is a `let` or a `private(set) lazy var` of
  `lily/App/AppDependencies.swift:AppDependencies`; a feature that needs many is held as one value
  (`GroupDependencies`, `CoachDependencies`, `PackDependencies`, `PushDependencies`, `PremiumDependencies`,
  `PhotoDependencies`) with computed accessors beside its factories.
- A screen's view model is made by a `make...ViewModel` method in the feature's `AppDependencies+Area.swift` file,
  per presentation; the view receives `dependencies` and calls it.
- What is chosen at launch is made by a `static func make...` that takes the launch arguments
  (`lily/App/AppDependencies.swift:makeDefault(arguments:defaults:apply:)` calls each).

## Invariants

- **Concrete types are named here alone.** Views, view models, stores and services depend on protocols; a factory of
  this directory is where a `Remote...`, `Mock...`, `System...`, `UserDefaults...` or `File...` type is written
  (`lily/App/AppDependencies+Repositories.swift:Repositories`).
- **The data layer comes as a set.** Everything talks to the same backend or everything stays in memory, so a mock
  run never posts a statistic, registers a device or meets the permission alert
  (`lily/App/AppDependencies+Repositories.swift:Repositories.remote(baseURL:realtimeEndpoint:identity:tokenProvider:logger:)`).
- **The mock world is a debug build's.** `Repositories.mock`, `GroupRepositories.mock`, `makeMock` and the
  factories' mock branches stand inside `#if DEBUG`; a release build holds no path to them
  (`lily/App/AppDependencies+Mock.swift:makeMock(defaults:)`).
- **Launch arguments are read in debug builds only.** `makeDefault`'s default argument list is empty unless
  `AppConfig.LaunchArguments.isHonored` (`lily/App/AppDependencies.swift:makeDefault(arguments:defaults:apply:)`).
- **One instance for the app's lifetime.** The navigation, the stores, the tabs' lists, Home's loads, the share
  presenter, the coach's photos model and Premium's store are built once; a `lazy var` is first read at the end of
  `init`, where it registers as a session observer (`lily/App/AppDependencies.swift:finishWiring(recorder:expiry:)`).
- **Whatever holds state for the signed-in user is a `SessionObserver` registered here**, so a sign-out clears it
  (`lily/App/AppDependencies.swift:finishWiring(recorder:expiry:)`).
- **A fresh start is judged once.** `-reset-session` becomes `startsFresh`, logged once and handed to every store
  factory (`lily/App/AppDependencies+Session.swift:startsFresh(arguments:logger:)`).
- **Every launch argument that changes the wiring leaves one line in the log.**
- **A view-model factory holds no state**: it passes the collaborators and the caller's closures.

## Side Effects

- Building the root reads `UserDefaults` (the session, the language, the currency, the filters, the install's
  note), may clear them on a fresh start, opens the snapshot folder under `Caches/`, configures Amplify through the
  Cognito client and starts Premium's listener; it sends no request by itself.
- The parts name what each wiring closure tells other stores.

## Verification

- `./scripts/ci.sh unit`: the suites under `lilyTests/App/`, named in each part; they build a root through
  `makeMock` or the designated `init` with fakes, never through the app's own scene.
- `./scripts/ci.sh release-build`: the Release configuration compiles without the mock world.
- `./scripts/ci.sh ui`: every UI test launches the app through `makeDefault` with `-reset-session -mock-location
  -mock-auth -mock-events -freeze-aurora -app-language en`.
