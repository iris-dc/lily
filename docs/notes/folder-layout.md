# Folder layout, in detail

> The full folder tree with a line per file group. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written (superseded, marked 2026-12-26: the tree is kept current, each entry carries the date it changed, and a name that left the code keeps its place with "(removed <date>)"; the dated entries after the tree say what each commit added). It is the README's tree as it stood then, with a line per file group. Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Core at a glance (moved from `AGENTS.md`, 2026-12-26)

What each area of `lily/Core/` holds, as `AGENTS.md` listed it until it came back under its own length rule (review finding LDOC-03); `AGENTS.md` points here, and a helper added to `Core` is added to this list. Look here before writing a helper: the rule is "no duplication".

`Networking` (`APIClient`, `APIRequest`, `URLSessionAPIClient`, `send(_:failingWith:)`, `WriteGate`, `CreateFlow`, `LostRace`, `LostAnswer`), `Auth`, `Realtime`, `Navigation` (`AppNavigation`, `PlaceKeeping`, `AssociatedLink`, `StackPush`, the tab paths, `ShellCommandGate`), `Changes` (`ContentFreshness`, `StoreLoader`, `ChangeTracker`, `ListSnapshotStore`, `AppStays`, `ReadStamp`), `Concurrency` (`SingleFlight`, `Deadline`, `HeadStart`, `SlotGate`, `DetachedWork`, `Sleep`, `MomentaryFlag`), `Localization` (`localized(_:)`, `AppLocale`, `LanguageStore`), `Currency`, `Preferences`, `Location`, `Statistics`, `Push`, `Media` (`RemotePhoto`, `PhotoSpec`, the preparer, uploader, cache and loader of stored photos, `RemotePhotoView`, the crop, library, camera and viewer pages; the camera opens through `CameraScreen` alone, which asks for the person's leave first), `Errors` (`AppError`, `ErrorCenter`, `ErrorMessageMapper` + its per-area files), `Logging`, `Validation` (`CredentialsValidator`, `String.wireLength`, `String.codePointCount`, `String.matchesWhole`, `String.asName` (how every typed name is read), `Collection.first(of:)`, `InstantWindow`), `System` (`Calendar.nextFullHour`, `FileManager.removeItemIfPresent`, `TimeInterval.minute`/`.hour`/`.day`, `RoundedWait`, `ClosedRange.holding`, `CalendarEditing`, `URL.diskPath`, `LRUFiles` and `LRUFileStore` (a cache directory's files, least recently used first out), `Pasteboard`), `Foundation` (`String.trimmed` and `nonBlankTrimmed`, how every typed field is read; `String.unbroken`, a fact kept on one line; `String.sha256Hex`, a name for what must not be written; `String.asFileName`, a name read off the wire as one path component), `UI` (`Components`, `Layout`, `Effects`, `Theme`, `Interfaces`, `Implementations`).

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
                 wireBookingNotices; 2026-12-06 and 2026-12-07) + AppDependencies+Sessions (calendarEditor, the system's
                 calendar editor a session's page presents; makeSessionMessenger and makeSessionPageViewModel(for:)) +
                 AppDependencies+CoachDoors (coachDoorHints and makeCoachDoor, the ways into coaching as the Coaches
                 tab takes them) + AppDependencies+HomeNextSession (makeHomeNextSessionViewModel, Home's card of the
                 next session; all three 2026-12-11) + AppDependencies+ApproveInvite
                 (makeApproveInviteViewModel(for:approval:), the sheet a coach approves a request on) +
                 AppDependencies+CoachShare (coachLinks, coachSharing, makeCoachShareViewModel(for:) and
                 receiveLink(_:), which offers a link the app is opened with to the invite link router and then to
                 the coach links; both 2026-12-11, the coaches round's second phase, with which
                 AppDependencies+Sessions gained makeRoomMessageSender) + AppDependencies+NewTime
                 (makeNewTimeViewModel(for:), the page where a session's new time is picked, with its hand-over
                 and its pop) + AppDependencies+SessionNotes (makeSessionNotesViewModel(for:onWritten:), the sheet
                 a coach writes a session's notes on) + AppDependencies+CoachingPane (the Coaching pane's and the
                 schedule page's models, which moved here, and makeCoachPaneCounts(coaching:)) +
                 AppDependencies+BookingSide (bookingSides, how a booking's row of a conversation places its
                 reader; all four 2026-12-12, the round's third phase, with which bookingWriter became a
                 CoachSideBookingWriter over the writer and CoachDependencies gained coachAnswers; since the
                 round's fourth phase (2026-12-12), session packs: AppDependencies+Packs (PackDependencies, the
                 collaborators of session packs that live for the app's lifetime, held as one value),
                 AppDependencies+PlayerPacks (what the screens of the person who books take from the root for
                 packs) and AppDependencies+PackNotices (where a notice about a pack leads: the pane the pack
                 stands on for its reader); since 2026-12-15/16 AppDependencies+CoachRequest (the hosts of the
                 Coaches tab's two request sheets, where a request that went through leads, and the schedule
                 page's factory); since 2026-12-18 AppDependencies+Places (places, the shell's check around a
                 wait whose answer opens a screen, and its factory); since 2026-12-22 AppDependencies+Photos
                 (PhotoWiring, the bucket and the network or the mock world's bucket in memory; PhotoDependencies,
                 the loader every photo is drawn through and the way a picked one is prepared and sent) and
                 AppDependencies+CoachPhotos (the own-coach store as the writer of a coach's photos, and the model
                 of the page that manages them)); added to this entry 2026-12-26, having been left out of it:
                 ShellCommands (the scene's menu commands, which a hardware keyboard reaches as shortcuts: the tabs
                 and the three creations, through AppNavigation alone; 2026-10-08), AppDependencies+Knobs (the debug
                 launch arguments that only the UI tests set, read into the root with a log line each; 2026-10-16),
                 AppDependencies+Premium (PremiumWiring, the backend with the App Store or both in memory, the
                 caller's Premium built once, the paywall's view model and the mock walk's scene; 2026-12-20)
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
                 group chats' sizes, cap and routes, the invite link's shape (`InviteLinks`: its path and token
                 pattern; since 2026-12-11 its scheme, its host and how long Copy reads "Copied" are `AssociatedLinks`
                 in AppConfig+AssociatedLinks, shared with a coach's share link) and `-open-url`;
                 AppBranding+GroupChats: their copy; AccessibilityIdentifiers+GroupChats: their
                 identifiers; the glyphs joined DesignTokens+Groups; 2026-12-01, links 2026-12-02) / the coaches files
                 (AppConfig+Coaches: the limits, the `coaches` flag, `-mock-coach` and `-mock-review-prompt`, the
                 snapshot names and the routes; AppBranding+Coaches (a booking's status, a review's tags),
                 +CoachScreens (the tab's title, the rating label, Find, the filter, a coach's page), +CoachBooking
                 (the schedule page, the request sheet, My sessions), +Coaching (the become-a-coach flow, the
                 dashboard, the coach's hours and editors) and +CoachReviews (the review sheet and the booking
                 notices); DesignTokens+Coaches; AccessibilityIdentifiers+Coaches; 2026-12-06 and 2026-12-07; since
                 2026-12-11, the coaches round's first phase, three more sets, each a copy, an identifier and a token
                 file: +CoachDoors (Find's card, the Profile row, the flow's intro, last look and end, and the count in
                 a pane's title; with AppConfig+CoachDoors: the `coach-door` snapshot name, the preview coach's id and
                 how long an ask at the door waits), +Session (a session's own page and the next session's card; with
                 AppConfig+Session: the reminder's lead) and +CoachingToday (the Coaching pane read top-down: "To
                 answer", today's line, the tool chips, the week's card); since the round's second phase, the same
                 day, four more such sets: +RequestSent ("Request sent" and "Say hello"), +ApproveInvite (the sheet
                 a coach approves a request on), +BookingUpdates (the chat cards of a session) and +CoachContact (the
                 meeting point and a coach's page passed on; with AppConfig+CoachContact: the meeting point's and
                 the invitation's limits, `CoachLinks` and `QRCodes`), beside AppConfig+CoachInvitation (the route
                 of the coach's usual text); since the round's third phase (2026-12-12) four more: +NewTime (the
                 action, the page where a start is picked and the proposal's card), +SessionNotes (the notes'
                 section and sheet), +SessionProposals (what the lists say of a new time and of notes; a copy, an
                 identifier and a token file each) and +CoachingRecent ("Recent sessions" and the grid's
                 "Proposed time": a copy and an identifier file, with AppConfig+CoachingRecent, the section's
                 batch), beside AppConfig+SessionChanges (the notes' two limits and the five routes of a new
                 time, the notes and a booking's own slots); since the round's fourth phase (2026-12-12)
                 three more, for session packs: +CoachPacks (the coach's side: an offer's packs in its editor
                 and where an offer is listed, the requests and the packs on the Coaching pane; a copy and an
                 identifier file), +PlayerPacks (the booking side: an offer's packs on a coach's page, the
                 sheet that asks for one, "My packs", a session taken from a pack; a copy, an identifier and
                 a token file, with AppConfig+PlayerPacks, the snapshot of the pack requests a caller sent and
                 never saw land) and +PackUpdates (what a conversation and the inbox tell of a pack; a copy
                 and an identifier file), beside AppConfig+Packs (the packs' limits, the 404 of a route the
                 backend does not serve and the packs' routes) and AppConfig+PackNotices (the pack a pack's
                 push is about, in the payload)) /
                 AppBranding+Loading (what VoiceOver reads where content is still awaited), AppBranding+FilterLine
                 (the words of the line that says Explore's filter is on) and AppBranding+LineHolder (the space that
                 keeps one line's height where the words are not known yet; all three 2026-12-10) and one `+Area` file per feature beyond these
                 (`ls lily/Config` is the list; 2026-11-02; since 2026-12-13 also AppConfig+CoachArea (how coarse a
                 venue-less coach's spot and distance are) and +SessionCards (the folded sections' batch),
                 AppBranding+Fold and +SessionCards, DesignTokens+ActiveFilter, +SessionCards (the card controls'
                 gaps, the status mark, the settle), +Sharing (the bar's share anchor) and +TypeBubbles (the type
                 bubbles' sizes and the "any" glyph, out of +Interests and +Create), AccessibilityIdentifiers+FoldedTypes
                 and +SessionCards; AppBranding+FilterLine now holds the words of the filter's section; since
                 2026-12-14 also AppBranding+PlaceRow, the title of a pick-on-map row whose spot was set on the map; since
                 2026-12-22 also AppConfig+Media (how a photo is encoded before it leaves the device and how the
                 device keeps what it has shown), AppBranding+Photos, DesignTokens+Photos and
                 AccessibilityIdentifiers+Photos) extension files so SwiftLint's type_body_length never trips on the four main types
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
                 and the lists that are no tab's), AppStays (how many times the app has gone to the background,
                 counted at the root view by countsStays; what a screen read in an earlier stay is read again
                 before a word is written on it; 2026-12-18)
    Concurrency/ Sleep (the injectable pause timers and debounces wait on; systemSleep is Task.sleep), SingleFlight (one run of a
                 load at a time in a task of its own; callers made while it runs join it; the per-user stores' load), DetachedWork (work off the main
                 actor that dies with its caller: the media preparers' one hop), SlotGate (at most N at once, the rest in order, a
                 cancelled waiter handing its slot on: the upload cap and, one at a time, the profile's interests writes; 2026-12-01), Deadline (two unstructured tasks, the first outcome wins, the loser
                 cancelled but not awaited: the sign-out's caps on the device removal and the statistics flush, and the interests check a registration on the landing waits for; 2026-12-01), HeadStart (work given
                 a head start of at most a timeout before the next step runs, and left to finish: Explore's lists and the position lookup),
                 MomentaryFlag (a flag that stands for a moment and comes down by itself, a later raise starting the
                 moment again: "Copied" on a sheet that hands a link out; 2026-12-11)
    Foundation/  String+Trimming (trimmed and nonBlankTrimmed, how every typed field is read), String+Breaks
                 (breakingAnywhere, how a long token is shown so it wraps anywhere; 2026-12-02), String+Unbroken
                 (unbroken, how a fact that must keep to one line is shown: every space a no-break one;
                 2026-12-12), String+Word (words, a line's runs of letters and digits; 2026-12-18)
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
                 the review of a session together; a SessionObserver, reset on sign-out) + AppNavigation+Coaches (since
                 2026-12-11 the Coaches stack's methods live here: popCoachesToRoot, pushOnCoaches(_:), showCoaches(_:)
                 and showCoaches(_:pushing:), the landing with one page over the pane, recorded as coachesLanded and
                 told to the stack's pages as coachesPagePath; letTabBarMinimize) + AppNavigation+CoachWizard (the
                 become-a-coach flow asked for from outside its tab: requestCoachWizard, requestCoachWizardFromProfile,
                 takeCoachWizard over pendingCoachWizard; 2026-12-11) + AppNavigation+CoachesPop (popCoaches(from:):
                 the page on top of the Coaches stack taken off it, only while the path is still the one it
                 stood on top of; 2026-12-12) + AppNavigation+Premium (the Premium offer as the shell's one cover,
                 asked for from Home's card, a member's mark or Profile's card; 2026-12-20, added to this entry
                 2026-12-26), InviteLinkRouter (the group chat invite link the
                 app was opened with, kept behind the sign-in until its join sheet is done; 2026-12-02), AssociatedLink
                 (what makes a URL one of the app's own links and how one is spelled, shared by the invite link and
                 a coach's share link; 2026-12-11; a link is written on iskra.red and taken on that host and on
                 api.iskra.red since 2026-12-13); since 2026-12-18 Interfaces/PlaceKeeping (StandingPlace, and
                 the check around a wait whose answer opens a screen or keeps a room: the caller who asked,
                 their session and the place they asked from), Implementations/ShellPlaceKeeper (that check
                 over the identity and AppNavigation) and NoPlace (what a screen built without a check gets:
                 it opens nothing and says so in the log), and AppNavigation+Place (shownPath, showsCoachesRoot
                 and showCoachesRootUnlessShown)
    System/      Interfaces (Pasteboard; CalendarEditing, the system's calendar editor behind a seam, 2026-12-11),
                 Implementations (SystemPasteboard over UIPasteboard, so copying is testable; SystemCalendarEditor over
                 EventKitUI's EKEventEditViewController, which needs no calendar permission, 2026-12-11), Models
                 (CalendarDraft, what that editor is filled in with for a new event; 2026-12-11); beside the folders
                 FileManager+RemoveIfPresent (remove when
                 there, nothing when not, throw when refused); Calendar+NextFullHour (the forms' proposed start, a date on the hour kept);
                 ClosedRange+Holding (a range widened to a value: what a picker is given, so its row shows the
                 time the draft holds; 2026-12-24);
                 TimeInterval+Units (the minute, the hour and the day a fixture or config date is built from);
                 LRUFiles (the file work of a cache directory whose least recently used files go first: write, copy,
                 touch, list and evict, free of any actor; out of the chat's DiskAttachmentCache and shared with the
                 photo cache; 2026-12-22)
    Push/        Models (PushEnvironment, DeviceRegistration + payload and removal, LastDeviceRegistration, PushAuthorization,
                 PushPayload + PushTap (what a tapped notification opens: a game, or a tournament's match; since 2026-12-07 also a booking's pane on the Coaches tab), NotificationKind (the pushes Settings offers a switch for; the two booking kinds since 2026-12-07)), Interfaces (PushRegistrar, DeviceRepository, PushOptIn), Implementations (SystemPushRegistrar over
                 UNUserNotificationCenter and the relay, MockPushRegistrar, RemoteDeviceRepository, MockDeviceRepository,
                 PushEventRelay, NoPushOptIn), PushCoordinator (registration sync, the permission ask, the tapped reminder)
    Errors/      AppError, ErrorMessageMapper (single copy source; the groups, chat, moderation, people, tournament, poll,
                 account-deletion and group chat copy in ErrorMessageMapper+Groups / +Chat / +Events / +People / +Tournaments / +Polls /
                 +Profile / +GroupChats (2026-12-01) / +Coaches (2026-12-06) / +Photos (2026-12-22) / +Premium
                 (2026-12-20, added to this entry 2026-12-26)), PremiumFailure (what can go wrong with Premium,
                 AppError.premium; 2026-12-20), AppError+Wrapping (wrapping(_:) and isCancellation(_:), out of
                 AppError at its size limit; 2026-12-20), PhotoFailure
                 (a photo's eight failures, the payload of AppError.photo; 2026-12-22), ErrorCenter (drives the popup)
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
                 TRY_AGAIN repeat, the unknown-outcome lookup and ownership check, the update after a reused id),
                 APIClient+Failing (send(_:failingWith:) and sendIfServed, the two sends that map failures, out of
                 APIFailureMapping; 2026-12-22), PresignedPut (one PUT of a file to a presigned target with exactly
                 the headers it names, and the upload session; out of the chat's URLSessionAttachmentUploader and
                 shared with photos; 2026-12-22), Models/UploadTarget (the target of a presigned PUT, out of the
                 chat's UploadTicket; 2026-12-22)
    Media/       Photos, for every feature that shows or takes one (2026-12-22): Models (RemotePhoto: a stored photo's
                 two addresses; PhotoSpec: the sides and byte caps of a profile photo and of a coach's photo;
                 PhotoUpload: PreparedPhoto, PhotoUploadRequest, PhotoUploadTicket, PhotoUploadRef; CropFrame: a
                 picture framed behind a square opening, pure; PhotoZoom: a photo magnified and moved on its
                 full-screen page, pure, the follow-up of 2026-12-22), Interfaces (PhotoPreparing, PhotoUploading,
                 PhotoFetching, PhotoCache, PhotoLoading), Implementations (ImagePhotoPreparer + PhotoEncoding: a
                 picked picture sized, cut and encoded as two JPEG files off the main actor; URLSessionPhotoUploader:
                 the small copy and the photo PUT to their presigned targets; URLSessionPhotoFetcher: a session
                 without cookies or a URL cache; DiskPhotoCache: bytes under Caches/Photos by the hash of their
                 address, least recently used first out, kept across sessions; CachedPhotoLoader: decoded pictures
                 in memory, one download per address; MockPhotoStore + MockPhotoFetcher + MockPhotoUploader: the
                 mock world's bucket; MockPhotoArt: its drawn portraits and court scenes), Services (ImageFile: the
                 one decode of a picture for a view, capped at the header and downsampled to the side the view
                 needs, and the one ImageIO recipe the upload side shares, moved from Features/Chat/Services;
                 PhotoSender: the ticket and the upload as one step), Views (RemotePhotoView + PhotoDecodeSide +
                 the photoLoader environment value: a stored photo drawn through the loader, faded in;
                 PhotoLibraryPage: the system's library as a pushed page; CameraPage over CameraPicker, moved from
                 Features/Chat/Views: the camera as a pushed page; PhotoCropScreen + PhotoCropView: a picked picture
                 framed behind a round opening; PhotoViewer: photos full screen, one to a page; PhotoViewerPage:
                 one of its pages, the photo pinched larger and carried about, the follow-up of 2026-12-22)
    Statistics/  Models (Interaction, InteractionKind, FilterSummary, InteractionBatch, InteractionReceipt), the
                 InteractionRecorder interface, RemoteInteractionRecorder (batching) and NoOpInteractionRecorder (mock runs)
    Location/    Coordinate model (+ CoreLocation bridge), LocationFix, PlaceSuggestion (a geocoder offer, 2026-11-06),
                 PlaceMatchPolicy (which geocoded match may stand for a typed place; 2026-11-06; removed
                 2026-12-26 with the forward lookup),
                 interfaces (LocationService, LocationUpdateSource,
                 GeocodingService (a typed place to a spot and back, 2026-11-05: CoreLocationGeocoder over MapKit's requests,
                 MockGeocodingService deterministic around the fixtures)),
                 implementations (CoreLocation update source and service, caching decorator, mock)
    Validation/  CredentialsValidator (mirroring the backend's @Email: no inner whitespace, one @, a 64-unit local part), String+WireLength
                 (UTF-16 length, as the backend counts text), Collection+FirstOf (the one first-present-issue rule of the forms),
                 String+CodePoints (codePointCount and prefix(codePoints:), the backend's measure of a display name; 2026-10-31),
                 String+WholeMatch (matchesWhole(_:), a pattern that must cover the whole text: an invite link's
                 token, a coach link's id; 2026-12-11)
    UI/          Theme (fonts, aurora role-to-color mapping, LilyTheme.glass, the app's one plain glass; 2026-12-03; a GlassSurface since 2026-12-04, the system's glass over a dark underlay, beside tintedGlass for glass that carries a colour), Effects (aurora geometry, roles, film grain: pure, testable math; since 2026-12-22 two role layouts, AuroraLayout: the landing's and the content screens' one glow from the top;
                 LaunchAnimations, UIKit's animations off until the shell's first frame so the tab bar's pill is placed, not slid;
                 TouchDownGesture, a finger on a view heard as it lands and as it leaves, over TouchDownRecognizer, which
                 never recognises: what dims a lilyTextButton at once; 2026-12-04, round 4; BottomEdgeFade, the mask
                 that fades a scrolling list out into the bar pinned under it, moved here from the interests page for
                 the wizard scaffold's fadesIntoBar and the review sheet; 2026-12-07),
                 Components (aurora background, content-screen scaffold, glass cards, button modifiers, picker modifiers (lilyMenuPicker; 2026-11-02), FadingPresence (a presence fade; 2026-11-02), provider buttons, error popup,
                 ScreenTitle + ScreenSubtitle, AvatarCircle (a person's photo over the initials since 2026-12-22, as in AvatarStack and PeopleSummaryRow), ProgressLine (how far an upload has come, as a line that fills; 2026-12-22), PressFeedbackButtonStyle (the dim-and-shrink press of a card or a bubble; 2026-12-02), HoneycombLayout (equal circles packed like a honeycomb; 2026-12-02), PasswordField (a password field: one secure field and an eye that draws what was typed over its dots; 2026-12-03), CodeBoxesField (a one-time code as glass boxes over one transparent field, its caret held at the end; 2026-12-03; with CodeDigits, the code's digits rule, since 2026-12-04), GlassModifiers (lilyGlass(_:in:) and glassUnderlay(_:in:): a surface's glass over its dark underlay; 2026-12-04), SportFill (the sport marks' maroon-to-accent fill and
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
                 TileGrid on a regular width), CardHeader (the chips-and-time header of the event and tournament cards), OwnerTitleBlock (removed 2026-11-27, the detail redesign)
                 (title, host or organiser line and group line of the two details), ChevronLink (secondary label + .caption2 chevron, the linked line OwnerTitleBlock (removed 2026-11-27) and HostedInLine draw; 2026-11-01), ValidationHint (accent glyph hidden from accessibility + secondary words, the form footers' hints; 2026-11-01), ListSegment (a list segment's loading / empty / failed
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
                 line that names the criteria, with Reset; all five 2026-12-10; FilterLineBar deleted 2026-12-13 for
                 ActiveFilterSection, the small glass section that says a filter is on: its words open the filter, Reset
                 is a button of its own), LinkShareCard (a link to hand out:
                 the link in full, a line about it, Share and Copy; with LinkShareLabels and LinkShareIdentifiers) and
                 QRCodeView (with QRCodeImage: a QR code made on the device, on a light tile of its own; both
                 2026-12-11), ShowMoreControls ("Show more" and "Show less" under a folded section, over
                 Layout's ListFold, how much of a long list such a section shows; both 2026-12-12; ListFold can start
                 closed since 2026-12-13), and since 2026-12-13: OpenableCard (a card that is one button and carries
                 controls of its own over it, with CardControlsRoom), CardButtonStyle (lilyCardButton(_:) and
                 lilyCardIconButton(), the one family of buttons on a card, with a tap room that takes no layout
                 room), CardButtonsRow (a card's buttons side by side while they fit), StatementCard (a mark, a title and a line on a
                 card: the coach flow's first page and what Premium adds, 2026-12-20), OutlinedMark
                 (lilyOutlinedMark(), a status as a hairline outline that can wrap) and LineCapsule (the outline
                 both draw: a capsule round one line, one line's rounding round more; 2026-12-14, since when a
                 card's quiet controls are a plain fill inside that outline, never glass), FoldHeading (the heading a
                 section folds down to), ShareButton (a button that asks the app's presenter for the system's
                 share, and the \.sharePresenter environment key) and ShareAnchorMark (shareAnchor(_:) and
                 barShareAnchor(_:), where the sheet points on a regular width), TypeBubble (one choice of a type
                 picker; was Features/Interests/Views/InterestBubble), TypeBubblePicker (the app's one type picker:
                 a honeycomb of bubbles with an optional "any" entry and search, chips at the accessibility sizes;
                 with TypePickerSize, TypeSearch and TypeFold), TypeSelection (what each kind of choice draws
                 chosen) and FoldedTypePicker (the picker among a form's fields, folded to the head of the list
                 and the choice), ...), Interfaces
                 (DraftSubmitting: what DraftSheet (through DraftScreen since 2026-12-03) reads from a form's view model;
                 PresentationProbing: whether anything is presented over the app's root, for whoever must not present
                 on top of it; 2026-12-07; SharePresenting with ShareRequest and ShareAnchor, and ShareStage, what the
                 system's share sheet goes up on; 2026-12-13), Implementations (SharePresenter, which logs an ask and a
                 sheet the system did not take, over WindowShareStage, the sheet presented from the top of what the
                 window presents, behind any presentation in flight; 2026-12-13), Layout (LayoutMode, MotionPreference (full or reduced, resolved once from Reduce Motion and read as `\.motion`; 2026-11-01), ReadableColumn, AdaptiveCardGrid,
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
                 its pull; all three 2026-12-10) and CardsSettle (cardsSettle(on:): a card leaves a column while the
                 ones under it close the gap; 2026-12-13); HoneycombArrangement places a short row centred or leading
                 (ShortRow) since 2026-12-13; since 2026-12-14 FootHold (with HeldFootLayout: a column that grows
                 shorter keeps the height that keeps its scrolling page where it is, which cardsSettle(on:) lays its
                 column out through; since 2026-12-15 with HeldFoot and FootReleases, and the kept height is given
                 up along the settle, so a page never rests on empty room; since 2026-12-15, the improvements
                 round, FrameAfter beside it: a piece of work run in the next frame the screen draws, and
                 nextFrame(), that frame awaited), DropdownPanelRoom (how tall a dropdown panel may stand above the tab bar) and
                 PresentedFromToolbar (presentedFromToolbar(), the image scale reset for what a bar's button presents))
  Features/
    Landing/     First screen: the intro pager (IntroPager, IntroSlideView, IntroPageIndicator, IntroScreenFrame, IntroScreens),
                 the slides and their content (Models/IntroSlide, IntroContent, IntroFixtures, TapPulseCurve), LandingViewModel and the two
                 buttons (Models + Views + ViewModels)
    SignIn/      Sign-in sheet with provider buttons and the email form with the sign-up agreement footnote (Views + ViewModels;
                 + Models since 2026-12-05);
                 since 2026-12-03 SignInSheet (the stack, Close and the detents) over SignInOptionsScreen (the title and the provider
                 buttons as a page, which the guest's profile pushes too), and EmailSignInView (+ Agreement: the footnote, whose links
                 push the legal documents over the form; + Fields since 2026-12-23: the code's boxes, the email and the password,
                 drawn by what a step holds, the password reset's steps among them); Models/SignInFormFit (what the email form needs of the
                 resting sheet: its column's height and the insets around a page, and the height at which the
                 sheet shows the whole column; 2026-12-05)
    Shell/       MainTabView (TabView(selection:) over AppTab: Home, Explore, Coaches (since 2026-12-06), Chats; the unread badge on Chats; mounts the profile
                 sheet above the per-tab language identity; 2026-11-07), TabBarBareCircle (keeps the minimized circle's mirrored glyph plain, so the count fades with the menu; 2026-11-22), ProfileCornerButton (the
                 top-left corner control on every tab root — initials or the person glyph, under the caller's photo since 2026-12-22 — opening the profile sheet; 2026-11-07), HomeTab (the
                 Home stack), HomeView (hosts the create button's wizard through the shared presenter), HomeOverview (the segmented
                 Events | Tournaments | Groups panes, one at a time, with the per-segment create button; 2026-11-14), HomeNextSession
                 (the caller's next session with a coach under the create button on every segment, over the Coaches
                 feature's NextSessionCard and HomeNextSessionViewModel; 2026-12-11), HomeContent
                 (guest prompt or overview, shared with Chats), GuestSignInPrompt, ExploreTab (Explore with the groups and tournaments carousels), ChatTab (the Chats stack);
                 Models (HomeSegment: the segmented Home's panes with their flags, copy and wizard seeds (2026-11-14; the pane states ride
                 the shared ListState in Core/Changes); CreateIntent, the keyboard shortcuts' request), Services (ShellSync: the restore (the tab follows through the session observers)
                 and opens a pending notification tap, and the per-user run: account, realtime, Mine, inbox, block list, push, in order,
                 with Explore's lists loading alongside; since 2026-12-06 the caller's bookings and own coach after
                 the block list, ShellSync.Coaching; ShellLists: the Home and Explore list view models the root owns for the app's
                 lifetime, each seeded from its snapshot, and since 2026-12-06 Find's coaches, loaded when the tab
                 first shows (since 2026-12-08 while Find is the pane on screen)); the Coaches tab's own views are in
                 Features/Coaches; since 2026-12-18 Services/HomeLoads (Home's reads, asked on every occasion Home
                 has: one flight per occasion in a task of their own, the position read outside the flight);
                 Services/TabBadgeRenderer (draws the Chats tab's unread count over the glyph by hand, since the
                 iOS 26 bar moves no badge of its own; 2026-11-12, added to this entry 2026-12-26)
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
                 bare card list), list screen, map, detail with the host's Edit button, EventActionRow (removed 2026-11-27, the detail redesign: the actions are the pinned DetailActionBar's) + EventLoaderView (the in-body chat and invite row, and the loader behind a pushed EventDestination; 2026-11-15), ParticipantRow, preview card (removed 2026-12-04), MapTapGesture (the map's own tap, heard as the finger lifts; 2026-12-04; over MapTapRecognizer in the same file since later that day: one finger that travels no further than the tap's slop), EventMapCardList (the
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
                 Maps, shared by the map's panel and EventLocationMap, 2026-12-04); since 2026-12-13 Models also holds
                 ExploreListTop (where the list's part starts and what stood on screen when that was measured, so the
                 move the filter's section makes is animated and every other cuts), and the list and the map draw
                 Core's ActiveFilterSection where FilterLineBar stood; since 2026-12-18 Models/MapPanelSelection
                 (which member of a spot the map's panel shows, kept by its id, so the page stays the same game
                 when the spot's list changes under it)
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
                 leading edge as before; the become-a-coach flow in Features/Coaches is the second user; since
                 2026-12-13 WizardTypePicker is Core's TypeBubblePicker with a search (the two-column type cards are
                 gone), the three type pages fade into the bar, and PlaceMapRowLabel can name its spot under the title;
                 since 2026-12-14 the row's words are a value in Models, PlaceMapRowText ("Spot set on the map"
                 once a named spot was set there)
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
                 card the Language and Currency rows share)) (updated 2026-11-07); since 2026-12-13, for the finished
                 coach sessions on Activity: Interfaces/SessionHistoryReading, Implementations/SessionHistoryReader (the
                 sessions taken off the bookings store, the ones given read with each load, a row's way to the session's
                 page), Models/ActivitySession (one finished session and the side the caller was on) and
                 Views/ActivitySessionsSection (with ActivitySessionRow); since 2026-12-22, for the caller's photo:
                 State/ProfileStore+Photo (the ticket and the two writes of the photo, settled like every write of
                 the profile), ViewModels/ProfilePhotoModel (the pick, the framed upload with its share, the
                 removal), Views/ProfilePhotoButton (the profile's circle with its camera mark) and
                 Views/ProfilePhotoScreen (the photo's own page, and the pages it opens on the sheet's stack), with
                 ProfilePhotoStep in Models/ProfileDestinations and the avatar routes on ProfileRepository
    Interests/   The sports a user says they are into, kept in the profile and written through ProfileStore (2026-12-01):
                 State (InterestsPrompt: whether the page is due, once, for an account that registers on this device and has no interests
                 (never one that existed and signs in; 2026-12-02), and only while the shell is not in use: after the registration
                 on the landing, held while the profile is read, or on the first frame of a later launch on what the device kept), ViewModels (InterestsViewModel: the ticked sports, Save for a changed choice,
                 Continue for a non-empty one, Skip closing at once and storing the answer none), Views (InterestsPicker
                 (the one picker the page and the editor share: a honeycomb of InterestBubbles, chips at the accessibility text sizes; 2026-12-02; a thin caller of Core's TypeBubblePicker since 2026-12-13, when InterestBubble.swift was deleted for Core/UI/Components/TypeBubble), InterestsOnboardingScreen (the page the root draws over
                 the shell), InterestsSheet (the editor Profile opens; InterestsScreen, a page pushed from the card, since 2026-12-03), InterestsRow (the card on Profile))
    Feedback/    The contact form: Models (FeedbackKind, FeedbackDraft with its issues and the one payload builder,
                 FeedbackEnvironment: app version, OS version, device model, language), FeedbackRepository interface, remote
                 (POST /api/feedback) and mock implementations, FeedbackViewModel, Views (FeedbackRow on Settings and the guest profile, FeedbackSheet (FeedbackScreen, a page pushed from Settings, since 2026-12-03))
    Premium/     The subscription and its offer (2026-12-19; the screens later the same day): Models (PremiumState, with the member
                 number and the trial, and PremiumSource from the backend, PremiumClaim,
                 PremiumPlan with its period, trial and saving, PremiumReceipt and PremiumPurchaseOutcome, AccountToken: the UUID a
                 purchase is made under, MockPremiumTransaction: what the mock store signs, MemberMarkDoor: whether a
                 member's chip on a profile leads whoever looks at it to the offer (2026-12-20, added to this entry
                 2026-12-26), PremiumOffer: where an offer was asked
                 from, with PremiumHomeCard and PremiumMomentsRecord: Home's card and what it remembers, PremiumAdvantage: what
                 Premium adds, the one list the offer shows (2026-12-20, in place of the story's pages), PaywallCopy: a plan's
                 words on the offer), Interfaces (PremiumRepository: the backend;
                 PremiumPurchasing: the store; PremiumSettling: what the shell asks; GameJoinNoting: a landed join, told by the event
                 detail; WelcomeOffering: whether the welcome offer covers the shell's entry), Implementations (RemotePremiumRepository,
                 StoreKitPremiumPurchaser over StoreKit 2, and the mock pair: MockPremiumPurchaser, the store in
                 memory, and MockPremiumRepository, the backend's Premium in memory with Laurel's rules), State (PremiumStore: the backend's answer, buy, restore,
                 listen, settle, manage; PremiumWelcome: the offer made once to an account that registered on this device, after the
                 interests page; PremiumMoments: Home's card, an ended subscription once and a milestone of joined games), ViewModels
                 (PaywallViewModel: the advantages where the offer explains Premium, the plans read from the store, the purchase
                 and the restore, the welcome), Views
                 (PaywallScreen, the offer full screen, with PaywallAdvantagesView (PaywallStoryView until 2026-12-20),
                 PaywallPlansView and PaywallWelcomeView; PremiumProfileCard
                 on Profile; PremiumHomeCardView on Home; PremiumMark with PremiumChip and premiumRing, the subscriber's mark;
                 MemberMarkSheet behind another member's chip, with MemberMarkEnvironment; DeletionPremiumNote on the delete-account page)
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
                 GroupDetailView with GroupHeader (removed 2026-11-27, the detail redesign), HostedInLine (the "Hosted in" line of the event and tournament title blocks),
                 GroupActionRow (removed 2026-11-27: the pinned DetailActionBar), GroupDetailMenu, GroupEventsSegment, MembersList, MemberRow, GroupLoaderView, the Edit sheet (creating walks the
                 wizard since slice 3, 2026-11-11, presented by GroupDetailView+Create: a cover on compact, a form sheet otherwise;
                 a thin wrapper over GroupDraftSheet over the shared DraftSheet around GroupDraftForm, whose permissions
                 section content is the standalone GroupPermissionToggles (2026-11-10; the visibility section and
                 GroupVisibilityChoice deleted 2026-11-11 — the wizard's cards own the create pick), InvitePeopleSheet over
                 InviteCandidateRow and CandidateListView (the search field and the list's states, shared with a group chat's
                 people picker; 2026-12-01), ReportSheet (a reason, a comment, Send, thanks; a group, a tournament, a person, a review or a photo, never a message), GroupDestinations);
                 GroupDraftForm's type is Core's FoldedTypePicker since 2026-12-13
    Chat/        Interfaces (ChatRepository, ChatHistoryCache, AttachmentUploader, AttachmentCache, MediaPreparer, GalleryItem, FrameClock), Models (ChatMessage,
                 MessageKind (text, event_created, the four tournament notes; an unknown kind decodes as `unknown(name)` and the
                 transcript hides it), MessagePage/SentMessage/ReadMarker/ClearedHistory, MessageDraft, PendingMessage, ReplyQuote (the quote a
                 reply carries), MessageArrivalCurve + TranscriptArrivals (a row's arrival from a clock, and which rows arrived) + RowClock
                 (the clock one row is drawn from: its own arrival and the time it gives up to the row arriving after it; 2026-12-02),
                 TranscriptScrollPolicy + Snapshot (the transcript's scroll rules; one geometry report as they read it, in its own file
                 since 2026-12-02), ComposerSlack (the room the bottom gave back under a row still growing in, going on that
                 row's clock; 2026-12-02), AttachmentKind (image, video, file, or an unknown kind drawn as a file), Attachment + AttachmentVariant (a stored attachment and its presigned links), AttachmentDraft
                 (an item on its way: preparing / uploading / uploaded / failed), MediaSource (what a picker handed over), PickedMovie
                 (a video from the Photos picker as a file), UploadTicket + UploadRequestPayload + AttachmentRef + AttachmentLink (UploadTarget moved to Core/Networking/Models on 2026-12-22; the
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
                 (+ Attachments + Polls) + MockChatFixtures (+ Polls + Events, the sunset event room's thread, + Tournament, the table-tennis thread; 2026-11-15; + GroupChats, the fixture group chat's thread; 2026-12-01), InMemoryChatHistoryCache, URLSessionAttachmentUploader (over Core/Networking's PresignedPut since 2026-12-22), DiskAttachmentCache (+ AttachmentCacheFiles, the clearing, since 2026-12-22, when the byte-moving steps became Core/System's LRUFiles; until then the
                 byte-moving steps off the main actor), DeviceMediaPreparer over ImagePreparer (+ ImageEncoding), VideoPreparer (+ VideoEncoding)
                 and FilePreparer (+ FileCopying), all off the main actor through DetachedWork, MockMediaPreparer (the picker stand-in), MockAttachmentStore + MockAttachmentURLProtocol,
                 MockAttachmentUploader, DisplayLinkFrameClock: the FrameClock on Core Animation's display link), Services (ChatCatchUp: the REST catch-up shared by the chat and the realtime controller;
                 ChatHistoryClearer: the per-side clear; AttachmentLoader (+ Files): cache first, else one download with the link refreshed
                 and its progress reported, and the named preview file QuickLook and the player read; ReadMarkerFlusher: the read marker's
                 timing; ImageFile (moved to Core/Media/Services on 2026-12-22): the one decode of a picture file for a view, capped at the header and downsampled to the side the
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
                 (which presents CameraPicker, in Core/Media/Views since 2026-12-22), AttachmentStrip (the picked items above the field), AttachmentGallery + DraftGallery + GalleryGrid,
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
                 BookingRequestCard (the row drawn as a card that opens its Coaches pane; since 2026-12-11 the
                 session's own page over that pane), Implementations
                 MockChatRepository+Bookings (the mock's request rows, one per booking between the two). Since
                 2026-12-11 (the coaches round's second phase) what became of a session is a row too, and a screen
                 that is not the chat can send: Models BookingEvent (what a `booking_update` row says happened;
                 MessageKind gained the kind and isBookingNote, BookingRef the event, the place, the meeting point
                 and the side that cancelled), BookingRef+Update (what an update's card says and offers, its
                 calendar draft), ChatMessage+BookingSide (which side posted a booking's row and which side a reader
                 is on) and MessageSendOutcome; Interfaces RoomMessageSending over Services RoomMessageSender (a
                 send into a room by the chat's rules, with no transcript on screen); Services MessageLinkOpener
                 takes a coach's share link too; Views BookingRowView (a booking's row: the request's card, an
                 update's card or the plain line, and the row's calendar sheet), BookingUpdateCard (with
                 BookingUpdateControls: Directions and Calendar) and BookingCardSurface (the surface both cards
                 stand on, with BookingCardHead and BookingCardSentence); MockChatRepository+Bookings adds the
                 rows of every booking between the two as it stands, the coach's invitation among them. Since
                 2026-12-12 (the round's third phase) a new time proposed, accepted, declined or taken back and
                 the coach's notes are rows too: BookingEvent gained the five, BookingRef the proposed time;
                 Services BookingSideReader (which side of a booking the caller reads a row from, where the row
                 does not say); Implementations MockBookingRows (the rows a booking has earned, with
                 MockBookingPosting). Since the round's fourth phase (2026-12-12) what became of a pack of
                 sessions is a row too, of the kind pack_update (MessageKind.packUpdate): Models PackRef (the
                 pack such a row carries), PackEvent (what became of it, a name kept as it came) and
                 PackRef+Update (what the row's card says, read from the row alone); Views PackRowView (a
                 pack's row in the conversation of the two) and PackUpdateCard (the card, on the booking
                 cards' surface); Implementations MockPackRows (the rows a pack has earned as it stands, read
                 off the mock's packs)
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
                 InviteLinkPresenter (the root's onOpenURL and its two sheets)); since 2026-12-11 the link's
                 ground, its "Copied" moment and its card are shared with a coach's share link (Core's
                 AssociatedLink, MomentaryFlag and LinkShareCard, String.matchesWhole), and InviteLinkPresenter
                 hands every link to AppDependencies.receiveLink(_:) and hands down what makes a coach's share sheet;
                 since 2026-12-13 the link is written on iskra.red (GroupChatInviteLink.handedOut re-spells what the
                 backend answers on api.iskra.red) and the sheet's Share is Core's ShareButton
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
                 GroupTournamentsSegment, TournamentDetailView with TournamentHeader (removed 2026-11-27, the detail redesign) + TournamentFacts, TournamentActionRow (2026-11-15; removed 2026-11-27: the pinned DetailActionBar),
                 TournamentEntriesSegment + EntryRow + TournamentSegmentSlot + TournamentPreviewRoom (the room kept under an opener's copy, or Try again; 2026-12-10; TournamentEmptyState, what a screen with no tournament to draw says, is in TournamentDetailView's file), TournamentResultsSegment over BracketView, StandingsTable and MatchList (all drawing MatchCell), MatchSheet
                 + MatchScheduleView (the organiser's time and place), TournamentParticipationControl (removed 2026-11-27: the pinned bar and TournamentMenu) + TournamentMenu, TeamNameSheet,
                 the Edit sheet over TournamentDraftSheet and TournamentDraftForm (+ Schedule; creating walks the wizard since
                 slice 3, 2026-11-11), whose sections recompose
                 the standalone TournamentScheduleFields and TournamentEntriesFields (2026-11-10; the create-only
                 TournamentBasicsControls and TournamentWhoMayJoinControls deleted 2026-11-11 — the group row is the
                 shared HostingGroupRow, read-only on an edit))
    Coaches/     Coaches, the sessions booked with them and their reviews (the coaches plan's slices Y1 to Y6,
                 2026-12-06 and 2026-12-07, and since 2026-12-11 the first phase of the second round: the ways into
                 coaching, a session's own page, the Coaching pane read top-down; the why is in coaches.md): Models
                 (Coach with CoachOffer and CoachRating;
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
                 Coaching; since 2026-12-11 a pane's title with the number that waits on it); CoachFilter with PersistedCoachFilter (Find's filter and what is kept of it) and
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
                 issue, its chrome copy); since 2026-12-11 (the coaches round's first phase): the doors
                 (CoachDoorPlacement, how Find offers the way into coaching: hidden, the card, the quiet row;
                 CoachProfileRow, the Profile sheet's row, with CoachProfileStore.profileRow; CoachesSheet, what the
                 tab presents: the flow or the sign-in), the flow's new pages (CoachIntroStatement, the four
                 statements of its first page; CoachDraft+Preview, the coach a draft would make, for the last look;
                 CoachWizardExit, how a new coach leaves the end), a session's page (SessionDestination, the page
                 pushed by value; SessionAction with SessionCancel and SessionConfirmation, what the page offers and
                 asks; SessionTimeline with SessionStep, "Where it stands"; SessionCounterpart, the other person
                 of a booking; SessionCalendarDraft, the session as a CalendarDraft) and the Coaching pane
                 (CoachingTodayRow, a session on today's line; CoachingWeekLine, the week in one line)),
                 Interfaces (CoachRepository, MyCoachRepository, BookingRepository;
                 BookingsStore and CoachProfileStore, what a screen reads of the two stores; BookingWriting;
                 CoachFilterStore; BookingNoticeOpening; since 2026-12-10 CoachCache, the coaches read this
                 session kept for a page's first frame, and CoachPreloading, their fetch-ahead; since 2026-12-11
                 CoachDoorHints, what the device remembers of a caller's answer to Find's card, and SessionMessaging,
                 the conversation a session's card or page offers), Implementations (RemoteCoachRepository,
                 RemoteMyCoachRepository, RemoteBookingRepository; MockCoachRepository + MyCoach + Bookings, one world
                 behind the three boundaries; MockCoachFixtures + Bookings + Reviews, the plan's six coaches and the
                 caller's bookings relative to now; BookingWriter, the booking writes over CreateFlow, WriteGate and
                 LostAnswer; UserDefaultsCoachFilterStore and NoOpCoachFilterStore; since 2026-12-10
                 InMemoryCoachCache (bounded, cleared with the session) and NoOpCoachCache, CoachPreloader (the
                 coaches My sessions' cards open, fetched ahead) and NoOpCoachPreloader; since 2026-12-11
                 SnapshotCoachDoorHints, the door hints kept with the session's snapshots), Services (BookingNoticeOpener,
                 where an inbox card, a tapped notification and a conversation's card about a booking land: since
                 2026-12-11 on the session's own page over the pane; SessionMessenger, SessionMessaging over the
                 conversation starter, 2026-12-11), State
                 (MyBookingsStore, the one source of the caller's bookings as the person who booked; MyCoachStore,
                 the one source of the caller's own coach, with its snapshot and its writes; ReviewPrompt, the one
                 presentation of the review sheet and the prompt that raises it; CoachDoor, the ways into coaching
                 on the Coaches root, what an ask at one comes to and the ask kept through a sign-in, 2026-12-11),
                 ViewModels (CoachListViewModel +
                 Filter, Find's app-lifetime list; CoachPageViewModel; CoachReviewsViewModel; CoachScheduleViewModel
                 (the offer and week on screen, the starts kept per offer and week, the choice) + Request (the
                 request for the chosen start, and what the pinned bar and the sheet read of it);
                 MySessionsViewModel (the bookings store as an agenda, the cancel; since 2026-12-11 where its cards
                 lead: the session's page and the conversation with its coach); CoachReviewViewModel (the review
                 of one finished session); CoachProfileEditor (the one draft behind the wizard and the editors);
                 CoachWizardModel (the flow behind WizardControlling; since 2026-12-11 seven steps and the end it
                 stands on once the coach is stored); CoachingDashboardViewModel (the coach's
                 bookings as the pane reads them at a moment on the coach's clock, the read ahead of the pane for the
                 count in its title) + Answers (the two answers, the cancel and the chat of a card; split 2026-12-11);
                 SessionPageViewModel (a session's own page: the booking read behind the opener's copy, what the page
                 offers at a moment, its writes; 2026-12-11); HomeNextSessionViewModel (Home's card of the next
                 session: what it shows at a moment, where its body and its Message lead; 2026-12-11);
                 CoachingScheduleViewModel (the week of the coach's own hours, the tap
                 that writes an override) + Cells (whether a half hour can be toggled, which dates under a column
                 have hours of their own)), Views (CoachesTab, the tab's stack, and since 2026-12-11 the owner of the
                 door and of what it presents, the flow or the sign-in; CoachesView, the root with its panes, and
                 since 2026-12-11 the count in a pane's title; Find: CoachFindView with CoachCard and CoachRatingLine,
                 CoachDoorCard (the way into coaching as the card that stands first; 2026-12-11), CoachFilterButton and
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
                 SessionFacts, SessionActionRow and SessionMark), and since 2026-12-11 NextSessionCard (the next
                 confirmed session, set apart by an accent hairline, on My sessions and on Home); a session's own
                 page (2026-12-11): SessionPageView (the loader, the calendar sheet, the questions) over
                 SessionPageContent with SessionPageHeader, SessionPageActions and SessionPageTimeline; the coach's
                 side: CoachWizardView with CoachWizardPages (the
                 five steps that ask something), and since 2026-12-11 CoachWizardIntroPage (CoachIntroPage, the page
                 before them), CoachWizardPreviewPage (CoachPreviewPage, the last look, whose button submits) and
                 CoachWizardEndPage (the page that stands once the coach is stored), CoachProfileFields
                 (CoachAboutFields, CoachPlaceFields), CoachOfferViews
                 (CoachEditorGround, CoachOffersList, CoachOfferEditorPage), CoachHoursViews (CoachRulesList,
                 CoachRuleEditorPage), CoachingDashboardView with CoachingCards (CoachingRequestCard,
                 CoachingSessionCard, CoachingPersonHeader; since 2026-12-11 CoachingSessionLink (removed by 2026-12-15), the part of a card
                 that opens its session, and CoachingChatButton), and since 2026-12-11 CoachingTodayLine
                 (CoachingTodaySection, CoachingTodayLine, CoachingQuietLine), CoachingToolChips (with
                 CoachingToolChipLabel) and CoachingWeekCard, CoachingScheduleView and
                 CoachingEditorViews (CoachingOffersView, CoachingOfferEditor, CoachingRuleEditor,
                 CoachingProfileView)); and since the round's second phase (2026-12-11): Models ApproveInvitation
                 (the text a coach sends with an approval and what of it is kept as the usual text),
                 CoachInvitationPayloads (ApproveBookingPayload, CoachInvitationPayload), CoachShareLink (the link
                 to a coach's page) and HelloLine (a ready line of "Say hello"); Coach and Booking carry a
                 meetingPoint, the own coach an invitationText, CoachDraft the typed meeting point and its issue;
                 Interfaces CoachLinkOpening, and SessionMessaging sends as well as opens; Services CoachLinkRouter
                 (a coach's link to that coach's page over Find) and CoachSharing (what makes the share sheet's
                 model, handed down by the root); State MyCoachStore+Invitation (the usual text's save); ViewModels
                 ApproveInviteViewModel, RequestSentModel and CoachShareViewModel; Views ApproveInviteSheet,
                 RequestSentPage with SayHelloSection (what the request's sheet turns into), CoachShareChip,
                 CoachShareSheet and CoachSharingEnvironment, MeetingPointLine (in CoachPageSections) and
                 CoachMeetingPointField (in CoachProfileFields; removed by 2026-12-15). By slice: Y1 the data layer and Y2 the tab, Find, the filter and a coach's
                 page (2026-12-06); Y3 booking and My sessions, Y4 the coach's side, Y5 reviews and the booking
                 notices, Y6 the review's fixes (2026-12-07); the paragraphs at the end of this file name each
                 slice's files, and what a slice added and a later one took away again (BecomeCoachDestination,
                 SessionReviewDestination, CoachPlaceholderPage) is only there; the second round's first and second
                 phases (2026-12-11) and its third (2026-12-12) have the last three paragraphs of this file. The
                 third phase's types, a session's new time and its notes: Models BookingProposal (with
                 BookingNotes and the rules on Booking), ProposedTime (a proposal as one side reads it on the
                 session's page), ListedProposal (as the lists say it), NewTimeDestination (with SessionHandOver),
                 SessionNotesDraft, SessionNotesContent (with SessionNotesWrite), CoachingRecentRow and
                 WeekSpan+Booking; Interfaces CoachStartsPicking (a week of starts to pick one from) and
                 CoachSideAnswers; Implementations BookingWriter+SessionChanges, CoachSideBookingWriter,
                 MockCoachRepository+SessionChanges and +MoveSlots; State CoachAnswerLedger; ViewModels
                 NewTimeViewModel, SessionNotesViewModel, CoachPaneCounts, SessionPageViewModel+NewTime and
                 +Confirmations; Views NewTimeView, CoachStartsPicker (the week grid both pages of starts draw),
                 SessionProposalCard, SessionProposalViews, SessionNotesSection, SessionNotesSheet,
                 CoachingRecentSection and InitialsBeside. The fourth phase's types (2026-12-12), session
                 packs: Models OfferPack (several sessions of an offer at one price, as a coach lists it),
                 OfferPackDraft (one pack as the offer's editor fills it), CoachOfferPackSummary (what a pack
                 comes to, in the coach's one line), CoachOffer+SavingText (the percent a pack saves, in the
                 app's language), SessionPack (the backend's Pack, with PackOffer, PackStatus and its rules) and
                 SessionPack+Left (the share still to book), PackRequest (one request as its sheet fills it),
                 PackFacts (a pack as the booking side words it, and a session's line that names its pack;
                 since 2026-12-13 also a pack's terms as every screen of either side says them, OfferPack.termsLine),
                 PackQuestion (what "My packs" asks before it writes), MyPackListing (one pack as "My packs"
                 lists it), CoachingPacks (the packs asked of the coach as the pane lays them out),
                 CoachingToAnswer (what stands under "To answer", from the two lists that feed it) and
                 BookingRole+NoticePane (the pane a notice read from a side lands on); Interfaces
                 PackRepository, PackWriting, PacksStore and PackRequestKeeping (the requests sent from this
                 device that nobody saw land, each under its id); Implementations RemotePackRepository,
                 PackWriter, AnsweredWrite (the frame one write on a booking or a pack runs in, shared with
                 BookingWriter), SnapshotPackRequestLedger, MockCoachRepository+Packs and +PackRules,
                 MockCoachFixtures+Packs; State MyPacksStore (one list and one loader per side); Services
                 MySessionsRefresh (pull-to-refresh on My sessions: the sessions, then the packs); ViewModels
                 PackRequestViewModel ("Get a pack"), MyPacksViewModel, CoachingPacksViewModel,
                 CoachingPaneReads (the pane's reads as one look with one voice) and
                 CoachScheduleViewModel+Pack (a session booked from a pack); Views CoachOfferPackRows (an
                 offer's packs on a coach's page; since 2026-12-13 with CoachPriceNote, the quiet line of a
                 coach's prices beside its mark), CoachOfferPacksSection (in the offer's editor),
                 PackRequestSheet and PackRequestSentPage (with PackFactLines, the two lines of a pack's
                 card on either side since 2026-12-13), MyPacksSection, CoachingPackViews (the request's
                 card and the packs' rows on the Coaching pane), PackLeftMeter and CoachPageBar (the pinned
                 bar of a coach's page); the corrections of 2026-12-13 added, in Models: Coach+Venue and Booking+Venue
                 (the optional venue read off the flat place), CoachAreaDraft (the area a coach is found by, and
                 whether its spot may pin a venue), CoachDraft+Spot (the spot a save stores: a venue's as it came, an
                 area's coarse), NamedArea, CoachPageShare (what the share in a coach page's bar does), FindFilterForm
                 (Find's filter form is Find's alone), KeptWeeks (with StartsRead: the weeks of starts a page has read
                 and what it reads next), RequestSheetHeight, SessionCancelQuestion and SessionStanding (how a booking
                 or a pack stands, as its mark says it); Services/StartsFlight (one read of starts at a time, the
                 page's own); in ViewModels: CoachPageArea and CoachPageViewModel+Area ("Around …" for a coach
                 without a venue), CoachProfileEditor+Area, CoachScheduleViewModel+Starts and NewTimeViewModel+Starts
                 (the reads of the week on screen and the one read ahead); in Views: CoachPlaceViews (CoachPlaceSection
                 and CoachPlaceCard), CoachWeekPager (the weeks side by side, with WeekPaging and WeekPagerDrive),
                 FoldedSessionsSection ("Called off" and "Past" folded to their headings) and SessionOpenCard (a
                 session's card as one tap target over Core's OpenableCard, with CardActionsRow and CardChatButton);
                 since 2026-12-14 a week of starts is drawn by Views/CoachStartsPage (one week as one of the pager's
                 pages, Equatable, taking up what was read only while the pages stand), CoachStartsGrid (the
                 starts to pick from, drawn again only when its grid or the choice changed) and CoachWeekStarts
                 (what a week holds, one state fading into the next, with CoachStartsLegend); since 2026-12-15/16
                 the sheet of a request stands on the tab: State/RequestSheetHost (+Sessions, +Packs), behind
                 Interfaces/RequestSheetRaising, PackSheetRaising and RequestSheetStanding, presented by
                 Views/RequestSheetPresenter, with Models/SentRequest (what a landing made for a request carries)
                 and Views/SessionsLandingReveal (My sessions shows that request's card); since 2026-12-18
                 Interfaces/BookingWordGating (with BookingHolding) over Implementations/BookingWordGate (the one
                 rule for a write that is the caller's word on a booking), Models/BookingStanding (BookingCopy,
                 BookingStanding, BookingsRead, BookingStamps: a copy and the stay of the app it was read in),
                 Models/WrittenName (a first name as written by hand in a line), Services/BookingReread (one
                 booking read again for a list that holds it), State/MyCoachStore+Hours (one date's hours),
                 ViewModels/CoachingDashboardViewModel+Agenda and SessionPageViewModel+Offers (what the pane and
                 the page read as at a moment, out of main files at the type-body limit); since 2026-12-22, for a
                 coach's photos: Interfaces/CoachPhotoWriting (the writes of the caller's coach's photos) and four
                 photo routes on MyCoachRepository, Implementations/MockCoachRepository+Photos (the mock's rules)
                 and MockCoachFixtures+Photos (drawn photos for two coaches in three), Models/CoachPhoto (with
                 AddCoachPhotoPayload and CoachPhotoOrderPayload), PendingCoachPhoto (a picture on its way in),
                 PhotoLift (a tile carried over the others) and CoachRating (out of Coach, unchanged),
                 State/MyCoachStore+Photos (the store as CoachPhotoWriting), ViewModels/CoachPhotosModel (the
                 stored photos and the uploads, one at a time; deferred in the become-a-coach flow; + Queue,
                 the upload queue: each picture prepared once, uploaded once and then added),
                 Views/CoachPagePhotoViews (CoachCover, the bar's title over a cover, CoachPhotoStrip and the
                 viewer over a coach's page), CoachPhotoGrid (the tiles, with PhotoSource), CoachPhotosScreen (the
                 page of ten places) and CoachWizardPhotoPages (the flow's step and its library and camera)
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
                 notice cards, 2026-12-07; each opens its session's page since 2026-12-11; nine kinds since
                 2026-12-12, with Models BookingNoticePayload+SessionChanges, what the notices of a new time and
                 of the notes say) + InboxItemRow+Packs (PackNoticeCard, the cards of the four pack kinds;
                 2026-12-12, the round's fourth phase, with Models PackNoticePayload, what those kinds carry,
                 and Interfaces PackNoticeOpening, where a notice about a pack leads) over InboxCardParts, InboxRow (the pinned
                 row on Chats)); InboxView's cards stand in a plain stack that rests on its end since 2026-12-07
                 (Core/UI/Layout/RestsOnItsEnd); Implementations/MockCoachingNotices (the notices of a change that used
                 to be told to nobody, read off the mock coaches world; 2026-12-13); ViewModels/InboxViewModel+Notices
                 (the notices that lead somewhere without an answer: a booking's, a pack's, a group's change of
                 owner; out of the main file, 2026-12-18)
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
                 CoachFilterLineTests, UI/ DragAxisTests; since 2026-12-11 (the coaches round's first phase) Coaches/
                 the doors (CoachDoorTests, CoachDoorWaitTests: the ask that waits only so long and yields to another
                 presentation, CoachDoorPlacementTests, CoachDoorHintsTests), the flow's new pages (CoachWizardEndTests,
                 CoachDraftPreviewTests), a session's page (SessionPageViewModelTests, SessionPageWriteTests,
                 SessionPageNewsTests: what the page tells the lists behind it, SessionActionTests, SessionTimelineTests,
                 SessionMessengerTests), the Coaching pane (CoachingDashboardClockTests, CoachingDashboardPreloadTests,
                 CoachingWeekLineTests, CoachesSegmentTitleTests) and Home's card (HomeNextSessionViewModelTests), and
                 App/ AppDependenciesSessionPageTests (a session's page through the composition root); UI/
                 StackPageRuleTests (2026-12-08) gained the landing with a page; since the round's second phase
                 (2026-12-11) Coaches/ the request that was sent (RequestSentModelTests), the approval's invitation
                 (ApproveInvitationTests, ApproveInviteViewModelTests, ApproveInviteRequestTests: the two routes on
                 the wire, BookingWriterInvitationTests, MyCoachStoreInvitationTests, MockInvitationRulesTests,
                 CoachingDashboardInviteTests, SessionPageInviteTests), the meeting point (CoachMeetingPointTests,
                 CoachMeetingPointEditingTests) and a coach's page passed on (CoachShareLinkTests,
                 CoachShareViewModelTests, CoachLinkRouterTests), Chat/ BookingUpdateRowTests, BookingUpdateCardTests,
                 MockChatRepositoryBookingRowsTests and RoomMessageSenderTests, Navigation/ AssociatedLinkTests,
                 Concurrency/ MomentaryFlagTests, Validation/ WholeMatchTests and App/
                 AppDependenciesRequestSentTests; since the round's third phase (2026-12-12) Coaches/ the rules
                 and the wire of a new time and the notes (BookingProposalRulesTests,
                 BookingSessionChangeCodingTests, SessionChangeRequestTests), the writer (BookingWriterProposalTests,
                 BookingWriterStaleAnswerTests, BookingWriterNotesTests, CoachSideAnswersTests), the mock
                 (MockProposalRulesTests, MockProposalAnswerTests, MockProposalNamedAnswerTests, MockNotesRulesTests,
                 MockMoveSlotsTests, MockSessionChangeFixtureTests), the page of starts (NewTimeViewModelTests,
                 NewTimeRefusalTests, SlotCalendarNewTimeTests), the session's page (SessionPageProposalTests,
                 SessionPageProposalOutcomeTests, SessionPageHandOverTests), the notes (SessionNotesDraftTests,
                 SessionNotesContentTests, SessionNotesViewModelTests, SessionNotesRemovalTests,
                 SessionNotesCompositionTests), the lists and the grid (ListedProposalTests,
                 CoachingAgendaProposalTests, CoachingAgendaRecentTests, CoachPaneCountsTests,
                 CoachingScheduleProposalTests, WeekGridProposalTests) and the notices
                 (BookingSessionChangeNoticeTests, BookingSessionChangeNoticeTimeTests), Chat/
                 BookingSessionChangeRowTests, BookingSideReaderTests, MockChatRepositorySessionChangeRowsTests and
                 MockProposalEndingRowsTests, UI/ ListFoldTests and App/ AppDependenciesNewTimeTests and
                 AppDependenciesNewTimeMoveTests; since the round's fourth phase (2026-12-12), session packs:
                 Coaches/ the wire, the rules and the refusals (PackCodingTests, OfferPackTests,
                 OfferPackDraftTests, SessionPackRulesTests, SessionPackLineTests, CoachOfferPackSummaryTests,
                 PackRoutesTests, PackRefusalCopyTests), the writers and the store (PackWriterTests,
                 PackWriterOutcomeTests, BookingWriterPackTests, BookingWriterPackCountTests,
                 MyPacksStoreTests), the mock (MockOfferPacksTests, MockPackRulesTests,
                 MockPackBackendRulesTests, MockPackSessionTests, MockPackFixtureTests), the booking side
                 (PackRequestViewModelTests, PackRequestRepeatTests, CoachPagePacksTests,
                 CoachSchedulePackTests, CoachSchedulePackReadTests, MyPacksViewModelTests,
                 MyPacksStaleCardTests, MySessionsRefreshTests) and the coach's side
                 (CoachProfileEditorPackTests, CoachingPacksTests, CoachingPacksViewModelTests,
                 CoachingPacksRefusalTests, CoachingToAnswerTests, CoachingPaneReadsTests; since 2026-12-13
                 CoachingPackChatTests, the chat circle of a pack request's card), Chat/
                 PackUpdateRowTests, PackUpdateCardTests and MockChatRepositoryPackRowsTests, Inbox/
                 PackNoticeTests and PackNoticeOpenerTests, Push/ PackPushTests, Realtime/
                 RealtimeCoachingRowRoutingTests, Changes/ StoreLoaderQuietTests, Foundation/
                 StringUnbrokenTests, Localization/ PackPluralCatalogTests and App/ AppDependenciesPackTests,
                 AppDependenciesPlayerPackTests, AppDependenciesCoachPackTests and
                 AppDependenciesPackNoticeTests, with Support/ PackSamples and PackUpdateSamples (the wire as
                 the contract words it), PackDoubles, PlayerPackDoubles, CoachingPackDoubles and
                 PackNoticeDoubles; Support/ holds fakes
                 (TestDoubles, AuthDoubles, FakeEventRepository, NetworkingDoubles, ChatDoubles, ChatFixtures, RealtimeHarness, RealtimeSocketDoubles (FakeEventsSocket + the transport harness), ShellDoubles,
                 StatisticsDoubles, GroupDoubles (with FakeInviteRepository), GroupViewModelDoubles with the shared GroupHarness and the
                 TermsCountingReporter every harness uses (removed 2026-11-08 with the terms gate), InboxDoubles, PeopleDoubles, GroupChatDoubles (FakeGroupChatRepository, SpyRoomEnding, the
                 group chat fixtures and contract JSON, the invite link's fixtures and Laurel's three link samples; 2026-12-01,
                 links 2026-12-02; GroupChats/ gained InviteLinkSecrecyTests, which fails when a log line carries a token), LocationDoubles, PushDoubles, FeedbackDoubles,
                 ProfileDoubles (FakeProfileRepository, the Profile fixture and InterestsPrompt.make), AttachmentDoubles, CreateEventHarness, CreationWizardHarness, EventDetailHarness,
                 FakeTournamentRepository (+ Matches), TournamentHarness, PollFixtures and ChatPollDoubles (the poll samples and fakes; 2026-10-24),
                 and for the coaches feature (2026-12-06 and 2026-12-07) CoachDoubles (FakeCoachRepository, FakeMyCoachRepository,
                 FakeBookingRepository, CoachHarness), CoachScreenDoubles (CoachListHarness, SpyCoachFilterStore,
                 FakeConversationStarter, SpyBookingsStore, SpyCoachProfileStore, SpyBookingNoticeOpener,
                 FakePresentationProbe), CoachScheduleHarness (the booking page's view model over fakes), CoachingHarness
                 (CoachingDashboardHarness, ParkedBookingWriter, ScriptedScheduleRepository, CoachingScheduleHarness) and
                 MockCoachWorld (the coaches mock on a held clock); since 2026-12-11 CoachDoorDoubles
                 (FakeCoachDoorHints, CoachWizardHarness, CoachDoorHarness) and SessionDoubles (HeldBookingRepository,
                 SessionPageHarness; FakeRoomMessageSender since the round's second phase), and with that phase
                 ApproveInviteDoubles (EarlyReadMyCoachRepository, NoChatMessaging, the approval without a message
                 for the suites that are not about the invitation) and BookingUpdateSamples (the `booking_update` rows as
                 ContractSamples)), the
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
                 Fixtures/pairings holds the shared pairing fixtures TournamentScheduleTests reproduces; the suites and
                 support files of the corrections of 2026-12-13 are listed under that date below, among them the first
                 suite that presents on a real window, UI/WindowShareStageTests over Support/ShareDoubles; eleven
                 more suites of 2026-12-14 and five of 2026-12-15 are listed under those dates, the nine of the
                 improvements round under 2026-12-15/16, the twenty-seven suites and two support files of the fix
                 wave before the merge under 2026-12-18; Premium/ holds the Premium suites (2026-12-19), one file a
                 suite unless named: AccountTokenTests, PremiumPlanTests, RemotePremiumRepositoryTests (with
                 PremiumWireTests), MockPremiumWorldTests, PremiumStoreTests, PremiumStoreSettleTests,
                 PaywallViewModelTests (with PaywallCopyTests), PremiumMomentsTests (with PremiumWelcomeTests) and
                 StoreKitPremiumPurchaserTests (on request, against Premium.storekit, Xcode's local test store, in the
                 same folder), beside App/AppDependenciesPremiumTests, Navigation/AppNavigationPremiumTests,
                 Shell/ShellSyncPremiumTests (with ShellSyncWelcomeTests) and Support/PremiumDoubles; Media/ holds
                 the photo suites (2026-12-22): CropFrameTests, PhotoEncodingTests, PhotoCacheAndLoaderTests,
                 PhotoWireTests and MockPhotoWorldTests, with PhotoZoomTests, PhotoReportTests and PhotoPrivacyTests
                 since the same day's follow-up, beside Profile/ProfilePhotoTests and ProfilePhotoModelTests,
                 Coaches/CoachPhotoWritesTests (with MockCoachPhotoRulesTests), CoachPhotosModelTests (+Failures)
                 and CoachWizardPhotosTests, UI/AuroraGeometryTests for the content layout, and Support/PhotoDoubles)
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
                 numbers by name) in LilyUITestCase+Screens and openCoachesTab() in LilyUITestCase; since 2026-12-11
                 (the coaches round's first phase) LilyCoachBookingTests + Session (a confirmed session's page and its
                 cancel, a request's page and a card's Message), LilyCoachingTests + Pane (the pane read top-down and
                 a request opening its session, the tool chips) and + Becoming (the pages of the becoming walk: the
                 sport and the name, the last look, the end), LilyProfileTests + Coaching (the Profile row starting
                 the flow), LilySmokeTests + NextSession (Home's card of the next session) and
                 LilyUITestCase+CoachDoors (the doors' identifiers and the flow's first page, shared by the coach
                 walks and the profile walk); LilyCoachesTests gained the card put away and a guest's sign-in going
                 on into the flow, and a request's notice now opens its session over Coaching; since the round's
                 second phase (2026-12-11) LilyCoachBookingTests + RequestSent ("Request sent" and "Say hello", a
                 first message that does not go), + MeetingPoint (the meeting point on a session's page and on the
                 coach's) and + ChatCards (the player's confirmed card in the conversation), LilyCoachingTests +
                 ApproveInvite (the approval with the invitation, without a message, and a text kept as the usual
                 one), + ChatCards (the coach's side of the card) and + Share (the meeting point edited, the own
                 page's QR code, the flow's end sharing the page), LilyCoachesTests + Link (a coach's link opened
                 by `-open-url`), and the shared steps LilyUITestCase+RequestSent, +ApproveInvite and +BookingCards;
                 since the round's third phase (2026-12-12) LilyCoachBookingTests + NewTime (a coach's proposed
                 time accepted and declined, the next session moved by half an hour), + NewTimeTold (the
                 proposal's card in the conversation and its notice in the inbox), + Notes (a finished session's
                 notes and homework) and + ToAnswer (My sessions opening on what is to answer), LilyCoachingTests +
                 NewTime (the coach proposing and waiting), + Notes (the notes written, edited and removed) and
                 + Recent ("Recent sessions"), and LilyUITestCase+CoachPanes (how every class finds a pane of
                 the Coaches root, whatever its title counts); since the round's fourth phase (2026-12-12)
                 LilyCoachesTests + Packs (a player asks for a pack on a coach's page), LilyCoachBookingTests +
                 Packs ("My packs", a session booked from a pack, a request withdrawn) and + PackCards (the
                 approved pack's card in the conversation and its notice in the inbox), LilyCoachingTests +
                 Packs (a pack request answered, a client's pack closed, a pack added to an offer; since
                 2026-12-13 the conversation opened from a pack request's card) and +
                 PackCards (the pack's card in a client's conversation and the request's notice);
                 LilyIPadTests
                 (+ Coaches, the tab, the filter and the session request on a regular width; the close-out's iPad
                 pass of the coaches feature; + Map, a stacked pin's panel as a column on a wide map, 2026-12-10;
                 + Share, the system's share as a popover, 2026-12-13); the sixteen walk files and three helper files
                 (LilyUITestCase+Filter, +SessionFolds, +SystemShare) of the corrections of 2026-12-13 are listed
                 under that date below, LilySmokeTests+TypeChips and LilyUITestCase+CardControls under 2026-12-14,
                 LilyEventEditTests+TypeSearch under 2026-12-15; LilyCoachSessionsTests and LilyCoachSetupTests,
                 the two classes split from LilyCoachBookingTests and LilyCoachingTests, with the files that
                 moved to them, LilySmokeTests+MapPagesFilter and LilyUITestCase+MySessions under 2026-12-18;
                 LilyProfileTests+Photo, LilyCoachesTests+Photos, LilyCoachSetupTests+Photos and the helper
                 LilyUITestCase+Photos (PhotoIDs, the stand-in pick) since 2026-12-22:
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

Part 11, track t2 (2026-12-26): `Core/Location/Models/PlaceMatchPolicy.swift` and `PlaceMatchPolicyTests` are gone.
New: `Features/Create/Views/WizardPlacePage.swift` and `WizardHostingGroupPage.swift` (the place and
hosting-group steps the three flows share), `Features/Tournaments/Models/TournamentReadOccasion.swift`; under
lilyTests: `Events/` MockEventRepositoryStartMovesTests, EditEventStartMovesTests, EventDraftAgedStartTests,
RemoteEventRepositoryStartMovesTests; `Tournaments/` MockTournamentStoredStartTests, MockTournamentSeedsTests,
TournamentDetailWholeWriteTests, TournamentDetailCallerTests, TournamentPeopleHostedTests; `Networking/`
URLSessionAPIClientPathTests.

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

**The coaches round's first phase (2026-12-11; the why in `coaches.md`, `shell-and-navigation.md`,
`design-and-ui.md`, `inbox-people-and-push.md`, `localization.md` and `build-test-and-simulator.md`, same date),
each added to its line above.** Uncommitted when this was written. New, for the ways into coaching: in
`Features/Coaches` `State/CoachDoor.swift`, `Interfaces/CoachDoorHints.swift`,
`Implementations/SnapshotCoachDoorHints.swift`, `Models/CoachDoorPlacement.swift`, `CoachProfileRow.swift` and
`CoachesSheet.swift` (the type moved out of `CoachesView.swift`), `Views/CoachDoorCard.swift`;
`Core/Navigation/AppNavigation+CoachWizard.swift`; `App/AppDependencies+CoachDoors.swift`;
`Config/AppBranding+CoachDoors.swift`, `AccessibilityIdentifiers+CoachDoors.swift`, `DesignTokens+CoachDoors.swift`
and `AppConfig+CoachDoors.swift`. For the flow's intro, last look and end: `Models/CoachIntroStatement.swift`,
`CoachDraft+Preview.swift` and `CoachWizardExit.swift`, `Views/CoachWizardIntroPage.swift`,
`CoachWizardPreviewPage.swift` and `CoachWizardEndPage.swift`. For a session's own page and the cards that open
it: `Models/SessionDestination.swift`, `SessionAction.swift`, `SessionTimeline.swift`, `SessionCounterpart.swift`
and `SessionCalendarDraft.swift`, `Interfaces/SessionMessaging.swift`, `Services/SessionMessenger.swift`,
`ViewModels/SessionPageViewModel.swift`, `Views/SessionPageView.swift`, `SessionPageContent.swift`,
`SessionPageHeader.swift`, `SessionPageActions.swift`, `SessionPageTimeline.swift` and `NextSessionCard.swift`;
`Core/System/Interfaces/CalendarEditing.swift`, `Implementations/SystemCalendarEditor.swift` and
`Models/CalendarDraft.swift` (a new folder); `Core/Navigation/AppNavigation+Coaches.swift` (the Coaches stack's
methods, out of `AppNavigation.swift`, with `showCoaches(_:pushing:)`); `App/AppDependencies+Sessions.swift`;
`Config/AppBranding+Session.swift`, `AccessibilityIdentifiers+Session.swift`, `DesignTokens+Session.swift` and
`AppConfig+Session.swift`. For the Coaching pane and Home: `Models/CoachingTodayRow.swift` and
`CoachingWeekLine.swift`, `ViewModels/CoachingDashboardViewModel+Answers.swift` (split from the view model's
file) and `HomeNextSessionViewModel.swift`, `Views/CoachingTodayLine.swift`, `CoachingToolChips.swift` and
`CoachingWeekCard.swift`; `Features/Shell/Views/HomeNextSession.swift`;
`App/AppDependencies+HomeNextSession.swift`; `Config/AppBranding+CoachingToday.swift`,
`AccessibilityIdentifiers+CoachingToday.swift` and `DesignTokens+CoachingToday.swift`. Changed:
`Core/Navigation/AppNavigation.swift` (`coachesLanded`, `pendingCoachWizard`, the `didSet` on `coachesPath`) and
`Core/UI/Layout/StackPage.swift` (`StackPage(destination:path:page:)`, `StackPageRule.Path`,
`builds(_:on:hasStood:)`); in `Features/Coaches` `Models/CoachWizardStep.swift` (`intro`, `preview`, `done`),
`CoachesSegment.swift` (`title(waiting:)`), `CoachingAgenda.swift` (`today`, `newClientsThisWeek`, one calendar;
`hasSessions` left) and `SessionsAgenda.swift` (`next`), `Interfaces/BookingNoticeOpening.swift` and
`Services/BookingNoticeOpener.swift` (the session's page over the pane), `ViewModels/CoachWizardModel.swift`
(`isLeaving`, `finish(_:)`, `preview(at:)`, the notifications row), `CoachingDashboardViewModel.swift`
(`preload()`, `waitingCount`, `calendar`, `agenda(at:)`, the lists' freshness rules), `MySessionsViewModel.swift`
(`Routes`, `open(_:)`, `message(_:)`) and `CoachPageViewModel.swift` (its busy flag left),
`Views/CoachesTab.swift` (owns the door and presents its sheet), `CoachesView.swift`, `CoachFindView.swift`
(`door`, `onNotNow`), `CoachDestinationsModifier.swift` (`SessionDestination`), `CoachWizardView.swift`,
`CoachWizardPages.swift`, `CoachingDashboardView.swift`, `CoachingCards.swift` (`CoachingSessionLink`,
`CoachingChatButton`), `MySessionsView.swift` and `SessionCard.swift` (`SessionMark(booking:now:)`, the Message
circle); `Features/People/Implementations/ConversationStarter.swift` (drops a second start),
`Interfaces/ConversationStarting.swift` and `ViewModels/UserProfileViewModel.swift` (its busy flag left);
`Features/Chat/Views/BookingRequestCard.swift` and `ChatRowView.swift`,
`Features/Inbox/ViewModels/InboxViewModel.swift` and `Views/InboxItemRow+Bookings.swift` (the open label; doc
comments); `Features/Profile/Views/ProfileView.swift` (`coachingRow`); `Features/Shell/Views/HomeView.swift` (the
minute's timeline, the coaches version in the load key, the bookings' load) and `HomeOverview.swift` (`moment`,
the card); `App/AppDependencies+Coaches.swift` (the wizard's exits, the session messenger, My sessions' routes);
`Config/DesignTokens+Coaches.swift` (`Symbols.coaches` is `figure.2`), `AppBranding+Coaching.swift` (eight
dashboard strings left) and `AppBranding+CoachReviews.swift` (two notice labels left); `Localizable.xcstrings`
(48 keys in, 10 out, 1,119 to 1,157). `scripts/ci.sh` did not change: the new walks joined classes that have a
shard. Tests: in `lilyTests/Coaches/` `CoachDoorTests.swift`, `CoachDoorWaitTests.swift`,
`CoachDoorPlacementTests.swift`, `CoachDoorHintsTests.swift`, `CoachWizardEndTests.swift`,
`CoachDraftPreviewTests.swift`, `SessionPageViewModelTests.swift`, `SessionPageWriteTests.swift`,
`SessionPageNewsTests.swift`, `SessionActionTests.swift`, `SessionTimelineTests.swift`,
`SessionMessengerTests.swift`, `CoachingDashboardClockTests.swift`, `CoachingDashboardPreloadTests.swift`,
`CoachingWeekLineTests.swift`, `CoachesSegmentTitleTests.swift` and `HomeNextSessionViewModelTests.swift`;
`lilyTests/App/AppDependenciesSessionPageTests.swift`; in `lilyTests/Support/` `CoachDoorDoubles.swift` and
`SessionDoubles.swift`; additions to `BookingNoticeTests`, `CoachWizardModelTests`, `CoachingAgendaTests`,
`CoachingDashboardViewModelTests`, `MySessionsViewModelTests`, `SessionsAgendaTests`,
`AppNavigationCoachesTests`, `ConversationStarterTests` and `StackPageRuleTests`, and the suites that followed a
changed signature (`CoachNameTests`, `CoachWizardGuardTests`, `CoachPageViewModelTests`,
`CoachingDashboardAnswerTests`, `UserProfileViewModelTests`, `CoachingHarness`). UI files:
`lilyUITests/LilyCoachBookingTests+Session.swift`, `LilyCoachingTests+Pane.swift`,
`LilyCoachingTests+Becoming.swift`, `LilyProfileTests+Coaching.swift`, `LilySmokeTests+NextSession.swift` and
`LilyUITestCase+CoachDoors.swift`, with changes to the five classes' own files. Not listed above because it
goes before the gate: `lilyUITests/ScratchShotHelper.swift`, the round's throwaway screenshot helper
(`build-test-and-simulator.md`, same date; removed the same evening with its calls). No file was renamed or deleted.

**The coaches round's second phase (2026-12-11; the why in `coaches.md` ("Phase 2"), `chat.md`,
`shell-and-navigation.md`, `inbox-people-and-push.md`, `groups.md`, `localization.md` and
`build-test-and-simulator.md`, same date), each added to its line above.** Uncommitted when this was written,
over the first phase's uncommitted tree. New, for "Request sent" and "Say hello": in `Features/Coaches`
`Models/HelloLine.swift`, `ViewModels/RequestSentModel.swift`, `Views/RequestSentPage.swift` and
`SayHelloSection.swift`; in `Features/Chat` `Interfaces/RoomMessageSending.swift`,
`Services/RoomMessageSender.swift` and `Models/MessageSendOutcome.swift`; `Config/AppBranding+RequestSent.swift`,
`AccessibilityIdentifiers+RequestSent.swift` and `DesignTokens+RequestSent.swift`. For the approval's
invitation: `Models/ApproveInvitation.swift` and `CoachInvitationPayloads.swift`,
`State/MyCoachStore+Invitation.swift`, `ViewModels/ApproveInviteViewModel.swift`,
`Views/ApproveInviteSheet.swift`; `App/AppDependencies+ApproveInvite.swift`;
`Config/AppBranding+ApproveInvite.swift`, `AccessibilityIdentifiers+ApproveInvite.swift`,
`DesignTokens+ApproveInvite.swift` and `AppConfig+CoachInvitation.swift`. For the chat cards: in `Features/Chat`
`Models/BookingEvent.swift`, `BookingRef+Update.swift` and `ChatMessage+BookingSide.swift`,
`Views/BookingRowView.swift`, `BookingUpdateCard.swift` and `BookingCardSurface.swift`;
`Config/AppBranding+BookingUpdates.swift`, `AccessibilityIdentifiers+BookingUpdates.swift` and
`DesignTokens+BookingUpdates.swift`. For the meeting point and a coach's page passed on:
`Models/CoachShareLink.swift`, `Interfaces/CoachLinkOpening.swift`, `Services/CoachLinkRouter.swift` and
`CoachSharing.swift`, `ViewModels/CoachShareViewModel.swift`, `Views/CoachShareChip.swift`,
`CoachShareSheet.swift` and `CoachSharingEnvironment.swift`; `Core/Navigation/AssociatedLink.swift`,
`Core/Concurrency/MomentaryFlag.swift`, `Core/Validation/String+WholeMatch.swift`,
`Core/UI/Components/LinkShareCard.swift` and `QRCodeView.swift`; `App/AppDependencies+CoachShare.swift`;
`Config/AppBranding+CoachContact.swift`, `AccessibilityIdentifiers+CoachContact.swift`,
`DesignTokens+CoachContact.swift`, `AppConfig+CoachContact.swift` and `AppConfig+AssociatedLinks.swift`. Changed:
`Core/Navigation/AppNavigation+Coaches.swift` (the comment of `showCoaches(_:pushing:)`: what a landed page
opens goes on the path); in `Features/Coaches` `Models/Coach.swift` (`meetingPoint`, `invitationText`,
`settingInvitationText(_:)`), `Booking.swift` (`meetingPoint`), `CoachDraft.swift` (`meetingPoint`,
`meetingPointIssues`, `Issue.meetingPointTooLong`), `CoachPayloads.swift` and `CoachWizardStep.swift`;
`Interfaces/SessionMessaging.swift` (`send(_:about:as:)`), `BookingNoticeOpening.swift` (`tellingTheLists`),
`BookingRepository.swift` and `BookingWriting.swift` (an approval's `message`), `MyCoachRepository.swift` and
`CoachProfileStore.swift` (`saveInvitation(_:)`); `Implementations/BookingWriter.swift`,
`RemoteBookingRepository.swift`, `RemoteMyCoachRepository.swift`, `MockCoachRepository.swift` with `+Bookings` and
`+MyCoach`, `MockCoachFixtures.swift` with `+Bookings` (meeting points, the caller's usual text, Aylin's
invitation); `Services/SessionMessenger.swift` and `BookingNoticeOpener.swift`; `State/MyCoachStore.swift` (what
the `+Invitation` file reaches went internal); `ViewModels/CoachScheduleViewModel.swift` with `+Request` (`sent`,
`finishRequest()`, `requestSheetClosed(holding:)`), `CoachingDashboardViewModel.swift` with `+Answers` and
`SessionPageViewModel.swift` (`inviting`, `askToApprove`, `approve(message:)`; the page's conversation handed on
through `onConversation`, `openedConversation` gone), `CoachPageViewModel.swift` (`shareLink`; `onConversation`
likewise) and `CoachWizardModel.swift` (`shareLink`); `Views/CoachRequestSheet.swift`,
`CoachScheduleView.swift`, `CoachPageView.swift` and `CoachPageSections.swift` (`MeetingPointLine`),
`CoachProfileFields.swift` (`CoachMeetingPointField`), `CoachWizardPages.swift`, `CoachWizardPreviewPage.swift`,
`CoachWizardEndPage.swift` (the share row), `CoachingCards.swift`, `CoachingDashboardView.swift` (the
invitation's sheet, the share chip), `CoachingEditorViews.swift`, `SessionPageView.swift`,
`SessionPageContent.swift` and `SessionPageActions.swift`; in `Features/Chat` `Models/MessageKind.swift`
(`bookingUpdate`, `isBookingNote`), `BookingRef.swift`, `ChatMessage.swift`, `ChatTimeline.swift`,
`SystemRowContent.swift` and `SystemRowLinks.swift`, `Services/MessageLinkOpener.swift` (`coachLinks`),
`Views/BookingRequestCard.swift` (on the shared surface), `ChatRowView.swift`, `ChatTranscript.swift` and
`SystemMessageRow.swift`, `Implementations/MockChatRepository.swift` with `+Bookings` (`addBookingRows(to:)`, it
was `addRequestRows(to:)`); in `Features/GroupChats` `Models/GroupChatInviteLink.swift`,
`ViewModels/GroupChatInviteLinkViewModel.swift`, `Views/GroupChatInviteLinkSheet.swift` and
`InviteLinkPresenter.swift` (the shared link ground, moment and card; `receiveLink`);
`App/AppDependencies+Coaches.swift` (the schedule page's messenger; a coach page's conversation pushed on the
Coaches path), `AppDependencies+GroupChats.swift` (`openingLaunchURL` through `receiveLink`) and
`AppDependencies+Sessions.swift` (`makeRoomMessageSender`; a session page's conversation pushed on the path);
`Config/AppConfig+GroupChats.swift` (`InviteLinks` keeps the path, the token pattern and the redaction) and
`AppBranding+Coaching.swift` (the meeting point's issue); `Localizable.xcstrings` (26 keys in, none out, 1,157 to
1,183). `scripts/ci.sh` did not change. Tests: in `lilyTests/Coaches/` `RequestSentModelTests.swift`,
`ApproveInvitationTests.swift`, `ApproveInviteViewModelTests.swift`, `ApproveInviteRequestTests.swift`,
`BookingWriterInvitationTests.swift`, `MyCoachStoreInvitationTests.swift`, `MockInvitationRulesTests.swift`,
`CoachingDashboardInviteTests.swift`, `SessionPageInviteTests.swift`, `CoachMeetingPointTests.swift`,
`CoachMeetingPointEditingTests.swift`, `CoachShareLinkTests.swift`, `CoachShareViewModelTests.swift` and
`CoachLinkRouterTests.swift`; in `lilyTests/Chat/` `BookingUpdateRowTests.swift`, `BookingUpdateCardTests.swift`,
`MockChatRepositoryBookingRowsTests.swift` and `RoomMessageSenderTests.swift`;
`lilyTests/Navigation/AssociatedLinkTests.swift`, `lilyTests/Concurrency/MomentaryFlagTests.swift`,
`lilyTests/Validation/WholeMatchTests.swift`, `lilyTests/App/AppDependenciesRequestSentTests.swift`; in
`lilyTests/Support/` `ApproveInviteDoubles.swift` and `BookingUpdateSamples.swift`; additions to
`BookingNoticeTests`, `CoachScheduleRequestTests`, `SessionMessengerTests`, `SessionPageWriteTests`,
`MessageLinkOpenerTests`, `BookingRequestRowTests` and `AppNavigationCoachesTests`, and the suites and doubles
that followed a changed signature or constant (`AppDependenciesCoachTests`, `AppDependenciesCoachNoticeTests`,
`AppDependenciesSessionPageTests`, `CoachPageViewModelTests`, `CoachModelTests`, `CoachRequestCountTests`, `OfferChangedTests`, `GroupChatInviteLinkTests`,
`GroupChatInviteLinkViewModelTests`, `CoachDoubles`, `CoachScreenDoubles`, `CoachScheduleHarness`,
`CoachingHarness`, `SessionDoubles`). UI files: `lilyUITests/LilyCoachBookingTests+RequestSent.swift`,
`+MeetingPoint.swift` and `+ChatCards.swift`, `LilyCoachingTests+ApproveInvite.swift`, `+ChatCards.swift` and
`+Share.swift`, `LilyCoachesTests+Link.swift`, `LilyUITestCase+RequestSent.swift`, `+ApproveInvite.swift` and
`+BookingCards.swift`, with changes to `LilyCoachBookingTests.swift` and `LilyCoachingTests.swift`. The phase's
throwaway screenshot walks are not in the tree (`build-test-and-simulator.md`, same date). No file was renamed
or deleted.

**The coaches round's third phase (2026-12-12; the why in `coaches.md` ("Phase 3"), `chat.md`,
`shell-and-navigation.md`, `inbox-people-and-push.md`, `localization.md` and `build-test-and-simulator.md`,
same date), each added to its line above.** Uncommitted when this was written, over the first two phases'
uncommitted tree. New, for the data and the writes of a new time and the notes: in `Features/Coaches`
`Models/BookingProposal.swift` (with `BookingNotes` and the rules on `Booking`), `SessionNotesDraft.swift`,
`Interfaces/CoachSideAnswers.swift`, `Implementations/BookingWriter+SessionChanges.swift`,
`CoachSideBookingWriter.swift`, `MockCoachRepository+SessionChanges.swift` and `+MoveSlots.swift`,
`State/CoachAnswerLedger.swift`; `Config/AppConfig+SessionChanges.swift`. For "New time" and the proposal's
card: `Models/NewTimeDestination.swift`, `ProposedTime.swift` and `WeekSpan+Booking.swift`,
`Interfaces/CoachStartsPicking.swift`, `ViewModels/NewTimeViewModel.swift`, `SessionPageViewModel+NewTime.swift`
and `+Confirmations.swift`, `Views/NewTimeView.swift`, `CoachStartsPicker.swift` and `SessionProposalCard.swift`;
`Core/Navigation/AppNavigation+CoachesPop.swift`; `App/AppDependencies+NewTime.swift`;
`Config/AppBranding+NewTime.swift`, `AccessibilityIdentifiers+NewTime.swift` and `DesignTokens+NewTime.swift`.
For the lists and the counts: `Models/ListedProposal.swift` and `CoachingRecentRow.swift`,
`ViewModels/CoachPaneCounts.swift`, `Views/SessionProposalViews.swift`, `CoachingRecentSection.swift` and
`InitialsBeside.swift`; `Core/UI/Layout/ListFold.swift` and `Core/UI/Components/ShowMoreControls.swift`;
`App/AppDependencies+CoachingPane.swift`; `Config/AppBranding+SessionProposals.swift`,
`AccessibilityIdentifiers+SessionProposals.swift`, `DesignTokens+SessionProposals.swift`,
`AppBranding+CoachingRecent.swift`, `AccessibilityIdentifiers+CoachingRecent.swift` and
`AppConfig+CoachingRecent.swift`. For the notes: `Models/SessionNotesContent.swift`,
`ViewModels/SessionNotesViewModel.swift`, `Views/SessionNotesSection.swift` and `SessionNotesSheet.swift`;
`App/AppDependencies+SessionNotes.swift`; `Config/AppBranding+SessionNotes.swift`,
`AccessibilityIdentifiers+SessionNotes.swift` and `DesignTokens+SessionNotes.swift`. For the conversation and
the inbox: in `Features/Chat` `Services/BookingSideReader.swift` and `Implementations/MockBookingRows.swift`; in
`Features/Inbox` `Models/BookingNoticePayload+SessionChanges.swift`; `App/AppDependencies+BookingSide.swift`.
Changed: `Core/Errors/AppError.swift` (three cases), `ErrorMessageMapper.swift` (the transport's cases behind
the session's arm) and `ErrorMessageMapper+Coaches.swift` (a sixth switch; `.bookingNotActive` reworded);
`Core/Networking/APIFailureMapping.swift` (three codes); `Core/Push/Models/NotificationKind.swift` (a doc
comment); in `Features/Coaches` `Models/Booking.swift` (`proposal`, `notes`, the copies a proposal and the
notes make; `startsAt` and `endsAt` settable by them), `BookingRequest.swift` (`describes(_:askedFor:)`),
`CoachPayloads.swift` (three bodies), `CoachesSegment.swift`, `CoachingAgenda.swift` (`proposals`, `recent`,
`toAnswerCount`), `CoachingTodayRow.swift`, `SessionAction.swift` (`newTime`, two confirmations),
`SessionsAgenda.swift` (`toAnswer`), `SlotCalendar.swift` (`isOpen`, `isUnheld`) and `WeekGrid.swift` (the
`proposed` cell); `Interfaces/BookingRepository.swift` and `BookingWriting.swift`;
`Implementations/BookingWriter.swift` (`write` and what its extension reaches went internal; a refusal a
repeat earns), `RemoteBookingRepository.swift`, `MockCoachRepository.swift` with `+Bookings` and `+MyCoach`,
`MockCoachFixtures.swift` with `+Bookings`; `ViewModels/CoachScheduleViewModel.swift` with `+Request` (what the
shared picker reads), `CoachingDashboardViewModel.swift` (the list behind `bookings`, `waitingCount(at:)`),
`CoachingScheduleViewModel.swift` with `+Cells` and `SessionPageViewModel.swift` (`take(_:)`, `onNewTime`; the
questions moved to `+Confirmations`); `Views/CoachDestinationsModifier.swift`, `CoachScheduleBar.swift`,
`CoachScheduleView.swift` and `CoachWeekGridView.swift` (the grid through the shared picker, the proposed
cell), `CoachesView.swift` (`CoachPanePicker`), `CoachingCards.swift`, `CoachingDashboardView.swift`,
`CoachingScheduleView.swift`, `CoachingTodayLine.swift`, `MySessionsView.swift`, `NextSessionCard.swift`,
`SessionCard.swift`, `SessionPageActions.swift`, `SessionPageContent.swift` and `SessionPageView.swift`; in
`Features/Chat` `Models/BookingEvent.swift`, `BookingRef.swift`, `BookingRef+Update.swift` and
`ChatMessage+BookingSide.swift` (`bookingSide(of:)` optional, `supersede(_:)` for `holdCancellation(of:)`),
`Views/BookingRowView.swift`, `BookingUpdateCard.swift` and `BookingCardSurface.swift`,
`Implementations/MockChatRepository.swift` with `+Bookings`; in `Features/Inbox` `Models/InboxItem.swift`,
`InboxItem+Caption.swift` and `BookingNoticePayload.swift`, `ViewModels/InboxViewModel.swift` (the identity),
`Views/InboxItemRow.swift` with `+Bookings`, `Implementations/MockInboxFixtures+Bookings.swift`;
`App/AppDependencies+Coaches.swift` (the coach-side writer and its ledger; the two Coaching factories moved to
`+CoachingPane`), `AppDependencies+Inbox.swift` and `AppDependencies+Sessions.swift` (`onNewTime`);
`Config/AccessibilityIdentifiers+Coaches.swift` (a doc comment), `AppBranding+BookingUpdates.swift` and
`AppBranding+Notifications.swift`; `Localizable.xcstrings` (51 keys in, three out, 1,183 to 1,231).
`scripts/ci.sh` did not change. Tests, new: in `lilyTests/Coaches/` `BookingProposalRulesTests.swift`,
`BookingSessionChangeCodingTests.swift`, `SessionChangeRequestTests.swift`, `BookingWriterProposalTests.swift`,
`BookingWriterStaleAnswerTests.swift`, `BookingWriterNotesTests.swift`, `CoachSideAnswersTests.swift`,
`MockProposalRulesTests.swift`, `MockProposalAnswerTests.swift`, `MockProposalNamedAnswerTests.swift`,
`MockNotesRulesTests.swift`, `MockMoveSlotsTests.swift`, `MockSessionChangeFixtureTests.swift`,
`NewTimeViewModelTests.swift`, `NewTimeRefusalTests.swift`, `SlotCalendarNewTimeTests.swift`,
`SessionPageProposalTests.swift`, `SessionPageProposalOutcomeTests.swift`, `SessionPageHandOverTests.swift`,
`SessionNotesDraftTests.swift`, `SessionNotesContentTests.swift`, `SessionNotesViewModelTests.swift`,
`SessionNotesRemovalTests.swift`, `SessionNotesCompositionTests.swift`, `ListedProposalTests.swift`,
`CoachingAgendaProposalTests.swift`, `CoachingAgendaRecentTests.swift`, `CoachPaneCountsTests.swift`,
`CoachingScheduleProposalTests.swift`, `WeekGridProposalTests.swift`, `BookingSessionChangeNoticeTests.swift` and
`BookingSessionChangeNoticeTimeTests.swift`; in `lilyTests/Chat/` `BookingSessionChangeRowTests.swift`,
`BookingSideReaderTests.swift`, `MockChatRepositorySessionChangeRowsTests.swift` and
`MockProposalEndingRowsTests.swift`; `lilyTests/UI/ListFoldTests.swift`;
`lilyTests/App/AppDependenciesNewTimeTests.swift` and `AppDependenciesNewTimeMoveTests.swift`; in
`lilyTests/Support/` `CoachHarness.swift`, `NewTimeHarness.swift`, `SessionChangeDoubles.swift`,
`SessionNotesDoubles.swift` and `MockConversations.swift`; changed with the phase, by additions or to follow a
signature or a fixture: `BookingNoticeTests`, `CoachesConfigTests`, `CoachingDashboardViewModelTests`,
`CoachingDashboardPreloadTests`, `MySessionsViewModelTests`, `SessionActionTests`, `SessionPageViewModelTests`,
`SessionsAgendaTests`, `MockBookingRulesTests`, `MockCoachFixtureTests`, `MockCoachRepositoryTests`,
`MockRequestCapsTests`, `BookingUpdateRowTests`, `BookingUpdateCardTests`, `MockChatRepositoryBookingRowsTests`,
`AppErrorCases`, `BackendErrorCodeTests`, `AppDependenciesCoachTests`, `AppDependenciesCoachNoticeTests`,
`AppDependenciesInboxTests`, `AppDependenciesSessionPageTests`, and in `Support/` `BookingUpdateSamples`,
`CoachDoubles` (`CoachHarness` moved to its own file), `CoachNoticeSamples`, `CoachScheduleHarness`,
`CoachingHarness`, `GroupViewModelDoubles`, `MockCoachWorld` and `SessionDoubles`. UI files, new:
`lilyUITests/LilyCoachBookingTests+NewTime.swift`, `+NewTimeTold.swift`, `+Notes.swift` and `+ToAnswer.swift`,
`LilyCoachingTests+NewTime.swift`, `+Notes.swift` and `+Recent.swift`, `LilyUITestCase+CoachPanes.swift`; changed,
for the pane helper and the fixtures: `LilyCoachBookingTests.swift` with `+ChatCards`, `+MeetingPoint`,
`+RequestSent` and `+Session`, `LilyCoachReviewTests.swift`, `LilyCoachesTests.swift` with `+Link`,
`LilyCoachingTests.swift` with `+ApproveInvite`, `+Becoming`, `+ChatCards` and `+Pane`,
`LilyIPadTests+Coaches.swift`, `LilyProfileTests+Coaching.swift`, `LilySmokeTests+NextSession.swift` and
`LilyUITestCase+CoachDoors.swift`. Three throwaway files with `Scratch` in their name are in `lilyUITests/` as
this is written and go before the gate (`build-test-and-simulator.md`, same date; gone by the evening of
2026-12-12). No file was renamed or
deleted.

**The coaches round's fourth phase (2026-12-12; session packs; the why in `coaches.md` ("Phase 4"), `chat.md`,
`inbox-people-and-push.md`, `auth-and-backend.md`, `localization.md` and `build-test-and-simulator.md`, same
date), each added to its line above.** Uncommitted when this was written, over the first three phases'
uncommitted tree; the list is `phase4-files.txt` in the round's reviews folder
(`~/.claude/projects/<project>/reviews/2026-12-11-coaches/`), 62 new files under `lily/`, 52 under
`lilyTests/` and five under `lilyUITests/`. New, for the data and the writes: in `Features/Coaches`
`Models/OfferPack.swift`, `OfferPackDraft.swift`, `SessionPack.swift` (with `PackOffer` and `PackStatus`),
`SessionPack+Left.swift` and `PackRequest.swift`, `Interfaces/PackRepository.swift`, `PackWriting.swift`,
`PacksStore.swift` and `PackRequestKeeping.swift`, `Implementations/RemotePackRepository.swift`,
`PackWriter.swift`, `AnsweredWrite.swift` (the frame a booking's and a pack's write both run in),
`SnapshotPackRequestLedger.swift`, `MockCoachRepository+Packs.swift` and `+PackRules.swift` and
`MockCoachFixtures+Packs.swift`, `State/MyPacksStore.swift`; `Config/AppConfig+Packs.swift`;
`App/AppDependencies+Packs.swift`; `Core/Foundation/String+Unbroken.swift`. For the coach's side:
`Models/CoachOfferPackSummary.swift`, `CoachOffer+SavingText.swift`, `CoachingPacks.swift` and
`CoachingToAnswer.swift`, `ViewModels/CoachingPacksViewModel.swift` and `CoachingPaneReads.swift`,
`Views/CoachOfferPacksSection.swift`, `CoachingPackViews.swift` and `PackLeftMeter.swift`;
`Config/AppBranding+CoachPacks.swift` and `AccessibilityIdentifiers+CoachPacks.swift`. For the person who books:
`Models/PackFacts.swift`, `PackQuestion.swift` and `MyPackListing.swift`, `Services/MySessionsRefresh.swift`,
`ViewModels/PackRequestViewModel.swift`, `MyPacksViewModel.swift` and `CoachScheduleViewModel+Pack.swift`,
`Views/CoachOfferPackRows.swift`, `PackRequestSheet.swift`, `PackRequestSentPage.swift`, `MyPacksSection.swift`
and `CoachPageBar.swift`; `App/AppDependencies+PlayerPacks.swift`; `Config/AppBranding+PlayerPacks.swift`,
`AccessibilityIdentifiers+PlayerPacks.swift`, `DesignTokens+PlayerPacks.swift` and `AppConfig+PlayerPacks.swift`.
For the conversation, the inbox and push: in `Features/Chat` `Models/PackRef.swift`, `PackRef+Update.swift` and
`PackEvent.swift`, `Views/PackRowView.swift` and `PackUpdateCard.swift`, `Implementations/MockPackRows.swift`; in
`Features/Inbox` `Models/PackNoticePayload.swift`, `Interfaces/PackNoticeOpening.swift` and
`Views/InboxItemRow+Packs.swift`; in `Features/Coaches` `Models/BookingRole+NoticePane.swift`;
`App/AppDependencies+PackNotices.swift`; `Config/AppBranding+PackUpdates.swift`,
`AccessibilityIdentifiers+PackUpdates.swift` and `AppConfig+PackNotices.swift`.
Changed: `Core/Changes/StoreLoader.swift` (a load made quietly), `Core/Errors/AppError.swift` (nine cases),
`ErrorMessageMapper.swift` (the nine on the coaches arm) and `ErrorMessageMapper+Coaches.swift` (a seventh
switch), `Core/Networking/APIFailureMapping.swift` (seven codes, `saysTheRouteIsMissing`,
`sendIfServed(_:failingWith:)`), `Core/Push/Models/NotificationKind.swift` and `PushPayload.swift`
(`PushTap.pack(id:role:)`) and `Core/Push/PushCoordinator.swift`, `Core/Realtime/RealtimeSessionController.swift`
with `+Routing` (a session's or a pack's row of a room that is not open records a change of the coaches'
lists); in `Features/Coaches` `Models/Booking.swift` (`packId`, `packSessions`), `BookingRequest.swift`
(`packID`), `Coach.swift` (`CoachOffer.packs`), `CoachOfferDraft.swift` (`packs` and their issues),
`CoachDraft.swift`, `CoachPageOffer.swift`, `CoachPayloads.swift`, `CoachDestinations.swift` and
`CoachingAgenda.swift` (the request's line with facts that keep to one line),
`Interfaces/BookingNoticeOpening.swift`, `Implementations/BookingWriter.swift` (its writes through
`AnsweredWrite`; a pack's count moved with its session), `MockCoachRepository.swift` with `+Bookings` and
`+MyCoach`, `MockCoachFixtures.swift` with `+Bookings`, `Services/BookingNoticeOpener.swift`,
`State/MyCoachStore.swift`, `ViewModels/ApproveInviteViewModel.swift`, `CoachPageViewModel.swift`,
`CoachPaneCounts.swift`, `CoachScheduleViewModel.swift` with `+Request` and `CoachingDashboardViewModel.swift`,
`Views/ApproveInviteSheet.swift`, `CoachOfferViews.swift`, `CoachPageSections.swift`, `CoachPageView.swift`,
`CoachRequestSheet.swift`, `CoachScheduleBar.swift`, `CoachScheduleView.swift`, `CoachWizardPreviewPage.swift`,
`CoachesView.swift`, `CoachingCards.swift`, `CoachingDashboardView.swift`, `MySessionsView.swift`,
`NextSessionCard.swift`, `RequestSentPage.swift`, `SessionCard.swift` and `SessionPageHeader.swift`; in
`Features/Chat` `Models/MessageKind.swift` (`packUpdate`, `isCoachingNote`), `ChatMessage.swift`,
`ChatTimeline.swift`, `SystemRowContent.swift` and `SystemRowLinks.swift`, `ViewModels/ChatViewModel+Live.swift`,
`Views/ChatRowView.swift`, `SystemMessageRow.swift`, `BookingRowView.swift`, `BookingRequestCard.swift`,
`BookingUpdateCard.swift` and `BookingCardSurface.swift`, `Implementations/MockChatRepository.swift` with
`+Bookings`; in `Features/Inbox` `Models/InboxItem.swift` (the four pack kinds and their payload),
`InboxItem+Caption.swift`, `BookingNoticePayload.swift` with `+SessionChanges`,
`ViewModels/InboxViewModel.swift`, `Views/InboxItemRow.swift`, `Implementations/MockInboxFixtures+Bookings.swift`;
`App/AppDependencies.swift` with `+Coaches`, `+CoachingPane`, `+GroupMocks`, `+Inbox` and `+Repositories`;
`Config/AppBranding+Notifications.swift`; `Localizable.xcstrings` (the keys are counted in `localization.md`,
same date). `scripts/ci.sh` did not change. Tests, new: in `lilyTests/Coaches/` `PackCodingTests.swift`,
`OfferPackTests.swift`, `OfferPackDraftTests.swift`, `SessionPackRulesTests.swift`, `SessionPackLineTests.swift`,
`CoachOfferPackSummaryTests.swift`, `PackRoutesTests.swift`, `PackRefusalCopyTests.swift`, `PackWriterTests.swift`,
`PackWriterOutcomeTests.swift`, `BookingWriterPackTests.swift`, `BookingWriterPackCountTests.swift`,
`MyPacksStoreTests.swift`, `MockOfferPacksTests.swift`, `MockPackRulesTests.swift`,
`MockPackBackendRulesTests.swift`, `MockPackSessionTests.swift`, `MockPackFixtureTests.swift`,
`PackRequestViewModelTests.swift`, `PackRequestRepeatTests.swift`, `CoachPagePacksTests.swift`,
`CoachSchedulePackTests.swift`, `CoachSchedulePackReadTests.swift`, `MyPacksViewModelTests.swift`,
`MyPacksStaleCardTests.swift`, `MySessionsRefreshTests.swift`, `CoachProfileEditorPackTests.swift`,
`CoachingPacksTests.swift`, `CoachingPacksViewModelTests.swift`, `CoachingPacksRefusalTests.swift`,
`CoachingToAnswerTests.swift` and `CoachingPaneReadsTests.swift`; `Chat/PackUpdateRowTests.swift`,
`PackUpdateCardTests.swift` and `MockChatRepositoryPackRowsTests.swift`; `Inbox/PackNoticeTests.swift` and
`PackNoticeOpenerTests.swift`; `Push/PackPushTests.swift`; `Realtime/RealtimeCoachingRowRoutingTests.swift`;
`Changes/StoreLoaderQuietTests.swift`; `Foundation/StringUnbrokenTests.swift`;
`Localization/PackPluralCatalogTests.swift`; `App/AppDependenciesPackTests.swift`,
`AppDependenciesPlayerPackTests.swift`, `AppDependenciesCoachPackTests.swift` and
`AppDependenciesPackNoticeTests.swift`; `Support/PackSamples.swift`, `PackUpdateSamples.swift`, `PackDoubles.swift`,
`PlayerPackDoubles.swift`, `CoachingPackDoubles.swift` and `PackNoticeDoubles.swift`. Changed:
`AppDependenciesCoachTests`, `AppDependenciesInboxTests`, `AppDependenciesNewTimeMoveTests`,
`BookingUpdateCardTests`, `ApproveInviteViewModelTests`, `BookingNoticeTests`,
`BookingSessionChangeNoticeTests`, `CoachPaneCountsTests`, `CoachingDashboardPreloadTests`,
`CoachingDashboardViewModelTests`, `MockInvitationRulesTests`, `MockMoveSlotsTests`, `MyCoachStoreTests`,
`AppErrorCases`, `BackendErrorCodeTests`, and in `Support/` `CoachDoubles`, `CoachFixtures`,
`CoachScheduleHarness`, `CoachingHarness`, `GroupViewModelDoubles`, `MockCoachWorld` and `RealtimeHarness`. UI
files, new: `lilyUITests/LilyCoachesTests+Packs.swift`, `LilyCoachBookingTests+Packs.swift` and
`+PackCards.swift`, `LilyCoachingTests+Packs.swift` and `+PackCards.swift`; changed, for the counts under "To
answer" and two shared steps: `LilyCoachBookingTests.swift`, `LilyCoachesTests.swift`, `LilyCoachingTests.swift`
with `+ApproveInvite` and `+Pane`. No file was renamed or deleted.

**The fourth phase's look after the screenshots (2026-12-13; the why in `coaches.md` ("Phase 4, the look after
the screenshots"), `chat.md`, `inbox-people-and-push.md`, `localization.md` and `build-test-and-simulator.md`,
same date), each added to its line above.** Uncommitted when this was written, over the four phases'
uncommitted tree. New: one file, `lilyTests/Coaches/CoachingPackChatTests.swift`; none under `lily/` or
`lilyUITests/`. Added to files that existed: the view `CoachPriceNote` in
`Features/Coaches/Views/CoachOfferPackRows.swift`, and a second way to make `CoachingChatButton`,
`init(packRequest:viewModel:)`, in `Views/CoachingCards.swift`. Changed, by the files' modification times on that morning: in `Features/Coaches`
`Models/PackFacts.swift` (`OfferPack.termsLine` in the place of `requestLine`, `termsLine(sessions:price:)`,
`Booking.packLine` on one line), `CoachOffer+SavingText.swift` (`savingNote(percent:)`),
`CoachOfferPackSummary.swift`, `CoachingPacks.swift` and `MyPackListing.swift`,
`Interfaces/SessionMessaging.swift` and `Services/SessionMessenger.swift` (`offersChat(with:)`,
`conversation(with:)`), `ViewModels/CoachingDashboardViewModel+Answers.swift`, `Views/CoachingPackViews.swift`,
`CoachingCards.swift`, `CoachingDashboardView.swift`, `MyPacksSection.swift`, `PackRequestSentPage.swift`
(`PackFactLines.countIdentifier`), `PackRequestSheet.swift`, `CoachOfferPacksSection.swift`,
`CoachOfferViews.swift`, `CoachOfferPackRows.swift` and `CoachPageSections.swift`; in `Features/Chat`
`Models/PackRef+Update.swift` (`offerLine`; `updateSentence` removed), `Views/PackUpdateCard.swift` and
`PackRowView.swift`; in `Features/Inbox` `Models/PackNoticePayload.swift`, `InboxItem+Caption.swift` and
`Views/InboxItemRow+Packs.swift`; `App/AppDependencies+CoachingPane.swift` (its comment names the pack
request's chat; the factory's arguments are as they were);
`Config/AppBranding+CoachPacks.swift`, `AppBranding+PlayerPacks.swift`, `AppBranding+PackUpdates.swift`,
`AccessibilityIdentifiers+CoachPacks.swift` (`coachingPackChat(_:)`) and `DesignTokens+PlayerPacks.swift` (its
comments); `Localizable.xcstrings` (the keys are counted in `localization.md`, same date). `scripts/ci.sh` did
not change. Tests changed: in `lilyTests/Coaches/` `SessionPackLineTests`, `CoachOfferPackSummaryTests`,
`CoachingPacksTests`, `SessionMessengerTests`, `MyPacksViewModelTests` and `ApproveInviteViewModelTests`,
`Chat/PackUpdateCardTests` and `PackUpdateRowTests`, `Inbox/PackNoticeTests`, and `Support/ApproveInviteDoubles`
(`NoChatMessaging` meets the protocol's two new requirements). UI files changed:
`lilyUITests/LilyCoachingTests+Packs.swift` (one walk more), `LilyCoachingTests+PackCards.swift`,
`LilyCoachBookingTests+Packs.swift` and `+PackCards.swift`, `LilyCoachesTests+Packs.swift`. No file was renamed
or deleted.

**The owner's corrections of 2026-12-13 after the coaches round on a phone (the why in `design-and-ui.md`,
`events.md`, `groups.md`, `profile-and-feedback.md`, `shell-and-navigation.md`, `auth-and-backend.md`,
`coaches.md`, `chat.md`, `inbox-people-and-push.md`, `localization.md` and `build-test-and-simulator.md`, same
date), each added to its line above.** Uncommitted when this was written, over `6674ffa`. A new folder:
`lily/Core/UI/Implementations/` (`SharePresenter.swift`, `WindowShareStage.swift`), beside
`Core/UI/Interfaces/SharePresenting.swift` and `ShareStage.swift`. New in `Core/UI/Components`:
`ActiveFilterSection.swift`, `CardButtonStyle.swift`, `CardButtonsRow.swift`, `FoldHeading.swift`,
`FoldedTypePicker.swift`, `OpenableCard.swift`, `OutlinedMark.swift`, `ShareAnchorMark.swift`,
`ShareButton.swift`, `TypeBubble.swift`, `TypeBubblePicker.swift` and `TypeSelection.swift`; in
`Core/UI/Layout`: `CardsSettle.swift`. New in `Config`: `AccessibilityIdentifiers+FoldedTypes.swift` and
`+SessionCards.swift`, `AppBranding+Fold.swift` and `+SessionCards.swift`, `AppConfig+CoachArea.swift` and
`+SessionCards.swift`, `DesignTokens+ActiveFilter.swift`, `+SessionCards.swift`, `+Sharing.swift` and
`+TypeBubbles.swift`. New in `Features/Coaches`: `Models/Booking+Venue.swift`, `Coach+Venue.swift`,
`CoachAreaDraft.swift`, `CoachDraft+Spot.swift`, `CoachPageShare.swift`, `FindFilterForm.swift`,
`KeptWeeks.swift`, `NamedArea.swift`, `RequestSheetHeight.swift`, `SessionCancelQuestion.swift` and
`SessionStanding.swift`; `Services/StartsFlight.swift`; `ViewModels/CoachPageArea.swift`,
`CoachPageViewModel+Area.swift`, `CoachProfileEditor+Area.swift`, `CoachScheduleViewModel+Starts.swift` and
`NewTimeViewModel+Starts.swift`; `Views/CoachPlaceViews.swift`, `CoachWeekPager.swift`,
`FoldedSessionsSection.swift` and `SessionOpenCard.swift`. New elsewhere under `lily/`:
`Features/Events/Models/ExploreListTop.swift`, `Features/Inbox/Implementations/MockCoachingNotices.swift`,
`Features/Profile/Interfaces/SessionHistoryReading.swift`, `Implementations/SessionHistoryReader.swift`,
`Models/ActivitySession.swift` and `Views/ActivitySessionsSection.swift`.
Deleted, each with a successor in another place: `Core/UI/Components/FilterLineBar.swift` (its job is
`ActiveFilterSection.swift`'s) and `Features/Interests/Views/InterestBubble.swift` (the bubble moved to
`Core/UI/Components/TypeBubble.swift` under a new name, its tokens from `DesignTokens+Interests.swift` to
`DesignTokens+TypeBubbles.swift` as `typeBubble…`, with `Symbols.anyType` out of `DesignTokens+Create.swift`).
Gone without a file: `WizardTypeCard` and the tokens `wizardTypeColumns` and `wizardTypeCardHeight`,
`TypeSearchNoMatch`, `DropdownPanel`'s `accessory` and `scrolls`, `EventTypeChipSubset`'s single-choice
overload, `InterestsPicker.prefersChips`, `DesignTokens.Layout.slotBarFade`, and the identifiers `filter-line`,
`filter-line-text`, `filter-line-reset` (now `active-filter`, `active-filter-open`, `active-filter-reset`),
`coach-place-detail` and `coaching-person-<id>`. Changed outside `lily/`: `lily.entitlements`
(`applinks:iskra.red` before `applinks:api.iskra.red`). `scripts/ci.sh` did not change: no UI test class was
added.
Unit tests, new: in `lilyTests/App` `AppDependenciesActivityTests` and `AppDependenciesSharingTests`; in
`Chat` `BookingExpiredRowTests`, `BookingWithdrawnRowTests`, `MockChatRepositoryLapseRowTests` and
`MockWithdrawnRequestTests`; in `Coaches` `CoachDraftPlaceTests`, `CoachDraftVenueNameTests`,
`CoachPageAreaTests`, `CoachPageShareTests`, `CoachScheduleReadsTests`, `CoachScheduleWeeksTests`,
`CoachStoredSpotTests`, `CoachVenueCodingTests`, `CoachVenueSpotTests`, `FindFilterFormTests`, `KeptWeeksTests`,
`MockCoachVenueTests`, `MockLapseRulesTests`, `MySessionsFoldTests`, `NewTimeWeeksTests`,
`RemoteCoachVenueTests`, `RequestSheetHeightTests`, `SessionVenueTests` and `WeekPagerTests`; in `Events`
`ExploreListTopTests`; in `GroupChats` `InviteLinkShareRequestTests`; in `Inbox` `BookingWithdrawnNoticeTests`,
`MockCoachingNoticesTests`, `UntoldChangeNoticeOpeningTests` and `UntoldChangeNoticeTests`; in `Navigation`
`LinkHostsRoutingTests`; in `Profile` `ActivitySessionTests`, `ActivitySessionsRetryTests`,
`ActivityViewModelSessionsTests`, `SessionHistoryReaderTests` and `SessionHistoryUnreadTests`; in `Realtime`
`RealtimeUnpromptedRowRoutingTests`; in `System` `CalendarEventEditorTests`; in `UI` `CardControlTokensTests`,
`SharePresenterTests`, `TypeBubbleSizeTests`, `TypeSelectionTests` and `WindowShareStageTests` (hosted, on a
window of its own); in `Support` `ActivityDoubles`, `CoachVenueSamples`, `HeldCoachRepository`, `ShareDoubles`
(`FakeShareStage`, `ShareStageStand`, `settleOnScreen`), `UntoldChangeSamples` and `WithdrawnRequestSamples`.
UI test files, new, every one an extension of an existing class: `LilyCoachBookingTests+Cards.swift`,
`+Venue.swift`, `+Weeks.swift` and `+Withdrawal.swift`; `LilyCoachesTests+ActiveFilter.swift`,
`+FormerHostLink.swift` and `+Share.swift`; `LilyCoachingTests+Cards.swift`, `+Sports.swift`,
`+SystemShare.swift` and `+Venue.swift`; `LilyDiscoverTests+TypePanel.swift`;
`LilyGroupChatTests+FormerHostLink.swift`; `LilyIPadTests+Share.swift`; `LilyProfileTests+Sessions.swift`;
`LilySmokeTests+ActiveFilter.swift`; and the helpers `LilyUITestCase+Filter.swift` (`chooseSport`),
`+SessionFolds.swift` (`openSessionsFold`) and `+SystemShare.swift` (`systemShare`,
`assertTheSystemShareIsUp`, `closeTheSystemShare`). No file was renamed in place. The files that only changed
are `git status --short` of that tree, kept as
`~/.claude/projects/<project>/reviews/2026-12-13-corrections/files.txt`. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

**The same round after the judges' fix waves (2026-12-14; the why in `design-and-ui.md`, `events.md`, `groups.md`,
`profile-and-feedback.md`, `shell-and-navigation.md`, `coaches.md`, `localization.md` and
`build-test-and-simulator.md`, same date), each added to its line above.** Compared with the list of 2026-12-13
by `git status --short`: twenty-two new files (nine under `lily/`, eleven unit suites, two UI test files),
none renamed, moved or deleted. New under `lily/`: `Core/UI/Components/LineCapsule.swift`
(the outline of a mark or a card's control: a capsule round one line, one line's rounding round more);
`Core/UI/Layout/FootHold.swift` (`FootHold` and `HeldFootLayout`: a column that grows shorter keeps the height
that keeps its page where it is), `DropdownPanelRoom.swift` (how tall a dropdown panel may stand above the
screen's foot) and `PresentedFromToolbar.swift` (`presentedFromToolbar()`, which resets the image scale a bar
hands to what it presents); `Config/AppBranding+PlaceRow.swift` (`spotSetOnMap`);
`Features/Create/Models/PlaceMapRowText.swift` (what a pick-on-map row says, as a value);
`Features/Coaches/Views/CoachStartsGrid.swift` (the starts of one week to pick from, drawn again only when its
grid or the choice changed), `CoachStartsPage.swift` (one week as one of the pager's pages, with
`CoachStartsPageContent`) and `CoachWeekStarts.swift` (what a week holds, one state fading into the next, with
`CoachStartsLegend`). Types that joined existing files: `LineHighLabelStyle` and the private `AsWideAsTall`
(`CardButtonStyle.swift`), `AnyTransition.afterCardsSettle` (`CardsSettle.swift`; renamed `withCardsSettle`
2026-12-15),
`HoneycombArrangement.Columns` (`HoneycombArrangement.swift`), `EnvironmentValues.standsOnGlass`
(`GlassModifiers.swift`), `lilyChipMetrics()` and `lilyLargeChipMetrics()` (`ChipModifiers.swift`),
`FirstFoldedCard` (`FoldedSessionsSection.swift`). Existing files changed that the list of 2026-12-13 did not
hold: `Core/UI/Components/ChipModifiers.swift`, `ChoiceChip.swift`, `GlassModifiers.swift` and
`TypeSearchField.swift`, `Features/Coaches/Services/BookingNoticeOpener.swift`,
`Features/Groups/Views/DiscoverGroupsView.swift` and `Features/Tournaments/Views/DiscoverTournamentsView.swift`
(both hand their bottom safe area to the type filter's button). Gone without a file: the catalog key "Place
agreed with the coach" with `AppBranding.Coaches.Place.agreedWithCoach`. Unit suites, new: in `lilyTests/Coaches`
`BookingNoticeOpenerReadTests`, `CoachAreaFieldTests`, `CoachScheduleLandingTests` and `CoachStartsPageTests`; in
`Create` `PlaceMapRowTextTests`; in `UI` `CardControlLayoutTests`, `DropdownPanelRoomTests`, `FootHoldTests`,
`HeldFootLayoutTests`, `LineCapsuleTests` and `TypeBubbleNameFitTests`. Test files changed that the list did not
hold: `lilyTests/App/AppDependenciesRequestSentTests.swift`, `lilyTests/Coaches/CoachRequestCountTests.swift`,
`CoachScheduleRequestTests.swift` and `OfferChangedTests.swift`,
`lilyUITests/LilyCoachBookingTests+NewTime.swift`. UI test files, new: `LilySmokeTests+TypeChips.swift` (the
sport chips are one height at the largest text size) and the helper `LilyUITestCase+CardControls.swift`
(`drawnFrame(ofCardControl:)` (renamed `drawnFrame(ofRoomedControl:)` 2026-12-24), `tapJustOver(cardControl:by:)`). `scripts/ci.sh` did not change.
Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

**The same round after its last fix wave (2026-12-15; the why in `design-and-ui.md`, `events.md`, `groups.md`,
`profile-and-feedback.md`, `build-test-and-simulator.md` and `coaches.md`, same date).** Compared again with
`git status --short`: six files are new since the list of 2026-12-14, all of them tests, and nothing was
moved or deleted. No file was added under `lily/`. Unit suites, new: in `lilyTests/Coaches`
`MySessionsCancelQuestionTests` and `SessionPageCancelQuestionTests` (a cancel is sent only while the booking
still stands as it stood when asked); in `lilyTests/Location` `CoreLocationGeocoderRequestTests` (the area's
name is asked in the app's language); in `lilyTests/UI` `ActiveFilterLeaveTests` (Reset's moment on the
filter's section, and what calls it off) and `CardsSettleTests` (hosted: `cardsSettle(on:over:)` on a drawn
scrolling page). UI test file, new: `lilyUITests/LilyEventEditTests+TypeSearch.swift` (an extension of
`LilyEventEditTests`, so it needs no shard of its own: the wizard's type search, and the helper the edit
form's walk calls). Types that joined existing files: `HeldFoot` and `FootReleases` (`FootHold.swift`),
`ActiveFilterLeave` and `EnvironmentValues.filterFormIsUp` (`ActiveFilterSection.swift`);
`AnyTransition.afterCardsSettle` is now `withCardsSettle` (`CardsSettle.swift`). Existing files changed that
the two lists above did not hold: `lily/Core/Changes/StoreLoader.swift` (`takeUntoldFailure()`),
`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift` (`openRow(of:as:from:)`),
`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift` and `lilyTests/Changes/StoreLoaderQuietTests.swift`.
Neither catalog nor `scripts/ci.sh` changed since that list.
Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

**The improvements round (2026-12-15/16; the why in `design-and-ui.md`, `shell-and-navigation.md`,
`build-test-and-simulator.md` and `coaches.md`, that round's entries).** Compared with `git status --short`
over `2571a60`: twenty files are new, eleven under `lily/` and nine unit suites; nothing was moved or
deleted, and no UI test file, catalog or script was added. New under `lily/`:
`App/AppDependencies+CoachRequest.swift` (`CoachDependencies.makeRequestSheets(over:logger:)`, the root's
`requestSheet` and `packSheet`, and `makeCoachScheduleViewModel(for:)`, which moved here from
`AppDependencies+Coaches.swift`); `Core/UI/Layout/FrameAfter.swift` (`FrameAfter` and `nextFrame()`);
`Features/Coaches/Interfaces/RequestSheetRaising.swift`, `PackSheetRaising.swift` and
`RequestSheetStanding.swift` (how a page sees the sheet's host, and how the host sees what stands on it);
`Features/Coaches/Models/SentRequest.swift` (`SentRequest` and `SessionsLandingSection`);
`Features/Coaches/State/RequestSheetHost.swift` with `RequestSheetHost+Sessions.swift`
(`SessionRequestStanding`, `SessionRequestSheetHost`) and `RequestSheetHost+Packs.swift`
(`PackRequestSheetHost`); `Features/Coaches/Views/RequestSheetPresenter.swift` (`requestSheet(of:content:)`)
and `SessionsLandingReveal.swift` (`landingPlace(_:)`, `landingShows(_:on:then:)`). Unit suites, new: in
`lilyTests/Coaches` `FoldedSessionsSectionTests`, `PackSheetHostTests`, `RequestSheetHostTests`,
`RequestSheetPresenterTests`, `RequestSheetYieldTests`, `SentRequestTests` and `SessionsLandingRevealTests`;
in `lilyTests/Navigation` `AppNavigationRequestSheetTests`; in `lilyTests/UI` `FrameAfterTests`. A type that
joined an existing file: the private `FoldChevron` (`FoldHeading.swift`). Existing files changed, thirty-five:
under `lily/` `App/AppDependencies+Coaches.swift` and `+PlayerPacks.swift`, `Config/DesignTokens+Coaches.swift`
and `+SessionCards.swift`, `Core/Navigation/AppNavigation.swift` and `AppNavigation+Coaches.swift`,
`Core/UI/Components/FoldHeading.swift`, `Features/Coaches/ViewModels/CoachScheduleViewModel.swift`,
`CoachScheduleViewModel+Request.swift`, `MySessionsViewModel.swift` and `PackRequestViewModel.swift`, and
`Features/Coaches/Views/CoachDestinationsModifier.swift`, `CoachPageView.swift`, `CoachRequestSheet.swift`,
`CoachScheduleView.swift`, `CoachesTab.swift`, `FoldedSessionsSection.swift`, `MySessionsView.swift` and
`PackRequestSheet.swift`; under `lilyTests/` `App/AppDependenciesPlayerPackTests.swift` and
`AppDependenciesRequestSentTests.swift`, `Coaches/CoachRequestCountTests.swift`, `CoachScheduleLandingTests.swift`,
`CoachSchedulePackTests.swift`, `CoachScheduleRequestTests.swift`, `MySessionsFoldTests.swift`,
`OfferChangedTests.swift`, `PackRequestRepeatTests.swift` and `PackRequestViewModelTests.swift`,
`Support/CoachScheduleHarness.swift`, `PlayerPackDoubles.swift` and `Recorded.swift`, and `UI/ListFoldTests.swift`;
under `lilyUITests/` `LilyCoachesTests+Packs.swift` and `LilyUITestCase+RequestSent.swift`.
Verification: the round's gate of 2026-12-16, recorded in `build-test-and-simulator.md`

**The fix wave before `staging` was merged into `main` (2026-12-18; the why in `shell-and-navigation.md`,
`auth-and-backend.md`, `events.md`, `tournaments.md`, `localization.md`, `build-test-and-simulator.md`,
`coaches.md`, `chat.md` and `inbox-people-and-push.md`, same date), each added to its line above.** Uncommitted
when this was written, over `5db53a9`; compared with `git status --short --untracked-files=all`: sixty-five
files are new (eighteen under `lily/`, twenty-nine under `lilyTests/`, eighteen under `lilyUITests/`), fourteen
UI test files were deleted, every one of them moved to a new class, and no catalog or script was added. Two
new folders: `lily/Core/Navigation/Interfaces/` (`PlaceKeeping.swift`: `StandingPlace` and `PlaceKeeping`) and
`lily/Core/Navigation/Implementations/` (`ShellPlaceKeeper.swift`, `NoPlace.swift`), each with its contract
under `docs/egm/lily/Core/Navigation/`. New under `lily/`, besides those three:
`App/AppDependencies+Places.swift` (`places` and `makePlaces(identity:navigation:logger:)`);
`Core/Changes/AppStays.swift` (`AppStays` and `View.countsStays(_:)`); `Core/Foundation/String+Word.swift`
(`StringProtocol.words`); `Core/Navigation/AppNavigation+Place.swift` (`shownPath`, `showsCoachesRoot`,
`showsCoachesRoot(_:)`, `showCoachesRootUnlessShown(_:)`); `Features/Coaches/Interfaces/BookingWordGating.swift`
(`BookingHolding`, `BookingWordGating`) and `Features/Coaches/Implementations/BookingWordGate.swift`;
`Features/Coaches/Models/BookingStanding.swift` (`BookingCopy`, `BookingStanding`, `BookingsRead`,
`BookingStamps`) and `WrittenName.swift`; `Features/Coaches/Services/BookingReread.swift`;
`Features/Coaches/State/MyCoachStore+Hours.swift` (`setHours(_:on:)`, `resetHours(on:)`);
`Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift` and `SessionPageViewModel+Offers.swift`
(both out of main files at the type-body limit); `Features/Events/Models/MapPanelSelection.swift`;
`Features/Inbox/ViewModels/InboxViewModel+Notices.swift` (out of the main file, for the same limit);
`Features/Shell/Services/HomeLoads.swift`. Unit suites, new, twenty-seven: in `lilyTests/App`
`AppDependenciesOpenedLinkTests` and `AppRootStaysHostedTests` (the whole root view on a window under a
scene phase the test moves); in `lilyTests/Chat` `RoomMessageSenderReadMarkerTests` and
`SystemRowTapPlaceTests`; in `lilyTests/Coaches` `ApproveInvitationNameTests`, `BookingWordGateTests`,
`BookingWriterPackReplayTests`,
`CoachScheduleRepeatTests`, `CoachScheduleSentReadsTests`, `CoachScheduleUnreadPacksTests`,
`CoachWizardExitTests`, `CoachesAwaitedPlaceTests`, `CoachesRootReturnHostedTests`,
`CoachingDashboardWordTests`, `CoachingPaneQuestionsHostedTests`, `MyBookingsStoreRereadTests`,
`PackRequestSentPageTests`, `SessionPageOpenerCopyTests`, `SessionPageReturnHostedTests`,
`SessionPageReturnTests`, `SessionPageWordTests`
and `WrittenNameTests`; in `lilyTests/Localization` `SessionAwaitedCatalogTests`; in `lilyTests/Navigation`
`AwaitedAnswerCallerTests` and `ShellPlaceKeeperTests`; in `lilyTests/Push` `PushTapAtLaunchTests`; in
`lilyTests/Shell` `HomeLoadsTests`. Support files, new: `lilyTests/Support/CoachesRootHost.swift` (the Coaches
root of the mock coach on a phone's screen, in the stack the tab builds, with a scene phase the test moves:
what the three Coaches suites named "Hosted" stand on; `AppRootStaysHostedTests` takes its `Phase`
alone) and `PlaceDoubles.swift` (`ShellPlaceKeeper.init(over:identity:logger:)`,
the shell's check over a suite's `AppNavigation`). UI test files: two classes were split so that each fits a CI
shard (`UI_SHARDS` in `scripts/ci.sh`, nine shards since this wave). `LilyCoachSessionsTests.swift` is new, and
eight files moved to it from `LilyCoachBookingTests` under the same suffixes: `+Cards.swift`, `+ChatCards.swift`,
`+MeetingPoint.swift`, `+NewTime.swift`, `+NewTimeTold.swift`, `+Notes.swift`, `+Session.swift` and
`+ToAnswer.swift`. `LilyCoachSetupTests.swift` is new, and six files moved to it from `LilyCoachingTests`:
`+Becoming.swift`, `+Packs.swift`, `+Share.swift`, `+Sports.swift`, `+SystemShare.swift` and `+Venue.swift`.
Git sees each move as a deletion and a new file, the extension's class having changed with the name. Also new:
`LilySmokeTests+MapPagesFilter.swift` (the panel keeps its game when the filter is lifted) and the helper
`LilyUITestCase+MySessions.swift` (`openMySessions`, `session(with:in:)`, `calledOffSession(with:)`,
`cancelButton(of:)`); changed: `LilyCoachBookingTests.swift`, `LilyCoachingTests.swift`,
`LilyCoachingTests+ApproveInvite.swift`, `LilySmokeTests+Filter.swift` and `LilyUITestCase+CoachPanes.swift`.
No file was renamed in place and no folder was removed. The files that only changed, one hundred and
fifty-one: eighty-seven under `lily/` (sixteen in `App`, five in `Config`, one each in `Core/Localization`,
`Core/Location` and `Core/Push`, forty-two in `Features/Coaches`, seven in `Features/Chat`, four each in
`Features/Events` and `Features/Tournaments`, one each in `Features/GroupChats`, `Features/Groups`,
`Features/Inbox`, `Features/People` and `Features/Shell`, and `Localizable.xcstrings`, three keys added and two
removed), fifty-seven under `lilyTests/` (thirty-two in `Coaches`, twelve in `Support`, the rest in `App`, `Chat`,
`Events`, `Inbox`, `Localization`, `Location`, `Navigation`, `People` and `Tournaments`), the five UI test
files above, `scripts/ci.sh` and `.github/workflows/ci.yml`; their names are that tree's
`git status --short` over `5db53a9`.
Verification: the merge gate of 2026-12-18, recorded in `build-test-and-simulator.md`

Profile photos and a coach's photos, 2026-12-22 (the why in `photos.md`, same date). New: the folder `lily/Core/Media/`
with `Models/` (`RemotePhoto.swift`, `PhotoSpec.swift`, `PhotoUpload.swift`, `CropFrame.swift`), `Interfaces/`
(`PhotoPreparing.swift`, `PhotoUploading.swift`, `PhotoFetching.swift`, `PhotoCache.swift`, `PhotoLoading.swift`),
`Implementations/` (`ImagePhotoPreparer.swift`, `URLSessionPhotoUploader.swift`, `URLSessionPhotoFetcher.swift`,
`DiskPhotoCache.swift`, `CachedPhotoLoader.swift`, `MockPhotoStore.swift`, `MockPhotoArt.swift`), `Services/`
(`PhotoSender.swift`) and `Views/` (`RemotePhotoView.swift`, `PhotoLibraryPage.swift`, `CameraPage.swift`,
`PhotoCropScreen.swift`, `PhotoCropView.swift`, `PhotoViewer.swift`). Moved, git seeing each as a rename:
`Features/Chat/Services/ImageFile.swift` to `Core/Media/Services/` and `Features/Chat/Views/CameraPicker.swift` to
`Core/Media/Views/`. Types that moved to a file of their own, unchanged: `UploadTarget`, out of the chat's
`UploadTicket.swift` into `Core/Networking/Models/UploadTarget.swift`; the generic half of `AttachmentCacheFiles`,
out of `DiskAttachmentCache.swift` into `Core/System/LRUFiles.swift` as `LRUFiles`; the presigned PUT and its
progress delegate, out of `URLSessionAttachmentUploader.swift` into `Core/Networking/PresignedPut.swift`; the two
sends that map failures, out of `APIFailureMapping.swift` into `Core/Networking/APIClient+Failing.swift`; and
`CoachRating`, out of `Coach.swift` into `Features/Coaches/Models/CoachRating.swift`. Other new files under `lily/`:
in `App` `AppDependencies+Photos.swift` and `AppDependencies+CoachPhotos.swift`; in `Config` `AppConfig+Media.swift`,
`AppBranding+Photos.swift`, `DesignTokens+Photos.swift` and `AccessibilityIdentifiers+Photos.swift`; in `Core/Errors`
`PhotoFailure.swift` and `ErrorMessageMapper+Photos.swift`; in `Core/UI/Components` `ProgressLine.swift`; in
`Features/Coaches` `Interfaces/CoachPhotoWriting.swift`, `Implementations/MockCoachFixtures+Photos.swift` and
`MockCoachRepository+Photos.swift`, `Models/CoachPhoto.swift`, `PendingCoachPhoto.swift` and `PhotoLift.swift`,
`State/MyCoachStore+Photos.swift`, `ViewModels/CoachPhotosModel.swift` with `CoachPhotosModel+Queue.swift`, and
`Views/CoachPagePhotoViews.swift`,
`CoachPhotoGrid.swift`, `CoachPhotosScreen.swift` and `CoachWizardPhotoPages.swift`; in `Features/Profile`
`State/ProfileStore+Photo.swift`, `ViewModels/ProfilePhotoModel.swift`, and `Views/ProfilePhotoButton.swift` and
`ProfilePhotoScreen.swift`. Types that joined existing files: `AuroraLayout` and `AuroraPalette.contentRoles` in
`Core/UI/Effects/AuroraPalette.swift`, `StackedLabelStyle` in `Core/UI/Components/LabelStyles.swift`,
`CoachPhotoStep` in `Features/Coaches/Models/CoachDestinations.swift` and `ProfilePhotoStep` in
`Features/Profile/Models/ProfileDestinations.swift`. Test files, new: the folder `lilyTests/Media/`
(`CropFrameTests.swift`, `PhotoEncodingTests.swift`, `PhotoCacheAndLoaderTests.swift`, `PhotoWireTests.swift`,
`MockPhotoWorldTests.swift`),
`lilyTests/Profile/ProfilePhotoTests.swift` and `ProfilePhotoModelTests.swift`,
`lilyTests/Coaches/CoachPhotoWritesTests.swift`, `CoachPhotosModelTests.swift` with
`CoachPhotosModelTests+Failures.swift` and `CoachWizardPhotosTests.swift`, and
`lilyTests/Support/PhotoDoubles.swift`; UI test files, new: `LilyProfileTests+Photo.swift`,
`LilyCoachesTests+Photos.swift`, `LilyCoachSetupTests+Photos.swift` and the helper `LilyUITestCase+Photos.swift`.
The contracts are under `docs/egm/lily/Core/Media/`, one per folder, with the entries of this date in the contract
of every folder that changed.

The follow-up of the same day, 2026-12-22 (a profile photo's report, the viewer's zoom, photos in the privacy
copy; the why in `photos.md`). New under `lily/Core/Media/`: `Models/PhotoZoom.swift` and
`Views/PhotoViewerPage.swift`, the page `PhotoViewer.swift` now pages. No other file under `lily/` is new: the
report joined `Features/Groups/Models/Report.swift` and the files that already drew a person's profile and a
coach's page. Test files, new: `lilyTests/Media/PhotoZoomTests.swift`, `PhotoReportTests.swift` and
`PhotoPrivacyTests.swift`.

**The first fixes of the 2026-12-22 review (2026-12-23; the why in `build-test-and-simulator.md`, `chat.md` and
`auth-and-backend.md`, same date).** New under `lily/`: `Config/AppConfig+TestHost.swift` (the mark of a process
that hosts the unit tests), `Config/AppConfig+Decoding.swift` (the name of the decoder's note of dropped rows) and
`Core/Networking/Models/LossyRows.swift` (`LossyRows`, `DroppedRow`, `DroppedRows`, `BareRowList`,
`decodeRows(_:forKey:)`: a list read row by row). Test files, new: `lilyTests/App/LilyAppHostTests.swift`,
`lilyTests/Networking/LossyRowsTests.swift` and `lilyTests/Support/VideoFiles.swift` (a camera's clip written in
the test, and the personal metadata a video file carries).

**The password reset, below the screens (2026-12-23; the why in `auth-and-backend.md`, same date).** New under
`lily/`: `Core/Auth/SessionController+PasswordReset.swift` (asking for a reset, confirming it, a sign-up for an
address that has an account, and the code of one that was signed up before), `Core/Auth/Models/
PasswordResetOutcome.swift`, `Core/Errors/RecoveryFailure.swift` with its copy in `Core/Errors/
ErrorMessageMapper+Recovery.swift`, `Config/AppBranding+PasswordReset.swift` (the reset's copy on the email form)
and `Config/AppConfig+MockAuth.swift` (the mock's expired code and its two scripted addresses). No view is new: the
screens are the next step's. Test files, new: `lilyTests/Auth/AmplifyErrorMappingTests.swift` (the one test file
that imports Amplify), `CognitoAuthServiceResetTests.swift`, `MockAuthServiceResetTests.swift`,
`SessionControllerPasswordResetTests.swift` with `SessionControllerPasswordResetConfirmTests.swift`,
`SessionControllerExistingAccountTests.swift`, `lilyTests/SignIn/EmailSignInViewModelResetTests.swift` and
`EmailSignInViewModelExistingAccountTests.swift` (the two `...ExistingAccount...` files were deleted 2026-12-24
with the claim path, below); `lilyTests/Support/FakeAuthService.swift` holds the scripted
auth service, moved out of `TestDoubles.swift`, which was at its length.

**The password reset's screens (2026-12-23; the why in `auth-and-backend.md`, same date).** New under `lily/`:
`Features/SignIn/Views/EmailSignInView+Fields.swift` (the email form's fields, drawn by what a step holds: the
code's boxes, the email, the password with its rule; moved out of `EmailSignInView.swift`, which was at its
length, with `firstTapGrowsTheSheet`). Test files, new: `lilyTests/SignIn/EmailSignInViewModelPageTests.swift`
(when the page is held, and the reset step's footnote) and, in the UI class `LilySignInTests`,
`lilyUITests/LilySignInTests+Reset.swift` (the reset's walks, and `AuthIDs`: the form's identifiers and the mock
pool's codes and addresses, mirrored by hand) and `lilyUITests/LilySignInTests+ExistingAccount.swift` (a sign-up
for an address that has an account; deleted 2026-12-24, `LilySignInTests+TakenAddress.swift` replaces it, below).

**"Forgot password?" on the rule's line, and the cap on upcoming events (2026-12-23; the why in
`auth-and-backend.md`, `design-and-ui.md` and `events.md`, same date).** New under `lily/`:
`Core/UI/Components/ControlTapRoom.swift` (a full control's tap room behind a control drawn smaller than a
finger, taking no room in the layout; a card's controls and the line text button share it) and
`Features/SignIn/Views/PasswordRuleRow.swift` (the password's rule with the step's action trailing on its line
while both fit, under it where they do not; since 2026-12-24 the rule gives way first, through the file's own
small layout `GivingWay`). `lilyLineTextButton(font:color:roomOffset:)` and its style are in
`Core/UI/Components/ButtonModifiers.swift`. Test files, new: `lilyTests/SignIn/PasswordRuleRowTests.swift` (the
line's height with and without the action in the seven languages, the largest type size, the turn by what fits)
and `lilyTests/Events/MockEventRepositoryCapTests.swift` (the mock's cap on upcoming events hosted).

**The backend's window for dates, and a failed bubble's second upload (2026-12-23; the why in `events.md`,
`tournaments.md` and `chat.md`, same date).** New under `lily/`: `Config/AppConfig+TimeWindow.swift` (how far
from now an instant for a game, a tournament or a match may lie: the backend's two values and the forms' own),
`Core/Validation/InstantWindow.swift` (the one type that reads them: the ends, whether an instant is admitted,
and an instant kept because it is the stored one), `Features/Chat/ViewModels/ChatViewModel+UploadAgain.swift`
(what a send does once the backend no longer holds its uploads) and
`Features/Chat/ViewModels/AttachmentComposerModel+UploadAgain.swift` (an unsent message's files put into the
bucket again under new tickets). Test files, new: `lilyTests/Validation/InstantWindowTests.swift`,
`lilyTests/Events/EventDraftWindowTests.swift` and `MockEventRepositoryWindowTests.swift`,
`lilyTests/Tournaments/TournamentDraftWindowTests.swift` and `MockTournamentWindowTests.swift`,
`lilyTests/Chat/ChatViewModelUploadAgainTests.swift`, `AttachmentUploadAgainTests.swift` and
`MockChatRepositoryUploadExpiryTests.swift` (an extension of `MockChatRepositoryTests`).

**The reviews of the password reset, and the claim of an address removed (2026-12-24; the why in
`auth-and-backend.md`, same date).** New under `lily/`: `Core/Auth/SessionController+Attempts.swift` (what an
attempt does once the pool has answered: the sign-in and the undoing of one that landed after it was given up,
the levelled report, the deadline's popup, the pause between two mails; the slot and its deadline stay in the
main file); `Core/Auth/Implementations/CognitoAuthService+OwedSignOut.swift` (the sign-out everywhere a
password reset owes: noted, tried at the reset, the next sign-in, a launch and a sign-out, struck when it
lands) and `CognitoClientError+AppError.swift` (what the pool's refusals mean per call; they were at the foot
of `CognitoAuthService.swift`); `Core/Auth/Models/AuthMail.swift` (the two mails of the form, and one that was
asked for), `CodeResendOutcome.swift` and `SignOutVerdict.swift` (a sign-out's result on plain values);
`Config/AppConfig+AuthSteps.swift` (the step's deadline, the pause between mails, the pool's longest password,
its request timeout and retry, a refresh token's life, the web ACL's mark, the store's key for owed
sign-outs). `Features/SignIn/Views/PasswordRuleRow.swift` no longer holds a layout of its own (`GivingWay`
is gone: the rule steps down through `ViewThatFits`). Removed from `lily/`: nothing as a file; the claim
path's functions left `SessionController+PasswordReset.swift`, `EmailSignInViewModel.swift`,
`MockAuthService.swift` and `AppConfig+MockAuth.swift`. Test files, new:
`lilyTests/Auth/SessionControllerTakenAddressTests.swift` (it replaces
`SessionControllerExistingAccountTests.swift`, deleted), `SessionControllerDeadlineTests.swift`,
`CognitoAuthServiceOwedSignOutTests.swift`, `lilyTests/SignIn/EmailSignInViewModelStepsTests.swift` (it
replaces `EmailSignInViewModelExistingAccountTests.swift`, deleted) and `PasswordRuleRowInkTests.swift` (the
rule read off a picture of its row); `SignOutVerdictTests` stands in `AmplifyErrorMappingTests.swift`. UI:
`lilyUITests/AuthIDs.swift` (the email form's identifiers and the mock's codes and address, the one source
for every walk; it was an enum in `LilySignInTests+Reset.swift`) and `LilySignInTests+TakenAddress.swift` (it
replaces `LilySignInTests+ExistingAccount.swift`, deleted); `tapOverTheKeyboard(_:)` is in
`LilyUITestCase+Hittability.swift` and `drawnFrame(ofRoomedControl:)` in `LilyUITestCase+CardControls.swift`
(it was `drawnFrame(ofCardControl:)`). `scripts/ci.sh`: `UI_SHARDS` regrouped, nine shards as before (ten since
the third look of the same day, below).

**The reviews of the first fixes (2026-12-24; the why in `chat.md`, `events.md`, `tournaments.md` and
`auth-and-backend.md`, same date).** New under `lily/`: `Config/AppConfig+Waits.swift` (the steps a wait is
rounded up to) and `Config/AppBranding+Waits.swift` (its sentences), `Core/System/RoundedWait.swift` (a wait
in seconds as a person plans by it) and `Features/Chat/State/UnsentFiles.swift` (the folder of attachment
files not sent yet, and its sweep). Test files, new: `lilyTests/System/RoundedWaitTests.swift`,
`lilyTests/Errors/RateLimitCopyTests.swift`, `lilyTests/Chat/ChatViewModelDeadEndTests.swift`,
`ChatViewModelHeldSendTests.swift`, `ChatViewModelOverMockTests.swift` (the view model over the mock world's
repository and bucket), `ChatViewModelUploadAgainRunTests.swift` (an upload made again while it runs; split
from `ChatViewModelUploadAgainTests.swift`, which was at its length), `UnsentFilesTests.swift` and
`lilyTests/Tournaments/CreateTournamentAllowanceTests.swift`.

**The third look at the sign-in round (2026-12-24, the evening; the why in `auth-and-backend.md`, same date).**
New under `lily/`: `Core/Auth/SessionController+Slot.swift` (the one authentication slot and the request
behind it: `authenticating`, the join, the turn's wait, the release at the deadline, `dropUnansweredAttempt`;
moved out of `SessionController.swift` and rewritten), `Core/Auth/Models/AuthRequest.swift` (a request of the
email form by its step and what was typed, and `AuthFlight`, one that has not ended) and
`Core/Auth/Models/SessionEnding.swift` (why a session ends at the pool, for the sign-out everywhere a reset
owes). `AuthService.signOut` takes that ending. Test files, new:
`lilyTests/Auth/SessionControllerRequestQueueTests.swift` (what reaches the pool's client when its calls take
long) and `SessionControllerOwedSignOutTests.swift` (the owed sign-out through the controller), both on
`PoolSessionHarness` in `lilyTests/Support/AuthDoubles.swift` (the controller over the real service, a
scripted client and one store); `SessionHarness` and it share `SessionStand` in `TestDoubles.swift`.
`scripts/ci.sh`: `UI_SHARDS` holds ten shards, and `.github/workflows/ci.yml` names the tenth.

**The last polish of the date limits and the chat bubble (2026-12-24, the evening; the why in `chat.md`,
`tournaments.md`, `events.md` and `auth-and-backend.md`, same date).** New under `lily/`:
`Core/System/ClosedRange+Holding.swift`. Test files, new: `lilyTests/Networking/RetryAfterHeaderTests.swift`,
`lilyTests/System/ClosedRangeHoldingTests.swift`, `lilyTests/Chat/ChatViewModelLandedBubbleTests.swift`,
`lilyTests/Chat/ProgressRingInkTests.swift`, `lilyTests/Chat/PendingBubbleHintInkTests.swift`,
`lilyTests/Tournaments/TournamentScheduleFieldsTests.swift`,
`lilyTests/Events/EventDateHintTests.swift`; in `lilyTests/Support`, `WindowStand.swift` (a view stood in a
window of the host's scene, for reading the UIKit views under it) and `Picture.swift` (a picture's pixels: ink
width, where each line of ink ends, the colour at a point, where two pictures differ).

**The final look (2026-12-25; the why in `auth-and-backend.md` and `design-and-ui.md`, same date).** New under
`lily/`: `Config/AppConfig+ErrorPopup.swift` (the reading pace and the ceiling of the popup's own delay, beside
`autoDismissDelay`, which stays in `AppConfig.swift`). Test files, new:
`lilyTests/Auth/SessionControllerLostResetTests.swift` (a reset whose answer is lost still owes the sign-out
everywhere) and `lilyTests/Errors/ErrorPopupDelayTests.swift` (how long a popup stays, by its words).

**Part 2 of the 2026-12-22 review's fixes, step Y1: the token of a signed-in request and the sign-in slot
(2026-12-25; the why in `auth-and-backend.md`, same date).** New under `lily/`: `Core/Auth/Models/AccessToken.swift`
(what a token read answers: the token, or why there is none), `Core/Auth/Implementations/CognitoAuthService+Token.swift`
(the service's token read and its report of a session that lost its token, moved out of `CognitoAuthService.swift`)
and `Core/Networking/Implementations/URLSessionAPIClient+Token.swift` (which token a request carries, and the one
renewal a token the backend refused gets). Test files, new: `lilyTests/Networking/URLSessionAPIClientTokenTests.swift`,
`lilyTests/App/SignedInRequestTokenTests.swift` (the same end to end), `lilyTests/Auth/CognitoAuthServiceTokenTests.swift`
(the token tests, moved out of `CognitoAuthServiceTests.swift`), `lilyTests/Auth/SessionControllerLeftCallerTests.swift`
(a caller that went away, an answer in the deadline's own turn) and
`lilyTests/SignIn/EmailSignInViewModelLeftStepTests.swift` (a step switched or a field changed while a request is
out); in `lilyTests/Support`, `PoolBackedRoot.swift` (the composition root over the real Cognito service and a
scripted pool, with the real API client on a stubbed backend).

**Part 2 of the 2026-12-22 review's fixes, step Y2: the device after a session's end, a fresh install, and where
attachment downloads are kept (2026-12-25; the why in `inbox-people-and-push.md`, `auth-and-backend.md` and
`chat.md`, same date).** New under `lily/`: `Core/Push/PushCoordinator+SessionEnd.swift` (the coordinator's
`SessionObserver` half: the removal owed, the system told to deliver nothing, what is paid and by whom),
`Core/Auth/Interfaces/InstallRecord.swift` and `Core/Auth/Implementations/UserDefaultsInstallRecord.swift`
(whether this install has run before, which tells a fresh install from an update or a restored device) and
`Core/Foundation/String+Digest.swift` (`String.sha256Hex`, a name for a text that must not be written).
Test files, new: `lilyTests/Push/PushSessionEndTests.swift` and `PushEveryEndingTests.swift` (the device after
every way a session ends), `lilyTests/Auth/FreshInstallTests.swift` and
`lilyTests/Networking/SessionsKeepNoResponsesTests.swift` (no session the app builds has a URL cache).

**Part 2 of the 2026-12-22 review's fixes, step Y3: the app's half of Laurel's changes (2026-12-25; the why in
`coaches.md`, `chat.md`, `events.md`, `groups.md` and `inbox-people-and-push.md`, same date).** New under `lily/`:
`Config/AppBranding+PendingInvites.swift` (the pending invites page's copy, the private group's leave message and
the host's removal question), `Core/Errors/EventRemovalFailure.swift` (the two ways the host's removal of a
participant is told), `Features/Events/Implementations/MockEventRepository+Roster.swift` (the mock's roster, the
host's removal, the read rule of a private group's game and what a departure from the group does to its games)
and `MockEventFixtures+HostedGame.swift` (the game `-mock-hosted-game` adds),
`Features/Events/ViewModels/EventDetailViewModel+Presence.swift` (whether the game on the detail is still there
for the caller), `Features/Groups/Interfaces/PendingInviteRepository.swift`, `Features/Groups/Models/PendingInvite.swift`,
`Features/Groups/ViewModels/PendingInvitesViewModel.swift` and `Features/Groups/Views/PendingInvitesView.swift` (a
group's invites nobody answered yet, for its owner and admins), `Features/Inbox/ViewModels/InboxViewModel+Verdicts.swift`
(what an invite's card says in place of its buttons). Test files, new: `lilyTests/Coaches/CoachReviewCodingTests.swift`,
`lilyTests/Chat/DeletedQuoteTests.swift`, `lilyTests/Events/EventDetailPresenceTests.swift`,
`EventPeopleRemovalTests.swift` and `MockEventRosterTests.swift`, `lilyTests/Groups/PendingInvitesTests.swift`,
`MockPendingInvitesTests.swift` and `GroupDetailPrivateLeaveTests.swift`, `lilyTests/Inbox/InboxViewModelVerdictTests.swift` and
`MockInboxSenderRightTests.swift`, `lilyTests/App/GamesFollowMembershipsTests.swift`; UI files, new:
`lilyUITests/LilyChatTests+DeletedQuote.swift` and `LilyGroupsTests+PendingInvites.swift`.

**Part 6 of the 2026-12-22 review's fixes, step Y6a: events, tournaments and coaches (2026-12-25; the why in
`events.md`, `groups.md`, `tournaments.md` and `coaches.md`, same date).** New under `lily/`:
`Core/Changes/ReadStamp.swift` (what a screen's copy was read for, and when it is owed a read),
`Features/Groups/ViewModels/DiscoverGroupsViewModel+Paging.swift` (how Discover follows a cursor past pages that
show nothing new),
`Features/Tournaments/ViewModels/TournamentDetailViewModel+Freshness.swift` (when the detail is read again; the
view's one entry moved here), `Features/Coaches/Models/PendingScheduleEdits.swift` (the dates changed on the
coach's schedule page while their writes are out), `Features/Coaches/ViewModels/CoachingScheduleViewModel+Edits.swift`
(drawing, sending and settling those edits) and `Features/Coaches/Models/StartsOccasion.swift` (what one run of
a page of starts' task is for). Test files, new: `lilyTests/Changes/ReadStampTests.swift`,
`lilyTests/Groups/DiscoverGroupsPagingTests.swift`, `lilyTests/Tournaments/TournamentDetailFreshnessTests.swift`,
`lilyTests/Tournaments/TournamentDetailReturnHostedTests.swift`, `lilyTests/Coaches/PendingScheduleEditsTests.swift`,
`lilyTests/Coaches/CoachingScheduleEditsTests.swift`, `lilyTests/Coaches/CoachStartsReturnTests.swift` and
`lilyTests/Coaches/CoachScheduleReturnHostedTests.swift`; in `lilyTests/Support`, `LoggedMockWorld.swift` (the
mock world signed in and writing to a spy logger, taken out of `CoachesRootHost`).

**2026-12-25, the second fix track's second step (the map's spot, account deletion, Premium, media, the popup,
the email rule).** New in `lily/`: `Core/Media/Models/CameraPermission.swift` (with `CameraStanding`),
`Core/Media/Interfaces/CameraAccess.swift`, `Core/Media/Implementations/SystemCameraAccess.swift`,
`Core/Media/Services/CameraGate.swift` and `Core/Media/Views/CameraScreen.swift` (the camera behind the person's
leave: the one place `CameraPicker` is made); `Core/UI/Interfaces/ScreenReading.swift` and
`Core/UI/Implementations/SystemScreenReader.swift` (what the error centre says to VoiceOver);
`Features/Premium/Models/SubscriptionBilling.swift`, `Features/Premium/Interfaces/SubscriptionBillingReading.swift`
and `Features/Premium/State/PremiumStore+Billing.swift` (what the delete-account page reads of the subscription,
and a purchase made under no account); `Features/Chat/Models/VideoExportStep.swift` (a preset a video may leave
at, with the frame it scales down to). `DeletionClaim` joined `Features/Groups/Models/DeletionPlan.swift`. New in
`lilyTests/`: `App/DeleteAccountSessionTests`, `Profile/DeleteAccountRequestTests`,
`Profile/DeleteAccountSubscriptionTests`, `Premium/PremiumStoreBillingTests`, `Media/CameraAccessTests`,
`Errors/ErrorPopupSpeechTests`, `UI/ErrorPopupLayoutTests` (hosted). New in `lilyUITests/`:
`LilyEventEditTests+WizardMap.swift`.

**Step Y8 (2026-12-26; the app's half of the backend's changes).** New in `lily/`: `Core/Errors/OvertakenWrite.swift`
and `ErrorMessageMapper+Overtaken.swift`; `Features/Events/ViewModels/EventListViewModel+Paging.swift`;
`Features/Events/Implementations/MockEventRepository+Schedule.swift` (the times a create and an edit may carry);
`Features/Tournaments/Models/MatchCorrection.swift`; `Features/Tournaments/Implementations/
MockTournamentRepository+Corrections.swift` and `+Membership.swift`. `PageOrList` joined `Core/Networking/Models/
Page.swift`, `MockHostedGame` joined `MockEventFixtures+HostedGame.swift`. New in `lilyTests/`:
`Groups/InviteReachTests`, `Groups/DeletedGroupOwnerNameTests`, `People/ConversationStartThrottleTests`,
`App/TournamentsFollowMembershipsTests`, `Tournaments/{MockTournamentMembershipTests,MatchCorrectionTests,
MockTournamentCorrectionTests (+Refusals),TournamentDetailCorrectionTests,RemoteTournamentCorrectionTests}`,
`Chat/{ChatViewModelVotersRetryTests,MockChatRepositoryPinExpiryTests}`, `Events/{OwnGamesPageTests,
EventListPagingTests,EditBegunEventTests,MockEventRepositoryBegunGameTests}`, `Profile/ActivityPagingTests`,
`Config/ReadRadiusTests`. New in `lilyUITests/`: `LilyTournamentTests+Correction.swift`,
`LilyEventEditTests+Begun.swift`.

**Step Y7 (2026-12-26).** New in `lily/`: `Core/Validation/String+Name.swift` (a name on one line, as the backend
judges one), `Core/Errors/TournamentRemovalFailure.swift`, `Core/Push/Interfaces/DeviceSweepDebts.swift`,
`Core/Auth/Implementations/CognitoAuthService+DeviceSweep.swift`, `Features/Coaches/Models/PageReadStarts.swift`,
`Features/Inbox/Models/InviteSender.swift`, `Features/Inbox/ViewModels/InboxViewModel+Moderation.swift`. New in
`lilyTests/`: `Validation/TextRulesOracleTests`, `Validation/NameRuleTests`, `Networking/ReadAgainTests`,
`Networking/HourLongWaitTests`, `Push/PushDeviceSweepTests`, `Auth/CognitoAuthServiceDeviceSweepTests`,
`Feedback/MockFeedbackRepositoryTests`, `Tournaments/TournamentRemovalTests`, `Coaches/MockCoachBackendCapsTests`,
`Coaches/PageReadStartsTests`, `Inbox/InboxViewModelModerationTests`, `People/UserProfileModerationTests`. New
in `lilyUITests/`: `LilyPeopleTests+Moderation.swift`.

Pass of 2026-12-26 (the review's test gaps, part 8): new app files `Core/Media/Services/PickReading.swift` (the
library page's read of what was picked) and `Features/Profile/Models/PhotoPagePath.swift` (where the photo's page
stands on the profile sheet's stack). New unit suites: `lilyTests/App/AppDependenciesRealWiringTests.swift`,
`lilyTests/Localization/UnitRunLanguageTests.swift`, `lilyTests/Media/PickReadingTests.swift`,
`lilyTests/Profile/PhotoPagePathTests.swift`, `lilyTests/Tournaments/MockTournamentManualMemberTests.swift`. New UI
files: the class `lilyUITests/LilyChatBubbleTests.swift` (shard 10) and the extension files
`LilyChatTests+Video.swift`, `LilyTournamentTests+Dispute.swift`, `LilyRosterTests+Manage.swift`,
`LilyPremiumTests+Restore.swift`, `LilyCoachingTests+Cancel.swift`, `LilyProfileTests+Library.swift`; the shared
helpers `LilyUITestCase+Distance.swift` (a place line's distance) and `LilyUITestCase+Moderation.swift` (the report
sheet and the block's question).

**2026-12-26, the coaches' low bucket of the 2026-12-22 review.** New in `lily/Features/Coaches/`:
`Models/ConfirmQuestion.swift` (a question's words, a session page's questions, a session card's foot),
`Models/CoachFilterScales.swift` (the filter's distance and rating sliders), `Services/ConversationOpening.swift`
(the wait before a conversation is shown), `Views/QuestionAlert.swift`, `Views/LoadFailedState.swift`,
`Views/SessionLinkCard.swift`, `Views/CaptionedTextArea.swift`, `Views/CoachPhotoSource.swift`,
`Views/ActiveTask.swift`. `CoachPhotoGrid` no longer declares `PhotoSource` (it speaks `CoachPhotoStep`), and
`SessionNotesSheet` no longer holds a field of its own. New in `lilyTests/Coaches/`: `CoachFilterScalesTests`,
`SessionQuestionTests`.

**2026-12-26, the review's low bucket (T3).** New in `lily/`: `Core/System/URL+DiskPath.swift` (`URL.diskPath`),
`Core/Foundation/Sequence+Hex.swift` (`hexString`), `Core/Changes/PendingEntryFlag.swift`,
`Core/UI/Components/CapacityFill.swift`, `Core/UI/Layout/UIApplication+Windows.swift`,
`Config/AppConfig+Statistics.swift` (the `Statistics` block of `AppConfig.swift`). `MockCoachOptions` moved from
`App/AppDependencies+Coaches.swift` to `App/AppDependencies+Mock.swift`. New in `lilyTests/`:
`System/LRUFilesTests`, `Foundation/SequenceHexTests`, `Concurrency/DeadlineTests`, `UI/CapacityFillTests`,
`Premium/PremiumStoreReadTests`.

**2026-12-26, the follow-up after the merge (part 11).** New in `lily/`: `Core/System/LRUFileStore.swift` (the
file work the two disk caches share), `Core/Foundation/String+FileName.swift` (`asFileName`),
`Config/AppConfig+PlainNames.swift` (`AppConfig.PlainName`), `Core/Navigation/ShellCommandGate.swift`,
`Features/GroupChats/Views/InviteLinkFailedState.swift`. `UnsettledAttempts` stands in
`Core/Networking/CreateFlow.swift`, `UnreadEvent` in `Core/Realtime/Models/RealtimeEnvelope.swift`. New in
`lilyTests/`: `Groups/MyGroupsStoreUnlistedTests`, `Realtime/UnreadEventTests`,
`Realtime/AppSyncEndpointsTrustTests`, `Foundation/StringFileNameTests`, `Chat/ImagePreparerPrivacyTests`,
`Profile/DeleteAccountPollPaceTests`, `Networking/CreateFlowEditedDraftTests`,
`Navigation/ShellCommandGateTests`, `GroupChats/NewGroupChatViewModelTests+Logging`. Every `Mock*.swift` and
every `#Preview` is behind `#if DEBUG` (`build-test-and-simulator.md`, this date).

**2026-12-26, the chat of a started tournament (part 11).** New in `lily/`:
`Features/Tournaments/Models/TournamentRoomStanding.swift` (where a player stands to the room, what a detail
knows of it, `Tournament.hasRoomOfItsOwn`), `Features/Tournaments/Models/AppError+TournamentWrites.swift` (how
the detail reads a write's failure; out of the view model's file),
`Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift`,
`Features/Tournaments/Implementations/MockTournamentRepository+Room.swift`,
`Core/Errors/TournamentRoomFailure.swift`, `Core/Errors/ErrorMessageMapper+TournamentRooms.swift`,
`Config/AppBranding+TournamentRooms.swift`. New in `lilyTests/`: `Tournaments/TournamentRoomPermissionsTests`,
`TournamentDetailRoomTests`, `TournamentRoomRemovalTests`, `RemoteTournamentRoomTests`, `MockTournamentRoomTests`,
`MockTournamentRoomRefusalsTests`, `Support/FakeTournamentRepository+Room.swift`. New in `lilyUITests/`:
`LilyTournamentTests+Room.swift`.

**2026-12-26, the owner's answers.** New: `scripts/package-updates.py` (the monthly watch of the Swift packages)
and `scripts/test_package_updates.py` (its unittest suite, run by `ci.sh lint`), `.github/workflows/package-updates.yml`,
`lilyTests/App/ExportComplianceTests`, `lilyTests/Auth/DisabledAccountTests`,
`lilyUITests/LilySignInTests+SwitchedOffAccount.swift`. For the organiser's undo of a removal from a started
tournament's chat, new in `lily/Features/Tournaments/`: `Models/RoomRemoval.swift` (one removal that stands, and
the list's order), `ViewModels/TournamentDetailViewModel+RoomRemovals.swift` (the list read with the detail, the
undo, the chat's three questions answered in one place), `Views/TournamentChatRemovalsView.swift` (the page the
menu opens, and its row), `Implementations/MockTournamentRepository+RoomRemovals.swift`. New in `lilyTests/`:
`Tournaments/TournamentRoomUndoTests.swift` (with `RoomRemovalTests`), `Tournaments/MockTournamentRoomRemovalsTests`.
New under `docs/egm/`: the room's contract as a part, `EGM-Room.md`, in `lily/Features/Tournaments/Implementations`
and in `lily/Features/Tournaments/ViewModels`, both of which stood near the 50 KB a contract may reach.

## 2026-12-26: the contract of `lily/Config` rewritten in the present tense, in parts

`lily/Config` holds 180 files in four families, and its contract had grown to 296 KB by appending. It is rewritten
from the code and split by family: `docs/egm/lily/Config/EGM.md` is the head (what the directory is for, the rules
every family keeps, the index) and four parts stand beside it, each with its own Interface, Invariants, Side
Effects and Verification: `EGM-AppConfig.md` (46 files; with the table of the constants that mirror Laurel's
properties and must change with them), `EGM-AppBranding.md` (62), `EGM-DesignTokens.md` (35) and
`EGM-AccessibilityIdentifiers.md` (37). A part says what each file holds and which rules it keeps, not every
constant: the code is the list. The append-only history, as it stood on this date, is
`docs/notes/egm-history/Config.md` (superseded entries in it are not marked reliably).

Why: the owner's decision on the review's finding LDOC-13: a contract must fit one read (under 50 KB), so it is
rewritten when its directory changes, never appended to, and the dated history lives in the notes. The same
date's entries for `lily/App`, `lily/Core/Navigation` and `lily/Features/Shell/Views` are in
`shell-and-navigation.md`, for `lily/Core/UI/Layout` and `lily/Core/UI/Components` in `design-and-ui.md`, and for
`lily/Core/Errors` in `auth-and-backend.md`. No Swift file was renamed or deleted.

`AGENTS.md`'s `EGM.md` rule says the same in its four lines (rewrite in the present tense, never append; dated
history in `docs/notes/`; under 50 KB, else `EGM-<SubArea>.md` parts and an index; the pre-rewrite histories under
`docs/notes/egm-history/`). Three things it said before moved here so its line count did not grow: a contract never
lies inside `lily/`, which ships every non-Swift file (the "Synchronized folder groups" rule and `ci.sh lint` keep
that); the blueprints go up to the root `EGM.md`; and what counts as a change that must reach the contract in the
same commit is a change to a public symbol, a condition, a refusal or a log line.

The final review's fix wave (2026-12-27), the chat and network slice: new in `lily/`
`Features/Chat/Services/ChatCatchUp+Preload.swift` (the Chats list's warm-up, moved out of `ChatCatchUp.swift`
at its line limit). New in `lilyTests/`: `Chat/ChatCatchUpSerialReadsTests`, `Realtime/RealtimeLateConfirmationTests`.

**2026-12-27, the final fix wave.** New in `lily/`: `Features/Events/Models/EventDraft+Schedule.swift` (a
draft's start and finish against the clock and the window: what the pickers offer and what keeps it from being
sent; out of `EventDraft.swift`, which stood at the file limit) and
`Features/Events/Models/AppError+Participation.swift` (how the detail of a game reads the failure of a join or
a leave; out of the view model's file). New in `lilyTests/`: `Tournaments/TournamentDetailRoomReturnTests` (the
way back into a tournament's chat, split from `TournamentDetailRoomTests`) and `Events/EventListOwnWritesTests`
(what stands over a lagging answer, split from `EventListPagingTests`).

**2026-12-27, the second round.** New in `lily/`: `Features/Events/Views/EventDetailForms.swift` (the forms a
game's detail raises, as sheets or, on a sheet's own stack, as pushed pages; `EventEditDestination`,
`EventInviteDestination`). `EditEventSheet.swift` also holds `EditEventPage`, and `Features/Groups/Views/
InvitePeopleSheet.swift` also `InvitePeoplePage`, the same forms as pages.

**2026-12-27, the second round (profile, premium).** New in `lily/`: `Features/Profile/Models/
ChoiceListPlacement.swift` (where a settings card's list of choices opens and how many whole rows it shows) and
`Features/Premium/State/PremiumStore+Restore.swift` ("Restore purchases", out of `PremiumStore.swift`, which stood
at the type's limit). New in `lilyTests/`: `Profile/ChoiceListPlacementTests` and
`Premium/PremiumStoreRefundedCopyTests` (a copy of a purchase the store took back, on each way it is posted).

**2026-12-29, the four fixes carried over from the parked encryption work (the app's three).** New in `lily/`:
`Features/GroupChats/Interfaces/InviteLinkKeeping.swift` (the invite links a session was answered) and
`Features/GroupChats/Implementations/InviteLinkMemory.swift` (kept in memory, emptied when the session changes
hands). New in `lilyTests/`: `Auth/SessionControllerSignOutSlotTests` (nobody signs in inside a sign-out, and
every last word is followed by the end), `Auth/SessionControllerPoolSignOutTests` (what is asked for while the
pool is still being told of a sign-out), `App/AppDependenciesHandOverTests` with `+Pool` (one account after
another over the mock root and the app's own observers), `Chat/AttachmentHandOverTests` (the loader and the
disk cache open again for the next session), `Chat/ChatRowIdentityTests` (two senders under one client id),
`GroupChats/GroupChatInviteLinkViewModelTests+Kept` and `+HeldLink` (the link the session keeps, and the check
of one it held) and `GroupChats/InviteLinkSheetOverMockTests` (the sheet over the mock backend's rules). No
file moved.

**2026-12-30, the invite sheet at the largest type size.** New in `lilyTests/`: `UI/LinkShareCardLabelTests` (the
link card's Share and Copy never take a second line, and the three forms of `DetailBarPrimaryLabel` by the room
it is given). No file moved; the why is in `design-and-ui.md`, this date.
