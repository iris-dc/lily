# People

Source: `lily/Features/People/`

## Overview

The people feature: every person named in the app opens a profile (initials, name, a Message button, what they wrote
about themselves, and what the caller shares with them: groups, games and tournaments), and Message opens a direct
conversation, a two-member private group of kind `direct` that the
backend derives once per pair. Data flows from `UserRepository` (`GET /api/users/{id}`, `POST /api/conversations`)
through `UserProfileViewModel` to `UserProfileView`; a new conversation goes into `MyGroupsStore` and its chat is pushed
on the stack the profile is on, so Back returns to the profile. Since 2026-12-06 (slice Y2 of the coaches plan)
starting the conversation is a service of its own, `ConversationStarting` and its `ConversationStarter`, which the
profile's view model, a coach's page (`CoachPageViewModel`) and the Coaching pane, where a coach writes to the
person who booked (`CoachingDashboardViewModel`; both in [`../Coaches/EGM.md`](../Coaches/EGM.md)), all call. No
source files live at this level; the five subdirectories below hold them.

Since 2026-12-22 a `UserProfile` carries the person's photo (`avatar`), which the profile's header circle draws
once the profile has answered, and `PersonRow` takes a photo for the rosters and the participants that have one;
a person's photo opens nothing (`docs/notes/photos.md`). Since the same day's follow-up it can be reported from
the profile: the bar of a profile that shows a photo has a menu with "Report photo" for anyone signed in but the
person (`UserProfileViewModel.canReportPhoto`), which raises Groups' report sheet for `ReportTarget.avatar(of:)`,
the person's id; no shared group or game is asked for, since any signed-in caller can already read the profile.

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `UserRepository` with `profile(userID:)` (throws
  `AppError.userNotFound`) and `startConversation(with:)` (idempotent per pair); `ConversationStarting`
  (2026-12-06) with `start(with:)`, the conversation already in Mine or `nil` after a reported failure or a
  cancellation.
- Models: [./Models/EGM.md](./Models/EGM.md) - `UserProfile` (name, `bio?`, the three shared lists), `GroupSummary`
  (with `caption` and `ref: EventGroupRef`), `EventSummary` (with `caption`), `TournamentSummary` (with `caption` and
  `destination: TournamentDestination`), `StartConversationPayload`, `UserProfileDestination` (with `GroupDetailContext`),
  and `Tombstone` (the deletion contract's flag mapped once to the localized "Deleted user" and its fixed mark).
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemoteUserRepository` (`GET /api/users/{id}`,
  `POST /api/conversations`) and `MockUserRepository` serving profiles from the group mock's rosters and, since
  2026-12-06, of the people the mock coaches world names (the shared
  history from the event and tournament mocks, the bios from `MockUserFixtures`) and conversations as its direct groups;
  `ConversationStarter` (2026-12-06), which sends `startConversation` through a `WriteGate`, repeats one
  `TRY_AGAIN`, puts the conversation into `MyGroupsStore` and reports a failure to the popup; since 2026-12-18, the
  fixes before the merge, it keeps nothing of a conversation answered after the caller's session (no insert into Mine,
  `nil` back), by the shell's place check (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`).
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `UserProfileViewModel`: `State` (loading, loaded, failed),
  `canMessage` (chat on, signed in, not yourself, standalone context), single-flight `message()` through
  `ConversationStarting` (its own `WriteGate` until 2026-12-06),
  whose success the view pushes as the chat on the profile's own stack (`openedConversation`).
- Views: [./Views/EGM.md](./Views/EGM.md) - `PersonRow`, `SharedGroupRow`, `SharedEventRow`, `SharedTournamentRow`,
  `UserProfileView` with the pinned Message bar, the bio and the three shared sections.
- Since 2026-12-19 (iskra Premium, [`../Premium/EGM.md`](../Premium/EGM.md)): `UserProfile.premium` (absent on
  the wire reads as false), which the mock answers true for Marta; on a member's profile `UserProfileView` draws
  the ring and the chip (on the caller's own by the Premium store's word, not the profile's), and for a signed-in
  caller who is no member the chip is a button that opens a small sheet and then the Premium offer.
