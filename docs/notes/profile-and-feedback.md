# Profile and the contact form

> The contact form on Profile and the interests (the page an account sees once, the card and its editor); the Language row is in `localization.md`, the Currency row in `events.md`. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Interests (2026-12-01; asked of new accounts only since 2026-12-02): an account that registers sees one page
  after its sign-up, "What are you into?": the sports to pick, Skip in the bar and a pinned Continue. The choice goes to the backend, which puts events,
  groups and tournaments of those sports first, beside what the user views and joins. An "Interests" card on Profile
  names the choice and opens the same picker in a sheet (superseded 2026-12-03: on a page pushed inside the profile sheet). Skip is the answer "none"; the page shows once, on the device the account registered on, and an
  account that existed is never asked (its card is how it says). `-mock-events` keeps the choice in memory and asks nothing; `-mock-interests`
  leaves a mock account unanswered so registering walks the page.
- About you (2026-11-04): an "About you" card under the display name opens a sheet (superseded 2026-12-03: pushes a page) with one growing field (up to 300
  characters, counted as the backend counts them; a blank clears) and Save; the card then shows the text (two lines at
  most), "Tell other players about yourself" while nothing is written. The bio is public: it shows on your profile as
  others see it, and nowhere else. `-mock-events` keeps it in memory.
- Display name (2026-10-31): a "Display name" card under the account on Profile opens a sheet (superseded 2026-12-03: pushes a page) with one field (1-32 characters, counted as the backend counts them) and Save; the header shows the backend's name, "Player" for a new account until the user picks one, and the card says so ("Choose a name other players will see"). The name is public: on the events you host, in groups and in chats. `-mock-events` keeps the rename in memory.
- Contact form (2026-10-08): a "Contact & feedback" row on Profile opens a sheet (superseded 2026-12-03: pushes a page, from Settings when signed in) with what the message is about (Question, Feedback, Bug), the message, a reply-to email prefilled from the account, and a footer naming what is attached (app version, iOS version, device model). It posts to `POST /api/feedback`; the backend keeps the item for operators and mails the owner. A guest is sent to sign in first; a suspended account may still write (an appeal has to reach us). `-mock-events` accepts the send in memory.

## Dated notes

- **Contact form (2026-10-08; contract in `/tmp/feedback/contract.md` at the time, mirrored in Laurel's `FeedbackRequest` and README).** `Features/Feedback/{Models,Interfaces,Implementations,ViewModels,Views}`: `FeedbackKind` (`contact | feedback | bug`, the wire names; segments "Question | Feedback | Bug"), `FeedbackDraft` (the form's state and its issues in form order against `AppConfig.Feedback`: message 1...2000 UTF-16 units, an optional reply email judged by `CredentialsValidator.isValidEmail` and capped at 254; `payload(in:)` is the one place a draft becomes the `POST /api/feedback` body, trimmed, a blank email omitted, the details cut to `detailMaxLength` 80), `FeedbackEnvironment` (`current(languageCode:)`: `AppVersion.headerValue`, "iOS 26.0.1" from `ProcessInfo.operatingSystemVersion`, the device model from `uname` or the simulator's `SIMULATOR_MODEL_IDENTIFIER`, the app's language; `summary` is what the form's footer shows is attached, nothing names the person), `FeedbackRepository.send` (`RemoteFeedbackRepository` failing with `.feedbackFailed`, copy in `moderationMessage`; `MockFeedbackRepository` accepts and keeps `sent`), `FeedbackViewModel` (`draft`, `canSubmit`, `submit()` logging `Feedback <id> sent (<kind>)` under the new `LogCategory.feedback`, failures straight to `ErrorCenter`: no terms sheet, because Laurel admits a suspended or terms-behind caller to this one write so an appeal can reach us, `WriteKind.FEEDBACK`), `FeedbackSheet` (superseded 2026-12-03: `FeedbackScreen`, a page pushed from Settings, with no Cancel and no popup mount of its own) (a `Form`: the kind as a segmented picker under the section header that is its caption, the message `TextField(axis: .vertical)` at `Layout.feedbackMessageLines`, the email prefilled from `AuthUser.email`, the field hints in the accent in the section footers, Send as `DraftSubmitButton`, the thanks `EmptyStateView`, `[.large]` detent, `lilyFormSheet()`, its own `.errorPopup`) and `FeedbackRow` (a `.plain` button around a `GlassCard`, `profile-feedback`). `ProfileView` takes `dependencies` now (`MainTabView` passes them) and opens the sign-in sheet for a guest, the form for a user; `makeFeedbackViewModel()` is in `App/AppDependencies+Feedback.swift`, and the launch-argument URL helpers moved to `App/AppDependencies+LaunchArguments.swift` because the class body hit 200 lines. The main `ErrorMessageMapper.message` switch is at the complexity limit: a new case joins an existing group (`.feedbackFailed` is in the moderation one). Identifiers `feedback-kind/message/email/submit/done` (`feedback-kind` removed 2026-11-02, no test read it); a vertical-axis `TextField` is found as `app.descendants(matching: .any)["feedback-message"]`, and an empty field reports its placeholder as its value, so the UI test checks the email for an "@". Tests: `FeedbackDraftTests` (+ `FeedbackEnvironmentTests`), `FeedbackViewModelTests`, `RemoteFeedbackRepositoryTests`, `AppDependenciesFeedbackTests`, `FakeFeedbackRepository` + `FeedbackEnvironment.fixture` in `lilyTests/Support/FeedbackDoubles.swift`; UI `LilyProfileTests/testSendingFeedbackFromProfileThanksTheUser`, with `openProfileTab()` in `LilyUITestCase`. Laurel's side: table `feedback` (`feedbackId`, `status-createdAt-index`, TTL a year), per-user bucket `feedback:` (1/min, burst 5), operator routes `GET /api/feedback[?status=]`, `GET /api/feedback/{id}`, `PUT /api/feedback/{id}/status`, admin CLI `feedback`, `feedback-item`, `feedback-resolve`, `feedback-reopen`, and every item published to rose's `lily-feedback` SNS topic (`FEEDBACK_TOPIC_ARN`), whose email subscription has to be confirmed once. Lesson from the session: never `git checkout <file>` to undo an own edit while the tree carries uncommitted work; it took the two split-view catalog keys with it and they had to be re-translated.
- **The Language and Currency cards take a tap anywhere (2026-10-26, on the user's "let me press Language or Currency anywhere on the button, not only on System"; the `Menu` this describes was superseded the same day by the popover entry below).** The cards held the menu in a `Picker(.menu)` (language) or a `Menu` (currency) at the trailing edge, so only the value was the button. `SettingsMenuRow` (`Features/Profile/Views`) now makes the whole `GlassCard` the menu's label (icon, title, the value in white, the chevrons in the accent; `.menuStyle(.button)` and `.buttonStyle(.plain)` so the label keeps its colours), with the `Picker` as the menu's items for their checkmarks; `LanguageRow` and `CurrencyRow` draw their value and items through it. Checked on an iPhone 17 Pro simulator: a tap 8 % into the Language card and one at 40 % of the Currency card open the menus; the cards' glass, edges and colours measured identical before and after; `LilyLanguageTests` and `LilyProfileTests` pass unchanged. Seen in passing, not changed: "NOK · Norwegian Krone" wraps to two lines in the currency menu, and the Contact card's glass is lighter than the two menu cards'.
- **The settings cards drop their choices down as a popover (2026-10-26, later, on the user's "after I change a language and press the Language button again, the button jumps and blinks a bit", then "no, revert it, now it blinks all the time differently" to a first attempt).** Measured on recordings of the whole-card `Menu` (the state committed as 605a54b): every opening, before and after a pick, was identical; the jump and blink lived in every close without a pick, in every language, and were iOS morphing the menu's label into the menu and back: the card's slot empty for 8 to 11 frames, the card zooming back from about half size with a 3 to 4 pt overshoot, its text re-rasterising, then one frame redrawing the whole card about 14 frames later (the snapshot handing over to the live view). Two attempts kept the `Menu`: a transparent label of the card's size over a plain card read clean on the simulator but "blinks all the time differently" on the phone (reverted, e6c07b0 → 7047260), and the glass kept out of the label showed why: a `GlassCard` under a presented menu loses its material and comes back black until a later redraw (0.7 s once, 4.6 s another time), so on the phone the card under the menu was flashing. So `SettingsChoiceRow` (`Features/Profile/Views`, replacing `SettingsMenuRow`) is a plain `Button` whose label is the glass card, opening a `.popover` kept a popover on iPhone (`presentationCompactAdaptation(.popover)`, as the Explore filter's `FilterDropdownButton`) with the choices (`SettingsChoice<Value>`: value and title) as 44 pt rows on clear glass with `Symbols.chosen` on the current one; a pick or a tap outside closes it. The card is never a menu label, so nothing morphs: on the recording its rims sat on the same pixel rows through 306 frames of opening and closing, with a press highlight and the popover growing from its arrow over about 230 ms. A first cut used the filter's `DropdownPanel` (title and Done) opening downward: nine language rows under a 64 pt title row overflowed the cap, cut a row mid-glyph and lay over the floating tab bar; the list is now rows only, opens upward (`arrowEdge: .bottom`, where Profile has room; it covers the large title but the first letter, as a popover does), takes the card's width up to `dropdownMaxWidth` (measured with `onGeometryChange`; a first cut at the filter's 340 pt sat 15 pt inside the card on each side) and it shows `dropdownRows` (six) whole rows, scaled with the type, with no inner padding, so it ends on a row's edge before it scrolls (with the padding a 4 pt sliver of the seventh row read as a double bottom line); the tokens live in `DesignTokens+Settings.swift`. The pick no longer runs inside `withAnimation`: with Profile relabelling in place, the animation slid the cards' new values into their chevrons over ten frames. `LanguageRow` and `CurrencyRow` hand it their choices and the current value; `LilyLanguageTests` and `LilyProfileTests` pass unchanged (the rows are buttons named by their titles, as the menu items were).
- **Display name editor (2026-10-31, finding L024; why in `auth-and-backend.md` the same day).** `Features/Profile/{Models/DisplayNameDraft, State/ProfileStore, ViewModels/DisplayNameViewModel, Views/DisplayNameRow, Views/DisplayNameSheet}` over `DraftSheet` (superseded 2026-12-03: `DisplayNameScreen` over `DraftScreen`, pushed inside the profile sheet; `profile-name-cancel` removed); copy in `AppBranding+Profile`, limits in `AppConfig+Profile` (`DisplayName.length` 1...32 code points, `backendDefault` "Player", both Laurel's `profile.*` values), identifiers `profile-name`, `profile-name-field`, `profile-name-save`, `profile-name-cancel`. `SettingsLinkRow` (`Core/UI/Components`; it began in `Features/Profile/Views` and moved in the review the same day, a component two features share belongs with the other shared ones) is the glass link card the display name and the contact rows share; `FeedbackRow` became a thin wrapper over it. The store loads lazily on Profile (`.task(id: user id)`), not in `ShellSync`: nothing else needs the name, so a user who never opens Profile costs no request; a failed load leaves a glyph in the avatar and no name line, and the editor still works, since the write does not need the read. Checked as rendered on an iPhone 17 Pro simulator (default state, the sheet, the renamed header; screenshots under reviews/2026-10-31-display-name/). Review minors folded in the same day: a PUT whose outcome is unknown (`.network`, or the route's fallback `.profileUpdateFailed`, what a 5xx without a code maps to) is settled by reading the profile back (`ProfileStore.renamed(to:despite:)`; Laurel commits before it answers), so a rename that landed closes the sheet with no popup, a read showing another name or failing rethrows the failure, and a refusal is never read back; Save compares the draft with the store's name at the moment it is judged (`DisplayNameViewModel.canSubmit`, no copy of its own), so a name typed before a slow load answered counts as unchanged once the load shows the same name (tests: anUnknownOutcomeIsSettledByReadingTheProfileBack, anUnknownOutcomeWhoseReadBackShowsAnotherNameIsThrown, anUnknownOutcomeWhoseReadBackFailsKeepsTheFailure, aRefusalIsNotReadBack, aLostAnswerWhoseNameLandedClosesTheSheetWithoutAPopup, typingTheLoadedNameBeforeTheLoadAnsweredIsNoChange).
- **Field hints are `ValidationHint`s (2026-11-01, deep-review finding L552).** Supersedes "the field hints in the accent in the section footers" above: the feedback form's and the display-name sheet's hints are `ValidationHint` (`Core/UI/Components`: the accent on an `exclamationmark.circle.fill` glyph hidden from accessibility, the words in `Color.secondary`); the accent words read 3.03:1 over the aurora, 6.54:1 after (`#99959D` on `#170B10`; the glyph, 3.8 % of the hint's frame, 3.07:1; re-measured 2026-11-02 from a fresh capture with the same figures, `reviews/2026-11-01-wave2/a11y-review/feedback-hint.png` under `~/.claude/projects/<project>/`). The hierarchical `.secondary` was the first cut and measured 2.64:1: a form footer is already drawn at the secondary level, and a hierarchical style inside it steps down to tertiary, so the component uses the fixed colour. The feedback sheet's Done and Cancel go through `lilyToolbarTextButton()` (Cancel 13.65:1 in its capsule, 2.47:1 before); the Terms sheet's Sign out and links through `lilyTextButton` (Sign out 16.97:1, the links 16.51:1); the Profile "Sign out" glass button keeps the accent by the user's decision (the button moved into Settings as a `lilyTextButton` text action 2026-11-07).
- **Simplify pass (2026-11-02, wave 4 of the 2026-10-31 review: L211, L212, L213, L214, L251).** `FeedbackEnvironment.current(appVersion:languageCode:)` reads `ProcessInfo.processInfo` itself (the `processInfo:` seam was never varied) and `DeviceModel.identifier(environment:)` has no default (every caller passes one); `summary` joins through `AppBranding.Groups.caption` (`FeedbackDraftTests.theSummaryJoinsTheThreeDetails` pins "1.0 (42) · iOS 26.0.1 · iPhone17,1"); the sheet reads `AppBranding.Forms.cancel` directly (the `Events.Create.cancel` alias, which no events view read, is gone) and its chrome is `lilyFormSheet(errorCenter:lockedWhile:)`; `MockFeedbackRepository` keeps `sent` so `AppDependenciesFeedbackTests` can prove the wiring, which its comment now says instead of claiming the other mocks keep their writes. The feedback sheet was checked on the simulator by the independent reviewer, by eye: grabber, Cancel and Send in place (`feedback-sheet.png` under the owner's `reviews/2026-11-02-wave4/L-tourn/shots/`).
- **The header starts from the last profile shown (2026-11-03, on the user's "when I open Profile for the first time after opening the app, the user's logo blinks and changes its appearance").** The avatar drew the person glyph and the spinner until `GET /api/profile` answered, then swapped to the initials and the name in one frame, once per launch. `ProfileStore` now keeps the last profile it showed in the `ListSnapshotStore` (`AppConfig.Lists.profileSnapshot`, under the user, swept with the session like the lists') and starts from it at launch or, for a user who signed in later, when Profile first asks; the load still runs once and its answer replaces the snapshot (`keep(_:for:)`, shared with a rename). The one swap left, a first launch's, crossfades (`.animation(.easeInOut(fast), value: displayName)` on the header). Tests: `ProfileStoreTests.startsFromTheSnapshotAndStillLoadsOnce`, `aSignInAfterLaunchFindsItsSnapshotOnOpen`.
- **About you (2026-11-04, on the user's "add description to the user's profile, so that user can add info about
  themselves optionally").** `Profile` gains `bio?`; `PUT /api/profile` takes `{displayName?, bio?}` (one field per
  request from the app; `ProfileUpdateRequest` has `init(displayName:)` and `init(bio:)`, the absent field left out of
  the JSON, pinned by `RemoteProfileRepositoryTests`); `ProfileRepository.updateBio(_:)` is the third call, falling back to
  the new `AppError.aboutUpdateFailed` ("Couldn't save your description"). `ProfileStore.updateBio(to:)` shares one
  write path with `rename(to:)` (`write(_:landed:send:)`, `settled(_:despite:landed:)`): a lost answer is settled by
  reading the profile back and judging it with the write's own `landed` closure (the trimmed name; the bio as
  `nonBlankTrimmed`, so a clear reads back as none), the log words per write ("Bio updated for user", "Bio update
  landed despite"). The two editors became one generic model, `ProfileFieldViewModel<Draft: ProfileFieldDraft>`
  (`DisplayNameViewModel` and `AboutViewModel` are typealiases with convenience inits, so the tests kept their names;
  `DisplayNameDraft.name` became `text`); `ProfileField` names the field and routes to the store. `AboutDraft` has one
  issue, `tooLong` over `AppConfig.About.maxLength` (300, Laurel's `profile.max-bio-length`); a blank is valid, since an
  emptied field clears the bio, and `canSubmit` reads an empty field over no bio as no change. `AboutRow` is a
  `SettingsLinkRow` (its subtitle now cut to `DesignTokens.Layout.settingsSubtitleLines`, 2, so a long bio does not grow
  the card) with `DesignTokens.Symbols.about` ("text.quote"); `AboutSheet` is a `DraftSheet` (superseded 2026-12-03: `AboutScreen` is a `DraftScreen`, pushed inside the profile sheet; `profile-about-cancel` removed) around a
  `TextField(axis: .vertical)` of `DesignTokens.Layout.aboutFieldLines` (3...8). Copy in `AppBranding.About` (the cap
  hint reuses the shared "Keep it under %lld characters" key); identifiers `profile-about`, `profile-about-field`,
  `profile-about-save`, `profile-about-cancel`. The mock profile repository stores the bio as Laurel does (trimmed, cut,
  cleared by a blank; a rename keeps it). Tests: `AboutDraftTests`, `AboutViewModelTests`, `ProfileStoreBioTests`
  (the store suite was at its type-body limit), additions in `MockProfileRepositoryTests` and
  `RemoteProfileRepositoryTests`; UI: `LilyProfileTests.testWritingAboutYouOnProfileShowsIt`. The six translations of
  the new keys were written in this session, not by the per-language translator and native-reviewer workflow the rest
  of the catalog went through; a native read is owed. Laurel's side (the `bio` attribute, `updateBio`, the gate on the
  capped text) is in its `chat-and-groups.md` under the same date; the contract is `groups-plan/people-plan.md` §7.
  Verified 2026-11-05 after a reboot (the simulator service was down on 2026-11-04: CoreSimulatorService refused
  connections, every device "unavailable, liblaunch_sim.dylib could not be opened", and even a device build failed at
  the asset catalog, which asks the service for runtimes): lint, 2,599 unit tests in 361 suites, the nine
  `LilyProfileTests` and the four `LilyPeopleTests` on the iPhone 17 Pro simulator. Screenshots (the empty card, the
  sheet empty and typed, the written card, Marta's profile top and bottom) under
  `~/.claude/projects/<project>/reviews/2026-11-05-about-and-history/`. One finding from them: inside the
  `SettingsLinkRow` label a long subtitle was cut on one line despite `lineLimit(2)` until the `Text` got
  `.fixedSize(horizontal: false, vertical: true)`; with it the bio wraps to two lines and then cuts.
- **A cleared bio survives the load (2026-11-06, staging review).** `ProfileFieldViewModel.prepare()` refilled the field
  whenever the draft was empty, so a bio the user cleared on the snapshot's text before `GET /api/profile` answered came
  back and Save turned off. The model now keeps the text the field opened with (`openingText`) and refills only while
  the draft still equals it; an untouched field opened on the snapshot also takes a newer answer. Tests:
  `AboutViewModelTests.prepareKeepsABioClearedBeforeTheLoadAnswered` and
  `prepareRefreshesAnUntouchedFieldOpenedOnTheSnapshot`. The store's line for a read dropped behind a write now reads
  "Profile answer superseded by a write; dropped" (a bio save takes the same path as a rename), pinned in
  `ProfileStoreTests.aRenameLandingWhileTheLoadIsOutWins`.
- **Settings screen (2026-11-07, slice 2 of the profile relocation contract,
  `groups-plan/profile-relocation-plan.md`).** The signed-in profile root slimmed to the header (the Sign out glass
  button gone), the name and bio cards and a Settings link row (`profile-settings`, `AppBranding.Settings.title` +
  `rowSubtitle`, `Symbols.settings` "gearshape") that pushes the new `SettingsScreen` on the tab's existing stack:
  `LanguageRow`, `CurrencyRow`, `FeedbackRow` (the sheet now presented from Settings), two `SettingsLinkRow` legal
  links (titles `Moderation.privacyLink` / `termsLink`, new subtitles `Settings.privacySubtitle` / `termsSubtitle`,
  glyphs `lock.shield` / `doc.text`, opening `AppConfig.Moderation.privacyURL` / `termsURL` through
  `@Environment(\.openURL)`) and Sign out as the full-width `lilyTextButton` text action the terms sheet uses
  (`settings-sign-out`). Guests are untouched: the guest root keeps the three rows inline and gets no Settings link
  (the contract's session-state matrix; the delete-account row ships with the delete flow in slice 3). The screen
  takes `language` as an input and re-renders in place on a pick, so the push survives a language change; its content
  is a `ScrollView` with `.scrollBounceBehavior(.basedOnSize)`, so accessibility sizes scroll while the default size
  sits still. New catalog keys ("Settings", "Language, currency and your account", "How your data is handled",
  "What you agree to") in the seven languages, translated in this session — a native read is owed with the other
  recent keys. Tests: `SettingsConfigTests` (the glyphs exist, the copy keys resolve); `LilySettingsTests` (in shard 4
  of `UI_SHARDS`: the push, the guest root, a Russian pick inside Settings relabelling it in place, Sign out to the
  landing); the `LilyProfileTests` currency, feedback and sign-out walks go through the new `openSettings()`
  (`LilyUITestCase+Screens`). A follow-up owed, not this slice's: at accessibility XXXL the signed-in root's header
  (avatar, name, email) underlaps the status bar and collides with the large "Profile" title; proven pre-existing
  against a clean main build, where it is worse (the Sign out glass button overlapped the title) — shots
  `06-profile-xxxl.png` and `main-profile-xxxl-preexisting-evidence.png` under
  `reviews/2026-11-07-profile-lifecycle-brainstorm/slice2-shots/`.
- **Delete account, stage 2: the UI (2026-11-07; wire contract `groups-plan/account-deletion-plan.md`, UI contract
  `groups-plan/profile-relocation-plan.md`, over stage 1's machinery).** Settings ends in a red full-width Delete
  account (`settings-delete-account`, `lilyTextButton(color: .red)` under Sign out) presenting `DeleteAccountSheet` (superseded 2026-12-03: pushing `DeleteAccountScreen`; the lock hides the back button and locks the profile sheet's swipe, and `delete-account-cancel` is removed);
  the non-dismissable terms sheet gains the same entry beside its Sign out (`terms-delete-account`), since it covers
  the shell for a terms-pending account — `TermsSheet` now takes `dependencies` instead of `errorCenter` to build the
  flow. The sheet (`DeleteAccountViewModel`): the advisory plan loads on `.task` (a failure reports the popup and
  blocks nothing — except a landed or locked load, which reports nothing: the pre-merge review's simulator run showed
  the account-deleted teardown re-instantiating the sheet's content, whose fresh `.task` re-ran `prepare()` against
  the dead session and raised "Session expired" over the signed-out landing, which the design's client end path pins
  as suppressed; `prepare()` now stays silent when `isLocked` or `DeletionSettle.isLanded(error)` holds, fixed
  2026-11-07); the summary renders one plural line per non-zero count and drops the zero lines, the counts framed
  as approximate, with the always-true "Your messages will show as Deleted user." sentence (the UI contract's pinned
  rendering rule); the prominent confirm (`delete-account-confirm`) opens a destructive `confirmationDialog`
  ("Delete my account"); the confirm locks the sheet (`lilyFormSheet(errorCenter:lockedWhile:)`, Cancel gone), sends
  `DELETE /api/me` and polls `GET /api/me` every `AppConfig.AccountDeletion.pollInterval` (2 s) until
  `DeletionSettle.isLanded`; the one-time acknowledgment ("Your account was deleted", `delete-account-acknowledge`)
  is hosted by the sheet itself, and only its tap runs `endDeletedSession()` — the pinned teardown order, asserted by
  `DeleteAccountViewModelTests` over a spy `AccountDeletionSession` (the protocol is new in `Core/Auth/Interfaces`,
  conformed by `SessionController+AccountDeletion`). Tombstone rendering: `MessageBubble` (glyph avatar + localized
  name, no link), `OwnerTitleBlock` gained `subtitleMark` for the event detail's host line and the tournament
  header's organizer line, `PersonRow` gained `deleted` for the tournament entries; `EventDetailViewModel.hostProfile`
  is nil for a deleted host. `-mock-deleted-user` (`AppConfig.LaunchArguments.mockDeletedUser`, wired through
  `Repositories.mock`): a deleted sender's line in the Kickers room, a past game hosted by a deleted user
  (`mock-event-deleted-host`), Noor's table-tennis entry stamped — `MockDeletedFixturesTests`. Fourteen new catalog
  keys in the seven languages (the five `%lld` plural lines with en singulars; "Done" reused for the acknowledgment);
  the native read stays owed with the other recent keys. UI: `LilySettingsTests.testDeletingTheAccountWalksToTheSignedOutLanding`
  (which also asserts the "Session expired" popup's absence over the landing) and
  `testADeletedSendersMessageShowsTheTombstone` (shard 4 unchanged).
- **The profile opens as a sheet (2026-11-07, relocation slice 4).** `ProfileView` is now the content of the sheet
  `MainTabView` presents from the corner button; its `NavigationStack` is the sheet's stack, the root content carries
  `profile-sheet` (with `.contain` first) and the stack mounts its own `.errorPopup` (the root's popup sits below a
  sheet). Nothing else about the screen moved: the four child flows (sign-in, display name, about, feedback) stay
  sheets, Settings stays the only push (superseded 2026-12-03: every child flow is a page pushed on the sheet's stack), and the lazy `loadIfNeeded()` task now runs only while the sheet is up — the
  corner button itself draws from the `ProfileStore` snapshot and costs no request. The delete flow's teardown (Pinned
  16) holds unchanged: the acknowledge tap ends the session, `sessionDidEnd()` clears `isProfilePresented`, and the
  whole presentation chain collapses over the landing (`LilySettingsTests` delete walk, unchanged but for the helper).
- **Owner correction (2026-11-08): Sign out and Delete account close ranks.** The settings list's two ending text
  actions sat a full `xl` apart on top of their 44 pt hit areas and read as unrelated; they now stack flush
  (`DesignTokens.Spacing.accountActions`, 0) as one account-actions group. Details and the corner-circle alignment
  correction of the same day: `design-and-ui.md` (2026-11-08); the relocation contract records the supersession.
- **Owner correction (2026-11-08): the privacy policy reads in the app.** The Settings privacy row stops opening the
  browser: it pushes `PrivacyPolicyScreen` (`settings-privacy-policy`) on the profile sheet's stack — the date line,
  the seven sections of Laurel's `/privacy` page as `AppBranding.Privacy` data (`Section`/`Paragraph`, 33 catalog keys
  in the seven languages; the native read joins the recorded debt, `localization.md` 2026-11-08), and a footer naming
  `AppConfig.Moderation.privacyURL`, which stays the canonical address App Store Connect points at — the in-app copy
  and Laurel's page must change together, in the same change (recorded in the Config and Profile Views contracts).
  The terms row keeps its browser link (the owner asked only about privacy). Like Settings, the screen takes the
  language as an input and re-renders in place. Tests: `PrivacyConfigTests` (the shape, every key resolving in all
  seven languages, the footer's address); `LilySettingsTests.testThePrivacyRowPushesThePolicyInApp` (shard 4
  unchanged). Shots (en/ru, top and scrolled): `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections1-shots/`.
- **Owner correction (2026-11-08): the delete summary's consequences became marked glyph rows** —
  `DeletionConsequence` rows from `DeleteAccountViewModel.rows(for:)` (the view appends the always-true messages
  row itself); presentation only, the pinned rendering rule stands. The design round, the glyph choices and the
  rejected inset-card variant: `design-and-ui.md` (2026-11-08).
- **Owner decision (2026-11-08): the app never prompts to accept terms — the terms read in place like the policy.**
  Agreement is by use (a sign-up footnote names the two documents; the blocking terms gate is removed end to end in
  the same overall change), so Settings' terms row stops opening the browser: it pushes `TermsScreen`
  (`settings-terms-of-use`) — six sections of Laurel's `/terms` page as `AppBranding.Terms` data minus the page's
  version stamp, rendered by the new shared `LegalScreen` (the privacy and terms screens are one reading screen over
  different sections). The privacy screen slims to the sections alone: the owner removed the "Last updated" date
  line and the "also available at" footer (their catalog keys deleted; the served page keeps both). Eleven new
  catalog keys in the seven languages plus the shared "Changes" heading (`AppBranding.Legal.changesTitle`); the
  native read stays owed. Tests: `TermsConfigTests` (the shape, the agreement-by-use framing, every key in every
  language), `PrivacyConfigTests` slimmed with the screen; UI: `LilySettingsTests.testTheTermsRowPushesTheTermsInApp`,
  and the privacy walk now asserts the date line's absence (shard 4 unchanged). Follow-up owed with the gate
  removal: the privacy "Changes" paragraph still says a terms change "is put to you in the app before you can post
  again", which the gate removal must reword in the app and on Laurel's page in the same change. Shots:
  `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections2-shots/`.
- **The terms gate is removed; the sign-up footnote carries the agreement (2026-11-08, owner decision — stage two;
  the mechanics are in `auth-and-backend.md`, the groups-side teardown in `groups.md`).** `TermsSheet` and its delete
  entry are gone, so account deletion is reachable through Settings alone; `LegalSheet` (Profile/Views) presents
  `TermsScreen`/`PrivacyPolicyScreen` modally for the sign-up footnote, in their own stack with Close (`legal-close`)
  — the same screens Settings pushes, readable both ways (superseded 2026-12-03: `LegalSheet` and `legal-close` are gone; the footnote pushes `LegalDocumentScreen` inside the sign-in sheet, over `LegalDocument` in Profile/Models). The follow-up recorded above is resolved: the privacy
  "Changes" paragraph now reads "Continuing to use iskra after a change constitutes acceptance of the updated
  policy." in the app and on Laurel's `privacy.html`, changed together. Compliance: guideline 1.2's agree-to-terms
  expectation is met by the footnote (the checklist records it, dated).

- **"Activity" on Profile (2026-11-25, on the user's "add an ability for a user to see history of the
  events/tournaments").** A `SettingsLinkRow` on the signed-in profile root (`profile-activity`,
  `Symbols.activity = "clock.arrow.circlepath"`) pushes `ActivityScreen` (`Features/Profile/Views`) on the sheet's
  stack: "Past games" — the caller's games that have started, from the new `EventScope.past`
  (`GET /api/events?scope=past`, Laurel's complement of `joined` over the same participant rows, latest first,
  reaching back the rows' year-long TTL) — and "Past tournaments" — `.mine` filtered to `.completed` on device
  (finished rooms stay in Mine forever; a cancelled one is no history, as on a profile's shared lists). Both lists
  load together in `ActivityViewModel` (one spinner (removed 2026-12-10: one wait that draws nothing, the lists fade in), one retry; a loaded history stays on screen through a failed
  reload) and are reduced to the shared `EventSummary`/`TournamentSummary` rows: game rows are rows alone (a past
  game has no detail to open), tournament rows push `TournamentDestination`, so `ProfileView`'s stack now registers
  `.groupDestinations`. The profile's section rendering moved into the shared `RowsSection`/`SectionNote`
  (`Core/UI/Components`), which `UserProfileView` and the history screen both draw. The mock serves three dedicated
  past fixtures (`MockEventFixtures.pastGames`, outside the feed so they get no room and no detail; the deleted-host
  game joins them in its runs) and no finished tournament, so the tournaments section shows its "none yet" line on
  the simulator. Tests: `ActivityViewModelTests` (reduction, scopes, failure, retry, cancellation, the mock wiring),
  `MockEventRepositoryTests.pastServesTheHistoryFixturesLatestFirst`, `RemoteEventRepositoryTests` (the `past`
  query, never a position), UI `LilyProfileTests.testActivityOnProfileListsPastGames`. Laurel's side landed the same
  day (`EventListings.past`; its note in laurel's `data-model-and-events.md`). Owed: a native read of the seven new
  catalog keys, and Laurel's deploy before a phone shows any history.

- **The Activity sections fold (2026-11-25, later the same day, on the user's "show only the latest five and hide the
  rest").** Each section opens at the latest `AppConfig.Activity.visibleBatch` (5) rows; while more remain, an ink
  "Show more" text button (`activity-more-games` / `activity-more-tournaments`) reveals another batch. The counts are
  the view model's (`visibleGames`, `hasMoreGames`, `showMoreGames()` and the tournament trio), live for the screen
  instance, so a reload keeps what was revealed; the whole year still arrives in the one request, only the rendering
  folds. The mock ships three past games, so the fold is pinned by
  `ActivityViewModelTests.sectionsShowTheLatestFiveAndGrowByFive`, not by a UI test; the demo capture recipe (inject
  demo data into the view model, screenshot, revert) stays out of the tree.

- **Activity rows open the details, say "Ended", and fold both ways (2026-11-26, the user's bug round).** The game
  rows are `NavigationLink`s to `EventDestination` now (the profile stack already registered `.groupDestinations`),
  the caption led by the new "Ended" marker (`EventSummary.endedCaption`; since 2026-12-27 "Ended" only once
  the game is over and "Started" until then, `historyCaption(at:)`: that date); the mock's history fixtures resolve by id
  and get rooms on wiring, so the detail opens on the simulator too. A started game's detail offers no join/leave
  any more (`Participation` gained `now: Date = .now`; the host keeps the hosting notice) — before, a month-old game
  still showed "Leave". Each section's `FoldControls` pair "Show more" with the new "Show less" (`activity-less-games`
  / `activity-less-tournaments`, `ActivityViewModel.showLess*` / `canShowLess*`), and both run through the new
  `withoutAnimation` (`Core/UI/Layout`): the user filmed the revealed rows landing at once while the button drifted
  after them. Tests: `ActivityViewModelTests` (the fold both ways, the caption), `EventDetailViewModelTests` (started
  participation), `MockEventRepositoryParticipationTests` (a past fixture resolves),
  `LilyProfileTests.testActivityOnProfileListsPastGames` (the row opens the detail; no Join or Leave there). The
  "Show less" and "Ended" keys owe a native read. Finding the push took three probes: the row's `NavigationLink`
  silently did nothing (no SwiftUI warning, screen pixel-identical after the tap), because **a value link never
  resolves inside a screen pushed through `navigationDestination(isPresented:)`** — registering the destinations on
  the pushed leaf is ignored too ("declared closest to the root will be used"). The profile sheet now pushes Settings
  and Activity as values on an explicit `NavigationPath` (`ProfileDestinations.swift`: `SettingsDestination`,
  `ActivityDestination`), like the tab stacks; `isPresented` chains (Settings → Notifications) keep working inside a
  value push.

- **Interests (2026-12-01).** The owner asked for Meetup-like interests at registration that later prioritise events,
  groups and tournaments, and for the statistics-fed order to be reviewed and consolidated with them (the backend half
  is Laurel's `docs/notes/statistics-and-relevance.md`, same date: one type term over what the user declared and what
  they did). **Wire:** `Profile.interests: [EventType]?`, absent until the account answered and `[]` for the answer
  none; `PUT /api/profile {"interests": [...]}` replaces them (`ProfileRepository.updateInterests`,
  `AppError.interestsUpdateFailed`, "Couldn't save your interests"). `ProfileStore.updateInterests(to:)` sends one
  interests write at a time, in the order asked (`SlotGate`), so a Skip still on the wire cannot land after the pick
  that followed it. **When the page is due** (superseded 2026-12-02, see "Interests are asked of new accounts only": the
  rest of this passage describes the first cut, which asked every account with no answer) is `InterestsPrompt`'s
  (`Features/Interests/State`): a signed-in user
  whose profile has no `interests`, and only at a moment the shell is not in use, because the page empties the tabs
  under it (below) and a page raised mid-session would take a creation wizard's draft or a typed message with them
  (two review rounds, same day). There are two such moments. A launch into a cached session whose profile snapshot has
  no answer: the page is the first frame, and the profile read that follows confirms it or, when the account answered
  elsewhere, drops it. A sign-in on the landing: `SessionController` tells its observers of a sign-in in the turn the
  state changes (`SessionObserver.sessionDidSignIn(overShell:)`, new), the prompt holds the landing
  (`holdsLanding`; the root's `showsShell` is the session's and not that, and the landing takes no touches meanwhile)
  while it reads the profile, for at most `AppConfig.Interests.entryCheckDeadline` (3 s), and then the landing gives
  way to the page or to the shell, never to the shell and then the page; the first cut showed the shell for the
  length of the read, long enough for Explore to raise the position alert that then sat on the page. A guest who signs
  in inside the shell (to join or to create, with the wizard about to open) and a session the pool restored are never
  interrupted: their profile is read alongside the run, so the next launch asks on its first frame; the same goes for
  a check that failed or outlasted its deadline, and for an account that predates the feature and has no snapshot. The
  backend's profile decides, not the sign-up form, so the page survives a kill between the confirmation code and the
  first frame, is shown once whichever device signs in first and will cover Apple and Google sign-in unchanged. An
  answer already in the snapshot costs no request; `isDue` is "raised and the profile still has no answer", so an
  answer saved anywhere takes the page away; closing the page settles it
  for the session, so a Skip whose write was lost asks again on the next launch, never twice in one. **Drawn, not
  presented:** `AppRootView` puts `InterestsOnboardingScreen` in its `ZStack` over the shell, as it does the landing,
  and the shell's tabs hold nothing under it (`MainTabView.showsContent`, the landing's own rule; the first cut used
  `accessibilityHidden` on the shell, which left the navigation bar's corner button reachable, as the UI test showed);
  a `fullScreenCover` on the root would compete with whatever sheet the sign-in was started from, and UIKit drops the
  second presentation. The keyboard shortcuts (`ShellCommands.inShell`) do nothing under the page. **Both permission
  alerts wait for the page:** `ShellSync.run` checks the interests first, before anything loads; while the page is due
  it holds Explore's preload (whose lists ask for the position) and the notifications offer, and
  `interestsDidSettle(active:)`, which the root calls when the page goes, starts the preload and makes the offer a run
  held; a page closed before the run reached its push step held no offer and the run asks, so the user is asked once
  either way, and a page that goes in the background starts nothing there (the next active run does). **Skip** closes the page at once, reads the profile if the backend has not answered yet (a first-frame page is
  on the device's word and may be behind an answer given elsewhere) and writes `[]` only for an account the backend
  says never answered (warning on failure, no popup); **Continue** needs a pick, reports a failure in the root's popup and keeps the
  choice. The page's picker scrolls above the pinned button and fades out at its edge, so no chip sits invisible but
  tappable behind the bar; the mask reaches under the navigation bar, where the list scrolls on. The editor on Profile (`InterestsSheet` over `DraftSheet` (superseded 2026-12-03: `InterestsScreen` over `DraftScreen`, pushed inside the profile sheet; `profile-interests-cancel` removed), the `InterestsRow` card naming
  the sports the picker offers) saves a changed choice only, and Profile's column scrolls now that it holds five cards
  (`.scrollBounceBehavior(.basedOnSize)`, so it moves only when they outgrow the sheet). A saved change bumps the
  three `ChangeTracker`s (`AppDependencies.makeInterestsViewModel`), so every events, groups and tournaments list on
  screen reloads into the new order. The picker offers `AppConfig.Interests.offered` (every known type but Other) as
  `ChoiceChip`s at the new `.large` size (bubbles since 2026-12-02, the chips kept for the accessibility text
  sizes); a stored type this build does not offer is kept on save, since the user
  cannot untick it here. **Mocks:** a mock profile starts with the answer none so no UI test that signs in meets the
  page; `-mock-interests` (`MockProfileRepository(asksInterests:)`) leaves it unanswered, as the backend does.
  **Privacy copy:** the account and deletion paragraphs name the interests (the keys changed, all six translations
  patched; Laurel's served page carries the same sentences and its date). **Known limit:** a signed-in user with no
  position and no stored home area gets tournaments in start order and groups newest first (Laurel ranks those two only
  on the area read), so the interests reorder their events alone. Deploy Laurel first: against an older one the save
  answers 400 and the page returns on every launch. The eight new strings were translated here and are owed a native
  read. **Design round:** four pickers were rendered on the simulator for the owner to choose from (chips, tiles,
  bubbles, cards with search; `/tmp/interests-shots/index.html` at the time); the chips are what is built until the
  choice is made (made 2026-12-02: the bubbles, next note). Checked as rendered on an iPhone 17 Pro simulator: the page empty and with picks, after Continue,
  Profile's card, the editor, the page in Russian and Polish and at the largest accessibility text size; and the page
  on an iPad Pro 13-inch (the picker and the button in the readable column); the page scrolled (the list passes
  under the navigation bar); and, with the real location service and its permission reset, the page with no alert on
  it and the position alert over Explore once the page was skipped. Tests:
  `InterestsPromptTests`, `InterestsViewModelTests`, `ProfileStoreInterestsTests`, `ShellSyncInterestsTests`,
  `AppDependenciesInterestsTests`, the interests cases in `MockProfileRepositoryTests` and
  `RemoteProfileRepositoryTests`, and the UI tests
  `LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile` and
  `testSkippingTheInterestsPageLeavesThemToProfile`.
- **Interests picker: bubbles (2026-12-02).** The owner chose the bubbles of the four rendered designs, so
  `InterestsPicker` draws an `InterestBubble` per sport (glyph over name on an interactive glass circle; chosen, the
  sport fill fades in over the glass, the label turns white and the bubble grows 4%) in a honeycomb. The packing is
  Core's: `HoneycombArrangement` (pure, `Core/UI/Layout`) under the `HoneycombLayout` adapter (`Core/UI/Components`),
  the pair `FlowArrangement` and `FlowLayout` already are. As many columns as 80 pt circles fit and the diameter that
  fills the width (four of 86.5 pt on an iPhone 17 Pro, six or seven in an iPad's sheet or readable column), rows of `n` and `n - 1`
  in turn, each half a step into the one above. A short last row moves in by whole steps only: centring it by half a
  step would put its circles straight under the row above, 0.87 of a step away, which is closer than a diameter.
  **Text sizes:** the target diameter and the glyph are scaled metrics, so the bubbles grow with the text and the
  honeycomb keeps at least three columns; from the first accessibility size a name no longer fits a circle and the
  picker draws the 2026-12-01 chips instead, under the same identifiers (the UI tests did not change). **Found by
  eye on the first render and fixed:** at 6% a chosen bubble's rim met its chosen neighbour's (4% now); a second
  line broke "Skateboarding" with a hyphen, so a one-word name keeps one line and shrinks, and only a name with a
  space takes two; an 8 pt inset shrank the long Russian names to the 0.7 floor, 6 pt at the circle's widest reads
  better. **Found by film and fixed:** the first build drew the bubble on interactive glass, which swelled a pressed
  circle to about 1.19 of its size, rim to rim with its neighbours, blinked the fill's glow on and off for a few
  frames while it settled and left a lighter disc for half a second after a deselect. The glass is plain `.regular`
  now and the press is the map card's dim-and-shrink, moved to Core as `PressFeedbackButtonStyle` for its second
  user; the fill is Core's `SportFill` view (the `sportFill(in:)` modifier draws the same view). On the second
  film the bubble grows to 1.04 with no overshoot and 6.3 pt to its neighbours, fill and glow rise and fall
  together, and a deselected bubble returns to the look of an untouched one; a two-second hold dims and shrinks
  the circle in place, chosen or not. A pre-commit review added the guards in `HoneycombArrangement` (a huge width,
  fewer than two columns, circles of no size) and the placement by centre. **Known limit:** at the largest plain
  text size on a 320 pt wide window (Display Zoom) the longest one-word Russian names need less than the 0.7 floor
  and end in an ellipsis. The pointer's hover shape is set to the circle but was not tried with a pointer.
  Checked as rendered on an iPhone 17 Pro simulator: the page empty, with four picks and scrolled to the last row
  (33 sports end on one centred bubble), the editor in English and in Russian, the largest plain text size (three
  columns) and the first accessibility size (chips); the page and the editor on an iPad Pro 13-inch (seven columns
  on the page, six in the sheet). Tests: `HoneycombArrangementTests` (columns per width, the fewest columns, widths that are
  not finite, huge or negative, the half-step rows, the short last row, the height, and that no two circles come
  closer than the gap over widths and circle counts); the UI tests of 2026-12-01 pass unchanged, with
  `testMapSelectedCardStaysAboveTheTabBar` for the moved press style.
- **Interests are asked of new accounts only (2026-12-02, the owner: "for existing users we don't have to ask them
  to fill it if they don't have it").** The first cut let the backend's profile decide, so every account whose
  profile held no answer was asked once, the accounts that predate the feature included. Now the page belongs to
  registration: `SessionController.performSignIn(with:completingSignUp:)` (replaced the same day by
  `registeredEmail`, see the merge review below) tells its observers whether a sign-in
  completed a sign-up made here (`SessionObserver.sessionDidSignIn(overShell:isNewAccount:)`: true straight after a
  sign-up the pool confirmed itself and after the emailed code, false for every plain sign-in), and
  `InterestsPrompt` does nothing for an account that existed: no hold on the landing, no page, no profile read, at
  that sign-in or at any later launch. Such an account says what it is into on Profile's "Interests" card, whose
  subtitle nudges while nothing is chosen. For a new account the two moments stay: the registration on the landing
  (the landing held for the profile read, then the page), and the first frame of a later launch when the page was
  not closed yet (the account registered as a guest inside the shell, its check failed or outlasted the deadline, or
  the app went before an answer). That an account is still to be asked can no longer be read off the profile, so
  the prompt keeps it: a `Bool` under `AppConfig.Interests.pendingSnapshot` in the session's `ListSnapshotStore`,
  set at the registration, cleared when the page closes or the profile turns out to hold an answer, and swept with
  the session. It is a hint under `Caches/`: lost, the account is simply not asked. Closing the page is final now:
  a Skip whose write was lost is not asked again (`settledUserID` went with that rule), and `refresh()` reads the
  profile beside the shell's sync only while a first-frame page is up, so an account that is not being asked costs
  no profile request at launch. The wire contract and Laurel are unchanged (`interests` absent still means never
  answered; nothing asks on it alone). **Known limits:** the page follows the device the account registered on, so
  a registration finished on another device or after a reinstall is not asked; a provider sign-in (Apple, Google,
  when they come) cannot tell a first sign-in from a later one on the client, so it will need the pool's or
  Laurel's word. Tests: `InterestsPromptTests` (rewritten: an account that existed is never asked, on the landing
  or inside the shell, at the sign-in or at a later launch; the registration's hold; the next-launch cases; closing
  is final), `SessionObserverTests.aSignInThatCompletesARegistrationIsToldAsANewAccounts`,
  `ShellSyncInterestsTests.aSignInThatRaisesNoPageRunsAsUsual`, `AppDependenciesInterestsTests.anAccountThatSignsInIsNotAsked`;
  UI (now in `LilySignInTests+Interests.swift`, the class file being at its length limit): the two interests walks
  register through the email form, and
  `LilySignInTests.testAnAccountThatExistedIsNotAskedItsInterests` signs in with `-mock-interests` and lands in the
  shell with the card's nudge.
- **Merge review of the interests work (2026-12-02, before `staging` went to `main`).** Two findings fixed.
  (1) Profile's editor could erase interests the user never saw: a save replaces the whole stored choice, and ticks
  made before the profile answered (a fresh sign-in, the snapshots swept), or after its read failed, were sent in
  its place. `InterestsViewModel` now replays the user's ticks and unticks over the answer when it arrives
  (`rebase()`, in `prepare()` and again in `submit()`, where the answer may have landed a turn before the editor
  saw it), and `submit()` sends nothing without the backend's answer: it reads once more and reports "Couldn't save
  your interests" when that fails too (the store keeps no cause, so an offline read says that and not "You're
  offline"). (2) A registration whose automatic sign-in failed was
  never asked, because the form's own sign-in afterwards was an existing account's: `SessionController` now keeps
  the registered email (`registeredEmail`) until a sign-in lands for it, so `isNewAccount` no longer depends on
  which call signed in. Also: `continueAsGuest()` is refused while a user is signed in and the held landing leaves
  the accessibility tree, since `allowsHitTesting` alone does not stop an assistive activation of "Explore events"
  during the hold (not tried with VoiceOver). Tests: `InterestsViewModelAnswerTests`,
  `SessionObserverTests.aRegistrationIsRememberedUntilItsSignInLands` and `enteringAsAGuestIsRefusedWhileAUserIsSignedIn`.
- **Everything the profile sheet opens is a pushed page (2026-12-03, the owner: "some submenus are separate pages,
  some swipeable pages: unify, one layer of swipeable pages"; the rule and the shared pieces are in
  `design-and-ui.md` the same day).** `ProfileView` presented four sheets over the profile sheet (sign-in, display
  name, about, interests) and `SettingsScreen` two more (the contact form, the delete flow), while Settings,
  Activity, Notifications, the policy and the terms were pushes. All of them are pushes now, on the sheet's own
  stack, with the bar's back button as the way out; the profile sheet's own `.errorPopup` draws their errors, so
  their `errorCenter` parameters are gone.
  The editors: `DisplayNameScreen`, `AboutScreen` and `InterestsScreen` (were `…Sheet`) are `DraftScreen`s without
  Cancel, pushed by value. The cards append `ProfileEditor.name` / `.about` / `.interests`
  (`Models/ProfileDestinations.swift`) to the path, and one `navigationDestination(for: ProfileEditor.self)`
  builds the page over its view model, which the page keeps in `@State`. Save pops on the answer; while the write
  is out the back button is hidden and the profile sheet's swipe is locked.
  The guest's Sign in (and a guest's contact row, which asks for an account first) appends `SignInDestination`,
  which pushes `SignInOptionsScreen` with `detent: .constant(.large)`, the sheet being full height already; the
  email form and the legal documents push on from there (`auth-and-backend.md`, same date). `ProfileView` resets
  its path when a user id appears, so a guest who signed in on the pushed pages lands on the root, now their own
  profile.
  Settings: the contact row and Delete account push `FeedbackScreen` and `DeleteAccountScreen` through
  `navigationDestination(isPresented:)`, like the Notifications, policy and terms rows. The contact form has no
  Cancel: Send in the bar, then the thanks and Done, which goes back; there is no back button and no swipe while
  the message is on its way. The delete flow has no Cancel either: the back button leaves before the confirm, and
  from the confirm on (`viewModel.isLocked`) it is hidden and the profile sheet's swipe is locked, so the one-time
  acknowledgment is still the only way out, and its tap still ends the session and collapses the sheet over the
  landing (the pinned teardown order holds).
  Removed identifiers: `profile-name-cancel`, `profile-about-cancel`, `profile-interests-cancel`,
  `delete-account-cancel`. **Known remainder, not changed:** a detail screen pushed inside the sheet from Activity
  (an event, a group, a tournament) still presents its own sheets. **Open, older than this round and left as it
  was:** the delete page's lock stops the user's ways out (the back button, the edge swipe, the sheet's drag),
  not the app's own. A programmatic dismissal of the profile sheet during a deletion in flight (an invite link,
  through `InviteLinkRouter.receive(_:)`, or a tapped notification, through `AppNavigation`, both clearing
  `isProfilePresented`) would take the page away and leave the one-time acknowledgment unseen.
  UI: `LilyProfileTests.testProfileCardsPushTheirPagesOnTheSheet` (each card pushes its page, which takes the
  root's place, where a sheet would leave it up, has no Cancel, and returns to the root on Back; then Settings'
  contact and delete pages the same way over Settings), `testAGuestSignsInOnPagesPushedOnTheProfileSheet` (no
  Close on the pushed options; the providers keep their place after the keyboard and the way back; a sign-in two
  pages deep lands on the root), `testChoosingADisplayNameOnProfileShowsIt` and
  `testWritingAboutYouOnProfileShowsIt` (the page pops on the answer), the interests walks in
  `LilySignInTests+Interests.swift`, the contact form's `testSendingFeedbackFromProfileThanksTheUser` and the
  delete walk `LilySettingsTests.testDeletingTheAccountWalksToTheSignedOutLanding`, whose
  `assertTheDeletePageHasNoWayOut(but:)` pins the lock at the acknowledgment: the bar offers no button, and an
  edge swipe and a drag on the sheet leave the page up. Looked at on the iPhone 17 Pro simulator:
  `~/.claude/projects/<project>/reviews/2026-12-03-corrections/shots2/` (`profile`, `page-name`, `page-interests`, `page-delete`, `guest-signin-pushed`).
  Supersedes the "opens a sheet" of the reference above and the `…Sheet` names in the entries of 2026-10-08,
  2026-10-31, 2026-11-04, 2026-11-07, 2026-11-08 and 2026-12-01.
- **No spinner on the profile's pages (2026-12-10, the owner's report 7: no loading icon anywhere; the rule,
  `LoadingSpace`, `arrivalFade(on:)` and `LoadPhase` are in `design-and-ui.md` the same day).** Five places held
  one.
  Activity: the two lists still land in one state, and that state's phase (`ActivityViewModel.phase`: waiting,
  arrived, failed, without the lists) is what `ActivityScreen` fades on. The screen is bare under its title
  until the answer, then both lists, or the note with Try again, fade in together. The screen's task runs
  again on every way back from a pushed game, so a reload must be no new phase: the history stays while the
  request is out and when it fails, and unfolding a section moves nothing either. Tests:
  `ActivityViewModelTests.aReloadKeepsTheHistory` (was `aFailedReloadKeepsTheHistory`; the history is now read
  while the reload's request is held, which is where a `load()` that went back to `.loading` would show) and
  `thePhaseFollowsTheStateWithoutTheLists`.
  Notifications: `NotificationsScreen` fades on the permission itself (`viewModel.authorization`, `nil` until
  the first read), so the first answer fades in and so does what a grant or a refusal puts in its place; the
  switches exist only under a grant, and a re-read that answers the same keeps them as they are.
  Delete account: the page no longer waits for the advisory preview to draw. The messages sentence, the "cannot
  be undone" footnote and the button are there from the first frame, where a spinner stood above them while
  `isLoadingPlan`. A preview that lands with counts fades the list across (`arrivalFade` on
  `summaryRows.isEmpty`): the list without counts fades out where it stood while the one with them fades in,
  the sentences now under the count rows, so nothing slides; a preview with no counts changes nothing. The
  page's three stages are `DeleteAccountViewModel.stage` (summary, deleting, deleted) and fade into each
  other's place; the locked wait is "Deleting your account…" in words alone. `stage` is asserted at each value
  in `DeleteAccountViewModelTests` (`confirmLocksPollsUntilLandedAndWaitsForTheAcknowledgment`,
  `aRefusalBeforeTheClaimBacksTheFlowOut`); the walk is
  `LilySettingsTests.testDeletingTheAccountWalksToTheSignedOutLanding`.
  The profile's own header: while the first load of the name is out, its line is a `LoadingSpace` beside the
  person glyph, and the name fades in as the glyph crossfades into the initials (that animation is older).
  A person's page, which the owner's report named, is in `inbox-people-and-push.md`, same date.
  **Not seen:** none of these is among the round's captures
  (`~/.claude/projects/<project>/reviews/2026-12-10-corrections/shots/`); the review read the code
  (`review/r5-groups.md` there) and left one thing for a film: for the quarter second of the delete page's
  cross the first count row is drawn over the leaving messages sentence. If that reads as ghosting, the two
  sentences go outside the fade and only the count rows and the "approximate" line fade.
- **Past coach sessions on Activity (2026-12-13, the owner's point 13 after the coaches round on a phone: "We
  should also see past coach sessions in the Activity menu of the user profile").** Nothing is committed by this
  entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  *What shows.* Activity gains a third section, "Past sessions" (`ActivitySessionsSection`), under the games and
  the tournaments: the caller's confirmed coach sessions that have ended, on both sides, the latest start first
  (`ActivitySession.history(taken:given:now:)`: status approved and `hasEnded(now:)`; a request that was
  declined, cancelled or left unanswered took no place and is no history; two sessions of one instant are
  ordered by id). A row is the game and tournament rows' `GroupRowContent` with the coaches mark: "Private
  lesson · Marta Kowalska" over "Your coach · 12 Dec 2026 · Tennis Club Mitte" ("Your client" for a session the
  caller gave; a session without a venue leaves the place out; the day is read on the device's clock, as the
  session's page reads its times). It folds like the other two (`ListFold` with `AppConfig.Activity.visibleBatch`,
  which the games and tournaments now use too in place of two hand-kept counts). Unlike them the section is
  not drawn at all while there is nothing to show: most people never book a coach. The profile's link row
  reads "Past games, tournaments and sessions" in a build with coaches (`AppBranding.Activity.rowSubtitle(coaches:)`).
  A build without the `coaches` flag reads and shows no sessions (`AppDependencies.makeActivityViewModel(coaches:)`
  passes no reader).
  *Where the sessions come from.* `SessionHistoryReading` (`Features/Profile/Interfaces`) is what
  `ActivityViewModel` asks; `SessionHistoryReader` (`Implementations`) answers from what the coaches feature
  already keeps. The sessions the caller took are the bookings store's (`MyBookingsStore`, the one source of
  them): the reader asks it to load by its own staleness rule and reads the list as it stands, so Activity
  costs no second request for it and a booking that changes elsewhere shows here as it stands. The sessions
  the caller gave have no store, so they are read with each load (`bookings(as: .coach)`), and only for a
  caller the own-coach store says is a coach; that store is asked only while it has no answer of this session.
  *Ninety days.* `GET /api/me/bookings` reaches back `AppConfig.Coaches.bookingsLookback` (90 days,
  Laurel's `bookings-lookback`), so a session drops out of "Past sessions" three months on with nothing saying
  so, while past games have no such edge.
  Open call for the owner.
  *A row leaves the profile.* The game and tournament rows push on the profile sheet's stack and Back returns
  to Activity. A session's page stands on the Coaches tab's stack, so a session row is a button, not a link:
  `SessionHistoryReader.open` goes the way a notice about the booking goes (`BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`
  with `tellingTheLists: false`, a row being no news about its booking): the profile sheet goes down, the
  Coaches tab shows the pane of the side the caller was on (My sessions or Coaching) with the session's page
  over it, and Back leads to that pane. Written so on purpose and pinned
  (`AppDependenciesActivityTests.aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet`,
  `aGivenSessionsRowShowsItsPageOverCoaching`, renamed 2026-12-15
  `aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking`); open call for the owner, who has not seen it.
  *An unread list is told, not drawn as an empty history.* The stores are read quietly
  (`BookingsStore.loadIfStale(quietly:)` / `reload(quietly:)`, the same pair on `CoachProfileStore`), so a
  failure raises one popup, the screen's (until 2026-12-15 the store's next loud read told it a second time;
  see that date). A failed read beside a list that answered before is not this screen's
  news (the store tells it where the bookings are shown). A list that has never answered for the caller is
  unread: `load()` throws `AppError.bookingsUnavailable` when the bookings' read failed and none ever loaded,
  and when the own-coach read failed and never answered ("cannot tell whether the caller is a coach" is not "no
  coach"; "no coach" as the backend's answer is an empty history). A failed read of the sessions given is
  thrown too. The load after such a failure is the screen's retry and asks again at once, whatever the store's
  wait after a failure says. `ActivityViewModel.load()` reads the sessions beside the two lists: a first load
  shows nothing until all of it is read, so its one retry reads everything; on a reload the lists that answered
  are applied before the sessions' failure is told, and a failure is logged under the category of what was
  read (`.events` for the lists, `.coaches` for the sessions) and told once. A coach the store says is one and
  the backend does not know (`coachNotFound`) gave nothing, and the store is read again.
  *Log lines* (all `.coaches`, fragments): info "Activity loaded N bookings of the caller as a coach"; warning
  "Activity has no bookings of the caller to show", "Activity cannot tell whether the caller is a coach",
  "Activity found no coach behind the caller"; debug "Activity asks for the caller's bookings again" and
  "… the caller's coach again".
  *Tests.* `ActivitySessionTests` (six), `SessionHistoryReaderTests` (seven, among them
  `theSessionsTakenAreTheStoresAndCostNoRequestOfTheirOwn`, `aFailedReadOfTheSessionsGivenIsThrownAndKeepsWhatWasRead`,
  `aRowOpensItsSessionOnTheCallersSideWithoutNewsForTheLists`; eight since 2026-12-15, the row's test
  renamed, see that date), `SessionHistoryUnreadTests` (five:
  `bookingsThatNeverLoadedAndFailToAreThrownAsUnread`, `aFailedReadBesideBookingsThatAnsweredBeforeIsNotThisScreensNews`,
  `aCoachTheStoreCouldNotReadIsThrownAsUnreadNotTakenForNoCoach`, `noCoachAsTheBackendsAnswerIsAnEmptyHistory`,
  `aCoachKnownFromTheLastRunIsStillReadWhenTheirCoachCouldNotBe`), `ActivitySessionsRetryTests` (two),
  `ActivityViewModelSessionsTests` (nine, among them `aReloadThatFailsOnTheSessionsKeepsTheListsThatAnswered`
  and `theLinkRowNamesTheSessionsOnlyInABuildWithCoaches`), `AppDependenciesActivityTests` (five, over the mock
  world). UI: `LilyProfileTests.testActivityListsTheFinishedSessionsAndARowOpensTheSessionsPage` and
  `testACoachsActivityAlsoListsTheSessionsTheyGave` (`-mock-coach`).
  *Left.* The 90 days and the row that leaves the profile are the owner's calls (above). Four catalog keys
  owe a native read (`localization.md`, same date).
- **An Activity session row lands at the tap (2026-12-14; judge 2's D12: a tap on a session row waited about a
  second before anything moved).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  A row of a session the caller gave (`role == .coach`) goes through `BookingNoticeOpener`, which needs the
  Coaching pane and used to settle whether the caller is a coach before it landed: a read of the own coach,
  awaited under the profile sheet. A row is no news (`tellingTheLists: false`) and was drawn from what the
  store holds, so its word that the caller is a coach is the pane: `BookingNoticeOpener.land` now lands first
  (the sheet lowers at the tap, never after a round trip) and reads the coach behind the landing, when stale
  (and quietly, since 2026-12-15). A
  notice, which is news, still settles the coach before it lands, since its pane follows the answer; and a row
  of someone the store knows no coach of is still asked about first
  (`BookingNoticeOpenerReadTests.whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter`,
  `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst`). Nothing under `Features/Profile` changed for this.
  *Not changed.* What is left of the wait on the simulator, about a second, is the landing itself: drawing the
  Coaches root and the session's page with the process's first `MKMapView`. The films are
  `shots/films2/activity-row-before` and `activity-row` in the round's folder.
- **Activity after the last wave: a failure told once, and a row that hands its booking on (2026-12-15;
  `LAST-FIX-BRIEF.md` N2, Q1 and Q4 after the second-look reviews `review2-lily-notices.md` and
  `review2-lily-schedule-place.md`).** Nothing is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`
  *A failure Activity told is not told again.* Activity reads the caller's bookings and own coach quietly and
  raises its own popup when a list is unread. The stores kept the failure of that quiet read for their next
  call that is not quiet (`StoreLoader`), so Home, the Coaches root or the shell's sync told it a second time
  a moment later. `StoreLoader` gained `takeUntoldFailure()` (`Core/Changes`), handed through `BookingsStore`
  and `CoachProfileStore`: where `SessionHistoryReader` throws, it takes the kept failure from the store whose
  read failed (the bookings' when they are unread; the own coach's when whether the caller is a coach cannot
  be told, and also when the read of the sessions given fails behind it). Nothing is taken where nothing is
  thrown or for a load the screen left; the store still says its last read failed and keeps its wait.
  `StoreLoaderQuietTests` (`aFailureTheAskingScreenTookIsToldByNoLaterCall`,
  `nothingIsTakenThatIsNotKeptForTheCaller`), `SessionHistoryReaderTests.aFailureThrownIsTakenFromTheStoreThatKeptIt`,
  and over the real stores `ActivitySessionsRetryTests` (`tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`,
  `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain`: a loud read of the store after Activity's
  popup raises no second one). One log line, debug, under the store's category: "The failure a quiet load of
  <noun> kept was taken by the screen that tells it".
  *A row's booking travels with the page.* The caller's bookings store holds only what they booked, so the
  page of a session they gave, opened by its id, had no copy for its first frame. `open(_:)` now calls
  `BookingNoticeOpening.openRow(of:as:from:)`, which pushes `SessionDestination(booking:role:)`: the page
  opens on what the row showed, for a session taken and one given alike. A row is still no news, and the
  opener's read of the coach behind the landing is quiet, so a failure there is not a second popup over the
  page that just opened. `SessionHistoryReaderTests.aRowOpensItsSessionOnTheCallersSideWithItsBookingAndWithoutNewsForTheLists`,
  `AppDependenciesActivityTests.aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking`; UI
  `LilyProfileTests.testACoachsActivityAlsoListsTheSessionsTheyGave`, which now reads the given lesson's page
  ("Finished", its offer).
  *Still open.* The wait between a row's tap and the session's page (2026-12-14 above); it is listed with the
  wave's other open points in `coaches.md`, same date.

## 2026-12-25: what the delete page claims, what it warns of, and an email the backend takes (review findings LF-01, XB-01, LF-02, XA-01, XB-02, LF-03, XA-03)

- **"Your account was deleted" is said on the backend's word alone (LF-01, XB-01).** The flow read every
  `.sessionExpired` on `DELETE /api/me` as the deletion landing. Two things answer a 401 there that are no
  deletion: the security chain, for a token it does not take, and since the token step of this month the client
  itself, which sends nothing for a caller whose pool session is gone and answers a local 401. Both carry no
  body. The one 401 that is a deletion is the caller gate's, which Laurel writes itself
  (`{"code":"UNAUTHENTICATED","message":"This account was deleted"}`; `CallerGate.admit(..., ACCOUNT)` answers it
  for a completed job only, a claimed or running one still answers the replay 202). So `MeRepository
  .deleteAccount()` answers a `DeletionClaim` (`.claimed`, `.alreadyDeleted` for `APIError.saysTheAccountIsDeleted`)
  and throws `.sessionExpired` for every other 401; on that the flow backs out and ends the session as any
  expired one does (`AccountDeletionSession.endExpiredSession()`), with the session's own popup. The code is
  told from the message on purpose: the code is the contract. Once the request was accepted, a 401 on the
  poll's read is still the landing, bare or not: the claim disables the pool user, so a token that cannot be
  renewed then is the job's doing.
- **A delete whose answer was lost is asked again, not read back (LF-02).** The finding proposed a bounded
  read of `GET /api/me`. That read answers 200 while a claimed job runs (`MeController.getMe` asks
  `describe`, which refuses a completed deletion only), and a job's last look comes two minutes after its claim,
  so the read would say "not deleted" for exactly the case it was meant to catch. The request itself is the
  read-back: a replay lands in the job the lost request claimed (202) or is told the account is deleted. The
  page stays locked and repeats the request `pollInterval` apart, `requestAttempts` (3) in all, for a failure
  that says nothing of the claim (`DeletionSettle.leavesClaimUnknown`: `.network` and the route's fallback);
  only when all stay unanswered does it unlock with the popup. A bare 401 after a lost answer is not read as the
  deletion: a token that could not be had reads `.network` too, so the first request may never have left.
  What is left: all three requests lost while the first did land ends as before (the page unlocks, the
  session dies later under "Session expired"); it needs the connection gone for the whole of about ten seconds.
- **The summary names the coaching the deletion ends (XA-01, XB-02).** `DeletionPlan` decodes
  `bookingsCancelled` (0 where an older backend sends none) and the page draws a sixth row, "N coaching sessions
  and requests will be cancelled", under the coaches' own mark. Packs are not counted: Laurel closes them with
  the account and says so itself ("they are not counted", `BookingCleanup`); a row for them needs a count from
  the plan. The mock's plan answers two, so the row is on the simulator.
- **The page warns of Apple's billing before anyone read the caller's Premium (LF-03):** `premium.md`, same date.
- **The email rule is the backend's (XA-03).** The addresses were put to the library itself: Hibernate
  Validator 9.1.3, from Laurel's Gradle cache, its `AbstractEmailValidator` called on ninety addresses
  (`fix/p6-y6b-proofs/email-oracle.txt` in the review folder, the program beside it). It refuses a trailing
  dot, an empty label or atom (`..`, a dot first or last in either half), `, ; : ( ) < > [ ] " \` outside
  quotes, a hyphen first or last in a label, a label over 63, a domain over 255 and any character beyond
  U+FFFF; the app passed all of those but the first-dot cases, and its own test accepted an emoji address.
  `CredentialsValidator.isValidEmail` now reads the address scalar by scalar as the library's patterns read
  code points. It stays stricter in three places on purpose (white space, a quoted local part, a domain without
  a dot or in brackets). **Not mirrored, and not possible without the library's tables:** what `IDN.toASCII`
  decides of a label outside ASCII (whether it encodes into 63 characters, a code point Unicode 3.2 did not
  have, a label that mixes writing directions). A registered domain passes all three, so what is left is a
  mistyped address in a non-Latin script. The same check guards the sign-in form and the reset.
- **Tests.** `DeleteAccountRequestTests`, `DeleteAccountSessionTests`, `DeleteAccountSubscriptionTests` (new),
  `RemoteMeRepositoryTests`, `DeletionPlanTests`, `CredentialsValidatorTests` (the oracle's addresses);
  `LilySettingsTests.testDeletingTheAccountWalksToTheSignedOutLanding` reads the coaching row.
- **The contact form meets the backend's cap, and names are read as the backend reads them (2026-12-26, step Y7).**
  `POST /api/feedback` answers `429` after five messages in a day and `409 TRY_AGAIN` when two messages of the
  account met. `FeedbackViewModel.send` repeats the one `TRY_AGAIN` (`LostRace.attemptTwice`, nothing was
  stored, so no second item) and logs a used-up allowance or a refused text at warning; the popup names the
  wait ("That's the limit for now"). `MockFeedbackRepository` takes `AppConfig.Feedback.maxPerDay` (5) within
  any 24 hours and refuses the next with the wait until the oldest is a day old. The display name is read
  through `String.asName` (`DisplayNameDraft`): one that shows nothing is "missing" at the field, and its
  length is the kept form's. Tests: `FeedbackViewModelTests` (3 new), `MockFeedbackRepositoryTests` (new),
  `NameRuleTests` (new, 12).
- **The delete page counts the packs of sessions too (2026-12-26, part 11; compiled, not run).**
  `GET /api/me/deletion-plan` carries `packsClosed`: packs asked for or sold that still wait or hold a session.
  `DeletionPlan.packsClosed` reads 0 from a backend without the key, and the page draws a seventh row under the
  coaching row ("%lld session packs and pack requests will be closed", plural forms in seven languages, machine
  written: they owe a native read; mark `playerPack`). The mock plan answers one. Tests: `DeletionPlanTests`,
  `DeleteAccountViewModelTests.thePacksTheDeletionClosesHaveTheirRow`, `SettingsConfigTests`.

- **The deletion's wait asks less and less often (2026-12-26, LF-14, part 11; compiled, not run).** The locked
  page read `GET /api/me` every two seconds for as long as the job ran: thirty requests a minute from every
  phone waiting on a slow or stuck job. The waits are now 2, 4, 8, 16 and then 30 seconds for good
  (`AppConfig.AccountDeletion.pollWait(after:)`). Still open, the owner's: after a couple of minutes, say that
  the deletion is under way and offer a way off the page (new copy, and what the button does while the tokens
  still live). `DeleteAccountPollPaceTests`.

- **A suspended account's bio: refused by the backend, said as that in the editor (2026-12-26, XC-10; the owner's
  answer A3: the bio is refused and hidden, a rename stays allowed).** Laurel's half (`fix/answers-laurel.md` of
  the review's folder): `PUT /api/profile` with a bio that is not blank answers `403 ACCOUNT_SUSPENDED` for a
  suspended account; `{displayName}` alone, `{bio: ""}` and `{interests}` still succeed; `GET /api/users/{id}`
  carries no `bio` for such an account, while its own `GET /api/profile` still does.
  - Nothing had to change for the refusal to be shown: the code was mapped already (`BackendErrorCode
    .accountSuspended`), the store never reads back after a refusal, and the editor reports what the store throws,
    so the popup reads "Account suspended / This account was suspended for breaking the terms of use. Contact
    support@iskra.red." The app writes each field alone (`ProfileUpdateRequest`, pinned by
    `RemoteProfileRepositoryTests`), so a rename never carries a bio and is never refused for one; another
    person's profile draws no bio when the field is absent (`UserProfileView`).
  - What changed: (1) the bio editor expects this refusal, so its log line is a warning
    (`ProfileField.expects`, the bio alone: a rename refused as suspended would be a fault and stays an error).
    (2) After such a refusal the line under the field no longer says "Shown on your profile to other players.",
    which is not true of this account, but "While your account is suspended, other players don't see this text.
    You can remove it, but not change it." (`ProfileFieldViewModel.isRefusedAsSuspended`, until a save lands;
    `AppBranding.About.suspendedFooter`, seven languages). The app learns of a suspension only from a refused
    write (no payload carries the account's standing), so before the first refused save the ordinary line stands.
  - Not mirrored in the mock world: no mock account is suspended, so the line is reached only against a Laurel
    with a suspended account (admin CLI `suspend`). `AboutViewModelTests` (three new cases),
    `DisplayNameViewModelTests.aRenameRefusedForASuspendedAccountIsShownAndLoggedAsAFault`. Written, not run.
  - Checked against Laurel's finished half (2026-12-26, the night; its branch at `9ec9cef`): the refusal is
    `403 ACCOUNT_SUSPENDED` and nothing else, which is the one code the editor reads
    (`RemoteProfileRepositoryTests.aSuspendedAccountsBioIsRefusedUnderItsOwnCode`: the wire answer becomes
    `.accountSuspended`, the bio's editor expects it and the name's does not, another `403` is not it).

## 2026-12-26: the contract of the profile's views is rewritten in the present tense (review finding LDOC-13, the owner's answer A24)

The owner decided on the review's finding LDOC-13: a contract (`EGM.md`) over 50 KB does not fit in one read, so
each is rewritten from the code in the present tense (what stands today, no dates), its history moves to the
notes, and from now on a contract is rewritten, never appended to. The moved file is an append-only history kept
for its reasons and dates; its superseded entries are not marked reliably, so the code and the present contract win
over it.

- **`lily/Features/Profile/Views`.** The contract at `docs/egm/lily/Features/Profile/Views/EGM.md` was rewritten
  (59 KB to 20 KB); its history is at `docs/notes/egm-history/Features-Profile-Views.md`. One rule of the old
  contract is between two repositories and is kept here, not there: the in-app privacy policy and terms
  (`AppBranding.Privacy`, `AppBranding.Terms`) mirror the pages Laurel serves, so a change to either side lands in
  both.

## 2026-12-27: coming back to Activity keeps the pages read (the final review's Y-UI-02)

`ActivityScreen` reloads on every return from a page a row opened (its task restarts). Since the past games
come a page at a time, that reload read the first page and replaced the held games with it: a reader who had
read on to game 53 and opened it came back to a list that ended at game 50, the place lost and every further
page a tap again. `ActivityViewModel.load()` now renews the first page in place once a later page was read
(`holdsLaterPages`): the fresh page's games replace the held ones of the same id, a game that began since comes
on top, every other held game stays and the cursor stands, so "Show more" reads on from where the reader was.
A history that holds its first page alone still takes the page as it reads now, with its cursor (a game that
left it leaves the list), and the retry starts over because nothing is held then. A game that left the
history further down stays in the list until the screen is opened again; a tap on it opens the game, which
says what became of it. `ActivityPagingTests`: `aReloadKeepsThePagesReadAndRenewsTheFirst` (in place of
`aReloadStartsOver`, which pinned the loss), `aReloadOfTheFirstPageAloneTakesItAsItReadsNow`,
`aFailedReloadKeepsThePagesRead`.

## 2026-12-27, the second round: a history row says "Ended" only once the game is over (the rendered screens' doubt)

- **What was seen.** `-mock-begun-game`: a game that began an hour before, with no finish, read "Ended ·
  Football · Dec 27, 2026" in Activity (`final-review/shots/small/05-activity.png` of the review folder).
- **The rule that worded it.** `ActivityScreen` marked every row (`marksEnded: true`), and the history is
  `scope=past`: every game of the caller's that has started. So any game read "Ended" from its first minute,
  one with a finish two hours ahead included.
- **What "over" is on either side.** Nothing. Laurel stores a game's finish, checks it against the start and
  its window and hands it back; it decides nothing by it. Its one clock rule is the start: `joined` and
  `upcoming` list `startsAt >= now`, `past` is the rest, and a begun game refuses a join, an invite, a removal
  and a moved start (`EVENT_STARTED`). The app is the same (`Participation`, `EventPermissions.canInvite`,
  `EventPeopleViewModel.canRemove`) and shows the finish as "Until ...". A finish is optional.
- **The words now.** A row is led by "Ended" once the game is over and by "Started" until then: all the
  history's own rule says of a game is that it began. Over is past its finish; with no finish stored, a day
  past its start (`EventSummary.isOver(at:)`, `AppConfig.Activity.gameWithoutFinishLasts`). The day is this
  note's choice, not a rule found anywhere: with none, a game without a finish would read "Started" for good,
  and the owner asked for "Ended" on these rows (2026-11-26). It errs towards "Started", which is never false.
  It is one constant, the owner's to change. `EventSummary` keeps `endsAt` where it is made of a whole game
  (the history's rows; the backend's own summary on a profile has none, and those rows carry no marker).
  `SharedEventRow` takes the moment a history row is read at (`historyAt`) in place of `marksEnded`, and
  `ActivityViewModel.moment` is its clock.
- **Copy.** One new key, "Started", in seven languages (ru "Началась", es "Iniciado", fr "Commencée", uk
  "Розпочалася", pl "Rozpoczęta", pt "Iniciado", in the gender "Ended" has in each): a native read is owed.
- **Tests.** `ActivityViewModelTests.aHistoryRowSaysEndedOnlyOnceTheGameIsOver` (no finish: "Started" at one
  hour and at twenty-three, "Ended" at twenty-four; a finish two hours in: "Started" before it, "Ended" at it),
  `aRowOfTheHistoryKeepsTheGamesFinish`; `LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle`
  reads "Started" on the begun game's row, `LilyProfileTests.testActivityOnProfileListsPastGames` still reads
  "Ended" on a game two days old.
- **The settings cards' lists open where they have room (2026-12-27, the final review's screens; supersedes
  "opens upward" in the entry of 2026-10-26 for a card with no room over it).** The lists were settled on
  Profile, where the cards stand under the header: upward, six whole rows. Since the cards moved to Settings
  (2026-11-07) Language is the first thing under the title there, and the system kept the list over the card in
  the 121 pt it found: two rows and a cut third of eight, over the title and the back button; Currency showed
  four and a half. Not this branch's doing (`SettingsChoiceRow` is as on `staging`). The row now works out its
  placement (`ChoiceListPlacement.resolve`): upward while every row it would show fits over the card, as
  settled; else to the side that holds more whole rows, with as many as fit, so it still ends on a row's edge.
  It reads the card's frame in the window, the window's height and its foot inset, and keeps two reserves
  (`dropdownHeadReserve` 96, `dropdownFootReserve` 32; measured in the profile sheet on an iPhone 17 Pro: the
  sheet's top 65 pt down, the system's gap 8, the arrow 14.5). The placement and the width are worked out in
  the body and handed to the popover as values, the rule of 2026-12-26 this row was named under. Seen on the
  simulator: on Settings both lists drop under their cards with six whole rows, title and back button free
  (`lily-b-r2-settings-language.png`, `lily-b-r2-settings-currency.png` in the final review's folder); on the
  guest's Profile both still open upward with six (`lily-b-r2-guest-language.png`). Not seen: an iPad, a
  rotation, an accessibility type size (the rule for it is unit-tested only). Tests: `ChoiceListPlacementTests`;
  the walks `LilySettingsTests.testPickingALanguageInSettingsRelabelsItInPlace`, `LilyLanguageTests` and
  `LilyProfileTests.testPickingACurrencyOnProfileChangesThePriceFieldsSymbol` pick from the lists.

## 2026-12-29: the legal texts say that a moderator can read a chat (the owner's decision; the app's half of Laurel's change)

The owner, today: "I changed my mind about admins not being able to read chats. Let's revert it. Admins should
be able to read", and, asked how: through an audited command, read only. Laurel has the read (three operator
routes and the `admin chat` commands; each call takes a reason and leaves one entry on the audit log, and a
read that cannot be recorded is refused) and its two pages say so. The app follows the pages word for word and
changes nothing else: it calls none of those routes and offers an operator nothing, as before. What the owner
did not take back stands: nothing a person writes is censored, filtered or judged, a chat message cannot be
reported, and no operator removes one (`AGENTS.md`, "No censorship", reworded in place). Superseded and marked
in `chat.md`, 2026-12-27: "No operator reads a chat" and the two legal sentences quoted there.

- **Privacy policy, "Moderation."** (`AppBranding+PrivacyDetails.swift`). "A chat message cannot be reported, so
  no report holds a copy of one, and no moderator reads a chat." reads "A chat message cannot be reported, so no
  report holds a copy of one. A moderator can read the messages and files of a chat when that is needed to keep
  the service safe, to help with a problem you ask us about, or to meet a legal duty. Each such read is recorded
  in the audit log with the moderator and the reason. No moderator removes a chat message."
- **Terms, "Reporting and moderation"** (`AppBranding+Terms.swift`). "A chat message cannot be reported, and no
  moderator reads or removes one: a message is removed by its author or by an admin of its chat." reads "A chat
  message cannot be reported, and a moderator may read a chat for safety, support or legal reasons and never
  removes a message: a message is removed by its author or by an admin of its chat."
- **No date and no version to change.** The page's stamp reads "Last updated 29 December 2026."; the app shows
  neither a date nor a version of either document (the owner's decisions of 2026-11-08, above), and Laurel left
  the terms' version at 1, so nothing asks anybody to accept anything again.
- **Sentences left as they were, for the owner to read beside the new ones** (Laurel's report names the same
  two): "Only the coach and the client see a session and its notes." ("Coaching.": a moderator who reads the two
  people's conversation sees the session's card and the note sent with a request) and "a private group only to
  its members" ("Who we share data with").
- **The catalog.** The two paragraphs' keys are replaced in place, each translation the old one with the new
  clauses set in; the six languages owe a native read (`localization.md`, this date).
- **The contract.** `docs/egm/lily/Config/EGM-AppBranding.md` states what the two documents say of a chat's
  reader. No other contract of the app stated the old rule: `Features/Chat/Interfaces` says an operator who is
  no member is refused like any stranger on the routes the app calls, which stands.
- **Tests.** `PrivacyConfigTests.thePolicySaysWhenAModeratorReadsAChat` and
  `TermsConfigTests.theTermsSayWhenAModeratorReadsAChat` pin the two passages whole; no test pinned the old
  sentences.
- **Checked.** The pages' text (tags and entities taken out) against the app's literals and the catalog's keys,
  by a script kept outside the tree at the time (its output is in
  `~/.claude/projects/<project>/groups-plan/admin-read/words.md`): every sentence Laurel changed is in the app's
  source and in a catalog key, the two it replaced are gone from both, the eight paragraphs of either page that
  speak of a moderator or a chat are equal character for character, and the two pinned passages are on the
  pages word for word. Of the other eighteen paragraphs fifteen are equal; the three that differ did before and
  are the app's own wording by decision (the terms' and the policy's "Changes", and "described above" where the
  page says "in section 2"). `./scripts/ci.sh lint`: `==> lint OK`. A compile for testing without the simulator
  service (`generic/platform=iOS Simulator`, continuing after errors): the four changed sources compiled for
  both architectures with no Swift error, `CompileAssetCatalogVariant` the one failed command (no runtime); the
  six compiled string tables hold both new keys with the catalog's values and neither old one.
- **Not checked.** No test ran and nothing was seen on a screen: the Mac's simulator service was lost. To run
  once it is back: `PrivacyConfigTests`, `TermsConfigTests`, `LocalizedCatalogTests`, `SignUpAgreementTests`
  and the other catalog and language suites; the walks `LilySettingsTests.testThePrivacyRowPushesThePolicyInApp`,
  `testTheTermsRowPushesTheTermsInApp` and `LilySignInTests.testSignUpShowsTheAgreementFootnoteWithWorkingLinks`
  (the moderation paragraph of the policy is 251 characters longer; the screen scrolls). The six translations
  by a native reader.
