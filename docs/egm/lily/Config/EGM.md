# Config

Source: `lily/Config/`

## Overview

Four `nonisolated enum` namespaces, each a root file plus `+Area.swift` files that are `nonisolated extension`s of the
root or of one of its nested enums (88 files, about 4,700 lines). `AppConfig` is the non-visual configuration: API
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
  `placeSuggestionTimeout` 8 s (how long a type-ahead ask may wait for MapKit's completer, 2026-11-12); plus `Creation.proposedDuration` = `.hour`, the finish time proposed when the host adds one, 2026-11-11), `Build`, `FeatureFlags`, `Shell` (`lily/Config/AppConfig+Shell.swift`, returned 2026-11-22 for the circle guard),
  `Feedback`, `GroupChats` (2026-12-01), `Groups`, `Inbox`, `Interests` (`lily/Config/AppConfig+Interests.swift`,
  2026-12-01), `Moderation`, `People`, `Push` (+ `Payload`), `Realtime`, `Tournaments`.
- `API` (`lily/Config/AppConfig.swift:AppConfig.API`): `localBaseURL = http://localhost:8080`,
  `productionBaseURL = https://api.iskra.red`; `baseURL` is `localBaseURL` under `#if DEBUG && targetEnvironment(simulator)`,
  else `productionBaseURL`; `sendsLocalUserHeader` is `true` under `#if DEBUG`; `requestTimeout = 15`,
  `tryAgainDelay = .milliseconds(400)`, `unauthorizedStatus = 401`, `rateLimitedStatus = 429`, `contentTooLargeStatus = 413`
  (a `REQUEST_TOO_LARGE` answer, never an expected refusal), `clientErrorStatuses = 400..<500`, `successStatuses = 200..<300`
  (a delivered request; the API client, the attachment uploader and the attachment loader all judge by it).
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
  without it the mock profile starts with the answer "none" and nothing is asked). Value-taking: `-api-base-url`,
  `-mock-user-id`,
  `-app-language`, `-realtime-endpoint`, `-open-url` (2026-12-02, `lily/Config/AppConfig+GroupChats.swift`: a link
  the app is opened with, as a universal link would be, since a UI test cannot tap one). `static func value(following: String, in: [String]) -> String?`;
  `static func appLanguage(from: [String]) -> AppLanguage?` (`lily/Config/AppConfig+Localization.swift`).
- `FeatureFlags` (`lily/Config/AppConfig+FeatureFlags.swift:AppConfig.FeatureFlags`): `groups`, `chat`, and
  `tournaments` (`lily/Config/AppConfig+Tournaments.swift`) are plain `true` in every configuration (since 2026-11-13,
  with the AppSync transport); kept as named switches so a feature can be pulled from a build in one line.
- `Build` (`lily/Config/AppConfig+Build.swift:AppConfig.Build`): `enum Configuration: Sendable { debug, staging, release }`;
  `static let configuration` is `.debug` under `#if DEBUG`, `.staging` under `#elseif STAGING`, else `.release`: the one
  place that names the kind of build (Debug and Staging run from Xcode development-signed, Release alone is archived).
- `Cognito`: `region = "eu-central-1"`, `userPoolId = "eu-central-1_JmfE31ODT"`, `appClientId = "54dul3essertek166u2st78s4a"`,
  `confirmationCodeLength = 6`, `localeMetadataKey = "locale"`. `Auth`: `minimumPasswordLength = 8`,
  `mockConfirmationCode = "123456"`, `emailLocalPartMaxLength = 64` (`lily/Config/AppConfig+Validation.swift`).
- `Storage.Keys`: `lily.session.stored`, `lily.language.preference`, `lily.events.filter`, `lily.currency.preference`;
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
  `groupEventsSnapshot(_:)`, `groupTournamentsSnapshot(_:)`). `Location`: `mockCenter = Coordinate(52.5200, 13.4050)`,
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
  `matchId`); `Realtime` (`productionEndpoint: URL? = nil`, `reconnectBackoffSeconds = [1, 2, 4, 8, 16, 30]`,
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
  `chatsTitle` lives in `AppBranding+Inbox.swift`.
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
  per-kind switch titles and captions), `History` (same file, 2026-11-25: the history row and screen's copy — `title`, `rowSubtitle`, `pastGamesTitle`,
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
  types; 2026-11-08), `Settings`, `Tournaments` (+ `Create`, `Schedule`, `Match`, `Standings`; the captaincy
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
  `RidesAbovePanel`),
  `Layout` (`screenMargin = Spacing.lg`, `detailMargin = Spacing.xl`, `fieldHeight 50`, `controlHeight 44`, `popupMaxWidth 520`;
  the one-time code's boxes, 2026-12-03 (`CodeBoxesField`): `codeBoxHeight 56`, each box at least this tall,
  `codeBoxCursorWidth 1.5`, the accent rim of the box the next digit lands in, `codeDigitMinimumScale 0.6`, how far
  a digit shrinks at the largest type sizes;
  `signInColumnPadding = Spacing.xl` in `+Layout.swift`, 2026-12-05: the padding around the columns of the
  sign-in sheet's two pages (`SignInOptionsScreen.column`, `EmailSignInView.body`) and the foot padding
  `SignInSheet.restDetent` hands `SignInFormFit.restHeight(overHalf:footPadding:)`, one token because the sheet's
  fitted height counts the email form's padding at the foot as room the half sheet may cut
  (`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout`);
  iPad `wideMinWidth 1000`, `readableWidth 720`, `cardMinWidth 340`, `cardMaxWidth 520`, `chatsSidebarIdealWidth 360`),
  `Opacity` (`glassTint 0.22`, `glassUnderlay 0.35` (2026-12-04: the black laid under every plain glass surface,
  `LilyTheme.glass`, and under the tab bar, one value so the cards and the bar are the same darkness; it replaced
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
  `badgeTextColor` white, `unselectedGlyphColor` white, `underlayFade 10` (2026-12-04: how far into the bar's room
  its dark underlay comes in, `TabBarUnderlay`) (2026-11-19: the fade knobs and `paneVisibleAlpha` were
  deleted with the hand-run fade; 2026-11-20: `badgeZPosition` with the platter-sibling mount; 2026-11-22: the
  overlay machinery deleted with the revert),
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
  the "+" must not ride into: where the lifted button would reach into it, the button fades away instead);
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
  arriving row; any other fall is the keyboard's or the window's.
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
  that day), `map-panel-primary` (the main control), `map-panel-directions` and `map-panel-invite` (2026-12-04), ...),
  +Groups (`chat-list`, `chat-composer`, `create-group`, `group-create-tournament`, the group detail's pinned-bar
  create-tournament circle beside `group-invite` and `group-create-event` (2026-11-29), ...), +Tournaments (48
  literals and 8 builders, e.g. `match-score-a`; `tournament-action-chat` and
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
  `create-group-submit`, `tournament-submit`).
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

- Every top-level declaration in all 87 files is `nonisolated`: the four root enums and every `extension`
  (`grep -c nonisolated` is 44 across the 16 `DesignTokens*` files and 1 in each `AccessibilityIdentifiers*` file;
  `grep "^extension\|^enum\|^struct" lily/Config/AppBranding*.swift` returns nothing). No `Sendable`, `@MainActor` or
  other isolation annotation appears in the directory.
- `AppConfig` is only `static let` constants and pure `static func` builders (`lily/Config/AppConfig.swift:AppConfig`).
  `baseURL` is local only under `#if DEBUG && targetEnvironment(simulator)`; `sendsLocalUserHeader` and
  `LaunchArguments.isHonored` are `true` only under `#if DEBUG`; the three `FeatureFlags` are plain `true` in every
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
- `AppBranding`: every localized member is a computed `static var` or a `static func`, never `static let`; the eight
  `static let`s are non-localized constants (`name`, `Events.separatorGlyph = "·"`, `Events.captionSeparator`,
  `Events.Create.coordinateFormat = "%.4f, %.4f"`, `Inbox.title`, `Tournaments.Match.scoreSeparator = "–"`,
  `Tournaments.Standings.rank = "#"`, `Standings.difference = "+/-"`) (`lily/Config/AppBranding.swift:AppBranding`).
  `coordinateText(_:)` uses `String(format:)` and is never localized, since a localized decimal comma would collide
  with the separator.
- Role keys: the same English word in another grammatical role gets a parenthesised key with its own catalog entry:
  `"Any (price)"` (`AppBranding.Events.Filter.anyPrice`), `"Message (verb)"` (`AppBranding.People.message`),
  `"Not allowed (draws)"` (`AppBranding.Tournaments.Create.drawsNotAllowed`), `"Previous (here)"` and
  `"Next (here)"` (`AppBranding.Events.previousHere`, `nextHere`: the steps between the events of one map spot,
  2026-12-04). Shared one-word actions (`done`, `remove`)
  are declared once at the root and aliased by the feature namespaces, so each is one catalog key. Caption parts are
  joined with `Events.captionSeparator` through `Groups.caption(_:)` (`lily/Config/AppBranding+Groups.swift`), the
  token's only `joined(separator:)` consumer (`PollBubble`, `FeedbackEnvironment` and `EventPreviewCard` call the
  joiner since 2026-11-02; `EventPreviewCard` no longer since 2026-11-06,
  its facts are separate views, and it was deleted 2026-12-04, when the map panel's subtitle in
  `EventMapPanelPage` began joining the group and the host through it; `PlaceLine` draws the bare
  `separatorGlyph`).
  `Events.Create` has no `cancel` alias: every sheet reads `Forms.cancel`.
- Validation copy never hard-codes a limit: `Events.Create.message(for:)`, `Groups.Create.message(for:)`,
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

- Run: `./scripts/ci.sh unit` (suites `lilyTests/Config/AppBrandingTests.swift`, `GroupsConfigTests.swift`, `LaunchArgumentsTests.swift`; the group chat hints through `lilyTests/GroupChats/GroupChatModelsTests.everyDraftIssueHasAHint`).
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
