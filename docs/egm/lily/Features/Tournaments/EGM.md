# Tournaments

Source: `lily/Features/Tournaments/`

## Overview

The Tournaments feature of the iskra app (code name lily): organiser-run competitions for one event type in a single
elimination or round robin format, with entries (players alone, or teams a captain names and teammates join), a
chat room of their own, and once started a bracket or standings whose results the players report and confirm while
the organiser records, decides disputes, gives walkovers and schedules matches. The folder holds no source files of
its own; its six subdirectories follow the app's layering: protocols in `Interfaces`, pure value types in `Models`,
concrete repositories, mocks and (2026-11-29) the detail cache with its preloader in `Implementations`, one navigation
service in `Services`, observable view models in
`ViewModels` and SwiftUI views in `Views`. Composition happens outside this folder in `lily/App/AppDependencies`
(+Tournaments and +Push extension files; `GroupDependencies` in +Groups owns the session's detail cache and
preloader, 2026-11-29), the only place that knows the concrete types. The feature flag
`AppConfig.FeatureFlags.tournaments` is checked by the callers in the Shell, Groups, Events and Landing features
(`lily/Features/Shell/Views/ExploreTab.swift`, `HomeView.swift`, `lily/Features/Shell/Models/HomeSegment.swift`,
`lily/Features/Shell/Services/ShellLists.swift`, `lily/Features/Groups/Views/GroupDetailView.swift`,
`GroupDetailView+Content.swift` (the pinned bar's create-tournament circle since 2026-11-29; `GroupDetailMenu.swift`
before, whose item left), `lily/Features/Groups/Models/GroupDetailSection.swift`,
`CreationWizardPolicy.Flags.current` (`lily/Features/Create/Models/CreationWizardPolicy.swift`, read at the
composition root in `lily/App/AppDependencies+Create.swift`), `lily/Features/Landing/Models/IntroSlide.swift`,
`lily/App/ShellCommands.swift`, and since 2026-12-04 `lily/Features/Events/Views/EventListView.swift`, which
hands Explore's tournaments to the map only while the flag is on), never inside these files (the one flag read
here is `TournamentDetailViewModel`
reading `AppConfig.FeatureFlags.chat`). Unit tests live under `lilyTests/Tournaments` (50 suite files); the dated
engineering notes are in
`docs/notes/tournaments.md`.

Since 2026-12-26 a confirmation names the score it confirms, the organiser may correct a confirmed score or a
walkover while the tournament runs and for a week after its end, a hand-added player is stored under the id the
add chose, and a private tournament hosted in a group follows the group's membership (Interfaces, Models,
Implementations, ViewModels and Views carry the entries).

## Subdirectories & Boundaries

- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - `TournamentRepository`, the sixteen `async throws`
  reads and writes every caller depends on (lists by scope, detail, create and update, entries and teams, the team
  management — a member added by name (2026-11-29; the captaincy hand-over of the same day, the seventeenth
  requirement, was removed 2026-12-01) — start,
  match result, confirm, dispute, walkover, schedule, cancel), `TournamentDraftEditing`, the sheet contract
  refining `DraftSubmitting` for the create and edit form, and (2026-11-29) `TournamentDetailCache` with
  `TournamentDetailPreloading`, the seam behind a detail's first frame. Protocols only; the rules live as doc comments.
- Models: [`./Models/EGM.md`](./Models/EGM.md) - the `nonisolated`, `Sendable` value types: the wire records
  (`Tournament`, `TournamentDetail`, `TournamentEntry`, `TournamentMatch`, `MatchSchedule`, `TournamentStanding`,
  `TournamentChange`) with synthesized Codable, the status enums, the `Encodable` payloads, `TournamentDraft` with its
  validation against `AppConfig.Tournaments`, the decision types (`TournamentRole`, `TournamentParticipation`,
  `TournamentPanelAction` (what the Explore map's panel offers, 2026-12-04), `TournamentPermissions`,
  `MatchActions`, `MatchWrite`), `RoundRobinStandings`, `BracketLayout` and the
  `TournamentSchedule` pairing generator. No I/O.
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `RemoteTournamentRepository` and
  `RemoteTournamentInviteRepository` over `APIClient` on the `/api/tournaments` routes, and the in-memory
  `MockTournamentRepository`, `MockTournamentInviteRepository` and `MockTournamentFixtures` (Kickers Cup, Tuesday
  Table Tennis, Padel Open, Moabit Badminton Open and, 2026-11-29, Tempelhof Sevens, where the caller captains a
  team with a hand-added player) that mirror the backend's refusals and keep the tournament rooms in `MockGroupRepository`
  in step. Sends once; retries belong to the view models. Since 2026-11-29 also `InMemoryTournamentDetailCache` (the
  session's bounded, in-memory details, swept at sign-out) and `TournamentDetailPreloader` (fetches the caller's own
  open team tournaments ahead, a bounded few per list answer, never one id twice at a time), each with a no-op twin.
- Services: [`./Services/EGM.md`](./Services/EGM.md) - `TournamentOpener`, which fetches a tournament named by a push
  notification and pushes its `TournamentDestination` (with an optional match) through
  `AppNavigation.openFromNotification`, logging and reporting a failure, staying quiet on cancellation; since
  2026-12-18 only for the caller who tapped (`PlaceKeeping`): an answer that comes after their session opens
  nothing and says nothing.
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md) - `TournamentListViewModel` (snapshots, freshness,
  change tracking, position head start, every kept answer offered to the preloader), `TournamentDetailViewModel`
  with its actions, entries, matches and standing extensions
  (a first frame from the detail cache unless the opener's copy is newer, 2026-11-29, else the preview; since
  2026-12-04 it also answers the Explore map's panel, `panelAction` and `show(_:)`; permissions,
  refetch after entry writes, read-back after an unknown match outcome through the view model's own `readBack`, every
  write framed by `WriteGate`),
  and the `CreateTournamentViewModel` and `EditTournamentViewModel` draft sheets (`CreateFlow`, `WriteGate`). Every
  dependency is a protocol or a shared store.
- Views: [`./Views/EGM.md`](./Views/EGM.md) - the carousel, Discover, group segment and cards; a tournament's page
  of the Explore map's pull-up panel (`TournamentMapPanelPage`, 2026-12-04: the facts with the way to the
  tournament's page, Join, Directions and Invite, a team sent to that page); the detail screen with
  its centered header (the caller's state as its status chip since 2026-12-01, the bar's notice before), facts and
  People cards, the caller's Your team card (roster management: invite, add by name, remove;
  2026-11-29; the captaincy hand-over — the card's Change captain menu of 2026-11-30, then a Make captain button
  on the teammate's own row — was removed 2026-12-01: the team's creator is its captain; a placeholder of its
  height while a previewed detail loads), bracket or standings
  and matches, the pinned action bar (chat and
  invite beside the join/create-team/leave control; redesigned 2026-11-27), the pushed entries list and the menu
  (Start, Edit, Report, Cancel: it manages the tournament, the bar holds what an entrant does; 2026-11-29); the match,
  schedule,
  team-name and add-player sheets; and the generic `TournamentDraftForm` behind the create and edit sheets. Permissions and
  participation gate every control; sheets mount their own `.errorPopup`; confirmations are centered alerts
  (2026-11-29); no button draws a spinner (`AsyncButton`, `DraftSubmitButton`; 2026-11-29).

### The room of a started tournament

Once registration is over a tournament's chat is left and come back to on its own, the entry untouched; the
organiser takes a player out of it and lets them back. Five requirements on `TournamentRepository`
(`Interfaces`), the mock's markers (`Implementations`), `TournamentRoomStanding`, `RoomRemoval` and three
permissions (`Models`), `TournamentDetailViewModel+Room` and `+RoomRemovals` (`ViewModels`), and in `Views` the
menu's "Leave chat", the bar's "Rejoin chat" where the chat was, the organiser's long press "Remove from chat"
or "Let back into chat" in the entries list, and the menu's "Removed from chat", a page of the players the
organiser took out. Where the caller stands to the room is Mine's word, else the room's own
(`RoomChatOpener.isMember(ofRoom:)`); whom the organiser took out is the backend's list, read with the detail.
Letting a player back puts nobody into the chat and tells nobody: the player rejoins by themselves.
