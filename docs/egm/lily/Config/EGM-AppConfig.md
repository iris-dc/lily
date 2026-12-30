# Config: `AppConfig`

Source: `lily/Config/AppConfig.swift` and `lily/Config/AppConfig+*.swift` (46 files). Part of the directory's
contract; the index and the rules all parts share are in [EGM.md](EGM.md).

The non-visual configuration: the backend's base URLs, paths, headers and query names; the limits the forms hold a
draft to; the cache lifetimes and timeouts; the launch arguments; the feature flags; the Cognito pool; storage keys.
Grouped by domain in nested enums of `AppConfig`.

`AppConfig` is `static let` constants and pure `static func` builders only. It must never hold a limit that
disagrees with the backend's: a draft that passes here never earns a 400, and the mock judges by the same numbers.

## Interface

### The root file (`lily/Config/AppConfig.swift:AppConfig`)

| Enum | Holds |
|---|---|
| `Auth` | The password's minimum length and what the mock auth service needs (its delay, its confirmation code, its email domain). |
| `Cognito` | The region, pool id and app client id as rose's auth stack outputs them, the confirmation code's length, the metadata key of the app's language. |
| `Storage` (`Keys`) | `UserDefaults` keys of the stored session, the language and Explore's filter; the preview suite prefix; the stored word for "follow the system". |
| `Events` (`Creation`, `Editing`) | The feed's and the filter's defaults, the position's precision, the hosted-games cap; the create form's limits; the margin an edited start keeps ahead of the clock. |
| `Lists` | The one freshness rule of every cached list (`staleAfter`, `retryAfterFailure`), and the snapshots' folder, format and file names. |
| `Location` | The mock centre (Berlin), the picker's region, the fix's timeout, wait and lifetimes. |
| `ErrorPopup`, `Launch` | The popup's least stay; the fallback after which UIKit's animations resume. |
| `API` (`Headers`, `Paths`, `Query`) | `baseURL` (the simulator's loopback in debug, production otherwise), the request timeout, the `TRY_AGAIN` repeat's delay and longest wait, the statuses recognised without a body, `sendsLocalUserHeader`; header names; the events, profile and interactions paths; the feed's query names. |
| `LaunchArguments` | `isHonored`, the session, auth, events, popup and aurora flags, `-api-base-url`, and `value(following:in:)`. |
| `Logging`, `Version` | The log subsystem; the bundle's version keys. |

### The `+Area` files

Each is one or more `nonisolated extension`s; a file may add to `AppConfig.API.Paths`, `.Query`, `.Headers`,
`.LaunchArguments`, `.Lists`, `.Storage.Keys` or `.FeatureFlags` beside its own enum.

| File | Holds |
|---|---|
| `AppConfig+AssociatedLinks.swift` | `AssociatedLinks`: the scheme and host of the app's own links, the former host still opened, how long "Copied" stays. |
| `AppConfig+Attachments.swift` | `Chat.Attachments`: the caps per message and per kind, how pictures and videos are re-encoded, file names, the disk cache, upload timing; the attachment paths; `-mock-attachment-picker`. |
| `AppConfig+AuthSteps.swift` | The email form's steps: the step deadline, the pause between two mails, what the pool refuses in a password, the refresh token's lifetime; the words by which a refusal of the pool's web ACL and its refusal of a switched-off account are told (`webACLRefusalMark`, `disabledAccountMark`); keys of what a sign-out everywhere still owes. |
| `AppConfig+Build.swift` | `Build.configuration`: debug, staging or release. |
| `AppConfig+Chat.swift` | `Chat`: message limits, paging, the room cache, the resume and preload budgets; the chat paths, query names and headers; `-mock-chat-replies`. |
| `AppConfig+CoachArea.swift`, `AppConfig+CoachContact.swift`, `AppConfig+CoachDoors.swift`, `AppConfig+CoachInvitation.swift`, `AppConfig+CoachingRecent.swift`, `AppConfig+Session.swift`, `AppConfig+SessionCards.swift`, `AppConfig+SessionChanges.swift`, `AppConfig+PlayerPacks.swift` | More of `Coaches`: the area's precision, the meeting point's limit, `CoachLinks` and `QRCodes`, the doors' snapshot and wait, the invitation's path and name rules, the batches of folded lists, the reminder's lead, the limits and paths of a new time and of notes, the kept pack requests. |
| `AppConfig+Coaches.swift` | `Coaches` and `Coaches.Filter`: the limits of a profile, an offer, hours, a booking request and a review; the week grid; Find's sliders; the flag, the launch arguments, the snapshots, the paths and query names. |
| `AppConfig+Currency.swift` | `Currency`: the default code and the offered currencies; the stored choice's key. |
| `AppConfig+Decoding.swift` | The `userInfo` key a decoder reports dropped list rows under. |
| `AppConfig+ErrorPopup.swift` | The reading pace and the ceiling of a popup's stay. |
| `AppConfig+Events.swift` | More of `Events`: the filter's slider and choices, the read radius, the own-games page, the start moves per day, the map's stacks and the place suggestions; the event paths; `-mock-shared-venue`, `-mock-hosted-game`, `-mock-begun-game`. |
| `AppConfig+FeatureFlags.swift` | `FeatureFlags.groups` and `.chat`; `tournaments`, `coaches` and `premium` are added by their own files. |
| `AppConfig+Feedback.swift` | `Feedback`: the contact form's limits; its path. |
| `AppConfig+GroupChats.swift` | `GroupChats` and `InviteLinks`: sizes, the per-user cap, the link's path and token pattern, the links of one chat that join at a time (`maxLivePerChat`); the paths; `-open-url`. |
| `AppConfig+Groups.swift` | `Groups`: the form's limits, memberships, paging, Mine's game-rooms window; the group paths and query names; `-mock-user-id`. |
| `AppConfig+Inbox.swift` | `Inbox`: the page size and the mock's lifetimes; the inbox paths. |
| `AppConfig+Interests.swift` | `Interests`: the sports offered, the entry check's deadline, the pending snapshot's name; `-mock-interests`. |
| `AppConfig+Localization.swift` | `-app-language` and `appLanguage(from:)`. |
| `AppConfig+Media.swift` | `Media`: the sides and byte caps of a profile photo and a coach's photos, the encoder's settings, the photo cache. |
| `AppConfig+MockAuth.swift` | What the mock auth service knows for the password reset's walks, and the addresses it holds as taken (`mockTakenEmail`) and as a switched-off account (`mockDisabledEmail`). |
| `AppConfig+Moderation.swift` | `Moderation` and `Legal`: block and report caps, the support address, the legal pages' addresses and link tokens; the paths. |
| `AppConfig+PackNotices.swift`, `AppConfig+Packs.swift` | The pack id's payload key; the limits of an offer's packs and of a pack request; the pack paths; the two statuses a read takes for a route that is not served (`API.notFoundStatus`, `API.methodNotAllowedStatus`). |
| `AppConfig+People.swift` | `People`: the conversations cap, the shared history's length; the user paths. |
| `AppConfig+PlainNames.swift` | `PlainName`: what an id or a wire name is made of. |
| `AppConfig+Polls.swift` | `Chat.Polls` and `Chat.Pins`: a poll's limits, the pins cap, a message's lifetime; the paths. |
| `AppConfig+Premium.swift` | `Premium`: the product ids, the milestones, the read intervals; the flag, the snapshot names, `-mock-premium`, the paths. |
| `AppConfig+Profile.swift` | `DisplayName`, `About`, `Activity`, `AccountDeletion`: the name's and the bio's limits, the history's batch and how long a game with no finish is taken to last, the deletion flow's polling; the paths; `-mock-deleted-user`. |
| `AppConfig+Push.swift` | `Push` and `Push.Payload`: the registration's timing and keys, the payload's keys and kinds; the device paths; `-system-push`. |
| `AppConfig+Realtime.swift` | `Realtime`: the production endpoint, channel namespaces, reconnect and subscribe timing, the room subscription budget, the subprotocol; `-realtime-endpoint`. |
| `AppConfig+Shell.swift` | `Shell`: the tab bar circle guard's numbers and the profile sheet's dismissal wait. |
| `AppConfig+Statistics.swift` | `Statistics`: the batch, the flush delay, the buffer. |
| `AppConfig+TestHost.swift` | `TestHost`: how the app knows it hosts the unit tests (debug builds only). |
| `AppConfig+TimeWindow.swift` | `TimeWindow`: how far from the current time an instant sent for a game, a tournament or a match may lie. |
| `AppConfig+Tournaments.swift` | `Tournaments`: the form's limits, entries per format, the caps per user, the correction window; the flag and the paths, a started tournament's room among them (a member of it, the organiser's removals and one of them). |
| `AppConfig+Validation.swift` | `Texts`: the code-point ranges the backend strips and folds by; the email's limits. |
| `AppConfig+Waits.swift` | `Waits`: how a `Retry-After` is rounded into words. |

### Constants that mirror the backend's

A change on either side changes both. Where the code's comment names Laurel's property, it is given.

| Constant | Backend |
|---|---|
| `AppConfig.Events.maxHostedUpcoming` | `events.max-hosted-upcoming` (answered as `EVENT_LIMIT`) |
| `AppConfig.Events.maxStartMovesPerDay` | `events.max-start-moves-per-day` |
| `AppConfig.Events.ownGamesPageSize` | `events.joined-page-size` and `past-page-size` |
| `AppConfig.Events.backendReadRadiusKilometers` | `ranking.read-radius-km` |
| `AppConfig.Groups.pageRequestsPerAsk` | `ranking.area-max-page-queries` |
| `AppConfig.Groups.mineGameRoomsWindow` | `groups.mine-game-rooms-window` |
| `AppConfig.GroupChats.maxChats` | `group-chats.max-per-user` |
| `AppConfig.Chat.replyExcerptLength` | `chat.reply-excerpt-length` |
| `AppConfig.Chat.mockDeletedIDsPerPage` | `chat.deleted-ids-per-page` |
| `AppConfig.Chat.Pins.maxPins` | `chat.pins.max` |
| `AppConfig.Chat.Pins.messageLifetime` | `chat.retention` |
| `AppConfig.Inbox.mockInviteExpiry` | `invites.pending-days` |
| `AppConfig.Coaches.reminderLead`, `AppConfig.Inbox.mockReminderLead` | `reminders.lead` |
| `AppConfig.Coaches.nextFreeHintLifetime` | `coaches.next-free-hint-ttl` |
| `AppConfig.Moderation.maxBlocks` | `moderation.max-blocks` |
| `AppConfig.Moderation.maxReportsPerDay` | `moderation.max-reports-per-day` |
| `AppConfig.People.maxConversations` | `conversations.max-per-user` |
| `AppConfig.People.maxSharedHistory` | `profile.max-shared-history` |
| `AppConfig.About.maxLength` | `profile.max-bio-length` |
| `AppConfig.Feedback.maxPerDay` | `feedback.max-per-day` |
| `AppConfig.Tournaments.maxPerUser` | `tournaments.max-per-user` |
| `AppConfig.Tournaments.correctionWindow` | `tournaments.correction-window` |
| `AppConfig.Statistics.maxBuffered` | `statistics.max-batch-size` |
| `AppConfig.Push.deviceRowLifetime` | `push.devices.retention` |
| `AppConfig.Premium.productIDs` | `premium.apple.product-ids` (and the App Store's products) |
| `AppConfig.InviteLinks.maxLivePerChat` | `invite-links.max-per-chat` |

Whole enums that mirror a backend block or request type, by their comments:

- `AppConfig.Events.Creation`: Laurel's `CreateEventRequest` constraints; text lengths are UTF-16 units.
- `AppConfig.Chat.Attachments`: Laurel's `attachments` block (the caps per kind and per message).
- `AppConfig.Chat.Polls`: Laurel's `chat.polls`.
- `AppConfig.Groups`: the group requests' constraints and list behaviour; `AppConfig.GroupChats`: the
  `group-chats` knobs.
- `AppConfig.Tournaments`: `TournamentsProperties` and `CreateTournamentRequest`.
- `AppConfig.Coaches` (with the packs' limits in `AppConfig+Packs.swift`): the `coaches.*` knobs and request
  constraints.
- `AppConfig.Media`: Laurel's `media` block (sides and byte caps).
- `AppConfig.DisplayName`: Laurel's `profile.*` settings; `AppConfig.Feedback`: `FeedbackRequest`.
- `AppConfig.TimeWindow.backendPast`, `backendFuture`, `keptFrom`, `keptUntil`: Laurel's `time-window.*`.
- `AppConfig.Texts`: Laurel's `Texts` and `TextFolding`.
- `AppConfig.Push.Payload`: the keys Laurel's reminder and booking pushes write beside `aps`.
- `AppConfig.API.Paths`, `.Query`, `.Headers` and the statuses: Laurel's routes, as `docs/notes/auth-and-backend.md`
  describes them.
- `AppConfig.Cognito`: rose's auth stack outputs; `AppConfig.Realtime.productionEndpoint`: rose's realtime stack
  output, `nil` while none is compiled in (the account names the endpoint through `GET /api/me`).

## Invariants

- Every file is `nonisolated` at the top level, and every member is a `static let` or a pure `static func`
  (`lily/Config/AppConfig.swift:AppConfig`).
- `API.baseURL` is the simulator's loopback only in a debug build for the simulator; every other build talks to
  production (`lily/Config/AppConfig.swift:baseURL`).
- `API.sendsLocalUserHeader` is true in debug builds only (`lily/Config/AppConfig.swift:sendsLocalUserHeader`).
- `LaunchArguments.isHonored` is true in debug builds only; the flags' literals are mirrored by hand in
  `lilyUITests` (`lily/Config/AppConfig.swift:isHonored`).
- `value(following:in:)` answers `nil` for a flag that is missing, last, or followed by another flag
  (`lily/Config/AppConfig.swift:value(following:in:)`).
- The feature flags are `groups`, `chat`, `tournaments` and `coaches`, on in every configuration, and `premium`,
  off in Release (`lily/Config/AppConfig+FeatureFlags.swift:FeatureFlags`,
  `lily/Config/AppConfig+Premium.swift:premium`).
- `TestHost` is declared inside `#if DEBUG`; outside it the name is unavailable, so a Release build that names it
  does not compile (`lily/Config/AppConfig+TestHost.swift:TestHost`).
- The forms' time window lies inside the backend's: `future` is under `backendFuture` and `past` under
  `backendPast` (`lily/Config/AppConfig+TimeWindow.swift:TimeWindow`).
- The Explore filter's far end equals the backend's read radius
  (`lily/Config/AppConfig+Events.swift:filterRadiusRangeKilometers`).
- An attachment's upload timeout is derived from the largest cap over the slowest upload the app plans for
  (`lily/Config/AppConfig+Attachments.swift:uploadTimeout`).
- A tournament's entries range is `minEntries(for:)...maxEntries(for:)` of its format
  (`lily/Config/AppConfig+Tournaments.swift:entriesRange(for:)`).
- An associated link's host is never the API's base URL: `host` is what the app writes on, `acceptedHosts` what
  it opens (`lily/Config/AppConfig+AssociatedLinks.swift:acceptedHosts`).
- The snapshots carry a format number; a folder written under another number is swept
  (`lily/Config/AppConfig.swift:snapshotFormat`).

## Side Effects

None. `Logging.subsystem` reads `Bundle.main`; `TestHost.isHosting(environment:)` reads the process environment
(debug builds).

## Verification

- `./scripts/ci.sh unit`: `lilyTests/Config/LaunchArgumentsTests.swift` (`value(following:in:)`),
  `lilyTests/Config/ReadRadiusTests.swift` (the filters end where a listing stops reading),
  `lilyTests/Config/GroupsConfigTests.swift` (the group, inbox and moderation paths; the inbox's limits mirror
  the backend), `lilyTests/Coaches/CoachesConfigTests.swift` (the coaches' limits, routes, flag and launch
  argument), `lilyTests/Auth/AmplifyConfigurationBuilderTests.swift` (the Cognito constants as Amplify reads them),
  `lilyTests/App/LilyAppHostTests.swift` (`TestHost`), `lilyTests/Validation/InstantWindowTests.swift` (the time
  window), `lilyTests/Networking/URLSessionAPIClientTests.swift` (headers, statuses, the base URL),
  `lilyTests/Profile/SettingsConfigTests.swift` (the deleted-user launch argument keeps its literal).
- The drafts' suites hold each form to its limits (`lilyTests/Events`, `lilyTests/Groups/GroupDraftTests.swift`,
  `lilyTests/Tournaments/TournamentDraftTests.swift`, `lilyTests/Coaches/CoachProfileEditorTests.swift`,
  `lilyTests/Feedback/FeedbackDraftTests.swift`, `lilyTests/Chat/MessageDraftTests.swift`).
- The suites pin the app's numbers as literals (`theLimitsMirrorTheBackendsKnobs`, `inboxLimitsMirrorTheBackend`);
  none reads Laurel: that a mirror still agrees is checked by reading Laurel's configuration when either side
  changes.
