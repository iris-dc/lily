# Config

Source: `lily/Config/`

## Overview

Four `nonisolated enum` namespaces, each a root file plus `+Area.swift` files that are `nonisolated extension`s of the
root or of one of its nested enums (99 files, about 5,700 lines). `AppConfig` is the non-visual configuration: API
paths and base URLs, limits mirrored from the Laurel backend, launch-argument literals, feature flags, Cognito ids.
`AppBranding` holds every user-facing string as a computed `static var` or `static func` whose body is
`localized("English text")`, so the English text is the catalog key. `DesignTokens` holds the visual constants and
`AccessibilityIdentifiers` the kebab-case identifiers that `lilyUITests` mirrors by hand. Nothing here keeps state;
the only runtime read is `Bundle.main.bundleIdentifier`. Every feature reads these values; the composition root that wires them is [App](../App/EGM.md).

## Interface

### `AppConfig` (`lily/Config/AppConfig.swift:AppConfig`)

- Namespaces in the root file: `Auth`, `Cognito`, `Storage.Keys`, `Events` (+ `Creation`, `Editing`), `Lists`,
  `Location`, `ErrorPopup`, `Launch`, `API` (+ `Headers`, `Paths`, `Query`), `Statistics`, `LaunchArguments`,
  `Logging`, `Version`. Added by `+Area` files: `Chat` (+ `Attachments`, `Polls`, `Pins`), `Currency`, `DisplayName`
  (`lily/Config/AppConfig+Profile.swift`: `length = 1...32` code points, `backendDefault = "Player"`, both Laurel's
  `profile.*` settings) and `About` (same file: `maxLength = 300` code points, Laurel's `profile.max-bio-length`) and `AccountDeletion`
  (same file, 2026-11-07: `pollInterval` = 2 s, how often the locked delete flow re-reads `GET /api/me`),
  `Events` extras in `lily/Config/AppConfig+Events.swift` (`mapStackRadiusMeters` 11 (an event joins the first stack
  whose first spot lies within it), `mapStackDecimals` 4 (only names a stack: its first spot rounded),
  (`mapSelectionEchoSeconds`, 1 s, stood here for some hours of 2026-12-04: the window in which a selection MapKit
  reported after a tap the map had answered was dropped as that tap's echo, `MapSelectionEcho`; both were deleted
  the same day, when MapKit's selecting tap was made to stand down for the map's),
  `placeSuggestionCount` 3, `placeSuggestionDebounce` 300 ms, `placeSuggestionMinimumQuery` 2,
  `placeSearchRegionMeters` 100,000 (the side of the region the geocoder and the suggestions favour around the draft's
  spot or the user; a hint only, so a city name still lands on the city); 2026-11-06;
  `placeSuggestionTimeout` 8 s (how long a type-ahead ask may wait for MapKit's completer, 2026-11-12); plus `Creation.proposedDuration` = `.hour`, the finish time proposed when the host adds one, 2026-11-11; and, 2026-12-10, `filterLineSportsNamed` 2 (how many of the chosen sports the filter's line on the screen names before it counts the rest, `EventFilterLine`) and `mapPanelPagesDrawnAround` 2 (how many pages the map's panel draws on each side of the shown one, `MapPanelPaging.window(around:count:)`) (`lily/Config/AppConfig+Events.swift:AppConfig.Events.filterLineSportsNamed`, `AppConfig.Events.mapPanelPagesDrawnAround`)), `Build`, `FeatureFlags`, `Shell` (`lily/Config/AppConfig+Shell.swift`, returned 2026-11-22 for the circle guard),
  `Feedback`, `GroupChats` (2026-12-01), `Groups`, `Inbox`, `Interests` (`lily/Config/AppConfig+Interests.swift`,
  2026-12-01), `Moderation`, `People`, `Push` (+ `Payload`), `Realtime`, `Tournaments`, `Coaches`
  (`lily/Config/AppConfig+Coaches.swift`, 2026-12-06).
- `Coaches` (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches`, 2026-12-06): the limits mirrored from the
  coaches plan's knobs and request constraints, which the drafts and the mock both judge by: `headlineLength =
  1...80`, `aboutMaxLength = 1000`, `locationNameMaxLength` (= `Events.Creation.locationNameMaxLength`; the
  events' place limit, which Laurel's L1 confirmed), `typesRange = 1...3`, `offersRange = 1...6`, `offerNameLength =
  1...60`, `offerMinutesRange = 15...240`,
  `offerMinutesStep = 15`, `defaultOfferMinutes = 60`, `slotStepMinutes = 30`, `minLead = .hour`, `bookingHorizon
  = 60 * .day`, `listLimit = 50`, `reviewsPageSize = 20`, `reviewWindow = 90 * .day`, `maxPendingPerBooker = 10`,
  `bookingsLookback = 90 * .day`, `maxWeeklyRules = 14`, `maxOverrideIntervals = 6`, `noteMaxLength = 500`,
  `starsRange = 1...5`, `maxReviewTags = 4`, `reviewTextMaxLength = 600`, `daysPerRequestRange = 1...14`,
  `weekLength = 7`, `weekdays = 1...7` (ISO, Monday 1). The same file adds `FeatureFlags.coaches = true`,
  `LaunchArguments.mockCoach = "-mock-coach"`, `Lists.myCoachSnapshot = "coach-mine"`, the `API.Paths` roots
  `coaches = /api/coaches`, `myCoach = /api/me/coach`, `myCoachSchedule = /api/me/coach/schedule`, `myBookings =
  /api/me/bookings` with `coach(id:)`, `coachSlots(id:)`, `coachReviews(id:)`, `coachBookings(id:)`,
  `myCoachOverride(date:)`, `booking(id:)`, `bookingApprove(id:)`, `bookingDecline(id:)`, `bookingCancel(id:)`,
  `bookingReview(id:)`, and the `API.Query` names `offerID = "offerId"`, `from`, `days`, `role`.
  Slice Y2 (2026-12-06, the Coaches tab) added to the same file `Coaches.pageReviewCount = 4` (the newest reviews
  a coach's page shows before "See all reviews"), the nested `Coaches.Filter`
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.Filter`), what the sliders of Find's filter offer:
  `distanceRangeKilometers = 1...50` and `distanceStepKilometers = 1`, `ratingFloors = [3.0, 3.5, 4.0, 4.5, 5.0]`
  (the stops after "any"), `priceSteps = [1, 5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000, 10000]` (`Decimal`;
  the steps the price slider may move in) and `maxPriceStops = 20`; the far end of the distance and price sliders
  and the near end of the rating slider mean "any". Also `Lists.coachesSnapshot = "coaches-find"` (Find's
  coaches, kept for the first frame of the tab) and `Storage.Keys.coachFilter = "lily.coaches.filter"` (Find's
  filter as last set, `PersistedCoachFilter` as JSON, restored on launch).
  Slice Y4 (2026-12-07, the coach's side) added three values to `Coaches`, each built from the feature's own
  `ClockTime` (`lily/Features/Coaches/Models/ClockTime.swift`) where it is a time of day: `firstRuleDays = [1, 2,
  3, 4, 5]` and `firstRuleHours = ClockTime(hour: 8)...ClockTime(hour: 17)`, the rule of general availability a
  new coach is offered first (working days, morning to late afternoon; `WeeklyHours.firstOffered`), and
  `scheduleEditorRows = ClockTime(hour: 6)...ClockTime(hour: 21, minute: 30)`, the times of day the coach's own
  week grid offers to open, the first row to the last; hours outside it show once they are open
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.scheduleEditorRows`). The grid drew every row of the
  range on every week until the review-fix pass of 2026-12-07; since then a week that holds nothing shows the
  range whole, and any other week draws the rows that hold something and marks the rest of the range as gaps,
  also before its first row and after its last, which a tap draws as rows. The same pass added
  `scheduleEditorMargin = 60`: how far around the hours that hold something that grid draws closed rows, in
  minutes, so a stretch is lengthened by a tap and anything further away is behind the gap's mark
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.scheduleEditorMargin`). `CoachingScheduleViewModel.grid`
  hands both to `WeekGrid.EditorRows(whole:margin:expanded:)`
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.grid`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows`), and `CoachingScheduleView` hands
  `scheduleEditorRows` to `CoachWeekGridView` as its `editorRange`.
  Slice Y5 (2026-12-07, reviews and notifications) added four values to `Coaches`: two more of the backend's
  knobs, which the mock judges a request by, `maxRequestsPerDay = 20` (the requests one person may make within a
  day, whatever became of them; `max-requests-per-day`) and `requestRetention = 7 * .day` (how long a request
  that was declined, or withdrawn before an answer, stays on the lists; `request-retention`)
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.maxRequestsPerDay`,
  `AppConfig.Coaches.requestRetention`), and the review prompt's patience, `reviewPromptLooks = 5` and
  `reviewPromptWait: Duration = .seconds(1)`: the prompt waits for whatever is presented over the shell to go,
  looking that many times at most with that long between two looks
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.reviewPromptLooks`,
  `AppConfig.Coaches.reviewPromptWait`; read by `ReviewPrompt.offerWhenFree`,
  `lily/Features/Coaches/State/ReviewPrompt.swift`). The same slice added to the file
  `LaunchArguments.mockReviewPrompt = "-mock-review-prompt"` (below) and `Lists.askedReviewsSnapshot =
  "coach-reviews-asked"`, the name of the snapshot `ReviewPrompt` keeps per user in the `ListSnapshotStore`: the
  finished sessions the review prompt already asked this caller about on this device
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Lists.askedReviewsSnapshot`).
  And two values of 2026-12-10, for the first frame of a coach's page: `pageCacheLimit = 120` (how
  many coaches the session keeps for a page's first frame, room for two list answers and the coaches of the
  caller's bookings; `InMemoryCoachCache`'s default bound) and `pagePreloadLimit = 6` (how many coaches one
  list of bookings may fetch ahead, `CoachPreloader`; since the second review of that day the bound is on the
  fetch-ahead's reads that are out together, whichever lists started them)
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches.pageCacheLimit`,
  `AppConfig.Coaches.pagePreloadLimit`; both readers are in `lily/Features/Coaches/Implementations`).
- `API` (`lily/Config/AppConfig.swift:AppConfig.API`): `localBaseURL = http://localhost:8080`,
  `productionBaseURL = https://api.iskra.red`; `baseURL` is `localBaseURL` under `#if DEBUG && targetEnvironment(simulator)`,
  else `productionBaseURL`; `sendsLocalUserHeader` is `true` under `#if DEBUG`; `requestTimeout = 15`,
  `tryAgainDelay = .milliseconds(400)`, `unauthorizedStatus = 401`, `rateLimitedStatus = 429`, `contentTooLargeStatus = 413`
  (a `REQUEST_TOO_LARGE` answer, never an expected refusal), `clientErrorStatuses = 400..<500`, `successStatuses = 200..<300`
  (a delivered request; the API client, the attachment uploader and the attachment loader all judge by it).
  `longRetryAfter: TimeInterval = 60` (2026-12-07, slice Y5 of the coaches plan: a `Retry-After` longer than this
  is no moment's throttle but a day's cap, the one on booking requests, so the popup of
  `AppError.rateLimited(retryAfter:)` reads "Try again later" where a shorter or missing one reads "Try again in a
  few seconds"; `ErrorMessageMapper` is its only reader) (`lily/Config/AppConfig.swift:AppConfig.API.longRetryAfter`).
  `Headers`: `X-Local-User-Id`, `X-App-Version`, `Authorization`, `Bearer `, `Accept`, `Content-Type`,
  `json = "application/json"`, `Retry-After` (the last added in `AppConfig+Chat.swift`).
  `Query`: `scope`, `lat`, `lon`, `before`, `after`, `q`, `type`, `cursor`, `limit`, `ids`.
- `API.Paths`: roots `/api/events`, `/api/profile`, `/api/interactions`, `/api/groups`, `/api/me/inbox`,
  `/api/me/inbox/read`, `/api/reports`, `/api/blocks`, `/api/me`, `/api/me/deletion-plan`
  (`meDeletionPlan`, the deletion contract's counts preview; `DELETE` on `me` executes), `/api/conversations`,
  `/api/feedback`, `/api/me/devices`, `/api/tournaments`; one `static func` per sub-resource, e.g. `event(id:)`,
  `participants(eventId:)`, `group(id:)`, `groupMembers(id:)`, `messages(id:)`, `message(id:messageID:)`, `read(id:)`,
  `uploads(id:)`, `attachment(id:messageID:attachmentID:)`, `pin(id:messageID:)`, `inboxAccept(id:)`, `block(userID:)`,
  `user(id:)`, `device(token:)`, `tournament(id:)`, `tournamentStart(id:)`, `matchResult(id:matchID:)`,
  `tournamentEntryManualMembers(id:entryID:)` (`.../members/manual` — the team management, 2026-11-29;
  `tournamentEntryCaptain(id:entryID:)`, `.../captain`, of the same day removed 2026-12-01 with the captaincy
  hand-over), `groupTournaments(id:)`,
  `eventInvitees(id:)` and `eventInvites(id:)` (`/api/events/{id}/invitees`, `/invites`; `AppConfig+Events.swift`, 2026-11-15).
  The group chat routes (`lily/Config/AppConfig+GroupChats.swift`, 2026-12-01): the root `groupChats` =
  `/api/group-chats` (`POST` creates a chat or answers the one already under the client id), `groupChatCandidates` =
  `/api/group-chats/candidates`, and `groupChat(id:)` (`/api/group-chats/{id}`, `PUT` renames),
  `groupChatCandidates(id:)` (`.../candidates`), `groupChatMembers(id:)` (`.../members`, `POST` adds people), each
  nested path derived from its parent. The invite link routes (2026-12-02): `groupChatInviteLink(id:)`
  (`/api/group-chats/{id}/invite-link`, `POST` answers the chat's link, made now when it has none),
  `groupChatInviteLinkReset(id:)` (`.../invite-link/reset`, `POST`, owner only), `groupChatInvitePreview` =
  `/api/group-chats/invite-links/preview` and `groupChatInviteJoin` = `/api/group-chats/invite-links/join` (both
  `POST {token}`: the token rides in the body, never in a path).
- `LaunchArguments` (`lily/Config/AppConfig.swift:AppConfig.LaunchArguments`): `isHonored` is `true` under `#if DEBUG`;
  `flagPrefix = "-"`. Flags: `-reset-session`, `-mock-location`, `-start-as-guest`, `-mock-auth`, `-mock-auth-confirm`,
  `-mock-auth-fail`, `-mock-events`, `-mock-events-fail`, `-hold-popups`, `-freeze-aurora`, `-mock-attachment-picker`,
  `-mock-chat-replies`, `-system-push`, `-mock-deleted-user` (2026-11-07, the deleted-flagged mock fixtures),
  `-mock-interests` (`mockInterests`, 2026-12-01, declared in `lily/Config/AppConfig+Interests.swift`: with the mock
  events a mock profile has never answered what it is into, as on the backend, so registering raises the interests
  page and it can be walked; an account that existed and signs in is not asked under it either, 2026-12-02;
  without it the mock profile starts with the answer "none" and nothing is asked), `-mock-coach` (`mockCoach`,
  2026-12-06) and `-mock-review-prompt` (`mockReviewPrompt`, 2026-12-07, slice Y5), both declared in
  `lily/Config/AppConfig+Coaches.swift`: with the mock data the first makes the mock caller a coach with requests
  waiting, and the second raises the review prompt over the shell for the mock caller's finished session, as a
  real launch raises it; without the second a mock run never raises the prompt, so no other walk meets a sheet
  (`lily/Config/AppConfig+Coaches.swift:AppConfig.LaunchArguments.mockReviewPrompt`; read by
  `MockCoachOptions.init(arguments:logger:)`, `lily/App/AppDependencies+Coaches.swift`), and
  `-mock-shared-venue` (`mockSharedVenue`, 2026-12-10, declared in `lily/Config/AppConfig+Events.swift`: with
  the mock events it serves two more games on the spot of an existing one, so a pin that stands for several
  things, and the pages of its panel, are walkable without a backend; without it the mock world has no such
  pin; `lily/Config/AppConfig+Events.swift:AppConfig.LaunchArguments.mockSharedVenue`, read by the composition
  root's mock wiring, `lily/App/AppDependencies+Repositories.swift`). Value-taking: `-api-base-url`,
  `-mock-user-id`,
  `-app-language`, `-realtime-endpoint`, `-open-url` (2026-12-02, `lily/Config/AppConfig+GroupChats.swift`: a link
  the app is opened with, as a universal link would be, since a UI test cannot tap one). `static func value(following: String, in: [String]) -> String?`;
  `static func appLanguage(from: [String]) -> AppLanguage?` (`lily/Config/AppConfig+Localization.swift`).
- `FeatureFlags` (`lily/Config/AppConfig+FeatureFlags.swift:AppConfig.FeatureFlags`): `groups`, `chat`, and
  `tournaments` (`lily/Config/AppConfig+Tournaments.swift`) are plain `true` in every configuration (since 2026-11-13,
  with the AppSync transport); kept as named switches so a feature can be pulled from a build in one line.
  `coaches` (`lily/Config/AppConfig+Coaches.swift`, 2026-12-06) is `true`; it was read by nothing in slice Y1
  and, since slice Y2 (2026-12-06), is read by the shell: `AppTab.shown` (the tab list and the ⌘ shortcuts),
  `MainTabView` (the Coaches tab) and `ShellSync.loadBlocksThenCoaching` (the caller's bookings and own coach);
  the shell alone until slice Y5 (2026-12-07), since when `NotificationKind.offered` reads it too, so Settings
  offers the two booking switches only while the feature is on
  (`lily/Core/Push/Models/NotificationKind.swift:NotificationKind.offered`). Since the review-fix pass of
  2026-12-07 it is also the default of three parameters, so a build without the feature shows nothing that
  leads to a pane it does not have: `PushPayload.tap(from:coaches:)` (a booking notification asks for nothing),
  `InboxItem.isVisible`, which calls `isVisible(coaches:)` with it (a booking notice is drawn, counted and
  captioned no more than a kind the build does not know), and `ChatTimeline.Input.showsBookings` (a session
  request is no row of its conversation)
  (`lily/Core/Push/Models/PushPayload.swift:PushPayload.tap(from:coaches:)`,
  `lily/Features/Inbox/Models/InboxItem.swift:InboxItem.isVisible`,
  `lily/Features/Chat/Models/ChatTimeline.swift:ChatTimeline.Input.showsBookings`). `AppNavigation` takes the
  tabs the flags offer as `init(sleep:tabs:)`'s default, `AppTab.shown`, and answers `shows(.coaches)` from them.
- `Build` (`lily/Config/AppConfig+Build.swift:AppConfig.Build`): `enum Configuration: Sendable { debug, staging, release }`;
  `static let configuration` is `.debug` under `#if DEBUG`, `.staging` under `#elseif STAGING`, else `.release`: the one
  place that names the kind of build (Debug and Staging run from Xcode development-signed, Release alone is archived).
- `Cognito`: `region = "eu-central-1"`, `userPoolId = "eu-central-1_JmfE31ODT"`, `appClientId = "54dul3essertek166u2st78s4a"`,
  `confirmationCodeLength = 6`, `localeMetadataKey = "locale"`. `Auth`: `minimumPasswordLength = 8`,
  `mockConfirmationCode = "123456"`, `emailLocalPartMaxLength = 64` (`lily/Config/AppConfig+Validation.swift`).
- `Storage.Keys`: `lily.session.stored`, `lily.language.preference`, `lily.events.filter`, `lily.currency.preference`
  (and, in `AppConfig+Coaches.swift` since 2026-12-06, `lily.coaches.filter`, above);
  `previewSuitePrefix = "lily.preview."`. `Logging.subsystem = Bundle.main.bundleIdentifier ?? "iris.lily"`. `Version`:
  `CFBundleShortVersionString`, `CFBundleVersion`. `Launch.animationsResumeFallback = 3`. `ErrorPopup.autoDismissDelay = .seconds(4)`.
- `Events`: `filterRadiusRangeKilometers = 5...150` and `filterRadiusStepKilometers = 5` (the distance slider),
  `filterAttendeeChoices = [2, 5, 10, 20]`, `afternoonStartHour = 12`, `eveningStartHour = 18` (all 2026-11-26, in
  `AppConfig+Events.swift`), `defaultFilterRadiusMeters = 10_000`,
  `defaultFilterDateSpanDays = 7`, `positionPrecision = 2`, `nearlyFullRatio = 0.75`. `Creation`: `titleMaxLength = 80`,
  `locationNameMaxLength = 120` (judged on the composed name: the address plus the optional detail line, 2026-11-12),
  `locationNameSpotReserve = 24` (the room the detail must leave for the reverse-geocoded address when only the spot
  is given, 2026-11-12), `descriptionMaxLength = 1000`, `lookingForMaxLength = 300`, `capacityRange = 2...200`,
  `minimumLeadTimeMinutes = 15`, `priceLimitExclusive = 10_000_000`. `Editing`: `startMargin = 60`, `minimumLeadTime = 0`.
- `Lists`: `staleAfter = 60`, `retryAfterFailure = 10`, `snapshotDirectoryName = "ListSnapshots"`, `snapshotFormat = 2`,
  `snapshotFormatFileName = "format"`, `guestSnapshotName = "guest"`, the snapshot names (`events-upcoming`,
  `events-joined`, `events-past` (2026-11-25), `tournaments-upcoming`, `tournaments-mine`, `groups-mine`, `groups-discover`, `profile`,
  `groupEventsSnapshot(_:)`, `groupTournamentsSnapshot(_:)`; and, in `AppConfig+Coaches.swift`, `coach-mine` and
  `coaches-find` since 2026-12-06 and `coach-reviews-asked` since 2026-12-07, above). `Location`: `mockCenter = Coordinate(52.5200, 13.4050)`,
  `fixTimeout = .seconds(8)`, `firstFixWait = .seconds(1.5)`, `fixTTL = .seconds(300)`, `failedFixTTL = .seconds(30)`.
  `Statistics`: `batchSize = 10`, `flushDelay = .seconds(30)`, `maxBuffered = 100`, `maxFilterTypes = 48`.
- `Chat` (`lily/Config/AppConfig+Chat.swift:AppConfig.Chat`): `messageMaxLength = 2000`,
  `linkSchemes: Set<String> = ["http", "https"]` (2026-12-03: the addresses a message's text links — the web alone,
  so a tap never dials or mails) and `linkedTextCacheSize = 500` (how many messages' linked text
  `MessageLinks` keeps, its default `limit`), `historyPageSize = 50`,
  `catchUpPageSize = 200`, `maxCatchUpPages = 3`, `preloadedRoomCount = 5` and `preloadRetryInterval: TimeInterval =
  60` (the Chats list's room warm-up, 2026-11-13), `roomCacheLimit = 300`, `readMarkFlushInterval = 60`,
  `replyExcerptLength = 120`, `rateLimitCooldownFallback = 10`. `Chat.Attachments` (`lily/Config/AppConfig+Attachments.swift`):
  `maxPerMessage = 10`, `imageMaxBytes = 10 MiB`, `imageMaxDimension = 2048`, `imageMaxDeclaredPixels = 16_000_000` (a
  stored picture whose header declares more is not decoded), `imageContentType = "image/jpeg"`,
  `videoMaxBytes = 50 MiB`, `videoMaxDurationSeconds = 180`, `videoExportPreset = AVAssetExportPreset1280x720`,
  `fileMaxBytes`, `directVideoMaxBytes` and `directFileMaxBytes = 40 MiB`, `diskCacheBytes = 200 MiB`,
  `maxConcurrentUploads = 2`, `uploadTimeout = 120`. `Chat.Polls`: `questionMaxLength = 255`, `optionMaxLength = 100`,
  `minOptions = 2`, `maxOptions = 10`; `Chat.Pins.maxPins = 50` (`lily/Config/AppConfig+Polls.swift`).
- `Groups` (`lily/Config/AppConfig+Groups.swift`): `nameLength = 3...60`, `descriptionMaxLength = 500`,
  `locationNameMaxLength = Events.Creation.locationNameMaxLength`, `maxMembers = 500`, `maxMemberships = 50`,
  `discoverPageSize = 50`, `searchDebounce = .milliseconds(300)`, `queryMaxLength = 40`. `Tournaments`
  (`lily/Config/AppConfig+Tournaments.swift`): `nameLength = 3...60`, `teamSizeRange = 1...11`, `teamNameLength = 2...40`,
  `entriesRange = 2...64`, `maxEntriesRoundRobin = 12`, `minEntriesRoundRobin = 3`, `maxOrganizedOpen = 10`,
  `maxPerUser = 20` (both count open tournaments only, in registration or in progress; finished and cancelled ones
  never count, as Laurel's `tournaments.max-per-user` says), `scoreRange = 0...999`, `detailCacheLimit = 30` and
  `detailPreloadLimit = 5` (2026-11-29: how many tournament details the session keeps for a detail's first frame —
  `InMemoryTournamentDetailCache`'s default bound — and how many one list answer may fetch ahead, the caller's own
  open team tournaments only, `TournamentDetailPreloader`; open ones are capped at `maxPerUser`, under the cache's
  bound);
  `maxEntries(for:)`, `minEntries(for:)`, `entriesRange(for: TournamentFormat) -> ClosedRange<Int>` (an unknown
  format takes single elimination's bounds; Laurel validates the real ones).
- `GroupChats` (`lily/Config/AppConfig+GroupChats.swift:AppConfig.GroupChats`, 2026-12-01; limits mirrored from
  the backend's `group-chats` knobs): `memberRange = 3...50` (how many people a chat holds, its creator included: the
  fewest it starts with and the most it ever has), `pickedRange = (memberRange.lowerBound - 1)...(memberRange.upperBound - 1)`
  (`2...49`, how many the creator picks: everyone in `memberRange` but themselves), `maxChats = 100` (Laurel's
  `group-chats.max-per-user`, counted over the chats a person owns; the copy of `GROUP_CHAT_LIMIT` names it). A chat's name takes `Groups.nameLength`.
- `InviteLinks` (`lily/Config/AppConfig+GroupChats.swift:AppConfig.InviteLinks`, 2026-12-02; a group chat's invite
  link is `https://<host>/join#<token>`): `scheme = "https"`, `host = "api.iskra.red"` (the associated domain of the
  app's entitlement: `applinks:api.iskra.red` in `lily.entitlements`, which Release alone signs with;
  `lily.debug.entitlements` stays empty so a personal team can install Debug and Staging builds, where a link
  therefore opens in Safari), `path = "/join"`, `tokenPattern =
  "^[A-Za-z0-9_-]{22}$"` (128 random bits as base64url without padding, the backend's pattern), `redacted =
  "<redacted>"` (what a link or a token prints as) and `copiedDuration = .seconds(2)` (how long Copy reads "Copied").
- Smaller areas: `Inbox.pageSize = 50`; `Shell` (`lily/Config/AppConfig+Shell.swift`, returned 2026-11-22): `profileDismissalWait = .seconds(1)` (2026-12-04: how long `AppNavigation.closeProfile()` waits to be told the profile sheet has gone, twice a sheet's dismissal, so the wait ends by the callback on any device and by the clock only if it never comes; `lily/Config/AppConfig+Shell.swift:AppConfig.Shell.profileDismissalWait`), `tabBarFindAttempts = 20`, `tabBarFindRetryDelay = 0.1` (the circle guard's bounded find of the bar and its circle: a pane churn re-runs the full search with a fresh budget once a bar is observed, and the SwiftUI update re-arms a guard whose adopted bar died — no observation outlives its hierarchy), `tabBarCircleMaxWidth = 64` (only a pane no wider than this is a swap candidate, judged on model bounds that the collapse morph never moves; the expanded platter and the ~100 pt tab-switch transient never qualify), `tabBarDrawableAlphaMinimum = 0.01` (the condemnation walk's floor: an ancestor below it reads as hiding the mirror); `Moderation` (`commentMaxLength = 500`, `maxBlocks = 500`,
  `supportEmail = "support@iskra.red"`, `termsURL` and `privacyURL` = `API.productionBaseURL.appending(path:)` `terms` / `privacy`); `People.maxConversations = 200`, `People.maxSharedHistory = 20` (Laurel's `profile.max-shared-history`); `Activity.visibleBatch = 5` (how many rows an Activity section opens with and grows by, 2026-11-25); `Interests.offered: [EventType]` (`lily/Config/AppConfig+Interests.swift`, 2026-12-01: the sports the interests picker offers, `EventType.known` without `.other`, which says nothing about what to put first — 33 types in the known order — and `Interests.entryCheckDeadline: Duration = .seconds(3)`, how long the landing stays up after a registration on it while the profile is read; past it the shell shows and the account is asked on its next launch instead; and, 2026-12-02, `Interests.pendingSnapshot = "interests-pending"`, the name of the snapshot that says an account registered on this device has not been shown the interests page yet, which `InterestsPrompt` keeps per user in the `ListSnapshotStore` — the interests are asked once, of an account that registers, and changed on Profile); `Feedback`
  (`messageMaxLength = 2000`, `replyEmailMaxLength = 254`, `detailMaxLength = 80`); `Currency` (`defaultCode = "EUR"`,
  `offered`, 14 codes); `Push` (`reregisterInterval = 24 * 60 * 60`, `tokenTimeout = .seconds(10)`, `platform = "ios"`, `mutedKindsKey = "push.mutedKinds"` (2026-11-26),
  `redactedToken = "<token>"`, `Payload` keys `kind`, `eventId`, `event_reminder`, `match_reminder`, `tournamentId`,
  `matchId` and, since 2026-12-07 (slice Y5 of the coaches plan), the two booking pushes' `booking_update` and
  `booking_reminder` (`Payload.bookingUpdate`, `bookingReminder`: the `kind` Laurel's `BookingUpdatePush` and
  `BookingReminderPush` write, which is also the push's mute name, `NotificationKind`'s raw value) with
  `bookingId` and `recipientRole` (`Payload.bookingID`, `recipientRole`: which booking, and whether the push went
  to its coach or to the person who booked; `PushPayload.tap(from:coaches:)` needs both, and the feature on)
  (`lily/Config/AppConfig+Push.swift:AppConfig.Push.Payload`)); `Realtime` (`productionEndpoint: URL? = nil`, `reconnectBackoffSeconds = [1, 2, 4, 8, 16, 30]`,
  `maxReconnectsWithoutToken = 8`, `maxRoomSubscriptions = 10`, `maxConnectionAge = 21_600`, `mockEndpoint = mock://realtime`,
  and the AppSync socket's knobs and literals, 2026-11-13: `connectTimeout = 15`, `defaultKeepAliveTimeout = 300`,
  `subscribeRetryLimit = 6`, `retriedSubscribeError = "SubscriptionCheckFailed"`,
  `unauthorizedSubscribeError = "Unauthorized"`, `subprotocolHeaderField = "Sec-WebSocket-Protocol"`,
  `subprotocolName = "aws-appsync-event-ws"`, `subprotocolHeaderPrefix = "header-"`,
  `awsDomainSuffix = "amazonaws.com"`, `httpHostFragment = "appsync-api"`,
  `socketHostFragment = "appsync-realtime-api"`, `socketScheme = "wss"`, `socketPath = "/event/realtime"`,
  `switchingProtocolsStatus = 101`).

### `AppBranding` (`lily/Config/AppBranding.swift:AppBranding`)

- Root: `static let name = "iskra"`, the shared actions `done` and `remove`, the landing, sign-in, tab-title and
  event-detail strings (`landingPrimaryAction`, `signInAction`, `homeTitle`, `exploreTitle`, `profileTitle`, `joinAction`,
  ...); `showPasswordAction` "Show password" and `hidePasswordAction` "Hide password" (2026-12-03: what the eye in
  the password field does, read out in place of its glyph; both keys in all seven languages);
  `confirmationCodeLabel` "Confirmation code" (renamed 2026-12-03 from `confirmationCodePlaceholder`, the key
  unchanged: what the code's field is called to VoiceOver, its boxes carrying no placeholder);
  `signInButtonTitle(for:)`, `passwordHint(minimumLength:)`, `confirmEmailSubtitle(email:)` (`hostedByTitle(for:)`
  left 2026-11-27 with the detail redesign, as did `Groups.ownedBy(name:)` and `Tournaments.organizedBy(name:)` —
  the detail screens' People card names the host and the organiser);
  `chatsTitle` lives in `AppBranding+Inbox.swift`; `loading` "Loading" (2026-12-10,
  `lily/Config/AppBranding+Loading.swift:AppBranding.loading`) is what VoiceOver reads where content is still
  on its way (`LoadingSpace`, `lily/Core/UI/Components`); nothing on screen says it.
- Nested namespaces: `Home` (the root file keeps `noGames`, `guestMessage`, `groupsLoadFailed` and
  `gamesLoadFailed`; the segmented Home's copy — `segmentPicker`, `eventsSegment`/`tournamentsSegment`/`groupsSegment`,
  `createEvent`/`createTournament`/`createGroup`, `noEventsTitle`/`noTournamentsTitle`/`noGroupsTitle`,
  `noTournaments`, `findGroups` and the `%lld` plural `eventCount(_:)`/`tournamentCount(_:)`/`groupCount(_:)` — is
  `lily/Config/AppBranding+HomeSegments.swift`, 2026-11-14; the old section headings and whole-screen empty copy
  (`groupsSection`, `gamesSection`, `noGroups`, `emptyTitle`, `emptyMessage`, `exploreAction`, `loadFailedTitle` and
  `Tournaments.mineSection`) were deleted the same day, `Inbox.emptyTitle` now holding its "Nothing here yet" key
  directly), `Events` (+ `Filter`, `Create`, `Edit`), `Chat` (+ `Attachments`, `Pins`, `Polls`),
  `Groups` (+ `Create`, `Invite`), `GroupChats` (`lily/Config/AppBranding+GroupChats.swift`, 2026-12-01: the
  compose sheet on Chats, the people picker and the chat's info screen — `kind` "Group chat", leading a chat's
  caption and labelling the chat's info button; `newChat` "New chat", the compose button and its sheet's title;
  `namePrompt` "Chat name"; `create`, aliasing `Events.Create.menu`; `pickAtLeast(_:)` "Pick at least %lld people"
  and `picked(_:)` "%lld picked", the status line; `emptyTitle` "Nobody to add yet"; `addPeople` "Add people", its sheet's
  title `addPeopleTitle` (role key "Add people (title)") and `add` "Add"; `rename` "Rename chat" with the sheet's
  short title `renameTitle` (role key "Rename (title)"); `save`, aliasing
  `Events.Edit.save`; `leave` "Leave chat"; `delete`, aliasing `Chat.deleteChat`; `report` "Report chat"; `more`
  "Chat actions"; `deleteConfirmation` "Delete this chat for everyone?"; `removeConfirmation(memberName:)` "Remove
  %@ from the chat?"; `hint(for: GroupChatDraft.Issue)`; and, 2026-12-02, `chatFull` "This chat is full" with the
  nested `InviteLink`: `action` "Invite link", the sheet's short `title` (role key "Invite link (title)"), `share`
  and `copy` (aliasing `Chat.Attachments.share` and `Chat.copyMessage`), `copied` "Copied", `note` "Anyone with the
  link can join this chat.", `reset` "Reset link", `resetConfirmation` "Reset the invite link?", `resetMessage` "The
  current link stops working, also for people who were removed from the chat.", `join` "Join chat", `open`
  (aliasing `Groups.openChat`), `deadTitle` "This invite link no longer works" and `deadMessage` "Ask someone in the
  chat for a new one."), `Chats`, `Inbox`, `Intro` (+ `Chat`), `Feedback`, `DisplayName`, `About`
  (`lily/Config/AppBranding+Profile.swift`: `title`, `subtitle`, `defaultSubtitle`, `placeholder`, `footer`, `save`,
  `tooLong(limit:)`), `DeletedUser` (same file, 2026-11-07: `name`, the localized "Deleted user" the `Tombstone`
  helper shows over a deleted account's snapshots), `Interests` (`lily/Config/AppBranding+Interests.swift`,
  2026-12-01: the interests page's `question` ("What are you into?"), `caption`, `skip` and `proceed` ("Continue");
  the Profile card's and the editor's `title` ("Interests"), `emptySubtitle` ("Pick the sports you are into"),
  `footer` and `save` (aliasing `Events.Edit.save`); and `summary(of: [EventType]) -> String`, the card's line: the
  given sports' `displayName`s joined as a list in the app's locale), `Notifications` (`AppBranding+Notifications.swift`, 2026-11-26: the Settings row, the permission states, the
  per-kind switch titles and captions, `title(for: NotificationKind)` and `caption(for:)`, both exhaustive
  switches; since 2026-12-07, slice Y5 of the coaches plan, they also word the two booking kinds:
  `.bookingUpdate` "Coaching updates" with the caption "When a session is requested, confirmed, declined or
  cancelled", and `.bookingReminder` "Session reminders" with "An hour before a session with a coach or a
  client"; four catalog keys, each in all seven languages;
  `lily/Config/AppBranding+Notifications.swift:AppBranding.Notifications.title(for:)`,
  `AppBranding.Notifications.caption(for:)`), `History` (same file, 2026-11-25: the history row and screen's copy — `title`, `rowSubtitle`, `pastGamesTitle`,
  `noPastGames`, `pastTournamentsTitle`, `noPastTournaments`, `loadFailedTitle`), `DeleteAccount` (same file, 2026-11-07: the delete flow's copy —
  `title`, `approximate`, `messagesSentence` (the always-true "Your messages will show as Deleted user."),
  `irreversible`, `dialogTitle`, `confirmAction`, `deleting`, `deletedTitle`, `deletedMessage`, `acknowledgeAction`
  (reuses the "Done" key) and the five `%lld` plural lines `groupsTransferring(_:)`, `groupsDeleted(_:)`,
  `eventsCancelled(_:)`, `entriesWithdrawn(_:)`, `tournamentsCancelled(_:)`, one per non-zero count of the deletion
  plan), `Moderation`, `Forms` (`close`,
  `back`, `cancel`, `optional` — the shared one-word marker on every optional field, 2026-11-11), `People` (since 2026-11-27 also the detail
  screens' People-card copy: `peopleSection`, `aboutSection`, `detailsSection` aliasing `Create.eventDetails`,
  `hostingRow`, `goingRow`, `organisedByRow` and `nobodyGoingYet` — since 2026-11-28 the pushed people screens'
  section titles and empty note, the card no longer using them — plus, the same day with the one-row card,
  `hostedBy(name:)`, `organisedBy(name:)` and the `%lld` plural `going(_:)`),
  `Legal` (the shared `Section` and `Paragraph` structs of the legal reading screens and
  the shared `changesTitle`; 2026-11-08), `Privacy` and `Terms` (the data-driven policy and terms over `Legal`'s
  types; 2026-11-08), `Settings`, `Coaches` (`lily/Config/AppBranding+Coaches.swift`, 2026-12-06: what the data
  layer's own types read — a booking's status, `statusPending` "Waiting for approval", `statusApproved`
  "Confirmed", and the role keys `statusDeclined`, `statusCancelled`, `statusExpired` ("Declined (booking)",
  "Cancelled (booking)", "Expired (booking)", each with an explicit `en` value, a session taking another gender
  than an invite or a tournament in half the languages); a review's six quick tags, `tagClearExplanations`,
  `tagPunctual`, `tagGreatDrills`, `tagGoodValue`, `tagFriendly`, `tagMotivating`; and, since slice Y2 of
  2026-12-06, the copy of the coaches screens in `lily/Config/AppBranding+CoachScreens.swift`: `findSegment`
  "Find"; `Coaches.Find` (the search prompt `searchPrompt`, `new` under the role key "New (coach)" and
  `noReviews`, `from(_:)` "from %@", `nextFree(_:)` "Next free: %@", `noFreeTime`, the empty and nothing-matches
  titles and messages with `showAll`, and the way into coaching, `becomeTitle` "Coach on iskra" and
  `becomeSubtitle`); `Coaches.Filter` (`sport`, `anySport`, `priceUpTo`, `minimumRating`, `availableOn`, `anyDay`,
  the three role keys `anyDistance`, `anyPrice`, `anyRating`, "Any (distance)", "Any (price)", "Any (rating)", each
  with the `en` value "Any" because "any" agrees with its noun in the gendered languages, the `%lld` plural
  `show(_:)` "Show %lld coaches" and `showPending` "Show coaches"; since the review-fix pass of 2026-12-07 also
  `noPrices(in:)` "No coach here lists prices in %@", the line that stands in the price slider's place, under
  `priceUpTo`, when no coach on the list has a price in the user's currency, whose code it names; the sheet's
  title, Reset and distance row are
  `Events.Filter`'s); `Coaches.Page` (`ratingStat`, `reviewsStat`, `sessionsStat`, `prices`, `paidOnTheSpot`,
  `fromYou(_:)`, `reviews` (= `reviewsStat`), the plurals `reviewCount(_:)` and `seeAllReviews(_:)`, `bookSession`
  "Book a session" and `paused` "Not taking bookings right now"; `comingSoon` "Coming soon", the line of the
  placeholder pages, was removed 2026-12-07 with the last of them, when slice Y5's review sheet took the place
  of the page behind "Rate"; the catalog key stays, `ErrorMessageMapper` reading the same words). The same file
  extends the root with `coachesTitle` "Coaches" (the tab's title and its
  root's navigation title, `AppTab.title`) and `Rating.label(_:)` "Rating %@" (what `RatingStars` is read aloud
  as), beside which stands, since 2026-12-08, `Rating.spoken(_:reviews:)`, what a whole `RatingLine` is read
  aloud as: the number once, then how many reviews stand behind it, `label(_:)` and
  `Coaches.Page.reviewCount(_:)` joined by `Groups.caption(_:)`, "Rating 4.9 · 38 reviews", with no catalog key
  of its own (`lily/Config/AppBranding+CoachScreens.swift:AppBranding.Rating.spoken`); and, since slice Y3 of
  2026-12-07 (booking and My sessions), the copy of booking in
  `lily/Config/AppBranding+CoachBooking.swift`, a `nonisolated extension AppBranding.Coaches`:
  `mySessionsSegment` "My sessions" (the root's second segment); `Coaches.Schedule`
  (`lily/Config/AppBranding+CoachBooking.swift:AppBranding.Coaches.Schedule`, the schedule page: `title` "Pick a
  time", the arrows' labels `previousWeek` and `nextWeek`, the legend's `free` under the role key "Free (time)"
  with the `en` value "Free", since "Free" alone is the word for an offer without a price, `taken` "Taken" and
  `yourPick` "Your pick", `emptyTitle` "No times this week" with `emptyMessage`, `loadFailedTitle` "Couldn't
  load the times", `zoneNote(_:)` "Times are in your time zone: %@", `proceed`, which is
  `AppBranding.Interests.proceed`, "Continue", and has no key of its own, and the constant `dayTimeSeparator`
  (", ", between a day and its time on one line; not localized, the two parts are the system's wording) and,
  since the review-fix pass of 2026-12-07, the constant `clockSeparator`, a `Character`, ":" (what stands
  between a time's hour and its minutes: a grid cell too narrow for "09:30" splits its label there and sets the
  hour over the minutes; not localized either,
  `lily/Config/AppBranding+CoachBooking.swift:AppBranding.Coaches.Schedule.clockSeparator`); `Coaches.Request` (the request
  sheet: `title` "Request a session", `notePlaceholder` "Note for the coach (optional)", `submit` "Request
  booking", `approval(_:)` "%@ approves each request before it is booked." and `paidOnTheSpot(_:)` "%@, paid on
  the spot"); `Coaches.Sessions` (My sessions: the section titles `waiting`, `upcoming` and `past` under the
  role keys "Waiting for approval (section)", "Upcoming (sessions)" and "Past (sessions)", each with an explicit
  `en` value, the first because the status `statusPending` speaks of one request and a section of several,
  and, since the review-fix pass of 2026-12-07, a fourth section title between `upcoming` and `past`,
  `calledOff` under the role key "Called off (sessions)" with the `en` value "Called off": the sessions declined
  or cancelled whose time has not come yet, which are past ones once it has
  (`lily/Config/AppBranding+CoachBooking.swift:AppBranding.Coaches.Sessions.calledOff`;
  `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.calledOff`),
  `cancelRequest` "Cancel request", `cancelSession` "Cancel session", the confirmation's `cancelTitle` "Cancel
  this session?", `cancelMessage` and `keepSession` "Keep session", `rate` "Rate", `finished` under the role
  key "Finished (booking)" for a confirmed session that took place, the empty state's `emptyTitle` "No sessions
  yet", `emptyMessage` and `findCoach` "Find a coach", and the guest prompt's `guestMessage`); thirty new
  catalog keys; every key is in the catalog in all seven languages; and, since slice Y4 of 2026-12-07 (the
  coach's side), the copy of becoming a coach and of coaching in `lily/Config/AppBranding+Coaching.swift`,
  another `nonisolated extension AppBranding.Coaches`: `coachingSegment` "Coaching" (the root's third segment);
  `Coaches.Become` (`lily/Config/AppBranding+Coaching.swift:AppBranding.Coaches.Become`, the paged flow: a title
  and a caption per step, `sportsTitle` "What do you coach?" with `sportsCaption`, `aboutTitle`, which is
  `AppBranding.About.title` and has no key of its own, with `aboutCaption` (since 2026-12-08 "Your name, a
  headline for your card, and a few lines on how you coach.", the step asking for the name the coach is listed
  under; "A headline for your card, and a few lines on how you coach." before, a key that left the catalog),
  `offersTitle` "What do you offer?"
  with `offersCaption`, `placeTitle` "Where do you coach?" with `placeCaption`, `hoursTitle` with `hoursCaption`;
  the fields' `headlinePlaceholder` and `aboutPlaceholder` (the name field over them reads the profile editor's
  `DisplayName.placeholder` and `DisplayName.footer`); `submit` "Start coaching"; and `message(for:
  CoachDraft.Issue)`, the line under a step's fields for one issue, which since 2026-12-08 answers the name's
  three issues through the private `nameMessage(for:)`, asked between the lists' and the fields' messages:
  `.nameMissing` "Enter your name", `.nameIsPlaceholder` the profile editor's `DisplayName.defaultSubtitle` and
  `.nameTooLong` its `DisplayName.tooLong(limit:)` over `AppConfig.DisplayName.length.upperBound`, so the name
  is worded and limited as the profile's own editor has it
  (`lily/Config/AppBranding+Coaching.swift:AppBranding.Coaches.Become.message(for:)`)); `Coaches.Offers` (the
  list of a coach's
  offers and the page that adds or edits one: `title`, `add` "Add offer", `newTitle`, `editTitle`,
  `namePlaceholder`, which is `Groups.Create.nameField`, `length`, `price`, `delete`, `limit`, the line under a
  full list, `lastOffer`, the line where the delete would stand on a coach's only offer, and `message(for:
  CoachOfferDraft.Issue)`); `Coaches.Hours` (general availability: `title`,
  `caption`, `add` "Add hours", `newTitle`, `editTitle`, `days`, `from` and `to` under the role keys "From
  (time)" and "To (time)", a time of day where the filter's "From" and "Until" speak of dates, `delete`, `none`,
  `limit`, `message(for: HoursRuleDraft.Issue)`, and the two constants `rangeSeparator`, a dash between
  non-breaking spaces between the two ends of a run of days or of hours, and `listSeparator` ", " between the
  runs of days a rule names (since 2026-12-10 an alias of the shared `Events.listSeparator`, so the app has
  the one); neither is localized, the ends being the system's wording; and, since the
  review-fix pass of 2026-12-07, `showHours(_:)` "Show %@", what a gap's mark on the coach's own grid does, read
  aloud with the hours it stands for, "Show 06:00 – 16:00",
  `lily/Config/AppBranding+Coaching.swift:AppBranding.Coaches.Hours.showHours(_:)`); `Coaches.Dashboard`
  (the Coaching pane: `requests` and the counted `requests(_:)`, `noRequestsTitle` with `noRequestsMessage`,
  `newClient`, `sessionWithYou(_:)`, which takes the number already worded, `quoted(_:)`, a note in the
  language's own quotation marks, `asked(_:)`, `approve`, `decline`, which is `Inbox.decline`, `declineTitle`,
  `keepRequest`, `answerMessage`, the line under both confirmations, `thisWeek`, `later` under the role key
  "Later (sessions)", the counted `sessionsThisWeek(_:)`, the three link rows' `schedule`, which is
  `Create.tournamentSchedule`, `scheduleSubtitle`, `offersSubtitle`, `profile` and `profileSubtitle`, and
  `paused`); `Coaches.ScheduleEditor` (the coach's schedule page: `weekTitle`, `weekCaption`, the legend's `open`
  and `closed` under the role keys "Open (hours)" and "Closed (hours)", `booked`, `requested`, `changedDay`,
  `resetDay`, `bookingsFootnote` and `tooManyStretches`); and `Coaches.Profile` (the coach profile page:
  `sports`, `place`, which is `Create.eventPlace`, `listed` with `listedFootnote`, and `viewPage`). The same
  slice made the price field's two hints properties of `Events.Create` in the root file, `priceUnreadable`
  "Enter the price as a number" and `priceOutOfRange` "Enter a price with at most two decimals" (literals inside
  `Events.Create.message(for:)` before; the keys are unchanged), which that function and
  `Coaches.Offers.message(for:)` both read
  (`lily/Config/AppBranding.swift:AppBranding.Events.Create.priceUnreadable`); and, since slice Y5 of 2026-12-07
  (reviews and notifications), the copy of writing a review and of what the app says about a booking elsewhere
  in `lily/Config/AppBranding+CoachReviews.swift`, a third `nonisolated extension AppBranding.Coaches`:
  `Coaches.Review` (`lily/Config/AppBranding+CoachReviews.swift:AppBranding.Coaches.Review`, the review sheet:
  `title(coach:)` "How was your session with %@?", the sheet's question, the coach by their whole name since
  the app knows no first names; `notNow` "Not now"; `tagsCaption` "What stood out?", over the quick tags;
  `textPlaceholder` "Tell others how it went (optional)"; `post` "Post review"; `write` "Write a review", on a
  coach's page while the caller has a finished session with them not yet reviewed; the `%lld` plural
  `stars(_:)` "%lld stars", a star of the input read aloud; and `report` "Report review", the item in a review
  card's menu and the title of the report sheet it opens) and `Coaches.Notice`
  (`lily/Config/AppBranding+CoachReviews.swift:AppBranding.Coaches.Notice`, a notice about a booking, read by
  the inbox's five booking cards, the Chats row's caption and the chat's request card: the cards' captions
  `requestedTitle` "Session request", `approvedTitle` "Session confirmed", `declinedTitle` "Request declined",
  `cancelledTitle` "Session cancelled" and `reminderTitle` "Session reminder"; the sentences, each naming a
  person and an offer, `requested(by:offer:)` "%@ asks for %@", `approved(by:offer:)` "%@ with %@ is confirmed"
  (the offer first, worded so that no verb takes the coach's gender), `declined(by:offer:)` "%@ can't take %@",
  `cancelled(by:offer:)` "%@ cancels %@" (whoever called the session off) and `session(offer:with:)` "%@ with
  %@" (what a reminder is about); what a card's chevron is read aloud as, `openCoaching` "Open Coaching" on a
  coach's notice and `openSessions` "Open My sessions" on a booker's, in the inbox and on the chat's card alike;
  and `youRequested(offer:)` "You asked for %@", the chat card's line when the caller is the one who asked); 21
  new catalog keys, every one in the catalog in all seven languages; the review-fix pass of 2026-12-07 added
  three more, "Called off (sessions)", "No coach here lists prices in %@" and "Show %@", in all seven languages
  too, the catalog standing at 1,110 keys then; the coach's name of 2026-12-08 added four, "Enter your name",
  the about step's new caption and the popup's "Your name is missing" with its body "Coaches are listed under
  their name. Add yours and save again." (both read by `ErrorMessageMapper`), and took the old caption out, in
  all seven languages, the catalog standing at 1,113 keys), `Tournaments` (+ `Create`, `Schedule`, `Match`,
  `Standings`; the captaincy
  hand-over's copy was removed 2026-12-01 with its catalog keys: `changeCaptain` "Change captain", the Your team
  card's hand-over menu of 2026-11-30, then `makeCaptainAction` "Make captain", the button on a teammate's row and
  the hand-over confirmation's button, and `makeCaptainConfirmation(name:)` "Make %@ the captain?").
- Representative functions: `Events.spotsLeft(_:)`, `Events.joined(_:of:)`, `Events.Create.capacity(_:needed:)`,
  `Events.Create.name(for: PlayerLimit)`, `Events.Create.message(for: EventDraft.Issue)`, `Events.Create.coordinateText(_:)`,
  `Groups.members(_:)`, `Groups.caption(_:)`, `Groups.Create.message(for: GroupDraft.Issue)`, `Chat.replyingTo(_:)`,
  `Chat.Pins.pinnedMessage(_:of:)`, `Chat.Polls.voterCount(_:)`, `Chat.tournamentStarted(format:)`,
  `Inbox.invitedYou(inviter:group:)`, `Inbox.wasCancelled(_:)` and `Inbox.isNowYours(_:)` (the account-deletion
  notices' sentences, beside `Inbox.openGroup`; 2026-11-08), `Intro.headline(for: IntroSlide) -> [String]`, `People.name(_:isSelf:)`,
  `Tournaments.entries(_:of:teamSize:)`, `Tournaments.Create.message(for:format:)`,
  `Tournaments.Create.teamSizeNote(_:)` (2026-11-29, the line under the wizard's entries card: "Each team can have up
  to %lld players; its captain invites people or adds them by name." for a size above one, "Players enter on their
  own, one entry each." for one — two catalog keys in all seven languages), `Tournaments.Match.score(_:_:)`,
  `Tournaments.Match.status(_: MatchStatus)`, `Feedback.tooLong(limit:)`, `Moderation.blockConfirmationTitle(name:)`.
- The map's panel for a selected pin (2026-12-04), all in `lily/Config/AppBranding+EventsMap.swift`, an extension
  of `AppBranding.Events`: `eventPage` ("Event page", the link from the panel to the event's own page: a capsule
  in the panel's foot, at rest and pulled up alike, since round 4 of that day; a row of the pulled-up details
  before)
  and `tournamentPage` ("Tournament page", the same link on a tournament's page of the panel, added later that
  day), `showDetails` and `hideDetails` ("Show details", "Hide details", the grabber's two labels, for those who cannot
  drag; a panel with nothing to pull up has no grabber button, so neither is read there), `position(_:of:)`
  ("%lld of %lld", which of the games and tournaments on one spot the panel shows) and
  the pager's steps
  `previousHere` and `nextHere`, the role keys "Previous (here)" and "Next (here)" with the English values
  "Previous" and "Next" (`lily/Config/AppBranding+EventsMap.swift:AppBranding.Events.eventPage`,
  `AppBranding.Events.tournamentPage`,
  `AppBranding.Events.showDetails`, `AppBranding.Events.hideDetails`, `AppBranding.Events.position(_:of:)`,
  `AppBranding.Events.previousHere`, `AppBranding.Events.nextHere`). The seven keys are in the catalog in all seven
  languages; ru, es, fr, uk, pl and pt owe a native read. (From 2026-11-06 until the map's card list was deleted
  2026-12-04 the file held that list's `eventsHere(_:)`, "%lld events here", and `moreBelow(_:)`, "+%lld more";
  both keys left the catalog.)
- The line that says a filter is on (2026-12-10). `lily/Config/AppBranding+FilterLine.swift`, an extension of
  `AppBranding.Events.Filter`: `anywhere` ("Anywhere", no radius at all, where the default has one),
  `atLeastGoing(_:)` ("%lld+ going", an attendee floor in words; the sheet's chip says the number alone) and
  `lineLabel` ("Filtered by", what VoiceOver reads before the criteria), the words `EventFilterLine` and
  `FilterLineBar` add to the filter sheet's own
  (`lily/Config/AppBranding+FilterLine.swift:AppBranding.Events.Filter.anywhere`,
  `AppBranding.Events.Filter.atLeastGoing(_:)`, `AppBranding.Events.Filter.lineLabel`). Two pieces of the
  line that are no words, and so no catalog keys: `andMore(_:_:)` in the same file, the first few names of a
  list and how many more it holds ("Football, Tennis +2": the names, a space, "+" and the count), and in the
  root file `Events.listSeparator`, the `static let` ", " between the names of a short list inside one caption
  part ("Football, Tennis"), which `EventFilterLine` puts between its sports and its times of day,
  `CoachFilterLine` between its days, and `Coaches.Hours.listSeparator` aliases
  (`lily/Config/AppBranding+FilterLine.swift:AppBranding.Events.Filter.andMore(_:_:)`,
  `lily/Config/AppBranding.swift:AppBranding.Events.listSeparator`). And in
  `Coaches.Filter` (`lily/Config/AppBranding+CoachScreens.swift`), for Find's line (`CoachFilterLine`):
  `upTo(_:)` ("up to %@", a price cap) and `ratedFrom(_:)` ("%@+ rating", a rating floor)
  (`lily/Config/AppBranding+CoachScreens.swift:AppBranding.Coaches.Filter.upTo(_:)`,
  `AppBranding.Coaches.Filter.ratedFrom(_:)`). With `loading`, six new catalog keys ("Loading", "Anywhere",
  "%lld+ going", "Filtered by", "up to %@", "%@+ rating"), each in the catalog in all seven languages, the
  catalog standing at 1,119 keys; ru, es, fr, uk, pl and pt owe a native read (`docs/notes/events.md`,
  2026-12-10).
- The line-holder (2026-12-10). `lily/Config/AppBranding+LineHolder.swift`, an extension of `AppBranding`:
  `static let lineHolder = " "`, one space: text nobody reads, which keeps one line's height where the words
  are not known yet, so they land in room that was held for them. It is no copy: it goes through no
  `localized(...)`, has no catalog key and is the same in every language, hence a `let`. Two readers, each of
  which declared a constant of its own until then: the hidden caption that keeps the headline's line in the
  header of a coach's page (`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.title`) and the
  name on a poll voter's row that is not known yet
  (`lily/Features/Chat/Views/PollVotersSheet.swift:PollVotersSheet.row`)
  (`lily/Config/AppBranding+LineHolder.swift:AppBranding.lineHolder`).
- The Settings screen (2026-11-07, `lily/Config/AppBranding+Settings.swift`): `Settings.title` ("Settings", the
  screen's title and its link row on the profile root), `Settings.rowSubtitle` ("Language, currency and your account"),
  `Settings.privacySubtitle` ("How your data is handled") and `Settings.termsSubtitle` ("What you agree to"); the legal
  rows' titles stay `Moderation.termsLink` / `privacyLink`; since 2026-11-08 both legal rows push the in-app
  documents below instead of opening `AppConfig.Moderation.termsURL` / `privacyURL` (the privacy row by owner
  correction, the terms row by the owner decision that agreement is by use and the app never prompts for terms).
- The in-app privacy policy (2026-11-08, owner correction; `lily/Config/AppBranding+Privacy.swift` and
  `AppBranding+PrivacyDetails.swift`): `Privacy.sections` — seven `Legal.Section`s (`whoWeAre`, `storage`,
  `residency`, `sharing`, `deletion`, `rights`, `changes`) of `Legal.Paragraph`s (an optional bold `lead`, a `body`),
  31 keys mirroring Laurel's `src/main/resources/pages/privacy.html` section for section and fact for fact — the
  in-app copy and the served page change together, in the same change. The page's date line and self-referencing
  footer stay on the page alone: `Privacy.updated` and `Privacy.alsoAt` left with their catalog keys (owner decision
  2026-11-08). `PrivacyConfigTests` pins the shape and that every key resolves in all seven languages. Since
  2026-12-01 the `storage` section's account paragraph and the `deletion` section's first paragraph name the
  interests (stored with the profile, ordering what the user sees together with the per-sport counters, deleted with
  the account): two keys replaced, the count unchanged, Laurel's page carrying the same sentences.
- The in-app terms of use (2026-11-08, owner decision: agreement is by use, the app never prompts to accept terms;
  `lily/Config/AppBranding+Terms.swift`): `Terms.sections` — six `Legal.Section`s (`service`, `conduct`,
  `moderation`, `account`, `changes`, `contact`) of one lead-less paragraph each, 11 new keys plus the shared
  `Changes` heading (`Legal.changesTitle`, one declaration), mirroring Laurel's `src/main/resources/pages/terms.html`
  minus the page's version stamp — no version is put to the reader and nothing asks to be accepted; the two sides
  change together, in the same change. `TermsConfigTests` pins the shape, the agreement-by-use framing (no "version",
  the "you agree to these terms" sentence) and that every key resolves in all seven languages.
- The sign-up agreement (2026-11-08, the gate removal's other half): `AppBranding.signUpAgreement(terms:privacy:)`
  (key "By creating an account you agree to the %@ and %@."), rendered by `EmailSignInView.agreementFootnote` under
  `AccessibilityIdentifiers.authAgreement` with the two names as link runs carrying `AppConfig.Legal.termsLink` /
  `privacyLink` (`iskra://legal/...` tokens, not web addresses; `LegalDocument(agreementURL:)` routes them — the
  nested `LegalSheet.Document` until 2026-12-03, when the sheet was deleted and the documents became pages pushed
  over the form).
  Gone with the terms sheet: `AppBranding.Moderation.termsTitle`, `termsMessage`, `accept`, `supportLink`;
  `AppConfig.Moderation.supportURL`; `AppConfig.API.Paths.meTerms`; `LaunchArguments.mockTermsPending`;
  `AccessibilityIdentifiers.termsAccept`, `termsSignOut`, `termsDeleteAccount`. The privacy `changes` paragraph reads
  agreement-by-use (changed together with laurel's page). `SignUpAgreementTests` pins the key in all seven languages.
- The creation wizard's chrome (2026-11-10, reworked with the owner's third design round 2026-11-11;
  `lily/Config/AppBranding+Create.swift`): `Create` — the one-idea step titles (`eventName` "Event name",
  `groupName` "Group name" and `tournamentName` "Tournament name", three keys of their own since 2026-11-30 so the
  first step names the kind — one shared "Name" before, the group's and the tournament's aliasing `eventName` —
  `eventType`
  "Type", `eventWhen` "When", `eventGroup` "Hosting group", `eventPlace` "Place", `eventPlayers` "Players",
  `eventDetails` "Details", `groupDescription` "Description", `groupPermissions` "Permissions",
  `tournamentSchedule` "Schedule"; the other group and tournament titles alias these and the kinds' existing keys), one
  caption under every step title (the third round's correction: `eventNameCaption`, the shared `typeCaption`,
  `eventWhenCaption` naming the optional finish, `eventGroupCaption`, `eventPlaceCaption` aliasing `whereHint`,
  `eventPlayersCaption`, `eventDetailsCaption`, `groupNameCaption`, `groupDescriptionCaption`, `groupTypeCaption`,
  `groupVisibilityCaption`, `groupPlaceCaption`, `groupPermissionsCaption`, `tournamentNameCaption`,
  `tournamentFormatCaption`, `tournamentScheduleCaption`, `tournamentGroupCaption`, `tournamentPlaceCaption`,
  `tournamentEntriesCaption`, `tournamentWhoCaption`, `tournamentDetailsCaption` — plain sentences in the app's
  voice, no jargon and no semicolons, each in all seven languages), `tournamentFollowsGroup`, `typeSearch`, `typeSearchNoMatch`
  ("Search types", the type grid's field; the edit form's expander chip reads `Groups.seeAll` and `Groups.showLess` directly — its
  `typeShowAll` wrapper, a duplicate of the same key, removed 2026-11-15), `next` ("Next"), `step(_:of:)` ("Step %lld of %lld",
  plain string units in every language — identical across plural categories by design, so xcstringstool's two-`%lld`
  pivot warning never fires; see `docs/notes/localization.md` 2026-11-10; since the second round the progress mark's
  accessibility label), and the discard confirmation
  `discardTitle` ("Discard this draft?"), `discard`, `keepEditing`. The kind-page keys — `kindTitle` ("What are you
  creating?") and the `kindEvent`/`kindGroup`/`kindTournament` aliases — left with the kind page (2026-11-11); the
  wizard's fields keep each kind's existing `Create` copy and the final step reuses each kind's submit.
  `Events.Create` gained the finish-time copy (`endsAt` "Finish time", `addEndsAt` "Add a finish time",
  `removeEndsAt` "Remove the finish time") with `.endsBeforeStart` mapped in `message(for:)` ("Set the finish time
  after the start"), and `Events.until(_:)` ("Until %@") is the facts card's finish line (2026-11-11).
- The one helper every string goes through: `nonisolated func localized(_ key: String.LocalizationValue) -> String`
  (`lily/Core/Localization/Localized.swift:localized`); a `\(count)` interpolation becomes the catalog's `%lld` or `%@`.

### `DesignTokens` (`lily/Config/DesignTokens.swift:DesignTokens`)

- Nested enums: `Spacing` (`xs 4`, `sm 8`, `md 12`, `lg 16`, `xl 24`, `xxl 32`), `Radius` (`md 16`, `card 22`, `bubble 18`,
  `quote 10`, `screen 32`, `pollPill 14`), `Duration` (`fast 0.2`, `normal 0.35`, `slow 0.6`,
  `landingFade = slow`, 2026-12-04: the cross-fade between the landing and the shell in `AppRootView`, which
  `AppNavigation.leaveShell()` waits out before a sign-out ends the session; `viewerTransition 0.28`,
  `tabBarFade 0.15`, 2026-12-04: the tab bar's fade out before a detail hides it and in after it is shown again;
  `mapPanelLeave 0.1`, 2026-12-04: the fade of the map's panel as it leaves, shorter than the rise of the one
  taking its place; named `mapCardLeave` for the hours that day the panel was cards; since 2026-12-05 also how
  long the floating "+" waits before it comes down, or fades back, after a panel that has gone,
  `RidesAbovePanel`; `arrival 0.25`, 2026-12-10: the fade of content into the space it was awaited in,
  `arrivalFade(on:)` and `Animation.arrival` of `lily/Core/UI/Layout`,
  `lily/Config/DesignTokens.swift:DesignTokens.Duration.arrival`),
  `Layout` (`screenMargin = Spacing.lg`, `detailMargin = Spacing.xl`, `fieldHeight 50`, `controlHeight 44`, `popupMaxWidth 520`;
  `loadingSpaceSize 20`, 2026-12-10: the room `LoadingSpace` keeps where content is awaited
  (`lily/Config/DesignTokens.swift:DesignTokens.Layout.loadingSpaceSize`);
  the one-time code's boxes, 2026-12-03 (`CodeBoxesField`): `codeBoxHeight 56`, each box at least this tall,
  `codeBoxCursorWidth 1.5`, the accent rim of the box the next digit lands in, `codeDigitMinimumScale 0.6`, how far
  a digit shrinks at the largest type sizes;
  `signInColumnPadding = Spacing.xl` in `+Layout.swift`, 2026-12-05: the padding around the columns of the
  sign-in sheet's two pages (`SignInOptionsScreen.column`, `EmailSignInView.body`) and the foot padding
  `SignInSheet.restDetent` hands `SignInFormFit.restHeight(overHalf:footPadding:)`, one token because the sheet's
  fitted height counts the email form's padding at the foot as room the half sheet may cut
  (`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout`);
  `sheetGrabberRoom = Spacing.lg` and `sheetTopFadeHeight = Spacing.xl` in the same file, 2026-12-08: the band
  at a sheet's top edge that its grabber stands in, kept clear of scrolled rows, and how far under it they fade
  out; together, 40 pt, they are where a sheet's form begins at rest, read by Core's `SheetTopFade` and by the
  review sheet's top padding (`CoachReviewSheet`)
  (`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout.sheetGrabberRoom`,
  `DesignTokens.Layout.sheetTopFadeHeight`);
  iPad `wideMinWidth 1000`, `readableWidth 720`, `cardMinWidth 340`, `cardMaxWidth 520`, `chatsSidebarIdealWidth 360`),
  `Opacity` (`glassTint 0.22`, `glassUnderlay 0.35` (2026-12-04: the black laid under every plain glass surface,
  `LilyTheme.glass`; since 2026-12-10 under those alone, the band of the same black that lay under the tab bar
  from 2026-12-04, `TabBarUnderlay`, being removed; it replaced
  `darkGlassTint 0.45`, the black tint of 2026-12-03, removed because a tint is the material's own),
  `secondaryOnAccent 0.82` in `+Polls.swift`, white at which reads 4.66:1 on the accent,
  `pressedTextButton 0.6` in `+Layout.swift`, ...), `Aurora` (`landingIntensity 0.85`, `contentIntensity 0.55`, `frameInterval 1/30`,
  `revealDuration 3.5`, `driftPeriods [4, 5, 7, 9]`, `glowPeriod 5`, `ripplePeriod 6`, `rippleCrossPeriod 11`,
  `driftAmplitude 0.16`, `edgeDriftAmplitude 0.14`, `rippleSwing 0.35`, `rippleCrossSwing 0.15`, `glowSwing 0.2`,
  `coreOpacity 0.55` (2026-12-04, the owner's "make the background move even more": `[7, 9, 11, 13]`, 9, 11 and
  17, amplitudes 0.15 and 0.08 and swings 0.25 and 0.12 on 2026-12-03, the owner's "colours move faster";
  `[19, 23, 29, 37]`, 23, 29 and 41 before that; `emberOpacity` was removed 2026-12-03 with the aurora's amber
  ember), `driftWeights [0.5, 0.3, 0.2]`, `grainSeed 0x4C69_6C79`),
  `Typography` (`headlineSize 44`, `headlineTracking -1.8`, `titleTracking -0.5`), `Symbols` (SF Symbol names:
  `home = "house"`, `explore = "magnifyingglass"` (`"binoculars"` until 2026-12-03), `game = "calendar"`,
  `profile = "person"`, `groups = "person.3"`, `tournament = "trophy"` (since 2026-12-04 also a tournament's pin
  on the Explore map, `MapEntry.symbolName`), `passwordShow = "eye"` and
  `passwordHide = "eye.slash"` (2026-12-03, the eye in a password field), ...), `MessageArrival` (`+Groups.swift`),
  `TabBar.symbolWeight: UIImage.SymbolWeight = .bold` (`.light` until 2026-12-03: the tab glyphs are plain outline
  shapes drawn bold, the owner's "icons less detailed, more bold") plus the drawn
  Chats-badge metrics (2026-11-12: `badgeCenterOffset` (−1, +4) from the glyph's top-right corner — y 9 → 6 and then
  6 → 4 on 2026-11-13, the seventh round and the chat-corrections round after it: the capsule 3 pt and then 2 pt
  higher, the left overlap kept; the 2026-11-17 inward pull to (−5, +5) and its `minimizedCircleRadius` /
  `minimizedCircleClearance` tokens were reverted 2026-11-19, the owner's call — and the in-bar overlay itself
  was reverted 2026-11-22, the composite the one badge on every width (the Shell Views contract) —,
  `badgeGlyphPointSize` 23, `badgeHeight` 20, `badgeFontSize` 13, `badgeHorizontalPadding` 5, `badgeCountCap` 99,
  `badgeTextColor` white, `unselectedGlyphColor` white (2026-11-19: the fade knobs and `paneVisibleAlpha` were
  deleted with the hand-run fade; 2026-11-20: `badgeZPosition` with the platter-sibling mount; 2026-11-22: the
  overlay machinery deleted with the revert; 2026-12-10: `underlayFade 10`, how far into the bar's room its
  dark underlay came in since 2026-12-04, removed with `TabBarUnderlay`: the bar is the system's own, with
  nothing laid under it),
  and `Layout.profileCornerSize` 36 (the corner profile button's circle, 2026-11-07) with
  `Layout.profileCornerCapsuleInset` 10 (the hidden capsule's content inset the circle backs out of, owner
  correction 2026-11-08), all in `lily/Config/DesignTokens+Shell.swift`.
- Sport marks (`lily/Config/DesignTokens+SportMarks.swift`, 2026-11-06): `Layout.sportGlyphFraction
  0.46`, `sportMarkGlowRadius 4`, `sportMarkRimWidth 0.5`, `chipMarkSize 16`; `Opacity.sportMarkGlow 0.45`,
  `sportMarkRim 0.18`, `sportGlassTint 0.55`
  (`lily/Config/DesignTokens+SportMarks.swift:DesignTokens.Layout`, `DesignTokens.Opacity`). (The file also held
  the map cards' tokens until the cards were deleted 2026-12-04: `mapCardMarkSize`, `mapCardMeterWidth`,
  `mapCardTitleLines`, `mapCardListFade`, `mapCardVisibleShare`, `mapCardListUnmeasuredHeight`,
  `mapCardEdgeSlack`, `mapMorePillEntryScale`, `Opacity.mapCardCapsuleFill`, `Opacity.mapPanelCardWash` and
  `Symbols.moreBelow`.) The map's panel for a selected pin (`lily/Config/DesignTokens+MapPanel.swift`, 2026-12-04;
  `PullUpPanel`, `EventMapPanel`): `Layout.mapPanelRadius 28` (the panel's corners, close to the floating tab
  bar's), `mapPanelMargin 8` (its distance from the screen's sides), `mapPanelMaxWidth 420` (its greatest width,
  while `LayoutMode.isRegular`), `mapPanelGrabberWidth 36`, `mapPanelGrabberHeight 5`, `mapPanelDragSlop 12` (how far a
  drag travels before the panel reads it as one), `mapPanelDragThreshold 40` (how far to pull it up, fold it or
  send it away), `mapPanelDragResistance 0.2` (the share of the finger's travel the panel follows where the drag
  leads nowhere at once), `mapPanelMarkSize 44`, `mapPanelMeterWidth 48`, `mapPanelCloseSize 30`,
  `mapPanelTitleLines 2`, `mapPanelDescriptionLines 4`, `mapPanelWishLines 2`, and since 2026-12-05, for the
  floating "+" that rides above the panel on a phone (`FloatingButtonLift`, `lily/Core/UI/Layout`),
  `floatingButtonPanelGap 12` (from the panel's top edge to the button's layout box; the drawn circle overhangs
  its box by about 3 pt, so about 9 pt of air shows) and
  `floatingButtonTopClearance 64` (the room kept free under the top of the map for its location button, which
  the "+" must not ride into: where the lifted button would reach into it, the button fades away instead), and
  since 2026-12-10, for a spot that holds several things and for the filter's line over the map:
  `mapPanelColumnWidth` (= `mapPanelMaxWidth + 2 * mapPanelMargin`, 436: the panel's column on a wide map, its
  greatest width and its margins, which `EventsMapView` frames the panel's room by now that the panel keeps
  its own side margins), `mapPanelPageSpacing 8` (between two pages of a spot that holds several),
  `mapPanelPagePeek 24` (how much of the neighbour's edge shows beside the page), `mapPanelOverdraw 4_000` (how
  far past its own bounds the row of pages may draw where nothing cuts it, further than any screen reaches;
  the row's clip shape, `ColumnSides`) and `mapControlsReserve` (= `floatingButtonTopClearance`, 64: the same
  room beside the map's trailing edge, which the filter's line keeps clear of the location button)
  (`lily/Config/DesignTokens+MapPanel.swift:DesignTokens.Layout.mapPanelColumnWidth`,
  `DesignTokens.Layout.mapPanelPageSpacing`, `DesignTokens.Layout.mapPanelPagePeek`,
  `DesignTokens.Layout.mapPanelOverdraw`, `DesignTokens.Layout.mapControlsReserve`; the spacing and the peek
  are read, with `mapPanelMargin`, through `MapPanelPaging`, `lily/Features/Events/Models`);
  `Opacity.mapPanelGrabber 0.3`,
  `mapPanelWash 0.1` (the ink wash under the panel's chips, its close button and, since round 4 of that day, the
  capsule that links to the page: plain fills, since glass on the panel's glass reads muddy), `mapPanelRule 0.12`
  (the rule between the summary and the details);
  `Symbols.directions = "arrow.triangle.turn.up.right.diamond"` and `Symbols.previous = "chevron.left"` (the step
  back between the events of one spot; the step on is the app's one `Symbols.chevron`)
  (`lily/Config/DesignTokens+MapPanel.swift:DesignTokens.Layout`, `DesignTokens.Opacity`,
  `DesignTokens.Symbols`). The Settings screen's glyphs (2026-11-07,
  `lily/Config/DesignTokens+Settings.swift`): `Symbols.settings = "gearshape"` (the profile root's link row),
  `Symbols.activity = "clock.arrow.circlepath"` (the history row, 2026-11-25),
  `Symbols.notifications = "bell.badge"` (the Notifications row, 2026-11-26),
  `Symbols.privacy = "lock.shield"` and `Symbols.terms = "doc.text"` (the legal rows), beside that file's dropdown tokens;
  `Spacing.accountActions` 0 joined it 2026-11-08 (owner correction): Sign out and Delete account stack flush
  at the settings list's end, with `Spacing.accountActionsFoldClearance` 16 padding the group's top on regular
  layouts alone, so the iPad form sheet's fold lands on blank slack, never mid-glyph (the same day's follow-up);
  `Spacing.stackedTextActions` 0 joined it 2026-12-03: two text actions stacked as one group, flush for the same
  reason (the code step's Resend code over Back to sign in).
  The deleted-account mark (2026-11-07, `lily/Config/DesignTokens+Profile.swift`): `Symbols.deletedUser = "person.slash"`,
  drawn by `Tombstone` beside the localized "Deleted user" name; the delete summary's consequence marks joined that
  file 2026-11-08 (owner correction, the styled consequences list): `Symbols.deletionGroupsTransferring = "person.2"`,
  `deletionGroupsDeleted = "person.2.slash"`, `deletionEventsCancelled = "calendar"`, `deletionEntriesWithdrawn =
  "trophy"`, `deletionTournamentsCancelled = "trophy.fill"` (filled: the organizer's own, told from the entered),
  `deletionMessages = "bubble.left"` — `DeleteAccountScreen`'s rows (`DeleteAccountSheet` until 2026-12-03), the accent on the mark. The cancellation notice's mark (2026-11-08,
  `lily/Config/DesignTokens+Inbox.swift`): `Symbols.eventCancelled = "calendar.badge.exclamationmark"`. The creation
  wizard's chrome (2026-11-10, second design round, `lily/Config/DesignTokens+Create.swift`):
  `Layout.wizardProgressBarHeight` 4 and `Opacity.wizardProgressTrack` 0.25 (the progress mark's capsule and its
  track), `Layout.wizardEntranceOffset` 12 (the step content's slide-up on entry), `Symbols.anyType = "asterisk"`
  (the group type page's "Any type" card; slice 3, 2026-11-11), and, with the third design round (2026-11-11),
  `Layout.wizardTypeColumns` 2 with `Layout.wizardTypeCardHeight` 44 (the type grid's compact cards) and
  `Symbols.removeFinishTime = "xmark.circle.fill"` (the finish time's clear button) and
  `Symbols.currencyMenu = "chevron.up.chevron.down"` (the price field's currency-menu mark), and, with the round-5
  fix pass (2026-11-12), `Layout.wizardBarClearance` 76 (the step content's own bottom clearance for the transparent
  bottom bar, whose inset the keyboard's safe area swallows). In `DesignTokens.swift`,
  `Layout.pressedCardScale` is 0.97 (`mapCardListMaxHeight`, `mapSelectedCardWidth` and `floatingButtonFootprint`
  stood beside it until 2026-12-04, when the map's card list, and the room it kept beside the "+", were deleted;
  `DesignTokens+Groups.swift` lost `accessibilityPreviewLines` the same way). `tapSlop 10` (2026-12-04) is
  how far a finger may travel and still be tapping, for the recognizers that judge it themselves:
  `MapTapRecognizer` on the Explore map (UIKit's own tap recognizer forgave a 36 pt drag) and `TouchDownRecognizer`
  under every `lilyTextButton` (past it the touch is a scroll, not a press). It stands beside `controlHeight`; it
  was `mapTapSlop`, the map's alone, until the text buttons shared it later that day
  (`lily/Config/DesignTokens.swift:DesignTokens.Layout.tapSlop`). What a map pin takes a
  tap on besides itself (`MapTap`, 2026-12-04), as measured of MapKit's own selection: `mapPinTapMargin 20` (this far
  around the pin) and the title under it, reckoned at `mapPinTitleCharacterWidth 6` a character plus
  `mapPinTitlePadding 16`, no wider than `mapPinTitleMaxWidth 170` (where MapKit wraps a title), and
  `mapPinTitleHeight 34` tall for one line or `mapPinTitleTwoLineHeight 44` for a title longer than
  `mapPinTitleWrapLength 24` characters (`lily/Config/DesignTokens.swift:DesignTokens.Layout.mapPinTapMargin`,
  `mapPinTitleCharacterWidth`, `mapPinTitlePadding`, `mapPinTitleMaxWidth`, `mapPinTitleHeight`,
  `mapPinTitleTwoLineHeight`, `mapPinTitleWrapLength`; until tournaments crowded the map the same day the title's
  room was one rectangle for every pin, `mapPinTitleWidth 170` by `mapPinTitleHeight 44`, and the tokens marked
  where a tap was left to MapKit). `mapFurnitureMargin 10` (2026-12-04, beside `mapPinTapMargin`) is how far
  around MapKit's "Legal" link and its logo a touch is left to MapKit, which answers a tap there itself, by where
  it fell (`MapTapGesture.isOnMapFurniture(at:in:)`; the margin rings those two alone, not the map's controls;
  `lily/Config/DesignTokens.swift:DesignTokens.Layout.mapFurnitureMargin`). The People card's avatar stack
  (2026-11-27, `lily/Config/DesignTokens+Groups.swift`): `Layout.peopleStackCount` 3 and `avatarStackOverlap` 0.33 —
  `AvatarStack`'s circles and their overlap (the rim tokens of 2026-11-27 left with the rim, which read as a black
  outline, 2026-11-28). The event detail's how-full panel: `Layout.capacityPanelHeight` 36 (2026-11-28,
  `DesignTokens.swift`, beside `capacityBarHeight` 6). The tournament detail's Your team stand-in:
  `Layout.teamCardPlaceholderHeight` 112 (2026-11-29, `lily/Config/DesignTokens+Tournaments.swift`: the minimum
  height of `TournamentTeamPlaceholder`'s card while a previewed detail loads — the name, count and first member's
  lines). The group chat glyphs (2026-12-01, `lily/Config/DesignTokens+Groups.swift`): `Symbols.groupChat =
  "bubble.left.and.bubble.right"` (a group chat's mark on its Chats row and its info screen), `Symbols.newChat =
  "square.and.pencil"` (the Chats tab's compose button), `Symbols.addPeople = invite` (putting people into a chat
  wears the invite's glyph, since both bring a person in), and `Symbols.picked = pollChosen` with
  `Symbols.pickable = pollChoice` (a picked and a pickable row of a people picker, as a poll marks its choices).
  The interests (2026-12-01, `lily/Config/DesignTokens+Interests.swift`): `Symbols.interests = "heart"` (the
  "Interests" card's mark on Profile) and `Layout.pinnedBarFadeHeight` 32 (how far above the page's pinned Continue
  the picker's list fades out); the picker's bubbles (2026-12-02): `Layout.interestBubbleDiameter` 80 (the diameter
  aimed for at the default text size; the columns that fit decide the real one), `interestBubbleGlyphSize` 22,
  `interestBubbleLabelInset` 6, `interestBubbleMinimumColumns` 3, `interestBubbleSelectedScale` 1.04 and
  `interestBubbleLabelMinimumScale` 0.7; the large chip the picker falls back to at the accessibility text sizes
  takes `Layout.largeChipHorizontalPadding` 14 and `largeChipVerticalPadding` 10 from `DesignTokens.swift`
  (`lilyLargeChip`, `ChoiceChip`'s `.large` size, a size up from the caption chips' `chipVerticalPadding` 6).
  The invite link glyphs (2026-12-02): `Symbols.inviteLink = "link"` (the link's action on a chat's info screen and
  the mark of a link that no longer works) and `Symbols.copied = "checkmark"` (Copy, once the link is on the
  pasteboard). The transcript's give-back tolerance (2026-12-02, `lily/Config/DesignTokens+Groups.swift`):
  `Layout.composerGiveBackTolerance` 1, beside `atBottomThreshold` 24 — a fall of the transcript's bottom within
  this many points of what the composer said a sent draft gives back is the composer's
  (`lily/Features/Chat/State/ComposerGiveBack.swift:ComposerGiveBack.claims`), and the room is kept under the
  arriving row; any other fall is the keyboard's or the window's. (`Layout.olderPageSlotHeight` 28, the fixed
  slot above the oldest loaded message that the older-page spinner showed in, stood in the same file until
  2026-12-10 and was removed with every spinner; `olderPageTriggerDistance` 200 stays.) Since 2026-12-07
  `atBottomThreshold` has a
  second reader beside the chat: a list that rests on its end counts as standing on it within the same 24 points
  (`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd.isAtEnd`, which the inbox follows its newest card by).
- The coaches screens (2026-12-06, slice Y2, `lily/Config/DesignTokens+Coaches.swift`): `Symbols.coaches =
  "stopwatch"` (the Coaches tab, and the mark of whatever leads into coaching), a rating's stars `Symbols.star =
  "star.fill"`, `starHalf = "star.leadinghalf.filled"` and `starEmpty = "star"`; `Layout.coachCardAvatar` 64 (a
  coach's avatar on a Find card) and `coachHeroAvatar` 96 (in the page's hero), `ratingStarSpacing` 2,
  `ratingBarHeight` 5, `ratingBarLabelWidth` 10 and `ratingBarCountWidth` 24 (one bar of a rating's distribution
  and the columns its star number and count are set in); `Typography.ratingAverageSize` 48 (the average over a
  coach's reviews); `Opacity.ratingBarFill` 0.85 (the filled part of a distribution bar, over the capacity
  track's ground) (`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Symbols`, `DesignTokens.Layout`,
  `DesignTokens.Typography`, `DesignTokens.Opacity`). The stars' colour is no token: it is the asset
  `LilyStar.colorset` (`Color.lilyStar`), see [Theme](../Core/UI/Theme/EGM.md).
- The booking screens (2026-12-07, slice Y3 of the coaches plan, the same file; named here by what each is for,
  the values being the file's): `Symbols.chevronBack = "chevron.left"` (the week header's way to the week
  before; the way on is the shared `chevron`). The week grid, in `Layout`: `slotRowHeight` (a cell's height),
  `slotGap` (the gap between cells), `slotRowBreak` (the extra gap where the rows skip hours; removed in the
  review-fix pass of 2026-12-07, when the skipped hours got a mark of their own, below),
  `slotCornerRadius` (a cell's corner), `slotAxisWidth` (the column of row times), `slotClosedDot` (the dot of a
  closed cell), `slotLegendSwatch` (a `CGSize`, a legend's swatch), `slotLabelMinimumScale` (how far a cell's
  time may shrink before it is cut, at the type sizes between the default and the accessibility ones) and
  `slotLabelInset` (the room the time keeps from the cell's edge); `slotChipSize` (a `CGSize`, a time chip on
  the day-by-day form of the grid at the default type size; the form is drawn at the accessibility sizes only,
  where the chip grows with its time). Also in `Layout`: `slotBarFade` (how far above the schedule's bar its
  dark foot begins to come in; the bar reads it, and the page's scrolled content ends that much lower, clear of
  the fade) and `requestNoteLines` (a `ClosedRange<Int>`, the lines a request's note may
  grow to before it scrolls). In `Opacity`: `slotTakenFill` and `slotTakenLabel` (a taken start's ground and its
  time, both well under a free one's) and `slotClosedDot` (the dot that marks a closed cell; `Layout` holds the
  dot's size under the same name). The foot of the schedule's bar has no opacity token: it is plain black
  (`lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.foot`). The row height, the axis width
  and the chip's size are scaled with the type by their readers (`@ScaledMetric`,
  `lily/Features/Coaches/Views/CoachWeekGridView.swift`)
  (`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Layout`, `DesignTokens.Opacity`).
- The coach's side (2026-12-07, slice Y4 of the coaches plan, the same file; named by what each is for, the
  values being the file's): in `Symbols`, `coachOffers` (what a coach offers: the row that leads to the offers,
  and an offer's line on a booking's card), `resetDay` (returning a changed day to the general hours) and
  `viewPage` (the coach's own public page, as others see it). In `Layout`, for the coach's own week grid:
  `slotOutline` (the outline of a requested half hour), `slotDayMark` (the dot under a changed day's date) and
  `slotGridLargestType` (a `DynamicTypeSize`, the largest type size that grid and its week header follow: seven
  columns of half hours are a chart, and past the standard sizes a column no longer holds a weekday or a time;
  everything around the grid follows the user's size) (`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Symbols`,
  `DesignTokens.Layout`). The file
  imports SwiftUI for that one type. The fade a wizard step ends in above its bar is no token of this file: it
  is the interests page's `Layout.pinnedBarFadeHeight` (`lily/Config/DesignTokens+Interests.swift`), read by
  Core's `BottomEdgeFade`.
- The mark of the hours a week grid leaves out (2026-12-07, the review-fix pass of the coaches plan, the same
  file; it replaces `Layout.slotRowBreak`). Where the rows of either grid skip hours, `CoachGridGap`
  (`lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap`) draws one dashed line across the columns that
  names them. In `Symbols`: `gridGap = "ellipsis"` (the mark, in the column of row times) and `expandRows =
  "chevron.up.chevron.down"` (beside the hours on the coach's own grid, where the mark is a button that draws
  them as rows). In `Layout`: `slotGapMark` 24 (the mark's least height on the booking grid; on the coach's
  grid, where it is tapped, the mark is as tall as the shared `controlHeight`), `slotGapLine` 1 (the dashed
  line's width, and the height of its frame) and `slotGapDash = [3, 4]` (a `[CGFloat]`, its dashes). In
  `Opacity`: `slotGapLine` 0.34 (the line's ink: quieter than a time, plainly a line; `Layout` holds the line's
  width under the same name) (`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Symbols`,
  `DesignTokens.Layout`, `DesignTokens.Opacity`).
- Reviews (2026-12-07, slice Y5 of the coaches plan, the same file): `Symbols.writeReview =
  "square.and.pencil"` (writing a review of a coach: the mark of "Write a review" in the reviews section of a
  coach's page). In `Layout`, for the review sheet (`lily/Features/Coaches/Views/CoachReviewSheet.swift`):
  `reviewTextLines = 3...6` (a `ClosedRange<Int>`, the lines its text may grow to), `reviewPromptHeight` 296
  (the height the sheet rests at before its question was measured; once measured, the sheet rests as tall as
  the question), `reviewStarsWidth` 300 (the width the row of five stars shares, a fifth each, so a larger type
  size grows the stars inside the row and never the row past the sheet) and `reviewStarsLargestType =
  DynamicTypeSize.xxxLarge` (a `DynamicTypeSize` like `slotGridLargestType`: the largest type size the stars
  follow, at which the five still stand side by side in that width; the rest of the sheet follows the user's
  size)
  (`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Symbols`, `DesignTokens.Layout`). The lit star of the
  input is the rating's `Symbols.star` in `Color.lilyStar`, the unlit one `Symbols.starEmpty`.
- Non-scalar members: `Symbols.fileGlyphs: [(type: UTType, symbol: String)]` (8 entries),
  `Duration.viewerFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)`,
  `Duration.viewerTransitionCurve` and `viewerThrowCurve: UnitCurve` (`lily/Config/DesignTokens+Attachments.swift`),
  `Layout.introScreenTypeSize: DynamicTypeSize = .xSmall`, `Layout.multilineFieldLines = 1...5`, `Layout.aboutFieldLines = 3...8`, `Layout.settingsSubtitleLines = 2`,
  `Layout.feedbackMessageLines = 4...10`. No `Color`, `Font`, `Image` or generated asset symbol in the family.

### `AccessibilityIdentifiers` (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`)

- Kebab-case, area-prefixed `static let` literals: root (`events-filter`, `create-submit`, `auth-email`,
  `auth-password` (the password's one secure field) with `auth-password-shown`, the text drawn over it while the
  eye shows the password, and `auth-password-reveal`, the eye (2026-12-03), `event-action-chat` and
  `event-action-invite` — the event
  detail's chat and invite shortcuts, in its pinned bar since 2026-11-27 (the in-body row of 2026-11-15) —
  `event-hosted-group`, the detail's group card (2026-11-28), `event-more`, the event detail's toolbar menu, shown
  to the host, beside its item `event-edit` (2026-11-29; `event-edit` was the toolbar's Edit text button
  before), `map-selected-card` (`mapSelectedCard`: since 2026-12-04 the container of the panel the map pulls up
  for the selected pin, which a UI test finds among `otherElements`; the selected card's links, buttons, before)
  with the panel's `map-panel-grabber` (only on a panel with details to pull up), `map-panel-close`,
  `map-panel-page` (the link to the event's or the tournament's page, on the panel at rest too since round 4 of
  that day), `map-panel-primary` (the main control), `map-panel-directions` and `map-panel-invite` (2026-12-04);
  and, 2026-12-10, `filter-line` (`filterLine`: the line that says the filter is on, above Explore's list and
  over its map, and above Find's list; a container element) with its words `filter-line-text` (`filterLineText`)
  and its Reset `filter-line-reset` (`filterLineReset`), and `loading-space` (`loadingSpace`: the invisible
  stand-in where content is still on its way, `LoadingSpace`)
  (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers.filterLine`,
  `AccessibilityIdentifiers.filterLineText`, `AccessibilityIdentifiers.filterLineReset`,
  `AccessibilityIdentifiers.loadingSpace`), ...),
  +Groups (`chat-list`, `chat-composer`, `create-group`, `group-create-tournament`, the group detail's pinned-bar
  create-tournament circle beside `group-invite` and `group-create-event` (2026-11-29), ...), +Tournaments (49
  literals and 8 builders, 48 literals until 2026-12-10, when `tournament-detail-map` joined
  (`tournamentDetailMap`: the map of the place on the tournament's page, under its facts, whose tap hands the
  spot to Apple Maps;
  `lily/Config/AccessibilityIdentifiers+Tournaments.swift:AccessibilityIdentifiers.tournamentDetailMap`;
  the event's page keeps `event-detail-map`), e.g. `match-score-a`; `tournament-action-chat` and
  `tournament-action-invite`, the detail's pinned-bar shortcuts since 2026-11-27 (the in-body row of 2026-11-15);
  the Your team card's `tournament-team-card`, `tournament-add-player`, `tournament-player-name`,
  `tournament-player-submit` and `tournament-remove-player` (2026-11-29;
  `tournament-change-captain`, the card's Change captain menu, took the place of the member menu's
  `tournament-make-captain` literal 2026-11-30, when that name became a per-teammate builder, and was removed
  with the menu 2026-12-01, 49 literals before; the builder, `tournamentMakeCaptain(_:)`, left the same day with
  the captaincy hand-over, 9 builders before);
  the menu-era `tournament-open-chat` and `tournament-invite` left with their items), +Polls,
  +Attachments, +GroupChats (2026-12-01, 16 literals and one builder: `chats-new-chat`, the Chats roots' compose
  button; the compose sheet's `new-chat-name`, `new-chat-create`, `new-chat-cancel` and `new-chat-status`; the info
  screen's `group-chat-more`, `group-chat-open-chat`, `group-chat-add-people`, `group-chat-rename`,
  `group-chat-leave` and `group-chat-delete`; the add-people sheet's `add-people-submit` and `add-people-cancel`;
  the rename sheet's `rename-chat-name`, `rename-chat-save` and `rename-chat-cancel`; `peoplePick(_:)`; and,
  2026-12-02, nine more for the invite link: the info screen's `group-chat-invite-link`, the link sheet's
  `invite-link-value`, `invite-link-share`, `invite-link-copy`, `invite-link-reset` and `invite-link-done`, the
  join sheet's `join-chat-submit`, `join-chat-close` and `join-chat-dead`; none carries a token), +Home (`home-segment` and `home-create` — the segmented Home's picker and its per-segment create
  button; 2026-11-14), +Inbox, +Feedback, +Moderation, +People (`profile-message`, `profile-bio`,
  `sharedEventRow(_:)`; `peopleRow` = `people-row`, the detail screens' one People-card row, 2026-11-28 —
  replacing the 2026-11-27 redesign's `people-hosting-row` / `people-going-row` pair),
  +Profile (`profile-corner` and `profile-sheet` — the corner control on every tab root and the profile sheet's root
  container, 2026-11-07 — `profile-name`, `profile-name-field`, `profile-name-save`, `profile-about`,
  `profile-about-field`, `profile-about-save`, `profile-activity`, `activity-more-games`, `activity-more-tournaments` (2026-11-25), `profile-settings`, `settings-notifications`, `notifications-enable`, `notifications-open-settings`, `notificationToggle(_:)` = `notifications-toggle-<wire>` (2026-11-26), `settings-sign-out`,
  `settings-privacy`, `settings-terms`, `settings-privacy-policy` and `settings-terms-of-use` (the pushed policy
  and terms screens, 2026-11-08), and the
  delete flow's `settings-delete-account`,
  `delete-account-confirm`, `delete-account-acknowledge`; 2026-11-07. Removed 2026-12-03, when the editors, the
  delete flow and the sign-up footnote's documents became pages pushed inside a sheet, left by the bar's back
  button: `profile-name-cancel`, `profile-about-cancel`, `delete-account-cancel` and `legal-close`, Close on the
  legal sheets the footnote presented), +Interests
  (2026-12-01: `interests-page`, the page's content container, with its actions `interests-continue` and
  `interests-skip`; `profile-interests`, the card on Profile, with its editor's `profile-interests-save`
  (`profile-interests-cancel` removed 2026-12-03 with the editor's Cancel); and the builder
  `interest(_ wireName:)`, below), +Currency, +Layout, +Landing (`intro-pager`), +Localization,
  +Create (2026-11-10, the creation wizard: `create-next`, the bottom bar's Next, `createEventType(_ wireName:)`
  (`create-type-<wireName>`, the type pages' cards), and `create-step`, a step page's
  container, a container element so children keep their own identifiers; slice 3 (2026-11-11) adds `create-type-any`,
  `createVisibility(_:)` (`create-visibility-<public|private>`) and `createFormat(_ wireName:)`
  (`create-format-<wireName>`); the third design round (2026-11-11) removes the kind page's `create-kind-*` cards
  and adds `create-type-search`, the type grid's search field, while the optional finish time's
  `create-ends-at-add` / `create-ends-at` / `create-ends-at-remove` join the create fields in the root file; the
  edit form's compact type picker adds `draft-type-search`, `draft-type-expand` and `draftType(_: EventType)`
  (`draft-type-<wireName>`) to the root file (2026-11-15); `create-kind` (`createKind`, 2026-11-30) is what the
  flow creates ("New group"), in the bar on every step — unrelated to the removed kind page's cards; the
  final step keeps its kind's submit identifier — `create-submit`,
  `create-group-submit`, `tournament-submit`), +Coaches (2026-12-06, slice Y2,
  `lily/Config/AccessibilityIdentifiers+Coaches.swift`, 17 literals and four builders, since slice Y3 of
  2026-12-07 30 literals and ten builders, since slice Y4 of the same day 63 literals and 22 builders, since
  slice Y5 of the same day 69 literals and 25 builders, since the review-fix pass of the same day 71
  literals and 26 builders, and since 2026-12-08 72 literals and 26 builders: the root's
  `coaches-segment` (the picker, drawn once there is more than one segment), `coaches-search` and
  `coaches-filter`; `coach-become`, the row under Find's list; the filter sheet's `coach-filter-sport-any` (its
  sport chips are the shared `filterType(_:)`), `coach-filter-distance`, `coach-filter-price`,
  `coach-filter-rating`, `coach-filter-day-any` and `coach-filter-submit`; a coach's page's `coach-stats`,
  `coach-prices`, `coach-map`, `coach-reviews`, `coach-reviews-see-all`, `coach-action-chat` and
  `coach-action-book`; and the builders `coachRow(_ id:)` (`coach-row-<id>`), `coachFilterDay(_ day: Int)`
  (`coach-filter-day-<ISO number>`), `coachOffer(_ id:)` (`coach-offer-<id>`) and `coachReview(_ id:)`
  (`coach-review-<id>`, on the page and on the list of all reviews); slice Y3's thirteen literals: the schedule
  page's `coach-schedule-offer` (the offer control), `coach-week-previous`, `coach-week-next` and
  `coach-week-title` (the week header), `coach-week-grid` (the grid's container), `coach-schedule-selection`
  and `coach-schedule-continue` (the pinned bar's chosen session and "Continue"); the request sheet's
  `coach-request-summary`, `coach-request-note` and `coach-request-submit`; My sessions' three sections
  `sessions-waiting`, `sessions-upcoming` and `sessions-past` (four with the review-fix pass's, below); and its
  six builders: `coachScheduleOffer(_ id:)`
  (`coach-schedule-offer-<id>`, one entry per offer in the offer menu, beside the literal of the same name),
  `coachSlot(day:time:isFree:)` (one cell per start on the week grid, by its column, 0 being the week's first
  day, and the digits of its time of day: `coach-slot-free-1-1800` for a start that can be chosen,
  `coach-slot-taken-1-1800` for one that cannot), and for one booking in My sessions `sessionRow(_ id:)`
  (`session-row-<id>`, the card), `sessionOpen(_ id:)` (`session-open-<id>`, the part of the card that opens
  the coach), `sessionCancel(_ id:)` (`session-cancel-<id>`) and `sessionRate(_ id:)` (`session-rate-<id>`);
  slice Y4's 33 literals: becoming a coach, `coach-wizard-submit` (the final step's button; Next, Cancel, the
  step container and the kind in the bar keep the creation wizard's `create-next`, `create-cancel`,
  `create-step` and `create-kind`), the about fields `coach-headline` and `coach-about`, the place fields
  `coach-place-name`, `coach-place-detail` and `coach-place-map`; the offers list's `coach-offer-add` and the
  offer editor's `coach-offer-name`, `coach-offer-length`, `coach-offer-length-value`, `coach-offer-price`,
  `coach-offer-price-currency`, `coach-offer-save` and `coach-offer-delete`; general availability's
  `coach-rules` and `coach-rule-add` and the rule editor's `coach-rule-from`, `coach-rule-to`, `coach-rule-save`
  and `coach-rule-delete`; the Coaching pane's `coaching-requests`, `coaching-no-requests`,
  `coaching-this-week`, `coaching-later`, `coaching-stats` and the three link rows `coaching-schedule`,
  `coaching-offers` and `coaching-profile`; the coach's schedule page's `coach-hours-grid` and `coach-day-reset`
  (the reset in a changed day's menu); the coach profile page's `coach-profile-listed`,
  `coach-profile-view-page` and `coach-profile-save`; and its twelve builders: `coachOfferRow(_ id:)`
  (`coach-offer-row-<id>`, one row per offer in the coach's own list), `coachRuleRow(_ index: Int)`
  (`coach-rule-row-<index>`, a rule by its place in the list), `coachRuleDay(_ day: Int)`
  (`coach-rule-day-<ISO number>`, a weekday chip in a rule's editor), for one request on the Coaching pane
  `coachingRequest(_ id:)` (`coaching-request-<id>`, the card), `coachingPerson(_ id:)`
  (`coaching-person-<id>`), `coachingApprove(_ id:)`, `coachingDecline(_ id:)` and `coachingChat(_ id:)`, for
  one confirmed session `coachingSession(_ id:)` (`coaching-session-<id>`, the card) and `coachingCancel(_
  id:)`, `coachHours(_ state:day:time:)` (one cell per half hour on the coach's own grid, by the state its
  caller names, its column, 0 being the week's first day, and the digits of its time of day:
  `coach-hours-open-1-1800`, with `closed`, `booked` or `requested` in the state's place) and `coachDay(_ day:
  Int)` (`coach-day-<column>`, one date per column over that grid); slice Y5's six literals: the review sheet's
  `coach-review-sheet` (the sheet's content, a container element), `coach-review-text` (the optional text),
  `coach-review-post` ("Post review") and `coach-review-not-now` ("Not now"); `coach-write-review`, "Write a
  review" in the reviews section of a coach's page; and `coach-review-report`, "Report review" in a review
  card's menu, on the page and on the list of all reviews; and its three builders: `coachReviewStar(_ stars: Int)`
  (`coach-review-star-<1...5>`, a star of the sheet's input), `coachReviewTag(_ tag: ReviewTag)`
  (`coach-review-tag-<wireName>`, a quick tag, e.g. `coach-review-tag-punctual`) and `bookingRequestCard(_
  messageID:)` (`booking-request-<message id>`, the request card in a conversation, read by
  `lily/Features/Chat/Views/BookingRequestCard.swift`)
  (`lily/Config/AccessibilityIdentifiers+Coaches.swift:AccessibilityIdentifiers.coachReviewSheet`,
  `AccessibilityIdentifiers.coachReviewStar(_:)`, `AccessibilityIdentifiers.coachReviewTag(_:)`,
  `AccessibilityIdentifiers.coachWriteReview`, `AccessibilityIdentifiers.coachReviewReport`,
  `AccessibilityIdentifiers.bookingRequestCard(_:)`); the review-fix pass's two literals: `coach-reviews-retry`
  (`coachReviewsRetry`, "Try again" in the reviews section of a coach's page, in the cards' place while the
  first reviews failed to load and no read is out) and `sessions-called-off` (`sessionsCalledOff`, My sessions'
  fourth section, between `sessions-upcoming` and `sessions-past`); and its one builder: `coachHoursGap(_ time:
  ClockTime)` (`coach-hours-gap-<digits of the time>`, the mark of the hours the coach's own grid leaves out,
  which is a button there, by the first time it skips: `coach-hours-gap-0600`; the booking grid's mark is
  hidden from assistive technologies and carries no identifier)
  (`lily/Config/AccessibilityIdentifiers+Coaches.swift:AccessibilityIdentifiers.coachReviewsRetry`,
  `AccessibilityIdentifiers.sessionsCalledOff`, `AccessibilityIdentifiers.coachHoursGap(_:)`); and, since
  2026-12-08, one more literal with the about fields: `coach-name` (`coachName`, the field for the name the
  coach is listed under, over `coach-headline`, in the become-a-coach flow and on the coach profile page)
  (`lily/Config/AccessibilityIdentifiers+Coaches.swift:AccessibilityIdentifiers.coachName`)).
- Round 5 (2026-11-12, `Events.Create`): `whereHint` reworded to "Pick a suggested place or set the spot on the
  map." (the old either-half sentence left the catalog); `placeNotChosen`, the same sentence without the period (the
  three kinds' issue messages share it); `orPickOnMap` "Or set the spot on the map" (the map row's label while
  nothing is chosen yet); `locationDetailPlaceholder` "Apartment, floor or entrance" (the optional detail line's
  caption). Identifiers `createLocationDetail`, `createGroupLocationDetail` and `tournamentLocationDetail` join the
  create fields.
- Builders: `filterType(_: EventType)` (`filter-type-<wireName>`), `draftType(_: EventType)` (`draft-type-<wireName>`),
  `interest(_ wireName: String)` (`interest-<wireName>`, one sport in the interests picker, on the page and in the
  editor alike; 2026-12-01), `createPlaceSuggestion(_ index: Int)`
  (`create-place-suggestion-<index>`), `introSlide(_: IntroSlide)`, `groupRow(_:)`,
  `message(clientID:)` (`message-client-<id>`), `message(id:)`, `messageQuote(id:)`, `memberRow(_:)`, `inviteCandidate(_:)`,
  `inviteSend(_:)`, `peoplePick(_ userID: String)` (`people-pick-<userID>`, a row of a group chat's people picker,
  2026-12-01), `inboxItem(_:)`, `inboxAccept(_:)`, `inboxDecline(_:)`, `participantRow(_:)`, `pollOptionField(_: Int)`,
  `pollOption(_: Int)`, `chatAttachment(clientID:)`, `chatAttachmentRemove(clientID:)`, `messageAttachmentImage(id:)`,
  `messageAttachmentVideo(id:)`, `messageAttachmentFile(id:)`, `tournamentRow(_:)`, `entryRow(_:)`,
  `tournamentJoinTeam(_:)`, `tournamentTeamInvite(_:)` (`tournament-team-invite-<id>`, the Your team card's own-team
  Invite players, 2026-11-29),
  `tournamentMemberMenu(_:)` (`tournament-member-menu-<userID>`, the Your team card's member menu,
  2026-11-29), `match(_:)`, `matchWalkoverWinner(_:)`, `standing(_:)`. (`tournamentMakeCaptain(_:)`,
  `tournament-make-captain-<userID>` — a teammate in the card's Change captain menu from 2026-11-30, when the
  one constant became a function, then "Make captain" on a teammate's row — removed 2026-12-01.)

## Invariants

- Every top-level declaration in all 99 files is `nonisolated`: the four root enums and every `extension`
  (`grep -c nonisolated` is 50 across the 18 `DesignTokens*` files and 1 in each `AccessibilityIdentifiers*` file;
  `grep "^extension\|^enum\|^struct" lily/Config/AppBranding*.swift` returns nothing). No `Sendable`, `@MainActor` or
  other isolation annotation appears in the directory.
- `AppConfig` is only `static let` constants and pure `static func` builders (`lily/Config/AppConfig.swift:AppConfig`).
  `baseURL` is local only under `#if DEBUG && targetEnvironment(simulator)`; `sendsLocalUserHeader` and
  `LaunchArguments.isHonored` are `true` only under `#if DEBUG`; the four `FeatureFlags` are plain `true` in every
  configuration; `Build.configuration` is `.release` only when neither `DEBUG` nor `STAGING` is set.
  `LaunchArguments.value(following:in:)` returns `nil` when the flag is absent, is last, or the
  next argument starts with `flagPrefix`: a prefixed argument is a flag, never a value.
- Limits mirror Laurel's, counted in UTF-16 units, so a draft that passes here never earns a 400: `Events.Creation`,
  `Chat.Attachments` (every image leaves as JPEG, every video as `video/mp4` at 1280x720), `Chat.Polls`,
  `Chat.replyExcerptLength = 120`, `Auth.emailLocalPartMaxLength = 64`, `Statistics.maxFilterTypes = 48` (Laurel's
  `FilterSummaryDto.MAX_TYPES`, raised from 32 with the 14 new types, 2026-11-11, so `EventType.known` (34) fits whole); `Groups.locationNameMaxLength` aliases `Events.Creation`'s (`lily/Config/AppConfig+Groups.swift`); `GroupChats.pickedRange` is derived from `memberRange`, never written twice (`lily/Config/AppConfig+GroupChats.swift`, 2026-12-01).
- `Tournaments.entriesRange(for:)` is always `minEntries(for:)...maxEntries(for:)`: single elimination and an unknown
  format `2...64`, round robin `3...12` (`lily/Config/AppConfig+Tournaments.swift`). `Chat.tournamentStarted(format:)`
  answers the generic "The tournament started" for `nil` and for an unknown format; `Tournaments.Match.status(_:)`
  answers an unknown status's raw name (`lily/Config/AppBranding+ChatTournaments.swift`,
  `lily/Config/AppBranding+TournamentResults.swift`). `Lists.snapshotFormat = 2`: a directory written under
  another number is swept. `Realtime.productionEndpoint` stays `nil` until the stack is deployed; in debug the
  `-realtime-endpoint` argument decides. `Push.redactedToken` stands in for the device token in log lines.
  `URL(string:)!` is force-unwrapped on literals only (`API.localBaseURL`, `API.productionBaseURL`, `AppConfig.Legal.termsLink` and `privacyLink`,
  `Realtime.mockEndpoint`); `termsURL` and `privacyURL` are appended to `API.productionBaseURL`. The `/api/me` routes derive from
  `Paths.me` (`inbox`, `inboxRead`, `devices`, `meDeletionPlan`), as every nested path derives from its parent.
- Reviews and notifications (2026-12-07, slice Y5 of the coaches plan). `Coaches.maxRequestsPerDay` and
  `requestRetention` mirror the backend's `max-requests-per-day` and `request-retention`; the app refuses nothing
  by them itself, the mock judges by both, as the backend does: a request past the day's cap is
  `.rateLimited(retryAfter:)` with the seconds until the oldest of the day's requests is a day old, and a request
  declined, or withdrawn before an answer, leaves the lists once it is `requestRetention` old
  (`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.waitForTheDaysCap`,
  `MockCoachRepository.isRetired`). `API.longRetryAfter` is compared strictly: the popup reads "Try again later"
  only for a `Retry-After` longer than 60 s, and "Try again in a few seconds" for one of 60 s or less and for a
  missing one (`lily/Core/Errors/ErrorMessageMapper.swift:ErrorMessageMapper.transportMessage`). The prompt
  looks `Coaches.reviewPromptLooks` times at most and sleeps `reviewPromptWait` between two looks, never after
  the last (`lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree`).
  `LaunchArguments.mockReviewPrompt` only matters with the mock data: a mock run raises the review prompt when
  the argument is given and never without it, and against the backend the prompt is always on
  (`lily/App/AppDependencies+Coaches.swift:CoachRepositories.raisesReviewPrompt`), in a build whose shell draws
  the Coaches tab: since the review-fix pass of 2026-12-07 the root hands the prompt that switch and
  `navigation.shows(.coaches)` together, so with `FeatureFlags.coaches` off nothing is raised either way
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.init`). `Lists.askedReviewsSnapshot`
  names a per-user snapshot (`ListSnapshotKey(list:userID:)`), so one caller never reads another's and it is
  swept with the session like every other. A booking push's `kind` is its mute name:
  `Push.Payload.bookingUpdate` and `bookingReminder` hold the raw values of `NotificationKind.bookingUpdate` and
  `.bookingReminder` (`lily/Core/Push/Models/NotificationKind.swift:NotificationKind`).
  `Notifications.title(for:)` and `caption(for:)` switch over `NotificationKind` without a `default`, so a kind
  added there does not compile until it has its copy. `AccessibilityIdentifiers.coachReviewTag(_:)` is built
  from the tag's `wireName`, so the identifier of a tag is the backend's name for it.
- `AppBranding`: every localized member is a computed `static var` or a `static func`, never `static let`; the fourteen
  `static let`s are non-localized constants (`name`, `Events.separatorGlyph = "·"`, `Events.captionSeparator`,
  `Events.Create.coordinateFormat = "%.4f, %.4f"`, `Inbox.title`, `Tournaments.Match.scoreSeparator = "–"`,
  `Tournaments.Standings.rank = "#"`, `Standings.difference = "+/-"`, eight until 2026-12-07, and the coaches'
  four separators since: `Coaches.Schedule.dayTimeSeparator` and `clockSeparator`, `Coaches.Hours.rangeSeparator`
  and `listSeparator`, what stands between two parts that are the system's wording; and, 2026-12-10,
  `Events.listSeparator` and `lineHolder`)
  (`lily/Config/AppBranding.swift:AppBranding`).
  `coordinateText(_:)` uses `String(format:)` and is never localized, since a localized decimal comma would collide
  with the separator.
- Role keys: the same English word in another grammatical role gets a parenthesised key with its own catalog entry:
  `"Any (price)"` (`AppBranding.Events.Filter.anyPrice`), `"Message (verb)"` (`AppBranding.People.message`),
  `"Not allowed (draws)"` (`AppBranding.Tournaments.Create.drawsNotAllowed`), `"Previous (here)"` and
  `"Next (here)"` (`AppBranding.Events.previousHere`, `nextHere`: the steps between the events of one map spot,
  2026-12-04). Shared one-word actions (`done`, `remove`)
  are declared once at the root and aliased by the feature namespaces, so each is one catalog key. Caption parts are
  joined with `Events.captionSeparator` through `Groups.caption(_:)` (`lily/Config/AppBranding+Groups.swift`), the
  token's `joined(separator:)` consumer beside the two filter lines, which join their parts with it themselves
  since 2026-12-10 (`EventFilterLine.text`, `CoachFilterLine.text`) (`PollBubble`, `FeedbackEnvironment` and `EventPreviewCard` call the
  joiner since 2026-11-02; `EventPreviewCard` no longer since 2026-11-06,
  its facts are separate views, and it was deleted 2026-12-04, when the map panel's subtitle in
  `EventMapPanelPage` began joining the group and the host through it; `PlaceLine` draws the bare
  `separatorGlyph`).
  `Events.Create` has no `cancel` alias: every sheet reads `Forms.cancel`.
- Validation copy never hard-codes a limit: `Events.Create.message(for:)`, `Groups.Create.message(for:)`,
  `Coaches.Become.message(for:)` and `Coaches.Offers.message(for:)` (2026-12-07: the headline's, the about text's,
  the place name's and an offer name's limits are read from `AppConfig.Coaches`; a draft with too many sports
  reads the step's own caption, `sportsCaption`; a missing or unchosen spot reads the events' `pickOnMap` and
  `placeNotChosen`; an offer's and a rule's row issues read `Offers.message(for:)` and `Hours.message(for:)`, a
  full list `Offers.limit` or `Hours.limit`; since 2026-12-08 a name that is too long reads the profile's
  `DisplayName.tooLong(limit:)` over `AppConfig.DisplayName.length.upperBound`),
  `GroupChats.hint(for:)` (2026-12-01: `.nameTooShort` "Give the chat a name of at least %lld characters" over
  `Groups.nameLength.lowerBound`, `.nameTooLong` the shared `Forms.nameTooLong(limit:)` over its upper bound,
  `.tooFewPeople` `pickAtLeast(GroupChats.pickedRange.lowerBound)`, `.tooManyPeople` "A chat holds at most %lld
  people" over `GroupChats.memberRange.upperBound`; `ErrorMessageMapper`'s "This chat is full" body reuses the last),
  `Tournaments.teamNameMessage(for:)`, `Tournaments.playerNameMessage(for:)` (the add-player field, over the same
  team-name limits; 2026-11-29) and `Tournaments.Create.message(for:format:)` interpolate `AppConfig` values; the
  `valueMessage` helpers end in `default: ""`. The hints shared by the three forms and the contact form are declared once in
  `AppBranding.Forms` (`nameTooLong(limit:)`, `descriptionTooLong(limit:)`, `placeNameMissing`, `placeNameTooLong(limit:)`,
  `startTooSoon(minutes:)`, `tooLong(limit:)`; `lily/Config/AppBranding+Forms.swift`) and `Feedback.kindContact` aliases
  `Chat.Polls.question`, so every catalog key has one declaration. `+Capacity`, `+Intro`, `+TournamentInvites` and
  `+TournamentResults` split `AppBranding` and `AppBranding.Tournaments` under SwiftLint's type-body limit.
- `DesignTokens` aliases keep one source: `Layout.tournamentTileWidth = groupTileWidth`, `Symbols.currency = Symbols.price`, and since 2026-12-01 `Symbols.addPeople = invite`, `Symbols.picked = pollChosen`, `Symbols.pickable = pollChoice`. `Symbols.fileGlyphs` is ordered,
  first match wins, `Symbols.file` for the rest. `Aurora.driftPeriods` are pairwise incommensurate, `driftWeights` sum
  to one, `driftAmplitude` and `edgeDriftAmplitude` stay under a sixth (two neighbouring mesh points start a third
  apart, so a sixth each would let them cross and fold the mesh), `glowSwing` stays 0.2 so the core's crest,
  `coreOpacity` × (1 + `rippleSwing` + `rippleCrossSwing`) × (1 + `glowSwing`) = 0.55 × 1.5 × 1.2 = 0.99, does not
  clip (2026-12-04),
  `grainSeed` is deterministic so every launch and test sees the same grain (`lily/Config/DesignTokens.swift:DesignTokens.Aurora`).
  `TabBar.symbolWeight` exists because the iOS 26 tab bar ignores `symbolVariants` and `fontWeight`; the `TabBar` badge constants (2026-11-12) exist because the bar also never moves its own badge (`badgePositionAdjustment` probed at zero effect), so the Chats count is drawn into the glyph image (`TabBadgeRenderer`), and a drawn bitmap must name its own symbol size and colours (`badgeGlyphPointSize`, `unselectedGlyphColor`) since the bar neither resizes nor tints it; the minimized bar's 48 pt circle draws bitmaps unscaled (and scales template symbols to its own bounds), so `TabBarBareCircle` swaps the mirrored composite for the plain template glyph there — the count fades with the menu, the owner-approved follow-up to the 2026-11-22 revert (the Shell Views contract; `docs/notes/design-and-ui.md`).
- A UI test that reads an `AccessibilityIdentifiers` literal mirrors it by hand in `lilyUITests` (as it does the launch arguments): a rename
  here must be repeated there (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`). Only `introPager`
  is mirrored from +Landing, plus the segmented Home's `home-segment` and `home-create` from +Home (the Home walks
  switch the segment and open the wizard by them; 2026-11-14); the report sheet's reason rows and the feedback kind picker carry no identifiers and are
  found by label; the inbox's "Load earlier" button and the profile's shared-group rows container carry none (no
  test read them); the Your team card's ids and `tournament-member-menu-<id>` are mirrored by `LilyTournamentTests`'
  `+Team` walk (2026-11-29; its hand-over test — `testChangeCaptainHandsTheTeamOver` of 2026-11-30, mirroring
  `tournament-change-captain`, then `testMakeCaptainHandsTheTeamOver`, mirroring
  `tournament-make-captain-<userID>` — was removed 2026-12-01 with both identifiers); `create-kind` is mirrored
  by no test; the People card's
  `people-row` is mirrored by `LilyRosterTests`,
  `LilyPeopleTests` and `LilyTournamentTests` (the detail redesign 2026-11-27; the one row 2026-11-28); the event Edit
  sheet reuses the create identifiers and mirrors its compact type picker's `draft-type-*` ids in `LilyEventEditTests`
  (2026-11-15), which reaches the sheet through `event-more` then `event-edit` (2026-11-29; `group-create-tournament`
  is mirrored by no test) and whose `+Rooms` walks also mirror `event-action-chat`,
  `event-action-invite` and the sunset event room's row id (the same day); `event-hosted-group` is mirrored by
  `LilyChatTests`, `LilyGroupsTests` and the `+Rooms` walks (2026-11-28); `LilyGroupChatTests` mirrors the group
  chat identifiers it walks (2026-12-01: `chats-new-chat`, `new-chat-name`, `new-chat-create`, `group-chat-more`,
  `group-chat-add-people`, `add-people-submit`, `group-chat-rename`, `rename-chat-name`, `rename-chat-save`,
  `group-chat-leave`, `group-chat-delete` and `people-pick-<userID>`; the three Cancel identifiers,
  `new-chat-status` and `group-chat-open-chat` are mirrored by no test); the interests' `interests-continue`,
  `interests-skip`, `interest-<wireName>`, `profile-interests` and `profile-interests-save` are mirrored by
  `LilySignInTests`' interests walks (the two that register and, 2026-12-02, the one of an account that existed), as
  is the `-mock-interests` argument (2026-12-01; `interests-page` is mirrored by no test); the sign-in form's
  `auth-password-reveal` and `auth-password-shown` are mirrored by `LilySignInTests+Fields`, which finds
  `auth-password` as a secure text field throughout and the shown password as a static text (2026-12-03);
  the filter line's `filter-line-text` and `filter-line-reset` are mirrored by `LilySmokeTests+Filter`, and the
  first also by `LilyCoachesTests`; `filter-line` itself and `loading-space` are mirrored by no test;
  `tournament-detail-map` and `event-detail-map` are mirrored by `LilySmokeTests+MapPages`, which also launches
  with the literal `-mock-shared-venue`, as `LilyIPadTests+Map` does (2026-12-10);
  `createGroup` is the group row of both the event
  and the tournament form; `message(clientID:)` is stable across the optimistic-to-stored swap.

## Side Effects

- `AppConfig.Logging.subsystem` reads `Bundle.main.bundleIdentifier` at static initialisation (fallback `"iris.lily"`):
  the only runtime environment read in the directory (`lily/Config/AppConfig.swift:AppConfig.Logging`).
- Every `AppBranding` member performs a catalog lookup at access time: `localized(_:)` reads the process-global
  `AppLocale.current` and calls `String(localized:bundle:locale:)` (`lily/Core/Localization/Localized.swift:localized`).
  No file in the directory touches `UserDefaults`, `FileManager`, `ProcessInfo`, `CommandLine` or `Date()`; the one
  formatter is `AppBranding.Interests.summary(of:)`, which joins the sports' names through Foundation's list format
  style in `AppLocale.locale` (2026-12-01; `lily/Config/AppBranding+Interests.swift:AppBranding.Interests.summary(of:)`),
  and nothing else reads a `Locale`.
- `DesignTokens` and `AccessibilityIdentifiers`: none; `TabBar.symbolWeight` and the badge constants are plain values, not built `UIImage`s (building is `TabBadgeRenderer`'s).
  `#if DEBUG`, `#if DEBUG && targetEnvironment(simulator)`, `#if DEBUG || STAGING` and `Build`'s
  `#if DEBUG` / `#elseif STAGING` / `#else` select values at build time only.

## Verification

- Run: `./scripts/ci.sh unit` (suites `lilyTests/Config/AppBrandingTests.swift`, `GroupsConfigTests.swift`, `LaunchArgumentsTests.swift`; the coaches knobs, routes, flag, launch argument and snapshot name through `lilyTests/Coaches/CoachesConfigTests.swift`; the group chat hints through `lilyTests/GroupChats/GroupChatModelsTests.everyDraftIssueHasAHint`).
  Slice Y2's values (2026-12-06) have no config suite of their own: `AppConfig.Coaches.Filter` is exercised by
  `CoachPriceScaleTests` and `CoachFilterStoreTests`, `Storage.Keys.coachFilter` by `CoachFilterStoreTests`, the
  copy by `CoachFactsTests` and `CoachFindStateTests`, the star symbols by `RatingStarFillTests`, and the
  identifiers by the literals `lilyUITests/LilyCoachesTests` mirrors (`./scripts/ci.sh ui`); `./scripts/ci.sh
  lint` checks every new string against the catalog.
  Slice Y3's values (2026-12-07) have none either: of the booking copy `SessionsAgendaTests` reads
  `Coaches.Sessions.finished` and `CoachFindStateTests.findAndMySessionsAreOfferedToEveryone` reads
  `mySessionsSegment`; the titles, labels and button texts are read as literals by
  `lilyUITests/LilyCoachBookingTests`, whose `CoachBookingIDs` mirrors the identifiers (`./scripts/ci.sh ui`);
  no test reads the grid's layout and opacity tokens, which are checked as rendered; `./scripts/ci.sh lint`
  checks the thirty new strings against the catalog.
  Slice Y4's values (2026-12-07) have none either: `Coaches.firstRuleDays` and `firstRuleHours` are read through
  `HoursRuleDraftTests` and `CoachProfileEditorTests`, `scheduleEditorRows` through
  `CoachingScheduleViewModelTests` (all under `lilyTests/Coaches/`); of the copy,
  `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage` asks `Coaches.Become.message(for:)` of every
  issue, `CoachOfferDraftTests.everyIssueHasALineOfItsOwn` asks `Coaches.Offers.message(for:)` and
  `CoachFindStateTests.coachingIsOfferedOnlyToACoachAfterMySessions` reads `coachingSegment`; the titles
  and button texts are read as literals by `lilyUITests/LilyCoachingTests`, whose `CoachingIDs` mirrors the
  identifiers (`./scripts/ci.sh ui`); no test reads the three symbols or the grid's outline, mark and type-size
  tokens, which are checked as rendered; `./scripts/ci.sh lint` checks the new strings against the catalog.
  Slice Y5's values (2026-12-07): `CoachesConfigTests.anOfferThatChangedAndAReviewThatWentHaveTheirOwnCopy` pins
  `Coaches.maxRequestsPerDay` (20) and `requestRetention` (seven days) and, through the popup's two bodies,
  `API.longRetryAfter` (a `Retry-After` of 5,400 s reads "Try again later", one of 30 s "Try again in a few
  seconds"); `MockRequestCapsTests.theDaysCapCountsCancelledRequestsToo` and
  `aDeclinedOrWithdrawnRequestLeavesAfterAWeek` run the mock against both knobs;
  `ReviewPromptTests.itGivesUpAfterAFewLooksAndAsksOnTheNextOccasion` counts the looks by `reviewPromptLooks`
  and each wait as `reviewPromptWait`, and `theAskedSessionsAreTheCallersAndGoWithTheSession` and
  `theAskedListKeepsOnlyWhatCanStillBeReviewed` read the snapshot under `Lists.askedReviewsSnapshot` (all under
  `lilyTests/Coaches/`);
  `lilyTests/App/AppDependenciesCoachNoticeTests.swift` (`theMockRaisesThePromptOnlyWhenAskedTo`) launches the
  mock with and without `LaunchArguments.mockReviewPrompt`; `lilyTests/Push/BookingPushTests.swift` builds
  payloads from the four booking keys (`aBookingPayloadMissingAnIdOrARoleOpensNothing`), routes Laurel's own
  payloads (`laurelsPayloadsRouteByTheRecipientsRole`) and pins the two switches' titles and wire names
  (`theTwoKindsAreMutedByTheirWireNames`). Of the copy,
  `CoachReviewViewModelTests.theQuestionNamesTheCoachAndTheSession` pins `Coaches.Review.title(coach:)`,
  `BookingNoticeTests.theCardSaysWhoAndWhat` the five `Coaches.Notice` titles and sentences in English and
  `theSentenceTakesStandInsForItsBoldRuns` the stand-ins,
  `lilyTests/Chat/BookingRequestRowTests.swift` (`theRowReadsAsOneLineAndMarksTheCoachesListsStale`)
  `Notice.requested(by:offer:)` as a system row's line; `Review.report` is read by
  `AppDependenciesCoachNoticeTests.aReviewIsReportedThroughTheExistingFlow`. The other titles and button texts
  are read as literals by `lilyUITests/LilyCoachReviewTests`, whose `CoachReviewIDs` mirrors
  `coach-review-text`, `coach-review-post`, `coach-review-not-now`, `coach-review-tag-punctual`,
  `coach-review-star-<n>`, `coach-write-review`, `coach-review-report` and the `booking-request-` prefix, and
  which launches with the literal `-mock-review-prompt` (`./scripts/ci.sh ui`); `coach-review-sheet` is mirrored
  by no test; `lilyUITests/LilySettingsTests` finds the two new switches as `notifications-toggle-booking_update`
  and `notifications-toggle-booking_reminder`. No test reads `Symbols.writeReview` or the three review-sheet
  layout tokens, which are checked as rendered; the captions of the two switches are pinned by no test;
  `./scripts/ci.sh lint` checks the 25 new strings of the two copy files against the catalog.
  The review-fix pass's values (2026-12-07) have no config suite either. The two editor knobs: `WeekGridLinesTests`
  pins the rule they feed with their values written out (06:00 to 21:30, a margin of 60:
  `theCoachsGridDrawsTheHoursThatMatterAndMarksTheRest`, `aWeekThatHoldsNothingShowsEveryRowOfTheEditor`,
  `theMarginStaysInsideTheDay`), and `CoachingScheduleViewModelTests.thePageOpensOnThisWeekAndReadsItOnce` reads
  `scheduleEditorRows` through the view model (a week without hours shows 06:00 to 21:30); no test reads
  `scheduleEditorMargin` by name. The flag's three parameters: `CoachesFlagTests`
  (`aBookingNotificationAsksForNothing`, `theInboxHidesEveryBookingNotice`, `aConversationShowsNoRequestCard`)
  passes each `false` and `true` (all under `lilyTests/Coaches/`). Of the copy and the identifiers:
  `SessionsAgendaTests.aBookingStandsInTheSectionOfItsStatus` pins what the called-off section holds, not its
  title; `lilyUITests/LilyCoachBookingTests` mirrors `sessions-called-off`; `lilyUITests/LilyCoachingTests`
  mirrors the prefix `coach-hours-gap-` and reads "Show" at the head of the mark's label, `Hours.showHours(_:)`
  (`testAGapOnTheGridDrawsItsHoursToOpen`); `coach-reviews-retry` is mirrored by no test (the rule behind it is
  `CoachPageViewModelTests.reviewsThatFailBesideTheCoachAreReported`). No test reads `Filter.noPrices(in:)`,
  `Schedule.clockSeparator`, the two gap symbols or the gap's layout and opacity tokens, which are checked as
  rendered; `./scripts/ci.sh lint` checks the three new strings against the catalog.
  The values of 2026-12-08 (a coach's name, a rating read aloud, the review sheet's top) have no config suite
  either. `CoachNameTests.theDraftJudgesTheNameByTheProfilesLimits` (`lilyTests/Coaches/CoachNameTests.swift`)
  pins `Coaches.Become.message(for:)` for the three name issues ("Enter your name", `DisplayName.defaultSubtitle`
  and `DisplayName.tooLong(limit: 32)`), and `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage`
  still asks it of every issue; `RatingStarFillTests.aRatingLineIsReadAloudWithItsNumberOnce`
  (`lilyTests/UI/RatingStarFillTests.swift`) pins `Rating.spoken(_:reviews:)` through `RatingLine.spokenText`:
  the number once, `Rating.label(_:)` first and `Coaches.Page.reviewCount(_:)` last, for one review and for
  several; the popup's two strings are pinned by
  `CoachesConfigTests.aSaveRefusedForWantOfANameHasItsOwnCodeAndCopy`. `lilyUITests/LilyCoachingTests` mirrors
  `coach-name` in `CoachingIDs` and reads "Enter your name" and the placeholder name's line as literals
  (`testBecomingACoachLandsOnCoaching`, `./scripts/ci.sh ui`). No test reads `aboutCaption`, or
  `Layout.sheetGrabberRoom` and `sheetTopFadeHeight`, which are checked as rendered; `./scripts/ci.sh lint`
  checks the four new strings against the catalog.
  The values of 2026-12-10 (the filter's line, the pages of the map's panel, no spinners, the tab bar with
  nothing under it) have no config suite either. `lilyTests/Events/MapPanelPagingTests.swift` reads
  `Layout.mapPanelPageSpacing`, `mapPanelPagePeek`, `mapPanelMargin`, `mapPanelDragThreshold` and
  `mapPanelDragResistance` and `Events.mapPanelPagesDrawnAround` by name, so the rule follows the tokens;
  `EventFilterLineTests.sportsAreNamedInTheSheetsOrderAndCountedPastTheFirstFew` pins
  `Events.filterLineSportsNamed` by its effect ("Football, Tennis +2" for four sports), and with it
  `Filter.andMore(_:_:)` and `Events.listSeparator`, and
  `theRadiusIsSaidOnlyAwayFromTheDefault` and `everyCriterionIsOnePartInTheSheetsOrder` the words `anywhere`
  and `atLeastGoing(_:)` in English ("Anywhere", "10+ going"); `lilyTests/Coaches/CoachFilterLineTests.swift`
  (`everyCriterionIsOnePartInTheSheetsOrder`) pins `Coaches.Filter.upTo(_:)` (a part that begins "up to " and
  holds the amount) and `ratedFrom(_:)` ("4.5+ rating") in its line;
  `lilyTests/Coaches/CoachPreloaderTests.swift` reads `Coaches.pagePreloadLimit`;
  `MockEventRepositoryTests.theSharedVenueFixturesStandOnOneSpotWithAnExistingGame` runs what
  `-mock-shared-venue` switches on, the argument itself being read by the composition root and passed as a
  literal by `lilyUITests/LilySmokeTests+MapPages.swift` and `LilyIPadTests+Map.swift`. No test reads
  `Filter.lineLabel`, `AppBranding.loading`, `Duration.arrival`, `Layout.loadingSpaceSize`,
  `mapPanelColumnWidth`, `mapPanelOverdraw`, `mapControlsReserve` or `Coaches.pageCacheLimit` by name; the
  layout ones are checked as rendered. `./scripts/ci.sh lint` checks the six new strings against the catalog,
  and its SwiftLint run carries the rule `no_spinner` of `.swiftlint.yml` (2026-12-10), which fails on a
  `ProgressView` anywhere in `lily/App`, `lily/Config`, `lily/Core` or `lily/Features`.
- Run: `./scripts/ci.sh lint` (`scripts/l10n-check.py` checks every `localized("...")` literal against
  `lily/Localizable.xcstrings`: one key per literal, every key used, every language present).
- Invite links (2026-12-02): `lilyTests/GroupChats/GroupChatInviteLinkTests.theHostIsTheProductionAPIs` pins
  `InviteLinks.host` to the production API's; `lilyTests/App/AppDependenciesGroupChatTests.swift`
  (`AppDependenciesInviteLinkTests.openURLKeepsAnInviteLinkAndIgnoresAnythingElse`) pins `-open-url`;
  `LilyGroupChatTests+Invites` mirrors the nine identifiers and the fixture tokens.
- The chat's link schemes (2026-12-03): `lilyTests/Chat/MessageLinksTests` (`otherSchemesStayPlainText`: a mail
  address, `tel:`, `sms:` and an app's own scheme carry no link, so only `Chat.linkSchemes` do).
- The give-back tolerance (2026-12-02): `lilyTests/Chat/ComposerGiveBackTests`
  (`theFallThatMatchesTheSentDraftIsClaimedOnce` claims a fall 0.3 pt off the 40 pt announced;
  `anotherFallOrALateOneIsNotTheComposers` refuses one of another size).
- The line-holder (2026-12-10): no test reads `AppBranding.lineHolder`; what it holds open is checked as
  rendered (the header of a coach's page opened from My sessions, the rows of a poll's voters before they
  load). `lilyTests/Coaches/CoachPreloaderInFlightTests.swift` reads `Coaches.pagePreloadLimit` too, as the
  bound on the reads that are out together.
