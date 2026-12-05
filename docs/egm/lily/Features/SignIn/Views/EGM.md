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
presented as sheets, `LegalSheet`, until 2026-12-03).

Files: `lily/Features/SignIn/Views/SignInSheet.swift`, `lily/Features/SignIn/Views/SignInOptionsScreen.swift`,
`lily/Features/SignIn/Views/EmailSignInView.swift`, `lily/Features/SignIn/Views/EmailSignInView+Agreement.swift`.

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
- `[EmailSignInView.swift:EmailSignInView.credentialFields]`: `TextField(AppBranding.emailFieldPlaceholder)` with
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
- `[EmailSignInView.swift:EmailSignInView.codeField]`: `CodeBoxesField(code: $viewModel.code, length:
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
- `[EmailSignInView.swift:View.firstTapGrowsTheSheet]`: `private extension View`; `func firstTapGrowsTheSheet(detent:
  PresentationDetent, action: @escaping () -> Void) -> some View`, an overlay of a clear tap-catching view present
  only while `detent != .large`, hidden from accessibility, on the email field and the code boxes; the password field
  does the same through its own `interceptsTaps` and `takeFocus`, over its text alone, so the eye stays free.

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
  otherwise;
  `.onChange(of: restsLarge)` and `.onChange(of: viewModel.isBusy)` both run `settleSheet()` (2026-12-04; one
  `onChange(of: wantsLargeSheet)` before, which shrank the sheet the moment the keyboard's Go dropped the focus);
  `.onDisappear { viewModel.cancel() }` stops the form's call whenever the form goes away, a document pushed over
  it included, which is why `openLegal(_:)` opens none while a call is out (`viewModel.isBusy`): the push would
  end it with its outcome unknown. What was typed stays for the way back.
- `[EmailSignInView.swift:EmailSignInView.restsLarge]`, `[EmailSignInView.swift:EmailSignInView.settleSheet]`
  (2026-12-04, the owner's "the sheet moves up and down several times" between sign-up and the code step):
  `restsLarge` is `focusedField != nil || presentedLegal != nil || viewModel.mode == .confirm` — a focused field (one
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
  `viewModel.mode == .confirm`, and what it holds is ASCII digits alone, at most
  `AppConfig.Cognito.confirmationCodeLength` of them (`CodeDigits.sanitized(_:length:)`).

## Side Effects

- Sign-in: `[SignInOptionsScreen.swift:SignInOptionsScreen.providers]` calls `viewModel.signInWithApple()`,
  `signInWithGoogle()`, `presentEmailForm()`; `[EmailSignInView.swift:EmailSignInView]` calls `viewModel.submit()`
  (button and the password field's `onSubmit`), `viewModel.resendCode()` and `viewModel.toggleMode()`, all reaching
  `SessionController`.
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
  `~/.claude/projects/-Users-makshr-lily/reviews/2026-12-05-corrections/`:
  `sim-sign-in-half_sign-up-fitted_options-half.png` (the sign-in form in the half sheet, the sign-up form in the
  fitted sheet with the agreement whole, the providers half again), `sim-sign-up-drag-to-rest-frames.png` and the
  first two frames of `sim-russian-xl-sign-in_sign-up_plus-after-reselect_plus-after-tab.png` (Russian at the XL
  type size: the sign-in form in a sheet a little taller than half, the sign-up form with the agreement whole);
  the owner's report is `phone-sign-up-footnote-cut.png`. Not checked on the phone (iOS 27). No test covers a
  column taller than the fitted sheet can hold, the case in which the form still scrolls at rest; none walks the
  fitted height in another language or at another type size, or a way out of the form other than Back.
