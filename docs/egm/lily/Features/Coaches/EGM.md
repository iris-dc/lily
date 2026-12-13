# Coaches

Source: `lily/Features/Coaches/`

## Overview

The Coaches feature of the iskra app (code name lily): a regular user becomes a coach with offers, general hours and
a place; anyone finds coaches, picks a start from a coach's week and asks for a session; the coach approves or
declines; either side cancels before the start; the person who booked reviews the session once it ended. Slice Y1
of the coaches plan (2026-12-06) built the data layer alone. Slice Y2 (2026-12-06) built the first screens on it:
the Coaches tab, a fourth tab between Explore and Chats ([`../Shell/EGM.md`](../Shell/EGM.md)), whose root shows
Find, the coaches around the user with a search field and a filter; a coach's page with the prices, the place and
the newest reviews; and the list of all of a coach's reviews. The tab's stack is `AppNavigation.coachesPath`
([`../../Core/Navigation/EGM.md`](../../Core/Navigation/EGM.md)). Slice Y3 (2026-12-07) built booking: the
schedule page behind "Book a session" (the offer, the week of the device's calendar as a grid of the offer's
starts, the pinned bar that spells the chosen session, the request sheet) and My sessions, the root's second
pane, the caller's bookings as an agenda with the cancel of a request and of a confirmed session. A request
that went through lands the caller on the tab's root with My sessions showing (`AppNavigation.showCoaches(_:)`);
since 2026-12-11 (Phase 2) once its sheet, which then says "Request sent", has been closed.
Slice Y4 (2026-12-07) built the coach's side. Becoming a coach: the way into coaching on Find (since 2026-12-11
a card that stands first until the caller puts it away and a quiet row under the list from then on; the row
alone until then) and, since 2026-12-11, a row on the profile sheet open a paged flow in the creation wizard's
chrome ([`../Create/EGM.md`](../Create/EGM.md)), seven steps since 2026-12-11 (what coaching on iskra comes
to, the sports, the headline and the text about the coach, the offers, the place, the general hours, and a
look at the card and the prices as players will find them, whose button sends the draft; five steps until
then, sent from the hours) over one draft, a full-screen cover on a compact width and a form sheet elsewhere,
or the sign-in sheet for a guest, whose ask is kept through the sign-in; with the coach stored the caller
lands on the root with Coaching showing, since 2026-12-11 under the flow's end, which leads on to the pane or
to the schedule. Coaching, the root's third pane, which only a coach is offered, since 2026-12-11 read top-down
by what needs the coach: the requests to answer ("To answer", with their count) with Approve and Decline,
today's confirmed sessions as a line of hours, three chips to the coach's own pages, the week in one line (its
sessions, the new clients among them, the rating), then the confirmed sessions of the rest of this week and of
the weeks after with their cancel, and on every card the chat with whoever booked (until 2026-12-11: the
requests, the sessions, a line of numbers and three link rows). The coach's three own pages: the
schedule (general availability as weekly rules, each with its editor, over a week of the device's calendar as a
grid of half hours that a tap opens or closes on its date), the offers (each with its editor) and the coach
profile (the texts, the sports, the place and whether the coach is listed).
Slice Y5 (2026-12-07) built reviews and notifications. The review of a finished session is one sheet
(`CoachReviewSheet` over `CoachReviewViewModel`), presented once for the whole shell
([`../Shell/Views/EGM.md`](../Shell/Views/EGM.md)) and reached three ways through `ReviewPrompt`: "Rate" on a
finished session in My sessions, "Write a review" on a coach's page, and the prompt the shell raises by itself,
once per session and user on the device, never over another presentation and, since slice Y6a, never about the
sessions that were waiting beside the one it just asked about until the next launch or sign-in (the rule was
"never twice in a launch"). A review
can be reported from its card's menu, on the coach's page and in the list of all reviews, through the existing
report flow ([`../Groups/EGM.md`](../Groups/EGM.md), `ReportTarget.review`). A booking's notices reach the user
three ways, each outside this folder and each opening through `BookingNoticeOpening`: five kinds of inbox card
([`../Inbox/EGM.md`](../Inbox/EGM.md)), a tapped notification
([`../../Core/Push/EGM.md`](../../Core/Push/EGM.md)) and the request's card in the conversation between the two
([`../Chat/EGM.md`](../Chat/EGM.md); since 2026-12-11, Phase 2, the cards of an approval, a decline and a
cancellation too); a coach's notice lands on the Coaching pane, a booker's on My sessions,
and since 2026-12-11 each opens the session's own page over that pane.
The same slice brought the backend's later rules to the device: a request carries the offer's length and price
as the person saw them and is refused when the coach changed them since (`.offerChanged`, after which the
schedule page reads the coach again), the requests of a day are capped, and a request declined or withdrawn
leaves the lists a week later.
Slice Y6a (2026-12-07) fixed what the reviews of the feature found, with no new screen. A build without the tab
opens nothing of coaches: a landing moves nothing (`AppNavigation.shows(_:)`), a booking notice opens nothing,
the prompt is never raised, and outside this folder the booking inbox cards, the booking notifications and the
conversation's request card are left out. The Coaching pane's chat is pushed on the tab's path
(`AppNavigation.pushOnCoaches(_:)`), so a landing over it starts a new stack with its tab bar. The review sheet
goes down with the profile sheet for a screen shown under it (`AppNavigation.lowerShellSheets()`,
`ReviewPrompt.lower()`). A coach who is gone closes the page after one read and one popup, and the schedule
page, refused because the offer or the coach is gone, reads the coach once and shows what they offer now or
closes. Find's load is the model's own task, so a sport picked while a load is out is not lost with the view's
task. The coach's own grid takes a tap only while the week on screen is current, sends its reads and writes one
after another, and both grids draw the hours that hold something with one marked gap for the hours between,
which on the coach's grid is a button that draws them. The way into coaching is offered only once the backend
answered that the caller is no coach, and the flow's submit never replaces a stored profile
(`CoachProfileStore.offersBecomingCoach(signedIn:)`, `create(_:after:)`). My sessions has a fourth section, "Called
off", for declined and cancelled sessions whose time has not come. A refused booking request is logged at
warning, and the tests' contract samples are Laurel's own JSON.
Slice Y6b (2026-12-08), the close-out, walked the feature on a regular width (`LayoutMode`, never the device)
and changed three screens there, compact widths drawing as before: the filter sheet's submit is the form's last
row, the request sheet rests on the whole form sheet, and the request's card in a wide conversation keeps a
readable column ([`../Chat/Views/EGM.md`](../Chat/Views/EGM.md)). A half-typed offer or rule of the
become-a-coach flow survives a width change (`CoachWizardModel` keeps what is typed while the editor's entry
stands on the path).
No screen of the feature spins (2026-12-10): what a screen already knows draws at once and what it waits for
fades in where it is awaited (`LoadingSpace` and `arrivalFade(on:)`, [Components](../../Core/UI/Components/EGM.md)
and [Layout](../../Core/UI/Layout/EGM.md)). A coach's page never opens on an empty screen: it starts from the
opener's copy of the coach, else from the session's cache of the coaches the app read (`CoachCache`, filled by
Find's answers and every page read, cleared with the session), which My sessions fills ahead for the coaches
of its cards (`CoachPreloading`), else its header is drawn from what the opener knew (`CoachDestination.intro`,
a booking's name and sports of the coach) with the rest fading in under it. The cache is observable, so a page
that is already open on its header draws the coach the moment the fetch-ahead stores them, before its own read
lands. The two schedule pages name the week's days before the week answers, and the Coaching pane states no
count of the week's sessions before its first answer.
Phase 1 of the feature's second round (2026-12-11; plan and decisions in
`~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-contact-plan.md`) changed the app alone, on what the
backend already answers. The ways into coaching are a model of their own, `CoachDoor`, which the tab owns above
its stack ([`./State/EGM.md`](./State/EGM.md)): Find's card ("Not now" puts it away for this caller on this
device, `CoachDoorHints`) or quiet row, and the profile sheet's row "Coach on iskra", "My coaching" for a coach
(`CoachProfileRow`, an ask through `AppNavigation.requestCoachWizard()`); a guest who asks signs in and the
flow opens by itself once the backend has said they are no coach, for a moment and no longer. The flow has an
intro, a preview and an end (`CoachWizardStep.intro`, `.preview`, `.done`). A session has a page of its own
(`SessionDestination`, `SessionPageView` over `SessionPageViewModel`), for the person who booked and for the
coach: who, what, when and the price, the place on a map, Message, Directions and "Add to calendar" (the
system's editor, `CalendarEditing` in `lily/Core/System/Interfaces/`), where the booking stands
(`SessionTimeline`), the note, and the cancel or the coach's two answers; it draws the opener's copy at once
and reads `GET /api/bookings/{id}` behind it. Every session card opens that page and carries the conversation
with the other side (`SessionMessaging`); a booking's notice opens it over its pane. My sessions starts with
the next confirmed session on a card of its own (`SessionsAgenda.next`, `NextSessionCard`), which Home shows
above its lists as well (`HomeNextSessionViewModel` here, drawn by
`lily/Features/Shell/Views/HomeNextSession.swift`). The Coaching pane's title counts the requests that wait
("Coaching · 2", `CoachesSegment.title(waiting:)`), from a list read quietly ahead of the pane; the pane is
drawn against the minute it is, on the coach's own clock, and its list is one request at a time, fresh by the
lists' rules. The feature's mark is the SF Symbol `figure.2` (`DesignTokens.Symbols.coaches`, `stopwatch`
until then).
Phase 2 of that round (2026-12-11; the wire is "Phase 2 contract" in the same plan, every field of it optional)
is the part that needs the backend. A request that went through keeps its sheet, which turns into "Request
sent" with "Say hello": three ready lines and a field, each sent as one ordinary message into the conversation
with the coach (`RequestSentModel`; `SessionMessaging.send(_:about:as:)` over the chat's `RoomMessageSending`,
[`../Chat/Interfaces/EGM.md`](../Chat/Interfaces/EGM.md)); Done or a swipe leads on to My sessions, once. A
coach's Approve raises a sheet with an invitation (`ApproveInviteSheet` over `ApproveInviteViewModel` and
`ApproveInvitation`): one generated line, then the coach's usual text, sent with the approval
(`BookingRepository.approve(id:message:)`) or left out, and what the coach wrote beyond the line for this person
can be kept as that usual text (`CoachProfileStore.saveInvitation(_:)`); where the person who booked cannot be
written to, Approve approves at once, as before. What became of a session stands in the conversation of the two
as a card whose whole surface opens the session ([`../Chat/Views/EGM.md`](../Chat/Views/EGM.md)), and such a
card's tap records no change of the coaches' lists (`BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`).
A coach says where exactly they meet people (`Coach.meetingPoint`: set in the flow and in the profile editor,
read on a coach's page, on a session's page and on a confirmed session's card; a booking carries the coach's as
it stood at the request). And a coach's page has a link, `https://<AppConfig.AssociatedLinks.host>/coach/<id>`
(`CoachShareLink`): handed out from the Coaching pane's chip and from the coach's own page as a sheet with a QR
code drawn on the device (`CoachShareSheet`), from the flow's end and from anyone else's coach page through the
system's share, and opened by `CoachLinkRouter`, which shows that coach's page alone over Find for anyone, a
guest included.
Phase 3 of that round (2026-12-12; the wire is "Phase 3 contract" in the same plan, 3.1 to 3.4, every field of
it optional) is a session's new time and its notes. Either side of a confirmed session, and the coach of a
request, proposes another start before the session begins: "New time" on the session's page pushes the page of
the starts the booking could move to (`NewTimeView` over `NewTimeViewModel`, read through
`BookingRepository.moveSlots(bookingID:from:days:)`, never from the coach's public slots), and the chosen start
is proposed through the booking writer. One proposal stands at a time (`Booking.proposal`, judged by
`standingProposal(now:)`); the other side accepts or declines it on a card on the session's page
(`SessionProposalCard` over `ProposedTime`), the proposer may take it back, and an accept or a decline names the
proposal its caller saw. While one waits for the caller it stands under "To answer" on My sessions and on the
Coaching pane and counts in the pane's title ("My sessions · 1", "Coaching · 3"; `CoachPaneCounts`). Once a
confirmed session has ended its coach writes notes and homework on a sheet from the session's page
(`SessionNotesSection`, `SessionNotesSheet` over `SessionNotesViewModel`), which both sides then read there,
and the Coaching pane lists the finished sessions under "Recent sessions", so their pages can be reached. What
a write answers for a booking the caller coaches reaches the Coaching pane at once (`CoachSideAnswers`). The
conversation's cards and the inbox's notices of all this are [`../Chat/EGM.md`](../Chat/EGM.md) and
[`../Inbox/EGM.md`](../Inbox/EGM.md).
Phase 4 of that round (2026-12-12; the wire is "Phase 4 contract" in the same plan, 4.1 to 4.4, every field of
it optional) is session packs: several sessions of one offer agreed at one price. A coach lists up to three
packs on an offer (`OfferPack`, `CoachOffer.packs`, edited as `OfferPackDraft` rows of `CoachOfferDraft`); a
player asks for one on the coach's page ("Get a pack", `PackRequestSheet` over `PackRequestViewModel`) and the
coach approves or declines the request on the Coaching pane, under "To answer". An approved pack
(`SessionPack`, `PackStatus`) never expires; a session is booked from it through the booking request
(`BookingRequest.packID`, `Booking.packId` and `packSessions`), by default on the booking page with a switch
to pay for that one instead, and a session cancelled before its start is back in the pack. Either side closes
an approved pack, the person who asked takes a waiting request back, and the backend closes by itself a pack
whose every session took place. The app takes no payment: a pack is an agreement and a count. A fourth
boundary, `PackRepository`, carries it; `PackWriting` is where every screen writes; and one app-lifetime
store, `MyPacksStore` behind `PacksStore`, holds the caller's packs on both sides: the ones they asked for
("My packs" on My sessions) and the ones asked of them as a coach (the Coaching pane's pack requests and its
"Packs" section), whose requests count in the pane's title. The count of what a pack has left is the
backend's; a booking write moves it in the store at once. A pack has no page of its own: its card in the
conversation, its inbox notice and its push land on the pane it stands on for the reader
(`PackNoticeOpening`, met by `BookingNoticeOpener`; the cards and the notices are
[`../Chat/EGM.md`](../Chat/EGM.md) and [`../Inbox/EGM.md`](../Inbox/EGM.md)). A backend without packs reads
as "no packs".
The root has the three segments `find`, `mySessions` and `coaching`, the first
two offered to everyone and the third to a coach; and the screens write a booking request, its answers and a
cancel, the caller's coach, a date's hours and, since slice Y5, a review. Its seven subdirectories follow
the app's layering: protocols in `Interfaces`, pure
value types in `Models`, the remote and mock repositories with the shared booking writes and the filter stores in
`Implementations` (since 2026-12-11 the door's device hints too), the two app-lifetime stores and the review
prompt in `State` (since 2026-12-11 the door into coaching as well), where a booking's notice leads
in `Services` (since 2026-12-11 also the conversation a session offers and, with Phase 2, where a coach's link
leads and what makes the share sheet), the screens' `@Observable` classes in
`ViewModels` and
the SwiftUI in `Views`. Composition happens outside this folder in `lily/App/AppDependencies`
(`AppDependencies+Coaches.swift`, [`../../App/EGM.md`](../../App/EGM.md)), the only place that knows the concrete
types. The feature flag `AppConfig.FeatureFlags.coaches` and the launch arguments `-mock-coach`
(`AppConfig.LaunchArguments.mockCoach`) and, since slice Y5, `-mock-review-prompt`
(`AppConfig.LaunchArguments.mockReviewPrompt`) are declared in `lily/Config/AppConfig+Coaches.swift`; nothing in
this folder reads any of them: the flag is read by the shell, which shows the tab and loads the caller's bookings
and own coach behind it (`AppTab.shown`, `MainTabView`, `ShellSync`), and since slice Y5 by
`NotificationKind.offered` (`lily/Core/Push/Models/NotificationKind.swift`: the two booking switches in
Settings), the arguments by the composition root. Since slice Y6a the flag is also the default of what hides a
booking's notices in a build without the tab (`InboxItem.isVisible`, `PushPayload.tap(from:coaches:)`,
`ChatTimeline.Input.showsBookings`), and the one place in this folder that asks,
`BookingNoticeOpener.open`, asks the navigation whether the tab is drawn (`AppNavigation.shows(.coaches)`), as
the composition root does for the review prompt. Unit
tests live under `lilyTests/Coaches` with `lilyTests/App/AppDependenciesCoachTests.swift` and, since slice Y5,
`lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `lilyTests/Push/BookingPushTests.swift` and
`lilyTests/Chat/BookingRequestRowTests.swift`, and, since slice Y6a,
`lilyTests/Navigation/AppNavigationCoachesTests.swift`, and, since 2026-12-11,
`lilyTests/App/AppDependenciesSessionPageTests.swift` and, with Phase 2,
`lilyTests/App/AppDependenciesRequestSentTests.swift` and the chat's suites of a booking's rows and of a send
from outside a chat (`lilyTests/Chat/BookingUpdateRowTests.swift`, `BookingUpdateCardTests.swift`,
`MockChatRepositoryBookingRowsTests.swift`, `RoomMessageSenderTests.swift`); the screens are walked by
`lilyUITests/LilyCoachesTests`, for booking and My sessions `lilyUITests/LilyCoachBookingTests`, for the
coach's side `lilyUITests/LilyCoachingTests`, for reviews and notices `lilyUITests/LilyCoachReviewTests` and,
on a regular width since slice Y6b, `lilyUITests/LilyIPadTests+Coaches.swift`; since 2026-12-11 also by
extensions of those classes in files of their own (`LilyCoachingTests+Becoming.swift`,
`LilyCoachingTests+Pane.swift`, `LilyCoachBookingTests+Session.swift`; with Phase 2
`LilyCoachBookingTests+RequestSent.swift`, `+MeetingPoint.swift` and `+ChatCards.swift`,
`LilyCoachingTests+ApproveInvite.swift`, `+ChatCards.swift` and `+Share.swift`, `LilyCoachesTests+Link.swift`)
and, outside the feature's classes, by
`lilyUITests/LilyProfileTests+Coaching.swift` and `lilyUITests/LilySmokeTests+NextSession.swift`;
the wire
contract is section 2 of `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-plan.md` and, for the second
round, `coaches-contact-plan.md` beside it; the dated engineering
notes are in `docs/notes/coaches.md`.

## Subdirectories & Boundaries

- Interfaces: [`./Interfaces/EGM.md`](./Interfaces/EGM.md) - the three repository boundaries (`CoachRepository`, the
  anonymous reads; `MyCoachRepository`, the caller's own coach, schedule and per-date hours; `BookingRepository`, the
  request, both sides' lists, the answers, the cancel and the review), the two store protocols a screen reads
  (`BookingsStore`, `CoachProfileStore`), `BookingWriting`, the booking writes every screen shares,
  `CoachFilterStore`, where Find's filter is kept between launches, and, since slice Y5 (2026-12-07),
  `BookingNoticeOpening`, where a notice about a booking leads. Protocols
  only; the rules live as doc comments. Since slice Y6a (2026-12-07) `CoachProfileStore` also requires
  a create, the become-a-coach flow's write, which sends nothing unless the backend answered that the caller
  has no coach (`create(_:after:)` since slice Y7, 2026-12-08: it runs what the caller hands it between that
  answer and the save), and carries a rule in an extension, `offersBecomingCoach(signedIn:)` (the directory's
  one then; `CoachCache.store(_:)`, `CoachProfileStore.profileRow` and `BookingNoticeOpening`'s three-argument
  `open` are extensions too since); `BookingsStore` has no `firstToReview` any more. Since 2026-12-10
  `CoachCache`, the coaches the app read this session by id for a page's first frame (observable), and
  `CoachPreloading`, the fetch-ahead of the coaches a list of bookings opens, a file each. Since 2026-12-11
  `CoachDoorHints`, what this device remembers of how a caller answered the ways into coaching (whether they put
  Find's card away), and `SessionMessaging`, the conversation a session's card or page offers with the other
  side of the booking, a file each; `BookingNoticeOpening` now opens the session's own page over the pane.
  Since 2026-12-11 (Phase 2): `CoachLinkOpening`, where a link to a coach's page leads, a file of its own;
  `SessionMessaging` also sends (`send(_:about:as:)`, answering the chat's `MessageSendOutcome`);
  `BookingRepository.approve(id:message:)` and `BookingWriting.approve(_:message:)` take the message that goes
  with an approval; `MyCoachRepository` and `CoachProfileStore` save the coach's usual invitation
  (`saveInvitation(_:)`); and `BookingNoticeOpening.open` is told whether the notice is news of its booking
  (`tellingTheLists`; `true` through the three-argument extension). Since 2026-12-12 (Phase 3):
  `BookingRepository` gained a new time's four writes (`propose`, `acceptProposal`, `declineProposal`,
  `withdrawProposal`), the notes' two (`saveNotes`, `removeNotes`) and one read, `moveSlots`, the starts a
  booking could move to; `BookingWriting` gained the six writes; `CoachStartsPicking` is a week of starts to
  pick one from, which the booking page's and the New time page's models both meet; and `CoachSideAnswers` is
  the bookings a write just answered for the caller as their coach. Since 2026-12-12 (Phase 4): a fourth
  repository boundary, `PackRepository` (a pack request, both sides' lists, one pack, approve, decline, cancel
  and close); `PackWriting`, the pack writes every screen shares; `PacksStore`, the caller's packs on each
  side with the quiet reads and `countSession(_:was:recordedAfter:)`; `PackRequestKeeping`, the ids of the pack
  requests this device sent and never saw land; and `BookingNoticeOpening.openCard(for:bookingID:)`, the tap
  on a session's card in a conversation. `PackNoticeOpening`, which `BookingNoticeOpener` also meets, is
  declared under [`../Inbox/Interfaces/EGM.md`](../Inbox/Interfaces/EGM.md).
- Models: [`./Models/EGM.md`](./Models/EGM.md) - the `nonisolated`, `Sendable` value types: the wire records
  (`Coach`, `CoachOffer`, `CoachRating`, `WeeklyHours`, `CoachSlot`, `CoachSlots`, `ScheduleDay`, `CoachSchedule`,
  `Booking`, `CoachReview`), the tolerant kinds (`BookingStatus`, `BookingRole`, `ReviewTag`), the `Encodable`
  payloads, the inputs of the writes (`CoachDraft` with its validation against `AppConfig.Coaches` and, since
  slice Y4, its place kept as every create draft keeps one, `PlacePickingDraft`;
  `BookingRequest`, `ReviewDraft`), the two wire scalars (`ClockTime`, `CalendarDay`), the hours arithmetic
  (`HoursInterval`), the backend's slot rules as a pure value (`SlotCalendar`) and the week the grid draws
  (`WeekSpan`, `WeekGrid`); and the screens' values: the root's panes (`CoachesSegment`), Find's filter
  (`CoachFilter`, `PersistedCoachFilter`, `CoachPriceScale`) and state (`CoachFindState`), the navigation values
  (`CoachDestination`, `CoachReviewsDestination`, `CoachScheduleDestination` and, since slice Y4 of
  2026-12-07, `CoachingDestination`, `CoachOfferRoute` and `CoachRuleRoute` in the place of
  `BecomeCoachDestination`; `SessionReviewDestination`, added by slice Y3, was removed by slice Y5 the same day,
  the review being a sheet and no page), what a
  page offers (`CoachPageOffer`) and the wording of a card (`CoachFacts.swift`, `CoachWeekdays`); and, since
  slice Y3 (2026-12-07), the booking screens' values: the caller's bookings as My sessions lays them out
  (`SessionsAgenda`), what the schedule page shows for an offer and a week (`CoachScheduleState`) and the
  wording of days, times and weeks (`SessionTimeFormat`); and, since slice Y4 (2026-12-07), the values of the
  coach's side: the edits of a draft the wizard and the editors share (`CoachDraft+Editing.swift`), one offer
  and one weekly rule as their editor pages fill them (`CoachOfferDraft`, `HoursRuleDraft`), the become-a-coach
  flow's path element with its chrome copy (`CoachWizardStep`), the coach's bookings as the Coaching pane lays
  them out (`CoachingAgenda`) and the wording of a rule's hours and weekdays and of how long ago
  (`CoachHoursFormat.swift`, an extension of `SessionTimeFormat`). Since slice Y5 (2026-12-07) `BookingRequest`
  carries the offer's terms as shown (`offerID`, `minutes`, `price`), judged by `agrees(with:)` and
  `CoachOffer.hasSameTerms(as:)`. Since slice Y6a (2026-12-07): the one rule both grids draw their rows by
  (`WeekGrid.lines(within:)` with `WeekGrid.Line`, the coach's rows to open in `WeekGrid.EditorRows`, the starts
  past the booking horizon left out by `WeekGrid.init(slots:span:horizon:)`), My sessions' fourth list
  (`SessionsAgenda.calledOff`), a cancel that stamps no answer (`Booking.cancelling(by:)`) and a read that offers
  no review of a coach whose account is gone, a price scale that holds the cap in force and exists for a list at
  one price (`CoachPriceScale.init?(coaches:currencyCode:cap:)`), and the price line "Free · from €30"
  (`Coach.priceLine`). Since slice Y7 (2026-12-08): the name a coach is listed under on the draft
  (`CoachDraft.displayName`, never on the wire), judged by `CoachDraft.nameIssues` against the profile's limits
  (`AppConfig.DisplayName`), and `CoachSaveOutcome` (`CoachSaveOutcome.swift`), how a save of the caller's coach
  ended. Since 2026-12-11: the doors' values (`CoachDoorPlacement`; `CoachProfileRow` with
  `CoachProfileStore.profileRow`; `CoachesSheet`, moved here from `Views/CoachesView.swift`); the flow's walk of
  seven steps and its end (`CoachWizardStep.intro`, `.preview`, `.done`; `CoachIntroStatement`,
  `CoachWizardExit`) and the coach a draft would make (`CoachDraft.preview(at:)`, `CoachDraft+Preview.swift`); a
  pane's title with its count (`CoachesSegment.title(waiting:)`); the Coaching pane's day and week on one
  calendar (`CoachingAgenda.today` of `CoachingTodayRow`s, `newClientsThisWeek`, `CoachingWeekLine`;
  `CoachingAgenda.hasSessions` removed 2026-12-11); the next session (`SessionsAgenda.next`); and a session's
  own page: its navigation value (`SessionDestination`), the other person (`SessionCounterpart`), what the page
  offers (`SessionAction`, `SessionCancel`, `SessionConfirmation`), where the booking stands (`SessionStep`,
  `SessionTimeline`) and the session as a calendar event (`Booking.calendarDraft(for:)`). Since 2026-12-11
  (Phase 2): the meeting point (`Coach.meetingPoint`, `Booking.meetingPoint`, `CoachDraft.meetingPoint` with
  `meetingPointIssues` and `Issue.meetingPointTooLong`, and on `SaveCoachPayload`); the coach's usual invitation
  (`Coach.invitationText`, `settingInvitationText(_:)`) and the text of one approval (`ApproveInvitation`: the
  generated line, the message as sent, what of it is kept as the usual text) with the two bodies
  (`ApproveBookingPayload`, `CoachInvitationPayload`); a ready line of "Say hello" (`HelloLine`, with
  `String.calledName`); and the link to a coach's page (`CoachShareLink`). No I/O. Since 2026-12-12 (Phase 3):
  a proposed time and the notes on a booking (`BookingProposal`, `BookingNotes`, `Booking.standingProposal(now:)`
  and the four rules `canPropose`, `mustAnswerProposal`, `canWithdrawProposal` and `canWriteNotes`); the
  proposal as the session's page reads it (`ProposedTime`) and as the lists say it (`ListedProposal`); the page
  of starts as a destination with its way back (`NewTimeDestination`, `SessionHandOver`); the notes' draft,
  what a page shows of them and what a write left of them (`SessionNotesDraft`, `SessionNotesContent`,
  `SessionNotesWrite`); `SessionsAgenda.toAnswer`, `CoachingAgenda.proposals` and `recent` (`CoachingRecentRow`);
  the coach's grid's `WeekGrid.Cell.proposed`; `SessionAction.newTime` with two more confirmations; and three
  request bodies (`ProposeTimePayload`, `ProposalAnswerPayload`, `SessionNotesPayload`). Since 2026-12-12
  (Phase 4): `OfferPack` and the offer's rules about its packs (`CoachOffer.packs`, `listedPacks`,
  `hasValidPacks`, `saving(with:)`, `lists(_:)`); `OfferPackDraft` with its eight issues and the packs of
  `CoachOfferDraft`; `CoachOfferPackSummary` and `CoachOfferPackNote`, what the coach's screens say of a pack;
  `SessionPack` with `PackOffer` and the tolerant `PackStatus`, its rules (`canAnswer(as:)`,
  `canWithdraw(as:)`, `canClose(as:)`, `canBook`, `endedAt`) and `leftShare`; `PackRequest` and
  `PackRequestPayload`; `Booking.packId` and `packSessions`, `BookingRequest.packID`, and the lines a session
  taken from a pack says (`PackFacts.swift`: `Booking.packLine(for:)` and `Booking.offerFact`, two lines
  since 2026-12-13, the offer's and under it the pack's, which `offerLine(for:)` joined into one until then;
  `CoachOffer.packRowLine(_:)`; since 2026-12-13 also `OfferPack.termsLine`, the one rendering of a pack's
  terms on every screen of either side, and `CoachOffer.savingNote(percent:)`, the one wording of what a pack
  saves); what the panes list (`MyPackListing` and `PackQuestion` for "My packs",
  `CoachingPacks` with `CoachingPackRow` and `CoachingToAnswer` for the Coaching pane); and
  `BookingRole.noticePane(callerIsCoach:)`, the pane a notice read from a side lands on.
- Implementations: [`./Implementations/EGM.md`](./Implementations/EGM.md) - `RemoteCoachRepository`,
  `RemoteMyCoachRepository` and `RemoteBookingRepository` over `APIClient` on the `/api/coaches`, `/api/me/coach`,
  `/api/me/bookings` and `/api/bookings` routes; the in-memory `MockCoachRepository` (one instance behind all three
  boundaries) with `MockCoachFixtures`, mirroring the backend's rules; `BookingWriter`, which runs a booking
  write through `CreateFlow`, `WriteGate` and `LostAnswer`; and the filter stores, `UserDefaultsCoachFilterStore`
  and `NoOpCoachFilterStore`. The repositories send once. Since slice Y5 (2026-12-07) the mock refuses an offer
  that changed since it was shown, caps the requests of a day, retires a declined or withdrawn request after a
  week, and answers the mock chat and moderation repositories (`requests(with:)`, `holdsReview(_:ofCoach:)`).
  Since slice Y6a (2026-12-07) `BookingWriter` logs a refused request at warning and a fault at error, logs a
  posted review without its stars, marks everything of coaches stale after a request refused because the offer
  or the coach is gone, and reads the booking back after a review refused because the coach is gone; the mock's
  cancel stamps no `answeredAt` and its `canReview` follows `coachDeleted`. Since 2026-12-10
  `InMemoryCoachCache` (bounded, observable, cleared with the session) and `CoachPreloader` (only a coach the
  cache lacks, never one whose read is out or failed this session, no more than
  `AppConfig.Coaches.pagePreloadLimit` out at a time, nothing for a guest; an answer a change to coaches
  overtook is dropped and asked for once more), with their no-op twins in their own files. Since 2026-12-11
  `SnapshotCoachDoorHints`, the door's hints with the session's snapshots (`ListSnapshotStore`): one small file
  per caller, a guest being one, swept with the session, and nothing in a mock run. Since 2026-12-11 (Phase 2):
  `RemoteBookingRepository.approve(id:message:)` sends the message as the approval's body, and no body without
  one; `RemoteMyCoachRepository.saveInvitation(_:)` is a `PUT` on `AppConfig.API.Paths.myCoachInvitation`;
  `BookingWriter.approve(_:message:)` repeats a lost race with its message and counts a message the word filter
  refused among the refusals a screen shows; the mock keeps the message a coach sent with an approval
  (`invitationMessage(for:)`), hands the usual text to the owner alone and saves it by its own route, and gives
  a booking its coach's meeting point at the request; the fixtures carry meeting points, the caller's usual
  text and one invitation that was sent. Since 2026-12-12 (Phase 3): `BookingWriter+SessionChanges.swift` (the
  six writes of a new time and the notes, each judged by the booking the backend answers),
  `CoachSideBookingWriter` (`BookingWriting` around the writer, which keeps an answer for a booking the caller
  coaches), the seven new routes in `RemoteBookingRepository`, and the mock's rules in
  `MockCoachRepository+SessionChanges.swift` and `+MoveSlots.swift`; the fixtures carry a proposal on each
  side, notes on a session the caller booked and two finished sessions without notes on the coach's side.
  Since 2026-12-12 (Phase 4): `RemotePackRepository` (a list route the backend does not serve reads as no
  packs; `FORBIDDEN` on a pack route is `.notYourPack`); `PackWriter`, `PackWriting` over the boundary, a
  request through `CreateFlow` and the other four writes through `AnsweredWrite`, the frame `BookingWriter`
  now runs its writes in too; `BookingWriter` hands every booking the backend answered to
  `PacksStore.countSession`; `SnapshotPackRequestLedger`, `PackRequestKeeping` over the session's snapshots;
  and the mock's packs (`MockCoachRepository+Packs`, `+PackRules`, `MockCoachFixtures+Packs`): the backend's
  rules and their order, a count taken from the bookings on every read, a finished pack closed by the read
  that meets it, an offer held while a pack names it, and the seeded packs on both sides.
- State: [`./State/EGM.md`](./State/EGM.md) - `MyBookingsStore` (the one source of the caller's bookings as the
  person who booked) and `MyCoachStore` (the one source of the caller's own coach, with its writes), both loading
  through `StoreLoader` and cleared when the session ends, the bookings judged against the coach-changes counter
  and, since slice Y7 (2026-12-08), the own coach against a counter of its own (both against the shared one
  until then); and, since slice Y5
  (2026-12-07), `ReviewPrompt`, the one presentation of the review sheet: the session "Rate" and "Write a
  review" name, and the prompt with its rule and its per-user list of the sessions already asked about. Since
  slice Y6a (2026-12-07): `MyCoachStore`'s create reads the own coach first and sends nothing when that read
  fails or a coach exists; a write's answer marks a store fresh only when the change counter moved by that
  write's own step (`StoreLoader.acknowledge(version:after:)`), so a change it never loaded is still read; and
  the prompt holds back, for the signed-in session, the sessions that were reviewable when it came up, and goes
  down for a screen shown under it (`ReviewPrompt.lower()`). Since slice Y7 (2026-12-08) that acknowledgement
  is `MyBookingsStore`'s alone. `MyCoachStore` reads on what can change the caller's coach and on nothing
  else: a change to bookings costs it no read, "no coach" is held as long as any other answer, `markStale()`
  (the profile's rename) makes the next load ask, and a save's answer stands for every change recorded before
  the save was sent. Its `create(_:after:)` and `save(_:)` answer a `CoachSaveOutcome`, `.nameRequired` when
  the backend wants the account to have a display name first; a create answers `.existing` with the coach of
  a caller who turned out to be one, and runs its `prepare` (the flow's rename) only for a caller the backend
  answered is none, ending as `.notStored` when that refuses. Since 2026-12-11 `CoachDoor`, which is not
  app-lifetime: the Coaches tab owns one above its stack's identity. It holds the sheet the tab presents (the
  flow or a guest's sign-in), the flow's model, where the door stands on Find (the card, or the row once the
  caller said "Not now" on this device) and an ask that could not be answered at once: a guest's through the
  sign-in and a signed-in caller's until the backend said whether they are a coach, dropped when the sign-in is
  closed, the read fails, the caller turns elsewhere, something else is presented when the answer lands, or
  `AppConfig.Coaches.doorAskWait` passes. Since 2026-12-11 (Phase 2) `MyCoachStore.saveInvitation(_:)`
  (`MyCoachStore+Invitation.swift`): the usual invitation's own write, which keeps the store's coach in step
  and tells no list or page of coaches. Since 2026-12-12 (Phase 3): `CoachAnswerLedger`, the app-lifetime
  `CoachSideAnswers`: the latest answer per booking with the change count its write brought the counter to,
  cleared with the session. Since 2026-12-12 (Phase 4): `MyPacksStore`, the app-lifetime `PacksStore`: one
  list and one `StoreLoader` per side, judged against the coach-changes counter, a write's answer taken in
  place, a pack's count moved with a write on one of its sessions, nothing kept on the device, cleared with
  the session; and `MyCoachStore.save` records a coaches change after `OFFER_HAS_PACKS`, so the Coaching pane
  reads again the packs that hold the offer.
- Services: [`./Services/EGM.md`](./Services/EGM.md) - since slice Y5 (2026-12-07), `BookingNoticeOpener`, the
  `BookingNoticeOpening` behind the inbox's booking cards, a tapped notification and a conversation's request
  card: it marks everything of coaches stale, loads the caller's coach for a coach's notice and lands the shell
  on the pane of the side the notice was written for. Since slice Y6a (2026-12-07) it opens nothing, and says so
  at warning, in a build whose shell draws no Coaches tab. Since slice Y7 (2026-12-08) what it marks stale is
  what follows the coach-changes counter, which the caller's own coach no longer does, and for a coach's notice
  it reads a coach the store holds only when stale and asks again for an answer of "no coach". Since 2026-12-11
  its landing leaves the session's own page as the one page over that pane
  (`AppNavigation.showCoaches(_:pushing:)`), and a second service lives here, `SessionMessenger`, the
  `SessionMessaging` behind every "Message" a session offers: none without chat in the build or with an account
  that is gone, and one conversation at a time for the screen that holds it. Since 2026-12-11 (Phase 2) the
  opener records a change only for a notice that is news of its booking (`tellingTheLists`), which a card that
  stands in a conversation is not; `SessionMessenger` also sends, one message at a time, into the conversation
  with the other side, through the chat's `RoomMessageSending`; and two more types live here: `CoachLinkRouter`,
  the `CoachLinkOpening` that shows a coach's page alone over Find for a coach's share link, and `CoachSharing`,
  which makes the share sheet's model and reaches the Coaching pane's chip through the environment. Since
  2026-12-12 (Phase 4): `BookingNoticeOpener` also meets `PackNoticeOpening` (one way to the pane, two
  landings: a booking's notice pushes its session over the pane, a pack's lands on the pane's root), and
  `MySessionsRefresh`, pull-to-refresh on My sessions: the caller's sessions, then their packs, a failure
  told once.
- ViewModels: [`./ViewModels/EGM.md`](./ViewModels/EGM.md) - `CoachListViewModel` (Find: the backend's ranked
  list, the search and the filter judged on the device, the snapshot for the first frame; owned by `ShellLists`),
  `CoachPageViewModel` (a coach's page: the opener's copy, then the read with the first reviews, what the bar
  offers, the conversation with the coach), `CoachReviewsViewModel` (every review, a page at a time) and, since
  slice Y3 (2026-12-07), `CoachScheduleViewModel` (the schedule page: the offer and the week on screen, the
  starts kept per offer and week and read again when anything of coaches changes, the chosen start, the request
  and its sending) and `MySessionsViewModel` (the bookings store as an agenda, and the cancel of a booking);
  and, since slice Y4 (2026-12-07), `CoachProfileEditor` (the caller's coach as a draft, the one model behind
  every screen that edits it: a new coach's edits stay in the draft until the flow sends it, a coach's single
  edit of an offer or a rule is saved at once), `CoachWizardModel` (the become-a-coach flow behind the shared
  wizard chrome: the walk, the gate on Next, the dirty flag, the submit), `CoachingDashboardViewModel` (the
  Coaching pane: the coach's side of the bookings, read when the pane shows and when anything of coaches
  changes, the approve, the decline, the cancel and the chat with whoever asked) and
  `CoachingScheduleViewModel` (the coach's own schedule page: the week on screen as a grid of half hours, a tap
  that opens or closes one on its date, a day returned to the general hours); and, since slice Y5 (2026-12-07),
  `CoachReviewViewModel` (the review of one finished session: the stars, the quick tags, the text and the one
  write), with the page and the reviews list saying which session can be reviewed and which review the caller
  may report, the reviews list starting over when anything of coaches changed, and the schedule page reading
  the coach again on such a change and dropping a choice whose offer changed. Since slice Y6a (2026-12-07):
  Find's load is the model's own task, joined by a second caller and outliving a cancelled view task
  (`CoachListViewModel`, the filter and the search in `CoachListViewModel+Filter.swift`); a coach's page stops
  reading once the coach is gone, records its view once, on a successful read of someone else's page, and
  says when the reviews failed beside the coach, so their section can offer "Try again"
  (`CoachPageViewModel.isGone`, `reviewsFailed`); the schedule page, refused because the offer or the coach is
  gone, reads the coach once and closes when they are gone or paused (`CoachScheduleViewModel.isClosed`; the
  request in
  `CoachScheduleViewModel+Request.swift`); the coach's schedule page takes a tap only while its answer is
  current, runs its reads and writes one after another, calls off the writes queued behind one that failed,
  builds its grid once per schedule and minute however many cells ask, and keeps the hours the coach asked to
  see (`CoachingScheduleViewModel.isCurrent`, `expand(_:)`; the cells in
  `CoachingScheduleViewModel+Cells.swift`); the Coaching pane hands its conversation to the navigation
  (`onConversation`) instead of presenting it; and the flow's submit is a create, which ends the flow on the
  coach the caller already has when they turn out to be one. Since slice Y6b (2026-12-08) `CoachWizardModel`
  keeps what is typed on a pushed offer or rule editor while its entry stands on the path (`typedOffer(on:)`,
  `typedRule(on:)`, `keep(_:on:)`). Since 2026-12-11: `SessionPageViewModel` (a session's own page: the
  opener's copy, the read behind it, what the page offers at the minute it is drawn at, the cancel and the
  coach's two answers through the booking writer, and a change recorded when its first read differs from the
  copy it opened on or the booking is gone) and `HomeNextSessionViewModel` (Home's card of the next session,
  which opens the session's page over My sessions and the conversation on Home's stack); `MySessionsViewModel`
  also says where its cards lead (`open(_:)`, `offersMessage(for:)`, `message(_:)`, over its `Routes`);
  `CoachWizardModel` walks seven steps, sends from the last and then stands on the end (`isDone` now says the
  coach is stored, `isLeaving` closes the shell, `finish(_:)` leaves for the pane or the schedule);
  `CoachingDashboardViewModel` lays the pane out for a moment the view names on one calendar, the device's on
  the coach's clock (`agenda(at:)`, `calendar`, `isOnAnotherClock(at:)`), reads one request at a time by the
  lists' freshness rules (`SingleFlight`, `ContentFreshness`), is read ahead of the pane for the count in its
  title (`preload()`, `waitingCount`) and has its cards' actions in
  `CoachingDashboardViewModel+Answers.swift`; and `CoachPageViewModel` keeps no flag of its own for the
  conversation it opens (the starter opens one at a time). Since 2026-12-11 (Phase 2): `RequestSentModel` (what
  a request's sheet shows once the request went through, and "Say hello"), which `CoachScheduleViewModel` holds
  as `sent` and whose closing leads on once (`finishRequest()`, `requestSheetClosed(holding:)`);
  `ApproveInviteViewModel` (the invitation's sheet: the field, the switch that keeps or removes the usual text,
  the approval through the screen that raised it), raised by `CoachingDashboardViewModel.askToApprove(_:)` and
  `SessionPageViewModel.askToApprove()` through `inviting`; `CoachShareViewModel` (the share sheet: the link,
  its QR code, Copy); `SessionPageViewModel` and `CoachPageViewModel` hand the conversation they open on
  (`onConversation`) and hold no `openedConversation` any more; and the link a page hands out
  (`CoachPageViewModel.shareLink`, `CoachWizardModel.shareLink`). Since 2026-12-12 (Phase 3): `NewTimeViewModel`
  (the starts a booking could move to, the one proposal, and when the page is left), `SessionNotesViewModel`
  (the notes' sheet: a save, a removal after its question), `CoachPaneCounts` (what waits on each pane, for
  its title), and on `SessionPageViewModel` the way to the page of starts, the answers to a proposal and
  `take(_:)`, the booking handed back by a page pushed over it (`SessionPageViewModel+NewTime.swift`,
  `SessionPageViewModel+Confirmations.swift`); `CoachingDashboardViewModel` draws a coach-side answer in place
  of its list's older copy and counts requests and proposals alike (`waitingCount(at:)`). Since 2026-12-12
  (Phase 4): `PackRequestViewModel` ("Get a pack": one request under the id the device keeps for it, the
  sheet turning into "Request sent", its closing leading on once); `MyPacksViewModel` ("My packs": the
  listings, Close and Withdraw after their question, "Book a session" pushing the coach's schedule with the
  pack's offer chosen); `CoachingPacksViewModel` (the Coaching pane's pack requests and held packs off the
  store's coach side, approve, decline and close); `CoachingPaneReads` (the pane's bookings and packs as one
  look that tells a failure once); `CoachScheduleViewModel+Pack.swift` (which pack a request is taken from,
  the switch to pay for it by itself, nothing sent while the packs are being read); `CoachPaneCounts` adds
  the pack requests to the Coaching title's number; and `CoachPageViewModel.packs`, whether a pack's row on
  a coach's page leads on.
- Views: [`./Views/EGM.md`](./Views/EGM.md) - `CoachesTab` and its root `CoachesView`, `CoachFindView` with
  `CoachCard`, `CoachFilterButton` and `CoachFilterSheet`, `CoachPageView` with its sections, `CoachReviewsView`;
  since slice Y3 (2026-12-07) `CoachScheduleView` with `CoachOfferControl`, the week grid's views
  (`CoachWeekGridView.swift`), `CoachScheduleBar` and `CoachRequestSheet`, and `MySessionsView` with
  `SessionCard`; since slice Y4 (2026-12-07) the become-a-coach flow (`CoachWizardView` over the shared
  `WizardShell`, five of its pages in `CoachWizardPages.swift`), the pieces the flow and the coach's own pages
  share (`CoachAboutFields` and `CoachPlaceFields`, `CoachOffersList` with `CoachOfferEditorPage`,
  `CoachRulesList` with `CoachRuleEditorPage`), the Coaching pane (`CoachingDashboardView` with
  `CoachingRequestCard` and `CoachingSessionCard`), the coach's schedule page (`CoachingScheduleView`, with
  `CoachWeekDayHeader` in a file of its own and `CoachSlotBlock`) and the pages behind the pane's other ways on
  (rows until 2026-12-11, chips since: `CoachingOffersView`, `CoachingOfferEditor`, `CoachingRuleEditor`,
  `CoachingProfileView`); and
  `coachDestinations(dependencies:)`. Since slice Y5 (2026-12-07) `CoachReviewSheet`, the review of a finished
  session, in the place of `CoachPlaceholderPage`, which that slice removed with its destination; "Write a
  review" in the page's reviews section and Report in a review card's menu. Since slice Y6a (2026-12-07):
  `CoachGridGap`, the mark of the hours a grid leaves out between two rows, which names them and on the coach's
  own grid is a button that draws them as rows; My sessions' fourth section, "Called off"; the reviews
  section's "Try again"; the offer, rule and profile editors' toolbar submit as the app's `ToolbarSubmitButton`
  ([`../../Core/UI/Components/EGM.md`](../../Core/UI/Components/EGM.md)); and the flow's steps (five then,
  seven since 2026-12-11) ending
  above the bar (`fadesIntoBar`). The flow's Cancel stands where the shared chrome puts it for every creation
  flow, at the leading edge ([`../Create/Views/EGM.md`](../Create/Views/EGM.md)). Since slice Y6b (2026-12-08),
  on a regular width `CoachFilterSheet`'s submit is the form's last row, as at the accessibility type sizes, and
  `CoachRequestSheet` has the one detent, the whole form sheet; and, for a width change in the middle of the
  flow, `CoachOfferEditorPage` and `CoachRuleEditorPage` start from what an earlier instance held (`typed:`)
  and report every change (`onTyped`), which the flow wires and the dashboard's editors do not. Since
  2026-12-11: `CoachesTab` owns the door and presents the flow and a guest's sign-in sheet, which `CoachesView`
  no longer does (its `presentedSheet` state and `wizardDismissed()` removed 2026-12-11); the root's picker
  words a pane's title with its count; `CoachFindView` takes the door's placement (`door:`, in the place of
  `offersCoaching:`, removed 2026-12-11) and draws `CoachDoorCard` first or the quiet row last; the flow's
  intro, preview and end (`CoachIntroPage`, `CoachPreviewPage`, `CoachWizardEndPage`, in
  `CoachWizardIntroPage.swift`, `CoachWizardPreviewPage.swift` and `CoachWizardEndPage.swift`); a session's own
  page (`SessionPageView` with `SessionPageContent`, `SessionPageHeader`, `SessionPageActions` and
  `SessionPageTimeline`), registered for `SessionDestination` by `coachDestinations(dependencies:)`;
  `NextSessionCard`, first on My sessions and drawn by Home too; `SessionCard`, whose lines open the session's
  page and whose last row ends with the Message circle; and the Coaching pane in its new order, drawn under a
  minute's timeline: "To answer", "Today" (`CoachingTodaySection`, `CoachingTodayLine`), the chips
  (`CoachingToolChips`), "Your week" (`CoachingWeekCard`), This week and Later, the cards opening the session's
  page (`CoachingSessionLink`) and carrying the chat circle (`CoachingChatButton`), in the place of the stats
  line and the three link rows (removed 2026-12-11, their identifiers kept by the week card and the chips).
  Since 2026-12-11 (Phase 2): `CoachRequestSheet` turns into `RequestSentPage` with `SayHelloSection` once its
  request went through; `ApproveInviteSheet`, presented by `CoachingDashboardView` and by `SessionPageView`; the
  meeting point's field (`CoachMeetingPointField`, on the flow's `CoachPlacePage` and in `CoachingProfileView`)
  and its line (`MeetingPointLine`, under the place on a coach's page and on a session's page; the flow's
  preview shows the place with it); `CoachShareChip`, the pane's last tool chip, and `CoachShareSheet`, with
  `coachSharing(dependencies:)` (`CoachSharingEnvironment.swift`) handing down what makes the sheet's model; the
  Share action in `CoachPageView`'s bar and the share row on `CoachWizardEndPage`; and `CoachPageView` and
  `SessionPageView` no longer push their chat themselves (their `chatDestination(item:)` removed): it is a page
  on the tab's path. Since 2026-12-12 (Phase 3): `NewTimeView`; `CoachStartsPicker`, the week grid the booking
  page and the New time page both draw; `SessionProposalCard` on a session's page; `SessionProposalViews.swift`
  (a card's one line about a new time, the row under "To answer", My sessions' `SessionsToAnswerSection`, the
  notes' mark); `SessionNotesSection` and `SessionNotesSheet`; `CoachingRecentSection` ("Recent sessions",
  folded); the panes' picker with its counts (`CoachPanePicker` in `CoachesView.swift`); and the coach's own
  grid draws the half hours a proposal holds. Since 2026-12-12 (Phase 4): `CoachOfferPacksSection`, an
  offer's packs in its editor; `CoachOfferPackRows`, an offer's packs under its price on a coach's page;
  `PackRequestSheet` and `PackRequestSentPage`; `MyPacksSection` on My sessions; `CoachingPackRequestCard`
  and `CoachingPacksSection` on the Coaching pane (`CoachingPackViews.swift`); `PackLeftMeter`, the meter
  beside "4 of 5 left" on both; `CoachPageBar`, the pinned bar of a coach's page in a file of its own; and a
  session taken from a pack says so where its price would stand, on its card, its page and the approval
  sheet. Since 2026-12-13 a pack's cards on both sides draw one pair of lines, `PackFactLines`; a pack
  request's card on the Coaching pane has the chat circle (`CoachingChatButton(packRequest:viewModel:)`); and
  a coach's page draws its pack rows and "Paid on the spot" through `CoachPriceNote`.

## Invariants

- Everything of the caller's own coach changes through `MyCoachStore`, every booking write through `BookingWriter`;
  both record a change on the one `ChangeTracker` the composition root shares
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.changes]`). Since slice Y2 Find's list
  (`CoachListViewModel`, through its freshness) and a coach's page (`CoachPageView`, its task keyed on the
  counter's version) reload on it, and the Coaches root's loads restart on it; since slice Y3 the schedule page
  reads the week on screen again on it (`CoachScheduleViewModel.loadKey`, each kept answer judged against the
  version it was asked at), which is how a start taken meanwhile leaves the grid; since slice Y4 the Coaching
  pane reads its list again on it (`CoachingDashboardView`, its task keyed on the counter's version and, since
  2026-12-11, on the app being active;
  `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`,
  since 2026-12-11 judged by the lists' freshness rules, `ContentFreshness`, and one request at a time)
  and the coach's own schedule page the week on screen (`CoachingScheduleViewModel.loadKey`), which is how a
  rule saved in its editor reaches the grid behind it. Since slice Y5 (2026-12-07) two more things record a
  change on it: a booking notice that is opened
  (`[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`) and one that arrives
  live in the inbox (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices]`), so My
  sessions and the Coaching pane show what the notice says; a request refused as `.offerChanged` records one
  too (`BookingWriter`), as one refused as `.slotUnavailable` always did and, since slice Y6a, one refused as
  `.offerNotFound` or `.coachNotFound`
  (`[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.noteRefusal]`); a coach's page
  that finds its coach gone records one as well, so the lists behind let the coach go. Since 2026-12-11 a
  session's own page reads its booking again on it (`SessionPageView`, its task keyed on the counter's version;
  `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale]`, never twice
  for one version) and records a change itself in two cases, so the lists behind it follow: its first read
  differs from the copy it opened on, and the booking is gone for the caller
  (`[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.show]`, `markGone`); a
  later read follows a change somebody recorded and is no news, so no read leads to another. Since slice Y6a a
  write's answer marks its holder fresh only when the counter moved by that write's own step, so a change made
  elsewhere meanwhile is still read: the two stores through `StoreLoader.acknowledge(version:after:)`
  ([`../../Core/Changes/EGM.md`](../../Core/Changes/EGM.md)), the Coaching pane (since 2026-12-11 through
  `ContentFreshness.acknowledge(version:after:)`), the coach's schedule page and, since 2026-12-11, a
  session's own page
  by the same comparison on their own kept version. Since slice Y7 (2026-12-08) `MyCoachStore` records its
  writes on that counter and no longer reads on it: a booking says nothing about the caller's own coach, so
  the store is judged against a counter of its own, which `MyCoachStore.markStale()` moves when the account is
  renamed (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.wireBookingNotices]` sets
  `ProfileStore.onRenamed`), and a save's answer is acknowledged for that counter as it stood when the save was
  sent (`[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]`); `acknowledge(version:after:)` is
  `MyBookingsStore`'s alone of the two. The root's loads are two tasks since the same slice
  (`[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]`): the caller's bookings and own coach restart
  on the counter and on the caller; Find's list loads when Find comes on screen and, only while it is the pane
  on screen, on the counter and on another sport in the filter, so a booking made or answered on another pane
  costs no read of a list nobody is looking at. Since 2026-12-11 the first of the two also reads a coach's
  requests, for the count in the Coaching pane's title, while that pane is not the one on screen
  (`[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.preload]`: the
  pane's own read ahead of the pane, whose failure is logged and reaches the popup only once the pane is
  looked at). And two more readers follow it: the list of all reviews
  starts over
  (`[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale]`), which
  is how a review just posted shows there, and the schedule page reads the coach again before the starts
  (`CoachScheduleViewModel`), which is how an offer the coach edited reaches the page.
- A screen sends a booking write through `BookingWriting` alone and acts on the answer; it never repeats,
  reads back or reports a write's failure itself. Since slice Y3 the request is
  `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:submitRequest]` (an extension of
  `CoachScheduleViewModel`, in a file of its own since slice Y6a), under
  a `clientBookingId` the request keeps for its sheet's lifetime and takes up again when the sheet is reopened
  for the same offer and start, and the cancel is
  `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]`. My sessions reads
  the caller's bookings from `MyBookingsStore` alone and judges each by the clock (`SessionsAgenda`), not by the
  status a list loaded earlier holds. Since slice Y4 the coach's answers and cancel go the same way
  (`[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve]`,
  `decline`, `cancel`; in that file since 2026-12-11).
  The Coaching pane has no store: it holds the coach's side of the bookings itself, puts
  the writer's answer in the booking's place and, after a write that came back without one (the writer reported
  why), reads its list once more without a second popup; it too judges each booking by the clock
  (`CoachingAgenda`). Since slice Y5 (2026-12-07) the review is written the same way, by
  `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` through
  `BookingWriting.review`; the sheet closes once the review is posted, or once the session, read again by the
  writer, can no longer be reviewed. Since 2026-12-11 a session's own page sends the cancel and the coach's two
  answers the same way, for whichever side the caller is on
  (`[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.approve]`, `askToCancel`,
  `confirm`): the writer's answer takes the booking's place on the page, a second tap while a write is out is
  dropped, and after a write that came back without an answer the booking is read once more, quietly. Like the
  lists it judges the booking by the clock, at the minute it is drawn at (`SessionAction.swift`,
  `SessionTimeline`).
- The review sheet has one presentation, `ReviewPrompt.presented`, which the shell binds (slice Y5, 2026-12-07);
  no coaches screen presents it. "Rate" and "Write a review" call
  `[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.open]` with their session, which counts
  as asked about from then on (since 2026-12-08), so the prompt does not bring the sheet back once it is closed.
  The prompt
  (`[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.offerWhenFree]`) asks about a finished session
  once per booking, per user, on the device, whatever the answer; never over another presentation (it looks a
  few times, then gives up until the next occasion); since slice Y6a never about the sessions that could be
  reviewed when the sheet last went up in the signed-in session, which wait for the next launch or sign-in, while a
  session that ends later is asked about in the same launch and another account about its own (the rule was
  "never twice in a launch", the process's); never in a build without the Coaches tab; and in a mock run only
  under `-mock-review-prompt`. Since slice Y6a the sheet goes down for a screen shown under or beside it, as the
  profile sheet does (`[lily/Features/Coaches/State/ReviewPrompt.swift:ReviewPrompt.lower]`, called through
  `AppNavigation.lowerShellSheets()`), and the session stays asked about. Which session can be reviewed is the
  backend's `canReview`, never judged here.
- A notice about a booking is opened through `BookingNoticeOpening` alone, whatever carried it (slice Y5,
  2026-12-07): the inbox, the push coordinator and the chat row pass the role the notice was written for and
  the booking's id, and never name a pane; the opener picks it and, since 2026-12-11, leaves the session's own
  page over it in the same landing (`AppNavigation.showCoaches(_:pushing:)`), under the side the notice named.
- Everything a coach may set is written through `CoachProfileStore` alone, which reports its own failures
  (slice Y4): the draft by `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]`
  (the flow's last step, the coach profile page's Save) and, for a coach's single edit of an offer or a rule,
  `CoachProfileEditor.apply`; a date's hours by
  `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.tap(day:row:)]`
  and `resetDay`. The draft judges itself before anything is sent (`CoachDraft.issues`, mirroring the backend's
  limits), and one draft is behind the flow and every editor, so a rule is written once
  ([`./Models/EGM.md`](./Models/EGM.md)). Since slice Y6a (2026-12-07) a stored profile is never replaced by a
  draft that was not made from it: the flow's draft goes out as `CoachProfileStore.create(_:after:)`
  (`create(_:)` until slice Y7), which reads the own coach first and sends nothing when that read fails or a
  coach exists, and the way into the flow is offered to a signed-in caller only once the backend answered "no
  coach"
  (`[lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)]`,
  `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.open]`, since 2026-12-11 in the place of
  `CoachesView.becomeCoach`, removed that day: a coach who taps the door anyway
  lands on Coaching). The coach's grid takes a tap only while the week on screen is the stored one
  (`[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:isCurrent]`), since a tap's new
  hours are computed from it. Since slice Y7 (2026-12-08) one thing a coach sets is not written through
  `CoachProfileStore`: the name the coach is listed under is the account's display name. The draft carries it
  (`CoachDraft.displayName`) and judges it by the profile's limits (`CoachDraft.nameIssues`, beside
  `CoachDraft.issues`), the editor writes it through the profile's rename before the coach is saved
  (`DisplayNaming`, `lily/Features/Profile/Interfaces/DisplayNaming.swift`; a rename that failed is reported
  by the editor and no coach is sent), and it never travels with the coach. In the flow the rename is the
  create's `prepare`: it happens only once the backend answered that the caller is no coach, so a caller who
  turns out to be one (`CoachSaveOutcome.existing`) is led on to their coach with the account's name as it
  was. The backend refuses the save of an account still under its default name (`DISPLAY_NAME_REQUIRED`,
  `AppError.displayNameRequired`), which the store reports and answers as `CoachSaveOutcome.nameRequired`, so
  the flow stands on the page that holds the name ([`./ViewModels/EGM.md`](./ViewModels/EGM.md)); the mock
  refuses the same
  (`[lily/Features/Coaches/Implementations/MockCoachRepository+MyCoach.swift:MockCoachRepository.save]`).
- Dates and hours are local to the coach's zone and travel as `CalendarDay` and `ClockTime`; starts travel as
  instants and are drawn in the device's zone (`WeekGrid`). No type here reads `TimeZone.current` except as the
  default of a new `CoachDraft` and, since slice Y4, of `CoachProfileEditor.init`, which hands it to one. The
  device's calendar, and with it the device's zone, comes in only as a default
  argument (`.current`): of `Coach.nextFreeLine(now:calendar:)` and `CoachWeekdays.ordered(calendar:)`,
  since slice Y3 of `CoachScheduleViewModel.init` and `SessionTimeFormat.init` and, since slice Y4, of
  `CoachingDashboardViewModel.init` and `CoachingScheduleViewModel.init`. Since 2026-12-11 the Coaching pane is
  on the coach's own clock: its one calendar is the device's, for the first weekday, set to the coach's zone
  (`[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.calendar]`:
  the own coach's zone, else the one the bookings carry, else the device's), and that one calendar says which
  day is today, where the week begins and ends and how every time on the pane is worded, so the day and the
  week never disagree; a device whose clock differs at that moment is told whose times these are
  (`isOnAnotherClock(at:)`). A session's own page words its times on the device's clock and says so where the
  coach's clock shows another at the session's start (`Booking.startsOnAnotherClock(than:)`), and the calendar
  event it hands to the system is kept in the coach's zone (`Booking.calendarDraft(for:)`).
- The mock judges by `SlotCalendar` and the booking values' own rules, the same code the tests pin against the plan's
  section 2.3. The wire shapes are pinned against Laurel's own JSON since slice Y6a (2026-12-07): the contract
  samples of `lilyTests/Support/CoachFixtures.swift` and `lilyTests/Support/CoachNoticeSamples.swift` are copied
  from the backend's strict-JSON suites, each naming where it is from.
- A build without the Coaches tab opens nothing of coaches (slice Y6a, 2026-12-07). Every route to the tab from
  elsewhere ends in one of two places that ask the navigation whether the tab is drawn
  (`AppNavigation.shows(_:)`):
  `AppNavigation.showCoaches(_:)`, which then moves nothing, and
  `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`, which returns with a
  warning line before it records a change or loads the caller's coach. The composition root raises no review
  prompt there (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies]`), and outside this folder the
  booking inbox cards, the booking notifications' taps and the conversation's request card (since 2026-12-11,
  Phase 2, every booking row of a conversation) are left out
  ([`../Inbox/EGM.md`](../Inbox/EGM.md), [`../../Core/Push/EGM.md`](../../Core/Push/EGM.md),
  [`../Chat/EGM.md`](../Chat/EGM.md)). The flag is a compile constant, `true` in every configuration.
- Find's list is one object for the app's lifetime (`ShellLists.coaches`,
  [`../Shell/Services/EGM.md`](../Shell/Services/EGM.md)): it is not loaded at launch, it loads when the tab
  first shows, and it is cleared when the session ends. A coach's page hands the coach it just read back to it
  (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel]` passes
  `lists.coaches.replace`), so the card behind the page is right without a request.
- A coach's page has a first frame whenever anything is known of the coach (2026-12-10). One `InMemoryCoachCache`
  lives for the app's lifetime (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.cache]`), holds the
  coaches the app read this session by id and is cleared when the session ends; Find's list stores every answer
  it keeps and the snapshot it starts from, a page stores what it read and removes a coach found gone. A page
  draws its own read, else the opener's copy, else the cache's coach, and reads the coach either way: the cache
  is a hint. The cache is `@Observable` and the page reads it whenever it draws without a copy of its own, so
  a coach stored while the page is open shows at once. My
  sessions offers its cards' coaches to one `CoachPreloader`
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.preloader]`), which reads the ones the cache
  lacks, none whose read is out or failed this session, and nothing for a guest. `AppConfig.Coaches.pagePreloadLimit`
  (6) bounds what is in flight, however often the list is offered: a coach who finds no room waits for the
  next offer. An answer older than a change to coaches is dropped, so a coach a page has just found gone is
  not put back, and that coach is asked for once more, since the list may not be offered again; an answer a
  second change overtook as well waits for the next offer. A read that failed is not tried again this
  session and is logged, a fault at error and a coach who is gone at warning (the refusal an old booking's
  card expects)
  (`[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.preload(coachesOf:)]`,
  `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.fetch(_:for:at:)]`,
  `[lily/Features/Coaches/Implementations/CoachPreloader.swift:CoachPreloader.ask(for:by:at:)]`;
  [`./Implementations/EGM.md`](./Implementations/EGM.md)).
  The bookings store, which
  also loads at launch, never does, so a caller who does not open My sessions costs no coach read. A page
  opened with nothing cached draws its header from `CoachDestination.intro`. The session's end is told to the
  preloader and the cache in one turn, in no order that matters
  (`[lily/App/AppDependencies+Coaches.swift:CoachDependencies.sessionObservers]`).
- Of Find's filter the sport alone reaches the backend (`type`); the distance, the price cap, the rating floor,
  the weekdays and the search are judged on the device over the loaded list
  (`[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.matches(_:from:)]`). The filter is the device's:
  it is kept in `UserDefaults` and survives a sign-out.
- The coach screens are pushed by value, and the seven destinations (`CoachDestination`,
  `CoachReviewsDestination`, `CoachScheduleDestination`, since slice Y4 `CoachingDestination`,
  `CoachOfferRoute` and `CoachRuleRoute`, and since 2026-12-11 `SessionDestination`; six from slice Y5, which
  removed `SessionReviewDestination`, until then) are
  registered by
  `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]` on the root of the
  Coaches tab's stack alone (`CoachesTab`); no other stack answers a `CoachDestination` today. Two pushes are
  not by value on that stack (slice Y4): the become-a-coach flow has a stack of its own, bound to its typed
  path of `CoachWizardStep`s, on which an offer's editor, a rule's editor and the map are path elements too;
  and the coach profile page pushes its map picker with `navigationDestination(isPresented:)`
  (`[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView]`). A coach's page pushed the
  conversation with the coach in place, by an item binding (`chatDestination(item:)`), until 2026-12-11
  (Phase 2), and hands it on to the tab's path since; the page itself stands on the path. Since slice Y6a (2026-12-07) what a pane of the root opens over itself is pushed on the path, never
  by an item binding: the Coaching pane's conversation goes through `AppNavigation.pushOnCoaches(_:)`
  (`[lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachingDashboardViewModel]`), because a landing
  (`AppNavigation.showCoaches(_:)`) judges by the path whether the root is on top, and a chat it could not see
  kept the old stack and its hold on the tab bar. The tab's stack registers the group and event destinations
  too, for what a chat leads on to (`[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`). Since
  2026-12-11 My sessions pushes the same way, the session's page from the next-session card and the
  conversation from a card's circle
  (`[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.open]`, `message`), while
  the cards themselves, the Coaching pane's cards and its rows of today push `SessionDestination` by value;
  a session's page, like a coach's, pushed its conversation in place by an item binding in Phase 1 and, since
  Phase 2 of the same day, hands it on to be pushed on the path too
  (`[lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel]`), so no chat a
  page of this stack opens is off the path a landing judges by. And each registered
  page is built only for an entry the Coaches path holds (`StackPage(destination:path:page:)` over
  `AppNavigation.coachesPagePath`; until 2026-12-11 for any destination while the path held pages): the stack
  that takes another's place is asked once for the old one's top page and does not build it, whether a landing
  left the path empty or with its one page (`AppNavigation.showCoaches(_:pushing:)`, a notice's and Home's
  landing), which is then the only page built.
- `CoachesSegment.offered(isCoach:)` decides the root's panes: Find and My sessions are anyone's, Coaching a
  coach's (`MyCoachStore.isCoach`). A pane that stops being offered (a sign-out while on Coaching) is replaced
  by Find, so the root is never without a pane
  (`[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`). Since 2026-12-11 a pane's title carries
  the number of things that wait on it for the caller's answer, after its name ("Coaching · 2",
  `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)]`; a segmented `Picker`
  takes text only): the coach's requests that can still be answered on Coaching
  (`CoachingDashboardViewModel.waitingCount`, judged by the clock), and nothing on the other two panes
  (`[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.waiting(on:)]`).
- No sheet of the feature presents another sheet. The sheets are the filter sheet on the root
  (`CoachFilterButton`, which mounts `.errorPopup` on it), the shared sign-in sheet raised from a coach's page
  and, since slice Y3, from My sessions' guest prompt (`GuestSignInPrompt`), and, since slice Y3, the request
  sheet on the schedule page (`CoachRequestSheet`, the popup mounted and the swipe locked while the request is
  out through `lilyFormSheet(errorCenter:lockedWhile:)`). The confirmation of a confirmed session's cancel is
  the app's centred alert, not a sheet
  (`[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda]`). Since slice Y4 the root presents
  one item, `CoachesSheet`, through the shared `wizardPresenter` (since 2026-12-11 the tab presents it, from
  `CoachDoor.sheet`, outside the stack's identity: `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`;
  the door opens nothing over a sheet of its own that is up): the become-a-coach flow (a cover on a compact
  width, a form sheet elsewhere, with its own popup, discard question and locks, `WizardShell`) or a guest's
  sign-in sheet, never both; what the flow opens (an offer's editor, a rule's editor, the map and, since
  2026-12-11, its end) is a page on the
  flow's stack; and the coach's decline of a request and cancel of a session ask through centred alerts
  (`[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView]`). Since 2026-12-11 a
  session's own page presents one sheet, the system's calendar editor for "Add to calendar"
  (`[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView]`; `CalendarEditing`, with no calendar
  permission asked), and asks before the cancel of a confirmed session and before a decline through the
  centred alert; a request is withdrawn at the tap. Since slice Y5
  (2026-12-07) a coach's page and the list of all reviews each present the shared report sheet for one review
  (`ReportSheet`, `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView]`,
  `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView]`), and the review sheet is the shell's,
  raised by the prompt only when nothing else is presented. Since slice Y6b (2026-12-08), on a regular width,
  where the filter sheet and the request sheet are form sheets, the filter's submit is the form's last row
  instead of a pinned bar (`[lily/Features/Coaches/Views/CoachFilterSheet.swift:submitsInForm]`) and the request
  sheet's one detent is `.large`
  (`[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]`); both decide by `LayoutMode`,
  never the device, and a compact width draws as before.
- Every way into coaching ends at one `CoachDoor` (2026-12-11), which the tab owns above the identity of its
  stack and above both hosts of the flow (`[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`), so a
  landing that replaces the stack under the flow leaves the flow up and a width-class change re-hosts the
  same flow. Find's card and row call `[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.open]`; the
  profile's row asks through the navigation (`AppNavigation.requestCoachWizardFromProfile()`, which lowers the
  profile sheet first), and the tab's door takes that ask once
  (`[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.settle]`). The "+" menu has no coaching entry
  (`CreationKind`). The flow opens only for a caller the backend answered is no coach; a coach is shown their
  pane; a guest signs in first, and their ask is kept through the sign-in and then, like a signed-in caller's
  whose own-coach read is still out, answered by itself once the backend has said whether they are a coach: on
  the Coaches root the caller still looks at, with nothing presented over it, and no later than
  `AppConfig.Coaches.doorAskWait` after the ask began to wait for that answer. Where the door stands on Find is
  the door's
  (`[lily/Features/Coaches/State/CoachDoor.swift:CoachDoor.placement]`): the card first, the quiet row once
  the caller said "Not now" on this device, a per-caller hint kept with the session's snapshots
  (`CoachDoorHints`), read once per caller as the tab appears and never while Find draws.
- A session has one page (2026-12-11), `SessionDestination`, registered on the Coaches stack alone, and every
  session card leads to it: My sessions' cards and next-session card, the Coaching pane's cards and rows of
  today, a booking's notice and Home's next-session card, the last two by landing on the pane with the page
  over it (`AppNavigation.showCoaches(_:pushing:)`), so Back always leads to the pane its side reads. The page
  draws at once what its opener or the caller's bookings hold
  (`[lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel]`: `preview`, else
  `BookingsStore.booking(id:)`; a coach's session opened by its id alone waits for its read) and reads
  `GET /api/bookings/{id}` behind it, the local copy a hint. Which side the caller is on is the booking's own
  word once it is known, the opener's until then
  (`[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.role]`). A booking the
  backend no longer has for the caller says so on the page and is not asked for again. The other person's
  name leads on: to the coach's page for the person who booked, to that person's profile for the coach, and
  nowhere for an account that is gone.
- The conversation a session offers is opened through `SessionMessaging` alone (2026-12-11), with the other
  side of the booking, and only where one can be offered: not in a build without chat, nor with an account
  that is gone (`[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.offersChat]`); where
  it is not offered the control is not drawn. Since 2026-12-13 the same route opens the conversation with a
  person who has no booking yet, whoever asks a coach for a pack, by the person alone
  (`[lily/Features/Coaches/Interfaces/SessionMessaging.swift:SessionMessaging.conversation(with:)]`), under
  the same rule and the same one-at-a-time guard. One conversation opens at a time for a screen, the guard being
  the messenger's and the starter's (`ConversationStarter`), so no view model of the feature keeps a flag for
  it (`CoachPageViewModel`'s and the dashboard's were removed 2026-12-11). Where the chat goes is the
  screen's: a pane of the root pushes it on the tab's path (`AppNavigation.pushOnCoaches(_:)`), a session's
  page pushed it in place until Phase 2 of the same day and hands it on to that path since (the bullet on
  what a page opens, below), Home on its own stack; and a conversation that answers after the caller left, or,
  on Home, after they moved on from the card, opens nothing
  (`[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message]`,
  `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message]`).
- A request that went through says so on the sheet it was sent from and leads on once (2026-12-11, Phase 2).
  With the booking in hand `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  sets `sent`, a `RequestSentModel`, once, and the sheet draws "Request sent" in the form's place; nothing read
  later (the grid, the coach, an offer that changed) closes that sheet or the page under it, and no other
  request opens on that page. Done (`finishRequest()`) or a swipe closes the sheet, and the closing runs
  `onBooked` (`requestSheetClosed(holding:)`), which is the landing on My sessions; a request that went through
  after its sheet had closed leads on at once. While a first message is on its way Done's tap is dropped and
  the sheet's swipe is locked (`isSayingHello`).
- A message a session's screen sends goes through `SessionMessaging.send(_:about:as:)` alone (2026-12-11,
  Phase 2), as one ordinary message into the direct conversation with the other side
  (`[lily/Features/Coaches/Services/SessionMessenger.swift:SessionMessenger.send]`, over `ConversationStarting`
  and the chat's `RoomMessageSending`, [`../Chat/Services/EGM.md`](../Chat/Services/EGM.md)). It answers the
  chat's `MessageSendOutcome`: `.dropped` where no conversation is offered, while another message or
  conversation of that messenger is on its way and where the conversation did not open; `.failed` after a send
  that failed, which was reported. Words that did not go keep their message id for the next try. The screen
  paces itself: `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel]` sends a ready line
  once, keeps the field's text after a failure, lets one message out at a time, and after a message refused as
  one too many sends nothing for the time the backend asked, else for `AppConfig.Chat.rateLimitCooldownFallback`
  (`canSendNow`, which the page draws its controls by).
- An approval is asked for on the invitation's sheet wherever the person who booked can be written to
  (2026-12-11, Phase 2): `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToApprove]`
  and `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.askToApprove]` set
  `inviting` where `SessionMessaging.offersChat` says a conversation is offered and approve at once where it is
  not. The sheet's two buttons approve through the screen that raised it
  (`[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.send]`,
  `approveWithoutMessage`), with the field's text trimmed or with none; a blank text, or one over
  `AppConfig.Coaches.invitationLimit` code points, is not sent. That screen runs the write as it runs its
  others (`BookingWriting.approve(_:message:)`) and closes the sheet once the request is no longer one to
  answer; a refusal that leaves it one to answer (the word filter's) keeps the sheet. The backend sends the
  message once, with the approval that lands.
- What is kept as the coach's usual text never holds the line written for one person (2026-12-11, Phase 2).
  `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.usualPart]` is what follows the
  generated line while the text starts with it; the stored usual text while the text still ends with it; what
  follows the first line while that line still names the person, the day or the time; and only otherwise the
  whole text. The switch is offered only while that differs from what is stored and the next invitation would
  still fit the limit with it (`offersSavingUsual`), is off until the coach turns it on, and where the coach
  left nothing of a stored text means its removal (`removesUsual`). The save follows an approval that landed
  and never undoes it: `[lily/Features/Coaches/State/MyCoachStore+Invitation.swift:MyCoachStore.saveInvitation]`
  reports its own failure, keeps the store's coach in step and records no change of the coaches' lists. The
  usual text is the caller's own coach's alone (`Coach.invitationText`), and a profile save keeps it
  (`[lily/Features/Coaches/Models/Coach.swift:Coach.saving]`).
- A meeting point is a coach's to set and a booking's to keep (2026-12-11, Phase 2). The draft holds it as
  typed, a blank one is none and is left off the wire, and one over `AppConfig.Coaches.meetingPointLimit` code
  points is an issue of its own under its own field
  (`[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.meetingPointIssues]`, on the place's step). A
  booking carries the coach's meeting point as it stood at the request, so a session's page and a confirmed
  session's chat card do not follow a later edit. Both fields are optional on the wire and draw nothing when
  absent.
- A coach's page is passed on and opened by one shape of link (2026-12-11, Phase 2):
  `[lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink]` builds and accepts
  `https://<AppConfig.AssociatedLinks.host>/coach/<id>` and nothing else, the id being one segment that
  matches `AppConfig.CoachLinks.coachIDPattern` whole, so nothing but an id reaches a request path or a log
  line; a coach whose account is gone, or whose id no link can carry, has no link and no share control.
  `[lily/Features/Coaches/Services/CoachLinkRouter.swift:CoachLinkRouter.receive]` takes such a link for
  anyone, a guest included, as `AppNavigation.showCoaches(.find, pushing:)` with the coach's page; it takes
  none in a build without the Coaches tab and leaves every other URL alone. The QR code is drawn on the
  device and nothing is asked of the network for a share.
- A booking's card in a conversation is no news of its booking (2026-12-11, Phase 2):
  `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]` records a change of
  the coaches' lists only when told to (`tellingTheLists`), which an inbox card and a tapped notification do
  through the protocol's three-argument extension and the chat's row does not.
- What a page over the Coaches root opens is a page on the tab's path (2026-12-11, Phase 2): a session's page
  and a coach's page hand the conversation they open on
  (`[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.message]`,
  `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message]`, each through its
  `onConversation`), and the composition root pushes it with `AppNavigation.pushOnCoaches(_:)`
  (`[lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel]`,
  `[lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel]`), as My sessions and the
  Coaching pane do. A landing knows the page that stands by the path
  ([`../../Core/Navigation/EGM.md`](../../Core/Navigation/EGM.md)), so a page covered by its own chat is never
  taken for one that stands: a booking's card tapped in the conversation opened from that session's page, or a
  coach's link tapped in the conversation opened from that coach's page, lands anew on the page alone over
  the root. Until then both pages pushed their chat by an item binding, off the path.
- What a screen offers by the clock is judged at the minute it is drawn at, with no timer of the app's and
  nothing read for it (2026-12-11): the Coaching pane and a session's page are drawn under the system's
  minute timeline (`TimelineView(.everyMinute)`) and hand that moment to their models
  (`CoachingDashboardViewModel.agenda(at:)`; `SessionPageViewModel.actions(at:)`, `steps(at:)`,
  `offersAnswer(at:)`, `cancel(at:)`), so a session that ended dims, a request whose start passed leaves "To
  answer", the answers and the cancel leave a page when the start passes, and at midnight today is another
  day. A tap is judged by the model's own clock, whatever the screen drew a moment ago.
- What is offered about a new time goes by the proposal that stands, never by the field (2026-12-12, Phase 3):
  `Booking.standingProposal(now:)` is none once the proposed start or the booking's own has passed, or once
  the booking is no longer a request or a confirmed session, and the four rules, the lists, the counts, the
  card and the grid all read it at the moment they are drawn or tapped. Either side of a confirmed session and
  the coach of a request may propose, one at a time and before the start; the side that did not propose
  answers; the side that did may take it back; a side this build cannot name does neither
  `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.standingProposal(now:)]`,
  `[BookingProposal.swift:Booking.canPropose(as:now:)]`, `[BookingProposal.swift:Booking.mustAnswerProposal(as:now:)]`,
  `[BookingProposal.swift:Booking.canWithdrawProposal(as:now:)]`.
- An answer names the proposal its caller saw (2026-12-12, Phase 3): accept and decline send the `id` of the
  proposal on the caller's copy of the booking, so a proposal that replaced it is never taken or turned down
  unseen; the refusal is `PROPOSAL_NOT_FOUND`, the booking is read back, and the page shows it as it stands
  `[lily/Features/Coaches/Implementations/BookingWriter+SessionChanges.swift:BookingWriter.acceptProposal(_:)]`,
  `[BookingWriter+SessionChanges.swift:BookingWriter.declineProposal(_:)]`,
  `[lily/Features/Coaches/Models/CoachPayloads.swift:ProposalAnswerPayload]`.
- A write about a new time or the notes is judged by the booking the backend answers (2026-12-12, Phase 3),
  since an answer says how the booking stands and not which write made it so. A proposal sent again after its
  answer was lost is refused as `PROPOSAL_EXISTS`, which for `propose` alone is read like a lost answer: the
  booking read back carries this start as this side's proposal, or the write did not land. A withdrawal the
  other side's accept overtook is answered with the session where it moved; the writer hands that booking on
  with a warning line, and the session's page says in one line why the session moved
  `[BookingWriter+SessionChanges.swift:BookingWriter.propose(_:startsAt:)]`,
  `[BookingWriter+SessionChanges.swift:BookingWriter.withdrawProposal(_:)]`,
  `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawProposal()]`.
- The page of starts reads the booking's own starts and leaves by the path (2026-12-12, Phase 3): its grid is
  `GET /api/bookings/{id}/slots`, in which the session's own half hours are free and a paused coach's hours
  count, and the start the session has is never one to pick. Once it has nothing more to offer (the proposal
  landed; or the booking can take no new time any more or is gone, after the popup said why) it hands the
  booking as it then stands to the session's page and then pops itself, only while the Coaches path is still
  the one it stood on top of; the session's page shows what was handed over before any read of its own
  `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.load()]`,
  `[NewTimeViewModel.swift:NewTimeViewModel.propose()]`,
  `[lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel(for:)]`,
  `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take(_:)]`,
  `[lily/Core/Navigation/AppNavigation+CoachesPop.swift:AppNavigation.popCoaches(from:)]`.
- A pane's count asks the backend nothing (2026-12-12, Phase 3): My sessions' number is read off the caller's
  bookings in their store and Coaching's off the pane's own list, both held already and kept fresh by their
  own rules, and both are judged at the minute the picker is drawn at, on the clock the Coaching pane is drawn
  on. On Coaching a booking counts once, as a request or as a new time to answer
  `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting(on:at:)]`,
  `[lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.waitsForCoach(now:)]`,
  `[lily/Features/Coaches/Views/CoachesView.swift:CoachPanePicker]`.
- What a write answered for the caller as a coach shows on the Coaching pane before its list is read again
  (2026-12-12, Phase 3): every screen's writer is `CoachSideBookingWriter`, which passes each write on
  unchanged and keeps an answer for a booking the caller coaches with the change count the write brought the
  counter to; the pane draws it in place of its list's copy while that list was read at an older count, in the
  backend's order again. A refused write keeps nothing, and the ledger is cleared with the session
  `[lily/Features/Coaches/Implementations/CoachSideBookingWriter.swift:CoachSideBookingWriter]`,
  `[lily/Features/Coaches/State/CoachAnswerLedger.swift:CoachAnswerLedger.answer(to:after:)]`,
  `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings]`.
- The notes are the coach's to write and both sides' to read (2026-12-12, Phase 3): the coach of an approved
  session that has ended writes, edits and removes them, and not for a booker whose account is gone; notes a
  booking carries are shown whatever the device's clock says of the session's end. What the sheet's write
  answered is drawn at once and stands until the page's own copy carries what a save stored, or later notes; a
  copy of the page's that is older than the write changes nothing, and a removal is never caught up with by
  sight `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWriteNotes(as:now:)]`,
  `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent]`,
  `[SessionNotesContent.swift:SessionNotesWrite.latest(over:)]`,
  `[SessionNotesContent.swift:SessionNotesWrite.isReached(by:)]`,
  `[lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection]`.
- An offer's packs keep the backend's rules on the device (2026-12-12, Phase 4): at most
  `AppConfig.Coaches.packsPerOffer` (3), only on an offer with a price, each of `packSessionsRange` (2 to 20)
  sessions and a count no other pack of the offer has, priced in the offer's currency above nothing and no
  more than its sessions one by one; an empty list is read and sent as no key at all. A saving is the whole
  percent rounded down, and none under one percent
  `[lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.hasValidPacks]`,
  `[OfferPack.swift:CoachOffer.saving(with:)]`,
  `[lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.packIssues]`,
  `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.init(from:)]`.
- What is offered about a pack goes by its status and the reader's side (2026-12-12, Phase 4): the coach
  answers a pending request, the person who asked withdraws it, either side closes an active pack, and a
  session is booked only from an active pack with one left; a status this build cannot name offers nothing.
  A pack is listed only while its reader can still do something with it, so one that ended, by a decline, a
  withdrawal, a close or because every session took place, is on neither pane; an approved pack with nothing
  left stays, since a cancelled session comes back into it
  `[lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canAnswer(as:)]`,
  `[SessionPack.swift:SessionPack.canWithdraw(as:)]`, `[SessionPack.swift:SessionPack.canClose(as:)]`,
  `[SessionPack.swift:SessionPack.canBook]`,
  `[lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.init]`,
  `[lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks.init(packs:)]`.
- A pack write runs as a booking write does (2026-12-12, Phase 4): the request through `CreateFlow` under its
  `clientPackId`, the answer, the withdrawal and the close through `AnsweredWrite` (one `TRY_AGAIN` repeated,
  the pack read back after a lost answer and after `PACK_NOT_PENDING` or `PACK_NOT_ACTIVE`, what the backend
  answered kept whether the write landed or not, `nil` unless it landed, nothing for a caller who changed). A
  pack the backend answered goes into the caller's packs, which records the one change; a pack that is gone
  records the change itself; a refused request records a change where the coach's page is stale and reads
  the caller's packs quietly where the earlier request stands
  `[lily/Features/Coaches/Implementations/PackWriter.swift:PackWriter.request]`,
  `[PackWriter.swift:PackWriter.write]`, `[PackWriter.swift:PackWriter.noteRefusal]`,
  `[lily/Features/Coaches/Implementations/AnsweredWrite.swift:AnsweredWrite.run]`.
- A pack request keeps its id until it is known to have landed or ended (2026-12-12, Phase 4): a pack asked
  for again, of the same coach and offer at the same length, count and price, goes out under the id the
  device kept, from any sheet, page or launch of the same caller, and the id is spent once the caller's
  packs hold the pack as anything but a request that waits. The length of a session goes with the request
  `[lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping]`,
  `[lily/Features/Coaches/Implementations/SnapshotPackRequestLedger.swift:SnapshotPackRequestLedger.request]`,
  `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]`,
  `[lily/Features/Coaches/Models/CoachPayloads.swift:PackRequestPayload]`.
- The caller's packs have two sides and one source (2026-12-12, Phase 4): `MyPacksStore` holds the packs they
  asked for and the packs asked of them as a coach, each side loaded by its own `StoreLoader` against the
  coach-changes counter; a guest is asked nothing, and someone who is no coach has none on the coach's side.
  A read made quietly (for the Coaching title, beside the pane's bookings, beside a coach's times on the
  booking page, after a refusal that is already on the popup) reports nothing: the side's next read that is
  not quiet tells its failure, unless one answered first
  `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.loadIfStale]`,
  `[MyPacksStore.swift:MyPacksStore.fetch]`,
  `[lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.tellPacks]`,
  `[lily/Features/Coaches/Services/MySessionsRefresh.swift:MySessionsRefresh.run]`.
- A pack's count follows the bookings (2026-12-12, Phase 4): it is the backend's, and every booking a write
  answered moves it in the store by the difference to the booking as it was (the caller's own copy where
  their bookings hold one, else the booking the write started from), on whichever side the caller holds the
  pack; the side is acknowledged for that one change and not read for it, a change it had not read still
  earns a read, and a pack the side does not hold is left to the next read
  `[lily/Features/Coaches/Implementations/BookingWriter.swift:BookingWriter.keep]`,
  `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.countSession]`.
- A session is taken from the caller's pack unless they chose the price (2026-12-12, Phase 4): the request on
  the booking page names the oldest pack of the chosen offer with a session left whenever the packs answer,
  nothing is sent while their read is out, and a request whose pack ended or has none left goes on to the
  next pack of the offer, or to the price. The pack is part of what a request is: the same session from
  another pack, or paid for by itself, is another request
  `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.settleRequestPack]`,
  `[CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysSingly]`,
  `[lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.bookablePack]`,
  `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes]`.
- A pack that holds an offer keeps it (2026-12-12, Phase 4): the backend refuses a save that removes an offer
  or changes its length while a pack waits for its answer, or runs and can still give a session or get one
  back (`OFFER_HAS_PACKS`). The refusal is an answer the save expects; the popup tells the coach to answer or
  close the pack, and the store records a coaches change so the Coaching pane reads the packs asked of the
  coach again `[lily/Features/Coaches/State/MyCoachStore.swift:MyCoachStore.save]`,
  `[MyCoachStore.swift:MyCoachStore.writeGate]`,
  `[lily/Core/Errors/ErrorMessageMapper+Coaches.swift:ErrorMessageMapper.packMessage]`.
- A pack has no page of its own (2026-12-12, Phase 4): its card in a conversation, its inbox notice and its
  push land on the root of the pane the pack stands on for the reader, Coaching for the pack's coach while
  the caller is a coach, My sessions for everyone else; a notice and a push record a coaches change first, a
  card records none. In a build without the Coaches tab nothing opens
  `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open(for:packID:from:tellingTheLists:)]`,
  `[lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane(callerIsCoach:)]`,
  `[lily/Features/Inbox/Interfaces/PackNoticeOpening.swift:PackNoticeOpening]`.
- A backend without packs holds none (2026-12-12, Phase 4): a 404 on the list route whose body names no code
  the app knows is an empty list, logged at warning, so the store holds no pack; no coach read carries packs
  there, so no page offers "Get a pack" and no session is booked from one
  `[lily/Features/Coaches/Implementations/RemotePackRepository.swift:RemotePackRepository.packs(as:)]`,
  `[lily/Core/Networking/APIFailureMapping.swift:APIClient.sendIfServed]`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; `lilyTests/Coaches/*`, `lilyTests/App/AppDependenciesCoachTests.swift`
  and, since slice Y5, `lilyTests/App/AppDependenciesCoachNoticeTests.swift`, `lilyTests/Push/BookingPushTests.swift`,
  `lilyTests/Chat/BookingRequestRowTests.swift`; since slice Y6a
  `lilyTests/Navigation/AppNavigationCoachesTests.swift`; since 2026-12-11
  `lilyTests/App/AppDependenciesSessionPageTests.swift`).
- The review fixes (2026-12-07, slice Y6a), under the same command, each suite in `lilyTests/Coaches/` unless a
  path is given: `CoachesFlagTests` (a build without the tab), `ReviewPromptSessionTests` (the prompt's rule
  per signed-in session), `AppNavigationCoachesTests` in `lilyTests/Navigation/` (a pane's page on the path, the
  routes that lower the review sheet), `CoachGoneTests` (a coach who is gone or paused, an offer that is gone),
  `CoachListSportChangeTests` (Find's load as its own task), `CoachingScheduleTruthTests` (the coach's grid: the
  reset and rule-edit sequences, a failed write, a change that arrived during a write, the grid built once),
  `CoachWizardGuardTests` (an existing coach and the flow), `CoachesFreshStampTests` (a write's answer over a
  change it never loaded), `BookingRefusalTests` (how a refused write is logged, repeated and settled),
  `WeekGridLinesTests` (the rows and gaps of both grids, the horizon) and, in suites that were there,
  `SessionsAgendaTests`, `CoachPriceScaleTests` and `CoachFactsTests`. The close-out (slice Y6b):
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry`.
- Slice Y7 (2026-12-08), under the same command, three new files in `lilyTests/Coaches/`: `CoachNameTests.swift`
  (`CoachNameTests`: the name on the draft, filled from and written through the profile, the flow led back to
  it when the backend asks for one; `MockCoachNameTests`: the mock's refusal, the flow and the rename's wiring
  through the composition root), `CoachRequestCountTests.swift` (what a booker's write costs on the wire,
  counted at the API client: no read of the caller's own coach) and `MyCoachStoreFreshnessTests.swift`
  (`MyCoachStoreFreshnessTests`: what the own-coach store reads on, `markStale()`, a save refused for want of
  a name, a create that runs its preparation only for someone who is no coach and answers `.existing` for one
  who is, an hours write that costs no read). In suites that were there: `MyCoachStoreTests` (the save's
  `.stored` and `.notStored`), `CoachWizardGuardTests` (`.existing`, and no rename, for a flow begun before
  the own coach answered), `CoachesFreshStampTests` (a save's answer and a change recorded while it was out)
  and `BookingNoticeOpenerTests` in
  `lilyTests/Coaches/BookingNoticeTests.swift` (a coach the store holds read only when stale, "no coach" asked
  for again).
- The screens: the UI class `lilyUITests/LilyCoachesTests` (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in
  `scripts/ci.sh`), which walks the tab, the search, the filter, a coach's page and the pinned bar against the
  mock world, and, since 2026-12-07 (slice Y3), `lilyUITests/LilyCoachBookingTests` (shard 5 too), which walks
  the schedule page, a request from the grid to My sessions, a taken start, the offer menu, the sections of
  My sessions with both cancels and "Rate" (since slice Y6a a cancelled session that is still ahead under
  "Called off", not "Past"), and a guest's sign-in prompt; and, since 2026-12-07 (slice Y4),
  `lilyUITests/LilyCoachingTests` (shard 5), which walks becoming a coach through the paged flow to the
  Coaching pane and, as the mock coach (`-mock-coach`), a request approved and another declined, a half hour
  closed and its day reset, since slice Y6a a gap on the grid that draws its hours to open
  (`testAGapOnTheGridDrawsItsHoursToOpen`), and an offer added; and, since 2026-12-07 (slice Y5),
  `lilyUITests/LilyCoachReviewTests` (shard 5), which walks the prompt under `-mock-review-prompt` ("Not now",
  then "Rate" opening the same sheet, a review posted and shown on the coach's page), "Write a review" and a
  review's report from its menu, and, as the mock coach, a request's inbox card opening the Coaching pane and
  the request's card in the conversation leading there too (since slice Y6a with the tab bar back after the
  landing; since 2026-12-11 both open the request's session over the pane, and the test is
  `testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`).
  `LilyCoachBookingTests` now ends "Rate" on the review sheet. The shard numbers are `UI_SHARDS` as it
  stands on 2026-12-09 (the four classes share shard 5 with `LilyProfileTests`); the script is the authority.
- A regular width (2026-12-08, slice Y6b): `./scripts/ci.sh ui-ipad`, the extension of `LilyIPadTests` in
  `lilyUITests/LilyIPadTests+Coaches.swift`: `testTheCoachesTabOpensOnAGridAndACoachsPageKeepsAReadableColumn`,
  `testTheCoachesFilterIsAFormSheetWithItsSubmitUnderTheForm` and
  `testTheSessionRequestShowsItsApprovalLineOnAFormSheet`. `LilyIPadTests` is in no shard.
- The first frame of a coach's page and the fades (2026-12-10): under `./scripts/ci.sh unit`, `CoachCacheTests`,
  `CoachPreloaderTests` and `CoachPreloaderInFlightTests` (`lilyTests/Coaches`; the last holds the reads out:
  the bound on what is in flight, and an overtaken answer asked for once more), and the production wiring of the cache and the fetch-ahead in
  `AppDependenciesCoachTests.theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession`
  (`lilyTests/App/AppDependenciesCoachTests.swift`); under `./scripts/ci.sh ui`,
  `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling`, which ends
  on a coach's page with its numbers drawn, reached, since 2026-12-11, from the header of the session's page a
  card of My sessions opens (from the card itself until then). The mock answers at once, so no
  UI test sees a fade or a page opened ahead of its coach: the fades, the header drawn from a booking and the
  week heads that stand before their week answers are checked as rendered, against a backend slow enough to
  see them.
- Phase 1 of the second round (2026-12-11), under `./scripts/ci.sh unit`, each suite in `lilyTests/Coaches/`
  unless a path is given. The doors: `CoachDoorTests` (a tap, the ask kept through a guest's sign-in, every
  way it is dropped, an ask made on the profile), `CoachDoorPlacementTests` (the card, the row, neither),
  `CoachDoorWaitTests` (another presentation when the answer lands, the bound on the wait),
  `CoachDoorHintsTests` (the device's hint per caller, gone with the session; the profile's row), and in
  `lilyTests/Navigation/AppNavigationCoachesTests.swift` the ask through the navigation and the composition
  root (`askingForTheCoachFlowLandsOnFindAndIsTakenOnce`, `anAskMadeOnTheProfileWaitsForTheSheetToHaveGone`,
  `theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`). The flow: `CoachWizardModelTests` (the walk
  of seven and its gates), `CoachWizardEndTests` (the preview, the submit that stands on the end, the two ways
  on, the notifications row, closing on the end as no abandonment), `CoachDraftPreviewTests` (the coach a
  draft would make), `CoachWizardGuardTests` (a caller who is a coach already leaves at once) and
  `AppNavigationCoachesTests.theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane`. A session's own page:
  `SessionPageViewModelTests` (the opener's copy and the read behind it, once per change, the retry, gone,
  what is offered at the moment drawn), `SessionPageWriteTests` (the cancel, the two answers, a refusal, a
  second tap, Message, the calendar draft), `SessionPageNewsTests` (what a first read tells the lists, and
  what it does not), `SessionTimelineTests`, `SessionActionTests`, `SessionMessengerTests`, and through the
  composition root `lilyTests/App/AppDependenciesSessionPageTests.swift`
  (`aConfirmedSessionOpensOnTheCallersBookingsAndIsCalledOffFromItsPage`,
  `aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`,
  `aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered`, `aBookingOfOtherPeopleIsGone`). The landing with a
  page: `BookingNoticeOpenerTests` in `lilyTests/Coaches/BookingNoticeTests.swift`,
  `AppNavigationCoachesTests.aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt`,
  `theLandedPageIsRecordedOnlyWhileThePathIsTheLandings`, `aLandingOnThePageThatStandsShowsItAndPushesNothing`
  and `lilyTests/UI/StackPageRuleTests.swift`. My sessions and Home: `SessionsAgendaTests` (`next`),
  `MySessionsViewModelTests` (where the cards lead, the caller guard), `HomeNextSessionViewModelTests`
  (`theCardShowsTheEarliestConfirmedSessionThatHasNotEnded`, `aGuestAndABuildWithoutCoachesSeeNoCard`,
  `theCardOpensTheSessionsPageOverMySessions`, `messageOpensTheConversationWithTheCoachOnHomesStack`,
  `aConversationThatAnswersAfterTheCallerMovedOnOpensNothing`,
  `aFailedStartADeletedCoachAndACallerWhoLeftOpenNothing`). The Coaching pane: `CoachingAgendaTests` (today,
  the rest of the week, the new clients, one calendar), `CoachingWeekLineTests`,
  `CoachingDashboardViewModelTests`, `CoachingDashboardAnswerTests`, `CoachingDashboardPreloadTests` (the
  title's count, a quiet failure told once the pane is looked at, a pane that joins a read, one more request
  for a change that arrived mid-read), `CoachingDashboardClockTests` (the minute, the coach's clock wherever
  the device is, the device's first weekday) and `CoachesSegmentTitleTests`. The conversation's one-at-a-time
  guard: `lilyTests/People/ConversationStarterTests.swift`.
- Phase 1 as rendered (2026-12-11), `./scripts/ci.sh ui`, all against the mock world. The doors:
  `LilyCoachesTests.testTheCoachesTabOpensWithCoachesAndTheWayIntoCoaching`,
  `testNotNowPutsTheCardAwayForTheRowUnderTheList`, `testAGuestWhoSignsInAtTheDoorGoesStraightOnIntoTheFlow`
  and `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow`
  (`lilyUITests/LilyProfileTests+Coaching.swift`). The flow from its intro to its end:
  `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (its steps in
  `lilyUITests/LilyCoachingTests+Becoming.swift`). A session's page:
  `LilyCoachBookingTests.testAConfirmedSessionsPageShowsThePlaceTheActionsAndWhereItStandsAndIsCancelledThere`
  and `testARequestsPageOffersItsWithdrawalAndACardsMessageOpensTheChat`
  (`lilyUITests/LilyCoachBookingTests+Session.swift`), and a notice opening it,
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`. The
  Coaching pane: `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession` and
  `testTheToolChipsOpenTheirPages` (`lilyUITests/LilyCoachingTests+Pane.swift`). Home's card:
  `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage`
  (`lilyUITests/LilySmokeTests+NextSession.swift`; `LilySmokeTests` is in shard 4 of `UI_SHARDS`, the other
  classes in shard 5, as the script stands on 2026-12-11). Not walked by any UI test: the system's calendar
  editor, Directions leaving for Maps, the door's wait for a slow answer (the mock answers at once), a
  device on another clock than the coach's, and a minute passing under an open pane or page; the unit suites
  above pin the rules behind the last three.
- Phase 2 (2026-12-11), under `./scripts/ci.sh unit`, each suite a file of `lilyTests/Coaches/` unless a path
  is given. A request that was sent: `RequestSentModelTests` (a ready line once, the field's text and its
  clearing, words kept after a failure and sent again under their id, one message at a time, the pause after a
  message too many), `CoachScheduleRequestTests` (`aRequestThatLandsSaysSoOnItsSheetAndDoneLeadsOnOnce`,
  `aSwipeDownOnRequestSentLeadsOnToo`, `doneWaitsForAFirstMessageThatIsOnItsWay`,
  `aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet`,
  `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`), `SessionMessengerTests`
  (`aMessageGoesIntoTheConversationAndTheNextCostsItsSendAlone`, `theCoachsMessageGoesToWhoeverBooked`,
  `wordsThatDidNotGoAreSentAgainUnderTheSameId`, `aMessageThatFailedAnswersWhatFailedIt`,
  `nothingIsSentWhereNoConversationIsOfferedOrOpens`, `aSecondMessageWhileOneIsOnItsWayIsDropped`) and, through
  the composition root, `lilyTests/App/AppDependenciesRequestSentTests.swift`. The approval's invitation:
  `ApproveInvitationTests` (the opening text, the four cases of the usual part, the removal, the limit),
  `ApproveInviteViewModelTests` (the two approvals, the save after an approval that landed, the switch going
  off when its meaning changes, a failed save leaving the approval alone, a second tap dropped),
  `CoachingDashboardInviteTests` and `SessionPageInviteTests` (the sheet raised or the approval at once, a
  refused message keeping the sheet, a request that moved or whose start passed closing it),
  `ApproveInviteRequestTests` (the two routes on the wire and their refusals), `BookingWriterInvitationTests`,
  `MyCoachStoreInvitationTests` and `MockInvitationRulesTests`. The meeting point: `CoachMeetingPointTests`
  (decoding with and without it, the round trip, a booking taking its coach's, the limit, a save keeping the
  usual invitation) and `CoachMeetingPointEditingTests`. A coach's page passed on: `CoachShareLinkTests`,
  `CoachShareViewModelTests`, `CoachLinkRouterTests`. A card's tap and a page's chat on the path:
  `BookingNoticeOpenerTests.aConversationsCardOpensTheSessionAndMarksNothingStale` (in `BookingNoticeTests.swift`),
  `SessionPageWriteTests.messageOpensTheConversationWithTheOtherSide`,
  `CoachPageViewModelTests.theChatCircleOpensTheConversationWithTheCoach`,
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`
  (`lilyTests/App/`) and `AppNavigationCoachesTests.aLandingOnAPageCoveredByWhatItPushedLandsAnew`
  (`lilyTests/Navigation/`). The chat's
  side (the kind, the cards' values, the mock's rows, the send from outside a chat) is in
  [`../Chat/EGM.md`](../Chat/EGM.md).
- Phase 2 as rendered (2026-12-11), `./scripts/ci.sh ui`, all against the mock world, each an extension of a
  class with a shard. "Request sent" and "Say hello":
  `LilyCoachBookingTests.testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach` and
  `testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords`
  (`lilyUITests/LilyCoachBookingTests+RequestSent.swift`). The invitation:
  `LilyCoachingTests.testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage` and `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`
  (`lilyUITests/LilyCoachingTests+ApproveInvite.swift`). The chat cards:
  `LilyCoachBookingTests.testAConfirmedSessionsCardInTheConversationOpensTheSession`
  (`LilyCoachBookingTests+ChatCards.swift`; also the card tapped in the conversation opened from the session's
  own page) and `LilyCoachingTests.testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession`
  (`LilyCoachingTests+ChatCards.swift`). The meeting point and the share:
  `LilyCoachBookingTests.testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage`
  (`LilyCoachBookingTests+MeetingPoint.swift`),
  `LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode` and
  `testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage` (`LilyCoachingTests+Share.swift`), and the link,
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`
  (`LilyCoachesTests+Link.swift`, launched with `-open-url`). The walks that send a request or tap Approve pass
  the shared steps `passRequestSent(with:sayingHello:)` and `approveOnTheInvitation(sendingTheMessage:)`
  (`lilyUITests/LilyUITestCase+RequestSent.swift`, `LilyUITestCase+ApproveInvite.swift`). Not walked by any UI
  test: the pause after a message refused as one too many (the mock chat refuses none so), the switch that
  removes a stored usual text, a declined or a cancelled session's card, the calendar from a card, and the
  universal link itself (the Debug build is signed without the associated domain).
- Phase 3 (2026-12-12), under `./scripts/ci.sh unit`, each suite a file of `lilyTests/Coaches/` unless a path
  is given. The rules and the wire: `BookingProposalRulesTests` (who may propose, answer, withdraw and write
  notes, when a proposal stands, what an accept does to the session), `BookingSessionChangeCodingTests`,
  `SessionChangeRequestTests` (the seven routes, an answer with and without its `proposalId`, the notes put
  trimmed, the refusals and the fallbacks). The writer: `BookingWriterProposalTests`,
  `BookingWriterStaleAnswerTests` (`anAnswerNamesTheProposalItsCallerSaw`,
  `anAcceptOfAProposalThatWasReplacedMovesNothing`, `aProposalSentAgainAfterItLandedUnseenIsTheOneThatStands`,
  `aWithdrawalTheAcceptOvertookAnswersTheSessionWhereItMoved`), `BookingWriterNotesTests` and
  `CoachSideAnswersTests`. The mock: `MockProposalRulesTests`, `MockProposalAnswerTests`,
  `MockProposalNamedAnswerTests`, `MockNotesRulesTests`, `MockMoveSlotsTests`, `MockSessionChangeFixtureTests`
  and `SlotCalendarNewTimeTests`. The page of starts: `NewTimeViewModelTests` and `NewTimeRefusalTests`. The
  session's page: `SessionPageProposalTests`, `SessionPageProposalOutcomeTests`
  (`anAcceptNamesTheProposalOnTheCardAndNeverTakesANewerOne`,
  `aWithdrawalThatFindsTheTimeAcceptedShowsTheSessionWhereItMovedAndSaysSo`) and `SessionPageHandOverTests`.
  The notes: `SessionNotesDraftTests`, `SessionNotesContentTests`, `SessionNotesViewModelTests`,
  `SessionNotesRemovalTests` and `SessionNotesCompositionTests`. The lists, the counts and the grid:
  `ListedProposalTests`, `CoachingAgendaProposalTests`, `CoachingAgendaRecentTests`, `CoachPaneCountsTests`
  (`aCountIsReadOffTheListsThatAreHeldAndAsksTheBackendNothing`, `aTitleCountsAtTheMinuteThePaneIsDrawnAt`),
  `WeekGridProposalTests` and `CoachingScheduleProposalTests`, with what phase 3 added to `SessionsAgendaTests`,
  `SessionActionTests`, `MySessionsViewModelTests`, `CoachingDashboardViewModelTests` and
  `CoachingDashboardPreloadTests`. Through the composition root, in `lilyTests/App/`:
  `AppDependenciesNewTimeTests` (the push, the hand-over and the pop, an accept and a decline on the session's
  page, both sides) and `AppDependenciesNewTimeMoveTests` (a move by half an hour, a paused coach, a proposal
  that meets the other side's). The notices' suites are named in [`../Inbox/EGM.md`](../Inbox/EGM.md), the
  rows' and the cards' in [`../Chat/EGM.md`](../Chat/EGM.md).
- Phase 3 as rendered (2026-12-12), `./scripts/ci.sh ui`, all against the mock world, each an extension of a
  class with a shard. A new time: `LilyCoachBookingTests.testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime` and
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` (`lilyUITests/LilyCoachBookingTests+NewTime.swift`), and
  on the coach's side `LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`
  (`LilyCoachingTests+NewTime.swift`). The lists and the counts:
  `LilyCoachBookingTests.testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession`
  (`LilyCoachBookingTests+ToAnswer.swift`), `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession`
  (`LilyCoachingTests+Pane.swift`: three under "To answer", Felix's new time under the two requests, the title
  "Coaching · 3") and `testTheCoachOpensAFinishedSessionFromRecentSessions` (`LilyCoachingTests+Recent.swift`).
  The notes: `LilyCoachBookingTests.testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`
  (`LilyCoachBookingTests+Notes.swift`), `LilyCoachingTests.testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem`
  and `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain` (`LilyCoachingTests+Notes.swift`).
  The conversation and the inbox:
  `LilyCoachBookingTests.testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession` and
  `testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession` (`LilyCoachBookingTests+NewTimeTold.swift`). Every
  walk finds a pane of the root through `lilyUITests/LilyUITestCase+CoachPanes.swift`, by the name its title
  begins with, since the titles carry counts. The coach's walk of a new time ends with Withdraw, its question
  and the session where it was. Not walked by any UI test: the line of a withdrawal the accept overtook, a refused save of the notes, the popup over the page of
  starts, "Show more" under "Recent sessions" (the mock coach has two finished sessions, fewer than a batch),
  the proposed half hours on the coach's own grid, and the phase on a regular width (`LilyIPadTests+Coaches`
  changed only to find its panes through the helper).
- Phase 4 (2026-12-12), under `./scripts/ci.sh unit`, each suite a file of `lilyTests/Coaches/` unless a path
  is given. The rules and the wire: `OfferPackTests`, `OfferPackDraftTests`, `CoachOfferPackSummaryTests`,
  `SessionPackRulesTests`, `SessionPackLineTests`, `PackCodingTests`, `PackRoutesTests`,
  `PackRefusalCopyTests`, with `lilyTests/Errors/BackendErrorCodeTests.swift` for the seven codes. The
  writers: `PackWriterTests`, `PackWriterOutcomeTests`, `BookingWriterPackTests`,
  `BookingWriterPackCountTests` (`aSessionAskedFromAPackIsOneFewerLeftAtOnce`,
  `aCancelledSessionIsBackInThePack`, `aSessionTheListsReadWhileTheRequestWasOutIsNotCountedTwice`,
  `aChangeMadeElsewhereStillEarnsARead`, `theCoachsAnswersMoveTheClientsPack`). The store and its reads:
  `MyPacksStoreTests` (`eachSideLoadsOncePerTTLAndOnItsOwn`, `aQuietReadKeepsItsFailureForTheSidesNextReader`,
  `someoneWhoIsNoCoachHasNoPacksOnTheCoachsSide`, `theBookablePackIsTheOldestWithASessionLeft`,
  `theSessionsEndClearsBothSides`), `CoachingPaneReadsTests` (`aLookThatFailedOnBothListsIsToldOnce`,
  `thePacksKeptFailureIsToldOnceTheBookingsAnswer`), `MySessionsRefreshTests`, with
  `lilyTests/Changes/StoreLoaderQuietTests.swift` for the loader's quiet mode. The request and its id:
  `PackRequestViewModelTests`, `PackRequestRepeatTests`
  (`aRepeatOnANewSheetFindsTheStoredPackUnderTheIdTheDeviceKept`, `theIdOutlivesItsSheetAndGoesWithTheSession`,
  `aRepeatThatFindsTheEarlierRequestEndedAsksAnew`). The player's side: `CoachPagePacksTests`,
  `MyPacksViewModelTests`, `MyPacksStaleCardTests`, `CoachSchedulePackTests`, `CoachSchedulePackReadTests`.
  The coach's side: `CoachingPacksTests`, `CoachingToAnswerTests`, `CoachingPacksViewModelTests`,
  `CoachingPacksRefusalTests`, `CoachProfileEditorPackTests`, and the pack cases of `CoachPaneCountsTests` and
  `MyCoachStoreTests`. The mock world: `MockPackRulesTests`, `MockPackBackendRulesTests`,
  `MockPackSessionTests`, `MockOfferPacksTests`, `MockPackFixtureTests`. Through the composition root, in
  `lilyTests/App/`: `AppDependenciesPackTests`, `AppDependenciesPlayerPackTests`,
  `AppDependenciesCoachPackTests`, `AppDependenciesPackNoticeTests`. Where a notice leads:
  `lilyTests/Inbox/PackNoticeOpenerTests.swift`, `lilyTests/Push/PackPushTests.swift`,
  `lilyTests/Realtime/RealtimeCoachingRowRoutingTests.swift`. The doubles: `lilyTests/Support/PackDoubles.swift`,
  `PlayerPackDoubles.swift`, `CoachingPackDoubles.swift`, `PackNoticeDoubles.swift`, `PackSamples.swift`.
- Phase 4 as rendered (2026-12-12), `./scripts/ci.sh ui`, all against the mock world, each an extension of a
  class with a shard. The player's side: `LilyCoachesTests.testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks`
  (`lilyUITests/LilyCoachesTests+Packs.swift`),
  `LilyCoachBookingTests.testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo` and
  `testARequestForAPackIsWithdrawnAfterTheQuestion` (`LilyCoachBookingTests+Packs.swift`). The coach's side:
  `LilyCoachingTests.testTheCoachApprovesAPackRequestAndTheCountFollows`,
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion` and
  `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage` (`LilyCoachingTests+Packs.swift`). The conversation and
  the inbox: `LilyCoachBookingTests.testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions` and
  `testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions` (`LilyCoachBookingTests+PackCards.swift`),
  `LilyCoachingTests.testThePacksCardInAClientsConversationLandsOnTheCoachingPane` and
  `testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane` (`LilyCoachingTests+PackCards.swift`).
  Not walked by any UI test: the player's Close on a pack under "My packs" (its button is looked at, not
  tapped), a pack with nothing left, the approval sheet's line for a session taken from a pack, the switch
  "Pay for this one instead" flipped, a refused pack request, and the phase on a regular width.
- Phase 4 was not run after its review fixes (2026-12-12): `xcodebuild` lost the simulator service on the Mac
  the same evening, and the tree was only compiled for the three targets and linted; the unit and UI results
  are owed (`docs/notes/coaches.md`, "Round 2, phase 4", Verification; `docs/notes/build-test-and-simulator.md`,
  same date).
