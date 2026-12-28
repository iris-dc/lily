# SignIn

Source: `lily/Features/SignIn/`

## Overview

The sign-in sheet and the email + password form it pushes, presented from the landing and from the guest prompts on
Home and Chats; the guest's profile, itself a sheet, pushes the same options page on its own stack instead
(2026-12-03, one layer of sheets). The feature has no direct source files: `Models` holds the one value that says
where the sheet rests for the form it shows (`SignInFormFit`, 2026-12-05), `ViewModels` holds the two observable view
models that own the in-flight calls and the three-step email mode (sign in, sign up, confirm), and `Views` holds the
sheet, its options page and the form with their detent choreography. Every credential call goes through
`SessionController` (Cognito via Amplify, declared in `lily/Core/Auth`), which reports failures to the shared popup
and logs; nothing here logs or reports. Validation is `CredentialsValidator` (`lily/Core/Validation`); limits are
`AppConfig.Auth.minimumPasswordLength` and `AppConfig.Cognito.confirmationCodeLength`.

## Subdirectories & Boundaries

- Models: [./Models/EGM.md](./Models/EGM.md) - `SignInFormFit` (2026-12-05), what the email form needs of the
  resting sheet: `contentHeight` (the form's column, reported by the form), `topInset` and `bottomInset` (what
  stands around a page of the sheet, read from the options page) and `restHeight(overHalf:footPadding:)`, the
  height at which the sheet shows the whole column, or `nil` while the half sheet shows all of it but the column's
  own foot padding. A `nonisolated` value with no view in it; the views fill it in and the sheet acts on it.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `SignInViewModel` (`isEmailFormPresented`,
  `authenticatingProvider` and `isBusy` read from the session, `signInWithApple()`, `signInWithGoogle()`,
  `presentEmailForm()`, `cancel()` of the kept `signInTask`), `EmailAuthMode` (`signIn`, `signUp`, `confirm` with
  `title`, `submitLabel`, `toggleLabel`, `toggled`) and `EmailSignInViewModel` (`email`, `password`, `code`, `mode`;
  `canSubmit` from the validator or the numeric code length; `submit()`, `resendCode()`, `toggleMode()`, `cancel()`;
  moves to `confirm` on `confirmationRequired`, back to `signIn` on `confirmedButSignInFailed`). Since 2026-12-23 the
  mode has one more step, `resetPassword` (the reset's code and a new password), and the view model
  `requestPasswordReset()`, the sign-in step's "Forgot password?"; for the code steps the view model
  says when nobody may leave the page (`holdsThePage`) and what the reset step tells of a code that does not
  come (`missingCodeHelp`).
- Views: [./Views/EGM.md](./Views/EGM.md) - `SignInSheet` (`NavigationStack` with Close
  (`AccessibilityIdentifiers.signInClose`) over the options page, `.lilyFormSheet()`, its own `.errorPopup`,
  dismisses when `session.state.user` appears; since 2026-12-05 it rests half for the providers and for a form the
  half sheet shows, and as tall as the form's column where half would cut it, the sign-up form with its agreement
  (`restDetent` over `SignInFormFit`; from 2026-12-03 until then the sheet rested half and such a form scrolled
  in it); its content still scrolls where even that height cannot hold it), `SignInOptionsScreen` (2026-12-03:
  the title and three `ProviderButton`s centred in the medium detent, the push of the email form, cancels its provider
  sign-in on disappear; `SignInSheet`'s first screen and the page the guest's profile pushes; since 2026-12-05 it
  also reads the insets around a page of the sheet for the form's fit and clears the form's height whenever the
  form stops being presented) and `EmailSignInView`
  (email, password and code fields with `AccessibilityIdentifiers.authEmail`/`authPassword`/`authConfirmationCode` —
  the password a `PasswordField`, one secure field whose eye `authPasswordReveal` draws what was typed over its dots
  (`authPasswordShown`), the code a `CodeBoxesField` of six boxes, 2026-12-03 — submit/resend/toggle/back buttons,
  grows the sheet to `.large` before focusing a field, keeps it large through the code step and gives `.medium` back
  when nothing needs the whole sheet, never while a call is out (`restsLarge`, `settleSheet()`; 2026-12-04; the
  `.medium` it asks for is wherever the sheet rests, 2026-12-05), reports its column's height for the fit and clears
  it on the way back, own back button that lowers the keyboard before the pop, the sign-up footnote's legal documents
  pushed over the form). Since 2026-12-23 the form draws by what a step holds, its fields in
  `EmailSignInView+Fields.swift`, and has the pages of the way back into an account: "Forgot password?"
  (`AccessibilityIdentifiers.authForgotPassword`) on the sign-in step, the reset step (the boxes over the new
  password, a footnote `authCodeHelp` on a code that does not come) and the code step of an address signed up
  before; a code step's call holds the page (no swipe, no back). Written and compiled with no simulator; run after
  the reboot the same day (5,778 unit tests, `LilySignInTests` 27 of 27), captured and judged not met, then
  reworked by the owner's decision of the same day: "Forgot password?" stands trailing on the rule's line under
  the password and adds no height (`PasswordRuleRow`: the rule gives way before the row takes a second line,
  which it takes at the accessibility sizes or past what the rule gives; 5,856 unit tests, `LilySignInTests` 28 walks passing; the third
  capture was judged met with remarks, 2026-12-24): [Views](Views/EGM.md), Verification. **2026-12-24 (reviews B
  and C; the owner's decision):** the code step of an address signed up before (`confirmExisting`) is removed,
  with the claim it served: a sign-up for an address that has an account is one popup and the form back on
  sign-in. Every step of the form waits for its answer under the session's 20 s deadline, past which the form is
  released, the request stays out and the same tap again joins it; "Resend code" and "Forgot password?"
  wait out a 30 s pause between two mails to an address, the resend counting it; the rule beside "Forgot
  password?" steps down in whole points to a floor of 11 pt and is never cut; the reset step's word on a
  missing code stays its last line (moving it up put both text actions under the number pad); a change to a
  code step is announced to VoiceOver; the way back from the reset step drops the new password that was never
  set. **2026-12-25 (part 2 of the 2026-12-22 review's fixes):** switching the step while a call is out cancels
  the call (the form is free for the new step at once, no popup comes for the step that was left and its
  answer signs nobody in), and a field changed after the form was released at its deadline drops the request
  still out; no view changed ([ViewModels](./ViewModels/EGM.md)).
