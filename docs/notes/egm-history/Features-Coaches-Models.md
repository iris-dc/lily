The contract of `lily/Features/Coaches/Models` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
The present contract is `docs/egm/lily/Features/Coaches/Models/EGM.md`, with its parts beside it.

# Coaches: Models

Source: `lily/Features/Coaches/Models/`

## Overview

The pure value types of the Coaches feature (2026-12-06): the wire-shaped records Laurel sends (`Coach`, `CoachOffer`,
`CoachRating`, `WeeklyHours`, `HoursInterval`, `CoachSlot`, `CoachSlots`, `ScheduleDay`, `CoachSchedule`, `Booking`,
`CoachReview`), the tolerant kinds (`BookingStatus`, `BookingRole`, `ReviewTag`), the `Encodable` request bodies, the
inputs of the writes (`CoachDraft` with its on-device validation, `BookingRequest`, `ReviewDraft`), the two wire
scalars a coach's local calendar travels in (`ClockTime`, `CalendarDay`), the backend's slot rules as a value
(`SlotCalendar`) and the week a grid draws (`WeekSpan`, `WeekGrid`). Every type is `nonisolated` and `Sendable`
(since 2026-12-12, Phase 3, with one exception that is no value: `SessionHandOver`, a `@MainActor` class, in the
last paragraph below); the
records' fields that the backend moves are `private(set)` and change only through copy-returning functions, the
drafts expose plain `var`s for form bindings. Nothing here performs I/O or reads the clock: every rule that depends
on the time takes `now`, and every rule that depends on a zone takes the zone. Limits come from `AppConfig.Coaches`
(`lily/Config/AppConfig+Coaches.swift`), copy from `AppBranding.Coaches`. The wire contract is section 2 of the
coaches plan (`~/.claude/projects/<project>/groups-plan/coaches-plan.md`). Consumers:
[`../Implementations/EGM.md`](../Implementations/EGM.md), [`../State/EGM.md`](../State/EGM.md).

Slice Y2 (2026-12-06) added the values of the screens, none of which travels to the backend: the root's panes
(`CoachesSegment`), Find's filter (`CoachFilter`) with the form it is kept in between launches
(`PersistedCoachFilter`) and the span of its price slider (`CoachPriceScale`), what Find shows under its search
field (`CoachFindState`), three navigation values (`CoachDestination`, `CoachReviewsDestination`,
`CoachScheduleDestination`), what a coach's page offers for one of its two actions
(`CoachPageOffer`), and the wording of a card and a page (`CoachFacts.swift`: extensions of `CoachOffer` and
`Coach`, and `CoachWeekdays`). They are `nonisolated` and `Sendable` like the rest, and the filter's knobs are
`AppConfig.Coaches.Filter`. `CoachFacts.swift` words through `AppBranding.Coaches.Find`, `AppBranding.Events.free`,
`LilyTheme.DateStyles` and `AppLocale.locale`. Their consumers are [`../ViewModels/EGM.md`](../ViewModels/EGM.md)
and [`../Views/EGM.md`](../Views/EGM.md); `CoachesSegment` is also the type of `AppNavigation.coachesSegment`
([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).

Slice Y3 of the coaches plan (2026-12-07, booking and My sessions) added the values of the booking screens, none
of which travels to the backend either: the caller's bookings laid out for My sessions (`SessionsAgenda`, with
the extension of `Booking` that says whether a booking is over, how it stands and which name its coach shows
under), what the schedule page shows for an offer and a week (`CoachScheduleState`) and the wording of days,
times and spans of time on the booking screens (`SessionTimeFormat`). The same slice gave the root a second pane
(`CoachesSegment.mySessions`), added a navigation value (`SessionReviewDestination`, removed 2026-12-07 with
slice Y5: the review of a session is a sheet, not a pushed page), a question a grid
answers about one start (`WeekGrid.isFree(_:)`), an identity for a request so it can be a sheet's item
(`BookingRequest: Identifiable`) and an offer's terms on one line (`CoachOffer.termsText`, worded through
`AppBranding.Groups.caption`). `SessionsAgenda.swift` words through `AppBranding.Coaches.Sessions`, the status
names and `Tombstone`; `SessionTimeFormat` words through Foundation's date styles alone and reads no catalog
key.

Slice Y4 of the coaches plan (2026-12-07, the coach's side) added the values of becoming a coach and of the
coach's own screens. `CoachDraft` now keeps its place as every create draft keeps one (`PlacePickingDraft`,
[`../../Events/Models/EGM.md`](../../Events/Models/EGM.md)): a typed name counts only once the spot was chosen,
from a suggestion or on the map, an optional detail line stands under the address, and the name the wire and the
stored coach carry is `composedLocationName` (superseded 2026-12-13, the corrections round, last paragraph of
this overview: the draft keeps an area, a `CoachAreaDraft`, which is what conforms to `PlacePickingDraft` now,
and beside it a venue's name of its own; there is no detail line and no `composedLocationName` on a coach's
draft). `CoachDraft+Editing.swift` holds the edits the wizard and the
editors share (a tap on a sport, an offer saved or deleted, a weekly rule saved or deleted, the rules kept as the
fewest that say the same hours); `CoachOfferDraft` and `HoursRuleDraft` are one offer and one rule as their
editor pages fill them, each with its own issues; `CoachWizardStep` is the become-a-coach flow's path element and
its chrome copy (a `WizardStep`, [`../../Create/Interfaces/EGM.md`](../../Create/Interfaces/EGM.md));
`CoachingAgenda` lays the coach's bookings out for the Coaching pane, with an extension of `Booking` that words
the booker and what was asked for; `CoachHoursFormat.swift` extends `SessionTimeFormat` with the wording of a
rule's hours and weekdays and of how long ago something happened; and a length is worded for any number of
minutes as an offer's is (`CoachOffer.lengthText(minutes:)`), which the editor's slider reads. The same slice gave the root its
third pane (`CoachesSegment.coaching`, a coach's alone) and replaced `BecomeCoachDestination` (becoming a coach
is no pushed page any more, [`../Views/EGM.md`](../Views/EGM.md)) with the values of the coach's own pages
(`CoachingDestination`, `CoachOfferRoute`, `CoachRuleRoute`). Of all this only the draft
travels, as `SaveCoachPayload`. An offer's price is read and judged by `Price` (`parseAmount`, `inputText`,
`isAcceptable(amount:)`, whose limits are `AppConfig.Events.Creation`'s); the rule a new coach is offered first
is `AppConfig.Coaches.firstRuleDays` and `firstRuleHours`; the copy is `AppBranding.Coaches.Become`, `Hours` and
`Dashboard` (`lily/Config/AppBranding+Coaching.swift`).

Slice Y5 of the coaches plan (2026-12-07, reviews and notifications) made a request carry the offer's terms as
the person saw them: a `BookingRequest` is built from a `CoachOffer` and keeps its length and its price beside
its id, `BookingRequestPayload` sends both, and two questions say whether an offer is still what was agreed to
(`BookingRequest.agrees(with:)`, `CoachOffer.hasSameTerms(as:)`). The backend refuses a request for an offer the
coach has changed since (`OFFER_CHANGED`, `AppError.offerChanged`,
[`../../../Core/Errors/EGM.md`](../../../Core/Errors/EGM.md)). The same slice removed
`SessionReviewDestination`: "Rate" opens the review sheet over a `ReviewDraft`
([`../Views/EGM.md`](../Views/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so no navigation value
names the review any more.

The review-fix pass (2026-12-07, slice Y6a) changed rules of the values that were here and added none that
travels. Both week grids draw their rows by one rule, the hours that hold something and one marked gap for the
hours between them (`WeekGrid.Line`, `WeekGrid.lines(within:)`, `WeekGrid.stepMinutes`); the coach's own grid
adds the rows a tap can open (`WeekGrid.EditorRows`, whose knobs are `AppConfig.Coaches.scheduleEditorRows` and
`scheduleEditorMargin`; the `covering:` argument is gone) and the booking grid leaves out the starts past the
booking horizon (`WeekGrid.init(slots:span:horizon:)`). My sessions has a fourth list, the declined and
cancelled sessions whose time has not come (`SessionsAgenda.calledOff`). A cancel stamps no answer
(`Booking.cancelling(by:)`) and a read never offers a review of a coach whose account is gone
(`Booking.read(by:now:sessionsTogether:)`), both as the backend does. The price slider's scale takes the cap in
force and exists for a list at one price (`CoachPriceScale.init?(coaches:currencyCode:cap:)`), and a free offer
beside priced ones is named beside them on the price line (`Coach.priceLine`).

Slice Y7 (2026-12-08, a coach is listed under a real name) put the name on the draft and gave a save of the
coach an outcome. `CoachDraft.displayName` is the name the coach is listed under: the account's display name,
which the editor fills from the profile and writes through the profile's rename
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); it never travels with the coach. `CoachDraft.nameIssues`
judges it by the profile's own limits (`DisplayNameDraft` in `lily/Features/Profile/Models/DisplayNameDraft.swift`,
`AppConfig.DisplayName` in `lily/Config/AppConfig+Profile.swift`) and by the backend's rule for a coach, as
three new cases of `CoachDraft.Issue` that `CoachWizardStep.owning(_:)` gives the about page; `issues` stays
the coach route's own. `CoachSaveOutcome`, in a file of its own, is how a save of the caller's coach ended, for
the screens that lead on from it ([`../Interfaces/EGM.md`](../Interfaces/EGM.md),
[`../State/EGM.md`](../State/EGM.md)), and `Coach.saving(_:at:named:)` lets the mock store a coach under the
account's name ([`../Implementations/EGM.md`](../Implementations/EGM.md)). The name's copy is
`AppBranding.Coaches.Become.message(for:)` (`lily/Config/AppBranding+Coaching.swift`), which words the three
cases as the profile's own editor does.

The corrections of 2026-12-10 (a filter that narrows says so) gave Find's filter a count and its words, neither
of which travels: `CoachFilter.activeCount`, what the filter button counts, and `CoachFilterLine`, the filter
in words for the line on the screen. The line words through `AppBranding.Coaches.Filter`, the shared
`AppBranding.Events.listSeparator` and `captionSeparator`, and Core's `RatingNumber`
([`../../../Core/Localization/EGM.md`](../../../Core/Localization/EGM.md)).

Phase 1 of the coaches' second round (2026-12-11, lily only; the plan is
`~/.claude/projects/<project>/groups-plan/coaches-contact-plan.md`) added the values of the ways into
coaching, of a longer become-a-coach flow, of a session's own page and of the reworked panes, none of which
travels. The doors: how Find offers the way in (`CoachDoorPlacement`), the profile's row and the rule that picks
it (`CoachProfileRow`, `CoachProfileStore.profileRow`), and what the tab presents over itself (`CoachesSheet`,
moved here from `lily/Features/Coaches/Views/CoachesView.swift`). The flow: `CoachWizardStep` walks seven steps
instead of five, from a page that asks nothing (`intro`, whose four statements are `CoachIntroStatement`) to a
last look (`preview`, drawn from `CoachDraft.preview(at:)`), and has an end (`done`) that is left one of two
ways (`CoachWizardExit`). A session's page: its navigation value (`SessionDestination`), the other person of a
booking (`SessionCounterpart`), what the page offers (`SessionAction`, `SessionCancel`, `SessionConfirmation`,
with the extension of `Booking` that judges them), "Where it stands" (`SessionStep`, `SessionTimeline`) and the
session as a calendar event (`Booking.calendarDraft(for:)`, over Core's `CalendarDraft`,
`lily/Core/System/Models/CalendarDraft.swift`). The panes: the next confirmed session (`SessionsAgenda.next`), a
pane's title with what waits on it (`CoachesSegment.title(waiting:)`), and a Coaching pane laid out by one
calendar, with today as a line of hours and the week in one line (`CoachingAgenda.today`, `CoachingTodayRow`,
`CoachingAgenda.newClientsThisWeek`, `CoachingWeekLine`); `CoachingAgenda.hasSessions` is gone (removed
2026-12-11). The copy is `AppBranding.Coaches.Door`, `Become`, `SessionPage`, `Dashboard` and `segmentTitle`
(`lily/Config/AppBranding+CoachDoors.swift`, `AppBranding+Session.swift`, `AppBranding+CoachingToday.swift`);
the knobs are `AppConfig.Coaches.draftPreviewID` (`lily/Config/AppConfig+CoachDoors.swift`) and `reminderLead`
(`lily/Config/AppConfig+Session.swift`). Their consumers are [`../State/EGM.md`](../State/EGM.md) (the door),
[`../ViewModels/EGM.md`](../ViewModels/EGM.md) and [`../Views/EGM.md`](../Views/EGM.md).

Phase 2 of the same round (2026-12-11, Phase 2; the wire is the plan's "Phase 2 contract") added the values of
an approval's invitation, of the place where exactly the two meet, of a coach's page as a link and of a first
message after a request. The meeting point is one optional line: on a coach (`Coach.meetingPoint`), on a
booking as its coach had it at the request (`Booking.meetingPoint`), in the draft with an issue of its own
(`CoachDraft.meetingPoint`, `meetingPointIssues`, `Issue.meetingPointTooLong`, which
`CoachWizardStep.owning(_:)` gives the place page) and in `SaveCoachPayload`. The invitation:
`ApproveInvitation` is the text a coach sends with an approval as the sheet's field holds it, with the rule of
what "Save as my usual text" keeps; the usual text as it is stored is `Coach.invitationText`, on the caller's
own coach alone, which `Coach.settingInvitationText(_:)` moves and a save never does; the two bodies are
`ApproveBookingPayload` and `CoachInvitationPayload` (`CoachInvitationPayloads.swift`). `CoachShareLink` is the
link to a coach's page, read and spelled over Core's `AssociatedLink`
([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)), which the group chat's invite link
shares ([`../../GroupChats/Models/EGM.md`](../../GroupChats/Models/EGM.md)). `HelloLine` is a ready line of
"Say hello" on the page a request's sheet turns into, with `String.calledName` beside it. Of these the meeting
point and the two bodies travel; the link is spelled and read on the device, and a ready line goes out as the
text of an ordinary chat message. The limits are `AppConfig.Coaches.meetingPointLimit` and `invitationLimit`
and the link's shape is `AppConfig.CoachLinks`, all three in `lily/Config/AppConfig+CoachContact.swift`, over
`AppConfig.AssociatedLinks` (`lily/Config/AppConfig+AssociatedLinks.swift`); the copy is
`AppBranding.Coaches.ApproveInvite` (`lily/Config/AppBranding+ApproveInvite.swift`), `RequestSent`
(`lily/Config/AppBranding+RequestSent.swift`) and `MeetingPoint` (`lily/Config/AppBranding+CoachContact.swift`).
Their consumers are [`../ViewModels/EGM.md`](../ViewModels/EGM.md) (`ApproveInviteViewModel`,
`RequestSentModel`, `CoachShareViewModel`, the editor and the flow), [`../Views/EGM.md`](../Views/EGM.md),
[`../Services/EGM.md`](../Services/EGM.md) (`CoachLinkRouter`), [`../State/EGM.md`](../State/EGM.md) (the
usual text's write) and [`../Implementations/EGM.md`](../Implementations/EGM.md) (the two bodies, the mock).

Phase 3 of the same round (2026-12-12, Phase 3; the wire is the plan's "Phase 3 contract", 3.1 to 3.4) added
the values of a session's new time and of the coach's notes. On the wire: a booking carries at most one
`proposal` (`BookingProposal`: the start and end one side proposed, who proposed, and the backend's id that tells
one proposal from the next) and the `notes` its coach wrote after the session (`BookingNotes`), both optional
both ways, and three bodies (`ProposeTimePayload`, `ProposalAnswerPayload`, `SessionNotesPayload`). A booking's
time is no longer fixed at the request: `startsAt` and `endsAt` move when a proposed time is accepted. The
rules, each judged at a `now` as the backend judges a write, are an extension of `Booking` in
`BookingProposal.swift`: whether a proposal still stands (`standingProposal(now:)`), who may propose, who must
answer, who may withdraw, and who may write notes (`canPropose`, `mustAnswerProposal`, `canWithdrawProposal`,
`canWriteNotes`), and which half hours a booking keeps from other people. The slot rules gained what a move
asks beside what a fresh request asks (`SlotCalendar.isOpen`, `isUnheld`), the coach's own grid a cell for a
half hour a proposed time holds (`WeekGrid.Cell.proposed`), and `WeekSpan` what a page of starts asks of the
week it shows (`WeekSpan+Booking.swift`). None of the rest travels. A session's page: the action "New time"
(`SessionAction.newTime`), two more questions before a write (`SessionConfirmation.declineProposal`,
`withdrawProposal`), the proposal as one side reads it (`ProposedTime`), the page where another start is
picked as a navigation value with the way back to the session's page (`NewTimeDestination`, `SessionHandOver`),
the notes as their sheet fills them (`SessionNotesDraft`), and what the page shows of the notes and which copy
of the booking it draws behind a save or a removal (`SessionNotesContent`, `SessionNotesWrite`). The panes: what
the caller must answer on My sessions (`SessionsAgenda.toAnswer`), and on the Coaching pane the new times
clients proposed and the sessions that are over (`CoachingAgenda.proposals`, `recent`, `CoachingRecentRow`),
with the one wording both lists share for a proposal that stands (`ListedProposal`) and a row of today that
carries it and the mark of its notes (`CoachingTodayRow`). `SessionHandOver` is the one type in the directory
that is not a `nonisolated` value: a `@MainActor final class` over a closure, which the navigation value
carries and leaves out of its equality, so that value stays `Hashable` and `Sendable`. The limits are
`AppConfig.Coaches.notesSummaryLimit` and `notesHomeworkLimit` (`lily/Config/AppConfig+SessionChanges.swift`);
the copy is `AppBranding.Coaches.NewTime` (`lily/Config/AppBranding+NewTime.swift`), `SessionProposals`
(`lily/Config/AppBranding+SessionProposals.swift`) and `Notes` (`lily/Config/AppBranding+SessionNotes.swift`).
Their consumers are [`../ViewModels/EGM.md`](../ViewModels/EGM.md) (`SessionPageViewModel`, `NewTimeViewModel`,
`SessionNotesViewModel`, the two panes and their counts), [`../Views/EGM.md`](../Views/EGM.md),
[`../Interfaces/EGM.md`](../Interfaces/EGM.md) (the writes that take and answer these values) and
[`../Implementations/EGM.md`](../Implementations/EGM.md) (the bodies, the booking writer, the mock).

Since 2026-12-12 (Phase 4, session packs: the owner's "session packets, like 5, 10 sessions with possible
discount"; the wire is the "Phase 4 contract" of `coaches-contact-plan.md`, 4.1 to 4.4) the directory holds the
values of a pack, thirteen files more. On the wire everything is optional: an offer without `packs` lists none,
a booking without `packId` was asked for by itself. Money stays outside the app: a pack is an agreement and a
count, never a payment. On an offer: `OfferPack` (`sessions`, `price`: the whole pack's price in the offer's
currency), `CoachOffer.packs` with what the backend accepts of them and what a pack saves
(`OfferPack.swift`, `CoachOffer+SavingText.swift`), and the editor's side, `OfferPackDraft` with
`CoachOfferDraft.packs`, its issues and the stored shape (`OfferPackDraft.swift`), and the one line the coach's
own screens say a pack in (`CoachOfferPackSummary`, `CoachOfferPackNote`). The pack itself: `SessionPack`, the
backend's `Pack` decoded directly, with `PackOffer` (the offer as it stood at the request), `PackStatus` (a
`WireNamedKind`: `pending`, `active`, `declined`, `cancelled`, `closed`, or a name kept as it came), the rules
of who may write what, and the share a meter fills (`SessionPack+Left.swift`); `PackRequest`, one request as
its sheet fills it, under a `clientPackId` chosen once, with its body `PackRequestPayload`. A session from a
pack: `BookingRequest.packID`, `BookingRequestPayload.packId`, `Booking.packId` and `packSessions`. The lists:
`MyPackListing` (one pack as "My packs" lists it for the person who asked) with `PackQuestion` (what is asked
before a close or a withdrawal), `CoachingPacks` and `CoachingPackRow` (the packs asked of the coach as the
Coaching pane lays them out) and `CoachingToAnswer` (what stands under "To answer" from the bookings and the
packs together). The wording a player reads (`PackFacts.swift`: a pack's row on a coach's page, the request's
line, "From your pack of 5" in a session's price's place), one rule for where a notice lands
(`BookingRole.noticePane(callerIsCoach:)`), whether a coach takes bookings and packs at all
(`Coach.takesBookings`), and the offer a schedule page opens on (`CoachScheduleDestination.offerID`). The
limits are `AppConfig.Coaches.packsPerOffer` (3), `packSessionsRange` (2...20), `suggestedPackSessions` (5, 10,
20), `percentScale` and `maxPackRequestsPerDay` (5), all in `lily/Config/AppConfig+Packs.swift`; the copy is
`AppBranding.Coaches.CoachPacks` (`lily/Config/AppBranding+CoachPacks.swift`) and `PlayerPacks`
(`lily/Config/AppBranding+PlayerPacks.swift`) ([`../../../Config/EGM.md`](../../../Config/EGM.md)). All of it is
`nonisolated` values, without I/O. Their consumers are [`../State/EGM.md`](../State/EGM.md) (`MyPacksStore`),
[`../Interfaces/EGM.md`](../Interfaces/EGM.md) (the packs boundary and the writes),
[`../Implementations/EGM.md`](../Implementations/EGM.md) (the remote repository, the writers, the mock),
[`../ViewModels/EGM.md`](../ViewModels/EGM.md) and [`../Views/EGM.md`](../Views/EGM.md).

Since 2026-12-13 (the corrections round, the owner's thirteen points after trying the coaches round on a phone;
`docs/notes/coaches.md`, same date) the directory holds eleven files more, and a paragraph above that the round
supersedes carries a marker. One change is on the wire: a coach's place is an area, which every coach has and
is found by, and a venue, which a coach may leave out (the owner: "Place should be optional for coach"; decided:
the area needed, the venue optional). `Coach.locationName`, `Booking.locationName` and
`SaveCoachPayload.locationName` are optional and left out for none, never `null`; `Coach+Venue.swift` and
`Booking+Venue.swift` read the venue off the flat place, and `Coach.place` and `Booking.place` are gone. The
draft keeps the two apart: `CoachAreaDraft` is the area as the place picker fills it, `CoachDraft` holds it
beside a venue's name and judges the place in three parts, and `CoachDraft+Spot.swift` is the one rule of the
spot a save stores; `NamedArea` is a spot with what the device calls its surroundings. Everything else is a
value of the screens and never travels: the weeks a page of starts has read and what it reads next
(`KeptWeeks`, `StartsRead`), with the pages and the two-week query on `WeekSpan`; how tall the request's sheet
stands (`RequestSheetHeight`); how a booking or a pack stands as its mark says it (`SessionStanding`); the
question before a booking is called off, a request's withdrawal now among them (`SessionCancelQuestion`,
`SessionConfirmation.cancelRequest`); the sections of My sessions that fold (`FoldedSessions`) and which cards
stand where on the two panes (`cards` on `SessionsAgenda`, `CoachingAgenda` and `CoachingToAnswer`); what the
share in a coach page's bar does (`CoachPageShare`); and whether Find's filter form is up (`FindFilterForm`).
All of it is `nonisolated` values, without I/O. The knobs are `AppConfig.Coaches.areaDecimals` and
`areaDistanceStepMeters` (`lily/Config/AppConfig+CoachArea.swift`), `foldedSessionsBatch`
(`lily/Config/AppConfig+SessionCards.swift`) and `AppConfig.AssociatedLinks.acceptedHosts`
(`lily/Config/AppConfig+AssociatedLinks.swift`); the copy is `AppBranding.Coaches.Place`
(`lily/Config/AppBranding+CoachContact.swift`) and `AppBranding.Coaches.Sessions`
(`lily/Config/AppBranding+SessionCards.swift`).
The round's last wave (2026-12-15, after the second-look reviews; `docs/notes/coaches.md`, same date) added
three small rules, all values without I/O: whether a booking still stands as it stood when a question about
it was raised (`Booking.standsAs(_:)`, beside `SessionCancelQuestion`),
(since 2026-12-18, the fixes before the merge, `standsAs(_:about:)`, the rule of every word on a booking: the
paragraph of that date below)
so a yes to "Cancel this request?"
never calls off the session a coach confirmed behind the question; whose words a draft's meeting point is
(`CoachDraft.storedMeetingPoint`, `meetingPointIsTyped`), so a tapped venue that replaces the venue takes the
replaced one's meeting point with it; and a third argument to `RequestSheetHeight.dragged`, `held`, so
"Request sent" never comes to rest at half while its close is held.

The improvements round (2026-12-16; `docs/notes/coaches.md`, same date) added one file of two values without
I/O, `SentRequest.swift`: `SentRequest`, a request that went through, by what now waits for the coach on My
sessions (the session's booking, or the pack), which a landing made for a request carries; and
`SessionsLandingSection`, the section of My sessions such a landing brings to the top of the page. No other
model changed; `RequestSheetHeight` is as it was, read now with the sheet host's `isHeld`
([`../State/EGM.md`](../State/EGM.md)).

The fixes before the merge (2026-12-18, what the review of everything `main` lacked found; `docs/notes/coaches.md`,
same date) added two files, 84 in all, and changed four; all of it is `nonisolated` values without I/O.
`BookingStanding.swift` holds what the rule for a word on a booking is told in (`BookingWordGating`,
[`../Interfaces/EGM.md`](../Interfaces/EGM.md)): `BookingCopy`, a screen's copy of a booking with the stay of the app
it was read in; `BookingStanding`, how that copy stands for a word the caller gave on it; and `BookingsRead` and
`BookingStamps`, by which a list knows the stay each of its copies is from. With them `Booking.standsAs` takes what
the word is about (`BookingWord`: the booking itself, or the new time proposed for it), and a `SessionConfirmation`
says which its yes is about (`word`). `WrittenName.swift` is a first name as someone writes it by hand in a line,
whole or with the ending a language gives a name it speaks to; `ApproveInvitation` finds the line written for the
person by it (`name`, beside `when`), where a substring of its `particulars` took "Tim" in "on time" for the name.
`BookingRequest` has an `id` of its own, which stays when the request goes out under another `clientBookingId`
(`askedAnew()`). And "Where it stands" says whose answer a request waits for (`SessionStep.Kind.awaitingBooker`) and
names nobody on a confirmed step. The knobs are `AppConfig.Coaches.nameStemsWholeUpTo` and `nameEndingLimit`
(`lily/Config/AppConfig+CoachInvitation.swift`); the copy is `AppBranding.Coaches.SessionPage.awaitingClient(_:)`
(`lily/Config/AppBranding+Session.swift`), a role key of its own.

Photos (2026-12-22; `docs/notes/photos.md`) added four files, 88 in all, and changed three; all of it is values
without I/O. `CoachPhoto.swift` is one of a coach's photos as the backend names it, with the two bodies of its
writes; `PendingCoachPhoto.swift` a picture on its way to the coach's photos, as its tile draws it; `PhotoLift.swift`
a photo while a finger carries its tile over the others; and `CoachRating.swift` is the rating, moved out of
`Coach.swift` unchanged. A `Coach` carries the account's photo for its circle (`avatar`) and up to ten photos in
the order the coach set, the first being the cover (`photos`). The coach's own pages have one more destination
(`CoachingDestination.photos`) with the two pages it pushes to take a picture (`CoachPhotoStep`), and the
become-a-coach flow one more step, on the walk only where the backend takes photos (`CoachWizardStep.photos`,
with `photoLibrary` and `photoCamera` pushed over it).

## Interface

- `[lily/Features/Coaches/Models/ClockTime.swift:ClockTime]`: `Hashable, Comparable, Codable, Sendable`. `minutes`
  since midnight (`0...1440`); `init(minutes:)`, `init(hour:minute:)`, `init(_:calendar:)`, `init?(wireText:)`;
  `hour`, `minute`, `wireText`; `adding(minutes:)`, `isOn(step:)`; `midnight`, `endOfDay`, `minutesPerHour`,
  `minutesPerDay`. Travels as one `"HH:mm"` string.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay]`: `Hashable, Comparable, Codable, Sendable`. `year`,
  `month`, `day`; `init(year:month:day:)`, `init(_:in:)` (the day an instant falls on in a zone), `init?(wireText:)`;
  `wireText`, `weekday` (ISO, Monday 1); `start(in:)`, `instant(at:in:) -> Date?`, `moment(of:in:) -> Date`,
  `adding(days:)`, `days(until:)`.
  Travels as one `"yyyy-MM-dd"` string. `rangeItems(days:)` (`CalendarDay+QueryItems.swift`) are the `from` and
  `days` query items of the slots and schedule routes.
- `[lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval]`: `{from, to}` with `isValid`, `contains(_:)`;
  on `[HoursInterval]`: `merged`, `isOpen(at:)`, `toggling(_:step:)`.
  `[lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours]`: `{days, from, to}` with `interval`, `isValid`; on
  `[WeeklyHours]`: `hours(onWeekday:)`, `availableDays`.
- `[lily/Features/Coaches/Models/Coach.swift:Coach]`: `Identifiable, Hashable, Codable, Sendable`. `id` (the coach's
  user id), `displayName`, `deleted: Bool?`, `headline`, `about`, `types: [EventType]`, `locationName`, `latitude`,
  `longitude`, since 2026-12-11 (Phase 2) `meetingPoint: String?`, `timeZone` (IANA), `offers`, `rating`,
  `sessionCount`, `listed`, `availableDays`, `nextFreeAt?`, `weeklyHours?` (the caller's own coach only), since
  2026-12-11 (Phase 2) `invitationText: String?` (the caller's own coach only, `private(set)`), `createdAt`. A
  memberwise `init` taking `place: EventLocation` and, since Phase 2, `meetingPoint: String? = nil` and
  `invitationText: String? = nil` (since 2026-12-13, the corrections round: `locationName` is `String?`, the
  venue's name, absent for a coach without one; the `init` takes `venueName: String? = nil, coordinate:
  Coordinate` in the place of `place:`; the computed `place` is gone, and what is read of the place is in
  `Coach+Venue.swift`, at the end of this section).
  Computed `isDeleted`, `coordinate`, `place` (gone 2026-12-13), `zone`, `isNew`, `cheapestOffer`, `shortestOffer`; `offer(id:)`,
  `distance(from:)`, `isCoached(by:)`; copy-returning `read(nextFreeAt:includingHours:)`, `replacingUser(_:with:)`,
  `rated(_:)`, `countingSessions(_:)`, since 2026-12-11 (Phase 2) `settingInvitationText(_ text: String?) ->
  Coach`, and `saving(_ draft: CoachDraft, at coordinate: Coordinate, named name:
  String? = nil)` (the mock's transitions; it was `saving(_:at:)` until 2026-12-08, slice Y7)
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`,
  `lily/Features/Coaches/Models/Coach.swift:Coach.meetingPoint`,
  `lily/Features/Coaches/Models/Coach.swift:Coach.invitationText`,
  `lily/Features/Coaches/Models/Coach.swift:Coach.settingInvitationText(_:)`].
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer]`: `id` (a lower-case UUID the coach's device chose),
  `name`, `minutes`, `price: Price?`; `isFree`, `priceAmount`, `hasValidLength`, `static newID()` and, since
  2026-12-07 (slice Y5), `hasSameTerms(as other: CoachOffer) -> Bool`
  [`lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasSameTerms(as:)`].
  `[lily/Features/Coaches/Models/CoachRating.swift:CoachRating]` (in `Coach.swift` until 2026-12-22, moved
  unchanged to a file of its own when the coach's file reached its length limit): `count`, `average: Double?`,
  `distribution: [Int]`;
  `init(distribution:)`, `hasReviews`, `adding(stars:)`, `share(of:)`, `static none`.
- `[lily/Features/Coaches/Models/CoachSlots.swift:CoachSlots]`: `timeZone`, `stepMinutes`, `from`, `days`,
  `slots: [CoachSlot]` (`startsAt`, `free`), `firstFree`.
  `[lily/Features/Coaches/Models/CoachSlots.swift:CoachSchedule]`: `timeZone`, `stepMinutes`, `days: [ScheduleDay]`
  (`date`, `hours`, `overridden`), `bookings`; `zone`, `day(_:)`.
- `[lily/Features/Coaches/Models/Booking.swift:Booking]`: `id` (the client-chosen `clientBookingId`), `coachId`,
  `coachName`, `coachDeleted?`, `bookerId`, `bookerName`, `bookerDeleted?`, `offer` (a snapshot), `startsAt`,
  `endsAt`, `status`, `cancelledBy?`, `note?`, `types`, `locationName` (`String?` since 2026-12-13, the
  corrections round: the coach's venue as it was at the request, absent when the coach had none), `latitude`,
  `longitude`, since 2026-12-11
  (Phase 2) `meetingPoint: String?` (a `let`), `timeZone`,
  `createdAt`, `answeredAt?`, `reviewed`, `canReview`, `sessionsTogether?`. `init` from a coach's snapshot (a pending
  request). Computed `coordinate`, `place` (gone 2026-12-13: `venue` and the rest of `Booking+Venue.swift`, at
  the end of this section), `zone`, `isCoachDeleted`, `isBookerDeleted`, `isNewClient`;
  `role(of:)`, `hasStarted(now:)`, `hasEnded(now:)`, `status(now:)`, `canCancel(now:)`, `canAnswer(now:)`,
  `holdsTime(now:)`; copy-returning `approving(at:)`, `declining(at:)`, `cancelling(by role: BookingRole)` (since
  2026-12-07, slice Y6a; it was `cancelling(by:at:)`), `markingReviewed()`,
  `read(by:now:sessionsTogether:)`, `replacingUser(_:with:)`
  [`lily/Features/Coaches/Models/Booking.swift:Booking.cancelling(by:)`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.meetingPoint`]. Since 2026-12-12 (Phase 3): two more
  optional fields, `proposal: BookingProposal?` and `notes: BookingNotes?`, both `private(set) var`;
  `startsAt` and `endsAt` are `private(set) var` (they were `let`s: an accepted proposal moves them); and five
  more copy-returning functions, `proposing(_ proposal: BookingProposal)`, `acceptingProposal(at date: Date)`,
  `droppingProposal()`, `writingNotes(_ draft: SessionNotesDraft, at date: Date)` and `removingNotes()`
  [`lily/Features/Coaches/Models/Booking.swift:Booking.proposal`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.notes`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.proposing(_:)`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.acceptingProposal(at:)`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.droppingProposal()`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.writingNotes(_:at:)`,
  `lily/Features/Coaches/Models/Booking.swift:Booking.removingNotes()`].
- `[lily/Features/Coaches/Models/BookingProposal.swift:BookingProposal]` (2026-12-12, Phase 3): `Hashable,
  Codable, Sendable`. `let id: String`, `let startsAt: Date`, `let endsAt: Date`, `let by: BookingRole`, `let
  createdAt: Date`; the memberwise `init`. Same file: `BookingNotes`, `Hashable, Codable, Sendable`, with `let
  summary: String`, `let homework: String?`, `let writtenAt: Date`, `let updatedAt: Date?` and
  `init(summary: String, homework: String? = nil, writtenAt: Date, updatedAt: Date? = nil)`; and a
  `nonisolated extension Booking`: `standingProposal(now: Date) -> BookingProposal?`, `canPropose(as role:
  BookingRole, now: Date) -> Bool`, `mustAnswerProposal(as role: BookingRole, now: Date) -> Bool`,
  `canWithdrawProposal(as role: BookingRole, now: Date) -> Bool`, `canWriteNotes(as role: BookingRole, now:
  Date) -> Bool`, `heldHalfHours(now: Date) -> [Date]`, `proposedHalfHours(now: Date) -> [Date]` and
  `holdsTime(in range: Range<Date>, now: Date) -> Bool`
  [`lily/Features/Coaches/Models/BookingProposal.swift:BookingNotes`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.standingProposal(now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canPropose(as:now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.mustAnswerProposal(as:now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWithdrawProposal(as:now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWriteNotes(as:now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.heldHalfHours(now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.proposedHalfHours(now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.holdsTime(in:now:)`].
- `[lily/Features/Coaches/Models/Booking.swift:BookingStatus]`: `WireNamedKind` `pending | approved | declined |
  cancelled | expired | unknown(String)` with `known`, `displayName`.
  `[lily/Features/Coaches/Models/Booking.swift:BookingRole]`: `WireNamedKind` `booker | coach | unknown(String)`
  with `known`, the `role` query of the bookings list, the wire's `cancelledBy` and the side a booking notice is
  addressed to.
- `[lily/Features/Coaches/Models/CoachReview.swift:CoachReview]`: `id`, `coachId`, `authorId`, `authorName`,
  `authorDeleted?`, `stars`, `tags`, `text?`, `offerName`, `createdAt`; `isAuthorDeleted`, `shownTags`,
  `replacingAuthor(_:with:)`. `[lily/Features/Coaches/Models/CoachReview.swift:ReviewTag]`: `WireNamedKind`
  `clearExplanations | punctual | greatDrills | goodValue | friendly | motivating | unknown(String)` (wire names
  `clear_explanations`, `punctual`, `great_drills`, `good_value`, `friendly`, `motivating`) with `known`,
  `displayName`.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft]`: `Hashable, Sendable` and, since 2026-12-07
  (slice Y4), `PlacePickingDraft`. Since 2026-12-08 (slice Y7) `displayName`, then `headline`, `about`, `types`,
  `locationName`, `locationDetail`, `coordinate?`, `spotPickedOnMap`, `suggestedName?`, since 2026-12-11
  (Phase 2) `meetingPoint` (a `String`, empty by default), `timeZone`, `offers`,
  `weeklyHours`, `listed`, every one a `var`; `init(timeZone:)`, `init(coach:)`; `issues: [Issue]` (the coach
  route's seventeen cases since 2026-12-11 (Phase 2), which added `meetingPointTooLong`; sixteen until then)
  and, since slice Y7, `nameIssues: [Issue]` (the name's three: `nameMissing |
  nameIsPlaceholder | nameTooLong`), so `Issue` is `CaseIterable` over twenty cases (sixteen until slice Y7,
  nineteen until Phase 2);
  `matches(_:)`, `trimmedDisplayName` (slice Y7), `trimmedHeadline`, `trimmedLocationName`, `trimmedOffers` and,
  since 2026-12-11 (Phase 2), `trimmedMeetingPoint: String?`, `meetingPointIssues: [Issue]` and `placeIssues:
  [Issue]` (`private` until then)
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.displayName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedDisplayName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.meetingPoint`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedMeetingPoint`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.meetingPointIssues`]. From `PlacePickingDraft`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`): `placeChosen`, `placeSuggestionQuery`,
  `composedLocationName`, `locationDetailReserve`, `apply(_ suggestion: PlaceSuggestion)`, `pickSpot(_ spot:
  Coordinate?)` and, the draft being `Equatable`, `isUserEdit(since:)`. Since 2026-12-13 (the corrections
  round) the draft is `Hashable, Sendable` alone and no `PlacePickingDraft`: `locationName`, `locationDetail`,
  `spotPickedOnMap`, `suggestedName`, `trimmedLocationName`, `composedLocationName`, `placeIssues` and
  `Issue.placeNameMissing` are gone; in their place `var area: CoachAreaDraft` (which is the
  `PlacePickingDraft`), `var venueName: String`, `var storedVenueName: String?`, `var suggestedVenueName:
  String?`, the computed `coordinate: Coordinate?` (the area's spot, read-only), `trimmedVenueName: String?`,
  `areaIssues`, `venueSpotIssues`, `venueIssues` (each `[Issue]`) and `Issue.venueSpotNotSet`; `Issue` is still
  twenty cases, the route's seventeen with it
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.area`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedVenueName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.areaIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueSpotIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueIssues`].
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.toggle(_:)]` (2026-12-07, slice Y4): a
  `nonisolated extension CoachDraft`. `canAddSport`, `canAddOffer`, `canAddRule`, `canRemoveOffer`; `mutating
  toggle(_ sport: EventType)`, `mutating put(_ offer: CoachOffer)`, `mutating removeOffer(id: String)`, `mutating
  put(_ rule: WeeklyHours, at index: Int?)`, `mutating removeRule(at index: Int)`; `hasSameContent(as other:
  CoachDraft) -> Bool`; since 2026-12-13 (the corrections round) also `venueNameIsTyped: Bool`, `mutating
  pickArea(_ suggestion: PlaceSuggestion)` and `isUserEdit(since pristine: CoachDraft) -> Bool` (since
  2026-12-15 also `meetingPointIsTyped: Bool`, and on the draft itself `storedMeetingPoint: String?`: the
  item of that date at the end of this section)
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.pickArea(_:)`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.venueNameIsTyped`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.isUserEdit(since:)`]. Same file: on
  `[CoachOffer]`, `hasRoom: Bool`; on `[WeeklyHours]`, `hasRoom: Bool` and
  `normalized: [WeeklyHours]`
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:hasRoom`].
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft]` (2026-12-07, slice Y4): `Hashable,
  Sendable`. `let id: String`, `var name`, `var minutes` (a new one starts at
  `AppConfig.Coaches.defaultOfferMinutes`), `var priceText` (the price as typed), `var currencyCode`, `let locale:
  Locale`; `init(currencyCode:locale:id:)` (`locale` defaults to `AppLocale.locale`, `id` to
  `CoachOffer.newID()`), `init(offer:currencyCode:locale:)`; `trimmedName`, `amount: Decimal?`, `isFree`, `issues:
  [Issue]` (`nameMissing | nameTooLong | priceUnreadable | priceOutOfRange`), `offer: CoachOffer?`, `var
  sliderMinutes: Double` (read and written).
- `[lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft]` (2026-12-07, slice Y4): `Hashable,
  Sendable`. `var days: Set<Int>` (ISO weekdays, Monday 1), `var from: ClockTime`, `var to: ClockTime`;
  `init(days:from:to:)` (the defaults are `AppConfig.Coaches.firstRuleDays` and the two ends of
  `firstRuleHours`), `init(rule: WeeklyHours)`; `static starts: [ClockTime]`, `ends: [ClockTime]`, `issues:
  [Issue]` (`daysMissing | endNotAfterStart`), `rule: WeeklyHours?`, `mutating toggle(day: Int)`, `mutating
  setStart(_ time: ClockTime)`. Same file: `static WeeklyHours.firstOffered: WeeklyHours`
  [`lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]`: `Hashable, Sendable` and, since
  2026-12-07 (slice Y3), `Identifiable` through an extension in the same file (`id: String`).
  (Superseded 2026-12-18, the fixes before the merge: `Identifiable` is declared on the struct, `id` is a stored `let`
  of its own and `clientBookingId` a `private(set) var`, so the sentence below that lists `clientBookingId` among the
  `let`s is superseded too; the item of that date at the end of this section.)
  `clientBookingId`
  (chosen once), `coachID`, `offerID`, `startsAt`, `note`; `trimmedNote`, `isNoteTooLong`, `describes(_:)`.
  Since 2026-12-07 (slice Y5): `let minutes: Int` and `let price: Price?` (the offer's length and price as the
  sheet showed them, no price for a free offer); the one `init(coachID: String, offer: CoachOffer, startsAt:
  Date, note: String = "", clientBookingId: String = CoachOffer.newID())`, which takes `offerID`, `minutes` and
  `price` from the offer; `agrees(with offer: CoachOffer) -> Bool`. `clientBookingId`, `coachID`, `offerID`,
  `minutes` and `price` are `let`s, `startsAt` and `note` `var`s
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.init(coachID:offer:startsAt:note:clientBookingId:)`,
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.agrees(with:)`]. Since 2026-12-12 (Phase 3)
  `describes` takes the start the booking was first asked for: `describes(_ booking: Booking, askedFor
  askedStart: Date? = nil) -> Bool` (`describes(_:)` until then, which the default still spells)
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes(_:askedFor:)`].
  `[lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft]`: `stars`, `tags`, `text`; `trimmedText`,
  `isTextTooLong`, `isValid`, `toggle(_:)`, `describes(_:)`.
- `[lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload]` (`init?(draft:)`), `HoursOverridePayload`,
  `BookingRequestPayload` (`init(request:)`), `ReviewPayload` (`init(draft:)`): the bodies of `PUT /api/me/coach`,
  `PUT /api/me/coach/overrides/{date}`, `POST /api/coaches/{id}/bookings` and `POST /api/bookings/{id}/review`.
  `BookingRequestPayload` is `clientBookingId`, `offerId`, `startsAt`, `note: String?` and, since 2026-12-07
  (slice Y5), `minutes: Int` and `price: Price?`
  [`lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`]. `SaveCoachPayload` is `headline`,
  `about: String?`, `types`, `locationName` (`String?` since 2026-12-13, the corrections round: the draft's
  `trimmedVenueName`, left out for a coach without a venue), `latitude`, `longitude`, since 2026-12-11 (Phase 2)
  `meetingPoint: String?`, `timeZone`, `offers`, `weeklyHours` and `listed`. Since 2026-12-12 (Phase 3) three more bodies in
  the same file, each `Encodable, Equatable, Sendable`: `ProposeTimePayload` (`let startsAt: Date`, the
  memberwise `init`), `ProposalAnswerPayload` (`let proposalId: String`, `init?(proposalID: String?)`) and
  `SessionNotesPayload` (`let summary: String`, `let homework: String?`, `init(draft: SessionNotesDraft)`): the
  bodies of `POST /api/bookings/{id}/proposal`, of `POST /api/bookings/{id}/proposal/accept` and
  `.../decline` when the answer names a proposal, and of `PUT /api/bookings/{id}/notes`
  [`lily/Features/Coaches/Models/CoachPayloads.swift:ProposeTimePayload`,
  `lily/Features/Coaches/Models/CoachPayloads.swift:ProposalAnswerPayload`,
  `lily/Features/Coaches/Models/CoachPayloads.swift:SessionNotesPayload`].
- `[lily/Features/Coaches/Models/CoachInvitationPayloads.swift:ApproveBookingPayload]` (2026-12-11, Phase 2):
  `Encodable, Equatable, Sendable`; `let message: String`, `init?(message: String?)`. Same file:
  `CoachInvitationPayload`, `Encodable, Equatable, Sendable`; `let text: String?`, `init(text: String?)`
  [`lily/Features/Coaches/Models/CoachInvitationPayloads.swift:CoachInvitationPayload`]. They are the bodies of
  `POST /api/bookings/{id}/approve`, when a message goes with the approval, and of `PUT
  /api/me/coach/invitation`.
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar]`: `zone`, `weeklyHours`, `overrides`, `held`,
  `stepMinutes`, `minLead`, `horizon`; `hours(on:)`, `isOverridden(_:)`, `starts(on:minutes:)`,
  `isStart(_:minutes:)`, `isFree(_:minutes:now:)`, `slots(from:days:minutes:now:)`, `nextFree(minutes:now:)`,
  `static halfHours(from:minutes:stepMinutes:)`, `static starts(in:on:zone:minutes:stepMinutes:)`. Since
  2026-12-12 (Phase 3) `isOpen(_ start: Date, minutes: Int, now: Date) -> Bool`, what a booking's new time is
  judged by, and `isUnheld(_ start: Date, minutes: Int) -> Bool`, the overlap rule both it and `isFree` share
  [`lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isOpen(_:minutes:now:)`,
  `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isUnheld(_:minutes:)`].
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan]`: `first`, `zone`; `init(first:zone:)`,
  `init(containing:calendar:)`; `days`, `start`, `end`, `next`, `previous`, `contains(_:)`, `query(in:)`.
  `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid]`: `Hashable, Sendable`. `span`, `days: [Day]`,
  `stepMinutes: Int`, `rows: [ClockTime]`; `init(slots: [CoachSlot], span: WeekSpan, horizon: Date =
  .distantFuture)`, `init(schedule: CoachSchedule, span: WeekSpan, now: Date, editor: EditorRows? = nil)` (both
  since 2026-12-07, slice Y6a: they were `init(slots:span:)` and `init(schedule:span:now:covering:)`, and
  `covering:` is gone) and, since 2026-12-10, `init(span: WeekSpan)`
  [`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(span:)`]; `lines(within range: ClosedRange<ClockTime>? = nil) -> [Line]` (slice Y6a), `cell(day:row:)
  -> Cell`, `hasCells(onDay:)`, `isEmpty`, `isFree(_ start: Date) -> Bool` (2026-12-07, slice Y3),
  `instant(day:row:) -> Date?`. `Cell` is `closed | free | taken | open | requested(Booking) | booked(Booking)`
  and, since 2026-12-12 (Phase 3), `proposed(Booking)`,
  each but `closed` with its `startsAt`; `Cell.booking` is the booking of a `requested` or `booked` cell and,
  since Phase 3, of a `proposed` one, and `Cell.waitingBooking: Booking?` (Phase 3) the booking of a
  `requested` or `proposed` cell alone
  [`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell.proposed`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell.waitingBooking`]. `Day` is
  `date: CalendarDay`, `start: Date`, `Identifiable` by its date. Since slice Y6a: `Line` is `row(ClockTime) |
  gap(ClosedRange<ClockTime>)`, `Hashable, Sendable`; `EditorRows` is `whole: ClosedRange<ClockTime>`, `margin:
  Int` (minutes), `expanded: [ClosedRange<ClockTime>]` (a `var`, none by default) with `rows(around occupied:
  Set<ClockTime>, step: Int) -> Set<ClockTime>`, `Hashable, Sendable`
  [`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Line`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.lines(within:)`]. `CoachSchedule.toggling(_:)` turns a
  tapped instant into the coach's date and its new hours.
- `[lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasPrevious(at:calendar:)]` (2026-12-12,
  Phase 3): a `nonisolated extension WeekSpan`, what a page of starts asks of the week it shows.
  `hasPrevious(at now: Date, calendar: Calendar) -> Bool`, `hasNext(at now: Date) -> Bool` and
  `isOnAnotherClock(than other: TimeZone) -> Bool`
  [`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasNext(at:)`,
  `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.isOnAnotherClock(than:)`]. Since 2026-12-13
  (the corrections round) two more: `pageable(at now: Date, calendar: Calendar) -> [WeekSpan]` and
  `query(through last: WeekSpan, in coachZone: TimeZone) -> (from: CalendarDay, days: Int)`
  [`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.pageable(at:calendar:)`,
  `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.query(through:in:)`]. Since 2026-12-14
  (after the judges looked) one more: `choice(_ start: Date?) -> Date?`
  [`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.choice(_:)`].
- `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment]` (2026-12-06, slice Y2): `Hashable,
  CaseIterable, Sendable`, three cases in the picker's order: `find`, since 2026-12-07 (slice Y3) `mySessions`
  and, since slice Y4 the same day, `coaching`; `static offered(isCoach:) -> [CoachesSegment]`, `title` and,
  since 2026-12-11, `title(waiting: Int) -> String`
  [`lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)`].
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter]` (2026-12-06): `Hashable, Sendable`. `sport:
  EventType?`, `maxDistanceMeters: Double?`, `maxPrice: Price?`, `minRating: Double?`, `days: Set<Int>` (ISO
  weekdays, Monday 1), every one a `var`; `isActive`, `matches(_:from:)`, `toggle(day:)`, `clear()`,
  `judged(in:) -> CoachFilter` and, since 2026-12-10, `activeCount: Int`.
- `[lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine]` (2026-12-10): `Equatable, Sendable`.
  `init(_ filter: CoachFilter, locale: Locale = AppLocale.locale)`, `let parts: [String]`, `text: String`.
  Find's filter in words, for the section that says it is on (`ActiveFilterSection` since 2026-12-13, the
  corrections round; `FilterLineBar` until then, a file that is gone;
  [`../../../Core/UI/Components/EGM.md`](../../../Core/UI/Components/EGM.md)); read through
  `CoachListViewModel.filterLine` (`lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift`).
- `[lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter]` (2026-12-06): `Codable,
  Equatable, Sendable`. `sport`, `maxDistanceMeters`, `maxPrice`, `minRating`, `days: [Int]`; `init(_ filter:
  CoachFilter)`, a hand-written `init(from:)`, `filter: CoachFilter`.
- `[lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale]` (2026-12-06): `Equatable, Sendable`.
  `currencyCode`, `range: ClosedRange<Double>`, `step: Double`; `init?(coaches: [Coach], currencyCode: String,
  cap: Price? = nil)` (the `cap` since 2026-12-07, slice Y6a), `position(of: Price?) -> Double`, `cap(at: Double)
  -> Price?`. Same file: `Coach.cheapestPrice(in:) -> Decimal?`.
- `[lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState]` (2026-12-06): `Equatable, Sendable`,
  `loading | failed | empty | nothingMatches | list`; `static
  resolve(isWaiting:loadFailed:hasCoaches:hasVisibleCoaches:isNarrowed:)`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination]` (2026-12-06): `Hashable, Sendable`.
  `id`, `preview: Coach?` and, since 2026-12-10, `intro: CoachIntro?`; `init(id:preview:intro:)` (both default
  to `nil`; `init(id:preview:)` before), `init(coach:)` and, since 2026-12-10, `init(booking:)`. Same file,
  since 2026-12-10: `CoachIntro { displayName: String, deleted: Bool?, types: [EventType] }`, `Hashable,
  Sendable`, with the computed `shownName`
  [`lily/Features/Coaches/Models/CoachDestinations.swift:CoachIntro`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination.init(booking:)`]. Same file:
  `CoachReviewsDestination { coach: Coach, loaded: [CoachReview], nextCursor: String? }` and
  `CoachScheduleDestination { coach: Coach }` (since 2026-12-12, Phase 4, also `offerID: String?`, see the
  Phase 4 bullets at the end of this section) (`SessionReviewDestination { booking: Booking }`, added 2026-12-07
  with slice Y3, was removed the same day with slice Y5); since
  slice Y4 the same day, the values of the coach's own pages: the enum `CoachingDestination` (`schedule | offers
  | profile`, and since 2026-12-22 `photos`), `CoachOfferRoute { offerID: String? }` and `CoachRuleRoute { index: Int? }`
  [`lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachOfferRoute`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachRuleRoute`]. All are `Hashable, Sendable`.
- `[lily/Features/Coaches/Models/CoachPageOffer.swift:CoachPageOffer]` (2026-12-06): `Equatable, Sendable`,
  `none | signIn | open`.
- `[lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.priceText]` (2026-12-06): on `CoachOffer`,
  `priceText`, `lengthText`, since 2026-12-07 (slice Y3) `termsText`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.termsText`] and, since slice Y4 the same day,
  `static lengthText(minutes: Int) -> String`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.lengthText(minutes:)`]; on `Coach`, `shownName: String`
  (`Tombstone.displayName` over the stored name and
  `deleted`, what the card, the hero and the page's title read), `priceLine: String?` and
  `nextFreeLine(now:calendar:) -> String`
  (`calendar` defaults to `.current`). Same file: the caseless `CoachWeekdays` with `static ordered(calendar:) ->
  [Int]` and `static shortName(_:locale:) -> String`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays`].
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda]` (2026-12-07, slice Y3): `Equatable,
  Sendable`. `waiting: [Booking]`, `upcoming: [Booking]`, since 2026-12-07 (slice Y6a) `calledOff: [Booking]`,
  and `past: [Booking]`, each a `let`; `init(bookings: [Booking], now: Date)`; `isEmpty` and, since 2026-12-11,
  `next: Booking?`. Same file, a
  `nonisolated extension Booking`: `isOver(now:) -> Bool`, since slice Y6a `isCalledOffAhead(now:) -> Bool`,
  `standing(now:) -> String` and `shownCoachName: String`
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.calledOff`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isCalledOffAhead(now:)`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.next`]. Since 2026-12-12 (Phase 3) a fifth
  list, declared first: `let toAnswer: [Booking]`
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.toAnswer`].
- `[lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState]` (2026-12-07): `Equatable,
  Sendable`, `loading | grid(WeekGrid) | empty | failed`. Since 2026-12-10 the nested `Phase` (`Hashable,
  Sendable`, `loading | grid | empty | failed`) and the computed `phase: Phase`
  [`lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState.phase`].
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat]` (2026-12-07): a `Sendable` struct.
  `locale: Locale`, `calendar: Calendar` (it carries the zone the times are shown in); `init(locale: Locale =
  AppLocale.locale, calendar: Calendar = .current)`; `day(_ date: Date) -> String`, `day(_:relativeTo:) ->
  String`, `time(_:) -> String`, `hours(from:to:) -> String`, `session(from:to:relativeTo:) -> String`
  (`relativeTo` defaults to `nil`), `week(_ span: WeekSpan) -> String`, `weekday(_:) -> String`,
  `dayOfMonth(_:) -> String`, `cellTime(_:) -> String`, `rowTime(_ time: ClockTime, on day: CalendarDay) ->
  String`, `zoneName: String`.
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)]` (2026-12-07, slice Y4): a
  `nonisolated extension SessionTimeFormat`, the wording of the coach's screens. `clock(_ time: ClockTime) ->
  String`, `hours(from start: ClockTime, to end: ClockTime) -> String`, `weekdays(_ days: [Int]) -> String`,
  `ago(_ date: Date, relativeTo now:
  Date) -> String`, `ordinal(_ number: Int) -> String`.
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda]` (2026-12-07, slice Y4): `Equatable,
  Sendable`. `requests: [Booking]`, since 2026-12-11 `today: [CoachingTodayRow]`, `thisWeek: [Booking]`,
  `later: [Booking]`, `sessionsThisWeek: Int` and, since 2026-12-11, `newClientsThisWeek: Int`, each a
  `let`; `init(bookings: [Booking], now: Date, calendar: Calendar)`. There is no `hasSessions` any more (removed
  2026-12-11: nothing asks whether the two lists hold a session). Same file, a `nonisolated
  extension Booking`: `shownBookerName: String`, `clientLine(format: SessionTimeFormat = SessionTimeFormat()) ->
  String` and `offerLine: String`
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.clientLine(format:)`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.today`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.newClientsThisWeek`]. Since 2026-12-12
  (Phase 3): `let proposals: [Booking]`, `let recent: [CoachingRecentRow]` and the computed `toAnswerCount:
  Int`; and, in the file's extension of `Booking`, `waitsForCoach(now: Date) -> Bool`
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.proposals`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.recent`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.toAnswerCount`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.waitsForCoach(now:)`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep]` (2026-12-07, slice Y4): `Hashable,
  Sendable` and, through an extension in the same file, `WizardStep`
  (`lily/Features/Create/Interfaces/WizardControlling.swift`). `intro | sports | about | offers | place | hours
  | preview | offer(id: String?) | rule(index: Int?) | map | done` (`intro`, `preview` and `done` since
  2026-12-11; since 2026-12-22 also `photos | photoLibrary | photoCamera`, the bullet of that date at the end of
  this section); `static let walk: [CoachWizardStep]` (since 2026-12-22
  `static func walk(photos: Bool) -> [CoachWizardStep]`), `static owning(_ issue:
  CoachDraft.Issue) -> CoachWizardStep`; the protocol's `wizardKindTitle`, `wizardTitle`, `wizardCaption:
  String?`, `wizardSubmitTitle` and `wizardSubmitIdentifier`.
- `[lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome]` (2026-12-08, slice Y7): a
  `nonisolated enum`, `Equatable, Sendable`. `stored(Coach) | nameRequired | existing(Coach) | notStored`;
  `coach: Coach?`. It is what `CoachProfileStore.create(_:after:)` and `save(_:)` and
  `CoachProfileEditor.save()` answer.
- `[lily/Features/Coaches/Models/CoachDoorPlacement.swift:CoachDoorPlacement]` (2026-12-11): a `nonisolated
  enum`, `Hashable, Sendable`, `hidden | card | row`: how Find offers the way into coaching. It is what
  `CoachDoor.placement` answers ([`../State/EGM.md`](../State/EGM.md)) and what `CoachFindView` takes as its
  `door` ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileRow]` (2026-12-11): a `nonisolated enum`,
  `Hashable, Sendable`, `become | coaching`; `title: String`, `subtitle: String`. Same file, an extension of
  the store's protocol ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)): `CoachProfileStore.profileRow:
  CoachProfileRow?`. The extension is not `nonisolated`: it reads the store, which is the main actor's
  [`lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow`].
- `[lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet]` (2026-12-11 in this directory; until then it
  was declared in `lily/Features/Coaches/Views/CoachesView.swift`, not `nonisolated`, with `WizardPresentable`
  in its own declaration): a `nonisolated enum` over `String`, `Identifiable, Hashable, Sendable`, `wizard |
  signIn`; `id: String` (the raw value). Through an extension in the same file it is `WizardPresentable`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift`): `isWizard: Bool`.
- `[lily/Features/Coaches/Models/CoachIntroStatement.swift:CoachIntroStatement]` (2026-12-11): a `nonisolated
  enum`, `CaseIterable, Hashable, Sendable`, `offer | hours | approve | chat`; `symbolName: String`, `title:
  String`, `message: String`.
- `[lily/Features/Coaches/Models/CoachWizardExit.swift:CoachWizardExit]` (2026-12-11): a `nonisolated enum`,
  `Hashable, Sendable`, `coaching | schedule`. It is the argument of `CoachWizardModel.finish(_:)`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachDraft+Preview.swift:CoachDraft.preview(at:)]` (2026-12-11): a
  `nonisolated extension CoachDraft`. `preview(at now: Date) -> Coach?`.
- `[lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow]` (2026-12-11): `Identifiable,
  Equatable, Sendable`. `let booking: Booking`, `let hasEnded: Bool`; `id: String` (the booking's), `facts:
  String`. Since 2026-12-12 (Phase 3): `let proposal: ListedProposal?`, an explicit `init(booking: Booking,
  hasEnded: Bool, proposal: ListedProposal? = nil)` (the memberwise one until then), `hasNotes: Bool` and
  `standing: String?`
  [`lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.proposal`,
  `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.hasNotes`,
  `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.standing`].
- `[lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine]` (2026-12-11): `Equatable, Sendable`.
  `let sessions: Int`, `let newClients: Int`, `let rating: Double?`; `init(agenda: CoachingAgenda, rating:
  CoachRating)`; `counts: [String]`, `ratingText: String?`, `spokenText: String`.
- `[lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination]` (2026-12-11): `Hashable,
  Sendable`. `let bookingID: String`, `let role: BookingRole`, `let preview: Booking?`; `init(bookingID: String,
  role: BookingRole, preview: Booking? = nil)` and `init(booking: Booking, role: BookingRole)`
  [`lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination.init(booking:role:)`].
- `[lily/Features/Coaches/Models/SessionCounterpart.swift:SessionCounterpart]` (2026-12-11): `Equatable,
  Sendable`. `let id: String`, `let name: String`, `let isDeleted: Bool`. Same file, a `nonisolated extension
  Booking`: `counterpart(for role: BookingRole) -> SessionCounterpart` and `startsOnAnotherClock(than zone:
  TimeZone) -> Bool`
  [`lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.counterpart(for:)`,
  `lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.startsOnAnotherClock(than:)`].
- `[lily/Features/Coaches/Models/SessionAction.swift:SessionAction]` (2026-12-11): a `nonisolated enum` over
  `String`, `CaseIterable, Identifiable, Sendable`, `message | directions | calendar` and, since 2026-12-12
  (Phase 3), `newTime` (raw value `new-time`), with `id: String` (the
  raw value); on `[SessionAction]`, `rows(of perRow: Int) -> [[SessionAction]]`. Same file: `SessionCancel`
  (`Equatable, Sendable`, `request | session`), `SessionConfirmation` (over `String`, `Identifiable, Sendable`,
  `cancelSession | declineRequest` and, since Phase 3, `declineProposal | withdrawProposal`, `id` the raw
  value; since 2026-12-13, the corrections round, also `cancelRequest`, and `SessionCancel` has `confirmation:
  SessionConfirmation`
  [`lily/Features/Coaches/Models/SessionAction.swift:SessionCancel.confirmation`]) and a `nonisolated extension Booking`:
  `sessionActions(as role: BookingRole, now: Date, offersChat: Bool) -> [SessionAction]` (since 2026-12-12,
  Phase 3; it was `sessionActions(now: Date, offersChat: Bool)`, without the side), `sessionCancel(for role:
  BookingRole, now: Date) -> SessionCancel?` and `isAnswerable(by role: BookingRole, now: Date) -> Bool`
  [`lily/Features/Coaches/Models/SessionAction.swift:SessionCancel`,
  `lily/Features/Coaches/Models/SessionAction.swift:SessionConfirmation`,
  `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionActions(as:now:offersChat:)`,
  `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionCancel(for:now:)`,
  `lily/Features/Coaches/Models/SessionAction.swift:Booking.isAnswerable(by:now:)`].
- `[lily/Features/Coaches/Models/SessionCalendarDraft.swift:Booking.calendarDraft(for:)]` (2026-12-11): a
  `nonisolated extension Booking`. `calendarDraft(for role: BookingRole) -> CalendarDraft`; `CalendarDraft`
  (`title`, `locationName`, `coordinate`, `start`, `end`, `timeZone`, `Hashable, Sendable`) is Core's
  (`lily/Core/System/Models/CalendarDraft.swift`); since 2026-12-13 (the corrections round) its `locationName`
  and `coordinate` are optional, both absent for an event without a place.
- `[lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline]` (2026-12-11): a caseless `nonisolated
  enum` with `static steps(for booking: Booking, role: BookingRole, now: Date) -> [SessionStep]`. Same file:
  `SessionStep`, `Equatable, Identifiable, Sendable`, with `let kind: Kind`, `let isDone: Bool`, `let date:
  Date?` and `id: Kind`; its nested `Kind` (`Hashable, Sendable`, `requested | awaitingAnswer | confirmed |
  reminder | review | ended(Ending)`)
  (since 2026-12-18, the fixes before the merge, also `awaitingBooker`, between `awaitingAnswer` and `confirmed`; the
  item of that date at the end of this section)
  and `Ending` (`Hashable, Sendable`, `finished | declined | cancelled(by:
  BookingRole?) | expired | other(String)`); `SessionStep.title(for booking: Booking, role: BookingRole) ->
  String` and `SessionStep.Ending.title(for role: BookingRole) -> String`; and, on `SessionTimeFormat`,
  `moment(_ date: Date, relativeTo now: Date) -> String`
  [`lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.title(for:role:)`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.Ending.title(for:)`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeFormat.moment(_:relativeTo:)`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation]` (2026-12-11, Phase 2): a
  `nonisolated struct`, `Equatable, Sendable`. `let greeting: String`, `let particulars: [String]`, `let
  usualText: String?`, `var text: String`; `init(greeting: String, particulars: [String], usualText: String?)`
  (superseded 2026-12-18, the fixes before the merge: `particulars` is gone, `let name: String?` and `let when:
  [String]` stand in its place, and the init is `init(greeting: String, name: String?, when: [String], usualText:
  String?)`; the item of that date at the end of this section)
  and, through a `nonisolated extension` in the same file, `init(booking: Booking, usualText: String?, format:
  SessionTimeFormat)`; `message: String?`, `isTooLong: Bool`, `canSend: Bool`, `usualPart: String?`,
  `offersSavingUsual: Bool`, `removesUsual: Bool`. Same file: a `nonisolated extension Booking` with
  `bookerFirstName: String`, and a `nonisolated extension SessionTimeFormat` with `spelledDay(_ date: Date) ->
  String`
  [`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.init(booking:usualText:format:)`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.usualPart`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:Booking.bookerFirstName`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:SessionTimeFormat.spelledDay(_:)`].
- `[lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink]` (2026-12-11, Phase 2): a `nonisolated
  struct`, `Hashable, Sendable`. `let coachID: String`; `init(coachID: String)`, `init?(url: URL)`; `url: URL?`;
  `static isCoachID(_ text: String) -> Bool`
  [`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.init(url:)`,
  `lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.url`,
  `lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.isCoachID(_:)`].
- `[lily/Features/Coaches/Models/HelloLine.swift:HelloLine]` (2026-12-11, Phase 2): a `nonisolated enum` over
  `String`, `CaseIterable, Identifiable, Sendable`, `firstSession | whatToBring | whereToMeet` (raw values
  `first-session`, `what-to-bring`, `where-to-meet`); `id: String` (the raw value), `text: String`. Same file,
  a `nonisolated extension String`: `calledName: String`
  [`lily/Features/Coaches/Models/HelloLine.swift:calledName`].
- `[lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime]` (2026-12-12, Phase 3): a `nonisolated
  struct`, `Equatable, Sendable`. `let proposal: BookingProposal`, `let currentStart: Date`, `let currentEnd:
  Date`, `let otherName: String`, `let part: Part`; the nested `Part` (`Equatable, Sendable`, `answers | waits |
  reads`); through a `nonisolated extension` in the same file `title: String`, `waitingLine: String?`,
  `proposedLine(_ format: SessionTimeFormat) -> String` and `replacedLine(_ format: SessionTimeFormat) ->
  String`. Same file, a `nonisolated extension Booking`: `proposedTime(for role: BookingRole, now: Date) ->
  ProposedTime?`
  [`lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime.Part`,
  `lily/Features/Coaches/Models/ProposedTime.swift:Booking.proposedTime(for:now:)`].
- `[lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal]` (2026-12-12, Phase 3): a `nonisolated
  struct`, `Equatable, Sendable`. `let booking: Booking`, `let proposal: BookingProposal`, `let role:
  BookingRole`; `init?(booking: Booking, role: BookingRole, now: Date)`; `isReadersOwn: Bool`, `counterpart:
  SessionCounterpart`, `title: String`, `newTime(_ format: SessionTimeFormat) -> String`, `currentTime(_
  format: SessionTimeFormat) -> String`, `sessionLine(_ format: SessionTimeFormat) -> String` and `cardLine(_
  format: SessionTimeFormat) -> String`
  [`lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.init(booking:role:now:)`,
  `lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.cardLine(_:)`].
- `[lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination]` (2026-12-12, Phase 3): a
  `nonisolated struct`, `Hashable, Sendable`. `let booking: Booking`, `let role: BookingRole`, `let handOver:
  SessionHandOver?`; `init(booking: Booking, role: BookingRole, handOver: SessionHandOver? = nil)`; `==` and
  `hash(into:)` written by hand over the booking and the role. Same file: `SessionHandOver`, a `@MainActor
  final class` with `init(_ take: @escaping (Booking?) -> Void)` and `hand(_ booking: Booking?)`
  [`lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver`,
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver.hand(_:)`].
- `[lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft]` (2026-12-12, Phase 3): a
  `nonisolated struct`, `Hashable, Sendable`. `var summary: String`, `var homework: String`; `init(summary:
  String = "", homework: String = "")` and `init(notes: BookingNotes?)`; `trimmedSummary: String`,
  `trimmedHomework: String?`, `issues: [Issue]`, `isValid: Bool`, `describes(_ notes: BookingNotes) -> Bool`.
  The nested `Issue` is `CaseIterable, Hashable, Sendable`: `summaryMissing | summaryTooLong | homeworkTooLong`
  [`lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.Issue`,
  `lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.describes(_:)`].
- `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent]` (2026-12-12, Phase 3): a
  `nonisolated enum`, `Hashable, Sendable`, `nothing | invitation | notes(BookingNotes, canEdit: Bool)`, with
  `init(booking: Booking, role: BookingRole, now: Date)`. Same file: `SessionNotesWrite`, a `nonisolated
  struct`, `Hashable, Sendable`, with `let answer: Booking`, `let replaced: BookingNotes?` (the memberwise
  `init`), `latest(over page: Booking) -> Booking` and `isReached(by page: Booking) -> Bool`; on
  `BookingNotes`, `changedAt: Date`; and on `Booking`, `holdingLatestNotes(against write: SessionNotesWrite?)
  -> Booking`
  [`lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite`,
  `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.latest(over:)`,
  `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.isReached(by:)`,
  `lily/Features/Coaches/Models/SessionNotesContent.swift:BookingNotes.changedAt`,
  `lily/Features/Coaches/Models/SessionNotesContent.swift:Booking.holdingLatestNotes(against:)`].
- `[lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow]` (2026-12-12, Phase 3): a
  `nonisolated struct`, `Identifiable, Equatable, Sendable`. `let booking: Booking`, `let canWriteNotes: Bool`;
  `init(booking: Booking, now: Date)`; `id: String` (the booking's), `hasNotes: Bool`, `invitesNotes: Bool`,
  `facts(_ format: SessionTimeFormat, relativeTo moment: Date) -> String` and `notesLine: String?`
  [`lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow.facts(_:relativeTo:)`,
  `lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow.notesLine`] (gone by 2026-12-26: the row
  says `hasNotes` and `invitesNotes`; `CoachingRecentSection` and `CoachingTodayLine` word the line).
- `[lily/Features/Coaches/Models/OfferPack.swift:OfferPack]` (2026-12-12, Phase 4): a `nonisolated struct`,
  `Hashable, Codable, Sendable`: `let sessions: Int`, `let price: Price`. In the same file a `nonisolated
  extension CoachOffer`: `listedPacks: [OfferPack]`, `priceOneByOne(of pack: OfferPack) -> Decimal?`,
  `saving(with pack: OfferPack) -> Int?`, `lists(_ pack: OfferPack) -> Bool`, `hasValidPacks: Bool`; and in
  `CoachOffer+SavingText.swift` `static savingText(percent: Int) -> String` and, since 2026-12-13, `static
  savingNote(percent: Int) -> String`
  [`lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.saving(with:)`,
  `lily/Features/Coaches/Models/CoachOffer+SavingText.swift:CoachOffer.savingText(percent:)`,
  `lily/Features/Coaches/Models/CoachOffer+SavingText.swift:CoachOffer.savingNote(percent:)`].
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer]` (2026-12-12, Phase 4): one more stored property, `let
  packs: [OfferPack]?`; the init is now `init(id: String = CoachOffer.newID(), name: String, minutes: Int,
  price: Price? = nil, packs: [OfferPack]? = nil)`; private `CodingKeys` (`id, name, minutes, price, packs`)
  and a hand-written `init(from:)` (the synthesized one until Phase 4). `hasSameTerms(as:)` is unchanged.
  `Coach` gained, in an extension in `CoachPageOffer.swift`, `takesBookings: Bool`
  [`lily/Features/Coaches/Models/CoachPageOffer.swift:Coach.takesBookings`].
- `[lily/Features/Coaches/Models/OfferPackDraft.swift:OfferPackDraft]` (2026-12-12, Phase 4): a `nonisolated
  struct`, `Identifiable, Sendable` and, by a hand-written extension, `Hashable`. `let id: Int`, `var
  sessions: Int`, `var priceText: String`; `init(id: Int, sessions: Int, priceText: String = "")`; the nested
  `enum Issue: CaseIterable, Hashable, Sendable` (`tooManyPacks | offerIsFree | sessionsOutOfRange |
  sessionsRepeated | priceMissing | priceUnreadable | priceOutOfRange | priceAboveSessions`). In the same file
  a `nonisolated extension CoachOfferDraft`: `canAddPack: Bool`, `mutating addPack()`, `mutating
  removePack(id: Int)`, `amount(of pack: OfferPackDraft) -> Decimal?`, `saving(with pack: OfferPackDraft) ->
  Int?`, `issues(of pack: OfferPackDraft) -> [OfferPackDraft.Issue]`, `packIssues: [OfferPackDraft.Issue]`,
  `storedPacks: [OfferPack]` and `static packDrafts(of offer: CoachOffer, locale: Locale) -> [OfferPackDraft]`.
  `CoachOfferDraft` itself gained the stored `var packs: [OfferPackDraft] = []`
  [`lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.packs`].
- `[lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferPackSummary]` (2026-12-12, Phase 4): a
  `nonisolated struct`, `Identifiable, Equatable, Sendable`. `let sessions: Int`, `let price: Price`, `let
  saving: Int?`; `id: Int` (the sessions); `init(offer: CoachOffer, pack: OfferPack)`, `init?(draft:
  CoachOfferDraft, pack: OfferPackDraft)`, `static summaries(of offer: CoachOffer) -> [CoachOfferPackSummary]`;
  `terms: String`, `line: String`. Same file: `nonisolated enum CoachOfferPackNote: Equatable, Sendable`
  (`summary(CoachOfferPackSummary) | issue(OfferPackDraft.Issue)`) and a second extension of
  `CoachOfferDraft`: `showsPacks: Bool`, `packsAreFull: Bool`, `packNote(under pack: OfferPackDraft) ->
  CoachOfferPackNote?`, `packListIssue: OfferPackDraft.Issue?`.
- `[lily/Features/Coaches/Models/SessionPack.swift:SessionPack]` (2026-12-12, Phase 4): a `nonisolated struct`,
  `Identifiable, Hashable, Codable, Sendable`, the backend's `Pack` with the same keys and optionality: `id`,
  `coachId`, `coachName`, `coachDeleted: Bool?`, `bookerId`, `bookerName`, `bookerDeleted: Bool?`, `offer:
  PackOffer`, `sessions: Int`, `price: Price`, `status: PackStatus`, `closedBy: BookingRole?`, `used: Int`,
  `remaining: Int`, `createdAt: Date`, `answeredAt: Date?`, `closedAt: Date?` (`coachId`, `bookerId`,
  `status`, `closedBy`, `used`, `remaining`, `answeredAt` and `closedAt` are `private(set) var`s, the rest
  `let`s). `init(id:coach:bookerId:bookerName:offer:pack:createdAt:)` (a pending request as the route stores
  one). Computed: `isCoachDeleted`, `isBookerDeleted`, `shownCoachName`, `shownBookerName`, `terms:
  OfferPack`, `canBook: Bool`, `endedAt: Date?` and, in `SessionPack+Left.swift`, `leftShare: Double`. Rules:
  `role(of userID: String?) -> BookingRole?`, `canAnswer(as:)`, `canWithdraw(as:)`, `canClose(as:)`,
  `counterpart(for role: BookingRole) -> SessionCounterpart`, `holds(_ booking: Booking) -> Bool`, `static
  listsBefore(_:_:) -> Bool`. The copies the mock stores and answers: `approving(at:)`, `declining(at:)`,
  `cancelling(at:)`, `closing(by:at:)`, `finishing(at:)`, `counting(used:)`, `replacingUser(_:with:)`. Same
  file: `nonisolated struct PackOffer: Hashable, Codable, Sendable` (`id`, `name`, `minutes`) and `nonisolated
  enum PackStatus: WireNamedKind` (`pending | active | declined | cancelled | closed | unknown(String)`, `static
  let known`, `wireName`).
- `[lily/Features/Coaches/Models/PackRequest.swift:PackRequest]` (2026-12-12, Phase 4): a `nonisolated struct`,
  `Hashable, Sendable` and, through an extension in the same file, `Identifiable` (`id: String`, the
  `clientPackId`). `let clientPackId: String`, `let coachID: String`, `let offer: CoachOffer`, `let pack:
  OfferPack`; `init(coachID: String, offer: CoachOffer, pack: OfferPack, clientPackId: String =
  CoachOffer.newID())`; `describes(_ stored: SessionPack) -> Bool`. Its body is
  `[lily/Features/Coaches/Models/CoachPayloads.swift:PackRequestPayload]` (`Encodable, Equatable, Sendable`;
  `clientPackId`, `offerId`, `sessions`, `price`, `minutes`; `init(request: PackRequest)`).
- `[lily/Features/Coaches/Models/Booking.swift:Booking]` (2026-12-12, Phase 4): two more optional fields,
  `private(set) var packId: String?` and `private(set) var packSessions: Int?`, and one more copy for the
  mock, `takenFromPack(id: String, sessions: Int) -> Booking`. In `PackFacts.swift`, a `nonisolated extension
  Booking`: `packLine(for reader: BookingRole) -> String?` and the computed `offerFact: String` (since
  2026-12-13; until then a function, `offerLine(for reader: BookingRole) -> String`, which is gone)
  [`lily/Features/Coaches/Models/PackFacts.swift:Booking.packLine(for:)`,
  `lily/Features/Coaches/Models/PackFacts.swift:Booking.offerFact`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]` (2026-12-12, Phase 4): one more stored
  property, `var packID: String?`; the init is now `init(coachID: String, offer: CoachOffer, startsAt: Date,
  note: String = "", clientBookingId: String = CoachOffer.newID(), packID: String? = nil)`.
  `BookingRequestPayload` gained `let packId: String?`
  [`lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`].
- `[lily/Features/Coaches/Models/PackFacts.swift:CoachOffer.packRowLine]` (2026-12-12, Phase 4): a pack in
  words, three `nonisolated` extensions: on `CoachOffer`, `savingPercentText(with pack: OfferPack) ->
  String?` and `packRowLine(_ pack: OfferPack) -> String`; on `OfferPack`, since 2026-12-13 `termsLine:
  String` (it was `requestLine` until then) and `static termsLine(sessions: Int?, price: Price?) -> String?`;
  on `Booking`, the two above
  [`lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine`,
  `lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine(sessions:price:)`].
- `[lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing]` (2026-12-12, Phase 4): a `nonisolated
  struct`, `Identifiable, Hashable, Sendable`. `let pack: SessionPack`; `init?(_ pack: SessionPack)`; `id`,
  `isWaiting`, `coachName`, `offerLine`, `static offerLine(of pack: SessionPack) -> String`, `countLine`,
  `leftShare: Double?`, `waitingLine: String?`, `offersBooking`, `offersClose`, `offersWithdraw`.
- `[lily/Features/Coaches/Models/PackQuestion.swift:PackQuestion]` (2026-12-12, Phase 4): a `nonisolated enum`,
  `Identifiable, Hashable, Sendable`: `close(SessionPack) | withdraw(SessionPack)`; `pack`, `id` (the
  pack's), and in an extension `title`, `message`, `confirmTitle`, `keepTitle`.
- `[lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks]` (2026-12-12, Phase 4): a `nonisolated
  struct`, `Equatable, Sendable`. `let requests: [CoachingPackRow]`, `let held: [CoachingPackRow]`;
  `init(packs: [SessionPack])`; `toAnswerCount: Int`. Same file: `nonisolated struct CoachingPackRow:
  Identifiable, Equatable, Sendable` (`let pack: SessionPack`; `init(_ pack: SessionPack)`; `id`, `client:
  SessionCounterpart`, `offerLine`, `terms`, `left`).
- `[lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer]` (2026-12-12, Phase 4): a
  `nonisolated struct`, `Equatable, Sendable`. `let lead: Lead?` (`enum Lead: Equatable, Sendable`: `waiting |
  failed | nothing`), `let requests: [Booking]`, `let packRequests: [CoachingPackRow]`, `let proposals:
  [Booking]`; `init(agenda: CoachingAgenda, packs: CoachingPacks, bookings: ListState, packsAnswered: Bool)`;
  `count: Int`.
- `[lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane]` (2026-12-12, Phase 4):
  a `nonisolated extension BookingRole`: `noticePane(callerIsCoach: Bool) -> CoachesSegment`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachScheduleDestination]` (2026-12-12, Phase 4): `let
  coach: Coach`, `let offerID: String?`; `init(coach: Coach, offerID: String? = nil)`, so every earlier
  maker of the value compiles and opens on the coach's first offer as before.
- `[lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venue]` (2026-12-13, the corrections round): a
  `nonisolated extension Coach`. `venueName: String?`, `venue: EventLocation?`, `placeLine: String`, `areaSpot:
  Coordinate?` and `shownDistance(from origin: Coordinate?) -> Measurement<UnitLength>?`
  [`lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venueName`,
  `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.placeLine`,
  `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.areaSpot`,
  `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.shownDistance(from:)`].
- `[lily/Features/Coaches/Models/Booking+Venue.swift:Booking.venue]` (2026-12-13, the corrections round): a
  `nonisolated extension Booking`. `venueName: String?`, `venue: EventLocation?`, `awaitsPlace(now: Date) ->
  Bool` and `placeLine(now: Date) -> String?`
  [`lily/Features/Coaches/Models/Booking+Venue.swift:Booking.venueName`,
  `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.awaitsPlace(now:)`,
  `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.placeLine(now:)`].
- `[lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft]` (2026-12-13, the corrections round): a
  `nonisolated struct`, `Hashable, Sendable, PlacePickingDraft`. `var locationName: String` (what the search
  field holds), `var locationDetail: String`, `var coordinate: Coordinate?`, `var spotPickedOnMap: Bool`, `var
  suggestedName: String?`, `private(set) var stored: StoredSpot?`, `private(set) var suggestionIsVenue: Bool`;
  `init()`, `init(stored coordinate: Coordinate, hasVenue: Bool)`; `mutating pick(_ suggestion:
  PlaceSuggestion)`; `isChosen: Bool`, `pinsVenue: Bool`. Nested `StoredSpot` (`Hashable, Sendable`, `let
  coordinate: Coordinate`, `let hasVenue: Bool`). From `PlacePickingDraft`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`): `placeChosen`, `placeSuggestionQuery`,
  `apply(_:)`, `pickSpot(_:)`, `isUserEdit(since:)`
  [`lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pick(_:)`,
  `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.isChosen`,
  `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pinsVenue`].
- `[lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)]` (2026-12-13, the corrections
  round): a `nonisolated extension CoachDraft`. `storedSpot(_ spot: Coordinate) -> Coordinate` and `isStored(_
  spot: Coordinate, as stored: Coordinate) -> Bool`
  [`lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.isStored(_:as:)`].
- `[lily/Features/Coaches/Models/NamedArea.swift:NamedArea]` (2026-12-13, the corrections round): `Hashable,
  Sendable`; `let coordinate: Coordinate`, `let name: String`.
- `[lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks]` (2026-12-13, the corrections round): a `nonisolated
  struct`, `Sendable`, with an empty `init()`. `state(of week: WeekSpan) -> CoachScheduleState`, `grid(of week:
  WeekSpan) -> WeekGrid?`, `isFresh(_ week: WeekSpan, at version: Int) -> Bool`, `read(showing week: WeekSpan,
  next: WeekSpan?, at version: Int, in coachZone: TimeZone) -> StartsRead?`, `readAhead(of ahead: WeekSpan?,
  showing week: WeekSpan, at version: Int, in coachZone: TimeZone) -> StartsRead?`, `mutating keep(_ slots:
  [CoachSlot], of read: StartsRead, at version: Int, horizon: Date)`, `mutating fail(_ read: StartsRead)` and
  `renewed() -> KeptWeeks`. Same file: `StartsRead`, `Hashable, Sendable`, with `let week: WeekSpan`, `let
  following: WeekSpan?`, `let from: CalendarDay`, `let days: Int`, `let isAhead: Bool` and `weeks: [WeekSpan]`
  [`lily/Features/Coaches/Models/KeptWeeks.swift:StartsRead`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.read(showing:next:at:in:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.readAhead(of:showing:at:in:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.keep(_:of:at:horizon:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.fail(_:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.renewed()`].
- `[lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight]` (2026-12-13, the corrections
  round): a `nonisolated struct`, `Equatable, Sendable`. Nested `Stand` (`Hashable, Sendable`, `half | whole`);
  `private(set) var offersWholeAlone: Bool`, `private(set) var isWhole: Bool`; `init(offersPackChoice: Bool)`;
  `static rest(halfHoldsTheForm: Bool) -> Stand`, `offered(halfHoldsTheForm: Bool) -> Set<Stand>`,
  `stand(halfHoldsTheForm: Bool) -> Stand`, `mutating holds(packChoice: Bool, sent: Bool)` and `mutating
  dragged(to stand: Stand, sent: Bool) -> Bool` (since 2026-12-15 `dragged(to stand: Stand, sent: Bool, held:
  Bool = false) -> Bool`)
  [`lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.offered(halfHoldsTheForm:)`,
  `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.holds(packChoice:sent:)`,
  `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.dragged(to:sent:)`].
- `[lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding]` (2026-12-13, the corrections round): a
  `nonisolated struct`, `Equatable, Sendable`. `let text: String`, `let signal: Signal`; nested `Signal`
  (`Equatable, Sendable`, `confirmed | waiting | finished | calledOff | unnamed`); the memberwise `init` and,
  in a `nonisolated extension`, `init(booking: Booking, now: Date)` and `static waiting(_ text: String) ->
  SessionStanding`
  [`lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.init(booking:now:)`,
  `lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.waiting(_:)`].
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion]` (2026-12-13, the
  corrections round): a `nonisolated struct`, `Equatable, Sendable`. `let title`, `let message`, `let
  confirmTitle`, `let keepTitle` (each a `String`); `init(for cancel: SessionCancel, as role: BookingRole)` and
  `init(for booking: Booking)` (since 2026-12-15 the same file also holds `Booking.standsAs(_:)`, the item of
  that date at the end of this section)
  (and since 2026-12-18, the fixes before the merge, `BookingWord` and `SessionConfirmation.word`, with
  `standsAs(_:about:)` in place of `standsAs(_:)`; the item of that date)
  [`lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion.init(for:as:)`,
  `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion.init(for:)`].
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:FoldedSessions]` (2026-12-13, the corrections round): a
  `nonisolated enum`, `Hashable, CaseIterable, Sendable`, `calledOff | past`. On `SessionsAgenda`:
  `bookings(in section: FoldedSessions) -> [Booking]` and `cards: [[String]]`
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.bookings(in:)`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.cards`]. The Coaching pane's two layouts
  have a `cards: [[String]]` each
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.cards`,
  `lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer.cards`].
- `[lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare]` (2026-12-13, the corrections round): a
  `nonisolated enum`, `Equatable, Sendable`, `awaited | none | link(ShareRequest) | sheet`; `isOffered: Bool`,
  `isReady: Bool`. Same file: `static ShareRequest.coachPage(_ link: URL, coachID: String) -> ShareRequest`
  (`ShareRequest` is `lily/Core/UI/Interfaces/SharePresenting.swift`'s,
  [`../../../Core/UI/Interfaces/EGM.md`](../../../Core/UI/Interfaces/EGM.md))
  [`lily/Features/Coaches/Models/CoachPageShare.swift:ShareRequest.coachPage(_:coachID:)`].
- `[lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm]` (2026-12-13, the corrections round): a
  `nonisolated struct`, `Equatable, Sendable`. `var isPresented = false`; `mutating paneChanged(to pane:
  CoachesSegment)` [`lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm.paneChanged(to:)`].
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:)]` (2026-12-15, the last
  wave): in a `nonisolated extension Booking` of the question's file, `func standsAs(_ asked: Booking) ->
  Bool`.
  (Superseded 2026-12-18, the fixes before the merge: `func standsAs(_ asked: Booking, about word: BookingWord =
  .booking) -> Bool`; a call without the word still compiles and means `.booking`.)
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.storedMeetingPoint]` (2026-12-15, the last wave):
  `var storedMeetingPoint: String?`, set by `init(coach:)` to the stored coach's meeting point and never on
  the wire; in the editing extension, computed `meetingPointIsTyped: Bool`
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.meetingPointIsTyped`]. `pickArea(_:)`
  and `hasSameContent(as:)` keep their signatures.
- `[lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.dragged(to:sent:held:)]`
  (2026-12-15, the last wave): `mutating func dragged(to stand: Stand, sent: Bool, held: Bool = false) ->
  Bool`; the two-argument call of 2026-12-13 still compiles and means `held: false`.
- `[lily/Features/Coaches/Models/SentRequest.swift:SentRequest]` (2026-12-16, the improvements round: the
  request's sheet): `nonisolated enum SentRequest: Hashable, Sendable` with `case session(id: String)` and `case
  pack(id: String)`, and `func section(waiting: [Booking], packs: [String]) -> SessionsLandingSection?`.
  `nonisolated enum SessionsLandingSection: Hashable, Sendable` with `case packs` and `case waiting`. Made by
  what stands on a request's sheet (`RequestSheetStanding.sentRequest(of:)`,
  [`../Interfaces/EGM.md`](../Interfaces/EGM.md)), handed on by the sheet's host
  ([`../State/EGM.md`](../State/EGM.md)), kept by the navigation until the pane has shown the card
  (`lily/Core/Navigation/AppNavigation.swift`), and read by `MySessionsView`
  ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Models/SentRequest.swift:SentRequest.section(waiting:packs:)`,
  `lily/Features/Coaches/Models/SentRequest.swift:SessionsLandingSection`].
- `[lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy]` (2026-12-18, the fixes before the merge: a word
  is given only on what was asked): four `nonisolated` values, each `Equatable, Sendable`. `struct BookingCopy` with
  `let booking: Booking` and `let stay: Int` (superseded the same day, after the last review: `let stay: Int?`, `nil`
  for a copy the screen was handed and has not read itself, and `func isNoOlder(than stay: Int) -> Bool`; the entry so
  dated under Invariants). `enum BookingStanding` with `case stands(Booking)`, `case moved(Booking)`, `case gone` and
  `case unread`. `struct BookingsRead` with `let bookings: [Booking]` and `let stay: Int`. `struct BookingStamps`,
  made empty (`BookingStamps()`), with `mutating func listRead(in stay: Int)`, `mutating func bookingRead(_ bookingID:
  String, in stay: Int)` and `func stay(of bookingID: String) -> Int`; what it keeps is private. Read and made by the
  rule's two protocols and their conformers ([`../Interfaces/EGM.md`](../Interfaces/EGM.md), `BookingHolding` and
  `BookingWordGating`; [`../Implementations/EGM.md`](../Implementations/EGM.md), `BookingWordGate`), by the bookings
  store ([`../State/EGM.md`](../State/EGM.md)) and by the session page's and the Coaching pane's models
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/BookingStanding.swift:BookingStanding`,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingsRead`,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps`].
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:BookingWord]` (2026-12-18, the fixes before the merge):
  `nonisolated enum BookingWord: Equatable, Sendable` with `case booking` and `case proposal`. In a `nonisolated
  extension SessionConfirmation` of the same file, `var word: BookingWord`. And in the file's `nonisolated extension
  Booking`, `func standsAs(_ asked: Booking, about word: BookingWord = .booking) -> Bool`, in place of `standsAs(_:)`
  [`lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionConfirmation.word`,
  `lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:about:)`].
- `[lily/Features/Coaches/Models/WrittenName.swift:WrittenName]` (2026-12-18, the fixes before the merge: the approve
  invitation's usual text): `nonisolated struct WrittenName: Equatable, Sendable`. `init?(_ name: String)`, `nil` for
  a name with no letter or digit to go by (since the same day, after the last review, also for one whose first part is
  a single letter), and `func stands(in line: some StringProtocol) -> Bool`; what it keeps (the name whole and its
  stem, both folded) is private. It reads a text's words through `StringProtocol.words`
  (`lily/Core/Foundation/String+Word.swift`, [`../../../Core/Foundation/EGM.md`](../../../Core/Foundation/EGM.md)) and
  two knobs, `static let nameStemsWholeUpTo = 3` and `static let nameEndingLimit = 3`, in a `nonisolated extension
  AppConfig.Coaches` [`lily/Features/Coaches/Models/WrittenName.swift:WrittenName.stands(in:)`,
  `lily/Config/AppConfig+CoachInvitation.swift:nameStemsWholeUpTo`,
  `lily/Config/AppConfig+CoachInvitation.swift:nameEndingLimit`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation]` (2026-12-18, the fixes before the merge):
  `let name: String?` and `let when: [String]` stand where `let particulars: [String]` stood, and the memberwise init
  is `init(greeting: String, name: String?, when: [String], usualText: String?)`. `init(booking:usualText:format:)`
  keeps its signature and hands on the booker's first name as `name` and the spelled day and the time as `when`.
  `usualPart` and the other five computed members keep their signatures. Private: `ownLines(of written: String) ->
  [String]`, `withoutGreeting(_ line: Substring) -> String?` and `saysWhomOrWhen(_ line: String) -> Bool` (it took a
  `Substring`)
  [`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.init(greeting:name:when:usualText:)`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.ownLines(of:)`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]` (2026-12-18, the fixes before the merge:
  requests and packs): `nonisolated struct BookingRequest: Hashable, Sendable, Identifiable`, the conformance on the
  declaration, with `let id: String` and `private(set) var clientBookingId: String`; the extension that made a request
  `Identifiable` by its `clientBookingId` is gone. The one init keeps its signature
  (`init(coachID:offer:startsAt:note:clientBookingId:packID:)`) and gives `id` the `clientBookingId` it is handed.
  New: `func askedAnew() -> BookingRequest` [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id`,
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.askedAnew()`].
- `[lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.Kind]` (2026-12-18, the fixes before the merge: the
  timeline's wording): `case awaitingBooker`, between `awaitingAnswer` and `confirmed`.
  `SessionTimeline.steps(for:role:now:)` and `SessionStep.title(for:role:)` keep their signatures; one private helper
  is new, `static func awaited(for booking: Booking, now: Date) -> SessionStep.Kind`. The copy:
  `AppBranding.Coaches.SessionPage.awaitingClient(_ client: String) -> String` is new (the key `Waiting for %@'s
  answer (client)`), and `confirmed(by:)` and `confirmedByYou` are gone from `lily/Config/AppBranding+Session.swift`
  with the catalog's keys "Confirmed by %@" and "Confirmed by you". Both waiting steps carry the identifier
  `session-step-waiting` [`lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.awaited(for:now:)`,
  `lily/Config/AppBranding+Session.swift:awaitingClient`,
  `lily/Config/AccessibilityIdentifiers+Session.swift:sessionPageStep`].
- `[lily/Features/Coaches/Models/Coach.swift:Coach.avatar]` (2026-12-22, photos): two more stored properties,
  `var avatar: RemotePhoto?` (the photo of the coach's account, drawn in their circle; absent when they have none)
  and `var photos: [CoachPhoto] = []` (the coach's photos in the order they set; the first is the cover), both
  among the coding keys; and `func holding(_ photos: [CoachPhoto], avatar: RemotePhoto?) -> Coach`, the
  coach holding these photos under this circle (the circle has no default: a caller says which, or none). The memberwise `init` does not take them
  [`lily/Features/Coaches/Models/Coach.swift:Coach.photos`, `lily/Features/Coaches/Models/Coach.swift:Coach.holding(_:avatar:)`].
- `[lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto]` (2026-12-22, photos): `nonisolated struct CoachPhoto:
  Identifiable, Hashable, Codable, Sendable`: `id`, `url: URL`, `thumbUrl: URL`, `width: Int`, `height: Int`;
  `var photo: RemotePhoto`, `var aspect: CGFloat`, `func longestSide(filling size: CGSize) -> CGFloat`. In the
  same file the two bodies:
  `AddCoachPhotoPayload: Encodable, Hashable, Sendable { uploadId, width, height }` (`POST /api/me/coach/photos`)
  and `CoachPhotoOrderPayload: Encodable, Hashable, Sendable { photoIds: [String] }` (`PUT /api/me/coach/photos`)
  [`lily/Features/Coaches/Models/CoachPhoto.swift:AddCoachPhotoPayload`,
  `lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhotoOrderPayload`].
- `[lily/Features/Coaches/Models/PendingCoachPhoto.swift:PendingCoachPhoto]` (2026-12-22, photos): `struct
  PendingCoachPhoto: Identifiable` (main-actor: it holds a `UIImage`): `let id: UUID`, `var state: State`,
  `var preview: UIImage?`; `enum State: Equatable { case uploading(Double), failed, ready }`.
- `[lily/Features/Coaches/Models/PhotoLift.swift:PhotoLift]` (2026-12-22, photos): `nonisolated struct PhotoLift:
  Equatable, Sendable`: `let id: String`, `var translation: CGSize = .zero`;
  `func target(at point: CGPoint, among ids: [String], frames: [String: CGRect]) -> String?`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachPhotoStep]` (2026-12-22, photos): `nonisolated enum
  CoachPhotoStep: Hashable, Sendable { case library, camera }`, what the page of a coach's photos pushes to take
  a new one; and `CoachingDestination.photos`, the coach's photos behind the profile editor's row
  [`lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk(photos:)]` (2026-12-22, photos): three
  more cases, `photos` (a step), `photoLibrary` and `photoCamera` (the pages the step pushes over itself), and
  `static func walk(photos: Bool) -> [CoachWizardStep]` in the place of `static let walk`.
- `[lily/Features/Coaches/Models/CoachReview.swift:CoachReview]` since 2026-12-25 (superseding the entry that lists
  `authorId` and `replacingAuthor(_:with:)`): `id`, `coachId`, `authorName`, `authorDeleted?`, `stars`, `tags`,
  `text?`, `offerName`, `createdAt`, `mine?`; `isMine` (`mine ?? false`), `isAuthorDeleted`, `shownTags`,
  `read(signedIn:)`. The wire's `authorId` is not read (the backend sends it empty and may drop it).

- **2026-12-25** (review findings LA2-01, LA3-01). `PendingScheduleEdits`
  (`lily/Features/Coaches/Models/PendingScheduleEdits.swift:PendingScheduleEdits`): `nonisolated struct:
  Equatable, Sendable`; nested `Edit` (`id`, `week`, `day`, `base`); `edits`, `holds(_:)`, `applied(to:of:)`,
  `mutating add(_:in:over:) -> Edit`, `remove(_:)`, `removeEdits(of:notStandingOn:) -> [Edit]`.
  `CoachSchedule.replacing(_ day: ScheduleDay) -> CoachSchedule` (same file). `CoachSlot.canBeAskedFor(_
  startsAt: Date, at moment: Date) -> Bool` (`lily/Features/Coaches/Models/CoachSlots.swift:CoachSlot.canBeAskedFor`).
  `StartsOccasion<Key: Hashable>` of `key` and `isActive` (`lily/Features/Coaches/Models/StartsOccasion.swift:StartsOccasion`).

- **2026-12-26.** `struct PageReadStarts` with `note(_:at:)`, `applied(to:at:) -> [Coach]`, `reset()`
  [`lily/Features/Coaches/Models/PageReadStarts.swift:PageReadStarts`]; `CoachRating.removing(stars:) -> CoachRating`
  [`lily/Features/Coaches/Models/CoachRating.swift:CoachRating.removing(stars:)`].

## Invariants

- `[lily/Features/Coaches/Models/ClockTime.swift:ClockTime.init(minutes:)]`: clamped into `0...1440`, so arithmetic
  never leaves the day. `init?(wireText:)` reads two digits, a colon, two digits, up to `24:00` (an interval's end),
  and nothing else; a wire value that is not one fails the decode.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.init(wireText:)]`: a date that exists, four-two-two
  digits. `weekday`, `adding(days:)` and `days(until:)` run in a zone without clock changes and so never depend on
  the device.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.instant(at:in:)]`: the instant a local time shows on
  the day in a zone. `nil` for a time a clock change skips (02:30 on the night the clocks go forward); the first
  occurrence of a time that occurs twice (the night they go back); `24:00` is the next day's start. `start(in:)` is
  midnight, or the first instant after it where a clock change skips midnight.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.moment(of:in:)]`: what an end of an hours interval
  stands for, as Laurel reads one (the plan's 2.3, its L1 note): the same instant where the time exists, the
  moment the clocks jump for a time they skip, the first occurrence of one they repeat, the next midnight for
  `24:00`. Never `nil`.
- `[lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval.isValid]`: `from` before `to`, both on the
  half-hour grid (`AppConfig.Coaches.slotStepMinutes`); `to` may be `24:00`, `from` never. `merged` sorts, joins
  touching and overlapping intervals and drops invalid ones.
  `toggling(_:step:)` opens a closed half hour (joining its neighbours) and closes an open one (splitting the
  interval it cuts through).
- `[lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours.isValid]`: at least one weekday, each in `1...7`
  and named once, and a valid interval.
- `[lily/Features/Coaches/Models/Coach.swift:Coach.init(from:)]`: hand-written only to read a missing `about` as
  empty; every other optional key is read with `decodeIfPresent` and omitted when absent, never `null`. A sport, a
  status, a role or a tag this build does not know still decodes (`WireNamedKind`); a zone name the device does not
  know reads as GMT through `zone`, and the instants still hold. Since 2026-12-11 (Phase 2) `meetingPoint` and
  `invitationText` are two of those optional keys, and `Booking.meetingPoint` a third: an answer of a backend
  that knows none of them decodes with each `nil`, and a coach or a booking encoded again (a snapshot) leaves an
  absent one out. Since 2026-12-13 (the corrections round) `locationName` is one more optional key, on `Coach`
  (`decodeIfPresent`) and on `Booking`: a coach without a venue, and a booking made with one, arrive without
  the key and are encoded again without it, never with `null` or an empty string; `latitude` and `longitude`
  stay required. A build of `6674ffa` or before decodes `locationName` as required and fails on such a coach
  or booking, a whole list with it, which is the roll-out gate (the items of 2026-12-13 at the end of this
  section).
- `[lily/Features/Coaches/Models/Coach.swift:Coach.meetingPoint]` (2026-12-11, Phase 2): where exactly the coach
  meets people at their place ("Clubhouse door, court 3"); absent when none is set (and, since 2026-12-13, the
  corrections round, never there without a venue: the app sends none beside no venue and the backend refuses
  one). It is the coach's to set,
  with the rest of what a save replaces, and anyone's to read. `Booking.meetingPoint` is the coach's as it was
  at the request: `Booking.init(id:coach:bookerId:bookerName:offer:startsAt:note:createdAt:)` copies it with the
  place and the zone, it is a `let`, and no copy-returning function moves it, so a meeting point the coach
  changes later does not reach a booking made before. The models hold the text as it came; a reader that
  draws it leaves a blank one out ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Models/Booking.swift:Booking.meetingPoint`].
- `[lily/Features/Coaches/Models/Coach.swift:Coach.settingInvitationText(_:)]` (2026-12-11, Phase 2):
  `invitationText` is the text the coach usually sends with an approval. Only the caller's own coach carries it
  (`GET` and `PUT /api/me/coach`), and it is absent when none is kept. It has a route of its own (`PUT
  /api/me/coach/invitation`), apart from the save, so `settingInvitationText(_:)` is the one copy that moves
  it: the coach with `text` in its place, or with none for `nil`. The function stores what it is handed and
  neither trims nor judges it; its callers hand it a trimmed text or `nil` (the store after a save that landed,
  [`../State/EGM.md`](../State/EGM.md); the mock's own save, and the mock's read of a coach for anyone but its
  owner, which takes the text off, [`../Implementations/EGM.md`](../Implementations/EGM.md)).
  `read(nextFreeAt:includingHours:)` leaves it as it is. `CoachDraft` has no field for it, so no save sends it
  and `CoachDraft.matches(_:)` does not compare it
  [`lily/Features/Coaches/Models/Coach.swift:Coach.invitationText`].
- `[lily/Features/Coaches/Models/CoachRating.swift:CoachRating.init(distribution:)]` (in `Coach.swift` until
  2026-12-22): `count` is the sum, `average` the
  mean to one decimal with halves up, computed in integers so 4.55 never lands on the wrong side of a binary
  fraction; `nil` while nobody reviewed. `adding(stars:)` ignores stars outside the scale.
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasValidLength]`: within
  `AppConfig.Coaches.offerMinutesRange` on `offerMinutesStep`.
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasSameTerms(as:)]` (2026-12-07, slice Y5): true only for
  an offer with the same `id`, the same `minutes` and the same `price` (two free offers have equal prices, both
  `nil`; a free one and a priced one do not). The name is no term: a renamed offer has the same terms. It is how
  the schedule page tells an edit that lets the choice stand from one that does not
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/Booking.swift:Booking.status(now:)]`: a `pending` booking whose start passed reads
  `expired`, whatever a list loaded earlier says. `canAnswer(now:)` is pending before the start; `canCancel(now:)`
  pending or approved before the start; `holdsTime(now:)` approved, or a request that can still be answered.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.cancelling(by:)]` (2026-12-07, slice Y6a): the status
  becomes `cancelled` and `cancelledBy` the given side, and nothing else moves (until 2026-12-12; since Phase 3
  of that day a time proposed for the booking goes with it: `proposal` becomes `nil`). A cancel is no answer,
  as on the backend: `answeredAt` stays absent on a request withdrawn before an answer and keeps the approval's
  instant on a cancelled session. Only `approving(at:)` and `declining(at:)` stamp `answeredAt` (since
  2026-12-12, Phase 3, `acceptingProposal(at:)` stamps it too, on a request the accepted time approves). Since
  Phase 3 the coach's answer settles a request at its own time: `approving(at:)` and `declining(at:)` drop a
  proposal that stood for it.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.read(by:now:sessionsTogether:)]`: the backend's read rules.
  The status is `status(now:)`. `canReview` is true for the booker alone, of an approved session that ended, not
  reviewed, at most `AppConfig.Coaches.reviewWindow` after its end (the window's last instant included) and,
  since 2026-12-07 (slice Y6a), never for a coach whose account is gone (`coachDeleted` true);
  `sessionsTogether` is the coach's alone. Since 2026-12-12 (Phase 3) a proposed time is left out of the copy
  once it no longer stands at `now` (`standingProposal(now:)`: its start passed, or the booking's own did, or
  the booking is no longer a request or a confirmed session), and nothing else of the booking changes for it;
  the notes are read by both sides as they are stored.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.proposal]` (2026-12-12, Phase 3): a new time one side
  proposed and the other has yet to answer, as the backend sent it; one at a time. It is the stored word, not
  the rule: a list loaded a while ago may still carry a proposal whose time has passed or whose booking has
  started since, so what a screen offers goes by `standingProposal(now:)` and the three rules over it
  (`canPropose`, `mustAnswerProposal`, `canWithdrawProposal`), never by `proposal != nil`. `notes` is what
  the coach wrote after the session, for both sides to read, absent
  until then. Both keys are optional on the wire both ways: a booking from a backend without them decodes as
  before, and one without them encodes neither key
  [`lily/Features/Coaches/Models/Booking.swift:Booking.notes`].
- `[lily/Features/Coaches/Models/Booking.swift:Booking.proposing(_:)]` (2026-12-12, Phase 3): the booking with
  `proposal` set and nothing else moved: it keeps its time and its status while the answer is awaited. A
  proposal already on the booking is replaced; that there is one at a time is the repository's rule, not the
  copy's ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Models/Booking.swift:Booking.acceptingProposal(at:)]` (2026-12-12, Phase 3): the
  proposed time taken. `startsAt` and `endsAt` become the proposal's, the proposal is gone, and a `pending`
  booking becomes `approved` with `answeredAt` the given instant, since the accepted time is the request's
  answer; an `approved` one keeps the approval and the `answeredAt` it had. Without a proposal the booking is
  returned unchanged.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.droppingProposal()]` (2026-12-12, Phase 3): the
  proposal declined or withdrawn: `proposal` becomes `nil` and the booking keeps its time, its status and
  everything else.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.writingNotes(_:at:)]` (2026-12-12, Phase 3): the notes
  as a save stores them: the draft's summary trimmed and its homework trimmed, or none when it is blank. The
  first save stamps `writtenAt` with the given instant and leaves `updatedAt` absent; a later one keeps the
  first `writtenAt` and sets `updatedAt` to its own instant. The copy judges nothing: who may write, and
  when, is `canWriteNotes(as:now:)` and the repository's.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.removingNotes()]` (2026-12-12, Phase 3): the notes
  taken down: `notes` becomes `nil`, so both parts and both times go, and notes written afterwards are first
  notes again (a new `writtenAt`, no `updatedAt`).
- `[lily/Features/Coaches/Models/BookingProposal.swift:BookingProposal]` (2026-12-12, Phase 3): decoded as the
  backend sends it, synthesized `Codable`, every field required inside a proposal. The session would keep its
  length: `endsAt` is the proposed start plus the booking's own length, and nothing here recomputes it. `by`
  says who proposed, a `BookingRole`, so a side a newer backend names is kept by name and the proposal still
  decodes; that side may withdraw it and the other answers it. `id` is the backend's and tells one proposal
  of a booking from the next: it is what an accept or a decline names
  ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
- `[lily/Features/Coaches/Models/BookingProposal.swift:BookingNotes]` (2026-12-12, Phase 3): what the coach
  wrote after a session, for both sides to read: `summary`, what was worked on, always there; `homework`, what
  to do before the next one, absent when there is none; `writtenAt`, when the notes were first saved;
  `updatedAt`, absent until they are edited. Synthesized `Codable`: the two optional parts are omitted when
  absent, never `null`.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.standingProposal(now:)]` (2026-12-12, Phase 3):
  the proposal while it can still be answered, and `nil` otherwise: when the booking carries none, once the
  proposed start is not after `now`, and once the booking can no longer be cancelled (`canCancel(now:)`: it is
  no longer a request or a confirmed session, or its own start is not after `now`). So a proposal stands
  until its own start or the booking's, whichever comes first, to the second. `proposal` itself is left as
  the backend sent it. The three rules about a proposal below, the lists, the cards and the grid go by this,
  so a proposal that lapsed on a list loaded earlier is offered to nobody and leaves room for another.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.canPropose(as:now:)]` (2026-12-12, Phase 3):
  either side of a confirmed session (`approved`) and the coach of a request (`pending`), before the
  booking's start and while no proposal stands. False for the person who booked a request, which is the
  coach's to move; for any other status, a status this build cannot name included; for a side that is neither
  the booker nor the coach; once `now` reaches the start; and beside a standing proposal, whoever made it.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.mustAnswerProposal(as:now:)]` (2026-12-12,
  Phase 3): the side that did not propose accepts or declines: true when a proposal stands and `role` is not
  the side that made it. A side this build cannot name answers nothing, and a proposal by such a side is
  nobody's to answer here: false for both.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWithdrawProposal(as:now:)]` (2026-12-12,
  Phase 3): the side that proposed may take its proposal back while it stands: true when a proposal stands
  and `role`, a side this build can name, is the one that made it.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWriteNotes(as:now:)]` (2026-12-12, Phase 3):
  the coach, of a confirmed session, once it has ended (`endsAt` not after `now`, to the second), while the
  account of the person who booked is still there (`isBookerDeleted` false): the backend takes nothing more
  about someone who left. It is the rule for the first notes and for an edit of the ones that stand alike, and
  it has no end: there is no window after the session. False for the person who booked, for any other side,
  and for a booking that is not `approved`.
- `[lily/Features/Coaches/Models/BookingProposal.swift:Booking.heldHalfHours(now:)]` (2026-12-12, Phase 3):
  the half hours the booking keeps from other people at `now`, each by the instant it begins: its own while
  it holds its time (`holdsTime(now:)`), followed by the proposed ones while the proposal stands
  (`proposedHalfHours(now:)`, none without one), each set by `SlotCalendar.halfHours(from:minutes:)` over the
  offer's length. A request past its start and a cancelled booking hold neither. `holdsTime(in:now:)` is
  whether the booking keeps time inside a range of instants: it holds its time and either its own start or
  its standing proposal's lies in the range, so a coach's schedule of the proposed date lists the booking
  although its own start is another date's. The mock's calendar and schedule are built on the three
  ([`../Implementations/EGM.md`](../Implementations/EGM.md))
  [`lily/Features/Coaches/Models/BookingProposal.swift:Booking.proposedHalfHours(now:)`,
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.holdsTime(in:now:)`].
- `[lily/Features/Coaches/Models/CoachReview.swift:CoachReview.init(from:)]`: hand-written only to read missing
  `tags` as none. `shownTags` leaves out a tag this build cannot name.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.issues]`: mirrors the backend's limits: a headline of
  1 to 80 characters, an about of at most 1,000, one to three sports, one to six offers each with a name of 1 to 60
  characters and a valid length, a place with an address and a spot on the map whose name as it travels
  (`composedLocationName`) is at most 120, since 2026-12-11 (Phase 2) a meeting point of at most 120 code points
  (`meetingPointIssues`, below), valid weekly rules, at most fourteen of them (none is allowed: a coach
  who opens single dates only). Lengths are `wireLength` of the trimmed text, but for the meeting point's, which
  is counted in code points. The issues come in the order the
  wizard's pages ask: the sports, the two texts, the offers, the place, since Phase 2 the meeting point after
  it, the hours. `matches(_:)` compares exactly
  what `SaveCoachPayload` would send with what a coach holds, the place name as composed and, since Phase 2, the
  meeting point as `trimmedMeetingPoint` (a blank field against a coach with none), and is false without a
  spot. Since 2026-12-08 (slice Y7) these are the rules of the coach's route alone: the name is not that route's,
  so `issues` never holds one of the three name cases (a draft with a blank name has no issue here) and
  `matches(_:)` does not compare the name; `nameIssues` judges it. Since 2026-12-13 (the corrections round) the
  place's part reads otherwise: a spot the coach chose is required (the area), a venue's name is optional and at
  most 120 as it travels (`venueName`, trimmed; nothing is composed), a named venue needs a spot chosen as a
  venue's, and the meeting point is judged only with a venue. The order is the sports, the two texts, the
  offers, `areaIssues`, `venueSpotIssues`, `venueIssues`, `meetingPointIssues`, the hours. `matches(_:)`
  compares the venue's name as `trimmedVenueName` against `Coach.venueName` and the spot by
  `isStored(_:as:)`, not by equality (the items of 2026-12-13 at the end of this section).
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues]` (2026-12-08, slice Y7): what the name
  the coach is listed under breaks, at most one issue. `.nameIsPlaceholder` when the trimmed name is exactly
  `AppConfig.DisplayName.backendDefault` ("Player"), the name every account starts under: the backend never
  lists a coach under it (`DISPLAY_NAME_REQUIRED`) and judges that name exactly, so the same letters in another
  case are a name. Otherwise the profile's own rule, `DisplayNameDraft(text:).issues`, mapped case by case:
  `.nameMissing` for a blank name, `.nameTooLong` for a trimmed name of more than the upper bound of
  `AppConfig.DisplayName.length` (32), counted in code points as the profile counts them, not by `wireLength`
  as the route's texts are. `displayName` is never on the route's wire: `SaveCoachPayload` has no key for it,
  and the name reaches the backend through the profile's rename ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  `trimmedDisplayName` is the name without the spaces around it: what the placeholder rule compares and what
  the editor hands to the rename
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedDisplayName`,
  `lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft.issues`,
  `lily/Config/AppConfig+Profile.swift:backendDefault`].
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.placeIssues]` (gone by 2026-12-15) (2026-12-07, slice Y4): the place is
  kept by the rules every create draft shares (`PlacePickingDraft`,
  [`../../Events/Models/EGM.md`](../../Events/Models/EGM.md)). `.placeNameMissing` is a blank address
  (`trimmedLocationName`, the detail line never stands in for it); `.placeNameTooLong` judges the composed name,
  so the detail line counts against the limit. Without a spot the issue is `.coordinateMissing`; with one, a
  non-blank address whose place was not chosen (`placeChosen` false) is `.placeNotChosen`, and never both. A
  place is chosen by a spot set on the map (`pickSpot(_:)`, which also forgets the suggestion) or by a tapped
  suggestion whose name still reads in the field (`apply(_:)`); typed text alone never counts, so a position a
  flow proposed under a typed name does not pass, and rewording a suggestion's name drops the choice. A blank
  address beside an unchosen spot is `.placeNameMissing` alone. `composedLocationName` is the trimmed address,
  then the trimmed detail after a comma when there is one, and empty without an address. `spotPickedOnMap` and
  `suggestedName` never reach the wire. Since 2026-12-11 (Phase 2) `placeIssues` is internal (`private` until
  then) and is the place's name and spot alone: it never holds `.meetingPointTooLong`. (Superseded 2026-12-13,
  the corrections round: `placeIssues`, `.placeNameMissing`, the detail line and `composedLocationName` are
  gone from the coach's draft. The picking rules above are `CoachAreaDraft`'s now, and the draft judges the
  place in three parts, `areaIssues`, `venueSpotIssues` and `venueIssues`; see the items of 2026-12-13 at the
  end of this section.)
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.meetingPointIssues]` (2026-12-11, Phase 2):
  `meetingPoint` is where exactly the coach meets people at the place, as typed; a blank one is none. Its one
  rule is its length: `.meetingPointTooLong` when the trimmed text holds more than
  `AppConfig.Coaches.meetingPointLimit` (120) code points (`codePointCount`, as the backend counts it: an emoji
  is one and the spaces around the text none), and nothing otherwise, a blank field included. The issue stands
  apart from the place's own because its line stands under its own field: the place page's hint reads
  `placeIssues`, the field's line `meetingPointIssues` ([`../Views/EGM.md`](../Views/EGM.md)). `issues` holds it
  between the place's issues and the hours'. `trimmedMeetingPoint` is the text as it is stored and sent, `nil`
  for a blank one, which the wire leaves out. The field counts in `hasSameContent(as:)` as every field but the
  place's two bookkeeping ones does, so a typed meeting point is something to save
  [`lily/Config/AppConfig+CoachContact.swift:meetingPointLimit`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedMeetingPoint`]. Since 2026-12-13 (the
  corrections round) a meeting point goes only with a venue: `trimmedMeetingPoint` is `nil` while
  `trimmedVenueName` is, whatever the field holds, so without a venue it is neither sent nor judged
  (`meetingPointIssues` counts `trimmedMeetingPoint`), and one typed beside no venue on both sides is no
  content to `hasSameContent(as:)`. The place page's own hint reads `areaIssues`; `issues` holds the meeting
  point's issue between the venue's and the hours'.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.init(coach:)]` (2026-12-07, slice Y4): the stored
  coach for an edit. `locationName` is the stored name whole (a detail it carries stays part of the address) and
  `locationDetail` starts empty; `spotPickedOnMap` is true and `suggestedName` `nil`, since the stored spot is
  the coach's choice: the draft starts without a place issue and a reworded address keeps the spot.
  `weeklyHours` are the coach's, or none when the coach carries none (only the caller's own coach does).
  `init(timeZone:)` is an empty, listed draft in the given zone, the device's by default, with no spot and
  nothing chosen. Since 2026-12-08 (slice Y7) `displayName` starts empty in both, and `init(coach:)` does not
  take the stored coach's: the name is the profile's to give, and the editor fills it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-11 (Phase 2) `init(coach:)` fills
  `meetingPoint` with the stored coach's, empty where the coach has none, and `init(timeZone:)` starts with an
  empty one; a draft made from a coach whose meeting point is then emptied no longer `matches(_:)` that coach,
  so clearing it is a change a save lands. Since 2026-12-13 (the corrections round) the place is filled
  otherwise: `area` is `CoachAreaDraft(stored: coach.coordinate, hasVenue: coach.venueName != nil)`, a spot that
  reads as chosen and pins a venue only for a coach stored with one; `venueName` and `storedVenueName` are the
  stored coach's venue (an empty field and `nil` for a coach without one); there is no `locationName`,
  `locationDetail`, `spotPickedOnMap` or `suggestedName` on the draft.
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.toggle(_:)]` (2026-12-07, slice Y4): the
  edits the wizard and the editors behind the dashboard share, one rule each. A tap on a chosen sport lets it
  go; another sport joins the end while `canAddSport` (fewer than the upper bound of
  `AppConfig.Coaches.typesRange`, three); a tap past the limit does nothing. `put(_ offer:)` replaces the offer
  with the same id in place, so a full list still takes an edit; an offer with a new id joins the end while
  `canAddOffer` and is dropped otherwise. `canAddOffer` and `canAddRule` are the lists' own `hasRoom`: fewer
  offers than the upper bound of `AppConfig.Coaches.offersRange` (six), fewer rules than `maxWeeklyRules`
  (fourteen). The two list forms are what a screen that holds the stored lists, not a draft, asks (the Offers
  page, the coach's schedule), so the limit is written once
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:hasRoom`]. `removeOffer(id:)` runs only while `canRemoveOffer`
  (more than the lower bound of `offersRange`, one): a coach keeps at least one offer, and an id the list does
  not hold removes nothing [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.put(_:)`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.removeOffer(id:)`].
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.put(_:at:)]` (2026-12-07, slice Y4): a
  saved rule takes the place of the rule at `index` when the list has that index and joins the end otherwise (a
  `nil` index, or one the list does not have); the list is then replaced by its `normalized` form, so what it
  shows is what a day gets. It does not ask `canAddRule`, on purpose: how many rules there may be is judged of
  the normalized result, by the draft's `issues` (`.tooManyHoursRules`), because a rule that merges into
  another adds none and one that cuts across two can add several; `canAddRule` is for the caller's Add row.
  `removeRule(at:)` removes the rule at an index the list has and nothing otherwise; it does not normalize.
  `normalized` reads, for each ISO weekday of `AppConfig.Coaches.weekdays`, the day's merged hours
  (`hours(onWeekday:)`, which drops invalid intervals), and answers one rule per distinct interval naming every
  weekday that has it, Monday first, the rules ordered by their first weekday, then their start, then their
  end. Hours the backend would refuse and a weekday outside the week say nothing and fall away, so a rule with
  invalid hours, or one that names no real weekday, is gone, and one that names a real weekday beside one that
  is none keeps the real one; a weekday named twice counts once. A normalized list normalizes to itself.
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.hasSameContent(as:)]` (2026-12-07, slice
  Y4): equal once `spotPickedOnMap` and `suggestedName` are taken from the other draft; every other field counts,
  `locationDetail` and `listed` included and, since 2026-12-08 (slice Y7), `displayName`, untrimmed. It is how an
  edit brought back to the stored coach reads as nothing to save, and how a changed name alone is something to
  save ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-13 (the corrections round) what is taken
  from the other draft is everything that never reaches the wire: the whole `area` but its spot (the words that
  found it, how it was chosen), `storedVenueName` and `suggestedVenueName`, and the meeting point where neither
  draft names a venue (since 2026-12-15 also `storedMeetingPoint`: whose words the meeting point is, is no
  content). The area's spot, the venue's name and every other field count.
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.issues]` (2026-12-07, slice Y4): in the
  order the page shows its fields: `.nameMissing` for a blank name, `.nameTooLong` past the upper bound of
  `AppConfig.Coaches.offerNameLength` (60, `wireLength` of the trimmed name), then at most one of the price's:
  `.priceUnreadable` for text that is not blank and not an amount (`Price.parseAmount(_:locale:)` in the draft's
  `locale`), else `.priceOutOfRange` for an amount `Price.isAcceptable(amount:)` refuses. An empty field and a
  zero are no issue: `isFree` is no amount, or one at or under zero. The length is never an issue here.
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.offer]` (2026-12-07, slice Y4): `nil`
  while any issue stands (since 2026-12-12, Phase 4, also while any of `packIssues` stands, and the offer it
  answers carries `storedPacks`); otherwise the offer under the draft's `id` with the trimmed name, no price when free
  and the amount in `currencyCode` otherwise, and the length on the backend's step and inside its range (the
  private `clampedMinutes`: rounded to `AppConfig.Coaches.offerMinutesStep`, clamped into
  `offerMinutesRange`), whatever `minutes` holds. `sliderMinutes` reads that same clamped length and writes the
  rounded value into `minutes`. `id` and `locale` are `let`s: a new offer's id is chosen once
  (`CoachOffer.newID()`), an edited offer keeps its own, so a booking's snapshot still names its offer.
  `init(offer:currencyCode:locale:)` takes the currency of the stored price when the offer carries one and the
  given one otherwise, and seeds `priceText` through `Price.inputText(_:locale:)` only for a price that is not
  free, so the text and its amount agree and a free offer starts with an empty field
  [`lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.init(offer:currencyCode:locale:)`].
- `[lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.rule]` (2026-12-07, slice Y4): `issues` are
  `.daysMissing` without a day and `.endNotAfterStart` when `to` is not after `from`. `rule` is the stored form,
  its weekdays ascending, and `nil` while an issue stands or the rule is not `WeeklyHours.isValid` (a time off
  the half-hour grid). `starts` is every step of `AppConfig.Coaches.slotStepMinutes` from midnight to the last
  one before the day's end; `ends` every step after `from`, up to and including `24:00`. `setStart(_:)` sets
  `from` and, when the end is no longer after it, moves `to` an hour past the start, never past the day's end
  (`ClockTime` clamps). `toggle(day:)` picks a day or lets it go. A draft built without arguments is the rule a
  coach is offered first, working days from morning to late afternoon: its `rule` equals
  `WeeklyHours.firstOffered`, both read from `AppConfig.Coaches.firstRuleDays` and `firstRuleHours`
  [`lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.setStart(_:)`,
  `lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]`: `clientBookingId` is a `let`: editing
  the start or the note never changes it. `describes(_:)` is true for the stored booking of the same coach,
  offer, start and trimmed note. `id` (2026-12-07) is `clientBookingId`, so a request is one sheet's item
  whatever is typed into it: an edited note does not make it another item
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.agrees(with:)]` (2026-12-07, slice Y5): a
  request is made for one offer and keeps that offer's terms as the person saw them: `offerID`, `minutes` and
  `price` are `let`s set from the offer in `init`, so a request never changes its offer; another offer is another
  request. `agrees(with:)` is true only for an offer with the request's `offerID`, `minutes` and `price` (`nil`
  for a free offer on both sides); the offer's name is no term. `describes(_:)` now reads: the booking's id is
  the request's `clientBookingId`, its coach is the request's, the request `agrees(with:)` the booking's
  snapshot offer, and the start and the trimmed note are equal (since 2026-12-12, Phase 4, and so is the
  pack: `booking.packId == packID`). That is how a replay is told from a reused id:
  the same id with another length or price is not this request
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes`]. Since 2026-12-12 (Phase 3) a
  booking's start can move, so the start compared is `askedStart` when the caller gives one, the start the
  booking was first asked for, and the booking's own `startsAt` otherwise
  (`describes(_:askedFor:)`): a session that moved to a proposed time since is still the request for the
  start it was asked for, and a request for the time it moved to is not. Its one caller in the app is the
  mock, which passes the start it kept when a proposed time was first accepted
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft.isValid]`: stars `1...5`, at most four tags each
  named once, a text of at most 600 characters. `toggle(_:)` never goes past four.
- `[lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload]`: trimmed strings; a blank `about`, a blank
  note, no tags and a blank review text are omitted, never sent as `null` or empty. `init?(draft:)` is `nil`
  while the draft has no spot. Since 2026-12-07 (slice Y4) the `locationName` it sends is the draft's
  `composedLocationName`, the address with the detail line after a comma, and the mock stores the same name
  (`Coach.saving(_:at:named:)`), so a coach read back holds what was sent and `CoachDraft.matches(_:)` holds
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`]. The body has no key for the coach's
  name (2026-12-08, slice Y7): `CoachDraft.displayName` stays on the device. Since 2026-12-11 (Phase 2) the
  body carries `meetingPoint`, the draft's `trimmedMeetingPoint`, and leaves the key out for a blank one, never
  `null`; the route replaces everything a coach may set, so a save without the key leaves the coach with no
  meeting point. `init?(draft:)` judges nothing: a meeting point over its limit still makes a payload, and
  callers ask the draft's `issues` first. The usual invitation has no key here; it travels as
  `CoachInvitationPayload`. Since 2026-12-13 (the corrections round) `locationName` is `String?`, the draft's
  `trimmedVenueName`: a coach without a venue sends no `locationName` key at all (omitted, never `null` or
  empty), and with it no `meetingPoint`; `latitude` and `longitude` are always sent, the area's spot as the
  draft holds it, and the backend keeps the spot of a coach without a venue coarse. Nothing is composed any
  more: the coach's draft has no detail line.
- `[lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)]` (2026-12-08, slice Y7; it was
  `saving(_:at:)`): the owner's save as the mock applies it. Everything a coach may set is the draft's, trimmed
  as the payload trims it, with `availableDays` read off the draft's weekly hours; the id, `deleted`, the
  rating, the session count and the creation stay; `nextFreeAt` is left to the read. The name is `name` when
  one is given, the account's as it stands at the save, and stays the stored one for `nil`, the default. It
  never reads `draft.displayName`. Since 2026-12-11 (Phase 2) the meeting point is the draft's
  `trimmedMeetingPoint`, a blank one being none, and `invitationText` stays as the coach holds it: the usual
  invitation is not the save's to set. Since 2026-12-13 (the corrections round) the venue is the draft's
  `trimmedVenueName`, a blank one being none, the meeting point is kept only with a venue, and the spot is not
  `coordinate` as handed in but `draft.storedSpot(coordinate)`: a venue's spot as it came, an area's rounded to
  `AppConfig.Coaches.areaDecimals`, as the backend keeps it
  [`lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)`].
- `[lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome]` (2026-12-08, slice Y7): how a save of
  the caller's coach ended. `.stored(Coach)`: the backend holds the coach as it answered. `.nameRequired`: the
  backend wants the account to have a display name of its own first (`DISPLAY_NAME_REQUIRED`); the failure was
  reported. `.existing(Coach)`: a create for a caller who turned out to be a coach already; nothing was sent,
  nothing is reported, and the value is the coach they have (a case of its own within slice Y7: `.notStored`
  covered it at first, and no longer does). `.notStored`: nothing was stored, and whoever found out reported
  why. `coach` is the stored coach of `.stored` and `nil` for the other three, `.existing` included, whose
  coach is read off the case: a caller that only asks whether the save landed reads `coach` as it read the
  earlier `Coach?`. Which case is answered when is the answerer's rule: the store's
  ([`../State/EGM.md`](../State/EGM.md)) and the editor's, which also answers `.notStored` for a draft it did
  not send ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome.coach`,
  `lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome.existing`].
- `[lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload]` (2026-12-07, slice Y5): the body
  carries the offer as the person saw it: `minutes` always, `price` only for an offer that has one (a free offer
  sends no `price` key, never `null`), both copied from the request, beside `clientBookingId`, `offerId`,
  `startsAt` and the trimmed note, which is omitted when blank. The backend compares the two with the offer it
  holds and refuses a request for an offer changed since (`OFFER_CHANGED`); the mock mirrors the check
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Models/CoachPayloads.swift:ProposeTimePayload]` (2026-12-12, Phase 3): the body of
  `POST /api/bookings/{id}/proposal` is the proposed start and nothing else: who proposes is the caller, and
  the session keeps its length, so the start is all there is to say.
  `[lily/Features/Coaches/Models/CoachPayloads.swift:ProposalAnswerPayload]`: the body of an accept or a
  decline that names the proposal the caller saw, one key, `proposalId`. Its `init?(proposalID:)` is `nil`
  for `nil`: an answer that names none has no body at all, as before an answer could name one, so there is no
  payload without an id.
  `[lily/Features/Coaches/Models/CoachPayloads.swift:SessionNotesPayload]`: the body of `PUT
  /api/bookings/{id}/notes`, made from the draft: `summary` trimmed, and `homework` trimmed or, when nothing
  but whitespace was written, omitted, never sent as `null`. The payload judges no length: the draft's
  `issues` and the backend do.
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar]`: a date's hours are its override when one exists
  (an empty one closes the day), else the weekly rules of its weekday, merged. A start is free unless it is sooner
  than `minLead` from `now`, later than `horizon` from `now`, or the session overlaps a half hour in `held` (each
  held instant stands for `[instant, instant + step)`, so a session that ends inside a held half hour is refused
  and one that ends as it begins is not). `nextFree` is the first free start within the horizon.
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isOpen(_:minutes:now:)]` (2026-12-12, Phase
  3): whether a booking may move to `start`: after `now` (a start at `now` is none), at or before `now` plus
  `horizon`, and held by nobody. A new time owes no lead, unlike a fresh request: `minLead` is not asked, so
  a start half an hour ahead is too soon for `isFree` and open here; the horizon and the holds are the same
  for both. Neither asks whether `start` is one of the coach's starts: that is `isStart(_:minutes:)`, which
  the caller asks beside it. `isUnheld(_:minutes:)` is the overlap rule alone, which `isFree` and `isOpen`
  share (it was inline in `isFree` until 2026-12-12): no half hour in `held` overlaps the session from `start`
  [`lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.isUnheld(_:minutes:)`].
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.starts(in:on:zone:minutes:stepMinutes:)]`: Laurel's
  rule (the plan's 2.3, its L1 note): the two ends of each merged interval become instants
  (`CalendarDay.moment(of:in:)`) and the starts step `stepMinutes` of real time from the first while the session
  ends by the second. On an ordinary day that is the wall clock's half hours. Berlin, hours 01:00 to 04:00, a
  30-minute session: the night the clocks go forward gives four starts (01:00, 01:30, 03:00, 03:30), the night
  they go back eight (02:00 and 02:30 each twice, an hour apart). A session never spans two intervals.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan.query(in:)]`: the coach's dates from the one the week
  begins on to the one its last instant falls on: seven or eight.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid]`: instants are placed on the day and time of day they show
  in the span's zone (the device's); only instants inside the week are kept; two instants on one cell keep the
  earlier (so of the two passes of a repeated hour the grid offers the first). `rows` are the distinct times of day
  that hold a cell, earliest first, so a zone a quarter hour off gets rows of its own; on the coach's grid the
  editor's rows join them (`EditorRows`, below; until 2026-12-07 a `covering` range added its every step).
  `stepMinutes` (2026-12-07, slice Y6a) is the minutes between two rows that follow each other: the schedule's
  own `stepMinutes` on the coach's grid, `AppConfig.Coaches.slotStepMinutes` when the answer carries none above
  zero and always on the booking grid (the slots answer's `stepMinutes` is not read). On
  the coach's grid the open half hours are `SlotCalendar.starts` of each date's hours for one step, and a booking's
  half hours stand over the open ones,
  `booked` for an approved one and `requested` for a request that still holds time; a booking that holds none
  (`holdsTime(now:)` false) is not drawn. `instant(day:row:)` answers a
  closed cell too, and `nil` for a day outside the week and for a time that day does not have.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell.proposed]` (2026-12-12, Phase 3): on the coach's
  own grid, a half hour the new time proposed for a booking holds until it is answered: nobody else can ask
  for it, and the booking's own half hours stand as they did. `init(schedule:span:now:editor:)` lays three
  layers, each over the one before: the open half hours; then, for every booking of the schedule whose
  proposal stands at `now` (`standingProposal(now:)`), the half hours from the proposed start over the offer's
  length as `proposed`, whoever proposed and whether the booking is a request or a session; then the half
  hours of the bookings themselves, `booked` or `requested`. So a session keeps every half hour of its own
  whatever is proposed for it: where the proposed time overlaps the session's own, only the half hours the
  proposal adds read `proposed`. A proposal that no longer stands holds nothing: its half hours read as the
  hours under them do, open or closed. A booking the schedule lists for its proposed start alone, its own
  start being another week's, marks
  the proposed half hours and nothing else in this week, since only instants inside the span are kept.
  `Cell.booking` answers the booking of a `proposed` cell as of a `requested` or `booked` one, and
  `Cell.startsAt` its instant.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell.waitingBooking]` (2026-12-12, Phase 3): the
  booking a tap on the cell leads to on the Coaching pane, where something about it waits: a `requested`
  cell's, for its answer, and a `proposed` cell's, for the answer to the proposed time. `nil` for a `booked`
  cell, whose session has nothing waiting on that half hour, and for `closed`, `free`, `taken` and `open`.
  The coach's schedule page asks it for a tapped cell (`CoachingScheduleViewModel`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). It does not ask who proposed: a half hour the coach's own
  proposal holds leads to the booking too.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(slots:span:horizon:)]` (2026-12-07, slice Y6a): the
  grid someone booking picks a start from draws only the starts at or before `horizon`, a free one as `free` and
  any other as `taken`. A start past it is left out: its cell reads `closed`, and a day that holds only such
  starts has no cells. A start past the booking horizon is held by nobody, it cannot be asked for yet, and drawn
  as taken it made the coach look booked out. The default, `.distantFuture`, draws every start; the schedule page
  passes `now` plus `AppConfig.Coaches.bookingHorizon` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Two
  slots at one instant keep the first.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(span:)]` (2026-12-10): a week nothing is known of
  yet: the span's seven days, no cell and so no row (`isEmpty`, `hasCells(onDay:)` false for every day). It is
  what the two schedule pages hand `CoachWeekDayHeader` before the week answered, so the head names the days
  from the first frame ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows]` (2026-12-07, slice Y6a): the rows the
  coach's own grid draws beside the ones that hold something, so a closed half hour can be opened by a tap.
  `rows(around:step:)` answers, for a week that holds nothing, every step of `whole` (both ends included), so
  there is something to open. Otherwise it answers the occupied rows, every step up to `margin` minutes before
  and after each of them that stays inside the day (from midnight to the last step before `24:00`), and every
  step of each range in `expanded`; `whole` adds nothing then. `init(schedule:span:now:editor:)` without an
  editor draws only the rows that hold something. The coach's schedule page builds the value from
  `AppConfig.Coaches.scheduleEditorRows` (06:00 to 21:30), `scheduleEditorMargin` (60) and the ranges the coach
  asked to see ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Config/AppConfig+Coaches.swift:scheduleEditorMargin`,
  `lily/Config/AppConfig+Coaches.swift:scheduleEditorRows`].
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.lines(within:)]` (2026-12-07, slice Y6a): the one rule
  both grids draw their rows by: the rows in order, and one `gap` wherever two rows that follow each other are
  two steps or more apart (`row.minutes - stepMinutes >= next`, so a gap's range is never built backwards; rows
  less than two steps apart, which a device a quarter hour off the coach's zone can put beside rows on the half
  hours, follow each other; slice Y6b, where the earlier `row.minutes > next` trapped on such rows). A gap's
  range is the first and the last time of day it leaves out, both
  included: the step after the earlier row to the step before the later one (rows at 09:30 and 16:00 give
  `10:00...15:30`). Without a `range` nothing is marked before the first row or after the last (the booking
  grid). With one, the hours it covers outside the rows are gaps too, since on the coach's grid they can be
  opened: from `range.lowerBound` to the step before the first row when that row is later, and from the step
  after the last row to `range.upperBound` when that step is at or before it. A row outside the range is still a
  line (hours open past the editor's range show once they are open). A grid without rows has no lines, with or
  without a range. The rule takes rows that follow each other to be whole steps apart. The rows that hold a
  cell and the margin's are; the rows of `whole` and `expanded` are counted from those ranges' own lower bounds,
  so they are too only while the device's zone and the coach's differ by a multiple of the step (a device a
  quarter hour off the coach's zone is not handled).
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.isFree(_:)]` (2026-12-07, slice Y3): true only for an
  instant inside the span whose cell, found by the day and time of day the instant shows in the span's zone, is
  `.free` with that very instant. A taken start, an instant the grid holds no start at, a start of another week
  and the later pass of a repeated hour (its cell keeps the earlier instant) are all false. The cell is compared
  by its instant, not by the time it shows, so the zone the grid is drawn in decides only which week an instant
  falls in. It is how a choice made earlier is judged against a newer answer
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasPrevious(at:calendar:)]` (2026-12-12,
  Phase 3): what a page of starts asks of the week it shows, written once for the two pages that draw one
  (the schedule behind "Book a session" and the page of a session's new time; until then the first of the
  two, `CoachScheduleViewModel`, held the three rules itself). The week before can be shown only when this
  week begins after the week that holds `now` on `calendar` does: never a week before the current one.
  `hasNext(at:)`: the week after
  can be shown only when it begins at or before `now` plus `AppConfig.Coaches.bookingHorizon`: never a week
  that begins past the horizon, where nothing could be asked for. `isOnAnotherClock(than:)`: whether a clock
  in `other` shows another time than the week's own zone at either end of the week (its first instant and its
  last second), so a clock change inside the week that makes the two differ on one side counts; the page then
  says whose clock its times are on
  [`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasNext(at:)`,
  `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.isOnAnotherClock(than:)`].
- `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.offered(isCoach:)]` (2026-12-06): the
  segments in declaration order that the private `isOffered(isCoach:)` passes. Since 2026-12-07 `find` and
  `mySessions` are both offered to everyone, a guest too (My sessions asks a guest to sign in,
  [`../Views/EGM.md`](../Views/EGM.md)); since slice Y4 the same day `coaching` is offered only when `isCoach`.
  The answer is `[.find, .mySessions, .coaching]` for a coach and `[.find, .mySessions]` for anyone else, so a
  pane can stop being offered (the caller is a coach no longer) and the root's fallback to Find
  ([`../Views/EGM.md`](../Views/EGM.md)) has something to replace. `title`
  is `AppBranding.Coaches.findSegment` for `find`, `AppBranding.Coaches.mySessionsSegment` for `mySessions` and
  `AppBranding.Coaches.coachingSegment` for `coaching`. Both switches are exhaustive: a case a later slice adds
  does not compile until it has a title and a rule.
- `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)]` (2026-12-11): the
  segment's label in the root's picker. `title` alone while `waiting` is under one (zero, and a negative number
  too); from one on, `AppBranding.Coaches.segmentTitle(_:waiting:)`: the title, then the number in
  `AppLocale.locale`, joined by `AppBranding.Groups.caption`, the dot every caption uses ("Coaching · 2", "My
  sessions · 11"). A segmented picker takes text alone, so the count rides in the title. What is counted is the
  caller's: the root hands in the Coaching pane's requests still to answer and nothing for the other two panes
  (until 2026-12-12; since Phase 3 of that day My sessions has a count too, the new times the caller's
  coaches proposed and the caller has yet to answer, the Coaching pane's counts the new times its clients
  proposed beside the requests, each booking once (`Booking.waitsForCoach(now:)`), and Find's stays zero; the
  numbers are `CoachPaneCounts`')
  ([`../Views/EGM.md`](../Views/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Config/AppBranding+CoachDoors.swift:segmentTitle`].
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.matches(_:from:)]` (2026-12-06): all five criteria
  must pass. The sport matches any of the coach's sports. The distance is judged from `origin` to the coach's
  coordinate and is skipped without an `origin`, rather than hiding every coach. The price cap passes a coach
  with at least one offer that is free, or priced in the cap's currency at or under it; nothing is converted, so a
  coach priced only in another currency stays out while a cap is set. The rating floor reads a missing average as
  0, so a coach nobody reviewed stays out under any floor. The days pass when none is chosen or the coach's
  `availableDays` hold one of them. The default filter hides nobody, and `isActive` is "differs from the default".
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.judged(in:)]` (2026-12-06): the filter without its
  price cap when the cap is in another currency than the one given; otherwise the filter itself.
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.activeCount]` (2026-12-10): how many of the five
  criteria are set, what the filter button counts: a sport, a radius, a price cap, a rating floor, and the
  days as one however many are chosen. It is 0 at the default alone, so `isActive` is `activeCount > 0`.
- `[lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine.init]` (2026-12-10): one part per
  criterion that is set, in the filter sheet's order, and none at the defaults: the sport's `displayName`; the
  radius as `Measurement.roadText(locale:)`; the price cap as `AppBranding.Coaches.Filter.upTo(_:)` over
  `Price.text(in:)`; the rating floor as `Filter.ratedFrom(_:)` over `RatingNumber.text(_:locale:)`
  ([`../../../Core/Localization/EGM.md`](../../../Core/Localization/EGM.md): the model asks Core for the
  number and reaches into no view); and the chosen days as one part, in the week's order
  (`CoachWeekdays.ordered()`), each by `CoachWeekdays.shortName(_:locale:)`, joined by the shared
  `AppBranding.Events.listSeparator` (", "). `text` joins the parts with `AppBranding.Events.captionSeparator`
  and is one line of words: the screen truncates what does not fit (since 2026-12-13, the corrections round,
  the section that draws it, `ActiveFilterSection`, wraps it and cuts what still does not fit). The parts are
  the five criteria `activeCount`
  counts, so the line names as many as the button's count says
  [`lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine.text`].
- `[lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter.filter]` (2026-12-06): every key
  is read with `decodeIfPresent` (missing `days` as none), so `{}` reads as the default filter. On the way back in
  a sport this build does not know (`isUnknown`), a rating that is not one of
  `AppConfig.Coaches.Filter.ratingFloors` and a day outside `AppConfig.Coaches.weekdays` are left out; the
  distance and the price cap are taken as stored. `init(_:)` stores the days ascending, so equal selections
  encode to the same bytes.
- `[lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale.init(coaches:currencyCode:cap:)]`
  (2026-12-06; the rule below since 2026-12-07, slice Y6a): the amounts are each coach's `cheapestPrice(in:)`,
  the lowest price among their offers that are not free and are in the currency, and the amount of `cap` when it
  is given, is in the currency and is not free: a cap in force is always on the scale, so the slider can show and
  move it whatever the list holds. `nil` only when there is no amount at all: no coach on the list is priced in
  the currency and no cap is set in it (a free offer is no price, a cap in another currency is none). The
  highest end is the dearest amount. The lowest is the cheapest amount when it is under the dearest, and nothing
  (0) otherwise, so a list at one price, or a cap alone, runs from nothing up to it and its slider still moves
  (until slice Y6a fewer than two different amounts gave no scale). The step is the first of
  `AppConfig.Coaches.Filter.priceSteps` that keeps the stops at or under `maxPriceStops` (20), else the largest
  step; the range runs from the lowest rounded down to the step to the highest rounded up to it.
  `position(of:)` is the cap clamped into the range, and the far end for no cap or one in another currency;
  `cap(at:)` is `nil` at or beyond the far end, which stands for any price.
- `[lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState.resolve]` (2026-12-06): in this order:
  `.list` whenever a coach is visible, whatever else is true; `.loading` while waiting; `.failed` only when
  nothing is held for the sport and the load failed; else `.nothingMatches` when the list is narrowed and `.empty`
  when it is not. Coaches the filter hides are content, so a failed reload over them reads `.nothingMatches`, not
  `.failed`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination]` (2026-12-06): `preview` is the
  opener's copy of the coach for the first frame, `nil` when the opener holds none; it takes part in equality and
  hashing. Since 2026-12-10 an opener without a copy hands over what it does know as `intro`, which takes part
  in both too: `init(booking:)` names the booking's coach (`booking.coachId`) with no preview and a
  `CoachIntro` of the booking's `coachName`, `coachDeleted` and `types`, the coach's as they were at the
  request. `CoachIntro.shownName` is `Tombstone.displayName(displayName, deleted:)`, read when drawn, so it
  follows the app's language. The intro carries what a page's header draws and no more: a booking's place is
  left out, since the page draws the place under sections a booking does not know. `init(id:)` alone (a link
  that knows nothing else) leaves both `nil`. `CoachReviewsDestination.nextCursor` is `nil` when `loaded` is everything.
  `CoachScheduleDestination` names the schedule page, where a session is picked and asked for (built
  2026-12-07, slice Y3). There is no `SessionReviewDestination` any more (removed 2026-12-07, slice Y5): "Rate"
  on a finished session, "Write a review" on a coach's page and the review prompt all open the one review
  sheet with the booking to review, and nothing is pushed ([`../Views/EGM.md`](../Views/EGM.md)). There is no
  `BecomeCoachDestination`
  any more: since slice Y4 the way into coaching is not a pushed page.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination]` (2026-12-07, slice Y4): the
  coach's own pages behind the Coaching pane's tool chips (three link rows until 2026-12-11), the first of
  which the become-a-coach flow's end pushes too: `schedule` (general availability and the week grid of
  the coach's own hours), `offers` and `profile` (what people read about the coach, and whether they are
  listed). `CoachOfferRoute` names an offer's editor, the offer with `offerID` or a new one for `nil`;
  `CoachRuleRoute` a rule's editor, the rule at `index` or a new one for `nil`. They carry an id and an index,
  never the value: the editor reads the offer or the rule from the draft when it opens
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The map picker of the coach profile page has no value
  here: that page pushes it with `navigationDestination(isPresented:)` ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/CoachPageOffer.swift:CoachPageOffer]` (2026-12-06): `none` is not offered at
  all, `signIn` is offered to a guest who is asked to sign in first, `open` is offered. Which one a page's chat
  and booking get is `CoachPageViewModel`'s rule ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachFacts.swift:Coach.priceLine]` (2026-12-06; the rule below since
  2026-12-07, slice Y6a): `nil` without an offer. With no offer that costs anything, the cheapest offer's
  `priceText` ("Free"). Otherwise the priced part is the `priceText` of the cheapest offer that is not free,
  inside `AppBranding.Coaches.Find.from(_:)` when another offer that is not free costs more and alone otherwise
  ("from €30", "€45"); free offers never earn the "from". When the cheapest offer of all is free, the line is
  that offer's `priceText`, `AppBranding.Events.captionSeparator` and the priced part: "Free · from €30", or
  "Free · €45" beside one paid price. It never reads "from Free" (it did until slice Y6a, when the cheapest
  offer was free and any other cost more). `priceText` is the price's `text`, or `AppBranding.Events.free` for
  an offer without a
  price; `lengthText` is the minutes as an abbreviated measurement in `AppLocale.locale`, and since 2026-12-07
  (slice Y4) it is `CoachOffer.lengthText(minutes:)` of the offer's minutes: the static form words a length
  where there is no offer yet (the offer editor's slider), so the slider spells a length exactly as every card
  and page words an offer's, in minutes
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.lengthText(minutes:)`]. `termsText`
  (2026-12-07, slice Y3) is the length, then the price, joined by `AppBranding.Groups.caption`, the separator
  every card's caption uses: what an offer comes to, under its name on the schedule page
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.termsText`].
- `[lily/Features/Coaches/Models/CoachFacts.swift:Coach.nextFreeLine(now:calendar:)]` (2026-12-06):
  `Find.noFreeTime` without `nextFreeAt`. A start before the day `AppConfig.Coaches.weekLength` days after the
  start of `now`'s day is worded with `LilyTheme.DateStyles.weekdayTime`, a later one with `dayTime`, both in the
  calendar's zone, inside `Find.nextFree(_:)`.
- `[lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays.ordered(calendar:)]` (2026-12-06): the seven ISO
  numbers starting from the calendar's first weekday (Monday first gives 1 to 7, Sunday first 7, 1 to 6).
  `shortName(_:locale:)` reads the Gregorian calendar's short standalone symbols in the locale (default
  `AppLocale.locale`) at index `day % 7`, so ISO 7 is Sunday; an index the symbols do not hold reads as the
  number itself.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.init(bookings:now:)]` (2026-12-07, slice
  Y3): `bookings` is taken in the backend's order, by start. Each booking is judged by how it reads at `now`,
  not by the status a list loaded earlier still holds, and lands in exactly one list. `waiting` holds the
  bookings whose `status(now:)` is `.pending` (a request whose start has not passed); `upcoming` those whose
  stored status is `.approved` and that have not ended, so a session under way is still there. Those that
  `isOver(now:)` are split in two since 2026-12-07 (slice Y6a): `calledOff` holds the ones that
  `isCalledOffAhead(now:)`, declined or cancelled while their start is still ahead, and `past` the rest (the
  finished, the expired, a status this build cannot name, and the declined and cancelled ones whose start has
  come). A session cancelled for next week is thus not under "Past"; once its start passes it is. `waiting`,
  `upcoming` and `calledOff` keep the given order, the nearest start first; `past` is reversed, the latest start
  first. `isEmpty` is all four empty.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.toAnswer]` (2026-12-12, Phase 3): the
  bookings whose coach proposed a new time the caller has yet to answer: those for which
  `mustAnswerProposal(as: .booker, now:)` holds, a confirmed session and a request alike, in the given order,
  the nearest start first. It is a fifth list that points at bookings and moves none: each still stands in
  the one list of its status (`upcoming` or `waiting`), so "lands in exactly one list" above holds for the
  other four, and `isEmpty` still asks those four alone. Not in it: a proposal of the caller's own, which
  waits for the coach; one by a side this build cannot name; and one that lapsed, because its own start
  passed or the session's did, whose session goes on standing under Upcoming until it ends. My sessions
  draws the list first, under "To answer" ([`../Views/EGM.md`](../Views/EGM.md)), and the pane's title counts
  the same bookings by the same rule (`CoachPaneCounts`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.next]` (2026-12-11): the confirmed session
  that comes first: the booking of `upcoming` with the earliest start, two that start together told apart by
  their ids, whatever order the bookings were handed in; `nil` while `upcoming` is empty. `upcoming` holds a
  session under way, so that one is still the next until it ends, and then the one after it is; a request is
  not agreed yet and a session that was called off will not take place, so neither is ever the next. It is what
  My sessions stands above its sections and Home above its lists ([`../Views/EGM.md`](../Views/EGM.md),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isCalledOffAhead(now:)]` (2026-12-07, slice Y6a):
  the stored status is `.declined` or `.cancelled` and `startsAt` is after `now`; at the start itself it is no
  longer ahead. It reads the stored status, not `status(now:)`: neither of the two changes with the clock.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)]` (2026-12-07): by `status(now:)`.
  `.pending` is never over; `.approved` is over once `hasEnded(now:)`; `.declined`, `.cancelled`, `.expired` and
  `.unknown` are over. A request whose start passed unanswered reads `.expired` and so is over; a status this
  build cannot name is over and is not waited for.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.standing(now:)]` (2026-12-07): the mark of a
  booking that is over. `AppBranding.Coaches.Sessions.finished` when `status(now:)` is `.approved`, else that
  status's `displayName` (the raw name for an unknown one). It does not ask whether the session ended: a caller
  asks it only of a booking that `isOver(now:)`. `shownCoachName` is `Tombstone.displayName(coachName, deleted:
  coachDeleted)`, the localized "Deleted user" once the coach's account is gone
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.shownCoachName`].
- `[lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState]` (2026-12-07): `loading` until the
  starts answer, `grid` with the week to draw, `empty` when the coach has no hours for the offer in the week,
  `failed` when there is nothing to show and the read failed. Which one holds is `CoachScheduleViewModel.state`'s
  rule ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `phase` (2026-12-10) is the case without the grid it
  carries: two grids are one phase, so a screen that keys a fade on it keeps a grid that changes in place (a
  start chosen, a half hour opened) the view it was.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat]` (2026-12-07): every method of this
  file words in `locale` and in the zone of `calendar` (`calendar.timeZone`), through `Date.FormatStyle` and
  `Date.IntervalFormatStyle` built with both, so a session reads the same on the grid, in the request and in My
  sessions. `day(_:)` is the abbreviated weekday, the day and the abbreviated month ("Tue 8 Dec" in British
  English); `time(_:)` the hour and the minute; `weekday(_:)` and `dayOfMonth(_:)` the two halves of a grid
  column's head. `hours(from:to:)` is the time-only interval from the start to the end, and an end before the
  start is read as the start. `session(from:to:relativeTo:)` is the day and the hours joined by
  `AppBranding.Coaches.Schedule.dayTimeSeparator`; the day is
  `day(_:relativeTo:)` when a moment is given and `day(_:)` otherwise. `week(_:)` is the interval from the span's
  start to one second before its end, as days and abbreviated months, so it names the week's first and last day
  and never the day after. `zoneName` is the zone's generic name in the locale, or its identifier when it has
  none.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.day(_:relativeTo:)]` (2026-12-07):
  the distance is counted in the calendar's days, from the start of `now`'s day to the start of the date's day,
  never in the hours between the two moments. A distance of at most one day either way is worded by a
  `RelativeDateTimeFormatter` in the locale and the calendar, with named values and a capital first letter
  ("Today", "Tomorrow", "Yesterday"); any other reads as `day(_:)`.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.cellTime(_:)]` (2026-12-07): a start
  inside a grid cell. `time(_:)` unless the locale's hour cycle is one of the two twelve-hour ones. On a
  twelve-hour clock the text is put together here, the hour without a leading zero (12 for the hour 0), a colon
  and the minutes in two digits ("6:00"), and the half of the day is left to the row: asked to leave it out, the
  system's style pads the hour ("06:00"). `rowTime(_:on:)` is the time of day at a row's edge: the instant the
  time shows on the day in the calendar's zone, worded as the hour with the abbreviated half of the day ("6 PM")
  on a twelve-hour clock and a full hour, and as `cellTime` otherwise; a time the day does not have (a clock
  change skips it) reads as its `wireText`
  [`lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.rowTime(_:on:)`].
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)]` (2026-12-07, slice Y4): a
  rule's times are times of day, not instants. `clock(_:)` words the hour and the minute in the locale's own
  clock on a fixed reference day in GMT, so it reads the same whatever zone the calendar carries; `24:00` reads
  as midnight; a time the reference day could not place reads as its `wireText`. `hours(from:to:)` over two
  `ClockTime`s places both on a fixed reference day in the calendar's zone (`CalendarDay.moment(of:in:)`) and
  words them as a session's hours are, by the `Date` form of `hours(from:to:)`; hours that close at the day's
  end are instead the two `clock(_:)` texts joined by `AppBranding.Coaches.Hours.rangeSeparator`, since across
  midnight the system's interval would name both dates
  [`lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.hours(from:to:)`].
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.weekdays(_:)]` (2026-12-07, slice Y4):
  the days are read ascending, each once, and cut into runs of days in a row. A run of three or more is named
  by its two ends joined by `Hours.rangeSeparator` ("Mon – Fri"); a shorter one is listed day by day; the runs
  are joined by `Hours.listSeparator` ("Mon – Wed, Sat"). The names are `CoachWeekdays.shortName(_:locale:)` in
  the value's locale. The week does not wrap: Sunday (7) and Monday (1) are never one run. No day reads as an
  empty text. Both separators are
  constants, not catalog keys; the range's spaces do not break. A rule has no one-line form: its weekdays and
  its hours are worded apart and a row sets one over the other.
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ago(_:relativeTo:)]` (2026-12-07,
  slice Y4): `ago(_:relativeTo:)` is a `RelativeDateTimeFormatter` in the locale and the
  calendar with short units and named values ("yesterday", "now" where the language has the word); a date after
  `now` is read as `now`, so it never names something still to come. `ordinal(_:)` is an ordinal ("3rd") only
  where the locale's language is English; in every other language it is the plain number in the locale, for
  phrases worded round a cardinal
  [`lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ordinal(_:)`].
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.init(bookings:now:calendar:)]` (2026-12-07,
  slice Y4; today, the new clients and the one calendar since 2026-12-11): a function of the bookings, the
  moment and one calendar, the pane's. The calendar's zone says which day is today and, with its first
  weekday, where the week begins and ends (`WeekSpan(containing: now, calendar:)`), so the day and the week
  never disagree: what is today's is this week's. `bookings` is taken in the backend's order, by start, and
  every list keeps it, the nearest start
  first. `requests` are the bookings that `canAnswer(now:)`, pending before their start, in whichever week; a
  request whose start passed, a declined and a withdrawn one are in no list. The confirmed ones are those whose
  stored status is `.approved`. `today` holds the confirmed ones that start on `now`'s day
  (`calendar.isDate(_:inSameDayAs:)`), each as a `CoachingTodayRow` that says whether it `hasEnded(now:)`: the
  ones that are over stay on the line, and a session that began yesterday or begins at the next midnight is
  not today's. Today's sessions stand in neither list under it: of the confirmed ones that have not ended
  (`hasEnded(now:)`, so a session under way still stands) and do not start today, `thisWeek` holds the ones
  that start before the end of the week `now` falls in and `later` the rest; a session that began before
  midnight and still runs is thus under `thisWeek` until it ends. `sessionsThisWeek` counts the confirmed
  bookings that start inside that week, today's and the finished ones included and earlier weeks' not, so it is
  a number of its own, not `thisWeek.count`. `newClientsThisWeek` counts the people in those same sessions the
  coach has not coached before: the distinct `bookerId`s of the ones that are `isNewClient`, so someone new with
  two sessions in the week counts once. A booking can stand in `requests` or in one of the three session lists,
  never in two (until 2026-12-12 these four were all the lists; since Phase 3 of that day the rule holds for
  the four, while `proposals` points at sessions that still stand in one of the three, and `recent` lists a
  finished session of today that `today` holds as well: the two bullets below). There is no `hasSessions` any
  more (removed 2026-12-11; it was `thisWeek` or `later` holding a
  booking). Which calendar is handed in is the view model's choice, the device's on the coach's own clock
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.today`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.newClientsThisWeek`].
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.proposals]` (2026-12-12, Phase 3): the
  confirmed sessions whose client proposed a new time the coach has yet to answer: the bookings whose stored
  status is `.approved` and for which `mustAnswerProposal(as: .coach, now:)` holds, in the given order, the
  nearest session first, whichever week it is in. To answer beside the requests; the list points at them and
  moves none: each still stands under `today`, `thisWeek` or `later`. Not in it: a proposal of the coach's
  own, which waits for the client; one that lapsed (its own start passed, or the session's), whose session
  goes on standing; and anything proposed for a request, since a request is one thing to answer whoever
  proposed another time for it and stands in `requests`. `toAnswerCount` is `requests.count` plus
  `proposals.count`, the number beside "To answer" (since 2026-12-12, Phase 4, the bookings' part of that
  number: the heading's number is `CoachingToAnswer.count`, which adds the packs that wait, see the Phase 4
  bullets at the end of this section); because a booking is in one of the two at most, it counts
  each booking once. `Booking.waitsForCoach(now:)` is the same question of one booking: `canAnswer(now:)` or
  `mustAnswerProposal(as: .coach, now:)`, a request to approve or decline or a new time a client proposed.
  It is what the pane's title counts (`CoachingDashboardViewModel.waitingCount(at:)`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the title and the heading agree at one moment
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.toAnswerCount`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.waitsForCoach(now:)`].
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.recent]` (2026-12-12, Phase 3): the
  confirmed sessions that have ended (`hasEnded(now:)`: a session joins the list at the instant it ends, and
  one under way is not in it), the latest start first, each as a `CoachingRecentRow` made at `now`. It
  reaches as far back as the bookings handed in do, which for the coach's list is
  `AppConfig.Coaches.bookingsLookback`; the agenda cuts nothing off, and folding the list is the view's
  ([`../Views/EGM.md`](../Views/EGM.md)). A session of today that is over stands in `today` as well, dimmed
  there. A request that was missed, a session that was called off and one still to come are in no row. The
  list exists so that a coach can reach a finished session's page, and so its notes: before Phase 3 the pane
  listed no session that was over except today's.
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.clientLine(format:)]` (2026-12-07, slice Y4):
  `AppBranding.Coaches.Dashboard.newClient` while `isNewClient` (no `sessionsTogether`, or fewer than one);
  otherwise `Dashboard.sessionWithYou(_:)` around `format.ordinal(sessionsTogether + 1)`: the earlier sessions
  together, plus this one. `offerLine` is the snapshot offer's name, its `lengthText` and its `priceText` joined
  by `AppBranding.Groups.caption`, with the spaces inside the length and inside the price made non-breaking, so
  a wrapped line breaks between the facts and never between a number and its unit. `shownBookerName` is
  `Tombstone.displayName(bookerName, deleted: bookerDeleted)`, the localized "Deleted user" once the booker's
  account is gone [`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.offerLine`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.shownBookerName`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep]` (2026-12-07, slice Y4; the walk of
  seven and the end since 2026-12-11): one entry on the become-a-coach flow's navigation path. Only `walk`
  (`intro`, `sports`, `about`, `offers`, `place`, `hours`, `preview`, in that order; the five between the two
  alone until 2026-12-11) is walked by Next. `intro` says what coaching on iskra comes to before anything is
  asked; `preview` is the look at the card and the prices as a player will find them, and the step whose button
  sends the draft (`hours` was the last step, and carried the submit, until 2026-12-11). `offer(id:)`,
  `rule(index:)` and `map` are pages a step pushes over itself (an offer's editor, a rule's editor, the map),
  and `done` is the page that stands once the coach is stored, from which nothing leads back: cases of this
  enum because the flow's stack is bound to a path of
  this one type. `owning(_:)` names the step whose page shows an issue, by an exhaustive switch, so a new
  `CoachDraft.Issue` does not compile until it has a page: the two sport issues on `sports`, the headline's and
  the about's and, since 2026-12-08 (slice Y7), the three name issues on `about`, where the name field stands,
  the five offer issues on `offers`, the four place issues (`.placeNotChosen` among
  them) and, since 2026-12-11 (Phase 2), `.meetingPointTooLong` on `place`, whose page holds the meeting
  point's field (since 2026-12-13, the corrections round, the five on `place` are `.placeNameTooLong`,
  `.coordinateMissing`, `.placeNotChosen`, `.venueSpotNotSet` and `.meetingPointTooLong`; `.placeNameMissing`
  is gone), the two hours issues on `hours`; it never answers a pushed page, nor `intro`, `preview` or
  `done`, none of which holds a field
  [`lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.owning(_:)`,
  `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk`] (`walk(photos:)` since 2026-12-22; no
  issue is owned by the photos step, on which nothing is owed).
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardTitle]` (2026-12-07, slice Y4):
  the chrome copy the shared scaffold reads ([`../../Create/Views/EGM.md`](../../Create/Views/EGM.md)).
  `wizardKindTitle` is `AppBranding.Coaches.Find.becomeTitle` on every step. `wizardTitle` is the step's own
  title from `AppBranding.Coaches.Become`; a pushed page answers the title of the step it stands over (`offer`
  as `offers`, `map` as `place`, `rule` as `hours`), for exhaustiveness alone. Since 2026-12-11 `intro` reads
  `Become.introTitle`, `preview` `Become.previewTitle` and `done` `Become.doneTitle`; the end draws its own
  screen, as the pushed pages do, and answers a title for exhaustiveness too. `wizardCaption` is the caption of
  each of the five steps that ask something and `nil` for `intro`, `preview`, the three pushed pages and `done`.
  `wizardSubmitTitle` is `Become.submit` ("Start coaching") and
  `wizardSubmitIdentifier` `AccessibilityIdentifiers.coachWizardSubmit`, on every case; the shared scaffold
  draws the submit on the walk's last step, which is `preview` since 2026-12-11
  [`lily/Config/AppBranding+CoachDoors.swift:introTitle`].
- `[lily/Features/Coaches/Models/CoachDoorPlacement.swift:CoachDoorPlacement]` (2026-12-11): how Find offers the
  way into coaching to the caller it is drawn for. `hidden`: not offered, because the caller is a coach or the
  backend has not said yet that they are none; `card`: the card that stands first, above the search field;
  `row`: the quiet row under the list, once the card was put away. The value says where the door stands and
  nothing of why: which case a caller gets is `CoachDoor.placement`'s rule
  ([`../State/EGM.md`](../State/EGM.md)), and in which of Find's states the card or the row is drawn is
  `CoachFindView`'s ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow]` (2026-12-11): what the
  profile's row into coaching offers a signed-in caller, the door that is always there. `.coaching` whenever
  the store `isCoach`, whatever became of its last read (a coach the device knows of has their pane);
  otherwise `.become` only where `offersBecomingCoach(signedIn: true)` holds, which is the own-coach read
  answered, not failed, and no coach found; and `nil` while that read is out or after it failed, since nobody
  knows then and nothing is guessed. `become` reads `AppBranding.Coaches.Door.title` ("Coach on iskra", Find's
  `becomeTitle`) over `Door.message`, the card's one line (until 2026-12-20; since then the row's alone: the
  card on Find reads `Door.cardTitle` over `Door.cardMessage`); `coaching` reads `Door.myCoaching` over
  `Door.myCoachingSubtitle`. The value names what the row leads to and does nothing: the profile's view starts
  the become-a-coach flow for `become` and shows the Coaching pane for `coaching`
  ([`../../Profile/Views/EGM.md`](../../Profile/Views/EGM.md))
  [`lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileRow.title`,
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach(signedIn:)`].
- `[lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet]` (2026-12-11 in this directory): what the
  Coaches tab presents over itself: `wizard`, the become-a-coach flow, or `signIn`, the sign-in sheet a guest
  gets instead. `id` is the raw value, so each case is one item of the presenter. `isWizard` is true for
  `wizard` alone: the shared presenter splits that case between its two hosts (a full-screen cover on a compact
  width, a form sheet elsewhere) and shows `signIn` as a plain sheet
  ([`../../Create/Views/EGM.md`](../../Create/Views/EGM.md)). The value is held by `CoachDoor.sheet`
  ([`../State/EGM.md`](../State/EGM.md)) and presented by `CoachesTab` ([`../Views/EGM.md`](../Views/EGM.md));
  it stands among the models now that the door, not the root's view, holds it
  [`lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet.isWizard`].
- `[lily/Features/Coaches/Models/CoachIntroStatement.swift:CoachIntroStatement]` (2026-12-11): what the flow
  says before it asks anything: four plain statements in `allCases` order (`offer`, `hours`, `approve`,
  `chat`), the order the flow's pages then follow, each a mark, a title and a line. The marks are
  `DesignTokens.Symbols.coachOffers`, `game`, `coachApproves` and `chat`; the titles and the lines are
  `AppBranding.Coaches.Become.introOfferTitle` and `introOfferMessage` and the three pairs named like them. All
  three switches are exhaustive, so a fifth statement does not compile until it has its mark and its words
  [`lily/Config/DesignTokens+CoachDoors.swift:coachApproves`].
- `[lily/Features/Coaches/Models/CoachWizardExit.swift:CoachWizardExit]` (2026-12-11): how a new coach leaves
  the end of the flow: `coaching`, onto the Coaching pane, or `schedule`, onto the coach's schedule over that
  pane, where single days are blocked. The value names the way and does nothing; what each comes to is
  `CoachWizardModel.finish(_:)`'s rule ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachDraft+Preview.swift:CoachDraft.preview(at:)]` (2026-12-11): the coach the
  draft would make, as a player finds it right after the save; the flow's last page draws the real card and
  prices from it. `nil` while the draft has no spot: a coach stands somewhere. Otherwise a blank coach under
  the id `AppConfig.Coaches.draftPreviewID` ("draft-preview": never sent, and nothing links to it), named
  `trimmedDisplayName`, created at `now` in the draft's zone, takes the draft by the mock's own transition
  (`Coach.saving(_:at:named:)` without a name), so every field reads as a save would store it: the texts
  trimmed, the place name as composed (since 2026-12-13, the corrections round: the venue's name trimmed, none
  for a blank one, and the spot as a save keeps it, so a preview without a venue stands at the area's rounded
  spot and carries no meeting point), the offers trimmed, `availableDays` off the weekly hours and, since
  2026-12-11 (Phase 2), the meeting point trimmed, none for a blank one. Nobody
  reviewed it and it has had no session (`isNew`, the rating `.none`, `sessionCount` 0). `nextFreeAt` is the
  next free start the general hours give by the backend's slot rule: a `SlotCalendar` over the coach's zone and
  the draft's weekly hours, with no override and nothing held, asked for `nextFree(minutes:now:)` of the
  coach's `shortestOffer`, so the lead time and the horizon count as on the backend; `nil` for a draft that is
  not `listed`, has no offer or has no hours. The coach is read with its general hours
  (`read(nextFreeAt:includingHours:)`), as its owner reads it
  [`lily/Config/AppConfig+CoachDoors.swift:draftPreviewID`,
  `lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.nextFree(minutes:now:)`].
- `[lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow]` (2026-12-11): one confirmed session
  on the Coaching pane's line of today's hours: the booking, and whether it is over at the agenda's moment,
  which dims its row. `id` is the booking's, so a row is the same row once it is over. `facts` is who comes,
  what for and where, which the row draws after the start: `shownBookerName`, the snapshot offer's name and
  `locationName`, joined by `AppBranding.Groups.caption` ("Ola · Lesson · Park Tennis Club"; since 2026-12-13,
  the corrections round, the third part is `Booking.venueName`, and a session without a venue says who and
  what for alone). The rows are made
  by `CoachingAgenda.init(bookings:now:calendar:)`
  [`lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.facts`]. Since 2026-12-12 (Phase 3)
  a row also carries the new time that stands for its session, as the coach reads it: `proposal`, the
  agenda's `ListedProposal(booking:role:now:)` for `.coach`, `nil` while none stands, and `nil` by default
  for a row made without one. `hasNotes` is true only for a row that is over whose booking carries notes, so
  a row still ahead never shows their mark. `standing` is what a row that is over reads aloud after its
  facts: `AppBranding.Coaches.Sessions.finished`, followed by the notes' mark
  (`AppBranding.Coaches.Notes.cardMark`) when it has notes, joined by `AppBranding.Groups.caption`; `nil` for
  a row still ahead, which says nothing of how it ended
  [`lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.proposal`,
  `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.hasNotes`,
  `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.standing`].
- `[lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow]` (2026-12-12, Phase 3): one
  finished session under "Recent sessions" on the Coaching pane: the booking, and whether the coach may still
  write its notes at the moment the pane is read (`canWriteNotes`, fixed in `init` from
  `Booking.canWriteNotes(as: .coach, now:)`). `id` is the booking's. `hasNotes` is whether the booking
  carries notes; `invitesNotes` is nothing written and the coach may write. `notesLine` is what the row says
  of the notes and reads aloud after its facts: the mark (`AppBranding.Coaches.Notes.cardMark`) when there
  are notes, the invitation (`AppBranding.Coaches.Notes.write`) when they are invited, and `nil` where there
  are none and none may be written, which is the row of someone whose account is gone.
  `facts(_:relativeTo:)` is what the session was and its day, the snapshot offer's name and
  `format.day(_:relativeTo:)` of the start joined by `AppBranding.Groups.caption` ("Lesson · Sat 5 Dec"), the
  day before `moment` reading "Yesterday". The rows are made by `CoachingAgenda.init(bookings:now:calendar:)`
  [`lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow.notesLine` (gone by 2026-12-26: the row
  says `hasNotes` and `invitesNotes`; `CoachingRecentSection` and `CoachingTodayLine` word the line),
  `lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow.facts(_:relativeTo:)`].
- `[lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine]` (2026-12-11): the Coaching pane's
  week in one line. `sessions` is the agenda's `sessionsThisWeek`, `newClients` its `newClientsThisWeek` and
  `rating` the coach rating's `average`, `nil` while nobody reviewed the coach. A part with nothing to say is
  left out: `counts` is `AppBranding.Coaches.Dashboard.sessions(_:)` always, since none is an answer too ("0
  sessions"), then `Dashboard.newClients(_:)` only above zero; `ratingText` is `RatingNumber.text(_:locale:)`
  in `AppLocale.locale`, the number the screen draws after its star, and `nil` without a rating. `spokenText`
  is the line read aloud: the counts, then the rating named where the screen draws a star
  (`AppBranding.Rating.label(_:)`), joined by `AppBranding.Groups.caption` ("6 sessions · 2 new clients ·
  Rating 4.9"). It is what the pane's week card draws where its stats line stood (removed 2026-12-11,
  [`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine.counts`,
  `lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine.spokenText`,
  `lily/Config/AppBranding+CoachingToday.swift:newClients`].
- `[lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination]` (2026-12-11): a session's own
  page, pushed by value on the Coaches stack. `bookingID` names the booking; `role` is the side the opener says
  the caller is on, which the page goes by only until the booking itself says
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); `preview` is the booking as the opener holds it, for the
  first frame, and `nil` for an opener that knows the id alone (a notice). `init(booking:role:)` is a card's:
  the id and the preview are the booking it draws, so the page opens on what the card showed. All three take
  part in equality and hashing, so the same booking with and without a preview, or opened for the other side,
  are two values; a landing that asks whether its page already stands on the path compares them whole
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).
- `[lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.counterpart(for:)]` (2026-12-11): the other
  person of a booking as one side sees them: who a session's page names, links to and writes to. For `.coach`
  it is the person who booked (`bookerId`, `shownBookerName`, `isBookerDeleted`); for every other role,
  `.booker` and a side this build cannot name alike, the coach (`coachId`, `shownCoachName`, `isCoachDeleted`):
  an unknown side reads as the booker's, the side everyone has. `name` is the name every row shows, the
  localized "Deleted user" once the account behind it is gone. `startsOnAnotherClock(than:)` is whether a clock
  in the given zone shows another time at the session's start than the coach's own (`zone`): the two offsets
  from GMT at `startsAt` are compared, not the zones' names, so Warsaw and Berlin are one clock and New York is
  another. Only then does the page say whose clock its times are on ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.startsOnAnotherClock(than:)`].
- `[lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionActions(as:now:offersChat:)]` (2026-12-11
  as `sessionActions(now:offersChat:)`; since 2026-12-12, Phase 3, it takes the side the caller is on):
  what a session's page offers in its grid, in the order it stands there: `message` whenever `offersChat`,
  which is the caller's to judge (a build without chat, an account that is gone,
  [`../Services/EGM.md`](../Services/EGM.md)); then `directions` and `calendar` only while the session can
  still take place, which is while the booking is not `isOver(now:)`: a request before its start and a
  confirmed session until it ends, one under way included (since 2026-12-13, the corrections round,
  `directions` only for a booking with a `venue`: a session without one offers the calendar and no way
  there, since its spot is the centre of an area). A declined, a cancelled, an expired and a finished
  booking offer the conversation alone, and nothing at all without it. `rows(of:)` cuts the actions into the
  grid's rows, `perRow` to each in order, with what is left over in a last, shorter row; there are no rows for
  a `perRow` under one, nor for no action
  [`lily/Features/Coaches/Models/SessionAction.swift:rows(of:)`]. Since 2026-12-12 (Phase 3) a fourth action
  stands last: `newTime`, for whoever `canPropose(as:now:)`, so either side of a confirmed session and the
  coach of a request, before the start and while no proposal stands; it goes at the instant of the start,
  while `directions` and `calendar` stay until the booking is over. The grid thus holds up to four actions,
  and three for the person who booked a request. `SessionAction`'s raw value names the action in its
  button's identifier, which is why `newTime` is spelled `new-time`
  [`lily/Features/Coaches/Models/SessionAction.swift:SessionAction.newTime`].
- `[lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionCancel(for:now:)]` (2026-12-11): what
  `role`'s side may call off at the page's foot. `nil` unless `canCancel(now:)`, pending or approved before the
  start. A confirmed session is `.session` for either side: the other side is told and the time is freed, so
  the page asks first. An unanswered request is `.request` for the person who booked, withdrawn at the tap
  since the coach gets no notice of it (superseded 2026-12-13, the corrections round: the coach is told of a
  withdrawal now, so a request's withdrawal asks first too; `SessionCancel.confirmation` is the question the
  foot raises, `.cancelRequest` for `.request` and `.cancelSession` for `.session`, and `SessionCancelQuestion`
  words both), and `nil` for the coach, who answers a request instead; a side this
  build cannot name reads as the booker's. `isAnswerable(by:now:)` is whether the page offers Approve and
  Decline: to `.coach` alone, while `canAnswer(now:)`. The answers and the cancel turn at the instant of the
  start, the grid's two at the instant the booking is over, and not a second before. `SessionConfirmation`
  names the two writes that cannot be taken back and wait for the caller's word, `cancelSession` and
  `declineRequest` (two until 2026-12-12; since Phase 3 of that day four, with `declineProposal`, turning
  down the new time the other side proposed, and `withdrawProposal`, taking back the new time the caller
  proposed; accepting a proposed time asks nothing; five since 2026-12-13, the corrections round, with
  `cancelRequest`, taking back a request the coach has not answered); its `id` is the raw value, so it is an
  alert's item
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/SessionAction.swift:Booking.isAnswerable(by:now:)`,
  `lily/Features/Coaches/Models/SessionAction.swift:SessionConfirmation`].
- `[lily/Features/Coaches/Models/SessionCalendarDraft.swift:Booking.calendarDraft(for:)]` (2026-12-11): the
  session as a calendar event for the side `role` is on. The title is
  `AppBranding.Coaches.Notice.session(offer:with:)` over the snapshot offer's name and the counterpart's name
  ("Private lesson with Marta Kowalska" for the person who booked; the coach reads the booker's name); the
  place is the booking's `locationName` and `coordinate` (since 2026-12-13, the corrections round, the
  booking's `venue`, by name and by spot; a session without a venue makes a draft with neither, an event
  without a place); it runs from `startsAt` to `endsAt` and is kept in
  the coach's zone (`zone`), so it reads right on a device elsewhere. The draft is a value: the system's editor
  is filled in with it, and the user saves or discards it there
  ([`../../../Core/System/EGM.md`](../../../Core/System/EGM.md)).
- `[lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.steps(for:role:now:)]` (2026-12-11):
  "Where it stands": what has happened to a booking and what is still to come, in order, judged at one moment
  by `status(now:)`, as My sessions judges it. Every booking begins with `requested`, done, at `createdAt`. A
  pending one adds `awaitingAnswer`, ahead, without a date.
  (Since 2026-12-18, the fixes before the merge: `awaitingBooker` instead, while a time the coach proposed for the
  request stands; the item of that date at the end of this section.)
  An approved one adds `confirmed`, done, at
  `answeredAt`; then, while it has not ended, `reminder`, ahead, at the start less
  `AppConfig.Coaches.reminderLead` (an hour, the backend's `reminders.lead`), and only while that moment is
  still to come, so a session under way has nothing ahead; and once it `hasEnded(now:)`, `ended(.finished)` at
  `endsAt` and, for a side that is not the coach's while the booking `canReview`, `review`, ahead, without a
  date. A declined one ends on `ended(.declined)` at `answeredAt`. A cancelled one carries `confirmed` only
  when it has an `answeredAt` (a cancel is no answer, so only a session that had been confirmed has one) and
  ends on `ended(.cancelled(by:))` with the booking's `cancelledBy` and no date: the booking keeps no time for
  the cancel. A request whose start passed unanswered ends on `ended(.expired)` at `startsAt`, whatever the
  booking loaded earlier still says, and a status this build cannot name on `ended(.other(_:))` with its raw
  name and no date. The steps are the same for both sides but for `review`; `isDone` is false for
  `awaitingAnswer`, `reminder` and `review` alone.
  (Since 2026-12-18, the fixes before the merge, for `awaitingBooker` too.)
  A step's `id` is its `kind`, and no list holds a kind twice
  [`lily/Config/AppConfig+Session.swift:reminderLead`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.Kind`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.Ending`].
- `[lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.title(for:role:)]` (2026-12-11): a line's
  words for the side `role` is on, from `AppBranding.Coaches.SessionPage`: the coach reads "you" where the
  person who booked reads the coach's name (`awaitingYou` against `awaiting(_:)`, `confirmedByYou` against
  `confirmed(by:)`, both over `shownCoachName`);
  (superseded 2026-12-18, the fixes before the merge: a confirmed step reads the status's own word for both sides and
  names nobody, `confirmedByYou` and `confirmed(by:)` are gone, and whoever is waited for reads "you" where the other
  side reads their name; the item of that date at the end of this section)
  `requested`, `reminder` and `rate` read the same for both. An
  end is `Ending.title(for:)`: `AppBranding.Coaches.Sessions.finished`, the `displayName` of
  `BookingStatus.declined` and of `.expired` (the words the booking's chip uses), the raw name of `.other`, and
  for a cancel `SessionPage.cancelled(by:for:)`, which says who called it off as the reader's side reads it:
  "Cancelled by you" for the reader's own side, the other side by its part ("Cancelled by the coach",
  "Cancelled by the client") and never by a name, and the chip's plain word where the booking does not say who
  or names a side this build does not know. `SessionTimeFormat.moment(_:relativeTo:)` is the moment a step
  happened or is due: `day(_:relativeTo:)` and `time(_:)` joined by
  `AppBranding.Coaches.Schedule.dayTimeSeparator` ("Today, 18:02", "Tue 8 Dec, 18:02"), in the value's locale
  and zone [`lily/Config/AppBranding+Session.swift:cancelled`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.Ending.title(for:)`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeFormat.moment(_:relativeTo:)`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation]` (2026-12-11, Phase 2): the text a
  coach sends with an approval, as the sheet's field holds it. `init(greeting:particulars:usualText:)` keeps
  the generated line as given, the particulars trimmed with the blank ones dropped, and the stored usual text
  trimmed, `nil` for a blank one or none.
  (Superseded 2026-12-18, the fixes before the merge: the init is `init(greeting:name:when:usualText:)`; it keeps the
  name trimmed, `nil` for a blank one, and the day and the time trimmed with the blank ones dropped.)
  `text` then opens on the generated line alone or, with a usual text,
  on the line, `AppBranding.Coaches.ApproveInvite.lineBreak` (one line break) and the usual text. `text` is
  the one `var`: the field writes it, and everything else is judged of it. `message` is what is sent: `text`
  trimmed at its two ends, what stands between them as written, and `nil` when nothing but whitespace is left.
  `isTooLong` is a message of more than `AppConfig.Coaches.invitationLimit` (600) code points
  (`codePointCount`, as the backend counts the message, so an emoji is one); a blank field is not too long.
  `canSend` is a message that is there and not too long: what "Approve and send" needs
  [`lily/Config/AppConfig+CoachContact.swift:invitationLimit`,
  `lily/Config/AppBranding+ApproveInvite.swift:lineBreak`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.message`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.isTooLong`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.canSend`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.init(booking:usualText:format:)]`
  (2026-12-11, Phase 2): the invitation a sheet opens with for a request. The generated line is
  `AppBranding.Coaches.ApproveInvite.greeting(name:day:time:place:)` (the key "Hi %@, see you on %@ at %@ at
  %@."): the name is `Booking.bookerFirstName`, the day `format.spelledDay(_:)` and the time `format.time(_:)`
  of the booking's `startsAt`, the place the booking's `locationName`; the meeting point is not in the line
  (since 2026-12-13, the corrections round, `place` is `String?` and is the booking's `venueName`: for a
  session without a venue the line is the key "Hi %@, see you on %@ at %@." and names no place).
  `particulars` are the name, the day and the time as the line words them, each whole, and not the place: what
  the line says of this person and this session alone.
  (Superseded 2026-12-18, the fixes before the merge: the name is handed on as `name`, the day and the time as `when`;
  they are told apart because a name is looked for as a word and a day or a time anywhere in a line.)
  The day and the time are worded in the locale and on
  the clock of `format`, which the sheet makes the app's language and the coach's zone
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `bookerFirstName` is the first word of `shownBookerName`,
  cut at whitespace, since an account has one display name and no first name of its own; a name that holds no
  word stands as it is. `spelledDay(_:)` is the wide weekday, the day and the wide month in the value's
  locale, calendar and zone ("Saturday 12 December"): a request may be weeks ahead, so the weekday never
  stands without its date
  [`lily/Config/AppBranding+ApproveInvite.swift:greeting`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:Booking.bookerFirstName`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:SessionTimeFormat.spelledDay(_:)`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.usualPart]` (2026-12-11, Phase 2):
  what "Save as my usual text" would keep: what the coach wrote beyond the line for this person, and `nil` when
  that is nothing. It never holds that line. It is judged of `text` trimmed, by the first of four steps that
  applies. First, the text starts with the generated line as it was generated (an anchored, exact match of
  `greeting`): the usual part is what follows the line, trimmed, and `nil` when nothing but whitespace does.
  Second, a usual text is stored and the text still ends with it (`hasSuffix`): the usual part is the stored
  text, whatever stands before it, on a line of its own or on the same one. Third, the text is cut at its
  first line break, and its first line still holds one of the `particulars` (the first name, the day as the
  line spelled it or the time, anywhere in the line, whatever the letter case and the diacritics): it is still
  the line written for this person, however reworded, so the usual part is what follows the line break,
  trimmed, and `nil` when there is no second line or nothing but whitespace after the first. Fourth, a text
  with none of that is the coach's own from its first word and is kept whole (`nil` for a blank field). A
  nickname in place of the name leaves the day and the time, so the third step still knows the line; a first
  line that names the place alone is not known by it, the place being the coach's own to write about.
  (The third step is superseded 2026-12-18, the fixes before the merge: the generated line is left out wherever it
  stands, every line down to the first that says neither whom nor when goes with it, and a name counts as a word of
  its own or with a short ending, never inside another word; the item of that date at the end of this section.)
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.offersSavingUsual]` (2026-12-11,
  Phase 2): whether the switch under the field is worth offering. Never while `usualPart` equals `usualText`,
  both `nil` included: there is nothing to change. With a usual part that differs from what is stored, only
  while the next invitation would still open within the limit with it: the generated line, the line break and
  the usual part together hold at most `AppConfig.Coaches.invitationLimit` code points, this greeting standing
  for the next one's, so a text that can be sent by itself is not always one to keep. With no usual part and a
  stored text, always: the coach left nothing of the stored text, and it is offered for removal.
  `removesUsual` is that last case, a stored usual text and no usual part: the switch then removes the stored
  text where it otherwise keeps a new one, and is worded so ([`../Views/EGM.md`](../Views/EGM.md); what the
  switch does once the approval landed is `ApproveInviteViewModel`'s,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Without a stored text and without a usual part neither
  holds: there is nothing to keep and nothing to remove
  [`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.removesUsual`].
- `[lily/Features/Coaches/Models/CoachInvitationPayloads.swift:ApproveBookingPayload]` (2026-12-11, Phase 2):
  the body of `POST /api/bookings/{id}/approve` when the coach sends a message with the approval: one key,
  `message`, trimmed. `init?(message:)` is `nil` for a blank message or none: an approval without one has no
  body at all, the request as it was before there were messages, so there is no payload for it.
  `CoachInvitationPayload` is the body of `PUT /api/me/coach/invitation`: `text` trimmed, and the key left out
  for a blank text or none, never `null`, so what clears the stored text is an empty object. Neither judges a
  length: the sheet does before it sends (`ApproveInvitation.isTooLong`, `offersSavingUsual`)
  [`lily/Features/Coaches/Models/CoachInvitationPayloads.swift:CoachInvitationPayload`].
- `[lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.init(url:)]` (2026-12-11, Phase 2): the
  link to a coach's page is `https://<AppConfig.AssociatedLinks.host>/coach/<coachId>`: what a coach hands
  out, as text or as a QR code, and what opens that page in the app. `init?(url:)` accepts that one shape and
  nothing else. The URL must stand on the app's own ground by `AssociatedLink.parts(of:)`
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)): the scheme
  `AppConfig.AssociatedLinks.scheme` (`https`) and the host `AppConfig.AssociatedLinks.host` (`api.iskra.red`)
  in whatever letter case, no port, no user and no password (since 2026-12-13, the corrections round: `host`
  is `iskra.red`, the site's, which every link the app writes stands on, and a link is accepted on any of
  `AppConfig.AssociatedLinks.acceptedHosts`, `iskra.red` and `formerHost`, `api.iskra.red`, whose links are in
  people's hands; so `init?(url:)` reads a coach link of either host and `url` writes `iskra.red` alone). Its
  path, read percent-encoded as it was written,
  must begin with `AppConfig.CoachLinks.pathPrefix` (`/coach/`, in that letter case), and what follows must be
  an id and nothing more (`isCoachID(_:)`). So a path without an id, a slash after the id, a further segment,
  another first segment, `..` and every percent-encoded spelling of an id are no coach link, and nothing but
  an id ever reaches a request path or a log line. A query and a fragment are let through and never read: the
  association file matches the path whatever follows it, so a link something decorated on its way still opens
  the page. The value does not ask whether there is such a coach: the page it names reads the coach and says
  so when there is none ([`../Services/EGM.md`](../Services/EGM.md),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)`,
  `lily/Config/AppConfig+CoachContact.swift:pathPrefix`,
  `lily/Config/AppConfig+AssociatedLinks.swift:AssociatedLinks`].
- `[lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.url]` (2026-12-11, Phase 2):
  `init(coachID:)` takes any text. `url` is `nil` for an id no link can carry (`isCoachID(_:)` false), so the
  app never hands out a link it would not open; otherwise it is `AssociatedLink.url(path:)` over the prefix and
  the id, with no query and no fragment, and reads back through `init?(url:)` as the same value.
  `isCoachID(_:)` is whether the whole of a text matches `AppConfig.CoachLinks.coachIDPattern`
  (`^[A-Za-z0-9_-]{1,128}$`: one to 128 Latin letters, digits, `_` and `-`), by `String.matchesWhole(_:)`
  ([`../../../Core/Validation/EGM.md`](../../../Core/Validation/EGM.md)), so a line break after an id is no
  part of one. The page is anyone's to read and the link carries no secret, so the id may be logged, which an
  invite link's token never is. `AssociatedLink` is shared with the group chat's invite link
  (`GroupChatInviteLink`, [`../../GroupChats/Models/EGM.md`](../../GroupChats/Models/EGM.md)), whose path and
  fragment are its own rule
  [`lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.isCoachID(_:)`,
  `lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.url(path:fragment:)`,
  `lily/Config/AppConfig+CoachContact.swift:coachIDPattern`].
- `[lily/Features/Coaches/Models/HelloLine.swift:HelloLine]` (2026-12-11, Phase 2): a ready line of "Say
  hello": what someone says or asks a coach before a first session, whatever the sport. Three, in `allCases`
  order: `firstSession`, `whatToBring`, `whereToMeet`. The raw value names the line in identifiers
  (`AccessibilityIdentifiers.sayHelloLine(_:)`) and in log lines, which never carry its words; `id` is the raw
  value. `text` is the words that are sent, in the app's language:
  `AppBranding.Coaches.RequestSent.firstSession`, `whatToBring` and `whereToMeet`, by an exhaustive switch, so
  a fourth line does not compile until it has its words. What sends a line, and once, is `RequestSentModel`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/HelloLine.swift:HelloLine.text`,
  `lily/Config/AppBranding+RequestSent.swift:firstSession`,
  `lily/Config/AccessibilityIdentifiers+RequestSent.swift:sayHelloLine`].
- `[lily/Features/Coaches/Models/HelloLine.swift:calledName]` (2026-12-11, Phase 2): on `String`, the name a
  person of this display name is called by in a line that speaks to them: the first word, cut at whitespace,
  which is the first name where the name has one. A first word that ends in a period (an initial, a title) is
  no name to call someone by, so the whole name stands, as it is; so does a name that holds no word. "Say
  hello" names the coach by it over `shownCoachName` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  `Booking.bookerFirstName`, which the invitation greets by, has no such exception: it takes the first word
  whatever it ends in.
- `[lily/Features/Coaches/Models/ProposedTime.swift:Booking.proposedTime(for:now:)]` (2026-12-12, Phase 3): the
  proposal that stands at `now` as the side `role` is on reads it on the session's page, and `nil` while none
  stands (`standingProposal(now:)`). `part` is what the reader does about it: `answers` when
  `mustAnswerProposal(as:now:)`, the other side proposed and the reader accepts or declines; `waits` when
  `canWithdrawProposal(as:now:)`, the reader proposed, waits for the other side and may take the proposal
  back; `reads` otherwise, a side this build cannot name is in it (the reader's or the proposer's) and the
  reader is told and offered nothing. `currentStart` and `currentEnd` are the time the session has, which an
  accepted proposal replaces. `otherName` is the other person of the booking (`counterpart(for:)`) by the name
  a line calls them by (`String.calledName`), except an account that is gone, which keeps its whole
  placeholder where a name would be cut to its first word
  [`lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime.Part`].
- `[lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime]` (2026-12-12, Phase 3), the card's words.
  `title` says who proposes, as the reader is told: `AppBranding.Coaches.NewTime.proposes(_:)` around
  `otherName` for `answers`, `youProposed` for `waits`, `proposed` for `reads`. `waitingLine` is whose answer
  the proposer waits for (`NewTime.waiting(for:)`), `nil` for anyone but the proposer.
  `proposedLine(_:)` is the proposed time in full (`SessionTimeFormat.session(from:to:)`), and
  `replacedLine(_:)` the time the session has inside `NewTime.instead(of:)`. Neither passes a moment to be
  relative to, so both days are named by their date, on the day before the session too: the two lines read
  alike, and the sentence takes a date in every language, never "Tomorrow"
  [`lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime.title`,
  `lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime.replacedLine(_:)`].
- `[lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.init(booking:role:now:)]` (2026-12-12,
  Phase 3): a new time that stands for a booking, as the lists tell the side that reads them: the one line
  the session's card says and, where the reader is the one to answer, the row under "To answer". The
  initializer fails while no proposal stands for the booking at `now`: there is none, it was dropped, the
  session was called off or began, or the proposed time itself has passed. `isReadersOwn` is true when `role`,
  a side this build can name, made the proposal. `counterpart` is the other side of the booking: who
  proposed, or who is waited for. It carries `role` and not a rule: whether the reader must answer is
  `Booking.mustAnswerProposal(as:now:)`, which the agendas ask
  [`lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.isReadersOwn`].
- `[lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.cardLine(_:)]` (2026-12-12, Phase 3), the
  lists' words. `cardLine(_:)` is the one line a card of the session says: to a reader who did not propose,
  `SessionProposals.proposed(_:)` around the new time ("New time proposed: Sat 12 Dec, 13:00 – 14:00"); to
  the side that proposed, `SessionProposals.waiting(_:for:as:)`, the new time and the other side by the name
  they are called by ("You proposed …, waiting for Marta"), an account that is gone by the placeholder its
  cards show. The waiting line has two keys, one per side that reads it, so a language that does not decline
  a name can say whose answer it is. A proposal by a side this build cannot name reads as somebody else's to
  both sides. `title` is the heading of the row under "To answer", `SessionProposals.proposes(_:)` around the
  counterpart's whole shown name. `newTime(_:)` is the session as it would be and `currentTime(_:)` the time
  it has now inside `SessionProposals.insteadOf(_:)`; `sessionLine(_:)` is the row's last line, the current
  time and the offer's name joined by `AppBranding.Groups.caption`, one sentence the row draws on as many
  lines as it takes. The days are named by their date, never as "Tomorrow": the line sets a proposed time
  beside the session's own, and a relative day inside a sentence reads wrong in most of the app's languages
  [`lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.title`,
  `lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.sessionLine(_:)`].
- `[lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination]` (2026-12-12, Phase 3): the page
  where another start is picked for a session, pushed by value over the session's own page: the booking as
  that page holds it, whose starts are read; the side the caller is on; and `handOver`, the way back for the
  booking as the page of starts leaves it, `nil` for one opened over no session's page. Which page this is
  the booking and the side say alone: `==` and `hash(into:)` are written by hand over those two and leave
  the way back out, so two destinations for the same booking and side are the same route whatever they
  carry, and the value stays `Hashable` for a navigation path. The session's page makes one only for a side
  that may propose (`SessionPageViewModel.newTimeDestination`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver]` (2026-12-12, Phase 3): the way back
  from a page pushed over a session's page: `hand(_:)` passes the booking as that page's write left it, or
  `nil` for one the backend no longer has for the caller, to the closure it was made with, so the session's
  page shows it at once, before any read of its own. The route's value carries it because a pushed page is
  built from that value alone. It is a `@MainActor final class`, not a value: bound to the main actor, so
  the `Sendable` value that carries it stays `Sendable`. It holds only the closure; whoever makes one holds
  the session's page weakly inside it, so a destination left on a path keeps no page alive and a hand-over
  to a page that is gone does nothing
  [`lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver.hand(_:)`].
- `[lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft]` (2026-12-12, Phase 3): the
  coach's notes on a finished session as their sheet fills them: what was worked on is required, the
  homework is not. `init(notes:)` is what an edit starts from, the stored notes' two texts, or two empty
  ones for a first write. Both travel trimmed: `trimmedSummary` is the summary without the whitespace
  around it, `trimmedHomework` the homework likewise, or `nil` when nothing but whitespace was written.
  `issues` lists every rule of the notes' route the draft breaks, the summary's first: `summaryMissing` for a
  trimmed summary that is empty, `summaryTooLong` over `AppConfig.Coaches.notesSummaryLimit` (1000),
  `homeworkTooLong` over `AppConfig.Coaches.notesHomeworkLimit` (600). Lengths are counted in code points of
  the text as it is sent (`String.codePointCount`), as the backend counts them, so an emoji of several
  UTF-16 units counts once. `isValid` is no issue at all
  [`lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.issues`,
  `lily/Config/AppConfig+SessionChanges.swift:notesSummaryLimit`,
  `lily/Config/AppConfig+SessionChanges.swift:notesHomeworkLimit`].
- `[lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.describes(_:)]` (2026-12-12, Phase
  3): whether `notes` are this draft as the backend stored it: the stored summary is the trimmed summary and
  the stored homework the trimmed homework, both absent counting as equal. The times are not compared. It is
  how a save whose answer was lost is recognised on the booking read back (`BookingWriter.saveNotes`,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)), how the sheet tells that nothing was edited
  (`SessionNotesViewModel`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and how the mock answers a save
  of the two texts a booking already carries without stamping an edit.
- `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent]` (2026-12-12, Phase 3): what a
  session's page shows of the coach's notes to one side at one moment. Notes the booking carries are shown,
  `notes(_:canEdit:)`, whatever the device's clock says of the session's end, since the backend took them
  once it was over; `canEdit` is `Booking.canWriteNotes(as:now:)` at that moment, so it is the coach's alone,
  false on a device whose clock is still before the end, and false once the account of the person who booked
  is gone, whose notes are then only read. Without notes: `invitation` for whoever may write, the coach of a
  finished session nothing is written about, yet or any more; `nothing` for everyone else, which is the
  person who booked while nothing is written, anyone before the session ended, a booking that is no
  confirmed session, and the coach of someone whose account is gone
  [`lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent.init(booking:role:now:)`].
- `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite]` (2026-12-12, Phase 3): what the
  sheet's last write left of a session's notes: `answer`, the booking as the backend answered it, with the
  notes of a save or without any after a removal, and `replaced`, the notes the sheet opened on, which that
  write replaced or took down (`nil` for a first write). A page draws the answer while its own copy of the
  booking is behind it, and reads the booking again behind every write. `BookingNotes.changedAt` is what two
  copies are compared by: `updatedAt` when the notes were edited, else `writtenAt`
  [`lily/Features/Coaches/Models/SessionNotesContent.swift:BookingNotes.changedAt`].
- `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.latest(over:)]` (2026-12-12,
  Phase 3): the copy to draw of `page`, a session page's own copy of the booking. In order: the page's copy
  when it is another booking's or shows the same of the notes as the answer, with whatever else it has read
  since; the answer when the page's copy carries no notes, since it then dates from before a save; the
  page's copy when the write is known to follow no change at all (a removal that took down nothing the sheet
  knew of hides nothing); otherwise the page's copy only when its notes changed after the ones this write
  stored or took down, and the answer in every other case. The change the write follows is the save's own
  notes' `changedAt`, or after a removal that of the notes it took down, since a booking without notes says
  nothing of when they went. Words that differ at the very instant of a save are taken for older, so notes
  written again within the same second as a removal are not hidden by the copy that still carries the
  removed ones. `Booking.holdingLatestNotes(against:)` is the same from the page's side: this copy, unless
  the write handed in is ahead of it, and this copy for no write
  [`lily/Features/Coaches/Models/SessionNotesContent.swift:Booking.holdingLatestNotes(against:)`].
- `[lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.isReached(by:)]` (2026-12-12,
  Phase 3): whether `page` has caught up with a save: it is the same booking, the answer carries notes, and
  the page carries those very notes or notes that changed after them. From then on the page's copy counts
  alone, also when it later comes without notes. A removal is never caught up with by sight: a copy without
  notes may as well date from before they were written, so `isReached(by:)` is false for every page after a
  removal, and for a page without notes after a save. What the section does with the answer is in
  [`../Views/EGM.md`](../Views/EGM.md) and [`../ViewModels/EGM.md`](../ViewModels/EGM.md).
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.packs]` (2026-12-12, Phase 4): an offer without packs
  carries no key for them, in both directions. The init reads an empty list as none, the hand-written
  `init(from:)` exists only to do the same for a decoded empty list, and the synthesized encoder leaves an
  absent optional out, so an offer equals itself as it is sent and an offer without packs is sent as it was
  before there were any. `listedPacks` is the list or an empty one. Packs are no term of a session request:
  `hasSameTerms(as:)` compares the id, the length and the price as before, so a coach who adds, edits or
  removes a pack does not make a booking request for the offer stale. `lists(_:)` is true only for a pack
  the offer lists exactly, count and price: what a pack request agreed to
  [`lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.lists(_:)`].
- `[lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.saving(with:)]` (2026-12-12, Phase 4): what a pack
  saves is the whole percent of its sessions one by one (`priceOneByOne(of:)`: the offer's price times the
  count, `nil` for a free offer, which has no packs), rounded down in `Decimal` so it never promises more
  than it gives: `nil` when the pack saves less than one percent, costs as much as or more than its sessions,
  or the offer has no price to compare with. `CoachOffer.savingText(percent:)` is the one wording of that
  number, as the app's locale writes a percent (`AppLocale.locale`), for the coach's lines and the player's.
  Since 2026-12-13 `CoachOffer.savingNote(percent:)` is the one note built on it, "save 10%"
  (`AppBranding.Coaches.PlayerPacks.saving(_:)`), which stands after a pack's price on either side's screens:
  a coach's page (`packRowLine(_:)`) and the coach's own lines (`CoachOfferPackSummary.line`)
  [`lily/Features/Coaches/Models/CoachOffer+SavingText.swift:CoachOffer.savingNote(percent:)`].
- `[lily/Features/Coaches/Models/OfferPack.swift:CoachOffer.hasValidPacks]` (2026-12-12, Phase 4): the
  backend's rules (the contract's 4.1) on an offer as it is stored: no packs is valid; otherwise the offer
  has a price that is not free, at most `AppConfig.Coaches.packsPerOffer` packs, no two with the same number
  of sessions, and each pack with a count inside `packSessionsRange`, a price in the offer's currency that is
  more than nothing, acceptable to `Price.isAcceptable(amount:)` and no more than its sessions one by one. It
  is what the mock's save judges ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Models/OfferPackDraft.swift:OfferPackDraft]` (2026-12-12, Phase 4): a row's `id` is
  its identity in the editor's list, the offer draft's to give (`addPack()` numbers a new row one above the
  highest), never on the wire and no part of what the pack is: the hand-written `==` and `hash(into:)`
  compare `sessions` and `priceText` alone, so an offer opened twice makes equal drafts and
  `CoachOfferDraft`'s own equality (which says whether the editor holds a change) is not moved by where a row
  stands. `packDrafts(of:locale:)` makes the rows of a stored offer in the offer's order, numbered from
  nothing, each price as `Price.inputText` writes it in the draft's locale, so the text and its amount agree.
- `[lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.issues(of:)]` (2026-12-12, Phase 4): the
  rules of one row, in the order the row shows its fields. The sessions first: outside
  `AppConfig.Coaches.packSessionsRange` is `sessionsOutOfRange`; the same count as a row that stands before
  it is `sessionsRepeated` (the earlier of two equal rows carries no issue, the later does). Then the price,
  one issue at most: an empty text or an amount of nothing or less is `priceMissing`, text that is no number
  `priceUnreadable`, an amount `Price.isAcceptable` refuses `priceOutOfRange`, and, only when the offer's own
  price reads as more than nothing, a pack dearer than its sessions one by one `priceAboveSessions`.
  `packIssues` is everything the packs break, each issue once: the list's own first (`tooManyPacks` for more
  than `packsPerOffer`; `offerIsFree` when the offer's price is typed as nothing, empty or a zero, while an
  offer's price that cannot be read is the offer's own issue and not this one), then each row's in row
  order; empty for an offer without packs. `CoachOfferDraft.offer` is `nil` while any stands, so an offer
  that passes never earns the backend's `400`.
- `[lily/Features/Coaches/Models/OfferPackDraft.swift:CoachOfferDraft.addPack]` (2026-12-12, Phase 4):
  `canAddPack` is true only for an offer with a price and fewer than `packsPerOffer` rows; `addPack()` does
  nothing otherwise. A new row takes the first of `AppConfig.Coaches.suggestedPackSessions` (5, 10, 20) no
  other row has, else the first free count of the range, else the range's lower bound, and no price yet.
  `storedPacks` is the packs as they are stored: each row with a readable price as an `OfferPack` priced in
  the offer's currency, the smallest count first; a row without a readable price is left out, which
  `packIssues` has already named. `saving(with:)` of a row is the stored rule over the typed amounts, `nil`
  while there is nothing to say.
- `[lily/Features/Coaches/Models/CoachOfferPackSummary.swift:CoachOfferPackSummary]` (2026-12-12, Phase 4): the
  one line the coach's own screens say a pack in. From a stored offer it always exists; from a draft's row
  only once the row's price is an amount above nothing. `terms` is, since 2026-12-13, the pack's
  `OfferPack.termsLine`, "5 sessions for €180" (until then "5 sessions · €180", the plural copy and
  `Price.text` joined by the caption's dot); `line` adds, after the caption's dot, `CoachOffer.savingNote`,
  "save 10%" (until 2026-12-13 a copy of the coach's own, "saves 10%"), only where the pack saves a whole
  percent. An offer lists one pack per count, so the count is the summary's `id`. `packNote(under:)` is what
  stands under a row in the editor: the first rule the row breaks, else what the pack comes to, else nothing
  (a row with no price yet and no issue cannot occur, since a missing price is an issue). `showsPacks` is
  true for an offer with a price and for a free one that still holds rows, which stay to be removed;
  `packsAreFull` only for a priced offer with exactly `packsPerOffer` rows; `packListIssue` is the first of
  `tooManyPacks` and `offerIsFree`, the two rules that are the list's and not a row's.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedOffers]` (2026-12-12, Phase 4): each offer
  is rebuilt with its `packs`, so `SaveCoachPayload` carries each offer's packs and no key for an offer that
  lists none: an offer saved without packs loses the ones it had, which is how the editor removes them and
  why a save from an app that knows no packs removes them too (the contract's 4.4, "Older builds";
  `docs/notes/coaches.md`, Phase 4).
- `[lily/Features/Coaches/Models/SessionPack.swift:SessionPack]` (2026-12-12, Phase 4): the id is the
  `clientPackId` the booker's device chose. The offer, the count and the price are as they stood at the
  request and never change; what moves is `status`, `closedBy`, `used`, `remaining`, `answeredAt` and
  `closedAt`, through the backend alone (the copy-returning functions are what the mock stores and answers;
  the app never edits a pack it holds except `counting(used:)` in the packs store,
  [`../State/EGM.md`](../State/EGM.md)). `used` is the backend's count: the pack's sessions that are
  confirmed, whenever they are, or asked for and not yet started; `remaining` is `sessions` less `used`,
  never below nothing. `counting(used:)` keeps both in range whatever it is handed, and `leftShare` is the
  share still to book clamped between nothing and all of it, also for counts that do not add up, and nothing
  for a pack of no sessions. A decoded pack with an unseen status or closing side still decodes
  (`PackStatus.unknown`, `BookingRole.unknown`).
- `[lily/Features/Coaches/Models/SessionPack.swift:SessionPack.canBook]` (2026-12-12, Phase 4): the rules of
  who may do what, each a function of the stored status and the side, with no clock: a pack never expires and
  a request has no start that passes. `canAnswer(as:)`: the coach, while `pending`. `canWithdraw(as:)`: the
  person who asked, while `pending`. `canClose(as:)`: either named side, while `active`. `canBook`: `active`
  with `remaining > 0`. A side this build cannot name may do nothing, and a status it cannot name offers
  nothing. `role(of:)` is the booker's side for the booker's id, the coach's for the coach's, `nil` for a
  guest and an outsider. `endedAt` is `nil` while the pack is a request or a pack to book from (and for an
  unseen status), the answer's time for a declined one, the closing time for a withdrawn or closed one, each
  falling back to the earlier stamp. A pack whose every session took place is closed by the backend, by
  nobody: `closed` with `closedAt` and no `closedBy` (`finishing(at:)` is the mock's copy of it); a
  withdrawal is no answer, so `cancelling(at:)` leaves `answeredAt` absent.
- `[lily/Features/Coaches/Models/SessionPack.swift:SessionPack.listsBefore]` (2026-12-12, Phase 4): the
  backend's order of a list, the newest request first and two of one instant by their ids. The packs store
  places a write's answer by it and picks the bookable pack by it. `holds(_:)` is true for a booking whose
  `packId` is the pack's id. `counterpart(for:)` is the person who asked for the coach's side and the coach
  for every other side, an unnamed one included, each under the name the rows show (the localized "Deleted
  user" once the account is gone; `coachDeleted` is never sent by the backend, the contract's 4.4).
  `terms` is the pack as an offer lists one, its count and price.
- `[lily/Features/Coaches/Models/PackRequest.swift:PackRequest]` (2026-12-12, Phase 4): `clientPackId` is
  chosen once (a `let`, by default a new lower-case UUID) and becomes the pack's id, so a repeat after a lost
  answer finds the stored request and a repeat with other details is refused. The pack travels as the person
  saw it on the offer, with the length of its sessions: `PackRequestPayload` is `clientPackId`, `offerId`,
  `sessions`, `price` and `minutes` (the offer's), and the backend refuses a pack the offer no longer lists
  and one of sessions of another length (`OFFER_CHANGED`). `describes(_:)` is true for a stored pack with the
  request's id, coach, offer id, offer length and terms: how a replay is told from a reused id and from
  another person's pack. The request's identity as a sheet's item is its `clientPackId`. Which id a request
  made again goes out under is the ledger's ([`../Interfaces/EGM.md`](../Interfaces/EGM.md),
  `PackRequestKeeping`).
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.packID]` (2026-12-12, Phase 4): a `var`,
  `nil` for a session paid for by itself, set by the booking page while the caller books from a pack and
  cleared by its switch to pay for this one instead ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  `CoachScheduleViewModel+Pack.swift`). The pack is part of what was asked: `describes(_:askedFor:)` also
  requires `booking.packId == packID`, so the same session from another pack, or paid for by itself, is
  another request. `clientBookingId` stays a `let`, so flipping the switch after an answer was lost retries
  under the same booking id with another pack, which is other details under that id
  (`docs/notes/coaches.md`, Phase 4, Known gaps). `BookingRequestPayload.packId` is the request's `packID`
  and is left off the wire when there is none; the route and the other keys are unchanged.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.packId]` (2026-12-12, Phase 4): `packId` and
  `packSessions` (the pack's size) are absent for a session asked for by itself and are set by the backend
  alone; `takenFromPack(id:sessions:)` is the mock's copy. `packLine(for:)` goes by `packSessions`: "From
  your pack of 5" to the person who booked, "From a pack of 5" to the coach, `nil` without it. Since
  2026-12-13 the line is `String.unbroken`: every space of it is a no-break one, and it stands on a line of
  its own, which it keeps to.
  `offerFact` (2026-12-13) is what was asked for on the offer's own line: the booking's `offerLine` for a
  session of no pack and, for one taken from a pack, the offer's name and its length alone, the length kept
  to one line (`String.unbroken`, [`../../../Core/Foundation/EGM.md`](../../../Core/Foundation/EGM.md)). A
  session from a pack shows no price, since the pack was the agreement; the pack's line stands under the
  offer's in the price's place, and it is the view that draws the two
  ([`../Views/EGM.md`](../Views/EGM.md), `SessionFacts`). Until 2026-12-13 one function, `offerLine(for:)`,
  made the pack's words the last part of the offer's line: the words held together, but the line wrapped
  before them and left the caption's dot at the end of the line above
  [`lily/Features/Coaches/Models/PackFacts.swift:Booking.offerFact`].
- `[lily/Features/Coaches/Models/PackFacts.swift:CoachOffer.packRowLine]` (2026-12-12, Phase 4): a pack's row
  under the offer's price on a coach's page is "Pack of 5 · €210 · save 6%", the saving only where there is
  one (`CoachOffer.savingNote(percent:)` since 2026-12-13). Until 2026-12-13 a request's line was "5 sessions
  for €210" (`OfferPack.requestLine`) and the coach's wording of the same pack was a copy of its own
  (`CoachOfferPackSummary.line`, "saves"); both are gone, see the next entry.
- `[lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine]` (2026-12-13): one rendering of a
  pack's terms on every screen of either side, "5 sessions for €210": `termsLine` is
  `AppBranding.Coaches.PlayerPacks.sessionsFor(_:price:)` over the count and `price.text.unbroken`, so the
  price keeps to one line and the words before it wrap as words do. Its callers: the sheet that asks for a
  pack and the page it turns into, a waiting request under "My packs" (`MyPackListing.countLine`), the
  coach's request card (`CoachingPackRow.terms`) and the coach's own lines of an offer's packs
  (`CoachOfferPackSummary.terms`). `OfferPack.termsLine(sessions:price:)` is the same for a conversation's
  row and a notice, which name the two in parts: the whole line where both are named, "5 sessions"
  (`AppBranding.Coaches.Dashboard.sessions(_:)`) or the price alone where one is, `nil` with neither
  [`lily/Features/Coaches/Models/PackFacts.swift:OfferPack.termsLine(sessions:price:)`].
- `[lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing]` (2026-12-12, Phase 4): a pack is listed
  under "My packs" only while the person who asked can still do something with it: take the request back
  (`pending`) or close the pack (`active`, with nothing left included). A pack that ended (declined,
  withdrawn, closed by either side or by the backend) and one in a status this build cannot name make no
  listing, so an ended pack is listed nowhere on My sessions. `isWaiting` is the request; `countLine` is the
  pack's terms (`pack.terms.termsLine`, "5 sessions for €135") on a request, "2 of 5 left" on an approved
  pack with something left and the "none left" copy otherwise; `leftShare` is the meter's share on an
  approved pack and `nil` on a request; `waitingLine` names the coach by the name they are called by, on a
  request only; `offersBooking` is `canBook`,
  `offersClose` and `offersWithdraw` the two rules above. `offerLine(of:)` says the offer and its length of
  any pack, listed or not (the page a request's sheet turns into says it too).
- `[lily/Features/Coaches/Models/PackQuestion.swift:PackQuestion]` (2026-12-12, Phase 4): what "My packs" asks
  before it writes, one centred alert's worth: `close` or `withdraw` of one pack, identified by the pack's
  id, with its title, message and two answers from `AppBranding.Coaches.PlayerPacks`. It decides nothing:
  whether the write is offered is `MyPackListing`'s.
- `[lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks]` (2026-12-12, Phase 4): the coach's side of
  the caller's packs as the Coaching pane lays it out, a function of the packs alone and of no moment.
  `requests` are the ones the coach can still answer (`canAnswer(as: .coach)`), the one that has waited
  longest first (the backend's order reversed); `held` are the approved ones (`canClose(as: .coach)`), the
  newest first as the backend lists them, the ones with nothing left included: each stays until either side
  closes it or the backend finishes it, since a session cancelled before its start goes back into it. A
  declined, withdrawn or closed pack is in neither, so an ended pack is listed nowhere on the pane.
  `toAnswerCount` is `requests.count`. A `CoachingPackRow` words one pack: `client` (the person who asked,
  "Deleted user" once the account is gone), `offerLine` ("Lesson · 60 min", the offer as it stood at the
  request), `terms` (since 2026-12-13 `pack.terms.termsLine`, "5 sessions for €180"; "5 sessions · €180"
  until then) and `left` ("4 of 5 left", `AppBranding.Coaches.CoachPacks.left(_:of:)`, which is the player's
  copy). The length and the price each keep to one line (`String.unbroken`), so a wrapped line never breaks
  inside either; since 2026-12-13 the words of `terms` before the price carry ordinary spaces (until then
  the count, "5 sessions", kept to one line as well).
- `[lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer]` (2026-12-12, Phase 4): what stands
  under "To answer" from two lists, each by its own read. `requests` and `proposals` are the agenda's,
  `packRequests` the packs'; `count`, the number beside the heading, is every card and row under it, each
  once. What is counted is drawn: a request for a pack stands whatever the bookings' read came to. `lead` is
  what stands where the session requests would while there is none to draw: `waiting` while the bookings
  have not answered, `failed` when they could not be read and none is held, and, once the bookings answered
  (empty or content), `nothing` only when nothing waits on either list and the packs' read has said
  something (`packsAnswered`); otherwise `nil`. So "Nothing to answer" is never said before both lists
  answered, and the bookings' wait or retry stands before a pack request and takes nothing away.
- `[lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane]` (2026-12-12, Phase 4):
  the one rule for the pane a notice read from a side lands on: Coaching for the coach's side while the
  caller is a coach, the only time that pane is offered; My sessions for the person who booked, for a side
  this build cannot name, and for a caller a notice calls a coach who is none. `BookingNoticeOpener` reads it
  for a booking's notice and a pack's ([`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/Models/CoachPageOffer.swift:Coach.takesBookings]` (2026-12-12, Phase 4): `listed` and
  not deleted: whether a session or a pack can be asked of the coach at all. One rule for the coach's page,
  the request sheets and a pack's card: a coach who paused or left refuses both, as the backend answers
  `COACH_NOT_FOUND` to either request.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachScheduleDestination]` (2026-12-12, Phase 4):
  `offerID` is the offer the schedule page opens on, a pack's own when the page is reached from the pack's
  card; `nil` opens on the coach's first offer, as every earlier maker of the value does. It is part of the
  value's identity. What the page does with an id the coach no longer lists is the view model's
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.offerLine]` (2026-12-12, Phase 4): the line
  reads as before ("Lesson · 60 min · €40"); its unbreakable spaces now come from `String.unbroken`, the helper
  the pack rows share, where the file replaced the spaces itself until Phase 4.
- `[lily/Features/Coaches/Models/Coach.swift:Coach.locationName]` (2026-12-13, the corrections round): the wire
  rule of the round. A coach's place travels flat, and of it the spot (`latitude`, `longitude`) is always
  there and is what a coach is found by; `locationName` is the venue the coach works at and is absent for a
  coach who agrees a place with each client, whose spot is then the centre of the area they work in. The key
  is omitted, never `null`: on a coach read, on a booking (`Booking.locationName`, the coach's venue as it was
  at the request), on the save (`SaveCoachPayload.locationName`) and on an inbox notice
  ([`../../Inbox/Models/EGM.md`](../../Inbox/Models/EGM.md)). A build of `6674ffa` or before reads the key as
  required and cannot decode a coach, a booking or a notice without it, so the roll-out is gated: Laurel, then
  rose, then the app, and the new app on every phone before any coach is saved without a venue
  (`docs/notes/coaches.md`, 2026-12-13). The other way round, this app against a Laurel from before the round
  has a save without a venue refused with a bare `400`, which reads as the route's fallback
  [`lily/Features/Coaches/Models/Booking.swift:Booking.locationName`,
  `lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload`].
- `[lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venue]` (2026-12-13, the corrections round): what the
  screens read of a coach's place. `venueName` is `locationName` trimmed, a blank one reading as none. `venue`
  is the venue as the map and Maps take it (`EventLocation` of the name and the spot) and `nil` for a coach
  without one: a pin at the centre of an area would send people where nobody is. `placeLine` is what a request
  says of the place before it is sent: the venue, else `AppBranding.Coaches.Place.agreedWithCoach` ("Place
  agreed with the coach") (superseded 2026-12-14: else `AppBranding.Coaches.Place.toBeAgreed`, "Place to be
  agreed", the words the session keeps once it is asked for; `agreedWithCoach` and its catalog key are gone,
  see the bullet of that date at the end of this section). `areaSpot` is the spot whose surroundings say roughly where a coach without a venue
  works, and `nil` for a coach with one, whose place has a name already. `distance(from:)` is meters to the
  spot by the cards' one rule, which lives on `Coordinate` now
  ([`../../../Core/Location/Models/EGM.md`](../../../Core/Location/Models/EGM.md)), and `nil` without the
  user's position. `shownDistance(from:)` is how far a card and the page say the coach is: to a venue as
  measured; to an area in whole steps of `AppConfig.Coaches.areaDistanceStepMeters` (1,000 m), rounded, and
  never less than one step, since a finer figure would say more than the coarse spot does
  [`lily/Features/Coaches/Models/Coach+Venue.swift:Coach.shownDistance(from:)`,
  `lily/Features/Coaches/Models/Coach.swift:Coach.distance(from:)`,
  `lily/Config/AppConfig+CoachArea.swift:areaDistanceStepMeters`].
- `[lily/Features/Coaches/Models/Booking+Venue.swift:Booking.placeLine(now:)]` (2026-12-13, the corrections
  round): a session's venue is read off the booking's snapshot of its coach's place, `venueName` and `venue` by
  the rules above. `awaitsPlace(now:)` is true while the coach named no venue and the session can still take
  place (not `isOver(now:)`). `placeLine(now:)` is what a card says of the place: the venue's name; else
  `AppBranding.Coaches.Place.toBeAgreed` ("Place to be agreed") while `awaitsPlace`; nothing for a session
  without a venue that is over. The app holds nothing that says a place was agreed, so the line stays for the
  whole life of an approved session, also after the coach's invitation named a place: whether it should be
  worded so that it is true in both states is an open call (`docs/notes/coaches.md`, 2026-12-13)
  [`lily/Features/Coaches/Models/Booking+Venue.swift:Booking.awaitsPlace(now:)`].
- `[lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.isChosen]` (2026-12-13, the corrections
  round): where a coach works, as the place picker fills it. Only the spot is stored; `locationName` is what
  the search field holds, finds the spot and never reaches the wire, whose `locationName` is the venue's, and
  `locationDetail` is the picker's detail line, which a coach's pages do not offer. A coach is found by the
  spot, so it must be their own choice: `isChosen` needs a spot and one of three things, `placeChosen` (set on
  the map, or a tapped suggestion whose name still reads in the field), a suggestion whose name was cleared
  from the field, or the stored coach's spot as it came (`standsAsStored`: none set on the map and no
  suggestion taken since, and the spot still the stored one). Other words typed after a suggestion look for
  another spot, so the one found earlier no longer counts, and the device's position is only ever proposed.
  `pinsVenue` is whether the spot may pin a venue: one set on the map in this draft; else, after a tapped
  suggestion, only when that place is a venue (`PlaceSuggestion.isVenue`, recorded by `pick(_:)`); else the
  stored spot of a coach stored with a venue. A town or a district from the suggestions and a spot stored
  without a venue, which the backend keeps coarse, are an area's alone. `init(stored:hasVenue:)` begins an
  edit on the stored spot; `init()` has no spot
  [`lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pinsVenue`,
  `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pick(_:)`,
  `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.init(stored:hasVenue:)`].
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.areaIssues]` (2026-12-13, the corrections round):
  the place in three parts, each with its own line on the page. `areaIssues`: `.coordinateMissing` without a
  spot, `.placeNotChosen` for a spot that is not `area.isChosen`, never both; the page's own hint reads it.
  `venueSpotIssues`: `.venueSpotNotSet` while a venue is named, the area is chosen and its spot does not
  `pinsVenue`, so a venue typed over a town's centre, or named by a coach stored without one, waits for a spot
  of its own: published as it is, the pin, the directions and the calendar would lead to the middle of an
  area. Its line stands under the map's row, where it is put right. `venueIssues`: `.placeNameTooLong` when
  the trimmed `venueName` is longer than `AppConfig.Coaches.locationNameMaxLength` (120, `wireLength`); a
  blank venue is no issue. `trimmedVenueName` is the name as it is stored, `nil` for a blank one
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueSpotIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedVenueName`].
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.pickArea(_:)]` (2026-12-13, the corrections
  round): a tapped suggestion is the area (`area.pick(_:)`). A place that is a venue also names the venue
  (`venueName` and `suggestedVenueName` become its title), unless the coach typed the venue's name in this
  draft (`venueNameIsTyped`: a name that is neither the stored coach's nor the one a tapped venue gave), which
  stays (since 2026-12-15 a venue the tap renames also loses the stored meeting point, which described the one
  it replaced: the item of that date at the end of this section). A place that is none takes back only a name
  an earlier suggestion gave; a stored or a typed name
  stays and then waits for a spot of its own (`venueSpotIssues`). `storedVenueName` and `suggestedVenueName`
  are bookkeeping and never on the wire. `isUserEdit(since:)` is whether the draft differs from a pristine one
  by the user's doing: a spot the flow only proposed is none of theirs (`PlacePickingDraft.isUserEdit` on the
  area), anything else is
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.venueNameIsTyped`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.isUserEdit(since:)`].
- `[lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)]` (2026-12-13, the corrections
  round): the one rule of the spot a save stores, as the backend keeps it. With a venue the spot as it came,
  since it is the venue's pin; without one the spot rounded to `AppConfig.Coaches.areaDecimals` (2 decimals
  of a degree, about a kilometre: the centre of an area; `Coordinate.rounded(toDecimals:)`, halves away from
  zero). `isStored(_:as:)` is whether a stored spot is what a save of this draft keeps of a spot: the very
  spot with a venue; without one any spot within the grain of it (`Coordinate.isWithinGrain(ofDecimals:from:)`),
  never an equal one alone, since this device and the backend round a half apart. The mock's save
  (`Coach.saving`), the flow's last look (`preview(at:)`) and the check of a save whose answer was lost
  (`matches(_:)`) all go by it
  [`lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.isStored(_:as:)`,
  `lily/Config/AppConfig+CoachArea.swift:areaDecimals`].
- `[lily/Features/Coaches/Models/NamedArea.swift:NamedArea]` (2026-12-13, the corrections round): a spot and
  what the device's geocoder calls its surroundings. The name is kept with the spot it was asked about, so it
  is never read for another one; the wire carries no area name
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md): `CoachPageArea`, `CoachProfileEditor.namedArea`;
  [`../Implementations/EGM.md`](../Implementations/EGM.md): `InMemoryCoachCache`).
- `[lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks]` (2026-12-13, the corrections round; the owner:
  "preload next weeks schedule"): the starts a page of starts has read, week by week of the device's calendar,
  and what it reads next. An answer is kept with the coach-changes version it was asked at: a change anywhere
  makes it stale, and a stale week keeps its grid until it is read again. `state(of:)` is nothing yet
  (`.loading`), the grid, `.empty` for a grid without a start, or `.failed`. `read(showing:next:at:in:)` is the
  read that brings the week on screen, `nil` while its answer is fresh; it brings `next` in the same request
  where that one is not fresh either and the days of both lie within `AppConfig.Coaches.daysPerRequestRange`
  (1 to 14), else the week alone. `readAhead(of:showing:at:in:)` is the read of a week off screen the page
  leans on (the one the pages lead on to, the one that holds the choice), marked `isAhead`; `nil` while there
  is no such week, while it is the week on screen, while its answer is fresh, and while the week on screen is
  not fresh: a read that failed for the week on screen is not followed by one nobody waits for. So a move
  costs one request at most, and a week kept fresh none. `keep(_:of:at:horizon:)` gives each week of the read
  the starts that fall in it, up to the horizon, and clears its failure. `fail(_:)` marks only a week on
  screen that has nothing to show: a read ahead, and a week read along with another, leave no mark and are
  asked for again once on screen. `renewed()` is pull-to-refresh and Try again: every kept answer is stale,
  its grid staying up, and every failure is forgotten
  [`lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.read(showing:next:at:in:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.readAhead(of:showing:at:in:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.fail(_:)`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:KeptWeeks.renewed()`,
  `lily/Features/Coaches/Models/KeptWeeks.swift:StartsRead`].
- `[lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.pageable(at:calendar:)]` (2026-12-13, the
  corrections round): the weeks a page of starts pages through, in order, this one among them: from the week
  that holds `now` (or from this one, where it begins earlier) to the last that begins within the booking
  horizon, by the rules of `hasPrevious` and `hasNext`. `query(through:in:)` is the `from` and `days` of one
  slots request that covers this week and every week up to `last`: the coach's dates from the one this week
  begins on to the one the last instant of `last` falls on. Two weeks are fourteen of the coach's dates on the
  coach's own clock and fifteen on another, which one request may not ask for; such a device reads each week
  by itself [`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.query(through:in:)`].
- `[lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight]` (2026-12-13, the corrections
  round; the owner: "immideatly teleports me to the enlarged view 'Request sent' instead of expanding it with
  animation"): how tall the sheet of a session request stands. The sheet rests at half where half holds the
  form and whole where it cannot (`rest(halfHoldsTheForm:)`: the accessibility type sizes, a regular width's
  form sheet). The heights on offer (`offered`) are settled when the sheet opens, the rest and whole, or whole
  alone for a sheet that opened with the choice of a pack, and do not change with what the sheet comes to
  hold; only the one chosen among them does (`stand`), which is a change the system animates, so the sheet
  grows where it stands. `holds(packChoice:sent:)` raises the sheet for the choice of a pack or "Request
  sent", and nothing that goes again (a pack that ended while the sheet was up) lowers it.
  `dragged(to:sent:)` takes the user's drag: to whole, the sheet is whole; a drag that leaves "Request sent"
  below whole answers `true`, the close, as Done (since 2026-12-15 not while that close is `held`, a first
  message being on its way: `dragged(to:sent:held:)`, the item of that date at the end of this section); one that would lower the choice of a pack is not followed
  (the sheet stays whole and offers whole alone from then on, the one case where the heights on offer change
  under a sheet); any other drag is theirs and lowers the form
  [`lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.dragged(to:sent:)`,
  `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.holds(packChoice:sent:)`].
- `[lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.init(booking:now:)]` (2026-12-13, the
  corrections round; the owner: "'Finished' sessions mark also looks like a disabled button"): how a booking
  or a pack stands, as its mark says it: the words, and what the glyph beside them signals. Of a booking at
  `now`: the words are what became of one that is over (`standing(now:)`), else the status's name; the signal
  follows `status(now:)`, `waiting` for a request, `confirmed` for an approved session still ahead and
  `finished` once it is over, `calledOff` for a declined, a cancelled and an expired one, `unnamed` (words
  alone) for a status this build cannot name. So a session reads confirmed to its last second and a request
  expired from its start. `waiting(_:)` is a mark in the words handed in ("Waiting for Aylin"), for a pack's
  request. Which glyph a signal draws, and that the accent is on the confirmed one alone, is the view's
  ([`../Views/EGM.md`](../Views/EGM.md), `SessionMark`)
  [`lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.Signal`,
  `lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.waiting(_:)`].
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion]` (2026-12-13, the
  corrections round): what is asked before a booking is called off, from its card on My sessions and at the
  foot of its own page, in words. A confirmed session is asked about as "Cancel this session?" with "Cancel
  session" and "Keep session", a request that still waits as "Cancel this request?" with "Cancel request" and
  "Keep request" (`AppBranding.Coaches.Sessions`); the message is the same for both and says who is told: the
  coach reads that the person is told (`Dashboard.answerMessage`), anyone else that the coach is
  (`Sessions.cancelMessage`). `init(for booking:)` is the question for a booking as the person who booked it
  is asked: a session's cancel for an approved one, a request's withdrawal for anything else. A request's
  withdrawal asks first because a card is one tap target now, so a tap that meant the card must call nothing
  off, and because the coach is told of a withdrawal (the inbox kind `booking_withdrawn`, the row event
  `withdrawn`) [`lily/Config/AppBranding+SessionCards.swift:cancelRequestTitle`,
  `lily/Features/Coaches/Models/SessionAction.swift:SessionCancel.confirmation`].
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.cards]` (2026-12-13, the corrections
  round; the owner: "some animation of session desappearance when I cancel the session", "hide 'Called off'
  And 'Past' sessions by default"): `FoldedSessions` names the two sections of My sessions that stand folded
  to their heading until it is opened, what will not take place and what is over, neither of which asks
  anything of the caller; `bookings(in:)` is the section's bookings, `calledOff` or `past`. Whether a section
  is open is the view model's ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `cards` is which cards stand
  where, by the bookings' ids, section by section (to answer, the next session, waiting, upcoming, called
  off, past): the same while the same bookings stand in the same places, whatever else changed on them, so a
  card's leaving a section, or its arrival in one, is what a pane animates on and a card whose words change
  moves nothing. `CoachingAgenda.cards` is the same of today, this week, later and recent;
  `CoachingToAnswer.cards` of the session requests, the pack requests and the proposed times
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:FoldedSessions`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.cards`,
  `lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer.cards`].
- `[lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare]` (2026-12-13, the corrections round; the
  owner: "the share button sometimes opens with only second attemp"): what the share in the bar of a coach's
  page does. `awaited`: no coach is on screen yet and the page's read may still bring one; the action is there
  and off, so the bar's item is the same one when the coach arrives. `none`: nothing to pass on, now or later
  (the read failed with nobody on screen, or the account is gone); the bar holds no share. `link`: anyone's
  page, the link goes to the system's share. `sheet`: the caller's own page, the sheet with the QR code.
  `isOffered` is every case but `none`; `isReady` every case but `none` and `awaited`. Which case stands is
  `CoachPageViewModel.share` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `ShareRequest.coachPage(_:
  coachID:)` names the request in the log by the coach's id ("the page of coach <id>"), which is no secret.
- `[lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm.paneChanged(to:)]` (2026-12-13, the
  corrections round): whether Find's filter form is up. The form is Find's alone: its presenter, the
  toolbar's button, stands on that pane only, so a pane that is not Find holds no filter form, shown or
  pending. A form left up when the pane changed under it (a notice's landing while it showed) would present
  itself again, unasked, the next time Find came back; a landing on Find leaves it up.
- `[lily/Features/Coaches/Models/Coach+Venue.swift:Coach.placeLine]` (2026-12-14, after the judges looked):
  one wording for "no venue yet" on every screen. `placeLine` answers the venue's name, else
  `AppBranding.Coaches.Place.toBeAgreed`, "Place to be agreed": what the request's summary says before it is
  sent is what the session's card and page say once it is asked for (`Booking.placeLine(now:)`), and what
  the coach's page says under "Around <town>". Until this date a coach's page and a request said "Place
  agreed with the coach" and a session "Place to be agreed" (the second judge's B4: two wordings for one
  fact). `AppBranding.Coaches.Place.agreedWithCoach` and its key are gone
  [`lily/Config/AppBranding+CoachContact.swift:AppBranding.Coaches.Place.toBeAgreed`].
- `[lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.choice(_:)]` (2026-12-14, after the judges
  looked): the chosen start where it is one of this week's, and `nil` for no choice and for a start chosen in
  another week, which is nothing this week's grid draws. A week holds its own first instant and not its
  last, which is the next week's first. It is what a page of starts hands its grid, so a start chosen in
  one week is drawn again by that week's page alone ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight]` (2026-12-14, after the judges
  looked): its rules are unchanged (one was added on 2026-12-15, the held close: the item of that date
  below). What was open on 2026-12-13 is known now: a transaction without
  animations does not reach the system's change of a sheet's height, so the sheet grows under Reduce Motion
  as it does without it, like a sheet's rise; the branch of the view that claimed to cut the growth is gone
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:)]` (2026-12-15, the last
  wave): whether a booking still stands as `asked` did when a question about it was raised: the same booking
  (`id`), answered no further (`status`) and at the same start (`startsAt`). The caller's word on a question
  holds for what the question named, so a booking that was approved, called off or moved behind it is asked
  about again and is not acted on: confirming "Cancel this request?" after the coach approved must not call
  off the confirmed session (the second-look review of the notices, N1 of `LAST-FIX-BRIEF.md`). Nothing else
  of the booking is compared: a time the coach proposed for a request behind the question, notes, a price,
  leave the word standing. The two screens that ask judge by it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `MySessionsViewModel.cancel(_:)` and
  `SessionPageViewModel.cancelAsAsked()`).
  (Superseded 2026-12-18, the fixes before the merge: the rule takes what the word is about, every word on a booking
  is held against it through `BookingWordGating` and not a cancel's alone, a booking that moved behind a cancel's
  question is asked about again only where the question's words change, and `cancelAsAsked()` is gone; the items of
  that date at the end of this section.)
  Whether a booking can still be cancelled at all is not this
  rule's (`Booking.canCancel(now:)`): a booking that stands as asked past its start is sent, and the
  backend's refusal says what happened.
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.meetingPointIsTyped]` (2026-12-15, the
  last wave): whether the meeting point is the coach's own words, typed in this draft: not blank and not the
  stored coach's (`storedMeetingPoint`), which say where to meet at the stored venue. `pickArea(_:)` reads
  it: a tapped venue that gives the venue another name (the name after the tap differs from the one before
  it) clears the meeting point unless it was typed in this draft, since the stored words described the venue
  that was replaced ("Clubhouse door, court 3" under another club's name; Q2 of `LAST-FIX-BRIEF.md`). A
  meeting point typed in this draft is the coach's word about the place they are choosing and stays; a tap
  that leaves the venue's name as it was, a typed venue's name (which a tap never replaces) and a place that
  is no venue clear nothing. `storedMeetingPoint` is bookkeeping, as `storedVenueName` is: it never reaches
  the wire and is taken from the other draft in `hasSameContent(as:)`, so whose words the meeting point is,
  is no content, while the words themselves count wherever a venue is named
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.pickArea(_:)`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.hasSameContent(as:)`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.init(coach:)`].
- `[lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.dragged(to:sent:held:)]`
  (2026-12-15, the last wave): "Request sent" never comes to rest at half. A drag that leaves the sent page
  below whole is the close, which the view model drops while a first message is on its way; the drag was
  still followed then, and the page rested at half with its field cut. Now a drag on the sent page while
  its close is `held` is not followed: the sheet stays whole, the lower height is taken off offer from then
  on (`offersWholeAlone`), and `false` is answered, the rule a drag that would lower the choice of a pack
  already had. With `held` false the rules of 2026-12-13 stand: on the sent page a drag below whole answers
  `true`; before it, a drag is the user's unless the sheet holds the choice of a pack (T3 of
  `LAST-FIX-BRIEF.md`). The view passes `viewModel.isSayingHello` ([`../Views/EGM.md`](../Views/EGM.md)).
  (Superseded 2026-12-16, the improvements round: the close is dropped by the sheet's host, not by the view
  model, and the view passes the host's `isHeld` (`RequestSheetHost.isHeld`) and calls its `finish()` on a drag
  that answers `true`; [`../State/EGM.md`](../State/EGM.md).)
- (2026-12-15, the last wave) Unchanged, and pinned once more: a venue's name typed by a coach stored
  without a venue is held (`venueSpotIssues`: the stored spot is an area's alone, `CoachAreaDraft.pinsVenue`
  is false for it), and a coach stored at a venue renames it freely over the stored spot, which is the
  venue's own [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueSpotIssues`,
  `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pinsVenue`].
- `[lily/Features/Coaches/Models/SentRequest.swift:SentRequest.section(waiting:packs:)]` (2026-12-16, the
  improvements round: the request's sheet): the landing shows what was requested. The owner chose to be on My
  sessions after Done, uncovered by the panel leaving, so the landing carries the request and the pane brings
  its card's section to the top of the page. `.session(id:)` answers `.waiting` when `waiting`, the sessions
  that wait for their coach, holds a booking of that id; `.pack(id:)` answers `.packs` when `packs`, the ids of
  the caller's listed packs, holds the id; either answers `nil` while the card has not arrived there, so the
  page is asked once it has, and a section that arrives later is shown then. The value carries an id and nothing
  of the booking or the pack: the lists are the truth, and a request whose card does not stand in its section
  moves nothing. `SessionsLandingSection` is also the name of a section's place on the page
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/BookingStanding.swift:BookingStanding]` (2026-12-18, the fixes before the merge: a
  word is given only on what was asked). What happens to a booking while the app is in the background reaches a screen
  by no notice: a session's page left open while the app was away kept the booking it had read and wrote on it, so a
  "Cancel request" there called off the session the coach had confirmed meanwhile. A copy is therefore held with the
  stay of the app it was asked for in (`BookingCopy.stay`, a count of `lily/Core/Changes/AppStays.swift:AppStays`):
  one from another stay than the app is in is older than the app's last return (superseded the same day, after the
  last review: the copy is held against the stay the word was given in, and a copy the screen was handed has no stay
  and is older than any; the next entry). `BookingStanding` is the rule's answer for a word on a booking.
  `.stands(booking)`: as the caller saw it; the word is written on this copy, which is no older than the app's last
  return. `.moved(booking)`: otherwise than the caller saw it, as given; nothing is written on their word. `.gone`:
  the screen holds no copy any more, so there is nothing to judge the word against and nothing is written. `.unread`:
  the copy is older than the app's last return and could not be read, which was reported; nothing is written on it.
  Who decides which is the gate ([`../Implementations/EGM.md`](../Implementations/EGM.md), `BookingWordGate.standing`)
  [`lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy`].
- `[lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy.isNoOlder(than:)]` (2026-12-18, after the last
  review of the fixes before the merge): `stay` is optional. A copy the screen was handed and has not read itself (the
  booking a session's page opens on, read by its opener's list in a stay the page does not know) carries `nil` and
  counts as older than any stay, so a word on it has the booking read first. `isNoOlder(than:)` answers whether the
  copy was read in the given stay or after it; the gate asks it of the stay the word was given in, so a copy read once
  the word was given stands for that word wherever the scene went while the read was out. A list's copies always carry
  a stay (`BookingStamps.stay(of:)`). `BookingStanding` is worded by the word accordingly: `.stands` is a copy no
  older than the word, `.unread` one older than the word that could not be read
  [`lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy.stay`].
- `[lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps]` (2026-12-18, the fixes before the merge): the
  stay each copy of a list was read in. `listRead(in:)` stamps the whole list and forgets every single stamp, since
  the list just read holds every copy anew; `bookingRead(_:in:)` stamps one booking, read or answered by a write
  since; `stay(of:)` is the booking's own stamp where it has one and the list's otherwise. A new value answers 0, the
  stay an app that never left is in. `BookingsRead` carries a list with the stay it was asked for in from the fetch to
  the place that keeps it: the stay is noted as the list is asked for, not as it answers, so an answer that crosses a
  stay in the background is as old as its question
  [`lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps.listRead(in:)`,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps.bookingRead(_:in:)`,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps.stay(of:)`,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingsRead`].
- `[lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:about:)]` (2026-12-18, the fixes
  before the merge): whether the booking still stands as `asked` did when the caller gave their word about it, at a
  tap or when a question was raised. As before: the same booking (`id`), answered no further (`status`) and at the
  same start (`startsAt`). New: a word `about: .proposal` also holds the proposal's id against the one `asked` carried
  (`proposal?.id`), since the other side may take theirs back and propose another behind the question: a decline
  confirmed for Thursday must not decline Friday. A word `about: .booking`, the default, compares nothing of the
  proposal, so a time proposed for a request behind its cancel's question leaves that word standing; notes and a price
  are compared for neither. `SessionConfirmation.word` says which a question's yes is about: `.cancelSession`,
  `.cancelRequest` and `.declineRequest` the booking, `.declineProposal` and `.withdrawProposal` the proposal; the
  accept of a proposed time asks no question and is handed `.proposal` by its caller
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The rule no longer serves the cancel's question alone: the
  approval, the decline and the three answers to a proposed time on a session's page are held against it too, and so
  are the cancel of My sessions and the approval, the decline and the cancel of the Coaching pane, all through
  `BookingWordGating` [`lily/Features/Coaches/Models/SessionCancelQuestion.swift:BookingWord`,
  `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionConfirmation.word`].
- `[lily/Features/Coaches/Models/WrittenName.swift:WrittenName]` (2026-12-18, the fixes before the merge: the approve
  invitation's usual text): a person's first name as someone writes it by hand in a line to them. A word of the line
  (`words`: a run of letters and digits; an apostrophe and a hyphen end one; superseded the same day, after the last
  review: an apostrophe between two letters stays in its word, the next entry) is the name when, with letter case and
  diacritics folded, it is the name whole; or when it begins with a capital letter, begins with the name's stem and
  goes on for at most `AppConfig.Coaches.nameEndingLimit` (3) letters after it: the ending a language gives a name it
  speaks to ("Piotrze", "Іване", "Marto"). The stem is the name without its last letter, which an ending often
  replaces; a name of `nameStemsWholeUpTo` (3) letters or fewer is its own stem, or little would be left to go by. A
  name of several parts goes by its first, and a name with no letter or digit makes no value (nor, since the same day,
  one whose first part is a single letter). The capital keeps an ordinary word apart ("on time" for Tim, "sali" for
  Ala). What it does not tell apart, known and left: a capitalised word that opens a sentence and shares a short
  name's letters ("Time to go" for Tim) reads as the name, and a name that is also an ordinary word ("Will", "May")
  marks a line of the coach's own where that word opens a sentence
  [`lily/Features/Coaches/Models/WrittenName.swift:WrittenName.init(_:)`,
  `lily/Features/Coaches/Models/WrittenName.swift:WrittenName.stands(in:)`].
- `[lily/Features/Coaches/Models/WrittenName.swift:WrittenName.init(_:)]` (2026-12-18, after the last review of the
  fixes before the merge): two rules more. An apostrophe inside a name is part of it, whichever of the three marks it
  was typed as (U+0027, U+2019, U+02BC): `words` keeps an apostrophe between two letters in its word
  ([`../../../Core/Foundation/EGM.md`](../../../Core/Foundation/EGM.md)) and `folded` compares the three marks as one,
  so "В'ячеслав" is found whole and with its ending. Cut at the apostrophe, such a name went by its first letter, "В",
  which is a word of Ukrainian, and every line that held it was taken for the line written for the person. And a first
  part of one letter is an initial ("W. Nowak"), which half the small words of a language would match: `init` answers
  `nil`, the name marks no line, and what the coach wrote is kept as written (`ApproveInvitation.saysWhomOrWhen` reads
  a `nil` name as naming nobody). Known and open: the letters before an apostrophe are part of the word now, so
  "d'Anna" no longer names Anna; and a capitalised ordinary word that is also a name, or opens a sentence on a short
  name's letters, still reads as the name ("Will", "May", "Then" for Theo)
  [`lily/Features/Coaches/Models/WrittenName.swift:WrittenName.folded`,
  `lily/Features/Coaches/Models/WrittenName.swift:WrittenName.isWritten(as:)`].
- `[lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.usualPart]` (2026-12-18, the fixes before
  the merge): what "Save as my usual text" would keep still never holds the line for this person, and is judged of
  `text` trimmed by the first of three steps that applies. The first two stand as they were: what follows the
  generated line while the text starts with it, and the stored usual text while the text still ends with it. The third
  replaces the old third and fourth (`ownLines(of:)`): the text is cut at every line break; the generated line is
  taken out of each line that holds it, and a line that held nothing else is dropped; then every line from the top is
  dropped while it is blank or says whom or when (`saysWhomOrWhen`: the first name as `WrittenName` finds it, or the
  day or the time anywhere in the line, whatever the letter case and the diacritics); what is left is joined with
  `AppBranding.Coaches.ApproveInvite.lineBreak` and trimmed, `nil` when that is nothing. So a text with none of that
  is still the coach's own from its first word and kept whole. What was wrong, in three cases: the text was cut at its
  first line break alone, so a generated line the coach broke in two with Return left its second half, the day and the
  time, in the usual text; the generated line below a line of the coach's own was kept with it; and the name was
  looked for as a substring, so "Tim" in "Please be on time" marked the coach's own line as the person's and dropped
  it, while a whole-word match alone would miss "Cześć Piotrze," and store the name and the day for the next person
  [`lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.ownLines(of:)`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.withoutGreeting(_:)`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.saysWhomOrWhen(_:)`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.askedAnew()]` (2026-12-18, the fixes before the
  merge: requests and packs): a request has two ids. `id` names it on its sheet and in the page's memory and never
  changes: it is the `clientBookingId` the request was first given. `clientBookingId` is the id it goes out under,
  which becomes the booking's, and changes only through `askedAnew()`: the same request, the same `id`, under a new
  `CoachOffer.newID()`. That is for one case: the backend holds the request's earlier sending as a booking that has
  ended (declined or cancelled since, its answer never seen here), which a repeat under the same id would only be
  answered with again, and the sheet then said "Request sent" over a booking that was over. The schedule page asks
  anew and the sheet's host knows the request by `id` throughout ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../State/EGM.md`](../State/EGM.md)). `describes(_:askedFor:)` still compares the booking's id with
  `clientBookingId` [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id`,
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes(_:askedFor:)`].
- `[lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.steps(for:role:now:)]` (2026-12-18, the fixes
  before the merge: the timeline's wording): a request waits for the coach's answer, or for the booker's while a time
  the coach proposed for it stands, which is theirs to accept or decline: a pending booking adds `awaitingBooker`
  where `mustAnswerProposal(as: .booker, now:)` holds (`lily/Features/Coaches/Models/BookingProposal.swift`),
  `awaitingAnswer` otherwise, either ahead and without a date. `title(for:role:)`: whoever is waited for reads
  `awaitingYou` where the other side reads their name: `awaitingAnswer` is "you" for the coach and
  `awaiting(shownCoachName)` for the booker; `awaitingBooker` is "you" for the booker and
  `awaitingClient(shownBookerName)` for the coach. A confirmed step reads `BookingStatus.approved.displayName` for
  both sides: a session is agreed by the coach's approval or by the taking of a time the coach proposed for the
  request, the booking does not say which, and "Confirmed by <coach>" was untrue of the second. The coach's line has a
  role key, `Waiting for %@'s answer (client)`, with an explicit `en` value: the shared key's Russian, Ukrainian and
  Polish values name the coach's part, so given the client's name they told a coach they waited for "coach <client>".
  Known and left: a request that carries the coach's own proposal is still one the coach may answer
  (`Booking.canAnswer(now:)`), so the page offers Approve and Decline under a line that names the client's answer
  [`lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.awaited(for:now:)`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep.title(for:role:)`,
  `lily/Config/AppBranding+Session.swift:awaitingClient`].
- `[lily/Features/Coaches/Models/Coach.swift:Coach.init(from:)]` (2026-12-22, photos): `avatar` is read with
  `decodeIfPresent` and a missing `photos` reads as none, so a backend that sends neither is a coach without a
  photo and without photos, and the list never fails for it. The photos keep the order they arrive in. `saving(_:
  at:named:)`, the owner's save, keeps the photos and the circle: neither is the draft's, and the photos have
  writes of their own. `holding(_:avatar:)` sets both at once, and the circle must be named each time, `nil` for
  none, so a write of the photos can never drop the circle by leaving it out
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`,
  `lily/Features/Coaches/Models/Coach.swift:Coach.holding(_:avatar:)`].
- `[lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto]` (2026-12-22, photos): a photo's `id` is the id of the
  upload it was made from, which is how a write of it is recognised as landed. All five keys are required; a key
  this build does not know is ignored. `photo` is its two addresses as a `RemotePhoto`; `aspect` is width over
  height, and a square for a photo whose size is not known (a side of zero or less), so a tile takes its shape
  before the bytes arrive. `longestSide(filling:)` is the photo's longest side in points when it fills a frame of
  that size and is cut where it overhangs: the frame's height times the aspect for a photo wider than the frame,
  the frame's width over the aspect otherwise, whichever side of the result is longer. It is what a filled
  frame's decode is sized to, so a wide photo in a square tile is not drawn from too few pixels. A coach holds up
  to `AppConfig.Media.coachPhotosMax`
  [`lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto.aspect`,
  `lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto.longestSide(filling:)`].
- `[lily/Features/Coaches/Models/PendingCoachPhoto.swift:PendingCoachPhoto.State]` (2026-12-22, photos):
  `uploading` carries the share of the bytes sent, and exactly zero means the picture waits its turn or is being
  prepared; `failed` is an upload or an add that failed, whose tile offers another try; `ready` is uploaded and
  waiting for the coach to exist, which only the become-a-coach flow reaches. `preview` is the picture's small copy
  once it is prepared; the tile is empty until then.
- `[lily/Features/Coaches/Models/PhotoLift.swift:PhotoLift.target(at:among:frames:)]` (2026-12-22, photos): the
  first of `ids` other than the lifted one whose frame holds the point, or `nil`: the place the lifted tile takes
  when it is let go. Only the photos shown are asked, so a tile that is gone is never a target, and letting go
  over nothing, or over itself, moves nothing.
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk(photos:)]` (2026-12-22, photos): the walk
  is `intro`, `sports`, `about`, `offers`, `place`, `hours`, then `photos` only where photos are taken, then
  `preview`. The photos step and its two pages are titled `AppBranding.Photos.coachStepTitle`; the step's caption
  names the limit (`coachStepCaption(limit: AppConfig.Media.coachPhotosMax)`) and the two pages have none
  [`lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardTitle`,
  `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardCaption`].
- A review carries nobody's account id (2026-12-25). `mine` is decoded with `decodeIfPresent` and is encoded only when
  set, so a review that is not the caller's has no such key, as the backend sends it. `read(signedIn:)` answers
  the review itself to a signed-in reader and an unmarked copy to a guest: nobody the backend cannot name owns a
  review [`lily/Features/Coaches/Models/CoachReview.swift:CoachReview.read(signedIn:)`].

- **2026-12-25.** `applied(to:of:)` replaces dates in the order the edits of that week were made; an edit's `base`
  is the date as drawn when it was made; `removeEdits(of:notStandingOn:)` keeps, per date, the edits whose
  chain of bases starts at the stored date and takes out the rest, of that week alone.
- **2026-12-25.** `canBeAskedFor` is `startsAt >= moment + AppConfig.Coaches.minLead`, Laurel's `min-lead`.

- **2026-12-26.** `PageReadStarts.applied` gives a coach whose page was read less than
  `AppConfig.Coaches.nextFreeHintLifetime` ago the start that page read (`nil` included), forgets older reads
  and changes no other coach [`lily/Features/Coaches/Models/PageReadStarts.swift:PageReadStarts.applied(to:at:)`].
  `CoachDraft` reads the display name, headline and offer names through `String.asName` and the venue through
  `nonBlankName`; `CoachOfferDraft` its name [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft`,
  `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft`].

## Side Effects

- None. `CoachOffer.newID()` and the default `clientBookingId` of `BookingRequest` draw a random UUID; the default
  zone of `CoachDraft.init(timeZone:)` is the device's. The default calendar of `Coach.nextFreeLine(now:calendar:)`
  and `CoachWeekdays.ordered(calendar:)` is the device's (`.current`), and the wording of `CoachFacts.swift` reads
  the app's language (`AppLocale.locale`, `localized`). The defaults of `SessionTimeFormat.init(locale:calendar:)`
  (2026-12-07) are the app's language and the device's calendar, which is where the device's zone and clock
  come in; a value built with both named reads neither. `Booking.standing(now:)` and `shownCoachName` read the
  app's language through `localized`. Since 2026-12-07 (slice Y4): a new `CoachOfferDraft` draws a random UUID
  for its id by default (`CoachOffer.newID()`), and both its inits default the locale the price is typed and
  seeded in to the app's (`AppLocale.locale`); `Booking.clientLine(format:)` defaults to `SessionTimeFormat()`,
  the app's language and the device's calendar; `CoachingAgenda.init(bookings:now:calendar:)` has no default and
  reads neither the clock nor the device's week. The copy of `CoachWizardStep`, `CoachesSegment.title`,
  `Booking.clientLine(format:)`, `offerLine` and `shownBookerName` read the app's language through `localized`
  (and, for the length and the price of `offerLine`, `AppLocale.locale`); the `SessionTimeFormat` extension of
  `CoachHoursFormat.swift` reads the value's own locale and calendar and two separator constants, no catalog
  key. None of the draft's edits (`CoachDraft+Editing.swift`) reads anything but the draft and
  `AppConfig.Coaches`. Since 2026-12-08 (slice Y7) `CoachDraft.nameIssues` reads `AppConfig.DisplayName` and
  the profile's `DisplayNameDraft`, both pure; `CoachSaveOutcome` holds a value and does nothing. Since
  2026-12-10 `CoachFilterLine`'s default `locale` is the app's (`AppLocale.locale`), its words read the app's
  language through `localized`, and the order of its days is the device calendar's
  (`CoachWeekdays.ordered()`); `CoachFilter.activeCount` reads the filter alone. Since 2026-12-11: none of the
  new values performs I/O, keeps state or reads the clock; every rule that turns with the time takes the moment
  (`CoachDraft.preview(at:)`, `SessionTimeline.steps(for:role:now:)`, `Booking.sessionActions(now:offersChat:)`,
  which is `sessionActions(as:now:offersChat:)` since 2026-12-12,
  `sessionCancel(for:now:)` and `isAnswerable(by:now:)`), and `SessionsAgenda.next` reads the list its agenda
  was built with. `CoachingAgenda.init(bookings:now:calendar:)` still has no default: today and the week are
  the calendar's that is handed in, never the device's by themselves. The copy of
  `CoachesSegment.title(waiting:)`, `CoachProfileRow`, `CoachIntroStatement`, `CoachingTodayRow.facts`,
  `CoachingWeekLine`, `SessionStep.title(for:role:)`, `SessionStep.Ending.title(for:)` and the title of
  `Booking.calendarDraft(for:)` reads the app's language through `localized`, as `Booking.counterpart(for:)`
  does for the name of an account that is gone (`Tombstone`); the number of `title(waiting:)` and
  `CoachingWeekLine.ratingText` are worded in `AppLocale.locale`. `SessionTimeFormat.moment(_:relativeTo:)`
  reads the value's own locale and calendar and one separator constant, no catalog key.
  `CoachProfileStore.profileRow` reads the store's `isCoach`, `hasLoaded` and `loadFailed` on the main actor
  and changes nothing. `CoachDraft.preview(at:)` reads the draft and `AppConfig.Coaches` (the preview's id and,
  through `SlotCalendar`, the step, the lead time and the horizon), nothing of the device. Since 2026-12-11
  (Phase 2): none of the values Phase 2 added performs I/O, keeps state, reads the clock or logs.
  `ApproveInvitation.init(booking:usualText:format:)` words the day and the time in the locale and the zone of
  the `SessionTimeFormat` it is handed, never the device's by itself, and reads the app's language through
  `localized` for the generated line, as `Booking.bookerFirstName` does for the name of an account that is gone
  (`Tombstone`); the rest of `ApproveInvitation` reads its own fields, `AppConfig.Coaches.invitationLimit` and
  one line-break constant. `HelloLine.text` reads the app's language through `localized`; `String.calledName`
  reads the string alone. `CoachShareLink` reads `AppConfig.CoachLinks` and, through `AssociatedLink`,
  `AppConfig.AssociatedLinks`; it opens nothing and asks nothing. `CoachDraft.meetingPointIssues` reads the
  draft and `AppConfig.Coaches.meetingPointLimit`. `ApproveBookingPayload` and `CoachInvitationPayload` hold a
  value; the conformers send them ([`../Implementations/EGM.md`](../Implementations/EGM.md)). Since 2026-12-12
  (Phase 3): none of the values Phase 3 added performs I/O, keeps state, reads the clock or logs. Every rule
  about a new time and the notes takes the moment (`Booking.standingProposal(now:)`, `canPropose(as:now:)`,
  `mustAnswerProposal(as:now:)`, `canWithdrawProposal(as:now:)`, `canWriteNotes(as:now:)`,
  `heldHalfHours(now:)`, `proposedTime(for:now:)`, `ListedProposal.init(booking:role:now:)`,
  `SessionNotesContent.init(booking:role:now:)`, `CoachingRecentRow.init(booking:now:)`,
  `SlotCalendar.isOpen(_:minutes:now:)`, `WeekSpan.hasPrevious(at:calendar:)` and `hasNext(at:)`), and the
  copies of `Booking` that stamp a time take the instant (`acceptingProposal(at:)`, `writingNotes(_:at:)`).
  `ProposedTime`'s and `ListedProposal`'s lines word their times in the locale and the zone of the
  `SessionTimeFormat` they are handed and read the app's language through `localized`
  (`AppBranding.Coaches.NewTime`, `SessionProposals`), as `CoachingTodayRow.standing`,
  `CoachingRecentRow.notesLine` and `facts(_:relativeTo:)` do (`AppBranding.Coaches.Notes`, `Sessions`);
  `CoachingRecentRow.facts` names its day relative to the moment it is handed, never the clock's.
  `SessionNotesDraft` reads the draft and `AppConfig.Coaches.notesSummaryLimit` and `notesHomeworkLimit`;
  `SessionNotesWrite` compares the two bookings it is given and nothing else. `ProposeTimePayload`,
  `ProposalAnswerPayload` and `SessionNotesPayload` hold a value; `RemoteBookingRepository` sends them
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `SessionHandOver` is the one type here that
  does something when called: `hand(_:)` runs the closure it was made with, on the main actor, once per call;
  what that closure does (the session's page takes the booking, or learns that it is gone) is its maker's
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). It keeps no state of its own, and nothing in this
  directory navigates: `NewTimeDestination` is a value a path holds.
- Phase 4 (2026-12-12): none. Every pack type is a `nonisolated` value without I/O, and none reads the clock:
  a pack's rules name no moment. The default `clientPackId` of `PackRequest` draws a random UUID
  (`CoachOffer.newID()`); the wording (`CoachOffer.savingText(percent:)` and `savingNote(percent:)`,
  `CoachOfferPackSummary`,
  `CoachingPackRow`, `MyPackListing`, `PackQuestion`, `PackFacts.swift`) reads the app's language through
  `AppLocale.locale` and `localized(_:)` when asked and keeps nothing; `OfferPackDraft` and the draft's
  `amount(of:)` parse a typed price in the draft's own locale. `PackRequestPayload` and the `packId` of
  `BookingRequestPayload` hold a value; `RemotePackRepository` and `RemoteBookingRepository` send them
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `SessionPack.counting(used:)` and the other
  copies answer a new value and change nothing held anywhere; the one caller that keeps such a copy outside
  the mock is `MyPacksStore.countSession` ([`../State/EGM.md`](../State/EGM.md)).
- (2026-12-13, the corrections round) None in the eleven new files or in what the round changed: every type is
  a value, performs no I/O, logs nothing and reads no clock (`KeptWeeks` takes the version, the zone and the
  horizon; `SessionStanding`, `Booking.awaitsPlace(now:)` and `placeLine(now:)` take `now`). `KeptWeeks`
  decides what a page reads and sends nothing: the request is the view model's, through `StartsFlight`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), [`../Services/EGM.md`](../Services/EGM.md)).
  `RequestSheetHeight` chooses among heights and presents nothing; `CoachPageShare` and `FindFilterForm` name
  what a view does and do nothing. `SessionCancelQuestion`, `Coach.placeLine`, `Booking.placeLine(now:)` and
  `ApproveInvitation` read the string catalog through `AppBranding`. The one wire effect is the body:
  `SaveCoachPayload` leaves `locationName` out for a coach without a venue, and with it `meetingPoint`
  [`lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload`].
- (2026-12-15, the last wave) None added: `Booking.standsAs(_:)`, `CoachDraft.meetingPointIsTyped` and
  `RequestSheetHeight.dragged(to:sent:held:)` compare and choose and perform nothing. The log line of a
  cancel that met a changed booking is the view models' ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- (2026-12-16, the improvements round: the request's sheet) Still none: `SentRequest` and
  `SessionsLandingSection` are values, and `section(waiting:packs:)` reads the two lists it is handed.
- (2026-12-18, the fixes before the merge) None added. `BookingCopy`, `BookingStanding`, `BookingsRead`,
  `BookingStamps` and `BookingWord` are values; `standsAs(_:about:)`, `WrittenName` and
  `ApproveInvitation.ownLines(of:)` compare and choose and perform nothing (`WrittenName` folds strings through
  Foundation and reads two constants); `askedAnew()` answers a copy under a new id and sends nothing.
  `SessionStep.title(for:role:)` reads the string catalog through `AppBranding` as before, one key more and two fewer.
  The read before a word, the popup of a session that moved behind its cancel's question and every log line of the
  rule are the gate's and the screens' ([`../Implementations/EGM.md`](../Implementations/EGM.md),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- (2026-12-22, photos) Still none: values. `PendingCoachPhoto` holds a decoded `UIImage` the model read from the
  prepared small copy; the type itself reads nothing.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `CoachTimeValuesTests` (the two scalars, skipped and
  repeated times, an interval's end as a moment), `HoursIntervalTests`, `SlotCalendarTests` (Berlin's two clock
  changes as the plan's L1 note counts them, holds judged by overlap, a date computed in Auckland), `WeekGridTests` (a device in New York and in Kathmandu over a coach in Berlin), `CoachModelTests` (the
  rating's arithmetic, a booking's rules per side, the draft's issues), `CoachCodingTests` (every contract sample of
  `lilyTests/Support/CoachFixtures.swift:ContractSamples`, the payloads' keys and omissions, round trips). Since
  2026-12-07 (slice Y6a) those samples are Laurel's own JSON, copied from its strict-JSON suites (each names the
  constant it is); they were the plan's. `CoachCodingTests.aFractionalPriceReachesTheRequestBodyExactly` pins a
  price of 19.99 from the decoded coach into `BookingRequestPayload`'s body.
- The review fixes (2026-12-07, slice Y6a), under the same command: `WeekGridLinesTests` (the booking grid
  marking the hours its rows skip and nothing before its first row, the coach's grid with an hour of margin and
  the gaps before and after, a gap the coach asked to see drawn as rows, a week that holds nothing showing every
  row of the editor, the margin staying inside the day, `startsPastTheHorizonAreNotDrawn`);
  `WeekGridTests.coveringRowsAndClosedCellsAnswerTheirInstant` (an `EditorRows` grid, a closed cell's instant, a
  day outside the week); `SessionsAgendaTests.aBookingStandsInTheSectionOfItsStatus` (a declined and a cancelled
  session ahead in `calledOff`, the nearest first, and in `past` once their time has passed);
  `CoachPriceScaleTests.thereIsNoScaleWithoutAPriceInTheCurrency`, `aListAtOnePriceRunsFromNothingUpToIt` and
  `aCapInForceIsAlwaysOnTheScale`; `CoachFactsTests.aFreeOfferBesidePricedOnesIsNamedBesideThem`;
  `BookingRefusalTests.theMocksBookingsFollowTheBackendOnACancelAndOnACoachWhoIsGone` (a cancel leaves
  `answeredAt` as it was, a read offers no review of a coach whose account is gone) and
  `CoachModelTests.anAnswerOrACancelMovesTheStatusAndStampsIt` (the status and `cancelledBy` of a cancel);
  `WeekGridLinesTests.rowsLessThanAStepApartAreNoGap` (slice Y6b: rows a quarter hour off each other, with and
  without a range, make no gap and no backwards range).
- The screens' values (2026-12-06, slice Y2), under the same command: `CoachFilterTests` (each criterion, the
  default, `clear`, a cap in another currency), `CoachFilterStoreTests` in the same file for `PersistedCoachFilter`
  (what this build cannot offer is left out, every key missing, equal selections storing the same bytes),
  `CoachPriceScaleTests` (the span, the larger steps of a wide spread, no scale without a price in the
  currency, a list at one price, a cap in force, the far end as any price), `CoachFindStateTests` in
  `lilyTests/Coaches/CoachPriceScaleTests.swift`
  (the order of `resolve`, and `CoachesSegment.offered`) and `CoachFactsTests` (the price line, a free offer
  beside priced ones, an offer's price and length, the next free start, the weekdays' order and names, a deleted
  coach's name). The destinations and `CoachPageOffer` have no
  suite of their own: `CoachPageViewModelTests` and `CoachReviewsViewModelTests` exercise them.
- Find's filter in words and as a count (2026-12-10), under the same command: `CoachFilterLineTests`
  (`lilyTests/Coaches/CoachFilterLineTests.swift`), in a fixed locale (`en_IE`):
  `theDefaultsSayNothingAndCountNothing`, `everyCriterionIsOnePartInTheSheetsOrder` (five parts and a count of
  five: "Tennis", "20 km", a part that begins "up to " and holds the amount, "4.5+ rating", which is
  `RatingNumber`'s text, and "Mon, Wed"), `activeMeansAtLeastOneCounted` (`isActive == (activeCount > 0)` over
  three filters) and `eachCriterionAloneIsCountedOnceAndNamedOnce` (each of the five criteria set alone on
  the defaults: `activeCount` is 1 and the line has one part, so the button's count and the line never part
  over one criterion).
- The booking screens' values (2026-12-07, slice Y3), under the same command: `SessionsAgendaTests` (a booking
  in the section of its status, the called-off ones among them, a request whose start passed and a confirmed
  session until it ends, how what is over stands, a status this build cannot name, a deleted coach's name), `SessionTimeFormatTests` (a session as
  its day and its hours, the calendar's zone, today, tomorrow and yesterday by the calendar's days, a week from
  its first day to its last, a column's weekday and date, a twelve-hour clock's cell and row, the zone's name;
  British and American English, Berlin and New York, whatever the machine is set to),
  `WeekGridTests.aStartIsFreeOnlyWhileTheGridOffersItFree` (`WeekGrid.isFree(_:)` over grids drawn in Berlin, New
  York and Kathmandu: free, taken, no start at all, another week) and
  `CoachFindStateTests.findAndMySessionsAreOfferedToEveryone` in `lilyTests/Coaches/CoachPriceScaleTests.swift`
  (both segments for a coach and for anyone else, and their titles). `CoachScheduleState` has no suite of its
  own: `CoachScheduleViewModelTests` exercises every case; its `phase` and `WeekGrid.init(span:)` (2026-12-10),
  which views alone read, are pinned in `WeekGridTests`: `aStatesPhaseLeavesItsGridOut` (two different grids
  are one phase, every other state its own) and `aWeekNotAnsweredYetNamesItsDaysAndHoldsNoCell` (the span,
  its seven days, no row and no cell on any day). `CoachDestination.init(booking:)` and `CoachIntro.shownName`
  (2026-12-10) are pinned by `CoachCacheTests.aPageWithNothingCachedDrawsWhatItsOpenerKnew` and
  `CoachCacheTests.aBookingOfADeletedCoachIntroducesTheTombstone` (`lilyTests/Coaches/CoachCacheTests.swift`). No unit test reads `CoachOffer.termsText` or
  `BookingRequest.id`: the schedule's offer control and the request sheet
  are walked by `lilyUITests/LilyCoachBookingTests` (`./scripts/ci.sh ui`).
- A request's terms (2026-12-07, slice Y5), under the same command:
  `OfferChangedTests.aRequestCarriesTheOffersTermsAsShown` (`lilyTests/Coaches/OfferChangedTests.swift`: a request
  takes the offer's id, length and price; `agrees(with:)` holds for the same offer and for a renamed one, and
  not for another length, another price, a free offer in place of a priced one or another offer);
  `OfferChangedTests.theBodyIsTheOneTheBackendAccepts` (`BookingRequestPayload` against the two bodies Laurel's
  suite accepts, `ContractSamples.bookingRequestBody` and `freeBookingRequestBody` in
  `lilyTests/Support/CoachNoticeSamples.swift`: the same keys, `minutes` always, `price` only for a priced
  offer); `CoachCodingTests.theBookingReviewAndOverridePayloadsOmitWhatIsNotSet` (the body's keys with and
  without a price and a note); `CoachModelTests.aRequestKeepsItsIdAndSendsItsNoteTrimmed` and
  `CoachModelTests.aRequestRecognisesItsStoredBooking` (`describes(_:)` over the coach, the start and the note);
  `MockRequestCapsTests.anOfferChangedSinceItWasShownIsRefused` (a replay with the same terms describes the
  stored booking, the same id with another price does not). `CoachOffer.hasSameTerms(as:)` has no test of its
  own: `OfferChangedTests.theSchedulePageReadsTheCoachAgainAndClosesTheSheet` and
  `OfferChangedTests.aChangeThatLeavesTheTermsAloneKeepsTheSheet` exercise it through `CoachScheduleViewModel`
  (a longer offer, a renamed one); no unit test hands it a changed price or a free offer. The tests build
  requests through `BookingRequest.fixture` and a test-only `init(coachID:offerID:startsAt:note:clientBookingId:)`
  (an hour, free) in `lilyTests/Support/CoachFixtures.swift`.
- The coach's side (2026-12-07, slice Y4), under the same command: `CoachDraftEditingTests` (a typed name beside
  a proposed spot is no chosen place, a tapped suggestion choosing it until its name is reworded, a spot set on
  the map, a stored coach's place read as chosen, a proposed spot alone being no edit of the user's, the detail
  line joining the name on the wire and counting against its length, up to three sports, an offer replaced by
  its id or joining while there is room, the last offer kept, a rule put in its place with the list kept in
  order, a rule removed by its index, a draft brought back to the stored coach; since 2026-12-13, the
  corrections round, the place's tests of this list stand re-pinned in `CoachDraftPlaceTests`, and the detail
  line's is gone with the line) and, in the same file
  (`lilyTests/Coaches/CoachDraftEditingTests.swift`), `WeeklyHoursNormalizedTests` (the same hours on different
  days joined, overlapping and touching rules merged, a longer day leaving the rule it shared, the order, an
  invalid rule dropped and a second pass changing nothing); `CoachOfferDraftTests` (a new offer, the name's
  limits, a price the field cannot read, one beyond the backend's limits, the stored offer trimmed, free without
  a price and priced in the currency picked beside it, a stored offer seeding its price in the draft's locale, a
  free stored offer taking the user's currency, the slider snapping a length to its steps, a line for every
  issue); `HoursRuleDraftTests` (a new rule as the one offered first, a rule needing a day and an end after its
  start, the weekdays stored Monday first, a start moved past the end moving the end along, the starts and the
  ends on offer, a tap on a day, a line for every issue); `CoachHoursFormatTests` (weekdays as runs and lists, a
  rule's hours reading as a session's do, hours that close at midnight, a time of day on the locale's clock in any zone, the slider's
  length reading as an offer's does (`CoachOffer.lengthText(minutes:)`), "ago" never pointing ahead, an ordinal
  in English alone); `CoachingAgendaTests` (the
  requests still to answer, the confirmed sessions split into this week and later with the week's count, the
  week as the calendar's, a new client and which session this would be, the offer line, a deleted booker's
  name); `CoachFindStateTests.coachingIsOfferedOnlyToACoachAfterMySessions` in
  `lilyTests/Coaches/CoachPriceScaleTests.swift` (the third segment, its place and its title);
  `CoachModelTests.aDraftNamesEveryRuleItBreaks` (the route's issues and their order; `Issue.allCases` counts
  twenty since 2026-12-11 (Phase 2), the route's seventeen and the name's three; nineteen from slice Y7,
  2026-12-08, until then); and
  `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage` (`CoachWizardStep.owning(_:)` answers a step
  of `walk` for every issue, the name's included). No unit test reads the chrome copy of `CoachWizardStep`
  (`wizardTitle`,
  `wizardCaption` and the rest), and none pins anything of `CoachingDestination`, `CoachOfferRoute` or
  `CoachRuleRoute` (since 2026-12-11 the first two stand on a path as plain values in `StackPageRuleTests`,
  `AppNavigationCoachesTests` and `HomeNextSessionViewModelTests`): the flow's pages
  and the coach's own pages are walked by `lilyUITests/LilyCoachingTests` (`./scripts/ci.sh ui`). No unit test
  reads the two `hasRoom` lists directly: `CoachDraftEditingTests` pins the limits through `canAddOffer` and
  `canAddRule`, which read them.
- The name and the outcome (2026-12-08, slice Y7), under the same command:
  `CoachNameTests.theDraftJudgesTheNameByTheProfilesLimits` in `lilyTests/Coaches/CoachNameTests.swift` (a blank
  name is `.nameMissing` for `nameIssues` and nothing for `issues`; thirty-two code points pass and a
  thirty-third is `.nameTooLong`; the default name between spaces is `.nameIsPlaceholder` and the same letters
  in lower case are a name; each of the three is owned by `.about` and has its message; a full draft still
  makes a `SaveCoachPayload`); `CoachModelTests.aDraftStartsFromTheStoredCoachAndKnowsWhenItWasSaved` (a draft
  made from a stored coach starts without a name, and `matches(_:)` holds for a draft under another name than
  the coach's); `CoachModelTests.aDraftNamesEveryRuleItBreaks` (nineteen cases then; twenty since 2026-12-11,
  Phase 2).
  `MockCoachNameTests.theMockRefusesACoachForAnAccountUnderTheDefaultName` reads `Coach.saving(_:at:named:)`
  with a name (the coach is stored and listed under the profile's); the test double
  `FakeMyCoachRepository` (`lilyTests/Support/CoachDoubles.swift`) calls it without one, and no test asserts
  that the stored name then stays. `CoachSaveOutcome` has no suite of its own: its four cases and `coach` are
  read by `MyCoachStoreFreshnessTests` in `lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`
  (`aSaveRefusedForWantOfANameSaysSo`; `aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach`, `.notStored`,
  `.stored` and `.existing` in turn), by `MyCoachStoreTests` (`aSaveRepeatsALostRaceAndReportsARefusal`,
  `savingCreatesTheCoachAndTellsTheSiblings`) and by `CoachWizardGuardTests`
  (`aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` expects `.existing` with the stored
  coach). That the body has no name key:
  `CoachCodingTests.theSavePayloadCarriesTheContractsKeys`, whose draft has a name and whose body has exactly
  the contract's ten keys (its draft has no meeting point; with one the body has an eleventh, Phase 2 below).
  `displayName` counting in `hasSameContent(as:)` is pinned through the editor
  (`CoachNameTests.aCoachsPageSavesAChangedNameThroughTheProfile`). As rendered, on the about page of the flow
  (`./scripts/ci.sh ui`): `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (no way on without a name, nor
  under "Player", each with its message).
- The doors, the longer flow, a session's page and the reworked panes (2026-12-11), under the same command, in
  `lilyTests/Coaches/`. The panes: `CoachingAgendaTests` (`requestsAreTheOnesStillToAnswerNearestFirst`,
  `confirmedSessionsSplitIntoThisWeekAndLater`, `todayHoldsTheDaysConfirmedSessionsInOrderAndMarksTheOnesThatAreOver`
  with a row's `facts`, `aSessionIsOverFromItsEndAndARequestGoneFromItsStart`, `atMidnightTodayIsAnotherDay` with
  the session that runs past midnight under `thisWeek`, `whenTheWeekTurnsLaterIsThisWeek`,
  `aDayWhoseSessionsAreOverHasNoneAhead`, `todayIsTheDayOnTheCalendarsClock` (New York against Berlin),
  `theDayAndTheWeekGoByOneCalendar` and `theWeekBeginsOnTheCalendarsFirstWeekday`; no test reads `hasSessions`
  any more); `CoachingWeekLineTests` (`theLineCountsTheWeeksSessionsAndThePeopleNewToTheCoach`: four sessions,
  someone new with two of them counted once, a request and the weeks around counting for nothing, the rating
  named aloud; `aPartWithNothingToSayIsLeftOut`: "0 sessions" stands, no new client and no rating say
  nothing), which is also where `CoachingAgenda.newClientsThisWeek` is pinned;
  `SessionsAgendaTests.theNextSessionIsTheEarliestConfirmedOneThatHasNotEnded` (whatever order the bookings are
  held in, one under way still the next, a request and a cancelled session never); `CoachesSegmentTitleTests`
  (`aPaneWithNothingWaitingKeepsItsName`, for zero and for a negative number, and
  `whatWaitsOnAPaneIsCountedAfterItsName`: "Coaching · 2", "My sessions · 11").
  The flow: `CoachWizardModelTests.theFlowWalksSevenStepsFromThePageThatAsksNothing` and
  `theWalkReachesTheLastLookAndPopsBackToAnyStep` (the walk's order; only a step of the walk is popped to,
  neither `.map` nor `.done`), with `everyIssueHasAStepOfTheWalkAndAMessage` as before; `CoachDraftPreviewTests`
  (`theDraftIsDrawnAsASaveWouldStoreIt` under `draftPreviewID`,
  `theCoachIsNewWithTheNextFreeStartTheGeneralHoursGive` against `SlotCalendar.nextFree(minutes:now:)`,
  `theNextFreeStartIsTheShortestOffersAndKeepsTheLeadTime`, `aDraftWithoutHoursOrPausedHasNoFreeStart`,
  `aDraftWithoutASpotMakesNoCoach`); `CoachWizardEndTests.theLastLookIsTheCoachTheDraftWouldMake`, and
  `theEndLeavesOnce` and `theEndsScheduleRowOpensTheSchedule` for the two cases of `CoachWizardExit`.
  A session's page: `SessionActionTests` (`theGridOffersTheWayThereAndTheCalendarOnlyWhileTheSessionIsAhead`,
  `whatIsOfferedTurnsAtTheStartAndAtTheEndToTheSecond`, `theGridStandsItsActionsInRowsAndTheLastMayBeShorter`,
  `theFootOffersTheCancelOfTheCallersSide`, `onlyTheCoachAnswersAndOnlyWhileTheRequestWaits`,
  `theOtherPersonIsTheOtherSideOfTheBooking` for `SessionCounterpart`, an unknown side and a deleted coach,
  `theCalendarDraftIsTheSessionAtItsPlaceInTheCoachsZone` for both sides' titles,
  `theZoneIsNamedOnlyWhenTheClocksDiffer`: Berlin, Warsaw, New York); `SessionTimelineTests` (a request
  waiting, the reminder while it is still to come, a finished session ending on the review while it is open and
  never for the coach, a declined request, a cancel with and without the approval before it, a request expired
  at its start, the standing turning to the second, `aStandingThisBuildCannotNameIsAnEndInItsOwnWord`,
  `eachSideReadsTheStepsInItsOwnWords`, `aCancelIsWordedForTheSideThatReadsIt` and
  `aStepsMomentIsItsDayAndItsTime` in `en_GB` on a Berlin calendar). `SessionDestination` has no suite of its
  own: a card's init is read by `MySessionsViewModelTests.aCardOpensTheSessionsPageOnTheTabsPath`, the one
  by id by `BookingNoticeOpenerTests` (`lilyTests/Coaches/BookingNoticeTests.swift`), both by
  `AppDependenciesSessionPageTests` (`lilyTests/App/AppDependenciesSessionPageTests.swift`), and that another
  id or another side is another value by `StackPageRuleTests` (`lilyTests/UI/StackPageRuleTests.swift`);
  `SessionPageViewModelTests` builds its pages by id (`lilyTests/Support/SessionDoubles.swift`).
  `SessionConfirmation` is read through `SessionPageWriteTests`.
  The doors: `CoachDoorHintsTests.theProfilesRowFollowsWhatTheBackendSaidOfTheCaller` (`profileRow` is `nil`
  before the read answered and after a failed one, `.become` for a caller who is no coach, `.coaching` for a
  coach; the two titles, and the two subtitles differing); `CoachDoorPlacementTests` reads the three cases of
  `CoachDoorPlacement` through `CoachDoor.placement`, and `CoachDoorTests` the two of `CoachesSheet` through
  `CoachDoor.sheet`, neither value having a suite of its own; no unit test reads `CoachesSheet.isWizard`.
  No unit test reads `CoachIntroStatement`, the titles of `intro`, `preview` and `done`, or
  `AppConfig.Coaches.reminderLead` by name (`SessionTimelineTests` expects the reminder an hour before the
  start). As rendered (`./scripts/ci.sh ui`): `LilyCoachingTests.testBecomingACoachLandsOnCoaching` walks the
  seven steps, the last look and the end (its pages in `lilyUITests/LilyCoachingTests+Becoming.swift`, the
  intro's statements in `lilyUITests/LilyUITestCase+CoachDoors.swift`);
  `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow`
  (`lilyUITests/LilyProfileTests+Coaching.swift`) reads the profile's row under "Coach on iskra";
  `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession`
  (`lilyUITests/LilyCoachingTests+Pane.swift`) the count, today's quiet line and the week's line; and
  `lilyUITests/LilyCoachBookingTests+Session.swift` a session's page. Not run in this documentation pass
  (2026-12-11): the suites were read, not executed.
- The invitation, the meeting point, the share link and "Say hello" (2026-12-11, Phase 2), under the same
  command, in `lilyTests/Coaches/`. The invitation: `ApproveInvitationTests`, in `en_GB`
  (`theFieldOpensOnTheGeneratedLineThenTheUsualText`; `withoutAUsualTextTheFieldHoldsTheGeneratedLineAlone`,
  for no stored text, an empty and a blank one; `whatFollowsTheGeneratedLineIsTheUsualPart`, the first step of
  `usualPart`, with the message sent as written and trimmed at its ends;
  `whatStandsBeforeTheStoredUsualTextIsNotKept`, the second; `aRewordedLineForThePersonIsNeverKept`, the third
  (and the second while the stored text still ends the message), over a line that keeps the name, one with a
  nickname and the day or the time left and one in another letter case, each with and without a second line;
  `onlyATextOfTheCoachsOwnIsKeptWhole`, the fourth;
  `aStoredUsualTextTheCoachLeftNothingOfIsOfferedForRemoval`, `removesUsual` and neither flag without a stored
  text; `aBlankFieldSendsNothing`; `theLimitIsTheBackends`, the limit exactly and one over it, in letters and
  in emoji; `aUsualTextIsOfferedOnlyWhileTheNextInvitationFitsWithIt`;
  `theGeneratedLineNamesThePersonTheDayTheTimeAndThePlace`; `theGeneratedLineIsKnownByWhomAndWhenItSays`, each
  particular alone knowing the line and the place alone not; `theDayAndTheTimeAreTheGivenClocks`, Berlin
  against New York; `aPersonIsGreetedByTheFirstWordOfTheirName`; `aSpelledDayCarriesItsDate`). The two bodies:
  `ApproveInviteRequestTests.anApprovalCarriesItsMessageAndNoBodyWithoutOne` (`{"message": ...}` trimmed, no
  body for none and for a blank one) and `theUsualTextIsPutWithItsTextOrWithAnEmptyBody` (`{"text": ...}`
  trimmed, `{}` for none and for a blank one).
  The meeting point and the stored usual text: `CoachMeetingPointTests`
  (`aCoachAndABookingDecodeWithAndWithoutAMeetingPoint`, `theCallersOwnCoachDecodesItsUsualInvitation`,
  `theNewFieldsRoundTripAndAreOmittedWhenAbsent`, `aBookingTakesItsCoachsMeetingPointAtTheRequest`,
  `theMeetingPointGoesFromTheCoachIntoTheDraftAndOutWithTheSave`: the save's body with eleven keys and, for a
  blank field, the ten without it, and an emptied field no longer matching the coach;
  `theMeetingPointIsHeldToItsLimit`: the two limits by number, as many emoji as the limit between spaces
  passing and one letter more not, `placeIssues` staying empty (since 2026-12-13, the corrections round,
  `areaIssues` and `venueIssues`), the issue's place in `issues`, `.place` owning
  it, its message; `aSaveKeepsTheUsualInvitationWhichIsSetApart`: `settingInvitationText(_:)` both ways and
  `saving(_:at:named:)` keeping the text; `theMockWorldHasMeetingPointsAndAnInvitation`);
  `CoachModelTests.aDraftNamesEveryRuleItBreaks` (twenty cases) and
  `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage`; through the editor and the flow,
  `CoachMeetingPointEditingTests` (`aCoachsMeetingPointIsSavedWithTheProfile`,
  `aMeetingPointTooLongIsNotSentAndAnEmptiedOneClearsIt`, `anEditOfAnOfferCarriesTheMeetingPointAlong`,
  `theFlowsPlacePageHoldsNextWhileTheMeetingPointIsTooLong`, which also reads the meeting point off
  `CoachDraft.preview(at:)`, and `theEndSharesTheStoredCoachsLink`); and against the mock,
  `MockInvitationRulesTests.aProfileSaveSetsTheMeetingPointAndKeepsTheUsualText`,
  `aRequestTakesTheMeetingPointFromItsCoach` (a booking keeps the one its coach had, whatever the coach sets
  afterwards) and `theUsualTextIsReadByTheOwnerAlone`.
  The link: `CoachShareLinkTests` (`theLinkOfACoachIsTheHostsCoachPathAndTheirId`, the link spelled and read
  back; `anIdNoLinkCanCarryHasNoLink`; `theOneShapeIsAcceptedAndGivesItsId`, the scheme and the host in capitals,
  a query, a fragment and both; `anythingElseIsNoCoachLink`, another scheme, host or port, credentials, no id,
  a slash or a segment after it, another first segment, `..`, percent-encoded spellings, the invite link and a
  web address; `aTrailingLineBreakIsNoPartOfAnId`, with an id of 128 characters passing). `AssociatedLink`
  itself is pinned by `AssociatedLinkTests` (`lilyTests/Navigation/AssociatedLinkTests.swift`) and
  `String.matchesWhole(_:)` by `WholeMatchTests` (`lilyTests/Validation/WholeMatchTests.swift`).
  "Say hello": `RequestSentModelTests.theReadyLinesAreThreeAndNamedForIdentifiersAndLogs` (the three raw
  values in order, three different texts, one identifier) and `theCoachIsCalledByTheFirstWordOfTheirName`
  (`calledName` over a first name, a full name between spaces, a title, an initial and an empty name).
  Not pinned by a test: `bookerFirstName` for a booker whose account is gone. As rendered
  (`./scripts/ci.sh ui`): `LilyCoachingTests.testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage` and `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`
  (`lilyUITests/LilyCoachingTests+ApproveInvite.swift`);
  `LilyCoachBookingTests.testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage`
  (`lilyUITests/LilyCoachBookingTests+MeetingPoint.swift`);
  `LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode` and
  `testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage` (`lilyUITests/LilyCoachingTests+Share.swift`);
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`
  (`lilyUITests/LilyCoachesTests+Link.swift`); and
  `LilyCoachBookingTests.testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach`
  (`lilyUITests/LilyCoachBookingTests+RequestSent.swift`). Not run in this documentation pass (2026-12-11):
  the suites were read, not executed.
- A new time and the notes (2026-12-12, Phase 3), under the same command, in `lilyTests/Coaches/`. The rules
  and the copies of `Booking`: `BookingProposalRulesTests`, twelve tests
  (`eitherSideOfAConfirmedSessionAndTheCoachOfARequestMayPropose`; `nothingIsProposedOnceTheBookingStarted`,
  to the second, for a session and for a request; `aProposalIsAnsweredByTheOtherSideAndWithdrawnByItsOwn`,
  with one proposal at a time and a side this build cannot name; `aProposalStandsOnlyWhileItCanStillBeAnswered`,
  the booking's start and the proposed one, `proposal` kept as it came, and a lapsed one leaving room for
  another; `onlyTheCoachOfAConfirmedSessionThatEndedWritesNotes`, at the end to the second, thirty days on,
  and an edit of notes that stand; `noNotesAreWrittenForSomeoneWhoseAccountIsGone`;
  `nothingIsOfferedForAnExpiredOrAnUnnamedStatus`; `anAcceptedProposalMovesTheSessionAndApprovesARequest`,
  `acceptingProposal(at:)` on a session, on a request and without a proposal;
  `aProposalGoesWhenItIsDroppedOrTheBookingIsSettledOtherwise`, `droppingProposal()`, `approving`,
  `declining` and `cancelling`; `aReadLeavesOutAProposalWhoseStartPassed`, `read(by:now:)` for both lapses
  and the notes read by both sides; `notesAreWrittenOnceAndEditedAfter`, `writingNotes(_:at:)` twice;
  `aStandingProposalHoldsItsHalfHoursBesideTheBookingsOwn`, `heldHalfHours(now:)` and `holdsTime(in:now:)`).
  The wire: `BookingSessionChangeCodingTests`, seven tests over `ContractSamples.bookingWithProposal`,
  `bookingWithNotes` and `bareNotes` (`lilyTests/Support/SessionChangeDoubles.swift`)
  (`aBookingWithoutAProposalOrNotesDecodesAsBefore`, `aProposalDecodesEveryField`,
  `notesDecodeWithAndWithoutTheirOptionalParts`, `aProposalByAnUnseenSideStillDecodes`,
  `aBookingEncodesItsProposalAndNotesAndOmitsThemWhenAbsent`, with a round trip;
  `theRequestBodiesAreTheContracts`, `ProposeTimePayload` and `SessionNotesPayload` with and without a
  homework; `theRoutesAndLimitsAreTheContracts`, the two limits by number); `ProposalAnswerPayload` in
  `SessionChangeRequestTests` (`aNewTimeAndItsAnswersUseTheirRoutes`, `{"proposalId": ...}`;
  `anAnswerThatNamesNoProposalSendsNoBody`, no payload for `nil`), which also has
  `theNotesArePutTrimmedAndWithoutABlankHomework`. `BookingRequest.describes(_:askedFor:)`: no test of its
  own; through the mock, `MockProposalNamedAnswerTests.aRequestReplayedAfterItsSessionMovedIsStillThatRequest`.
  The slot rules and the grids: `SlotCalendarNewTimeTests` (`aNewTimeOwesNoLeadAndMustLieAheadInsideTheHorizon`,
  `isOpen` beside `isFree`; `aHeldHalfHourStandsInTheWayOfANewTime`) and `WeekGridProposalTests`
  (`aProposedTimeHoldsItsHalfHoursBesideTheSessionsOwn`, which also pins `Cell.waitingBooking` for a
  `proposed` and a `booked` cell; `aRequestHoldsItsOwnTimeAndTheOneProposedForIt`;
  `aSessionKeepsItsOwnHalfHoursWhereTheProposedTimeOverlapsThem`;
  `aProposalThatPassedHoldsNothingAndOneFromAnotherWeekStandsAlone`;
  `theMockCoachsScheduleHoldsTheEveningFelixProposed`, over the mock coach's world); what a tap on such a
  cell does is `CoachingScheduleProposalTests.aHalfHourAProposedTimeHoldsIsNoToggleAndLeadsToItsBooking`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `WeekSpan+Booking.swift` has no suite of its own (its two
  rules of 2026-12-13 are pinned in `KeptWeeksTests`, last entry of this section): its
  three rules are pinned through the two pages that ask them,
  `CoachScheduleViewModelTests.theWeeksStopAtThisWeekAndAtTheHorizon` and `theZoneIsNamedOnlyWhenTheClocksDiffer`,
  `NewTimeViewModelTests.theWeeksStopAtThisWeekAndAtTheHorizon` and
  `theClockIsNamedOnlyWhereTheDevicesIsNotTheCoachs`. A session's page: `SessionActionTests`
  (`aNewTimeIsOfferedToWhoeverMayProposeOne`; `whatIsOfferedTurnsAtTheStartAndAtTheEndToTheSecond`, where all
  four actions stand until the start; the suite's other tests now name the side);
  `ProposedTime` through the page that reads it, `SessionPageProposalTests`
  (`theCardSaysWhoProposesAndWhatTheReaderDoesAboutIt`, `theCardNamesBothDaysByTheirDate`,
  `theCardStandsOnlyWhileTheProposalDoes`, `reads` for a proposer this build cannot name,
  `aDeletedAccountIsNamedByItsPlaceholder`), whose `newTimeLeadsOnToThePageOfFreeStarts` pins that a
  `NewTimeDestination` with a way back equals one without, and `aDeclineAsksFirstAndTheSessionKeepsItsTime`
  and `theProposerWithdrawsAfterBeingAsked` the two new `SessionConfirmation`s; `SessionHandOver` in
  `SessionPageHandOverTests` (`aProposalHandedBackStandsBeforeAnyReadAndThroughAFailedOne`,
  `aReadOlderThanTheHandOverIsDropped`, `aBookingHandedBackAfterARefusalShowsHowItStands`,
  `aBookingHandedBackAsGoneSaysSo`, `theWayBackOutlivesItsPageQuietly`). The notes: `SessionNotesDraftTests`
  (`anEmptyDraftMissesItsSummaryAndABlankOneToo`, `theLimitsAreCountedInCodePointsOfTheTrimmedText`,
  `whatIsSentIsTrimmedAndABlankHomeworkIsNone`, `anEditStartsFromTheStoredNotes`, which also pins
  `describes(_:)`) and `SessionNotesContentTests`, fifteen tests: what each side sees
  (`theCoachOfAFinishedSessionIsInvitedToWriteAndThePersonWhoBookedSeesNothing`,
  `nothingIsOfferedBeforeTheSessionEnded`, `onlyAConfirmedSessionTakesNotes`,
  `bothSidesReadTheNotesAndOnlyTheCoachEditsThem`, `notesTheBookingCarriesAreShownWhateverTheDevicesClockSays`,
  `withTheBookersAccountGoneTheNotesAreOnlyReadAndNoneAreInvited`) and which copy is drawn behind a write
  (`theSavesAnswerStandsInUntilThePageHasCaughtUp`, `aPageThatShowsTheSameNotesIsDrawnFromItsOwnCopy`,
  `aRemovalIsDrawnAtOnceAndNoOlderCopyPutsTheNotesBack`, `notesWrittenAfterARemovalAreNotHiddenByIt`,
  `aSaveThenARemovalOutlastTheReadsThatTrailThem`, `notesWrittenAgainAfterARemovalOutlastTheOlderCopies`,
  `aSaveIsCaughtUpWithOnceThePageCarriesItsNotesOrLaterOnes`, `theAnswerOfAnotherBookingsWriteIsNotDrawn`,
  `notesChangeWhenTheyAreWrittenAndAgainAtAnEdit`). The lists: `ListedProposalTests`, in `en_GB` on a Berlin
  clock (`theSideThatDidNotProposeReadsWhichTimeIsProposed`, `theSideThatProposedReadsThatItWaitsForTheOther`,
  `theDaysAreNamedByTheirDate`, `theRowsLastLineNamesTheSessionsOwnTimeAndItsOffer`,
  `nothingIsSaidOnceNoProposalStands`, `aSideThisBuildCannotNameAndAnAccountThatIsGoneAreWordedPlainly`);
  `SessionsAgendaTests.aNewTimeTheCoachProposedIsTheCallersToAnswerAndStaysWhereItStood` and
  `theCallersOwnProposalALapsedOneAndOneByAnUnknownSideAreNotToAnswer` for `toAnswer`;
  `CoachingAgendaProposalTests` (`theNewTimesClientsProposedAreToAnswerBesideTheRequests`;
  `aProposalOfTheCoachsOwnALapsedOneAndARequestsAreNoProposalsToAnswer`, which also pins `toAnswerCount` and
  `waitsForCoach(now:)` counting each booking once;
  `aRowOfTodaySaysTheNewTimeThatStandsAndMarksTheNotesOfOneThatIsOver`, for `CoachingTodayRow`) and
  `CoachingAgendaRecentTests` (`theConfirmedSessionsThatAreOverStandLatestFirst`,
  `aSessionJoinsTheListTheMomentItEnds`, `aRowNamesTheSessionAndSaysWhatThereIsOfItsNotes`, for
  `CoachingRecentRow`). The titles' counts: `CoachesSegmentTitleTests` for `title(waiting:)` as before, and
  `CoachPaneCountsTests` for what is counted ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Not pinned by
  a unit test: `ProposedTime` and `NewTimeDestination` away from the session's page (neither has a suite of
  its own), `NewTimeDestination`'s hash, and `SessionAction.newTime`'s raw value, which only the UI tests'
  identifier reads. As rendered against the mock world (`./scripts/ci.sh ui`): the card of a proposed time,
  its answers and the page of starts,
  `LilyCoachBookingTests.testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime` and
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` (`lilyUITests/LilyCoachBookingTests+NewTime.swift`)
  and `LilyCoachingTests.testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`
  (`lilyUITests/LilyCoachingTests+NewTime.swift`); "To answer" and the lists' lines,
  `LilyCoachBookingTests.testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession`
  (`lilyUITests/LilyCoachBookingTests+ToAnswer.swift`),
  `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession`
  (`lilyUITests/LilyCoachingTests+Pane.swift`) and `LilyCoachingTests.testARequestIsApprovedAndAnotherDeclined`,
  whose heading and title count the proposal (`lilyUITests/LilyCoachingTests.swift`); "Recent sessions",
  `LilyCoachingTests.testTheCoachOpensAFinishedSessionFromRecentSessions`
  (`lilyUITests/LilyCoachingTests+Recent.swift`); the notes,
  `LilyCoachingTests.testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem` and
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain`
  (`lilyUITests/LilyCoachingTests+Notes.swift`) and
  `LilyCoachBookingTests.testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`
  (`lilyUITests/LilyCoachBookingTests+Notes.swift`). No UI test looks at a `proposed` cell on the coach's
  schedule grid, at a row of today with a proposal or with notes (the mock coach has no session today), or at
  the card of a proposal by a side this build cannot name. Not run in this documentation pass (2026-12-12):
  the suites were read, not executed.
- Session packs (2026-12-12, Phase 4), under `./scripts/ci.sh unit`, the suites in `lilyTests/Coaches/` unless
  another folder is named; fixtures in `lilyTests/Support/PackDoubles.swift` (`OfferPack.fixture`,
  `SessionPack.fixture` and `.active`, `PackRequest.fixture`) and the wire samples in
  `lilyTests/Support/PackSamples.swift` (an extension of `ContractSamples`).
  - An offer's packs: `OfferPackTests` (`aPackSavesTheWholePercentOfItsSessionsOneByOne`,
    `aFreeOfferHasNothingToSaveAgainst`, `anExactPercentStaysExact`, `anOfferListsAPackOnlyExactly`,
    `theOffersPacksKeepTheBackendsRules` for `hasValidPacks`, `packsAreNoTermOfASessionRequest` for
    `hasSameTerms(as:)`).
  - The editor's side: `OfferPackDraftTests` (`anOfferWithoutPacksIsStoredAsBefore`,
    `theOfferStoresItsPacksSmallestFirstInItsOwnCurrency`, `aStoredOffersPacksRoundTrip`,
    `aSavedCoachIsRecognisedWithItsPacks`, `aRowsNumberIsNoPartOfWhatThePackIs`,
    `eachRuleOfAPackIsAnIssueAndHoldsTheOffer`, `tooManyPacksAndPacksOnAFreeOfferAreTheListsIssues`,
    `severalIssuesStandInOrderEachOnce`, `aNewRowTakesTheFirstUsualSizeNoOtherRowHas`, `aRowSaysWhatItSaves`)
    and `CoachOfferPackSummaryTests` (`aStoredOffersPackSaysItsSessionsItsPriceAndWhatItSaves`,
    `aPackThatSavesNothingSaysOnlyWhatItIs`, `theEditorSaysUnderARowWhatThePackComesTo`,
    `eachRuleARowBreaksStandsUnderThatRow`, `theListsOwnRulesStandUnderTheList`,
    `aFreeOfferIsOfferedNoPacksAndKeepsTheOnesItHadToBeRemoved`, `rowsAreAddedAndRemoved`,
    `everyRuleIsWorded`).
  - The pack: `SessionPackRulesTests` (`aRequestStartsPendingWithNothingUsed`,
    `eachStatusOffersEachSideItsOwnWrites`, `anUnnamedSideMayDoNothing`,
    `anApprovedPackIsBookedFromWhileASessionIsLeft`, `aPackEndsWhenItIsDeclinedWithdrawnOrClosed`,
    `aPackThatFinishedIsClosedByNobody`, `packsAreListedNewestFirstAndByIdWithinOneInstant`,
    `eachSideSeesTheOtherPerson`, `aPackKnowsItsSessionsAndTheMarkerIsSwappedForTheCaller`,
    `aRequestDescribesItsStoredPack` for `PackRequest.describes(_:)`); the meter's share,
    `MyPacksStaleCardTests.aCountOutOfRangeFillsTheMeterWithinItsBounds` (`leftShare` of counts that do not
    add up, on the pack and on its listing).
  - The wire: `PackCodingTests` (`anOfferDecodesThePacksItLists`,
    `anOfferWithoutPacksOrWithAnEmptyListHasNone`, `anOfferIsSentWithItsPacksAndWithoutAKeyWhenItHasNone`,
    `thePayloadOfTheCoachsSaveCarriesEachOffersPacks`, `aPendingPackDecodesWithoutItsOptionals`,
    `anActiveAndAClosedPackDecodeEveryContractField`, `aPackThatEndedByItselfDecodesWithoutAClosingSide`,
    `aPackOfAnUnseenStatusOrSideStillDecodes`, `theListIsReadFromUnderItsOwnKey`, `aPackSurvivesARoundTrip`,
    `aBookingSaysWhichPackItWasTakenFrom`, `aBookingRequestNamesItsPackOnlyWhenItHasOne`,
    `aPackRequestSendsItsIdTheOfferAndThePackAsSeen`); the bodies as the remote repositories send them,
    `PackRoutesTests.aRequestIsPostedToTheCoachWithThePackAsSeen` and
    `aSessionFromAPackIsAskedOnTheBookingsRoute`.
  - The wording: `SessionPackLineTests` (`aSessionTakenFromAPackSaysSoWhereItsPriceWouldStand` for
    `Booking.packLine(for:)` and `offerFact`, `anOffersPacksAreWordedWithTheirPriceAndWhatTheySave` for
    `packRowLine(_:)`, `OfferPack.termsLine` and `termsLine(sessions:price:)` with both parts, with either
    and with neither; since 2026-12-13 the first also pins that `packLine(for:)` holds no ordinary space,
    that `offerFact` of a session taken from a pack is the offer's name and its length alone, without the
    price and without the pack's words, and that a session asked for by itself keeps `offerLine`);
    `StringUnbrokenTests.aFactKeepsToOneLine` in
    `lilyTests/Foundation/`; the plural keys behind the counts, `PackPluralCatalogTests` in
    `lilyTests/Localization/`.
  - The lists: `CoachingPacksTests` (`theRequestsStandOldestFirstAndTheApprovedPacksAsTheBackendListsThem`,
    `onlyAWaitingRequestIsToAnswerAndOnlyAnApprovedPackIsHeld`,
    `aRowSaysWhoAskedWhichOfferWhatThePackIsAndWhatItHasLeft`, `whatIsLeftIsAShareOfThePack`,
    `aDeletedClientReadsAsDeleted`), `CoachingToAnswerTests`
    (`aPackRequestIsDrawnWhateverTheBookingsReadCameTo`, `theHeadingCountsEveryCardAndRowUnderIt`,
    `nothingToAnswerIsSaidOnlyOnceBothListsAnswered`), and for `MyPackListing` and `PackQuestion` through
    their view model, `MyPacksViewModelTests`
    (`theSectionListsApprovedPacksThenRequestsAndLeavesOutTheEnded`, which also pins that a pack of an unseen
    status, a closed one and a withdrawn one make no listing; `closeAsksFirstAndAClosedPackLeavesTheSection`
    and `withdrawAsksFirstAndAWithdrawnRequestLeavesTheSection` for the question's words).
  - The rest: `BookingNoticeOpenerTests.thePaneOfANoticeIsOneRule` in `BookingNoticeTests.swift` for
    `BookingRole.noticePane(callerIsCoach:)`; `CoachPagePacksTests.aPackIsOfferedToWhomABookingIs` for
    `Coach.takesBookings`; `CoachScheduleDestination.offerID` through the composition root,
    `AppDependenciesPlayerPackTests.myPacksListsTheCallersPacksAndBooksFromTheApprovedOne` and
    `whatAPackHasLeftFollowsABookingAndACancelAtOnce` in `lilyTests/App/`.
  - Not pinned by a test of its own, as far as a search of `lilyTests` shows:
    `BookingRequest.describes(_:askedFor:)` for a booking of another pack or of none
    (`BookingWriterPackTests.theRequestCarriesItsPackToTheBoundary` pins that the request reaches the boundary
    with its `packID`, and the mock's refusals of a session from a pack are in `MockPackSessionTests`;
    [`../Implementations/EGM.md`](../Implementations/EGM.md)); what `counterpart(for:)` answers for a side this
    build cannot name; `CoachScheduleDestination`'s equality over `offerID`.
  - As rendered against the mock world (`./scripts/ci.sh ui`): the walks in
    `lilyUITests/LilyCoachesTests+Packs.swift`, `LilyCoachBookingTests+Packs.swift` and `+PackCards.swift`,
    `LilyCoachingTests+Packs.swift` and `+PackCards.swift` ([`../Views/EGM.md`](../Views/EGM.md)). No UI test
    walks Close on a pack, a spent pack, or the approval sheet's line for a session taken from a pack
    (`docs/notes/coaches.md`, Phase 4, Known gaps).
  - As run (2026-12-12): after the review's fixes of that evening nothing could be run on a simulator
    (`xcodebuild` had lost the simulator service system-wide; `docs/notes/build-test-and-simulator.md`, same
    date). The tree compiles for all three targets and lints; the unit and UI numbers of these suites are
    owed after a reboot. The suites were read, not executed, in this documentation pass.
- (2026-12-13, the corrections round) Under the same command, in `lilyTests/Coaches` unless a folder is named.
  This entry names the suites and claims no run: the numbers are the notes' to carry
  (`docs/notes/coaches.md`, 2026-12-13).
  - The venue on the wire: `CoachVenueCodingTests` (`aCoachWithoutAVenueDecodesWithItsSpotAlone`,
    `aListHoldsCoachesWithAndWithoutAVenue`, `aBlankVenueNameReadsAsNone`,
    `aBookingWithoutAVenueDecodesWithItsSpotAlone`, `aCoachAndABookingWithoutAVenueGoBackOutWithoutTheKey`,
    `aRequestTakesTheSpotAndNoVenueFromACoachWithoutOne`, `aNoticeAndARowWithoutAVenueDecodeAndSayNoPlace`,
    with `theSamplesReallyLeaveTheVenueOut` for the samples in `lilyTests/Support/CoachVenueSamples.swift`);
    the body through `RemoteCoachVenueTests` (`aSaveWithoutAVenueSendsTheSpotAndNoPlaceName`,
    `aSaveWithAVenueSendsItsNameAndItsMeetingPoint`).
  - The draft: `CoachDraftPlaceTests` (`aProposedSpotIsNoAreaAndAChosenOneIsAWholePlace`,
    `aTappedSuggestionIsTheAreaUntilOtherWordsLookForAnother`, `aSpotSetOnTheMapIsTheAreaWhateverTheFieldSays`,
    `aStoredCoachsAreaReadsAsChosen`, `aVenueTypedOverATownsSpotWaitsForASpotOfItsOwn`,
    `aVenueNamedByACoachStoredWithoutOneWaitsForItsSpot`, `aPickedVenueNamesTheVenueAndTheCoachsOwnWordsStay`,
    `theVenueIsOptionalTrimmedAndLimited`, `aProposedSpotAloneIsNoEditOfTheUsers`,
    `aDraftBroughtBackToTheStoredCoachHasTheSameContent`; the place tests of `CoachDraftEditingTests` moved
    here, re-pinned, and `theDetailLineJoinsTheNameOnTheWire` went with the detail line),
    `CoachDraftVenueNameTests` (`aTappedVenueRenamesTheStoredVenue`, `aTownNeverClearsAStoredOrATypedVenue`,
    `aSuggestedVenueNameFollowsTheNextVenueAfterANudgeOnTheMap`, `whoNamedTheVenueIsNoContent`),
    `CoachStoredSpotTests` (`aSaveKeepsAVenuesSpotAndRoundsAnAreas`,
    `aStoredAreaIsRecognisedWithinTheGrainWhicheverWayAHalfWent`, `aStoredVenueIsRecognisedByItsVerySpot`,
    `theDistanceToAnAreaIsNeverSaidFinerThanItsSpotIsKept`, which is `Coach.shownDistance`),
    `CoachMeetingPointTests.aMeetingPointGoesOnlyWithAVenue`,
    `CoachDraftPreviewTests.aDraftWithoutAVenueIsDrawnWithItsAreaAlone`; `CoachWizardStep.owning(.venueSpotNotSet)`
    is read in `CoachDraftPlaceTests`, and the flow's side in `CoachVenueSpotTests` and
    `CoachWizardModelTests.thePlacePageAsksForTheAreaAndTheFlowEndsWithoutAVenue`
    ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - A session without a venue: `SessionVenueTests`
    (`aCardNamesTheVenueOrSaysThePlaceIsToBeAgreedUntilTheSessionIsOver`,
    `thePageOffersNoWayThereWithoutAVenue`, `theCalendarEventOfASessionWithoutAVenueHasNoPlace`,
    `todaysLineLeavesAMissingVenueOut`, `aRequestsSummaryNamesTheVenueOrSaysThePlaceIsAgreedWithTheCoach`
    (renamed 2026-12-14 with what it pins: `aRequestsSummaryNamesTheVenueOrSaysThePlaceIsToBeAgreedAsTheSessionDoes`),
    `theInvitationNamesAPlaceOnlyWhereTheSessionHasAVenue`, `aNoticeNamesTheVenueOnlyWhereThereIsOne`).
  - The weeks: `KeptWeeksTests` (`theWeekOnScreenBringsTheNextInOneRequest`,
    `aWeekIsReadByItselfWhereOneRequestCannotHoldTwo`,
    `aWeekKeptFreshIsNotAskedForAgainAndTheWeekAfterIsReadAsThePageMoves`,
    `aStaleWeekIsReadAgainAndKeepsItsGridMeanwhile`, `onlyAWeekOnScreenWithNothingToShowOffersARetry`, and
    for `WeekSpan+Booking.swift`, which had no suite of its own, `thePagesRunFromThisWeekToTheLastTheHorizonLetsBegin`,
    `theWeekOnScreenIsAlwaysOneOfThePages` and `twoWeeksAreFourteenOfTheCoachsDatesOrFifteen`).
  - The sheet's height: `RequestSheetHeightTests`
    (`aRequestThatWentThroughMovesTheChosenHeightAmongTheSameOnesOnOffer`,
    `theChoiceOfAPackRaisesTheSheetAndItsEndDoesNotLowerIt`,
    `theUsersDragMovesTheSheetAndWhereHalfIsTooShortItStandsWhole`,
    `aDragThatLeavesTheSentPageBelowWholeEndsIt`, `aSheetThatHoldsTheChoiceOfAPackIsNotLoweredToHalf`).
  - Marks, questions, folds and cards: `SessionActionTests` (`theMarkSaysHowTheBookingStands`,
    `aMarkOfWordsAloneSignalsOnlyWhatItIsToldTo`, with `theFootOffersTheCancelOfTheCallersSide` for
    `sessionCancel`), `SessionsAgendaTests` (`aStandingSignalsWhatBecameOfTheBooking`,
    `theCardsChangeWhenABookingChangesItsPlaceAndNotWhenItsWordsDo`, `aFoldingSectionHoldsItsOwnBookings`),
    `CoachingAgendaTests.theCardsChangeWhenASessionLeavesOrJoinsASection`,
    `CoachingToAnswerTests.theCardsChangeWhenSomethingIsAnsweredAndNotOtherwise`. `SessionCancelQuestion` has
    no suite of its own: its words are read through
    `MySessionsViewModelTests.theQuestionIsWordedForARequestAndForASession` and
    `SessionPageWriteTests.thePagesQuestionIsTheCardsAndAQuestionLeftOpenPastTheStartSendsNothing` (renamed
    2026-12-15 to `thePagesQuestionIsTheCardsAndAConfirmPastTheStartIsToldByTheRefusal`), and
    `SessionConfirmation.cancelRequest` through `SessionPageWriteTests.aRequestAsksBeforeItIsWithdrawnAndTheAnswerTakesThePage`.
  - Links, the share and the filter form: `CoachShareLinkTests.aLinkOnTheFormerHostIsTheSameCoachsLink`;
    `CoachPageShare` through `CoachPageShareTests`, which drives `CoachPageViewModel.share`
    ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); `FindFilterFormTests` (`aPaneThatIsNotFindDropsTheForm`,
    `aLandingOnFindLeavesTheFormUp`, `noPaneRaisesAForm`).
  - Not pinned by a unit test here: `NamedArea` (a pair, read through `CoachPageAreaTests`); that
    `RequestSheetHeight`'s chosen height really makes the system's sheet grow, and what it does under Reduce
    Motion (a film's to show, [`../Views/EGM.md`](../Views/EGM.md)); `CoachFilterLine`, whose words did not
    change. The suites were read, not executed, in this documentation pass.
- (2026-12-14, after the judges looked) Under `./scripts/ci.sh unit`:
  `SessionVenueTests.aRequestsSummaryNamesTheVenueOrSaysThePlaceIsToBeAgreedAsTheSessionDoes` (a coach
  without a venue, and one whose venue is blank, read `Place.toBeAgreed`, the words a session's card has) and
  `aCardNamesTheVenueOrSaysThePlaceIsToBeAgreedUntilTheSessionIsOver`;
  `MockCoachVenueTests.theWorldsCoachWithoutAVenueIsFoundByHisAreaAndBooked` reads the same words off the
  booking; `CoachStartsPageTests.aStartIsTheChoiceOfItsOwnWeekOnly`
  (`lilyTests/Coaches/CoachStartsPageTests.swift`: `choice(_:)` answers the start for its own week, `nil` for
  the weeks around it and for no choice, the week's first instant and not its last). `RequestSheetHeightTests`
  is unchanged. Not pinned by a unit test: that the sheet grows under Reduce Motion (the system's doing, seen
  on the round's film `request-sent-reduce-motion`, the second judge's D11). No run and no numbers are
  recorded here.
- (2026-12-15, the last wave) Under `./scripts/ci.sh unit`; the suites were read, not executed, and no
  numbers are recorded here.
  - `Booking.standsAs(_:)`: `SessionPageCancelQuestionTests.aBookingStandsAsAskedWhileItsStatusAndStartHold`
    (`lilyTests/Coaches/SessionPageCancelQuestionTests.swift`), and through the two screens the other tests
    of that suite and `MySessionsCancelQuestionTests` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - The meeting point of a replaced venue: `CoachDraftVenueNameTests`
    (`aTappedVenueClearsTheMeetingPointOfTheVenueItReplaced`,
    `aMeetingPointTypedInThisDraftStaysWhenATappedVenueRenamesTheVenue`, beside `aTappedVenueRenamesTheStoredVenue`,
    `aTownNeverClearsAStoredOrATypedVenue` and `whoNamedTheVenueIsNoContent`).
  - The held close: `RequestSheetHeightTests.theSentPageNeverRestsAtHalfWhileItsCloseIsHeld`; the suite's
    other five stand.
  - A venue typed over a stored area's spot: `CoachVenueSpotTests.aVenueTypedByACoachStoredWithoutOneIsHeldAndAStoredVenueIsRenamedFreely`
    (through the editor, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - Not pinned: `storedMeetingPoint` across `hasSameContent(as:)` has no case of its own (`whoNamedTheVenueIsNoContent`
    is about the venue's name).
- (2026-12-16, the improvements round: the request's sheet) Under `./scripts/ci.sh unit`; this entry names the
  suites and claims no run. `SentRequestTests` (`lilyTests/Coaches/SentRequestTests.swift`):
  `aRequestIsShownInTheSectionItsCardStandsIn` (a session's among the sessions that wait, a pack's among the
  caller's packs) and `aRequestWhoseCardHasNotArrivedAsksForNothingYet`. How the page follows the answer is the
  view's: `SessionsLandingRevealTests` ([`../Views/EGM.md`](../Views/EGM.md)); that the hosts hand on
  `.session(id:)` and `.pack(id:)` is pinned in `RequestSheetHostTests` and `PackSheetHostTests`
  ([`../State/EGM.md`](../State/EGM.md)), and that the landing keeps the request until the pane showed it, in
  `AppNavigationRequestSheetTests` (`lilyTests/Navigation`). `RequestSheetHeightTests` is unchanged.
- (2026-12-18, the fixes before the merge) Under `./scripts/ci.sh unit`; the suites were read, not executed, in this
  documentation pass, and the run is the merge gate of 2026-12-18.
  - `Booking.standsAs(_:about:)`, `BookingWord`, `SessionConfirmation.word`:
    `SessionPageCancelQuestionTests.aBookingStandsAsAskedWhileItsStatusAndStartHold` (the word about the booking, as
    before), `SessionPageWordTests.aWordAboutANewTimeHoldsForThatProposalAlone` (the word about a proposal: the same
    one, another by now, none any more, one that was taken) and, through the gate,
    `BookingWordGateTests.aWordAboutAProposalIsHeldAgainstTheProposal` (`lilyTests/Coaches`).
  - `BookingStanding` and `BookingCopy`: `BookingWordGateTests` (`aCopyOfThisStayIsJudgedAsItIsHeldAndNothingIsRead`,
    `aCopyFromBeforeTheAppWasAwayIsReadOnceAndJudgedAsItThenStands`, `aCopyThatCouldNotBeReadIsNotWrittenOn`,
    `aBookingTheScreenHoldsNoMoreIsNotWrittenOn`). `BookingStamps` and `BookingsRead` have no suite of their own: they
    are read through `MyBookingsStoreRereadTests` (`aCopyCarriesTheStayItsListWasAskedForIn`,
    `aWritesAnswerIsACopyOfTheStayItLandedIn`, `aBookingReadAgainUnchangedIsNoNewsAndIsOfThisStay`) and, on the
    Coaching pane, `CoachingDashboardWordTests`. Since the same day, after the last review: `BookingWordGateTests`
    (`aCopyReadAfterTheWordIsNoOlderThanTheWordWhereverTheSceneWentMeanwhile`,
    `aCopyTheScreenWasHandedIsReadBeforeAWordOnIt`) and, for the page that is handed a copy,
    `SessionPageOpenerCopyTests`.
  - `WrittenName`: `WrittenNameTests` (`theNameWholeIsTheNameInAnyCase`, `theNameWithAShortEndingIsTheName`,
    `anOrdinaryWordWithTheNamesLettersNamesNobody`, `aCapitalisedWordOnAShortNamesLettersReadsAsTheName`, which pins
    what is known and left, `aNameGoesByItsFirstPart`, `theEndingIsHeldToThreeLettersAfterTheStem`, and
    `aTextsWordsAreItsRunsOfLettersAndDigits` for `words`). Since the same day, after the last review:
    `aNameWithAnApostropheIsOneName`, `theLettersAroundAnApostropheNameNobody`, `anInitialIsNoNameToSearchFor` and
    `anEmptyOrBlankNameIsNoName`. No test pins that "d'Anna" names nobody for Anna.
  - `ApproveInvitation`: `ApproveInvitationTests`, with four cases more: `aNameInsideAnotherWordNamesNobody`,
    `aNameWithItsEndingStillMarksTheLineAsThePersons`, `theGeneratedLineBrokenInTwoIsNeverKept` and
    `theGeneratedLineIsLeftOutWhereverItStands`. Since the same day, after the last review,
    `aNameWithItsEndingStillMarksTheLineAsThePersons` stands in `ApproveInvitationNameTests` (`lilyTests/Coaches`),
    beside `aLetterOfTheNameAloneMarksNoLine` (an initial, and a name with an apostrophe, mark no line by one letter).
  - `BookingRequest.id` and `askedAnew()`: no test of the value alone; through the schedule page,
    `CoachScheduleRepeatTests` (`aRepeatThatFindsTheEarlierRequestDeclinedAsksAnew`,
    `aRequestAskedAnewKeepsItsNewIdAndTheChoiceOfThePrice`,
    `whatWasTypedWhileTheFirstSendingWasOutGoesWithTheRequestAskedAnew`;
    [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - The timeline: `SessionTimelineTests.aRequestWithATimeTheCoachProposedWaitsForThePersonWhoBooked` and
    `aSessionConfirmedByATakenTimeNamesNobody`, beside `eachSideReadsTheStepsInItsOwnWords`; and
    `SessionAwaitedCatalogTests.theCoachReadsOfTheClientsAnswerNeverOfACoachs` (`lilyTests/Localization`), which reads
    the coach's line in Russian, Ukrainian and Polish through `AppLocale.scoped` and finds the client's name without
    the word for a coach.
  - On screen: the coach UI classes were split for the CI's shards. The walks this file cites under
    `LilyCoachingTests+Becoming`, `+Packs` and `+Share` are `LilyCoachSetupTests`' now, in files of the same suffix,
    and those under `LilyCoachBookingTests+MeetingPoint`, `+NewTime`, `+Notes`, `+Session` and `+ToAnswer` are
    `LilyCoachSessionsTests`'; the test names are as they were, and the entries above name the classes of their dates.
  - Not pinned: `BookingStamps` by a test of its own; a name that is also an ordinary word ("Will", "May"), which no
    test names; that the page offers the coach's two answers under the line that names the client's.
- **2026-12-22, photos.**
  - `lilyTests/Media/PhotoWireTests.aCoachCarriesTheCircleAndThePhotosInTheirOrder`: a coach decodes its `avatar`
    and its photos in the order sent, with a key the build does not know ignored, each photo's size, shape and
    small copy, and a coach sent without `photos` holds none.
  - `lilyTests/Coaches/CoachPhotoWritesTests`: `theRoutesAreTheContracts` (the two bodies as the contract shows
    them) and `MockCoachPhotoRulesTests.aSaveOfTheProfileKeepsThePhotos` (`saving(_:at:named:)`).
  - `lilyTests/Coaches/CoachPhotosModelTests`: `aCarriedTileTakesThePlaceUnderTheFinger` (`PhotoLift.target`);
    `lilyTests/Coaches/CoachWizardPhotosTests.thePhotosStepStandsBeforeTheLastLookOnlyWherePhotosAreTaken`
    (`walk(photos:)`); `lilyTests/Media/PhotoWireTests.aFilledFramesDecodeIsSizedToThePhoto`
    (`CoachPhoto.longestSide(filling:)`: a wide and a tall photo in a square, both in a wider frame, and a photo
    without a size taken for a square);
    `lilyTests/Coaches/CoachWizardModelTests` reads `walk(photos: false)` where it read `walk`.
  - Not pinned: `holding(_:avatar:)` setting the circle to none, and the photos step's title and caption by
    their words.
- 2026-12-25: `lilyTests/Coaches/CoachReviewCodingTests.swift` (the two shapes the backend pins, and a review without
  `authorId`), `lilyTests/Coaches/CoachModelTests.swift` (`read(signedIn:)`).
- **2026-12-25.** `PendingScheduleEditsTests`; `CoachStartsReturnTests.theRuleIsTheBackendsLeadOfAnHour`.

- **2026-12-26**: `lilyTests/Coaches/PageReadStartsTests.swift` (4), `lilyTests/Coaches/MockCoachBackendCapsTests.swift`
  (`aRatingWithOneReviewFewerIsTheBackendsArithmetic`), `lilyTests/Validation/NameRuleTests.swift`
  (`aCoachsHeadlineVenueAndOfferNamesAreReadAsNames`).

- **2026-12-26, the review's low bucket (LA1 to LA3, XB-03): written, compiled, not run.**
  - Gone, as wire fields the backend never sends or members no screen called: `Coach.deleted`, `isDeleted`,
    `shownName` (readers take `displayName`), `cheapestOffer`, `isCoached(by:)`, `CoachOffer.priceAmount`,
    `SessionPack.coachDeleted`, `isCoachDeleted`, `shownCoachName`, `CoachSlots.firstFree`,
    `CoachReview.isAuthorDeleted`, `CoachingRecentRow.notesLine`, `ReviewDraft.describes(_:)`. Every citation of
    one of them above is history. `Booking.coachDeleted` stays; `Booking.init(coach:)` sets none
    (`lily/Features/Coaches/Models/Booking.swift:Booking`). `Coach.takesBookings` is `listed`
    (`lily/Features/Coaches/Models/CoachPageOffer.swift:takesBookings`).
  - Interface: `BookingRequest.describes(_:askedFor:)` is also the writer's rule for a booking looked up after a
    lost answer (`lily/Features/Coaches/Models/BookingRequest.swift:describes`). `Coach.priceLine` compares
    amounts within one currency and names the lowest of each, in the offers' order
    (`lily/Features/Coaches/Models/CoachFacts.swift:priceLine`). `CoachReview.canBeReported(by:)`
    (`lily/Features/Coaches/Models/CoachReview.swift:canBeReported`). `QuestionWording`, `ConfirmQuestion`,
    `SessionConfirmation.question(as:)`, `SessionCardFoot`, `Booking.cardFoot(now:)`
    (`lily/Features/Coaches/Models/ConfirmQuestion.swift:QuestionWording`). `CoachDistanceScale`, `CoachRatingStops`
    (`lily/Features/Coaches/Models/CoachFilterScales.swift:CoachDistanceScale`). `CoachGuestAsk`
    (`lily/Features/Coaches/Models/CoachPageOffer.swift:CoachGuestAsk`). `PendingCoachPhoto.State.queued`, the
    name of "waits its turn" (`lily/Features/Coaches/Models/PendingCoachPhoto.swift:queued`). `StartsOccasion` is
    built by `View.taskWhileActive(for:_:)` for every page that reads on a return.
  - Invariant: `cardFoot(now:)` asks `isOver(now:)` before the status, so a request whose start passed offers no
    withdrawal whatever a list read earlier says.
  - Verification: `CoachFactsTests.offersInTwoCurrenciesAreNotComparedByAmount`, `SessionQuestionTests` (4),
    `CoachFilterScalesTests` (2). Not pinned: `CoachReview.canBeReported(by:)` by a test of its own (the two
    view models' tests reach it).
