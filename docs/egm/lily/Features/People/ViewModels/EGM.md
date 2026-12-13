# People ViewModels

Source: `lily/Features/People/ViewModels/`

## Overview

`UserProfileViewModel` is the model of another person's profile screen: it loads a `UserProfile` through
`UserRepository`, exposes a three-case `State`, and offers one write, `message()`, which starts (or answers again) the
direct conversation with the person, puts it into Mine and hands the conversation to the view through
`openedConversation`, which pushes its chat on the profile's own stack, so Back returns to the profile. Since
2026-12-06 (slice Y2 of the coaches plan) the write itself is `ConversationStarting`'s
([Interfaces](../Interfaces/EGM.md); `ConversationStarter` in [Implementations](../Implementations/EGM.md) holds
the `WriteGate` and the Mine insert this class held until then), shared with a coach's page and the Coaching
pane. A failed load goes to the
shared `ErrorCenter` under the `.groups` log category. The screen is in [Views](../Views/EGM.md).

## Interface

- `@Observable final class UserProfileViewModel` `[lily/Features/People/ViewModels/UserProfileViewModel.swift:UserProfileViewModel]`;
  `init(destination: UserProfileDestination, repository: any UserRepository, identity: any IdentityProvider, conversations: any ConversationStarting, errorCenter: ErrorCenter, logger: any Logging)`
  (2026-12-06: `conversations` in place of `myGroups: MyGroupsStore` and `tryAgainDelay:`, which went to
  `ConversationStarter`).
- `enum State: Equatable { case loading; case loaded(UserProfile); case failed }`
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:UserProfileViewModel.State]`.
- `phase: LoadPhase` ([Changes](../../../Core/Changes/EGM.md); `.waiting`, `.arrived` or `.failed`, never
  `.gone`), the state without the profile it carries (2026-12-10): what the screen's `arrivalFade(on:)` is keyed
  by `[lily/Features/People/ViewModels/UserProfileViewModel.swift:phase]`.
- `destination: UserProfileDestination`; read-only `state` (starts `.loading`; the read-only
  `isStartingConversation` left 2026-12-11, with the starter's own guard);
  `var openedConversation: SportGroup?` (set by a successful `message()`, cleared by SwiftUI when the reader pops the
  chat; the view binds it to a `navigationDestination(item:)`); `userID`
  (`destination.userId`), `displayName` (`profile?.displayName ?? destination.displayName`), `profile: UserProfile?`
  (the payload of `.loaded`), `isSelf` (`identity.currentUserID == userID`), `canMessage`
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:UserProfileViewModel]`.
- `func load() async`, `func message() async`; private `hasLoggedOpen`, `logOpenOnce()` (the private `gate:
  WriteGate` left 2026-12-06).

## Invariants

- Message is offered only while `AppConfig.FeatureFlags.chat` is on (without chat there is no conversation to open;
  before 2026-11-05 the flag-off path pushed the direct group on Home, which rendered the same profile again), a user is
  signed in, the profile is not the caller's own and `destination.context == .standalone` (from a chat the conversation
  is one Back away)
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:canMessage]`,
  `[lily/Features/People/Models/UserProfileDestination.swift:UserProfileDestination]`.
- `message()` guards `canMessage` alone since 2026-12-11 and keeps no busy flag: a second tap while a
  conversation is opening is dropped by the starter, which opens one at a time and answers `nil` meanwhile
  ([Implementations](../Implementations/EGM.md)), so one request goes out and nothing opens twice
  (`UserProfileViewModelTests.aSecondTapWhileOneRunsIsDropped`). Until then this class held the guard itself
  (`!isStartingConversation`, set and reset with `defer`)
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:message]`.
- `message()` awaits `conversations.start(with: userID)` and sets `openedConversation` only when it answers a
  conversation, which is then already in Mine (and on the Chats tab) before its chat opens in place; a `nil`
  answer (a failure the starter reported, a cancellation or, since 2026-12-11, a start dropped while another is
  out) changes nothing here (2026-12-06; until then the
  order ran inside this class's own gate: `repository.startConversation(with:)`, `myGroups.add(conversation)`,
  the log line, `openedConversation = conversation`) `[lily/Features/People/ViewModels/UserProfileViewModel.swift:message]`.
- `load()` logs the open once per instance however often the view's `.task` restarts, sets `.loading` only when no
  profile is held, and on a failure keeps a loaded profile on screen (`.failed` only when `profile == nil`); a
  cancellation is silent `[lily/Features/People/ViewModels/UserProfileViewModel.swift:load]`,
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:logOpenOnce]`.
- `phase` moves only when the case of `state` does: a profile reloaded with other values stays `.arrived`,
  while its request is out and once it answered, so the screen swaps nothing under the reader
  (`UserProfileViewModelTests.thePhaseFollowsTheStateWithoutTheProfile`, read while the reload is held)
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:phase]`.
- This class holds no `WriteGate` since 2026-12-06: the gate, its `.groups` category, the one `TRY_AGAIN` repeat
  and the report to the popup are `ConversationStarter`'s ([Implementations](../Implementations/EGM.md))
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:init]`.
- `UserProfile.bio`, `sharedGroups`, `sharedEvents` and `sharedTournaments` pass through untouched: no filtering or
  sorting here
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:UserProfileViewModel]`.
- Main-actor isolated by the target's default.

## Side Effects

- `repository.profile(userID:)` on every `load()`; `conversations.start(with: userID)` from `message()`
  (2026-12-06), behind which the injected starter sends `startConversation`, adds the conversation to Mine, logs
  "Conversation <id> started with <id>" and reports a failure
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:load]`,
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:message]`.
- `errorCenter.report(error)` on a failed load; a failed write is reported by the starter, not here
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:load]`.
- Logging under `.groups`: info "Profile <id> opened" once, error
  "Loading profile <id> failed" `[lily/Features/People/ViewModels/UserProfileViewModel.swift:logOpenOnce]`,
  `[lily/Features/People/ViewModels/UserProfileViewModel.swift:load]`.
- No `Task {}` spawns and no `.errorPopup` mounts; the failed load's report is its one direct `ErrorCenter` call
  since 2026-12-06.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/People/UserProfileViewModelTests.swift`, which builds the view model
  over a real `ConversationStarter` since 2026-12-06, so its message tests still walk the gate and the Mine
  insert; the starter's own suite is `lilyTests/People/ConversationStarterTests.swift`). Since 2026-12-11
  `aSecondTapWhileOneRunsIsDropped` holds the repository's request, not a flag of this class: the second
  `message()` sends nothing and opens nothing, and the first opens its chat once released, with no popup.
