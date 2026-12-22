# Groups

Source: `lily/Features/Groups/`

## Overview

The Groups feature of iskra: communities a user founds, discovers, joins and runs, plus the other things the
backend keeps as groups of another `kind`: direct conversations (`direct`), tournament rooms (`tournament`), event
rooms (`event`) and, since 2026-12-01, group chats (`group_chat`), whose kind, caption and access rules live here
while their own routes and screens are [GroupChats](../GroupChats/EGM.md). The
folder holds no source files of its own; its seven subfolders follow the project's feature-and-layer layout.
Protocols (`Interfaces`) separate callers from the `Remote*` and `Mock*` repositories (`Implementations`); `Models`
are `nonisolated` wire and rule types (`SportGroup`, `GroupDraft` validation, `GroupAccess` role rules); `State`
holds the caller's long-lived stores, with `MyGroupsStore` the one source of the caller's groups; `ViewModels` run the
screens and their writes (one `TRY_AGAIN` repeat, refetch on an unknown outcome, errors through
the shared `ErrorCenter`); `Views` are the SwiftUI screens, sheets, rows and
the `groupDestinations` navigation modifier. All of it runs without a backend behind the mocks, and its unit suites
live under `lilyTests/Groups` (`./scripts/ci.sh unit`).

Since 2026-12-22 (photos, `docs/notes/photos.md`) a `GroupMember` and a `Counterpart` carry the person's photo
(`avatar`), drawn on the roster's rows, the People card's stack and a conversation's row in the Chats list;
`Account.photosEnabled` and `MeStore.photosEnabled` say whether the backend takes photos; `ReportTarget` has a
fifth kind, a coach's photo (`coachPhoto`, named `<coachId>/<photoId>`); and the mocks give the world's people
drawn portraits and the caller the photo they set. Models, State, Implementations and Views carry the entries.
Since the same day's follow-up `ReportTarget` has a sixth, `avatar`, a person's profile photo, named by the
person's id with no room; a report answered `PHOTO_NOT_FOUND` is told as a photo that is gone (`AppError.photo(.gone)`),
which the report sheet logs at warning; and the mock refuses a report of the caller's own photo and of one that
is not shown. Models, Implementations and ViewModels carry those entries.

## Subdirectories & Boundaries

- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - the six protocols: `GroupRepository` (reads, membership
  and role writes, idempotent `create` on `GroupDraft.clientId`), `InviteRepository`, `MeRepository` (the account,
  the terms, and account deletion: the advisory plan preview plus the asynchronous-accepted delete),
  `ModerationRepository`, the class-bound `RoomActivityRecorder` the chat layer calls, and `GroupDraftEditing`
  (refining `DraftSubmitting`) so create and edit share one form.
- Models: [`./Models/EGM.md`](./Models/EGM.md) - twenty-eight files of `nonisolated` value types: `SportGroup` and its
  copy builders (`mineOrder`, `noting`, `dropping`, `renamed(to:)`), `GroupKind: WireNamedKind` with `groupChat` and
  `unknown`, roster and membership
  types, the request bodies that omit optionals, `GroupDraft` validated against `AppConfig.Groups` (name 3...60,
  description 500), `GroupAccess` (who may join, leave, edit, delete, invite, remove, ban, report; `groupChat(role)`
  with `canAddPeople` for a group chat), `GroupDetailSection`,
  `GroupConfirmation`, navigation and report values, `CandidateListContent` with `[InviteCandidate].matching(_:)`
  (the people sheets' list states and name search), and the account-deletion wire pair (`DeletionPlan`,
  `DeletionSettle`).
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `Remote*` repositories over
  `/api/groups`, `/api/groups/{id}/...`, `/api/me`, `/api/reports` and `/api/blocks` with per-route fallback errors
  and no retry of their own; `Mock*` repositories and `MockGroupFixtures` (six Berlin communities, Marta's
  conversation, tournament and event rooms, the fixture group chat) replaying Laurel's refusals and orders in
  memory, the group-only routes refusing a group chat (`requireGroupRoute`) while leave and delete let it through
  (`requireGroupOrChatRoute`).
- Services: removed 2026-11-08 with the terms gate — `GroupErrorReporter` existed to raise the terms sheet on
  `.termsRequired`; every view model reports to the shared `ErrorCenter` directly now.
- State: [`./State/EGM.md`](./State/EGM.md) - `MyGroupsStore` (per-caller `groups-mine` snapshot, 60 s freshness
  with a 10 s retry hold, `mineOrder` kept on local edits and room messages, `ChangeTracker` bumps),
  `MeStore` (the caller's account) and `BlockListStore` (replace-never-merge block list), all `SessionObserver`s
  cleared on sign-out.
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md) - eight `@Observable` view models: create and edit drafts,
  Discover (300 ms debounce, 40-character query cap, 1.5 s position head start, cursor paging, plain-browse snapshot),
  the detail's join/leave/delete with refetch on an unknown outcome, the loader behind an event badge, the roster's
  role-gated actions (the banned list loaded only by those who can ban, `MembersViewModel.showsBans`), the invite
  and report sheets.
- Views: [`./Views/EGM.md`](./Views/EGM.md) - the Discover screen, cards, carousel and tiles; the group detail with
  its centered header, People card, access-driven pinned action bar (invite, create a game, create a tournament and
  the join or Open chat primary), menu (Edit, Report, Leave, Delete: it manages the group and repeats nothing of the
  bar's, 2026-11-29) and segments (redesigned 2026-11-27) and
  the pushed `GroupMembersView`, which owns the remove/ban confirmation (a centered alert since 2026-11-29); the
  shared draft form and sheets; the
  invite and report sheets and the shared `CandidateListView`; rows; and
  `View.groupDestinations(dependencies:onTournamentChange:)`, which routes a
  conversation to the profile, a room to the tournament or the event and a group chat to its info screen, never to
  `GroupDetailView`.
