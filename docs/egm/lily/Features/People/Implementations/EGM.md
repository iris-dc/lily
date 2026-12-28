# People Implementations

Source: `lily/Features/People/Implementations/`

## Overview

The two `UserRepository` types. `RemoteUserRepository` sends one `APIRequest` per method to Laurel through
`APIClient.send(_:failingWith:)`. `MockUserRepository` serves profiles from the other mocks: a person is whoever any
roster of the group mock names or, since 2026-12-06, the coaches fixtures name (a coach, a client, a reviewer:
`MockCoachFixtures.displayName(ofUser:)`, so a coach's chat circle and a booker's name open a person in a mock
run), their bio a `MockUserFixtures` line (the caller's own is the profile mock's), the groups
in common the caller's communities whose roster names them, the games together the caller's joined games (event mock)
whose participants name them, the tournaments together the tournament mock's rooms both are in; conversations are the
group mock's direct groups. So previews, UI tests and `-mock-events` runs need no backend. Since 2026-12-06 (slice
Y2 of the coaches plan) the directory also holds `ConversationStarter`, the one `ConversationStarting`: it starts
a direct conversation through a `UserRepository`, with the `WriteGate` and the Mine insert that
`UserProfileViewModel.message()` held itself until then, so a profile, a coach's page and the Coaching pane share
them. Since 2026-12-11 it also starts one conversation at a time: a start asked for while another is out is
dropped there, so no screen keeps a busy flag of its own, and a starter is one screen's own.

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/inbox-people-and-push.md`, the entry of that
date) `ConversationStarter` is handed the shell's place check (`PlaceKeeping`, `lily/Core/Navigation/Interfaces`).
Before, a conversation the backend answered after the caller had signed out went into Mine all the same, which by then
was the next person's: the other person's name and the conversation's last line stood in their Chats list and in their
snapshot on the device until Mine was read again. Now nothing of an answer for a previous caller is kept: no insert,
and `nil` back. No file was added.

## Interface

- `final class RemoteUserRepository: UserRepository`
  `[lily/Features/People/Implementations/RemoteUserRepository.swift:RemoteUserRepository]`: `init(client: any APIClient)`;
  `profile(userID:)`, `startConversation(with:)`.
- `final class MockUserRepository: UserRepository`
  `[lily/Features/People/Implementations/MockUserRepository.swift:MockUserRepository]`:
  `init(groups: MockGroupRepository, events: MockEventRepository, tournaments: MockTournamentRepository,
  profiles: MockProfileRepository, identity: any IdentityProvider, logger: any Logging)`; `profile(userID:)`,
  `startConversation(with:)`; private `displayName(ofUser:)` (2026-12-06: the group mock's name for the id, else
  `MockCoachFixtures.displayName(ofUser:)`), `bio(of:isSelf:)`, `summaries(_:)`, `sharedEvents(with:isSelf:)`,
  `sharedTournaments(with:isSelf:)`, `involves(_:_:)`, `latestFirst(_:by:)`.
- `nonisolated enum MockUserFixtures` `[lily/Features/People/Implementations/MockUserFixtures.swift:MockUserFixtures]`:
  `bio(of userID: String) -> String?`, the fixture bios by name (Marta, Jonas, Dev; Marta's is Laurel's contract
  sample's line), nothing for anyone else. Since 2026-12-19 also `isPremium(_ userID: String) -> Bool`: whether
  the id is one of the fixture people who are founding members (who have Premium, in the words of 2026-12-20),
  Marta alone, by `MockGroupFixtures.memberID(for:)`
  `[lily/Features/People/Implementations/MockUserFixtures.swift:MockUserFixtures.isPremium]`.
- `final class ConversationStarter: ConversationStarting` (2026-12-06)
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter]`: `init(repository: any
  UserRepository, myGroups: MyGroupsStore, errorCenter: ErrorCenter, logger: any Logging, tryAgainDelay: Duration =
  AppConfig.API.tryAgainDelay)` (since 2026-12-18, the fixes before the merge, also `places: any PlaceKeeping`, after
  `myGroups`; the entry of that date); `start(with userID: String) async -> SportGroup?`; private `gate: WriteGate`
  and,
  since 2026-12-11, private `isStarting`.
  Built per screen by `AppDependencies.makeConversationStarter()` (`lily/App/AppDependencies+People.swift`): for
  a profile, for a coach's page and, since 2026-12-11, inside each `SessionMessenger`
  (`AppDependencies.makeSessionMessenger()`, `lily/App/AppDependencies+Sessions.swift`), which the Coaching pane,
  My sessions, Home's next-session card and a session's page each get their own of.
- `ConversationStarter` (2026-12-18, the fixes before the merge)
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter]`: `init(repository: any
  UserRepository, myGroups: MyGroupsStore, places: any PlaceKeeping, errorCenter: ErrorCenter, logger: any Logging,
  tryAgainDelay: Duration = AppConfig.API.tryAgainDelay)`; `places` is private and has no default.
  `AppDependencies.makeConversationStarter()` passes `AppDependencies.places`
  `[lily/App/AppDependencies+People.swift:AppDependencies.makeConversationStarter]`,
  `[lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping]`. `start(with:)` keeps its signature.

## Invariants

- Remote: a profile failure falls back to `AppError.profileUnavailable`, a conversation failure to
  `AppError.conversationFailed` `[lily/Features/People/Implementations/RemoteUserRepository.swift:profile]`,
  `[lily/Features/People/Implementations/RemoteUserRepository.swift:startConversation]`.
- Mock: both methods require `identity.currentUserID`, else throw `AppError.sessionExpired`
  `[lily/Features/People/Implementations/MockUserRepository.swift:profile]`,
  `[lily/Features/People/Implementations/MockUserRepository.swift:startConversation]`.
- Mock profile: the caller's own id answers their own communities, games and tournaments under
  `AppBranding.Groups.Create.mockOwnerName`, with the bio the profile mock holds, as the backend does; an id no roster
  and no coaches fixture names throws `AppError.userNotFound`; the shared groups are the caller's `isCommunity` groups (from
  `groups.groups(in: .mine, cursor: nil, near: nil)`) whose roster holds the user with a role other than `.banned`, so
  a direct conversation is never a group in common `[lily/Features/People/Implementations/MockUserRepository.swift:profile]`.
- Mock history: the games together are the caller's `.joined` events whose `participants(eventId:)` name the user (the
  host included); the tournaments together are the tournament mock's `details` whose room the caller is in
  (`isInRoom`) and which the user organises or has an entry in, `resolved` and with `.cancelled` dropped; both lists are
  sorted latest start first and cut to `AppConfig.People.maxSharedHistory`, as Laurel answers them
  `[lily/Features/People/Implementations/MockUserRepository.swift:sharedEvents]`,
  `[lily/Features/People/Implementations/MockUserRepository.swift:sharedTournaments]`,
  `[lily/Features/People/Implementations/MockUserRepository.swift:latestFirst]`.
- Mock summaries are sorted by name, as the backend answers them
  `[lily/Features/People/Implementations/MockUserRepository.swift:summaries]`.
- Mock conversation: messaging yourself throws `AppError.conversationFailed`; a user no roster and no coaches
  fixture names throws `AppError.userNotFound`; otherwise `groups.startDirect(with:name:)` answers the direct group
  under the name found `[lily/Features/People/Implementations/MockUserRepository.swift:startConversation]`.
- Who the mock knows (2026-12-06): `displayName(ofUser:)` asks the group mock's rosters first and the coaches
  fixtures second (a coach by its template's id, a client or a reviewer by `MockCoachFixtures.personID`, the id
  scheme the group mock gives people), so a person both name keeps the roster's name. It reads the fixtures, not
  the run's coaches world: the people are known whether or not the run has one
  `[lily/Features/People/Implementations/MockUserRepository.swift:displayName]`,
  `[lily/Features/Coaches/Implementations/MockCoachFixtures.swift:displayName]`.
- `ConversationStarter.start(with:)` (2026-12-06): order inside the gate: `repository.startConversation(with:)`,
  then `myGroups.add(conversation)`, then the log line, then the answer is kept, so the conversation is in Mine (and
  on the Chats tab) before the caller opens its chat (since 2026-12-18, the fixes before the merge, only for the
  caller who asked: between the request and the insert the caller is checked, and a conversation answered after their
  session is not put into Mine and `nil` is answered; the entry of that date). The answer is the conversation only
  when the gate's
  work ran through; a failure or a cancellation answers `nil`. The `WriteGate` is built with category `.groups`,
  `tryAgainDelay` (400 ms by default) and `report: { errorCenter.report($0) }`, `isExpected` left at its default,
  so every failed write logs at error; the gate repeats one `TRY_AGAIN` through `LostRace.attemptTwice`, which is
  safe because the backend keeps one conversation per pair, and is silent on a cancellation. Single flight is
  the starter's own since 2026-12-11 (the caller's before): `start(with:)` first checks `isStarting`, and while
  another start is out, for the same person or anyone else, it sends nothing, shows no popup, logs one debug
  line and answers `nil`; otherwise it sets the flag and clears it with `defer`, so a start that failed or was
  cancelled leaves the starter free for the next tap. Why here: the screen that asked opens the chat the answer
  names, and a second tap must not open one more over it. A starter is therefore one screen's own and never
  shared between screens, whose starts would drop each other
  (`ConversationStarterTests.aStartAskedForWhileAnotherIsOutIsDropped`, `aStartThatDidNotAnswerFreesTheStarter`)
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start(with:)]`,
  `[lily/Core/Networking/WriteGate.swift:WriteGate.run]`, `[lily/Config/AppConfig.swift:AppConfig.API.tryAgainDelay]`.
- All three classes are main-actor isolated by the target's default.
- `ConversationStarter.start(with:)` and the caller (2026-12-18, the fixes before the merge): the place is taken
  before the gate runs (`places.stand()`, after the single-flight check), and inside the gate, straight after
  `repository.startConversation(with:)` answers, `places.isStillCaller(at:orDrop:)` is asked, naming "Conversation
  <id>". For a caller whose session ended meanwhile (a sign-out, another account, the same person in a new session)
  the gate's work returns there: no `myGroups.add`, no "started" line, and the answer is `nil`, as after a failure,
  with no popup. Only the caller is asked, not where they stand: whether the chat still opens over the screen that
  asked is that screen's own check. The check stands on the answered path alone: a start that fails after the caller's
  session is still reported through the gate
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start(with:)]`,
  `[lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping.isStillCaller]`.
- Mock profile and Premium (2026-12-19): `MockUserRepository.profile(userID:)` answers `premium:` true only for
  another person whom `MockUserFixtures.isPremium` names, so a mock walk meets the founding member's mark (the
  subscriber's mark, worded "Premium", since 2026-12-20) on
  Marta. The caller's own profile always answers false there: the mock caller's Premium is the Premium mock's
  (`MockPremiumRepository`), which this mock does not read; the caller's own profile page does not draw from
  this answer either, its mark follows the store (`UserProfileView.isMember`). `RemoteUserRepository` is unchanged: it decodes what
  Laurel sends, `premium` among it `[lily/Features/People/Implementations/MockUserRepository.swift:profile]`.
- Mock profile and photo (2026-12-22): `MockUserRepository.profile(userID:)` answers `avatar:` as the backend
  resolves it. The caller's own profile carries the photo the profile mock holds (`profiles.profile().avatar`),
  none until they set one; anyone else carries what the mock world's bucket shows for them at the ask,
  `groups.photos.avatar(of:caller:)`, since the review of the same day (the static
  `MockPhotoStore.fixturePortrait(of:)` until then): the drawn
  portrait two in three of the mock world's people have, and none for a person the bucket is told wears none
  (`withoutPhoto`, the mock world's deleted account), so a profile shows the photo a roster shows and the one a
  report is judged against. `RemoteUserRepository` is unchanged: it decodes what
  Laurel sends, `avatar` among it `[lily/Features/People/Implementations/MockUserRepository.swift:profile]`,
  `[lily/Core/Media/Implementations/MockPhotoStore.swift:MockPhotoStore.avatar(of:caller:)]`.

## Side Effects

- `GET /api/users/{id}` decoding `UserProfile` `[lily/Features/People/Implementations/RemoteUserRepository.swift:profile]`,
  `[lily/Config/AppConfig+People.swift:AppConfig.API.Paths.user(id:)]`.
- `POST /api/conversations` with body `StartConversationPayload { userId }` decoding `SportGroup`
  `[lily/Features/People/Implementations/RemoteUserRepository.swift:startConversation]`,
  `[lily/Config/AppConfig+People.swift:AppConfig.API.Paths.conversations]`.
- Mock: reads `groups.groups(in:cursor:near:)`, `groups.displayName(ofUser:)` (and, for an id it does not name,
  the static `MockCoachFixtures.displayName(ofUser:)`), `groups.roster(of:)`,
  `events.events(in: .joined, near: nil)`, `events.participants(eventId:)`, `tournaments.details`, `isInRoom`,
  `resolved` and `profiles.profile()` (the caller's own, which creates the mock profile if absent), and mutates the
  group mock through `groups.startDirect(with:name:)`; a debug log under `.groups` for every profile served, with the
  three counts
  `[lily/Features/People/Implementations/MockUserRepository.swift:profile]`,
  `[lily/Features/People/Implementations/MockUserRepository.swift:startConversation]`.
- `ConversationStarter` (2026-12-06): `repository.startConversation(with:)` inside `gate.run("Starting a
  conversation with <id>")`; `myGroups.add(conversation)` (`MyGroupsStore.add` removes a same-id entry, inserts
  per `SportGroup.mineOrder` and records a change, `lily/Features/Groups/State/MyGroupsStore.swift:add`);
  `errorCenter.report` through the gate on a failed write; info "Conversation <id> started with <id>" under
  `.groups`, ids only; since 2026-12-11 debug "A conversation is starting; the start with <id> asked for
  meanwhile is dropped" under `.groups` for a start dropped while another is out, which touches nothing else
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start(with:)]`.
- No disk, UserDefaults, timers or spawned tasks.
- `ConversationStarter` (2026-12-18, the fixes before the merge): `places.stand()` and
  `places.isStillCaller(at:orDrop:)`, one of each per start that is answered; the debug line that says a conversation
  was dropped is the keeper's (`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift`). For a previous caller
  `MyGroupsStore.add`, its recorded change and its snapshot write are not reached
  `[lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start(with:)]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/People/MockUserRepositoryTests.swift`, `RemoteUserRepositoryTests.swift`; the
  wiring through `lilyTests/App/AppDependenciesPeopleTests.swift`; since 2026-12-06
  `lilyTests/People/ConversationStarterTests.swift`: the conversation is in Mine when it is answered, a lost race
  is repeated once, a failure reaches the popup and answers nothing, a cancellation is quiet; since 2026-12-11
  `aStartAskedForWhileAnotherIsOutIsDropped` (the first start held: a second for the same person and one for
  another send nothing, answer `nil`, show no popup and log two debug lines; the starter is free once the first
  answered) and `aStartThatDidNotAnswerFreesTheStarter` (after a failure and after a cancellation)).
- The coaches world's people (2026-12-06): `lilyTests/App/AppDependenciesCoachTests.swift`,
  `AppDependenciesCoachTests.theCoachesPeopleHaveProfilesAndConversations` (a coach and a client have a profile
  under their name, a conversation with a coach is the group mock's direct group for that id, an id nobody names
  still throws `userNotFound`).
- `ConversationStarter` and the caller (2026-12-18, the fixes before the merge), under `./scripts/ci.sh unit`:
  `lilyTests/Navigation/AwaitedAnswerCallerTests.swift`, `aConversationAnsweredAfterTheCallersSessionIsNotKept`;
  `ConversationStarterTests` and `UserProfileViewModelTests` build the starter with the harness's place keeper. Not
  pinned by a test: a start that fails after the caller's session. The gate: the merge gate of 2026-12-18.
- The mock's founding member (2026-12-19): no unit test reads `MockUserFixtures.isPremium` or the mock profile's
  `premium`; on a simulator `LilyPremiumTests.testAnotherMembersMarkOpensItsSheetAndThenTheOffer`
  (`lilyUITests/LilyPremiumTests.swift`, `./scripts/ci.sh ui`) finds the chip on Marta's profile. The wire's key
  is pinned with the model ([Models](../Models/EGM.md)).
- The mock's photos (2026-12-22): `lilyTests/People/MockUserRepositoryTests` reads a started conversation's
  counterpart by its id and name, since the counterpart now carries a portrait; no unit test read the mock
  profile's `avatar` until the review of the same day, since when
  `lilyTests/App/AppDependenciesPeopleTests.theMockProfilesFollowTheMockRostersAndConversationsReachMine` finds
  one on Marta's profile, with its report on offer. That a person the bucket is told wears none has none on
  their profile is pinned by no test. The wire's key is pinned with the model ([Models](../Models/EGM.md)).

- **2026-12-26, the low bucket (T3).** `MockUserRepository` and `MockUserFixtures` are built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world.
