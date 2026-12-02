# Profile Views

Source: `lily/Features/Profile/Views/`

## Overview

The profile sheet (`MainTabView` presents it from the corner button on every tab root since 2026-11-07; before that a
tab): the caller's name, bio and interests as the backend holds them (each with the card and sheet that change it;
the interests' card and editor are `lily/Features/Interests/Views`, 2026-12-01) with
a link row into `SettingsScreen` (the language and currency dropdown cards, the contact (feedback) card, the privacy
policy and the terms of use pushed in place (2026-11-08) and Sign out), or the guest prompt with Sign in and the language, currency and contact rows inline — a guest
gets no Settings screen (2026-11-07). `ProfileView` and the pushed `SettingsScreen` re-render in place when the language
changes rather than being rebuilt like the other tabs, whose rebuild would crossfade over the pick made here.
`SettingsChoiceRow` is the shared dropdown card the language and currency rows are built from.

## Interface

- `ProfileView(dependencies: AppDependencies, language: AppLanguage)` `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`:
  the profile sheet's content — a `NavigationStack` (the sheet's stack) with `ContentScreen`, title
  `AppBranding.profileTitle`; the column of cards sits in a `ScrollView` with `.scrollBounceBehavior(.basedOnSize)`
  (2026-12-01: five cards outgrow the sheet with a long bio or a large text size; they scroll then, and only then);
  the root content carries `.accessibilityElement(children: .contain)` then
  `AccessibilityIdentifiers.profileSheet`, and the stack mounts `.errorPopup(dependencies.errorCenter)` itself (the
  topmost mount draws; the app root's popup sits below the sheet) (2026-11-07); signed in: an `AvatarCircle` of the
  profile name's initials (a glyph while the name is unknown), the name from `dependencies.profile` (a small spinner
  while the first load runs) and the email, then `DisplayNameRow(store:action:)`, `AboutRow(store:action:)`,
  `InterestsRow(store:action:)` (2026-12-01, the Interests feature's card), the
  history link row (2026-11-25: a `SettingsLinkRow` titled `AppBranding.Activity.title` with `Activity.rowSubtitle`,
  `DesignTokens.Symbols.activity` and identifier `AccessibilityIdentifiers.profileActivity`) appending
  `ActivityDestination()` to the sheet's `NavigationPath`, and the
  Settings link row (a `SettingsLinkRow` titled `AppBranding.Settings.title` with `AppBranding.Settings.rowSubtitle`,
  `DesignTokens.Symbols.settings` and identifier `AccessibilityIdentifiers.profileSettings`) appending
  `SettingsDestination()` (2026-11-26: both rode `navigationDestination(isPresented:)` before, but a value link —
  Activity's event and tournament rows — never resolves inside an `isPresented` push, so the sheet pushes by value on
  an explicit path now, `navigationDestination(for:)` each); the stack's root also registers
  `.groupDestinations(dependencies:)` (2026-11-25), so the history's rows push `EventDestination` and
  `TournamentDestination` in place, and `navigationDestination(for: SportEvent.self)` like every tab root
  (2026-12-01: a group reached from the history lists its games, and a card there pushed nothing on this stack); guest: `AppBranding.guestProfileTitle`, `guestProfileMessage` and a
  prominent Sign in, then `LanguageRow`, `CurrencyRow` and `FeedbackRow(action:)` inline; sheets
  `SignInSheet(session:errorCenter:)`, `DisplayNameSheet(viewModel:errorCenter:)` over
  `dependencies.makeDisplayNameViewModel()`, `AboutSheet(viewModel:errorCenter:)` over `dependencies.makeAboutViewModel()`
  and `InterestsSheet(viewModel:errorCenter:)` over `dependencies.makeInterestsViewModel()` (2026-12-01).
- `ActivityScreen(viewModel: ActivityViewModel)` `[lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen]`
  (2026-11-25): the caller's own history pushed from the profile root — inline title `AppBranding.Activity.title`, a
  `ContentScreen` `ScrollView` whose content follows the view model's state (one spinner; one retry with
  `SectionNote(text: History.loadFailedTitle)` and `AppBranding.Groups.tryAgain`; loaded: two `RowsSection`s,
  `Activity.pastGamesTitle` over `SharedEventRow`s, each in a `NavigationLink` to `EventDestination(id:name:)` with
  the "Ended" caption marker (`marksEnded`, 2026-11-26), and
  `Activity.pastTournamentsTitle` over `SharedTournamentRow`s, each a `NavigationLink` to `TournamentDestination`,
  with `Activity.noPastGames` / `noPastTournaments` when empty; each section folded to the view model's visible rows,
  the private `FoldControls` under it — an ink `Activity.showMore` (`activity-more-games` /
  `activity-more-tournaments`) while more remain and `Groups.showLess` (`activity-less-games` /
  `activity-less-tournaments`) once grown, both through `withoutAnimation` so rows and buttons land in one frame,
  2026-11-26); `.task { await viewModel.load() }`.
- `NotificationsScreen(viewModel: NotificationsViewModel)`
  `[lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen]` (2026-11-26): which notifications
  reach this device, pushed from Settings — one spinner until the permission's state answers; not-determined shows
  `Notifications.notDeterminedMessage` and a prominent `enableAction` button (`notifications-enable`) running the
  opt-in; denied shows `deniedMessage` and a glass `openSettingsAction` button (`notifications-open-settings`) opening
  `UIApplication.openSettingsURLString`; authorized shows one `GlassCard` `Toggle` per `NotificationKind` (accent
  tint, title and caption from `AppBranding.Notifications`, the identifier `notifications-toggle-<wire>` on the
  `Toggle` itself so a test finds the switch; the inbox footnote under them was removed the same day, owner's
  call). The state re-reads on `.task` and whenever
  `scenePhase` returns `.active` (back from the system settings).
- `SettingsScreen(dependencies: AppDependencies, language: AppLanguage)`
  `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`: the signed-in settings pushed from the profile
  root (2026-11-07), title `AppBranding.Settings.title`, a `ScrollView` that scrolls only past the screen
  (`.scrollBounceBehavior(.basedOnSize)`): `LanguageRow`, `CurrencyRow`, the Notifications link row (2026-11-26: a
  `SettingsLinkRow` titled `AppBranding.Notifications.title` with `Notifications.rowSubtitle`,
  `DesignTokens.Symbols.notifications` and identifier `AccessibilityIdentifiers.settingsNotifications`, pushing
  `NotificationsScreen(viewModel: dependencies.makeNotificationsViewModel())` through
  `navigationDestination(isPresented:)`), `FeedbackRow` presenting
  `FeedbackSheet(viewModel:errorCenter:)` over `dependencies.makeFeedbackViewModel()`, two `SettingsLinkRow` legal
  rows — `AppBranding.Moderation.privacyLink` / `AppBranding.Settings.privacySubtitle` / `DesignTokens.Symbols.privacy`
  / `AccessibilityIdentifiers.settingsPrivacy` pushing `PrivacyPolicyScreen(language:)` through
  `navigationDestination(isPresented:)` (owner correction 2026-11-08; before that it opened the browser), and
  `Moderation.termsLink` / `Settings.termsSubtitle` / `Symbols.terms` / `settingsTerms` pushing
  `TermsScreen(language:)` the same way (owner decision 2026-11-08; before that it opened
  `AppConfig.Moderation.termsURL` in the browser) — Sign out, a full-width `lilyTextButton()` text action (identifier
  `AccessibilityIdentifiers.settingsSignOut`) moved off the profile header, and Delete account (2026-11-07), a
  full-width destructive `lilyTextButton(color: .red)` (identifier `settingsDeleteAccount`) presenting
  `DeleteAccountSheet(viewModel: dependencies.makeDeleteAccountViewModel(), errorCenter:)` in a sheet. The two sit
  flush in their own `VStack(spacing: DesignTokens.Spacing.accountActions)` (0), one account-actions group whose
  44 pt hit areas' slack keeps the labels apart (owner correction 2026-11-08, `design-and-ui.md`); on regular
  layouts alone the group takes `Spacing.accountActionsFoldClearance` (16) of top padding, so the iPad form sheet's
  fold cuts blank slack instead of the red label mid-glyph (compact stays pixel-identical; `design-and-ui.md`
  2026-11-08 follow-up).
- `LegalScreen(title: String, identifier: String, sections: [AppBranding.Legal.Section])`
  `[lily/Features/Profile/Views/LegalScreen.swift:LegalScreen]` (2026-11-08): the shared rendering of the legal
  reading screens — a `ContentScreen` `ScrollView` under an inline title, the identifier on the content container
  (`.contain` first): every section as a `LilyTheme.Fonts.cardTitle` heading over its paragraphs (`.subheadline` ink;
  a semibold lead runs into its body where the served page has one); the column is `readableColumn()`.
- `PrivacyPolicyScreen(language: AppLanguage)` `[lily/Features/Profile/Views/PrivacyPolicyScreen.swift:PrivacyPolicyScreen]`
  (2026-11-08, owner correction): the policy read in place, pushed from Settings' privacy row — `LegalScreen` titled
  `AppBranding.Moderation.privacyLink`, identifier `AccessibilityIdentifiers.settingsPrivacyPolicy`, over
  `AppBranding.Privacy.sections`. The served page's date line and "also available at" footer stay on the page alone
  (owner decision 2026-11-08). Like `SettingsScreen` it takes the language as an input, so a pick re-renders the push
  in place.
- `TermsScreen(language: AppLanguage)` `[lily/Features/Profile/Views/TermsScreen.swift:TermsScreen]` (2026-11-08,
  owner decision — agreement is by use, the app never prompts to accept terms): the terms read in place, pushed from
  Settings' terms row — `LegalScreen` titled `AppBranding.Moderation.termsLink`, identifier
  `AccessibilityIdentifiers.settingsTermsOfUse`, over `AppBranding.Terms.sections` (no version stamp, nothing to
  accept); the language input re-renders the push in place.
- `LegalSheet(document: Document, language: AppLanguage, errorCenter: ErrorCenter)`
  `[lily/Features/Profile/Views/LegalSheet.swift:LegalSheet]` (2026-11-08, the gate removal): either legal screen
  presented modally — the sign-up footnote's links — in its own `NavigationStack` with Close
  (`AccessibilityIdentifiers.legalClose`), `.errorPopup(errorCenter)` mounted, so a popup draws on the topmost
  surface, and `.presentationDragIndicator(.visible)` (2026-11-15: the grabber on every swipe-closable sheet);
  `Document` (`terms`/`privacy`) maps the footnote's `AppConfig.Legal` link tokens back to a document
  (`Document(agreementURL:)`).
- `DeleteAccountSheet(viewModel: DeleteAccountViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/Profile/Views/DeleteAccountSheet.swift:DeleteAccountSheet]` (2026-11-07, the deletion contract):
  a `NavigationStack` titled `AppBranding.DeleteAccount.title` under
  `.lilyFormSheet(errorCenter:lockedWhile: viewModel.isLocked)` and `.presentationDetents([.large])`, presented from
  Settings (the `TermsSheet` path went with the terms gate, 2026-11-08). Three states: `summary` (the view model's `summaryRows` — zero counts dropped —
  styled as marked rows, 2026-11-08 owner correction: each `DeletionConsequence` a `Label` in `IconColumnLabelStyle`,
  the mark `DesignTokens.Symbols.deletion…` in `Color.lilyAccent` and `accessibilityHidden` beside ink text; the view
  appends the always-true `DeleteAccount.messagesSentence` as the same list's last row (`consequences`); then
  `DeleteAccount.approximate` only when rows show and the `irreversible` note, both `.subheadline` `.secondary`
  (`footnotes`); and the prominent confirm button `deleteAccountConfirm` opening a centered `.alert`
  (`dialogTitle` / destructive `confirmAction` / an explicit Cancel / `irreversible` as the message; 2026-11-29, a
  `confirmationDialog` before) whose destructive action runs
  `viewModel.confirmDeletion()`, the sheet wearing `.tint(Color.lilyInk)` after it so Cancel stays visibly the plain
  way out (the sheet's own content re-tints itself accent inside its `NavigationStack`)); `deleting` (a spinner with
  `DeleteAccount.deleting`); `acknowledgment` (an
  `EmptyStateView` with `Tombstone.symbol`, `deletedTitle`, `deletedMessage` and the prominent `acknowledgeAction`
  button `deleteAccountAcknowledge` running `viewModel.acknowledge()`). The toolbar's Cancel (`deleteAccountCancel`)
  exists only while `!viewModel.isLocked`; `.task` runs `viewModel.prepare()`.
- `DisplayNameRow(store: ProfileStore, action: () -> Void)` `[lily/Features/Profile/Views/DisplayNameRow.swift:DisplayNameRow]`:
  a `SettingsLinkRow` (`lily/Core/UI/Components`) titled `AppBranding.DisplayName.title` with
  `DesignTokens.Symbols.profile`, identifier `AccessibilityIdentifiers.profileName`; the subtitle is
  `AppBranding.DisplayName.defaultSubtitle` ("Choose a name other players will see") while `store.isDefaultName`, else
  `subtitle` ("What other players see").
- `DisplayNameSheet(viewModel: DisplayNameViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/Profile/Views/DisplayNameSheet.swift:DisplayNameSheet]`: a `DraftSheet` titled
  `AppBranding.DisplayName.title` with Save (`AccessibilityIdentifiers.profileNameSave`) and Cancel (`profileNameCancel`)
  around one `Form` `TextField` (`profileNameField`; words capitalised, `.name` content type, no autocorrection) whose
  footer is the draft's `hint` as a `ValidationHint` (`lily/Core/UI/Components`), else `AppBranding.DisplayName.footer`.
- `AboutRow(store: ProfileStore, action: () -> Void)` `[lily/Features/Profile/Views/AboutRow.swift:AboutRow]`: a
  `SettingsLinkRow` titled `AppBranding.About.title` ("About you") with `DesignTokens.Symbols.about`, identifier
  `AccessibilityIdentifiers.profileAbout`; the subtitle is `store.bio` when written (cut to the row's two lines), else
  `AppBranding.About.emptySubtitle` ("Tell other players about yourself").
- `AboutSheet(viewModel: AboutViewModel, errorCenter: ErrorCenter)` `[lily/Features/Profile/Views/AboutSheet.swift:AboutSheet]`:
  a `DraftSheet` titled `AppBranding.About.title` with Save (`AccessibilityIdentifiers.profileAboutSave`) and Cancel
  (`profileAboutCancel`) around one `Form` `TextField(axis: .vertical)` (`profileAboutField`; sentences capitalised,
  `DesignTokens.Layout.aboutFieldLines` 3...8 lines) whose footer is the draft's `hint` as a `ValidationHint`, else
  `AppBranding.About.footer`.
- `LanguageRow(language: LanguageStore)` `[lily/Features/Profile/Views/LanguageRow.swift:LanguageRow]`: choices "System"
  (`AppBranding.Settings.systemLanguage`) plus every `AppLanguage.allCases` by its `nativeName`; identifier
  `AccessibilityIdentifiers.profileLanguage`.
- `CurrencyRow(currency: CurrencyStore)` `[lily/Features/Profile/Views/CurrencyRow.swift:CurrencyRow]`: choices
  "System (<region code>)" plus `AppConfig.Currency.offered`, each named through `Price.name(for:locale:)` in the
  app's locale (`@Environment(\.locale)`); the card shows `preference.fixedCode` or the system title; identifier
  `AccessibilityIdentifiers.profileCurrency`.
- `SettingsChoice<Value: Hashable>: Identifiable` `[lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoice]`:
  `value`, `title`; `id` is the value.
- `SettingsChoiceRow<Value: Hashable>(title:systemImage:value:identifier:choices:selection: Binding<Value>)`
  `[lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow]`: a `GlassCard` button that opens a popover
  of rows with a mark on the current one.

## Invariants

- Feedback needs an account: a guest tapping the contact card gets the sign-in sheet instead, logged at info under
  `.auth` `[lily/Features/Profile/Views/ProfileView.swift:openFeedback]`; a signed-in caller reaches the form from
  Settings, whose row presents the sheet directly `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`.
- The signed-in root holds exactly the header, the name, bio and interests cards, the Activity link and the Settings
  link; language, currency, the
  contact card and Sign out moved into `SettingsScreen`, whose list ends in Sign out then Delete account (2026-11-07,
  the relocation contract's session-state matrix and its pinned summary-rendering and teardown rules: zero-count
  summary lines are dropped, the messages sentence always renders, the sheet stays locked from the confirm on, the
  acknowledgment is hosted by `DeleteAccountSheet` itself and only its tap triggers the account-deleted session end),
  and the guest root keeps the three rows inline — guests get no Settings screen. The rows keep their identifiers
  (`profile-language`, `profile-currency`, `profile-feedback`) wherever they sit, so UI tests change navigation only.
- `FeedbackRow` (on the guest root and on Settings), `DisplayNameRow`, `AboutRow` and `InterestsRow` (the last three
  also take the store object) are given `.id(language)` because a closure input is not a change SwiftUI counts, so they would keep the old
  copy `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`; the Settings link row and the legal rows take
  their copy as plain inputs, which the language re-render recomputes.
- The in-app documents mirror the pages Laurel serves at `AppConfig.Moderation.privacyURL` / `termsURL` — the
  canonical addresses App Store Connect points at — section for section and fact for fact (`AppBranding.Privacy`,
  `AppBranding.Terms`): a change to either side lands in both in the same change; the policy page's date line and
  self-referencing footer and the terms page's version stamp stay on the pages alone (owner decision 2026-11-08:
  agreement is by use, so no version is put to the reader and nothing asks to be accepted)
  `[lily/Features/Profile/Views/PrivacyPolicyScreen.swift:PrivacyPolicyScreen]`,
  `[lily/Features/Profile/Views/TermsScreen.swift:TermsScreen]`,
  `[lily/Features/Profile/Views/LegalSheet.swift:LegalSheet]`.
- The profile loads lazily, once per session, from the `.task(id: session.state.user?.id) { await
  profile.loadIfNeeded() }` on `ProfileView`'s `NavigationStack` — the sheet's content, so it runs only while the
  sheet is up (the corner button reads the snapshot alone). Since 2026-12-01 the store has a second caller, the
  interests prompt (`InterestsPrompt`), which reads the profile only for an account that registered on this device
  (2026-12-02): in the check a registration on the landing starts, and in the read its `refresh()` starts beside an
  active sync run while a first-frame interests page is up and the profile is not loaded (a later run repeats it
  only after a failure). Once such a read answered, this task is a no-op. An account that existed, or one that is
  not being asked, costs no request there, whatever the device holds about its interests: its profile is read when
  the sheet opens, by this task `[lily/Features/Interests/State/InterestsPrompt.swift:refresh]`;
  the header shows the backend's name,
  a spinner only while the first load runs and nothing when it failed (the cards below still write)
  `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`, `[lily/Features/Profile/Views/ProfileView.swift:signedIn]`.
- A pick applies at once through the store's `select(_:)`, with no animation
  `[lily/Features/Profile/Views/LanguageRow.swift:selection]`, `[lily/Features/Profile/Views/CurrencyRow.swift:selection]`,
  `[lily/Core/Localization/LanguageStore.swift:LanguageStore.select]`, `[lily/Core/Currency/CurrencyStore.swift:CurrencyStore.select]`.
- The offered currencies are `AppConfig.Currency.offered` (EUR, USD, GBP, PLN, CHF, CZK, HUF, RON, SEK, NOK, DKK, UAH,
  CAD, BRL) `[lily/Features/Profile/Views/CurrencyRow.swift:choices]`,
  `[lily/Config/AppConfig+Currency.swift:AppConfig.Currency.offered]`; the languages are `AppLanguage.allCases`
  `[lily/Features/Profile/Views/LanguageRow.swift:choices]`, `[lily/Core/Localization/Models/AppLanguage.swift:AppLanguage]`.
- The dropdown is a popover, not a `Menu` (iOS morphs a menu's label into the menu and empties the card's slot); it
  opens upward (`arrowEdge: .bottom`), takes the card's width up to `DesignTokens.Layout.dropdownMaxWidth` (400) and
  caps its height at `DesignTokens.Layout.dropdownRows` (6) rows of a `@ScaledMetric` row height seeded from
  `DesignTokens.Layout.controlHeight` (44), so it ends on a row's edge
  `[lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow]`, `[lily/Config/DesignTokens+Settings.swift]`,
  `[lily/Config/DesignTokens.swift:DesignTokens.Layout.controlHeight]`.
- The current choice carries the `.isSelected` trait and a check mark; a pick closes the popover before writing the
  selection `[lily/Features/Profile/Views/SettingsChoiceRow.swift:list]`.
- The card's value is one line with `DesignTokens.Layout.menuLabelMinimumScale` (0.8)
  `[lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow]`, `[lily/Config/DesignTokens+Settings.swift]`.

## Side Effects

- `session.signOut()` in a `Task` from Settings' Sign out `[lily/Features/Profile/Views/SettingsScreen.swift:signOutButton]`.
- The delete flow's network and session effects run through `DeleteAccountViewModel` (`../ViewModels/EGM.md`): the
  plan load on the sheet's `.task`, the `DELETE` and the poll from the alert's destructive action, the
  account-deleted session end from the acknowledge tap `[lily/Features/Profile/Views/DeleteAccountSheet.swift:DeleteAccountSheet]`.
- Sheets: `SignInSheet` (a guest's Sign in, or feedback asked for as a guest), `DisplayNameSheet` from
  `dependencies.makeDisplayNameViewModel()`, `AboutSheet` from `dependencies.makeAboutViewModel()` and
  `InterestsSheet` from `dependencies.makeInterestsViewModel()`
  `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`; `FeedbackSheet` from
  `dependencies.makeFeedbackViewModel()` on Settings `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`.
- No browser round trips: the privacy and terms rows push `PrivacyPolicyScreen` and `TermsScreen` in place
  (2026-11-08) `[lily/Features/Profile/Views/SettingsScreen.swift:privacyRow]`,
  `[lily/Features/Profile/Views/SettingsScreen.swift:termsRow]`.
- `ProfileStore.loadIfNeeded()` (`GET /api/profile` once per session) from the `.task(id: session.state.user?.id) {
  await profile.loadIfNeeded() }` on `ProfileView`'s `NavigationStack`
  `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`.
- `ActivityViewModel.load()` (the `.past` events read and the `.mine` tournaments read) from `ActivityScreen`'s
  `.task` (2026-11-25) `[lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen]`.
- `LanguageStore.select(_:)` and `CurrencyStore.select(_:)` on a pick `[lily/Features/Profile/Views/LanguageRow.swift:selection]`,
  `[lily/Features/Profile/Views/CurrencyRow.swift:selection]`.
- An info log under `.auth` when a guest asks to send feedback `[lily/Features/Profile/Views/ProfileView.swift:openFeedback]`.
- No network, disk or timers of their own; `#Preview` blocks use `AppDependencies.makeMock()`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Preferences` covers the choice stores behind these rows, `lilyTests/Profile`
  the store, the editors' model, `SettingsConfigTests` — the Settings glyphs and copy keys, the delete copy and the
  launch-argument literal — `PrivacyConfigTests` and `TermsConfigTests` — the two documents' shapes, every key resolving in all
  seven languages, the terms' agreement-by-use framing — `DeleteAccountViewModelTests` and `ActivityViewModelTests`, the history screen's model); `./scripts/ci.sh ui`
  (`LilyProfileTests` walks the display name and the "About you" cards and sheets and opens "Activity" from
  its row — `testActivityOnProfileListsPastGames`, 2026-11-25; the "Interests" card and its editor are walked by
  `LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile` and
  `testSkippingTheInterestsPageLeavesThemToProfile`, 2026-12-01, and the card's nudge for an account that existed
  and was not asked by `testAnAccountThatExistedIsNotAskedItsInterests`, 2026-12-02; the notification switches flip
  and flip back —
  `LilySettingsTests.testNotificationSwitchesFlipInSettings`, 2026-11-26; `LilySettingsTests` the Settings
  push, the guest root, a language pick inside Settings, the privacy policy and the terms pushed in place with their
  first sections rendered, Sign out, the delete flow end to end on the mock backend and
  the deleted sender's tombstone under `-mock-deleted-user`).
