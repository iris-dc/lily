> The contract of `lily/Features/Profile/Views` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Profile/Views/EGM.md`.

# Profile Views

Source: `lily/Features/Profile/Views/`

## Overview

The profile sheet (`MainTabView` presents it from the corner button on every tab root since 2026-11-07; before that a
tab): the caller's name, bio and interests as the backend holds them (each with the card and the page that change
it; the interests' card and editor are `lily/Features/Interests/Views`, 2026-12-01) with
a link row into `SettingsScreen` (the language and currency dropdown cards, the contact (feedback) card, the privacy
policy and the terms of use pushed in place (2026-11-08) and Sign out), or the guest prompt with Sign in and the language, currency and contact rows inline — a guest
gets no Settings screen (2026-11-07). `ProfileView` and the pushed `SettingsScreen` re-render in place when the language
changes rather than being rebuilt like the other tabs, whose rebuild would crossfade over the pick made here.
`SettingsChoiceRow` is the shared dropdown card the language and currency rows are built from. Everything a card or a
row opens is a page pushed on the sheet's own stack, with the bar's back button as the way out, never a second sheet
over this one (2026-12-03, one layer of sheets, `AGENTS.md`; the editors, the contact form, the delete flow and the
guest's sign-in were sheets before). Since 2026-12-19, in a build with Premium, the signed-in profile carries
Premium's card under the header (the door to the offer, or to the store's page for a member), a member's avatar
wears the ring with the chip under the email, and the delete page tells a member that Apple keeps billing the
subscription (`lily/Features/Premium/Views`, [Premium Views](../../Premium/Views/EGM.md)). Since 2026-12-22 the
circle at the top of the signed-in profile shows the caller's photo and, where the backend takes photos, is the
way to the photo's own page (`ProfilePhotoButton`, `ProfilePhotoScreen`): the library, the camera, the framing page
and the removal, each a page pushed on the sheet's stack (the shared pages are
[Media Views](../../../Core/Media/Views/EGM.md); `docs/notes/photos.md`).

## Interface

- `ProfileView(dependencies: AppDependencies, language: AppLanguage)` `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`:
  the profile sheet's content — a `NavigationStack` (the sheet's stack) with `ContentScreen`, title
  `AppBranding.profileTitle`; the column of cards sits in a `ScrollView` with `.scrollBounceBehavior(.basedOnSize)`
  (2026-12-01: five cards outgrow the sheet with a long bio or a large text size; they scroll then, and only then);
  the root content carries `.accessibilityElement(children: .contain)` then
  `AccessibilityIdentifiers.profileSheet`, and the stack mounts `.errorPopup(dependencies.errorCenter)` itself (the
  topmost mount draws; the app root's popup sits below the sheet) (2026-11-07); signed in: an `AvatarCircle` of the
  profile name's initials (a glyph while the name is unknown), the name from `dependencies.profile` (an invisible
  `LoadingSpace` on its line while the first load runs, a small spinner until 2026-12-10; the name fades in under
  the header's own `.animation(value: profile.displayName)`) and the email, then `DisplayNameRow(store:action:)`,
  `AboutRow(store:action:)`,
  `InterestsRow(store:action:)` (2026-12-01, the Interests feature's card), the
  history link row (2026-11-25: a `SettingsLinkRow` titled `AppBranding.Activity.title` with `Activity.rowSubtitle` (a function since
  2026-12-13, `rowSubtitle()`, which names the sessions in a build with coaches),
  `DesignTokens.Symbols.activity` and identifier `AccessibilityIdentifiers.profileActivity`) appending
  `ActivityDestination()` to the sheet's `NavigationPath`, the coaching row (2026-12-11: a `SettingsLinkRow`
  with `DesignTokens.Symbols.coaches` and identifier `AccessibilityIdentifiers.profileCoaching`,
  `"profile-coaching"`, drawn only while `dependencies.navigation.shows(.coaches)` and
  `dependencies.myCoach.profileRow` is not `nil`; its title and subtitle are the row's, `CoachProfileRow.become`
  reading "Coach on iskra" over the door's line and `.coaching` "My coaching" over "Requests, sessions and your
  hours", `lily/Features/Coaches/Models/CoachProfileRow.swift`; its tap calls `openCoaching(_:)`, which pushes
  nothing on the sheet's stack) `[lily/Features/Profile/Views/ProfileView.swift:coachingRow]`,
  `[lily/Features/Profile/Views/ProfileView.swift:openCoaching]`, and the
  Settings link row (a `SettingsLinkRow` titled `AppBranding.Settings.title` with `AppBranding.Settings.rowSubtitle`,
  `DesignTokens.Symbols.settings` and identifier `AccessibilityIdentifiers.profileSettings`) appending
  `SettingsDestination()` (2026-11-26: both rode `navigationDestination(isPresented:)` before, but a value link —
  Activity's event and tournament rows — never resolves inside an `isPresented` push, so the sheet pushes by value on
  an explicit path now, `navigationDestination(for:)` each); the stack's root also registers
  `.groupDestinations(dependencies:)` (2026-11-25), so the history's rows push `EventDestination` and
  `TournamentDestination` in place, and `navigationDestination(for: SportEvent.self)` like every tab root
  (2026-12-01: a group reached from the history lists its games, and a card there pushed nothing on this stack); guest: `AppBranding.guestProfileTitle`, `guestProfileMessage` and a
  prominent Sign in, then `LanguageRow`, `CurrencyRow` and `FeedbackRow(action:)` inline. It presents no sheet
  (2026-12-03): the three cards append `ProfileEditor.name` / `.about` / `.interests`
  (`lily/Features/Profile/Models/ProfileDestinations.swift`) and one `navigationDestination(for: ProfileEditor.self)`
  builds `DisplayNameScreen(viewModel:)` over `dependencies.makeDisplayNameViewModel()`, `AboutScreen(viewModel:)`
  over `dependencies.makeAboutViewModel()` or `InterestsScreen(viewModel:)` over
  `dependencies.makeInterestsViewModel()` `[lily/Features/Profile/Views/ProfileView.swift:editor]`; the guest's Sign
  in, and a guest's contact row, append `SignInDestination()`, whose destination is `SignInOptionsScreen(session:
  language:detent: .constant(.large))` (`lily/Features/SignIn/Views`; the sheet is full height already, so the
  form's detent has nothing to grow) `[lily/Features/Profile/Views/ProfileView.swift:openSignIn]`. Before that day
  these were four sheets over the profile sheet: `SignInSheet`, `DisplayNameSheet`, `AboutSheet` and
  `InterestsSheet`, each handed the `errorCenter`.
- `ActivityScreen(viewModel: ActivityViewModel)` `[lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen]`
  (2026-11-25): the caller's own history pushed from the profile root — inline title `AppBranding.Activity.title`, a
  `ContentScreen` `ScrollView` whose content follows the view model's state under
  `arrivalFade(on: viewModel.phase)` (2026-12-10: both lists fade in together, and a reload or a fold swaps
  nothing) (one invisible `LoadingSpace`, a spinner until 2026-12-10; one retry with
  `SectionNote(text: History.loadFailedTitle)` and `AppBranding.Groups.tryAgain`; loaded: two `RowsSection`s,
  `Activity.pastGamesTitle` over `SharedEventRow`s, each in a `NavigationLink` to `EventDestination(id:name:)` with
  the "Ended" caption marker (`marksEnded`, 2026-11-26), and
  `Activity.pastTournamentsTitle` over `SharedTournamentRow`s, each a `NavigationLink` to `TournamentDestination`,
  with `Activity.noPastGames` / `noPastTournaments` when empty; each section folded to the view model's visible rows,
  the private `FoldControls` under it (Core's `ShowMoreControls` now, under the same identifiers; and since
  2026-12-13 a third section, the finished coach sessions, see that date at the end of this section) — an ink
  `Activity.showMore` (`activity-more-games` /
  `activity-more-tournaments`) while more remain and `Groups.showLess` (`activity-less-games` /
  `activity-less-tournaments`) once grown, both through `withoutAnimation` so rows and buttons land in one frame,
  2026-11-26); `.task { await viewModel.load() }`.
- `NotificationsScreen(viewModel: NotificationsViewModel)`
  `[lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen]` (2026-11-26): which notifications
  reach this device, pushed from Settings — one invisible `LoadingSpace` until the permission's state answers (a
  spinner until 2026-12-10), the column wearing `arrivalFade(on: viewModel.authorization)` so the answer, and what
  a grant or a refusal puts in its place, fades in; not-determined shows
  `Notifications.notDeterminedMessage` and a prominent `enableAction` button (`notifications-enable`) running the
  opt-in; denied shows `deniedMessage` and a glass `openSettingsAction` button (`notifications-open-settings`) opening
  `UIApplication.openSettingsURLString`; authorized shows one `GlassCard` `Toggle` per `NotificationKind` (accent
  tint, title and caption from `AppBranding.Notifications`, the identifier `notifications-toggle-<wire>` on the
  `Toggle` itself so a test finds the switch; the inbox footnote under them was removed the same day, owner's
  call). The kinds are `NotificationKind.offered` since 2026-12-07 (slice Y5 of the coaches plan;
  `NotificationKind.allCases` before): event reminders, match reminders and cancelled events as before, then the
  two booking kinds, "Coaching updates" (`bookingUpdate`, `notifications-toggle-booking_update`) and "Session
  reminders" (`bookingReminder`, `notifications-toggle-booking_reminder`), five switches in the cases' order
  `[lily/Core/Push/Models/NotificationKind.swift:NotificationKind.offered]`. The state re-reads on `.task` and whenever
  `scenePhase` returns `.active` (back from the system settings).
- `SettingsScreen(dependencies: AppDependencies, language: AppLanguage)`
  `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`: the signed-in settings pushed from the profile
  root (2026-11-07), title `AppBranding.Settings.title`, a `ScrollView` that scrolls only past the screen
  (`.scrollBounceBehavior(.basedOnSize)`): `LanguageRow`, `CurrencyRow`, the Notifications link row (2026-11-26: a
  `SettingsLinkRow` titled `AppBranding.Notifications.title` with `Notifications.rowSubtitle`,
  `DesignTokens.Symbols.notifications` and identifier `AccessibilityIdentifiers.settingsNotifications`, pushing
  `NotificationsScreen(viewModel: dependencies.makeNotificationsViewModel())` through
  `navigationDestination(isPresented:)`), `FeedbackRow` pushing
  `FeedbackScreen(viewModel:)` over `dependencies.makeFeedbackViewModel()` the same way (2026-12-03; presenting
  `FeedbackSheet` before), two `SettingsLinkRow` legal
  rows — `AppBranding.Moderation.privacyLink` / `AppBranding.Settings.privacySubtitle` / `DesignTokens.Symbols.privacy`
  / `AccessibilityIdentifiers.settingsPrivacy` pushing `PrivacyPolicyScreen(language:)` through
  `navigationDestination(isPresented:)` (owner correction 2026-11-08; before that it opened the browser), and
  `Moderation.termsLink` / `Settings.termsSubtitle` / `Symbols.terms` / `settingsTerms` pushing
  `TermsScreen(language:)` the same way (owner decision 2026-11-08; before that it opened
  `AppConfig.Moderation.termsURL` in the browser) — Sign out, a full-width `lilyTextButton()` text action (identifier
  `AccessibilityIdentifiers.settingsSignOut`) moved off the profile header, and Delete account (2026-11-07), a
  full-width destructive `lilyTextButton(color: .red)` (identifier `settingsDeleteAccount`) pushing
  `DeleteAccountScreen(viewModel: dependencies.makeDeleteAccountViewModel())` (since 2026-12-19 also
  `onManageSubscription: dependencies.premiumDeletionNote`, `nil` for anyone but a Premium member) through
  `navigationDestination(isPresented:)` (2026-12-03; presenting `DeleteAccountSheet` in a sheet before). The two sit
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
- `LegalDocumentScreen(document: LegalDocument, language: AppLanguage)`
  `[lily/Features/Profile/Views/LegalDocumentScreen.swift:LegalDocumentScreen]` (2026-12-03): either legal reading
  screen by its document — `TermsScreen(language:)` for `.terms`, `PrivacyPolicyScreen(language:)` for `.privacy`
  — what the sign-up footnote's links push inside the sign-in sheet (`EmailSignInView`), so the documents read
  there exactly as they do from Settings. It replaced `LegalSheet` (2026-11-08, the gate removal), which presented
  the same screens modally in a `NavigationStack` of its own with Close (`AccessibilityIdentifiers.legalClose`,
  removed with it), its own `.errorPopup` and the grabber; its nested `Document` is now `LegalDocument`
  (`../Models/EGM.md`).
- `DeleteAccountScreen(viewModel: DeleteAccountViewModel)` (since 2026-12-19 `init(viewModel:onManageSubscription:
  (() async -> Void)? = nil)`, the entry of that date at the end of this section)
  `[lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen]` (2026-11-07, the deletion contract;
  `DeleteAccountSheet(viewModel:errorCenter:)`, a sheet with its own stack, popup and large detent, until
  2026-12-03): a `ContentScreen` page titled `AppBranding.DeleteAccount.title`, pushed from
  Settings (the `TermsSheet` path went with the terms gate, 2026-11-08), with
  `.navigationBarBackButtonHidden(viewModel.isLocked)` and `.interactiveDismissDisabled(viewModel.isLocked)`: the
  bar's back button leaves only before the confirm; past it the flow owns the page and the profile sheet around
  it. Its errors draw in the profile sheet's popup. Three states, drawn by the view model's `stage` and fading
  one into the next through `arrivalFade(on: viewModel.stage)` (2026-12-10; an unanimated `if` chain on
  `isDeleted` and `isDeleting` before): `summary` (the view model's `summaryRows` — zero counts dropped —
  styled as marked rows, 2026-11-08 owner correction: each `DeletionConsequence` a `Label` in `IconColumnLabelStyle`,
  the mark `DesignTokens.Symbols.deletion…` in `Color.lilyAccent` and `accessibilityHidden` beside ink text; the view
  appends the always-true `DeleteAccount.messagesSentence` as the same list's last row (`consequences`); then
  `DeleteAccount.approximate` only when rows show and the `irreversible` note, both `.subheadline` `.secondary`
  (`footnotes`); and the prominent confirm button `deleteAccountConfirm` opening a centered `.alert`
  (`dialogTitle` / destructive `confirmAction` / an explicit Cancel / `irreversible` as the message; 2026-11-29, a
  `confirmationDialog` before) whose destructive action runs
  `viewModel.confirmDeletion()`, the page wearing `.tint(Color.lilyInk)` after it so Cancel stays visibly the plain
  way out (the page's own content is tinted accent before the alert is attached); since 2026-12-10 nothing
  stands in for the counts while the preview loads — the spinner above the list left — so the messages sentence,
  the `irreversible` note and the button draw on the first frame; the list and its footnotes wear
  `arrivalFade(on: viewModel.summaryRows.isEmpty)`, so a preview that lands with counts fades the whole list
  across (the list without counts out where it stood, the list with them in, the two sentences now below the
  counts; nothing slides), and an empty or a failed preview never moves it); `deleting`
  (`DeleteAccount.deleting` alone, in words, since 2026-12-10; a spinner over it before); `acknowledgment` (an
  `EmptyStateView` with `Tombstone.symbol`, `deletedTitle`, `deletedMessage` and the prominent `acknowledgeAction`
  button `deleteAccountAcknowledge` running `viewModel.acknowledge()`). There is no toolbar Cancel since 2026-12-03
  (`deleteAccountCancel` was removed with it; it existed only while `!viewModel.isLocked`, as the back button does
  now); `.task` runs `viewModel.prepare()`.
- `DisplayNameRow(store: ProfileStore, action: () -> Void)` `[lily/Features/Profile/Views/DisplayNameRow.swift:DisplayNameRow]`:
  a `SettingsLinkRow` (`lily/Core/UI/Components`) titled `AppBranding.DisplayName.title` with
  `DesignTokens.Symbols.profile`, identifier `AccessibilityIdentifiers.profileName`; the subtitle is
  `AppBranding.DisplayName.defaultSubtitle` ("Choose a name other players will see") while `store.isDefaultName`, else
  `subtitle` ("What other players see").
- `DisplayNameScreen(viewModel: DisplayNameViewModel)`
  `[lily/Features/Profile/Views/DisplayNameScreen.swift:DisplayNameScreen]` (`DisplayNameSheet(viewModel:errorCenter:)`,
  a `DraftSheet`, until 2026-12-03): a `DraftScreen` (`lily/Core/UI/Components`) titled
  `AppBranding.DisplayName.title`, pushed from its card, with Save (`AccessibilityIdentifiers.profileNameSave`) in the
  bar and no Cancel (`profileNameCancel` removed; the back button is the way out, hidden while the save is out)
  around one `Form` `TextField` (`profileNameField`; words capitalised, `.name` content type, no autocorrection) whose
  footer is the draft's `hint` as a `ValidationHint` (`lily/Core/UI/Components`), else `AppBranding.DisplayName.footer`.
- `AboutRow(store: ProfileStore, action: () -> Void)` `[lily/Features/Profile/Views/AboutRow.swift:AboutRow]`: a
  `SettingsLinkRow` titled `AppBranding.About.title` ("About you") with `DesignTokens.Symbols.about`, identifier
  `AccessibilityIdentifiers.profileAbout`; the subtitle is `store.bio` when written (cut to the row's two lines), else
  `AppBranding.About.emptySubtitle` ("Tell other players about yourself").
- `AboutScreen(viewModel: AboutViewModel)` `[lily/Features/Profile/Views/AboutScreen.swift:AboutScreen]`
  (`AboutSheet(viewModel:errorCenter:)`, a `DraftSheet`, until 2026-12-03):
  a `DraftScreen` titled `AppBranding.About.title`, pushed from its card, with Save
  (`AccessibilityIdentifiers.profileAboutSave`) in the bar and no Cancel
  (`profileAboutCancel` removed) around one `Form` `TextField(axis: .vertical)` (`profileAboutField`; sentences capitalised,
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
- **2026-12-13.** `ActivitySessionsSection(viewModel: ActivityViewModel)`
  [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionsSection`]: "Past sessions" on Activity, drawn by
  `ActivityScreen` after the games and the tournaments. `ActivitySessionRow(session: ActivitySession, onOpen: ()
  -> Void)` [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionRow`]. Identifiers: `activity-sessions`
  (the section, a container), `activity-session-row-<booking id>`, `activity-more-sessions`,
  `activity-less-sessions`. `ActivityScreen`'s two older sections are private `games` and `tournaments` views
  now, unchanged in what they draw [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen.content`].
- **2026-12-19, iskra Premium** (the views are [Premium Views](../../Premium/Views/EGM.md), the why
  `docs/notes/premium.md`). No new file here; three files changed.
  - `ProfileView` [`lily/Features/Profile/Views/ProfileView.swift:ProfileView`]: a private `isMember`
    (`AppConfig.FeatureFlags.premium && dependencies.premium.store.isPremium`). Signed in, in a build with
    Premium (and, since the merge review of 2026-12-20, only once `dependencies.premium.store.isKnown`),
    `PremiumProfileCard(isMember:action:)` stands under the header and over the name's card, with
    `.id(language)`; its action starts `Task { await dependencies.openPremiumFromProfile() }` (identifier
    `profile-premium`). The header's `AvatarCircle` wears `.premiumRing(isMember)` and, for a member,
    `PremiumChip()` stands under the email (`premium-member-chip`), fading in under the header's
    `.animation(..., value: isMember)`, which is `nil` unless `motion.allowsMovement` (the view reads `\.motion`:
    the ring and the chip move the header, and that is not the user's own drag)
    [`lily/Features/Profile/Views/ProfileView.swift:signedIn`]. The `NavigationStack` itself wears
    `.environment(\.memberMarkOpensOffer, true)`, under the sheet's `.errorPopup`: the pages pushed on a stack
    read the stack's environment.
  - `DeleteAccountScreen` [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen`]:
    `init(viewModel: DeleteAccountViewModel, onManageSubscription: (() async -> Void)? = nil)`; when it is
    given the closure, the summary draws `DeletionPremiumNote(onManage:)` under the consequences and the
    footnotes, in the same scrolling column, over the confirm button
    [`lily/Features/Profile/Views/DeleteAccountScreen.swift:summary`] (identifiers `deletion-premium-note`,
    `deletion-premium-manage`).
  - `SettingsScreen` hands `DeleteAccountScreen` `dependencies.premiumDeletionNote`
    [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen`].
- **2026-12-22, the caller's photo** (two new files; `ProfileView.swift` changed):
  - `ProfileView` has an explicit `init(dependencies: AppDependencies, language: AppLanguage)`, the same
    signature as before, which makes one `ProfilePhotoModel` (`dependencies.makeProfilePhotoModel()`) and holds
    it in `@State` for the sheet's life, so the photo's page and the pages over it share the picked picture. The
    signed-in header's circle is `ProfilePhotoButton(displayName:photo:isMember:isOffered:action:)`, handed
    `profile.avatar`, `dependencies.offersPhotos` and an action that appends `ProfilePhotoStep.page` to the path,
    and the stack registers the photo's pages through `.profilePhotoPages(model:path:)`
    [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.init(dependencies:language:)`, `signedIn`].
  - `ProfilePhotoButton(displayName: String?, photo: RemotePhoto?, isMember: Bool, isOffered: Bool, action: () -> Void)`
    [`lily/Features/Profile/Views/ProfilePhotoButton.swift:ProfilePhotoButton`]: the circle at the top of the
    caller's own profile (identifier `profile-photo` while it is a button).
  - `ProfilePhotoScreen(model: ProfilePhotoModel, open: (ProfilePhotoStep) -> Void)`
    [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen`]: the photo's own page
    (identifiers `profile-photo-page`, a container, `profile-photo-library`, `profile-photo-camera`,
    `profile-photo-remove` and `profile-photo-progress`).
  - `View.profilePhotoPages(model: ProfilePhotoModel, path: Binding<NavigationPath>)`
    [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:View.profilePhotoPages(model:path:)`], over the private
    `ProfilePhotoPages`: one `navigationDestination(for: ProfilePhotoStep.self)` for the four pages.

- **2026-12-25** (LF-03). `DeleteAccountScreen.init(viewModel:)`: the `onManageSubscription` parameter is gone
  (`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen`).

## Invariants

- One layer of sheets (2026-12-03): `ProfileView` and `SettingsScreen` hold no `.sheet`; every flow they open is
  pushed on the profile sheet's stack, and a page that writes hides the back button and locks the sheet's swipe
  while the write is out (`DraftScreen` for the three editors, `FeedbackScreen`, `DeleteAccountScreen`). Known
  remainder: a detail pushed inside the sheet from Activity (an event, a group, a tournament) still presents its
  own sheets `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`,
  `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`.
- Open, older than the 2026-12-03 round and left as it was: `DeleteAccountScreen`'s lock stops the user's ways
  out (the back button, the edge swipe, the sheet's drag), not the app's own. The profile sheet dismissed by the
  app while a deletion is in flight (an invite link, `InviteLinkRouter.receive(_:)`, or a tapped notification,
  through `AppNavigation`; both clear `isProfilePresented`) would take the page away and leave the
  acknowledgment unseen `[lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen]`,
  `[lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter.receive(_:)]`.
- The path resets when a user id appears (`.onChange(of: session.state.user?.id)`: `path = NavigationPath()` for a
  non-nil id), so a guest who signed in on the pushed pages is back on the root, now their own profile; a
  sign-out changes nothing here (Settings' Sign out lowers the sheet before the session ends, since 2026-12-04;
  any other end of the session closes it, `AppNavigation.sessionDidEnd()`)
  `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`.
- Sign out is one motion (2026-12-04, the owner: logging out teleports to the landing). The tap starts a `Task`
  that awaits the private `signOut()`: `sessionController.signOut(after:)` with a preparation that sets a local
  flag and awaits `navigation.leaveShell()`, then `navigation.shellLeaveDidSettle()` only if that preparation
  ran. `leaveShell()` runs beside the session's last word: the profile sheet goes
  down and the landing fades in over the shell as it stands, and the session ends once the sheet has gone, the
  fade has run and the last word is said, so it ends out of sight; the shell takes no touches and no keyboard
  shortcuts meanwhile (`docs/egm/lily/Core/Navigation/EGM.md`, `docs/egm/lily/Core/Auth/EGM.md`,
  `docs/egm/lily/App/EGM.md`). Only the sign-out that covered the shell uncovers it: a second tap while one is in
  flight is turned away before its preparation runs, so it never left and must not clear the first one's cover;
  for the one that did leave, `shellLeaveDidSettle()` uncovers the shell again if the sign-out stood down
  (the session changed hands during the last word). Before the round the session ended under the sheet: the
  root's cross-fade to the landing ran behind it, unseen, and the sheet was torn down with the old shell in one
  frame. A first version lowered the sheet and only then signed out, which left about half a second of the
  signed-in shell and then emptied it in one frame under a landing that had only begun to fade
  (`docs/notes/shell-and-navigation.md`, 2026-12-04 round 4). Open: on a stalled network the inert landing stands
  until the last word is said (the push device's unregistration and the statistics flush, up to 3 s each, one
  after the other); and the account-deleted end, which the acknowledge tap on `DeleteAccountScreen` triggers,
  still ends the session under the sheet, without this path
  `[lily/Features/Profile/Views/SettingsScreen.swift:signOut]`,
  `[lily/Features/Profile/Views/SettingsScreen.swift:signOutButton]`.
- Feedback needs an account: a guest tapping the contact card gets the sign-in options pushed instead, logged at
  info under `.auth` `[lily/Features/Profile/Views/ProfileView.swift:openFeedback]`; a signed-in caller reaches the
  form from Settings, whose row pushes the page directly `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`.
- The signed-in root holds exactly the header, the name, bio and interests cards, the Activity link, since
  2026-12-11 the coaching row while one is offered (the next bullet), and the Settings
  link; language, currency, the
  contact card and Sign out moved into `SettingsScreen`, whose list ends in Sign out then Delete account (2026-11-07,
  the relocation contract's session-state matrix and its pinned summary-rendering and teardown rules: zero-count
  summary lines are dropped, the messages sentence always renders, the page and the sheet around it stay locked
  from the confirm on, the
  acknowledgment is hosted by `DeleteAccountScreen` itself and only its tap triggers the account-deleted session end),
  and the guest root keeps the three rows inline — guests get no Settings screen. The rows keep their identifiers
  (`profile-language`, `profile-currency`, `profile-feedback`) wherever they sit, so UI tests change navigation only.
- The coaching row is the way into coaching that is always there, between the Activity link and the Settings
  link, for a signed-in caller only (2026-12-11; a guest's root has none: Find's card is a guest's way in). Which
  row, if any, is `CoachProfileStore.profileRow` over the own-coach store: `.coaching` for a caller the device
  knows to be a coach, `.become` for one the backend answered is none, and nothing while that read is out or
  failed, since nobody knows then; nor is it drawn in a build whose shell draws no Coaches tab
  (`navigation.shows(.coaches)`). The sheet starts no read for it: the own coach is read by the shell's sync
  and the Coaches root, and the row follows the store. Neither row opens a page inside the sheet. `.coaching`
  calls `navigation.showCoaches(.coaching)`, which lowers the shell's sheets and lands on the Coaching pane.
  `.become` starts `Task { await navigation.requestCoachWizardFromProfile() }`: the sheet goes down first
  (`closeProfile()`), and only once it has gone is the flow asked for (`requestCoachWizard()`: Find shown, the
  intent left for the Coaches tab's door to take), because the tab presents the flow and a presentation begun
  under a sheet still on its way down is refused; a session that ended while the sheet went down takes the ask
  with it. Like the Settings and Activity rows, its title and subtitle are plain inputs the language re-render
  recomputes, so it needs no `.id(language)`
  `[lily/Features/Profile/Views/ProfileView.swift:coachingRow]`,
  `[lily/Features/Profile/Views/ProfileView.swift:openCoaching]`,
  `[lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow]`,
  `[lily/Core/Navigation/AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizardFromProfile()]`.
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
  `[lily/Features/Profile/Views/LegalDocumentScreen.swift:LegalDocumentScreen]`.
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
  an empty line (`LoadingSpace`, a spinner until 2026-12-10) only while the first load runs and nothing when it
  failed (the cards below still write)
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
- The Notifications screen draws a switch for exactly the kinds of `NotificationKind.offered`, in that order,
  and never names a kind itself (2026-12-07): the two booking kinds are offered only while
  `AppConfig.FeatureFlags.coaches` is on, so with the coaches feature pulled from a build the screen shows the
  three switches it showed before; each switch reads `viewModel.isEnabled(kind)` and writes
  `viewModel.set(kind, enabled:)`, whatever the kind
  `[lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.content]`,
  `[lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.toggleRow]`,
  `[lily/Core/Push/Models/NotificationKind.swift:NotificationKind.isAboutBookings]`.
- The current choice carries the `.isSelected` trait and a check mark; a pick closes the popover before writing the
  selection `[lily/Features/Profile/Views/SettingsChoiceRow.swift:list]`.
- The card's value is one line with `DesignTokens.Layout.menuLabelMinimumScale` (0.8)
  `[lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow]`, `[lily/Config/DesignTokens+Settings.swift]`.
- **2026-12-13, the sessions' section.** Drawn only while `viewModel.sessions` is not empty: no heading and
  no "none yet" line for the many who never book a coach, or in a build without coaches. Its rows are the
  shared `RowsSection` under `AppBranding.Activity.pastSessionsTitle` over `viewModel.visibleSessions`, with
  `ShowMoreControls` under them, the whole a container under `activity-sessions` (`.contain` first, so the
  rows keep their own identifiers). A row is `GroupRowContent` with the coaches mark
  (`DesignTokens.Symbols.coaches`), the session's `title` and `caption()`, drawn as the game and tournament
  rows are. It is a plain `Button`, not a `NavigationLink`: the session's page stands on the Coaches tab's
  stack, not on the profile sheet's, so the tap runs `viewModel.open(session)` in a `Task`, which lowers the
  sheet and lands on the Coaches tab; the game and tournament rows still push on the sheet's stack
  [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionsSection.body`, `ActivitySessionRow.body`].
- **2026-12-19, Premium on the profile.** The card is drawn for a signed-in caller in a build with Premium,
  member or not (since the merge review of 2026-12-20 only once the backend has answered for them,
  `dependencies.premium.store.isKnown`: until then there is no card, so a member whose state was not read yet is
  never shown "See plans"); a guest has none. Who is a member is the store's word (`PremiumStore.isPremium`,
  false until the backend answered in this session), so the ring and the chip arrive with that answer and the
  card, titled "iskra Premium" either way, reads "Become a founding member" ("See plans" since 2026-12-20, and
  its tap leads straight to the plans: someone who asked to subscribe is not first told what Premium adds) unless
  that answer says member, and "Manage subscription" once it does. The sheet still presents nothing (one layer of
  sheets): the offer is the shell's cover, raised once this sheet has gone, and a member's tap raises the store's
  own page over it. `\.memberMarkOpensOffer` is true for every page pushed on the sheet's stack, so another
  member's chip on a profile reached from here opens no second sheet: it asks for the offer the way the card
  does, this sheet down first (`AppNavigation.offerPremium(.memberMark)`, which lets the sheet go before it
  raises the cover) [`lily/Features/Profile/Views/ProfileView.swift:ProfileView`,
  `lily/App/AppDependencies+Premium.swift:AppDependencies.openPremiumFromProfile()`].
- **2026-12-19, the delete page's note.** Drawn only when the page was handed `onManageSubscription`, which
  the composition root gives for a Premium member alone: Apple bills the subscription and a deleted account
  does not end it, so the page says so before the confirm and offers the store's page. It stands in the
  summary alone; the locked wait and the acknowledgment do not draw it. The note changes nothing in the delete
  flow itself: the confirm is not held back for a member
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:summary`,
  `lily/App/AppDependencies+Premium.swift:AppDependencies.premiumDeletionNote` (gone 2026-12-25: the page reads `DeleteAccountViewModel.subscriptionWarning` and calls its `manageSubscription()`)].
- **2026-12-22, the circle.** `ProfilePhotoButton` draws the caller's photo over their initials (the profile glyph
  while the name is unknown) with the member's ring, as the header's circle did. While `isOffered` it is a button
  that wears a camera mark at its lower trailing edge, a mark filled with the accent inside a ring of the page's
  colour mixed with a part of the glow's maroon, so it reads as cut out of the page behind the top of the profile
  and not as an outline, and VoiceOver names it "Add a photo" without a photo and "Change your photo" with one; otherwise it is
  the plain circle with no mark, no identifier and no tap. A photo the caller already has is drawn either way
  [`lily/Features/Profile/Views/ProfilePhotoButton.swift:ProfilePhotoButton.body`, `ProfilePhotoButton.badge`].
- **2026-12-22, the photo's page.** `ProfilePhotoScreen` is a `ContentScreen` titled "Photo": the photo large
  (the initials until there is one), a line under it that shows an upload's share and keeps its room when none is
  out, so the circle never moves when one starts, and pinned at the bottom "Choose from library", "Take a photo"
  only where the device has a camera, and "Remove photo" only while there is a photo. Removing asks first in a
  centred alert. While the model is busy (an upload or a removal) the three are disabled, the back button is
  hidden and the sheet's swipe is locked: nothing leads away until the write settles. Nothing spins. That a photo
  is set is read off the page by "Remove photo" being there (`profile-photo-remove`), which is what a walk waits
  for after an upload
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen.body`, `progress`, `actions`].
- **2026-12-22, one layer of sheets.** The library, the camera and the framing page are pages on the profile
  sheet's own stack, never a sheet or a cover over it. A picked or shot picture takes the place of the page it
  was picked on, so Back from the framing page is the photo's page and not an empty camera; "Use photo" returns
  to the photo's page first and starts the upload after, so the upload is seen there. A pick the library could
  not hand over, and bytes the framing page cannot read, return to the photo's page and are reported. In a run
  with the stand-in pick "Choose from library" goes straight to the framing page with a drawn picture. The pages
  are taken off down to the depth the photo's page stood at when it opened one: the depth is taken at that tap
  and not when the page appears, since an appearance is also what a swipe back that was called off looks like. A
  picture is framed only while the library or the camera still stands over the photo's page (a path no deeper
  than the page is left alone), and the library's read ends with its page, so a pick that arrives late is handed
  to nobody. The framing page draws only while the model holds
  a pick, and the model holds it until the upload is over, so the page keeps its picture while it slides away
  after "Use photo" [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.page(_:)`,
  `ProfilePhotoPages.frame(_:)`, `ProfilePhotoPages.returnToPage()`, `ProfilePhotoScreen.chooseFromLibrary()`].
- 2026-12-26. The stack carries `pushesByValue(onto:)` with its bound path, so a chat a pushed page opens in
  place goes onto that path [`lily/Features/Profile/Views/ProfileView.swift:ProfileView`].

- **2026-12-25.** The summary draws `DeletionPremiumNote` whenever `viewModel.subscriptionWarning != .none`, with that
  standing; its button runs `viewModel.manageSubscription()`. The coaching row's mark is
  `DesignTokens.Symbols.deletionBookingsCancelled` (`DeleteAccountScreen.swift:DeleteAccountScreen.symbol`).
- **2026-12-26 (part 11).** `DeleteAccountScreen` draws the packs row with `DesignTokens.Symbols.deletionPacksClosed`
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:symbol(for:)`]. Unseen on a simulator.

## Side Effects

- Settings' Sign out runs `Task { await signOut() }` (2026-12-04; the session's `signOut()` straight from the tap
  before): `dependencies.sessionController.signOut { left = true; await dependencies.navigation.leaveShell() }`,
  then `if left { dependencies.navigation.shellLeaveDidSettle() }`. It lowers the profile sheet and covers the
  shell with the landing (`AppNavigation.isLeavingShell`) while the session says its last word, ends the
  session, and clears the cover it set; a sign-out turned away clears nothing
  `[lily/Features/Profile/Views/SettingsScreen.swift:signOut]`,
  `[lily/Core/Navigation/AppNavigation.swift:AppNavigation.leaveShell()]`,
  `[lily/Core/Auth/SessionController.swift:signOut(after:)]`.
- The delete flow's network and session effects run through `DeleteAccountViewModel` (`../ViewModels/EGM.md`): the
  plan load on the page's `.task`, the `DELETE` and the poll from the alert's destructive action, the
  account-deleted session end from the acknowledge tap `[lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen]`.
- Pushes on the sheet's stack (sheets until 2026-12-03): `SignInOptionsScreen` (a guest's Sign in, or feedback
  asked for as a guest), `DisplayNameScreen` from
  `dependencies.makeDisplayNameViewModel()`, `AboutScreen` from `dependencies.makeAboutViewModel()` and
  `InterestsScreen` from `dependencies.makeInterestsViewModel()`
  `[lily/Features/Profile/Views/ProfileView.swift:ProfileView]`; `FeedbackScreen` from
  `dependencies.makeFeedbackViewModel()` and `DeleteAccountScreen` from `dependencies.makeDeleteAccountViewModel()`
  on Settings `[lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen]`. Their errors draw in the one
  `.errorPopup` the profile sheet mounts.
- The coaching row (2026-12-11) leaves the sheet: for a coach `AppNavigation.showCoaches(.coaching)` (the
  profile and review sheets lowered, the Coaches tab selected, its stack emptied, the Coaching pane shown from
  its top); for a caller who is none a `Task` running `AppNavigation.requestCoachWizardFromProfile()`
  (`closeProfile()`, then `showCoaches(.find)` and `pendingCoachWizard = true`, which the Coaches tab's
  `CoachDoor` takes and answers with the become-a-coach flow). No network of its own, and no log from this view
  `[lily/Features/Profile/Views/ProfileView.swift:openCoaching]`,
  `[lily/Core/Navigation/AppNavigation+CoachWizard.swift:AppNavigation.requestCoachWizard()]`.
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
- **2026-12-13.** A session row's tap calls `ActivityViewModel.open(_:)`: the profile sheet goes down and
  the Coaches tab shows the session's page ([Implementations](../Implementations/EGM.md))
  [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionsSection.body`].
- **2026-12-19.** The Premium card's tap starts a `Task` running `AppDependencies.openPremiumFromProfile()`: for
  a member the store's subscriptions page (`PremiumStore.manage()`); for anyone else
  `AppNavigation.offerPremium(.profile)`, which lowers this sheet and raises the offer as the shell's cover once
  it has gone. The delete page's Manage subscription awaits the closure it was handed, the same store page. A
  store page that cannot open is reported to the shared popup by the composition root
  (`AppDependencies.managePremium()`), which this sheet's own `.errorPopup` draws. The views read
  `PremiumStore.isPremium` and make no request for it: the state is the shell's sync's to read. No log from these
  views
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`].
- **2026-12-22.** `ProfileView` builds a `ProfilePhotoModel` when it is made. The photo's pages write the
  sheet's `NavigationPath` (appends, and removals down to the photo's page) and start `Task { await
  model.use(crop:) }` and `Task { await model.remove() }`; what those do is the model's
  ([ViewModels](../ViewModels/EGM.md)). The circle draws the photo through the loader in the environment
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages`].

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Preferences` covers the choice stores behind these rows, `lilyTests/Profile`
  the store, the editors' model, `SettingsConfigTests` — the Settings glyphs and copy keys, the delete copy and the
  launch-argument literal — `PrivacyConfigTests` and `TermsConfigTests` — the two documents' shapes, every key resolving in all
  seven languages, the terms' agreement-by-use framing — `DeleteAccountViewModelTests` and `ActivityViewModelTests`, the history screen's model); `./scripts/ci.sh ui`
  (`LilyProfileTests` walks the display name and the "About you" cards and pages and opens "Activity" from
  its row — `testActivityOnProfileListsPastGames`, 2026-11-25; `testProfileCardsPushTheirPagesOnTheSheet` pins that
  each of the three cards pushes its page, the root's bar gone (a sheet would leave it up), with no Cancel and the
  back button returning to the root, and that Settings' "Contact us" and "Delete account" rows push theirs the
  same way, Settings' bar gone and back again; `testAGuestSignsInOnPagesPushedOnTheProfileSheet` that a guest's
  Sign in pushes the options with no Close, that the providers stand where they stood once the email form's
  keyboard has come and gone, and that a sign-in two pages deep lands on the root, 2026-12-03; the "Interests"
  card and its editor are walked by
  `LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile` and
  `testSkippingTheInterestsPageLeavesThemToProfile`, 2026-12-01, and the card's nudge for an account that existed
  and was not asked by `testAnAccountThatExistedIsNotAskedItsInterests`, 2026-12-02; the notification switches flip
  and flip back —
  `LilySettingsTests.testNotificationSwitchesFlipInSettings`, 2026-11-26, which since 2026-12-07 also finds the
  two booking switches, `notifications-toggle-booking_update` and `notifications-toggle-booking_reminder`, beside
  the event reminders' (that every one of the five kinds is offered while the coaches flag is on is pinned in
  the unit tests by `lilyTests/Push/BookingPushTests.swift`, `theTwoKindsAreMutedByTheirWireNames`; no test
  runs with the flag off); `LilySettingsTests` the Settings
  push, the guest root, a language pick inside Settings, the privacy policy and the terms pushed in place with their
  first sections rendered, Sign out (`testSigningOutFromSettingsReturnsToTheLanding`: the landing's button
  appears and the shell's tab bar goes; the motion, the sheet going down while the landing fades in over the
  shell, was filmed 2026-12-04, `docs/notes/shell-and-navigation.md`), the delete flow end to end on the mock
  backend — where, since 2026-12-03,
  `assertTheDeletePageHasNoWayOut(but:)` pins the page's lock at the acknowledgment: no button in the bar, and
  an edge swipe and a drag on the sheet both leave the page up — and
  the deleted sender's tombstone under `-mock-deleted-user`). Not covered: the profile sheet dismissed by the
  app itself while a deletion is in flight (the open point under Invariants).
- The coaching row (2026-12-11). Unit: which row a caller is offered is pinned in
  `lilyTests/Coaches/CoachDoorHintsTests.swift`, `theProfilesRowFollowsWhatTheBackendSaidOfTheCaller` (none
  before the own-coach read answered, `.become` once it answered "no coach", none after a failed read,
  `.coaching` for a coach the device knows of, and the two titles); what the `.become` tap sets off in
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`, `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone` (the
  sheet is lowered at once, and the tab, the pane and the intent move only after `profileDidDismiss()`) and
  `anAskMadeOnTheProfileIsDroppedWhenTheSessionEndsMeanwhile`, and through the composition root
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`. `coachingRow` and `openCoaching(_:)` have no
  unit test: they are view code. UI, on the mock world (`./scripts/ci.sh ui`, or shard 5 with
  `LilyProfileTests`): `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow`
  (`lilyUITests/LilyProfileTests+Coaching.swift`): a signed-in caller who is no coach finds `profile-coaching`
  labelled "Coach on iskra" on the sheet; its tap opens the become-a-coach flow on its first page, which asks
  nothing; cancelled there the flow closes without a question, over the Coaches tab on Find, where the door's
  card stands, with the profile sheet gone. Not covered by any UI test: the "My coaching" row of a coach
  (`-mock-coach`), the row's absence while the own-coach read is out or failed, and a build without the tab.
- **2026-12-13.** On a simulator (`lilyUITests/LilyProfileTests+Sessions.swift`):
  `LilyProfileTests.testActivityListsTheFinishedSessionsAndARowOpensTheSessionsPage` (the mock caller's two
  finished sessions with Marta under "Past sessions", the later first; the profile's link row names the
  sessions; a row opens the session's page with the profile sheet gone, and Back leads to My sessions) and
  `testACoachsActivityAlsoListsTheSessionsTheyGave` (`-mock-coach`: a lesson given says "Your client" and opens
  over the Coaching pane). No walk reaches "Show more" in the section (the mock world's sessions are fewer
  than a batch), and none sees the screen's retry after an unread list.
- **2026-12-14.** A session row's tap moves the screen at once: the opener lands before it reads the
  caller's coach ([Implementations](../Implementations/EGM.md)); the film is `shots/films2/activity-row` in the
  round's folder, against `activity-row-before`. Nothing in this folder changed for it.
- **2026-12-15.** `testACoachsActivityAlsoListsTheSessionsTheyGave` now also reads the page a given lesson's
  row opens: it stands whole on the booking the row handed it (the status "Finished", the offer the row
  named), which no store holds ([Implementations](../Implementations/EGM.md), same date). Nothing in this
  folder changed for it.
- **2026-12-19, Premium.** On a simulator (`lilyUITests/LilyPremiumTests.swift`, `./scripts/ci.sh ui`, the shard
  of `LilyCoachSetupTests`): `testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark` (a signed-in caller
  finds `profile-premium` reading "Become a founding member" ("See plans" since 2026-12-20, when the walk was
  rewritten: the tap opens the plans at once, with no `premium-continue`) and no chip; its tap leads through
  the offer to a purchase; "See my profile" brings the sheet back with `premium-member-chip`, and the card then reads "Manage
  subscription") and `testARegistrationIsFollowedByTheWelcomeOfferOnce` (the card stays on Profile after the
  welcome offer was closed). The wiring behind the card and the note is
  `lilyTests/App/AppDependenciesPremiumTests.swift` (`aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer`);
  `ProfileView`'s card, ring and chip and `DeleteAccountScreen`'s note have no unit test: they are view code.
  Walked by no test: a member's tap on the card, the note on the delete page and its Manage subscription, the
  ring, and another member's chip on a profile pushed inside this sheet.
- **2026-12-22, the caller's photo.** `ProfilePhotoButton`, `ProfilePhotoScreen` and the pages' routing have no
  unit test: they are view code; the model under them is pinned by `lilyTests/Profile/ProfilePhotoModelTests` and
  the store by `ProfilePhotoTests`. On a simulator `lilyUITests/LilyProfileTests+Photo.swift`
  (`testAProfilePhotoIsFramedSetAndRemoved`, with `-mock-attachment-picker`): the circle reads "Add a photo" and
  opens the page "Photo" with nothing to remove; the library's button leads to "Move and pinch", where "Use photo"
  becomes enabled and the picture is pinched; using it leads back to the photo's page, where "Remove photo"
  appears and becomes enabled once the upload settled; back on the profile the circle reads "Change your photo";
  the page is opened again, the removal is confirmed in the alert, "Remove photo" goes, and back on the profile
  the circle reads "Add a photo" again. Walked by no test: the camera, the system's library page (so neither a
  pick that arrives after its page left nor a called-off swipe back), a failed upload on the page, and a profile
  against a backend that takes no photos.

- **2026-12-25.** `lilyUITests/LilySettingsTests.swift:testDeletingTheAccountWalksToTheSignedOutLanding` reads "2
  coaching sessions and requests will be cancelled".
- 2026-12-26 (part 11): `SettingsConfigTests` (the symbol resolves).

- **2026-12-26 (review finding LF-07).** `ProfilePhotoPages` keeps where the photo's page stands in a
  `PhotoPagePath` (`Features/Profile/Models`) in place of its `pageDepth` count: `frame(_:)` asks
  `takesPicture(at:)`, `returnToPage()` takes off `pagesOver(at:)`; the rule is unchanged and pinned by
  `lilyTests/Profile/PhotoPagePathTests`. The system's library page is met by
  `lilyUITests/LilyProfileTests+Library.swift:testTheLibraryIsAPageOverThePhotosPageAndBackReturnsToIt` (no pick: the
  page, its way back, the page again); a pick that arrives after its page left is still walked by no test, and is
  covered below the view by `PhotoPagePathTests` and `lilyTests/Media/PickReadingTests`. Written and not run on
  this date.
