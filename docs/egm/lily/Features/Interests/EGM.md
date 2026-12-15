# Interests

Source: `lily/Features/Interests/`

## Overview

The sports a user says they are into (2026-12-01): asked once, of an account that registers on this device
(2026-12-02; an account that existed and signs in is never asked), on a page the app root draws over the shell
while the shell is not in use (after a registration on the landing, or on the first frame of a later launch into the
session of an account that registered here and has not closed the page), said or changed at any time from the
"Interests" card on Profile. The choice is part of the caller's backend
profile (`Profile.interests`: absent until the account answered, empty for the answer none) and is replaced as a whole
through `PUT /api/profile`; Laurel puts events, groups and tournaments of those sports first, beside what the user
views and joins, so a saved change makes the lists of all three reload. The feature owns no data layer of its own
(no `Interfaces`, `Implementations` or `Models`): it reads and writes through Profile's `ProfileStore`
([`../Profile/State/EGM.md`](../Profile/State/EGM.md)) and its constants, copy, tokens and identifiers are the
`+Interests` files of `lily/Config` ([`../../Config/EGM.md`](../../Config/EGM.md)). No source files live at this
level; the three subdirectories below hold them.

Who mounts what: `AppDependencies` builds the one `InterestsPrompt` (`interestsPrompt`, lazy, a session observer,
over the root's `ProfileStore` and `ListSnapshotStore`) and a
fresh `InterestsViewModel` per presentation (`makeInterestsViewModel()`, whose saved-change callback bumps the event,
group and tournament `ChangeTracker`s) ([`../../App/EGM.md`](../../App/EGM.md)); `SessionController` tells the
prompt of a sign-in in the turn the state changes, and whether it completed a registration
(`SessionObserver.sessionDidSignIn(overShell:isNewAccount:)`,
[`../../Core/Auth/EGM.md`](../../Core/Auth/EGM.md)); `ShellSync` calls the prompt first in every active run, before
anything loads, waiting for a landing registration's check, and holds Explore's preload and the notification permission
offer back while the page is due, so neither permission alert lands on it
([`../Shell/Services/EGM.md`](../Shell/Services/EGM.md)); `AppRootView` keeps the landing up while the prompt holds
it and draws the page while the prompt is due, with the shell's tabs emptied under it, and `ShellCommands` does
nothing while the prompt covers the shell;
`ProfileView` shows the card and presents the editor ([`../Profile/Views/EGM.md`](../Profile/Views/EGM.md)).

## Subdirectories & Boundaries

- State: [./State/EGM.md](./State/EGM.md) - `InterestsPrompt`, whether the page is due: raised only for an account
  that registered on this device and whose profile has no `interests` (2026-12-02), and only while the shell is not
  in use: after a registration on the landing, which the prompt holds (`holdsLanding`) while one check reads the
  profile for at most `AppConfig.Interests.entryCheckDeadline`, on the backend's answer (`ProfileStore.isLoaded`),
  or on the first frame of a later launch, on the device's word (the pending snapshot the registration left in the
  `ListSnapshotStore`, `AppConfig.Interests.pendingSnapshot`, and no answer in the profile snapshot). An account
  that existed is never asked and costs no request; a registration inside the shell is never interrupted and is
  asked on the next launch, as is one whose check failed or outlasted its deadline. `isDue` is "raised and the
  profile still has no answer", so an answer saved anywhere takes the page away; `coversShell` is the page or the
  held landing; closing the page is final, whatever became of a skip's write; a sign-out clears the page, and the
  snapshot goes with the session's.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `InterestsViewModel`, the choice on the page and in the
  editor (a `DraftSubmitting` model): what is ticked, the editor's Save for a changed choice, the page's Continue for
  a non-empty one, `skip()` closing at once, then reading the profile and storing the answer none only for an
  account the backend says never answered, a stored type this build does not offer kept on save.
- Views: [./Views/EGM.md](./Views/EGM.md) - `InterestsPicker` (the one picker the page and the editor share: a
  honeycomb of `InterestBubble`s, chips at the accessibility text sizes; since 2026-12-13 a thin caller of
  Core's `TypeBubblePicker`, whose `TypeBubble` is the bubble that was this folder's),
  `InterestsOnboardingScreen` (the page: the question, the picker, Skip in the bar, Continue pinned under the
  picker; drawn by the root, not presented), `InterestsScreen` (the editor over `DraftScreen`, a page pushed inside
  the profile sheet; `InterestsSheet` over `DraftSheet` until 2026-12-03) and `InterestsRow` (the
  card on Profile naming the chosen sports the picker offers).
