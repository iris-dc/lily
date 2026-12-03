# Features

Source: `lily/Features/`

## Overview

The fourteen user-facing features of iskra, one folder each, every folder split by layer
(`Models`, `Interfaces`, `Implementations`, `ViewModels`, `Views`, and where needed `State` and `Services`).
This folder holds no source files of its own. Within a feature, data flows Views -> ViewModels -> Interfaces ->
Implementations -> Laurel, with Models shared by every layer; callers depend on the protocols in `Interfaces`, and
the concrete `Remote*` and `Mock*` types are wired only in `lily/App/AppDependencies` (contract:
[`../App/EGM.md`](../App/EGM.md)). The shared machinery the features build on (networking, auth, realtime, changes
and freshness, UI components) lives in `lily/Core` ([`../Core/EGM.md`](../Core/EGM.md)); copy, limits, tokens and
identifiers in `lily/Config` ([`../Config/EGM.md`](../Config/EGM.md)).

Three features keep named switches in `AppConfig.FeatureFlags` (plain `true` in every configuration since the AppSync
transport landed): Groups, Chat (with
conversations and the inbox) and Tournaments. The flags are read by the callers that show or route to a gated
feature (Shell, Events, Create (`CreationWizardPolicy.Flags.current`), the Landing intro slides, `ShellCommands`
and `AppNavigation` outside this folder); inside the
gated features themselves they are read by Groups (`GroupDetailSection`, `GroupDetailViewModel`, `GroupDetailView`
and its `+Content` extension — the pinned bar's create-tournament circle since 2026-11-29, `GroupDetailMenu`
before — for the chat and tournaments flags) and by `TournamentDetailViewModel` (the chat flag). Every
feature runs without a backend behind its mocks, and every feature has a unit-test folder of the same name under
`lilyTests/`; `./scripts/ci.sh unit` runs them all.

## Subdirectories & Boundaries

- Landing: [`./Landing/EGM.md`](./Landing/EGM.md) - the first screen for a signed-out visitor: a vertical paging intro
  of framed miniature screens over the aurora, with "Explore events" (guest) and "Sign in" pinned under every slide.
- SignIn: [`./SignIn/EGM.md`](./SignIn/EGM.md) - the sign-in sheet, its options page (which a guest's profile sheet
  pushes on its own stack instead of presenting the sheet, 2026-12-03) and the email + password form; every credential
  call goes through `SessionController` (`lily/Core/Auth`), validation through `CredentialsValidator`.
- Shell: [`./Shell/EGM.md`](./Shell/EGM.md) - the `TabView` of Home, Explore and Chats (flag-gated) with the profile
  as a sheet behind the corner control on every tab root (the Profile tab removed 2026-11-07), the Home
  root and overview, and the two app-lifetime services behind them: `ShellLists` (owns the Home and Explore list view
  models) and `ShellSync` (the ordered per-user sync chain). The screens inside the tabs belong to other features.
- Events: [`./Events/EGM.md`](./Events/EGM.md) - finding sport events near the user, joining and leaving them, creating
  and editing one's own, over `/api/events`; `EventListViewModel` owns a list and its freshness, `EventDetailViewModel`
  the join and leave rules.
- Create: [`./Create/EGM.md`](./Create/EGM.md) - the paged creation wizard, the one create flow for events,
  groups and tournaments (slice 3 of the creation-wizard plan, 2026-11-11): `CreationKind` and the seed, the
  flags-by-context opening matrix (`CreationWizardPolicy`, pure, no auth input), the per-kind step lists with their
  exhaustive issue partitions and Next gating (`CreationSteps`); the page-facing protocol (`Interfaces/`), the
  wizard shell model (`CreationWizardModel`, `State/`) and the chrome with the per-kind one-idea glass pages
  (`Views/`, `Views/Event|Group|Tournament/`). Every create entry — Explore's "+", the ⌘ shortcuts, a group
  screen's buttons and Home's per-segment create button (2026-11-14) — walks it; the single-page forms stay for edit.
- Groups: [`./Groups/EGM.md`](./Groups/EGM.md) - communities a user founds, discovers, joins and runs, plus the
  other things the backend keeps as groups of another kind: direct conversations (`direct`), tournament rooms
  (`tournament`), event rooms (`event`) and group chats (`group_chat`, 2026-12-01); `MyGroupsStore` is the one source
  of the caller's groups; every screen reports failures to the shared
  `ErrorCenter` (the `GroupErrorReporter` seam went with the terms gate, 2026-11-08).
- GroupChats: [`./GroupChats/EGM.md`](./GroupChats/EGM.md) - group chats (2026-12-01): private, named rooms of 3 to
  50 people started from the Chats tab's compose button, the people added directly from the caller's invite
  candidates; a chat is a group of kind `group_chat`, so this folder holds only what a chat has of its own —
  `GroupChatRepository` (create, candidates, add, rename and, since 2026-12-02, the invite link's read, reset,
  preview and join over `/api/group-chats`), the compose, add-people, rename and invite link sheets, the join sheet
  a link opens from the root and the info screen — while the room itself is Chat's and leaving, removing and deleting stay on
  `GroupRepository`; no feature flag of its own.
- Chat: [`./Chat/EGM.md`](./Chat/EGM.md) - the Chats tab and one open room: transcript, composer, replies, polls, pins,
  attachments and the full-screen viewer; the room cache (`ChatHistoryCache`) is the truth the realtime controller and
  `ChatViewModel` both write; a chat coming back on screen reads what its info screen did to the room from Mine
  (`resumeFromMine`, 2026-12-01).
- Inbox: [`./Inbox/EGM.md`](./Inbox/EGM.md) - the iskra conversation pinned on the Chats tab with group and tournament
  invites and game and match reminders, from `/api/me/inbox` into `InboxStore`, the one source, cleared on sign-out.
- People: [`./People/EGM.md`](./People/EGM.md) - every person named in the app opens a profile with a Message button,
  their bio, and the groups, games and tournaments in common; Message opens a direct conversation, a two-member group of
  kind `direct` derived once per pair.
- Tournaments: [`./Tournaments/EGM.md`](./Tournaments/EGM.md) - organiser-run single-elimination or round-robin
  competitions with entries and teams, a room of their own, brackets or standings, player-reported results and
  organiser-run disputes, walkovers and scheduling; the repositories send exactly once, the `TRY_AGAIN` repeat lives in
  the view models' `WriteGate` and `CreateFlow`; a detail's first frame comes from the session's in-memory detail
  cache, which a preloader fills ahead for the caller's own open team tournaments (2026-11-29; a hint, the screen
  still loads).
- Profile: [`./Profile/EGM.md`](./Profile/EGM.md) - the profile sheet (presented from the shell's corner button since
  2026-11-07) and the caller's backend profile: the name other players see (chosen on a card and the page it pushes;
  the backend's "Player" until the user picks one) and the "About you" bio (a card and page of its own) with a link
  into `SettingsScreen` (language, currency, the contact card, the legal links and Sign out; 2026-11-07), or the guest
  prompt with the language, currency and contact rows inline; `ProfileStore` is the one source of that profile over
  `ProfileRepository` (`GET` and `PUT /api/profile`); the profile also holds the caller's interests, shown and edited
  on a card of the Interests feature. Everything the sheet opens is a page pushed on its stack, never a second sheet
  (2026-12-03, one layer of sheets; the editors, the contact form, the delete flow and the guest's sign-in were sheets
  over it before).
- Interests: [`./Interests/EGM.md`](./Interests/EGM.md) - the sports a user says they are into (2026-12-01): asked
  once, of an account that registers on this device (2026-12-02; an account that existed and signs in is never
  asked), on a page the root draws over the shell, its tabs emptied under it (`InterestsPrompt` decides
  when: a new account whose profile has no `interests`, and only while the shell is not in use — after a
  registration on the landing, which it holds while the profile is read, on the backend's answer, or on the first
  frame of a later launch, on the device's word: a pending flag the registration left with the session's snapshots
  and no answer in the profile snapshot; a guest who registers inside the shell is never interrupted and is asked on
  the next launch; closing the page is final; `ShellSync` waits for a landing registration's
  check before anything loads, and holds Explore's preload and the notification permission offer until the page
  goes),
  said or changed from the "Interests" card on Profile and the page it pushes;
  one picker serves both. No data layer of its own: the choice is read and written through Profile's `ProfileStore`
  (`PUT /api/profile` with the interests alone), and a saved change makes the events, groups and tournaments lists
  reload, since Laurel orders them by it.
- Feedback: [`./Feedback/EGM.md`](./Feedback/EGM.md) - the contact form (reached from Settings when signed in, from
  the guest profile root otherwise): a question, feedback or bug report posted once to `POST /api/feedback`.
- Moderation: removed 2026-11-08 (owner decision: the app never prompts to accept terms) — the folder held only
  the terms gate (`TermsSheet`, `TermsViewModel`); reporting and blocking live in Groups, the sign-up agreement
  footnote in SignIn, the legal reading screens in Profile.
