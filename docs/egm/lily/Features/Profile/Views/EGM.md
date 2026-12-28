# Profile: Views

Source: `lily/Features/Profile/Views/`

The profile sheet and everything pushed on its stack: the caller's own profile (or the guest's prompt), the editors
of the name and the bio, the photo's pages, Activity, Settings with its language and currency cards, Notifications,
the legal reading screens and the delete-account flow. `MainTabView` presents `ProfileView` as the one profile sheet.

Nothing here presents a sheet or a cover: every flow is a page pushed on the profile sheet's own `NavigationStack`.
No view here calls a repository; views read stores and view models and ask the composition root
(`AppDependencies`) for them. No `ProgressView` stands anywhere: what is awaited is `LoadingSpace`, and what
arrives fades in.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The sheet's root

- `ProfileView`: the profile sheet's content; owns the sheet's `NavigationStack` and its path, mounts the sheet's
  `.errorPopup`, and takes the `language` as an input so the screen re-renders in place on a pick
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView`].
- `ProfilePhotoButton`: the circle at the top of the caller's profile, a button to the photo's page while photos
  are offered [`lily/Features/Profile/Views/ProfilePhotoButton.swift:ProfilePhotoButton`].
- `DisplayNameRow`, `AboutRow`: the link rows to the name and bio editors
  [`lily/Features/Profile/Views/DisplayNameRow.swift:DisplayNameRow`; `lily/Features/Profile/Views/AboutRow.swift:AboutRow`].
- `LanguageRow`, `CurrencyRow`: the two setting cards, on the guest's root and on Settings
  [`lily/Features/Profile/Views/LanguageRow.swift:LanguageRow`; `lily/Features/Profile/Views/CurrencyRow.swift:CurrencyRow`].
- `SettingsChoiceRow`, `SettingsChoice`: a setting as one card that opens its choices in a popover
  [`lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow`].

### Pushed pages

- `DisplayNameScreen`, `AboutScreen`: one field and Save in the bar, over the shared `DraftScreen`
  [`lily/Features/Profile/Views/DisplayNameScreen.swift:DisplayNameScreen`;
  `lily/Features/Profile/Views/AboutScreen.swift:AboutScreen`].
- `ProfilePhotoScreen`: the caller's photo large, with the library, the camera and the removal under it; its
  `open` closure pushes one of the photo's own pages [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen`].
- `View.profilePhotoPages(model:path:)`: registers the photo's page, the library, the camera and the framing page on
  the sheet's stack [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:profilePhotoPages(model:path:)`].
- `ActivityScreen`: the caller's past games, finished tournaments and finished coach sessions
  [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen`].
- `ActivitySessionsSection`, `ActivitySessionRow`: the "Past sessions" section and its row
  [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionsSection`].
- `SettingsScreen`: the signed-in settings; takes the `language` as an input like `ProfileView`
  [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen`].
- `NotificationsScreen`: the system permission's state, then one switch per push kind
  [`lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen`].
- `DeleteAccountScreen`: the summary, the confirmation, the locked wait and the acknowledgment
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen`].
- `LegalScreen`: the shared rendering of a legal document's sections
  [`lily/Features/Profile/Views/LegalScreen.swift:LegalScreen`].
- `PrivacyPolicyScreen`, `TermsScreen`: the two documents, each taking the `language` as an input
  [`lily/Features/Profile/Views/PrivacyPolicyScreen.swift:PrivacyPolicyScreen`;
  `lily/Features/Profile/Views/TermsScreen.swift:TermsScreen`].
- `LegalDocumentScreen`: either document by its `LegalDocument`, for the sign-in sheet and the paywall
  [`lily/Features/Profile/Views/LegalDocumentScreen.swift:LegalDocumentScreen`].

## Invariants

### One sheet, one stack

- `ProfileView` and `SettingsScreen` hold no `.sheet` and no cover; the editors, Activity, Settings, the photo's
  pages and the guest's sign-in are pushes on the sheet's stack [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- Settings, Activity, the editors, the photo's pages and the sign-in ride the path as values (`SettingsDestination`,
  `ActivityDestination`, `ProfileEditor`, `ProfilePhotoStep`, `SignInDestination`): a value link never resolves
  inside an `isPresented` push [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.path`;
  `lily/Features/Profile/Models/ProfileDestinations.swift:ProfileEditor`].
- The stack registers the shared group destinations and a `SportEvent` destination, so Activity's rows and what
  they lead to open in place [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`;
  `lily/Features/Groups/Views/GroupDestinations.swift:groupDestinations`].
- The stack carries `pushesByValue(onto:inSheet: true)` with its path, so a chat a pushed page opens goes onto the
  sheet's own path, and a form a detail on it would raise as a sheet is pushed there too
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`; `lily/Core/Navigation/StackPush.swift:pushesByValue`].
- `memberMarkOpensOffer` is `true` on the stack, so a member's mark on a pushed profile leads to the offer without a
  second sheet [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`;
  `lily/Features/Premium/Views/MemberMarkEnvironment.swift:memberMarkOpensOffer`].
- The sheet mounts its own `.errorPopup`; the root's popup sits below the sheet
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- The path resets to the root when a user id appears, so a guest who signed in on the pushed pages lands on their
  own profile [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- Settings' own pushes (Notifications, the two documents, the contact form, the delete flow) are `isPresented`
  destinations; their factories run on every pass of the body and must stay free of side effects
  [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.body`].

### The profile root

- The profile loads once per session from the sheet's `.task(id:)` on the user id (`ProfileStore.loadIfNeeded()`)
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- A signed-in root holds the header, the Premium card, the name, bio and interests rows, the Activity row, the
  coaching row and the Settings row, in that order [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- A guest's root holds the prompt with Sign in, the language and currency cards and the contact row; a guest never
  reaches Settings [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.guest`].
- A guest who taps the contact row gets the sign-in pushed, logged under `.auth` at info
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.openFeedback()`].
- The Premium card is drawn only with the `premium` flag on and once the store knows whether the caller is a member
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- The coaching row is drawn only when the shell shows the Coaches tab and `myCoach.profileRow` has an answer; it
  shows the Coaching pane for a coach and asks for the coach wizard for anyone else, either way through
  `AppNavigation` [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.openCoaching(_:)`].
- A row whose only input is a closure, or whose inputs do not change with the language, takes `.id(language)` so a
  pick re-reads its copy [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.language`].
- The header shows the stored name, `LoadingSpace` only while a first load runs, and nothing when it failed
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.signedIn(_:)`].
- The header's move for the member's ring and chip follows `\.motion`, never `accessibilityReduceMotion`
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.motion`].
- `ProfilePhotoButton` is a button with the camera badge only while `isOffered`; otherwise it is the plain circle
  [`lily/Features/Profile/Views/ProfilePhotoButton.swift:ProfilePhotoButton.isOffered`].
- The camera badge is a mark, so the accent fills it, and it is hidden from VoiceOver
  [`lily/Features/Profile/Views/ProfilePhotoButton.swift:ProfilePhotoButton.badge`].

### Setting cards

- A pick applies at once through the store's `select(_:)`, with no animation
  [`lily/Features/Profile/Views/LanguageRow.swift:LanguageRow.selection`;
  `lily/Features/Profile/Views/CurrencyRow.swift:CurrencyRow.selection`].
- The language card offers "System" and every `AppLanguage` under its native name
  [`lily/Features/Profile/Views/LanguageRow.swift:LanguageRow.choices`].
- The currency card offers "System (<the region's code>)" and `AppConfig.Currency.offered`, named in the
  environment's locale; the card itself shows the code alone
  [`lily/Features/Profile/Views/CurrencyRow.swift:CurrencyRow.choices`].
- The dropdown is a popover, never a `Menu`: a menu's label morphs into the menu and empties the card's slot
  [`lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow.body`].
- The popover takes the card's width up to `dropdownMaxWidth` and shows whole rows before it scrolls, `dropdownRows`
  at most, the row height scaling with the type [`lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow.rowHeight`].
- **2026-12-27.** The popover opens to the side of the card that has room for it: upward (`arrowEdge: .bottom`)
  where every row it would show fits over the card, else to the side that holds more whole rows, with as many as
  fit there (`ChoiceListPlacement.resolve`, [Models](../Models/EGM.md)). The body works the placement out from the
  card's frame in the window (`onGeometryChange`, `.global`), `\.windowHeight` and `\.windowBottomInset`, and hands
  the popover values, never state read inside its closure
  [`lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow.body`].
- A pick closes the popover before it writes the selection; the current choice carries a check mark and the
  `.isSelected` trait [`lily/Features/Profile/Views/SettingsChoiceRow.swift:SettingsChoiceRow.list`].

### Editors and the photo

- `DisplayNameScreen` and `AboutScreen` draw the draft's hint in the footer when it has one, else where the text
  shows. `AboutScreen`, while its model `isRefusedAsSuspended`, says in that place that other players do not see
  the text of a suspended account and that it can be removed but not changed
  (`AppBranding.About.suspendedFooter`) [`lily/Features/Profile/Views/AboutScreen.swift:AboutScreen.body`].
- `ProfilePhotoScreen` hides the back button and locks the sheet's swipe while the model is busy, and disables its
  actions [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen.body`].
- The upload's line keeps its room whether or not an upload is out, so the circle never moves
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen.progress`].
- The camera is offered only when the model says so; the removal only while there is a photo, behind a centered
  alert [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen.actions`].
- In a run with a stand-in pick, "Choose from library" goes straight to the framing page
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoScreen.chooseFromLibrary()`].
- A picked or shot picture takes the place of the page it comes from, so Back from the framing page is the
  photo's page [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.frame(_:)`].
- A picture is framed only while the library or the camera still stands over the photo's page
  (`PhotoPagePath.takesPicture(at:)`) [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.frame(_:)`;
  `lily/Features/Profile/Models/PhotoPagePath.swift:PhotoPagePath`].
- The pages over the photo's page are taken off down to the depth noted at the tap that opened one, not at an
  appearance [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.returnToPage()`].
- "Use photo" returns to the photo's page first and starts the upload after, so the upload is seen there
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.page(_:)`].
- A pick the library cannot hand over and bytes the framing page cannot read return to the photo's page and are
  reported through the model [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.page(_:)`].
- The framing page draws only while the model holds a pick
  [`lily/Features/Profile/Views/ProfilePhotoScreen.swift:ProfilePhotoPages.page(_:)`].

### Activity

- One wait, or one retry, stands for all the lists; they fade in together on the view model's phase
  [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen.content`].
- A failed load offers "Try again" on the screen; the popup has said what went wrong
  [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen.loadFailed`].
- Game rows push `EventDestination` and are led by "Ended", or by "Started" while the game may still be going
  (`SharedEventRow(event:historyAt: viewModel.moment)`); tournament rows are `SharedTournamentRow`
  [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen.games`].
- Each section folds through `ShowMoreControls` with its own identifiers
  [`lily/Features/Profile/Views/ActivityScreen.swift:ActivityScreen.tournaments`].
- The sessions section is drawn only while there are sessions; its container takes `.contain` before its identifier
  [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionsSection.body`].
- A session's row is a button, not a link: the session's page stands on the Coaches tab's stack, so the row asks
  the view model to open it [`lily/Features/Profile/Views/ActivitySessionsSection.swift:ActivitySessionRow`].

### Settings and signing out

- Settings lists the language, the currency, Notifications, the contact row, the privacy policy, the terms, then
  Sign out and Delete account as one group [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.body`].
- On a regular layout the account actions take `accountActionsFoldClearance` above them, so the form sheet's fold
  never cuts the red label [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.accountActions`].
- Sign out is one motion: `SessionController.signOut` runs with a preparation that awaits
  `AppNavigation.leaveShell()`, so the sheet goes down and the landing fades in while the session ends
  [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.signOut()`].
- Only the sign-out whose preparation ran calls `shellLeaveDidSettle()`; a second tap turned away leaves the first
  one's cover alone [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.signOut()`;
  `lily/Core/Navigation/AppNavigation.swift:shellLeaveDidSettle`].
- Delete account is red and destructive, and opens `DeleteAccountScreen` as a push
  [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.deleteAccountButton`].

### Notifications

- The screen refreshes the permission on appear and whenever the scene becomes active
  [`lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.body`].
- An unknown permission draws `LoadingSpace`; `notDetermined` offers the ask; `denied` offers the system settings;
  `authorized` draws one switch per `NotificationKind.offered`, in that order
  [`lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.content`].
- The identifier rides on the switch itself, not the card
  [`lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.toggleRow(_:)`].

### Deleting the account

- The page shows one stage at a time (`summary`, `deleting`, `deleted`), each fading into the last one's place
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.stages`].
- While the view model is locked the back button is hidden and the sheet's swipe is disabled; the lock covers the
  user's ways out only [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.body`].
- The summary lists the view model's non-zero rows, then the messages sentence as the same list's last row, always
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.consequences`].
- "Approximate" is said only while there are counted rows; "irreversible" always
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.footnotes`].
- A preview that lands with counts fades the whole list across (`arrivalFade` on whether rows are empty), so
  nothing slides [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.summary`].
- `DeletionPremiumNote` stands in the summary whenever `subscriptionWarning` is not `.none`, and its button runs the
  view model's `manageSubscription()` [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.summary`].
- The accent sits on each row's mark; the words stay ink, and each mark is hidden from VoiceOver
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.consequenceList`].
- The confirmation is a centered alert with a destructive action; the alert's node is tinted ink so Cancel reads as
  the plain way out [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.body`].
- Only the acknowledgment's tap ends the session (`acknowledge()`), so the page survives to be acknowledged
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.acknowledgment`].
- Every `DeletionConsequence.Kind` has its own symbol in `DesignTokens.Symbols`
  [`lily/Features/Profile/Views/DeleteAccountScreen.swift:DeleteAccountScreen.symbol(for:)`].

### Legal documents

- Both documents render `AppBranding.Privacy.sections` and `AppBranding.Terms.sections` through `LegalScreen`, in the
  app, with no browser round trip [`lily/Features/Profile/Views/PrivacyPolicyScreen.swift:PrivacyPolicyScreen.body`;
  `lily/Features/Profile/Views/TermsScreen.swift:TermsScreen.body`].
- The terms carry no version stamp and nothing to accept: agreement is by use
  [`lily/Features/Profile/Views/TermsScreen.swift:TermsScreen`].
- The screens render the documents' sections only; the served pages' date line, footer and version stamp stay on
  the pages [`lily/Features/Profile/Views/LegalScreen.swift:LegalScreen.sections`].
- `LegalScreen`'s container takes `.contain` before its identifier; a paragraph's bold lead runs into its body as
  one wrapping text [`lily/Features/Profile/Views/LegalScreen.swift:LegalScreen.text(_:)`].

## Side Effects

- Navigation: values appended to the sheet's path; `AppNavigation.showCoaches(.coaching)`,
  `requestCoachWizardFromProfile()`, `leaveShell()` and `shellLeaveDidSettle()`
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.openCoaching(_:)`].
- Session: `SessionController.signOut` from Settings; the delete flow's `acknowledge()` ends the session through its
  view model [`lily/Features/Profile/Views/SettingsScreen.swift:SettingsScreen.signOut()`].
- Stores: `LanguageStore.select`, `CurrencyStore.select`, `ProfileStore.loadIfNeeded()`; an event edited on a pushed
  detail records `eventChanges.recordChange()` [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- Premium: the card asks `AppDependencies.openPremiumFromProfile()`
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.body`].
- System: `NotificationsScreen` opens `UIApplication.openSettingsURLString` through `openURL`
  [`lily/Features/Profile/Views/NotificationsScreen.swift:NotificationsScreen.openSystemSettings()`].
- Network and disk only through the view models and stores the pages are handed (`ActivityViewModel.load()`,
  `DeleteAccountViewModel.prepare()`, `NotificationsViewModel.refresh()`, `ProfilePhotoModel`).
- Logs: one `.auth` info line when a guest asks to send feedback
  [`lily/Features/Profile/Views/ProfileView.swift:ProfileView.openFeedback()`].
- Errors reach the sheet's own popup (`dependencies.errorCenter`).

## Verification

UI tests (`lilyUITests/`):

- `LilyProfileTests.swift`: the currency pick, feedback, the name and bio editors, the cards' pushes, a guest's
  sign-in on the sheet, signing out, Activity's past games.
- `LilyProfileTests+Photo.swift`, `LilyProfileTests+Library.swift`: the photo's pages.
- `LilyProfileTests+Sessions.swift`: Activity's sessions. `LilyProfileTests+Coaching.swift`: the coaching row.
- `LilySettingsTests.swift`: Settings' rows, the guest's inline rows, a language pick in place, the delete flow, the
  two documents, signing out, the notification switches.
- `LilyLanguageTests.swift`: a language pick on Profile. `LilyPremiumTests.swift`: the Premium card.

Unit tests (`lilyTests/Profile/`) cover what these views draw from: `PhotoPagePathTests.swift`,
`ProfilePhotoModelTests.swift`, `ActivityViewModelTests.swift`, `ActivityViewModelSessionsTests.swift`,
`ActivityPagingTests.swift`, `DeleteAccountViewModelTests.swift`, `DeleteAccountSubscriptionTests.swift`,
`NotificationsViewModelTests.swift`, `DisplayNameViewModelTests.swift`, `AboutViewModelTests.swift`,
`SettingsConfigTests.swift`, `PrivacyConfigTests.swift`, `TermsConfigTests.swift`.

Every change here is checked as rendered on a simulator, by screenshot.
