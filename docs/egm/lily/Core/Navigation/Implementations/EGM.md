# Navigation Implementations

Source: `lily/Core/Navigation/Implementations/`

## Overview

The two conformers of `PlaceKeeping` ([Interfaces](../Interfaces/EGM.md)), both since 2026-12-18 (the fix wave
before `staging` was merged into `main`). `ShellPlaceKeeper` is the app's: the check over the session's identity
and the shell's navigation, which every screen whose answer opens another is handed. `NoPlace` is what such a
screen is built with unless it is handed the shell's: nothing stands for it, so a route wired without its check
opens nothing rather than opening unchecked, and says so in the log.

## Interface

- `final class ShellPlaceKeeper: PlaceKeeping`
  [`lily/Core/Navigation/Implementations/ShellPlaceKeeper.swift:ShellPlaceKeeper`]: `init(identity: any
  IdentityProvider, navigation: AppNavigation, logger: any Logging)`; `stand()`, `isStillCaller(at:orDrop:)`,
  `stillStands(_:orDrop:)`. Main-actor by the target's default. Built in one place,
  `AppDependencies.makePlaces(identity:navigation:logger:)` (`lily/App/AppDependencies+Places.swift`).
- `struct NoPlace: PlaceKeeping` [`lily/Core/Navigation/Implementations/NoPlace.swift:NoPlace`]: `let logger:
  any Logging`; the same three methods. The default of `CoachPageViewModel`, `SessionPageViewModel` and
  `CoachingDashboardViewModel` (`places ?? NoPlace(logger: logger)`); every other taker has no default.

## Invariants

- `ShellPlaceKeeper.stand()` reads `identity.currentUserID`, `navigation.shellGeneration`,
  `navigation.selectedTab`, `navigation.shownPath` (the stack of the tab on screen), `navigation.coachesSegment`
  only while the Coaches tab is selected (`nil` otherwise) and `navigation.isProfilePresented` (since
  2026-12-20, iskra Premium's review: `isUnderProfile` is `navigation.isProfilePresented ||
  navigation.premiumOffer != nil`, the Premium cover counting as the profile sheet does)
  [`ShellPlaceKeeper.swift:ShellPlaceKeeper.stand()`].
- `isStillCaller(at:orDrop:)` is true only when the signed-in user is the place's and the shell's generation is
  the place's. Every ended session moves the generation (`AppNavigation.sessionDidEnd()`), so a sign-out, another
  account, and the same person signed out and in again all fail it. A guest's place (`userID == nil`) stands for
  a guest and not for whoever signed in since [`ShellPlaceKeeper.swift:ShellPlaceKeeper.isStillCaller(at:orDrop:)`].
- `stillStands(_:orDrop:)` asks `isStillCaller` first and then that `stand()` equals the place: another tab, a
  page pushed on the shown stack or popped off it, another pane of the Coaches root while on that tab, the
  profile sheet raised or lowered, since 2026-12-20 the Premium cover raised or lowered
  (`aPlaceCoveredByThePremiumOfferNoLongerStands`), and a landing each make it false. Only the stack on screen
  counts: a page
  pushed on a tab the caller is not looking at moves nothing, and a place left and come back to stands again
  [`ShellPlaceKeeper.swift:ShellPlaceKeeper.stillStands(_:orDrop:)`].
- `NoPlace` answers `false` to both questions, always, and its `stand()` is a fixed value (no user, shell 0,
  Explore, an empty path, no pane, no profile sheet): fail closed
  [`NoPlace.swift:NoPlace.isStillCaller(at:orDrop:)`, `NoPlace.stillStands(_:orDrop:)`].
- Neither holds state of its own; `ShellPlaceKeeper` reads the identity and the navigation at each call.

## Side Effects

- Logging, `ShellPlaceKeeper`: debug under `.cache`, `<what> for a previous caller dropped` (another user id)
  and `<what> for a session that ended dropped` (the same user in another shell); debug under `.ui`, `<what>
  answered after the caller moved on; not opened` (the place no longer stands). Nothing when the place stands.
  `<what>` is the caller's wording and carries ids only
  [`ShellPlaceKeeper.swift:ShellPlaceKeeper.isStillCaller(at:orDrop:)`, `ShellPlaceKeeper.stillStands(_:orDrop:)`].
- Logging, `NoPlace`: warning under `.ui`, `<what> dropped: the screen that waited for it was built without
  its place check`, once per question asked: a button that does nothing must be found in the log
  [`NoPlace.swift:NoPlace.isStillCaller(at:orDrop:)`].
- No navigation is written, nothing is reported to the popup, no network.

## Verification

- Run: `./scripts/ci.sh unit`. `lilyTests/Navigation/ShellPlaceKeeperTests.swift` (suite `ShellPlaceKeeperTests`):
  `aPlaceStandsWhileNothingMoved` (nothing dropped, nothing said), `anotherCallerIsNotTheOneWhoAsked` (a
  sign-out, the next user, and a guest's place against a signed-in caller),
  `theSamePersonInANewSessionIsNotTheCallerWhoAsked` (the same place by value in another shell),
  `aPlaceTheCallerLeftNoLongerStands` (another tab, a page over it, back, another pane, the profile, a landing;
  each still the caller, which a landing does not ask), `theStackThatIsNotOnScreenSaysNothing`,
  `whatLeadsNowhereHoldsNoPlaceAndSaysSo` (`NoPlace`: two questions, two warnings) and
  `thePaneOfTheCoachesRootCountsOnlyOnItsTab`. The suites build the keeper through
  `ShellPlaceKeeper.init(over:identity:logger:)` in `lilyTests/Support/PlaceDoubles.swift`.
  The merge gate of 2026-12-18. Since 2026-12-20 also `aPlaceCoveredByThePremiumOfferNoLongerStands` (a place
  asked from on Home no longer stands once `offerPremium(_:)` raised the cover; the caller is still the caller);
  that one was written from the sources, not run for this entry.
