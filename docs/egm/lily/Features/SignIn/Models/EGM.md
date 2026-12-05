# SignIn: Models

Source: `lily/Features/SignIn/Models/`

## Overview

One value type (2026-12-05, the folder's first file): `SignInFormFit`, what the email form needs of the sheet it
rests in. The sign-in sheet rests half while what the form says shows there, and otherwise as tall as shows the
form's whole column: the sign-up form, with its agreement under the buttons, is taller than half a phone, and its
last lines stood cut at the sheet's edge. The type holds the three heights that decide this and the one rule over
them; it draws nothing, measures nothing and keeps no state of its own. The [Views](../Views/EGM.md) fill it in and
act on it: the form reports its column's height, the options page the insets around a page of the sheet, and the
sheet asks the rule where to rest. It is `nonisolated`, `Equatable` and imports CoreGraphics only.

Files: `lily/Features/SignIn/Models/SignInFormFit.swift`.

## Interface

- `nonisolated struct SignInFormFit: Equatable` (`lily/Features/SignIn/Models/SignInFormFit.swift:SignInFormFit`):
  `var contentHeight: CGFloat = 0`, the form's column, its padding included, zero while no form is laid out;
  `var topInset: CGFloat = 0`, what stands over a page of the sheet, the bar; `var bottomInset: CGFloat = 0`, the
  sheet's own bottom inset, which a page may draw under. The memberwise init, every argument defaulted.
- `func restHeight(overHalf half: CGFloat, footPadding: CGFloat) -> CGFloat?`
  (`lily/Features/SignIn/Models/SignInFormFit.swift:SignInFormFit.restHeight(overHalf:footPadding:)`): the height
  of the resting sheet that shows the whole column, or `nil` where the half sheet, `half` tall, already shows all
  of it but the column's own padding at the foot.

## Invariants

- `restHeight` is `nil` while `contentHeight <= 0`: with no form laid out there is nothing to fit, and the sheet
  rests half. Otherwise `whole = contentHeight + topInset - bottomInset`, and the answer is `whole` when
  `whole - footPadding > half`, else `nil`. A column that overruns the half sheet by no more than its foot padding
  leaves the sheet half, exactly the padding over included, since only empty padding is cut; a column that
  overruns it by more gets the height that shows all of it, the padding too
  (`lily/Features/SignIn/Models/SignInFormFit.swift:SignInFormFit.restHeight(overHalf:footPadding:)`).
- Heights are the sheet's content's, the room under the bottom inset left out, which is how a detent is measured:
  a `.height(h)` detent gives the sheet's root content a geometry height of exactly `h` (measured on the iPhone
  17 Pro simulator, iOS 26.5; `docs/notes/auth-and-backend.md`, 2026-12-05). The bottom inset is taken off
  because a page may draw under it; a sheet with none has to be that much taller.
- The type does not say who writes which field; the views do, and the rule depends on it. `contentHeight` is the
  form's to report; it is set back to zero by the form on its way back and by the options page whenever the form
  stops being presented, so the sheet never rests for a form that is gone. The two insets are read from the
  options page, which is at rest when it is read: on the form itself the keyboard and the push move them about
  (during the push they pass through top 93.67 and bottom 0, and with the keyboard up the bottom is 308, same
  measurement)
  (`lily/Features/SignIn/Views/EmailSignInView.swift:EmailSignInView.body`, `EmailSignInView.goBack`,
  `lily/Features/SignIn/Views/SignInOptionsScreen.swift:SignInOptionsScreen.body`).
- The half height and the foot padding are the caller's: `SignInSheet.restDetent` passes the half sheet's height
  as it read it from the running sheet and `DesignTokens.Layout.signInColumnPadding` (`Spacing.xl`, 24), the
  token the form's column is padded by, so the padding drawn and the padding the rule lets the half sheet cut
  are one value (`lily/Features/SignIn/Views/SignInSheet.swift:SignInSheet.restDetent`).
- `nonisolated` and a plain value of three `CGFloat`s, so the rule is tested without a view.

## Side Effects

- None. No I/O, logging, tasks, clocks or view state
  (`lily/Features/SignIn/Models/SignInFormFit.swift:SignInFormFit`).

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suite is `lilyTests/SignIn/SignInFormFitTests.swift`,
  `SignInFormFitTests`, `@MainActor`, over a phone's sheet: a 70 pt bar, a 34 pt bottom inset, 436 pt at half,
  24 pt of foot padding). Four cases: `nothingToFit` (the default value and a column of zero answer `nil`),
  `halfShowsIt` (columns of 380, of 417, which is 17 pt over and all of it padding, and of 424, exactly the
  padding over, answer `nil`), `tallerThanHalf` (425 answers 461 and the sign-up form's 474 answers 510) and
  `withoutABottomInset` (474 with no bottom inset over a 334 pt half answers 544).
- The rule at work in the sheet is walked by `LilySignInTests.testTheSignUpFormRestsWhereAllOfItShows`
  (`lilyUITests/LilySignInTests+Fields.swift`; `./scripts/ci.sh ui`): the sign-up form's sheet rests taller than
  half and short of the whole screen, the agreement is hittable and wholly on screen without a scroll, and the
  providers rest half again after Back. The numbers behind the fixture and the screenshots are in
  `docs/notes/auth-and-backend.md`, 2026-12-05; seen on the simulator, not on the phone (iOS 27).
