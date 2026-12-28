> History, not a contract: the contract of `lily/Config` as it stood on 2026-12-26, an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Config/EGM.md` (in parts, indexed there).

# Config

Source: `lily/Config/`

## Overview

Four `nonisolated enum` namespaces, each a root file plus `+Area.swift` files that are `nonisolated extension`s of the
root or of one of its nested enums (148 files, about 6,900 lines, since Phase 4 of 2026-12-12, session packs,
which added ten files and changed one string of an eleventh; 138 files, about 6,500 lines, since Phase 3 of
that day, a session's new time and its notes; 125 files, about 6,200 lines, after Phase 2 of 2026-12-11; 110 files after that
date's Phase 1, 99 before it). `AppConfig` is the non-visual configuration: API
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
  (`lily/Config/AppConfig+Coaches.swift`, 2026-12-06) and, 2026-12-11 (Phase 2), `AssociatedLinks`
  (`lily/Config/AppConfig+AssociatedLinks.swift`), `CoachLinks` and `QRCodes` (both
  `lily/Config/AppConfig+CoachContact.swift`), each with a bullet of its own below.
- `Premium` (`lily/Config/AppConfig+Premium.swift:AppConfig.Premium`, 2026-12-19): `productIDs =
  ["iris.lily.premium.yearly", "iris.lily.premium.monthly"]` (the plan a paywall leads with first; the same ids in
  Laurel's `premium.apple.product-ids`, `lilyTests/Premium/Premium.storekit` and App Store Connect),
  `monthsPerYear = 12`, `daysPerWeek = 7` (a trial counted in weeks, said in days), `milestones = [10, 25, 50,
  100]` (the joined games at which Home thanks the caller, each once; nothing is counted past the last),
  `momentInterval = 14 * .day` (the least time between two of Home's milestone cards) and
  `memberNumberDigits = 4` (a member number is drawn with at least so many digits). The same file adds
  `FeatureFlags.premium` (`AppConfig.Build.configuration != .release`: on in Debug and Staging, off in Release
  while the subscription exists in the test store alone), `API.Paths.premium` (`/api/me/premium`) and
  `premiumApple` (`/api/me/premium/apple`), `Lists.premiumWelcomeSnapshot = "premium-welcome"` (whether the
  account registered on this device and has not seen the welcome offer yet) and `Lists.premiumMomentsSnapshot =
  "premium-moments"` (what Home's Premium cards remember for the caller), and `LaunchArguments.mockPremium =
  "-mock-premium"` (below). Readers: [Premium](../Features/Premium/EGM.md) and the composition root
  (`lily/App/AppDependencies+Premium.swift`).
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
  And four values of 2026-12-11 (the ways into coaching and a session's own page), in two files of their own,
  both made of `nonisolated extension`s like the rest. `lily/Config/AppConfig+CoachDoors.swift` adds to `Coaches`
  `draftPreviewID = "draft-preview"` (the id of the coach a draft is drawn as on the become-a-coach flow's last
  look, before it is stored; never sent, and nothing links to it; `CoachDraft.preview(at:)`) and `doorAskWait:
  Duration = .seconds(5)` (how long an ask at the door waits for the backend to say whether the caller is a
  coach, so the flow opens by itself only for someone who has just asked; `CoachDoor`), and to `Lists`
  `coachDoorSnapshot = "coach-door"`, the name of the snapshot that keeps per caller, a guest included, whether
  they put Find's card away on this device (`SnapshotCoachDoorHints`)
  (`lily/Config/AppConfig+CoachDoors.swift:AppConfig.Coaches.draftPreviewID`, `AppConfig.Coaches.doorAskWait`,
  `AppConfig.Lists.coachDoorSnapshot`; the readers are
  `lily/Features/Coaches/Models/CoachDraft+Preview.swift`, `lily/Features/Coaches/State/CoachDoor.swift` and
  `lily/Features/Coaches/Implementations/SnapshotCoachDoorHints.swift`). `lily/Config/AppConfig+Session.swift`
  adds `Coaches.reminderLead: TimeInterval = .hour`, how long before a session's start both sides are reminded,
  the backend's `reminders.lead`: the app sends nothing by it, a session's page lists the reminder at that
  distance from the start while it is still to come
  (`lily/Config/AppConfig+Session.swift:AppConfig.Coaches.reminderLead`; read by `SessionTimeline`,
  `lily/Features/Coaches/Models/SessionTimeline.swift`).
  And two limits and a route of 2026-12-11 (Phase 2: a coach's meeting point and the invitation that goes with
  an approval), in two more files of `nonisolated extension`s. `lily/Config/AppConfig+CoachContact.swift` adds to
  `Coaches` `meetingPointLimit = 120` (the longest meeting point a coach may set) and `invitationLimit = 600`
  (the longest usual invitation, and the longest message an approval carries), both counted in code points, as
  the backend counts them (`lily/Config/AppConfig+CoachContact.swift:AppConfig.Coaches.meetingPointLimit`,
  `AppConfig.Coaches.invitationLimit`; the first is read by `CoachDraft.meetingPointIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift`, and by the copy `AppBranding.Coaches.MeetingPoint.tooLong`;
  the second by `ApproveInvitation`, `lily/Features/Coaches/Models/ApproveInvitation.swift`, by the hint under
  the field of `ApproveInviteSheet`, and by the mock's two writes, `MockCoachRepository.approve(id:message:)` and
  `MockCoachRepository.saveInvitation(_:)`, `lily/Features/Coaches/Implementations`). The same file holds
  `CoachLinks` and `QRCodes`, below. `lily/Config/AppConfig+CoachInvitation.swift` adds to `API.Paths`
  `myCoachInvitation` = `/api/me/coach/invitation`, derived from `myCoach` (`PUT`: the text the caller's coach
  usually sends with an approval; a body without one clears it; the limit of that text and of an approval's
  message is `invitationLimit`)
  (`lily/Config/AppConfig+CoachInvitation.swift:AppConfig.API.Paths.myCoachInvitation`; read by
  `RemoteMyCoachRepository.saveInvitation(_:)`,
  `lily/Features/Coaches/Implementations/RemoteMyCoachRepository.swift`). "Say hello", on the page of a request
  that was sent, has no constant of its own: its field is held to the chat's `Chat.messageMaxLength`, and a
  message refused as one too many pauses it for the time the backend named, or for
  `Chat.rateLimitCooldownFallback` where it named none
  (`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel`).
  And two limits, five routes and a batch of 2026-12-12 (Phase 3: a session's new time and its notes), in two
  more files of `nonisolated extension`s. `lily/Config/AppConfig+SessionChanges.swift` adds to `Coaches`
  `notesSummaryLimit = 1000` (the longest summary of a session's notes) and `notesHomeworkLimit = 600` (the
  longest homework), both counted in code points, as the backend counts them
  (`lily/Config/AppConfig+SessionChanges.swift:AppConfig.Coaches.notesSummaryLimit`,
  `AppConfig.Coaches.notesHomeworkLimit`; read by `SessionNotesDraft.issues`,
  `lily/Features/Coaches/Models/SessionNotesDraft.swift`, and by the hint under each of the two fields of
  `SessionNotesSheet` once its text has crossed the limit,
  `lily/Features/Coaches/Views/SessionNotesSheet.swift`), and to `API.Paths` five
  builders, each derived from `booking(id:)`: `bookingProposal(id:)` = `/api/bookings/<id>/proposal` (`POST`
  proposes a new time for the session, `DELETE` takes the caller's own proposal back),
  `bookingProposalAccept(id:)` = `.../proposal/accept` and `bookingProposalDecline(id:)` =
  `.../proposal/decline` (`POST`: the side that did not propose takes the new time, or keeps the session's),
  `bookingNotes(id:)` = `/api/bookings/<id>/notes` (`PUT` writes the coach's notes on a finished session,
  `DELETE` takes them down) and `bookingSlots(id:)` = `/api/bookings/<id>/slots` (`GET`: the starts the
  booking could move to, for its two parties)
  (`lily/Config/AppConfig+SessionChanges.swift:AppConfig.API.Paths.bookingProposal(id:)`,
  `AppConfig.API.Paths.bookingProposalAccept(id:)`, `AppConfig.API.Paths.bookingProposalDecline(id:)`,
  `AppConfig.API.Paths.bookingNotes(id:)`, `AppConfig.API.Paths.bookingSlots(id:)`; read by
  `RemoteBookingRepository`, `lily/Features/Coaches/Implementations/RemoteBookingRepository.swift`).
  `lily/Config/AppConfig+CoachingRecent.swift` adds to `Coaches` `recentSessionsBatch = 3`, how many finished
  sessions the Coaching pane's "Recent sessions" shows at first and how many each "Show more" reveals
  (`lily/Config/AppConfig+CoachingRecent.swift:AppConfig.Coaches.recentSessionsBatch`; read by
  `CoachingRecentSection`, `lily/Features/Coaches/Views/CoachingRecentSection.swift`, as the batch of its
  `ListFold`). A proposed time has no knob of its own: it is held to the grid, the lead and the horizon a
  request is held to.
  And session packs (2026-12-12, Phase 4), in three more files of `nonisolated extension`s; the limits mirror
  the backend's (the contract's 4.1, 4.2 and 4.4), so an offer's packs and a pack request that pass here never
  earn a `400`, and the mock judges by the same numbers. `lily/Config/AppConfig+Packs.swift` adds to `Coaches`
  `packsPerOffer = 3` (the packs one offer may list), `packSessionsRange = 2...20` (the sessions a pack may
  hold), `pendingPacksLimit = 3` (the pack requests one person may have waiting at once),
  `maxPackRequestsPerDay = 5` (the pack requests one person may make within a day, whatever became of them: a
  withdrawal gives none back), `suggestedPackSessions = [5, 10, 20]` (the sizes a new pack row proposes in the
  offer's editor, the first one the offer does not list yet) and `percentScale: Decimal = 100` (a saving is
  worded in whole percent of the sessions' price one by one)
  (`lily/Config/AppConfig+Packs.swift:AppConfig.Coaches.packsPerOffer`, `AppConfig.Coaches.packSessionsRange`,
  `AppConfig.Coaches.pendingPacksLimit`, `AppConfig.Coaches.maxPackRequestsPerDay`,
  `AppConfig.Coaches.suggestedPackSessions`, `AppConfig.Coaches.percentScale`; the first two and the last two
  are read by the offer's and the draft's rules, `lily/Features/Coaches/Models/OfferPack.swift` and
  `OfferPackDraft.swift`; the range, the waiting cap and the day's cap by the mock,
  `lily/Features/Coaches/Implementations/MockCoachRepository+Packs.swift`; the waiting cap also by the copy of
  `.tooManyPackRequests`, `lily/Core/Errors/ErrorMessageMapper+Coaches.swift`). The same file adds to `API`
  `notFoundStatus = 404` (a path the backend does not serve: with a code the app knows the thing asked for is
  not there, without one the route itself is not, as on a backend that has no packs yet;
  `lily/Config/AppConfig+Packs.swift:AppConfig.API.notFoundStatus`, read by `APIError.saysTheRouteIsMissing`,
  `lily/Core/Networking/APIFailureMapping.swift`) and to `API.Paths` one constant and six builders:
  `myPacks` = `/api/me/packs` (`GET ?role=booker|coach`: the caller's packs on one side),
  `coachPacks(coachID:)` = `/api/coaches/<coachId>/packs` (`POST` asks the coach for a pack),
  `coachPack(coachID:id:)` = `.../packs/<packId>` (`GET`: one pack, for its two parties) and
  `coachPackApprove(coachID:id:)`, `coachPackDecline(coachID:id:)`, `coachPackCancel(coachID:id:)` and
  `coachPackClose(coachID:id:)` = that path with `/approve`, `/decline`, `/cancel` and `/close` (`POST`)
  (`lily/Config/AppConfig+Packs.swift:AppConfig.API.Paths.myPacks`, `AppConfig.API.Paths.coachPacks(coachID:)`,
  `AppConfig.API.Paths.coachPack(coachID:id:)`, `AppConfig.API.Paths.coachPackApprove(coachID:id:)`,
  `AppConfig.API.Paths.coachPackDecline(coachID:id:)`, `AppConfig.API.Paths.coachPackCancel(coachID:id:)`,
  `AppConfig.API.Paths.coachPackClose(coachID:id:)`; read by `RemotePackRepository`,
  `lily/Features/Coaches/Implementations/RemotePackRepository.swift`). `lily/Config/AppConfig+PlayerPacks.swift`
  adds to `Lists` `packRequestsSnapshot = "pack-requests"` (the snapshot of the pack requests a caller sent
  from this device and never saw land, each with the id it went out under) and to `Coaches`
  `keptPackRequests = 20` (how many such requests the device keeps per caller; the oldest goes first)
  (`lily/Config/AppConfig+PlayerPacks.swift:AppConfig.Lists.packRequestsSnapshot`,
  `AppConfig.Coaches.keptPackRequests`; read by `SnapshotPackRequestLedger`,
  `lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift`).
  `lily/Config/AppConfig+PackNotices.swift` adds to `Push.Payload` `packID = "packId"`, the pack a pack's push
  is about, as Laurel writes it beside `recipientRole`; such a push goes out under the bookings' `kind`
  (`bookingUpdate`, the one name a device mutes both by) and carries no `bookingId`
  (`lily/Config/AppConfig+PackNotices.swift:AppConfig.Push.Payload.packID`; read by `PushTap`'s parsing,
  `lily/Core/Push/Models/PushPayload.swift`). A pack's retention has no knob of its own: the mock keeps a
  request that ended `Coaches.requestRetention` and a closed pack `Coaches.bookingsLookback`, the bookings'
  two.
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
  root's mock wiring, `lily/App/AppDependencies+Repositories.swift`). Value-taking: `-mock-premium` (`mockPremium`,
  2026-12-19, declared in `lily/Config/AppConfig+Premium.swift`: with the mock data, the Premium scene a walk
  would otherwise have to earn, `welcome`, `milestone` or `lapsed`; without it a mock run raises no offer by
  itself; `lily/Config/AppConfig+Premium.swift:AppConfig.LaunchArguments.mockPremium`, read by
  `AppDependencies.mockPremiumScene(from:)`, `lily/App/AppDependencies+Repositories.swift`), `-api-base-url`,
  `-mock-user-id`,
  `-app-language`, `-realtime-endpoint`, `-open-url` (2026-12-02, `lily/Config/AppConfig+GroupChats.swift`: a link
  the app is opened with, as a universal link would be, since a UI test cannot tap one; a group chat's invite
  link or, since 2026-12-11 (Phase 2), a coach's share link).
  `static func value(following: String, in: [String]) -> String?`;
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
  `premium` (`lily/Config/AppConfig+Premium.swift`, 2026-12-19) is the one flag that is not plain `true`:
  `AppConfig.Build.configuration != .release`. It is read by the composition root (the store listens and the
  sync settles only with it; the welcome offer and Home's moments are built enabled by it;
  `premiumDeletionNote`), as the default of `PremiumWelcome`'s and `PremiumMoments`' `isEnabled`, and by
  `ProfileView` (the card, the ring and the chip) and `UserProfileView` (another member's ring and chip)
  (`lily/Config/AppConfig+Premium.swift:AppConfig.FeatureFlags.premium`).
- `Build` (`lily/Config/AppConfig+Build.swift:AppConfig.Build`): `enum Configuration: Sendable { debug, staging, release }`;
  `static let configuration` is `.debug` under `#if DEBUG`, `.staging` under `#elseif STAGING`, else `.release`: the one
  place that names the kind of build (Debug and Staging run from Xcode development-signed, Release alone is archived).
- `TestHost` (`lily/Config/AppConfig+TestHost.swift:AppConfig.TestHost`, 2026-12-23): `static let environmentKey =
  "XCTestConfigurationFilePath"` and `static func isHosting(environment: [String: String] =
  ProcessInfo.processInfo.environment) -> Bool`, true when the environment holds the key, whatever its value. XCTest
  sets it in the process it loads a unit-test bundle into (the app as `lilyTests`' host) and in no other: an app a
  UI test launches runs without it. Read by `LilyApp` alone, in every configuration, which then builds no
  composition root (`../App/EGM.md`). Pinned by `lilyTests/App/LilyAppHostTests`.
- The mock auth's script (`lily/Config/AppConfig+MockAuth.swift`, a `nonisolated extension AppConfig.Auth`,
  2026-12-23): `mockExpiredCode = "000000"` (the code the mock's password reset refuses as expired),
  `mockTakenEmail = "taken@example.com"` (an address whose account is confirmed), built on `mockEmailDomain`,
  and since 2026-12-24 `mockStalledCode = "999999"` (the code the mock answers too late, as a pool behind a
  stalled connection) with `mockStall: Duration` (120 s: how long that call stays out whatever its caller does,
  URLSession's minute tried twice).
  `mockUnconfirmedEmail` was removed 2026-12-24 with the claim path. They work under every mock behaviour but
  `-mock-auth-fail`; what the mock does with them is `../Core/Auth/Implementations/EGM.md`.
  `mockConfirmationCode` is also the code the mock's reset mails.
- `AppBranding.PasswordReset` (`lily/Config/AppBranding+PasswordReset.swift`, 2026-12-23): `forgotAction` ("Forgot
  password?"), `title` ("Reset your password"), `submitAction` ("Set new password"), `newPasswordPlaceholder` ("New
  password"), `subtitle(email:)` ("If %@ has an account, we sent it a code. Enter it and choose a new password.",
  worded for an address without an account too, since the pool answers the same for both),
  `afterConfirmationSubtitle(email:)` (the reset that follows a confirmation made a moment ago) and
  `existingAccountSubtitle(email:)` (the code step of an address that was signed up before). Read by
  `EmailAuthMode` and `EmailSignInViewModel` (`../Features/SignIn/ViewModels/EGM.md`); no view draws them yet.
  Reworded the same day by the screens' step, one line each on what was mailed: `subtitle(email:)` is "If %@ has
  an account, we sent it a code.", `afterConfirmationSubtitle(email:)` "Email confirmed. We sent %@ one more code
  to set your password." and `existingAccountSubtitle(email:)` "%@ was signed up before but never confirmed. We
  sent it a new code."; new, `missingCodeHelp` ("No code? Check the address. If you never finished signing up
  with it, sign up again."), the reset step's footnote. `EmailSignInView` draws them
  (`../Features/SignIn/Views/EGM.md`). **2026-12-24:** `afterConfirmationSubtitle(email:)` and
  `existingAccountSubtitle(email:)` are removed with the claim path, and their two catalog keys with them;
  `missingCodeHelp` reads "No code? Check the address. If you never finished signing up with it, it frees up
  in about a day: sign up again then." (a multi-line literal; the old key is gone); it is still the step's last
  line.
- `AccessibilityIdentifiers.authForgotPassword` (`lily/Config/AccessibilityIdentifiers.swift`, 2026-12-23):
  `"auth-forgot-password"`, for the action on the sign-in step; the reset's own step reuses `authConfirmationCode`,
  `authPassword`, `authSubmit`, `authResendCode` and `authModeToggle`. Nothing carries it until the screens are
  drawn (the same day: `EmailSignInView.forgotPasswordButton`). `AccessibilityIdentifiers.authCodeHelp`,
  `"auth-code-help"` (2026-12-23), is the reset step's footnote. Both, the form's other identifiers and the mock's
  codes and addresses are mirrored by hand in `lilyUITests/AuthIDs.swift` (`AuthIDs`; in
  `LilySignInTests+Reset.swift` until 2026-12-24, when every walk's literal moved to it).
- `API.droppedRowsKey` (`lily/Config/AppConfig+Decoding.swift:AppConfig.API.droppedRowsKey`, 2026-12-23):
  `"iris.lily.dropped-rows"`, the name of the `CodingUserInfoKey` under which a response's decoder carries the note
  of the rows it left out (`DroppedRows.userInfoKey`, `lily/Core/Networking/Models/LossyRows.swift`).
- `Cognito`: `region = "eu-central-1"`, `userPoolId = "eu-central-1_JmfE31ODT"`, `appClientId = "54dul3essertek166u2st78s4a"`,
  `confirmationCodeLength = 6`, `localeMetadataKey = "locale"`. `Auth`: `minimumPasswordLength = 8`,
  `mockConfirmationCode = "123456"`, `emailLocalPartMaxLength = 64` (`lily/Config/AppConfig+Validation.swift`).
- `Storage.Keys`: `lily.session.stored`, `lily.language.preference`, `lily.events.filter`, `lily.currency.preference`
  (and, in `AppConfig+Coaches.swift` since 2026-12-06, `lily.coaches.filter`, above);
  `previewSuitePrefix = "lily.preview."`. `Logging.subsystem = Bundle.main.bundleIdentifier ?? "iris.lily"`. `Version`:
  `CFBundleShortVersionString`, `CFBundleVersion`. `Launch.animationsResumeFallback = 3`. `ErrorPopup.autoDismissDelay = .seconds(4)`; since 2026-12-25, in
  `lily/Config/AppConfig+ErrorPopup.swift` (a `nonisolated extension AppConfig.ErrorPopup`, `AppConfig.swift` standing
  at the file-length limit), `ErrorPopup.readingWordsPerSecond: Double = 3` (the pace a message's words are
  given; the 4 s hold twelve words at it) and `ErrorPopup.longestAutoDismissDelay: Duration = .seconds(10)` (the
  longest a popup stays up by itself).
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
  `coaches-find` since 2026-12-06 and `coach-reviews-asked` since 2026-12-07, and, in `AppConfig+CoachDoors.swift`, `coach-door` since 2026-12-11, and, in `AppConfig+Premium.swift`, `premium-welcome` and `premium-moments` since 2026-12-19, above). `Location`: `mockCenter = Coordinate(52.5200, 13.4050)`,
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
  link is `https://<AssociatedLinks.host>/join#<token>`): since 2026-12-11 (Phase 2) only what follows the host,
  `path = "/join"`, `tokenPattern = "^[A-Za-z0-9_-]{22}$"` (128 random bits as base64url without padding, the
  backend's pattern) and `redacted = "<redacted>"` (what a link or a token prints as). Until then the enum also
  held `scheme`, `host` and `copiedDuration`; the three moved, with their values, to `AssociatedLinks`, below,
  when a coach's share link came to stand on the same host. What else stayed in
  `lily/Config/AppConfig+GroupChats.swift`: `GroupChats`, the group chat and invite link routes of `API.Paths`
  and `LaunchArguments.openURL`.
- `AssociatedLinks` (`lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`, 2026-12-11, Phase 2;
  the app's own links, the universal links it is opened with, `https://<host>/...`; what follows the host is each
  kind of link's own, `InviteLinks` and `CoachLinks`): `scheme = "https"`, `host = "api.iskra.red"` (the one host
  a link is honoured on, the associated domain of the app's entitlement: `applinks:api.iskra.red` in
  `lily.entitlements`; superseded 2026-12-13: `host = "iskra.red"`, the host the app writes on, with
  `formerHost = "api.iskra.red"` and `acceptedHosts`, both, and two `applinks:` domains in the entitlement; see
  that date at the end of this section; which Release alone signs with; `lily.debug.entitlements` stays empty so a personal team
  can install Debug and Staging builds, where a link therefore opens in Safari) and `copiedDuration: Duration =
  .seconds(2)` (how long Copy reads "Copied" on a sheet that hands a link out). `scheme` and `host` are read by
  `AssociatedLink` alone (`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink`), through which both kinds
  of link are judged and spelled; `copiedDuration` by the invite link's sheet and a coach's share sheet
  (`GroupChatInviteLinkViewModel`, `CoachShareViewModel`).
- `CoachLinks` (`lily/Config/AppConfig+CoachContact.swift:AppConfig.CoachLinks`, 2026-12-11, Phase 2; a coach's
  share link is `https://<AssociatedLinks.host>/coach/<coachId>`; it names a page anyone may read and carries no
  secret, so the id may be logged): `pathPrefix = "/coach/"` (what stands before the coach's id, which is the
  path's one remaining segment) and `coachIDPattern = "^[A-Za-z0-9_-]{1,128}$"` (what an account's id is made
  of: a link whose last segment holds anything else is no coach link, so a link can put nothing but an id into a
  request path or a log line); both read by `CoachShareLink`
  (`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink`).
- `QRCodes` (`lily/Config/AppConfig+CoachContact.swift:AppConfig.QRCodes`, 2026-12-11, Phase 2; a QR code drawn
  on the device): `correctionLevel = "Q"` (CoreImage's error correction level: a quarter of the code may be lost,
  which a code read off a screen or a printed sheet at an angle needs more than density) and `pixelsPerModule =
  8` (pixels per module of the image the code is drawn into, before the view scales it without smoothing); both
  read by `QRCodeImage.make(encoding:)` (`lily/Core/UI/Components/QRCodeView.swift:QRCodeImage`).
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
  cancelled" (until 2026-12-12; since Phase 3 of that day, which sends a new time proposed or answered and the
  coach's notes under the same kind, "Session requests and answers, cancellations, new times and notes": one
  key in, one out, in all seven languages; that caption stood only until Phase 4 of the same day, which sends
  a pack's request, answer and close under the kind too: "Session and pack requests and their answers,
  cancellations, new times and notes", again one key in and one out; the title "Coaching updates" did not
  change), and `.bookingReminder` "Session reminders" with "An hour before a session with a coach or a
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
  with `offersCaption`, `placeTitle` "Where do you coach?" with `placeCaption` (since 2026-12-13 "People nearby find you by your
  area. A venue can be agreed with each client."), `hoursTitle` with `hoursCaption`;
  the fields' `headlinePlaceholder` and `aboutPlaceholder` (the name field over them reads the profile editor's
  `DisplayName.placeholder` and `DisplayName.footer`); `submit` "Start coaching"; and `message(for:
  CoachDraft.Issue)`, the line under a step's fields for one issue, which since 2026-12-08 answers the name's
  three issues through the private `nameMessage(for:)`, asked between the lists' and the fields' messages:
  `.nameMissing` "Enter your name", `.nameIsPlaceholder` the profile editor's `DisplayName.defaultSubtitle` and
  `.nameTooLong` its `DisplayName.tooLong(limit:)` over `AppConfig.DisplayName.length.upperBound`, so the name
  is worded and limited as the profile's own editor has it; since 2026-12-11 (Phase 2) the same helper answers
  a fourth issue, `.meetingPointTooLong`, with `Coaches.MeetingPoint.tooLong`, below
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
  (the Coaching pane:
  `newClient`, `sessionWithYou(_:)`, which takes the number already worded, `quoted(_:)`, a note in the
  language's own quotation marks, `asked(_:)`, `approve`, `decline`, which is `Inbox.decline`, `declineTitle`,
  `keepRequest`, `answerMessage`, the line under both confirmations, `thisWeek`, `later` under the role key
  "Later (sessions)", `schedule`, which is `Create.tournamentSchedule`, and `profile` "Coach profile", since
  2026-12-11 the titles of the coach's schedule page and of the coach profile page alone, and `paused`. Eight
  members left the enum on 2026-12-11 with their catalog keys, when the pane was laid out top-down and its
  three link rows became chips: the heading `requests` "Requests" with the counted `requests(_:)` "Requests
  (%lld)", `noRequestsTitle` "No requests right now" with `noRequestsMessage` "When someone asks for a session,
  it shows up here.", the counted `sessionsThisWeek(_:)` "%lld sessions this week", and the rows'
  `scheduleSubtitle` "General hours and single days", `offersSubtitle` "What people can book" and
  `profileSubtitle` "Sports, about you, place, visibility"; what the pane says in their place is the same enum's
  extension in `AppBranding+CoachingToday.swift`, below); `Coaches.ScheduleEditor` (the coach's schedule page: `weekTitle`, `weekCaption`, the legend's `open`
  and `closed` under the role keys "Open (hours)" and "Closed (hours)", `booked`, `requested`, `changedDay`,
  `resetDay`, `bookingsFootnote` and `tooManyStretches`); and `Coaches.Profile` (the coach profile page:
  `sports`, `place`, which is `Create.eventPlace` (removed 2026-12-14: the page's heading over the area is
  `Coaches.Place.areaTitle`, "Area"), `listed` with `listedFootnote`, and `viewPage`). The same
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
  the inbox's five booking cards, the Chats row's caption, the chat's request card and, since 2026-12-11
  (Phase 2), the chat's cards for what became of a session, which take from it the captions `approvedTitle`,
  `declinedTitle` and `cancelledTitle`, the other side's `cancelled(by:offer:)` and, for the card's calendar
  event, `session(offer:with:)` (`lily/Features/Chat/Models/BookingRef+Update.swift`): the cards' captions
  `requestedTitle` "Session request", `approvedTitle` "Session confirmed", `declinedTitle` "Request declined",
  `cancelledTitle` "Session cancelled" and `reminderTitle` "Session reminder"; the sentences, each naming a
  person and an offer, `requested(by:offer:)` "%@ asks for %@", `approved(by:offer:)` "%@ with %@ is confirmed"
  (the offer first, worded so that no verb takes the coach's gender), `declined(by:offer:)` "%@ can't take %@",
  `cancelled(by:offer:)` "%@ cancels %@" (whoever called the session off) and `session(offer:with:)` "%@ with
  %@" (what a reminder is about, and since 2026-12-11 also the title of the next session's card and of a
  session's calendar event); and `youRequested(offer:)` "You asked for %@", the chat card's line when the caller
  is the one who asked; what a card's chevron is read aloud as left the enum on 2026-12-11 with its two catalog
  keys, `openCoaching` "Open Coaching" on a coach's notice and `openSessions` "Open My sessions" on a booker's:
  both cards open the session's own page now and read `Coaches.SessionPage.open`, below); 21
  new catalog keys, every one in the catalog in all seven languages; the review-fix pass of 2026-12-07 added
  three more, "Called off (sessions)", "No coach here lists prices in %@" and "Show %@", in all seven languages
  too, the catalog standing at 1,110 keys then; the coach's name of 2026-12-08 added four, "Enter your name",
  the about step's new caption and the popup's "Your name is missing" with its body "Coaches are listed under
  their name. Add yours and save again." (both read by `ErrorMessageMapper`), and took the old caption out, in
  all seven languages, the catalog standing at 1,113 keys; and, since 2026-12-11 (the ways into coaching, a
  session's own page and the Coaching pane read top-down), three more files, each a `nonisolated extension`.
  `lily/Config/AppBranding+CoachDoors.swift` extends `AppBranding.Coaches` with `segmentTitle(_:waiting:)`, a
  pane's title with the number of things that wait on it, "Coaching · 2": the title and the count, formatted
  in `AppLocale.locale`, joined by `Groups.caption(_:)`, with no catalog key of its own, since a segmented
  picker takes text alone (`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.segmentTitle(_:waiting:)`;
  read by `CoachesSegment.title(waiting:)`, `lily/Features/Coaches/Models/CoachesSegment.swift`); with
  `Coaches.Door` (`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.Door`, the card that stands
  first on Find and the profile's row: `title`, which is `Find.becomeTitle`, `message` "Set your sports, prices
  and hours. You approve every booking.", the card's line and the row's, `start` "Start in 2 minutes" (until
  2026-12-20: since then `message` is the profile row's line alone, the card reads `cardTitle` "Are you a
  coach?" over `cardMessage`, two sentences on what a coach's page does, and `start` is "Become a coach"),
  `notNow`, which is `Review.notNow`, and for a coach's row `myCoaching` "My coaching" with `myCoachingSubtitle`
  "Requests, sessions and your hours"); and it extends `Coaches.Become` with the copy of the three pages the
  flow gained: the first, `introTitle` "How coaching works" over four statements, each a title and a line
  (`introOfferTitle` with `introOfferMessage`, `introHoursTitle` with `introHoursMessage`, `introApproveTitle`
  with `introApproveMessage`, `introChatTitle` with `introChatMessage`); the last look, `previewTitle` "This is
  what players see", `previewHours`, which is `Create.eventWhen`, over the general hours, and the ways back
  `editProfile`, `editOffers` and `editHours`, on which `submit` "Start coaching" now stands; and the end,
  `doneTitle` "You are a coach on iskra" with `doneMessage`, the rows `blockDaysTitle` with `blockDaysSubtitle`
  and `notificationsTitle` with `notificationsSubtitle`, and the button `openCoaching` "Open my coaching"
  (`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.Become.introTitle`,
  `AppBranding.Coaches.Become.previewTitle`, `AppBranding.Coaches.Become.doneTitle`).
  `lily/Config/AppBranding+Session.swift` extends `AppBranding.Coaches` with `Coaches.SessionPage`
  (`lily/Config/AppBranding+Session.swift:AppBranding.Coaches.SessionPage`, a session's own page: `title`
  "Session"; `open` "Open session", what a card that leads to the page reads aloud, a booking notice in the
  inbox and the request card in a conversation alike; the grid's `directions` and `addToCalendar`; `standing`
  "Where it stands" and `note` "Note for the coach", the two section titles; the steps' words, `requested` under
  the role key "Requested (session)" with the `en` value "Requested", since the schedule's legend has its own
  "Requested", a half hour's, `awaiting(_:)` "Waiting for %@'s answer" and `awaitingYou`, `confirmed(by:)`
  "Confirmed by %@" and `confirmedByYou`, the booker reading the coach's name where the coach reads "you"
  (superseded 2026-12-18: `confirmed(by:)` and `confirmedByYou` are gone with their keys, and
  `awaitingClient(_:)` joined `awaiting(_:)`; see that date at the end of this section),
  `reminder` "Reminder an hour before" and `rate` "Rate your session"; and `cancelled(by:for:)`, who called a
  session off as the side that reads it is told: "Cancelled by you" for the reader's own side, else "Cancelled
  by the coach" or "Cancelled by the client", the other side by its part and never by a name a verb would have
  to agree with, and for a side this build cannot name, or none, the status's own `statusCancelled`
  (`lily/Config/AppBranding+Session.swift:AppBranding.Coaches.SessionPage.cancelled(by:for:)`)) and
  `Coaches.NextSession` (`caption` "Your next session", over the card of the next confirmed session on My
  sessions and on Home; `lily/Config/AppBranding+Session.swift:AppBranding.Coaches.NextSession`).
  `lily/Config/AppBranding+CoachingToday.swift` extends `Coaches.Dashboard` with the pane as it reads
  top-down: `toAnswer` "To answer" with `nothingToAnswer` "Nothing to answer", `today`, which is `Chat.today`,
  with `noSessionsToday` "No sessions today", the three chips `hoursChip`, `offersChip` and `profileChip`, which
  are `Coaches.Hours.editTitle`, `Coaches.Offers.title` and the root's `profileTitle` and have no keys of their
  own, `yourWeek` "Your week", the caption over the week's numbers, the `%lld` plurals `sessions(_:)` "%lld
  sessions" and `newClients(_:)` "%lld new clients", the counted parts of the week's line, and `zoneNote(_:)`
  "Times are in your coach profile's time zone: %@", over the pane on a device whose clock is not the coach's
  (the booking screens' `Schedule.zoneNote(_:)` calls the device's zone "your time zone", so the pane names the
  profile's) (`lily/Config/AppBranding+CoachingToday.swift:AppBranding.Coaches.Dashboard.toAnswer`,
  `AppBranding.Coaches.Dashboard.zoneNote(_:)`). 48 new catalog keys, every one in all seven languages, two of
  them plurals; with the ten keys that left (the dashboard's eight and the chevron's two, above) the catalog
  stood at 1,157 keys before Phase 2 of that day. Since 2026-12-11 (Phase 2: a request that was sent, the
  invitation that goes with an approval, the chat's cards for what became of a session, the meeting point and
  a coach's page passed on) four more files, each a `nonisolated extension AppBranding.Coaches` that adds
  nested enums. `lily/Config/AppBranding+RequestSent.swift`: `Coaches.RequestSent`
  (`lily/Config/AppBranding+RequestSent.swift:AppBranding.Coaches.RequestSent`, the page a session request's
  sheet turns into once the request was sent, with "Say hello": `title` "Request sent"; `sayHello` "Say hello",
  the section's title; the three ready lines, sent to the coach as they stand, `firstSession` "It's my first
  session", `whatToBring` "What should I bring?" and `whereToMeet` "Where exactly do we meet?", which
  `HelloLine.text` hands out (`lily/Features/Coaches/Models/HelloLine.swift:HelloLine`); `writeTo(_:)` "Write to
  %@…", the field's placeholder, with the name the coach is called by; and `sent` "Sent", what VoiceOver says of
  a ready line that went out). `lily/Config/AppBranding+ApproveInvite.swift`: `Coaches.ApproveInvite`
  (`lily/Config/AppBranding+ApproveInvite.swift:AppBranding.Coaches.ApproveInvite`, the sheet a coach approves
  a request on: `title` "Approve and invite"; `fieldTitle(_:)` "Your invitation to %@", over the field, the
  person by their first name; `greeting(name:day:time:place:)` "Hi %@, see you on %@ at %@ at %@.", the line
  the field starts with, its four parts handed in already worded (`place` is optional since 2026-12-13: without
  a venue the line is "Hi %@, see you on %@ at %@."); `confirmationNote` "The confirmation in your
  chat carries the place, directions and the calendar.", under the field (`confirmationNote(hasVenue:)` since
  2026-12-13, which says "The confirmation in your chat carries the day and the time. Say here where you meet."
  for a session without a venue); the switch's two titles, `saveUsual`
  "Save as my usual text" and `removeUsual` "Remove my usual text", the second once the coach left nothing of
  the usual text they have stored; the two approvals, `send` "Approve and send" and `withoutMessage` "Approve
  without a message"; and the constant `lineBreak`, a line feed, between the generated line and the coach's
  usual text, not localized; `ApproveInvitation` reads the greeting and the line break,
  `lily/Features/Coaches/Models/ApproveInvitation.swift`). `lily/Config/AppBranding+BookingUpdates.swift`:
  `Coaches.BookingUpdate` (`lily/Config/AppBranding+BookingUpdates.swift:AppBranding.Coaches.BookingUpdate`,
  the chat rows that say what became of a session: `updated` "Session updated", the plain line of an update
  this build cannot name (`SystemRowContent.text(for:)`), which is drawn as no card; `youCancelled(offer:)`
  "You cancelled %@", the card's line for whoever called the session off, the other side reading the notice's
  `cancelled(by:offer:)`; and
  `calendar` "Calendar", the short title of the card's way into the calendar, read aloud as
  `SessionPage.addToCalendar`; the card's other captions and sentences are `Coaches.Notice`'s, above, and its
  way there is `SessionPage.directions`). `lily/Config/AppBranding+CoachContact.swift`: `Coaches.MeetingPoint`
  (`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.MeetingPoint`, where exactly a coach meets
  people at their place: the field on the coach's own screens, `title` "Meeting point", `placeholder`
  "Clubhouse door, court 3" and `footer` "It shows on your coach page and on every confirmed session.";
  `tooLong`, which is `Forms.tooLong(limit:)` over `AppConfig.Coaches.meetingPointLimit` and has no key of its
  own; and `spoken(_:)` "Meeting point: %@", what VoiceOver reads for the line under a place, whose glyph alone
  says what it is) and `Coaches.Share` (`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Share`,
  a coach's page passed on: `action`, which is `Chat.Attachments.share`, on the Coaching pane's chip, a coach
  page's bar and the sheet's own share; `title` "Share your coach page", the sheet's title and the row at the
  flow's end, with that
  row's `subtitle` "A link for your club, your clients, your bio"; `scanHint` "Scan the code to open your page
  in iskra.", under the QR code; `codeLabel` "QR code of your coach page", what VoiceOver says the code is; and
  `copy` and `copied`, which are `GroupChats.InviteLink.copy` and `copied` and have no keys of their own). Every
  string of the four files is in the catalog in all seven languages. Since 2026-12-12 (Phase 3: a session's new
  time and its notes) four more files and more copy in one that stood.
  `lily/Config/AppBranding+NewTime.swift`: `Coaches.NewTime`
  (`lily/Config/AppBranding+NewTime.swift:AppBranding.Coaches.NewTime`, the action on a session's page, the page
  where the start is picked, the card of a proposal that stands, and the two questions: `title` "New time", the
  action and the title of the page it opens; `current(_:)` "Now: %@", over the grid, the time the session has;
  `propose` "Propose this time", the pinned bar's button; the card's first line, `proposes(_:)`, which is
  `SessionProposals.proposes(_:)`, `youProposed` "You proposed a new time" and, for a reader whose side or the
  proposer's this build cannot name, `proposed` "A new time is proposed"; `instead(of:)`, which is
  `SessionProposals.insteadOf(_:)`; `waiting(for:)` "Waiting for %@", the proposer's line; `accept` and
  `decline`, which are `Inbox.accept` and `Inbox.decline` and have no keys of their own, and `withdraw`
  "Withdraw"; `declineTitle` "Decline the new time?" with `declineMessage(tellingTheCoach:)`, "The coach is
  told, and the session keeps its time." or "The person is told, and the session keeps its time.", the
  proposer named by their part; `withdrawTitle` "Withdraw the new time?" with `withdrawMessage` "The session
  keeps its time."; `takenFirst` "The new time was accepted before you withdrew it, so the session has
  moved.", the one line on a session's page after a withdrawal the other side's accept overtook; and `notNow`,
  which is `Coaches.Review.notNow`, the way out of either question).
  `lily/Config/AppBranding+SessionProposals.swift`: `Coaches.SessionProposals`
  (`lily/Config/AppBranding+SessionProposals.swift:AppBranding.Coaches.SessionProposals`, a new time as My
  sessions and the Coaching pane say it: `proposes(_:)` "%@ proposes a new time", the heading of a row under
  "To answer"; `insteadOf(_:)` "Instead of %@", under the proposed time, the time the session has now;
  `proposed(_:)` "New time proposed: %@", a card's line to the side that did not propose; and
  `waiting(_:for:as:)`, a card's line to the side that proposed, two role keys, "You proposed %@, waiting for
  %@ (the client)" for a coach and "... (the coach)" for the person who booked, each with the explicit English
  value "You proposed %1$@, waiting for %2$@": a language that does not decline a name says whose answer it is
  before it). `lily/Config/AppBranding+SessionNotes.swift`: `Coaches.Notes`
  (`lily/Config/AppBranding+SessionNotes.swift:AppBranding.Coaches.Notes`, a finished session's notes: `title`
  "Session notes", the section's caption on the session's page and the sheet's title; `homework` "Homework";
  `cardMark` "Notes", the mark of a finished session's card that has some; `invitation` "Write down what you
  worked on and what to practise. Your client reads it here.", to the coach of a finished session nothing is
  written about yet; `write` "Write notes"; `edit` and `save`, which are `Events.Edit.action` and
  `Events.Edit.save`; `edited`, the role key "edited (notes)" with the English value "edited"; the sheet's
  `summaryField` "What you worked on" and `homeworkField` "Homework, optional"; `remove` "Remove notes", under
  the fields of notes that exist and the word that confirms its question, `removeTitle` "Remove these notes?"
  and `removeMessage` "Your client will no longer see them."; and `stamp(_:isEdited:)`, the section's last
  line, the moment alone or the moment and `edited` joined by `Groups.caption(_:)`, with no key of its own).
  `lily/Config/AppBranding+CoachingRecent.swift` extends two enums that stood: `Coaches.Dashboard.recentSessions`
  "Recent sessions", the Coaching pane's last section, and `Coaches.ScheduleEditor.proposed` "Proposed time",
  what the coach's own grid calls the half hours a proposed time holds, in its legend and read aloud
  (`lily/Config/AppBranding+CoachingRecent.swift:AppBranding.Coaches.Dashboard.recentSessions`,
  `AppBranding.Coaches.ScheduleEditor.proposed`). And `lily/Config/AppBranding+BookingUpdates.swift` gained the
  chat cards' copy for the five new events, which the inbox's four new notices read too
  (`lily/Config/AppBranding+BookingUpdates.swift:AppBranding.Coaches.BookingUpdate`): the captions
  `timeProposedTitle` "New time proposed", `timeAcceptedTitle` "New time confirmed", `timeDeclinedTitle` "New
  time declined", `timeWithdrawnTitle` "New time withdrawn" and `notesTitle` "Session notes" (the key of
  `Notes.title`); `timeProposed(by:offer:)` "%@ proposes a new time for %@", to the side that answers, and
  `youProposedTime(offer:)` "You proposed a new time for %@", for whoever proposed;
  `timeAccepted(by:offer:)` "%@ accepts the new time for %@", the notice to the side that proposed;
  `keepsItsTime(offer:)` "%@ keeps its time", the card's line once the proposed time was declined or taken
  back, whoever reads it, and `keepsItsTime(offer:with:)` "%@ with %@ keeps its time", the notice to the side
  whose proposal was declined; `notesLeft(by:offer:)` "%@ leaves notes on %@", to the person who booked, and
  `youLeftNotes(offer:)` "You left notes on %@", for the coach who wrote them. The other side's sentences are
  worded so that no verb takes the person's gender, and neither the card nor the notice of the notes carries
  a word of them. 43 new catalog keys, 42 in these five files and the notifications' caption, each in all seven
  languages, none a plural, three of them role keys with an English value of their own; with the eight that
  `ErrorMessageMapper` added and the three that left (the caption above and the two of the reworded
  `.bookingNotActive`, [Errors](../Core/Errors/EGM.md)) the catalog went from 1,183 keys to 1,231). Since
  2026-12-12 (Phase 4: session packs) three more files, each one enum nested in `Coaches`.
  `lily/Config/AppBranding+CoachPacks.swift`: `Coaches.CoachPacks`
  (`lily/Config/AppBranding+CoachPacks.swift:AppBranding.Coaches.CoachPacks`), the coach's own side: an offer's
  packs in its editor (`title` "Packs", `caption`, `add` "Add pack", `remove` "Remove pack", `price` "Price for
  the pack", `limit`, the line once the list is full), how many a pack holds beside the stepper of its row
  (`sessions(_:)`, the Coaching pane's plural; until 2026-12-13 also `saving(_:)` "saves %@", a wording of
  the coach's own, removed with its key: what a pack saves is `PlayerPacks.saving(_:)` on both sides, below),
  a request's card under "To answer" (`asksForPack` "Asks for a pack",
  `declineTitle`, `declineMessage`), an approved pack under "Packs" (`left(_:of:)`, `close`, `closeTitle`,
  `closeMessage` as the coach reads it, `keepPack`; all but the message pass the player's side's words on) and
  `message(for: OfferPackDraft.Issue)`, an exhaustive switch over the draft's eight issues that names the range
  from `AppConfig.Coaches.packSessionsRange` and reuses the event form's two price lines.
  `lily/Config/AppBranding+PlayerPacks.swift`: `Coaches.PlayerPacks`
  (`lily/Config/AppBranding+PlayerPacks.swift:AppBranding.Coaches.PlayerPacks`), the side of the person who
  books, and what both sides say in the same words: a pack's row on a coach's page (`packOf(_:)` "Pack of
  %lld", `saving(_:)` "save %@", since 2026-12-13 what a pack saves after its price on either side's screens,
  read through `CoachOffer.savingNote(percent:)`; `getPack` "Get a pack"), a pack's terms wherever either
  side reads them (`sessionsFor(_:price:)` "%lld sessions for %@", read through `OfferPack.termsLine` since
  2026-12-13; the request sheet's own line until then), the request sheet (`savingLine(_:)`, `approval(_:)`, `payment` "You pay the coach directly. The app takes no payment.",
  `goesBack` "A session cancelled before its start goes back into the pack.", `submit` "Ask for this pack"),
  "My packs" on My sessions (`sectionTitle`, `left(_:of:)` "%lld of %@ left", the size handed over worded in
  the app's locale, `noneLeft`, the close's question `closeTitle`, `closeMessage`, `closePack`, `keepPack`, a
  request that waits, `waiting(for:)` and `withdraw`, which are the new time's words, `withdrawTitle`,
  `withdrawMessage`, `keepRequest`), a session booked from a pack (`fromYourPack(left:)` "From your pack ·
  %lld left", in the price's place on the request and under the chosen session on the schedule's bar;
  `paySingly` "Pay for this one instead") and a session taken from one, where its price would stand
  (`sessionLine(packOf:for:)`: "From your pack of %lld" to the person who booked it, "From a pack of %lld" to
  its coach). `lily/Config/AppBranding+PackUpdates.swift`: `Coaches.PackUpdate`
  (`lily/Config/AppBranding+PackUpdates.swift:AppBranding.Coaches.PackUpdate`), what a conversation and the
  inbox tell of a pack: the caption of each event's card and notice (`requestedTitle` "Pack requested",
  `approvedTitle` "Pack confirmed", `declinedTitle` "Pack declined", `withdrawnTitle` "Request withdrawn",
  `closedTitle` "Pack closed", and `updated` "Pack updated", the line of an update this build cannot name);
  since 2026-12-13 the four sentences a notice says under its caption, to the side that did not act:
  `requested(by:offer:)` "%@ asks for the %@ pack", `approved(by:offer:)` "%@ confirms the %@ pack",
  `declined(by:offer:)` "%@ declines the %@ pack" and `closed(by:offer:)` "%@ closes the %@ pack", the
  offer's name before the word "pack" as a session's notice names its offer, and worded so that no verb takes
  the person's gender (until 2026-12-13 five pairs, each event as whoever acted read it and as the other side
  did: `requested(by:offer:)` "%@ asks for a pack of %@" and `youRequested(offer:)`, `approved`, `declined`,
  `withdrawn`, `closed` and their `you…` twins; the conversation's card says no sentence since, so the five
  `you…` lines and `withdrawn(by:offer:)` are gone, a withdrawal having no notice);
  `open(_: CoachesSegment)`, what VoiceOver says a tap opens (Coaching's existing words, or `openMySessions`
  "Open my sessions"; never Find). Removed 2026-12-13: `terms(sessions:price:) -> String?`, the pack's size
  and whole price joined as a caption, in whose place a row and a notice read
  `OfferPack.termsLine(sessions:price:)` (`lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine(sessions:price:)`).
  Read by the models that word a pack
  (`lily/Features/Coaches/Models/PackFacts.swift`, `MyPackListing.swift`, `CoachingPacks.swift`,
  `CoachOfferPackSummary.swift`, `lily/Features/Chat/Models/PackEvent.swift`,
  `lily/Features/Inbox/Models/PackNoticePayload.swift`) and by the pack views of Coaches and Chat. With these
  and the pack errors' copy ([Errors](../Core/Errors/EGM.md)) the catalog went from 1,231 keys to
  1,298 (68 in, 1 out, each new key in all seven languages; counted from `lily/Localizable.xcstrings` on
  2026-12-12), and with the one look of 2026-12-13 to 1,291 (four in, the notice's four sentences; eleven
  out, the ten sentences of the conversation's card and "saves %@"; counted the same way on 2026-12-13),
  `Tournaments` (+ `Create`, `Schedule`, `Match`,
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
  `atLeastJoined(_:)` ("%lld+ joined", an attendee floor in words; `atLeastGoing`, "%lld+ going", until
  2026-12-26; the sheet's chip says the number alone) and
  `lineLabel` ("Filtered by", what VoiceOver reads before the criteria; renamed `sectionHeading` 2026-12-13,
  when it became the section's visible heading too), the words `EventFilterLine` and
  `FilterLineBar` (`ActiveFilterSection` since 2026-12-13) add to the filter sheet's own
  (`lily/Config/AppBranding+FilterLine.swift:AppBranding.Events.Filter.anywhere`,
  `AppBranding.Events.Filter.atLeastJoined(_:)`, `AppBranding.Events.Filter.lineLabel`). Two pieces of the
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
  the account): two keys replaced, the count unchanged, Laurel's page carrying the same sentences. Since
  2026-12-22 the policy names photos, with Laurel's page changed in the same round: the `storage` section has a
  ninth paragraph, the private `photos` with the lead "Photos." after `creations` (a profile photo and a coach's
  photos are stored so that others can see them; the app makes a photo smaller before sending it and what it
  sends carries no location or camera details; photos are shown wherever the name is, also to people who are not
  signed in, and anyone who has a photo's address can open it; a removed photo is deleted from storage while a
  copy can stay in the delivery network for up to an hour and longer on devices that have seen it; all go with
  the account), and the `residency` paragraph names two things that leave the EU where it named one exception:
  Apple's push delivery, as before, and photo delivery through Amazon CloudFront, which keeps temporary copies on
  its servers, some of them outside the EU. The "Moderation." paragraph says what a report keeps: "a copy of a
  reported message or review so it can be judged even after a deletion" where it said "a copy of the reported
  content" (a report of a photo, a group or a tournament keeps no copy). 33 keys: two added and two replaced,
  the residency paragraph's and the Moderation paragraph's; seven sections, 17
  paragraphs, nine leads [`lily/Config/AppBranding+PrivacyDetails.swift:AppBranding.Privacy.storage`,
  `lily/Config/AppBranding+Privacy.swift:AppBranding.Privacy.residency`].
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
  `pressedTextButton 0.6` in `+Layout.swift`, ...), `Aurora` (`landingIntensity 0.85`, `contentIntensity 0.55` (until 2026-12-22: stronger since, for the content
  layout's one glow from the top, and tuned by eye with the new `massFull`, the opacity of the mass right beside
  that glow's core, and `contentSwing`, the part of the ripple and of the breath the glow behind content takes,
  under one since text stands on it; read the three from the source), `frameInterval 1/30`,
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
  correction 2026-11-08; since 2026-12-22 how far the corner button backs out of where the bar stands a custom
  view of its size, so that the circle inside the button's hit area takes the hidden capsule's own leading edge:
  measured, not derived, re-measured once the circle could hold a photo and again once the button had a finger's
  worth of hit area, and still tuned by eye: read the number from the source), all in
  `lily/Config/DesignTokens+Shell.swift`.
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
  (the group type page's "Any type" card; slice 3, 2026-11-11; in `DesignTokens+TypeBubbles.swift` since
  2026-12-13, the "any" bubble of every type picker), and, with the third design round (2026-11-11),
  `Layout.wizardTypeColumns` 2 with `Layout.wizardTypeCardHeight` 44 (the type grid's compact cards; both removed
  2026-12-13 with the cards) and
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
  the picker's list fades out); the picker's bubbles (2026-12-02; the six tokens moved to `DesignTokens+TypeBubbles.swift` on 2026-12-13 as
  `typeBubbleDiameter`, `typeBubbleGlyphSize`, `typeBubbleLabelInset`, `typeBubbleMinimumColumns`,
  `typeBubbleSelectedScale` and `typeBubbleLabelMinimumScale`, with the same values): `Layout.interestBubbleDiameter` 80 (the diameter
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
  "figure.2"` (a coach and a player, since 2026-12-11; `"stopwatch"` before; the Coaches tab, and the mark of
  whatever leads into coaching: Find's card and row, the profile's row, the flow's end, a booking notice in the
  inbox and the request card in a conversation), a rating's stars `Symbols.star =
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
  the fade; removed 2026-12-13 with the foot: the weeks end in `BottomEdgeFade` above the bar, and the token in
  its place is `weekPageRestTolerance` 1, how far from a week's page the pager of weeks may rest and still
  count as standing on it) and `requestNoteLines` (a `ClosedRange<Int>`, the lines a request's note may
  grow to before it scrolls). In `Opacity`: `slotTakenFill` and `slotTakenLabel` (a taken start's ground and its
  time, both well under a free one's) and `slotClosedDot` (the dot that marks a closed cell; `Layout` holds the
  dot's size under the same name). The foot of the schedule's bar has no opacity token: it is plain black
  (`lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.foot` (gone by 2026-12-15); the foot is gone since
  2026-12-13). The row height, the axis width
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
- The ways into coaching, a session's page and the Coaching pane's day (2026-12-11, three files of their own,
  all made of `nonisolated extension`s of the nested enums). `lily/Config/DesignTokens+CoachDoors.swift`:
  `Symbols.coachApproves = "checkmark.circle"` (the coach's yes to a request, on the flow's page that says how
  coaching works; `CoachIntroStatement.symbolName`) and `Layout.coachDoneGlyph` 54 (the coaches mark over the
  page that says the caller is a coach now, `CoachWizardEndPage`)
  (`lily/Config/DesignTokens+CoachDoors.swift:DesignTokens.Symbols.coachApproves`,
  `DesignTokens.Layout.coachDoneGlyph`). `lily/Config/DesignTokens+Session.swift`: `Symbols.stepDone =
  "circle.fill"` and `stepAhead = "circle"` (a line of a session's "Where it stands": one that has happened,
  one still ahead; `SessionPageTimeline`); `Layout.sessionActionsPerRow = 2` (an `Int`: how many actions of a
  session's page stand side by side, one at the accessibility type sizes by the view's own rule,
  `SessionPageActions`) and `Layout.nextSessionRim` 1 with `Opacity.nextSessionRim` 0.55 (the accent hairline
  round the card of the next session, its width and its strength: a mark the accent may colour, quieter than a
  fill; `Layout` and `Opacity` hold the two under the same name; `NextSessionCard`)
  (`lily/Config/DesignTokens+Session.swift:DesignTokens.Symbols`, `DesignTokens.Layout`, `DesignTokens.Opacity`).
  `lily/Config/DesignTokens+CoachingToday.swift`, for the Coaching pane's line of today's hours
  (`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodayLine`): `Symbols.todayMark = "circle.fill"`
  (a session's mark on the line, a glyph, so it sits on the text's baseline and grows with the type);
  `Layout.todayMarkColumn` 12 (the column the marks share at the default type size, scaled with the type by its
  reader) and `todayRuleWidth` 2 (the rule down its middle); `Opacity.endedSession` 0.5 (a session of today that
  is over: plainly quieter than the ones to come, still readable) and `todayRule` 0.14 (the rule behind the
  marks: a line, not a border)
  (`lily/Config/DesignTokens+CoachingToday.swift:DesignTokens.Symbols`, `DesignTokens.Layout`,
  `DesignTokens.Opacity`).
- A request that was sent, the invitation, a booking's card in a conversation, the meeting point and a QR code
  (2026-12-11, Phase 2, four files of their own, all made of `nonisolated extension`s of the nested enums).
  `lily/Config/DesignTokens+RequestSent.swift`: `Symbols.requestSent = "checkmark.circle.fill"` (over the title
  of a request that was sent) with `Layout.requestSentGlyph` 46 (that mark's size; `RequestSentPage`),
  `Layout.helloFieldLines = 1...3` (a `ClosedRange<Int>`: how far the "Say hello" field grows before its text
  scrolls) and `Opacity.helloLineOff` 0.5 (a ready line of "Say hello" that takes no tap right now, while a
  message is on its way or the backend's pause runs: plainly off, still readable; both `SayHelloSection`)
  (`lily/Config/DesignTokens+RequestSent.swift:DesignTokens.Symbols.requestSent`,
  `DesignTokens.Layout.requestSentGlyph`, `DesignTokens.Layout.helloFieldLines`,
  `DesignTokens.Opacity.helloLineOff`). `lily/Config/DesignTokens+ApproveInvite.swift`:
  `Layout.approveInviteLines = 4...10` (a `ClosedRange<Int>`: the invitation's field, room for the generated
  line and a usual text of a few lines, growing with more; `ApproveInviteSheet`)
  (`lily/Config/DesignTokens+ApproveInvite.swift:DesignTokens.Layout.approveInviteLines`).
  `lily/Config/DesignTokens+BookingUpdates.swift`: `Layout.bookingCardInset`, a `CGFloat` equal to `Spacing.lg`
  (16: the padding a booking's card in a conversation takes from `inboxCard()`; the card's controls stand that
  far inside its edges, over the room the card's lines keep for them; `BookingCardSurface`)
  (`lily/Config/DesignTokens+BookingUpdates.swift:DesignTokens.Layout.bookingCardInset`).
  `lily/Config/DesignTokens+CoachContact.swift`: `Symbols.meetingPoint = "signpost.right"` (where exactly a
  coach meets people at their place, under the place's own pin; `MeetingPointLine`), `Layout.qrCodeSide` 220
  and `qrCodeMargin` 16 (a QR code at its largest, and the light margin its tile keeps around it, since a
  scanner needs quiet room around the code; `QRCodeView`, `lily/Core/UI/Components/QRCodeView.swift`)
  (`lily/Config/DesignTokens+CoachContact.swift:DesignTokens.Symbols.meetingPoint`,
  `DesignTokens.Layout.qrCodeSide`, `DesignTokens.Layout.qrCodeMargin`). All four files import SwiftUI.
- A session's new time and its notes (2026-12-12, Phase 3, three files of their own, all made of `nonisolated
  extension`s of the nested enums). `lily/Config/DesignTokens+NewTime.swift`: `Symbols.newTime =
  "calendar.badge.clock"`, the one glyph of another time for a session: the action on its page, the mark of a
  proposal that waits for an answer on the page's card and in the lists (`SessionProposalMark`, in the
  accent), and the mark of a proposed half hour on the coach's own grid (`SessionPageActions`,
  `SessionProposalViews`, `CoachWeekGridView`)
  (`lily/Config/DesignTokens+NewTime.swift:DesignTokens.Symbols.newTime`).
  `lily/Config/DesignTokens+SessionNotes.swift`: `Symbols.sessionNotes = "note.text"` (the mark of a session's
  notes beside a card's "Notes", on Today's line and beside "Write notes" under "Recent sessions"),
  `Symbols.homework = "checklist"` (beside "Homework" on a session's page) and `Symbols.writeNotes =
  "square.and.pencil"` (on the coach's way to the first write), with `Layout.notesSummaryLines = 4...12` and
  `Layout.notesHomeworkLines = 2...8` (two `ClosedRange<Int>`: the sheet's field for what was worked on, room
  for a short paragraph, and its field for the homework, room for a line or two, each growing with more;
  `SessionNotesSheet`) (`lily/Config/DesignTokens+SessionNotes.swift:DesignTokens.Symbols.sessionNotes`,
  `DesignTokens.Symbols.homework`, `DesignTokens.Symbols.writeNotes`, `DesignTokens.Layout.notesSummaryLines`,
  `DesignTokens.Layout.notesHomeworkLines`). `lily/Config/DesignTokens+SessionProposals.swift`:
  `Layout.slotProposedDash: [CGFloat] = [4, 3]`, the outline of a half hour a proposed time holds on the
  coach's own grid: dashes, since nothing is agreed there yet (`CoachWeekGridView`)
  (`lily/Config/DesignTokens+SessionProposals.swift:DesignTokens.Layout.slotProposedDash`). All three files
  import SwiftUI.
- Session packs (2026-12-12, Phase 4, one file of two `nonisolated extension`s, importing SwiftUI).
  `lily/Config/DesignTokens+PlayerPacks.swift`: `Symbols.playerPack = "rectangle.stack"`, a pack of sessions as
  the person who books sees one: its rows on a coach's page, its lines on the request and on the page a pack
  request turns into (`CoachOfferPackRows`, `CoachRequestSheet`, `PackRequestSheet`, `PackRequestSentPage`);
  since 2026-12-13 the mark of a pack wherever either side reads of one: beside a pack's terms and what it
  has left on both sides' cards (`PackFactLines`, so on the Coaching pane's cards too), on a conversation's
  card (`PackUpdateCard`) and on a notice (`PackNoticeCard`); until then the coach's request card, the
  conversation's card and the notice set the terms beside `Symbols.price`, and the coach's card of an
  approved pack set its count beside the meter with no mark;
  and `Layout.packMeterWidth: CGFloat = 72`, the meter of what a pack has left, beside its count on the pack's
  card (`PackLeftMeter`) (`lily/Config/DesignTokens+PlayerPacks.swift:DesignTokens.Symbols.playerPack`,
  `DesignTokens.Layout.packMeterWidth`). The coach's side and the conversation's card added no token of
  their own.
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
  and its Reset `filter-line-reset` (`filterLineReset`) (renamed 2026-12-13 with the section that took the
  line's place: `active-filter` (`activeFilter`), `active-filter-open` (`activeFilterOpen`, the words, a button
  that opens the filter) and `active-filter-reset` (`activeFilterReset`)), and `loading-space` (`loadingSpace`: the invisible
  stand-in where content is still on its way, `LoadingSpace`)
  (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers.activeFilter`,
  `AccessibilityIdentifiers.activeFilterOpen`, `AccessibilityIdentifiers.activeFilterReset`,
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
  replacing the 2026-11-27 redesign's `people-hosting-row` / `people-going-row` pair; since 2026-12-22
  `profile-more` and `profile-report-photo`, the menu in the bar of another person's profile and its "Report
  photo"),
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
  `coaches-filter`; `coach-become`, the way into coaching on Find: the row under the list and, since
  2026-12-11, the start button of the card that stands first until it is put away; the filter sheet's `coach-filter-sport-any` (its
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
  the session's own page since 2026-12-11, the coach's page before), `sessionCancel(_ id:)` (`session-cancel-<id>`) and `sessionRate(_ id:)` (`session-rate-<id>`);
  slice Y4's 33 literals: becoming a coach, `coach-wizard-submit` (the final step's button; Next, Cancel, the
  step container and the kind in the bar keep the creation wizard's `create-next`, `create-cancel`,
  `create-step` and `create-kind`), the about fields `coach-headline` and `coach-about`, the place fields
  `coach-place-name`, `coach-place-detail` (removed 2026-12-13) and `coach-place-map`; the offers list's `coach-offer-add` and the
  offer editor's `coach-offer-name`, `coach-offer-length`, `coach-offer-length-value`, `coach-offer-price`,
  `coach-offer-price-currency`, `coach-offer-save` and `coach-offer-delete`; general availability's
  `coach-rules` and `coach-rule-add` and the rule editor's `coach-rule-from`, `coach-rule-to`, `coach-rule-save`
  and `coach-rule-delete`; the Coaching pane's `coaching-requests`, `coaching-no-requests`,
  `coaching-this-week`, `coaching-later`, `coaching-stats` and the three link rows `coaching-schedule`,
  `coaching-offers` and `coaching-profile` (since 2026-12-11 `coaching-requests` is the "To answer" section,
  `coaching-no-requests` its one quiet line, `coaching-stats` the week's card, and the three are the chips that
  took the rows' place; the literals are unchanged); the coach's schedule page's `coach-hours-grid` and `coach-day-reset`
  (the reset in a changed day's menu); the coach profile page's `coach-profile-listed`,
  `coach-profile-view-page` and `coach-profile-save`; and its twelve builders: `coachOfferRow(_ id:)`
  (`coach-offer-row-<id>`, one row per offer in the coach's own list), `coachRuleRow(_ index: Int)`
  (`coach-rule-row-<index>`, a rule by its place in the list), `coachRuleDay(_ day: Int)`
  (`coach-rule-day-<ISO number>`, a weekday chip in a rule's editor), for one request on the Coaching pane
  `coachingRequest(_ id:)` (`coaching-request-<id>`, the card), `coachingPerson(_ id:)`
  (`coaching-person-<id>`; removed 2026-12-13, when the person's header became part of the card's one tap
  target), `coachingApprove(_ id:)`, `coachingDecline(_ id:)` and `coachingChat(_ id:)`, for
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
  (`lily/Config/AccessibilityIdentifiers+Coaches.swift:AccessibilityIdentifiers.coachName`)),
  +CoachDoors (2026-12-11, `lily/Config/AccessibilityIdentifiers+CoachDoors.swift`, 13 literals: the ways into
  coaching, `coach-become-card` (`coachDoorCard`, the card that stands first on Find, a container element; its
  start button keeps `coach-become`, above) with its "Not now" `coach-become-not-now` (`coachDoorNotNow`), and
  `profile-coaching` (`profileCoaching`, the profile's row: "Coach on iskra" for someone who is no coach, "My
  coaching" for a coach); the become-a-coach flow's first page `coach-wizard-intro` (`coachWizardIntro`, the
  four statements' container), its last look's `coach-preview-card` (the coach as Find's card draws them),
  `coach-preview-hours` (the general hours' card) and the ways back `coach-preview-edit-profile`,
  `coach-preview-edit-offers` and `coach-preview-edit-hours`; and the page that stands once the coach is stored,
  `coach-wizard-done` (`coachWizardDone`, the page, a container element) with its rows `coach-done-block-days`
  and `coach-done-notifications` and its button `coach-done-open`
  (`lily/Config/AccessibilityIdentifiers+CoachDoors.swift:AccessibilityIdentifiers.coachDoorCard`,
  `AccessibilityIdentifiers.profileCoaching`, `AccessibilityIdentifiers.coachWizardIntro`,
  `AccessibilityIdentifiers.coachPreviewCard`, `AccessibilityIdentifiers.coachWizardDone`)),
  +Session (2026-12-11, `lily/Config/AccessibilityIdentifiers+Session.swift`, 13 literals and three builders: a
  session's own page, `session-page-status` (how the booking stands, the chip beside the other person),
  `session-page-person` (the other person's line, which opens their page), `session-page-map`,
  `session-page-timeline` ("Where it stands", a container element), `session-page-rate` (the way to the review
  at its end), `session-page-note` (the booker's note), and the writes, `session-page-approve` and
  `session-page-decline` (the coach's two answers) and `session-page-cancel` (the cancel at the foot); the card
  of the next confirmed session, on My sessions and on Home, `next-session` (`nextSession`, the card, a
  container element), `next-session-open` (the part that opens the session) and its two buttons
  `next-session-message` and `next-session-directions`; and the builders `sessionPageAction(_ action:
  SessionAction)` (`session-action-<raw value>`, one button per action of the page's grid:
  `session-action-message`, `-directions`, `-calendar`), `sessionPageStep(_ kind: SessionStep.Kind)` (one line
  per step of "Where it stands", by what it says: `session-step-requested`, `-waiting`, `-confirmed`,
  `-reminder` and `-ended`, the last for every ending; the switch answers `session-step-review` too, for
  exhaustiveness, the review's step being drawn as the button `session-page-rate`) and `sessionMessage(_ id:)`
  (`session-message-<id>`, the circle on a card of My sessions that opens the conversation with the coach)
  (`lily/Config/AccessibilityIdentifiers+Session.swift:AccessibilityIdentifiers.sessionPageStatus`,
  `AccessibilityIdentifiers.sessionPageAction(_:)`, `AccessibilityIdentifiers.sessionPageStep(_:)`,
  `AccessibilityIdentifiers.sessionMessage(_:)`, `AccessibilityIdentifiers.nextSession`)) and
  +CoachingToday (2026-12-11, `lily/Config/AccessibilityIdentifiers+CoachingToday.swift`, five literals and two
  builders, the Coaching pane as it reads top-down: `coaching-requests-count` (`coachingRequestsCount`, the
  number beside "To answer"), `coaching-today` (today's section, a container element) with
  `coaching-no-sessions-today` (the line that stands there on a day without a session), `coaching-week-line`
  (the bold line of the week's card: sessions, new clients, rating) and `coaching-zone-note` (the line that
  names the coach's clock, on a device whose own shows another time); and the builders `coachingTodayRow(_
  id:)` (`coaching-today-<id>`, one confirmed session on today's line) and `coachingOpen(_ id:)`
  (`coaching-open-<id>`, the part of a request's or a confirmed session's card that opens the session's page)
  (`lily/Config/AccessibilityIdentifiers+CoachingToday.swift:AccessibilityIdentifiers.coachingToday`,
  `AccessibilityIdentifiers.coachingTodayRow(_:)`, `AccessibilityIdentifiers.coachingOpen(_:)`)), and four
  more files of 2026-12-11 (Phase 2):
  +RequestSent (`lily/Config/AccessibilityIdentifiers+RequestSent.swift`, seven literals and one builder: the
  page a session request's sheet turns into once the request was sent, `request-sent` (`requestSent`, the
  page), `request-sent-summary` (its card of the session), `request-sent-status` (how the booking stands, on
  that card) and `request-sent-done` (Done); "Say hello", `say-hello` (the section), `say-hello-field` and
  `say-hello-send` (its field and the send control beside it); and the builder `sayHelloLine(_ line:
  HelloLine)` (`say-hello-line-<raw value>`, one chip per ready line: `say-hello-line-first-session`,
  `-what-to-bring`, `-where-to-meet`)
  (`lily/Config/AccessibilityIdentifiers+RequestSent.swift:AccessibilityIdentifiers.requestSent`,
  `AccessibilityIdentifiers.sayHello`, `AccessibilityIdentifiers.sayHelloLine(_:)`)),
  +ApproveInvite (`lily/Config/AccessibilityIdentifiers+ApproveInvite.swift`, five literals: the sheet a coach
  approves a request on, `approve-invite-summary` (who asks for what and when), `approve-invite-text` (the
  invitation's field), `approve-invite-save-usual` (the switch that keeps it as the usual text) and the two
  approvals, `approve-invite-send` and `approve-invite-without-message`
  (`lily/Config/AccessibilityIdentifiers+ApproveInvite.swift:AccessibilityIdentifiers.approveInviteSummary`,
  `AccessibilityIdentifiers.approveInviteText`, `AccessibilityIdentifiers.approveInviteSend`)),
  +BookingUpdates (`lily/Config/AccessibilityIdentifiers+BookingUpdates.swift`, three builders, each over a
  message's id: `bookingUpdateCard(_ messageID:)` (`booking-update-<message id>`, the card of a session's
  update in a conversation) and the two controls of a confirmed one, `bookingUpdateDirections(_ messageID:)`
  (`booking-directions-<message id>`) and `bookingUpdateCalendar(_ messageID:)` (`booking-calendar-<message
  id>`); neither control's identifier begins as the card's does, so a query for the cards finds the cards alone
  (`lily/Config/AccessibilityIdentifiers+BookingUpdates.swift:AccessibilityIdentifiers.bookingUpdateCard(_:)`,
  `AccessibilityIdentifiers.bookingUpdateDirections(_:)`, `AccessibilityIdentifiers.bookingUpdateCalendar(_:)`;
  read by `lily/Features/Chat/Views/BookingUpdateCard.swift`)) and
  +CoachContact (`lily/Config/AccessibilityIdentifiers+CoachContact.swift`, twelve literals: the meeting point,
  `coach-meeting-point` (`coachMeetingPoint`, its field on the coach's own screens, the flow's place page and
  the coach profile page), `coach-page-meeting-point` (its line under the place on a coach's page, and on the
  flow's last look, which draws the same card) and `session-page-meeting-point` (its line on a session's
  page), with `coach-preview-place` (the place as the flow's last look draws it, a container element); the ways
  to pass a coach's page on, `coaching-share` (the Coaching pane's chip), `coach-done-share` (the row at the
  flow's end) and `coach-page-share` (the action in a coach page's bar); and the share sheet,
  `coach-share-code` (the QR code), `coach-share-link` (the link in full), `coach-share-send` (the system's
  share), `coach-share-copy` and `coach-share-done`
  (`lily/Config/AccessibilityIdentifiers+CoachContact.swift:AccessibilityIdentifiers.coachMeetingPoint`,
  `AccessibilityIdentifiers.coachPageMeetingPoint`, `AccessibilityIdentifiers.coachPageShare`,
  `AccessibilityIdentifiers.coachShareCode`)).
- A session's new time and its notes (2026-12-12, Phase 3), four more files, each one `nonisolated extension`:
  +NewTime (`lily/Config/AccessibilityIdentifiers+NewTime.swift`, twelve literals: the page where the new
  start is picked, `new-time-current` (the session with the time it has now, over the grid),
  `new-time-selection` and `new-time-propose` (the pinned bar's chosen session and its button), the week's
  header and the grid's cells carrying the identifiers they have on the schedule behind "Book a session"
  (`coachWeekNext`, `coachSlot(day:time:isFree:)`); and the card of a proposed time on a session's page,
  `session-proposal` (the card), `session-proposal-title` (who proposes), `session-proposal-time` (the
  proposed time), `session-proposal-instead` (the time it would replace), `session-proposal-waiting` (whose
  answer the proposer waits for), the three answers `session-proposal-accept`, `-decline` and `-withdraw`, and
  `session-proposal-taken-first`, the line in the card's place once the other side took the caller's proposed
  time before its withdrawal
  (`lily/Config/AccessibilityIdentifiers+NewTime.swift:AccessibilityIdentifiers.newTimeCurrent`,
  `AccessibilityIdentifiers.newTimePropose`, `AccessibilityIdentifiers.sessionProposal`,
  `AccessibilityIdentifiers.sessionProposalTakenFirst`)),
  +SessionNotes (`lily/Config/AccessibilityIdentifiers+SessionNotes.swift`, eleven literals: the section on
  the session's page, `session-notes`, with `session-notes-summary` (what was worked on),
  `session-notes-homework`, `session-notes-stamp` (when the notes were written) and the coach's two ways to
  the sheet, `session-notes-write` (the first write) and `session-notes-edit`; and the sheet, its two fields
  `session-notes-summary-field` and `session-notes-homework-field`, `session-notes-save`,
  `session-notes-cancel` and, under the fields of notes that exist, `session-notes-remove`
  (`lily/Config/AccessibilityIdentifiers+SessionNotes.swift:AccessibilityIdentifiers.sessionNotes`,
  `AccessibilityIdentifiers.sessionNotesWrite`, `AccessibilityIdentifiers.sessionNotesRemove`)),
  +SessionProposals (`lily/Config/AccessibilityIdentifiers+SessionProposals.swift`, two literals and two
  builders: My sessions' first section while a coach's new time waits for the caller's answer,
  `sessions-to-answer`, and the number beside its heading, `sessions-to-answer-count`;
  `proposalToAnswer(_ id:)` (`proposal-answer-<booking id>`, one new time to answer, on either pane: the row
  that leads to the session's page) and `sessionNotesMark(_ id:)` (`session-card-notes-<booking id>`, the mark
  on a finished session's card that its coach wrote notes on it)
  (`lily/Config/AccessibilityIdentifiers+SessionProposals.swift:AccessibilityIdentifiers.sessionsToAnswer`,
  `AccessibilityIdentifiers.proposalToAnswer(_:)`, `AccessibilityIdentifiers.sessionNotesMark(_:)`)) and
  +CoachingRecent (`lily/Config/AccessibilityIdentifiers+CoachingRecent.swift`, three literals and one
  builder: "Recent sessions" on the Coaching pane, `coaching-recent` (the section), `coaching-recent-more` and
  `coaching-recent-less` (what folds it), and `coachingRecentRow(_ id:)` (`coaching-recent-row-<booking id>`,
  one finished session there: the row that leads to its page)
  (`lily/Config/AccessibilityIdentifiers+CoachingRecent.swift:AccessibilityIdentifiers.coachingRecent`,
  `AccessibilityIdentifiers.coachingRecentRow(_:)`)). The same day `coachHours(_:day:time:)` gained a fifth
  state its callers name, `proposed` (`coach-hours-proposed-<column>-<digits>`, a half hour a proposed time
  holds); the builder itself did not change
  (`lily/Config/AccessibilityIdentifiers+Coaches.swift:AccessibilityIdentifiers.coachHours(_:day:time:)`).
- Session packs (2026-12-12, Phase 4), three more files, each one `nonisolated extension`.
  `lily/Config/AccessibilityIdentifiers+CoachPacks.swift`, the coach's side: the "Packs" part of an offer's
  editor (`coachOfferPacks` = `coach-offer-packs`, `coachOfferPackAdd` = `coach-offer-pack-add`,
  `coachOfferPacksNote` = `coach-offer-packs-note`, what stands under the rows about the list itself), the
  parts of one pack's row by the row's number in the draft (`coachOfferPackSessions(_:)`,
  `coachOfferPackPrice(_:)`, `coachOfferPackCurrency(_:)`, `coachOfferPackRemove(_:)` and
  `coachOfferPackLine(_:)`: `coach-offer-pack-sessions-<row>`, `-price-<row>`, `-currency-<row>`,
  `-remove-<row>`, `-line-<row>`, the last the line under a row, what the pack comes to or what keeps it from
  being saved), a request for a pack under "To answer" by the pack's id (`coachingPackRequest(_:)` =
  `coaching-pack-request-<id>`, `coachingPackPerson(_:)`, `coachingPackApprove(_:)`, `coachingPackDecline(_:)`:
  `coaching-pack-person-<id>`, `-approve-<id>`, `-decline-<id>`; since 2026-12-13 `coachingPackChat(_:)` =
  `coaching-pack-chat-<id>`, the chat circle of a request's card, the conversation with whoever asks,
  `lily/Config/AccessibilityIdentifiers+CoachPacks.swift:AccessibilityIdentifiers.coachingPackChat(_:)`) and
  the Coaching pane's section of the packs
  clients hold (`coachingPacks` = `coaching-packs`; `coachingPack(_:)` = `coaching-pack-<id>`,
  `coachingPackLeft(_:)` = `coaching-pack-left-<id>`, `coachingPackClose(_:)` = `coaching-pack-close-<id>`)
  (`lily/Config/AccessibilityIdentifiers+CoachPacks.swift:AccessibilityIdentifiers.coachOfferPacks`,
  `AccessibilityIdentifiers.coachingPacks`, `AccessibilityIdentifiers.coachingPackRequest(_:)`,
  `AccessibilityIdentifiers.coachingPack(_:)`). `lily/Config/AccessibilityIdentifiers+PlayerPacks.swift`, the
  booking side: "Get a pack" (`packRequestSummary` = `pack-request-summary`, `packRequestTerms` =
  `pack-request-terms`, `packRequestSubmit` = `pack-request-submit`) and the page it turns into
  (`packRequestSent` = `pack-request-sent`, `packRequestSentSummary`, `packRequestSentStatus`), "My packs"
  (`myPacks` = `my-packs`; a pack's card `myPack(_:)` = `my-pack-<id>`, its lines read as one
  `myPackLines(_:)` = `my-pack-lines-<id>`, and what the card offers, `myPackBook(_:)`, `myPackClose(_:)`,
  `myPackWithdraw(_:)`: `my-pack-book-<id>`, `-close-<id>`, `-withdraw-<id>`), a session booked from a pack
  on the request (`coachRequestPack` = `coach-request-pack`, the line in the price's place, and
  `coachRequestPaySingly` = `coach-request-pay-singly`, the switch back to the price), and one row per pack of
  an offer on a coach's page (`coachPagePack(offerID:sessions:)` = `coach-page-pack-<offer id>-<sessions>`)
  (`lily/Config/AccessibilityIdentifiers+PlayerPacks.swift:AccessibilityIdentifiers.myPacks`,
  `AccessibilityIdentifiers.myPack(_:)`, `AccessibilityIdentifiers.coachPagePack(offerID:sessions:)`,
  `AccessibilityIdentifiers.coachRequestPack`). `lily/Config/AccessibilityIdentifiers+PackUpdates.swift`: one
  builder, `packUpdateCard(_:)` = `pack-update-<message id>`, the card that says what became of a pack in a
  conversation (`lily/Config/AccessibilityIdentifiers+PackUpdates.swift:AccessibilityIdentifiers.packUpdateCard(_:)`).
  The inbox's pack rows have no identifier of their own here.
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
- **2026-12-13, the owner's corrections after the coaches round on a phone** (amended 2026-12-14 in four
  points, each under that date at the end of this section: `Place.agreedWithCoach` is gone, the bubble label's
  least scale is 0.6, and the card and filter tokens grew) (the why in
  `docs/notes/design-and-ui.md`, `events.md`, `groups.md`, `profile-and-feedback.md`, `shell-and-navigation.md`
  and `coaches.md`, same date). Ten new files and what changed in the old ones:
  - `AppConfig.AssociatedLinks` [`lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks`]: `host =
    "iskra.red"` (the host of every link the app writes: the site's, where a link that did not open the app
    lands on a page; never the API's base URL), `formerHost = "api.iskra.red"` (the app writes none there and
    opens each one), `acceptedHosts = [host, formerHost]` (the hosts a link is honoured on, the associated
    domains of the entitlement: `applinks:iskra.red` and `applinks:api.iskra.red` in `lily.entitlements`);
    `scheme` and `copiedDuration` as before. `AppConfig.InviteLinks` and `LaunchArguments.openURL` are
    unchanged but for their comments: an invite link is opened on every accepted host, and `-open-url` takes a
    link of either [`lily/Config/AppConfig+GroupChats.swift:AppConfig.InviteLinks`, `AppConfig.LaunchArguments.openURL`].
    `AppConfig.API.productionBaseURL` does not move.
  - `AppConfig.Coaches.areaDecimals = 2` (the decimals of a degree a coach's spot is kept to while they name
    no venue: the centre of an area about a kilometre coarse; a venue's own spot is kept as it came) and
    `areaDistanceStepMeters = 1_000` (the step in which the distance to such a coach is said)
    [`lily/Config/AppConfig+CoachArea.swift:AppConfig.Coaches.areaDecimals`, `AppConfig.Coaches.areaDistanceStepMeters`].
    `AppConfig.Coaches.foldedSessionsBatch = 5` (how many sessions "Called off" and "Past" on My sessions show
    once opened, and how many each "Show more" reveals) [`lily/Config/AppConfig+SessionCards.swift:AppConfig.Coaches.foldedSessionsBatch`].
  - `AppBranding.Fold` [`lily/Config/AppBranding+Fold.swift:AppBranding.Fold`]: `expanded` "Expanded" and `collapsed`
    "Collapsed", what a folding section's heading says of itself to assistive technology.
    `AppBranding.Coaches.Sessions.cancelRequestTitle` "Cancel this request?" and `keepRequest` (the Coaching
    pane's "Keep request") [`lily/Config/AppBranding+SessionCards.swift:AppBranding.Coaches.Sessions.cancelRequestTitle`].
  - `AppBranding.Events.Filter` [`lily/Config/AppBranding+FilterLine.swift`]: `sectionHeading` "Filtered by" (was
    `lineLabel`), `opensFilters` "Opens the filters" (VoiceOver's hint on the section's words) and
    `wrapping(_:)`, which replaces each `AppBranding.Events.captionSeparator` with a no-break space, the dot
    and a space, so a wrapped line never starts with a dot; for display only, no catalog key
    [`lily/Config/AppBranding+FilterLine.swift:AppBranding.Events.Filter.sectionHeading`,
    `AppBranding.Events.Filter.opensFilters`, `AppBranding.Events.Filter.wrapping(_:)`].
  - `AppBranding.Activity` [`lily/Config/AppBranding+Profile.swift:AppBranding.Activity`]: `rowSubtitle(coaches: Bool =
    AppConfig.FeatureFlags.coaches)`, a function now: "Past games, tournaments and sessions" in a build with
    coaches, "Past games and tournaments" without; `pastSessionsTitle` "Past sessions", `yourCoach` "Your coach"
    and `yourClient` "Your client" (what leads a session row's caption).
  - `AppBranding.Coaches.Place` [`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Place`]:
    `areaPlaceholder` "City, district or place", `venueTitle` "Venue", `venuePlaceholder` "Club, hall or
    court", `venueFooter` "Directions lead to the venue's spot on the map.", `venueSpotNotSet` "Set the venue's
    spot on the map", `venueTooLong` (the forms' place-name limit at `AppConfig.Coaches.locationNameMaxLength`),
    `agreedWithCoach` "Place agreed with the coach", `around(_:)` "Around %@" and `toBeAgreed` "Place to be
    agreed". `Coaches.Become.placeCaption` reads "People nearby find you by your area. A venue can be agreed
    with each client."; the draft's issue messages name `venueTooLong` and `venueSpotNotSet`, and both
    `coordinateMissing` and `placeNotChosen` read the events' `placeNotChosen`
    [`lily/Config/AppBranding+Coaching.swift:AppBranding.Coaches.Become.placeCaption`].
  - `AppBranding.Coaches.ApproveInvite.greeting(name:day:time:place: String?)` and `confirmationNote(hasVenue:
    Bool)` [`lily/Config/AppBranding+ApproveInvite.swift:AppBranding.Coaches.ApproveInvite.greeting(name:day:time:place:)`,
    `AppBranding.Coaches.ApproveInvite.confirmationNote(hasVenue:)`].
  - `AppBranding.Coaches.BookingUpdate` [`lily/Config/AppBranding+BookingUpdates.swift:AppBranding.Coaches.BookingUpdate`]:
    for a request that reached its start unanswered, `expiredTitle` "Request expired",
    `yourRequestExpired(offer:)`, `yourRequestExpired(to:offer:)` and `requestExpired(of:offer:)` (none says
    who did what: nobody acted); for a request taken back while it waited, `withdrawnTitle` (the pack's
    "Request withdrawn"), `youWithdrewRequest(offer:)` and `requestWithdrawn(by:offer:)`.
    `AppBranding.Coaches.PackUpdate.withdrawn(by:offer:)` "%@ withdraws the request for the %@ pack"
    [`lily/Config/AppBranding+PackUpdates.swift:AppBranding.Coaches.PackUpdate.withdrawn(by:offer:)`].
  - `DesignTokens+SessionCards.swift`: `Symbols.markWaiting` ("hourglass"), `markFinished`
    ("checkmark.circle") and `markCalledOff` ("xmark"), the glyphs of a status mark; `Layout.cardInset`
    (`Spacing.lg`: how far inside a glass card's edges its content stands, which `GlassCard` pads by),
    `cardControlGap` (`Spacing.sm`, between two controls of a card that share a line), `cardControlStackGap`
    (`Spacing.md`, between two that stand under each other), `markVerticalPadding` 3, `markRim` 1 and
    `markLineRadius` 14 (a status mark's padding, hairline and rounding); `Opacity.markRim` 0.28;
    `Duration.cardsSettle` 0.3 [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.cardInset`,
    `DesignTokens.Layout.cardControlGap`, `DesignTokens.Layout.cardControlStackGap`,
    `DesignTokens.Layout.markLineRadius`, `DesignTokens.Opacity.markRim`, `DesignTokens.Duration.cardsSettle`].
  - `DesignTokens+ActiveFilter.swift`, in `Layout`: `activeFilterSidePadding` (`Spacing.lg`),
    `activeFilterVerticalPadding` (`Spacing.md`), `activeFilterResetGap` (`Spacing.md`), `activeFilterLines` 2
    and `activeFilterFloatingMaxWidth` (`mapPanelMaxWidth`)
    [`lily/Config/DesignTokens+ActiveFilter.swift:DesignTokens.Layout.activeFilterLines`].
  - `DesignTokens+TypeBubbles.swift`: `Symbols.anyType` ("asterisk", out of `DesignTokens+Create.swift`); in
    `Layout`, `typeBubbleDiameter` 80, `typeBubbleFormDiameter` 66 (the aim inside a form's row or a panel, so
    the narrower column still holds four across on a phone; new), `typeBubbleGlyphSize` 22,
    `typeBubbleLabelInset` 6, `typeBubbleMinimumColumns` 3, `typeBubbleSelectedScale` 1.04 and
    `typeBubbleLabelMinimumScale` 0.7 (the five the interests picker had, renamed)
    [`lily/Config/DesignTokens+TypeBubbles.swift:DesignTokens.Layout.typeBubbleDiameter`,
    `DesignTokens.Layout.typeBubbleFormDiameter`]. `DesignTokens+Interests.swift` keeps `Symbols.interests` and
    `Layout.pinnedBarFadeHeight`; `DesignTokens+Create.swift` lost `wizardTypeColumns` and
    `wizardTypeCardHeight`.
  - `DesignTokens.Sharing` [`lily/Config/DesignTokens+Sharing.swift:DesignTokens.Sharing`]: `barAnchorSize` (a
    `CGSize` as wide as `Layout.controlHeight` and 1 pt tall, the mark under the bar's trailing item) and
    `barAnchorInset` (`Layout.screenMargin`), where the system's share sheet points when it was asked for in
    the top bar.
  - `DesignTokens.Layout.weekPageRestTolerance` 1 in place of `slotBarFade`
    [`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Layout.weekPageRestTolerance`].
  - Identifiers. `active-filter`, `active-filter-open`, `active-filter-reset` in place of the three
    `filter-line…` ones [`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers.activeFilter`,
    `AccessibilityIdentifiers.activeFilterOpen`, `AccessibilityIdentifiers.activeFilterReset`].
    `+FoldedTypes`: `create-group-type-any`, `create-group-type-search`, `create-group-type-expand`,
    `createGroupType(_:)` (`create-group-type-<wire name>`), `coach-sports-search` and `coach-sports-expand`
    [`lily/Config/AccessibilityIdentifiers+FoldedTypes.swift:AccessibilityIdentifiers.createGroupType(_:)`].
    `+SessionCards`: `sessions-called-off-fold`, `-more`, `-less` and `sessions-past-fold`, `-more`, `-less`
    [`lily/Config/AccessibilityIdentifiers+SessionCards.swift:AccessibilityIdentifiers.sessionsPastFold`]. `+Profile`:
    `activity-more-sessions`, `activity-less-sessions`, `activity-sessions` and `activitySessionRow(_:)`
    (`activity-session-row-<booking id>`) [`lily/Config/AccessibilityIdentifiers+Profile.swift:AccessibilityIdentifiers.activitySessionRow(_:)`].
    `+CoachContact`: `coach-venue-name`, `coach-page-place-agreed` and `session-page-place-to-agree`
    [`lily/Config/AccessibilityIdentifiers+CoachContact.swift:AccessibilityIdentifiers.coachVenueName`]. Removed:
    `coach-place-detail` and `coachingPerson(_:)`; `coachingOpen(_:)` and `next-session-open` now name the
    card's lines, the element that opens the session as a tap anywhere on the card does.
- **2026-12-14, after the judges looked at the round's captures** (the why in `docs/notes/design-and-ui.md`,
  `events.md`, `coaches.md` and `localization.md`, same date). One new file and what changed in the others:
  - `AppBranding.Events.Create.spotSetOnMap` "Spot set on the map"
    [`lily/Config/AppBranding+PlaceRow.swift:AppBranding.Events.Create.spotSetOnMap`]: the title of a pick-on-map row
    that names its spot, once that spot was set on the map (`PlaceMapRowText`,
    `docs/egm/lily/Features/Create/Models/EGM.md`).
  - `AppBranding.Coaches.Place` [`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Place`]: `areaTitle`
    "Area", the heading over the area on the coach profile page, is new; `agreedWithCoach` ("Place agreed with
    the coach") is gone, and `toBeAgreed` "Place to be agreed" is the one wording for "no venue yet" on every
    screen (a coach's page, a request before it is sent and after, a session's card and its page).
    `AppBranding.Coaches.Profile.place` is gone with the heading it was
    [`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Place.areaTitle`, `AppBranding.Coaches.Place.toBeAgreed`].
  - `DesignTokens+SessionCards.swift`, a card's control as it is drawn: `Layout.cardControlPadding`
    (`Spacing.md`, beside the words), `cardControlVerticalPadding` 7 (over and under them: with a line of the
    subheadline, 32 pt at the default type size, the height of every control of one line),
    `cardControlGlyphGap` (`Spacing.sm`, between a glyph and its words) and `cardControlRim` 1 (the hairline
    round a quiet control); `Opacity.cardControlFill` 0.1 (black under a quiet control's words),
    `cardControlRim` 0.14 (its hairline of ink) and `cardControlDisabled` 0.5; `Layout.markPadding`
    (`Spacing.sm`, beside a status mark's words, which was the spacing token inline)
    [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.cardControlVerticalPadding`,
    `DesignTokens.Layout.cardControlRim`, `DesignTokens.Opacity.cardControlFill`,
    `DesignTokens.Opacity.cardControlRim`, `DesignTokens.Opacity.cardControlDisabled`,
    `DesignTokens.Layout.markPadding`].
  - `DesignTokens.Duration.activeFilterFade` 0.15: the section's fade on Reset, before the filter is lifted
    [`lily/Config/DesignTokens+ActiveFilter.swift:DesignTokens.Duration.activeFilterFade`].
  - `DesignTokens+TypeBubbles.swift`: `Layout.typeBubbleLabelMinimumScale` is 0.6 (0.7 before);
    `typeBubbleFormColumns` 4 (the most a form's bubbles stand across on a phone); `typeBubbleRimWidth` 1 with
    `Opacity.typeBubbleWell` 0.16 and `Opacity.typeBubbleRim` 0.1 (a bubble on a glass panel: the dark of its
    well and the light of its rim); `chipGlyphLine` 16 and `largeChipGlyphLine` 18 (the room a chip's glyph
    takes in its height); `filterPanelDrop` 6 and `filterPanelFootGap` (`Spacing.sm`): where a dropdown
    panel's top stands under its button's top, and the gap it keeps over the screen's foot
    [`lily/Config/DesignTokens+TypeBubbles.swift:DesignTokens.Layout.typeBubbleLabelMinimumScale`,
    `DesignTokens.Layout.typeBubbleFormColumns`, `DesignTokens.Opacity.typeBubbleWell`,
    `DesignTokens.Layout.chipGlyphLine`, `DesignTokens.Layout.filterPanelDrop`].
  - `AccessibilityIdentifiers.filterPanel` = `filter-panel`, the panel a type filter's toolbar button drops
    down, as a whole [`lily/Config/AccessibilityIdentifiers+FoldedTypes.swift:AccessibilityIdentifiers.filterPanel`].
    `coach-page-place-agreed` keeps its literal over the line that now reads "Place to be agreed".
- **2026-12-15, the last fix wave of that round** (the why in `docs/notes/design-and-ui.md`, same date). Four
  tokens in `DesignTokens+SessionCards.swift`, no new file, no new copy and no new identifier:
  - `Layout.lineCapsuleSlack` 1: how much higher than one line's capsule a shape may be and still be drawn as
    one (`LineCapsule.holdsOneLine`, which held the number inline) [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.lineCapsuleSlack`].
  - `Layout.paneFoot` (`Spacing.xxl`): what the page of the Coaches panes keeps under its pane. Two readers:
    the bottom padding of that page (`lily/Features/Coaches/Views/CoachesView.swift:CoachesView`) and the
    default of `cardsSettle(on:over:)`, so a column that keeps its height at the page's end does not make up
    for that room a second time [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.paneFoot`].
  - `Duration.cardsSettleArrivalDelay` 0.2 and `Duration.cardsSettleArrival`, which is `cardsSettle -
    cardsSettleArrivalDelay` (0.1): how long a section that arrives among settling cards waits, and how long
    it then fades in (`AnyTransition.withCardsSettle`, `docs/egm/lily/Core/UI/Layout/EGM.md`)
    [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Duration.cardsSettleArrivalDelay`, `DesignTokens.Duration.cardsSettleArrival`].
- **2026-12-15/16, the improvements round** (the why in `docs/notes/design-and-ui.md`, that round's entry).
  Two tokens, no new file, no new copy and no new identifier:
  - `Layout.foldClipRoom` (`Spacing.md`): how far under itself a folding section's list still draws while
    it is uncovered or drawn in, room for what a card draws just outside itself (the glass's shadow). It is
    the gap that stands under the cards, so the list is cut where "Show more" begins and short of the next
    section. Read by `FoldedSessionsSection` [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.foldClipRoom`].
  - `Duration.requestSheetGrowth` 0.7, in a new `nonisolated extension DesignTokens.Duration` of
    `DesignTokens+Coaches.swift`: how long the system takes to grow a sheet from half to its whole height,
    with room to spare (filmed at 0.66 s from the request's answer); what a session request's sheet is given
    before the caller is led on under it. "Get a pack", whole from the start, is given the same for its
    form to have faded into the page that says the request was sent. Read by `RequestSheetHost`
    [`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Duration.requestSheetGrowth`].
- **2026-12-18, the fix wave before `staging` was merged into `main`** (the why in `docs/notes/localization.md`,
  `coaches.md` and `shell-and-navigation.md`, same date). No new file; three keys added to the catalog and two
  removed:
  - `AppBranding.Coaches.Session`: `awaitingClient(_ client: String)` under the role key "Waiting for %@'s
    answer (client)", whose `en` value is "Waiting for %@'s answer": what the coach reads of a time they
    proposed, the answer of the person who booked. `awaiting(_:)` stays the booker's line, of the coach's
    answer. `confirmed(by:)` and `confirmedByYou` are removed with the keys "Confirmed by %@" and "Confirmed
    by you": a confirmed step names nobody
    [`lily/Config/AppBranding+Session.swift:AppBranding.Coaches.Session.awaitingClient(_:)`,
    `AppBranding.Coaches.Session.awaiting(_:)`].
  - `AppBranding.Coaches.Schedule.requestOut` "Your request is still being sent": under the chosen session
    while the request made on the page is still out, its sheet gone; why Continue is off
    [`lily/Config/AppBranding+CoachBooking.swift:AppBranding.Coaches.Schedule.requestOut`].
  - `AppBranding.Coaches.PlayerPacks.alreadyYours` "You already have this pack": what the sheet says in
    "Request sent"'s place when the pack asked for turns out to be the caller's already
    [`lily/Config/AppBranding+PlayerPacks.swift:AppBranding.Coaches.PlayerPacks.alreadyYours`].
  - `AccessibilityIdentifiers.sessionPageStep(_:)` answers `session-step-waiting` for the new step kind
    `.awaitingBooker` as for `.awaitingAnswer` [`lily/Config/AccessibilityIdentifiers+Session.swift:AccessibilityIdentifiers.sessionPageStep(_:)`].
  - `AppConfig.Coaches.nameStemsWholeUpTo` 3 and `nameEndingLimit` 3, in a new `nonisolated extension
    AppConfig.Coaches` of `AppConfig+CoachInvitation.swift`: a first name of three letters or fewer is its own
    stem where a hand-written line is searched for it, a longer one's stem is the name without its last
    letter, and an ending may add three letters at most for the word still to be that name (`WrittenName`,
    `docs/egm/lily/Features/Coaches/Models/EGM.md`)
    [`lily/Config/AppConfig+CoachInvitation.swift:AppConfig.Coaches.nameStemsWholeUpTo`, `AppConfig.Coaches.nameEndingLimit`].
- **2026-12-19, iskra Premium** (the why in `docs/notes/premium.md`). Four new files, each a `nonisolated
  extension` or several; the directory holds 163 files, counted that day. `AppConfig+Premium.swift` is the
  `Premium` bullet near the top of this section. The other three:
  - `AppBranding.Premium` [`lily/Config/AppBranding+Premium.swift:AppBranding.Premium`]: the copy of the offer,
    the cards, the mark and the delete page's note. `name` ("iskra Premium": the brand, built from
    `AppBranding.name` and not localized) and `member` ("Founding member"). The story: `welcomeKicker` ("Welcome
    to iskra"), `storyMarkTitle` / `storyMarkBody`, `storyFirstTitle` / `storyFirstBody`, `storyGrowTitle` /
    `storyGrowBody` (this copy as it stood until the rework of 2026-12-20, next entry). The plans:
    `plansTitle`, `monthly`, `yearly`, `planPicker`, `perMonth` ("a month"),
    `perYear` ("a year"), `byTheMonth(_ price: String)` ("%@ a month"), `saving(_ percent: Int)`, `freeDays(_
    days: Int)`, `startTrial`, `subscribe`, `thenYearly(_:)`, `thenMonthly(_:)`, `billedYearly(_:)`,
    `billedMonthly(_:)`, `restore`, `unavailable`, `tryLater`, `pending`. After a purchase: `welcomeTitle`,
    `memberNumber(_ number: String)`, `seeProfile`. Profile: `cardOffer`, `manage`. Home: `milestoneTitle(_ games:
    Int)`, `milestoneBody`, `seePremium`, `trialEndedTitle`, `premiumEndedTitle`, `lapsedBody`, `comeBack`.
    Another member's mark: `isMember(_ name: String)`, `membersKeepGrowing`; its sheet's button reads
    `seePremium` ("See Premium"), as Home's milestone card does. The delete page: `deletionWarning`. Seven
    members read copy that stood: `proceed` and `skip` (`AppBranding.Interests`), `close`
    (`AppBranding.Forms.close`), `terms` and `privacy` (`AppBranding.Moderation.termsLink`, `privacyLink`),
    `notNow` (`AppBranding.Coaches.Review.notNow`, what closes Home's card) and `done` (`AppBranding.done`).
  - `DesignTokens+Premium.swift` [`lily/Config/DesignTokens+Premium.swift:DesignTokens.Symbols.premium`,
    `DesignTokens.Layout.premiumHeroMark`]: `Symbols.premium = "sparkle"` (the founding member's mark);
    `Opacity.premiumDotRest` 0.3 (the story's dots other than the page in view) and `premiumCardNote` 0.85 (the
    second line and the chevron of the offer's card on Profile, white over the mark's fill);
    `Layout.premiumHeroMark` 132 (the mark at the head of the story and of the welcome), `premiumCardMark` 44
    (in a card and in the sheet behind a member's chip), `premiumRingWidth` 2 and `premiumRingGap` 4 (the ring a
    member's avatar wears and its distance from the avatar), `premiumGlyphScale` 0.42 (the glyph's share of its
    mark), `premiumDot` 7 and `premiumDotCurrent` 20 (a dot of the story and the long one of the page in view;
    the three dot tokens went with the story on 2026-12-20, next entry),
    `memberMarkSheetHeight` 180 (the height the sheet behind a member's chip opens at, until its content has
    been measured) and `premiumChipTapRoom` 9 (how far a member's chip that is a button takes taps above and
    below itself: a chip is lower than a finger).
  - `AccessibilityIdentifiers+Premium.swift`
    [`lily/Config/AccessibilityIdentifiers+Premium.swift:AccessibilityIdentifiers.premiumOffer`], 22 literals:
    the offer (`premium-offer`, on its root container, `premium-close`, `premium-continue`, `premium-skip`
    until 2026-12-20, `premium-plan-picker`, `premium-price`, `premium-buy`, `premium-restore`,
    `premium-terms`, `premium-privacy`), the welcome (`premium-welcome`, `premium-see-profile`,
    `premium-done`), Profile's card and the chip (`profile-premium`, `premium-member-chip`), Home's card
    (`home-premium-card`, `home-premium-open`, `home-premium-close`), the sheet behind a member's chip
    (`member-mark-sheet`, `member-mark-open`) and the delete page's note (`deletion-premium-note`,
    `deletion-premium-manage`).
- **2026-12-20, the rework of the Premium offer and three other pieces of copy** (owner's request; no file
  added or removed here, the directory still holds 163).
  - `AppBranding.Premium` [`lily/Config/AppBranding+Premium.swift:AppBranding.Premium`], 48 members (47 since
    the merge review the same day: `comeBack`, "Come back", went, the ended-subscription card on Home opening
    with `seePlans` like Profile's card). Nothing
    says "Founding member" any more: `member` is the brand's word "Premium", built in code and not localized,
    like `name`. The story's six strings gave way to what Premium adds, a title and a line each, read by
    `PremiumAdvantage.all`: `advantageMarkTitle` ("A Premium mark on your profile") / `advantageMarkBody`,
    `advantageNewTitle` ("New Premium features first") / `advantageNewBody`, `advantageSupportTitle` ("You keep
    iskra growing") / `advantageSupportBody`; `welcomeKicker` stays. New: `seePlans` ("See plans", the
    advantages' button and the line of Profile's card for a caller who is no member), `hasPremium(_ name:
    String)` ("%@ has iskra Premium") and `whatPremiumIs` ("Premium is iskra's subscription."), the two lines
    of the sheet behind another member's chip. Reworded: `welcomeTitle` ("Welcome to iskra Premium"),
    `milestoneBody` ("Thank you for playing. See what Premium adds.") and `lapsedBody` ("Subscribe again to get
    Premium back."). Removed: `storyMarkTitle` / `storyMarkBody`, `storyFirstTitle` / `storyFirstBody`,
    `storyGrowTitle` / `storyGrowBody`, `proceed`, `skip`, `cardOffer`, `isMember(_:)` and
    `membersKeepGrowing`. Five members still read copy that stood: `close`, `terms`, `privacy`, `notNow`, `done`.
  - `DesignTokens+Premium.swift` [`lily/Config/DesignTokens+Premium.swift:DesignTokens.Symbols.premiumNew`,
    `DesignTokens.Layout.premiumLeadMark`]: `Symbols.premiumNew = "gift.fill"` and `premiumSupport =
    "leaf.fill"` (filled like the spark, after the screenshots of 2026-12-20; outlines first), the marks of the
    second and third advantage beside the spark; `Layout.premiumLeadMark` 96, the mark
    over the list of what Premium adds, which leaves the page to the list. Gone with the story's dots:
    `Opacity.premiumDotRest`, `Layout.premiumDot` and `premiumDotCurrent`. `premiumHeroMark` (132) is the mark
    at the head of the welcome alone now.
  - `AccessibilityIdentifiers+Premium.swift`
    [`lily/Config/AccessibilityIdentifiers+Premium.swift:AccessibilityIdentifiers.premiumAdvantages`], still 22
    literals: `premium-advantages` (the list of what Premium adds) came, `premium-skip` went;
    `premium-continue` is the advantages' button to the plans.
  - `AppBranding.Coaches.Door` [`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.Door`]: new
    `cardTitle` ("Are you a coach?") and `cardMessage` (two sentences: a coach's page lets players nearby find
    and book you; you set the times and prices and approve every request), the card on Find; `start` reads
    "Become a coach" ("Start in 2 minutes" before); `message` is the profile row's line alone.
  - `AppBranding.Chats` [`lily/Config/AppBranding+Inbox.swift:AppBranding.Chats`]: `noRooms` ("No group chats
    yet. Join a group to start one.") and `noRoomsAction` are gone: an empty list of rooms says nothing under
    the inbox row ([Chat Views](../Features/Chat/Views/EGM.md)).
- **2026-12-22, photos** (the why in `docs/notes/photos.md`). Four new files, each a `nonisolated extension` or
  several; the directory holds 167 files, counted that day.
  - `AppConfig.Media` [`lily/Config/AppConfig+Media.swift:AppConfig.Media`]: how a photo is encoded before it
    leaves the device and how the device keeps what it has shown. The encoding: `jpegQuality` 0.85 and
    `thumbnailFallbackJPEGQuality` (a small copy over its cap is encoded again at it); a profile photo's
    `avatarDimension` 1024 and `avatarThumbnailDimension` 256 with `avatarMaxBytes` 1 MiB and
    `avatarThumbnailMaxBytes` 100 KiB; a coach's photo's `coachPhotoDimension` 2048 and
    `coachPhotoThumbnailDimension` 512 with `coachPhotoMaxBytes` 5 MiB and `coachPhotoThumbnailMaxBytes` 200 KiB;
    `coachPhotosMax` 10; `fileExtension` and `thumbnailFileSuffix`, the names of the two files a prepared photo
    waits in until it is uploaded. Taking one: `cropPreviewDimension` (the side a picked picture is decoded at for
    the page it is framed on), `cameraShotQuality` (a camera shot is handed over as a JPEG at it, before the
    encode that sizes it), `cropMaxZoom` (how far a profile photo may be magnified while framed), `reorderHold`
    (how long a coach's photo is held before it lifts to be moved; shorter than the system's hold for a menu).
    Keeping them: `cacheDirectoryName` ("Photos", under `Caches/`), `diskCacheBytes`, `memoryCacheCount`,
    `memoryCacheBytes` (the decoded pictures' bytes kept in memory), `uploadTimeout` (how long one upload may
    take, a coach's photo on a slow uplink included) and `uploadStallTimeout` (how long no byte may move before
    it is given up, since its page stands locked meanwhile), both on the photo uploader's own session,
    `downloadTimeout`, and `decodeSides`, the handful of pixel sides a decode is rounded up to. The mock world:
    `mockCacheDirectoryPrefix` (the name its cache folder under the temporary directory begins with, one a
    process),
    `mockURLScheme` and `mockURLHost` (`mock://photos/…`), `mockUploadDelay` in `mockUploadSteps`,
    `mockUploadTicketTTL` and `mockPortraitGap` (one in that many of the mock world's people has no photo).
  - Paths [`lily/Config/AppConfig+Profile.swift:AppConfig.API.Paths.profileAvatar`,
    `lily/Config/AppConfig+Coaches.swift:AppConfig.API.Paths.myCoachPhotos`]: `profileAvatar` =
    `/api/profile/avatar` (`PUT` makes an uploaded photo the caller's, `DELETE` removes it) and
    `profileAvatarUploads` = `/api/profile/avatar/uploads` (`POST`, the upload ticket); `myCoachPhotos` =
    `/api/me/coach/photos` (`POST` adds an uploaded photo, `PUT` sets the order), `myCoachPhotoUploads` =
    `/api/me/coach/photos/uploads` (`POST`, the ticket; needs no coach yet) and `myCoachPhoto(id:)` =
    `/api/me/coach/photos/<id>` (`DELETE`).
  - `AppBranding.Photos` [`lily/Config/AppBranding+Photos.swift:AppBranding.Photos`], 28 members. The profile's
    photo: `title` ("Photo"), `chooseFromLibrary`, `takePhoto`, `remove` ("Remove photo"), `cropTitle` ("Move and
    pinch"), `usePhoto`, `libraryTitle` ("Library"), `uploading` ("Uploading photo", VoiceOver's name for the
    line), `changeYours` and `addYours` (VoiceOver's name for the profile's circle), `removeDialogTitle`, and
    `add(_:)`, the library's bar button, "Add" with nothing selected and "Add %lld" after. A coach's photos:
    `coachTitle` ("Photos"), `coachRowEmpty` and `coachStepTitle` (both "Show how you coach"), `reorderHint`,
    `cover`, `makeCover`, `removeOne` (the same words as `remove`), `moveEarlier` and `moveLater` (VoiceOver's
    actions that change a photo's place without carrying its tile), `tryAgain`, `report` ("Report photo"), `addOne`
    ("Add photos"), `more` (VoiceOver's name for the viewer's menu), `count(_:of:)` ("%lld of %lld"),
    `coachStepCaption(limit:)` and `photoNumber(_:of:)` ("Photo %lld of %lld"). The same day's follow-up added
    no member and gave three a second use: `report` is also the item of the menu in a person's profile bar and
    of the hold menu on a coach's circle, VoiceOver's action there, and the title of the report sheet both
    raise; `more` is also the label of the profile bar's menu; `title` is also VoiceOver's name for a coach's
    circle while its photo can be reported.
  - `DesignTokens+Photos.swift` [`lily/Config/DesignTokens+Photos.swift:DesignTokens.Layout.photoPageAvatar`]:
    in `Layout`, the photo page's circle, the camera badge and its ring, the progress line's height and its width
    under the caller's photo, `hairline`, a tile's gap and corner, the strip's square, the grid's columns and
    about the side a tile has there (which its decode is sized to), a free place's dashes, how much a carried
    tile grows, a coach's cover (its height, the shade at its top, how far the circle sits over its lower edge,
    the ring that sets the circle off it, and how far down the page the name under it ends, past which the bar
    takes the title), the viewer's dots and the box each of its bar's glyphs is drawn in; in `Opacity`, the
    framing page's shade and ring, the progress track, an uploading tile, an empty place, where the cover has
    faded out, the cover's shade, how much of the glow's maroon the camera mark's ring takes, `photoRim` (the
    light rim of a photo's circle) and an idle dot; in `Symbols`, `photoBadge` ("camera.fill"), `addPhoto`,
    `makeCover`, `removePhoto`, `retryUpload`, `closeViewer` and `viewerMore`. `DesignTokens.Aurora` has two more
    tokens, `massFull` and `contentSwing`. The photo viewer's zoom limit, since the same day's follow-up, is no
    token of this file: it is the chat viewer's `DesignTokens.Layout.viewerMaxZoom` (4,
    `lily/Config/DesignTokens+Attachments.swift`), one limit for both viewers. Beside it, since the review of
    the follow-up, stands `viewerZoomRest` (1.1), the scale under which a photo let go of counts as not magnified
    and goes back to its own size; the photo viewer's page reads it, the chat's does not
    [`lily/Config/DesignTokens+Attachments.swift:DesignTokens.Layout.viewerZoomRest`].
  - `AccessibilityIdentifiers+Photos.swift`
    [`lily/Config/AccessibilityIdentifiers+Photos.swift:AccessibilityIdentifiers.profilePhoto`], 29 literals and
    functions (27 until the same day's follow-up added `coach-page-avatar`, a coach's circle while its photo can
    be reported, and `coach-page-avatar-report`, the item a hold on it offers). The profile: `profile-photo` (the circle), `profile-photo-page`, `profile-photo-library`,
    `profile-photo-camera`, `profile-photo-remove` (there only while the caller has a photo: what a walk waits
    for after an upload) and `profile-photo-progress`. The shared pages:
    `photo-crop-area`, `photo-crop-use`, `photo-library-add`. A coach's photos: `coach-photos-row`,
    `coach-photos-page`, `coach-photos-add`, `coach-photos-library`, `coach-photos-camera`, `coach-photos-count`,
    `coachPhotoTile(_:)` (`coach-photo-tile-<place>`), `coachPhotoRetry(_:)` (`coach-photo-retry-<place>`),
    `coach-photo-make-cover`, `coach-photo-remove`, `coach-photo-cover`. A coach's page and the viewer:
    `coach-page-cover`, `coachPagePhoto(_:)` (`coach-page-photo-<place>`), `photo-viewer`, `photo-viewer-close`,
    `photo-viewer-menu`, `photo-viewer-report`, `photo-viewer-count`.
  - `InfoPlist.xcstrings` and the three `INFOPLIST_KEY_NSCameraUsageDescription` build settings read "iskra uses
    the camera to take photos for your chats and your profile." (for your chats alone before).
  - `-mock-attachment-picker` [`lily/Config/AppConfig+Attachments.swift:AppConfig.LaunchArguments.mockAttachmentPicker`]
    is unchanged as a literal and now also stands in for the library's pick of a photo ([App](../App/EGM.md)).
- **2026-12-23, the sign-in step's rule line and the cap on upcoming events.**
  `DesignTokens.Layout.signInRuleActionRoomOffset: CGFloat` (6: half of `Spacing.xl - Spacing.md`)
  [`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout.signInRuleActionRoomOffset`], how far under its
  words' middle the tap room of "Forgot password?" is centred; `DesignTokens.Layout.signInRuleMinimumScale:
  CGFloat` (0.7) [`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout.signInRuleMinimumScale`], how far
  the password's rule may shrink beside that action before the action takes a line of its own, below the
  accessibility type sizes; `AppConfig.Events.maxHostedUpcoming` (30)
  [`lily/Config/AppConfig.swift:AppConfig.Events.maxHostedUpcoming`], the upcoming events one account may host,
  the backend's `events.max-hosted-upcoming`. No new copy function: the cap's popup is
  `ErrorMessageMapper`'s ([Errors](../Core/Errors/EGM.md)), two catalog keys, 1,427 in all.
- **2026-12-24, the reviews of the password reset (B and C) and the claim path's removal.**
  New file `lily/Config/AppConfig+AuthSteps.swift`, three `nonisolated extension`s (`AppConfig.swift` stands at
  the file-length limit). `AppConfig.Auth` [`lily/Config/AppConfig+AuthSteps.swift:AppConfig.Auth`]:
  `maximumPasswordLength = 256` (the pool refuses
  a longer password whatever its policy; counted in UTF-16 units); `stepDeadline: Duration` (20 s: how
  long the email form waits for one step's answer, its follow-up requests included, a reset being up to eight;
  past it the form is released and a request the pool was asked stays out) with `stepDeadline(for provider:
  AuthProvider.Kind) -> Duration?` (that for `.email`, `nil` for a provider that opens a sheet of its own);
  `passwordEdgeWhitespace: Set<Unicode.Scalar>` (the six ASCII white-space characters the pool refuses at a
  password's ends);
  `mailPause: TimeInterval` (30: how long a new mail to an address waits after the last one asked for it, every
  mail being one of the pool's daily allowance) and `mailPauseTick: Duration` (1 s: how often the seconds left
  are drawn again). `AppConfig.Cognito` [`lily/Config/AppConfig+AuthSteps.swift:AppConfig.Cognito`]:
  `maxRetryCount: UInt32` (1: how often the SDK repeats a pool call that failed on its way, the one network
  preference the pool's calls honour) and `hostedUIRequestTimeout: TimeInterval` (60, URLSession's own value:
  Amplify takes it with the retry count and reads it only for a Hosted UI's token exchange, which the app does
  not have, so it bounds no call to the pool; it was `requestTimeout` = 15 until the third look of 2026-12-24
  found that claim untrue). A pool call that gets no answer is URLSession's 60 s, tried twice, and no constant
  of the app says otherwise; `refreshTokenLifetime: TimeInterval` (30 days, rose's `refreshTokenDays`: a sign-out everywhere
  owed for longer has nothing left to end); `webACLRefusalMark = "web ACL"` (what Amplify's recovery suggestion
  says of a request the pool's web ACL refused). `AppConfig.Storage.Keys.owedSignOuts =
  "lily.session.owedSignOuts"`. `DesignTokens.Layout.signInRuleMinimumPointSize: CGFloat` (11)
  [`lily/Config/DesignTokens+Layout.swift:DesignTokens.Layout.signInRuleMinimumPointSize`]: the rule beside the
  sign-in step's action steps down to `signInRuleMinimumScale` of its size and never under this many points, the
  smallest any text style is set at. `AppBranding` [`lily/Config/AppBranding.swift`]: `passwordEdgeSpaceHint` ("No
  spaces at the start or end"), `passwordTooLongHint(maximumLength:)` ("At most %lld characters", plural forms in
  the catalog) and `resendCodeAction(inSeconds:)` ("Resend code in %llds"). The catalog: six keys added (these
  three, "That took too long", "If its sign-up was never finished, the email frees up within a day and you can
  sign up again." and the reworded `missingCodeHelp`), four removed (the claim path's two subtitles, the old
  `missingCodeHelp`, "Please wait a moment before trying again."); 1,433 in all. The third look of the same day:
  "That took too long" gave way to "Taking longer than usual", "There's no answer yet. Wait a moment and try
  again, or go back." and "If it went through, sign in with your new password."; "within a day" reads "in
  about a day" in both keys and all seven languages (rose frees an unconfirmed address 24 to 25 hours after its
  sign-up); the Polish "z nim" and the Portuguese "com ele" name the e-mail, and the Portuguese says "criar a
  conta" as the action does; 1,447 keys in all. Reworded values: French "Mot de
  passe oublié ?" with a no-break space; Portuguese "Esqueceu a senha?"; the reset's subtitle in Russian,
  Ukrainian and Polish ("на него код", "на неї код", "na niego kod" for "there").
- **2026-12-23, the window of an instant, and three lines of copy.** `AppConfig.TimeWindow`
  [`lily/Config/AppConfig+TimeWindow.swift:AppConfig.TimeWindow`]: `backendPast` (`.day`) and `backendFuture`
  (731 days) are Laurel's `time-window.past` and `time-window.future`, which the mocks answer by; `futureYears`
  (2), `future` (730 days) and `past` (23 hours) are what the forms offer and accept.
  `AppConfig.Chat.Attachments.mockUploadRetention` (`.day`)
  [`lily/Config/AppConfig+Attachments.swift:AppConfig.Chat.Attachments.mockUploadRetention`].
  `AppBranding.Forms.tooFarAhead(years:)` ("Pick a time within the next %lld years")
  [`lily/Config/AppBranding+Forms.swift:AppBranding.Forms.tooFarAhead`], answered by
  `AppBranding.Events.Create.message(for:)` for `.tooFarAhead` and by
  `AppBranding.Tournaments.Create.message(for:format:)` for `.startsAtTooFar`; the latter also answers
  `.registrationClosesTooEarly` ("Registration can't close that far back")
  [`lily/Config/AppBranding+Tournaments.swift:AppBranding.Tournaments.Create.message`].
  `AppBranding.Chat.filesGoneHint` ("Not sent. The attachment is no longer on this device.")
  [`lily/Config/AppBranding+Chat.swift:AppBranding.Chat.filesGoneHint`].

- **2026-12-24, the kept range, a wait said to a person, and the copy of four refusals.**
  `AppConfig.TimeWindow.keptFrom` and `keptUntil` (2020-01-01 and 2100-01-01, UTC, both ends in: Laurel's
  `time-window.kept-from` and `kept-until`) and `pickerMargin` (5 minutes)
  [`lily/Config/AppConfig+TimeWindow.swift:AppConfig.TimeWindow`]. `AppConfig.API.tryAgainLaterMaxWait` (15 s)
  [`lily/Config/AppConfig.swift:AppConfig.API.tryAgainLaterMaxWait`]. `AppConfig.Waits` (`moment` 20 s,
  `aMinute` 60 s, `countedMinutes` 10, `minuteStep` 5, `mostMinutes` 50, `anHour` 3600 s, `mostHours` 23)
  [`lily/Config/AppConfig+Waits.swift:AppConfig.Waits`]. `AppConfig.Chat.Attachments.mockClaimLife` (90 s) and
  `unsentDirectoryName` ("UnsentAttachments") [`lily/Config/AppConfig+Attachments.swift:AppConfig.Chat.Attachments`].
  `AppBranding.Waits.tryAgain(after:)` ("Try again in a moment." / "in about a minute." / "in about %lld
  minutes." / "in about an hour." / "in about %lld hours." / "tomorrow.")
  [`lily/Config/AppBranding+Waits.swift:AppBranding.Waits.tryAgain`]. `AppBranding.Chat.deadEndHint(_:)`,
  `failedHint(for:)` and `stopUpload` [`lily/Config/AppBranding+Chat.swift:AppBranding.Chat`].
  `AppBranding.Tournaments.Schedule.message(for:)` ("A new time can't lie that far back", reworded later the
  same day, the last polish below; the far side is
  `Forms.tooFarAhead`) [`lily/Config/AppBranding+TournamentInvites.swift:AppBranding.Tournaments.Schedule.message`].
  `DesignTokens.Symbols.stopUpload` [`lily/Config/DesignTokens+Attachments.swift:DesignTokens.Symbols.stopUpload`].
  `AppConfig.TestHost` exists in debug builds alone [`lily/Config/AppConfig+TestHost.swift:AppConfig.TestHost`].

- **2026-12-24, the last polish.** `AppConfig.Waits.longest` (a week: the longest wait a `Retry-After` is believed to name)
  [`lily/Config/AppConfig+Waits.swift:AppConfig.Waits.longest`]. `AppConfig.TimeWindow.pastHours` (23), which
  `past` is made of [`lily/Config/AppConfig+TimeWindow.swift:AppConfig.TimeWindow.pastHours`].
  `AppConfig.Chat.Attachments.mockUnsentDirectoryPrefix` ("MockUnsentAttachments-")
  [`lily/Config/AppConfig+Attachments.swift:AppConfig.Chat.Attachments.mockUnsentDirectoryPrefix`].
  `AppBranding.Forms.tooFarBack(hours:)` ("Pick a time no more than %lld hours back")
  [`lily/Config/AppBranding+Forms.swift:AppBranding.Forms.tooFarBack`], which
  `AppBranding.Tournaments.Schedule.message(for: .tooFarBack)` answers with `pastHours`
  [`lily/Config/AppBranding+TournamentInvites.swift:AppBranding.Tournaments.Schedule.message`].
  `AppBranding.Chat.deadEndHint(_:)` has the one sentence of `.refused`
  [`lily/Config/AppBranding+Chat.swift:AppBranding.Chat.deadEndHint`].
- `AppConfig.Push` since 2026-12-25: `owedRemovalsKey = "push.owedRemovals"` (the devices still to be taken off
  accounts that left this phone, `OwedDeviceRemoval` as JSON, kept through a sign-out) and
  `deviceRowLifetime: TimeInterval = 180 * .day` (how long the backend keeps a device that is not registered
  again, Laurel's `push.devices.retention`; a removal owed for longer is dropped)
  [`lily/Config/AppConfig+Push.swift:AppConfig.Push`].
- `AppConfig.Storage.Keys.installHasRun = "lily.install.hasRun"` (2026-12-25): set once this install has run
  (`InstallRecord`); what a fresh install lacks and an update keeps
  [`lily/Config/AppConfig+AuthSteps.swift:AppConfig.Storage.Keys.installHasRun`].
- Since 2026-12-25: `AppConfig.API.Paths.participant(eventId:userID:)` and `AppConfig.LaunchArguments.mockHostedGame`
  (`-mock-hosted-game`) [`lily/Config/AppConfig+Events.swift`]; `AppConfig.API.Paths.groupInvite(id:userID:)`
  [`lily/Config/AppConfig+Groups.swift`]; `AccessibilityIdentifiers.groupPendingInvites`, `pendingInvitesList`,
  `pendingInvite(_:)`, `pendingInviteWithdraw(_:)` [`lily/Config/AccessibilityIdentifiers+Groups.swift`] and
  `participantRemove` [`lily/Config/AccessibilityIdentifiers+People.swift`];
  `DesignTokens.Symbols.pendingInvites` [`lily/Config/DesignTokens+Groups.swift`];
  `AppBranding.Groups.PendingInvites` (title, the empty and failed states, `withdraw`, `invitedBy(name:)`,
  `withdrawConfirmation(name:)`), `AppBranding.Groups.leavePrivateMessage`,
  `AppBranding.People.removeConfirmation(name:)` and `removeConfirmationMessage`
  [`lily/Config/AppBranding+PendingInvites.swift`].

- **2026-12-25** (review finding XA-02). `AppConfig.Groups.pageRequestsPerAsk = 4`
  (`lily/Config/AppConfig+Groups.swift:AppConfig.Groups.pageRequestsPerAsk`); `AppBranding.Groups.discoverLookFurther`
  ("Keep looking", `lily/Config/AppBranding+Groups.swift:AppBranding.Groups.discoverLookFurther`);
  `AccessibilityIdentifiers.groupsLookFurther = "groups-look-further"`
  (`lily/Config/AccessibilityIdentifiers+Groups.swift:AccessibilityIdentifiers.groupsLookFurther`).
- Since 2026-12-26: `AppConfig.Chat.maxCatchUpPasses` (2) [`lily/Config/AppConfig+Chat.swift:AppConfig.Chat`];
  `AppConfig.Realtime.stableConnectionAge` (60 s) [`lily/Config/AppConfig+Realtime.swift:AppConfig.Realtime`].

- **2026-12-25** (step Y6b of the review's fixes). `AppConfig.API.unauthenticatedCode` and
  `AppConfig.AccountDeletion.requestAttempts` (`lily/Config/AppConfig+Profile.swift`);
  `AppConfig.Chat.Attachments.videoExportLadder: [VideoExportStep]` (replaces `videoExportPreset`), `uploadFloorBytesPerSecond`,
  `uploadStallTimeout`, and `uploadTimeout` now derived (`AppConfig+Attachments.swift`); `AppConfig.Auth
  .emailAtomMarks`, `emailWideScalars`, `emailLabelMaxLength`, `emailDomainMaxLength` (`AppConfig+Validation.swift`);
  `AppBranding.DeleteAccount.bookingsCancelled(_:)` (`AppBranding+Profile.swift`), `AppBranding.Premium
  .deletionWarningIfSubscribed` (`AppBranding+Premium.swift`), `AppBranding.Photos.cameraRefusedTitle`,
  `cameraRefusedMessage` (`AppBranding+Photos.swift`); `DesignTokens.Symbols.deletionBookingsCancelled`
  (`DesignTokens+Profile.swift`), `cameraRefused` (`DesignTokens+Attachments.swift`); `AccessibilityIdentifiers
  .errorPopupScroll` (`AccessibilityIdentifiers.swift`), `cameraRefused`, `cameraRefusedCancel`
  (`AccessibilityIdentifiers+Photos.swift`).
- **2026-12-26** (step Y8). `[lily/Config/AppConfig+Events.swift:AppConfig.Events]`: `backendReadRadiusKilometers:
  Double = 150`, `ownGamesPageSize = 50`, `pageRequestsPerAsk = 4`, `ownWriteGrace: TimeInterval = 10`;
  `[lily/Config/AppConfig+Events.swift:AppConfig.LaunchArguments.mockBegunGame]`: `"-mock-begun-game"`.
  `[lily/Config/AppConfig+Tournaments.swift:AppConfig.Tournaments.correctionWindow]`: `TimeInterval = 7 * .day`;
  `[lily/Config/AppConfig+Tournaments.swift:AppConfig.API.Paths.matchCorrection]`: `static func
  matchCorrection(id:matchID:) -> String` (`.../matches/{matchId}/correction`).
  `[lily/Config/AppConfig+Polls.swift:AppConfig.Chat.Pins.messageLifetime]`: `TimeInterval = 365 * .day`.
  `[lily/Config/AccessibilityIdentifiers+Tournaments.swift:AccessibilityIdentifiers.matchCorrect]`: `"match-correct"`;
  `[lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers.createFixedStart]`: `"create-fixed-start"`.
  `[lily/Config/AppBranding+TournamentResults.swift:AppBranding.Tournaments.Match]`: `correct` ("Correct result"),
  `correctionNotice`. `[lily/Config/AppBranding.swift:AppBranding.Events.Create.startIsFixed]`.

- **2026-12-26.** `AppConfig.Push.deviceRowLifetime` is `90 * .day` (Laurel's `push.devices.retention` P90D; this
  supersedes the 180 days of 2026-12-25) [`lily/Config/AppConfig+Push.swift:AppConfig.Push`];
  `AppConfig.Storage.Keys.owedDeviceSweeps = "lily.session.owedDeviceSweeps"`
  [`lily/Config/AppConfig+AuthSteps.swift:AppConfig.Storage.Keys`].

- **2026-12-26** (step Y7, items 2 to 6). `AppConfig.Texts.padding`, `.lineBreakers`, `.blanks` (ranges of code points)
  [`lily/Config/AppConfig+Validation.swift:AppConfig.Texts`]; `AppConfig.Feedback.maxPerDay` (5)
  [`lily/Config/AppConfig+Feedback.swift:AppConfig.Feedback`]; `AppConfig.Moderation.maxReportsPerDay` (20)
  [`lily/Config/AppConfig+Moderation.swift:AppConfig.Moderation`]; `AppConfig.Coaches.maxProposalsPerDay` (3),
  `reviewPagesPerAsk` (3), `nextFreeHintLifetime` (a minute) [`lily/Config/AppConfig+Coaches.swift:AppConfig.Coaches`];
  `DesignTokens.Symbols.appsOwn` [`lily/Config/DesignTokens+Inbox.swift:DesignTokens.Symbols`];
  `AppBranding.Inbox.appsOwnMark` [`lily/Config/AppBranding+Inbox.swift:AppBranding.Inbox`];
  `AppBranding.Moderation.reportPerson` [`lily/Config/AppBranding+Moderation.swift:AppBranding.Moderation`];
  `AccessibilityIdentifiers.inboxReportSender`, `inboxBlockSender`
  [`lily/Config/AccessibilityIdentifiers+Inbox.swift:AccessibilityIdentifiers`], `profileReport`, `profileBlock`
  [`lily/Config/AccessibilityIdentifiers+People.swift:AccessibilityIdentifiers`].

- **2026-12-26, later (part 11, track t2).** `AppConfig.Events.maxStartMovesPerDay` (6, the backend's cap on moves
  of a game's start in a day, which the mock mirrors) and `placeNameTimeout` (5 s, how long a save waits for a
  spot's name) [`lily/Config/AppConfig+Events.swift:AppConfig.Events`]; `AppConfig.Groups.mineGameRoomsWindow`
  (30 days: Mine lists a game's room that long after its start)
  [`lily/Config/AppConfig+Groups.swift:AppConfig.Groups`]; `AppConfig.Lists.snapshotQuiet` (2 s of quiet before a
  chat line's change of Mine is written) [`lily/Config/AppConfig.swift:AppConfig.Lists`];
  `AppConfig.Events.Editing.minimumLeadTime` is removed: `startMargin` is a tournament edit's margin too
  [`lily/Config/AppConfig.swift:AppConfig.Events.Editing`]; `AppBranding.People.gone`
  [`lily/Config/AppBranding+People.swift:AppBranding.People`]. The catalog lost "Couldn't find this place" and its
  body, renamed "%lld+ going" to "%lld+ joined" and gained the start allowance's three strings and the team
  refusal's two.

## Invariants

- Every top-level declaration in all 138 files is `nonisolated`: the four root enums and every `extension`
  (148 files since Phase 4 of 2026-12-12: `grep -c nonisolated` is 71 across the 29 `DesignTokens*` files and 1
  in each of the 33 `AccessibilityIdentifiers*` files, counted that day with its ten files, and no file of the
  directory is without the word; before it
  `grep -c nonisolated` is 69 across the 28 `DesignTokens*` files and 1 in each of the 30
  `AccessibilityIdentifiers*` files, counted 2026-12-12 with the thirteen files of Phase 3; 65 across 25 and 1
  in each of 26 with the fifteen files of Phase 2, 2026-12-11; 58 across 21 and 1 in
  each of 22 with the eleven files of that date's Phase 1;
  `grep "^extension\|^enum\|^struct" lily/Config/AppBranding*.swift` returns nothing). No `Sendable`, `@MainActor` or
  other isolation annotation appears in the directory.
- `AppConfig` is only `static let` constants and pure `static func` builders (`lily/Config/AppConfig.swift:AppConfig`).
  `baseURL` is local only under `#if DEBUG && targetEnvironment(simulator)`; `sendsLocalUserHeader` and
  `LaunchArguments.isHonored` are `true` only under `#if DEBUG`; the four `FeatureFlags` are plain `true` in every
  configuration (since 2026-12-19 a fifth, `premium`, is not: `Build.configuration != .release`);
  `Build.configuration` is `.release` only when neither `DEBUG` nor `STAGING` is set.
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
- The meeting point, the invitation and the app's own links (2026-12-11, Phase 2). `Coaches.meetingPointLimit`
  and `invitationLimit` are counted in code points on the trimmed text, as the backend counts them, where the
  limits above are counted in UTF-16 units: an emoji counts once, the spaces around the text not at all. A
  meeting point over its limit is the draft's `.meetingPointTooLong`, apart from the place's own issues
  (`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.meetingPointIssues`). An invitation over its limit
  is not sent, and a usual text is offered for keeping only while the generated line, the line break and that
  text fit the limit together (`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.canSend`,
  `ApproveInvitation.offersSavingUsual`); the mock refuses a text over the limit as the backend does,
  `.bookingActionFailed` on an approval and `.coachUpdateFailed` on the usual text
  (`lily/Features/Coaches/Implementations/MockCoachRepository+Bookings.swift:MockCoachRepository.approve(id:message:)`,
  `lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.saveInvitation(_:)`).
  `API.Paths.myCoachInvitation` derives from `myCoach`, like every nested path. A URL is one of the app's links
  only as `AssociatedLinks.scheme` on `AssociatedLinks.host`, in whatever letter case, with no port and no
  credentials (`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)`); the two are declared
  once, so a group chat's invite link and a coach's share link stand on one host. `InviteLinks.redacted` is
  what an invite link or its token prints as, the token being a secret; `CoachLinks` has no such stand-in,
  since a coach's id is none, and `coachIDPattern` is matched against the whole of the path's last segment as
  written, so nothing but an id reaches a request path or a log line
  (`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.isCoachID(_:)`).
  `AccessibilityIdentifiers.sayHelloLine(_:)` is built from the line's raw value, which names the line in log
  lines too and never carries its words (`lily/Features/Coaches/Models/HelloLine.swift:HelloLine`).
- A session's new time and its notes (2026-12-12, Phase 3). `Coaches.notesSummaryLimit` and
  `notesHomeworkLimit` are counted in code points on the trimmed text, as the backend counts them, like the
  meeting point's and the invitation's: a summary of a thousand emoji is within the limit, a blank homework is
  none and counts nothing (`lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.issues`).
  The five paths derive from `API.Paths.booking(id:)`, and the two answers' from `bookingProposal(id:)`, so a
  change of the bookings' prefix moves all of them. `bookingProposal(id:)` and `bookingNotes(id:)` each serve
  two methods, the write and its `DELETE`. `Symbols.newTime` is the one glyph of a new time wherever one is
  marked: the action, the card, the lists' rows and the coach's grid. The copy of `Coaches.NewTime` that
  repeats another enum's words reads that enum (`SessionProposals.proposes(_:)`, `insteadOf(_:)`,
  `Inbox.accept`, `Inbox.decline`, `Review.notNow`), so the session's page and the lists cannot word a
  proposal differently. `SessionProposals.waiting(_:for:as:)` picks its key by the reader's `BookingRole`,
  and a role that is not `.coach` reads the booker's key.
- Session packs (2026-12-12, Phase 4). The limits are the backend's and have one home: the offer's and the
  draft's rules, the mock and the copy all read `Coaches.packsPerOffer`, `packSessionsRange`,
  `pendingPacksLimit` and `maxPackRequestsPerDay`, so a pack that passes on the device is not refused by a
  mock run for a number, and a changed limit changes the words that name it
  (`CoachPacks.message(for:)` names the range, `.tooManyPackRequests`' copy the waiting cap). The seven pack
  paths are strings built from a coach's and a pack's id, six of them from `coachPack(coachID:id:)` or
  `coachPacks(coachID:)`, so a pack is always addressed under its coach, as the backend stores it;
  `myPacks` hangs off `me`. `API.notFoundStatus` is read in one place, the rule that tells a route that is
  missing from a thing that is not found (`APIError.saysTheRouteIsMissing`): the status alone never means "no
  packs". `Push.Payload.packID` is the one new payload key, and a pack's push has no kind of its own: it is
  muted and worded in Settings with the bookings' `bookingUpdate`. Copy: what both sides of a pack say in the
  same words lives once, in `PlayerPacks`, and `CoachPacks` passes it on (`left(_:of:)`, `close`,
  `closeTitle`, `keepPack`), so the two panes cannot word a pack's count or its close differently; the two
  close messages differ on purpose. Since 2026-12-13 a pack's terms ("%lld sessions for %@") and what it
  saves ("save %@") have one wording each on both sides, both in `PlayerPacks`; until then the saving had
  two, "save %@" to the player and "saves %@" to the coach, on purpose, and the coach's is gone with its key.
  `PlayerPacks.sessionLine(packOf:for:)` picks its key by the reader's `BookingRole`, and a role that is not
  `.coach` reads the booker's key; `PackUpdate.open(_:)` answers Coaching's words for `.coaching` and "Open my
  sessions" for both other panes, since a pack's tap never lands on Find. Every count in the new copy is an
  interpolated number with plural variations in the catalog (`packOf`, `sessionsFor`, `left`,
  `fromYourPack`, `sessionLine`); `left(_:of:)` hands the pack's size over already worded in the app's locale
  (`AppLocale.locale`), the one place these files read a locale, and every price and percent arrives worded.
  `CoachPacks.message(for:)` is an exhaustive switch with no `default`, so a new `OfferPackDraft.Issue` does
  not compile until it has words. Identifiers: a pack's row in the editor is named by its number in the
  draft, everything else of a pack by the pack's id (`clientPackId`, a lower-case UUID), and a pack's row on a
  coach's page by the offer's id and the pack's size, which is unique within an offer
  (`lily/Config/AppConfig+Packs.swift`, `lily/Config/AppBranding+CoachPacks.swift`,
  `lily/Config/AppBranding+PlayerPacks.swift`, `lily/Config/AppBranding+PackUpdates.swift`,
  `lily/Config/AccessibilityIdentifiers+CoachPacks.swift`,
  `lily/Config/AccessibilityIdentifiers+PlayerPacks.swift`).
- `AppBranding`: every localized member is a computed `static var` or a `static func`, never `static let`; the fifteen
  `static let`s (fourteen until Phase 2 of 2026-12-11) are non-localized constants (`name`,
  `Events.separatorGlyph = "·"`, `Events.captionSeparator`,
  `Events.Create.coordinateFormat = "%.4f, %.4f"`, `Inbox.title`, `Tournaments.Match.scoreSeparator = "–"`,
  `Tournaments.Standings.rank = "#"`, `Standings.difference = "+/-"`, eight until 2026-12-07, and the coaches'
  four separators since: `Coaches.Schedule.dayTimeSeparator` and `clockSeparator`, `Coaches.Hours.rangeSeparator`
  and `listSeparator`, what stands between two parts that are the system's wording; and, 2026-12-10,
  `Events.listSeparator` and `lineHolder`; and, 2026-12-11 (Phase 2), `Coaches.ApproveInvite.lineBreak`, the
  line feed between an invitation's generated line and the coach's usual text)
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
  `DisplayName.tooLong(limit:)` over `AppConfig.DisplayName.length.upperBound`; since 2026-12-11 (Phase 2) a
  meeting point that is too long reads `Coaches.MeetingPoint.tooLong`, the shared `Forms.tooLong(limit:)` over
  `AppConfig.Coaches.meetingPointLimit`, and the hints under the invitation's field and the "Say hello" field
  are the same `Forms.tooLong(limit:)`, built by their views over `Coaches.invitationLimit` and
  `Chat.messageMaxLength`),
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
  first also by `LilyCoachesTests`; `filter-line` itself and `loading-space` are mirrored by no test (since
  2026-12-13 `active-filter-open` and `active-filter-reset` are mirrored by `LilySmokeTests+Filter`,
  `+ActiveFilter` and `LilyCoachesTests+ActiveFilter`, and `active-filter` by no test);
  `tournament-detail-map` and `event-detail-map` are mirrored by `LilySmokeTests+MapPages`, which also launches
  with the literal `-mock-shared-venue`, as `LilyIPadTests+Map` does (2026-12-10);
  of the identifiers of 2026-12-11, `LilyUITestCase+CoachDoors` (`CoachDoorIDs`) mirrors the door's and the
  flow's (`coach-become-card`, `coach-become-not-now`, `profile-coaching`, `coach-wizard-intro`,
  `coach-preview-card`, `coach-preview-hours`, `coach-preview-edit-offers`, `coach-wizard-done`,
  `coach-done-block-days` and `coach-done-open`), `LilyCoachBookingTests+Session` (`SessionPageIDs`) a session's
  page (`session-page-status`, `-person`, `-map`, `-timeline`, `-cancel`, `-approve` and `-decline`, the three
  `session-action-` buttons, the steps `session-step-requested`, `-waiting`, `-confirmed` and `-reminder`,
  `next-session` and `next-session-open`), `LilyCoachBookingTests` the prefix `session-message-`,
  `LilySmokeTests+NextSession` (`HomeSessionIDs`) `next-session`, `next-session-open` and `session-page-status`,
  and `LilyCoachingTests+Pane` (`CoachingPaneIDs`) the pane's (`coaching-requests-count`, `coaching-today`,
  `coaching-no-sessions-today`, `coaching-week-line`, the prefixes `coaching-today-` and `coaching-open-`, and
  `session-page-status`); `coach-preview-edit-profile`, `coach-preview-edit-hours`, `coach-done-notifications`,
  `session-page-rate`, `session-page-note`, `session-step-ended`,
  `next-session-directions` and `coaching-zone-note` are mirrored by no test (`next-session-message` stood
  among them until Phase 2 of that date, since when `BookingCardIDs`, below, mirrors it);
  of the identifiers of Phase 2 (2026-12-11), `lilyUITests/LilyUITestCase+RequestSent.swift` (`RequestSentIDs`)
  mirrors `request-sent-summary`, `request-sent-status`, `request-sent-done`, `say-hello`, `say-hello-field`,
  `say-hello-send` and the three `say-hello-line-` chips; `lilyUITests/LilyUITestCase+ApproveInvite.swift`
  (`ApproveInviteIDs`) the sheet's five; `lilyUITests/LilyUITestCase+BookingCards.swift` (`BookingCardIDs`)
  the prefixes `booking-update-`, `booking-directions-` and `booking-calendar-`; and
  `lilyUITests/LilyCoachesTests+Link.swift` (`CoachContactIDs`) `coach-meeting-point`,
  `coach-page-meeting-point`, `session-page-meeting-point`, `coach-page-share`, `coach-done-share` and the share
  sheet's five, with the launch argument `-open-url` as a literal; `request-sent`, `coach-preview-place` and
  `coaching-share` are mirrored by no test;
  of the identifiers of Phase 3 (2026-12-12), `lilyUITests/LilyCoachBookingTests+NewTime.swift` (`NewTimeIDs`)
  mirrors the page's three (`new-time-current`, `new-time-selection`, `new-time-propose`) and the card's eight
  from `session-proposal` to `session-proposal-withdraw`, with the action `session-action-new-time`, which
  `sessionPageAction(_:)` builds from the new case's raw value, `new-time`
  (`lily/Config/AccessibilityIdentifiers+Session.swift:AccessibilityIdentifiers.sessionPageAction(_:)`);
  (of the identifiers of Phase 4, 2026-12-12: `lilyUITests/LilyCoachesTests+Packs.swift` (`PlayerPackIDs`)
  mirrors the booking side's but `pack-request-sent` and the card's own `my-pack-<id>`, with Marta's two rows
  `coach-page-pack-<offer id>-5` and `-10` and the two seeded pack ids as literals;
  `lilyUITests/LilyCoachingTests+Packs.swift` (`CoachingPackIDs`) the coach's side but the editor's sessions,
  currency, remove and note, with Piotr's and Mia's pack ids; `lilyUITests/LilyCoachBookingTests+PackCards.swift`
  (`PackToldIDs`) the prefix `pack-update-`;)
  `lilyUITests/LilyCoachBookingTests+Notes.swift` (`SessionNotesIDs`) all eleven of the notes;
  `lilyUITests/LilyCoachBookingTests+ToAnswer.swift` (`SessionProposalIDs`) `sessions-to-answer`,
  `sessions-to-answer-count` and the prefixes `proposal-answer-` and `session-card-notes-`; and
  `lilyUITests/LilyCoachingTests+Recent.swift` (`CoachingRecentIDs`) `coaching-recent` and the prefix
  `coaching-recent-row-`; `session-proposal-taken-first`, `coaching-recent-more`, `coaching-recent-less` and
  the state `coach-hours-proposed-` are mirrored by no test. The panes' titles are no identifiers:
  `lilyUITests/LilyUITestCase+CoachPanes.swift` (`CoachPane`) mirrors the three names and the separator
  between a name and its count, `Events.captionSeparator`, as the literal " · ";
  `createGroup` is the group row of both the event
  and the tournament form; `message(clientID:)` is stable across the optimistic-to-stored swap.
- **2026-12-13.** `AppConfig.AssociatedLinks.host` is never the API's base URL: a link is a place to send a
  person, and the site answers it with a page; `acceptedHosts` must list exactly the `applinks:` domains of
  `lily.entitlements`, or the system opens the app with a link the app then refuses (or the reverse)
  [`lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks.acceptedHosts`]. `areaDecimals` mirrors
  Laurel's `coaches.area-decimals`: the mock's save, the flow's last look and the check of a save whose answer
  was lost round by it (`lily/Features/Coaches/Models/CoachDraft+Spot.swift`)
  [`lily/Config/AppConfig+CoachArea.swift:AppConfig.Coaches.areaDecimals`]. `cardControlStackGap` is no less than
  `cardControlGap` and, at the default type size, more than a capsule's tap room reaches past it over and
  under, so neither room touches the other capsule; `markLineRadius` is more than half of one line's height
  and less than half of two lines' [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.cardControlStackGap`,
  `DesignTokens.Layout.markLineRadius`]. `typeBubbleFormDiameter` is small enough that a form's row holds the
  folded head ("any" and three) in one line on a phone [`lily/Config/DesignTokens+TypeBubbles.swift:DesignTokens.Layout.typeBubbleFormDiameter`].
  `wrapping(_:)` changes only what is drawn: the criteria joined by `captionSeparator` stay what VoiceOver
  reads and what tests compare [`lily/Config/AppBranding+FilterLine.swift:AppBranding.Events.Filter.wrapping(_:)`]. The
  new extension files are `nonisolated extension`s, like every other.
- **2026-12-14.** A quiet card control is told from a status mark by its tokens: `cardControlFill` and
  `cardControlRim` are above zero (a mark has no fill), and a control of one line (a subheadline line plus
  twice `cardControlVerticalPadding`, 32 pt at the default size) is taller than a mark of one line (a footnote
  line plus twice `markVerticalPadding`) [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Opacity.cardControlFill`,
  `DesignTokens.Layout.cardControlVerticalPadding`]. `typeBubbleLabelMinimumScale` is small enough for the
  longest one-word sport name of any of the seven languages in the smallest bubble a phone draws (four across
  the narrowest form row), with a step to spare, since a text is shrunk in steps
  [`lily/Config/DesignTokens+TypeBubbles.swift:DesignTokens.Layout.typeBubbleLabelMinimumScale`]. There is one key for
  a place that is not yet agreed, "Place to be agreed"
  [`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Place.toBeAgreed`].
- **2026-12-15.** The wait and the fade of an arriving section are parts of the settle: `cardsSettleArrival`
  is defined as the rest of `cardsSettle` after `cardsSettleArrivalDelay`, so the section is whole when the
  cards stand, and the wait is the longer of the two (the cards are most of their way before it shows).
  `lineCapsuleSlack` is a hair, far from a second line's height. `paneFoot` is one number for the page's
  padding and for the settle's rule; a page that pads its column's foot by another amount passes that amount
  as `over:` [`lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Duration.cardsSettleArrival`, `DesignTokens.Layout.lineCapsuleSlack`,
  `DesignTokens.Layout.paneFoot`].
- **2026-12-15/16 (improvements).** `requestSheetGrowth` is a wait in time, not a reading of the sheet: the
  system's growth is time-based, and a shorter wait would show the landing's work inside it. `foldClipRoom`
  equals the spacing between a section's cards and its controls, which is why the clip ends where "Show
  more" begins [`lily/Config/DesignTokens+Coaches.swift:DesignTokens.Duration.requestSheetGrowth`, `lily/Config/DesignTokens+SessionCards.swift:DesignTokens.Layout.foldClipRoom`].
- **2026-12-18, a role key for the client's answer.** "Waiting for %@'s answer" was written for the booker,
  who reads the coach's name, and its Russian, Ukrainian and Polish values name the part ("the coach's
  answer"). Given the client's name for the coach's side of a proposed time, it told a coach they waited for
  "coach <client>". The rule of `AGENTS.md` applies: a key shared by two roles with different grammar gets a
  role key with an explicit `en` value. So `awaitingClient(_:)` reads "Waiting for %@'s answer (client)",
  English the same words, the three languages naming the client
  [`lily/Config/AppBranding+Session.swift:AppBranding.Coaches.Session.awaitingClient(_:)`].
- **2026-12-18.** The two waiting steps share one identifier, so a walk finds the line whoever is waited for
  [`lily/Config/AccessibilityIdentifiers+Session.swift:AccessibilityIdentifiers.sessionPageStep(_:)`].
- **2026-12-19, Premium.** The product ids are a contract with Laurel and the store: `productIDs` names the same
  two, in the same order, as Laurel's `premium.apple.product-ids` and `lilyTests/Premium/Premium.storekit`, and
  the first is the plan the offer opens on. No price stands in this directory: every amount on the offer is the
  store's string, handed to the copy as `%@` (`byTheMonth(_:)`, the four billing sentences), and the
  member number is handed as text already padded (`memberNumber(_:)`). `saving(_:)` words the share by the
  app's locale outside the key ("Save %@"), and `milestoneTitle(_:)` is one key with `%lld`, the four
  milestones taking one plural form in every language the app ships. `-mock-premium` only matters with the mock
  data, and `FeatureFlags.premium` is off in Release alone
  [`lily/Config/AppConfig+Premium.swift:AppConfig.Premium.productIDs`,
  `lily/Config/AppBranding+Premium.swift:AppBranding.Premium.saving(_:)`, `AppBranding.Premium.milestoneTitle(_:)`].
- **2026-12-22, photos.** The sizes and caps are a contract with Laurel: the sides, the four byte caps and the
  ten photos of `AppConfig.Media` mirror Laurel's `media` block, so a photo that passes on the device is never
  refused for its size, and the five paths are the contract's
  (`~/.claude/projects/<project>/groups-plan/avatars-photos-plan.md`). The small copy's side is also
  what a circle is judged by: `AvatarCircle` asks for the photo itself only where its pixels exceed
  `avatarThumbnailDimension`. `decodeSides` is ascending and its last entry is the largest decode there is.
  `reorderHold` must stay under the system's hold for a context menu, or a tile could never be carried.
  `AppBranding.Photos` words its counts with `%lld` keys; `add(_:)` picks between two keys by the count and
  `removeOne` reads `remove`, so the two can never differ
  [`lily/Config/AppConfig+Media.swift:AppConfig.Media`, `lily/Config/AppBranding+Photos.swift:AppBranding.Photos.add(_:)`].
- **2026-12-23.** `signInRuleActionRoomOffset` follows the two gaps it is reckoned from: the rule's line stands
  `Spacing.md` under the password field (the fields' stack) and `Spacing.xl` over the submit (the form's
  column), so a 44 pt room centred that far down reaches 8 pt over the line and 20 under it, clear of both; a
  change to either gap moves it with them. `AppConfig.Events.maxHostedUpcoming` must equal Laurel's
  `events.max-hosted-upcoming`: the popup's number and the mock's rule both read it.
- **2026-12-23.** `AppConfig.TimeWindow.future < backendFuture` and `past < backendPast`: the forms' window lies
  strictly inside the backend's, a day short ahead and an hour short behind, so a draft the forms accept is one
  the backend takes on a clock that is somewhat off
  [`lily/Config/AppConfig+TimeWindow.swift:AppConfig.TimeWindow`]. `backendPast` and `backendFuture` change only
  with Laurel's `application.yaml` (`time-window.*`).

- **2026-12-24.** `AppConfig.TestHost` is declared inside `#if DEBUG`; outside it the name is declared
  unavailable, so a release build that names the test host, and a `TestHost` declared for every configuration,
  both fail to compile [`lily/Config/AppConfig+TestHost.swift:AppConfig.TestHost`]. `keptFrom`, `keptUntil`,
  `backendPast` and `backendFuture` change only with Laurel's `application.yaml` (`time-window.*`);
  `mockClaimLife` only with its `chat.attachment-claim-ttl`.

- **2026-12-25.** `uploadTimeout` is the larger of `videoMaxBytes` and `fileMaxBytes` over `uploadFloorBytesPerSecond`
  (800 s): below the fifteen minutes a ticket's link lives, above `uploadStallTimeout` (30 s).
  `videoExportLadder` is 1280x720, 960x540, 640x480, each with its frame, then medium quality with none, in that
  order. `requestAttempts` is 3.
- **2026-12-26.** `AppConfig.Events.filterRadiusRangeKilometers.upperBound` equals `backendReadRadiusKilometers`
  (Laurel's `ranking.read-radius-km`), and `AppConfig.Coaches.Filter.distanceRangeKilometers.upperBound` is no more
  than it. `ownGamesPageSize` is Laurel's `events.joined-page-size` and `past-page-size`; `correctionWindow` its
  `tournaments.correction-window`; `Pins.messageLifetime` its `chat.retention`. The leave confirmation of a group
  reads "You'll leave its events and tournaments, and the ones you host or run in it will be cancelled."
  (`AppBranding+PendingInvites.swift`).

- **2026-12-26.** `AppConfig.Texts` holds what Laurel's `Texts.stripped`, `TextFolding.breaksItsLine` and
  `TextFolding.isBlankByItself` hold, as printed by its compiled classes; `TextRulesOracleTests` fails when one
  of the three drifts [`lily/Config/AppConfig+Validation.swift:AppConfig.Texts`].
- **2026-12-26 (part 11).** New: `AppConfig.Chat.mockDeletedIDsPerPage` (200, the backend's
  `chat.deleted-ids-per-page`) [`lily/Config/AppConfig+Chat.swift`], `AppConfig.Chat.Attachments.
  maxConcurrentPreparations` (2) [`lily/Config/AppConfig+Attachments.swift`], `DesignTokens.Symbols.
  deletionPacksClosed` (`playerPack`) [`lily/Config/DesignTokens+Profile.swift`], `AppBranding.DeleteAccount.
  packsClosed(_:)` ("%lld session packs and pack requests will be closed", plural forms in seven languages)
  [`lily/Config/AppBranding+Profile.swift`]. Removed from the catalog: "The terms of use changed".

## Side Effects

- `AppConfig.Logging.subsystem` reads `Bundle.main.bundleIdentifier` at static initialisation (fallback `"iris.lily"`):
  the only runtime environment read in the directory (`lily/Config/AppConfig.swift:AppConfig.Logging`).
- Every `AppBranding` member performs a catalog lookup at access time: `localized(_:)` reads the process-global
  `AppLocale.current` and calls `String(localized:bundle:locale:)` (`lily/Core/Localization/Localized.swift:localized`).
  No file in the directory touches `UserDefaults`, `FileManager`, `ProcessInfo`, `CommandLine` or `Date()`; the two
  formatters are `AppBranding.Interests.summary(of:)`, which joins the sports' names through Foundation's list format
  style in `AppLocale.locale` (2026-12-01; `lily/Config/AppBranding+Interests.swift:AppBranding.Interests.summary(of:)`),
  and, since 2026-12-11, `AppBranding.Coaches.segmentTitle(_:waiting:)`, which formats the count beside a pane's
  title as a number in the same locale
  (`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.segmentTitle(_:waiting:)`),
  and nothing else reads a `Locale`.
- `DesignTokens` and `AccessibilityIdentifiers`: none; `TabBar.symbolWeight` and the badge constants are plain values, not built `UIImage`s (building is `TabBadgeRenderer`'s).
  `#if DEBUG`, `#if DEBUG && targetEnvironment(simulator)`, `#if DEBUG || STAGING` and `Build`'s
  `#if DEBUG` / `#elseif STAGING` / `#else` select values at build time only.
- The files of Phase 2 (2026-12-11) add none. `AppBranding.Coaches.ApproveInvite.greeting(name:day:time:place:)`
  is handed its day and time already worded, so it reads no `Locale` and no clock
  (`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.init(booking:usualText:format:)`);
  `AssociatedLinks`, `CoachLinks` and `QRCodes` are plain values: judging and spelling a link is
  `AssociatedLink`'s, drawing a code `QRCodeImage`'s, and no link, token or coach id is logged from this
  directory.
- The files of Phase 3 (2026-12-12) add none. Every time in the new copy is handed over already worded
  (`NewTime.current(_:)`, `SessionProposals.proposed(_:)`, `Notes.stamp(_:isEdited:)`), so nothing here reads
  a `Locale` or a clock; the five paths are strings built from a booking's id.
- The files of Phase 4 (2026-12-12) add none either. One member reads the app's locale to word a number,
  `PlayerPacks.left(_:of:)` (`AppLocale.locale`, for the pack's size); nothing reads a clock, a pack's id or
  a coach's id is never logged from this directory, and the seven pack paths are strings built from two ids.
- The files of 2026-12-19 (Premium) add none. One member reads the app's locale to word a number,
  `AppBranding.Premium.saving(_:)` (the percent, `AppLocale.locale`); `FeatureFlags.premium` reads
  `Build.configuration`, a value chosen at build time; nothing reads a clock, and the two Premium paths are
  constants under `/api/me`.
- The files of 2026-12-22 (photos) add none: constants, copy through `localized(_:)`, and paths that are constants
  or built from a photo's id; nothing reads a clock or a `Locale`.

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
  `theSentenceTakesStandInsForItsBoldRuns` the stand-ins (until Phase 2 of 2026-12-11
  `lilyTests/Chat/BookingRequestRowTests.swift` also pinned `Notice.requested(by:offer:)` as a system row's
  line; that expectation left the test, `theRowMarksTheCoachesListsStale` since, a session's rows being cards
  and the one still drawn as a line reading `BookingUpdate.updated`); `Review.report` is read by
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
  and `atLeastJoined(_:)` in English ("Anywhere", "10+ joined"); `lilyTests/Coaches/CoachFilterLineTests.swift`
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
  The values of 2026-12-11 (the ways into coaching, a session's own page, the Coaching pane read top-down) have
  no config suite either (all suites named here are under `lilyTests/Coaches/`). Of the knobs:
  `CoachDoorWaitTests` sleeps on `Coaches.doorAskWait` by name (`anAskWaitsForTheAnswerOnlySoLong`,
  `settlingAgainDoesNotProlongTheWait`); `CoachDraftPreviewTests.theDraftIsDrawnAsASaveWouldStoreIt` reads
  `draftPreviewID`; `CoachDoorHintsTests.aCardPutAwayStaysAwayForThatCallerAlone` and
  `aGuestsAnswerIsKeptApartFromEveryAccounts` pin `Lists.coachDoorSnapshot` by the files it names
  (`coach-door.u-1.json`, `coach-door.guest.json`);
  `SessionTimelineTests.aConfirmedSessionAheadShowsItsReminderWhileItIsStillToCome` pins `reminderLead` by its
  value (the reminder an hour before the start). Of the copy:
  `CoachesSegmentTitleTests.whatWaitsOnAPaneIsCountedAfterItsName` pins `segmentTitle(_:waiting:)` ("Coaching ·
  2"); `SessionTimelineTests.eachSideReadsTheStepsInItsOwnWords` the steps' words for both sides and
  `aCancelIsWordedForTheSideThatReadsIt` the four answers of `SessionPage.cancelled(by:for:)`;
  `CoachingWeekLineTests.theLineCountsTheWeeksSessionsAndThePeopleNewToTheCoach` and
  `aPartWithNothingToSayIsLeftOut` the two plurals in English ("4 sessions", "1 session", "2 new clients", "1
  new client"); `CoachDoorHintsTests.theProfilesRowFollowsWhatTheBackendSaidOfTheCaller` the profile row's two
  titles ("Coach on iskra", "My coaching"). The flow's three page titles are read as literals by
  `lilyUITests/LilyUITestCase+CoachDoors.swift` (`CoachDoorIDs`), "To answer" and "Nothing to answer" by
  `lilyUITests/LilyCoachingTests` and its `+Pane` file, and the identifiers are mirrored as the Invariants list
  them (`./scripts/ci.sh ui`). No test reads `Symbols.coaches` or any of the twelve tokens of the three new
  `DesignTokens` files, which are checked as rendered, nor `SessionPage.open`, `NextSession.caption`,
  `Dashboard.zoneNote(_:)` or the end page's rows by name. `./scripts/ci.sh lint` checks the 48 new strings
  against the catalog, and that the ten keys that left are gone from it (an unused key fails the check).
  The values of Phase 2 (2026-12-11: a request that was sent, the invitation, the chat's cards, the meeting
  point and a coach's page passed on) have no config suite either (the suites named here are under
  `lilyTests/Coaches/` unless a path says otherwise). Of the knobs and the route:
  `CoachMeetingPointTests.theMeetingPointIsHeldToItsLimit` pins `meetingPointLimit` at 120 and
  `invitationLimit` at 600, counts the meeting point in code points on the trimmed text and pins
  `MeetingPoint.tooLong` as `Forms.tooLong(limit:)` over the first; `ApproveInvitationTests.theLimitIsTheBackends`
  and `aUsualTextIsOfferedOnlyWhileTheNextInvitationFitsWithIt` judge an invitation by `invitationLimit`,
  `ApproveInviteViewModelTests.aBlankOrOverlongTextIsNotSent` the sheet, and
  `MockInvitationRulesTests.aMessageOverTheLimitApprovesNothing` and `theUsualTextsRefusals` the mock;
  `ApproveInviteRequestTests.theUsualTextIsPutWithItsTextOrWithAnEmptyBody` pins `Paths.myCoachInvitation` as
  `PUT /api/me/coach/invitation`; `lilyTests/Navigation/AssociatedLinkTests.swift` pins `AssociatedLinks.scheme`
  and `host` by value (`aLinkIsSpelledOnTheAssociatedHostAndTakenBack`) and what the two admit
  (`anHttpsURLOnTheAssociatedHostIsOneOfTheAppsLinks`, `anythingElseIsNoLinkOfTheApps`,
  `whatFollowsTheHostIsHandedOverAsWritten`); `CoachShareLinkTests` pins `CoachLinks.pathPrefix` and
  `coachIDPattern` by their effect (`theLinkOfACoachIsTheHostsCoachPathAndTheirId`,
  `anIdNoLinkCanCarryHasNoLink`, `theOneShapeIsAcceptedAndGivesItsId`, `anythingElseIsNoCoachLink`,
  `aTrailingLineBreakIsNoPartOfAnId`: an id of 128 characters is one, of 129 none);
  `CoachShareViewModelTests.theCodeIsDrawnOnTheDeviceFromTheLink` reads `QRCodes.pixelsPerModule`, and
  `copyPutsTheLinkOnThePasteboardAndConfirmsInPlace` sleeps on `AssociatedLinks.copiedDuration`, as the test of
  the same name in `lilyTests/GroupChats/GroupChatInviteLinkViewModelTests.swift` does;
  `RequestSentModelTests.blankWordsAndTooManyAreNotSent` and
  `aRefusalThatNamesNoWaitPausesForTheChatsOwnAndAnyOtherFailurePausesNothing` hold "Say hello" to
  `Chat.messageMaxLength` and `Chat.rateLimitCooldownFallback`. No test reads `QRCodes.correctionLevel`. Of the
  copy: `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage` asks `Become.message(for:)` of every
  issue, `.meetingPointTooLong` among them, and
  `CoachMeetingPointEditingTests.theFlowsPlacePageHoldsNextWhileTheMeetingPointIsTooLong` reads that message
  on the place page; `ApproveInvitationTests.theGeneratedLineNamesThePersonTheDayTheTimeAndThePlace` pins
  `ApproveInvite.greeting(name:day:time:place:)` in English by its head and its tail, and, with
  `theFieldOpensOnTheGeneratedLineThenTheUsualText`, `lineBreak` between that line and the usual text;
  `lilyTests/Chat/BookingUpdateCardTests.swift` (`theCardSaysWhatHappenedAndOnACancellationWhoCalledItOff`)
  pins `BookingUpdate.youCancelled(offer:)` ("You cancelled Private lesson") beside the three captions and the
  sentence the card takes from `Coaches.Notice`; `lilyTests/Chat/BookingUpdateRowTests.swift`
  (`anUpdateThisBuildCannotNameReadsAsOneLineAndAnyMarksTheCoachesListsStale`) `BookingUpdate.updated`
  ("Session updated"); `RequestSentModelTests.theReadyLinesAreThreeAndNamedForIdentifiersAndLogs` that the
  three ready lines differ, their raw values and the builder `sayHelloLine(_:)`
  (`say-hello-line-what-to-bring`). The other titles and button texts are read as literals by the UI tests
  (`./scripts/ci.sh ui`): "Request sent" by `lilyUITests/LilyUITestCase+RequestSent.swift`, "It's my first
  session" and "Write to Lena…" by `LilyCoachBookingTests+RequestSent.swift`, "Approve and invite" by
  `LilyUITestCase+ApproveInvite.swift` and the head of the greeting by `LilyCoachingTests+ApproveInvite.swift`,
  "Share your coach page" and "Copied" by `LilyCoachingTests+Share.swift`, and "Add to calendar", what the
  card's `BookingUpdate.calendar` is read aloud as, by `LilyUITestCase+BookingCards.swift`; the identifiers are
  mirrored as the Invariants list them. No test reads `MeetingPoint.spoken(_:)`, `Share.scanHint`,
  `Share.codeLabel`, `RequestSent.sent`, `ApproveInvite.fieldTitle(_:)`, `confirmationNote`, `saveUsual` or
  `removeUsual` by name, nor any of the nine tokens of the four new `DesignTokens` files, which are checked as
  rendered. `./scripts/ci.sh lint` checks the new strings against the catalog.
  The values of Phase 3 (2026-12-12: a session's new time and its notes) have no config suite either, and
  `CoachesConfigTests.theLimitsMirrorTheBackendsKnobs` and `theRoutesAreThePlans` were not extended with them.
  Of the knobs and the routes: `SessionNotesDraftTests.theLimitsAreCountedInCodePointsOfTheTrimmedText` reads
  `notesSummaryLimit` and `notesHomeworkLimit` (a summary of that many tennis balls is valid; neither value is
  pinned as a number); `lilyTests/Coaches/SessionChangeRequestTests.swift` pins the five paths through
  `RemoteBookingRepository`: `aNewTimeAndItsAnswersUseTheirRoutes` (`POST /api/bookings/b1/proposal`,
  `.../proposal/accept`, `.../proposal/decline`, `DELETE /api/bookings/b1/proposal`),
  `theNotesArePutTrimmedAndWithoutABlankHomework` (`PUT /api/bookings/b1/notes`) and
  `theRemovalOfTheNotesAndTheMoveSlotsUseTheirRoutes` (`DELETE /api/bookings/b1/notes`,
  `GET /api/bookings/b1/slots`). No test reads `recentSessionsBatch` by value; `ListFoldTests`
  (`lilyTests/UI/ListFoldTests.swift`) pins the fold it is the batch of. Of the copy: the refusals' in
  `CoachesConfigTests` ([Errors](../Core/Errors/EGM.md)); `AppDependenciesNewTimeTests`
  (`lilyTests/App/AppDependenciesNewTimeTests.swift`) reads `NewTime.waiting(for:)` and `NewTime.proposes(_:)`
  through its `Copy` alias; the cards' and the notices' sentences are pinned by the suites of
  [Chat Models](../Features/Chat/Models/EGM.md) and [Inbox Models](../Features/Inbox/Models/EGM.md), the lists'
  lines by those of [Coaches Models](../Features/Coaches/Models/EGM.md). The titles and button texts the UI
  tests read as literals (`./scripts/ci.sh ui`): "Session notes", "Remove these notes?", "Remove notes" and
  "edited" by `lilyUITests/LilyCoachBookingTests+Notes.swift`, "New time proposed" and "Instead of" by
  `LilyCoachBookingTests+NewTimeTold.swift`, "New time proposed: " by `LilyCoachBookingTests+ToAnswer.swift`,
  "Recent sessions" and "Write notes" by `LilyCoachingTests+Recent.swift`; the identifiers are mirrored as the
  Invariants list them. No test reads any of the seven tokens of the three new `DesignTokens` files, which are
  checked as rendered. `./scripts/ci.sh lint` checks the 51 new strings against the catalog, and that the three
  keys that left are gone from it.
- Run: `./scripts/ci.sh lint` (`scripts/l10n-check.py` checks every `localized("...")` literal against
  `lily/Localizable.xcstrings`: one key per literal, every key used, every language present).
- Invite links (2026-12-02): `lilyTests/GroupChats/GroupChatInviteLinkTests.theHostIsTheProductionAPIs` pins
  the links' host to the production API's (`AssociatedLinks.host` since 2026-12-11, Phase 2; `InviteLinks.host`
  until then) and `InviteLinks.path` to `/join`;
  `lilyTests/App/AppDependenciesGroupChatTests.swift`
  (`AppDependenciesInviteLinkTests.openURLKeepsAnInviteLinkAndIgnoresAnythingElse`) pins `-open-url` for an
  invite link, and `lilyTests/Coaches/CoachLinkRouterTests.swift` (`aDebugLaunchOpensTheCoachsPage`) for a
  coach's share link (2026-12-11, Phase 2), which `lilyUITests/LilyCoachesTests+Link.swift` passes as a literal
  (`testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`);
  `LilyGroupChatTests+Invites` mirrors the nine identifiers and the fixture tokens.
- The chat's link schemes (2026-12-03): `lilyTests/Chat/MessageLinksTests` (`otherSchemesStayPlainText`: a mail
  address, `tel:`, `sms:` and an app's own scheme carry no link, so only `Chat.linkSchemes` do).
- The give-back tolerance (2026-12-02): `lilyTests/Chat/ComposerGiveBackTests`
  (`theFallThatMatchesTheSentDraftIsClaimedOnce` claims a fall 0.3 pt off the 40 pt announced;
  `anotherFallOrALateOneIsNotTheComposers` refuses one of another size).
- The line-holder (2026-12-10): no test reads `AppBranding.lineHolder`; what it holds open is checked as
  rendered (the header of a coach's page opened from a session's page, from a card of My sessions until 2026-12-11, the rows of a poll's voters before they
  load). `lilyTests/Coaches/CoachPreloaderInFlightTests.swift` reads `Coaches.pagePreloadLimit` too, as the
  bound on the reads that are out together.
- Session packs (2026-12-12, Phase 4), under `./scripts/ci.sh unit`; the values have no config suite of their
  own and are pinned where they are read. Nothing below was run after the review fixes of 2026-12-12 evening:
  the simulator service was lost system-wide (`docs/notes/build-test-and-simulator.md`, same date), the tree
  compiles for all three targets and lints (the l10n check among it: every literal one key, every key used,
  every language present), and the unit and UI numbers are owed after a reboot.
  The paths and the codes: `lilyTests/Coaches/PackRefusalCopyTests.swift` (`thePathsAreTheContracts`,
  `theSevenCodesBecomeTheirErrorsOnAnyRoute`, `theCapOfWaitingRequestsIsNamedFromTheConfiguration`, which reads
  `Coaches.pendingPacksLimit` into the copy) and `lilyTests/Coaches/PackRoutesTests.swift` (the seven routes
  as sent, and `aBackendWithoutPacksHoldsNone` with `onlyAMissingListRouteReadsAsNoPacks` for what
  `API.notFoundStatus` is read for). The limits: `lilyTests/Coaches/OfferPackTests.swift` and
  `OfferPackDraftTests.swift` for the offer's and the draft's rules, `CoachOfferPackSummaryTests.swift` (it
  reads `Coaches.packsPerOffer`), and the mock's `MockPackRulesTests.atMostThreeRequestsWaitAtOnce` and
  `MockPackBackendRulesTests.atMostFiveRequestsAreMadeWithinADay`. The kept requests:
  `lilyTests/Coaches/PackRequestRepeatTests.swift` and
  `AppDependenciesPlayerPackTests.thePackRequestIdsLiveWithTheSessionsSnapshots`; no test fills the ledger past
  `Coaches.keptPackRequests`. The payload key: `lilyTests/Push/PackPushTests.swift`. The copy:
  `lilyTests/Localization/PackPluralCatalogTests.swift` (`aPacksSizeForItsPriceTakesTheCountsFormInPolish`,
  `aPacksSizeForItsPriceTakesTheCountsFormInSpanish`, `whatIsLeftOfAPackTakesTheCountsFormInPolish`,
  `whatIsLeftOfAPackTakesTheCountsFormInSpanish`, `theKeysAreTheOnesTheAppBuilds`), `PackRefusalCopyTests`
  for the errors' words, and the models' suites that word a pack (`SessionPackLineTests`,
  `CoachOfferPackSummaryTests`, `CoachingPacksTests`, `MyPacksViewModelTests` in `lilyTests/Coaches/`,
  `PackUpdateCardTests` and `PackUpdateRowTests` in `lilyTests/Chat/`, `PackNoticeTests` in
  `lilyTests/Inbox/`; [Coaches Models](../Features/Coaches/Models/EGM.md),
  [Chat Models](../Features/Chat/Models/EGM.md), [Inbox Models](../Features/Inbox/Models/EGM.md)). The
  Notifications caption is read by `BookingSessionChangeNoticeTimeTests.theSwitchThatMutesThemNamesThem`
  (`lilyTests/Coaches/BookingSessionChangeNoticeTimeTests.swift`), which looks for its five older parts
  (requests, answers, cancellations, new times, notes) and not for the packs. The new strings owe a native read
  (`docs/notes/localization.md`, same date), and the six translated titles of "Coaching updates" still speak
  of sessions only.
- Session packs as rendered (2026-12-12, Phase 4), `./scripts/ci.sh ui`: the identifiers are mirrored by
  `PlayerPackIDs` (`lilyUITests/LilyCoachesTests+Packs.swift`, also used by
  `lilyUITests/LilyCoachBookingTests+Packs.swift`), `CoachingPackIDs`
  (`lilyUITests/LilyCoachingTests+Packs.swift`) and `PackToldIDs`
  (`lilyUITests/LilyCoachBookingTests+PackCards.swift`, also used by
  `lilyUITests/LilyCoachingTests+PackCards.swift`), which also hold the copy the walks read aloud ("Pack
  confirmed", "Pack requested", "5 sessions", "Open my sessions", "Open my coaching") and the seeded pack ids.
  Mirrored by no test: `pack-request-sent`, `my-pack-<id>`, `coach-offer-packs-note` and the editor row's
  sessions, currency and remove.
- **2026-12-13.** `AssociatedLinkTests.theAppWritesOnTheSiteAndTakesTheAPIsHostToo` and
  `GroupChatInviteLinkTests.theLinksAreWrittenOnTheSiteAndTheAPIsHostIsStillOpened` pin the three host
  constants; `CardControlTokensTests` (`lilyTests/UI`) the card and mark tokens; `TypeBubbleSizeTests` the two
  bubble aims (`aPageOfBubblesIsFourAcrossAPhone`, `aFormsRowHoldsTheFoldedHeadInOneLine`,
  `thePagesAimIsTooWideForAFormsRow`, `discoversPanelIsFourAcross`); `CoachStoredSpotTests`
  (`lilyTests/Coaches`) `areaDecimals`; `MySessionsFoldTests` `foldedSessionsBatch`;
  `EventFilterLineTests.theDotBetweenTwoCriteriaStaysWithTheOneBeforeIt` `wrapping(_:)`;
  `ActivityViewModelSessionsTests.theLinkRowNamesTheSessionsOnlyInABuildWithCoaches` `rowSubtitle(coaches:)`.
  The 26 catalog keys this round added are counted in `docs/notes/localization.md`, same date;
  `scripts/l10n-check.py` (in `./scripts/ci.sh lint`) holds every literal to one key. No test reads
  `DesignTokens.Sharing`, the `activeFilter…` tokens or `weekPageRestTolerance` by name; the new identifiers
  are mirrored by hand in `lilyUITests` (`SessionFoldIDs`, `ActivitySessionIDs`, the walks of
  `LilySmokeTests+ActiveFilter`, `LilyCoachingTests+Sports`), `create-group-type-…` by no walk.
- **2026-12-14.** `CardControlTokensTests.aQuietControlIsNoMark` and
  `oneLineOfAControlIsACapsuleAndTwoAreNot(size:)`, `CardControlLayoutTests.aCapsulesTapRoomTakesNoRoomInTheLayout`
  (a capsule is 32 pt) for the card control tokens; `TypeBubbleNameFitTests`
  (`everySportsNameFitsTheSmallestBubble(language:)`) for the label's least scale and `TypeBubbleSizeTests`
  (`aFormOnAPageOfFieldsIsFourAcrossAPhone`, `onlyAFormOnAPhoneIsHeldToFour`) for `typeBubbleFormColumns`;
  `DropdownPanelRoomTests` for `filterPanelDrop` and `filterPanelFootGap`; `PlaceMapRowTextTests`
  (`lilyTests/Create`) for `spotSetOnMap`; `SessionVenueTests` and `MockCoachVenueTests` (`lilyTests/Coaches`)
  read `toBeAgreed`, and no test reads `areaTitle`. `filter-panel` is mirrored by `LilyDiscoverTests+TypePanel`. The catalog stands at 1,317
  keys, 27 added and 1 removed against HEAD (`docs/notes/localization.md`, 2026-12-14). No test reads
  `activeFilterFade`, the well and rim opacities or the chip glyph lines by name.
- **2026-12-15.** `CardControlTokensTests.anArrivingSectionIsWholeWhenTheCardsStand` (the wait and the fade
  are above zero, add up to `cardsSettle`, and the wait is the longer);
  `LineCapsuleTests.aCapsuleRunsPastOneLineByItsSlackAndNoMore` for `lineCapsuleSlack`. No test reads
  `paneFoot` by name: `CardsSettleTests` passes its own foot as `over:`, and that the Coaches page pads by the
  token is read in the source. The catalog is unchanged since 2026-12-14: 1,317 keys, 27 added and 1 removed
  against HEAD, none changed (recounted with Python's `json` against `git show HEAD:lily/Localizable.xcstrings`).
- **2026-12-15/16 (improvements).** `RequestSheetHostTests` and `PackSheetHostTests` (`lilyTests/Coaches`) read
  `requestSheetGrowth` by name (the wait the host holds is `.seconds(DesignTokens.Duration.requestSheetGrowth)`).
  No test reads `foldClipRoom` by name: the hosted `FoldedSessionsSectionTests` pin the section's heights,
  which the clip's room does not change. The catalog did not change in this round.
- **2026-12-18.** `lilyTests/Localization/SessionAwaitedCatalogTests.swift`
  (`theCoachReadsOfTheClientsAnswerNeverOfACoachs`: in ru, uk and pl the booker's line carries the word for a
  coach and the coach's line does not, each with the right name), read in a language scoped to the test's
  task (`AppLocale.scoped`). `SessionTimelineTests` (`lilyTests/Coaches`) for the step kinds and the English
  lines. `WrittenNameTests` reads the two name constants by name. `PackRequestRepeatTests` and
  `PackRequestSentPageTests` read `alreadyYours`. No unit test reads `requestOut` by name. The catalog stands
  at 1,318 keys: 3 added and 2 removed against `5db53a9`, none changed (`docs/notes/localization.md`,
  2026-12-18). The merge gate of 2026-12-18.
- **2026-12-19, Premium.** Read by name in the unit tests: `FeatureFlags.premium`
  (`AppDependenciesPremiumTests.premiumIsSwitchedOffInARelease`), `LaunchArguments.mockPremium`
  (`theMockPremiumSceneIsReadFromItsArgument`, `onlyTheWelcomeSceneOffersAMockRegistrationTheOffer`, both
  `lilyTests/App/AppDependenciesPremiumTests.swift`), `Premium.productIDs` (`MockPremiumWorldTests`, the samples
  of `lilyTests/Support/PremiumDoubles.swift`), `Premium.momentInterval` and
  `Lists.premiumMomentsSnapshot` (`PremiumMomentsTests`). The two paths are pinned as literals by
  `RemotePremiumRepositoryTests`; `PaywallCopyTests` reads the plan's copy in English ("Yearly", "a year", "8,33
  zł a month", "7 days free", "Start free trial", the billing sentences) and the padded member number. No
  test reads `milestones`, `memberNumberDigits`, `monthsPerYear`, `daysPerWeek`, `Lists.premiumWelcomeSnapshot` or a token of
  `DesignTokens+Premium.swift` by name; the identifiers are mirrored by hand in `lilyUITests/LilyPremiumTests.swift`.
  The catalog stands at 1,369 keys: 51 added against `b9fc6d9`, none removed or changed (recounted with
  Python's `json` against `git show HEAD:lily/Localizable.xcstrings`), Premium's copy and the error copy of
  `ErrorMessageMapper+Premium.swift`; `scripts/l10n-check.py` (in `./scripts/ci.sh lint`) holds every literal to
  one key, and the new strings owe a native read (`docs/notes/premium.md`). Nothing was built or run for this
  entry: it was written from the sources.
- **2026-12-20, the rework.** The catalog still stands at 1,369 keys: 11 added and 11 removed against `044be1d`,
  none changed (recounted the same way). Added: the two lines of the first advantage, "See plans", "Welcome to
  iskra Premium", the two reworded lines of Home's card, the two lines of the member's sheet, and the coach
  door's "Are you a coach?", its message and "Become a coach". Removed: the six strings that said "founding
  member" (the mark's word, the card's line, the welcome's title, the sheet's title, the story's first line and
  Home's milestone line), the story's first title, Home's old lapsed line, "Members keep iskra growing.", "Start
  in 2 minutes" and "No group chats yet. Join a group to start one.". `PaywallViewModelTests` reads
  `PremiumAdvantage.all` (so the six advantage strings) without naming a word; the UI walks mirror "A Premium
  mark on your profile", "Choose your plan", "See plans", "Welcome to iskra Premium", "Marta has iskra Premium"
  and "Are you a coach?" by hand. No test reads `premiumNew`, `premiumSupport` or `premiumLeadMark` by name.
  Written from the sources; lint, the unit tests, the walks and the captures followed after a reboot the same
  day (`docs/notes/premium.md`, last section).
- **2026-12-20, the merge review.** The catalog stands at 1,368 keys: "Come back" went with
  `AppBranding.Premium.comeBack`, so against `044be1d` it is 11 added and 12 removed, none changed (recounted
  with Python's `json` against `git show HEAD:lily/Localizable.xcstrings`). Written from the sources while the
  merge gate ran on the tree: nothing was built, linted or run for this entry.
- **2026-12-22, photos.** The catalog stands at 1,408 keys: 42 added and two removed against `3f5c46e`
  (recounted with Python's `json` against `git show HEAD:lily/Localizable.xcstrings`; 1,404 with 36 added and
  none removed until the same day's follow-up, which with its review added six, "Photos.", its paragraph, the
  residency paragraph and the Moderation paragraph as they read now, "This photo is no longer here" and "It was
  removed or replaced.", and removed the two paragraphs as they read before);
  `InfoPlist.xcstrings` changed one value, the camera's usage text. Read by name in the unit tests:
  `AppConfig.Media` in `lilyTests/Media/PhotoEncodingTests` (`theKindsCarryTheContractsSizes`, which holds the
  two kinds' sides and caps, the ten photos and the quality to the contract's numbers), `CropFrameTests`
  (`cropMaxZoom`), `PhotoCacheAndLoaderTests` (`decodeSides` through `PhotoDecodeSide`) and the two mock-rule
  suites (`avatarMaxBytes`, `coachPhotoMaxBytes`, `coachPhotosMax`). The five paths are held to the contract's
  literals through the remote repositories: `lilyTests/Profile/ProfilePhotoTests`
  (`theTicketIsAskedWithTheTwoSizes`, `settingAndRemovingUseTheAvatarRoute`) and
  `lilyTests/Coaches/CoachPhotoWritesTests` (`theRoutesAreTheContracts`). The identifiers and two titles are
  mirrored by hand in `lilyUITests/LilyUITestCase+Photos.swift` (`PhotoIDs`) and read by
  `lilyUITests/LilyProfileTests+Photo.swift`, `LilyCoachesTests+Photos.swift` and
  `LilyCoachSetupTests+Photos.swift`; `profile-photo-camera`, `profile-photo-progress`, `photo-library-add`,
  `coach-photos-camera` and `coachPhotoRetry(_:)` are mirrored or read by no test. No test reads a token of
  `DesignTokens+Photos.swift` by name; `lilyTests/UI/AuroraGeometryTests` reads `contentSwing` and `massFull`
  (`theContentGlowStaysNearTheBrightnessItWasJudgedAt`). Written from the sources: nothing was built, linted or run for this entry.
- **2026-12-22, the follow-up** (a profile photo's report, the viewer's zoom, photos in the privacy copy).
  `lilyTests/Profile/PrivacyConfigTests.theSectionsMirrorTheServedPage` counts 17 paragraphs and nine leads (16
  and eight before), and `everyKeyResolvesInEveryLanguage` holds the two new texts and the residency and
  Moderation paragraphs as they read now to all seven languages. The four new identifiers are mirrored in `PhotoIDs`
  (`lilyUITests/LilyUITestCase+Photos.swift`: `profileMore`, `profileReport`, `pageAvatar`, `pageAvatarReport`)
  and read by `LilyProfileTests.testAnotherPersonsPhotoIsReportedFromTheirProfile` and
  `LilyCoachesTests.testACoachsProfilePhotoIsReportedFromTheCircle`. No test reads `viewerMaxZoom` or
  `viewerZoomRest` by name: `lilyTests/Media/PhotoZoomTests` takes limits of its own (four and 1.1, the tokens'
  values). Written from the sources: nothing was built, linted or run for this entry.
- **2026-12-23.** `lilyTests/SignIn/PasswordRuleRowTests` and
  `LilySignInTests.testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn` (the room over and under
  the rule's line), `lilyTests/Events/MockEventRepositoryCapTests` and
  `lilyTests/Errors/ErrorHandlingTests.theEventLimitNamesTheCapAndWhatFreesAPlace` (the cap's number), all passed
  the same day; `scripts/l10n-check.py` passes over the 1,427 keys.
- **2026-12-23.** `lilyTests/Validation/InstantWindowTests` (`theBackendsWindowIsLaurels`,
  `theFormsStayStrictlyInsideTheBackendsWindow`); the hints by `EventDraftWindowTests` and
  `TournamentDraftWindowTests`; `MockChatRepositoryUploadExpiryTests.theMocksRetentionIsTheBackendsDay`;
  `AttachmentUploadAgainTests.theTwoRefusalsSayWhatATapDoes`. `./scripts/ci.sh lint` holds the four new
  catalog keys to seven languages.

- **2026-12-24.** `InstantWindowTests.theBackendsWindowAndKeptRangeAreLaurels` (replaces
  `theBackendsWindowIsLaurels`); `RoundedWaitTests`; `RateLimitCopyTests`; `MockChatRepositoryTests.theMocksTimesAreTheBackends`
  (replaces `theMocksRetentionIsTheBackendsDay`); `./scripts/ci.sh release-build` compiles the release
  configuration without the test host; `./scripts/ci.sh lint` holds the thirteen new catalog keys to seven languages.

- **2026-12-24, the last polish.** `MatchScheduleDraftTests.theHintsNameTheLimitAndWhatToDo`, `.theBackHintCountsItsHoursInEveryLanguage`;
  `RetryAfterHeaderTests.wholeSecondsUpToAWeekAreKept`; `UnsentFilesTests.aMockWorldSweepsAFolderOfItsOwn`;
  `./scripts/ci.sh lint` holds the catalog's 1,446 keys to seven languages.
- **2026-12-26** (compiled, not run). `ReadRadiusTests`; `GroupConfirmationTests` (the leave sentence);
  `scripts/l10n-check.py` passes over the twelve new or replaced keys.
- **2026-12-26**: `lilyTests/Validation/TextRulesOracleTests.swift` (`theTablesHoldWhatTheBackendPrinted`);
  `./scripts/ci.sh lint` (the l10n check: seven new keys in seven languages).
- 2026-12-26 (part 11): `SettingsConfigTests.theDeleteFlowCopyKeysResolve`; `scripts/l10n-check.py` (in `ci.sh lint`).
- **2026-12-26** (compiled, not run). `AccessibilityIdentifiers.coachHours(_:day:time:)` takes a
  `CoachHoursCell` (open, closed, booked, requested, proposed) where it took a word; the identifiers are as they
  were (`lily/Config/AccessibilityIdentifiers+Coaches.swift:coachHours`).
- **2026-12-26, the low bucket (T3).** `AppConfig.Statistics` moved to `lily/Config/AppConfig+Statistics.swift` (file length);
  `maxBuffered` 100 to 50, Laurel's batch cap. New: `AppConfig.Premium.nonMemberReadInterval` (one hour),
  `AppConfig.Media.finalRefusalStatuses` (403, 404, 410), `AppConfig.Media.refusedAddressPause` (ten minutes).
  Removed, with no reader in the app: `AppConfig.Moderation.termsURL`, `privacyURL` (the two addresses stay in
  the comment of `AppConfig.Legal`), `DesignTokens.Symbols.format`, `AppConfig.Tournaments.minEntriesSingleElimination`
  (`minEntries(for:)` reads `entriesRange.lowerBound`). One value, one home: `AppConfig.Media`'s `jpegQuality`,
  `thumbnailFallbackJPEGQuality`, `fileExtension`, `uploadStallTimeout`, `mockURLScheme`, `mockUploadDelay`,
  `mockUploadSteps` and `mockUploadTicketTTL` read `AppConfig.Chat.Attachments`' constants, and
  `AppConfig.Inbox.mockReminderLead` reads `AppConfig.Coaches.reminderLead`; no value changed. Comments:
  `AppConfig.LaunchArguments` says what Foundation's argument domain still reaches in a Release build
  [`lily/Config/AppConfig+Statistics.swift:AppConfig.Statistics`, `lily/Config/AppConfig+Media.swift:AppConfig.Media`,
  `lily/Config/AppConfig+Premium.swift:AppConfig.Premium`].

### The follow-up after the merge, 2026-12-26 (part 11)

- `AppConfig.PlainName` (`characters`: ASCII letters, digits, `_`, `-`; `maxLength = 64`): what an id or a wire
  name is made of, for text that goes where its characters matter (a file's name, a log line, a host's label)
  [`lily/Config/AppConfig+PlainNames.swift:AppConfig.PlainName`].
- `AppConfig.Realtime.trustedEndpointSchemes` (`https`, `wss`) and `trustedOwnDomain` (`iskra.red`)
  [`lily/Config/AppConfig+Realtime.swift:AppConfig.Realtime.trustedOwnDomain`].
- `AppConfig.Chat.Attachments.fileNameDroppedScalars`: U+2028 and U+2029 and the direction embeddings,
  overrides and isolates, what Laurel drops from a stored name
  [`lily/Config/AppConfig+Attachments.swift:AppConfig.Chat.Attachments.fileNameDroppedScalars`].
- `AppConfig.AccountDeletion.maxPollInterval` (30 s) and `pollWait(after:)`: `pollInterval` doubled per read
  already made, never over the maximum (2, 4, 8, 16, 30, 30 s ...)
  [`lily/Config/AppConfig+Profile.swift:AppConfig.AccountDeletion.pollWait(after:)`].
- `AppConfig.InviteLinks.copyLifetime` (600 s): how long a copied invite link stays on the clipboard
  [`lily/Config/AppConfig+GroupChats.swift:AppConfig.InviteLinks.copyLifetime`].
- `AppBranding`: no catalog key is read by two constants any more; in each of the 14 pairs the second returns
  the first (`Photos.tryAgain` is `Groups.tryAgain`, `DeleteAccount.acknowledgeAction` is `AppBranding.done`,
  ...; the list is in `docs/notes/localization.md`). No string and no screen changed.

### The room of a started tournament, 2026-12-26 (part 11)

- `AppConfig.API.Paths.tournamentRoomMember(id:userID:)`: `/api/tournaments/{id}/room/members/{userID}`, `DELETE`
  and `POST` [`lily/Config/AppConfig+Tournaments.swift:AppConfig.API.Paths.tournamentRoomMember(id:userID:)`].
- `AccessibilityIdentifiers.tournamentLeaveChat` (`tournament-leave-chat`), `tournamentRejoinChat`
  (`tournament-rejoin-chat`), `tournamentRemoveFromChat` (`tournament-remove-from-chat`)
  [`lily/Config/AccessibilityIdentifiers+Tournaments.swift:AccessibilityIdentifiers.tournamentLeaveChat`].
- `AppBranding.Tournaments.Room`: `leave` (the group chat's "Leave chat"), `rejoin`, `remove`,
  `leaveConfirmation`, `leaveMessage`, `removeConfirmation(name:)` (the group chat's "Remove %@ from the chat?"),
  `removeMessage` [`lily/Config/AppBranding+TournamentRooms.swift:AppBranding.Tournaments.Room`]. Thirteen new
  catalog keys with the mapper's (`docs/notes/tournaments.md`, same date).
