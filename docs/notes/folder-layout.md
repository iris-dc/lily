# Folder layout, in detail

> The full folder tree with a line per file group. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. It is the README's tree as it stood then, with a line per file group. Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

```
lily/
  App/           LilyApp (entry), LilyAppDelegate (the UIKit callbacks SwiftUI lacks: the APNs token and notification taps, posted
                 to PushEventRelay), AppRootView (state switch, wiring only: one task per scene phase and user
                 drives ShellSync), AppDependencies (composition root) + AppDependencies+Groups (GroupRepositories, the set the
                 remote and mock wirings build; GroupDependencies: the group, invite, inbox, account, moderation and chat
                 repositories, MyGroupsStore, MeStore, InboxStore, the chat cache, UnreadCenter, the realtime controller,
                 the pasteboard, the group and tournament change trackers, ChatOutbox, BlockListStore, the session observers to register; the
                 factories of every groups view model, the invite sheets' included) + AppDependencies+GroupMocks (GroupRepositories.mock and its shared data mocks, split under the file-length limit; 2026-11-15) + AppDependencies+Chat, +Inbox and +People (the
                 chat, inbox and profile factories) + AppDependencies+GroupChats (the group chat screens' factories: the compose
                 sheet, the info screen and its add-people, rename and invite link sheets, the join sheet a link opens,
                 and `-open-url`; 2026-12-01, links 2026-12-02) + AppDependencies+Events (the event view-model factories, the event loader's included) + AppDependencies+Push
                 (PushDependencies: the registrar and device repository the data layer chose, EventOpener,
                 PushCoordinator) + AppDependencies+Repositories (Repositories, Auth and the data-layer factories; 2026-11-02)
                 + AppDependencies+Localization (the language store built from the stored choice and the launch arguments)
                 + AppDependencies+Tournaments (the tournament repository and change tracker over the group dependencies; the
                 tournament view-model factories) + AppDependencies+Session
                 (the session store settled from the launch arguments; -reset-session decided and logged once as startsFresh and handed to
                 the session, language, currency and filter stores; wireSessionExpiry, the hook that ends the session when the pool
                 refuses to refresh the token) + AppDependencies+Shell (makeShellSync) + AppDependencies+Currency
                 + AppDependencies+Feedback + AppDependencies+Profile (the display name, bio and interests editors' view models over the root's
                 ProfileStore, the interests one bumping the three change trackers on a save; 2026-10-31, 2026-12-01) + AppDependencies+LaunchArguments (the value-taking arguments' URL helpers)
                 + AppDependencies+Coaches (CoachRepositories, the three boundaries the remote and mock wirings build;
                 CoachDependencies: the bookings store, the own-coach store, the booking writer, the review prompt, the
                 booking-notice opener and the coaches' change tracker; the factories of every coaches view model and
                 wireBookingNotices; 2026-12-06 and 2026-12-07)
  Localizable.xcstrings, InfoPlist.xcstrings   the string catalogs: every line of copy in seven languages, and the usage descriptions
  PrivacyInfo.xcprivacy   the privacy manifest: the two required-reason API categories the app calls (UserDefaults, file timestamps),
                 shipped at the bundle root by the synchronized group (2026-11-01)
  Config/        AppConfig (non-visual constants), AppBranding (product copy, every line read through localized(_:)), DesignTokens (spacing, radii, durations, SF Symbol names),
                 AccessibilityIdentifiers (the identifiers UI tests query); the groups, chat, realtime, moderation, people, shell
                 and language constants, copy, tokens and identifiers live in +Groups / +Chat / +Realtime / +Moderation / +People /
                 +Shell / +Localization / +Settings / +FeatureFlags / +Build (the kind of build: debug, staging, release; 2026-11-01) / +Tournaments / +TournamentResults / +TournamentInvites /
                 +ChatTournaments / +Profile (the display name's limits, copy and identifiers; 2026-10-31) / +Events (map stacking and the place
                 suggestions, 2026-11-06) / +SportMarks (the sport marks' and the map cards' tokens; 2026-11-06; the map cards'
                 removed 2026-12-04) / +MapPanel (the tokens of the map's pull-up panel, PullUpPanel and EventMapPanel; 2026-12-04; and of the floating "+" riding above it, FloatingButtonLift; 2026-12-05) / +EventsMap
                 (the map list's "N events here" header and "+N more" pill; 2026-11-06; since 2026-12-04 the map panel's copy instead:
                 the link to the event's page, the grabber's two labels, "2 of 3" and the pager's steps) / +EventRooms (an event room's caption and the event-invite copy; 2026-11-15) / +HomeSegments and +Home (the segmented
                 Home's copy and identifiers; 2026-11-14) / +Polls, +ChatPolls and +ChatPins
                 (the polls' and pins' constants, copy, tokens and identifiers; 2026-10-24) / +GroupChats (AppConfig+GroupChats: the
                 group chats' sizes, cap and routes, the invite link's shape (`InviteLinks`) and `-open-url`;
                 AppBranding+GroupChats: their copy; AccessibilityIdentifiers+GroupChats: their
                 identifiers; the glyphs joined DesignTokens+Groups; 2026-12-01, links 2026-12-02) / the coaches files
                 (AppConfig+Coaches: the limits, the `coaches` flag, `-mock-coach` and `-mock-review-prompt`, the
                 snapshot names and the routes; AppBranding+Coaches (a booking's status, a review's tags),
                 +CoachScreens (the tab's title, the rating label, Find, the filter, a coach's page), +CoachBooking
                 (the schedule page, the request sheet, My sessions), +Coaching (the become-a-coach flow, the
                 dashboard, the coach's hours and editors) and +CoachReviews (the review sheet and the booking
                 notices); DesignTokens+Coaches; AccessibilityIdentifiers+Coaches; 2026-12-06 and 2026-12-07) /
                 AppBranding+Loading (what VoiceOver reads where content is still awaited), AppBranding+FilterLine
                 (the words of the line that says Explore's filter is on) and AppBranding+LineHolder (the space that
                 keeps one line's height where the words are not known yet; all three 2026-12-10) and one `+Area` file per feature beyond these
                 (`ls lily/Config` is the list; 2026-11-02) extension files so SwiftLint's type_body_length never trips on the four main types
  Core/
    Auth/        Models (AuthUser, AuthSession + StoredSession (guest, signed in, or signing out: a sign-out the pool has not confirmed yet),
                 EmailAuthResult, ConfirmOutcome, SignUpOutcome, SessionState, AuthProvider), Interfaces (AuthService, SessionStore,
                 IdentityProvider, CognitoClient, AuthTokenProvider, SessionExpiryReporter, SessionObserver),
                 Implementations (CognitoAuthService over AmplifyCognitoClient, the only file importing Amplify, configured
                 from AmplifyConfigurationBuilder; JWTClaims; Mock*, UserDefaults*, SessionIdentityProvider), SessionController
                 (+AccountDeletion: the account-deleted end and its stand-down, as the Interfaces' AccountDeletionSession)
    Changes/     ChangeTracker (observable change counter; one per kind of data, so lists that missed a change reload),
                 ContentFreshness (the shared staleness rules: TTL, change version, caller, coarse position, retry cooldown; .standard
                 over AppConfig.Lists), StoreLoader (the app-lifetime stores' load skeleton: SingleFlight keyed by user +
                 ContentFreshness, a version that moved mid-request loaded once more), ListState (loading / empty / failed / content,
                 what a list segment draws; held content wins over the first load's spinner (a wait that draws nothing
                 since 2026-12-10)), LoadPhase (waiting / arrived / gone / failed: the state of something read once,
                 without what it carries, which a screen's arrivalFade runs on; 2026-12-10); Interfaces (ListSnapshotStore +
                 ListSnapshotKey: a list's last answer kept per caller for the first frame of the next launch), Implementations
                 (FileListSnapshotStore under Caches/ListSnapshots in the backend's JSON coding, NoOpListSnapshotStore for mock runs
                 and the lists that are no tab's)
    Concurrency/ Sleep (the injectable pause timers and debounces wait on; systemSleep is Task.sleep), SingleFlight (one run of a
                 load at a time in a task of its own; callers made while it runs join it; the per-user stores' load), DetachedWork (work off the main
                 actor that dies with its caller: the media preparers' one hop), SlotGate (at most N at once, the rest in order, a
                 cancelled waiter handing its slot on: the upload cap and, one at a time, the profile's interests writes; 2026-12-01), Deadline (two unstructured tasks, the first outcome wins, the loser
                 cancelled but not awaited: the sign-out's caps on the device removal and the statistics flush, and the interests check a registration on the landing waits for; 2026-12-01), HeadStart (work given
                 a head start of at most a timeout before the next step runs, and left to finish: Explore's lists and the position lookup)
    Foundation/  String+Trimming (trimmed and nonBlankTrimmed, how every typed field is read), String+Breaks
                 (breakingAnywhere, how a long token is shown so it wraps anywhere; 2026-12-02)
    Realtime/    Interfaces (RealtimeTransport, RealtimeEndpointProvider, EventsSocket: the raw WebSocket under the AppSync transport;
                 RoomEnding: told that the caller left or deleted a room on this device, and asked about it by a screen that was
                 covered meanwhile, 2026-12-01),
                 Models (RealtimeChannel, RealtimeEnvelope, RealtimeConnectionState,
                 RealtimeTransportError, Backoff + RenewalDelay (the pure reconnect and renewal waits), EventsFrame
                 (the AppSync wire frames), AppSyncEndpoints, EventsSocketFailure), Implementations
                 (AppSyncRealtimeTransport (+Frames): the production Events client; URLSessionEventsSocket;
                 MockRealtimeTransport: the in-memory bus of a mock run;
                 RemoteRealtimeEndpointProvider, FixedRealtimeEndpointProvider), RealtimeSessionController (+Connection, +Routing):
                 the one connection, its rooms, its renewal and the resume protocol
    Navigation/  AppNavigation (selected tab + the Home and Chats stack paths, for pushes made from outside a tab: open(group:) on
                 Home, open(chat:) and openInChat(_:) on Chats; startTab(for:); isProfilePresented, the profile sheet's
                 flag (2026-11-07); closeProfile(), which lowers that sheet and returns once it has gone, and leaveShell(),
                 which also lets the landing fade in over the shell (isLeavingShell, under which the shell takes no touches)
                 before a sign-out asked for inside the app ends the session (2026-12-04, round 4); since 2026-12-06 and
                 2026-12-07 the Coaches stack's path and the root's pane (coachesPath, coachesSegment), showCoaches(_:),
                 the landing on that root with a named pane, pushOnCoaches(_:) for what a pane opens over itself,
                 shows(_:) over the tabs the shell draws, and lowerShellSheets(), which lowers the profile sheet and
                 the review of a session together; a SessionObserver, reset on sign-out), InviteLinkRouter (the group chat invite link the
                 app was opened with, kept behind the sign-in until its join sheet is done; 2026-12-02)
    System/      Pasteboard interface + SystemPasteboard (UIPasteboard), so copying is testable; FileManager+RemoveIfPresent (remove when
                 there, nothing when not, throw when refused); Calendar+NextFullHour (the forms' proposed start, a date on the hour kept);
                 TimeInterval+Units (the hour and the day a fixture or config date is built from)
    Push/        Models (PushEnvironment, DeviceRegistration + payload and removal, LastDeviceRegistration, PushAuthorization,
                 PushPayload + PushTap (what a tapped notification opens: a game, or a tournament's match; since 2026-12-07 also a booking's pane on the Coaches tab), NotificationKind (the pushes Settings offers a switch for; the two booking kinds since 2026-12-07)), Interfaces (PushRegistrar, DeviceRepository, PushOptIn), Implementations (SystemPushRegistrar over
                 UNUserNotificationCenter and the relay, MockPushRegistrar, RemoteDeviceRepository, MockDeviceRepository,
                 PushEventRelay, NoPushOptIn), PushCoordinator (registration sync, the permission ask, the tapped reminder)
    Errors/      AppError, ErrorMessageMapper (single copy source; the groups, chat, moderation, people, tournament, poll,
                 account-deletion and group chat copy in ErrorMessageMapper+Groups / +Chat / +Events / +People / +Tournaments / +Polls /
                 +Profile / +GroupChats (2026-12-01) / +Coaches (2026-12-06)), ErrorCenter (drives the popup)
    Localization/ AppLanguage (the seven languages, the system's pick), LanguagePreference (system or fixed, a StoredChoice), AppLocale
                 (the process-wide language for lookups and formats; the region read per call), localized(_:) (the one lookup every
                 line of copy goes through), LanguageStore (the user's choice, persisted and published), RatingNumber (a
                 rating as its number to one decimal in a locale, where a model and the stars both ask; 2026-12-10)
    Currency/    CurrencyPreference (system or a fixed ISO code, a StoredChoice; an unoffered stored code reads as system), CurrencyStore
                 (the currency prices are typed in and the price cap is judged in: the Profile choice, else the region's, else EUR)
    Preferences/ Interfaces (StoredChoice: a Profile choice kept in UserDefaults as one string, "system" or its code; ChoiceStore),
                 Implementations (UserDefaultsChoiceStore, the one store behind the language and the currency choices)
    Logging/     Logging facade + OSLogLogger
    Networking/  APIClient interface, APIRequest/APIError models, WireNamedKind (a kind sent as one string, with an unknown case
                 every kind keeps: MessageKind, GroupKind, InboxItemKind, EventType, SkillLevel, AttachmentKind and, since 2026-11-01, TournamentFormat, TournamentStatus, EntryStatus, MatchStatus, MatchSlot, InviteStatus), EmptyBody (NoContent and OptionalBody, the answers of routes that may say nothing),
                 Coordinate+QueryItems (the coarse lat/lon every Explore list sends), Page (the {items, nextCursor} envelope every
                 paged list decodes), URLSessionAPIClient + JSON conventions (queries percent-encoded, refusals logged at warning and
                 faults at error), APIFailureMapping (backend codes to AppError, one exhaustive switch), LostRace (the one TRY_AGAIN
                 repeat every write shares, logging the retry line itself), WriteGate (the frame around one plain write: the repeat,
                 quiet cancellation, the failure logged and reported, a Bool back, a settling read-back), LostAnswer (the read-back
                 after a lost answer every write shares: refetch, apply, landed or not), CreateFlow (the create forms' send: the
                 TRY_AGAIN repeat, the unknown-outcome lookup and ownership check, the update after a reused id)
    Statistics/  Models (Interaction, InteractionKind, FilterSummary, InteractionBatch, InteractionReceipt), the
                 InteractionRecorder interface, RemoteInteractionRecorder (batching) and NoOpInteractionRecorder (mock runs)
    Location/    Coordinate model (+ CoreLocation bridge), LocationFix, PlaceSuggestion (a geocoder offer, 2026-11-06),
                 PlaceMatchPolicy (which geocoded match may stand for a typed place; 2026-11-06),
                 interfaces (LocationService, LocationUpdateSource,
                 GeocodingService (a typed place to a spot and back, 2026-11-05: CoreLocationGeocoder over MapKit's requests,
                 MockGeocodingService deterministic around the fixtures)),
                 implementations (CoreLocation update source and service, caching decorator, mock)
    Validation/  CredentialsValidator (mirroring the backend's @Email: no inner whitespace, one @, a 64-unit local part), String+WireLength
                 (UTF-16 length, as the backend counts text), Collection+FirstOf (the one first-present-issue rule of the forms),
                 String+CodePoints (codePointCount and prefix(codePoints:), the backend's measure of a display name; 2026-10-31)
    UI/          Theme (fonts, aurora role-to-color mapping, LilyTheme.glass, the app's one plain glass; 2026-12-03; a GlassSurface since 2026-12-04, the system's glass over a dark underlay, beside tintedGlass for glass that carries a colour), Effects (aurora geometry, roles, film grain: pure, testable math;
                 LaunchAnimations, UIKit's animations off until the shell's first frame so the tab bar's pill is placed, not slid;
                 TouchDownGesture, a finger on a view heard as it lands and as it leaves, over TouchDownRecognizer, which
                 never recognises: what dims a lilyTextButton at once; 2026-12-04, round 4; BottomEdgeFade, the mask
                 that fades a scrolling list out into the bar pinned under it, moved here from the interests page for
                 the wizard scaffold's fadesIntoBar and the review sheet; 2026-12-07),
                 Components (aurora background, content-screen scaffold, glass cards, button modifiers, picker modifiers (lilyMenuPicker; 2026-11-02), FadingPresence (a presence fade; 2026-11-02), provider buttons, error popup,
                 ScreenTitle + ScreenSubtitle, AvatarCircle, PressFeedbackButtonStyle (the dim-and-shrink press of a card or a bubble; 2026-12-02), HoneycombLayout (equal circles packed like a honeycomb; 2026-12-02), PasswordField (a password field: one secure field and an eye that draws what was typed over its dots; 2026-12-03), CodeBoxesField (a one-time code as glass boxes over one transparent field, its caret held at the end; 2026-12-03; with CodeDigits, the code's digits rule, since 2026-12-04), GlassModifiers (lilyGlass(_:in:) and glassUnderlay(_:in:): a surface's glass over its dark underlay; 2026-12-04), SportFill (the sport marks' maroon-to-accent fill and
                 LilyTheme.sportGradient; 2026-11-06), String+Initials (the one initials rule, beside AvatarCircle),
                 UnreadDot, GrowingTextView (the multi-line field the chat composer owns, over a UIKit text view), ConversationRow (avatar + title + caption + dot, shared by the Chats rows and the
                 inbox row), CaptionedTitle (the title-over-captions column the conversation rows and the carousel tiles share; 2026-11-02) and AvatarRowDivider (the divider that starts at their text column), EventTypeChips (the one
                 type-chip flow of the filter, the event form and the group form), EntriesBar (the one "how full" bar; CapacityBar
                 draws an event through it (removed 2026-11-02; `EntriesBar(event:)`)), CapacityMeter (the bar's capsule alone,
                 drawn by EntriesBar and the map card; 2026-11-06; the map's panel in the card's place since 2026-12-04),
                 PullUpPanel (a glass panel on a map's bottom edge with two heights, pulled up and folded by its grabber or a drag,
                 or by a tap on the words its content marks with pullUpPanelTap, and sent away by a drag down from rest;
                 2026-12-04; one height, with a grabber that is a mark only, for a panel with no details, since round 4
                 of that day) + MapPanelParts (what a map panel is made of: MapPanelHeader,
                 MapPanelFactRow, MapPanelFact, MapPanelChip, MapPanelPager; 2026-12-04; later that day also MapPanelFillRow,
                 the how-full row with its chips, and MapPanelPageLink, the row to the page (a capsule naming the page,
                 without the host's avatar and line, since round 4 of that day)) + MapPanelActions (what the
                 game's and the tournament's pages of the panel also share: MapPanelStartFact, MapPanelDescription,
                 MapPanelNotice, and MapPanelSideActions, the Directions and Invite circles; 2026-12-04; and MapPanelFoot,
                 the page link over the main control and the side actions, the control replaced as a whole when what it
                 draws changes, and MapPanelMorphKey, what a join moves; round 4 of that day), TypeFilterButton + TypeFilterPanel (the type dropdown of both Discover screens), GlassGlyph (a symbol as a mark in the
                 amber glass circle, drawn through AvatarCircle; the preview card's type glyph; removed 2026-11-06), AsyncButton (an async action that keeps its look in flight: join, leave,
                 Message, the tournament controls; `BusyButton` and its spinner until 2026-11-29), TileCarousel + TileLink + TileContent (the group and tournament carousels, swapping to
                 TileGrid on a regular width), CardHeader (the chips-and-time header of the event and tournament cards), OwnerTitleBlock
                 (title, host or organiser line and group line of the two details), ChevronLink (secondary label + .caption2 chevron, the linked line OwnerTitleBlock and HostedInLine draw; 2026-11-01), ValidationHint (accent glyph hidden from accessibility + secondary words, the form footers' hints; 2026-11-01), ListSegment (a list segment's loading / empty / failed
                 / content over ListState), VisibilityChip, DraftSheet (the one sheet around every create and edit form: Cancel, submit,
                 form sizing, own popup) over DraftScreen (the draft page itself, which the profile's editors push as it is: the submit in the bar, an optional Cancel, no way out while the write is out; 2026-12-03) + DraftSubmitButton + CaptionedControl (a caption over a control) + OptionalMarker (the one-word optional-field tag; 2026-11-11), GlassNavigationRow + GlassNavigationRowLabel (the glass
                 chevron row with a full-row tap target, an action Button or a NavigationLink(value:); 2026-11-10) and SettingsLinkRow
                 (a thin wrapper over its action shape: icon, title, subtitle, chevron; Profile's display name and contact rows share it; 2026-10-31),
                 FilterDropdown (FilterDropdownButton + DropdownPanel, the dropdown scaffold of the Discover type filters; Explore's events filter is a form sheet since 2026-11-05),
                 RatingStars (RatingStarFill, the pure half-star rule; RatingStars, five stars lit in Color.lilyStar,
                 a colour of their own; RatingLine, the stars with the average and the count; 2026-12-06),
                 ToolbarSubmitButton (a draft's Add or Save in a navigation bar as a toolbar text action, for the
                 coach's editors; 2026-12-07), DetailHeader (with DetailTitle and DetailStatusChip drawn out of it,
                 so a coach's page wears them too; 2026-12-06), LoadingSpace (what stands where content is
                 awaited: nothing to see, a small footprint of its own, "Loading" to VoiceOver), LoadPhaseRoom (the
                 one switch from a LoadPhase to what stands in its room: that space, "gone" or "failed"; the
                 loader's and the tournament screens'), LoaderScreen (a screen
                 reached by a reference alone: the name on the bar at once, the detail fading in under a waiting
                 screen that fades away; the group's and the event's loaders), FilterButtonLabel (a filter's toolbar
                 glyph, filled in the accent beside the count of criteria while it narrows) and FilterLineBar (the
                 line that names the criteria, with Reset; all five 2026-12-10), ...), Interfaces
                 (DraftSubmitting: what DraftSheet (through DraftScreen since 2026-12-03) reads from a form's view model;
                 PresentationProbing: whether anything is presented over the app's root, for whoever must not present
                 on top of it; 2026-12-07), Layout (LayoutMode, MotionPreference (full or reduced, resolved once from Reduce Motion and read as `\.motion`; 2026-11-01), ReadableColumn, AdaptiveCardGrid,
                 TileGrid, FormSheet, UsableWidth, FlowArrangement (the pure wrapping arithmetic behind FlowLayout), HoneycombArrangement (the pure circle packing behind HoneycombLayout; 2026-12-02), PullUpPanelDrag (how PullUpPanel reads a drag: what a finished one asks for, where a flick was headed and how far the panel follows the finger; 2026-12-04), FloatingButtonLift (how far a floating button rises to stand above a panel that came up under it and how it gets there, and ridesAbovePanel, which rests the button over its container's bottom edge and carries it up and back down; the "+" on the Explore map; 2026-12-05), Binding+IsPresent
                 (confirmationDialog(item:)), HidesTabBarOnCompact + TabBarHiding (the stack root's animated tab-bar
                 visibility, by the hiding screen's depth), TabBarFade (the bar's opacity, set through UIKit, and TabBarUnderlay, the dark band the bar floats over; 2026-12-04; removed 2026-12-10),
                 PinnedBottomBar (standsOnTheWindow: a screen that hides the tab bar laid out against the
                 window's own bottom inset from the first frame of its push instead of the room the fading tab
                 bar still holds; pinnedBottomBar: a bar pinned at such a screen's foot; WindowFoot: the two
                 rules, where a page stands on the window and what the window's inset still adds over the inset
                 already there; `\.windowBottomInset` itself is in UsableWidth, measured by LayoutMode's
                 provider; 2026-12-05), RestsOnItsEnd (restsOnItsEnd(marker:): a scroll view that opens on its end
                 and is brought back to it after every change of size until a scroll takes it away, and ScrollEnd,
                 the pure rule of when it follows; the inbox; 2026-12-07), WindowPresentationProbe
                 (PresentationProbing read off the windows' presented view controllers; 2026-12-07),
                 InPlaceFade (what a view draws, swapped in place by a fade whenever its key changes; out of
                 SegmentFade, whose segmentFade(on:) goes through it), ArrivalFade (arrivalFade(on:), the same
                 swap on a load's phase, and Animation.arrival, its curve) and DragAxis (DragAxis and DragAxisLock:
                 which way a drag set off, one answer for the gestures that share it; the map panel's pages and
                 its pull; all three 2026-12-10))
  Features/
    Landing/     First screen: the intro pager (IntroPager, IntroSlideView, IntroPageIndicator, IntroScreenFrame, IntroScreens),
                 the slides and their content (Models/IntroSlide, IntroContent, IntroFixtures, TapPulseCurve), LandingViewModel and the two
                 buttons (Models + Views + ViewModels)
    SignIn/      Sign-in sheet with provider buttons and the email form with the sign-up agreement footnote (Views + ViewModels;
                 + Models since 2026-12-05);
                 since 2026-12-03 SignInSheet (the stack, Close and the detents) over SignInOptionsScreen (the title and the provider
                 buttons as a page, which the guest's profile pushes too), and EmailSignInView (+ Agreement: the footnote, whose links
                 push the legal documents over the form); Models/SignInFormFit (what the email form needs of the
                 resting sheet: its column's height and the insets around a page, and the height at which the
                 sheet shows the whole column; 2026-12-05)
    Shell/       MainTabView (TabView(selection:) over AppTab: Home, Explore, Coaches (since 2026-12-06), Chats; the unread badge on Chats; mounts the profile
                 sheet above the per-tab language identity; 2026-11-07), TabBarBareCircle (keeps the minimized circle's mirrored glyph plain, so the count fades with the menu; 2026-11-22), ProfileCornerButton (the
                 top-left corner control on every tab root — initials or the person glyph — opening the profile sheet; 2026-11-07), HomeTab (the
                 Home stack), HomeView (hosts the create button's wizard through the shared presenter), HomeOverview (the segmented
                 Events | Tournaments | Groups panes, one at a time, with the per-segment create button; 2026-11-14), HomeContent
                 (guest prompt or overview, shared with Chats), GuestSignInPrompt, ExploreTab (Explore with the groups and tournaments carousels), ChatTab (the Chats stack);
                 Models (HomeSegment: the segmented Home's panes with their flags, copy and wizard seeds (2026-11-14; the pane states ride
                 the shared ListState in Core/Changes); CreateIntent, the keyboard shortcuts' request), Services (ShellSync: the restore (the tab follows through the session observers)
                 and opens a pending notification tap, and the per-user run: account, realtime, Mine, inbox, block list, push, in order,
                 with Explore's lists loading alongside; since 2026-12-06 the caller's bookings and own coach after
                 the block list, ShellSync.Coaching; ShellLists: the Home and Explore list view models the root owns for the app's
                 lifetime, each seeded from its snapshot, and since 2026-12-06 Find's coaches, loaded when the tab
                 first shows (since 2026-12-08 while Find is the pane on screen)); the Coaches tab's own views are in
                 Features/Coaches
    Events/      Models (SportEvent with optional Price and SkillLevel, EventType and SkillLevel (both keeping a wire value this build does
                 not know as unknown), EventFilter (+ Explore: what its sports and radius leave of the tournaments and
                 groups beside the games; 2026-12-10) + PersistedEventFilter, EventFilterLine (the filter in words, for
                 the line that says it is on; 2026-12-10), DateWindow, Participation, MapFraming + PickerSettlePolicy (the
                 map's opening region; when a settle is the user's choice), EventMapStack (the events on one map spot,
                 one pin; 2026-11-06; games and tournaments alike since 2026-12-04) over MapEntry (what a pin stands for,
                 a game or a tournament, with the pin's glyph; 2026-12-04), MapTap (which pin a tap on the map is for:
                 its body, the title under it or the margin around it, in that order where pins crowd, else bare map;
                 2026-12-04, at first whether a tap landed clear of the pins, their margins and their titles),
                 MapSelectionEcho (tells MapKit's late report of a tap the map already answered from a selection of
                 MapKit's own; 2026-12-04; removed 2026-12-04, round 4: MapKit's selecting tap stands down for the map's),
                 MapCardListEdges (whether the map's card list runs past either edge and how
                 many cards wait below; 2026-11-06; removed 2026-12-04 with the card list), EventPanelAction (what the map
                 panel's main control offers: the detail's Participation, plus sign-in for a guest; 2026-12-04),
                 MapPanelPaging (how the map's panel stands the things of one spot side by side as pages, and where a
                 sideways drag lands; 2026-12-10),
                 EventsPresentation, EventDraft (with its editing init and Rules; the price field's text lives on it) and the
                 Create/UpdateEventPayloads, EventScope with its group case (and the scopes' wire names), EventParticipant, EventLocation
                 (the one distance rule of events, groups and tournaments), PlaceDraft (the shared place validation of the event and
                 tournament drafts), EventListScreenState (Explore's loading / failed / empty / filtered-out / list ladder), EventPermissions (the detail's chat and invite rules) and EventDestination (an event pushed by id + name; both 2026-11-15),
                 CreateIntentPolicy + ExploreSheet (the wizard, seeded per request or shortcut, or sign-in for a guest; the
                 create-form cases left with slice 3, 2026-11-11; the invite sheet the map's panel asks for, 2026-12-04, for an
                 event or a tournament); SportEvent and
                 EventDraft carry an optional EventGroupRef), Interfaces (EventRepository, EventFilterStore, EventDraftEditing),
                 Implementations (remote and mock repositories, MockEventFixtures with the mock's participant names in MockEventFixtures+Participants, the per-event rooms and rosters in +Rooms and the two more games `-mock-shared-venue` puts on one spot in +SharedVenue (2026-12-10), RemoteEventInviteRepository + MockEventInviteRepository (the InviteRepository seam over the event routes; 2026-11-15)),
                 ViewModels (list with its filter and freshness extensions, detail with who is in, create, edit, EventLoaderViewModel (an event by id, 2026-11-15)), Views (cards, EventCardList (the
                 bare card list), list screen, map, detail with the host's Edit button, EventActionRow + EventLoaderView (the in-body chat and invite row, and the loader behind a pushed EventDestination; 2026-11-15), ParticipantRow, preview card (removed 2026-12-04), MapTapGesture (the map's own tap, heard as the finger lifts; 2026-12-04; over MapTapRecognizer in the same file since later that day: one finger that travels no further than the tap's slop), EventMapCardList (the
                 selected map stack's scrolling cards, in one glass panel with its header for several, and the "+N more" pill;
                 2026-11-06; removed 2026-12-04), EventMapPanel (the selected map stack's pull-up panel: one event at a time, a pager
                 for several; a game or a tournament at a time since later that day) + EventMapPanelPage (one event in it: the
                 facts, the details, and the join, directions and invite) +
                 EventsMapHost (what the map needs from the screen it stands on: the makers, Explore's tournaments and the one
                 sheet slot; all three 2026-12-04) + MapPanelChrome (what a page takes from the panel: the host, the dismissal
                 and the pager; 2026-12-04, out of EventMapPanelPage) + MapPanelPagesRow over MapPanelPagesLayout (the
                 panel's pages in one row, the next one's edge showing, with the sideways drag and the tap on that
                 edge that move between them; 2026-12-10), filter button and sheet (EventFilterSheet, the full-screen form, 2026-11-05; over SkillLevelPicker, the one level picker), CreateButton (the floating "+": a menu of the kinds CreationWizardPolicy offers, each opening the wizard seeded — back with the third design round 2026-11-11 — or a plain one-tap event button when only events are flagged on), the Edit sheet (a thin wrapper over
                 EventDraftSheet, itself a thin wrapper over the shared DraftSheet around the generic EventDraftForm, whose +Place file holds the Where
                 section and whose section contents are standalone views it recomposes: HostingGroupRow (the one group row of the
                 event and tournament forms), EventPlayersFields and EventDetailsFields (2026-11-10), EventFinishTimeControl (the optional finish-time control the wizard's When page shares, 2026-11-11)), PlaceNameField (the place name
                 row, owning the debounced geocoder machinery when given the suggestion seam) + PlaceSuggestionRows (the suggestion
                 rows a caller places freely; both 2026-11-10), PlaceFields (the
                 place name plus the PlacePickerRow of the event, group, tournament and match-schedule forms, its name row a
                 PlaceNameField without suggestions), PriceAmountField (the
                 one decimal-pad price field of the filter sheet's cap and the form's price), location picker, EventLocationMap (the detail's pinned
                 spot, 2026-11-05)), Services (EventOpener: fetch a game by id and push its detail, shared
                 by the inbox's reminder card and a tapped notification; PlaceResolver: fills the missing half of a draft's
                 place through the geocoder on submit, 2026-11-05; EventLocation+Maps: openInMaps(), the place handed to Apple
                 Maps, shared by the map's panel and EventLocationMap, 2026-12-04)
    Create/      The paged creation wizard over the existing create view models, the one create flow for every kind (slices 2-3
                 of the creation-wizard plan, 2026-11-10/11): Models (CreationKind, CreationSeed + CreationWizardPolicy (the
                 flags-by-context opening matrix), CreationStep (+ the per-kind map path elements, the place steps' map picker) +
                 CreationSteps (+Event/+Group/+Tournament: the exhaustive issue partitions and the Next gating, with
                 offersGroupChoice shared by the event and tournament walks), CreationIssue (the per-kind issue under one roof)),
                 Interfaces (CreationWizardControlling, what the pages read so each stays generic over its own kind alone),
                 State (CreationWizardModel (+Gating) + CreationWizardFactories + CreationDraft, the shell's observable state behind
                 the chrome), Views (CreationWizardView (the NavigationStack shell; the kind page left with the third design
                 round, 2026-11-11 — every entry is seeded), CreationWizardPresenter (the shared cover-or-sheet host and
                 real-dismissal guard every wizard presenter mounts or reuses; 2026-11-14), WizardStepScaffold (+
                 WizardCancelItem and WizardIssueHint), WizardStepCopy (per-step titles, captions, submit copy and identifiers),
                 WizardChoiceCard, WizardTypePicker (the searchable compact type grid, 2026-11-11), WizardProgressBar, WizardEntrance), Views/Event, Views/Group and Views/Tournament (the event,
                 group and tournament flows' 7 + 6 + 9 one-idea glass pages). Since 2026-12-07 (coaches, slice Y4) the
                 chrome is every paged flow's: Interfaces/WizardControlling holds WizardControlling<Step> and
                 WizardStep (the seam and a step's chrome copy; CreationWizardControlling is its name for
                 CreationStep), Views/WizardShell holds WizardShell (the stack, the discard question, the locks and
                 the popup, which CreationWizardView now only fills); CreationWizardView also holds WizardMapPage,
                 WizardPlaceMapRow is generic over its map step and holds PlaceMapRowLabel, CreationWizardPresenter
                 holds wizardPresenter (the cover-or-sheet host over any wizard view, with WizardPresentable;
                 creationWizardPresenter calls it), and WizardStepScaffold is generic over the step and takes
                 fadesIntoBar (a page that ends above the bottom bar and fades out into it); Cancel stands at the
                 leading edge as before; the become-a-coach flow in Features/Coaches is the second user
    Profile/     Guest and signed-in profile; Interfaces (ProfileRepository: GET and PUT /api/profile, the name, the bio or
                 the interests (2026-12-01); ProfileFieldDraft, what the two text editors' drafts share), remote and mock
                 implementations, Models (Profile with its bio and interests, ProfileUpdateRequest with one field per request,
                 DisplayNameDraft and AboutDraft with their issues, ProfileDestinations (the profile sheet's push values:
                 SettingsDestination, ActivityDestination and, since 2026-12-03, ProfileEditor and SignInDestination), LegalDocument
                 (terms or privacy, and the way back from the sign-up footnote's link tokens; 2026-12-03)),
                 State (ProfileStore: the caller's name, bio and interests, loaded once per session, cleared with it), ViewModels
                 (ProfileFieldViewModel<Draft>, as DisplayNameViewModel and AboutViewModel; DeleteAccountViewModel, the delete
                 flow's state machine), Views (ProfileView, SettingsScreen (the pushed
                 settings: language, currency, contact, the legal rows, Sign out, Delete account; 2026-11-07),
                 LegalScreen, PrivacyPolicyScreen, TermsScreen and LegalSheet (the shared reading rendering, the policy and
                 terms read in place, 2026-11-08; LegalSheet deleted 2026-12-03 for LegalDocumentScreen, either document by its
                 LegalDocument, the page the sign-up footnote pushes), DeleteAccountSheet
                 (the delete flow: summary, destructive confirm, locked wait, one-time acknowledgment; DeleteAccountScreen, a
                 page pushed from Settings, since 2026-12-03), DisplayNameRow
                 and DisplayNameSheet, AboutRow and AboutSheet (DisplayNameScreen and AboutScreen, pages pushed from their cards,
                 since 2026-12-03), the Language and Currency rows, SettingsChoiceRow (the popover
                 card the Language and Currency rows share)) (updated 2026-11-07)
    Interests/   The sports a user says they are into, kept in the profile and written through ProfileStore (2026-12-01):
                 State (InterestsPrompt: whether the page is due, once, for an account that registers on this device and has no interests
                 (never one that existed and signs in; 2026-12-02), and only while the shell is not in use: after the registration
                 on the landing, held while the profile is read, or on the first frame of a later launch on what the device kept), ViewModels (InterestsViewModel: the ticked sports, Save for a changed choice,
                 Continue for a non-empty one, Skip closing at once and storing the answer none), Views (InterestsPicker
                 (the one picker the page and the editor share: a honeycomb of InterestBubbles, chips at the accessibility text sizes; 2026-12-02), InterestsOnboardingScreen (the page the root draws over
                 the shell), InterestsSheet (the editor Profile opens; InterestsScreen, a page pushed from the card, since 2026-12-03), InterestsRow (the card on Profile))
    Feedback/    The contact form: Models (FeedbackKind, FeedbackDraft with its issues and the one payload builder,
                 FeedbackEnvironment: app version, OS version, device model, language), FeedbackRepository interface, remote
                 (POST /api/feedback) and mock implementations, FeedbackViewModel, Views (FeedbackRow on Settings and the guest profile, FeedbackSheet (FeedbackScreen, a page pushed from Settings, since 2026-12-03))
    Groups/      Groups, invites, the account and moderation: Models (SportGroup with GroupKind and Counterpart (a direct
                 conversation is a group of kind direct), GroupMember,
                 GroupMembership, GroupVisibility, MemberRole, GroupAccess, GroupDraft and the create/update payloads, GroupScope (with
                 the Discover query's searchPrefix), GroupDetailSection, GroupConfirmation (the detail's leave / delete / remove / ban
                 dialogs), InviteCandidate (with its source and caption), CandidateList (CandidateListContent,
                 the states of a people sheet's list, and the candidates' name search; 2026-12-01), SentInvite (with the
                 send payload; into a group, a tournament or an event), InviteTarget (what the invite sheet invites into), EventGroupRef, MembershipChange, RoomSubscription, GroupDetailContext,
                 Account, DeletionPlan (+ DeletionSettle, the delete flow's landed check),
                 Report models), Interfaces (GroupRepository, InviteRepository, MeRepository, ModerationRepository, GroupDraftEditing),
                 Implementations (Remote* over APIClient, Mock* with the six fixture groups; MockGroupRepository+Direct holds the
                 mock's direct conversations and who a user id names, +Tournaments the rooms the tournament mock registers,
                 admits into and leaves, +Events the event mock's the same way (2026-11-15), +Discover the mock's Discover filter and its three orders over GroupScope.searchPrefix;
                 MockInviteCandidatePool + MockInviteLedger, the candidate pool (every non-direct membership, tournament rooms included, event rooms left out)
                 and the one send both invite mocks call), State (MyGroupsStore, MeStore, BlockListStore: the one block list, loaded by
                 the shell sync), ViewModels (DiscoverGroups (the Discover search behind the carousel and
                 the Discover screen; Home reads MyGroupsStore.communities directly), GroupDetail, GroupLoader,
                 CreateGroup, EditGroup, Members, InvitePeople (over an InviteTarget), Report), Views (GroupCarousel, GroupTile, DiscoverGroupsView, DiscoverGroupList, GroupRowList,
                 GroupRow (with GroupRowContent, the row from its fields), GroupCard, GroupBadge,
                 GroupDetailView with GroupHeader, HostedInLine (the "Hosted in" line of the event and tournament title blocks),
                 GroupActionRow, GroupDetailMenu, GroupEventsSegment, MembersList, MemberRow, GroupLoaderView, the Edit sheet (creating walks the
                 wizard since slice 3, 2026-11-11, presented by GroupDetailView+Create: a cover on compact, a form sheet otherwise;
                 a thin wrapper over GroupDraftSheet over the shared DraftSheet around GroupDraftForm, whose permissions
                 section content is the standalone GroupPermissionToggles (2026-11-10; the visibility section and
                 GroupVisibilityChoice deleted 2026-11-11 — the wizard's cards own the create pick), InvitePeopleSheet over
                 InviteCandidateRow and CandidateListView (the search field and the list's states, shared with a group chat's
                 people picker; 2026-12-01), ReportSheet (a reason, a comment, Send, thanks; a group, a tournament or a message), GroupDestinations)
    Chat/        Interfaces (ChatRepository, ChatHistoryCache, AttachmentUploader, AttachmentCache, MediaPreparer, GalleryItem, FrameClock), Models (ChatMessage,
                 MessageKind (text, event_created, the four tournament notes; an unknown kind decodes as `unknown(name)` and the
                 transcript hides it), MessagePage/SentMessage/ReadMarker/ClearedHistory, MessageDraft, PendingMessage, ReplyQuote (the quote a
                 reply carries), MessageArrivalCurve + TranscriptArrivals (a row's arrival from a clock, and which rows arrived) + RowClock
                 (the clock one row is drawn from: its own arrival and the time it gives up to the row arriving after it; 2026-12-02),
                 TranscriptScrollPolicy + Snapshot (the transcript's scroll rules; one geometry report as they read it, in its own file
                 since 2026-12-02), ComposerSlack (the room the bottom gave back under a row still growing in, going on that
                 row's clock; 2026-12-02), AttachmentKind (image, video, file, or an unknown kind drawn as a file), Attachment + AttachmentVariant (a stored attachment and its presigned links), AttachmentDraft
                 (an item on its way: preparing / uploading / uploaded / failed), MediaSource (what a picker handed over), PickedMovie
                 (a video from the Photos picker as a file), UploadTicket + UploadRequestPayload + AttachmentRef + AttachmentLink (the
                 upload and link routes), UploadPolicy (the backend's ticket checks, applied by the mock), UploadProgress (the ring's share of file and thumbnail bytes), GalleryLayout (pure: how a bubble
                 lays its pictures and videos out and keeps files apart as cards), FileCardInfo + VideoCaption (a card's name, size and
                 glyph; a video's length), AspectRatio (the one width-over-height rule), AttachmentSelection (the tapped tile, the
                 overflow tile opening the first hidden picture), BubbleFill (when a message's media is the bubble), MessageLinks (a message's
                 words with the web addresses in them marked as links where the host they open is spelled out, each text read once and kept until the session ends; 2026-12-03), MessageMenuItems (what a
                 long press offers), ChatClearPrompt (the clear / delete wording), ChatRoomState (one room: id-ordered messages,
                 tombstones, the two cursors, the cleared floor), ChatRow, ChatTimeline (pure rows: runs, day dividers, live names,
                 blocked senders), ChatDayLabel, ChatDestination, SystemRowContent (the system rows' texts, lookups and destinations over
                 SystemRowLinks + LinkedContent, which remembers what is gone) and SystemRowDestination (where a tapped one leads), ViewerGeometry + TileGeometry +
                 ViewerLayer (pure: where the moving picture is at each moment and which side of the composer line a layer draws),
                 MovingPicture (the picture on its way), Poll + PollOptionDisplay (a poll message and how an option draws) and
                 PinnedMessage + PinnedBarPosition (the room's pins and where the bar sits; 2026-10-24)), Implementations (RemoteChatRepository, MockChatRepository
                 (+ Attachments + Polls) + MockChatFixtures (+ Polls + Events, the sunset event room's thread, + Tournament, the table-tennis thread; 2026-11-15; + GroupChats, the fixture group chat's thread; 2026-12-01), InMemoryChatHistoryCache, URLSessionAttachmentUploader, DiskAttachmentCache (+ AttachmentCacheFiles, the
                 byte-moving steps off the main actor), DeviceMediaPreparer over ImagePreparer (+ ImageEncoding), VideoPreparer (+ VideoEncoding)
                 and FilePreparer (+ FileCopying), all off the main actor through DetachedWork, MockMediaPreparer (the picker stand-in), MockAttachmentStore + MockAttachmentURLProtocol,
                 MockAttachmentUploader, DisplayLinkFrameClock: the FrameClock on Core Animation's display link), Services (ChatCatchUp: the REST catch-up shared by the chat and the realtime controller;
                 ChatHistoryClearer: the per-side clear; AttachmentLoader (+ Files): cache first, else one download with the link refreshed
                 and its progress reported, and the named preview file QuickLook and the player read; ReadMarkerFlusher: the read marker's
                 timing; ImageFile: the one decode of a picture file for a view, capped at the header and downsampled to the side the
                 view needs, the upload side downsampling through it too; RoomChatOpener: the event and tournament details' chat opener — the room fetched, a missing or unreadable one remapped to the surface's error, a member room placed in Mine; MessageLinkOpener: where a link tapped in a message leads — the app's own invite link to its join sheet, any other address to the browser; 2026-12-03), State (UnreadCenter, ChatOutbox: every room's unsent and failed bubbles, ViewerHero: what the tiles,
                 the viewer and the composer share for the viewer's moves, ViewerMoveDriver: the moves a frame at a time on a FrameClock,
                 ComposerGiveBack: what the composer tells the transcript a sent draft gives back, so the keyboard's going is
                 not taken for it; 2026-12-02), ViewModels
                 (ChatViewModel + History + Send + Live + Events + Conversation + Clear + Reply + Attachments + Moderation + Pins + Polls + Resume
                 (coming back from a screen that covered the chat: a room ended on this device closes it, a rename or a changed
                 roster is adopted from Mine, over RoomStanding; 2026-12-01), AttachmentComposerModel
                 (+ Picking: the items picked for one message and every way in; + Upload: AttachmentWork, one item's prepare, ticket and
                 PUTs, holding the model weakly so a closed room cancels and cleans up)), Views (ChatsView (the Chats root:
                 the inbox row over the rooms), ChatDestinations (the shared in-place room push from a group's, tournament's or profile's detail), ChatView over ChatTranscript (the anchored list) + ScrollTracker (the scroll state every geometry report mutates, held by reference) + ArrivalTracker (its log of arrivals, held by reference; both out of ChatTranscript.swift 2026-12-02) + ComposerSlackSpace (the room ComposerSlack holds, an empty space under the rows; 2026-12-02) over ChatRowView (one row, drawing its arrival) + MessageArrival (a row's removal transition), MessageBubble + PendingMessageBubble over
                 BubbleContent (quote, gallery and words on the fill) + MessageLinkOpening (messageLinkOpening, the transcript's
                 openURL handed to a MessageLinkOpener; 2026-12-03) + RunTimeLine (the time under the last bubble of a run, stored or
                 unsent, leaving on the next row's clock; 2026-12-02), QuoteBlock + QuoteBar + QuoteStack (the quote inside a bubble and
                 the layout that keeps the bubble hugging its words), ReplyPreviewBar (the composer's reply preview), AttachmentMenuButton
                 + CameraPicker, AttachmentStrip (the picked items above the field), AttachmentGallery + DraftGallery + GalleryGrid,
                 ImageAttachmentView + AttachmentTile + LocalImage + AttachmentImageLoad (the one picture-loading state box), VideoAttachmentView +
                 PlayBadge + DurationBadge, FileAttachmentCard + FileCard, AttachmentViewerSheet (the pager over ImageViewerPage and
                 VideoPlayerPage; + Motion for its moves), ViewerMovingPicture (the moving picture, one Canvas per layer), ViewerBackdrop (the black of one layer; 2026-11-02), ViewerStage (the
                 chat's half under the composer), ViewerHeroSource, ViewerDismissPan, QuickLookPreview, ConversationList (the Chats list, owning the clear confirmation),
                 MessageComposer, DaySeparator, SystemMessageRow, MessageContextMenu, ChatClearMenuItem (the Chats rows' clear item and its
                 confirmation; the room's own menu was removed 2026-11-03), PollBubble + PollOptionPill + PollComposerSheet + PollVotersSheet (polls; 2026-10-24), PinnedBar +
                 ChatTranscript+Pins (the pinned bar over the transcript), ChatTranscript+Scrolling, BubbleInk (the ink colour a bubble's small
                 text reads in; 2026-10-27, reworked 2026-11-01), RowReveal, TranscriptWidth, ChatsSplitView (the Chats tab on a regular width; 2026-10-08)).
                 Since 2026-12-07 (coaches, slice Y5) a session request is a row of a conversation: Models BookingRef
                 (the `booking` a `booking_requested` row carries; MessageKind gained the kind), Views
                 BookingRequestCard (the row drawn as a card that opens its Coaches pane), Implementations
                 MockChatRepository+Bookings (the mock's request rows, one per booking between the two)
    GroupChats/  Group chats, groups of kind group_chat (2026-12-01): Models (GroupChatDraft, the create, add and rename
                 payloads), Interfaces (GroupChatRepository), Implementations (RemoteGroupChatRepository,
                 MockGroupChatRepository over the group mock, MockGroupChatFixtures (the "Friday padel" chat)), ViewModels
                 (PeoplePicker, NewGroupChatViewModel, AddGroupChatPeopleViewModel, RenameGroupChatViewModel,
                 GroupChatInfoViewModel), Views (NewGroupChatSheet, PeoplePickList + PeoplePickRow, AddGroupChatPeopleSheet,
                 RenameGroupChatSheet, GroupChatInfoView, NewChatComposer (the Chats roots' compose button and its sheet)).
                 Invite links (2026-12-02): Models (GroupChatInviteLink, the parsed link whose token is a secret;
                 GroupChatInvitePreview; the token payload and the link answer in GroupChatPayloads), Implementations
                 (MockGroupChatRepository+InviteLinks; MockGroupChatFixtures gained "Morning runners" and the full "City
                 league", both behind fixed tokens), ViewModels (GroupChatInviteLinkViewModel, JoinGroupChatViewModel), Views
                 (GroupChatInviteLinkSheet, JoinGroupChatSheet, GroupChatInfoView+Bar (the pinned bar with the link's icon),
                 InviteLinkPresenter (the root's onOpenURL and its two sheets))
    People/      Profiles and direct conversations: Models (UserProfile with its bio and shared lists, GroupSummary, EventSummary,
                 TournamentSummary, UserProfileDestination, StartConversationPayload, Tombstone (the deleted-account name and
                 mark, 2026-11-07)), Interfaces (UserRepository; ConversationStarting, the one way a direct
                 conversation is opened, for a profile's "Message" and a coach's chat circles; 2026-12-06), Implementations
                 (RemoteUserRepository, MockUserRepository over the group, event, tournament and profile mocks and, for names, the
                 coaches fixtures (2026-12-06), MockUserFixtures
                 (the fixture bios), ConversationStarter (ConversationStarting over the user repository and Mine; 2026-12-06)), ViewModels (UserProfileViewModel), Views (UserProfileView, SharedGroupRow, SharedHistoryRows
                 (SharedEventRow and SharedTournamentRow), PersonRow (the avatar + name + badge row that opens a profile; MemberRow
                 and ParticipantRow are built on it)) (updated 2026-11-04)
    Tournaments/ Models (Tournament with TournamentFormat and TournamentStatus, TournamentScope, TournamentDestination and
                 DiscoverTournamentsDestination; TournamentEntry + EntryMember + EntryStatus; TournamentMatch + MatchStatus + MatchSlot
                 + MatchSchedule (with the schedule form's proposal) + MatchScheduleDraft (the form's state and what it sends),
                 TournamentStanding, TournamentDetail (with the opponent lookup), TournamentChange (the room's tournament_changed
                 event); TournamentDraft (with its editing init and Rules) and the
                 Create/UpdateTournamentPayloads, CreateEntryPayload and the match payloads; TeamNameIssue (the team-name sheet's rule),
                 MatchScoreDraft (the match sheet's score rules), MatchOutcome (won / lost / drew / undecided per side); TournamentRole,
                 TournamentParticipation (the Participation analogue) and TournamentPermissions (every other rule of the detail: menu, start,
                 invite, report, teams), TournamentPanelAction (what the map panel's main control offers for a tournament:
                 TournamentParticipation folded for a panel without sheets, plus sign-in for a guest; 2026-12-04), MatchActions (who may do what with a match); TournamentSchedule
                 (the pure pairings the mock draws; nothing for fewer than two seeds), BracketLayout (pure: round titles, columns and slot
                 heights), RoundRobinStandings (the table, Laurel's tie-breaks); TournamentDetail also carries starting(at:) and
                 settling(_:at:), the start and the settle as the backend's transactions make them, which the mock and the fake both call;
                 TournamentDetailSection, TournamentConfirmation), Interfaces (TournamentRepository, TournamentDraftEditing), Implementations
                 (RemoteTournamentRepository, MockTournamentRepository (+ Entries, + Matches) + MockTournamentFixtures (+ PadelOpen, + BadmintonOpen,
                 + Rooms), RemoteTournamentInviteRepository + MockTournamentInviteRepository (the InviteRepository seam over the
                 tournament routes)), Services (TournamentOpener: fetch a tournament by id and push its detail with a match named,
                 behind a tapped match reminder), ViewModels
                 (TournamentList, TournamentDetail (+ Actions, + Entries, + Matches, + Standing: who the caller is to the
                 tournament and what that allows; since 2026-12-04 also the map panel's offer and show(_:), the list's
                 newer copy taken quietly; + Phase: the LoadPhase the detail and its entries list fade on,
                 2026-12-10), CreateTournament,
                 EditTournament), Views (TournamentCard +
                 TournamentStatusChip + TournamentCardList, TournamentTile + TournamentCarousel, DiscoverTournamentsView,
                 TournamentMapPanelPage (one tournament in the Explore map's panel: the facts, the details, and the join,
                 directions and invite; 2026-12-04),
                 GroupTournamentsSegment, TournamentDetailView with TournamentHeader + TournamentFacts, TournamentActionRow (2026-11-15),
                 TournamentEntriesSegment + EntryRow + TournamentSegmentSlot + TournamentPreviewRoom (the room kept under an opener's copy, or Try again; 2026-12-10; TournamentEmptyState, what a screen with no tournament to draw says, is in TournamentDetailView's file), TournamentResultsSegment over BracketView, StandingsTable and MatchList (all drawing MatchCell), MatchSheet
                 + MatchScheduleView (the organiser's time and place), TournamentParticipationControl + TournamentMenu, TeamNameSheet,
                 the Edit sheet over TournamentDraftSheet and TournamentDraftForm (+ Schedule; creating walks the wizard since
                 slice 3, 2026-11-11), whose sections recompose
                 the standalone TournamentScheduleFields and TournamentEntriesFields (2026-11-10; the create-only
                 TournamentBasicsControls and TournamentWhoMayJoinControls deleted 2026-11-11 — the group row is the
                 shared HostingGroupRow, read-only on an edit))
    Coaches/     Coaches, the sessions booked with them and their reviews (the coaches plan's slices Y1 to Y6,
                 2026-12-06 and 2026-12-07; the why is in coaches.md): Models (Coach with CoachOffer and CoachRating;
                 Booking with BookingStatus and BookingRole; CoachReview with ReviewTag; CoachSlots with CoachSlot,
                 ScheduleDay and CoachSchedule; HoursInterval and WeeklyHours with the hours arithmetic; ClockTime and
                 CalendarDay (+QueryItems), the "HH:mm" and "yyyy-MM-dd" a coach's local calendar travels in;
                 CoachDraft with its Issue list (+Editing: the sports, offers and rules edits,
                 [WeeklyHours].normalized), CoachOfferDraft and HoursRuleDraft (what the two editors fill),
                 BookingRequest and ReviewDraft, the inputs of the writes; CoachPayloads (SaveCoachPayload,
                 HoursOverridePayload, BookingRequestPayload, ReviewPayload); SlotCalendar, the backend's slot rules
                 as a value; WeekGrid with WeekSpan, the week a grid draws in the device's zone, its Line (a row of
                 cells, or the mark of the hours two rows skip) and EditorRows (the rows the coach's own grid draws
                 around what is open); CoachesSegment (the root's panes: Find, My sessions and, for a coach,
                 Coaching); CoachFilter with PersistedCoachFilter (Find's filter and what is kept of it) and
                 CoachFilterLine (the filter in words, for the line that says it is on; 2026-12-10),
                 CoachPriceScale (what the price slider spans), CoachFindState (what Find shows), CoachFacts (the
                 price line, the length, the next free start, CoachWeekdays) and CoachPageOffer (what the page's bar
                 offers); CoachDestinations (CoachDestination, CoachReviewsDestination, CoachScheduleDestination,
                 CoachingDestination, CoachOfferRoute, CoachRuleRoute); CoachScheduleState (what the schedule page
                 shows); SessionTimeFormat (how the booking screens word a day, a time, a session and a week) with
                 CoachHoursFormat (its wording of hours, weekdays, "ago" and an ordinal); SessionsAgenda (My
                 sessions' four sections: waiting, upcoming, called off, past; with Booking.isOver, standing and
                 shownCoachName) and CoachingAgenda (the dashboard's sections, with Booking.clientLine, offerLine and
                 shownBookerName); CoachWizardStep (the become-a-coach flow's path entries, the step that owns an
                 issue, its chrome copy)), Interfaces (CoachRepository, MyCoachRepository, BookingRepository;
                 BookingsStore and CoachProfileStore, what a screen reads of the two stores; BookingWriting;
                 CoachFilterStore; BookingNoticeOpening; since 2026-12-10 CoachCache, the coaches read this
                 session kept for a page's first frame, and CoachPreloading, their fetch-ahead), Implementations (RemoteCoachRepository,
                 RemoteMyCoachRepository, RemoteBookingRepository; MockCoachRepository + MyCoach + Bookings, one world
                 behind the three boundaries; MockCoachFixtures + Bookings + Reviews, the plan's six coaches and the
                 caller's bookings relative to now; BookingWriter, the booking writes over CreateFlow, WriteGate and
                 LostAnswer; UserDefaultsCoachFilterStore and NoOpCoachFilterStore; since 2026-12-10
                 InMemoryCoachCache (bounded, cleared with the session) and NoOpCoachCache, CoachPreloader (the
                 coaches My sessions' cards open, fetched ahead) and NoOpCoachPreloader), Services (BookingNoticeOpener,
                 where an inbox card, a tapped notification and a conversation's card about a booking land), State
                 (MyBookingsStore, the one source of the caller's bookings as the person who booked; MyCoachStore,
                 the one source of the caller's own coach, with its snapshot and its writes; ReviewPrompt, the one
                 presentation of the review sheet and the prompt that raises it), ViewModels (CoachListViewModel +
                 Filter, Find's app-lifetime list; CoachPageViewModel; CoachReviewsViewModel; CoachScheduleViewModel
                 (the offer and week on screen, the starts kept per offer and week, the choice) + Request (the
                 request for the chosen start, and what the pinned bar and the sheet read of it);
                 MySessionsViewModel (the bookings store as an agenda, the cancel); CoachReviewViewModel (the review
                 of one finished session); CoachProfileEditor (the one draft behind the wizard and the editors);
                 CoachWizardModel (the flow behind WizardControlling); CoachingDashboardViewModel (the coach's
                 bookings and their answers); CoachingScheduleViewModel (the week of the coach's own hours, the tap
                 that writes an override) + Cells (whether a half hour can be toggled, which dates under a column
                 have hours of their own)), Views (CoachesTab, the tab's stack; CoachesView, the root with its panes
                 and what it presents; Find: CoachFindView with CoachCard and CoachRatingLine, CoachFilterButton and
                 CoachFilterSheet; a coach's page: CoachPageView with CoachPageSections (CoachHero, CoachStatsRow,
                 CoachPricesSection, CoachPlaceSection) and CoachReviewViews (CoachReviewsSection,
                 CoachRatingSummary, CoachReviewCard), CoachReviewsView (every review), CoachReviewSheet (writing
                 one); CoachDestinationsModifier, coachDestinations(dependencies:); booking: CoachScheduleView with
                 CoachScheduleBar (its pinned bar), CoachOfferControl and CoachRequestSheet; the week grid both
                 sides draw: CoachWeekGridView (CoachWeekHeader, CoachSlotCell, CoachWeekGridView, CoachWeekDaysView
                 for the accessibility type sizes, CoachGridLegend), CoachWeekDayHeader (the head a page keeps in
                 place; on the coach's grid a changed day's dot and reset menu), CoachGridGap (the mark of the hours
                 two rows skip, a button on the coach's grid) and CoachSlotRun with CoachSlotBlock (a booking drawn
                 as one block from its first cell); My sessions: MySessionsView and SessionCard (with
                 SessionFacts, SessionActionRow and SessionMark); the coach's side: CoachWizardView with CoachWizardPages (the
                 five steps), CoachProfileFields (CoachAboutFields, CoachPlaceFields), CoachOfferViews
                 (CoachEditorGround, CoachOffersList, CoachOfferEditorPage), CoachHoursViews (CoachRulesList,
                 CoachRuleEditorPage), CoachingDashboardView with CoachingCards (CoachingRequestCard,
                 CoachingSessionCard, CoachingPersonHeader), CoachingScheduleView and
                 CoachingEditorViews (CoachingOffersView, CoachingOfferEditor, CoachingRuleEditor,
                 CoachingProfileView)). By slice: Y1 the data layer and Y2 the tab, Find, the filter and a coach's
                 page (2026-12-06); Y3 booking and My sessions, Y4 the coach's side, Y5 reviews and the booking
                 notices, Y6 the review's fixes (2026-12-07); the paragraphs at the end of this file name each
                 slice's files, and what a slice added and a later one took away again (BecomeCoachDestination,
                 SessionReviewDestination, CoachPlaceholderPage) is only there
    Inbox/       Models (InboxItem with InboxItemKind, InviteStatus, InvitePayload, TournamentInvitePayload and EventInvitePayload (all over the shared
                 InviteAnswer), ReminderPayload, MatchReminderPayload, DeletionNoticePayloads (EventCancelledPayload,
                 GroupOwnershipTransferredPayload), BookingNoticePayload (what the five booking kinds carry, with the
                 card's caption and sentence; 2026-12-07) and the captions; InboxPage; InviteAcceptance (a group, a tournament
                 or an event); InboxDestination; InboxTimeline (day chips, unknown kinds hidden)), Interfaces (InboxRepository),
                 Implementations (RemoteInboxRepository, MockInboxRepository + MockInboxFixtures + MockInboxFixtures+Bookings
                 (the mock's booking notices, read from the coaches mock; 2026-12-07)), State (InboxStore, the one source
                 of the caller's inbox), ViewModels (InboxViewModel: accept into a group, a tournament or an event, decline, open the
                 reminder's game or match or the ownership notice's group), Views (InboxView, InboxItemRow (the group invite and
                 game reminder cards) + InboxItemRow+Tournaments (the tournament invite and match reminder cards) + InboxItemRow+Events (the event invite card, 2026-11-15) +
                 InboxItemRow+Notices (the account-deletion notice cards) + InboxItemRow+Bookings (the five booking
                 notice cards, 2026-12-07) over InboxCardParts, InboxRow (the pinned
                 row on Chats)); InboxView's cards stand in a plain stack that rests on its end since 2026-12-07
                 (Core/UI/Layout/RestsOnItsEnd)
lilyTests/       Mirrors the above (Changes/, Concurrency/ (with ReleaseAfterCancelTests and HeadStartTests), Errors/ (with AppErrorCases, every AppError case
                 listed), Foundation/, Preferences/, Shell/, System/ (with SpyLoggerTests), Validation/ included;
                 Profile/ holds ProfileStoreTests and ProfileStoreBioTests, DisplayNameViewModelTests, AboutViewModelTests,
                 DisplayNameDraftTests, AboutDraftTests and both repositories' tests (2026-11-04); Networking/ holds SendFailingWithTests, LostRaceTests, WriteGateTests, LostAnswerTests, CreateFlowTests and WireNamedKindTests; Realtime/ holds RealtimeRoomCompactionTests and Tournaments/ TournamentUnseenValuesTests beside the suites at their limits (2026-11-01); Navigation/ holds AppNavigationLeavingTests beside AppNavigationTests (the profile sheet lowered and the shell left for a sign-out, on a held clock; 2026-12-04); Errors/ BackendErrorCodeTests, Realtime/ RealtimeMembershipChangeRoutingTests and Tournaments/ MockTournamentRefusalsTests+Caps the same way (2026-11-02); App/ holds PrivacyManifestTests beside the AppDependencies suites, Chat/ MessageArrivalTests and UI/ MotionPreferenceTests (2026-11-01); Events/ holds CreateEventOutcomeTests beside CreateEventViewModelTests since 2026-11-01, and MapCardListEdgesTests since 2026-11-06 (removed 2026-12-04 with the card list), with CreateEventPlaceTests, EditEventPlaceTests and EventDraftPlaceTests from the 2026-11-06 pre-merge review; Location/ holds PlaceSuggestionTests since then; Create/ holds CreationStepsTests, CreationStepsGroupTests, CreationStepsTournamentTests, CreationWizardPolicyTests, CreationWizardModelTests and CreationWizardModelKindsTests (the creation wizard, 2026-11-10/11); Realtime/ holds AppSyncRealtimeTransportTests, AppSyncRealtimeTransportSubscribeTests and RealtimeCatchUpFallbackTests (the AppSync transport, 2026-11-13); Events/ EventPermissionsTests, EventLoaderViewModelTests, EventDetailRoomTests, MockEventRoomsTests, RemoteEventInviteRepositoryTests and MockEventInviteRepositoryTests with Inbox/ EventInboxContractTests and InboxViewModelEventTests (the event rooms and invites, 2026-11-15); Shell/ TabBarBareCircleTests (the circle guard's pane rule, 2026-11-22); GroupChats/ holds GroupChatModelsTests, RemoteGroupChatRepositoryTests, MockGroupChatRepositoryTests, PeoplePickerTests, NewGroupChatViewModelTests, GroupChatSheetsViewModelTests (the add-people and rename sheets), GroupChatInfoViewModelTests and GroupChatRoomTests (the roster's chat rules, the locally ended room and the chat's resume), with App/ AppDependenciesGroupChatTests (group chats, 2026-12-01); Interests/ holds InterestsPromptTests and InterestsViewModelTests, with Shell/ ShellSyncInterestsTests, App/ AppDependenciesInterestsTests and Profile/ ProfileStoreInterestsTests beside the suites at their limits (the interests, 2026-12-01); Chat/ holds MessageLinksTests, MessageLinkOpenerTests and ChatHistoryCacheSessionTests (the room cache's sign-out forgetting the linked text) and UI/ CodeBoxesFieldTests (2026-12-03; the suite in it is CodeDigitsTests since 2026-12-04) and TabBarFadeTests (2026-12-04); Events/ EventPanelActionTests and UI/ PullUpPanelDragTests (the map's pull-up panel, 2026-12-04); UI/ FloatingButtonLiftTests (the "+" riding above that panel) and SignIn/ SignInFormFitTests (the sign-in sheet's resting height) (2026-12-05); UI/ WindowFootTests (where a screen stands on the window and what the window's own bottom inset still adds there, 2026-12-05);
                 Coaches/ holds the coaches feature's suites (2026-12-06 and 2026-12-07), one file a suite unless named: the values and the wire
                 (CoachModelTests, CoachCodingTests, CoachTimeValuesTests, HoursIntervalTests, SlotCalendarTests, WeekGridTests,
                 WeekGridLinesTests, CoachesConfigTests, RemoteCoachRepositoryTests), the mock (MockCoachFixtureTests,
                 MockCoachRepositoryTests, MockBookingRulesTests, MockReviewRulesTests, MockRequestCapsTests), the stores and the
                 writes (MyBookingsStoreTests, MyCoachStoreTests, BookingWriterTests, BookingRefusalTests, CoachesFreshStampTests),
                 Find and a coach's page (CoachFilterTests with CoachFilterStoreTests, CoachPriceScaleTests with
                 CoachFindStateTests, CoachFactsTests, CoachListViewModelTests, CoachListFilterTests,
                 CoachListSportChangeTests, CoachPageViewModelTests, CoachReviewsViewModelTests, CoachGoneTests), booking and
                 My sessions (SessionsAgendaTests, SessionTimeFormatTests, CoachScheduleViewModelTests,
                 CoachScheduleRequestTests, OfferChangedTests, MySessionsViewModelTests), the coach's side
                 (CoachDraftEditingTests with WeeklyHoursNormalizedTests, CoachOfferDraftTests, HoursRuleDraftTests,
                 CoachHoursFormatTests, CoachingAgendaTests, CoachProfileEditorTests, CoachWizardModelTests,
                 CoachWizardGuardTests, CoachingDashboardViewModelTests, CoachingDashboardAnswerTests,
                 CoachingScheduleViewModelTests with CoachSlotRunTests, CoachingScheduleOverrideTests,
                 CoachingScheduleTruthTests), reviews and notices (ReviewPromptTests, ReviewPromptSessionTests,
                 CoachReviewViewModelTests, BookingNoticeTests with BookingNoticeOpenerTests) and the build without the
                 feature (CoachesFlagTests); beside the suites of other folders the feature added App/
                 AppDependenciesCoachTests and AppDependenciesCoachNoticeTests, Navigation/ AppNavigationCoachesTests (what a
                 pane opens stands on the path; both shell sheets lowered), Shell/ ShellSyncCoachingTests, People/
                 ConversationStarterTests, Chat/ BookingRequestRowTests, Push/ BookingPushTests, UI/ RatingStarFillTests and
                 UI/ ScrollEndTests (when a list that rests on its end follows it)); since 2026-12-10 Chat/
                 ConversationListStateTests (what the Chats list shows under its inbox row), Inbox/ InboxListStateTests,
                 Groups/ CandidateListContentTests (what a people sheet fades on), Events/ EventFilterExploreTests,
                 EventFilterLineTests, EventListNarrowingTests and MapPanelPagingTests, Coaches/ CoachCacheTests,
                 CoachPreloaderTests, CoachPreloaderInFlightTests (the fetch-ahead while its reads are out) and
                 CoachFilterLineTests, UI/ DragAxisTests; Support/ holds fakes
                 (TestDoubles, AuthDoubles, FakeEventRepository, NetworkingDoubles, ChatDoubles, ChatFixtures, RealtimeHarness, RealtimeSocketDoubles (FakeEventsSocket + the transport harness), ShellDoubles,
                 StatisticsDoubles, GroupDoubles (with FakeInviteRepository), GroupViewModelDoubles with the shared GroupHarness and the
                 TermsCountingReporter every harness uses, InboxDoubles, PeopleDoubles, GroupChatDoubles (FakeGroupChatRepository, SpyRoomEnding, the
                 group chat fixtures and contract JSON, the invite link's fixtures and Laurel's three link samples; 2026-12-01,
                 links 2026-12-02; GroupChats/ gained InviteLinkSecrecyTests, which fails when a log line carries a token), LocationDoubles, PushDoubles, FeedbackDoubles,
                 ProfileDoubles (FakeProfileRepository, the Profile fixture and InterestsPrompt.make), AttachmentDoubles, CreateEventHarness, CreationWizardHarness, EventDetailHarness,
                 FakeTournamentRepository (+ Matches), TournamentHarness, PollFixtures and ChatPollDoubles (the poll samples and fakes; 2026-10-24),
                 and for the coaches feature (2026-12-06 and 2026-12-07) CoachDoubles (FakeCoachRepository, FakeMyCoachRepository,
                 FakeBookingRepository, CoachHarness), CoachScreenDoubles (CoachListHarness, SpyCoachFilterStore,
                 FakeConversationStarter, SpyBookingsStore, SpyCoachProfileStore, SpyBookingNoticeOpener,
                 FakePresentationProbe), CoachScheduleHarness (the booking page's view model over fakes), CoachingHarness
                 (CoachingDashboardHarness, ParkedBookingWriter, ScriptedScheduleRepository, CoachingScheduleHarness) and
                 MockCoachWorld (the coaches mock on a held clock)), the
                 shared test tools (RequestHold with the HoldsRequests protocol, Recorded, ScriptedAttempt, SpyLogger, TestFixtureFiles,
                 ImageFiles) and fixtures (TestFixtures,
                 GroupFixtures with the groups and invites contract JSON, InboxFixtures with the inbox's, PeopleFixtures with the profile,
                 conversation and participants contract JSON, TournamentFixtures with the tournament, entry, match, standing, room and
                 tournament-note contract JSON, TournamentInboxFixtures with Laurel B3's inbox, accept, invite and room-event JSON
                 (an `extension ContractSamples` since 2026-11-02), EventInboxFixtures with the event-invite and accept JSON the same way (2026-11-15),
                 CoachFixtures with the coaches fixtures, CoachTime (the zones and instants the zone tests name) and Laurel's own
                 JSON for a coach, the slots, the schedule, the bookings and the reviews, and CoachNoticeSamples with Laurel's JSON
                 for the request's body, the five booking inbox items, the conversation's request row and the booking pushes
                 (2026-12-06 and 2026-12-07, the same way);
                 Fixtures/pairings holds the shared pairing fixtures TournamentScheduleTests reproduces)
lilyUITests/     LilyUITestCase (launch + the primitives) + LilyUITestCase+Screens (the screen-reaching helpers)
                 + LilyUITestCase+Elements (element primitives: text, scroll-and-tap, predicate wait, confirmation taps; 2026-11-02)
                 + LilyUITestCase+Hittability (scrolling and dragging until an element can be hit, every ask guarded by isOnScreenAndHittable, and dragToMiddle for a mid-page control, by its frame alone; 2026-12-03)
                 + LilyUITestCase+Wizard (the creation wizard's walk: step waits, Next, submit, discard; 2026-11-10)
                 + LilyUITestCase+Map (the map's pins and the panel a selected one pulls up: mapPin, zoomMapIn, selectOnMap; 2026-12-10)
                 + MockIDs (the fixture row ids, 2026-11-02), LilySmokeTests (+ Map: what a touch on the map does to the selected pin's panel, and the panel's own walks: pulled up, a guest's join leading to sign-in, a drag up, down and away, a join, a leave and an invite; 2026-12-04; + Filter: the filter kept across a relaunch, the line that says it is on, the groups and tournaments it narrows; + MapPages: a stacked pin's pages, and the map under the facts of a detail page; both 2026-12-10), LilySignInTests (+ Interests, the interests walks; 2026-12-02; + Fields, the password's eye, a change of step hiding a shown password and the half sheet that scrolls; 2026-12-03; since 2026-12-05, in place of the last, the sheet resting where the whole sign-up form shows),
                 LilyGroupsTests (+ Helpers, + TabBar: the tab-switch walk over an in-place chat; 2026-11-19; + HostedIn: the group reached from a game's "Hosted in" card; 2026-12-10), LilyChatTests (+ Attachments, + Composer, + Links (a web address as a link, the invite link opening its join sheet; 2026-12-03), + Polls, + Rows, + TabBar (the cover walk; 2026-11-19), + Viewer), LilyPeopleTests, LilyEventEditTests (+ Rooms, the event rooms and invites; 2026-11-15), LilyLanguageTests,
                 LilyTournamentTests (+ Helpers, + ActionRow), LilyDiscoverTests, LilyProfileTests, LilySettingsTests, LilyRosterTests, LilyStateTests,
                 LilyGroupChatTests (creating a group chat, the owner's and a member's walks; 2026-12-01; + Invites, the
                 link sheet and the join a link opens through `-open-url`; 2026-12-02), the coaches feature's four
                 classes (2026-12-06 and 2026-12-07): LilyCoachesTests (the tab, Find's search and filter, a coach's
                 page, a guest's and a signed-in caller's way to booking and the chat), LilyCoachBookingTests (a
                 request made and withdrawn, a taken start, My sessions, a guest there), LilyCoachingTests (becoming a
                 coach, a request approved and another declined, a half hour closed and the day reset, a gap on the
                 grid drawn open, an offer added) and LilyCoachReviewTests (the review prompt and a posted review, a
                 review reported, a request's notice opening Coaching and its conversation's card), with
                 LilyChatTests + Inbox (where the inbox rests when it opens; 2026-12-07), TabShortcut (the tabs' ⌘
                 numbers by name) in LilyUITestCase+Screens and openCoachesTab() in LilyUITestCase; LilyIPadTests
                 (+ Coaches, the tab, the filter and the session request on a regular width; the close-out's iPad
                 pass of the coaches feature; + Map, a stacked pin's panel as a column on a wide map, 2026-12-10):
                 end-to-end walks against the real app in a simulator
scripts/         ci.sh, the single entry point for lint, build and tests; l10n-check.py, the catalog-against-code and InfoPlist check it runs,
                 and test_l10n_check.py, that checker's unittest suite, run first; make-app-icon.swift, the icon renderer
.github/         GitHub Actions workflow and the Dependabot config
```

The Xcode project uses synchronized folder groups: any file added under `lily/`, `lilyTests/` or `lilyUITests/` joins the matching target automatically. The other side of that convenience is that **`lily/` must contain only Swift sources, `Assets.xcassets` and the two string catalogs** (since 2026-11-01 also `PrivacyInfo.xcprivacy`, see `build-test-and-simulator.md`) — any other file there is copied into the app bundle, and `.gitignore` does not prevent it, because Xcode reads the filesystem rather than the git index.

Rules: interfaces and implementations live in separate folders, constants live under `Config/`, every user-facing error goes through `ErrorCenter`, every log line goes through `Logging`.

Pass of 2026-11-02 (deep-review finding L008): the poll and pin files of 2026-10-24 (Chat Models, Views, ViewModels and Implementations, the Config and ErrorMessageMapper `+Polls` and `+ChatPins` files, the test doubles PollFixtures and ChatPollDoubles under `lilyTests/Support`, the LilyChatTests+Polls, +Composer and +Viewer UI test files) and the Chat Views that had gone unlisted (BubbleInk, RowReveal, TranscriptWidth, ChatsSplitView, ChatTranscript+Scrolling) were added above, each checked against `ls`; the Config enumeration ends in a rule, one `+Area` file per feature, rather than a list completed file by file.

Pre-merge review of 2026-11-06: the Events Views entry now names EventFilterSheet instead of "filter button and panel", and
the place tests added by the review fixes (CreateEventPlaceTests, EditEventPlaceTests, EventDraftPlaceTests,
PlaceSuggestionTests, PlaceMatchPolicyTests) are listed under lilyTests.

Slice 1 of the creation-wizard plan (2026-11-10): the create forms' section contents became standalone views the forms
recompose (GlassNavigationRow under Core/UI/Components; PlaceNameField, PlaceSuggestionRows, HostingGroupRow,
EventPlayersFields, EventDetailsFields under Events; GroupVisibilityChoice, GroupPermissionToggles under Groups;
TournamentBasicsControls, TournamentScheduleFields, TournamentEntriesFields, TournamentWhoMayJoinControls under
Tournaments), each added to its line above; the slice review deduplicated the tournament form's group row and
visibility picker into the shared HostingGroupRow and GroupVisibilityChoice. (2026-11-11: the create-only
GroupVisibilityChoice, TournamentBasicsControls and TournamentWhoMayJoinControls were deleted with the review sweep
after slice 3 — the wizard's cards own those choices; see groups.md and tournaments.md, 2026-11-11.)

The owner's corrections of 2026-12-03 (the why per area in `design-and-ui.md`, `chat.md`, `auth-and-backend.md` and
`profile-and-feedback.md`, same date), each added to its line above. New: `Core/UI/Components/DraftScreen.swift`,
`PasswordField.swift` and `CodeBoxesField.swift`; `Features/Chat/Models/MessageLinks.swift`,
`Features/Chat/Services/MessageLinkOpener.swift` and `Features/Chat/Views/MessageLinkOpening.swift`;
`Features/Profile/Models/LegalDocument.swift` and `Features/Profile/Views/LegalDocumentScreen.swift`;
`Features/SignIn/Views/SignInOptionsScreen.swift` and `EmailSignInView+Agreement.swift`; the tests
`lilyTests/Chat/MessageLinksTests.swift`, `MessageLinkOpenerTests.swift` and `ChatHistoryCacheSessionTests.swift`
beside it, `lilyTests/UI/CodeBoxesFieldTests.swift`, `lilyUITests/LilyChatTests+Links.swift` and
`lilyUITests/LilySignInTests+Fields.swift`. Renamed, sheets that became pushed pages: `DisplayNameSheet` to
`DisplayNameScreen`, `AboutSheet` to `AboutScreen`, `DeleteAccountSheet` to `DeleteAccountScreen` (Profile/Views),
`InterestsSheet` to `InterestsScreen` (Interests/Views), `FeedbackSheet` to `FeedbackScreen` (Feedback/Views).
Deleted: `Features/Profile/Views/LegalSheet.swift`. `ProfileDestinations.swift` gained `ProfileEditor` and
`SignInDestination`.

The owner's second round, 2026-12-04 (the why in `design-and-ui.md`, `shell-and-navigation.md` and
`auth-and-backend.md`, same date), each added to its line above. New: `Core/UI/Components/GlassModifiers.swift`
(`lilyGlass(_:in:)`, `glassUnderlay(_:in:)`), `Core/UI/Layout/TabBarFade.swift` (`TabBarFade`, `TabBarFadeAnchor`,
`TabBarUnderlay`) (`TabBarUnderlay` removed 2026-12-10) and the tests `lilyTests/UI/TabBarFadeTests.swift`. No file was renamed or deleted: `CodeDigits`
sits in `CodeBoxesField.swift`, `PasswordFieldIdentifiers` in `PasswordField.swift`, and
`lilyTests/UI/CodeBoxesFieldTests.swift` keeps its name around the renamed suite `CodeDigitsTests`.

Tournaments on the Explore map and the map's own answer to every tap, 2026-12-04, later (the why in `events.md`
and `tournaments.md`, same date), each added to its line above. New: `Features/Events/Models/MapEntry.swift` and
`MapSelectionEcho.swift`, `Features/Events/Views/MapPanelChrome.swift` (out of `EventMapPanelPage.swift`),
`Core/UI/Components/MapPanelActions.swift` (out of the same page),
`Features/Tournaments/Models/TournamentPanelAction.swift` and
`Features/Tournaments/Views/TournamentMapPanelPage.swift`; the tests `lilyTests/Events/MapSelectionEchoTests.swift`
and `lilyTests/Tournaments/TournamentPanelActionTests.swift`. (`MapSelectionEcho.swift` and its tests removed
2026-12-04, round 4; the next paragraph.) `MapPanelFillRow` and `MapPanelPageLink` joined
`Core/UI/Components/MapPanelParts.swift`; `lilyTests/Events/MapTapTests.swift` was rewritten for
`MapTap.pin(at:pins:)`, `EventMapStackTests.swift` gained the tournament cases, `CreateIntentPolicyTests.swift` the
tournament's invite sheet and `lilyUITests/LilySmokeTests+Map.swift` the tournament walk;
`Features/Events/Views/MapTapGesture.swift` gained `MapTapRecognizer`. No file was renamed or deleted.

The owner's fourth round, 2026-12-04 (the why in `events.md`, `design-and-ui.md` and `shell-and-navigation.md`, same
date), each added to its line above. New: `Core/UI/Effects/TouchDownGesture.swift` (`TouchDownGesture`,
`TouchDownRecognizer`) and the tests `lilyTests/Navigation/AppNavigationLeavingTests.swift` (the profile sheet
lowered and waited for, the shell covered meanwhile, all on a held clock). Deleted:
`Features/Events/Models/MapSelectionEcho.swift` and `lilyTests/Events/MapSelectionEchoTests.swift`.
`MapPanelFoot` and `MapPanelMorphKey` joined
`Core/UI/Components/MapPanelActions.swift`, `LilyTextButtonLabel` (private) `ButtonModifiers.swift`;
`MapTapGesture.swift` gained `isMapSelectionTap(_:)`, `isOnMapFurniture(at:in:)` and `enclosingMap(of:)`.
Tests: `lilyUITests/LilySmokeTests+Map.swift` gained `testAMapPanelWithNothingToPullUpStaysAtRest` and
`testTheMapsLegalLinkStillOpens`; `lilyTests/Events/MapTapGestureTests.swift` the selecting-tap and map-furniture
cases; `lilyTests/Auth/SessionObserverTests.swift` the sign-out with a preparation and the one turned away;
`EventPanelActionTests.swift` and `TournamentPanelActionTests.swift` each a `drawn` case. No file was renamed.

The owner's fifth round, 2026-12-05 (the why in `events.md`, `design-and-ui.md` and `auth-and-backend.md`, same
date), each added to its line above. New: `Core/UI/Layout/FloatingButtonLift.swift` (`FloatingButtonLift` with
its `Move`, the private `RidesAbovePanel` and `ridesAbovePanel(reach:in:)`); the folder `Features/SignIn/Models/` with
`SignInFormFit.swift`; the tests `lilyTests/UI/FloatingButtonLiftTests.swift` and
`lilyTests/SignIn/SignInFormFitTests.swift`. `Config/DesignTokens+MapPanel.swift` gained `floatingButtonPanelGap`
and `floatingButtonTopClearance`, `Config/DesignTokens+Layout.swift` gained `signInColumnPadding`. Tests: in
`lilyUITests/LilySignInTests+Fields.swift`,
`testTheSignUpFormRestsWhereAllOfItShows` replaced `testTheSignUpFormScrollsInTheHalfSheet`; in
`lilyUITests/LilySmokeTests+Map.swift`, `assertRidesAbove` replaced `waitUntilNotHittable` and `staysNotHittable`.
No file was renamed or deleted.

The owner's sixth round, 2026-12-05 (the why in `shell-and-navigation.md`, `chat.md` and
`inbox-people-and-push.md`, same date), each added to its line above. New: `Core/UI/Layout/PinnedBottomBar.swift`
(`WindowFoot`, the private `StandsOnTheWindow` with `standsOnTheWindow()`, and `pinnedBottomBar(_:)`) and the
tests `lilyTests/UI/WindowFootTests.swift`. `EventDetailView`, `TournamentDetailView`, `GroupDetailView`,
`GroupChatInfoView`, `UserProfileView` and `ChatView` use `pinnedBottomBar(_:)` in place of
`safeAreaInset(edge: .bottom)`; `InboxView` wears `standsOnTheWindow()` on its list.
`Core/UI/Layout/UsableWidth.swift` gained the environment value `windowBottomInset`, which `LayoutModeProvider`
in `Core/UI/Layout/LayoutMode.swift` now measures and publishes. For the room's following, which the new mount
cost and the gate found: `Features/Chat/Models/TranscriptScrollPolicy.swift` gained `isScreenArriving`, set by
`Features/Chat/Views/ChatTranscript+Scrolling.swift` from `FirstPageReveal.isArriving`
(`Features/Chat/State/FirstPageReveal.swift`, readable now); `lilyTests/Chat/TranscriptScrollPolicyTests.swift`
gained `anOffsetThatFallsWhileTheScreenArrivesIsNoScrollUp` and `theSameFallOnceTheScreenIsOnEndsFollowing`, and
`lilyUITests/LilyChatTests+Composer.swift` `assertTheNewestMessageIsAboveTheComposer`. Around the same arrival:
`Core/UI/Layout/ArrivalReader.swift` reports none for a transition let go half-way, and
`ChatTranscript+Scrolling.swift` gained `screenDeparted()`. In the UI-test helpers, `replaceText(in:with:)`
(`lilyUITests/LilyUITestCase.swift`) puts the cursor on a text view's last line and `enterMessage(_:)`
(`LilyUITestCase+Screens.swift`) replaces up to twice and asserts what the composer holds
(`build-test-and-simulator.md`, same date). No file was renamed or deleted.

The coaches feature, 2026-12-06 and 2026-12-07, slice by slice in the six paragraphs that follow; the Coaches line
above describes the folder as it stands after the last of them, and these paragraphs say what each slice added,
changed and took away.

The coaches data layer, slice Y1, 2026-12-06 (the why in `coaches.md`, same date). New: the folder
`Features/Coaches/` with `Models` (`Coach`, `Booking`, `CoachReview`, `CoachSlots`, `HoursInterval`, `ClockTime`,
`CalendarDay` and `CalendarDay+QueryItems`, `CoachDraft`, `BookingRequest`, `CoachPayloads`, `SlotCalendar`,
`WeekGrid`), `Interfaces` (`CoachRepository`, `MyCoachRepository`, `BookingRepository`, `BookingsStore`,
`CoachProfileStore`, `BookingWriting`), `Implementations` (the three remote repositories, `MockCoachRepository`
with `+MyCoach` and `+Bookings`, `MockCoachFixtures` with `+Bookings` and `+Reviews`, `BookingWriter`) and `State`
(`MyBookingsStore`, `MyCoachStore`);
`Config/AppConfig+Coaches.swift` (`AppConfig.Coaches`, the `coaches` flag, `-mock-coach`, the `coach-mine` snapshot
name, the routes and query names), `Config/AppBranding+Coaches.swift` (a booking's status and a review's tags),
`Core/Errors/ErrorMessageMapper+Coaches.swift` and `App/AppDependencies+Coaches.swift` (`CoachRepositories`,
`CoachDependencies` and what a screen takes from the root). Changed: `App/AppDependencies.swift`,
`+Repositories.swift` and `+Mock.swift` (the coach repositories and `-mock-coach`), `Core/Errors/AppError.swift`
(twenty cases), `Core/Errors/ErrorMessageMapper.swift` (the coaches arm; `.unknown` rides the transport arm),
`Core/Networking/APIFailureMapping.swift` (twelve codes), `Core/Logging/Interfaces/Logging.swift`
(`LogCategory.coaches`), `Core/System/TimeInterval+Units.swift` (`minute`),
`Features/People/Implementations/MockUserRepository.swift` (the coaches world's people have names) and
`Localizable.xcstrings` (45 keys, 891 to 936). Tests: the folder `lilyTests/Coaches/` (fifteen suites when the
slice ended; the lilyTests line above lists the folder as it stands),
`lilyTests/App/AppDependenciesCoachTests.swift`, and in `lilyTests/Support/` `CoachFixtures.swift` (the fixtures,
`CoachTime` and the contract samples, the plan's then and Laurel's own JSON since slice Y6a), `CoachDoubles.swift`
(`FakeCoachRepository`, `FakeMyCoachRepository`,
`FakeBookingRepository`, `CoachHarness`) and `MockCoachWorld.swift` (the mock on a held clock). The contracts are
under `docs/egm/lily/Features/Coaches/`. No file was renamed or deleted.

The Coaches tab, Find, the filter and a coach's page, slice Y2, 2026-12-06 (the why in `coaches.md` and
`shell-and-navigation.md`, same date). New in `Features/Coaches/`: the folders `ViewModels`
(`CoachListViewModel` with `+Filter`, `CoachPageViewModel`, `CoachReviewsViewModel`) and `Views` (`CoachesTab`,
`CoachesView`, `CoachFindView`, `CoachCard`, `CoachFilterButton`, `CoachFilterSheet`, `CoachPageView`,
`CoachPageSections`, `CoachReviewViews`, `CoachReviewsView`, `CoachDestinationsModifier`, which then held a
`CoachPlaceholderPage` for the two pages the later slices built); in `Models` `CoachesSegment`, `CoachFilter`,
`PersistedCoachFilter`, `CoachPriceScale`, `CoachFindState`, `CoachDestinations` (then with
`BecomeCoachDestination`), `CoachPageOffer` and `CoachFacts`; in `Interfaces` `CoachFilterStore`; in
`Implementations` `UserDefaultsCoachFilterStore` and `NoOpCoachFilterStore`. New elsewhere:
`Features/People/Interfaces/ConversationStarting.swift` with
`Implementations/ConversationStarter.swift` (the one way a direct conversation is opened, for a profile's "Message"
and a coach's chat circle); `Core/UI/Components/RatingStars.swift` (`RatingStarFill`, `RatingStars`, `RatingLine`);
`Config/AppBranding+CoachScreens.swift` (the tab's title, `AppBranding.Rating`, and the copy of Find, the filter and
the page), `Config/DesignTokens+Coaches.swift` (the tab's and the stars' glyphs, the avatar and rating-bar sizes) and
`Config/AccessibilityIdentifiers+Coaches.swift`; the colour `Assets.xcassets/LilyStar.colorset`. Changed:
`Features/Shell/Models/AppTab.swift` (`coaches`, `shown(coaches:chat:)`), `Features/Shell/Views/MainTabView.swift`
(the tab), `Features/Shell/Services/ShellLists.swift` (`coaches`) and `ShellSync.swift` (`Coaching`),
`Core/Navigation/AppNavigation.swift` (`coachesPath`, `coachesSegment`), `Core/Statistics/Models/Interaction.swift`
(`coach_viewed`), `Core/UI/Components/TypeSearchField.swift` (a `prompt`) and `DetailHeader.swift` (`DetailTitle`
and `DetailStatusChip` drawn out of it), `Core/UI/Theme/LilyTheme.swift` (`DateStyles.weekdayTime`, `dayTime`),
`Features/Events/Views/EventLocationMap.swift` (takes a location and a glyph, so a coach's page draws it too) with
`EventDetailView.swift`, `Features/People/ViewModels/UserProfileViewModel.swift` (through `ConversationStarting`),
`Config/AppConfig+Coaches.swift` (`Coaches.Filter`, `pageReviewCount`, the `coaches-find` snapshot name, the filter's
storage key), `App/AppDependencies.swift` (`coachFilterStore`; the two filter stores arrive as `FilterStores`),
`+Events.swift` (`FilterStores`, `makeFilterStores`), `+Coaches.swift` (the three view-model factories and
`makeCoachFilterStore`), `+People.swift` (`makeConversationStarter`) and `+Shell.swift`, `Localizable.xcstrings` (37
keys, 936 to 973) and `scripts/ci.sh` (`LilyCoachesTests` in shard 3; shard 5 since 2026-12-09). Tests: in `lilyTests/Coaches/`
`CoachFilterTests.swift` (with `CoachFilterStoreTests`), `CoachPriceScaleTests.swift` (with `CoachFindStateTests`),
`CoachFactsTests.swift`, `CoachListViewModelTests.swift`, `CoachListFilterTests.swift`,
`CoachPageViewModelTests.swift` and `CoachReviewsViewModelTests.swift`; `lilyTests/UI/RatingStarFillTests.swift`,
`lilyTests/People/ConversationStarterTests.swift`, `lilyTests/Shell/ShellSyncCoachingTests.swift` and
`lilyTests/Support/CoachScreenDoubles.swift` (`CoachListHarness`, `SpyCoachFilterStore`, `FakeConversationStarter`,
`SpyBookingsStore`, `SpyCoachProfileStore`); the UI class `lilyUITests/LilyCoachesTests.swift`, with `TabShortcut`
in `LilyUITestCase+Screens.swift` and `openCoachesTab()` in `LilyUITestCase.swift`. The contracts gained
`docs/egm/lily/Features/Coaches/ViewModels/` and `Views/`. No file was renamed or deleted.

Booking and My sessions, slice Y3, 2026-12-07 (the why in `coaches.md`, same date). New in `Features/Coaches/`:
three models (`SessionsAgenda`, `CoachScheduleState`, `SessionTimeFormat`), two view models
(`CoachScheduleViewModel`, `MySessionsViewModel`) and seven view files (`CoachScheduleView`, `CoachScheduleBar`,
`CoachWeekGridView`, `CoachOfferControl`, `CoachRequestSheet`, `MySessionsView`, `SessionCard`); and
`Config/AppBranding+CoachBooking.swift`
(`AppBranding.Coaches.mySessionsSegment`, `.Schedule`, `.Request`, `.Sessions`). Changed:
`Features/Coaches/Models/CoachesSegment.swift` (`mySessions`), `CoachDestinations.swift`
(`SessionReviewDestination`, which left again with slice Y5), `WeekGrid.swift` (`isFree(_:)`),
`BookingRequest.swift` (`Identifiable`, a sheet's
item) and `CoachFacts.swift` (`CoachOffer.termsText`); `Features/Coaches/Views/CoachesView.swift` (the
second pane and its refresh) and `CoachDestinationsModifier.swift` (the schedule page in the placeholder's place,
the placeholder behind "Rate" until slice Y5); `Core/Navigation/AppNavigation.swift` (`showCoaches(_:)`, `coachesLanding`);
`Core/UI/Components/ButtonModifiers.swift` (`lilyGlassIconButton(controlSize:)`, for the week's arrows);
`App/AppDependencies+Coaches.swift` (`makeCoachScheduleViewModel(for:)`, `makeMySessionsViewModel()`);
`Config/AccessibilityIdentifiers+Coaches.swift` and `Config/DesignTokens+Coaches.swift` (the grid's metrics and
opacities, `chevronBack`); `Localizable.xcstrings` (30 keys, 973 to 1003) and `scripts/ci.sh`
(`LilyCoachBookingTests` in shard 4; shard 3 since the close-out, shard 5 since 2026-12-09). Tests: in `lilyTests/Coaches/` `SessionsAgendaTests.swift`,
`SessionTimeFormatTests.swift`, `CoachScheduleViewModelTests.swift`, `CoachScheduleRequestTests.swift` and
`MySessionsViewModelTests.swift`, with `lilyTests/Support/CoachScheduleHarness.swift`; additions to
`WeekGridTests`, `CoachPriceScaleTests` (the segments) and `AppNavigationTests`; the UI class
`lilyUITests/LilyCoachBookingTests.swift`, and `LilyCoachesTests` follows the root's picker and the schedule's
title. No file was renamed or deleted.

The coach's side, slice Y4, 2026-12-07 (the why in `coaches.md`, same date). New in `Features/Coaches/`: in
`Models` `CoachDraft+Editing`, `CoachOfferDraft`, `HoursRuleDraft`, `CoachHoursFormat`, `CoachingAgenda` and
`CoachWizardStep`; in `ViewModels` `CoachProfileEditor`, `CoachWizardModel`, `CoachingDashboardViewModel` and
`CoachingScheduleViewModel`; in `Views` `CoachWizardView`, `CoachWizardPages`, `CoachProfileFields`,
`CoachOfferViews`, `CoachHoursViews`, `CoachingDashboardView`, `CoachingCards`, `CoachingScheduleView`,
`CoachingEditorViews`, `CoachWeekDayHeader` (out of `CoachWeekGridView.swift`) and `CoachSlotRun`. New elsewhere:
`Config/AppBranding+Coaching.swift` (`AppBranding.Coaches.Become`, `.Offers`, `.Hours`, `.Dashboard`,
`.ScheduleEditor`, `.Profile`), `Core/UI/Effects/BottomEdgeFade.swift` (the mask, out of
`InterestsOnboardingScreen.swift`), `Features/Create/Interfaces/WizardControlling.swift` (`WizardControlling<Step>`,
`WizardStep`) and `Features/Create/Views/WizardShell.swift`. Changed: in `Features/Coaches` `Models/CoachDraft.swift`,
`CoachDestinations.swift` (`CoachingDestination`, `CoachOfferRoute`, `CoachRuleRoute`; `BecomeCoachDestination`
left), `CoachesSegment.swift` (`coaching`), `CoachFacts.swift`, `Coach.swift` and `CoachPayloads.swift`
(`composedLocationName`), `Views/CoachWeekGridView.swift`, `CoachesView.swift`, `CoachFindView.swift` and
`CoachDestinationsModifier.swift`; in `Features/Create` (the chrome made generic over the step, its line above)
`Interfaces/CreationWizardControlling.swift`, `State/CreationWizardModel.swift`, `Views/CreationWizardView.swift`,
`CreationWizardPresenter.swift` (`wizardPresenter`), `WizardStepScaffold.swift` (`fadesIntoBar`),
`WizardStepCopy.swift`, `WizardPlaceMapRow.swift` and the three place pages;
`Features/Events/Models/PlacePickingDraft.swift` (`isUserEdit(since:)`), `Price.swift` (`isAcceptable(amount:)`,
out of `EventDraft.swift`) and `EventDraft.swift`; `Features/Interests/Views/InterestsPicker.swift`
(`prefersChips`) and `InterestsOnboardingScreen.swift`; `App/AppDependencies+Coaches.swift`
(`makeCoachProfileEditor()`, `makeCoachWizardModel()`, `makeCoachingDashboardViewModel()`,
`makeCoachingScheduleViewModel()`); `Config/AppBranding.swift` (the price field's two hints as properties, shared
with a coach's offer), `AppConfig+Coaches.swift`, `DesignTokens+Coaches.swift` and
`AccessibilityIdentifiers+Coaches.swift`; `Localizable.xcstrings` (74 keys, 1,003 to 1,077) and `scripts/ci.sh`
(`LilyCoachingTests` in shard 2; shard 5 since 2026-12-09). Tests: in `lilyTests/Coaches/` `CoachDraftEditingTests.swift` (with
`WeeklyHoursNormalizedTests`), `CoachOfferDraftTests.swift`, `HoursRuleDraftTests.swift`,
`CoachHoursFormatTests.swift`, `CoachingAgendaTests.swift`, `CoachProfileEditorTests.swift`,
`CoachWizardModelTests.swift`, `CoachingDashboardViewModelTests.swift`, `CoachingDashboardAnswerTests.swift`,
`CoachingScheduleViewModelTests.swift` (with `CoachSlotRunTests`) and `CoachingScheduleOverrideTests.swift`, with
`lilyTests/Support/CoachingHarness.swift`; the UI class `lilyUITests/LilyCoachingTests.swift`, and
`LilyCoachesTests` follows the guest's card. No file was deleted. (This paragraph was written with the close-out,
from the slice's hand-over and the tree; the slice left none.)

Reviews and notifications, coaches slice Y5, 2026-12-07 (the why in `coaches.md`, `inbox-people-and-push.md` and
`chat.md`, same date). New: `Features/Coaches/Services/BookingNoticeOpener.swift` (a new folder),
`Interfaces/BookingNoticeOpening.swift`, `State/ReviewPrompt.swift`, `ViewModels/CoachReviewViewModel.swift` and
`Views/CoachReviewSheet.swift`; `Features/Inbox/Models/BookingNoticePayload.swift`,
`Views/InboxItemRow+Bookings.swift` and `Implementations/MockInboxFixtures+Bookings.swift`;
`Features/Chat/Models/BookingRef.swift`, `Views/BookingRequestCard.swift` and
`Implementations/MockChatRepository+Bookings.swift`; `Core/UI/Interfaces/PresentationProbing.swift` with
`Core/UI/Layout/WindowPresentationProbe.swift`; `Config/AppBranding+CoachReviews.swift`
(`AppBranding.Coaches.Review` and `.Notice`). Changed: in `Features/Coaches` `Models/BookingRequest.swift`
(`minutes`, `price`, `agrees(with:)`), `CoachPayloads.swift`, `Coach.swift` (`hasSameTerms(as:)`) and
`CoachDestinations.swift`; `Implementations/BookingWriter.swift`, `MockCoachRepository.swift` and
`MockCoachRepository+Bookings.swift`; `ViewModels/CoachScheduleViewModel.swift`, `CoachPageViewModel.swift` and
`CoachReviewsViewModel.swift`; `Views/MySessionsView.swift`, `CoachDestinationsModifier.swift`,
`CoachReviewViews.swift`, `CoachPageView.swift`, `CoachReviewsView.swift`, `CoachFilterSheet.swift`,
`CoachesView.swift` and `CoachesTab.swift`; `Features/Inbox` (`InboxItem`, `InboxItem+Caption`, `InboxItemRow`,
`InboxCardParts`, `InboxViewModel`, `InboxStore`, `MockInboxRepository`); `Features/Chat` (`MessageKind`,
`ChatMessage`, `ChatTimeline`, `SystemRowContent`, `SystemRowLinks`, `ChatRowView`, `MockChatRepository`);
`Features/Groups/Models/Report.swift` (`ReportTarget.Kind.review`) and
`Implementations/MockModerationRepository.swift`; `Features/Shell/Views/MainTabView.swift` (the review sheet, the
prompt's task, the tab bar held whole); `Features/Profile` (the notifications screen lists
`NotificationKind.offered`); `Core/Push` (`NotificationKind`, `PushPayload`, `PushCoordinator`);
`Core/Navigation/AppNavigation.swift` (`coachesStack`, `keepsTabBarWhole`); `Core/Errors/AppError.swift` (two
cases), `ErrorMessageMapper.swift` and `ErrorMessageMapper+Coaches.swift`; `Core/Networking/APIFailureMapping.swift`
(two codes); `Config/AppConfig.swift`, `AppConfig+Coaches.swift`, `AppConfig+Push.swift`,
`AppBranding+Notifications.swift`, `AppBranding+CoachScreens.swift`, `DesignTokens+Coaches.swift` and
`AccessibilityIdentifiers+Coaches.swift`; `App/AppDependencies.swift`, `+Coaches`, `+Repositories`, `+GroupMocks`,
`+Inbox` and `+Chat`; `Localizable.xcstrings` (30 keys, 1,077 to 1,107); `scripts/ci.sh` (`LilyCoachReviewTests` in
shard 1; shard 4 since the close-out, shard 5 since 2026-12-09); `AGENTS.md` (`-mock-review-prompt`). Tests: in `lilyTests/Coaches/` `OfferChangedTests.swift`,
`MockRequestCapsTests.swift`, `ReviewPromptTests.swift`, `CoachReviewViewModelTests.swift` and
`BookingNoticeTests.swift`; `lilyTests/Push/BookingPushTests.swift`, `lilyTests/Chat/BookingRequestRowTests.swift`,
`lilyTests/App/AppDependenciesCoachNoticeTests.swift` and `lilyTests/Support/CoachNoticeSamples.swift` (Laurel's
samples); additions to the suites the changed files had; the UI class `lilyUITests/LilyCoachReviewTests.swift`,
and `LilyCoachBookingTests` and `LilySettingsTests` follow the review sheet, the landing and the two switches.
Deleted: nothing as a file; `SessionReviewDestination` and `CoachPlaceholderPage` left their files.

The review's fixes and the close-out, coaches slice Y6 (Y6a and Y6b), 2026-12-07 and 2026-12-08 (the why in `coaches.md`,
`shell-and-navigation.md`, `inbox-people-and-push.md`, `chat.md` and `design-and-ui.md`, same date). New:
`Core/UI/Layout/RestsOnItsEnd.swift` (`restsOnItsEnd(marker:)` and the pure rule `ScrollEnd`),
`Core/UI/Components/ToolbarSubmitButton.swift`, `Features/Coaches/Views/CoachGridGap.swift`,
`Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift` and `CoachingScheduleViewModel+Cells.swift`
(each split from its view model's file). Changed: `Core/Navigation/AppNavigation.swift` (`init(sleep:tabs:)`,
`shows(_:)`, `pushOnCoaches(_:)`, `lowerShellSheets()`, `lowersReviewSheet`) and `InviteLinkRouter.swift` (lowers
both sheets); `Core/Changes/ContentFreshness.swift` and `StoreLoader.swift` (`acknowledge(version:after:)`);
`Core/Networking/CreateFlow.swift` (`isExpected`: an expected refusal is logged at warning);
`Core/Push/Models/PushPayload.swift` (`tap(from:coaches:)`); `Features/Inbox/Models/InboxItem.swift`
(`isVisible(coaches:)`) and `BookingNoticePayload.swift` (its switches over the kinds exhaustive),
`ViewModels/InboxViewModel.swift`, `Implementations/MockInboxFixtures+Bookings.swift`, `Views/InboxView.swift` (a
plain stack that rests on its end) and `InboxCardParts.swift` (`InboxInviteActions` stacks its buttons where they
do not fit); `Features/Chat/Models/ChatTimeline.swift` (`Input.showsBookings`) and `Views/BookingRequestCard.swift`;
in `Features/Coaches` `Models/WeekGrid.swift` (`Line`, `EditorRows`, `lines(within:)`,
starts past the horizon not drawn), `SessionsAgenda.swift` (`calledOff`), `Booking.swift` (`cancelling(by:)`),
`CoachFacts.swift` (a free offer named beside the priced ones) and
`CoachPriceScale.swift` (`init?(coaches:currencyCode:cap:)`); `Interfaces/CoachProfileStore.swift` (`create(_:)`, `create(_:after:)` since 2026-12-08,
`offersBecomingCoach(signedIn:)`) with `State/MyCoachStore.swift` and `MyBookingsStore.swift`;
`Implementations/BookingWriter.swift` and `MockCoachRepository+Bookings.swift`; `State/ReviewPrompt.swift`
(`lower()`, the sessions held back per signed-in session); `Services/BookingNoticeOpener.swift` (opens nothing in
a build without the tab); `ViewModels/CoachProfileEditor.swift` (`storedCoach`, removed 2026-12-08), `CoachPageViewModel.swift` (`reviewsFailed`; a
coach who is gone is read once), `CoachScheduleViewModel.swift` (`isClosed`), `CoachingScheduleViewModel.swift`
(one serial queue of reads and writes, `expand(_:)`), `CoachingDashboardViewModel.swift` (`onConversation`),
`CoachListViewModel.swift` and `+Filter` (the load as the model's own task, `priceCurrencyCode`) and
`CoachWizardModel.swift` (what is typed on a pushed editor kept while its entry stands on the path:
`typedOffer(on:)`, `typedRule(on:)`, `keep(_:on:)`); the views that follow them (`CoachWeekGridView`,
`CoachingScheduleView`, `CoachScheduleView`, `CoachRequestSheet`, `MySessionsView`, `SessionCard`, `CoachFindView`,
`CoachPageView`, `CoachReviewViews`, `CoachReviewSheet`, `CoachFilterSheet`, `CoachOfferViews`, `CoachHoursViews`,
`CoachingEditorViews`, `CoachWizardView`, `CoachWizardPages`, `CoachesView`, `CoachingDashboardView`);
`App/AppDependencies+Coaches.swift` (the wiring of the above); `Config/AppConfig+Coaches.swift`
(`scheduleEditorMargin`), `DesignTokens+Coaches.swift` (`gridGap`,
`expandRows`, `slotGapMark`, `slotGapLine`, `slotGapDash`), `DesignTokens+Groups.swift` (a comment: the chat's
`atBottomThreshold` serves `ScrollEnd` too), `AccessibilityIdentifiers+Coaches.swift` and the coaches copy files;
`Localizable.xcstrings` (3 keys, 1,107 to 1,110). `Features/Create/Views/WizardStepScaffold.swift` was changed and
changed back: Y6a moved `WizardCancelItem` to the trailing edge and Y6b returned it to the leading edge, where it
stands on `staging`. Tests: in `lilyTests/Coaches/` `CoachesFlagTests.swift`, `ReviewPromptSessionTests.swift`,
`CoachGoneTests.swift`, `CoachListSportChangeTests.swift`, `CoachingScheduleTruthTests.swift`,
`CoachWizardGuardTests.swift`, `CoachesFreshStampTests.swift`, `BookingRefusalTests.swift`,
`WeekGridLinesTests.swift` and `CoachCodingTests.swift`; `lilyTests/Navigation/AppNavigationCoachesTests.swift`
and `lilyTests/UI/ScrollEndTests.swift`; the UI file `lilyUITests/LilyChatTests+Inbox.swift`; additions to the
suites the changed files had; `lilyTests/Support/CoachFixtures.swift` carries Laurel's own JSON in place of the
plan's samples. The close-out (Y6b, 2026-12-08) added `lilyUITests/LilyIPadTests+Coaches.swift` (three walks; the
class's layout constants went internal for it) and changed, for a regular width, `Views/CoachFilterSheet.swift`
(the submit as the form's last row), `Views/CoachRequestSheet.swift` (`.large` alone) and
`Features/Chat/Views/BookingRequestCard.swift` (`readableColumn()`); `Models/WeekGrid.swift` (`lines(within:)`
never builds a gap backwards; `WeekGridLinesTests.rowsLessThanAStepApartAreNoGap`); `scripts/ci.sh` (the four
coaches classes placed by measured seconds: `build-test-and-simulator.md`, 2026-12-08); one renamed UI test,
`LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` (it said "three
sections"); comments in six files. The iPad pass is recorded in `ipad.md`, 2026-12-08. No file was renamed or
deleted.

**After the first end-to-end run (2026-12-08, slice Y7; `coaches.md`, same date).** New: `Core/UI/Layout/StackPage.swift`
(`StackPageRule`, `StackPage`: a stack builds a page only for an entry its path holds), `Features/Profile/Interfaces/
DisplayNaming.swift` (the caller's display name as a screen outside Profile reads and writes it; `ProfileStore`
conforms), `Features/Coaches/Models/CoachSaveOutcome.swift` (how a save of the caller's coach ended). Changed:
`Core/UI/Effects/BottomEdgeFade.swift` gained `SheetTopFade`; `Core/UI/Components/RatingStars.swift` (`RatingLine` read
aloud once); `Features/Coaches/Views/SessionCard.swift` now holds `SessionFacts` (it was `CoachingSessionFacts` in
`CoachingCards.swift`); `State/MyCoachStore.swift` (a staleness counter of its own, `markStale()`, a typed outcome);
`ViewModels/CoachProfileEditor.swift` and `CoachWizardModel.swift`, `Views/CoachProfileFields.swift` (the name);
`Views/CoachDestinationsModifier.swift` (every destination through `StackPage`); `Views/CoachesView.swift` (two
tasks); `Core/Networking/APIFailureMapping.swift` and `Core/Errors` (`DISPLAY_NAME_REQUIRED`). Tests:
`lilyTests/Coaches/CoachNameTests.swift` (`CoachNameTests`, `MockCoachNameTests`), `CoachRequestCountTests.swift`
(the request counts at the API client), `MyCoachStoreFreshnessTests.swift` (when the own coach is read, and what a
create and a save answer), `lilyTests/Profile/ProfileNameTests.swift` (`DisplayNaming` over `ProfileStore`),
`lilyTests/UI/StackPageRuleTests.swift`, `lilyTests/Support/CoachEditorDoubles.swift` (`CoachHarness.makeEditor`,
`FakeDisplayNames`). No file was renamed or deleted.

**Before the commit (2026-12-08; `coaches.md`, same date).** No file was added, renamed or deleted. Changed:
`Features/Coaches/State/ReviewPrompt.swift` (`show`, which `open` and the prompt's `raise` share: a sheet opened by
hand is the asking too), with two cases in `lilyTests/Coaches/ReviewPromptSessionTests.swift`; the doc comments of
`Features/Create/Views/CreationWizardView.swift` and `WizardPlaceMapRow.swift` lost their dated asides.

**The owner's corrections of 2026-12-10 (the why in `design-and-ui.md`, `events.md`, `shell-and-navigation.md`,
`chat.md`, `inbox-people-and-push.md`, `groups.md`, `tournaments.md`, `coaches.md`, `profile-and-feedback.md`,
`localization.md` and `build-test-and-simulator.md`, same date), each added to its line above.** New, for the rule against
spinners: `Core/UI/Components/LoadingSpace.swift` and `LoaderScreen.swift`, `Core/UI/Layout/InPlaceFade.swift`
(the modifier that was private to `SegmentFade.swift`) and `ArrivalFade.swift`, `Core/Changes/LoadPhase.swift`,
`Config/AppBranding+Loading.swift`, `Features/Tournaments/ViewModels/TournamentDetailViewModel+Phase.swift`. For
the filter that says it is on and narrows all of Explore: `Core/UI/Components/FilterButtonLabel.swift` and
`FilterLineBar.swift`, `Config/AppBranding+FilterLine.swift`, `Features/Events/Models/EventFilterLine.swift` and
`EventFilter+Explore.swift`, `Features/Coaches/Models/CoachFilterLine.swift`. For the map panel's pages:
`Features/Events/Models/MapPanelPaging.swift`, `Features/Events/Views/MapPanelPagesRow.swift` and
`MapPanelPagesLayout.swift`, `Core/UI/Layout/DragAxis.swift`,
`Features/Events/Implementations/MockEventFixtures+SharedVenue.swift`. For a coach's page that never opens
empty: `Features/Coaches/Interfaces/CoachCache.swift` and `CoachPreloading.swift`,
`Features/Coaches/Implementations/InMemoryCoachCache.swift`, `NoOpCoachCache.swift`, `CoachPreloader.swift` and
`NoOpCoachPreloader.swift`. Tests: `lilyTests/Chat/ConversationListStateTests.swift`,
`lilyTests/Inbox/InboxListStateTests.swift` (two of its cases moved from `InboxViewModelTests.swift`),
`lilyTests/Groups/CandidateListContentTests.swift`, `lilyTests/Events/EventFilterExploreTests.swift`,
`EventFilterLineTests.swift`, `EventListNarrowingTests.swift` and `MapPanelPagingTests.swift`,
`lilyTests/Coaches/CoachCacheTests.swift`, `CoachPreloaderTests.swift` and `CoachFilterLineTests.swift`,
`lilyTests/UI/DragAxisTests.swift`; the UI files `lilyUITests/LilySmokeTests+CreateButton.swift` (2026-12-11), `lilyUITests/LilySmokeTests+Filter.swift`,
`LilySmokeTests+MapPages.swift`, `LilyGroupsTests+HostedIn.swift`, `LilyIPadTests+Map.swift` and
`LilyUITestCase+Map.swift` (`mapPin`, `zoomMapIn` and `selectOnMap`, out of `LilySmokeTests+Map.swift`, where
they were private). Types that joined existing files: `TournamentEmptyState` (`TournamentDetailView.swift`),
`TournamentPreviewRoom` (`TournamentEntriesSegment.swift`), `DeleteAccountViewModel.Stage`. Gone without a
file: `TabBarUnderlay` (`TabBarFade.swift`), the transcript's `olderPageSlot` and `spinner` with
`DesignTokens.Layout.olderPageSlotHeight`, and every `ProgressView`; `FirstPageReveal.showsSpinner` is
`isWaiting`. No file was renamed or deleted. After the second review, later the same day, four more new files:
`Core/UI/Components/LoadPhaseRoom.swift` (the one `LoadPhase`-to-room switch, which `LoaderScreen` and
`TournamentEmptyState` both use),
`Core/Localization/RatingNumber.swift` (so `CoachFilterLine`, a model, no longer asks `RatingStars`, a view),
`Config/AppBranding+LineHolder.swift` and `lilyTests/Coaches/CoachPreloaderInFlightTests.swift`.
