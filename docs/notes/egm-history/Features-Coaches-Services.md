> The contract of `lily/Features/Coaches/Services` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Coaches/Services/EGM.md`.

# Coaches: Services

Source: `lily/Features/Coaches/Services/`

## Overview

Four services: `BookingNoticeOpener`, `SessionMessenger` and, since 2026-12-11 (Phase 2), `CoachLinkRouter` and
`CoachSharing` (two until then; five since 2026-12-12, Phase 4, with `MySessionsRefresh`, see the last paragraph
of this section). `BookingNoticeOpener` (2026-12-07, slice Y5) is the `BookingNoticeOpening`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) every notice about a booking is opened through, whichever way it
arrived. Three callers hold the protocol: the inbox's booking cards (`InboxViewModel.openBooking(for:)`), a tapped
notification (`PushCoordinator.openPendingTap`, `PushTap.booking`) and a session's card in a conversation (since
2026-12-11, Phase 2, `lily/Features/Chat/Views/BookingRowView.swift:BookingRowView`, for the request's card and
the cards of what became of it; until then the request card alone, in `ChatRowView.systemRow(for:)`). It holds no
state of its own: it marks everything of coaches that follows the coach-changes counter stale (the lists, the
pages and the caller's bookings; since 2026-12-08, slice Y7, not the caller's own coach, which no booking
changes; since 2026-12-11, Phase 2, only for a notice, which says a booking moved, and not for a conversation's
card, which is no news and asks with `tellingTheLists: false`), settles for a coach's notice whether the caller
is a coach, decides the pane from the side the notice was written for and lands the shell there, since
2026-12-11 with the session the notice is about as the one page over that pane (`SessionDestination`,
[`../Models/EGM.md`](../Models/EGM.md)), so Back leads to the pane its side reads. One instance lives for the
app in
`CoachDependencies.bookingNotices` (`lily/App/AppDependencies+Coaches.swift`). Since 2026-12-07 (slice Y6a) it is
also where a build without the Coaches tab stops every notice: all three ways end here, so none can select a tab
that is not there.

Since 2026-12-11 a second service lives here: `SessionMessenger`, the `SessionMessaging`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) behind every "Message" a session offers: the cards and the
next-session card of My sessions, a session's own page, the chat circles of the Coaching pane and Home's
next-session card ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). It says whether the side the caller is on is
offered the conversation with the other side of a booking, and opens it through the app's one way to start a
direct conversation (`ConversationStarting`, `lily/Features/People/Interfaces/ConversationStarting.swift`). Since
2026-12-11 (Phase 2) it also sends a message into that conversation for a screen that is not the conversation's
chat, the "Say hello" of the page a request's sheet turns into (`RequestSentModel`,
[`../ViewModels/EGM.md`](../ViewModels/EGM.md)), through the app's one way to send into a room from outside the
room's chat (`RoomMessageSending`, `lily/Features/Chat/Interfaces/RoomMessageSending.swift`,
[`../../Chat/Interfaces/EGM.md`](../../Chat/Interfaces/EGM.md)), and answers how the send ended
(`MessageSendOutcome`, `lily/Features/Chat/Models/MessageSendOutcome.swift`). It is
not app-lifetime: the composition root makes one, over a conversation starter and, since Phase 2, a room message
sender of its own, for each screen model that takes it
(`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionMessenger`), so what it holds is one
screen's and two screens never drop each other's taps: that a conversation is opening or, since Phase 2, that a
message is on its way, the conversations its messages went into, and the drafts of words that did not go (until
Phase 2 the one thing it held was that a conversation is opening). Since 2026-12-13 it also opens the
conversation with a person who has no booking, by the person alone (`offersChat(with:)`,
`conversation(with:)`): the chat circle on a pack request's card of the Coaching pane, which takes the
pane's one messenger, so the pane's cards still open one conversation at a time between them
(`docs/notes/coaches.md`, "Phase 4, the look after the screenshots").

`CoachLinkRouter` (2026-12-11, Phase 2) is the `CoachLinkOpening` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md))
a link to a coach's page is opened through, whichever way it reached the app: a universal link or a debug
launch's `-open-url` (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink`, which asks the
group chat invite links' router first), or a tap on the link in a chat message
(`lily/Features/Chat/Services/MessageLinkOpener.swift:MessageLinkOpener`). It reads the link
(`CoachShareLink`, [`../Models/EGM.md`](../Models/EGM.md)) and lands the shell on that coach's page, alone over
Find on the Coaches tab. It is a value with no state of its own, so the composition root makes one wherever it is
asked for (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.coachLinks`).

`CoachSharing` (2026-12-11, Phase 2) makes the model of a coach's share sheet (`CoachShareViewModel`,
[`../ViewModels/EGM.md`](../ViewModels/EGM.md)) from a coach, with the pasteboard and the logger it was given. It
exists for the Coaching pane's share chip (`CoachShareChip`, [`../Views/EGM.md`](../Views/EGM.md)), which is
handed its coach and nothing else by a row that knows no composition root: the root hands one `CoachSharing` down
through the environment (`lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing`, set where
the root takes its links, `lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets`). A
screen that holds the root's dependencies asks them instead
(`lily/App/AppDependencies+CoachShare.swift:AppDependencies.makeCoachShareViewModel`, which goes through the same
type). It is used as the concrete type (there is no protocol for it) and holds no state beyond what it was given.

Since 2026-12-12 (Phase 4, session packs) `BookingNoticeOpener` is also the `PackNoticeOpening`
(`lily/Features/Inbox/Interfaces/PackNoticeOpening.swift`,
[`../../Inbox/Interfaces/EGM.md`](../../Inbox/Interfaces/EGM.md)) every notice about a pack of sessions is
opened through: one way to the pane, two landings. A pack has no page
of its own, so its notice lands on the pane the pack stands on for its reader, at the tab's root with nothing
pushed over it: the Coaching pane for the pack's coach, My sessions for the person who asked. The pane is
settled as a booking's is and by the same private step (`land`), and it has a name now, `pane(for:)`, which a
pack's card and inbox row read for what they say of their tap (`PackNoticeOpening.openLabel(for:)`). The one
instance is `CoachDependencies.bookingNotices`, handed out under both protocols
(`lily/App/AppDependencies+Coaches.swift:AppDependencies.bookingNotices`,
`lily/App/AppDependencies+PackNotices.swift:AppDependencies.packNotices`); three callers hold the pack's
protocol: the inbox's pack rows (`lily/Features/Inbox/ViewModels/InboxViewModel.swift`), a tapped notification
(`PushCoordinator.packNotices`, set by `AppDependencies.wireBookingNotices()`) and a pack's card in a
conversation (`lily/Features/Chat/Views/PackRowView.swift:PackRowView`). The same phase added the fifth
service, `MySessionsRefresh`: pull-to-refresh on My sessions, the caller's sessions read again and then their
packs ([`../State/EGM.md`](../State/EGM.md), `MyPacksStore`), a failure told once. It is a value made per pull
by the composition root (`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.refreshMySessions`), used
as the concrete type, over the two stores behind their protocols (`BookingsStore`, `PacksStore`).

Since 2026-12-13 (the corrections round, the owner's point 2: weeks that slide and are read ahead) a sixth
type lives here, `StartsFlight`, with the value it is keyed by, `StartsAsk`: the reads of a coach's starts
that one page has out, one at a time. The booking page and the page of a session's new time each hold one
(`CoachScheduleViewModel.reads`, `NewTimeViewModel.reads`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)),
so a read belongs to the page and not to the view's task that asked for it: a move between weeks cancels
none, a week whose read is out is never asked for twice, and the page that closes ends what is out. It is no
service of the composition root's: a view model makes its own, it is used as the concrete type, and it
knows neither the repository nor what a read keeps, only when a read may run. The same round changed what a
coach's link is read on (both of the app's hosts, under `CoachLinkRouter.receive` below) and nothing else in
this directory.
The round's last wave (2026-12-15) gave `BookingNoticeOpener` the protocol's second requirement,
`openRow(of:as:from:)`: a row that drew a booking hands it on, so the session's page opens on what the row
showed (a session the caller gave is in no store). And the read of the caller's coach behind a landing that
is no news is quiet.

The fixes before the merge (2026-12-18, what the review of everything `main` lacked found; `docs/notes/coaches.md`,
same date) added a seventh file and type, `BookingReread`: one booking read again for a list that holds it, before a
word is written on a copy from before the app's last return (`BookingWordGating`,
[`../Interfaces/EGM.md`](../Interfaces/EGM.md)). The bookings store and the Coaching pane's model each make their own;
it is no service of the composition root's. `BookingNoticeOpener` takes the shell's check of who asked
(`lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`): a landing that waited for the coach's read is
made only for the caller who was told, in the session they were told in, where a sign-out inside the wait left the
session's page on the Coaches tab for whoever came next. `CoachLinkRouter` did not change but for its comment: the
composition root hands it a link the app was opened with once the launch's session check has settled.

## Interface

- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener]`: `final class
  BookingNoticeOpener: BookingNoticeOpening`. `init(coach: any CoachProfileStore, changes: ChangeTracker,
  navigation: AppNavigation, logger: any Logging)`;
  (superseded 2026-12-18, the fixes before the merge: `init(coach: any CoachProfileStore, changes: ChangeTracker,
  places: any PlaceKeeping, navigation: AppNavigation, logger: any Logging)`; the item of that date at the end of this
  section)
  since 2026-12-11 (Phase 2) `open(for role: BookingRole,
  bookingID: String, from source: String, tellingTheLists: Bool) async` (until then `open(for:bookingID:from:)`,
  which the protocol's extension still offers and answers with `tellingTheLists: true`:
  `lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.open`). `changes` is the
  coach-changes counter the feature's lists, pages and bookings store reload on
  (the own-coach store does not listen to it since 2026-12-08, slice Y7: [`../State/EGM.md`](../State/EGM.md));
  `source` only names what asked, for the log (`notice <item id>`, `a notification`, `a conversation`);
  `tellingTheLists` says whether the booking moved, so that counter is to be bumped.
- `[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger]` (2026-12-11): `final class
  SessionMessenger: SessionMessaging`. `init(conversations: any ConversationStarting, sender: (any
  RoomMessageSending)? = nil, logger: any Logging, chatIsOn: Bool = AppConfig.FeatureFlags.chat)` (`sender:` since
  2026-12-11, Phase 2; `nil` makes a messenger that only opens conversations); `offersChat(for booking: Booking,
  as role: BookingRole) -> Bool`; `conversation(for booking: Booking, as role: BookingRole) async ->
  SportGroup?`; since 2026-12-11 (Phase 2) `send(_ text: String, about booking: Booking, as role: BookingRole)
  async -> MessageSendOutcome`; since 2026-12-13 `offersChat(with person: SessionCounterpart) -> Bool` and
  `conversation(with person: SessionCounterpart) async -> SportGroup?`
  [`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat(with:)`,
  `lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.conversation(with:)`]. `role` is the side the caller is on; `chatIsOn` is a parameter so a test can pull
  chat from the build. `MessageSendOutcome` (`lily/Features/Chat/Models/MessageSendOutcome.swift`) is `.sent`,
  `.failed(AppError)` or `.dropped`, with `isSent`.
- `[lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter]` (2026-12-11, Phase 2): `struct
  CoachLinkRouter: CoachLinkOpening`, with the memberwise `init(navigation: AppNavigation, logger: any Logging)`
  over its two stored properties; `@discardableResult func receive(_ url: URL) -> Bool`, which answers whether
  it showed a coach's page.
- `[lily/Features/Coaches/Services/CoachSharing.swift:CoachSharing]` (2026-12-11, Phase 2): `final class
  CoachSharing`. `init(pasteboard: any Pasteboard, logger: any Logging)`; `makeViewModel(for coach: Coach) ->
  CoachShareViewModel?`. `Pasteboard` is `lily/Core/System/Interfaces/Pasteboard.swift`.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener]` (2026-12-12, Phase 4): the
  class is now `final class BookingNoticeOpener: BookingNoticeOpening, PackNoticeOpening` (the declaration in
  the first bullet is the one before Phase 4; the `init` is unchanged). Two more members, the pack protocol's
  requirements: `open(for role: BookingRole, packID: String, from source: String, tellingTheLists: Bool) async`
  and `pane(for role: BookingRole) -> CoachesSegment`. The protocol's extension adds the three-parameter
  `open(for:packID:from:)` (`tellingTheLists: true`), `openCard(of pack: PackRef, readBy userID: String?) async`
  and `openLabel(for role: BookingRole) -> String`
  (`lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening`). On the booking's side the
  protocol's extension gained `openCard(for role: BookingRole, bookingID: String) async`
  (`lily/Features/Coaches/Interfaces/BookingNoticeOpening.swift:BookingNoticeOpening.openCard`), which is what a
  session's card in a conversation calls since Phase 4 ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
- `[lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh]` (2026-12-12, Phase 4): `struct
  MySessionsRefresh` with the memberwise `init(bookings: any BookingsStore, packs: any PacksStore)` over its two
  stored properties; `func run() async`.
- `[lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight]` (2026-12-13, the corrections round; a new
  file): `final class StartsFlight`, main-actor isolated under the target's default, with the implicit
  `init()`. `func run(ask: @escaping () -> StartsAsk?, read: @escaping (StartsAsk) async -> Void) async`
  (makes the read `ask` names and what `ask` names after it), `func follow(ask:read:)` with the same two
  parameters, not `async` (the same behind a caller that does not wait), and `func end()`. Private: the
  nested `Run: Hashable, Sendable { ask: StartsAsk; asOf: Int }`, `flight` (a `SingleFlight`,
  `lily/Core/Concurrency/SingleFlight.swift:SingleFlight`), `request: Task<Void, Never>?` and `ended: Int`
  [`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.run`,
  `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.follow`,
  `lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.end`].
- `[lily/Features/Coaches/Services/StartsFlight.swift:StartsAsk]` (2026-12-13, the corrections round):
  `nonisolated struct StartsAsk: Hashable, Sendable` with `let read: StartsRead`
  (`lily/Features/Coaches/Models/KeptWeeks.swift:StartsRead`, [`../Models/EGM.md`](../Models/EGM.md)), `var
  offerID: String?` (the offer whose starts they are where a page shows those of several; `nil` on the page
  of a new time) and `let version: Int`, the coach-changes version the read is asked at.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land]` (2026-12-14, after the
  judges looked): no public signature changed (since 2026-12-15 one was added, `openRow(of:as:from:)`, which
  goes the same way: the item of that date below). The two `open` functions, a booking's and a pack's, go
  through one private `land(_ subject: String, for role: BookingRole, from source: String, tellingTheLists:
  Bool, landing: (CoachesSegment) -> Void) async`, which settles the pane and hands it to the landing; the
  private `settleCoach()` is what it calls where the coach must be read first.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow]` (2026-12-15, the
  last wave): `func openRow(of booking: Booking, as role: BookingRole, from source: String) async`, the
  conformance to the protocol's new requirement ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)). It goes
  through the private `land(…)` with `tellingTheLists: false`, as the two `open` functions do, and its
  landing pushes `SessionDestination(booking: booking, role: role)` where a booking's `open` pushes
  `SessionDestination(bookingID:role:)`. `land` itself keeps its signature.
- `[lily/Features/Coaches/Services/BookingReread.swift:BookingReread]` (2026-12-18, the fixes before the merge: a word
  is given only on what was asked): `struct BookingReread`, with the memberwise init over `let repository: any
  BookingRepository`, `let identity: any IdentityProvider`, `let errorCenter: ErrorCenter` and `let logger: any
  Logging`. Nested `enum Answer: Equatable` with `case fresh(Booking)`, `case gone` and `case unanswered`. One method:
  `func read(_ bookingID: String) async -> Answer`. Used as the concrete type by its two owners, each of which builds
  it in its own init: `MyBookingsStore` ([`../State/EGM.md`](../State/EGM.md)) and `CoachingDashboardViewModel`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Services/BookingReread.swift:BookingReread.Answer`,
  `lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read(_:)`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener]` (2026-12-18, the fixes before the
  merge: navigation after a wait): the init is `init(coach: any CoachProfileStore, changes: ChangeTracker, places: any
  PlaceKeeping, navigation: AppNavigation, logger: any Logging)`, `places` kept as a private `let`. No other signature
  changed, the private `land(…)` included. The composition root builds it with the shell's keeper, made before the
  root itself stands (`lily/App/AppDependencies+Coaches.swift:CoachDependencies.makeNotices`,
  `lily/App/AppDependencies+Places.swift:AppDependencies.makePlaces`;
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).

## Invariants

- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]` (2026-12-07, slice Y6a):
  the one refusal comes first. When the shell does not draw the Coaches tab (`AppNavigation.shows(.coaches)` is
  false: `AppConfig.FeatureFlags` switched coaches off in the build) the call returns with one warning line and
  does nothing else: the counter is not bumped, the caller's coach is not loaded, no tab is selected and no sheet
  is lowered.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: with the tab shown, the
  change counter is bumped first, once per call and for either role, so the pane landed on (and every other
  coaches screen) reads again; since 2026-12-11 (Phase 2) only when `tellingTheLists` is true (until then on
  every call). A notice is such news: the inbox's cards and a tapped notification ask through the protocol's
  three-parameter `open`, which passes `true`. A session's card that stands in a conversation is not: it
  passes `false`, the counter stays where it was however often the card is tapped, no list, page or bookings
  store of coaches reads again for it, and the session's page reads its booking as it opens. Everything else
  of the call is the same for both: the coach is settled, the landing made and the line written (superseded
  2026-12-14 in the order: what is no news, for a caller the store holds a coach of, lands before the coach
  is read, see the bullet of that date at the end of this section). The opener
  fetches no booking itself: `bookingID` is logged and, since 2026-12-11,
  names the session's page, which reads the booking (it was used for the log alone until then).
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: the pane is
  `CoachesSegment.mySessions` unless the role is `.coach` and the caller is a coach. For `.coach` the caller's own
  coach is settled first, awaited, because the Coaching pane is offered only once that coach is known (since
  2026-12-14 only for news, and for what is no news where the store holds no coach). Since
  2026-12-08 (slice Y7) how depends on what the store holds. A coach it holds (`isCoach`) is read only when
  stale (`CoachProfileStore.loadIfStale()`), never asked for anew: the notice's own bump is no reason any more,
  so a coach's notice usually costs no read of the coach. Anything else is asked for again
  (`CoachProfileStore.reload()`), an answer of "no coach" included: the notice contradicts it (the caller became
  a coach on another device), and the store would otherwise hold it for its freshness window. (Until slice Y7
  it was `loadIfStale()` either way, and the bump before it had made the store stale, so every coach's notice
  cost a read.) `isCoach` then decides. A booker's notice loads nothing. A notice written for a coach whose
  caller is still none after that `reload()` (the profile went, another account) lands on My sessions with a
  warning, and so does a role this build does not know (`BookingRole.unknown`), without the load and without
  the warning. Since 2026-12-11 the session's page stands over that pane under the side the notice named, the
  coach's or the unknown one included: the page takes the booking's own word for the caller's side once it is
  read ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `SessionPageViewModel.role`).
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: the landing is
  `AppNavigation.showCoaches(_:pushing:)` (since 2026-12-11; `showCoaches(_:)` alone until then) and nothing
  else: it lowers the shell's sheets (the profile sheet and, since
  slice Y6a, the review sheet: `AppNavigation.lowerShellSheets()`), selects the Coaches tab, pops what was pushed
  there, shows the pane from its top and leaves `SessionDestination(bookingID:role:)` as the one page over it,
  with no copy of the booking, which the opener does not have
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The pane and the page are one landing:
  the navigation records the page, so the stack that takes the place of one with pages, asked once for the old
  stack's top page, builds the session alone (`AppNavigation.coachesPagePath`,
  `lily/Core/UI/Layout/StackPage.swift:StackPageRule`). A notice about the session that already stands alone
  over its pane (an inbox card tapped twice, or the card of a conversation that is not on the Coaches path)
  shows it and pushes nothing: the sheets go down and the tab
  is selected, with no new stack, no second landing and no second page; for a notice the counter is bumped all
  the same, and since 2026-12-11 (Phase 2) not for a conversation's card. A session's page that is covered
  does not stand alone (2026-12-11, Phase 2): what the page opens, its conversation, is a page on the tab's
  path (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`; until then the page
  pushed its chat in place, off the path), so a card tapped in that conversation finds a path that moved on
  and lands anew, as on any pushed pages: the session alone over its pane and the conversation gone
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches`).
  With the tab shown the call always
  lands, and nothing reaches the popup from here in either case (a failed coach load is reported by the store).
- `[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat]` (2026-12-11): true only
  when chat is in the build (`chatIsOn`) and the account of the other side is not gone
  (`lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.counterpart(for:)`: the coach for the person
  who booked, that person for the coach; a side this build cannot name reads as the booker's). Synchronous and
  pure: a screen asks it while it draws, to decide whether "Message" is there at all. Since 2026-12-13 the
  rule is `offersChat(with:)`, of a person (`chatIsOn && !person.isDeleted`), and `offersChat(for:as:)` is
  that rule for the booking's counterpart, so a card about a booking and a card about a person with none
  answer alike.
- `[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.conversation]` (2026-12-11): `nil`,
  with nothing started, where `offersChat` is false and while a conversation this messenger started is still
  opening (a second tap is dropped, so one screen never opens two) and, since 2026-12-11 (Phase 2), while a
  message of this messenger's is on its way (one private flag, `isBusy`, stands for both: one thing at a time
  for the screen that holds the messenger). Otherwise one
  `ConversationStarting.start(with:)` for the other side's id: its conversation is logged and returned, and its
  `nil` (a failure, which the starter reported, or a cancellation) is returned with no line. The messenger
  reports nothing itself and pushes nothing: where the chat goes is the holder's (the tab's path, Home's
  stack; since 2026-12-11, Phase 2, a session's own page hands its conversation on to be pushed on the tab's
  path too, where until then it pushed the chat in place, on the page's stack:
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A conversation opened this way is not kept for a later
  `send`. Since 2026-12-13 both `conversation(for:as:)` and `conversation(with:)` go through one private
  `conversation(with:openedFrom:)`: the same refusals, the same one flag and the same start, so a person's
  conversation asked for while a booking's is opening is dropped, and the other way round; only the log's
  last words differ, `booking <id>` for a booking and `the card of user <id>` for a person
  [`lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.conversation(with:)`].
- `[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.send]` (2026-12-11, Phase 2): sends
  `text` as one ordinary message into the conversation with the other side of the booking and answers a
  `MessageSendOutcome`. `.dropped`, with nothing started and nothing sent, in four cases, judged in this order:
  `offersChat` is false; the messenger is busy (a conversation is opening or another message is on its way);
  the messenger was made without a `sender` (one warning line; it only opens conversations); the conversation
  did not open (`ConversationStarting.start(with:)` answered `nil`: a failure the starter reported, or a
  cancellation). Otherwise the answer is the sender's
  (`lily/Features/Chat/Interfaces/RoomMessageSending.swift:RoomMessageSending.send`): `.sent` once the room holds
  the message, stored by this send or by an earlier one under the draft's id; `.failed(AppError)` after a send
  that failed, which the sender reported to the popup, the error being what the screen paces itself by (a
  message refused as one too many names its wait); `.dropped` after a cancellation, with nothing reported. The
  messenger judges no words (blank ones and too many are the screen's to hold back) and reports nothing itself.
- `[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.send]` (2026-12-11, Phase 2), what is
  kept between sends, for the life of the messenger and in memory only. The conversation: the one a message
  went into is kept by the other person's id, so the next message costs its send alone and no start; after a
  send that did not go it is forgotten, so the next try opens the conversation anew (one that is gone is found
  again by its two people). The draft: words that did not go keep their `MessageDraft`, by the conversation's id
  and the trimmed text, so the next try with the same words there goes out under the same `clientMessageID` and
  the backend answers a message it stored after all instead of storing a second; once the words went the draft
  is let go, and the same words again are another message under another id.
- `[lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive]` (2026-12-11, Phase 2): takes
  a coach's share link and nothing else. The URL is read by `CoachShareLink(url:)`
  (`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink`, [`../Models/EGM.md`](../Models/EGM.md)):
  `https` on `AppConfig.AssociatedLinks.host` with no port and no credentials (since 2026-12-13 on any of
  `AppConfig.AssociatedLinks.acceptedHosts`: `iskra.red`, the host the app now writes its links on, and
  `api.iskra.red`, the former one, whose links are in people's hands; the router's code did not change, the
  rule is `AssociatedLink`'s, `lily/Core/Navigation/AssociatedLink.swift:AssociatedLink`), the path `/coach/`
  (`AppConfig.CoachLinks.pathPrefix`) and one segment made of an id's characters
  (`AppConfig.CoachLinks.coachIDPattern`). Any other URL (an invite link, another host, a longer path) answers
  `false`: nothing moves and nothing is logged, so whoever asked keeps the URL. In a build without the Coaches
  tab (`AppNavigation.shows(.coaches)` is false) a coach's link answers `false` too, with one info line and
  nothing moved: no tab is selected and no sheet is lowered. Otherwise the call lands and answers `true`.
- `[lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive]` (2026-12-11, Phase 2), the
  landing: `AppNavigation.showCoaches(.find, pushing: CoachDestination(id:))` and nothing else. The shell's
  sheets go down, the Coaches tab is selected, what was pushed there gives way, Find shows from its top and the
  coach's page stands alone over it, so Back leads to the other coaches
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The router asks nobody who the caller
  is: a coach's page is a public read, so the link is honoured for a guest as for an account, and under the
  landing the page waits on the tab for whoever comes in.
  (Since 2026-12-18, the fixes before the merge: the router is handed a link the app was opened with only once the
  launch's session check has settled, so that landing is not swept with a cached session the check ends; the router's
  code did not change. The item of that date at the end of this section.)
  It fetches nothing and judges no coach: the page reads
  the coach itself and says so when there is none, a link to an id nobody has included. A link to the coach
  whose page already stands alone over Find shows it and pushes nothing (the sheets go down, the tab is
  selected, no second landing, no new stack), since the system may hand one
  universal link over both as a URL and as a user activity; it still answers `true` and writes its line. A link
  to another coach takes the first one's place. A coach's page with something pushed over it (the conversation
  with the coach, which the page hands on to be pushed on the tab's path:
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel`) does not stand alone: the
  path moved on, so a link to that coach lands anew, the page alone over Find.
- `[lily/Features/Coaches/Services/CoachSharing.swift:CoachSharing.makeViewModel]` (2026-12-11, Phase 2): one
  `CoachShareViewModel` per call, which is one per presentation of the sheet, over the pasteboard and the logger
  the type was made with; `nil` for a coach whose page has no link to hand out (an account that is gone, or an
  id no link carries: `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel`). It
  asks no network and keeps nothing of the coach.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.pane]` (2026-12-12, Phase 4):
  the pane a notice read from `role`'s side lands on, as the store's coach stands at the call:
  `BookingRole.noticePane(callerIsCoach:)` over `CoachProfileStore.isCoach`
  (`lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane`), which is
  `CoachesSegment.coaching` only for `.coach` while the caller is a coach and `.mySessions` for the person who
  asked, for a side this build cannot name and for a caller a notice calls a coach who is none. It reads the
  store and asks it nothing, so what a card says of its tap (`openLabel(for:)`) can be drawn in a view's body;
  the landing asks the same function once it has settled the caller's coach, so the two agree unless the
  store learns of a coach at the tap (the label then follows on the next draw).
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]` (2026-12-12, Phase 4):
  both `open`s run one private step, `land(_:for:from:tellingTheLists:landing:)`, so everything the bullets
  above say of a booking's notice holds for a pack's in the same order: the refusal in a build without the
  Coaches tab first (one warning, nothing else), then the bump of the coach-changes counter only when
  `tellingTheLists` is true, then, for `.coach` alone, the caller's coach settled (`loadIfStale()` for a coach
  the store holds, `reload()` for an answer of "no coach") with the warning when the caller is still none,
  then the pane read from `pane(for:)`, the landing and one info line. Only the landing differs. A booking's
  is `AppNavigation.showCoaches(_:pushing:)` with the session's page, as before. A pack's is
  `AppNavigation.showCoaches(_:)`: the shell's sheets lowered, the Coaches tab selected, whatever was pushed
  on the tab popped and the pane shown from its root; no page is pushed, because a pack has none, and the
  opener fetches no pack: `packID` is logged and nothing else. So a pack that ended (declined, withdrawn,
  closed), which neither pane lists, lands on a pane that does not show it; that is the owner's open call
  (`docs/notes/coaches.md`, Phase 4). Since 2026-12-13 the coach is told of a pack request taken back by an
  inbox notice of its own (`pack_cancelled`, [`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md)), and
  of a session request taken back or left unanswered at its start by `booking_withdrawn` and
  `booking_expired`; all of them are opened through this opener with no code of their own here: a pack's
  lands on the pane as above, a booking's on the session's page over its reader's pane.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]` (2026-12-12, Phase 4):
  what the bump means for a pack. A notice (an inbox row, a tapped notification) passes `tellingTheLists: true`
  through the protocol's three-parameter `open`: the coach-changes counter moves once, and the packs store and
  the coaches' lists, which are judged against that counter, read again on the pane landed on
  ([`../State/EGM.md`](../State/EGM.md), `MyPacksStore.loadIfStale`). A pack's card in a conversation calls
  `PackNoticeOpening.openCard(of:readBy:)`, which settles the reader's side from the row
  (`PackRef.side(of:)`: the coach when the reader's id is the row's `coachId`, the person who asked otherwise,
  a reader without an id included) and passes `false`: nothing is marked stale however often the card is
  tapped.
- `[lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh.run]` (2026-12-12, Phase 4): the
  order is fixed and the second read is conditional. `BookingsStore.reload()` first, awaited; when the store
  then says `loadFailed` the run ends there and the packs are not asked for; otherwise
  `PacksStore.reload(as: .booker)`. Both are `reload`s, never `loadIfStale`: a pull always asks. Each store
  reports its own failure to the shared popup, so a refresh that fails says so once: a connection that is not
  there fails the sessions, which speak for the pane as its failed state does, and earns one popup and not one
  per list; sessions that answer beside packs that do not earn the packs' one. The value holds no state and
  judges nothing else: it does not look at who the caller is (the stores do).
- `[lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.run]` (2026-12-13, the corrections round):
  one read at a time, keyed by what it is for. A turn of `run` asks `ask()` what the page needs read; `nil`
  ends it. The read goes through the flight's `SingleFlight` under the ask and the count of `end()`s so far:
  a caller that asks for the very read that is out joins it and shares its outcome, and one that asks for
  another waits it out. Once the flight is this read's, `ask()` is asked again and the read is made only
  where it still names the same one: the answer waited for may have brought the week, or the page may have
  moved on, and then nothing is sent. The read itself runs in a task of its own (`request`), which the
  caller awaits; so a caller that is cancelled (a view's task, restarted by every move) takes no request
  down with it, and a cancelled caller starts no further turn (`Task.isCancelled` ends the loop). After a
  read `ask()` is asked once more, and the loop goes on while it names another read than the one just made:
  a read that failed is not repeated here (the same ask twice ends the loop), and a read another need
  replaced while it waited gives way to that one. There is no retry, no timer and no back-off in it.
- `[lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.end]` (2026-12-13, the corrections round):
  the page closing, or having nothing more to read. `ended` is counted up and the request that is out is
  cancelled; a turn that waited behind it finds the count moved and makes no read, and a read asked for
  after an `end()` never joins one from before, which was cancelled (the count is part of the flight's key).
  The flight can be used again after `end()`: a page that comes back on screen reads anew. `follow(ask:read:)`
  takes the count as it stands at the call and runs the same turns in an unstructured task, so a read
  nobody waits for follows whatever is out and is dropped by an `end()` that comes before its turn
  [`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.follow`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land]` (2026-12-14, after the
  judges looked): what is no news lands before the coach is read. A conversation's card and a row of
  Activity (`tellingTheLists: false`) were drawn from what the app already holds, so where the store holds a
  coach (`coach.isCoach`) its word is the pane: for the coach's side the landing is made at once, with no
  read awaited before it, and the store is read behind it by its own rules (`coach.loadIfStale()`, after the
  landing and its log line; since 2026-12-15 quietly, `coach.loadIfStale(quietly: true)`, and a row of
  Activity comes in through `openRow(of:as:from:)`: the items of that date below). Until this date every opening for the coach's side awaited the coach first, so
  a tap on a session a coach gave, in Activity, waited for a round trip before the profile sheet lowered
  (the second judge's D12, the row that waited about a second). News is unchanged: a notice and a tapped
  notification record the change first, which makes the store stale, and settle the coach before the landing
  (`settleCoach()`: `loadIfStale()` for a coach the store holds, `reload()` for an answer of "no coach"),
  since the pane follows the answer. What is no news still asks first where the store holds no coach: the
  pane cannot be told without the answer, and someone who then still is none lands on My sessions with the
  warning. A booker's side reads nothing either way. The refusal in a build without the tab still comes
  first, and a pack's landing goes the same way through the same function
  [`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open`,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.settleCoach`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow]` (2026-12-15, the
  last wave): a row's booking travels with the session's page. The page opened by an id alone draws nothing
  of the session until its own read answers, unless the caller's bookings hold a copy, and they hold only
  what the caller booked: a row of Activity for a session the caller gave opened an empty page (Q1 of
  `LAST-FIX-BRIEF.md`). `openRow` lands as what is no news lands (the rule of 2026-12-14 above: at once on
  the store's word where it holds a coach, the coach asked first where it holds none, no change recorded)
  and pushes the destination made from the booking itself, so the page's first frame is what the row showed,
  on either side; the page still reads its booking as it opens. A conversation's card carries no booking and
  keeps opening by the id (`openCard(for:bookingID:)`)
  [`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land]` (2026-12-15, the last
  wave): the read behind a landing that is no news is quiet, `coach.loadIfStale(quietly: true)`. The page
  that just opened tells its own failed read, and the coach's is the Coaching pane's to tell: a connection
  that is not there earned two popups for one tap before (Q4 of `LAST-FIX-BRIEF.md`). A failure of that
  read is kept by the store and told by its next read aloud, as any quiet read's is
  ([`../State/EGM.md`](../State/EGM.md)). The reads before a landing (`settleCoach()`, for news and where
  the store holds no coach) are aloud, as before
  [`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.settleCoach`].
- `[lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read(_:)]` (2026-12-18, the fixes before the
  merge: a word is given only on what was asked): one booking read again (`GET /api/bookings/{id}`,
  `BookingRepository.booking(id:)`) for a list that holds it, before a word is written on a copy from before the app's
  last return. A guest reads nothing and is answered `.unanswered`. The backend's booking is `.fresh(booking)`.
  `AppError.bookingNotFound` is `.gone`: the backend no longer has the booking for the caller. Any other failure is
  `.unanswered` and, unless it is a cancellation, is logged at error and reported to the shared popup: the read is
  aloud, since the caller's tap comes to nothing because of it. An answer of any kind for a caller who left meanwhile
  is nobody's and reads `.unanswered` (`IdentityProvider.isStillCaller`, the dropped answer named `Booking read
  again`). What becomes of each answer is its owner's: the store places a changed booking as a write's is placed and
  drops one that is gone, the pane tells the sibling screens ([`../State/EGM.md`](../State/EGM.md),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Services/BookingReread.swift:BookingReread.Answer`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land]` (2026-12-18, the fixes before
  the merge: navigation after a wait): a landing that waited is made only for the caller who was told, in the session
  they were told in. Where the coach must be read before the pane is known (the coach's side of news, and of what is
  no news while the store holds no coach), the place is taken before the read (`places.stand()`) and asked about after
  it (`places.isStillCaller(at:orDrop:)`): after a sign-out, another account, or the same person signing in again,
  nothing lands and nothing is logged as opened; the keeper's debug line names what was dropped. Only the caller half
  of the place is asked, not where they stood: a landing takes the caller from wherever they are. The paths that do
  not wait ask nothing: the booker's side, and what is no news where the store holds a coach, land at once as before.
  A change that news records is still recorded before the wait, as it was: it moves a counter and names nobody. The
  refusal in a build without the tab still comes first. What was wrong: the landing was written over the reset a
  sign-out makes, so Coaches was selected and the session's page stood on its stack for whoever came next, a guest
  included [`lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping.isStillCaller(at:orDrop:)`,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.settleCoach`].
- `[lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive]` (2026-12-18, the fixes before the
  merge: links at a cold launch): the router's rules are as they were, and it still honours a link as soon as it is
  handed over. What changed is when that is: the composition root opens a link in a task of its own that first joins
  the launch's check of the cached session (`lily/App/AppDependencies+CoachShare.swift:AppDependencies.openLink`,
  `sessionController.restore()`), and routes it after the check, once, for whoever is signed in then or under the
  landing for whoever comes in; with the check answered nothing is waited for. Before, a coach's link that
  cold-launched the app with a cached session the pool no longer had was routed at once and swept with that session,
  and opened nothing. A group chat's invite link goes the same way and is asked first
  ([`../../../App/EGM.md`](../../../App/EGM.md)).

## Side Effects

- `BookingNoticeOpener`: none of the following in a build without the Coaches tab: there the call only writes its
  warning line.
- `ChangeTracker.recordChange()` on the coach-changes counter, once per call; since 2026-12-11 (Phase 2) only
  for a call with `tellingTheLists` true, so a conversation's card records none.
- Network, only for a coach's notice and only through the injected store: `CoachProfileStore.loadIfStale()`
  while the store holds a coach (a request only when that coach is stale), `CoachProfileStore.reload()`
  otherwise (one request for a signed-in caller).
- Navigation: `AppNavigation.showCoaches(_:pushing:)` (`selectedTab`, `coachesPath`, which then holds the
  session's page alone, `coachesSegment`, `coachesLanding`, `coachesStack` when pages were pushed,
  `keepsTabBarWhole`, `isProfilePresented`, `coachesLanded` and, through `lowersReviewSheet`, the review sheet;
  for the session that already stands, `selectedTab`, `coachesSegment` and the sheets alone).
- Log lines, category `.coaches`, ids only: at info `Booking <id> opened from <source> on <segment>`; at warning
  `Booking <id> was announced to a coach, but the caller is none` and (2026-12-07, slice Y6a) `Booking <id> not
  opened from <source>: coaches are switched off in this build`.
- `SessionMessenger` (2026-12-11): network only through the injected `ConversationStarting`, one start per
  conversation opened and none where no conversation is offered or one is opening; no navigation, no change
  recorded, nothing to `ErrorCenter`. One log line, category `.coaches`, at info, ids only: `Conversation <id>
  opened from booking <id>`, and since 2026-12-13, for a conversation opened by the person alone, the same
  line ending `opened from the card of user <id>`. Since 2026-12-11 (Phase 2) a `send` also goes through the injected
  `RoomMessageSending`: one `send(_:to:)` per message that got as far as its conversation, after one start of
  that conversation unless an earlier message of this messenger went into it; none where the call is dropped
  before that. What a send does beyond the messenger is the sender's
  (`lily/Features/Chat/Services/RoomMessageSender.swift:RoomMessageSender` in the app,
  [`../../Chat/Services/EGM.md`](../../Chat/Services/EGM.md)): the request, the cached room and the caller's
  chats, and a failure's report to `ErrorCenter`. The messenger itself still reports nothing, navigates nowhere
  and records no change of coaches. Two more lines, category `.coaches`, ids only, the words never: at info
  `Message <clientMessageID> sent to conversation <id> from booking <id>`, once per message that went; at
  warning `Nothing is sent from booking <id>: this messenger only opens conversations`.
- `CoachLinkRouter` (2026-12-11, Phase 2): no request, no change recorded, nothing to `ErrorCenter`, nothing
  stored. Navigation, for a coach's link in a build with the tab: `AppNavigation.showCoaches(_:pushing:)`
  (`selectedTab`, `coachesPath`, which then holds the coach's page alone, `coachesSegment`, `coachesLanding`,
  `coachesStack` when pages were pushed, `keepsTabBarWhole`, `isProfilePresented`, `coachesLanded` and, through
  `lowersReviewSheet`, the review sheet; for the page that already stands, `selectedTab`, `coachesSegment` and
  the sheets alone). Log lines, category `.coaches`, at info, the coach's id only (a share
  link carries no secret, so the id may be logged): `Link to coach <id> opened their page` and `Link to coach
  <id> ignored: coaches are switched off in this build`. A URL that is no coach's link writes nothing.
- `CoachSharing` (2026-12-11, Phase 2): none of its own. The model it makes logs its own lines and copies to the
  pasteboard it was handed ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `BookingNoticeOpener` for a pack (2026-12-12, Phase 4): the same effects as for a booking, and none in a build
  without the Coaches tab but the warning line. `ChangeTracker.recordChange()` once per call with
  `tellingTheLists` true; network only for a coach's notice and only through the injected store, as above;
  navigation `AppNavigation.showCoaches(_:)` (`selectedTab`, `coachesPath` emptied, `coachesSegment`,
  `coachesLanding`, `coachesStack` when pages were pushed, the shell's sheets lowered). `pane(for:)` has no
  effect at all. The log lines are the booking's with another subject (the private `land` takes the subject
  as text, so a booking's lines read as they did), category `.coaches`, the pack's id only: at info `Pack <id>
  opened from <source> on <segment>`; at warning `Pack <id> was announced to a coach, but the caller is none`
  and `Pack <id> not opened from <source>: coaches are switched off in this build`. The source of a
  conversation's card is `a conversation`, for a booking and for a pack.
- `MySessionsRefresh` (2026-12-12, Phase 4): network only through the two injected stores, one bookings read
  and, when that answered, one packs read of the booker's side; no navigation, no change recorded, no log line
  and nothing to `ErrorCenter` of its own (the stores log and report their reads).
- `StartsFlight` (2026-12-13, the corrections round): no request, log line, report or storage of its own;
  what a read asks, logs and reports is its caller's closure
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). It spawns tasks: one per read that is made (`request`,
  inside the `SingleFlight`'s own task), cancelled by `end()`, and one unstructured task per `follow`, which
  holds the flight and its two closures until its turns end. No timer and no notification
  [`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight.run`].
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land]` (2026-12-14, after the
  judges looked): for the coach's side of what is no news, with a coach in the store, the effects come in
  another order: the landing (`AppNavigation.showCoaches(_:pushing:)` or `showCoaches(_:)`, which lowers the
  shell's sheets), the info line "<subject> opened from <source> on <pane>", then one
  `CoachProfileStore.loadIfStale()` (since 2026-12-15 `loadIfStale(quietly: true)`, which reports no
  failure), which costs a request only where the store is stale. No change is
  recorded for it, as before. For news the order is the one it was: the change, the coach, the landing, the
  line.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow]` (2026-12-15, the
  last wave): the effects of a landing that is no news, in that order (the landing through
  `AppNavigation.showCoaches(_:pushing:)`, the info line "Booking <id> opened from <source> on <pane>", then
  for the coach's side with a coach in the store one `CoachProfileStore.loadIfStale(quietly: true)`); no
  change is recorded. The quiet read reports nothing to the shared popup.
- `[lily/Features/Coaches/Services/BookingReread.swift:BookingReread.read(_:)]` (2026-12-18, the fixes before the
  merge): one `GET /api/bookings/{id}` per call for a signed-in caller, none for a guest. Log lines, `.coaches`, ids
  only: at info `Read booking <id> again for the word on it`; at warning `Booking <id> is gone; its list drops it`; at
  error `Reading booking <id> again failed: <error>`, with the error reported to `ErrorCenter`; and the caller check's
  own line for an answer dropped under `Booking read again`. It records no change and keeps nothing: both are its
  owner's.
- `BookingNoticeOpener` (2026-12-18, the fixes before the merge): around the coach's read on the path that waits, one
  `PlaceKeeping.stand()` before and one `isStillCaller(at:orDrop:)` after. A landing that is dropped makes no
  navigation call and writes no `opened from` line; the keeper logs, at debug under `.cache`, `<subject> announced
  from <source> for a previous caller dropped` or `… for a session that ended dropped`, where the subject is `Booking
  <id>` or `Pack <id>`. No new effect on the other paths; `CoachLinkRouter` does what it did.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `BookingNoticeOpenerTests` in
  `lilyTests/Coaches/BookingNoticeTests.swift`
  (`aBookersNoticeOpensTheSessionOverMySessionsAndMarksTheListsStale`,
  `aCoachsNoticeOpensTheSessionOverCoachingOnceTheCoachIsKnown`, both named `...LandsOn...` until 2026-12-11,
  `someoneWhoIsNoCoachLandsOnMySessions` and, since
  2026-12-08 (slice Y7), `aCoachsNoticeAsksAgainWhenTheStoreKnowsOfNoCoach`: one `reload()` and no
  `loadIfStale()` turn an answer of "no coach" into the Coaching pane; the second now pins one `loadIfStale()`
  and no `reload()` for a coach the store holds, the third one `reload()` for the coach's notice and none for
  the unknown role). Since 2026-12-11 each of the four also pins the Coaches path as the session's page alone,
  under the side the notice named, and two more pin the landing:
  `theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage` (`StackPageRule.builds` over
  `coachesPagePath`: the session, not the old stack's top page) and
  `aNoticeAboutTheSessionThatStandsShowsItAndPushesNothing` (one landing, no new stack, the counter at 2, two
  info lines). The conversation's card (2026-12-11,
  Phase 2): `aConversationsCardOpensTheSessionAndMarksNothingStale` (`tellingTheLists: false` for a coach the
  store holds, over a pushed page: the session alone over Coaching, one `loadIfStale()`, the counter at 0;
  opened again while the session stands, still one landing and the first one's new stack alone, the counter
  still at 0, two info lines mentioning `Booking b1 opened from a conversation`). That the conversation's card
  is what passes `false` is read from
  `lily/Features/Chat/Views/BookingRowView.swift:BookingRowView` and pinned by no unit test; the inbox's side
  records `tellingTheLists` true through the protocol's three-parameter `open`
  (`SpyBookingNoticeOpener` in `lilyTests/Support/CoachScreenDoubles.swift`, whose record of an opening
  compares equal only with `tellingTheLists` true, in
  `BookingNoticeTests.aTapOpensThePaneOfTheSideItWasWrittenFor`). The suite runs over `SpyCoachProfileStore`;
  that the notice's bump costs a real
  `MyCoachStore` no read is pinned by the store's own suites ([`../State/EGM.md`](../State/EGM.md)). Through the
  composition root `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes` and
  `aConversationCarriesTheRequestAndANotificationOpensItsPane`, and since 2026-12-11
  `AppDependenciesSessionPageTests.aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered`
  (`lilyTests/App/AppDependenciesSessionPageTests.swift`); the callers' sides in
  `BookingNoticeTests.aTapOpensThePaneOfTheSideItWasWrittenFor` and `lilyTests/Push/BookingPushTests.swift`; the
  navigation's side in `AppNavigationCoachesTests`
  (`aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt`,
  `theLandedPageIsRecordedOnlyWhileThePathIsTheLandings`, `aLandingOnThePageThatStandsShowsItAndPushesNothing`,
  `aLandingWithAPageMovesNothingInABuildWithoutTheTab` and, since 2026-12-11 (Phase 2),
  `aLandingOnAPageCoveredByWhatItPushedLandsAnew`: a conversation pushed on the path over the session's page,
  then a landing on that session, is a new stack and a second landing with the session alone on the path). That
  a session's page has its conversation pushed on the tab's path:
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`. No
  test drives the opener itself over a session's page covered by its conversation.
- `SessionMessenger` (2026-12-11), under the same command: `SessionMessengerTests` in
  `lilyTests/Coaches/SessionMessengerTests.swift`, over `FakeConversationStarter` and `SpyLogger`
  (`theConversationIsWithTheOtherSideOfTheBooking`: the coach's id for the person who booked, that person's for
  the coach, one info line each; `noConversationIsOfferedWithoutChatOrWithADeletedAccount`: nothing is started;
  `aSecondTapWhileOneIsOpeningIsDropped`, with the starter held; `aConversationThatDidNotStartOpensNothing`: no
  line; since 2026-12-13 `aPersonWithNoBookingIsWrittenToByTheSameRules`: offered by the same rule, a
  booking's conversation and a second tap dropped while the person's is opening, nothing started for an
  account that is gone, one info line "opened from the card of user <id>" and none "opened from booking").
  Since 2026-12-11 (Phase 2) there is one test double of `SessionMessaging`, `NoChatMessaging`
  (`lilyTests/Support/ApproveInviteDoubles.swift`), for someone who cannot be written to (there was none until
  then); the view models' suites otherwise run over a real `SessionMessenger` on the fake starter.
- `SessionMessenger.send` (2026-12-11, Phase 2), in the same suite, which since then also runs over
  `FakeRoomMessageSender` (`lilyTests/Support/SessionDoubles.swift`: every send recorded with its room, answered
  `.sent` or `.failed` with a scripted error, and held on request):
  `aMessageGoesIntoTheConversationAndTheNextCostsItsSendAlone` (two messages, one start, two info lines
  mentioning `sent to conversation <id> from booking session`, no line with the words),
  `theCoachsMessageGoesToWhoeverBooked`, `wordsThatDidNotGoAreSentAgainUnderTheSameId` (the retry, typed with
  spaces around it, goes under the first try's `clientMessageID` after a second start; the same words once more
  go under another id with no further start), `aMessageThatFailedAnswersWhatFailedIt`
  (`.failed(.rateLimited(retryAfter: 30))` and `.failed(.network)` as the sender answered them, `.dropped` with
  no send for a conversation that did not open, `.sent` once it went),
  `nothingIsSentWhereNoConversationIsOfferedOrOpens` (a deleted account, chat pulled from the build, a messenger
  made without a sender with its one warning mentioning `only opens conversations`: no start and no send; a
  conversation that did not open: one start, no send) and `aSecondMessageWhileOneIsOnItsWayIsDropped` (with the
  sender held, a second message and a conversation asked for are both dropped; free again once the first
  went). The sender's own `.dropped`, a cancellation, is not scripted by the fake: that the messenger hands it
  on and forgets the conversation is read from the code and pinned by no test, and so is that a conversation
  opened by `conversation(for:as:)` is not kept for a later `send`. The outcomes the sender itself answers are
  pinned by `RoomMessageSenderTests` ([`../../Chat/Services/EGM.md`](../../Chat/Services/EGM.md)). Through the
  composition root, on the mock world: `AppDependenciesRequestSentTests` in
  `lilyTests/App/AppDependenciesRequestSentTests.swift`
  (`theSchedulePageIsGivenTheWayToWriteToItsCoach`;
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach`: a ready line and typed words sent
  through `makeSessionMessenger()` are the caller's last two text rows in the conversation with the coach, and
  the caller's chats hold that conversation with the last of them as its last message, without a reload).
- `CoachLinkRouter` (2026-12-11, Phase 2), under the same command: `CoachLinkRouterTests` in
  `lilyTests/Coaches/CoachLinkRouterTests.swift`, over a real `AppNavigation` and `SpyLogger`:
  `aCoachLinkShowsTheCoachsPageAloneOverFind` (from another tab, another pane, a pushed page and the profile
  sheet up: the Coaches tab on Find, the sheet down, the path the coach's page alone, `coachesPagePath.landing`
  that page, one info line mentioning the id and `opened`),
  `theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace` (one landing and no new stack for the repeat, a
  second landing for another coach), `aBuildWithoutCoachesTakesNoLink` (`false`, the tab, the path and the
  profile sheet as they were, one info line mentioning the id and `switched off`) and
  `anyOtherAddressIsLeftAlone` (an invite link, another host, a longer path: `false`, nothing moved, no line).
  Through the composition root (`AppDependencies.receiveLink`), on the mock world:
  `aGuestIsShownTheCoachByTheLink` (the page loads the coach for a guest and reports nothing),
  `aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter` (the invite router is asked first and keeps its
  pending link), `aDebugLaunchOpensTheCoachsPage` (`-open-url` on a launch nobody signed in to: the Coaches path
  holds the page) and `aLinkToNobodyOpensAPageThatFindsNoCoach` (`true`, and the page's own read reports
  `.coachNotFound`). The link's shape is pinned by `CoachShareLinkTests` ([`../Models/EGM.md`](../Models/EGM.md));
  the chat's way in by `MessageLinkOpenerTests.aCoachsShareLinkOpensTheirPageInTheApp`
  (`lilyTests/Chat/MessageLinkOpenerTests.swift`). The router's suite sends no link to a coach whose page is
  covered by what it pushed: that such a landing lands anew is pinned on the navigation
  (`AppNavigationCoachesTests.aLandingOnAPageCoveredByWhatItPushedLandsAnew`, with a session's page and its
  conversation).
- `CoachSharing` (2026-12-11, Phase 2), under the same command:
  `CoachShareViewModelTests.theRootMakesTheSheetForTheCallersOwnCoach`
  (`lilyTests/Coaches/CoachShareViewModelTests.swift`: under `-mock-coach`, the model made by
  `AppDependencies.makeCoachShareViewModel(for:)` and the one made by `AppDependencies.coachSharing` carry the
  same link, the coach's own). That `nil` comes back for a coach without a link is pinned on the model itself
  (`CoachShareViewModelTests.aCoachWithoutALinkHasNoSheet`), not through `CoachSharing`. That the root sets the
  environment's value and the Coaching pane's chip reads it is pinned by no unit test.
- As rendered (2026-12-11), `./scripts/ci.sh ui`:
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest` (an
  inbox card and the conversation's request card, as the mock coach) and, for "Message",
  `LilyCoachBookingTests.testARequestsPageOffersItsWithdrawalAndACardsMessageOpensTheChat`
  (`lilyUITests/LilyCoachBookingTests+Session.swift`). Since 2026-12-11 (Phase 2), against the mock world: a
  confirmed session's card in a conversation opens the session, for the person who booked
  (`LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession`,
  `lilyUITests/LilyCoachBookingTests+ChatCards.swift`, which also taps the card again in the conversation the
  session's page opened: the conversation goes and the session shows, with Back to My sessions) and for the
  coach
  (`LilyCoachingTests.testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession`,
  `lilyUITests/LilyCoachingTests+ChatCards.swift`); "Say hello" sends through the messenger
  (`LilyCoachBookingTests.testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach` and
  `testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords`,
  `lilyUITests/LilyCoachBookingTests+RequestSent.swift`); a coach's link opens that coach's page for a guest and
  Back leads to Find (`LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`,
  `lilyUITests/LilyCoachesTests+Link.swift`, launched with `-open-url`: a UI test cannot tap a universal link).
  The Coaching pane's share chip, the one caller of `CoachSharing` through the environment, is rendered by no
  UI test; the share sheet itself is, from the coach's own page
  (`LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`,
  `lilyUITests/LilyCoachingTests+Share.swift`).
- The build without the tab (2026-12-07, slice Y6a): `CoachesFlagTests.aNoticeOpensNothingAndAsksNothing` in
  `lilyTests/Coaches/CoachesFlagTests.swift`, over an `AppNavigation(tabs:)` that leaves Coaches out (the tab
  stays where it was, the counter at 0, no coach load, one warning mentioning `Booking b1 not opened` and
  `switched off`). Not rendered: the flag is a compile-time constant, on in every configuration.
- A pack's notice (2026-12-12, Phase 4), under `./scripts/ci.sh unit`: `PackNoticeOpenerTests` in
  `lilyTests/Inbox/PackNoticeOpenerTests.swift`, seven tests over a real `BookingNoticeOpener` held as `any
  PackNoticeOpening`, `SpyCoachProfileStore`, a real `ChangeTracker` and `AppNavigation`, and `SpyLogger`.
  `aPlayersNoticeLandsOnMySessionsAtTheRootAndMarksTheListsStale` (over a pushed page and the profile sheet:
  My sessions with an empty path, the sheet lowered, one landing and one new stack, the counter at 1, no read
  of the coach, one info line mentioning `Pack p1 opened from notice i1`),
  `aCoachsNoticeLandsOnCoachingAtTheRoot` (one `loadIfStale()` and no `reload()` for a coach the store holds,
  Coaching with nothing over it, the counter at 1), `whatACardSaysOfItsTapIsWhereTheTapLands` (`pane(for:)`
  and `openLabel(for:)` against the landing for a coach the store holds, for someone a notice calls a coach
  who is none, with the one `reload()` and the warning, for the person who asked and for an unknown side; the
  coach's label differs from the booker's), `aCoachTheStoreLearnsOfAtTheTapLandsOnCoachingAndTheLabelFollows`
  (one `reload()`, Coaching, and `pane(for: .coach)` is Coaching afterwards),
  `aConversationsCardLandsOnThePaneAndMarksNothingStale` (`openCard(of:readBy:)` for the pack's coach over a
  pushed page: Coaching at the root, the counter at 0; tapped again, two landings, the counter still at 0, two
  info lines mentioning `Pack p1 opened from a conversation`; read by someone else, My sessions),
  `theCardsTapIsNoNewsOfItsPack` (over `SpyPackNoticeOpener`, `lilyTests/Support/PackNoticeDoubles.swift`: the
  side by the reader's id, `tellingTheLists` false, the source `a conversation`) and
  `withoutTheCoachesTabANoticeOpensNothing` (the tab stays, no landing, the counter at 0, one warning
  mentioning `coaches are switched off`). The booking's side of the shared step is still pinned by
  `BookingNoticeOpenerTests` above. The callers' sides are in other contracts: the inbox's rows
  ([`../../Inbox/ViewModels/EGM.md`](../../Inbox/ViewModels/EGM.md), `lilyTests/Inbox/PackNoticeTests.swift`),
  the push tap (`lilyTests/Push/PackPushTests.swift`), the card (`lilyTests/Chat/PackUpdateCardTests.swift`)
  and the composition root (`lilyTests/App/AppDependenciesPackNoticeTests.swift`). Not pinned by a test: that
  a session's card passes through `BookingNoticeOpening.openCard(for:bookingID:)` (read from
  `lily/Features/Chat/Views/BookingRowView.swift:BookingRowView`; the opener's side of it is
  `aConversationsCardOpensTheSessionAndMarksNothingStale` above, which calls the four-parameter `open`).
- `MySessionsRefresh` (2026-12-12, Phase 4), under the same command: `MySessionsRefreshTests` in
  `lilyTests/Coaches/MySessionsRefreshTests.swift`, three tests over `CoachScheduleHarness`
  (`lilyTests/Support/CoachScheduleHarness.swift`) with the real `MyBookingsStore` and `MyPacksStore` over fake
  repositories: `aRefreshAsksForTheSessionsAndThePacksEveryTime` (each list asked once per pull as the booker,
  twice after two pulls, no popup), `aRefreshThatFailsWholeSaysSoOnce` (both reads set to fail with
  `.network`: one popup, the bookings store failed, the packs never asked) and
  `aRefreshWhosePacksFailSaysSoOnce` (one popup, the packs' side failed and the bookings not). That My
  sessions' pull is wired to it is read from
  `lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.refreshMySessions` and pinned by no test.
- Phase 4 as run (2026-12-12): after the review's fixes of that evening nothing could be run on a simulator
  (`xcodebuild` had lost the simulator service system-wide; `docs/notes/build-test-and-simulator.md`, same
  date). The tree compiles for all three targets and lints; the unit and UI numbers of the suites named in the
  two bullets above are owed after a reboot.
- The corrections round (2026-12-13), under `./scripts/ci.sh unit`; this entry names what pins each fact
  and claims no run. `StartsFlight` has no suite of its own: it is pinned through the two pages that hold
  one, with the repository's reads held and released by the tests. `CoachScheduleReadsTests`
  (`lilyTests/Coaches/CoachScheduleReadsTests.swift`):
  `aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice` (the read asked for behind one that
  is out decides anew), `aFingerCrossingTheHalfWayPointBackAndForthMakesOneRequest`,
  `aMoveTakesDownNoReadThatIsOut` (a cancelled caller takes no request down),
  `aReadThatFailsAfterThePageMovedOnIsToldToNobody`, `thePageThatLeavesTheScreenEndsWhatIsOut` (`end()`)
  and `aReloadWaitsForTheWeekOnScreenAndTheReadAheadFollows` (`follow`); `NewTimeWeeksTests`
  (`lilyTests/Coaches/NewTimeWeeksTests.swift`):
  `aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice`,
  `aRefusedProposalIsNotHeldByTheReadAhead` and `thePageThatLeavesTheScreenEndsWhatIsOut`;
  `CoachScheduleViewModelTests.aCancelledCallerAsksForNothing`. No suite drives `StartsFlight` by itself,
  so its rules are pinned only as far as these pages exercise them. A coach's link on either host:
  `CoachShareLinkTests` (the link's shape on both hosts) and `LinkHostsRoutingTests`
  (`lilyTests/Navigation/LinkHostsRoutingTests.swift`,
  `aCoachsLinkOnTheOtherHostShowsThePageThatStands`), beside `CoachLinkRouterTests`, with
  `lilyUITests/LilyCoachesTests+FormerHostLink.swift`
  (`testACoachLinkOnTheFormerHostOpensThatCoachsPage`) on screen. The four notices the round added are
  opened through `BookingNoticeOpener` as every notice is: `UntoldChangeNoticeOpeningTests` and
  `BookingWithdrawnNoticeTests` under `lilyTests/Inbox`
  ([`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md)).
- (2026-12-14, after the judges looked) Under `./scripts/ci.sh unit`: `BookingNoticeOpenerReadTests`
  (`lilyTests/Coaches/BookingNoticeOpenerReadTests.swift`, a real opener over a fake own-coach store):
  `whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter` (a row of Activity for a coach the store holds: at the
  moment of the store's one `loadIfStale()` (since 2026-12-15 one quiet load, counted apart on the double)
  the session already stands on the path and the profile sheet is
  down, no `reload()`, no change recorded, one "Booking b9 opened from Activity" line; a notification for
  the same caller is read first and then landed, with the change recorded) and
  `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst` (one `reload()`, then the Coaching pane). The older
  suites of the opener stand (`BookingNoticeOpenerTests`, `PackNoticeOpenerTests`). Not pinned: the same
  order for a pack's card, and the wait a tap on an Activity row still has on a simulator, which is the
  landing drawing the Coaches root and the session's page and no read
  ([`../../Profile/EGM.md`](../../Profile/EGM.md)). No run and no numbers are recorded here.
- (2026-12-15, the last wave) Under `./scripts/ci.sh unit`; no run and no numbers are recorded here.
  `BookingNoticeOpenerReadTests` has three tests now: `whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter`
  goes through `openRow` for the row and pins that the read behind the landing is the quiet one (one quiet
  load on `SpyCoachProfileStore`, "one popup is enough") while news is read as before;
  `aRowsBookingTravelsWithTheSessionsPage` (the page is pushed with the row's booking, on either side, and
  the row is no news); `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst`. Through the composition root:
  `AppDependenciesActivityTests.aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking` and
  `aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet` (`lilyTests/App`). UI:
  `LilyProfileTests.testACoachsActivityAlsoListsTheSessionsTheyGave` (the page over Coaching with what the
  row showed on it). Not pinned: a failed quiet read behind a landing and who then tells it. Known and left:
  the wait a tap on an Activity row still has on a simulator (the landing's own drawing), and a notice
  tapped while the request's sheet stands on the schedule page, which was not filmed.
  (Superseded 2026-12-16, the improvements round: the case is decided and pinned. The request's sheet stands
  above the Coaches stack and yields with the shell's sheets to the notice's screen, and its request then leads
  nowhere: `AppNavigationRequestSheetTests`, `RequestSheetYieldTests`,
  `AppDependenciesRequestSentTests.aNoticeTappedWhileTheRequestsSheetStandsLowersIt`;
  [`../State/EGM.md`](../State/EGM.md). It is still not filmed. No source of this directory changed.)
- (2026-12-18, the fixes before the merge) Under `./scripts/ci.sh unit`; the suites were read, not executed, in this
  documentation pass, and the run is the merge gate of 2026-12-18.
  - `BookingReread` has no suite of its own. Through the store, `MyBookingsStoreRereadTests` (`lilyTests/Coaches`):
    `aBookingReadAgainUnchangedIsNoNewsAndIsOfThisStay`,
    `aBookingReadAgainChangedTakesItsPlaceAndTheSiblingScreensAreTold`,
    `aBookingThatCannotBeReadStaysAsOldAsItWasAndThePopupSaysWhy`, `aBookingTheBackendNoLongerHasLeavesTheList` and
    `aBookingReadForACallerWhoLeftIsDropped`; through the pane, `CoachingDashboardWordTests`
    (`aWordOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst`,
    `aWordWhoseBookingCannotBeReadAfterTheAppWasAwaySendsNothing`).
  - `BookingNoticeOpener`: `BookingNoticeOpenerReadTests` has five tests now. The two new ones:
    `aLandingThatWaitedThroughASignOutIsNotMade` (the tab, the pane and the stack are as the sign-out left them, one
    `previous caller dropped` line, no `opened from` line) and
    `aLandingThatWaitedThroughASignOutAndTheSamePersonsSignInIsNotMade` (a booking's notice and a pack's, each dropped
    with `session that ended dropped`, and a notice tapped in the new session lands). The keeper itself:
    `ShellPlaceKeeperTests` (`lilyTests/Navigation`,
    [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The older suites of the opener stand
    (`BookingNoticeOpenerTests`, `PackNoticeOpenerTests`).
  - `CoachLinkRouter` behind the session check: `AppDependenciesOpenedLinkTests` (`lilyTests/App`):
    `aCoachLinkOutlivesACachedSessionThePoolNoLongerHas`, `aCoachLinkIsRoutedAfterARestoredSessionTookItsStartTab`,
    `aCoachLinkIsRoutedOnceForAVerifiedSession`, `aLinkAfterTheCheckIsRoutedAtOnce`, and for an invite link
    `anInviteLinkOutlivesACachedSessionThePoolNoLongerHas`. `CoachLinkRouterTests` stands as it was.
  - On screen: the coach UI classes were split for the CI's shards. The walks this file cites under
    `LilyCoachingTests+Share` are `LilyCoachSetupTests`' now, in a file of the same suffix, and those under
    `LilyCoachBookingTests+ChatCards` and `+Session` are `LilyCoachSessionsTests`'; the test names are as they were,
    and the entries above name the classes of their dates.
  - Not pinned: `BookingReread` by a test of its own (a guest's read, a cancelled read); a dropped landing on the path
    of what is no news while the store holds no coach, which waits the same way; and, at the composition root, two
    links handed over before the check answers, which are routed in the order their tasks wake in.

- **2026-12-26, the review's low bucket (LA2-05): written, compiled, not run.**
  `PlaceKeeping.conversation(_:refusingGuests:_:)` is the one wait before a conversation is shown: the place is
  taken, the conversation asked for, and it is answered only where the caller still stands
  (`lily/Features/Coaches/Services/ConversationOpening.swift:conversation`). `refusingGuests` keeps what My
  sessions and Home did before the wait; the session's page and the Coaching pane pass none. Pinned by the five
  callers' existing tests.
