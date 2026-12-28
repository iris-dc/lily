# Implementations

Source: `lily/Core/UI/Implementations/`

## Overview

The two types that put the system's share sheet up for the app (2026-12-13, the owner's "the share button
sometimes opens with only second attemp"; `docs/notes/design-and-ui.md` and `docs/notes/shell-and-navigation.md`,
same date). A share control is a plain button that asks the app's presenter on its tap ([Components](../Components/EGM.md),
`ShareButton`), so what goes up hangs on no view's state or identity, as it does behind SwiftUI's own
`ShareLink`, which lost a tap in a toolbar whose content was replaced while the link loaded. `SharePresenter`
is the app's `SharePresenting`: it logs the ask, hands the link to a stage and logs a sheet the system did not
take. `WindowShareStage` is the app's `ShareStage`: `UIActivityViewController` presented from the controller on
top of what the window presents, behind any presentation still on its way in or out. The protocols and the
value types (`ShareRequest`, `ShareAnchor`) are in [Interfaces](../Interfaces/EGM.md); the one instance is made
by the composition root (`lily/App/AppDependencies.swift:AppDependencies.sharePresenter`) and handed down in the
environment by `AppRootView`.

## Interface

- `final class SharePresenter: SharePresenting` [`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter`],
  main-actor isolated (the app target's default isolation):
  - `init(stage: any ShareStage, logger: any Logging)`.
  - `func share(_ request: ShareRequest, from anchor: ShareAnchor)`
    [`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter.share(_:from:)`].
- `final class WindowShareStage: ShareStage` [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage`],
  main-actor isolated:
  - `init(makeSheet: @escaping @MainActor (URL) -> UIViewController = { WindowShareStage.activitySheet(for: $0) },
    frontWindow: @escaping @MainActor () -> UIWindow? = { WindowShareStage.keyWindow() })`: the two seams a test
    stands the stage on a window of its own with.
  - `func present(_ link: URL, from anchor: ShareAnchor, done: @escaping (Bool) -> Void)`
    [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.present(_:from:done:)`].
  - `static func activitySheet(for link: URL) -> UIViewController`: `UIActivityViewController(activityItems:
    [link], applicationActivities: nil)`
    [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.activitySheet(for:)`].
  - `static func keyWindow() -> UIWindow?`: the key window among the connected window scenes
    [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.keyWindow()`] (gone by 2026-12-26:
    `window(of:)` takes the anchor's window, else the injected `frontWindow`).

- **2026-12-25** (LG1-06, LH-03). `SystemScreenReader`: `isRunning` is `UIAccessibility.isVoiceOverRunning`;
  `announce` posts an `AccessibilityNotification.Announcement` of high priority
  (`lily/Core/UI/Implementations/SystemScreenReader.swift:SystemScreenReader`).

## Invariants

- `SharePresenter` keeps nothing between two asks: every `share` logs once, calls `stage.present` once and
  logs a fault only when the stage answers `false`; nothing is called a fault before the stage answers
  [`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter.share(_:from:)`].
- No log line carries the link: both lines interpolate `request.subject`, which holds ids only (an invite
  link is a secret) [`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter.share(_:from:)`].
- Where the sheet goes up. The window is the anchor's while its view stands in one that has a root controller,
  else `frontWindow()`. The presenter is the controller on top of what that window presents, leaving out one
  that `isBeingDismissed` (it presents nothing any more), so the sheet goes up over a sheet as over a tab's
  page. With no window, or no root controller, the ask ends unshown (`false`)
  [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.window(of:)`,
  `WindowShareStage.topPresenter(in:)`].
- One sheet at a time. The stage keeps, weakly, the sheet it put up last; an ask that finds it still presented
  and not on its way out (a second tap before the sheet covered the control) is answered `true` by that one
  and presents nothing. Whether the last sheet is still up is UIKit's answer each time, so no state can go
  stale [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.show(_:from:in:)`].
- An ask behind a presentation in flight. UIKit drops a sheet asked for while another presentation is on its
  way in or out, without a word. When any controller in what the window presents has a `transitionCoordinator`
  (the lowest first: one that leaves takes everything over it along), the ask is not shown: the coordinator's
  completion (`animate(alongsideTransition: nil, completion:)`, whose `Bool` says only whether an animation
  was queued and is ignored) re-enters `present` a turn of the main queue later, when the controller that left
  is no longer presented. A transition that followed the one waited for is waited for in its turn, and `done`
  is told once, at the end of that chain [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.present(_:from:done:)`,
  `WindowShareStage.transition(in:)`].
- A presentation UIKit refused leaves the presenter as it was: after `top.present(sheet, animated: true)` the
  stage answers `true` only when `top.presentedViewController === sheet`, and keeps the sheet only then
  [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.show(_:from:in:)`].
- The popover's source. On a regular width the sheet is a popover and UIKit refuses one without a source: it
  points at the anchor's view (`sourceView` the view, `sourceRect` its bounds) while that view stands in a
  window, else at the middle of the presenter's view with no arrow (`permittedArrowDirections = []`). On a
  compact width the sheet has no popover controller and none of this runs
  [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.aim(_:at:over:)`].

## Side Effects

- Logs, both under `.ui`: info `System share asked for <subject>` on every ask; error `The system's share sheet
  could not be presented for <subject>` when the stage answers that the system did not take the sheet
  [`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter.share(_:from:)`].
- Presents a view controller on the app's window and, behind a transition, schedules one block on the main
  queue per transition waited for; the system's sheet leaves the app's own screens (other apps' share
  extensions, the pasteboard). `WindowShareStage` logs nothing itself
  [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage.present(_:from:done:)`].
- No network, no stored state.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root).
- `lilyTests/UI/SharePresenterTests.swift` (suite `SharePresenterTests`, over `FakeShareStage` and `SpyLogger`):
  `anAskHandsTheLinkToTheStageAndSaysSoOnce`, `aSheetTheSystemDidNotTakeIsLoggedAsAFault`,
  `noLineCarriesTheLink`, `aRequestPrintsItsSubjectAndNeverItsLink`,
  `nothingIsCalledAFaultBeforeTheStageAnswers`, `everyAskGoesToTheStage`.
- `lilyTests/UI/WindowShareStageTests.swift` (suite `WindowShareStageTests`, serialized and hosted: the stage
  on a real `UIWindow` of the test's own, `ShareStageStand` in `lilyTests/Support/ShareDoubles.swift`, with
  plain controllers for sheets and UIKit's own transitions in real time): `theAppPresentsTheSystemsShare`,
  `anAskPresentsFromTheTopOfWhatTheWindowPresents`, `anAskMadeWhileASheetRisesGoesUpOverItWithOneAnswer`,
  `aSecondAskWhileOneIsUpPresentsNoSecondSheet`, `anAskMadeWhileASheetLeavesEndsWithTheSheetUpAndOneAnswer`,
  `aPresentationThatFollowsTheOneWaitedForIsWaitedForToo`, `anAnchorInNoWindowStillPresentsInTheWindowInFront`,
  `anAnchorOnScreenIsWhereThePopoverPoints`, `anAskThatWaitedAndWentUpIsNoFault`,
  `anAskWithNoWindowToStandOnEndsUnshownAndIsTheFault`.
- `lilyTests/App/AppDependenciesSharingTests.swift`: `theRootKeepsOneSharePresenter`.
- On a simulator: `LilyCoachesTests.testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap` and
  `testACoachsOwnPageRaisesItsSheetOnTheFirstTapAndTheSheetSharesTheLink` (`lilyUITests/LilyCoachesTests+Share.swift`),
  `LilyCoachingTests.testTheCoachingChipsSheetHandsTheLinkToTheSystemsShare` and
  `testTheFlowsEndRowHandsTheNewPageToTheSystemsShare` (`lilyUITests/LilyCoachingTests+SystemShare.swift`), and
  on an iPad, where the sheet is a popover, `LilyIPadTests.testTheBarsShareAndTheQRSheetsShareRaiseTheSystemsShare`
  (`lilyUITests/LilyIPadTests+Share.swift`).
- Not proven: the lost tap the change answers was never reproduced on the simulator (iOS 26.5 raised the sheet
  on the first tap with `ShareLink` too), so no automated check fails with the old control put back; the proof
  is a phone on iOS 27. No UI walk taps behind a presentation in flight (XCUITest waits for the app to idle);
  the hosted suite covers that with plain controllers, not with `UIActivityViewController`.

- **2026-12-26, the low bucket (T3).** `WindowShareStage.keyWindow()` is gone: the front window is
  `UIApplication.shared.keySceneWindow` [`lily/Core/UI/Implementations/WindowShareStage.swift:WindowShareStage`].
