# SignIn

Source: `lily/Features/SignIn/`

## Overview

The sign-in sheet and the email + password form it pushes, presented from the landing and from the guest prompts on
Home and Chats; the guest's profile, itself a sheet, pushes the same options page on its own stack instead
(2026-12-03, one layer of sheets). The feature has no direct source files: `ViewModels` holds the two observable view
models that own the in-flight calls and the three-step email mode (sign in, sign up, confirm), and `Views` holds the
sheet, its options page and the form with their detent choreography. Every credential call goes through
`SessionController` (Cognito via Amplify, declared in `lily/Core/Auth`), which reports failures to the shared popup
and logs; nothing here logs or reports. Validation is `CredentialsValidator` (`lily/Core/Validation`); limits are
`AppConfig.Auth.minimumPasswordLength` and `AppConfig.Cognito.confirmationCodeLength`.

## Subdirectories & Boundaries

- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `SignInViewModel` (`isEmailFormPresented`,
  `authenticatingProvider` and `isBusy` read from the session, `signInWithApple()`, `signInWithGoogle()`,
  `presentEmailForm()`, `cancel()` of the kept `signInTask`), `EmailAuthMode` (`signIn`, `signUp`, `confirm` with
  `title`, `submitLabel`, `toggleLabel`, `toggled`) and `EmailSignInViewModel` (`email`, `password`, `code`, `mode`;
  `canSubmit` from the validator or the numeric code length; `submit()`, `resendCode()`, `toggleMode()`, `cancel()`;
  moves to `confirm` on `confirmationRequired`, back to `signIn` on `confirmedButSignInFailed`).
- Views: [./Views/EGM.md](./Views/EGM.md) - `SignInSheet` (`NavigationStack` with Close
  (`AccessibilityIdentifiers.signInClose`) over the options page, `.lilyFormSheet()`, its content scrolling in the
  half sheet, its own `.errorPopup`, dismisses when `session.state.user` appears), `SignInOptionsScreen` (2026-12-03:
  the title and three `ProviderButton`s centred in the medium detent, the push of the email form, cancels its provider
  sign-in on disappear; `SignInSheet`'s first screen and the page the guest's profile pushes) and `EmailSignInView`
  (email, password and code fields with `AccessibilityIdentifiers.authEmail`/`authPassword`/`authConfirmationCode` —
  the password a `PasswordField`, one secure field whose eye `authPasswordReveal` draws what was typed over its dots
  (`authPasswordShown`), the code a `CodeBoxesField` of six boxes, 2026-12-03 — submit/resend/toggle/back buttons,
  grows the sheet to `.large` before focusing a field, keeps it large through the code step and gives `.medium` back
  when nothing needs the whole sheet, never while a call is out (`restsLarge`, `settleSheet()`; 2026-12-04), own back
  button that lowers the keyboard before the pop, the sign-up footnote's legal documents pushed over the form).
