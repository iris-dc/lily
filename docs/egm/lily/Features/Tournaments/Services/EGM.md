# Tournaments: Services

Source: `lily/Features/Tournaments/Services/`

## Overview

One service. `TournamentOpener` turns a tournament id (and optionally a match id) carried by a push notification into
the tournament's detail screen: it fetches the detail through `TournamentRepository`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), builds a `TournamentDestination`
(`lily/Features/Tournaments/Models/Tournament.swift`) and pushes it through `AppNavigation.openFromNotification`
(`lily/Core/Navigation/AppNavigation.swift`). It is built in `lily/App/AppDependencies+Push.swift` and called from
`lily/Core/Push/PushCoordinator.swift` with the source `"a notification"`; the inbox's reminder card carries the name
itself and needs no fetch. A tournament that is gone or unreachable reaches the shared popup; cancellation stays quiet.

## Interface

- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener]`: `final class TournamentOpener`, no
  isolation annotation, so main-actor isolated under the app target's default. Dependencies, all injected:

```swift
init(tournaments: any TournamentRepository,
     navigation: AppNavigation,
     places: any PlaceKeeping,   // since 2026-12-18: lily/Core/Navigation/Interfaces/PlaceKeeping.swift
     errorCenter: ErrorCenter,   // lily/Core/Errors/ErrorCenter.swift
     logger: any Logging)
```

- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  `@discardableResult func open(tournamentID: String, matchID: String?, from source: String) async -> Bool`. Awaits
  `tournaments.tournament(id:)`, builds `TournamentDestination(id:name:matchID:preview:)` with `detail.tournament.name`
  and the whole `detail.tournament` as `preview`, calls `navigation.openFromNotification(destination)` and returns
  `true`. Any thrown error returns `false`, and so (2026-12-18) does an answer that came after the caller's
  session.

## Invariants

- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  fetch before navigate. The destination is built from the fetched detail, so a failed fetch pushes nothing and a
  pushed destination always carries a `preview` the detail screen can draw before its own load.
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  `matchID` is passed through untouched; the detail screen decides what to do with it (a named match opens its sheet).
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`: a
  cancellation (`AppError.isCancellation(error)`, `lily/Core/Errors/AppError.swift`: `Task.isCancelled`, a
  `CancellationError`, or `URLError.cancelled`) returns `false` with no log line and no popup.
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  every other failure is both logged and reported, in that order; the log line names the tournament id and `source`,
  never the user. `source` is used only in that log line.
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  the tournament and the popup are for the caller who tapped (2026-12-18). The place is taken before the fetch
  (`places.stand()`); `places.isStillCaller(at:orDrop:)` is asked after it, before the destination is pushed
  and, on a failure that is no cancellation, before the warning and the popup. A caller who signed out, or
  signed out and in again, during the fetch gets neither: no page left on a tab for whoever signs in next, no
  popup that is not theirs. Only the caller is asked, not the place: this is a landing. Until then both
  followed the fetch unchecked (`docs/egm/lily/Core/Navigation/Interfaces/EGM.md`).
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener]`: the class holds no state beyond its
  five dependencies (four until 2026-12-18); repeated `open` calls are independent and the method is safe to call again after a failure.

## Side Effects

- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  network: one `TournamentRepository.tournament(id:)` call per `open`.
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  navigation: `AppNavigation.openFromNotification(_:)` (`lily/Core/Navigation/AppNavigation.swift`) selects the Chats
  tab and appends the destination to `chatPath` when `AppConfig.FeatureFlags.chat` is on, otherwise selects Home and
  appends to `homePath`.
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  logging: `logger.warning(.tournaments, "Tournament <id> behind <source> is unavailable: <error>")` on a
  non-cancellation failure (`LogCategory.tournaments`, `lily/Core/Logging/Interfaces/Logging.swift`) for the
  caller who asked; a dropped answer is logged by the keeper at debug under `.cache`, as `Tournament <id>
  behind <source> for a previous caller dropped` or `… for a session that ended dropped` (2026-12-18).
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener.open(tournamentID:matchID:from:)]`:
  error popup: `errorCenter.report(error)` wraps the error as `AppError` and shows it
  (`lily/Core/Errors/ErrorCenter.swift`).
- `[lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener]`: no disk, UserDefaults, timers or
  spawned tasks.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Tournaments`).
- The caller's check (2026-12-18): `AwaitedAnswerCallerTests.aTournamentFetchedForAReminderOpensOnlyForTheCallerWhoTapped`
  (`lilyTests/Navigation/AwaitedAnswerCallerTests.swift`); `TournamentOpenerTests` builds the opener over a
  `ShellPlaceKeeper`. The merge gate of 2026-12-18.

### Corrections of 2026-12-26 (part 11, track t2)

- Interface: `TournamentOpener.init(tournaments:navigation:places:cache:errorCenter:logger:)`
  [`lily/Features/Tournaments/Services/TournamentOpener.swift:TournamentOpener`].
- Invariants: the detail fetched for the name is stored in the `TournamentDetailCache` before the push, for the
  caller who tapped alone (after `isStillCaller`), so the pushed screen draws whole at once; the screen still
  reads once on its first appearance.
- Side Effects: one cache write per opened tournament.
- Verification: `lilyTests/Tournaments/TournamentOpenerTests.swift` (+1),
  `lilyTests/Navigation/AwaitedAnswerCallerTests.swift` (written, not run).
