# Navigation Interfaces

Source: `lily/Core/Navigation/Interfaces/`

## Overview

One protocol and the value it trades in (2026-12-18, the fix wave before `staging` was merged into `main`): the
check around a wait whose answer opens a screen. A screen that asks the backend for something and then pushes a
page or lands on a tab does so after an `await`, and by then the person may have signed out, signed in again or
moved on. The answer belongs to whoever asked, where they asked: shown to the next person who signs in it gives
away a conversation or a session, and pushed over what the caller moved on to it takes them where they did not
ask to go. So the place is taken before the wait (`StandingPlace`) and the answer is dropped unless it still
stands (`PlaceKeeping`). Before the wave each such screen navigated unchecked, or compared the user id alone.

## Interface

- `struct StandingPlace: Equatable` [`lily/Core/Navigation/Interfaces/PlaceKeeping.swift:StandingPlace`]: who
  asked for a screen and what they were looking at as they asked. `userID: String?` (the caller; `nil` for a
  guest), `shell: Int` (the shell the caller stood in), `tab: AppTab`, `path: NavigationPath` (that tab's stack
  as it stood), `pane: CoachesSegment?` (the pane the Coaches root showed, for a caller who stood on the Coaches
  tab; `nil` on any other), `isUnderProfile: Bool` (whether the profile sheet stood over the tabs; since
  2026-12-20, iskra Premium's review, the keeper also sets it while the Premium cover is up, below).
- `protocol PlaceKeeping` [`lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`]:
  - `func stand() -> StandingPlace`: the caller and what they look at now.
  - `func isStillCaller(at place: StandingPlace, orDrop what: String) -> Bool`: whether the caller who stood at
    `place` is still in the session they asked in. All that a landing asks, since a landing takes the caller
    from wherever they are.
  - `func stillStands(_ place: StandingPlace, orDrop what: String) -> Bool`: whether that caller also still
    looks at what they asked from: the same tab and stack, the same pane of the Coaches root, the profile sheet
    up or down as it was. What a push asks.
  - `what` names the answer in the line that says it was dropped (ids only).
- Conformers: `ShellPlaceKeeper` and `NoPlace` ([Implementations](../Implementations/EGM.md)). The one instance
  the screens are handed is `AppDependencies.places` (`lily/App/AppDependencies+Places.swift`).
- Who takes one, and which question each asks. A landing or something kept, by `isStillCaller`: `EventOpener`,
  `TournamentOpener`, `BookingNoticeOpener`, `InboxViewModel` (an accepted invite, the group behind a notice),
  `ConversationStarter`, `RoomChatOpener`. A push over the page the caller stands on, by `stillStands`:
  `CoachPageViewModel`, `SessionPageViewModel`, `MySessionsViewModel.Routes`, `MyPacksViewModel.Routes`,
  `CoachingDashboardViewModel`, `HomeNextSessionViewModel`, and the chat's tapped system row
  (`ChatViewModel+Events.swift`). Their contracts say what each drops.

## Invariants

- The place is taken before the first wait and held against what stands once it answers; an answer that fails
  the check opens nothing and keeps nothing [`PlaceKeeping.swift:PlaceKeeping`].
- The caller is two things: the user id and the shell. A session that ended took its screens along, also for
  the same person signing in again, so the same user in another shell is not the caller who asked
  [`PlaceKeeping.swift:StandingPlace.shell`].
- `pane` is part of the place only for a caller who stood on the Coaches tab. Under any other tab the Coaches
  root may change pane by itself (the own-coach read answering "no coach"), which moves nothing the caller
  looks at [`PlaceKeeping.swift:StandingPlace.pane`].
- Of the sheets over the tabs only the profile's is part of the place (until 2026-12-20; since then the shell's
  Premium cover is too: `ShellPlaceKeeper.stand()` sets `isUnderProfile` while `navigation.premiumOffer` is not
  `nil`, so an answer that arrives under the offer opens nothing; the field kept its name, and its doc comment
  names both: "the profile sheet, or the Premium offer's cover").
  Any other sheet or cover that came up during the wait leaves the place standing, and the page is pushed under
  it: nothing leaks, and the caller finds the page when the sheet closes. Known and left as it is
  [`PlaceKeeping.swift:StandingPlace.isUnderProfile`,
  `lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift:ShellPlaceKeeper.stand()`].
- `StandingPlace` is `Equatable` by value: a page popped and the same page opened again before the answer is
  the same place [`PlaceKeeping.swift:StandingPlace`].

## Side Effects

- None in this directory: a protocol and a value. What a conformer logs is in
  [Implementations](../Implementations/EGM.md).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The protocol is pinned through its conformers:
  `lilyTests/Navigation/ShellPlaceKeeperTests.swift` (suite `ShellPlaceKeeperTests`). Each taker has its own
  cases: `lilyTests/Navigation/AwaitedAnswerCallerTests.swift` (the inbox, the two openers, the conversation
  and the room), `lilyTests/Chat/SystemRowTapPlaceTests.swift`, `lilyTests/Coaches/CoachesAwaitedPlaceTests.swift`
  and `lilyTests/Coaches/BookingNoticeOpenerReadTests.swift`. The merge gate of 2026-12-18.
- Not pinned by a test: a sheet other than the profile's raised during a wait (the push then lands under it).
