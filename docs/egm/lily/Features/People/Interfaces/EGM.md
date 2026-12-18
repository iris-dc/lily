# People Interfaces

Source: `lily/Features/People/Interfaces/`

## Overview

The people boundary: `UserRepository` names the two operations the People feature needs, another user's profile as the
caller may see it and the direct conversation with that user. `UserProfileViewModel` depends on this protocol; the
remote and mock types live in [Implementations](../Implementations/EGM.md), the values in [Models](../Models/EGM.md).
Since 2026-12-06 (slice Y2 of the coaches plan) a second protocol, `ConversationStarting`, is what a screen that
offers to write to a person calls: a profile's "Message" (`UserProfileViewModel`), a coach's chat circle
(`CoachPageViewModel`) and the Coaching pane's chat with the person who booked (`CoachingDashboardViewModel`, both
in `lily/Features/Coaches/ViewModels`) open the conversation through it, where the profile's view model ran the
write itself before.

## Interface

- `protocol UserRepository` `[lily/Features/People/Interfaces/UserRepository.swift:UserRepository]` (main-actor
  isolated by the target's default):
  - `func profile(userID: String) async throws -> UserProfile`: throws `AppError.userNotFound` for an unknown or
    deleted account (doc comment).
  - `func startConversation(with userID: String) async throws -> SportGroup`: the direct conversation, a two-member
    private group created on the first call and answered as it is on every later one (the backend derives one id per
    pair), so a repeat is safe (doc comment).
- `protocol ConversationStarting` (2026-12-06)
  `[lily/Features/People/Interfaces/ConversationStarting.swift:ConversationStarting]` (main-actor isolated by the
  target's default), one requirement, not throwing:
  - `func start(with userID: String) async -> SportGroup?`: the direct conversation with `userID`, or `nil`.
  Its conformer is `ConversationStarter` ([Implementations](../Implementations/EGM.md)); the test double is
  `FakeConversationStarter` (`lilyTests/Support/CoachScreenDoubles.swift`).

## Invariants

- Doc-comment contract only, no executable guards: failures arrive as `AppError`, ready for the popup;
  `startConversation` is idempotent per pair `[lily/Features/People/Interfaces/UserRepository.swift:UserRepository]`.
- `ConversationStarting.start(with:)` (2026-12-06, doc-comment contract): a conversation it answers is already in
  Mine, so the Chats tab lists it too; `nil` means a failure, which was already reported, or a cancellation, so
  the caller reports nothing itself. Since 2026-12-11 the implementation drops a second start while one is out,
  so a caller keeps no busy flag of its own; it pushes the chat the answer names
  `[lily/Features/People/Interfaces/ConversationStarting.swift:ConversationStarting.start(with:)]`.
- `ConversationStarting.start(with:)` (2026-12-18, the fixes before the merge; the protocol's file did not change):
  its conformer answers `nil` in one more case, a conversation the backend answered after the caller's session, which
  is then not in Mine either ([Implementations](../Implementations/EGM.md)). A caller treats it as every other `nil`
  and opens nothing
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start(with:)]`.

## Side Effects

- None: protocol declarations only.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/People` exercises both implementations through this protocol;
  `ConversationStarting`'s contract is pinned on its conformer by `lilyTests/People/ConversationStarterTests.swift`).
