# Coaches: Services

Source: `lily/Features/Coaches/Services/`

The feature's small services that are neither a store nor a screen's model: where a notice about a booking or a
pack lands, where a link to a coach lands, the conversation with the other side of a session, one booking read
again before a word is written on it, the pull-to-refresh of My sessions, and the one-at-a-time reads of a
coach's free starts. Each takes protocols and the shell's navigation; none builds a repository, a store or a
view model of another feature. A service here never selects the Coaches tab in a build that has none, never lands
a caller other than the one who asked, and never keeps state that outlives the screen or the app object that
holds it.

Protocols they implement: [`../Interfaces/EGM.md`](../Interfaces/EGM.md) and
`lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening`. Destinations and links they build:
[`../Models/EGM.md`](../Models/EGM.md). The stores they read: [`../State/EGM.md`](../State/EGM.md).

## Interface

- `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener`: the `BookingNoticeOpening` and
  `PackNoticeOpening` every notice about a booking or a pack is opened through (an inbox card, a tapped
  notification, a card in a conversation, a row of Activity). One instance lives for the app
  (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.bookingNotices`).
  - `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open(for:bookingID:from:tellingTheLists:)`:
    lands on the session's page over the pane of the side the notice names.
  - `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow(of:as:from:)`: the same
    landing for a row that drew its booking; the page opens on that copy.
  - `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open(for:packID:from:tellingTheLists:)`:
    lands on the root of the pane the pack stands on for its reader.
  - `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.pane(for:)`: the pane a tap
    lands on for a side, as the caller's coach stands in the store.
- `lily/Features/Coaches/Services/BookingReread.swift:BookingReread`: one booking read again
  (`GET /api/bookings/{id}`) for a list that holds it, before a word is written on a copy from before the app's
  last return.
  - `lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read(_:)`: answers
    `lily/Features/Coaches/Services/BookingReread.swift:BookingReread.Answer` (`fresh`, `gone`, `unanswered`).
- `lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter`: the `CoachLinkOpening` a link to a
  coach's page is opened through (a universal link, `-open-url`, a link tapped in a chat message). A value with
  no state; the root makes one where it is asked (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.coachLinks`).
  - `lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive(_:)`: `true` when the URL is a
    coach's link and the page is shown.
- `lily/Features/Coaches/Services/CoachSharing.swift:CoachSharing`: makes the share sheet's model for a coach. It
  is used as the concrete type and travels through the environment
  (`lily/Features/Coaches/Views/CoachSharingEnvironment.swift:coachSharing`).
  - `lily/Features/Coaches/Services/CoachSharing.swift:CoachSharing.makeViewModel(for:)`: a `CoachShareViewModel`,
    or `nil` for a coach whose page has no link to hand out.
- `lily/Features/Coaches/Services/ConversationOpening.swift:PlaceKeeping.conversation`: the wait every screen of
  the feature makes before it shows a conversation; it answers the conversation only for the caller who asked,
  where they asked.
- `lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh`: the pull-to-refresh of My sessions.
  - `lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh.run`: reloads the caller's sessions,
    then their packs as the booker.
- `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger`: the `SessionMessaging` behind every
  "Message" a session offers and the "Say hello" of the page a sent request turns into. The root makes one per
  screen model (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionMessenger`).
  - `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat(with:)` and
    `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat(for:as:)`: whether the
    conversation with a person, or with the other side of a booking, is offered.
  - `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.conversation(with:)` and
    `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.conversation(for:as:)`: the direct
    conversation, or `nil`.
  - `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.send(_:about:as:)`: sends words into
    the conversation with the other side of a booking and answers a `MessageSendOutcome`.
- `lily/Features/Coaches/Services/StartsFlight.swift:StartsAsk`: what one read of a coach's starts is for: the
  read, the offer whose starts they are, and the coach-changes version it is asked at.
- `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight`: the reads of starts one page has out, one at a
  time. Each schedule page and each new-time page owns one
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.reads`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.reads`).
  - `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.run(ask:read:)`: makes the read `ask` names
    and whatever `ask` names after it.
  - `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.follow(ask:read:)`: the same for a read
    nobody waits for.
  - `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.end`: the page closes its reads.

## Invariants

Notices (`BookingNoticeOpener`):

- In a build whose shell shows no Coaches tab a notice opens nothing, marks nothing and reads nothing: the call
  writes one warning and returns (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`,
  `lily/Core/Navigation/AppNavigation.swift:AppNavigation.shows`).
- `tellingTheLists: true` (a notice: the booking or pack moved) records one coach change before anything else, so
  everything that follows the coach-changes counter reads again; `false` (a conversation's card, a row) records
  none (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`).
- `openRow` never tells the lists (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow`).
- The pane is `BookingRole.noticePane(callerIsCoach:)`: Coaching for the coach's side of a caller who is a coach,
  My sessions for everyone else (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.pane`,
  `lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane`).
- A coach's notice settles the caller's coach before it lands: a coach the store holds is read only when stale
  (`loadIfStale`), an answer of "no coach" is asked for again (`reload`)
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.settleCoach`).
- A coach's card or row that is no news, for a caller the store holds as a coach, lands without waiting for any
  read and reads the coach behind the landing, when stale and quietly
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`).
- A booker's notice never reads the caller's coach.
- A landing that waited for the coach's read is made only when the caller who asked is still the caller, in the
  session they asked in; otherwise nothing lands
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`,
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping.isStillCaller`).
- A coach's notice for a caller who is still no coach after the read lands on My sessions and logs one warning.
- A booking's landing is one call, `AppNavigation.showCoaches(_:pushing:)` with a `SessionDestination`: the pane
  and the session's page as the one page over it. A notice's destination carries the id and the side; a row's
  carries the booking it drew (`lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches`,
  `lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination`).
- A pack's landing is `AppNavigation.showCoaches(_:)`: the pane's root, with nothing pushed
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open`).
- Log lines pinned by tests, in `.coaches`: info "`<Booking id|Pack id>` opened from `<source>` on `<pane>`" once
  per landing; warning "... not opened from ...: coaches are switched off in this build"; warning "... was
  announced to a coach, but the caller is none". The subject is "Booking `<id>`" or "Pack `<id>`"; sources are
  written by the callers ("notice `<id>`", "a conversation", "Activity").

One booking read again (`BookingReread`):

- A guest gets `unanswered` and no request is made (`lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read`).
- `AppError.bookingNotFound` answers `gone` with one warning; any other failure is logged at error, reported to
  the `ErrorCenter` and answers `unanswered`.
- A cancellation is neither logged nor reported.
- Every answer is checked against the caller who asked: an answer for a caller who left is `unanswered`, with no
  popup (`lily/Core/Auth/Interfaces/IdentityProvider.swift:IdentityProvider.isStillCaller`).
- Log lines pinned by tests: error "... again failed", warning "... is gone ...", and the dropped answer's line
  naming "Booking read again".

Links (`CoachLinkRouter`):

- A URL that `CoachShareLink` does not read answers `false` and changes nothing
  (`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink`).
- The link is honoured for anyone, a guest included: there is no session check here.
- The landing is `showCoaches(.find, pushing: CoachDestination(id:))`: the coach's page alone over Find. A link
  to the coach whose page already stands there pushes nothing (the navigation's rule).
- In a build without the Coaches tab the link opens nothing and answers `false`.
- Log lines pinned by tests, in `.coaches` at info: the coach's id with "opened", and the coach's id with
  "switched off".

Conversations (`PlaceKeeping.conversation`, `SessionMessenger`):

- The place is taken before `open` runs, and the conversation is answered only where the caller still stands at
  that place when it arrives; otherwise `nil`, and the keeper's line names `what`
  (`lily/Features/Coaches/Services/ConversationOpening.swift:PlaceKeeping.conversation`,
  `lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping.stillStands`).
- `refusingGuests: true` answers `nil` for a guest without calling `open`.
- A conversation is offered only when chat is on (`AppConfig.FeatureFlags.chat`) and the other person's account
  is not deleted (`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat`).
- One thing at a time per messenger: while a conversation is opening or a message is on its way, a second
  `conversation` answers `nil` and a second `send` answers `.dropped`
  (`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.isBusy`).
- Conversations start through `ConversationStarting.start(with:)` only; a failed start is that starter's to
  report (`lily/Features/People/Interfaces/ConversationStarting.swift:ConversationStarting`).
- A messenger made without a sender sends nothing: `send` answers `.dropped` with one warning.
- The conversation a message went into is kept by the other person's id and reused by the next `send`; a send
  that does not go through forgets it, so the next try starts the conversation anew
  (`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.written`).
- Words that did not go keep their `MessageDraft`, and so their `clientMessageID`, keyed by conversation and
  trimmed text, until they go: a retry is the same message to the backend
  (`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.keptDraft`).
- Log lines carry ids only. Pinned by tests, in `.coaches`: info "Conversation `<id>` opened from booking `<id>`"
  or "... opened from the card of user `<id>`"; info "Message `<clientMessageID>` sent to conversation `<id>` from
  booking `<id>`"; warning "... this messenger only opens conversations".

Refresh (`MySessionsRefresh`):

- The sessions reload first; the packs are asked for only when the sessions' reload did not fail, so one failed
  refresh shows one popup (`lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh.run`).
- The packs reload as `.booker`.

Starts (`StartsFlight`):

- One request is out at a time per flight; requests run through `SingleFlight`, keyed by the ask and by how often
  the page ended its reads (`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.Run`,
  `lily/Core/Concurrency/SingleFlight.swift:SingleFlight.run`).
- A caller that asks for the read that is out waits for it and shares its outcome; no second request is made.
- A read that waited behind another asks `ask` again once the flight is its own and makes the request only if the
  answer is unchanged.
- The loop stops when `ask` answers `nil` or the read just made: a read that failed is not repeated by the flight.
- The request runs in a task of its own: a cancelled caller cancels no request and asks for nothing more.
- `end()` cancels the request that is out, and a read asked for before `end()` is never made after it
  (`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.end`).
- `StartsAsk` is `nonisolated`, `Hashable` and `Sendable`; two asks are the same read only when read, offer and
  version are equal.

## Side Effects

- Navigation: `BookingNoticeOpener` and `CoachLinkRouter` select the Coaches tab and its pane, replace the tab's
  pages with the one they push, and lower the shell's sheets, all through `AppNavigation.showCoaches`.
- Other stores: `BookingNoticeOpener` records a coach change on the `ChangeTracker` for a notice, and reads the
  caller's coach through `CoachProfileStore` (`loadIfStale`, `reload`); `MySessionsRefresh` reloads the
  `BookingsStore` and the `PacksStore`.
- Network: `BookingReread` makes one `GET /api/bookings/{id}` through `BookingRepository.booking(id:)`.
  `SessionMessenger` starts a direct conversation through `ConversationStarting` and sends through
  `RoomMessageSending`, which writes the room's cache, the list, the unread set and the subscriptions. The other
  services make no request of their own.
- Errors: `BookingReread` reports a failed read to the `ErrorCenter`. The other services report nothing
  themselves; a failed start or send is reported by the starter or the sender.
- Logs: category `.coaches`, ids only, as listed under Invariants; `ConversationOpening` and the caller checks
  log through the place keeper and the identity provider.
- Disk and notifications: none.
- `CoachSharing` hands its pasteboard and logger to the `CoachShareViewModel` it makes and does nothing else.

## Verification

- `lilyTests/Coaches/BookingNoticeTests.swift`, `lilyTests/Coaches/BookingNoticeOpenerReadTests.swift`,
  `lilyTests/Coaches/CoachesFlagTests.swift`: the booking landings, the coach's read, the caller check, the build
  without the tab.
- `lilyTests/Inbox/PackNoticeOpenerTests.swift`, `lilyTests/Push/PackPushTests.swift`,
  `lilyTests/Push/BookingPushTests.swift`: the pack landings and the notices that arrive as pushes.
- `lilyTests/Chat/BookingSideReaderTests.swift`, `lilyTests/Profile/SessionHistoryReaderTests.swift`,
  `lilyTests/Profile/SessionHistoryUnreadTests.swift`, `lilyTests/Profile/ActivitySessionsRetryTests.swift`: the
  cards and rows that open through the opener.
- `lilyTests/Coaches/MyBookingsStoreRereadTests.swift`: `BookingReread` through the bookings store.
- `lilyTests/Coaches/CoachLinkRouterTests.swift`, `lilyTests/Chat/MessageLinkOpenerTests.swift`,
  `lilyTests/Navigation/LinkHostsRoutingTests.swift`: `CoachLinkRouter`.
- `lilyTests/Coaches/SessionMessengerTests.swift`, `lilyTests/Coaches/RequestSentModelTests.swift`,
  `lilyTests/Coaches/CoachingPackChatTests.swift`, `lilyTests/Coaches/HomeNextSessionViewModelTests.swift`,
  `lilyTests/Coaches/MySessionsViewModelTests.swift`: `SessionMessenger`.
- `lilyTests/Coaches/CoachesAwaitedPlaceTests.swift`: the awaited place of a conversation
  (`PlaceKeeping.conversation`).
- `lilyTests/Coaches/MySessionsRefreshTests.swift`: `MySessionsRefresh`.
- `lilyTests/Coaches/CoachScheduleReadsTests.swift`, `lilyTests/Coaches/CoachScheduleWeeksTests.swift`,
  `lilyTests/Coaches/CoachStartsPageTests.swift`, `lilyTests/Coaches/CoachStartsReturnTests.swift`,
  `lilyTests/Coaches/NewTimeViewModelTests.swift`: `StartsFlight` through the pages that own one.
- `CoachSharing` has no suite of its own; `CoachShareViewModel`'s suites are listed in
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md).
