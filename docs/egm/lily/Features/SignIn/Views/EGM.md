# SignIn: Views

Source: `lily/Features/SignIn/Views/`

## Overview

The sign-in sheet, its options page and the email form pushed over it. `SignInSheet` is presented from the landing,
from the guest prompts and for an invite link: a navigation stack with Close over `SignInOptionsScreen`, with its own
`.errorPopup` because a sheet draws above the root's. `SignInOptionsScreen` (2026-12-03; the sheet's own first screen
before) is the options as a page: the title and three `ProviderButton`s centred in the medium detent, and the push of
the email form. The guest's profile pushes the same page on the profile sheet's stack, so signing in from a sheet
never opens a second one (one layer of sheets, `AGENTS.md`). `EmailSignInView` is the email + password form whose
third step is the confirmation code; it owns the choreography that grows the sheet to the large detent before a field
takes focus so the keyboard never pushes the sheet. Where the sheet rests with no keyboard up is the sheet's own
(2026-12-05): half for the providers and for a form the half sheet shows, and as tall as the form's column where
half would cut it, the sign-up form with its agreement (`SignInFormFit`, [Models](../Models/EGM.md); from 2026-12-03
until then the sheet rested half and that form scrolled in it). Its password field is one secure field with an eye
that draws what was typed over its dots (`PasswordField`) and its code step draws six boxes (`CodeBoxesField`), both
from `lily/Core/UI/Components` (2026-12-03). The sign-up step ends on the agreement footnote (2026-11-08, owner
decision: agreement is by use, the app never prompts to accept terms): one localized caption whose two document
names are tappable runs pushing the in-app legal screens over the form (`LegalDocumentScreen`, Profile Views;
presented as sheets, `LegalSheet`, until 2026-12-03). Since 2026-12-23 the form draws by what a step holds
(`EmailAuthMode.asksForEmail`, `asksForPassword`, `asksForCode`, `choosesPassword`, `offersPasswordReset`,
[ViewModels](../ViewModels/EGM.md)) and no longer by `mode == .confirm`, and has the screens of the way back into
an account: "Forgot password?" on the sign-in step, the reset step (the code's boxes over the new password), and
the code step of an address that was signed up before; all are states of the one page, built from the components
the confirmation step had. While a code step's call is out nobody leaves the page. Written and compiled that
day with the simulator service down; run after the reboot the same day, captured and judged (not met: the
sheet stepped at the push), then reworked the same day by the owner's decision: "Forgot password?" stands on the
rule's line under the password and costs the sign-in step no height (`PasswordRuleRow`; since the second
judge's read the rule gives way before the row takes a second line). The third capture was judged met with
remarks (2026-12-24, `fix/y3-shots-3/JUDGE.md`: no blocker; the popup's cut words at the largest sizes, older,
for the shared popup; the 78 pt step in Spanish and Portuguese at XXXL)
(`docs/notes/build-test-and-simulator.md`, `docs/notes/auth-and-backend.md`).
**2026-12-24 (reviews B and C; the owner's decision on the claim path):** the code step of an address signed up
before is gone; the rule steps down in whole points to a floor in points and is never cut; a change to a code
step is announced; "Resend code" waits out a pause and counts it; the reset step's word on a missing code
stays the column's last line, by a decision taken with the measured cost of moving it. The dated block at the
end of Invariants replaces what the 2026-12-23 bullets say of these.

Files: `lily/Features/SignIn/Views/SignInSheet.swift`, `lily/Features/SignIn/Views/SignInOptionsScreen.swift`,
`lily/Features/SignIn/Views/EmailSignInView.swift`, `lily/Features/SignIn/Views/EmailSignInView+Agreement.swift`,
`lily/Features/SignIn/Views/EmailSignInView+Fields.swift` (2026-12-23).

## Interface

- `[SignInSheet.swift:SignInSheet]`: `init(session: SessionController, errorCenter: ErrorCenter, language: AppLanguage)`
  (the language rides through to the footnote's legal pages); `@State isLarge = false` (whether the sheet is
  whole), `@State formFit = SignInFormFit()` (what the email form needs of the resting sheet) and `@State
  halfHeight: CGFloat?` (the half sheet's height, read once as the sheet comes up), all 2026-12-05, in place of a
  stored `@State detent: PresentationDetent = .medium`; reads `\.dismiss` and `\.dynamicTypeSize`. Body:
  `NavigationStack { SignInOptionsScreen(session: session, language: language, detent: detent, formFit: $formFit)
  }` with the Close toolbar item, `.onGeometryChange` for the stack's height, `.presentationDetents([restDetent,
  .large], selection: detent)` (`[.medium, .large]` until 2026-12-05), `.presentationContentInteraction(.scrolls)`
  (2026-12-03), `.lilyFormSheet()`, `.errorPopup(errorCenter)`; private `restDetent: PresentationDetent` and
  `detent: Binding<PresentationDetent>`, derived from `isLarge` and `restDetent` (2026-12-05; before, `formDetent`
  stood between the form and the stored detent).
- `[SignInSheet.swift:SignInSheet.closeButton]`: a trailing toolbar `Button` with `DesignTokens.Symbols.dismiss`,
  `.accessibilityLabel(AppBranding.Forms.close)` and `AccessibilityIdentifiers.signInClose`.
- `[SignInOptionsScreen.swift:SignInOptionsScreen]` (2026-12-03): `init(session: SessionController, language:
  AppLanguage, detent: Binding<PresentationDetent>, formFit: Binding<SignInFormFit> =
  .constant(SignInFormFit()))` (`formFit` since 2026-12-05); `@State viewModel: SignInViewModel`, `@State
  restHeight: CGFloat?`, `@Binding detent` (the detent of the sheet the page sits in, which the email form grows
  before a field takes the focus; a caller whose sheet is full height already passes `.constant(.large)`, as
  `ProfileView` does) and `@Binding formFit` (what the email form needs of that sheet at rest; `ProfileView` leaves
  the constant default: its sheet is full height already and nothing reads the fit there).
  Body: `ContentScreen { GeometryReader { ScrollView { column } } }` under an inline bar, with
  `.navigationDestination(isPresented: $viewModel.isEmailFormPresented) { EmailSignInView(session: session,
  language: language, detent: $detent, fit: $formFit) }`. It sets no toolbar item: the sheet adds Close, a stack
  it is pushed on gives it the back button.
- `[SignInOptionsScreen.swift:SignInOptionsScreen.column]`: `ScreenTitle(text: AppBranding.signInSheetTitle, subtitle:
  AppBranding.signInSheetSubtitle)` and `providers`: `ProviderButton(provider: .apple, isLoading:, isDisabled:)`,
  `ProviderButton(provider: .google, ...)`, `ProviderButton(provider: .email, isDisabled:)` in a
  `GlassEffectContainer`, under `.padding(DesignTokens.Layout.signInColumnPadding)` (the token since 2026-12-05,
  `Spacing.xl` as before) and `.readableColumn()`. A loading provider keeps its glyph and title — the shared button
  draws no spinner since 2026-11-29 — and is disabled, its accessibility value saying a sign-in is running
  (`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`).
- `[EmailSignInView.swift:EmailSignInView]`: `init(session: SessionController, language: AppLanguage, detent:
  Binding<PresentationDetent>, fit: Binding<SignInFormFit> = .constant(SignInFormFit()))` (its `errorCenter`
  parameter left 2026-12-03 with the legal sheets it rode along for; `fit` since 2026-12-05);
  `@State viewModel: EmailSignInViewModel`, `@FocusState focusedField: Field?` (the form's one focus; private `enum
  Field { email, password, code }`), `@Binding detent`, `@Binding fit` (what the form needs of the resting sheet,
  the sheet's to act on; the form reports its column's height), private `language`, `@State presentedLegal:
  LegalDocument?` and `@State showsPassword`; reads `\.dismiss`. Body: `ContentScreen { ScrollView {
  ScreenTitle(text: viewModel.mode.title, subtitle: viewModel.subtitle); codeField or credentialFields;
  submitButton; textActions; agreementFootnote (sign-up only) } }`, the column under
  `.padding(DesignTokens.Layout.signInColumnPadding)` (the token since 2026-12-05, `Spacing.xl` as before) and
  `.readableColumn()` with an `.onGeometryChange` for its height, and
  `.navigationDestination(item: $presentedLegal) { LegalDocumentScreen(document:language:) }`.
- `[EmailSignInView.swift:EmailSignInView.credentialFields]` (superseded 2026-12-23: the fields are
  `[EmailSignInView+Fields.swift:EmailSignInView.fields]`, below): `TextField(AppBranding.emailFieldPlaceholder)` with
  `.textContentType(.username)`, `.keyboardType(.emailAddress)`, `.textInputAutocapitalization(.never)`,
  `.autocorrectionDisabled()`, `.submitLabel(.next)`, `.lilyField()`, `.firstTapGrowsTheSheet(detent:)`,
  `AccessibilityIdentifiers.authEmail`; `PasswordField(placeholder: AppBranding.passwordFieldPlaceholder, text:
  $viewModel.password, isRevealed: $showsPassword, contentType: mode == .signUp ? .newPassword : .password, focus:
  $focusedField, focusValue: .password, identifiers: Self.passwordIdentifiers, interceptsTaps: detent != .large,
  takeFocus: { focus(.password) }, onSubmit: { viewModel.submit() })` (2026-12-03; a bare `SecureField` before; the
  focus handed in as `focus:` and `focusValue:` since 2026-12-04, where the form put `.focused` on the whole
  `PasswordField` before); the private `static let passwordIdentifiers = PasswordFieldIdentifiers(field:
  AccessibilityIdentifiers.authPassword, shownText: AccessibilityIdentifiers.authPasswordShown, reveal:
  AccessibilityIdentifiers.authPasswordReveal)`; a caption `viewModel.passwordHint`.
- `[EmailSignInView+Fields.swift:EmailSignInView.codeField]` (in `EmailSignInView+Fields.swift` since 2026-12-23,
  unchanged): `CodeBoxesField(code: $viewModel.code, length:
  AppConfig.Cognito.confirmationCodeLength, label: AppBranding.confirmationCodeLabel, identifier:
  AccessibilityIdentifiers.authConfirmationCode, focus: $focusedField, focusValue: .code)` under
  `.firstTapGrowsTheSheet(detent:)` (2026-12-03; before, a `TextField` under `lilyField()` whose placeholder was this
  copy, then named `confirmationCodePlaceholder`; the focus handed in since 2026-12-04, where the form put `.focused`
  on the row before): six boxes over one `.numberPad`, `.oneTimeCode` field that still answers to the identifier, the
  copy now its VoiceOver label.
- `[EmailSignInView.swift:EmailSignInView.submitButton]`: `lilyProminentButton()` labelled
  `viewModel.mode.submitLabel` alone (the small `ProgressView` beside it while `isSubmitting` left 2026-11-29: no
  button draws a spinner), `AccessibilityIdentifiers.authSubmit`; `textActions` (2026-12-03): one `VStack(spacing:
  DesignTokens.Spacing.stackedTextActions)` (0, flush) of `resendButton`, on the code step only, over `modeToggle`;
  `resendButton` (`AppBranding.resendCodeAction`, `AccessibilityIdentifiers.authResendCode`); `modeToggle`
  (`viewModel.mode.toggleLabel`, `AccessibilityIdentifiers.authModeToggle`); `backButton`
  (`DesignTokens.Symbols.back`, `AppBranding.Forms.back`, `AccessibilityIdentifiers.authBack`); private
  `textButton(_:identifier:action:)` is a full-width label under `lilyTextButton(font: LilyTheme.Fonts.caption)`
  (`lily/Core/UI/Components/ButtonModifiers.swift`): ink, `.secondary` while disabled, the 44pt hit area from the
  style.
- `[EmailSignInView+Agreement.swift:EmailSignInView.agreementFootnote]` (2026-11-08; in its own file since
  2026-12-03, the form being at its length limit): a caption `Text(agreementText)` in `.secondary`, centred,
  `AccessibilityIdentifiers.authAgreement`; `agreementText` formats `AppBranding.signUpAgreement(terms:privacy:)`
  with object-replacement markers (the `InviteSentence` pattern) and swaps each for an ink, underlined link run
  carrying `AppConfig.Legal.termsLink` / `privacyLink`; a local `OpenURLAction` maps the token to a `LegalDocument`
  (`lily/Features/Profile/Models/LegalDocument.swift:LegalDocument.init(agreementURL:)`) and calls
  `openLegal(_:)`; any other URL is left to the system. Shown only while `viewModel.mode == .signUp`.
- `[EmailSignInView.swift:EmailSignInView.openLegal]` (2026-12-03): `func openLegal(_ document: LegalDocument)` sets
  `presentedLegal` and clears `focusedField`, so the keyboard goes as the page comes; it does nothing while
  `viewModel.isBusy`.
- `[EmailSignInView+Fields.swift:View.firstTapGrowsTheSheet]` (in `EmailSignInView+Fields.swift` since 2026-12-23,
  unchanged): `private extension View`; `func firstTapGrowsTheSheet(detent:
  PresentationDetent, action: @escaping () -> Void) -> some View`, an overlay of a clear tap-catching view present
  only while `detent != .large`, hidden from accessibility, on the email field and the code boxes; the password field
  does the same through its own `interceptsTaps` and `takeFocus`, over its text alone, so the eye stays free.
- The password reset's screens (2026-12-23; review findings LG1-01, LT2-19, and the screen side of XD-18 and
  LG1-04):
  - `[EmailSignInView.swift:EmailSignInView]`: `viewModel`, `focusedField`, `detent`, `showsPassword`, the `Field`
    enum and `focus(_:)` are internal (were private), for the fields' file. Body: `ScreenTitle(text:
    viewModel.mode.title, subtitle: viewModel.subtitle); fields; submitButton; textActions; agreementFootnote
    (sign-up only); missingCodeFootnote(help)` when `viewModel.missingCodeHelp` answers one; and
    `.interactiveDismissDisabled(viewModel.holdsThePage)`.
  - `[EmailSignInView+Fields.swift:EmailSignInView.fields]`: one `VStack(spacing: DesignTokens.Spacing.md)` of
    `codeField` when `mode.asksForCode`, `emailField` when `mode.asksForEmail`, and `passwordField` over
    `passwordHint` when `mode.asksForPassword`. `emailField` is the email `TextField` as `credentialFields` had
    it. `passwordField` is the one `PasswordField` of every step that asks for a password: `placeholder:
    viewModel.passwordPlaceholder` ("New password" on the reset step), `contentType: viewModel.mode.choosesPassword
    ? .newPassword : .password`, the rest as before. `passwordHint` is `PasswordRuleRow(rule:
    viewModel.passwordHint)` whose action is `forgotPasswordButton` when `mode.offersPasswordReset` and nothing
    otherwise. `[EmailSignInView+Fields.swift:EmailSignInView.forgotPasswordButton]`: a `Button` labelled
    `AppBranding.PasswordReset.forgotAction` (its lines trailing where it wraps) calling
    `viewModel.requestPasswordReset()`, `.lilyLineTextButton(font: LilyTheme.Fonts.caption, roomOffset:
    DesignTokens.Layout.signInRuleActionRoomOffset)`, `AccessibilityIdentifiers.authForgotPassword`.
    `passwordIdentifiers` moved here with them.
  - `[PasswordRuleRow.swift:PasswordRuleRow]` (the owner's decision of 2026-12-23): `struct PasswordRuleRow<Action:
    View>: View` with `rule: String` and `@ViewBuilder action: () -> Action`. `ViewThatFits(in: .horizontal)`
    over two forms: an `HStack(alignment: .firstTextBaseline, spacing: 0)` of the rule (`Fonts.caption`,
    `.secondary`, one line, inside the private layout `GivingWay(downTo:)`), a `Spacer(minLength: Spacing.md)`
    and the action at its own width (`fixedSize()`); and a `VStack(alignment: .trailing, spacing: Spacing.md)`
    of the rule at the whole width, leading, over the action. `GivingWay` asks for `downTo` of its line's width
    and takes what it gets up to all of it, at the line's full height and baseline; `downTo` is
    `DesignTokens.Layout.signInRuleMinimumScale` (0.7) below the accessibility type sizes and 1 at them, and
    the rule carries the same `minimumScaleFactor`.
  - `[EmailSignInView.swift:EmailSignInView.textActions]`: `resendButton` when `mode.asksForCode` (was `mode ==
    .confirm`), then `modeToggle`, in the one flush `VStack`. "Forgot password?" is not among them (it was, as a
    row of its own, for a few hours of 2026-12-23): it stands on the rule's line, above. The form's
    `textButton` centres the lines of a label that wraps (`multilineTextAlignment(.center)`).
  - `[EmailSignInView.swift:EmailSignInView.missingCodeFootnote]`: `private func missingCodeFootnote(_ help:
    String) -> some View`, a centred `.secondary` caption like the agreement,
    `AccessibilityIdentifiers.authCodeHelp`.
- 2026-12-24 (reviews B and C):
  - `[PasswordRuleRow.swift:PasswordRuleRow]`: `struct PasswordRuleRow<Action: View>: View` with `rule: String`
    and `action: Action?` (the memberwise `init(rule:action:)`; `init(rule:)` where `Action == Never` for a step
    with none; the `@ViewBuilder` closure is gone, so a row without an action is told by `nil`, not guessed).
    Private: `line(at: CGFloat?, with: Action)`, `ruleText(at: CGFloat?)`, `smallerSizes: [CGFloat]`. The
    private layout `GivingWay` and `minimumScaleFactor` are gone.
  - `[EmailSignInView.swift:EmailSignInView]`: `announce(_ mode: EmailAuthMode)`, `countDownThePause() async`,
    `resendLabel(tick:)`; `@State private var pauseTick`. The body's column is `ScreenTitle; fields;
    submitButton; textActions; agreementFootnote` when `viewModel.mode.showsAgreement`; `missingCodeFootnote(help)`
    when `viewModel.missingCodeHelp` answers one.

## Invariants

- One layer of sheets (2026-12-03, `AGENTS.md`): nothing here presents a sheet. The email form and the legal
  documents are pushes on the stack the options page sits on, whether that is `SignInSheet`'s or the profile
  sheet's `[SignInOptionsScreen.swift:SignInOptionsScreen.body]`, `[EmailSignInView.swift:EmailSignInView.body]`.
- `[SignInSheet.swift:SignInSheet.body]`: `.onChange(of: session.state.user) { if user != nil { dismiss() } }`: the sheet
  closes as soon as a user exists (guests are already inside the app). `.presentationContentInteraction(.scrolls)`:
  a page taller than the sheet at rest scrolls there; a swipe that grew the sheet instead left its last lines out
  of reach at that size. Since 2026-12-05 that page is the form at the largest type sizes short of the
  accessibility ones, a column even the fitted sheet cannot hold; until then it was the sign-up form with its
  footnote in the half sheet, which the owner read as text that does not fit.
- `[SignInOptionsScreen.swift:SignInOptionsScreen.body]`: `.onDisappear { viewModel.cancel() }`: covered by the email
  form or gone with its sheet, no provider may finish signing in behind either (the sheet's own `onDisappear` until
  2026-12-03, which ran only when the sheet went).
- `[SignInSheet.swift:SignInSheet.restDetent]` (rewritten 2026-12-05; `.large` at accessibility type sizes, else
  `.medium`, before): where the sheet rests with no keyboard up. `.large` at the accessibility type sizes, where
  half shows the title alone; else `.height(h)` when `halfHeight` is known and `formFit.restHeight(overHalf:
  halfHeight, footPadding: DesignTokens.Layout.signInColumnPadding)` answers `h`, the foot padding being the
  token the form's column is padded by
  (`lily/Features/SignIn/Models/SignInFormFit.swift:SignInFormFit.restHeight(overHalf:footPadding:)`,
  [Models](../Models/EGM.md)); else `.medium`. So the sheet is half for the providers (no column reported) and for
  a form the half sheet shows all of but its foot padding (the sign-in form in English at the default type size:
  17 pt of its 24 over, so the push from the providers moves nothing), and as tall as the column otherwise (the
  sign-up form with its agreement: 510 pt, about 75 over half; and the sign-in form itself where its words are
  longer, as in Russian at the XL type size, 2.7 pt more than half shows, where the sheet grows 26.67 pt as the
  form is pushed; iPhone 17 Pro simulator, iOS 26.5, `docs/notes/auth-and-backend.md`, 2026-12-05).
- `[SignInSheet.swift:SignInSheet.detent]` (2026-12-05): the one binding the sheet's selection and the form both
  use. It reads `isLarge ? .large : restDetent`, and a write sets `isLarge = ($0 == .large)`. The detents on offer
  are `[restDetent, .large]`, so the one selected is always one of them; a stored `.medium` would not have been
  once the rest became a height. The form's ask for `.medium` when the focus goes means wherever the sheet rests
  (`formDetent` did that translation over the stored detent before). Nothing is reset on a change of type size,
  as the stored detent was by `.onChange(of: typeSize, initial: true)`: the detent is derived, and `restDetent`
  answers for the new size.
- `[SignInSheet.swift:SignInSheet.body]` (2026-12-05): `halfHeight` is the stack's height from `onGeometryChange`,
  taken once (`halfHeight == nil`), from a positive sample alone (`height > 0`) and only while the detent reads
  `.medium`, so it is the half sheet's and is never overwritten by a taller one or held at the zero of a sheet
  not yet laid out. It is read from the running sheet and not reckoned: `.medium` gave 435.67 pt
  on a screen whose `maxDetentValue` was 778 (same measurement). At the accessibility sizes the detent never reads
  `.medium`, so nothing is read there, and `restDetent` does not ask for it.
- `[SignInOptionsScreen.swift:SignInOptionsScreen.body]`: `restHeight = min(restHeight ?? height, height)` for
  `height > 0`, so the providers are centred in the smallest height seen whatever the container's current height.
- `[SignInOptionsScreen.swift:SignInOptionsScreen.body]` (2026-12-05): `onChange(of: proxy.safeAreaInsets, initial:
  true)` writes `formFit.topInset` and `formFit.bottomInset`, guarded by `!viewModel.isEmailFormPresented`. What
  stands around a page of the sheet is read here, where no keyboard and no push in flight move it; the form's own
  insets pass through other values during the push and under the keyboard (same measurement).
  `onChange(of: viewModel.isEmailFormPresented)` sets `formFit.contentHeight = 0` whenever the form stops being
  presented, inside `withAnimation(.smooth(duration: DesignTokens.Duration.normal))`: however the form left, the
  sheet no longer rests for it, and it goes back to half as the form's own way back takes it, shrinking and not
  snapping after a pop that did not go through `goBack()`.
- `[EmailSignInView.swift:EmailSignInView.body]` (2026-12-05): the column's `onGeometryChange` writes its height,
  the padding included, to `fit.contentHeight` at every change, so a change of step (the agreement comes and
  goes with the sign-up mode) moves where the sheet rests. During the push the column reported no transient
  heights, two values only (same measurement).
- `[EmailSignInView.swift:EmailSignInView.body]`: no field is focused on appearance; `.navigationBarBackButtonHidden(true)`
  with the form's own back button; `.onChange(of: viewModel.mode)` hides a shown password (`showsPassword = false`,
  so the code step and the way back to sign in never open on it) and focuses `.code` in confirm and `.email`
  otherwise (on every code step since 2026-12-23: `mode.asksForCode`);
  `.onChange(of: restsLarge)` and `.onChange(of: viewModel.isBusy)` both run `settleSheet()` (2026-12-04; one
  `onChange(of: wantsLargeSheet)` before, which shrank the sheet the moment the keyboard's Go dropped the focus);
  `.onDisappear { viewModel.cancel() }` stops the form's call whenever the form goes away, a document pushed over
  it included, which is why `openLegal(_:)` opens none while a call is out (`viewModel.isBusy`): the push would
  end it with its outcome unknown. What was typed stays for the way back.
- `[EmailSignInView.swift:EmailSignInView.restsLarge]`, `[EmailSignInView.swift:EmailSignInView.settleSheet]`
  (2026-12-04, the owner's "the sheet moves up and down several times" between sign-up and the code step):
  `restsLarge` is `focusedField != nil || presentedLegal != nil || viewModel.mode == .confirm` (`||
  viewModel.mode.asksForCode` since 2026-12-23, so the two new code steps keep the whole sheet too) — a focused field (one
  that takes the focus with the sheet still half, as VoiceOver may, grows it late rather than leaving the keyboard to
  push it), a document being read, and the code step, which is all keyboard, so its sheet is large before the field
  focuses and never moves under it. `settleSheet()` is `guard restsLarge || !viewModel.isBusy`, then `detent =
  restsLarge ? .large : .medium`: it grows the sheet for what needs it and gives the size back when nothing does,
  never while a call is out. The keyboard's Go drops the focus while the sign-up is out; without the guard the sheet
  shrank and then grew again for the code step under a keyboard already on its way up. The focus is bound on the
  fields themselves (`focus:` / `focusValue:` of `PasswordField` and `CodeBoxesField`), not on the containers around
  them, so `focusedField` is the one opinion on who is focused.
- `[EmailSignInView.swift:EmailSignInView.focus]`: `guard detent != .large else { focusedField = field; return }`;
  otherwise the detent grows first and `focusedField = field` runs on the next main-queue turn. The password field's
  taps come here too (`takeFocus`): while the sheet is at rest (any detent but `.large`: half, or since 2026-12-05
  the fitted height), and whenever the password shows.
- `[EmailSignInView.swift:EmailSignInView.goBack]`: first sets `fit.contentHeight = 0` and `detent = .medium` in
  one smooth animation (the detent 2026-12-04, the height 2026-12-05: the options rest half, whatever kept the
  sheet taller for the form — the code step, focused or not, and a column the half sheet cut; the options page
  clears the height too once the form is no longer presented, in the same animation, but cleared here the shrink
  starts with the pop);
  then `guard focusedField != nil else { dismiss(); return }`; otherwise `focusedField = nil` and the pop is
  deferred one main-queue turn so the keyboard starts down first.
- `[EmailSignInView.swift:EmailSignInView.submitButton]`: `.disabled(!viewModel.canSubmit && !viewModel.isSubmitting)`
  — the submit keeps its look through its own request (`canSubmit` is false while busy) and the view model ignores a
  second tap; it still dims while a resend runs (`!viewModel.canSubmit` alone before 2026-11-29, which dimmed it while
  submitting too); `resendButton` is `.disabled(viewModel.isBusy)`; the password is masked until the eye is tapped,
  and the eye only draws what was typed over the one secure field, which keeps the focus, so the keyboard and the
  large detent stay and nothing typed is lost (`PasswordField`); the code field replaces the credential fields when
  `viewModel.mode == .confirm` (superseded 2026-12-23: each field shows by what the step holds, below), and what it
  holds is ASCII digits alone, at most
  `AppConfig.Cognito.confirmationCodeLength` of them (`CodeDigits.sanitized(_:length:)`).
- The password reset's screens (2026-12-23):
  - `[EmailSignInView+Fields.swift:EmailSignInView.fields]`: a field shows by what the step's page holds and by
    nothing else. Sign in and sign up: email, password, the rule. The sign-up's code step and the one of an
    address signed up before: the boxes alone. The reset: the boxes over the password and the rule. The rule
    ("At least 8 characters") stands under the password on every step that asks for one, the sign-in's too: its
    submit waits for a password of that length as well (`EmailSignInViewModel.canSubmit`), and the line was there
    before. The code's boxes keep their place and their focus from the code step of an address signed up before
    into the reset that follows it; the view model empties them (`enterCodeStep`).
  - `[EmailSignInView+Fields.swift:EmailSignInView.forgotPasswordButton]`: `.disabled(viewModel.isBusy)` and for
    nothing else: with no address typed it stays live and the session's popup says what is missing.
  - `[PasswordRuleRow.swift:PasswordRuleRow.body]` (the owner's decision of 2026-12-23): "Forgot password?" stands
    trailing on the rule's line under the password of the sign-in step, at the rule's size, in ink, and **adds no
    height**: the line is as high as the rule alone, so the sign-in step is exactly as tall as it was before the
    action existed, the sheet rests where it rested and the push and Back move nothing. The two share the line
    while their one-line widths and a gap of `Spacing.md` fit the column, in whichever language. Where they do
    not, **the rule gives way first** (2026-12-23, after the second judge's read): below the accessibility type
    sizes it is drawn smaller, to no less than `signInRuleMinimumScale` (0.7) of its size, on the same baseline
    and in a line of the same height, so the row is still one line high and the step as tall as without the
    action; the action is never shrunk or wrapped for it. Only where that is not enough, and at the
    accessibility sizes, where `SignInSheet` rests whole and nothing is shrunk for a reader who chose them, the
    action takes a line of its own under the rule, a `Spacing.md` apart, at the trailing edge. Which form it is,
    is measured by `ViewThatFits`, never guessed from a size class. In the seven languages the row is one line
    at the default size and one size up in a 327 pt column (a phone 375 pt wide), and on a phone 402 pt wide up
    to XXXL in five of them and to XXL in Spanish and Portuguese (`PasswordRuleRowTests`; measured on the
    simulator, `docs/notes/auth-and-backend.md`, same date). The action's tap room is a control's 44 pt, centred
    `signInRuleActionRoomOffset` (6 pt) under the words' middle: 8 pt over the line and 20 under it, inside the
    12 pt to the field above and the 24 pt to the submit below. On the sign-up and the reset steps the row has
    no action and is the rule alone, as before.
  - `[EmailSignInView.swift:EmailSignInView.body]`, `[EmailSignInView.swift:EmailSignInView.backButton]`,
    `[EmailSignInView.swift:EmailSignInView.modeToggle]`: while `viewModel.holdsThePage` (a call is out on a code
    step) the sheet's swipe is refused (`interactiveDismissDisabled`) and the back button and the toggle ("Back to
    sign in" there) are disabled, so nobody leaves before the pool's answer is heard; this covers the sign-up's
    code step too, which had no lock. On the credential steps nothing is held: the form that goes cancels its
    call, as before.
  - `[EmailSignInView.swift:EmailSignInView.body]`: the footnote `missingCodeFootnote` shows exactly when
    `viewModel.missingCodeHelp` is not `nil`: on the reset step reached from "Forgot password?", never on the reset
    that follows a confirmation made here.
  - **2026-12-24, what replaces the bullets above.**
    - The rule's line (`[PasswordRuleRow.swift:PasswordRuleRow.body]`; review C 2 and 3). With an action the row
      is `ViewThatFits(in: .horizontal)` over: the line with the rule at the caption's own size; the same line
      with the rule at each of `smallerSizes`, largest first; and the stacked form (the rule leading at the
      whole width, where it may wrap, the action under it at the trailing edge, `Spacing.md` apart). A line is
      an `HStack(alignment: .firstTextBaseline, spacing: 0)` of the rule on one line at its own width
      (`lineLimit(1).fixedSize()`), a `Spacer(minLength: Spacing.md)` and the action at its own width, so a
      candidate that is too wide is passed over, never squeezed: **the rule is always drawn whole, never cut
      and never scaled by the text system**. `smallerSizes` is empty at the accessibility type sizes (nothing
      steps down there; the row stacks as soon as the whole rule does not fit beside the action, which on an
      iPad's column it may not need to at AX1 or AX2); otherwise the whole points from one under
      `LilyTheme.Fonts.captionPointSize(at:)` down to the floor, `max(signInRuleMinimumScale x that size,
      signInRuleMinimumPointSize)`: 12 and 11 pt at the default size (13), 14 pt the least at XXXL (19). The
      line's height and baseline are the action's, set at the full size, so the row is one line high at every
      step. Without an action the row is the rule's text, leading in a row as wide as its column
      (`frame(maxWidth: .infinity, alignment: .leading)`: a bare text would be centred by the fields' column).
    - Where the row turns, from pictures of it in a hosted test (`fix/y3-shots-4/rule-row-hosted-table.txt`,
      columns 272 to 392 pt, seven languages): at the default size it is one line everywhere but in Spanish on
      a 320 pt screen (Display Zoom), where the action stands under a full-size rule (French and Portuguese are
      at 11 pt there, Ukrainian and Polish at 12); on a 402 pt phone it is one line up to XXXL in six languages
      (Portuguese among them since its action is "Esqueceu a senha?") and to XXL in Spanish; every language
      stacks from AX1. A cell that the ratio alone kept on one line with the rule under the floor, or cut,
      stacks now (Spanish at XXL on a 390 pt phone). At those sizes and widths the sheet rests by the form's
      height, not half, so the second line costs what the owner's decision allows.
    - `[EmailSignInView.swift:EmailSignInView.missingCodeFootnote]` (review C 13, decided here: left). The
      reset step's word on a code that does not come stays the column's last line, under the step's two text
      actions, where the number pad covers it as the step opens. Moved up under the subtitle it was tried and
      measured (402 x 874 pt, the default size, English, three lines of caption): the fields stand 60 pt lower,
      "Resend code" at 566 to 610 pt and "Back to sign in" at 610 to 654 against a number pad from 583, so both
      actions go under the pad where they stood over it (506 to 550, and 551 to 595 with its words clear). The
      line is for the rare reader whose code will never come; the two actions are every reader's. It is
      reached by scrolling, read by VoiceOver in its order, and the sign-up's popup now says the same of an
      unfinished sign-up. The picture and the numbers of the other placement are kept
      (`fix/y4f1-proofs/c13-moved-up-default/` in the review folder), for the owner. The row with no action on a
      step (`PasswordRuleRow`) fills its width with the rule leading
      (`PasswordRuleRowInkTests.withoutAnActionTheRuleStandsAtTheLeadingEdgeOfTheWholeRow`).
    - `[EmailSignInView.swift:EmailSignInView.announce]` (review C 6): a change to a code step posts
      `AccessibilityNotification.Announcement` with the step's title and subtitle, as an `AttributedString`
      whose `accessibilitySpeechAnnouncementPriority` is `.high`, so the focus change of the same turn does not
      speak over it. The focus stays on, or goes
      to, the code's field, so VoiceOver would otherwise read nothing of the new page. Not heard on a phone yet.
    - `[EmailSignInView.swift:EmailSignInView.resendButton]` (review B 9): labelled `viewModel.resendLabel`,
      disabled unless `viewModel.canResend`; `.task(id: viewModel.resendFreeAt)` runs `countDownThePause()`,
      which bumps `pauseTick` every `AppConfig.Auth.mailPauseTick` while a pause runs, so the label ("Resend
      code in 27s") and the disabled state are drawn again as the seconds pass, the way the chat's composer
      counts its cooldown.
    - `[EmailSignInView.swift:EmailSignInView.body]` (review C 14): the agreement shows by
      `viewModel.mode.showsAgreement`; no mode is compared in the view any more.
    - The page is held while a code step's call has a caller waiting, as above, and for no longer than the
      session's deadline: 20 s after the tap the slot is given back, `holdsThePage` is false, and the shared
      popup says "Taking longer than usual" over "There's no answer yet. Wait a moment and try again, or go
      back." (on the reset step also "If it went through, sign in with your new password."). The request stays
      out: the same tap again joins it, and `.onDisappear`'s `viewModel.cancel()` (the sheet closed, a document
      pushed over the form) drops its answer (`docs/egm/lily/Core/Auth/EGM.md`; review C must-fix 1, the third
      look's must-fix 3).
  - Nothing here presents a sheet or pushes a page for the new steps: they are states of the one form, as the
    confirmation step is (one layer of sheets). No new motion: a step that follows a call changes with no
    animation, as sign-up to the code step does; the toggle's `.smooth(Duration.fast)` is as it was.
  - The resting sheet (`[SignInSheet.swift:SignInSheet.restDetent]`, unchanged, as is `SignInFormFit`): with
    "Forgot password?" on the rule's line the sign-in column is as tall as it was, so the statements above hold
    again as written: in English at the default size the form fits the half sheet ("17 pt of its 24 over, so
    the push from the providers moves nothing"). Built first as a 44 pt row of its own the same day, the action
    made the sheet rest about 58 pt taller and take that height in one frame at the push and on Back; that
    form is gone (`docs/notes/auth-and-backend.md`, 2026-12-23, the owner's decision). Where the action stacks
    under the rule at a large ordinary type size the column is that line and its gap taller and the sheet rests
    taller for it, by the rule of 2026-12-05 and with that rule's step at the push, which is older than the
    action (the same note).

## Side Effects

- Sign-in: `[SignInOptionsScreen.swift:SignInOptionsScreen.providers]` calls `viewModel.signInWithApple()`,
  `signInWithGoogle()`, `presentEmailForm()`; `[EmailSignInView.swift:EmailSignInView]` calls `viewModel.submit()`
  (button and the password field's `onSubmit`), `viewModel.resendCode()` and `viewModel.toggleMode()`, all reaching
  `SessionController`; since 2026-12-23 also `viewModel.requestPasswordReset()` from "Forgot password?".
- Dismissal: `[SignInSheet.swift:SignInSheet.closeButton]`, the user `onChange`, and
  `[EmailSignInView.swift:EmailSignInView.goBack]` call `dismiss()`.
- Animation: `[EmailSignInView.swift:EmailSignInView.focus]`, `settleSheet()` and `goBack()` animate the detent
  with `.smooth(duration: DesignTokens.Duration.normal)`, and `[SignInOptionsScreen.swift:SignInOptionsScreen.body]`
  its clear of the form's height the same way (2026-12-05); `[EmailSignInView.swift:EmailSignInView.modeToggle]`
  animates the mode switch with `.smooth(duration: DesignTokens.Duration.fast)`.
- `[EmailSignInView.swift:EmailSignInView.focus]`, `[EmailSignInView.swift:EmailSignInView.goBack]`:
  `DispatchQueue.main.async` hops for the focus and the pop.
- `[SignInSheet.swift:SignInSheet.body]`: `.errorPopup(errorCenter)` mounts the shared popup on the sheet;
  `[SignInOptionsScreen.swift:SignInOptionsScreen.body]`: `onChange(of: proxy.size.height, initial: true)` reads
  geometry into state. Pushed inside the profile sheet, the page and the form mount no popup: that sheet's draws.
- Geometry into the sheet's state (2026-12-05): `[SignInSheet.swift:SignInSheet.body]` writes `halfHeight` once;
  `[SignInOptionsScreen.swift:SignInOptionsScreen.body]` writes the two insets of the `formFit` binding and
  `[EmailSignInView.swift:EmailSignInView.body]` its `contentHeight`, which `goBack()` clears and the options
  page clears again, animated, when the form stops being presented. Each write can move `restDetent`, and with
  it the detents the sheet offers. Under the profile sheet the binding is a constant and the writes go nowhere.
- `[EmailSignInView+Agreement.swift:EmailSignInView.agreementFootnote]`: pushes the legal pages
  (`LegalDocumentScreen`) through `presentedLegal`; reading content only, no network.
- No logging, disk or network calls are made directly by these views.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the view-model rules behind these screens are in
  `lilyTests/SignIn`, with the rule for where the sheet rests in `lilyTests/SignIn/SignInFormFitTests.swift`
  (2026-12-05, `@MainActor`), the code's digits rule in `lilyTests/UI/CodeBoxesFieldTests.swift`
  (`CodeDigitsTests`); the sheet itself is
  exercised by the UI tests, `./scripts/ci.sh ui`: `LilySignInTests` — since 2026-12-03
  `testEmailSignUpConfirmsWithTheCodeAndLandsInApp` also pins the two text actions stacked as one group and the
  boxes holding six digits and no more, `testSignUpShowsTheAgreementFootnoteWithWorkingLinks` the terms as a page of
  the sheet with the form keeping what was typed, and, in `LilySignInTests+Fields.swift`,
  `testTheEyeShowsThePasswordAndKeepsTheKeyboard` (the shown text, `auth-password-shown`, reads as typed, the
  secure field keeps the focus through the eye both ways, and typing on after showing and after hiding keeps
  everything typed before), `testAChangeOfStepHidesTheShownPassword` (the shown text goes with the step),
  `testTheSheetKeepsItsSizeFromGoToTheCodeStep` (2026-12-04, under `-mock-auth-confirm`: after Go on the
  password the back button's row, sampled for three seconds, stays within a point of its place with the sheet
  large, then the code step shows and its field takes the focus), `testBackFromTheCodeStepRestsTheSheetHalf`
  (2026-12-04: Back from the code step returns to the options in the half sheet, the providers where they
  stood) and
  `testTheSignUpFormRestsWhereAllOfItShows` (2026-12-05, in place of `testTheSignUpFormScrollsInTheHalfSheet`,
  which swiped the footnote into view in the half sheet: with the sign-up form at rest, the keyboard dropped by
  Return on the password, the back button's row stands more than 20 pt higher than it did with the sign-in form in
  the half sheet and below three tenths of the screen, so the sheet rests taller than half and short of the whole
  screen; the agreement is hittable and wholly on screen without a scroll; and after Back the Close button's row
  is where the back button's stood at half, within 2 pt, so the providers rest half again);
  `LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet` walks the options page pushed on the profile
  sheet, the providers keeping their place after the keyboard and the way back).
- The resting height was looked at on the iPhone 17 Pro simulator (iOS 26.5), under
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`:
  `sim-sign-in-half_sign-up-fitted_options-half.png` (the sign-in form in the half sheet, the sign-up form in the
  fitted sheet with the agreement whole, the providers half again), `sim-sign-up-drag-to-rest-frames.png` and the
  first two frames of `sim-russian-xl-sign-in_sign-up_plus-after-reselect_plus-after-tab.png` (Russian at the XL
  type size: the sign-in form in a sheet a little taller than half, the sign-up form with the agreement whole);
  the owner's report is `phone-sign-up-footnote-cut.png`. Not checked on the phone (iOS 27). No test covers a
  column taller than the fitted sheet can hold, the case in which the form still scrolls at rest; none walks the
  fitted height in another language or at another type size, or a way out of the form other than Back.
- The password reset's screens (2026-12-23), written and compiled with no simulator reachable, **run after the
  reboot the same day: the unit run's 5,778 tests and all 27 walks of `LilySignInTests` pass**. Unit:
  `lilyTests/SignIn/EmailSignInViewModelPageTests.swift` (when the page is held, the footnote, the subtitles). UI,
  `LilySignInTests`: in `lilyUITests/LilySignInTests+Reset.swift`
  `testAForgottenPasswordIsResetWithTheCodeAndSignsIn` (the step's contents, then the code `123456` and a new
  password end signed in), `testARefusedResetCodeShowsThePopupAndKeepsTheStep` (a code that does not match, then
  `000000`, then the mailed one), `testForgotPasswordWithoutAnAddressSaysSoAndStaysOnSignIn`,
  `testBackToSignInFromTheResetStepKeepsTheAddressAndDropsTheCode` and
  `testBackFromTheResetStepRestsTheSheetHalf`; in `lilyUITests/LilySignInTests+TakenAddress.swift`
  `testASignUpForATakenAddressReturnsToSignInWhereTheResetIs` and
  `testAnUnfinishedSignUpIsRefusedAsTakenAndItsOwnPasswordLeadsToItsCode`. Two older walks were changed because the sign-in
  step is taller: `testTheEmailFormKeepsTheTitleWhereTheSheetHadIt` compares the titles by their distance from
  the bar's button, and `testTheSignUpFormRestsWhereAllOfItShows` reads the half sheet's row from the options'
  Close before the push (both are as at `0e042bd` again since the owner's decision of the same day: the step is
  not taller). No walk covers the lock, a language other than English, an accessibility type size or
  the iPad. Screenshots of every step (default size, AX XXXL, Russian, Polish, the iPad) and a film of the push
  were taken after the reboot by a throwaway walk and are with the review, **judged not met**
  (`fix/y3-shots/JUDGE.md` there; `docs/notes/auth-and-backend.md`, same date, "After the reboot").
- "Forgot password?" on the rule's line (2026-12-23, the owner's decision). Unit,
  `lilyTests/SignIn/PasswordRuleRowTests.swift` (hosted layout): `theActionCostsTheRulesLineNoHeight(language:)`
  (in each of the seven languages the row with the action is as high as the rule alone, in the 327 pt column of
  a phone 375 pt wide), `aSizeUpTheRuleGivesWayAndTheRowKeepsItsHeight(language:)` (the same at `.xLarge`),
  `pastWhatTheRuleGivesTheActionTakesItsOwnLine` (at `.xxxLarge` in a 354 pt column Polish shares the line and
  Spanish stacks), `withoutAnActionTheRowIsTheRuleAlone(language:)` (as high as the plain text at six sizes),
  `theActionIsAsHighAsItsWords`, `atTheAccessibilitySizesTheActionTakesItsOwnLine(language:)` (at
  `.accessibility1` and `.accessibility5` in a 392 pt column: the rule, `Spacing.md`, the action) and
  `theLineTurnsByWhatFits`. The suite's measure proposes room under the content: with no height proposed a
  line button measures nothing.
  UI, `lilyUITests/LilySignInTests+Reset.swift`:
  `testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn` (the words on the rule's line and as
  high, the room at least 44 pt, reaching less than 12 pt over the rule and ending over the submit, a tap 10 pt
  under the words shows "Enter your email first"). `testTheEmailFormKeepsTheTitleWhereTheSheetHadIt` and
  `testTheSignUpFormRestsWhereAllOfItShows` pass as written at `0e042bd`. **Run 2026-12-24 on the tree with the
  rule giving way: 5,856 unit tests in 809 suites pass; `LilySignInTests` 27 of 28 at the first run, the 28th
  (`testTheProvidersKeepTheirPlacesAfterTheKeyboardAndTheWayBack`, a UI query timed out after the app stalled
  once) passed in fourteen runs after it** (`docs/notes/build-test-and-simulator.md`). Measured from films, at
  the default size the sheet's top stays within 3.3 pt of its row through the push and Back (the system's lift
  while a control is held), where it stepped 59 pt in one frame; at the larger sizes the sheet steps as it does
  at `0e042bd` and no further, but in Spanish and Portuguese at XXXL, where the row is two lines. The second
  capture (`fix/y3-shots-2/` with the review) was judged met with remarks; the third (`fix/y3-shots-3/`: the
  row in seven languages at six sizes before and after the rule gave way, fifteen films, the sign-up step) is
  **not judged yet**. No walk covers a type size but the default; the sizes are pinned by the hosted unit
  tests. `docs/notes/auth-and-backend.md`, same date, "The owner's decision" and "Where the rule's line turns".
- 2026-12-24 (reviews B and C; the claim path removed). Hosted: `PasswordRuleRowTests` (eight tests: the call
  takes `action:`, the 272 pt column is named, and `theActionKeepsItsHeightUnderAShortProposal`);
  `lilyTests/SignIn/PasswordRuleRowInkTests.swift`, new: the row is drawn to a picture (`ImageRenderer`, two
  pixels a point) with a clear box of the action's size where the action stands, so the only ink is the rule's,
  and its extent is compared with the rule's own words at each size it may be set at:
  `theRuleIsDrawnWholeAtAnAllowedSizeOnEveryPhone` (seven languages, L to XXXL, columns 272, 327, 342, 354, 372
  and 392 pt: the ink is one of the allowed sizes' to within a point, ends a gap short of the action on one
  line, and when stacked is what the rule alone draws at its full size in that column, on one line where its
  words fit one), `theLinesOfARefusedPasswordAreDrawnWholeToo` (the same for the two lines that replace the
  length's while the typed password has a space at an end or is too long; the one about spaces is wider than
  the 272 pt column at XXXL in every language but English and takes two lines of its own there),
  `atTheDefaultSizeTheLongerLinesKeepTheRowOnOneLine` (six languages, every column from 327 pt),
  `inSpanishTheLongerLinesPutTheActionUnderTheRuleOnTheNarrowerPhones` (the exception: up to the 354 pt column
  for the line about spaces, the 327 pt one for the longest password's),
  `onAZoomedPhoneTheLongestLanguagesStackOrStopAtTheFloor` and
  `theFloorIsElevenPointsAtTheDefaultSize`. A rule cut with an ellipsis or scaled under the floor fails the
  first; the heights alone could not see either. No simulator device is 320 pt wide on iOS 26, so for that
  width the hosted test is the evidence. UI (`lilyUITests/LilySignInTests+Reset.swift`,
  `LilySignInTests+TakenAddress.swift`; `AuthIDs` in `lilyUITests/AuthIDs.swift`, the one source of the form's
  identifiers for every walk): `testACodeStepNeverAnsweredIsReleasedAtItsDeadlineWithAPopup` (the mock's stalled
  code: Back disabled while the call is out, "Taking longer than usual", Back enabled again, the step and its fields
  kept); `testAnUnfinishedSignUpIsRefusedAsTakenAndItsOwnPasswordLeadsToItsCode`;
  `testASignUpForATakenAddressReturnsToSignInWhereTheResetIs` (the popup's second sentence too);
  `testAForgottenPasswordIsResetWithTheCodeAndSignsIn` (the step's word on a missing code, the
  resend held and counting); `testBackToSignInFromTheResetStepKeepsTheAddressAndDropsTheCode` (the new password
  dropped too; the tap made once the control stands over the keyboard, `tapOverTheKeyboard`). Deleted with the
  claim path: `testAnAddressSignedUpBeforeIsConfirmedThenResetAndSignedIn`,
  `testBackToSignInFromAnExistingAccountsCodeStepKeepsTheAddress` and the file
  `LilySignInTests+ExistingAccount.swift`. The runs and the evidence (`fix/y3-shots-4/`) are in
  `docs/notes/build-test-and-simulator.md` and `docs/notes/auth-and-backend.md`, 2026-12-24.
