# Interests State

Source: `lily/Features/Interests/State/`

## Overview

`InterestsPrompt`, the one place that decides whether the interests page is due: once per account, for a signed-in
user whose profile has never said what they are into, and only at a moment the shell is not in use, because the
page empties the tabs under it and one raised mid-session would take a creation wizard's draft or a typed message
with them. There are two such moments. A launch into a cached session whose profile, as kept on the device, has no
answer: the page is the first frame. A sign-in on the landing: the landing stays up (`holdsLanding`) while the
profile is read, for at most `AppConfig.Interests.entryCheckDeadline`, and then gives way to the page or to the
shell, never to the shell and then the page. A guest who signs in inside the shell and a session the pool restored
are never interrupted: their profile is read alongside, so the next launch asks. The backend's profile decides, not
the sign-up form, so the page survives a kill between the confirmation code and the first frame and shows once
whichever device signs in first. The prompt holds no data of its own: the answer is `ProfileStore`'s
([`../../Profile/State/EGM.md`](../../Profile/State/EGM.md)), and the page goes as soon as that store holds one. It
is built by the composition root (`lily/App/AppDependencies.swift`, `interestsPrompt`, inside its `init`),
registered as a `SessionObserver`, told of sign-ins by `SessionController`, refreshed by `ShellSync` and read by
`AppRootView` (`holdsLanding` keeps the landing, `isDue` draws the page) and by `ShellCommands` (`coversShell`).

## Interface

- `@Observable final class InterestsPrompt: SessionObserver`
  `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`:
  `init(profile: ProfileStore, identity: any IdentityProvider, logger: any Logging, sleep: @escaping Sleep = systemSleep)`;
  `private(set) var holdsLanding: Bool` (a sign-in on the landing whose check is out), `var isDue: Bool` and
  `var coversShell: Bool` (both computed); `sessionDidSignIn(overShell:)`, `refresh() async`, `settle()`,
  `sessionDidEnd()`; private `isAsking` (the page was raised and has not been closed), `settledUserID` (the user the
  page was closed for in this session), `entryCheck: Task<Void, Never>?` (the check a sign-in on the landing
  started), `entryGeneration` (counts sign-ins and session ends) and `check(_:generation:)`.

## Invariants

- `isDue` is `isAsking && profile.interests == nil`: the page was raised and the profile still has no answer. An
  answer saved anywhere (the editor on Profile writes through the same store) takes the page away without the prompt
  being told. `coversShell` is `isDue || holdsLanding`: the shell is out of reach, under the page or not yet shown
  `[lily/Features/Interests/State/InterestsPrompt.swift:isDue]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:coversShell]`.
- The page is raised in two places only:
  - `init` raises it at once when a user is signed in and their profile is on the device (the snapshot
    `ProfileStore` starts from) with no `interests`: the first frame of a launch into a cached session, on the
    device's word `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt.init]`;
  - the check a sign-in on the landing starts raises it when, once the read answered within the deadline,
    `profile.isLoaded && profile.interests == nil` and the page was not already closed for that user: the backend's
    answer for the signed-in user, never a snapshot
    `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
    `[lily/Features/Profile/State/ProfileStore.swift:isLoaded]`.
- `sessionDidSignIn(overShell:)` does nothing for a sign-in inside the shell (`overShell`) or with no current user.
  For one on the landing it sets `holdsLanding`, bumps `entryGeneration` and starts one `entryCheck` task for the
  user, in the turn the session state changes, so the root never renders the signed-in state without the hold
  `[lily/Features/Interests/State/InterestsPrompt.swift:sessionDidSignIn]`.
- `check(_:generation:)` waits for `profile.loadIfNeeded()` for at most `AppConfig.Interests.entryCheckDeadline`
  (3 s, `Deadline.within` over the injected `sleep`). Whatever the outcome, a check whose generation is still
  current lowers `holdsLanding` and clears `entryCheck`, so the landing gives way; it raises the page only on the
  backend's answer. A read that fails or outlasts the deadline asks nothing, since the page could not save either;
  the read itself is the store's and goes on past the deadline, so the profile is kept on the device and the next
  launch asks on its first frame. A check that outlived its session (a sign-out or a later sign-in moved
  `entryGeneration`) decides nothing `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
  `[lily/Core/Concurrency/Deadline.swift:Deadline.within]`.
- `refresh()` first waits for a sign-in's check that is out, so the sync run that called it sees the check's answer
  before it loads anything. Then, for a signed-in user whose store holds no answer and is not loaded, it starts the
  profile read in an unstructured task and returns without waiting: that read confirms or drops a first-frame page,
  and tells the next launch about an account not asked in this one (a sign-in inside the shell, a restored session,
  a launch user with nothing on the device, a check that failed or timed out). It never raises the page itself, and
  an answer already on the device, the empty one included, costs no request
  `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`.
- A first-frame page stands on the device's word: a read that fails leaves it up, and the backend's answer takes it
  away only when it holds one (the account answered elsewhere)
  `[lily/Features/Interests/State/InterestsPrompt.swift:isDue]`.
- `settle()`, the page closed or gone, does nothing unless the page was raised; it lowers it and records the current
  user as settled, so the page never returns twice in one session whatever became of the write. The state is memory
  only: a skip whose write was lost is asked again on the next launch
  `[lily/Features/Interests/State/InterestsPrompt.swift:settle]`.
- `sessionDidEnd()` lowers the page and `holdsLanding`, clears `settledUserID` and `entryCheck` and bumps
  `entryGeneration`: a sign-out takes the page away with the session that was asked, lets the landing go at once
  when a check is still out, and makes that check's late answer raise nothing
  `[lily/Features/Interests/State/InterestsPrompt.swift:sessionDidEnd]`.

## Side Effects

- Network only through `ProfileStore.loadIfNeeded()` (`GET /api/profile`, joined with a load already running): once
  per sign-in on the landing, and from `refresh()` while no answer is known and the profile is not loaded
  `[lily/Features/Interests/State/InterestsPrompt.swift:check]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`.
- Tasks: one unstructured `entryCheck` per sign-in on the landing, never cancelled (a stale one is told apart by its
  generation); one unstructured read per `refresh()` that needs it; `Deadline.within`'s worker and timer, the timer
  on the injected `sleep` `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`.
- Logging, ids only: `.auth` info "Interests unanswered on the device for user <id>; asking at launch" when `init`
  raises the page; `.auth` info "Interests never answered by user <id>; asking" when a sign-in's check raises it;
  `.auth` warning "Interests check for user <id> outlasted its deadline; the next launch asks"; `.auth` debug
  "Interests page closed" on a `settle()` that closed it; `.cache` debug "Interests check for an ended session
  dropped" for a check that outlived its session
  `[lily/Features/Interests/State/InterestsPrompt.swift:InterestsPrompt]`.
- No disk of its own.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Interests/InterestsPromptTests.swift`; the sync's use of the prompt in
  `lilyTests/Shell/ShellSyncInterestsTests.swift`; the wiring, `-mock-interests` and the session observer in
  `lilyTests/App/AppDependenciesInterestsTests.swift`; `isLoaded` in `lilyTests/Profile/ProfileStoreInterestsTests.swift`;
  the sign-in callback the prompt rides in `lilyTests/Auth/SessionObserverTests.swift`)
