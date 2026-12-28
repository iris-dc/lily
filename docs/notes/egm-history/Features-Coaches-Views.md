> The contract of `lily/Features/Coaches/Views` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
> The present contract is `docs/egm/lily/Features/Coaches/Views/EGM.md` and the parts beside it.

# Coaches: Views

Source: `lily/Features/Coaches/Views/`

## Overview

The SwiftUI surfaces of the Coaches feature (2026-12-06, slice Y2 of the coaches plan; booking and My sessions
since 2026-12-07, slice Y3; the coach's side since 2026-12-07, slice Y4; writing and reporting a review since
2026-12-07, slice Y5; the review fixes and the iPad pass of 2026-12-07 and 2026-12-08, slices Y6a and Y6b; the
coach's name, the pages a landing must not build, the root's two loads, what a session card says and the
review sheet's top edge since 2026-12-08, slice Y7; the ways into coaching, the flow's first page, last look
and end, a session's own page, the next session's card and the Coaching pane read top-down since 2026-12-11,
phase 1 of the second coaches plan; what a sent request's sheet turns into with "Say hello", the invitation a
coach approves a request on, the meeting point and the ways a coach's page is passed on since 2026-12-11,
Phase 2 of that plan; a session's new time, picked on a page of free starts and answered on a card of the
session's page, what the lists say of one, the coach's notes on a finished session and "Recent sessions" on
the Coaching pane since 2026-12-12, Phase 3 of that plan), 58 files since 2026-12-12 (Phase 3; 50 after
Phase 2, 44 after phase 1 of 2026-12-11, 31 until 2026-12-11), all
`import SwiftUI` structs but the
enum `CoachSlotRun` (`CoachesSheet`, the other enum of this directory until 2026-12-11, moved to `Models/`
then, [`../Models/EGM.md`](../Models/EGM.md)) and, since 2026-12-11 (Phase 2), `CoachSharingEnvironment.swift`,
which holds two extensions, an environment value and the modifier that sets it, around a private struct.
The tab: `CoachesTab` is the tab's one `NavigationStack`, bound to `AppNavigation.coachesPath` and, since slice
Y5, keyed on `AppNavigation.coachesStack`, around the root
`CoachesView`, which shows one pane at a time by `AppNavigation.coachesSegment`, behind a segmented picker. The
panes are Find (`CoachFindView`): the search field over the coach cards (`CoachCard`, `CoachRatingLine`) and
the way into coaching oneself, drawn for a guest and, since slice Y6a, for a signed-in
caller only once the backend has answered that they are no coach: since 2026-12-11 a card that stands first,
over the search field (`CoachDoorCard`), until the caller puts it away, and only from then on the quiet row
under the list, which was the one way until then; since 2026-12-07, My sessions
(`MySessionsView`): the
caller's bookings as an agenda of four sections (three until slice Y6a, which added "Called off"), each booking
a `SessionCard` over its row of actions
(`SessionActionRow`, `SessionMark`), since 2026-12-11 under the next confirmed session on a card of its own
(`NextSessionCard`, which Home draws too) and, since 2026-12-12 (Phase 3), under "To answer", which stands
first while a coach proposed a new time the caller has yet to answer (`SessionsToAnswerSection`), or the
sign-in prompt for a guest; and, since slice Y4, Coaching
(`CoachingDashboardView`), which only a coach is offered: the requests to answer and the confirmed sessions as
cards (`CoachingCards.swift`: `CoachingRequestCard`, `CoachingSessionCard`, `CoachingPersonHeader` and, since
2026-12-11, `CoachingSessionLink`, removed 2026-12-13, and `CoachingChatButton`), since 2026-12-12 (Phase 3)
with the new times
clients proposed as rows under the requests (`ProposalToAnswerRow`) and, last on the pane, the sessions that
are over (`CoachingRecentSection.swift`: `CoachingRecentSection`, `CoachingRecentRowView`), and, since
2026-12-11, between the requests and the confirmed sessions, today's
sessions as a line of hours (`CoachingTodayLine.swift`: `CoachingTodaySection`, `CoachingTodayLine`,
`CoachingQuietLine`), the chips that lead to the coach's own pages (`CoachingToolChips.swift`:
`CoachingToolChips`, `CoachingToolChipLabel`), since 2026-12-11 (Phase 2) with a last chip that passes the
coach's page on (`CoachShareChip`), and the week in one line (`CoachingWeekCard`); the quiet line of
numbers and the three link rows that stood last on the pane until then are gone (removed 2026-12-11). A
session's own page (2026-12-11): every card of a booking, on either side, opens `SessionPageView`, which hosts
`SessionPageContent` (the page under its title) with `SessionPageHeader`, `SessionPageActions` and
`SessionPageTimeline`, for the person who booked and for the coach. Approving (2026-12-11, Phase 2): Approve,
on a request's card of the Coaching pane and on a session's page, raises `ApproveInviteSheet`, the invitation
that goes with the approval, which `CoachingDashboardView` and `SessionPageView` each present; where the
person who booked cannot be written to it approves at once, as before. A new time (2026-12-12, Phase 3):
"New time" among a session page's actions leads to `NewTimeView`, the page of the starts the booking could
move to, pushed on the tab's path over the session's page; it draws the week grid the booking page draws,
which is one view for both since then (`CoachStartsPicker`, over a `CoachStartsPicking` model,
[`../Interfaces/EGM.md`](../Interfaces/EGM.md)), over the booking page's pinned bar under another title. A
new time that waits for an answer is `SessionProposalCard`, directly under the session page's header: Accept
and Decline for the side that answers, Withdraw for the side that proposed. The lists say it in one line on
the session's card (`SessionProposalViews.swift`: `SessionProposalLine`, `SessionProposalLabel`,
`SessionProposalMark`) and, where the reader is the one to answer, as a row under "To answer"
(`ProposalToAnswerRow`, `SessionsToAnswerSection`, `ToAnswerCount`), and the panes' titles count what waits
(`CoachPanePicker`, private to `CoachesView.swift`). Notes (2026-12-12, Phase 3): under "Where it stands" a
session's page draws `SessionNotesSection`, the coach's notes with the homework once they are written and,
for the coach of a finished session, the way to `SessionNotesSheet`, the form sheet they are written, edited
and removed on, which the section presents; a finished session's card carries `SessionNotesMark`.
`InitialsBeside` (2026-12-12, Phase 3) is a person's initials beside the lines about them, which
`SessionCard`, `NextSessionCard` and `CoachingPersonHeader` each laid out for themselves until then. What a
booking is about (the offer with
its length and price, the day with the hours, the place) is one view on either side's card, `SessionFacts` in
`SessionCard.swift`: until 2026-12-08 (slice Y7) it was `CoachingSessionFacts` in `CoachingCards.swift`, the
coach's cards alone drew it, and a card of My sessions said when and where but not what was booked. The
filter: `CoachFilterButton` in the root's toolbar presents `CoachFilterSheet`, a
full-screen form sheet like the events filter. A coach's page: `CoachPageView` keeps the wiring and the pinned bar
(the chat and "Book a session") while `CoachPageSections.swift` and `CoachReviewViews.swift` hold the blocks it
draws (`CoachHero`, `CoachStatsRow`, `CoachPricesSection`, `CoachPlaceSection`, `CoachReviewsSection`,
`CoachRatingSummary`, `CoachReviewCard` and, since 2026-12-11 (Phase 2), `CoachPlaceCard` with
`MeetingPointLine`, the place in words with where exactly the coach meets people there); every review of a
coach is the pushed `CoachReviewsView`. Sharing (2026-12-11, Phase 2): a coach's page carries its link in its
bar, anyone's as the system's share and the caller's own as `CoachShareSheet`, the sheet with the link as a QR
code; the same sheet is raised by the Coaching pane's `CoachShareChip`, which is handed what makes the sheet's
model through the environment (`CoachSharingEnvironment.swift`: `\.coachSharing`,
`coachSharing(dependencies:)`), and the flow's end hands the new page's link to the system's share.
Reviews (2026-12-07, slice Y5): `CoachReviewSheet` is the review of one finished session, the question with five
stars that a chosen star grows into the form. No view of this directory presents it: the shell does, once, for
`ReviewPrompt.presented` ([Shell Views](../../Shell/Views/EGM.md), [`../State/EGM.md`](../State/EGM.md)), and
"Rate" in My sessions and "Write a review" on a coach's page only name their session to
`dependencies.reviewPrompt.open(_:)`. A review card's long press offers Report where the caller may report it,
and the coach's page and the reviews list each present the shared `ReportSheet`
([Groups Views](../../Groups/Views/EGM.md)) for it.
Booking (2026-12-07): "Book a session" pushes the schedule page, `CoachScheduleView`: the offer
(`CoachOfferControl`) over the week of the device's calendar as a grid of the offer's starts
(`CoachWeekGridView.swift`: `CoachWeekHeader`, `CoachSlotCell`, `CoachWeekGridView`, `CoachWeekDaysView` and
`CoachGridLegend`; `CoachWeekDayHeader.swift`: the day columns' head; since slice Y6a `CoachGridGap.swift`: the
mark that names the hours the grid's rows skip), with the pinned bar `CoachScheduleBar`,
which spells the chosen session and leads on to `CoachRequestSheet`, the page's one sheet (superseded 2026-12-16,
the improvements round: the sheet is the tab's, `CoachesTab` presents it through `requestSheet(of:)` outside the
stack's identity; the paragraph of that date). Since 2026-12-12
(Phase 3) the page no longer lays the week out itself: the week's header, the days' head, the grid with its
legend and the four states under the header are `CoachStartsPicker`, which the page hands its view model and
the offer control to stand on top, and which `NewTimeView` draws too. Since 2026-12-11
(Phase 2) that sheet stays once its request went through and its content turns into `RequestSentPage`, which
says so, shows the session as it now waits and offers "Say hello" (`SayHelloSection`), a first message to the
coach; Done there, or a swipe down, closes the sheet and the caller is led on (until then the sheet closed
with the booking in hand). The page closes
itself when the coach paused or is gone (slice Y6a).
The coach's side (2026-12-07, slice Y4): the door on Find (the card or the row; until 2026-12-11 the row under
Find's list alone) opens the become-a-coach flow,
`CoachWizardView`, which fills the creation wizard's shared chrome (`WizardShell`, `WizardStepScaffold`,
[Create Views](../../Create/Views/EGM.md)) with seven step pages since 2026-12-11, five until then
(`CoachWizardPages.swift`: `CoachSportsPage`,
`CoachAboutPage`, `CoachOffersPage`, `CoachPlacePage`, `CoachHoursPage`; before them `CoachIntroPage` in
`CoachWizardIntroPage.swift`, after them `CoachPreviewPage` in `CoachWizardPreviewPage.swift`, whose button
sends the draft), stands on `CoachWizardEndPage` once the coach is stored, and is hosted by the tab
(`CoachesTab`; by the root, `CoachesView`, until 2026-12-11) through
`wizardPresenter` over `CoachesSheet` and the tab's `CoachDoor` ([`../State/EGM.md`](../State/EGM.md)). What
the flow shares with the coach's own pages is in
`CoachProfileFields.swift` (`CoachAboutFields`, since 2026-12-08, slice Y7, with the name the coach is listed
under as its first field, `CoachPlaceFields` and, since 2026-12-11 (Phase 2), `CoachMeetingPointField`, which
the flow's place page and the coach profile page draw under the place; since 2026-12-13 `CoachVenueFields` in
its place, with `CoachFieldFootnote`), `CoachOfferViews.swift`
(`CoachEditorGround`, `CoachOffersList`, `CoachOfferEditorPage`) and `CoachHoursViews.swift` (`CoachRulesList`,
`CoachRuleEditorPage`). Behind the Coaching pane's chips (its rows until 2026-12-11) stand the coach's schedule
(`CoachingScheduleView`:
general availability over one week of the coach's own half hours, drawn with the booking page's grid views,
two further looks of `CoachSlotCell` and, since 2026-12-12 (Phase 3), a third, `proposed`, for a half hour a
new time holds, the block of `CoachSlotRun.swift`: `CoachSlotRun`, `CoachSlotBlock`, and,
since slice Y6a, the mark of the hours the grid leaves out, `CoachGridGap`, which on this page is a button that
draws them)
and, in `CoachingEditorViews.swift`, the offers (`CoachingOffersView`), the coach profile
(`CoachingProfileView`) and the two editors a coach's row pushes (`CoachingOfferEditor`, `CoachingRuleEditor`).
`CoachDestinationsModifier.swift` registers the eight coach destinations (seven until 2026-12-12, Phase 3,
which added `NewTimeDestination`; six until 2026-12-11, which added `SessionDestination`) on a stack's root
(`coachDestinations(dependencies:)`); since 2026-12-08 (slice Y7) each is built inside a `StackPage`
([Layout](../../../Core/UI/Layout/EGM.md)), so a landing, which replaces the stack, builds no page the path
does not hold and, since 2026-12-11, of a landing that left one page on the path that page alone. Until slice
Y5 it registered one more, `SessionReviewDestination`, and
held `CoachPlaceholderPage`, the page that stood behind "Rate"; both were removed 2026-12-07 with the review
sheet, and no destination of the feature shows a placeholder. `CoachesSegment` has three cases (`find`,
`mySessions`, `coaching`): the first two are offered to everyone, `coaching` to a coach alone, so the root
draws its picker for every caller. View models
are in [`../ViewModels/EGM.md`](../ViewModels/EGM.md); the values
the views switch on and the wording of a card come from the models ([`../Models/EGM.md`](../Models/EGM.md):
`CoachesSegment`, `CoachFindState`, `CoachPageOffer`, `CoachScheduleState`, `SessionsAgenda`, `CoachingAgenda`,
`SessionTimeFormat` with its `CoachHoursFormat.swift` extension, the destinations and routes
(`CoachDestination`, `CoachReviewsDestination`, `CoachScheduleDestination`,
`CoachingDestination`, `CoachOfferRoute`, `CoachRuleRoute`), `CoachWizardStep`, the drafts (`CoachDraft`,
`CoachOfferDraft`, `HoursRuleDraft`), `CoachPriceScale`, the `CoachFacts.swift`
extensions and `CoachWeekdays`; since 2026-12-11 also `CoachDoorPlacement`, `CoachesSheet`,
`CoachIntroStatement`, `CoachWizardExit`, `SessionDestination`, `SessionAction` with `SessionCancel` and
`SessionConfirmation`, `SessionStep`, `SessionCounterpart`, `CoachingTodayRow` and `CoachingWeekLine`; since
2026-12-11 (Phase 2) also `HelloLine`, `ApproveInvitation`, which the invitation's view model holds, and
`CoachShareLink`; since 2026-12-12 (Phase 3) also `NewTimeDestination`, `ProposedTime`, `ListedProposal`,
`CoachingRecentRow`, `SessionNotesContent` with `SessionNotesWrite`, and `SessionNotesDraft`). No file
here branches on `AppConfig.FeatureFlags`. Wide screens
are handled with `readableColumn()` and `AdaptiveCardGrid`, and until 2026-12-08 (slice Y6b) no file branched
on `LayoutMode` (whether the flow rides a cover or a sheet is `wizardPresenter`'s choice, which reads the
layout mode itself). Since slice Y6b two files read `\.layoutMode` (`isRegular`, the window's size class,
never the device), each for one rule of a sheet that is a form sheet on a regular width and so shorter than a
phone's screen: `CoachFilterSheet` (the submit is the form's last row) and `CoachRequestSheet` (`.large` is
the only detent); a compact width draws exactly as before. Twelve files since 2026-12-12 (Phase 3; thirteen
after Phase 2, eleven after phase 1 of 2026-12-11, eight until 2026-12-11) branch on the
accessibility type sizes
(`\.dynamicTypeSize`, `isAccessibilitySize`): `CoachCard`, `CoachScheduleBar`,
`CoachRequestSheet`, `SessionCard`, since
slice Y5 `CoachFilterSheet` and `CoachReviewSheet`, since 2026-12-11
`SessionPageHeader` and `SessionPageActions`, since 2026-12-11 (Phase 2) `RequestSentPage` and
`SayHelloSection` and, since 2026-12-12 (Phase 3), `CoachStartsPicker` and `InitialsBeside`. Three files
branched until 2026-12-12 and no longer read the size: `CoachScheduleView`, whose branch is
`CoachStartsPicker`'s now, and `CoachingCards.swift` (`CoachingPersonHeader`, since slice Y4) and
`NextSessionCard` (since 2026-12-11), whose branch is `InitialsBeside`'s; `SessionCard` hands its initials to
`InitialsBeside` too and still reads the size for where its last row begins.
`CoachingScheduleView` does not branch: it caps the type size its week head and its grid follow
(`DesignTokens.Layout.slotGridLargestType`), so the chart keeps one form; the review sheet caps its row of
stars the same way (`DesignTokens.Layout.reviewStarsLargestType`). Every write a view leads to goes through a
view model or the
profile editor: the request sheet's submit and My sessions' cancel (slice Y3); since slice Y4 the Coaching
pane's approve, decline and cancel (`CoachingDashboardViewModel`), the flow's submit (`CoachWizardModel`), an
offer or a rule saved or deleted behind the dashboard and the coach profile's Save (`CoachProfileEditor`), and
a half hour toggled or a day reset on the coach's schedule (`CoachingScheduleViewModel`); since slice Y5 the
review sheet's "Post review" (`CoachReviewViewModel`); since 2026-12-11 a session page's cancel, approve and
decline (`SessionPageViewModel`), and the one write that is the device's own, "Not now" on Find's card, which
goes through the tab's `CoachDoor`; since 2026-12-11 (Phase 2) a first message from "Request sent"
(`RequestSentModel`), an approval with its invitation, which the sheet's `ApproveInviteViewModel` hands to
the view model of the screen that raised it, and the usual text it keeps after it, the meeting point, saved
with the coach profile or the flow's draft (`CoachProfileEditor`, `CoachWizardModel`), and the copy of a
coach's link to the pasteboard (`CoachShareViewModel`); since 2026-12-12 (Phase 3) a new time proposed
(`NewTimeViewModel`), a proposed time accepted, declined or withdrawn on a session's page
(`SessionPageViewModel`), and a session's notes saved or removed (`SessionNotesViewModel`). A review's report
is sent by the shared `ReportSheet`
over its own `ReportViewModel`, which the two presenting views only build. Three views are drawn against the
minute through a `TimelineView(.everyMinute)`: the Coaching pane and a session's page since 2026-12-11 and,
since 2026-12-12 (Phase 3), the root's picker, so a pane's title counts at the minute the pane under it is
drawn at; My sessions words its days and judges a proposal against its view model's `moment`. No file Phase 3
added reads `\.motion`: what moves on them is the shared `arrivalFade(on:)` and `detailMorph(on:)`
([Layout](../../../Core/UI/Layout/EGM.md), [Components](../../../Core/UI/Components/EGM.md)), and "Show more"
changes its rows without an animation (`withoutAnimation`).

Since 2026-12-12 (Phase 4) the views of session packs live here: several sessions of one offer at one price,
which a player asks for and the coach approves, counted and never paid for in the app (the feature's record:
`docs/notes/coaches.md`, "Phase 4"). Eight files are new. On the coach's side: `CoachOfferPacksSection`, an
offer's packs in its editor (in the profile's Offers page and in the become-a-coach flow, which share
`CoachOfferEditorPage`), and `CoachingPackViews.swift`, the Coaching pane's pack views
(`CoachingPackRequestCard` under "To answer", `CoachingPacksSection` with its `CoachingPackCard`s, "Packs",
and the two questions of `coachingPackConfirmations`). On the player's side: `CoachOfferPackRows`, an offer's
packs under its price on a coach's page; `PackRequestSheet`, "Get a pack", the form sheet a row raises, which
turns into `PackRequestSentPage` as a session request's sheet turns into "Request sent"; `MyPacksSection` with
`MyPackCard` and the question of `packQuestion(of:)`, "My packs" on My sessions; and `PackLeftMeter`, the
short meter of what a pack has left, on both sides. `CoachPageBar` is the coach page's pinned bar moved out of
`CoachPageView` unchanged, which made room in that file for the pack sheet. Sixteen files changed: the offers
list and the flow's last look name an offer's packs; `CoachPricesSection` draws them; the request's sheet says
"From your pack · N left" in the price's place over the switch "Pay for this one instead", and the schedule's
bar says the same of the chosen session; a session's cards, its page's header and the approval sheet say
"From your pack of 5" (to the coach "From a pack of 5") where the price would stand; `RequestSentPage` shares
its frame (`RequestSentFrame`) with the pack's page; `CoachingPersonHeader` is of a person, a booking's or a
pack's; the Coaching pane reads its list and the packs asked of the coach as one look (`CoachingPaneReads`)
and lays "To answer" out by `CoachingToAnswer`; My sessions reads the caller's packs beside the sessions; and
the root keeps the Coaching pane's packs model and refreshes each pane's lists as one. The writes these views
lead to all go through view models ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)): a pack asked for
(`PackRequestViewModel`), a request taken back and a pack closed by the person who asked (`MyPacksViewModel`),
a request approved or declined and a pack closed by the coach (`CoachingPacksViewModel`), an offer's packs
saved with the offer (`CoachProfileEditor`, `CoachWizardModel`), and a session requested from a pack
(`CoachScheduleViewModel`). Every write that cannot be taken back (a decline, a close, a withdrawal) asks
first in a centred alert; Approve and "Ask for this pack" ask nothing. Nothing of packs is drawn against the
minute but the age of a request on the Coaching pane, which rides on the pane's own timeline; a pack has no
start that passes and never expires. `MySessionsView` reads `\.motion` since this phase (until 2026-12-13,
when the column's `cardsSettle(on:)` came to read it instead), for the room the
sections make when the packs arrive, as the Coaching pane's column already did and now does for its packs
too; the panes' and the sheets' arrivals are the shared `arrivalFade(on:)`. An ended pack (declined, withdrawn,
closed, or finished and closed by the backend) is drawn on neither pane.

Since 2026-12-13 the pack views have one look on both sides (the record: `docs/notes/coaches.md`, "Phase 4,
the look after the screenshots"). No file is new. A pack's terms read "5 sessions for €180" wherever a view
says them (`OfferPack.termsLine`, [`../Models/EGM.md`](../Models/EGM.md)) and what it saves "save 10%"; the
coach's request card and the coach's card of an approved pack draw `PackFactLines`, the offer and the count
beside their marks with the meter after the count, as the cards under "My packs" do; `MyPackCard`'s last row
starts at the card's edge; the request card has a chat circle, the conversation with whoever asks
(`CoachingChatButton(packRequest:viewModel:)`); the offer editor's quiet lines share one inset and "Remove
pack" takes its words' height; and a coach's page draws its pack rows and "Paid on the spot" through one new
view, `CoachPriceNote`. The entries below that it changed say so with the date. Later the same day, after a
second round of screenshots (the same section's follow-up): a session taken from a pack names its pack on a
line of its own under the offer's (`SessionFacts`, `ApproveInviteSheet`'s summary), where one line had carried
both, and an offer's pack rows on a coach's page stand in one stack that adds nothing between two rows that
can be tapped (`CoachOfferPackRows`).

Since 2026-12-13, later still, the corrections round after the owner tried coaching on a phone (the record:
`docs/notes/coaches.md`, the entry of that date; the entries below that it changed say so with the date, and
the round's own entries end each section). Four files are new, 70 in all: `CoachWeekPager.swift`
(`CoachWeekPager`, with `WeekPaging` and `WeekPagerDrive`), `SessionOpenCard.swift` (`SessionOpenCard`,
`CardActionsRow`, `CardChatButton`), `FoldedSessionsSection.swift` and `CoachPlaceViews.swift`
(`CoachPlaceSection`, `CoachPlaceCard` and `MeetingPointLine`, moved out of `CoachPageSections.swift`, and the
private `CoachAgreedPlaceLabel`). The weeks of a page of starts lie side by side as pages: `CoachStartsPicker`
draws them through `CoachWeekPager`, an arrow slides the next one in, a sideways drag on the grid carries it,
and the pinned bar stands bare, the rows ending in a fade above it where the bar's black foot stood. The
request's sheet keeps the heights it offers and grows into "Request sent" (`RequestSheetHeight`,
[`../Models/EGM.md`](../Models/EGM.md)); one swipe down ends it. A session's card on either side is one tap
target (`SessionOpenCard` over the shared `OpenableCard`,
[Components](../../../Core/UI/Components/EGM.md)): a tap anywhere on it that is not one of its buttons opens
the session's page, where the way to the other person is; `CoachingSessionLink` is gone and
`CoachingPersonHeader` leads nowhere by itself, except through `CoachingPackPerson` on a pack's cards, which
have no page. Every action on a card is one of two capsules, `lilyCardButton(.primary)`, at most one a card,
and `lilyCardButton()`, with the chat circle (`CardChatButton`) at the end of the card's last row
(`CardActionsRow`, `CardButtonsRow`); a status is an outlined mark with a glyph (`SessionMark` over
`SessionStanding`, `lilyOutlinedMark()`), no chip. The Coaching pane's tool chips stand centred. A card that
leaves its section fades while the ones under it close the gap (`cardsSettle(on:)` on My sessions' and the
Coaching pane's columns, [Layout](../../../Core/UI/Layout/EGM.md)). "Called off" and "Past" on My sessions
stand folded to their headings (`FoldedSessionsSection`). Withdrawing a request asks first, on its card and at
the foot of its page (`SessionCancelQuestion`). A coach picks an area and may name a venue
(`CoachPlaceFields`, `CoachVenueFields`); a coach or a session without a venue draws no map and no way there
and says "Place agreed with the coach" (under "Around …" once the reader's device named the area) or "Place
to be agreed" (superseded 2026-12-14: one wording on every screen, "Place to be agreed"). The bar's share on a
coach's page is one button driven by `CoachPageShare` and put up by the
app's share presenter, the two other shares are `ShareButton`s, and no view of this directory draws a
`ShareLink`. Find names its active filter in a section (`ActiveFilterSection`), which opens the filter's
form; whether that form is up is the root's (`FindFilterForm`). The coach profile's sports are a
`FoldedTypePicker`. Seven files read `\.motion` (`ApproveInviteSheet`, `CoachFindView`, `CoachPageView`,
`CoachRequestSheet`, `CoachWeekPager`, `CoachWizardEndPage`, `CoachingDashboardView`; eight since 2026-12-14,
when `CoachRequestSheet` stopped and `FoldedSessionsSection` and `MySessionsView` began; nine since 2026-12-16,
the improvements round, with `SessionsLandingReveal`); thirteen branch on the
accessibility type sizes (fifteen since 2026-12-14), `CoachStartsPicker` now also for whether the weeks page at
all. The sport bubbles
of the flow's first step and the filter sheet's sport picker are other directories' views and were restyled
there ([Interests Views](../../Interests/Views/EGM.md), [Components](../../../Core/UI/Components/EGM.md)).
Open, and so not to be read here as decided: whether the two folds should start open when nothing else
stands on My sessions or a session behind "Past" can still be rated; whether the first week's drag to the
right, which the system may take for its way back, should be refused; whether the request sheet's growth
honours Reduce Motion (the state changes in one frame, the detent's own animation is the system's and was
not confirmed; settled 2026-12-14: the growth runs under either motion preference, since a transaction
without animations does not reach the system's change of a sheet's height, and the branch that claimed to
cut it is gone); the wording "Place to be agreed" after an invitation named a place; and that the coach's
own schedule (`CoachingScheduleView`) still swaps weeks in place.

Since 2026-12-14, after three judges looked at the round's stills and films and four fix waves ran (the record:
`docs/notes/coaches.md`, the entry of that date; the entries above that it changed say so with the date, and its
own entries end each section). Three files are new, 73 in all: `CoachStartsPage.swift` (`CoachStartsPage`,
`CoachStartsPageContent`, `CoachStartsRows`, `ScrollEdgeFades`), `CoachWeekStarts.swift` (`CoachWeekStarts`,
`CoachStartsLegend`) and `CoachStartsGrid.swift` (`CoachStartsGrid`); what they draw left `CoachStartsPicker`. A
week of a page of starts is an `Equatable` page that reads its own week alone and takes up what was read for it
only while the pages stand (`WeekPagesStand`, which the pager hands down), so a move rebuilds no page; the
legend stands under the pager, outside what slides, and a page's rows fade at both edges. The request's sheet
says when it has gone (`onDismiss`), and only then is the caller led on; its growth is the system's under either
motion preference. (Superseded 2026-12-16, the improvements round: the caller is led on under the sheet once it
stands whole, and the sheet then leaves over My sessions; the paragraph of that date.)
A card's quiet capsule and its circle are no glass (a shade under the card inside a hairline,
`CardButtonStyle`, [Components](../../../Core/UI/Components/EGM.md)); a status mark starts at the card's content
edge on every card and has a row of its own at the accessibility type sizes, where the chat circle joins the
stack; "Waiting for <name>" on a proposed time's card is the outlined mark. A column of cards that grows shorter
holds its foot (`cardsSettle(on:)` over `FootHold`, [Layout](../../../Core/UI/Layout/EGM.md); since 2026-12-15
it gives the held height up along the settle whatever shortened it, a closed fold included, see the paragraph of
that date), and an opened
fold brings its first card into view. A coach's fields share one leading edge a page (`CoachFieldsEdge`), the
area's search field reads the area's name once the area is chosen, the coach profile page heads it "Area", and
what stands for a venue is one wording, "Place to be agreed". Left for the owner, and so not to be read here as
decided: a session opened from a conversation's card appears with no push, and the tab bar shows until
`hidesTabBarOnCompact` fades it (the landing swaps in a new stack,
`lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:pushing:)`; older than this round).

Since 2026-12-15, the round's last wave, after the second-look reviews and the judges' second look (the record:
`docs/notes/coaches.md`, the follow-up of that date; the decisions are `LAST-FIX-BRIEF.md` in the round's reviews
folder; the entries above that it changed say so with the date, and its own entries end each section). No file
is new. A column of cards that grows shorter at the page's end, whatever shortens it (a card that leaves, a fold
that closes, "Show less"), gives the height it kept up along the settle, so the page glides to its new end and
never rests on empty room; where nothing may move the column keeps nothing and the page cuts there. That
supersedes the sentence of 2026-12-14 that a closed fold leaves the tapped heading under the finger. What the
page keeps under a pane's column is one token, `DesignTokens.Layout.paneFoot`, read by `cardsSettle(on:over:)`
and by `CoachesView`'s own padding. An open fold's cards are one `ForEach`, and a section that arrives with a
session just called off fades in with the settle (`withCardsSettle`). The week pager lets a slide the model
asked for run its course and sends the pages on from where it comes to rest; the request's sheet does not
follow a drag down on "Request sent" while a first message is on its way. Known and left: two quick taps on a
week's arrow are two slides with a stand of about 0.36 s between them.

Since 2026-12-15 and 2026-12-16, the improvements round, after the owner tried the committed build on the phone (the
record: `docs/notes/coaches.md`, the entries of those dates; the films and the judges' reports are in the reviews
folder `2026-12-15-improvements`; the entries above that the round changed say so with the date, and its own entries
end each section). Two files are new, 75 in all: `RequestSheetPresenter.swift` (`View.requestSheet(of:content:)`) and
`SessionsLandingReveal.swift` (`View.landingPlace(_:)`, `View.landingShows(_:on:then:)`). The folds (2026-12-15):
"Called off" and "Past" open and fold on the settle, their cards uncovered from the heading down as they fade in and
drawn in on close, "Show more" and "Show less" travelling on that edge, the chevron turning with them and the page
rising for an opened section in step with it; in one frame where nothing may move (`FoldedSessionsSection`,
`MySessionsView.reveal(_:on:)`). The request's sheet (2026-12-16): the sheet of a session's request and "Get a pack"
are the tab's, presented by `CoachesTab` outside the stack's identity from what stands on a `RequestSheetHost`
([`../State/EGM.md`](../State/EGM.md)); a request that went through leads the caller on under its sheet, Done or a
swipe is then the sheet's leaving over My sessions, and My sessions shows the request's card
(`landingShows(_:on:then:)`). `CoachScheduleView` and `CoachPageView` present neither sheet. Left as they are:
Coaching's "Recent sessions", whose "Show more" still changes its rows in one frame, and the coach profile's sport
picker.

Since 2026-12-18, the fixes before the merge (the record: `docs/notes/coaches.md`, the section of that date; the
findings they answer are in the reviews folder `2026-12-16-max-review`; the entries above that the round changed say so
with the date, and its own entries end each section). No file is new, 75 as before; seven changed. The app's return:
what reaches the backend while the app is in the background reaches a screen by no notice, so the session's page
(`SessionPageView`), the root's loads for the caller (`CoachesView`) and My sessions' packs (`MySessionsView`) run
their task again when the scene is active again, and their models and stores decide whether that run reads; the app's
stays are counted at its root view, not by these views (`lily/Core/Changes/AppStays.swift:StayCounter`). What the
Coaching pane presents goes with the pane: the root tells the pane's model when the pane leaves the screen. The
schedule's bar holds Continue back, and says why, while the page's request is still out with its sheet down
(`CoachScheduleBar.isHeldBack`, `CoachScheduleView.barNote`). A pack that turned out to be the caller's already is not
told as a request sent (`PackRequestSentPage.Words`, over the new `title` and `doneTitle` of `RequestSentFrame`). The
coach UI classes were split in two each for the CI shards, with no walk renamed; Verification has the map.

Since 2026-12-22, photos (the record: `docs/notes/photos.md`; the entries of this date end each section). Four files
are new, 79 in all: `CoachPagePhotoViews.swift` (`CoachCover`, `View.coverBarTitle(_:hasCover:)`, `CoachPhotoStrip`,
`View.coachPhotoViewer(of:viewing:canReport:report:)`, `ViewedCoachPhoto`), `CoachPhotoGrid.swift` (`CoachPhotoGrid`,
`PhotoSource`), `CoachPhotosScreen.swift` (`CoachPhotosScreen`) and `CoachWizardPhotoPages.swift`
(`CoachPhotosStepPage`, `CoachWizardPhotoSource`); seven changed. A coach's circle wears the account's photo on
Find's card and on the coach's page. A coach who has photos has the first of them as a cover behind the top of the
page, fading into the page before the circle's lower half, the rest as a row of squares under the numbers, and all
of them open full screen at a tap, where one can be reported; a coach without photos has the page as it was. The
coach manages them on a page of ten places behind a row of the coach profile editor, and the become-a-coach flow
has a step for them; both draw the same grid of tiles. The shared pages and the viewer are
[Media Views](../../../Core/Media/Views/EGM.md); nothing spins anywhere in it. Since the same day's follow-up a
hold on the circle at the top of a coach's page offers to report the photo in it, the coach's profile photo, to
anyone signed in but the coach (`CoachHero.reportingPhoto(_:)`), and the viewer pinches a photo larger.

## Interface

- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`: `init(dependencies: AppDependencies)` (written
  out since 2026-12-11), a
  `NavigationStack(path: $navigation.coachesPath)` whose root is `CoachesView(dependencies:door:)` (`door` since
  2026-12-11) wearing
  `coachDestinations(dependencies:)`, `groupDestinations(dependencies:)`
  (`lily/Features/Groups/Views/GroupDestinations.swift`) and a `navigationDestination(for: SportEvent.self)` that
  builds `EventDetailView` through `dependencies.makeEventDetailViewModel(for:)`; the stack wears
  `.animatesTabBar(depth: navigation.coachesPath.count)` and, since 2026-12-07 (slice Y5), after it
  `.id(navigation.coachesStack)`. Since 2026-12-11 the tab holds `@State door: CoachDoor`, built once in `init`
  by `dependencies.makeCoachDoor()` (`lily/Features/Coaches/State/CoachDoor.swift:CoachDoor`,
  [`../State/EGM.md`](../State/EGM.md)), and wears, after the stack's identity, `.onChange(of: door.occasion,
  initial: true)` and `.wizardPresenter(item: $door.sheet, onDismissed: door.sheetDismissed,
  wizard:sheetContent:)`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:View.wizardPresenter`,
  [Create Views](../../Create/Views/EGM.md)): the wizard is `CoachWizardView(model:errorCenter:)` over
  `door.wizard`, the other item's content `SignInSheet(session:errorCenter:language:)`. Until 2026-12-11 the
  root wore that presenter (the next entry).
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]`: `init(dependencies: AppDependencies, door:
  CoachDoor)` (`door`, the tab's, since 2026-12-11); `@State
  coaching: CoachingDashboardViewModel` (2026-12-07, slice Y4; built once in `init` by
  `dependencies.makeCoachingDashboardViewModel()`); reads
  `dependencies.lists.coaches` (the app-lifetime `CoachListViewModel`) and `CoachesSegment.offered(isCoach:
  dependencies.myCoach.isCoach)`. Removed 2026-12-11, when the ways into coaching moved to the tab's
  `CoachDoor`: `@State wizardModel: CoachWizardModel?` and `@State presentedSheet: CoachesSheet?` (both slice
  Y4), the private `offersCoaching` (slice Y6a; `CoachDoor.placement` answers it now, over the same
  `lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach`), `becomeCoach()` and
  `wizardDismissed()`. A `ContentScreen { ScrollView }`
  titled `AppTab.coaches.title`: the segmented
  `Picker` (`coachesSegment`, labelled `AppBranding.Home.segmentPicker`, in a `readableColumn()`) only while more
  than one segment is offered, each segment titled, since 2026-12-11, `segment.title(waiting:)`
  (`lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)`; the plain
  `title` until then) with, until 2026-12-12 (Phase 3), the root's own private `waiting(on:)` as the number
  (removed 2026-12-12 with the private `picker(selection:)`). Since 2026-12-12 (Phase 3) the picker is a view of
  its own in the same file, the private `CoachPanePicker(segments: [CoachesSegment], counts: CoachPaneCounts,
  selection: Binding<CoachesSegment>, moment: Date)`, which the root draws inside a `TimelineView(.everyMinute)`
  with `moment: timeline.date` and the private `counts`,
  `dependencies.makeCoachPaneCounts(coaching: coaching)`
  (`lily/App/AppDependencies+CoachingPane.swift:makeCoachPaneCounts`,
  `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); each segment is titled `counts.title(of: segment, at:
  moment)`, and the picker keeps its label, its style, its identifier (`coachesSegment`, `"coaches-segment"`),
  the screen's margin and its `readableColumn()`
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachPanePicker`]. Then the pane of
  `navigation.coachesSegment` under `.segmentFade(on:)`:
  `CoachFindView(viewModel:door: door.placement, onBecomeCoach: door.open, onNotNow: door.putCardAway)` for
  `.find` (`CoachFindView(viewModel:offersCoaching:onBecomeCoach:)` until 2026-12-11; since 2026-12-13 with a
  fifth argument, `onOpenFilter: { filterForm.isPresented = true }`), since 2026-12-07 (slice
  Y3)
  `MySessionsView(dependencies:)` for `.mySessions` and, since slice Y4, `CoachingDashboardView(viewModel:
  coaching, dependencies:)` for `.coaching`. Toolbar:
  `ProfileCornerButton(dependencies:)` and, while the segment is `.find`,
  `CoachFilterButton(viewModel:errorCenter:)` at `.topBarTrailing` (since 2026-12-13
  `CoachFilterButton(viewModel:errorCenter:isPresented: $filterForm.isPresented)`, over the root's new
  `@State filterForm = FindFilterForm()`, `lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm`,
  and the screen wears `.onChange(of: navigation.coachesSegment) { _, pane in filterForm.paneChanged(to: pane) }`;
  since 2026-12-18, the fixes before the merge, the same change also calls `coaching.paneLeft()` for a pane other than
  Coaching, a second `.onChange(of: navigation.coachesLanding)` calls it at every landing, and the view reads
  `\.scenePhase`: the entry of that date). The scroll view wears
  `.scrollDismissesKeyboard(.immediately)`, `.refreshable` and, since 2026-12-07,
  `.id(navigation.coachesLanding)`; since slice Y5, before that identity, `.onScrollPhaseChange`, which calls
  `navigation.letTabBarMinimize()`. From slice Y4 until 2026-12-11 the screen wore `.wizardPresenter(item:
  $presentedSheet, onDismissed: wizardDismissed, wizard:sheetContent:)`; the tab wears it now, over the door's
  `sheet` (the entry above), and the root presents nothing. `CoachesSheet`, which this file held from slice Y4
  (an `enum` over `String` that is `Identifiable` and `WizardPresentable`, with the cases `wizard`
  and `signIn`, `id` its raw value and `isWizard` true for `wizard` alone), moved to `Models/` 2026-12-11
  [`lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet`].
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView]`: `(viewModel: CoachListViewModel,
  door: CoachDoorPlacement, onBecomeCoach: () -> Void, onNotNow: () -> Void)` with `@Bindable viewModel`,
  reading `\.motion` (`door` and `onNotNow` since 2026-12-11: `door` replaces `offersCoaching: Bool` (removed
  2026-12-11), which stood since 2026-12-07, slice Y6a, and was `isCoach` before). Since 2026-12-11 the first
  thing drawn, only while the private `showsCard`, is `CoachDoorCard(onStart: onBecomeCoach, onNotNow:
  onNotNow)` in the screen's margin and a `readableColumn()`; under it a `TypeSearchField(query:
  $viewModel.query,
  identifier: coachesSearch, prompt:
  AppBranding.Coaches.Find.searchPrompt)` ([Components](../../../Core/UI/Components/EGM.md)) over `content`, which
  switches on `viewModel.state` and, since 2026-12-10, wears `.arrivalFade(on: viewModel.state)`
  ([Layout](../../../Core/UI/Layout/EGM.md)), so one state fades into the next under the field, which keeps its
  focus; a state that also draws the way into coaching stacks the two itself (`withBecomeCoach(_:)`, at the
  screen's own spacing) [`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.withBecomeCoach`]. The cards are an `AdaptiveCardGrid` of `viewModel.visibleCoaches`, each a
  `NavigationLink(value: CoachDestination(coach: coach))` around `CoachCard(coach:distance:
  viewModel.distanceText(for: coach))`, `.buttonStyle(.plain)`, `.lilyHoverable()`, stamped `coachRow(id)`. The
  quiet way
  into coaching, drawn only while `door == .row` (2026-12-11), is a `GlassNavigationRow(title: Copy.becomeTitle,
  subtitle: Copy.becomeSubtitle, systemImage:
  DesignTokens.Symbols.coaches, identifier: coachBecome, action: onBecomeCoach)`: since 2026-12-07 (slice Y4)
  the row runs the caller's action and pushes nothing. The view has no scroll
  view of its own: scrolling and pull to refresh are the root's.
- `[lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard]` (2026-12-11): `(onStart: () -> Void,
  onNotNow: () -> Void)`, the way into coaching as the card that stands first on Find. A `GlassCard` under
  `coachDoorCard` (`"coach-become-card"`): the `DesignTokens.Symbols.coaches` glyph (`.title`,
  `Color.lilyAccent`, hidden from accessibility) beside `AppBranding.Coaches.Door.title` ("Coach on iskra",
  `LilyTheme.Fonts.cardTitle`) over `Door.message` (`.subheadline`, `.secondary`), then the private `buttons`:
  `Door.start` ("Start in 2 minutes"), a fitted `lilyProminentButton` at the regular control size under
  `coachBecome`, and `Door.notNow`, a fitted `lilyGlassButton` in ink under `coachDoorNotNow`
  [`lily/Config/AccessibilityIdentifiers+CoachDoors.swift:coachDoorCard`]. Redesigned 2026-12-20 (the owner's
  rework): the signature and the three identifiers stand, and everything on the card is centred, the glyph beside
  the question, then the words, then the buttons: `Door.cardTitle` ("Are you a coach?", `LilyTheme.Fonts.cardTitle`) over
  `Door.cardMessage` (`.subheadline`, `.secondary`, centred), then `CardButtonsRow(alignment: .center)` with
  `Door.start` ("Become a coach") as `lilyCardButton(.primary)` and `Door.notNow` as `lilyCardButton()`; the
  column takes the card's width. `Door.title` and `Door.message` are no longer drawn here.
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard]`: `(coach: Coach, distance: String? = nil, now: Date =
  .now)`, reading `\.dynamicTypeSize`; a `GlassCard`: an `AvatarCircle` of the initials of `coach.shownName`
  (`DesignTokens.Layout.coachCardAvatar`, 64) with that name (`LilyTheme.Fonts.cardTitle`), the headline
  (`.subheadline`, `.secondary`) and `CoachRatingLine(rating:)` in the private `header` layout; a `FlowLayout` of
  one `EventTypeChip` per sport and, when `coach.priceLine` is set,
  the price as a `lilyChip()` (the one price, "from €30" where the priced offers differ and, since 2026-12-07,
  slice Y6a, "Free · from €30" where a free offer stands beside priced ones: `Coach.priceLine`,
  [`../Models/EGM.md`](../Models/EGM.md)); then `facts`, the next free start (`coach.nextFreeLine(now:)`) and the
  distance.
  Same file: `CoachRatingLine(rating: CoachRating)`, the shared `RatingLine(average:count:)` when there is an
  average, else `AppBranding.Coaches.Find.new` in ink beside `Find.noReviews` in `.secondary`, in the caption font
  [`lily/Features/Coaches/Views/CoachCard.swift:CoachRatingLine`]. Since 2026-12-08 (slice Y7) the shared line
  is one accessibility element labelled `RatingLine.spokenText(average:count:)`, the rating once and then the
  number of reviews (`lily/Core/UI/Components/RatingStars.swift:RatingLine.spokenText`,
  [Components](../../../Core/UI/Components/EGM.md)), so a card is read aloud with one rating, not the stars'
  and the average's.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton]`: `(viewModel: CoachListViewModel,
  errorCenter: ErrorCenter)` with `@State isPresented` (since 2026-12-13 `(viewModel:errorCenter:isPresented:
  Binding<Bool>)`: whether the sheet is up is the root's, so Find's section opens the same sheet, and
  `viewModel.filterPanelOpened()` is called from `.onChange(of: isPresented)` whenever the sheet is about to
  show, no longer from the button's own action); a `Button` labelled `AppBranding.Events.Filter.title` under
  `coachesFilter`, whose
  `.sheet(isPresented:)` holds `CoachFilterSheet(viewModel:) { isPresented = false }.lilyFormSheet()`. Since
  2026-12-10 its label is `FilterButtonLabel(title:activeCount: viewModel.filter.activeCount)`
  ([Components](../../../Core/UI/Components/EGM.md)): the glyph turns accent and the criteria are counted beside
  it while the filter narrows the list.
- The filter's line (2026-12-10; a section since 2026-12-13): while `viewModel.filterLine` is not `nil`,
  `CoachFindView` draws, between the search field and the content, what names the criteria with Reset. Until
  2026-12-13 that was `FilterLineBar(text:onReset: viewModel.clearFilter)`, one line; the shared view is gone
  and the pane draws `ActiveFilterSection(text: line, onOpen: onOpenFilter, onReset: viewModel.clearFilter)`
  ([Components](../../../Core/UI/Components/EGM.md)) at the screen's margin, in a `readableColumn()` under
  `.transition(.opacity)`: a tap on the section's words opens Find's filter form, Reset lifts the filter
  (`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.body`; UI
  `LilyCoachesTests.testTheFilterNarrowsTheListAndResetLiftsIt`, whose own Reset is asked of the sheet's bar,
  the section having one too, and, since 2026-12-13, `LilyCoachesTests.testTheFilterSectionOpensFindsFilter`).
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: `(viewModel: CoachListViewModel,
  onDone: () -> Void)`, since 2026-12-07 (slice Y5) reading `\.dynamicTypeSize` and, since slice Y6b,
  `\.layoutMode`, in its own `NavigationStack`,
  titled `AppBranding.Events.Filter.title` inline, tinted
  `Color.lilyAccent`. A `Form` in a `readableColumn()` with three sections: the sport (`Copy.sport`: an
  `EventTypeMultiCompactPicker` with `anyTitle: Copy.anySport`, `anyIdentifier: coachFilterSportAny`; its chips
  are the shared `filterType(_:)`), one section of three slider rows (distance `coachFilterDistance`, price
  `coachFilterPrice`, rating `coachFilterRating`, each through the private `sliderRow(_:text:control:)`: the name
  with what the slider stands on at the trailing edge, the slider under them at full width; since slice Y6a the
  price row without a scale is the name over a note instead, Invariants) and the weekdays
  (`Copy.availableOn`: a `FlowLayout` of `ChoiceChip`s, `coachFilterDayAny` then `coachFilterDay(day)` for each of
  `CoachWeekdays.ordered()`, titled `CoachWeekdays.shortName(day)`). Reset
  (`AppBranding.Events.Filter.reset`, a `lilyToolbarTextButton()` at `.topBarLeading`) and the submit
  (`coachFilterSubmit`, a `lilyProminentButton()`): the private `submit`, drawn either by `pinnedSubmit` in a
  `.safeAreaInset(edge: .bottom)` of the sheet's screen or, since slice Y5, as a fourth section's one row of the
  form, by the private `submitsInForm` (Invariants).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView]`: `init(viewModel: CoachPageViewModel,
  dependencies: AppDependencies)`; `@State viewModel`, `@State isSigningIn`, since 2026-12-07 (slice Y5) `@State
  reporting: ReportTarget?`, `@Environment(\.dismiss)` and, since 2026-12-10, `@Environment(\.motion)`. A
  `ContentScreen` titled `viewModel.title` inline, wearing `.hidesTabBarOnCompact()` and `.pinnedBottomBar {
  actionBar }` (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`; since 2026-12-12, Phase 4,
  `.pinnedBottomBar { CoachPageBar(viewModel: viewModel, onGuestAsk: askToSignIn(for:)) }`, with one more
  `@State`, `packRequest: PackRequestViewModel?`, and one more sheet, `.packRequestSheet($packRequest,
  following: viewModel.coach, errorCenter: dependencies.errorCenter)`: the Phase 4 entries at the end of this
  section; both superseded 2026-12-16, the improvements round: the page holds no pack request and presents no
  sheet for one, it raises "Get a pack" on the tab's sheet with `dependencies.packSheet.raise(_:)`, the entry of
  that date), until 2026-12-11 (Phase 2)
  the shared `chatDestination(item: $viewModel.openedConversation, dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`; removed then with `openedConversation`, the page's chat
  being a value on the Coaches path since: Invariants), a `.sheet(isPresented: $isSigningIn)` holding
  `SignInSheet(session:errorCenter:language:)` and, since slice Y5, a `.sheet(item: $reporting)` holding
  `ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: AppBranding.Coaches.Review.report),
  errorCenter: dependencies.errorCenter)` (`lily/Features/Groups/Views/ReportSheet.swift:ReportSheet`). Since
  2026-12-11 (Phase 2) also `@State sharing: CoachShareViewModel?`, a `.toolbar` whose one item, at
  `.topBarTrailing` and only while `viewModel.shareLink` is not `nil`, is the private `shareAction(_:)`
  (under `coachPageShare`), and a `.sheet(item: $sharing)` holding `CoachShareSheet(viewModel:)`
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.shareAction` (gone by 2026-12-15)]. (Since 2026-12-13
  `shareAction(_:)` is gone: the toolbar's content is the private `shareItem`, a `@ToolbarContentBuilder`
  whose one `ToolbarItem`, only while `viewModel.share.isOffered`, is one `Button(Share.action, systemImage:
  share, action: share)` under `coachPageShare`, `.disabled(!viewModel.share.isReady)`; the private `share()`
  switches on `viewModel.share`, a `CoachPageShare`
  (`lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare`, [`../Models/EGM.md`](../Models/EGM.md));
  the page holds `@State shareAnchor = ShareAnchor()` and wears `.barShareAnchor(shareAnchor)`
  ([Components](../../../Core/UI/Components/EGM.md)) and `.task(id: viewModel.areaSpot) { await
  viewModel.nameArea() }`, and `CoachPlaceSection` is handed `area: viewModel.areaLine`
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.shareItem`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.share`].) `content`
  draws a `ScrollView` of the `hero` over `sections` (since 2026-12-10; one stack of all of them before), padded by
  `DesignTokens.Layout.detailMargin` in a `readableColumn()`; `sections` is, for `viewModel.coach`,
  `CoachStatsRow`, the About card (a `DetailSection` titled `AppBranding.People.aboutSection` around a
  `GlassCard`), `CoachPricesSection`, `CoachPlaceSection` and `CoachReviewsSection(rating:reviews:hasLoaded:
  onRetry: retryReviews, seeAll:onWrite: writeReview, reportAction: reportAction(for:))` (`onRetry` since
  2026-12-07, slice Y6a)
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.hero`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.sections`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero]`: `init(coach: Coach)` and, since 2026-12-10,
  `init(intro: CoachIntro)` ([`../Models/EGM.md`](../Models/EGM.md)); the centred top of the
  page: an `AvatarCircle` of the name's initials (`DesignTokens.Layout.coachHeroAvatar`, 96), `DetailTitle(title:
  caption:)` of the shown name over the headline (the name a deleted coach's page shows is the tombstone's, as in
  the page's title), the sports as `EventTypeChip`s in a `FlowLayout(centersRows:
  true)` and, for a coach who is not `listed`, `DetailStatusChip(text: AppBranding.Coaches.Page.paused)`
  (`DetailTitle` and `DetailStatusChip` are [Components](../../../Core/UI/Components/EGM.md)'). Made from an
  intro it draws the name and the sports alone: no headline and no paused chip, which only the coach's own
  record says. The headline's line is kept free under the name meanwhile: while there is no headline the
  title stands in a `ZStack(alignment: .top)` over a hidden `DetailTitle` with a one-line caption, which
  fixes the height and is neither drawn nor read aloud; the caption is `AppBranding.lineHolder`, the one
  constant for text that only holds a line's height ([Config](../../../Config/EGM.md); a private constant of
  the view until the second review of 2026-12-10)
  [`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.title`].
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachStatsRow]`: `(coach: Coach)`, a `GlassCard` of three
  numbers with their captions (`Page.ratingStat`, `reviewsStat`, `sessionsStat`): the rating (one
  `DesignTokens.Symbols.star` in `Color.lilyStar` before `RatingStars.text(average)`, or `Find.new`),
  `coach.rating.count` and `coach.sessionCount`, the counts formatted in `AppLocale.locale`, in one of two forms
  (Invariants); container `coachStats`.
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection]`: `(offers: [CoachOffer])`, a
  `DetailSection` titled `Page.prices` around a `GlassCard` (`coachPrices`): one row per offer (`coachOffer(id)`:
  the name over `offer.lengthText`, with `offer.priceText` at the trailing edge or under them), a `Divider` after
  each, then the `Page.paidOnTheSpot` label.
  (The three place views that follow moved, 2026-12-13, to `CoachPlaceViews.swift`, where the section and the
  card take one more parameter, `area: String?`, between `coach` and `distance`, the card's first label is the
  venue's name or, for a coach without one, the private `CoachAgreedPlaceLabel(area:)`, and the map is drawn
  only for `coach.venue`; `Coach.place` and a non-optional `Coach.locationName` are gone. The round's entry at
  the end of this section; the paths below are the ones they had until then.)
  `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection]`: `(coach: Coach, distance: String? =
  nil)`, a `DetailSection` titled `AppBranding.Events.Create.whereSection`: a
  `GlassCard` with the place's name and, when `distance` is set, `Page.fromYou(distance)`, over
  `EventLocationMap(location: coach.place, symbolName:, identifier: coachMap)`
  ([Events Views](../../Events/Views/EGM.md)). Since 2026-12-11 (Phase 2) that card is a view of its own,
  `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceCard]`: `(coach: Coach, distance: String? =
  nil)`, a `GlassCard` of `.iconColumn` labels: `coach.locationName` with `DesignTokens.Symbols.location`,
  then, only for a coach with a meeting point, `MeetingPointLine(meetingPoint:)` under
  `coachPageMeetingPoint`, then, when `distance` is set, `Page.fromYou(distance)` with
  `DesignTokens.Symbols.distance` in `.secondary`.
  `[lily/Features/Coaches/Views/CoachPlaceViews.swift:MeetingPointLine]` (2026-12-11, Phase 2):
  `(meetingPoint: String)`, a `Label` of the words with `DesignTokens.Symbols.meetingPoint`
  (`"signpost.right"`), one combined element labelled `AppBranding.Coaches.MeetingPoint.spoken(_:)`
  [`lily/Config/AccessibilityIdentifiers+CoachContact.swift:coachPageMeetingPoint`].
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection]`: `(rating: CoachRating, reviews:
  [CoachReview], hasLoaded: Bool, seeAll: CoachReviewsDestination?)` and, since 2026-12-07 (slice Y5), two
  parameters with defaults: `onWrite: (() -> Void)?` (`nil`) and `reportAction: (CoachReview) -> (() -> Void)?`
  (answers `nil` for every review); since slice Y6a a third, `onRetry: (() -> Void)?` (`nil`), which stands
  between `hasLoaded` and `seeAll` in the memberwise initialiser; a `DetailSection` titled `Page.reviews`
  under `coachReviews`. Since slice Y5 its first row, only with `onWrite`, is "Write a review": a `Button`
  labelled `AppBranding.Coaches.Review.write` with `DesignTokens.Symbols.writeReview`, a `lilyGlassButton` in ink
  under `coachWriteReview`. Since slice Y6a, where the cards would stand and only with `onRetry`, "Try again": a
  `Button` titled `AppBranding.Groups.tryAgain`, a `lilyTextButton()` under `coachReviewsRetry` (Invariants).
  `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachRatingSummary]`: `(rating:
  CoachRating)`, a `GlassCard` with the average large (`DesignTokens.Typography.ratingAverageSize`, 48, bold) over
  `RatingStars` and `Page.reviewCount(count)`, and beside them the distribution, one bar per number of stars.
  `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard]`: `(review: CoachReview, onReport: (() ->
  Void)? = nil)` (`onReport` since slice Y5), a `GlassCard`
  with the author's small `AvatarCircle`, name and the day (`LilyTheme.DateStyles.date`), `RatingStars(rating:
  Double(review.stars), font: .footnote)`, the text when there is one and `review.shownTags` as `lilyChip()`s;
  stamped `coachReview(id)`. With `onReport` the card wears a `.contextMenu` of one `Button`
  (`AppBranding.Coaches.Review.report` with `DesignTokens.Symbols.report`, under `coachReviewReport`).
- `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView]`: `init(viewModel:
  CoachReviewsViewModel, dependencies: AppDependencies)` (`dependencies` since 2026-12-07, slice Y5) with `@State
  viewModel` and, since slice Y5, `@State reporting: ReportTarget?`; a `ContentScreen { ScrollView { LazyVStack }
  }` of
  `CoachRatingSummary(rating: viewModel.coach.rating)`, one `CoachReviewCard(review:onReport:)` per
  `viewModel.reviews`, in a `readableColumn()` (until 2026-12-10 a spinner row stood under the cards while
  `isLoadingMore`; the next page now joins the list with nothing standing in for it); titled `Page.reviews`
  inline, wearing
  `.hidesTabBarOnCompact()`, `.refreshable` and, since slice Y5, `.task(id: dependencies.coachChanges.version)`
  and a `.sheet(item: $reporting)` holding the same `ReportSheet` as the coach's page.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet]` (2026-12-07, slice Y5): `init(viewModel:
  CoachReviewViewModel, errorCenter: ErrorCenter)`; `@State viewModel`, `@State isLarge` (false), `@State
  questionHeight` (from `DesignTokens.Layout.reviewPromptHeight`, 296), since 2026-12-07 (slice Y6a)
  `@FocusState isTextFocused` and `@State position` (a `ScrollPosition` from the top edge),
  `@Environment(\.dismiss)` and
  `\.dynamicTypeSize`. A `ContentScreen { VStack(spacing: 0) { ScrollView; foot } }` (a lone `ScrollView` until
  slice Y6a): the private `foot`, the post over `notNow` in a `readableColumn()`, stands under the scroll view
  only while the private `pinsPost`, and the scroll view's one column (`readableColumn()`, padded by
  `DesignTokens.Layout.screenMargin` at its sides and its bottom and, since 2026-12-08 (slice Y7), by
  `DesignTokens.Layout.sheetGrabberRoom + sheetTopFadeHeight` at its top, where it was the margin and
  `DesignTokens.Spacing.xl`) holds `question` (`viewModel.title` in `LilyTheme.Fonts.sectionTitle`, a
  header, over `viewModel.sessionLine` in `.subheadline`, `.secondary`, both centred), `starRow` (one plain-style
  `Button` per star of `AppConfig.Coaches.starsRange`, under `coachReviewStar(star)`, labelled
  `AppBranding.Coaches.Review.stars(star)`), `form` only while `viewModel.isWriting`, and, while `!pinsPost`,
  `notNow` (a
  `lilyTextButton()` titled `Review.notNow` under `coachReviewNotNow`). `form` is `tags` (the caption
  `Review.tagsCaption` over a `FlowLayout` of one `ChoiceChip` per `ReviewTag.known`, under
  `coachReviewTag(tag)`), `text` (a `TextField` on the vertical axis bound to `$viewModel.text`, limited to
  `DesignTokens.Layout.reviewTextLines` lines, wearing `lilyMultilineField()`, under `coachReviewText`) and,
  while `!pinsPost`, the private
  `post` (`AsyncButton(Review.post, action: postAction)` as a `lilyProminentButton()` under `coachReviewPost`),
  which otherwise stands on the foot. The scroll view wears `.scrollBounceBehavior(.basedOnSize)`,
  `.scrollDismissesKeyboard(.immediately)`, `.scrollPosition($position)` and a `.mask`: since 2026-12-08 (slice
  Y7) a `VStack(spacing: 0)` of `SheetTopFade` (`lily/Core/UI/Effects/BottomEdgeFade.swift:SheetTopFade`,
  [Effects](../../../Core/UI/Effects/EGM.md)) over `BottomEdgeFade`
  (`lily/Core/UI/Effects/BottomEdgeFade.swift:BottomEdgeFade`) while `pinsPost` and over a plain `Rectangle`
  otherwise; until then `BottomEdgeFade` or the rectangle alone. The
  sheet is one container under `coachReviewSheet` and wears `.presentationDetents([restDetent, .large], selection:
  detent)`, `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isPosting)` and `.onChange(of:
  viewModel.isDone)`. It has no `NavigationStack`, no title bar and no toolbar.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView]` (2026-12-07, slice Y3):
  `init(viewModel: CoachScheduleViewModel, errorCenter: ErrorCenter)` (superseded 2026-12-16, the improvements
  round: `init(viewModel:)`, the page holds no `errorCenter`); `@State viewModel`, reading, since
  slice Y6a, `\.dismiss` and, until 2026-12-12 (Phase 3), `\.dynamicTypeSize`. A `ContentScreen` whose content
  stands in a
  `readableColumn()`, titled
  `AppBranding.Coaches.Schedule.title` inline, wearing `.hidesTabBarOnCompact()`, `.pinnedBottomBar {
  CoachScheduleBar(start: viewModel.selectedStart, end: viewModel.selectedEnd, format: format) {
  viewModel.beginRequest() } }`, `.task(id: viewModel.loadKey)`, since 2026-12-13 `.onDisappear {
  viewModel.endReads() }`, since slice Y6a `.onChange(of:
  viewModel.isClosed)` and `.sheet(item: $viewModel.request)` holding
  `CoachRequestSheet(viewModel:request:format:errorCenter:)` (superseded 2026-12-16, the improvements round: the
  page presents no sheet; `CoachesTab` presents `CoachRequestSheet(host:standing:errorCenter:)` through
  `requestSheet(of:)`, the entry of that date). Since 2026-12-12 (Phase 3) the content is
  `CoachStartsPicker(model: viewModel) { offerControl }` (the next entry), and the page keeps one private view
  of its own, `offerControl`: `CoachOfferControl(offers:
  viewModel.coach.offers, selected: offer) { viewModel.chooseOffer(id: $0) }`, only with an offer
  [`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.offerControl`]. Until then the page
  held the layout itself, as the privates `layout`, `scrolling`, `head` (the offer control over the week's
  header), `dayHeader`, `headGrid`, `previousWeek`, `nextWeek`, `week`, `weekContent`, `starts(of:)`,
  `slot(_:day:row:)` and `spoken(_:)` (all removed 2026-12-12: `CoachStartsPicker` holds them under the same
  names, reading its model where they read the view model).
  `format` is `SessionTimeFormat(calendar: viewModel.calendar)`, the one wording
  the page, its bar and its sheet share; the picker makes the same format from its model's calendar.
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker]` (2026-12-12, Phase 3): generic
  over `Top: View`, `(model: any CoachStartsPicking, top: () -> Top)`, the closure a `@ViewBuilder`, reading
  `\.dynamicTypeSize`: a week of a coach's starts to pick one from, drawn by the schedule behind "Book a
  session" over a `CoachScheduleViewModel` and by `NewTimeView` over a `NewTimeViewModel`
  (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking`,
  [`../Interfaces/EGM.md`](../Interfaces/EGM.md)). It takes no title, no bar and no task: the page that draws
  it wears those. The private `head` is `top()` over `CoachWeekHeader(title: format.week(model.week),
  onPrevious: previousWeek, onNext: nextWeek)`; `dayHeader` is `CoachWeekDayHeader(grid: headGrid, format:)`;
  `week` is the private `weekContent`, which switches on `model.state`, under `.arrivalFade(on:
  model.state.phase)`; the scroll view (the private `scrolling`) wears `.refreshable { await model.reload()
  }`. (Since 2026-12-13 the privates that read a week take the week: `page(of: WeekSpan)`, `dayHeader(of:)`,
  `headGrid(of:)`, `starts(of: WeekSpan)` over `content(of:)`, each reading `model.state(of: week)`, and the
  grid's cells are `cells(of: WeekGrid)`; `week`, `weekContent`, `starts(of: WeekGrid)` and the reads of
  `model.state` and `model.showsOwnZone` are gone, and outside the accessibility type sizes the weeks are the
  pages of a `CoachWeekPager`; the round's entry at the end of this section.) `format` is
  `SessionTimeFormat(calendar: model.calendar)`. The identifiers are the booking page's, on
  either page: `coachWeekGrid` on the grid, `coachSlot(day:time:isFree:)` on a free and on a taken start,
  and the week header's own (`coachWeekTitle`, `coachWeekPrevious`, `coachWeekNext`)
  [`lily/Config/AccessibilityIdentifiers+Coaches.swift:coachWeekGrid`].
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekHeader]` (2026-12-07): `(title: String,
  onPrevious: (() -> Void)?, onNext: (() -> Void)?)`, the title (`LilyTheme.Fonts.cardTitle`, a header, under
  `coachWeekTitle`) between two round glass arrows: `DesignTokens.Symbols.chevronBack` labelled
  `Schedule.previousWeek` under `coachWeekPrevious`, and `Symbols.chevron` labelled `Schedule.nextWeek` under
  `coachWeekNext`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell]`: `(look: Look, label: String = "")`,
  where `Look` is `closed | free | taken | chosen`, since slice Y4 `booked(CoachSlotRun) |
  requested(CoachSlotRun)` and, since 2026-12-12 (Phase 3), `proposed`, a half hour held by a new time that is
  not answered yet (`Hashable`); it fills the frame it is given.
  `[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader]` (in a file of its own since slice
  Y4): `(grid: WeekGrid, format: SessionTimeFormat, isMarked: (Int) -> Bool = { _ in false }, onReset: ((Int) ->
  Void)? = nil)`, one column per day of `grid.days`, the weekday (`format.weekday`) over the day of the
  month (`format.dayOfMonth`), after a clear spacer as wide as the grid's column of row times; each column is
  stamped `coachDay(index)`. `isMarked` and `onReset` (slice Y4) are the coach's own grid's: whether the column's
  day carries the mark of a changed day, and what resets it.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView]`: generic over `Cell: View`, `(grid:
  WeekGrid, format: SessionTimeFormat, editorRange: ClosedRange<ClockTime>? = nil, onExpand:
  ((ClosedRange<ClockTime>) -> Void)? = nil, cell: (_ cell: WeekGrid.Cell, _ day: Int, _ row: ClockTime) ->
  Cell)`, the closure a `@ViewBuilder` (`editorRange` and `onExpand` since 2026-12-07, slice Y6a; the booking page
  passes neither); one line per `WeekGrid.Line` of `grid.lines(within: editorRange)`: for `.row` an `HStack` of
  the row's time and the seven days' cells, each handed to `cell` and framed by the view, for `.gap` a
  `CoachGridGap` (until slice Y6a one `HStack` per time of day in `grid.rows`).
  `[lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap]` (2026-12-07, slice Y6a): `(range:
  ClosedRange<ClockTime>, format: SessionTimeFormat, stepMinutes: Int, axisWidth: CGFloat, onExpand: (() ->
  Void)?)`, the mark of the hours the grid leaves out between two rows: a `DesignTokens.Symbols.gridGap` glyph
  in the axis' width, then a dashed line on either side of the hours as text; with `onExpand` a plain-style
  `Button` labelled `AppBranding.Coaches.Hours.showHours(hours)` under `coachHoursGap(range.lowerBound)`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekDaysView]`: `(grid:format:cell:)`, the grid's
  three parameters without the editor's two; the week
  day by day, each day that holds a cell under its date (`format.day`), its cells in a `FlowLayout`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachGridLegend]`: `(items: [Item])` with the nested
  `Item: Hashable { look: CoachSlotCell.Look; title: String }`, a centred `FlowLayout` of a small `CoachSlotCell`
  in each look beside its title.
- `[lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun]` (2026-12-07, slice Y4): a `nonisolated enum`,
  `Hashable, Sendable`, `first(span: Int) | rest`: where a half hour stands in the booking it belongs to on the
  coach's own grid. `init(start: Date, from first: Date, to end: Date, step: Int =
  AppConfig.Coaches.slotStepMinutes)`; `blockHeight(cellHeight: CGFloat) -> CGFloat`. Same file: `CoachSlotBlock`,
  generic over `Ground: View`, `(run: CoachSlotRun, label: String, labelColor: Color, ground: (RoundedRectangle)
  -> Ground)`, the closure a `@ViewBuilder`: a booking's block as its first cell draws it
  [`lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotBlock`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar]` (2026-12-07): `(start: Date?, end:
  Date?, format: SessionTimeFormat, onContinue: () -> Void)`, reading `\.dynamicTypeSize`. The chosen session
  (`format.day(start)` in `LilyTheme.Fonts.itemTitle` over `format.hours(from:to:)` in the caption font, one
  combined element under `coachScheduleSelection`) beside "Continue" (`AppBranding.Coaches.Schedule.proceed`, a
  `lilyProminentButton()` under `coachScheduleContinue`), in a `DetailActionBar`
  ([Components](../../../Core/UI/Components/EGM.md)) with the session in the icons' slot and the button as the
  primary, over the private `foot` as its background (until 2026-12-13: `foot`, the private `bar` it stood
  behind and the token `DesignTokens.Layout.slotBarFade` are gone, `body` is a `@ViewBuilder` that draws the
  bar bare, and the rows end in `BottomEdgeFade` above it, a mask of `CoachStartsPicker`'s; since 2026-12-14
  that mask is the picker's only at the accessibility type sizes, and a page's rows fade through
  `ScrollEdgeFades`, `CoachStartsPage.swift`). Since 2026-12-12
  (Phase 3) three more parameters stand
  before `onContinue`, each a `var` with the booking page's value as its default: `title: String`
  (`AppBranding.Coaches.Schedule.proceed`), `selectionIdentifier: String` (`coachScheduleSelection`) and
  `buttonIdentifier: String` (`coachScheduleContinue`). The booking page passes none; `NewTimeView` passes
  `AppBranding.Coaches.NewTime.propose`, `newTimeSelection` and `newTimePropose`.
- `[lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView]` (2026-12-12, Phase 3): `init(viewModel:
  NewTimeViewModel)`; `@State viewModel`. The page where another start is picked for a session, pushed over
  the session's own page for a `NewTimeDestination` (`coachDestinations`, below). A `ContentScreen` around
  `CoachStartsPicker(model: viewModel) { session }` in a `readableColumn()`, titled
  `AppBranding.Coaches.NewTime.title` ("New time") inline, wearing `.hidesTabBarOnCompact()`,
  `.pinnedBottomBar { CoachScheduleBar(start: viewModel.selectedStart, end: viewModel.selectedEnd, format:
  format, title: NewTime.propose, selectionIdentifier: newTimeSelection, buttonIdentifier: newTimePropose) {
  Task { await viewModel.propose() } } }` and `.task(id: viewModel.loadKey) { await viewModel.load() }` (since
  2026-12-13 also `.onDisappear { viewModel.endReads() }`). The
  private `session`, the picker's top, is two lines, one combined element under `newTimeCurrent`:
  `AppBranding.Coaches.Notice.session(offer: booking.offer.name, with: booking.counterpart(for:
  viewModel.role).name)` in `LilyTheme.Fonts.itemTitle` over `NewTime.current(format.session(from:
  booking.startsAt, to: booking.endsAt))` in `.subheadline`, `.secondary`. `format` is
  `SessionTimeFormat(calendar: viewModel.calendar)`. The page presents nothing: no sheet, no alert, and it
  mounts no popup of its own [`lily/Config/AccessibilityIdentifiers+NewTime.swift:newTimeCurrent`].
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl]` (2026-12-07): `(offers: [CoachOffer],
  selected: CoachOffer, onChoose: (String) -> Void)`. With more than one offer a `Menu`: its label a `GlassCard`
  with the selected offer's name over its terms (the private `terms`) and a `DesignTokens.Symbols.chevronDown`
  glyph, its entries one `Toggle` per offer (the name over its `termsText`, under `coachScheduleOffer(id)`). With
  one offer the same `terms` as plain lines. Either form is one combined element under `coachScheduleOffer`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-07): `(viewModel:
  CoachScheduleViewModel, request: BookingRequest, format: SessionTimeFormat, errorCenter: ErrorCenter)` with
  `@Bindable viewModel`, `@Environment(\.dismiss)`, `\.dynamicTypeSize` and, since 2026-12-08 (slice Y6b),
  `\.layoutMode`. Its own `NavigationStack` around a
  `ContentScreen { ScrollView }` in a `readableColumn()`, titled `AppBranding.Coaches.Request.title` inline,
  tinted `Color.lilyAccent`, with Cancel (`AppBranding.Forms.cancel`, a `lilyToolbarTextButton()` at
  `.cancellationAction`). Three blocks: `summary` (a `GlassCard` of `Label`s in the `.iconColumn` style under
  `coachRequestSummary`), `note` (a `TextField` on the vertical axis bound to `$viewModel.note`, limited to
  `DesignTokens.Layout.requestNoteLines` lines, wearing `lilyMultilineField()`, under `coachRequestNote`) and
  `submit`
  (`AsyncButton(Request.submit, action: submitAction)` as a `lilyProminentButton()` under `coachRequestSubmit`,
  over the line `Request.approval(coach.shownName)`). The sheet wears `.presentationDetents` (since
  2026-12-13 `.presentationDetents(detents, selection: detent)`, over `@State height: RequestSheetHeight`,
  `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight`; the round's entry at the end of
  this section) and
  `.lilyFormSheet(errorCenter:lockedWhile:)`, locked while `viewModel.isRequesting` and, since 2026-12-11
  (Phase 2), while `viewModel.isSayingHello` too (superseded 2026-12-16, the improvements round: while
  `host.isHeld`). Since 2026-12-11 (Phase 2)
  the three blocks are the private `form` (the `ScrollView`), and what the `ContentScreen` holds is the
  private `page` wearing `.arrivalFade(on: isSent)`: `RequestSentPage(model: sent, format: format) {
  viewModel.finishRequest() }` while `viewModel.sent` is set (`isSent`), else `form` (superseded 2026-12-16, the
  improvements round: the page's close is `host.finish()` and `isSent` reads `host.sent`). While `isSent` the
  title is empty and the toolbar holds no Cancel; the detents are the private `detents`
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.page`,
  `lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.detents`].
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage]` (2026-12-11, Phase 2): `(model:
  RequestSentModel, format: SessionTimeFormat, onDone: () -> Void)`, reading `\.dynamicTypeSize`; what a
  request's sheet turns into once the request went through. A `ScrollView` whose column, in the screen's
  margin and a `readableColumn()`, holds the private `header` (the `DesignTokens.Symbols.requestSent` glyph
  at `DesignTokens.Layout.requestSentGlyph` in `Color.lilyAccent` over `DetailTitle(title:
  AppBranding.Coaches.RequestSent.title, caption: AppBranding.Coaches.Request.approval(booking.
  shownCoachName))`), the private `summary` (a `GlassCard` under `requestSentSummary`: an `AvatarCircle` of
  the coach's initials at `DesignTokens.Layout.avatarMedium`, the coach's shown name in
  `LilyTheme.Fonts.itemTitle` over `SessionFacts(booking:moment: model.moment, format:showsPlace: true)`,
  then `SessionMark(booking:now: model.moment)`, one combined element under `requestSentStatus`) and, only
  while `model.offersHello`, `SayHelloSection(model:)`. A `.safeAreaInset(edge: .bottom)` holds the private
  `done`: `AppBranding.done`, a `lilyProminentButton()` under `requestSentDone`, which calls `onDone`. The
  page is one container under `requestSent`
  [`lily/Config/AccessibilityIdentifiers+RequestSent.swift:requestSent`]. (Since 2026-12-12, Phase 4, the
  scroll view, `header`, `done` and the container are the generic `RequestSentFrame`'s, declared in the same
  file; the page's body is `RequestSentFrame(caption:identifier: requestSent, onDone:) { summary; SayHelloSection
  }`: the Phase 4 entries at the end of this section.)
- `[lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection]` (2026-12-11, Phase 2): `(model:
  RequestSentModel)` with `@Bindable model`, reading `\.dynamicTypeSize`, with `@State tick: Int`. A
  `DetailSection` titled `AppBranding.Coaches.RequestSent.sayHello`, one container under `sayHello`, wearing
  `.task(id: model.cooldownUntil)`: the private `lines` (a `FlowLayout` of one `ChoiceChip` per
  `HelloLine.allCases`, [`../Models/EGM.md`](../Models/EGM.md), titled `line.text`, under
  `sayHelloLine(line)`: `"say-hello-line-first-session"`, `-what-to-bring`, `-where-to-meet`) over the
  private `field`: a `TextField` on the vertical axis bound to `$model.text`, limited to
  `DesignTokens.Layout.helloFieldLines` (1...3) lines, wearing `lilyMultilineField()`, under `sayHelloField`,
  beside the private `send` (an `AsyncButton` around `DesignTokens.Symbols.send`, a `lilyIconButton()`
  labelled `AppBranding.Chat.send` under `sayHelloSend`), with a `ValidationHint` and the pause's caption
  under them (Invariants) [`lily/Config/AccessibilityIdentifiers+RequestSent.swift:sayHelloLine`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-07): `init(dependencies:
  AppDependencies)`; `@State viewModel`, built by `dependencies.makeMySessionsViewModel()`. For a guest
  (`HomeContent(for: dependencies.sessionController.state)` is `.signInPrompt`) a `GuestSignInPrompt(symbolName:
  DesignTokens.Symbols.coaches, message: AppBranding.Coaches.Sessions.guestMessage, dependencies:)`
  ([Shell Views](../../Shell/Views/EGM.md)); otherwise `content`, which switches on `viewModel.state`. The
  agenda is up to four sections in this order, `Sessions.waiting` under `sessionsWaiting`, `Sessions.upcoming`
  under `sessionsUpcoming`, since 2026-12-07 (slice Y6a) `Sessions.calledOff` ("Called off") under
  `sessionsCalledOff`, and `Sessions.past` under `sessionsPast`, each a `SectionTitle` over one
  `SessionCard(booking:moment:onMessage:actions:)` per booking in a `readableColumn()` (`onMessage` since
  2026-12-11: the private `messageAction(for:)`; since 2026-12-13 the cards are the private `cards(_:)`,
  `SessionCard(booking:moment:onOpen: { viewModel.open(booking) }, onMessage:actions:)` under
  `.transition(.opacity)`, and the last two sections are no `SectionTitle` over cards but one
  `FoldedSessionsSection(section:agenda:viewModel:cards:)` (since 2026-12-14 with `reveal:`, since 2026-12-15
  with `card:` in the place of `cards:`) per `FoldedSessions.allCases`, folded to its
  heading until it is opened; the round's entry at the end of this section), and wears the shared `.alert(item:
  $viewModel.confirmation, title:actions:message:)` (`lily/Core/UI/Layout/Binding+IsPresent.swift`). Since
  2026-12-11 the agenda's first view (its second since 2026-12-12), only while `agenda.next` is not `nil`, is
  `NextSessionCard(booking:
  next, moment: viewModel.moment, onOpen: { viewModel.open(next) }, onMessage: nextMessageAction(for: next))`
  in the screen's margin and a `readableColumn()`. Since 2026-12-12 (Phase 3) the agenda's first view is
  `SessionsToAnswerSection(bookings: agenda.toAnswer, moment: viewModel.moment)`
  (`SessionProposalViews.swift`, below; `lily/Features/Coaches/Models/SessionsAgenda.swift:toAnswer`,
  [`../Models/EGM.md`](../Models/EGM.md)), and the mark of a card that is over is an `HStack` of its
  `SessionMark` and, only while `booking.notes` is not `nil`, `SessionNotesMark(bookingID: booking.id)`. The
  view
  has no scroll view of its own: scrolling and pull to refresh are the root's.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionCard]` (2026-12-07): generic over `Actions: View`,
  `(booking: Booking, moment: Date, onMessage: (() async -> Void)? = nil, actions: () -> Actions)` (`onMessage`
  since 2026-12-11; since 2026-12-13 `(booking:moment:onOpen: () -> Void, onMessage:actions:)`, and the card
  is a `SessionOpenCard`, which holds no `NavigationLink`: the round's entry at the end of this section),
  reading `\.dynamicTypeSize`; a `GlassCard` under
  `sessionRow(id)`: a `NavigationLink(value: SessionDestination(booking: booking, role: .booker))` (since
  2026-12-11; `CoachDestination(booking: booking)` from 2026-12-10 until then, the coach's id alone before)
  under `sessionOpen(id)`
  around the `header` (an `AvatarCircle` of the initials of `booking.shownCoachName`,
  `DesignTokens.Layout.avatarMedium`, with that name in `LilyTheme.Fonts.itemTitle` over, since 2026-12-08
  (slice Y7), `SessionFacts(booking:moment:format: SessionTimeFormat(), showsPlace: true)`; until then the card
  drew the time and `booking.locationName` itself, as two labels; since 2026-12-12, Phase 3, the link's label
  is `InitialsBeside(name: booking.shownCoachName) { lines }`, the private `header` and `avatar` are gone,
  removed 2026-12-12, and the facts are handed `proposalReader: .booker`), over `actions()`, which since
  2026-12-07 (slice Y6a) are handed `.environment(\.sessionActionsInset, actionsInset)` (since 2026-12-12,
  Phase 4, `typeSize.sessionActionsInset`, the same value as an extension of `DynamicTypeSize`; removed
  2026-12-14, when the inset left the tree and every card's last row came to start at its content edge) and,
  since 2026-12-11,
  share the card's last row with the Message circle: an `HStack` of the actions at the row's whole width and,
  only with `onMessage`, an `AsyncButton` around `DesignTokens.Symbols.chat`, a
  `lilyGlassIconButton(controlSize: .regular)` labelled `AppBranding.People.message` under `sessionMessage(id)`
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.message` (gone by 2026-12-15)] (the private `message(_:)` until
  2026-12-13; since then the circle is `CardChatButton(identifier: sessionMessage(id), open: onMessage)`,
  `lily/Features/Coaches/Views/SessionOpenCard.swift:CardChatButton`). Same file:
  `SessionFacts(booking: Booking, moment: Date, format: SessionTimeFormat, showsPlace: Bool)` (slice Y7; it was
  `CoachingSessionFacts` in `CoachingCards.swift`), what a booking is about on either side's card: `.iconColumn`
  labels in `.subheadline`, `.secondary`, leading-aligned: `booking.offerLine` (since 2026-12-13
  `booking.offerFact`; from 2026-12-12, Phase 4, until then `booking.offerLine(for:)`, which carried the
  pack's words too) under
  `DesignTokens.Symbols.coachOffers`, since 2026-12-13 and only for a session taken from a pack
  `booking.packLine(for:)` under `Symbols.playerPack`, worded for the side that reads it (the Phase 4 entries
  at the end of this section), `format.session(from:to:relativeTo: moment)` under `Symbols.time` and,
  only with `showsPlace`, `booking.locationName` under `Symbols.location` (since 2026-12-13
  `booking.placeLine(now: moment)`, `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.placeLine(now:)`,
  and no line where that is `nil`); since 2026-12-12 (Phase 3) a fifth
  parameter, `proposalReader: BookingRole?`, a `var` that is `nil` unless a caller sets it, and with it a last
  line, `SessionProposalLine(booking:role: proposalReader, moment:format:)`. `SessionCard` passes `.booker`,
  the two cards of the Coaching pane `.coach`; a session page's header and "Request sent" pass none
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionFacts`];
  `SessionActionRow(mark:action:)`, generic over `Mark: View` and `Action: View`, both closures
  `@ViewBuilder`s, reading `\.sessionActionsInset` (slice Y6a; since 2026-12-14 it reads `\.dynamicTypeSize`
  and no inset)
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow`]; `EnvironmentValues.sessionActionsInset`
  (slice Y6a), an `@Entry` of `CGFloat` that is 0 unless a card sets it: how far a card's last row stands in
  from the card's edge [`lily/Features/Coaches/Views/SessionCard.swift:sessionActionsInset`] (removed
  2026-12-14); and
  `SessionMark(text: String,
  isConfirmed: Bool = false)`, a `lilyChip()` [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark`],
  with, since 2026-12-11, an extension's `init(booking: Booking, now: Date)`, how a booking stands at `now` in
  one chip [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark.init(booking:now:)`]. Since 2026-12-13
  the mark is no chip: its one stored property is `standing: SessionStanding`
  (`lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding`, [`../Models/EGM.md`](../Models/EGM.md)),
  both inits above are an extension's over it (`init(text:isConfirmed:)` makes a `.confirmed` or an `.unnamed`
  standing, `init(booking:now:)` is `SessionStanding(booking:now:)`), and the body is the signal's glyph
  beside the words under `lilyOutlinedMark()` ([Components](../../../Core/UI/Components/EGM.md)); the round's
  entry at the end of this section.
- `[lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard]` (2026-12-11): `(booking: Booking,
  moment: Date, onOpen: () -> Void, onMessage: (() -> Void)?)`, reading `\.dynamicTypeSize` until 2026-12-12
  (Phase 3) and nothing of the environment since; the next confirmed
  session, on My sessions and on Home (`lily/Features/Shell/Views/HomeNextSession.swift:HomeNextSession`,
  [Shell Views](../../Shell/Views/EGM.md)). (Since 2026-12-13 the card is `SessionOpenCard(identifier:
  nextSession, openIdentifier: nextSessionOpen, spacing: DesignTokens.Spacing.md, standsApart: true, onOpen:)
  { summary } actions: { buttons }`: the rim is the open card's, the plain-style button is gone, the buttons
  are a `CardButtonsRow` of card buttons, and Directions is drawn only for a session with a venue; the
  round's entry at the end of this section.) A `GlassCard` under `nextSession` (`"next-session"`) with an
  overlaid `RoundedRectangle(cornerRadius: DesignTokens.Radius.card)` stroked in `Color.lilyAccent` at
  `DesignTokens.Opacity.nextSessionRim` and `DesignTokens.Layout.nextSessionRim`: a plain-style `Button(action:
  onOpen)` under `nextSessionOpen` around the private `summary` (the caption `AppBranding.Coaches.NextSession.
  caption` joined with `format.day(booking.startsAt, relativeTo: moment)`, an `AvatarCircle` of the initials of
  `booking.shownCoachName`, `AppBranding.Coaches.Notice.session(offer:with:)` in `LilyTheme.Fonts.itemTitle`
  over the hours and `booking.locationName` (since 2026-12-13 `booking.placeLine(now: moment)`, left out
  where it is `nil`), and `SessionMark(booking:now: moment)`; since 2026-12-12, Phase
  3, the initials and the lines are `InitialsBeside(name: booking.shownCoachName) { lines(format) }`, the
  private `avatar` removed, and the summary's last line, under the mark, is `SessionProposalLine(booking:role:
  .booker, moment:format:)`), over the private
  `buttons`: only with `onMessage`, a `Button` labelled `AppBranding.People.message` with
  `DesignTokens.Symbols.chat`, a fitted `lilyProminentButton` under `nextSessionMessage`, and a `Button(action:
  booking.place.openInMaps)` labelled `AppBranding.Coaches.SessionPage.directions` with
  `DesignTokens.Symbols.directions`, a fitted `lilyGlassButton` in ink under `nextSessionDirections`
  [`lily/Config/AccessibilityIdentifiers+Session.swift:nextSession`].
- `[lily/Features/Coaches/Views/InitialsBeside.swift:InitialsBeside]` (2026-12-12, Phase 3): generic over
  `Lines: View`, `(name: String, alignment: VerticalAlignment = .top, lines: () -> Lines)`, the closure a
  `@ViewBuilder`, reading `\.dynamicTypeSize`: `AvatarCircle(initials: name.initials, size:
  DesignTokens.Layout.avatarMedium)` beside `lines()` in an `HStack(alignment: alignment, spacing:
  DesignTokens.Spacing.md)`, or over them in a leading `VStack` at the accessibility type sizes. It carries no
  identifier and no accessibility of its own. Five views draw it: `SessionCard` and `NextSessionCard` (the
  coach's shown name), `CoachingPersonHeader` (the booker's shown name, `alignment: .center`),
  `ProposalToAnswerRow` (the counterpart's name) and `CoachingRecentRowView` (the booker's shown name).
- `[lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLine]` (2026-12-12, Phase 3):
  `(booking: Booking, role: BookingRole, moment: Date, format: SessionTimeFormat)`, the one line a session's
  card says while a new time stands for it: for a `ListedProposal(booking:role:now: moment)`
  (`lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal`, [`../Models/EGM.md`](../Models/EGM.md))
  it is `SessionProposalLabel(text: listed.cardLine(format))`, and without one nothing. Same file:
  `SessionProposalLabel(text: String)`, a `Label` in `.subheadline`, leading-aligned, whose title is the text
  in `Color.lilyInk` on as many lines as it needs and whose icon is `SessionProposalMark()`
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLabel`]; `SessionProposalMark()`,
  the glyph `DesignTokens.Symbols.newTime` (`"calendar.badge.clock"`) in `Color.lilyAccent`, hidden from
  accessibility [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalMark`];
  `ProposalToAnswerRow(booking: Booking, role: BookingRole, moment: Date, format: SessionTimeFormat)`, one new
  time to answer: for a `ListedProposal`, a plain-style `NavigationLink(value: SessionDestination(booking:
  booking, role: role))` wearing `.lilyHoverable()`, one combined element under `proposalToAnswer(booking.id)`
  (`"proposal-answer-<id>"`), around a `GlassCard` that holds `InitialsBeside(name: listed.counterpart.name)`
  with the private `lines` and a trailing `DesignTokens.Symbols.chevron`; the lines are `listed.title` in
  `LilyTheme.Fonts.itemTitle` over an `.iconColumn` `Label` in `.subheadline` whose icon is the mark and
  whose title is `listed.newTime(format)` in ink over `listed.sessionLine(format)` in `.secondary`
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:ProposalToAnswerRow`];
  `SessionsToAnswerSection(bookings: [Booking], moment: Date)`, My sessions' first section: only with
  bookings, a `SectionTitle` titled `AppBranding.Coaches.Dashboard.toAnswer` with `ToAnswerCount(count:
  bookings.count, identifier: sessionsToAnswerCount)` over one `ProposalToAnswerRow(booking:role: .booker,
  moment:format: SessionTimeFormat())` per booking at the screen's margin, in a `readableColumn()`, one
  container under `sessionsToAnswer` (`"sessions-to-answer"`)
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionsToAnswerSection`]; `ToAnswerCount(count:
  Int, identifier: String)`, the number beside a "To answer" heading: `count.formatted(.number.locale(
  AppLocale.locale))` in `LilyTheme.Fonts.itemTitle`, `.secondary`, under the identifier it is handed
  (`sessionsToAnswerCount` on My sessions, `coachingRequestsCount` on the Coaching pane)
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:ToAnswerCount`]; and `SessionNotesMark(bookingID:
  String)`, the mark a finished session's card carries once its coach wrote notes: a `Label` wearing
  `lilyChip()` and `.fixedSize()` (since 2026-12-13 an `HStack` of the glyph and the word under
  `lilyOutlinedMark()`, as the mark of how a session stands is drawn),
  `AppBranding.Coaches.Notes.cardMark` in `.secondary` beside
  `DesignTokens.Symbols.sessionNotes` (`"note.text"`) in `Color.lilyAccent`, one element (`children: .ignore`)
  labelled with that word under `sessionNotesMark(bookingID)` (`"session-card-notes-<id>"`)
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionNotesMark`,
  `lily/Config/AccessibilityIdentifiers+SessionProposals.swift:proposalToAnswer`].
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView]` (2026-12-07, slice Y4): `init(model:
  CoachWizardModel, errorCenter: ErrorCenter)`; `@State model`. A `WizardShell(path: $model.path, first:
  model.steps.first, isSubmitting: model.isSubmitting, isDirty: model.isDirty, isDone: model.isLeaving,
  errorCenter:)` (`lily/Features/Create/Views/WizardShell.swift:WizardShell`,
  [Create Views](../../Create/Views/EGM.md); `isDone: model.isDone` until 2026-12-11, when the model's
  `isDone` came to mean "the coach is stored" and `isLeaving` what closes the shell,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)) whose page closure is the private `page(for:onCancel:)`,
  wearing
  `.task { await model.prepare() }` and `.onChange(of: model.editor.draft) { model.noteDraftChanged() }`.
- `[lily/Features/Coaches/Views/CoachWizardPages.swift:CoachSportsPage]` (2026-12-07, slice Y4): the five step
  pages that ask something, of the flow's seven since 2026-12-11 (the flow's five until then),
  each `(wizard: CoachWizardModel, onCancel: () -> Void)` and each a `WizardStepScaffold(wizard:
  step:fadesIntoBar: true, onCancel:)` (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardStepScaffold`;
  all five pass `fadesIntoBar` since 2026-12-07, slice Y6a, before that the first alone) around its content
  with `WizardIssueHint(message: wizard.blockingMessage(on:))` last (on the about step, since 2026-12-08, slice
  Y7, only while the name has no issue; on the place step, since 2026-12-11 (Phase 2), the hint is the first
  of the draft's `placeIssues` and the meeting point's field stands after it; since 2026-12-13 it is the first
  of the draft's `areaIssues`, `CoachDraft.placeIssues` being gone, and the venue's fields stand after it:
  Invariants). `CoachSportsPage`:
  `InterestsPicker(offered:
  AppConfig.Interests.offered, isSelected:toggle:)` ([Interests Views](../../Interests/Views/EGM.md)).
  `CoachAboutPage`: `CoachAboutFields(draft:focus:)` over its own
  `@FocusState focusedField: CoachAboutFields.Field?`, which is also the scaffold's `scrollTarget`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage`]. `CoachOffersPage`:
  `CoachOffersList(offers:canAdd:route:)` whose rows push `CoachWizardStep.offer(id:)`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachOffersPage`]. `CoachPlacePage`:
  `CoachPlaceFields(editor:mapRow:)` whose map row is `WizardPlaceMapRow(mapStep: CoachWizardStep.map,
  identifier: coachPlaceMap, placeChosen:hasSpot:)` and, since 2026-12-11 (Phase 2), after the page's hint,
  `CoachMeetingPointField(draft: $editor.draft, focus: $isMeetingPointFocused)` over the page's own
  `@FocusState isMeetingPointFocused: Bool`; while that field has the focus the scaffold's `scrollTarget` is
  `CoachMeetingPointField.scrollID`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachPlacePage`]. (Since 2026-12-13 the map row is
  `GlassNavigationRow(value: CoachWizardStep.map, identifier: coachPlaceMap) { PlaceMapRowLabel(editor:
  editor) }`, the page draws no `WizardPlaceMapRow`, and after the hint stands `CoachVenueFields(draft:
  $editor.draft, focus: $focusedField)` over `@FocusState focusedField: CoachVenueFields.Field?`, which is
  also the scaffold's `scrollTarget`; `CoachMeetingPointField`, its `scrollID` and `isMeetingPointFocused` are
  gone.) `CoachHoursPage`:
  `CoachRulesList(rules:canAdd:route:)` whose rows push `CoachWizardStep.rule(index:)`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachHoursPage`].
- `[lily/Features/Coaches/Views/CoachWizardIntroPage.swift:CoachIntroPage]` (2026-12-11): `(wizard:
  CoachWizardModel, onCancel: () -> Void)`, the flow's first step, `CoachWizardStep.intro`: a
  `WizardStepScaffold(wizard:step:fadesIntoBar: true, onCancel:)` around one private `CoachIntroCard(statement:)`
  per `CoachIntroStatement.allCases` ([`../Models/EGM.md`](../Models/EGM.md)), the stack one container under
  `coachWizardIntro`; a card is a `GlassCard` with an `.iconColumn` `Label`: the statement's `symbolName` in
  `Color.lilyAccent` beside its `title` (`LilyTheme.Fonts.itemTitle`) over its `message` (`.subheadline`,
  `.secondary`), one combined element. The file is named for the flow, the type is `CoachIntroPage`. Since
  2026-12-20 the private `CoachIntroCard` is gone: the page draws the shared `StatementCard(symbol:
  statement.symbolName, title: statement.title, message: statement.message)`
  (`lily/Core/UI/Components/StatementCard.swift`, the same make, which the Premium offer draws too;
  [Components](../../../Core/UI/Components/EGM.md)).
- `[lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage]` (2026-12-11): `(wizard:
  CoachWizardModel, onCancel: () -> Void)`, the flow's last step, `CoachWizardStep.preview`: a
  `WizardStepScaffold(wizard:step:fadesIntoBar: true, onCancel:)` around, for `wizard.preview()`,
  `CoachCard(coach:)` (one combined element under `coachPreviewCard`), while the coach has offers,
  `CoachPricesSection(offers:)` and, since 2026-12-11 (Phase 2), the private `place(of:)` (a `DetailSection`
  titled `AppBranding.Events.Create.whereSection` around `CoachPlaceCard(coach:)`, one container under
  `coachPreviewPlace`; since 2026-12-13 the card says the venue, or for a draft without one the line that the
  place is agreed with the coach (since 2026-12-14 that it is to be agreed), and is handed no `area`); then the
  private `hours` (a `DetailSection` titled
  `AppBranding.Coaches.Become.previewHours` around a `GlassCard` under `coachPreviewHours`: one row per rule of
  `wizard.editor.draft.weeklyHours`, `SessionTimeFormat().weekdays(rule.days)` against `hours(from:to:)`, or
  the line `AppBranding.Coaches.Hours.none`) and the private `waysBack`, a `FlowLayout` of three `ChoiceChip`s:
  `Become.editProfile` under `coachPreviewEditProfile`, `Become.editOffers` under `coachPreviewEditOffers` and
  `Become.editHours` under `coachPreviewEditHours`. The file is named for the flow, the type is
  `CoachPreviewPage`.
- `[lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage]` (2026-12-11): `(wizard:
  CoachWizardModel)`, the page of `CoachWizardStep.done`, reading `\.openURL`, `\.scenePhase` and `\.motion`;
  the one file of the directory that also imports UIKit (for `UIApplication.openSettingsURLString`). A
  `ScrollView` in a `readableColumn()`, one container under `coachWizardDone`: the private `header` (the
  `DesignTokens.Symbols.coaches` glyph at `DesignTokens.Layout.coachDoneGlyph` in `Color.lilyAccent` over
  `DetailTitle(title: Become.doneTitle, caption: Become.doneMessage)`) and the private `rows`: since
  2026-12-11 (Phase 2) the private `sharePageRow` (only while `wizard.shareLink` is not `nil`, a
  `ShareLink(item:)`, since 2026-12-13 a `ShareButton(request: .coachPage(link, coachID: coachID))`
  ([Components](../../../Core/UI/Components/EGM.md)) and so only while `wizard.storedCoach` is set too, around
  a `GlassCard` holding `GlassNavigationRowLabel(title:
  AppBranding.Coaches.Share.title, subtitle: Share.subtitle, systemImage: DesignTokens.Symbols.share)` and a
  `DesignTokens.Symbols.chevron`, plain-styled, wearing `.lilyHoverable()`, under `coachDoneShare`; until
  then the empty `sharePageSlot`, removed 2026-12-11), a `GlassNavigationRow` with an action
  (`Become.blockDaysTitle` over `blockDaysSubtitle`,
  `DesignTokens.Symbols.game`, under `coachDoneBlockDays`) and, only while `wizard.offersNotifications`, another
  (`Become.notificationsTitle` over `notificationsSubtitle`, `DesignTokens.Symbols.notifications`, under
  `coachDoneNotifications`). A `.safeAreaInset(edge: .bottom)` holds the private `openButton`:
  `Become.openCoaching` ("Open my coaching"), a `lilyProminentButton()` under `coachDoneOpen`. The page wears
  `.navigationBarBackButtonHidden(true)`, `.containerBackground(Color.clear, for: .navigation)`, `.task` and
  `.onChange(of: scenePhase)`.
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachAboutFields]` (2026-12-07, slice Y4): `(draft:
  Binding<CoachDraft>, focus: FocusState<Field?>.Binding)` with the nested `Field: Hashable { name, headline,
  about }` (`name` since 2026-12-08, slice Y7). Since slice Y7 its first field is the name the coach is listed
  under: a `TextField` bound to `$draft.displayName` (`AppBranding.DisplayName.placeholder`, capitalised by
  word, `.textContentType(.name)`, autocorrection off, `.submitLabel(.done)`, `coachName`, `lilyField()`,
  `.id(Field.name)`) over one line: `WizardIssueHint(message: AppBranding.Coaches.Become.message(for:))` of the
  first of `draft.nameIssues`, or, for a name with no issue, `AppBranding.DisplayName.footer` in
  `LilyTheme.Fonts.caption`, `.secondary`
  [`lily/Config/AccessibilityIdentifiers+Coaches.swift:coachName`]. Then
  the headline `TextField` (`AppBranding.Coaches.Become.headlinePlaceholder`, `coachHeadline`, `lilyField()`,
  `.id(Field.headline)`) and the text about the coach, a `TextField` on the vertical axis
  (`Become.aboutPlaceholder`, `coachAbout`, limited to `DesignTokens.Layout.multilineFieldLines`,
  `lilyMultilineField()`, `.id(Field.about)`) over `OptionalMarker()`. Same file: `CoachPlaceFields`, generic
  over `MapRow: View`, `(editor: CoachProfileEditor, mapRow: () -> MapRow)` with `@Bindable editor` and `@State
  suggestions: [PlaceSuggestion]`: `PlaceNameField(name: $editor.draft.locationName, identifier: coachPlaceName,
  suggestions:query:search:)` as a `lilyField()`, the suggestions in one `GlassCard` of `PlaceSuggestionRows`,
  `PlaceDetailField(detail: $editor.draft.locationDetail, identifier: coachPlaceDetail)` over `OptionalMarker()`
  ([Events Views](../../Events/Views/EGM.md)), then `mapRow()`
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields`]. (Since 2026-12-13 the fields pick
  the coach's area: the field is `PlaceNameField(name: $editor.draft.area.locationName, placeholder:
  AppBranding.Coaches.Place.areaPlaceholder, identifier: coachPlaceName, suggestions:query: {
  editor.draft.area.placeSuggestionQuery }, search:)`, a tapped suggestion calls
  `editor.draft.pickArea(suggestion)`, the detail field, its marker and the identifier `coachPlaceDetail` are
  gone, `mapRow()` wears `.task(id: editor.areaToName) { await editor.nameArea() }`, and under it stands
  `WizardIssueHint` of the first of the draft's `venueSpotIssues`. The same file holds the extension
  `PlaceMapRowLabel.init(editor: CoachProfileEditor)`, the label of both pick-on-map rows, with `namesSpot:
  true` and `spotName: editor.areaName` (since 2026-12-14 also `isSetOnMap: editor.draft.area.spotPickedOnMap`;
  the field's `query` is `editor.areaSearchQuery` since, the field is focused through `focus:equals:`, and
  `CoachPlaceFields` has `edge: CoachFieldsEdge`: the entry of that date at the end of this section)
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:PlaceMapRowLabel.init(editor:)`], `CoachVenueFields`
  and `CoachFieldFootnote`: the round's entry at the end of this section.) Same file, from 2026-12-11
  (Phase 2) until 2026-12-13, when `CoachVenueFields` took its place: `CoachMeetingPointField`, `(draft:
  Binding<CoachDraft>, focus: FocusState<Bool>.Binding)` with
  `static let scrollID = AccessibilityIdentifiers.coachMeetingPoint`, what a page scrolls to while the field
  has the keyboard: a `CaptionedControl` titled `AppBranding.Coaches.MeetingPoint.title` ("Meeting point",
  [Components](../../../Core/UI/Components/EGM.md)) around a `TextField` bound to `$draft.meetingPoint`
  (`MeetingPoint.placeholder`, sentences capitalised, `.submitLabel(.done)`, labelled `MeetingPoint.title`,
  `coachMeetingPoint`, `lilyField()`), `OptionalMarker()` and one line (Invariants); the whole wears
  `.id(Self.scrollID)` [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachMeetingPointField` (gone by 2026-12-15),
  `lily/Config/AccessibilityIdentifiers+CoachContact.swift:coachMeetingPoint`].
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList]` (2026-12-07, slice Y4): generic over
  `Route: Hashable`, `(offers: [CoachOffer], canAdd: Bool, route: (String?) -> Route)`: one
  `GlassNavigationRow(value: route(offer.id), identifier: coachOfferRow(id))` per offer (its name over
  `offer.termsText`), then a `NavigationLink(value: route(nil))` labelled `AppBranding.Coaches.Offers.add` with
  `DesignTokens.Symbols.create`, a fitted `lilyGlassButton` in ink under `coachOfferAdd`. Same file:
  `CoachEditorGround`, generic over `Content: View`, `(standsInWizard: Bool, content: () -> Content)`
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachEditorGround`]; and `CoachOfferEditorPage`:
  `init(draft: CoachOfferDraft, typed: CoachOfferDraft? = nil, isNew: Bool, canDelete: Bool, standsInWizard:
  Bool, refusal: String? = nil, save: @escaping (CoachOffer) async -> Bool, delete: @escaping () async -> Bool)`
  with `@State draft` (which starts from `typed ?? draft`), `@State
  isBusy`, the private `opened` (the draft as the page opened with it, never `typed`), the private `onTyped:
  ((CoachOfferDraft) -> Void)?` (`typed` and `onTyped` since 2026-12-08, slice Y6b), `@FocusState isNameFocused`
  and `@Environment(\.dismiss)`. A `CoachEditorGround` around a `ScrollView`
  (`.scrollDismissesKeyboard(.interactively)`) in a `readableColumn()`: the name field
  (`Offers.namePlaceholder`, `coachOfferName`, `lilyField()`), the
  length card (a `GlassCard`: `Offers.length` with `CoachOffer.lengthText(minutes:)` of the slider's value
  beside it under
  `coachOfferLengthValue`, over a `Slider` bound to `draft.sliderMinutes` under `coachOfferLength`), the price
  card (a `GlassCard`: `Offers.price` beside `PriceAmountField` bound to `draft.priceText` and
  `draft.currencyCode` under `coachOfferPrice` and `coachOfferPriceCurrency`, over the line
  `AppBranding.Coaches.Page.paidOnTheSpot`), a `WizardIssueHint` and, for a stored offer, the private
  `deletion`: the delete (an `AsyncButton` labelled
  `Offers.delete` with `DesignTokens.Symbols.delete`, a `lilyTextButton()` under `coachOfferDelete`) or the line
  `Offers.lastOffer` in its place. Titled
  `Offers.newTitle` or `Offers.editTitle` inline; the toolbar's `.confirmationAction` is a `ToolbarSubmitButton`
  (`lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`, the app's toolbar text action; a
  `DraftSubmitButton` until 2026-12-07, slice Y6a)
  under `coachOfferSave` [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage`]. An
  extension in the same file gives the initialiser every caller uses, `init(editor: CoachProfileEditor,
  offerID: String?, standsInWizard: Bool, typed: CoachOfferDraft? = nil, onTyped: ((CoachOfferDraft) -> Void)? =
  nil)`, which makes the arguments above from the editor and sets `onTyped`.
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRulesList]` (2026-12-07, slice Y4): generic over
  `Route: Hashable`, `(rules: [WeeklyHours], canAdd: Bool, route: (Int?) -> Route)`: one `GlassNavigationRow(value:
  route(index), identifier: coachRuleRow(index))` per rule (`SessionTimeFormat().weekdays(rule.days)` over
  `hours(from: rule.from, to: rule.to)`), then a `NavigationLink(value: route(nil))` labelled
  `AppBranding.Coaches.Hours.add`, a fitted `lilyGlassButton` in ink under `coachRuleAdd`; the whole list is one
  container under `coachRules`. Same file: `CoachRuleEditorPage`: `init(draft: HoursRuleDraft, typed:
  HoursRuleDraft? = nil, isNew: Bool, standsInWizard: Bool, refusal: String? = nil, save: @escaping (WeeklyHours)
  async -> Bool, delete: @escaping () async -> Bool)` with `@State draft` (which starts from `typed ?? draft`),
  `@State isBusy`, the private `opened` (the draft as the page opened with it, never `typed`), the private
  `onTyped: ((HoursRuleDraft) -> Void)?` (`typed` and `onTyped` since 2026-12-08, slice Y6b) and
  `@Environment(\.dismiss)`. A `CoachEditorGround` around
  a `ScrollView` in a `readableColumn()`: a `DetailSection` titled `Hours.days` around a `FlowLayout` of
  `ChoiceChip`s (`coachRuleDay(day)` for each of `CoachWeekdays.ordered()`, titled
  `CoachWeekdays.shortName(day)`), a `GlassCard` of two `LabeledContent` rows (`Hours.from` under
  `coachRuleFrom`, `Hours.to` under `coachRuleTo`), each a menu-style `Picker` of times worded by
  `SessionTimeFormat().clock(_:)`, a `WizardIssueHint` and the delete (`Hours.delete`, a `lilyTextButton()` under
  `coachRuleDelete`). Titled `Hours.newTitle` or `Hours.editTitle` inline; the toolbar's `.confirmationAction` is
  a `ToolbarSubmitButton` (a `DraftSubmitButton` until slice Y6a) under `coachRuleSave`
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage`]. An extension in the same file
  gives the initialiser every caller uses, `init(editor: CoachProfileEditor, index: Int?, standsInWizard:
  Bool, typed: HoursRuleDraft? = nil, onTyped: ((HoursRuleDraft) -> Void)? = nil)`, which makes the arguments
  above from the editor and sets `onTyped`.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView]` (2026-12-07, slice Y4):
  `(viewModel: CoachingDashboardViewModel, dependencies: AppDependencies)`; since 2026-12-11 it reads
  `\.scenePhase` and is a `TimelineView(.everyMinute)` around the private `CoachingDashboardSections(viewModel:
  moment: timeline.date)`, wearing `.task(id: occasion)`, where the private `Occasion` is
  `dependencies.coachChanges.version` and whether the scene is active (until then the view was the sections
  itself, under `.task(id: dependencies.coachChanges.version)`). The sections (`@Bindable viewModel`, reading
  `\.motion`, 2026-12-10) are a `VStack`
  over `viewModel.agenda(at: moment)` (`CoachingAgenda`; the view model's own `agenda` until 2026-12-11) and one
  `SessionTimeFormat(calendar: viewModel.calendar)`, in this order since 2026-12-11: only while
  `viewModel.isOnAnotherClock(at: moment)`, the zone note (`CoachingQuietLine` of
  `AppBranding.Coaches.Dashboard.zoneNote(format.zoneName)` under `coachingZoneNote`); the requests (a
  `SectionTitle` titled `Dashboard.toAnswer` over the pane's state or one
  `CoachingRequestCard` per request, one container under `coachingRequests`; since 2026-12-12, Phase 3, the
  private `toAnswer(_:_:)`, which takes the agenda (`requests(_:_:)` over the requests alone until then): its
  heading carries `ToAnswerCount(count: agenda.toAnswerCount, identifier: coachingRequestsCount)` while that
  count is at least 1, and its cards, the private `answerCards(_:_:)` (`requestCards(_:_:)` until then), are
  one `CoachingRequestCard` per booking of `agenda.requests` and then one `ProposalToAnswerRow(booking:role:
  .coach, moment:format:)` per booking of `agenda.proposals`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:toAnswerCount`); `CoachingTodaySection(rows:
  agenda.today, format:hasLoaded:)`; since 2026-12-11 (Phase 2) `CoachingToolChips { CoachShareChip(coach:)
  }`, the chip only while `viewModel.ownCoach` is not `nil` (`CoachingToolChips()` until then);
  `CoachingWeekCard(line: CoachingWeekLine(agenda:
  rating: viewModel.rating), hasLoaded:isPaused:)`; the confirmed sessions of the rest of this
  week (`Dashboard.thisWeek`, `coachingThisWeek`) and of the weeks after (`Dashboard.later`,
  `coachingLater`), each a `SectionTitle` over one `CoachingSessionCard` per booking; and, since 2026-12-12
  (Phase 3), last, `CoachingRecentSection(rows: agenda.recent, moment:format:)`. Until 2026-12-11 the
  sessions followed the requests and the pane ended on the stats line (`coachingStats`) and the three link
  rows, `GlassNavigationRow`s whose values were `CoachingDestination.schedule`
  (`coachingSchedule`), `.offers` (`coachingOffers`) and `.profile` (`coachingProfile`), both removed
  2026-12-11: the four identifiers are the week card's and the chips' now. Each block is a
  `readableColumn()` of its own. The sections wear the shared `.alert(item:title:
  actions:message:)` (`lily/Core/UI/Layout/Binding+IsPresent.swift`), over `viewModel.declining` on the
  requests and over `viewModel.cancelling` once, on the pane's stack. It registers no destination: the shared
  `chatDestination(item: $viewModel.openedConversation, dependencies:)` it wore until 2026-12-07 (slice Y6a) is
  gone with `openedConversation`, and the conversation a card's chat circle opens is pushed on the Coaches
  stack's path by the view model's `onConversation`. The view has no scroll view
  of its own: scrolling and pull to refresh are the root's, which also owns the view model. Since 2026-12-11
  (Phase 2) the view (not the sections) wears `.sheet(item: $viewModel.inviting)` holding
  `ApproveInviteSheet(viewModel: dependencies.makeApproveInviteViewModel(for: booking) { message in await
  viewModel.approve(booking, message: message) }, errorCenter: dependencies.errorCenter)`
  (`lily/App/AppDependencies+ApproveInvite.swift:makeApproveInviteViewModel`); the pane's other sheet, the
  share of the coach's page, is the share chip's own.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard]` (2026-12-07, slice Y4): `(booking:
  Booking, moment: Date, format: SessionTimeFormat, viewModel: CoachingDashboardViewModel)` (`format`, the
  pane's, since 2026-12-11; the card made a `SessionTimeFormat()` of its own until then), a `GlassCard` under
  `coachingRequest(id)` (since 2026-12-13 a `SessionOpenCard(identifier: coachingRequest(id), openIdentifier:
  coachingOpen(id), onOpen: open)`, the private `open()` calling `viewModel.open(booking)`: its lines are the
  header, the facts, the note and the age, with no link among them, its `actions` a `CardButtonsRow` of
  Approve as `lilyCardButton(.primary)` and Decline as `lilyCardButton()`, its `chat` the
  `CoachingChatButton`; the same holds for `CoachingSessionCard`, whose `actions` are the `SessionActionRow`
  of `SessionMark(booking:now: moment)` and the cancel as `lilyCardButton()`. `CoachingSessionLink` is gone.
  The round's entry at the end of this section):
  `CoachingPersonHeader(booking:caption: booking.clientLine(format:))`, then, since 2026-12-11 inside one
  `CoachingSessionLink(booking:)`, `SessionFacts(booking:moment:
  format:showsPlace: true)`, the note and how long ago the request was made, and the private `actions`: Approve
  (an
  `AsyncButton` titled `Dashboard.approve`, a fitted `lilyProminentButton` under `coachingApprove(id)`), Decline
  (a `Button` titled `Dashboard.decline`, a fitted `lilyGlassButton` in ink under `coachingDecline(id)`) and the
  chat, `CoachingChatButton(booking:viewModel:)` (a private `chat` of the card until 2026-12-11).
  Same file: `CoachingSessionCard(booking:
  moment:format:viewModel:)` (`format` since 2026-12-11), a `GlassCard` under `coachingSession(id)`: the header
  without a caption, the facts in a `CoachingSessionLink`, with the place since 2026-12-11 (`showsPlace: true`;
  without it until then), and a `SessionActionRow` of `SessionMark(text: booking.status.displayName,
  isConfirmed:
  true)` and, in one `HStack` since 2026-12-11, the cancel and `CoachingChatButton`
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionCard`];
  `CoachingSessionLink(booking: Booking, label: () -> Label)` (2026-12-11), generic over `Label: View`, the
  closure a `@ViewBuilder`: a plain-style `NavigationLink(value: SessionDestination(booking: booking, role:
  .coach))` around the label at the card's whole width, one combined element under `coachingOpen(id)`
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionLink` (gone by 2026-12-15)];
  `CoachingChatButton(booking: Booking, viewModel: CoachingDashboardViewModel)` (2026-12-11): only while
  `viewModel.offersChat(for: booking)`, an `AsyncButton` around `DesignTokens.Symbols.chat`, a
  `lilyGlassIconButton(controlSize: .regular)` labelled `AppBranding.People.message` under `coachingChat(id)`
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingChatButton`] (since the corrections round of
  2026-12-13 the circle it draws while `isOffered` is `CardChatButton(identifier:open:)`,
  `lily/Features/Coaches/Views/SessionOpenCard.swift:CardChatButton`; since 2026-12-13 the stored
  properties are `isOffered: Bool`, `identifier: String` and `open: () async -> Void`, and that call is one
  of two `init`s in an extension; the other is `CoachingChatButton(packRequest: CoachingPackRow, viewModel:
  CoachingDashboardViewModel)`, the conversation with the person who asked for a pack, offered while
  `viewModel.offersChat(with: row.client)`, under `coachingPackChat(row.id)`, opening through
  `viewModel.openChat(with: row.client)`
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingChatButton.init(packRequest:viewModel:)`,
  `lily/Config/AccessibilityIdentifiers+CoachPacks.swift:AccessibilityIdentifiers.coachingPackChat(_:)`]);
  `CoachingPersonHeader(booking: Booking, caption: String?)` (since 2026-12-12, Phase 4, an extension's `init`
  over `CoachingPersonHeader(person:caption:identifier:)`, which a pack's cards use too: the Phase 4 entries
  at the end of this section), reading `\.dynamicTypeSize` until 2026-12-12
  (Phase 3): a
  `NavigationLink(value: UserProfileDestination(userId: booking.bookerId, displayName:
  booking.shownBookerName))` under `coachingPerson(id)` around an `AvatarCircle` of that name's initials
  (`DesignTokens.Layout.avatarMedium`), the name (`LilyTheme.Fonts.itemTitle`) and the caption; since
  2026-12-12 (Phase 3) the link's label is `InitialsBeside(name: booking.shownBookerName, alignment: .center)
  { lines }`, and the private `layout` and `avatar` are gone (removed 2026-12-12)
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader`]. (Since the corrections round of
  2026-12-13 the header is `CoachingPersonHeader(person: SessionCounterpart, caption: String?)` and nothing
  else: no `identifier`, no `init(booking:caption:)`, no `NavigationLink`, the identifier `coachingPerson(_:)`
  removed from `AccessibilityIdentifiers`; it is `InitialsBeside(name: person.name, alignment: .center)` over
  the name and the caption at the card's whole width, and leads nowhere by itself. The session cards hand it
  `booking.counterpart(for: .coach)`; a pack's cards wrap it in the private `CoachingPackPerson`, the one link
  to a person's profile left on the pane.) The facts of both cards are the
  shared `SessionFacts` of `SessionCard.swift` (above), since 2026-12-12 (Phase 3) with `proposalReader:
  .coach`, so either card says when a new time stands for its booking; until 2026-12-08 (slice Y7) this file
  held them as
  `CoachingSessionFacts`, with the same four parameters and the same labels.
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet]` (2026-12-11, Phase 2):
  `init(viewModel: ApproveInviteViewModel, errorCenter: ErrorCenter)`; `@State viewModel`, reading `\.dismiss`
  and `\.motion`; the sheet a coach approves a request on. Its own `NavigationStack` around a `ContentScreen {
  ScrollView }` whose column stands in the screen's margin and a `readableColumn()`, titled
  `AppBranding.Coaches.ApproveInvite.title` ("Approve and invite") inline, tinted `Color.lilyAccent`, with
  Cancel (`AppBranding.Forms.cancel`, a `lilyToolbarTextButton()` at `.cancellationAction`). Four blocks: the
  private `summary` (a `GlassCard` of three `.iconColumn` labels, four for a session taken from a pack, under
  `approveInviteSummary`: `booking.shownBookerName` with `DesignTokens.Symbols.profile`, `booking.offerLine`
  (since 2026-12-12, Phase 4, `viewModel.offerLine`) with `Symbols.coachOffers`, since 2026-12-13 and only
  while `viewModel.packLine` is not `nil` that line with `Symbols.playerPack`, which names the pack of a
  session taken from one where the price would stand (until then the offer's line ended on those words),
  `viewModel.format.session(from: booking.startsAt, to: booking.endsAt)` with
  `Symbols.time`); the private `invitation` (the field's name, `ApproveInvite.fieldTitle(booking.
  bookerFirstName)`, as text over a `TextField` on the vertical axis bound to `$viewModel.invitation.text`,
  limited to `DesignTokens.Layout.approveInviteLines` (4...10) lines, wearing `lilyMultilineField()`, under
  `approveInviteText`, then a `ValidationHint` while the text is too long and the line
  `ApproveInvite.confirmationNote`); only while `viewModel.invitation.offersSavingUsual`, the private
  `saveUsual` (a `GlassCard` with a `Toggle` bound to `$viewModel.savesUsualText` under
  `approveInviteSaveUsual`); and the private `approvals`: `AsyncButton(ApproveInvite.send, action:
  sendAction)`, a `lilyProminentButton()` under `approveInviteSend`, over
  `AsyncButton(ApproveInvite.withoutMessage)`, a `lilyTextButton()` under `approveInviteWithoutMessage`. The
  sheet wears `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isApproving)`
  (`lily/Core/UI/Layout/FormSheet.swift:lilyFormSheet`)
  [`lily/Config/AccessibilityIdentifiers+ApproveInvite.swift:approveInviteSummary`].
- `[lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodaySection]` (2026-12-11): `(rows:
  [CoachingTodayRow], format: SessionTimeFormat, hasLoaded: Bool)`, "Today" on the Coaching pane: a
  `SectionTitle` titled `AppBranding.Coaches.Dashboard.today` over the private `content`, in a
  `readableColumn()`, one container under `coachingToday`. Same file: `CoachingTodayLine(rows:format:)`, reading
  a `@ScaledMetric` `markColumn` (`DesignTokens.Layout.todayMarkColumn`, relative to `.caption2`): one
  plain-style `NavigationLink(value: SessionDestination(booking: row.booking, role: .coach))` per row, wearing
  `.lilyHoverable()`, under `coachingTodayRow(id)`, over a rule in faint ink down the marks' column; since
  2026-12-12 (Phase 3) a row's words are a `VStack`, the start with the facts over, only while `row.proposal`
  is not `nil`, `SessionProposalLabel(text: proposal.cardLine(format))`, and a row with `row.hasNotes` ends,
  after a spacer, on the glyph `DesignTokens.Symbols.sessionNotes` in `.caption`, `.secondary`, hidden from
  accessibility (`lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow`)
  [`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodayLine`]; and `CoachingQuietLine(text:
  String, identifier: String)`, one line in `.subheadline`, `.secondary`, at the screen's margin, where a
  section of the pane has nothing to show
  [`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingQuietLine`].
- `[lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips]` (2026-12-11): generic over `Share:
  View`, `(share: () -> Share)`, the closure a `@ViewBuilder`, with `init()` where `Share == EmptyView`: a
  `FlowLayout` of three plain-style `NavigationLink`s, each around a `CoachingToolChipLabel` and wearing
  `.lilyHoverable()`: `Dashboard.hoursChip` with `DesignTokens.Symbols.game` to `CoachingDestination.schedule`
  under `coachingSchedule`, `Dashboard.offersChip` with `Symbols.coachOffers` to `.offers` under
  `coachingOffers` and `Dashboard.profileChip` with `Symbols.profile` to `.profile` under `coachingProfile`,
  then `share()`; in the screen's margin and a `readableColumn()` (since 2026-12-13 the layout is
  `FlowLayout(spacing: DesignTokens.Spacing.sm, rowSpacing: 0, centersRows: true)` (since 2026-12-14
  `rowSpacing: rowSpacing`, the gap of a card's stacked controls at the accessibility type sizes) in a frame of
  the pane's
  width with no alignment, so every line of chips stands centred; leading until then). Same file:
  `CoachingToolChipLabel(title: String, systemImage: String)`, a chip's face: a `Label` in the
  `.titleAndIcon` style (since 2026-12-14 `.lineHigh`, so the word sets the chip's height), in ink, as a
  `lilyChip(LilyTheme.glass.interactive())` wearing `tappableLabel()`
  [`lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChipLabel`].
- `[lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip]` (2026-12-11, Phase 2): `(coach: Coach)`,
  reading `\.coachSharing`, with `@State presented: CoachShareViewModel?`; the Coaching pane's last tool
  chip. Only for a coach who is not deleted and whose `CoachShareLink(coachID: coach.id).url` is not `nil`
  ([`../Models/EGM.md`](../Models/EGM.md)): a `CoachingToolChipLabel(title: AppBranding.Coaches.Share.action,
  systemImage: DesignTokens.Symbols.share)`, plain-styled, wearing `.lilyHoverable()`, under `coachingShare`,
  as a `Button` where the environment holds a `CoachSharing` and as a `ShareLink(item:)` of the link where it
  holds none (since 2026-12-13 as `ShareButton(request: .coachPage(link, coachID: coach.id))`,
  [Components](../../../Core/UI/Components/EGM.md), there); it wears `.sheet(item: $presented)` holding
  `CoachShareSheet(viewModel:)`
  [`lily/Config/AccessibilityIdentifiers+CoachContact.swift:coachingShare`].
- `[lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet]` (2026-12-11, Phase 2): `(viewModel:
  CoachShareViewModel)`, reading `\.dismiss`; a coach's own page to pass on. Its own `NavigationStack` around
  a `ContentScreen { ScrollView }` whose column is padded by `DesignTokens.Layout.detailMargin` in a
  `readableColumn()`, titled `AppBranding.Coaches.Share.title` ("Share your coach page") inline, tinted
  `Color.lilyAccent`, with Done (`AppBranding.done`, a `lilyToolbarTextButton()` at `.confirmationAction`
  under `coachShareDone`). Three blocks: `DetailTitle(title: viewModel.name, caption:
  viewModel.headline.nonBlankTrimmed)`; the private `code` (only while `viewModel.code` is not `nil`,
  `QRCodeView(image:label: Share.codeLabel)` under `coachShareCode` over the line `Share.scanHint`,
  `lily/Core/UI/Components/QRCodeView.swift:QRCodeView`); and `LinkShareCard(link: viewModel.link, labels:
  (since 2026-12-13 `LinkShareCard(request: viewModel.shareRequest, labels:`, the card's Share asking the
  app's share presenter for the system's sheet)
  LinkShareLabels(share: Share.action, copy: Share.copy, copied: Share.copied), identifiers:isCopied:
  viewModel.justCopied, onCopy: { await viewModel.copy() })`
  (`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`,
  [Components](../../../Core/UI/Components/EGM.md)), whose identifiers are the private static
  `linkIdentifiers`: `coachShareLink` for the link's text, `coachShareSend` for the system's share and
  `coachShareCopy` for Copy. The sheet wears `.lilyFormSheet()`
  [`lily/Config/AccessibilityIdentifiers+CoachContact.swift:coachShareCode`].
- `[lily/Features/Coaches/Views/CoachSharingEnvironment.swift:EnvironmentValues.coachSharing]` (2026-12-11,
  Phase 2): `@Entry var coachSharing: CoachSharing?`
  (`lily/Features/Coaches/Services/CoachSharing.swift:CoachSharing`, [`../Services/EGM.md`](../Services/EGM.md)),
  `nil` where nothing set it. Same file: `View.coachSharing(dependencies: AppDependencies) -> some View`,
  which applies the private `CoachSharingProvider` modifier: a `@State sharing: CoachSharing`, initialised
  from `dependencies.coachSharing` (`lily/App/AppDependencies+CoachShare.swift:coachSharing`) and written
  into the environment of its content
  [`lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing`].
- `[lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard]` (2026-12-11): `(line:
  CoachingWeekLine, hasLoaded: Bool, isPaused: Bool)`, the coach's week in one line: a `GlassCard` in the
  screen's margin and a `readableColumn()`, one container under `coachingStats` (`"coaching-stats"`, the
  identifier of the stats line it replaces): the caption `Dashboard.yourWeek` (`LilyTheme.Fonts.caption`,
  `.secondary`), the private `text` in `LilyTheme.Fonts.itemTitle` under `coachingWeekLine`, labelled
  `line.spokenText`, and, only while `isPaused`, `ValidationHint(Dashboard.paused)`
  [`lily/Config/AccessibilityIdentifiers+CoachingToday.swift:coachingWeekLine`].
- `[lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentSection]` (2026-12-12, Phase 3):
  `(rows: [CoachingRecentRow], moment: Date, format: SessionTimeFormat)` with `@State fold:
  ListFold(batch: AppConfig.Coaches.recentSessionsBatch)` (3;
  `lily/Config/AppConfig+CoachingRecent.swift:recentSessionsBatch`, `lily/Core/UI/Layout/ListFold.swift:ListFold`,
  [Layout](../../../Core/UI/Layout/EGM.md)); "Recent sessions", the Coaching pane's last section. Only with
  rows: a `SectionTitle` titled `AppBranding.Coaches.Dashboard.recentSessions` over one
  `CoachingRecentRowView(row:moment:format:)` per row of `fold.visible(of: rows)` at the screen's margin, then
  `ShowMoreControls(hasMore: fold.hasMore(of: rows.count), canShowLess: fold.canShowLess, moreIdentifier:
  coachingRecentMore, lessIdentifier: coachingRecentLess, onMore: { fold.showMore() }, onLess: {
  fold.showLess() })` (`lily/Core/UI/Components/ShowMoreControls.swift:ShowMoreControls`,
  [Components](../../../Core/UI/Components/EGM.md)), in a `readableColumn()`, one container under
  `coachingRecent` (`"coaching-recent"`). Same file: `CoachingRecentRowView(row: CoachingRecentRow, moment:
  Date, format: SessionTimeFormat)`, one finished session: a plain-style `NavigationLink(value:
  SessionDestination(booking: row.booking, role: .coach))` wearing `.lilyHoverable()`, one combined element
  under `coachingRecentRow(row.id)` (`"coaching-recent-row-<id>"`), around a `GlassCard` that holds
  `InitialsBeside(name: row.booking.shownBookerName)` with the private `lines` and a trailing
  `DesignTokens.Symbols.chevron`; the lines are that name in `LilyTheme.Fonts.itemTitle`, `row.facts(format,
  relativeTo: moment)` in `.subheadline`, `.secondary`, and the private `notes`
  (`lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow`,
  [`../Models/EGM.md`](../Models/EGM.md))
  [`lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentRowView`,
  `lily/Config/AccessibilityIdentifiers+CoachingRecent.swift:coachingRecent`].
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView]` (2026-12-07, slice Y4):
  `init(viewModel: CoachingScheduleViewModel, store: any CoachProfileStore)`; `@State viewModel`. A
  `ContentScreen { ScrollView { LazyVStack } }` in a `readableColumn()`, titled
  `AppBranding.Coaches.Dashboard.schedule` inline, wearing `.hidesTabBarOnCompact()`, `.refreshable` and
  `.task(id: viewModel.loadKey)`. Three blocks: `general` (the heading `AppBranding.Coaches.Hours.title` and
  `Hours.caption` over `CoachRulesList(rules:canAdd:route:)` of the stored coach's `weeklyHours`, pushing
  `CoachRuleRoute(index:)`), `singleDays` (the heading `ScheduleEditor.weekTitle` and `weekCaption` over a
  `CoachGridLegend` of four items since 2026-12-12, Phase 3, and of three until then: the fourth is the look
  `.proposed`, titled `ScheduleEditor.proposed`, "Proposed time") and a `Section` whose header is `weekHead`
  (`CoachWeekHeader` over
  `CoachWeekDayHeader(grid:format:isMarked:onReset:)`) and whose content is `week`, which switches on
  `viewModel.state` and wears `.arrivalFade(on: viewModel.state.phase)` (2026-12-10); the grid is a `CoachWeekGridView(grid:format:editorRange:onExpand:cell:)` under
  `coachHoursGrid`, given `editorRange: AppConfig.Coaches.scheduleEditorRows` and `onExpand: {
  viewModel.expand($0) }` (both since 2026-12-07, slice Y6a), its cells the private `cell(_:day:row:)`. `format`
  is `SessionTimeFormat(calendar: viewModel.calendar)`.
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOffersView]` (2026-12-07, slice Y4): `(store:
  any CoachProfileStore)`, a `ContentScreen { ScrollView }` in a `readableColumn()`: the line
  `AppBranding.Coaches.Become.offersCaption` over `CoachOffersList(offers:canAdd:route:)` of the stored coach's
  offers, pushing `CoachOfferRoute(offerID:)`; titled `AppBranding.Coaches.Offers.title` inline, wearing
  `.hidesTabBarOnCompact()`. Same file: `CoachingOfferEditor`, `init(route: CoachOfferRoute, dependencies:
  AppDependencies)`, and `CoachingRuleEditor`, `init(route: CoachRuleRoute, dependencies: AppDependencies)`, each
  with a `@State editor: CoachProfileEditor` built by `dependencies.makeCoachProfileEditor()` and each the shared
  editor page (`CoachOfferEditorPage`, `CoachRuleEditorPage`) with `standsInWizard: false`
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor`,
  `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingRuleEditor`]; and `CoachingProfileView`,
  `init(dependencies: AppDependencies)`, with `@State editor` (the same factory), `@State isPickingSpot`,
  `@FocusState focusedField: CoachAboutFields.Field?` and the store `dependencies.myCoach`. A `ContentScreen {
  ScrollView }` in a `readableColumn()`: a `DetailSection` titled `AppBranding.Coaches.Become.aboutTitle`
  around `CoachAboutFields` (since 2026-12-08, slice Y7, the name first), a `DetailSection` titled
  `AppBranding.Coaches.Profile.sports` around `InterestsPicker(offered:isSelected:toggle:prefersChips: true)`
  (since 2026-12-13 the private `sports` is `FoldedTypePicker(offered: AppConfig.Interests.offered, selection:
  .many(Set(editor.draft.types)), onSelect:identifiers:)`, [Components](../../../Core/UI/Components/EGM.md),
  its search under `coachSportsSearch` and its fold under `coachSportsExpand`,
  `lily/Config/AccessibilityIdentifiers+FoldedTypes.swift`), a
  `DetailSection` titled `Profile.place` around `CoachPlaceFields` whose map row is a `GlassNavigationRow` with
  an action under `coachPlaceMap`, labelled `PlaceMapRowLabel(placeChosen:hasSpot:)`
  (`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel`; since 2026-12-13
  `PlaceMapRowLabel(editor: editor)`), and, since 2026-12-11 (Phase 2),
  under it in the same section `CoachMeetingPointField(draft: $editor.draft, focus: $isMeetingPointFocused)`
  over a second focus state, `@FocusState isMeetingPointFocused: Bool` (since 2026-12-13, under the map row,
  the line `AppBranding.Coaches.Become.placeCaption` and then `CoachVenueFields(draft: $editor.draft, focus:
  $venueField)` over `@FocusState venueField: CoachVenueFields.Field?`; the picker's binding sets the spot
  through `editor.draft.area.pickSpot(_:)`), a `GlassCard` with the `Toggle`
  `Profile.listed` (`coachProfileListed`) over the line `Profile.listedFootnote`, a `WizardIssueHint` and the row
  `Profile.viewPage` (`coachProfileViewPage`). Titled `AppBranding.Coaches.Dashboard.profile` inline, tinted
  `Color.lilyAccent`, wearing `.hidesTabBarOnCompact()`, `.task { await editor.prepare() }`, a
  `ToolbarSubmitButton` (a `DraftSubmitButton` until 2026-12-07, slice Y6a) titled `AppBranding.Events.Edit.save`
  under `coachProfileSave` at `.confirmationAction` and
  `.navigationDestination(isPresented: $isPickingSpot)` to `LocationPickerView(coordinate:)`
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]`:
  `coachDestinations(dependencies: AppDependencies)`, the private `CoachDestinations` modifier: eight
  `navigationDestination`s (seven until 2026-12-12, six until 2026-12-11), `CoachDestination` to
  `CoachPageView` (view model from
  `dependencies.makeCoachPageViewModel(for:)`), `CoachReviewsDestination` to `CoachReviewsView`
  (`makeCoachReviewsViewModel(for:)`, with `dependencies` since slice Y5), since 2026-12-07 (slice Y3)
  `CoachScheduleDestination` to
  `CoachScheduleView` (`makeCoachScheduleViewModel(for:)`, with `dependencies.errorCenter`), since 2026-12-11
  `SessionDestination` to `SessionPageView(viewModel: dependencies.makeSessionPageViewModel(for:),
  dependencies:)` (`lily/App/AppDependencies+Sessions.swift:makeSessionPageViewModel`), since 2026-12-12
  (Phase 3), registered after it, `NewTimeDestination` to `NewTimeView(viewModel:
  dependencies.makeNewTimeViewModel(for:))` (`lily/App/AppDependencies+NewTime.swift:makeNewTimeViewModel`,
  `lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination`, [App](../../../App/EGM.md))
  and, since slice Y4, `CoachingDestination` to the coach's
  own pages (`.schedule` to `CoachingScheduleView(viewModel: dependencies.makeCoachingScheduleViewModel(), store:
  dependencies.myCoach)`, `.offers` to `CoachingOffersView(store: dependencies.myCoach)`, `.profile` to
  `CoachingProfileView(dependencies:)`), `CoachOfferRoute` to `CoachingOfferEditor(route:dependencies:)` and
  `CoachRuleRoute` to `CoachingRuleEditor(route:dependencies:)`. Since 2026-12-08 (slice Y7) every one of the
  closures hands its screen to the private `page`, since 2026-12-11 `page(_:_:)`, which takes the destination
  too and wraps the screen in `StackPage(destination: AnyHashable(destination), path:page:)`
  (`lily/Core/UI/Layout/StackPage.swift:StackPage`, [Layout](../../../Core/UI/Layout/EGM.md)) with
  `path` reading `dependencies.navigation.coachesPagePath`
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:coachesPagePath`; Invariants). Until 2026-12-11 it was
  `page(_:)` around `StackPage(pathHoldsPages:page:)` (removed 2026-12-11), with `pathHoldsPages` reading
  `!dependencies.navigation.coachesPath.isEmpty`
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page`]. Removed 2026-12-07
  (slice Y5): the destination that stood seventh then,
  `SessionReviewDestination`, and the page it showed, `CoachPlaceholderPage(title:message:)`, an
  empty state reading `AppBranding.Coaches.Page.comingSoon`; the file holds the modifier alone.
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView]` (2026-12-11): `init(viewModel:
  SessionPageViewModel, dependencies: AppDependencies)`; `@State viewModel`, `@State isAddingToCalendar`. A
  `LoaderScreen(title: AppBranding.Coaches.SessionPage.title, phase: viewModel.phase, gone:failed:)`
  (`lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`, [Components](../../../Core/UI/Components/EGM.md))
  whose content, for `viewModel.booking`, is a `TimelineView(.everyMinute)` around
  `SessionPageContent(booking:viewModel:moment: minute.date, onAddToCalendar:onRate:)` (since 2026-12-12,
  Phase 3, with `dependencies: dependencies` after the moment). It wears `.task(id: dependencies.coachChanges.version)`
  (superseded 2026-12-18, the fixes before the merge: `.task(id: occasion)`, the coach-changes version with whether the
  scene is active; the entry of that date), until 2026-12-11 (Phase 2) the shared `chatDestination(item:
  $viewModel.openedConversation, dependencies:)` (`lily/Features/Chat/Views/ChatDestinations.swift`; removed
  then with `openedConversation`, the page's chat being a value on the Coaches path since: Invariants), a
  `.sheet(isPresented:
  $isAddingToCalendar)` holding `dependencies.calendarEditor.editor(for:)` over `viewModel.calendarDraft`
  (`lily/Core/System/Interfaces/CalendarEditing.swift:CalendarEditing`) and the shared `.alert(item:
  $viewModel.confirmation, title:actions:message:)`. Since 2026-12-11 (Phase 2) also a second sheet,
  `.sheet(item: $viewModel.inviting)` holding `ApproveInviteSheet(viewModel:
  dependencies.makeApproveInviteViewModel(for: booking) { message in await viewModel.approve(message:
  message) }, errorCenter: dependencies.errorCenter)`. Since 2026-12-12 (Phase 3) the alert words four
  confirmations, two until then: the private `question(for:)` also answers for
  `SessionConfirmation.declineProposal` and `.withdrawProposal` (Invariants); since 2026-12-13 five, with
  `.cancelRequest`, and the two cancels are worded by the private `cancelQuestion(_:)` over
  `SessionCancelQuestion(for:as: viewModel.role)`
  (`lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion`,
  [`../Models/EGM.md`](../Models/EGM.md)). The page still presents two
  sheets and one alert: the notes' sheet is `SessionNotesSection`'s to present, and the New time page is no
  presentation but an entry the view model pushes on the Coaches path
  [`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.question(for:)`].
- `[lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent]` (2026-12-11): `(booking: Booking,
  viewModel: SessionPageViewModel, moment: Date, onAddToCalendar: () -> Void, onRate: () -> Void)` and, since
  2026-12-12 (Phase 3), `dependencies: AppDependencies` after the moment, which the notes' section reads and
  writes through. A
  `ContentScreen { ScrollView }` titled `SessionPage.title`, its one column padded by
  `DesignTokens.Layout.detailMargin` in a `readableColumn()`: `SessionPageHeader(booking:role: viewModel.role,
  moment:)`; the private `place` (a `DetailSection` titled `AppBranding.Events.Create.whereSection` around
  `EventLocationMap(location: booking.place, symbolName:, identifier: sessionPageMap)`,
  [Events Views](../../Events/Views/EGM.md), over the place's name as an `.iconColumn` label and, since
  2026-12-11 (Phase 2), under the name and only for a booking with a meeting point,
  `MeetingPointLine(meetingPoint:)` under `sessionPageMeetingPoint`; since 2026-12-13 the private
  `place(_ venue: EventLocation)`, drawn only for `booking.venue` and over `venue.name`, `Booking.place`
  being gone);
  `SessionPageActions(booking:viewModel:moment:onAddToCalendar:)` (since 2026-12-13 under the private
  `placeToBeAgreed`, the `.iconColumn` label `AppBranding.Coaches.Place.toBeAgreed` in `.subheadline`,
  `.secondary`, one combined element under `sessionPagePlaceToAgree`, only while
  `booking.awaitsPlace(now: moment)`
  [`lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.placeToBeAgreed`]);
  `SessionPageTimeline(booking:steps:
  viewModel.steps(at: moment), role:moment:onRate:)`; the private `note` (a `DetailSection` titled
  `SessionPage.note` around a `GlassCard`, the text under `sessionPageNote`); and the private `foot` (an
  `AsyncButton`, since 2026-12-13 a plain `Button` that calls the synchronous `viewModel.askToCancel()`, a
  `lilyGlassButton` in ink under `sessionPageCancel`). The column wears `.detailMorph(on:
  booking)` and `.detailMorph(on: moment)`
  (`lily/Core/UI/Components/DetailActionBar.swift:View.detailMorph`). Since 2026-12-12 (Phase 3) two more
  stand in the column. Directly under the header: `SessionProposalCard(proposed:viewModel:)` while
  `viewModel.proposedTime(at: moment)` is not `nil`, else, while `viewModel.saysNewTimeWasTaken(at: moment)`,
  the private `takenFirst`, the line `AppBranding.Coaches.NewTime.takenFirst` in `.footnote`, `.secondary`,
  under `sessionProposalTakenFirst` (`"session-proposal-taken-first"`)
  [`lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.takenFirst`]. Between the timeline
  and the note: `SessionNotesSection(booking:role: viewModel.role, moment:dependencies:)`.
- `[lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader]` (2026-12-11): `(booking: Booking,
  role: BookingRole, moment: Date)`, reading `\.dynamicTypeSize`; the page's top card, a `GlassCard`: the
  private `person` (a plain-style `NavigationLink` under `sessionPagePerson` around an `AvatarCircle` of the
  initials of `booking.counterpart(for: role).name`, `DesignTokens.Layout.avatarMedium`, the name in
  `LilyTheme.Fonts.itemTitle` with a `DesignTokens.Symbols.chevron` after it, and an optional caption) beside
  the private `status` (`SessionMark(booking:now: moment)`, one combined element under `sessionPageStatus`),
  over the private `facts`: `SessionFacts(booking:moment:format: SessionTimeFormat(), showsPlace: false)`, for
  a priced offer the `.iconColumn` label `AppBranding.Coaches.Page.paidOnTheSpot` with
  `DesignTokens.Symbols.price`, and the zone's line (Invariants).
- `[lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions]` (2026-12-11): `(booking: Booking,
  viewModel: SessionPageViewModel, moment: Date, onAddToCalendar: () -> Void)`, reading `\.dynamicTypeSize`. A
  `VStack` of rows: only while `viewModel.offersAnswer(at: moment)`, the private `answers` (an `AsyncButton`
  titled `AppBranding.Coaches.Dashboard.approve`, a `lilyProminentButton()` under `sessionPageApprove`, and a
  `Button` titled `Dashboard.decline`, a `lilyGlassButton` in ink under `sessionPageDecline`); then one row per
  `viewModel.actions(at: moment).rows(of: perRow)`, each action a button labelled
  `DetailBarPrimaryLabel(title:systemImage:)` (`lily/Core/UI/Components/DetailActionBar.swift`) under
  `sessionPageAction(action)` (`"session-action-message"`, `-directions`, `-calendar`). Same file: a private
  extension of `SessionAction` with each action's `title` (`AppBranding.People.message`,
  `SessionPage.directions`, `SessionPage.addToCalendar`) and `symbolName` (`DesignTokens.Symbols.chat`,
  `directions`, `addEvent`); since 2026-12-13 the directions' button is drawn only for `booking.venue` and
  calls `venue.openInMaps`, where it called `booking.place.openInMaps`. Since 2026-12-12 (Phase 3) a fourth
  action, `.newTime`: a `Button` that calls
  `viewModel.pickNewTime()`, a `lilyGlassButton` in ink under `"session-action-new-time"`, titled
  `AppBranding.Coaches.NewTime.title` with `DesignTokens.Symbols.newTime`
  (`lily/Features/Coaches/Models/SessionAction.swift:SessionAction`). Since then, too, each row is a
  `SessionButtonRow`, a view of this file other files may draw (the private `row(_:)` until then): generic
  over `Content: View`, `(content: () -> Content)`, the closure a `@ViewBuilder`, reading
  `\.dynamicTypeSize`; an `HStackLayout`, or a `VStackLayout` at the accessibility type sizes, each with
  `DesignTokens.Spacing.sm` between its buttons. `SessionProposalCard` stands its two answers in one
  (until 2026-12-13; since then the card's answers are a `CardButtonsRow` of card buttons, and the row is
  this file's alone again)
  [`lily/Features/Coaches/Views/SessionPageActions.swift:SessionButtonRow`].
- `[lily/Features/Coaches/Views/SessionPageTimeline.swift:SessionPageTimeline]` (2026-12-11): `(booking:
  Booking, steps: [SessionStep], role: BookingRole, moment: Date, onRate: () -> Void)`, "Where it stands": a
  `DetailSection` titled `SessionPage.standing` around a `GlassCard`, one container under
  `sessionPageTimeline`: per step an `.iconColumn` `Label` under `sessionPageStep(step.kind)`, or, for the
  `.review` step, the private `rate` (a `Button` labelled `SessionPage.rate` with
  `DesignTokens.Symbols.starEmpty`, a fitted `lilyGlassButton` in ink, since 2026-12-13 a `lilyCardButton()`,
  under `sessionPageRate`)
  [`lily/Config/AccessibilityIdentifiers+Session.swift:sessionPageStep`].
- `[lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard]` (2026-12-12, Phase 3):
  `(proposed: ProposedTime, viewModel: SessionPageViewModel)`
  (`lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime`, [`../Models/EGM.md`](../Models/EGM.md)); the
  card of a new time that waits for an answer, directly under a session page's header. A `GlassCard`, one
  container under `sessionProposal` (`"session-proposal"`): an `.iconColumn` `Label` whose icon is
  `SessionProposalMark()` and whose title is the private `lines(_:)`, over one `SessionTimeFormat()`:
  `proposed.title` in `LilyTheme.Fonts.itemTitle` under `sessionProposalTitle`,
  `proposed.proposedLine(format)` in semibold `.subheadline` under `sessionProposalTime`,
  `proposed.replacedLine(format)` in `.subheadline`, `.secondary`, under `sessionProposalInstead` and, only
  with `proposed.waitingLine`, that line in `LilyTheme.Fonts.caption`, `.secondary`, under
  `sessionProposalWaiting`. Under the label the private `answers`, which switches on `proposed.part`: for
  `.answers` a `SessionButtonRow` of `AsyncButton(NewTime.accept) { await viewModel.acceptProposal() }`, a
  `lilyProminentButton()` under `sessionProposalAccept`, and `Button(NewTime.decline) {
  viewModel.askToDeclineProposal() }`, a `lilyGlassButton` in ink under `sessionProposalDecline`; for `.waits`
  `Button(NewTime.withdraw) { viewModel.askToWithdrawProposal() }`, a `lilyGlassButton` in ink under
  `sessionProposalWithdraw`; for `.reads` nothing. (Since 2026-12-13 the buttons are a card's: for `.answers`
  a `CardButtonsRow` of Accept as `lilyCardButton(.primary)` and Decline as `lilyCardButton()`; for `.waits` a
  `SessionActionRow` whose mark is the waiting line, which left the label's lines and wears
  `.multilineTextAlignment(.leading)` (superseded 2026-12-14: the mark is `SessionMark(standing:
  .waiting(waiting))`, the outlined mark with the hourglass, under the same identifier), and whose action is
  Withdraw as `lilyCardButton()`. The identifiers
  are the same.) The card presents nothing: the questions before a decline
  and a withdrawal are the page's alert [`lily/Config/AccessibilityIdentifiers+NewTime.swift:sessionProposal`].
- `[lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection]` (2026-12-12, Phase 3):
  `(booking: Booking, role: BookingRole, moment: Date, dependencies: AppDependencies)` with `@State written:
  SessionNotesWrite?` and `@State editing: Booking?`; the coach's notes on a session's page, under "Where it
  stands". It draws for `SessionNotesContent(booking: latest, role:now: moment)`
  (`lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent`,
  [`../Models/EGM.md`](../Models/EGM.md)), where the private `latest` is `booking.holdingLatestNotes(against:
  written)`: nothing at all for `.nothing`; otherwise a `DetailSection` titled
  `AppBranding.Coaches.Notes.title` ("Session notes"), one container under `sessionNotes`
  (`"session-notes"`), wearing `.detailMorph(on: content)`, `.sheet(item: $editing)` holding
  `SessionNotesSheet(viewModel: dependencies.makeSessionNotesViewModel(for: session) { written = $0 },
  errorCenter: dependencies.errorCenter)`
  (`lily/App/AppDependencies+SessionNotes.swift:makeSessionNotesViewModel`) and `.onChange(of:
  booking.notes)`. For `.invitation` the section holds the private `SessionNotesInvitation(onWrite:)`: a
  `GlassCard` with the line `Notes.invitation` in `.subheadline`, `.secondary`, over a `Button` labelled
  `Notes.write` ("Write notes") with `DesignTokens.Symbols.writeNotes`, a fitted `lilyGlassButton` in ink
  (since 2026-12-13 a `lilyCardButton()`) under `sessionNotesWrite`. For `.notes(notes, canEdit:)` it holds the
  private
  `SessionNotesBlocks(notes:moment:onEdit:)`: a `GlassCard` with `notes.summary` in `.body` under
  `sessionNotesSummary`; only with a non-blank `notes.homework`, a second `GlassCard` with the heading
  `Notes.homework` (`LilyTheme.Fonts.itemTitle`, a header, beside `DesignTokens.Symbols.homework` in
  `Color.lilyAccent`) over the homework in `.body` under `sessionNotesHomework`; and the private `foot`, the
  private `stamp` in `LilyTheme.Fonts.caption`, `.secondary`, under `sessionNotesStamp` and, only with
  `onEdit`, `Button(Notes.edit)`, a `lilyTextButton(font: LilyTheme.Fonts.caption)` (since 2026-12-13 a
  `lilyCardButton()`) under `sessionNotesEdit`.
  Both texts wear `.textSelection(.enabled)`
  [`lily/Config/AccessibilityIdentifiers+SessionNotes.swift:sessionNotes`].
- `[lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesSheet]` (2026-12-12, Phase 3):
  `init(viewModel: SessionNotesViewModel, errorCenter: ErrorCenter)`; `@State viewModel`; the sheet a coach
  writes a finished session's notes on, or edits and removes them. Its own `NavigationStack` around
  `DraftScreen(viewModel:title: Notes.title, submitTitle: Notes.save, cancelIdentifier: sessionNotesCancel,
  submitIdentifier: sessionNotesSave) { SessionNotesForm(model:) }`
  (`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`, [Components](../../../Core/UI/Components/EGM.md)),
  wearing `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isSubmitting)`
  (`lily/Core/UI/Layout/FormSheet.swift:lilyFormSheet`) and the shared `.alert(item:
  $viewModel.removalAsked, title:actions:message:)` (`lily/Core/UI/Layout/Binding+IsPresent.swift`). The
  private `SessionNotesForm(model:)` (`@Bindable model`) is a `ScrollView` whose column stands in the screen's
  margin and a `readableColumn()`, wearing `.scrollBounceBehavior(.basedOnSize)` and
  `.scrollDismissesKeyboard(.interactively)`: two private `SessionNotesField`s, `Notes.summaryField` ("What
  you worked on") bound to `$model.draft.summary`, limited to `DesignTokens.Layout.notesSummaryLines` (4...12)
  lines, under `sessionNotesSummaryField`, and `Notes.homeworkField` ("Homework, optional") bound to
  `$model.draft.homework`, limited to `DesignTokens.Layout.notesHomeworkLines` (2...8) lines, under
  `sessionNotesHomeworkField`; and, only while `model.isEdit`, the private `removeButton`, a destructive
  `Button` titled `Notes.remove` ("Remove notes") at the column's width, a `lilyTextButton(color: .red)` under
  `sessionNotesRemove`, which calls `model.askToRemove()`. A `SessionNotesField(title:text:lines:identifier:
  crossedLimit:)` is the field's name as text (`.subheadline`, `.secondary`, hidden from accessibility) over
  a `TextField` with an empty prompt on the vertical axis, capitalising sentences, wearing
  `lilyMultilineField()` and labelled with that name, and, only with `crossedLimit`,
  `ValidationHint(AppBranding.Forms.tooLong(limit:))` in `.footnote`
  [`lily/Config/AccessibilityIdentifiers+SessionNotes.swift:sessionNotesSave`].
- `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection]` (2026-12-12, Phase 4):
  `CoachOfferPacksSection(draft: Binding<CoachOfferDraft>)`; an offer's packs in its editor, under the price.
  Only while `draft.showsPacks`, a `DetailSection` titled `CoachPacks.title` ("Packs"), a container
  (`.accessibilityElement(children: .contain)`) under `coachOfferPacks`: one private `CoachOfferPackRow` per
  `draft.packs`, the private `listNote`, the way to add a row while `draft.canAddPack` (a `Button` labelled
  `CoachPacks.add`, "Add pack", with `DesignTokens.Symbols.create`, a fitted `lilyGlassButton` in ink under
  `coachOfferPackAdd`, which calls `draft.addPack()`), and the caption `CoachPacks.caption` in
  `LilyTheme.Fonts.caption`, `.secondary`. `CoachOfferPackRow(pack:currencyCode:note:onRemove:)` is a
  `GlassCard` over its line: a `Stepper` over `$pack.sessions` in `AppConfig.Coaches.packSessionsRange`,
  labelled `CoachPacks.sessions(pack.sessions)` in monospaced digits, under `coachOfferPackSessions(pack.id)`;
  `CoachPacks.price` ("Price for the pack") beside the events' `PriceAmountField` over `$pack.priceText` in the
  offer's `currencyCode`, under `coachOfferPackPrice(pack.id)` with `coachOfferPackCurrency(pack.id)`;
  `Button(CoachPacks.remove)` ("Remove pack"), a `lilyTextButton(font: LilyTheme.Fonts.caption)` under
  `coachOfferPackRemove(pack.id)` (since 2026-12-13 the private `removal`: the words as a hidden `Text` in
  the caption font, hidden from accessibility, with that button laid over it at the leading edge in
  `fixedSize()`); and under the card the private `line`, combined into one element under
  `coachOfferPackLine(pack.id)` [`lily/Config/AccessibilityIdentifiers+CoachPacks.swift:coachOfferPacks`,
  `lily/Config/AppBranding+CoachPacks.swift:AppBranding.Coaches.CoachPacks`].
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList]` and
  `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage]` (2026-12-12, Phase 4): neither
  signature changed. A row of the offers list says, under the offer's `termsText` and in its font and colour,
  one line per pack the stored offer lists (`CoachOfferPackSummary.summaries(of: offer)`, each `pack.line`);
  the editor's column holds `CoachOfferPacksSection(draft: $draft)` between the offer's own `WizardIssueHint`
  and the deletion.
- `[lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachOfferPackRows]` (2026-12-12, Phase 4):
  `CoachOfferPackRows(offer: CoachOffer, offered: CoachPageOffer, onPick: (OfferPack) -> Void)`; an offer's
  packs under its price on a coach's page, one row per `offer.listedPacks`, each under
  `coachPagePack(offerID:sessions:)`. Since 2026-12-13 the rows are grouped: `body` is one
  `VStack(alignment: .leading)` whose spacing is `DesignTokens.Spacing.md` with `offered == .none` and 0
  otherwise, and no view at all while `offer.listedPacks` is empty
  [`lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachOfferPackRows.body`]. The private `line(_:)`
  is a `Label(offer.packRowLine(pack), systemImage:
  DesignTokens.Symbols.playerPack)` in `.subheadline`, `.secondary`, `labelStyle(.iconColumn)` (since
  2026-12-13 `CoachPriceNote(text: offer.packRowLine(pack), systemImage: DesignTokens.Symbols.playerPack)` in
  the same font and colour, leading-aligned and said whole, next entry). With
  `offered == .none` a row is that line alone; otherwise a plain-style `Button` that calls `onPick(pack)`: the
  line, a spacer and the chevron (`.caption2`, `.secondary`, hidden from accessibility), at least
  `DesignTokens.Layout.controlHeight` high with a rectangular content shape, `lilyHoverable()`, labelled with
  the line and hinted `PlayerPacks.getPack` ("Get a pack")
  [`lily/Config/AccessibilityIdentifiers+PlayerPacks.swift:coachPagePack`].
- `[lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachPriceNote]` (2026-12-13): `CoachPriceNote(text:
  String, systemImage: String)`, declared in `CoachOfferPackRows.swift`; a quiet line of a coach's prices
  beside its mark. A `Label` in `labelStyle(.iconColumn)` whose title is `Text(text)` and whose icon is the
  image in `.frame(maxWidth: .infinity, alignment: .leading)`, hidden from accessibility. It sets no font
  and no colour: the caller does. Its two callers are `CoachOfferPackRows.line(_:)` and the last line of
  `CoachPricesSection`.
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection]` (2026-12-12, Phase 4): two more
  properties with defaults, `var packs = CoachPageOffer.none` and `var onPack: (CoachOffer, OfferPack) -> Void
  = { _, _ in }`; under each offer's row and over its `Divider` stands `CoachOfferPackRows(offer: offer,
  offered: packs) { onPack(offer, $0) }`. The flow's last look (`CoachPreviewPage`) still makes it as
  `CoachPricesSection(offers:)`, the coach's page as `CoachPricesSection(offers: coach.offers, packs:
  viewModel.packs) { offer, pack in ... }` (below). Since 2026-12-13 the section's last line, how the offers
  are paid, is `CoachPriceNote(text: Page.paidOnTheSpot, systemImage: DesignTokens.Symbols.price)` in
  `LilyTheme.Fonts.caption`, `.secondary` (the `Page.paidOnTheSpot` label of the 2026-12-06 entry until
  then), so it starts where the packs' lines do
  [`lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection.body`].
- `[lily/Features/Coaches/Views/CoachPageBar.swift:CoachPageBar]` (2026-12-12, Phase 4):
  `CoachPageBar(viewModel: CoachPageViewModel, onGuestAsk: (String) -> Void)`; the pinned bar of a coach's
  page as a view of its own, moved out of `CoachPageView` with nothing changed about what it draws: the
  private `buttons` (a `DetailActionBar` over `DetailBarPrimary`, the chat circle or the chat as the primary,
  both under `coachActionChat`), `bookButton` and `bookLabel` (under `coachActionBook`) and `openChat()`, with
  `body` being `buttons` under `.animation(.arrival, value: [viewModel.chat, viewModel.booking])`. A guest's
  tap calls `onGuestAsk` with the words the page's log line names it by ("book a session", "message the
  coach"). `CoachPageView` keeps `askToSignIn(for:)` and gained the private `askForPack(_:of:from:)`, what a
  pack's row calls.
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet]` (2026-12-12, Phase 4):
  `PackRequestSheet(viewModel: PackRequestViewModel, errorCenter: ErrorCenter)`, reading `\.dismiss`; "Get a
  pack", the one sheet of a coach's page (superseded 2026-12-16, the improvements round:
  `PackRequestSheet(host: PackRequestSheetHost, viewModel:errorCenter:)`, a sheet of the tab's, whose `isSent`
  reads `host.sent`; the entry of that date). Its own `NavigationStack` around a `ContentScreen` whose `page` is
  `PackRequestSentPage` once `viewModel.sent` is set and the private `form` before, under `.arrivalFade(on:
  isSent)`; titled `PlayerPacks.getPack` inline (no title once sent), with one toolbar item while not sent,
  Cancel (`AppBranding.Forms.cancel`, `role: .cancel`, a `lilyToolbarTextButton()`, disabled while
  `viewModel.isRequesting`); wearing `.lilyFormSheet(errorCenter: errorCenter, lockedWhile:
  viewModel.isRequesting)` and `.onDisappear { viewModel.sheetClosed() }` (superseded 2026-12-16, the improvements
  round: no `.onDisappear`; `sheetClosed()` is gone and Done is `host.finish()`). `form` is a `ScrollView` whose
  column stands in the screen's margin and a `readableColumn()`: `summary` (a `GlassCard`, a container under
  `packRequestSummary`: the coach's shown name, the offer's name with its length, `viewModel.pack.termsLine`
  (`requestLine` until 2026-12-13) beside `DesignTokens.Symbols.playerPack` and, with `viewModel.savingText`,
  `PlayerPacks.savingLine(_:)` beside `DesignTokens.Symbols.price`, each a `Label` in `.iconColumn`), `terms`
  (a container under `packRequestTerms`: `PlayerPacks.approval(coach.shownName)`, `PlayerPacks.payment` and
  `PlayerPacks.goesBack`, each a `Label` whose mark is `DesignTokens.Symbols.chosen` in `Color.lilyAccent`
  and whose words are `.secondary`) and `submit` (`AsyncButton(PlayerPacks.submit) { await
  viewModel.submit() }`, a `lilyProminentButton()` under `packRequestSubmit`). The file also declares
  `View.packRequestSheet(_ model: Binding<PackRequestViewModel?>, following coach: Coach?, errorCenter:
  ErrorCenter)`: `sheet(item: model)` holding the sheet, with `.onChange(of: coach)` (superseded 2026-12-16, the
  improvements round: the extension is removed; `CoachPageView` asks `dependencies.packSheet.takeDown(outdatedBy:)`)
  [`lily/Features/Coaches/Views/PackRequestSheet.swift:View.packRequestSheet` (gone by 2026-12-16),
  `lily/Config/AccessibilityIdentifiers+PlayerPacks.swift:packRequestSummary`,
  `lily/Config/AppBranding+PlayerPacks.swift:AppBranding.Coaches.PlayerPacks`].
- `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage]` (2026-12-12, Phase 4):
  `PackRequestSentPage(pack: SessionPack, onDone: () -> Void)`; what "Get a pack" turns into once the request
  went through. `RequestSentFrame(caption: PlayerPacks.approval(pack.shownCoachName), identifier: packRequestSent,
  onDone:)` (superseded 2026-12-18, the fixes before the merge: `RequestSentFrame(title:caption:identifier:
  packRequestSent, doneTitle:onDone:)` over the page's `Words(for: pack)`; the entry of that date) around the private
  `summary`: a `GlassCard`, a container under
  `packRequestSentSummary`, with `InitialsBeside(name: pack.shownCoachName)` beside the name in
  `LilyTheme.Fonts.itemTitle` over `PackFactLines(offerLine: MyPackListing.offerLine(of: pack), countLine:
  pack.terms.termsLine)` (`pack.terms.requestLine` until 2026-12-13), then the private `standing`, one
  combined element under `packRequestSentStatus`.
  The same file declares `PackFactLines(offerLine: String, countLine: String, leftShare: Double? = nil)`, the
  two quiet lines a pack's card has: the offer beside `DesignTokens.Symbols.coachOffers` and the count beside
  `DesignTokens.Symbols.playerPack`, in `.subheadline`, `.secondary`, `.iconColumn`; with `leftShare` the
  count stands beside a `PackLeftMeter`, or over it where the two do not fit on one line (`ViewThatFits`)
  [`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackFactLines`]. Since 2026-12-13 it has a fourth
  property, `countIdentifier: String? = nil`, which names the count's line on a card whose lines are read
  one by one, and it is drawn by either side's cards: `PackRequestSentPage`, `MyPackCard`,
  `CoachingPackRequestCard` and `CoachingPackCard`
  [`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackFactLines.countLabel`].
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentFrame]` (2026-12-12, Phase 4): `struct
  RequestSentFrame<Content: View>: View` with `caption: String`, `identifier: String`, `onDone: () -> Void` (since
  2026-12-18, the fixes before the merge, also `var title = AppBranding.Coaches.RequestSent.title` and `var doneTitle =
  AppBranding.done`, which the header and the button read: the entry of that date)
  and `@ViewBuilder content: () -> Content`; the frame a session's and a pack's "Request sent" share. A
  `ScrollView` whose column, in the screen's margin and a `readableColumn()`, holds the private `header` (the
  `DesignTokens.Symbols.requestSent` glyph at `DesignTokens.Layout.requestSentGlyph` in `Color.lilyAccent`,
  hidden from accessibility, over `DetailTitle(title: AppBranding.Coaches.RequestSent.title, caption:)`) and
  the caller's content, wearing `.scrollBounceBehavior(.basedOnSize)` and
  `.scrollDismissesKeyboard(.interactively)`; a `.safeAreaInset(edge: .bottom)` holds the private `done`
  (`AppBranding.done`, a `lilyProminentButton()` under `requestSentDone`, for both pages); the whole a
  container under `identifier`.
- `[lily/Features/Coaches/Views/PackLeftMeter.swift:PackLeftMeter]` (2026-12-12, Phase 4): `PackLeftMeter(share:
  Double)`; the shared `CapacityMeter(fillRatio: share)` at `DesignTokens.Layout.packMeterWidth` (72 pt)
  [`lily/Config/DesignTokens+PlayerPacks.swift:DesignTokens.Layout.packMeterWidth`].
- `[lily/Features/Coaches/Views/MyPacksSection.swift:MyPacksSection]` (2026-12-12, Phase 4):
  `MyPacksSection(viewModel: MyPacksViewModel)`; "My packs" on My sessions. Only while `viewModel.listings` is
  not empty: `SectionTitle(text: PlayerPacks.sectionTitle)` over one `MyPackCard` per listing in the screen's
  margin, in a `readableColumn()`, a container under `myPacks`. `MyPackCard(listing: MyPackListing, viewModel:
  MyPacksViewModel)`, reading `\.dynamicTypeSize` until 2026-12-13 and no environment value since, is a
  `GlassCard`, a container under `myPack(listing.id)`:
  `InitialsBeside(name: listing.coachName)` beside the name in `LilyTheme.Fonts.itemTitle` over
  `PackFactLines(offerLine:countLine:leftShare:)`, one combined element under `myPackLines(listing.id)`; then
  the private `actions`, a `SessionActionRow` (until 2026-12-13 under the lines, `\.sessionActionsInset` set
  to `typeSize.sessionActionsInset`; since then the card sets no inset, so the row starts at the card's own
  edge, under the initials). For a request (`listing.waitingLine`): `SessionMark(text: waiting)` (since
  the corrections round of 2026-12-13 `SessionMark(standing: .waiting(waiting))`, the hourglass before the
  words) and,
  while `listing.offersWithdraw`, the quiet `PlayerPacks.withdraw` under `myPackWithdraw(listing.id)`, which
  calls `viewModel.askToWithdraw(listing.pack)`. For an approved pack: while `listing.offersBooking`, `book`
  (an `AsyncButton` labelled `Page.bookSession` with `DesignTokens.Symbols.addEvent`, a fitted
  `lilyProminentButton`, since the corrections round of 2026-12-13 a `lilyCardButton(.primary)`, under
  `myPackBook(listing.id)`, running `viewModel.book(listing.pack)`) and, while
  `listing.offersClose`, the quiet `PlayerPacks.closePack` under `myPackClose(listing.id)`, which calls
  `viewModel.askToClose(listing.pack)`. A quiet button is a `lilyTextButton(font: LilyTheme.Fonts.caption)`
  (since the corrections round of 2026-12-13 a `lilyCardButton()`; each card of the section wears
  `.transition(.opacity)`).
  The file also declares `View.packQuestion(of viewModel: MyPacksViewModel)`: the shared `alert(item:
  $viewModel.question, title:actions:message:)` over a `PackQuestion`, with a destructive
  `question.confirmTitle` that runs `viewModel.confirm(question)` in a `Task` and `question.keepTitle` as
  cancel [`lily/Features/Coaches/Views/MyPacksSection.swift:View.packQuestion`,
  `lily/Features/Coaches/Views/MyPacksSection.swift:MyPackCard`,
  `lily/Config/AccessibilityIdentifiers+PlayerPacks.swift:myPacks`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-12, Phase 4): one more
  `@State`, `packs: MyPacksViewModel` (made in `init` by `dependencies.makeMyPacksViewModel()`), and
  `@Environment(\.motion)` (until 2026-12-13; the view reads no motion since, `cardsSettle(on:)` reading it
  for the column). The private `paneState` is `packs.paneState(over: viewModel.state)` and is what
  `content` switches on and what `.arrivalFade(on:)` is keyed by; `content` in the `.overview` case also wears
  `.packQuestion(of: packs)` and `.task(id: packsKey) { await loadPacks() }`, `packsKey` being the private
  `PacksKey(userID:version:)` of the signed-in user's id and `dependencies.coachChanges.version` (superseded
  2026-12-18, the fixes before the merge: `PacksKey(userID:version:isActive:)`, a private type of the file, and the
  task returns unless the scene is active; the entry of that date). In the
  agenda, between the next session's card and the four sections, stands `MyPacksSection(viewModel: packs)`
  with `.transition(.opacity)` while `hasPacks`; the column wears `.animation(motion.allowsMovement ?
  .arrival : nil, value: packs.phase)` (until 2026-12-13: `MyPacksViewModel.phase` is gone, and the column
  wears `.cardsSettle(on: [packs.listings.map(\.id)] + agenda.cards)`,
  [Layout](../../../Core/UI/Layout/EGM.md), in its place; since 2026-12-15, the improvements round, the value is
  `[packs.listings.map(\.id)] + agenda.cards + viewModel.foldedCards(in: agenda)`).
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-12, Phase 4): an explicit
  `init(viewModel: CoachScheduleViewModel, request: BookingRequest, format: SessionTimeFormat, errorCenter:
  ErrorCenter)` with the parameters the memberwise one had (superseded 2026-12-16, the improvements round:
  `init(host: SessionRequestSheetHost, standing: SessionRequestStanding, errorCenter: ErrorCenter)`, the entry of
  that date), and `@State hasOfferedPack: Bool`, which starts as
  `viewModel.offersPackChoice` (until 2026-12-13; since then `@State height: RequestSheetHeight`, made as
  `RequestSheetHeight(offersPackChoice: viewModel.offersPackChoice)`, and the view reads `\.motion`). The
  summary's place line is `coach.placeLine` since 2026-12-13 (`coach.locationName` until then). The summary's
  last line is the private `payment` under `.arrivalFade(on:
  awaitsPayment)`: with `viewModel.requestPack`, `Label(PlayerPacks.fromYourPack(left: pack.remaining),
  systemImage: DesignTokens.Symbols.playerPack)`, one combined element under `coachRequestPack`; else a
  `LoadingSpace()` while `awaitsPayment`; else the offer's price line as before. Between the summary and the
  note stands the private `packChoice`: only while `viewModel.offersPackChoice`, a `GlassCard` holding
  `Toggle(PlayerPacks.paySingly, isOn: $viewModel.paysSingly)` ("Pay for this one instead"), disabled while
  `viewModel.isRequesting`, under `coachRequestPaySingly`. `detents` is `[.large]` also once
  `hasOfferedPack`, and the sheet wears `.onChange(of: viewModel.offersPackChoice)` (since 2026-12-13
  `detents` is `height.offered(halfHoldsTheForm:)` mapped to detents, the chosen one is the private binding
  `detent`, and `.onChange(of: viewModel.offersPackChoice)` and `.onChange(of: isSent)` both call the private
  `raise()`: the round's entry at the end of this section)
  [`lily/Config/AccessibilityIdentifiers+PlayerPacks.swift:coachRequestPack`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar]` and
  `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView]` (2026-12-12, Phase 4): the bar has
  one more property with a default, `var note: String?`, drawn as a third line under the chosen session's
  hours (`LilyTheme.Fonts.caption`, `.secondary`) inside the element that carries `selectionIdentifier`. The
  schedule passes `note: packNote`, the private `viewModel.chosenSessionPack.map { PlayerPacks.fromYourPack(left:
  $0.remaining) }` (superseded 2026-12-18, the fixes before the merge: `note: barNote` and `isHeldBack:
  viewModel.awaitsItsRequest`, the bar's new property; the entry of that date); the New time page passes none.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionFacts]` (2026-12-12, Phase 4): one more property
  with a default, `var reader: BookingRole?`. Since 2026-12-13 the first line is `booking.offerFact` and a
  session taken from a pack has a second under it, `booking.packLine(for: reader ?? proposalReader ??
  .booker)` under `DesignTokens.Symbols.playerPack`. (The first line was `booking.offerLine` until
  2026-12-12, and from then until 2026-12-13 `booking.offerLine(for: reader ?? proposalReader ?? .booker)`,
  one line that ended on the pack's words.) The same file gained
  `DynamicTypeSize.sessionActionsInset`, the inset `SessionCard` kept as the private `actionsInset` (removed
  2026-12-12), which `MyPackCard` read too until 2026-12-13 (`SessionCard` alone read it from then until
  2026-12-14, when it was removed)
  [`lily/Features/Coaches/Views/SessionCard.swift:DynamicTypeSize.sessionActionsInset` (gone by 2026-12-15)].
  `SessionPageHeader.facts` passes `reader: role` and draws "Paid on the spot" only while `!booking.offer.isFree`
  and `booking.packSessions == nil`; `NextSessionCard.lines(_:)` draws `booking.packLine(for: .booker)` as one
  more `.subheadline`, `.secondary` line under the hours and the place; `ApproveInviteSheet`'s summary reads
  its offer line from `viewModel.offerLine` (it was `booking.offerLine`) and, since 2026-12-13, draws
  `viewModel.packLine` under it as a line of its own, beside `DesignTokens.Symbols.playerPack`.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader]` (2026-12-12, Phase 4): the header
  is now of a person, not of a booking: `CoachingPersonHeader(person: SessionCounterpart, caption: String?,
  identifier: String)`, a `NavigationLink(value: UserProfileDestination(userId: person.id, displayName:
  person.name))` disabled while `person.isDeleted`, one combined element under `identifier`. An extension
  keeps the old call, `init(booking: Booking, caption: String?)`, which passes `booking.counterpart(for:
  .coach)` and `coachingPerson(booking.id)`. (Until the corrections round of 2026-12-13: the header is
  `(person:caption:)` since, with no identifier, no link and no such extension, and `coachingPerson(_:)` is
  removed.)
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard]` (2026-12-12, Phase 4):
  `CoachingPackRequestCard(row: CoachingPackRow, moment: Date, format: SessionTimeFormat, viewModel:
  CoachingPacksViewModel)` and, since 2026-12-13, a fifth property, `coaching: CoachingDashboardViewModel`,
  the pane's bookings, whose way to a conversation the chat circle takes; a request for a pack under "To
  answer". A `GlassCard`, a container under
  `coachingPackRequest(row.id)`: `CoachingPersonHeader(person: row.client, caption: CoachPacks.asksForPack,
  identifier: coachingPackPerson(row.id))` (since the corrections round of 2026-12-13 the private
  `CoachingPackPerson(row:caption:)` of this file, a plain-style `NavigationLink(value:
  UserProfileDestination(userId: row.client.id, displayName: row.client.name))` around
  `CoachingPersonHeader(person:caption:)`, disabled for a deleted account, one combined element under
  `coachingPackPerson(row.id)`
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackPerson`]); the private `facts`, one combined
  element (`row.offerLine` beside
  `DesignTokens.Symbols.coachOffers`, `row.terms` beside `DesignTokens.Symbols.price`, then
  `Dashboard.asked(format.ago(row.pack.createdAt, relativeTo: moment))` in the caption font, all
  `.secondary`; since 2026-12-13 the first two are `PackFactLines(offerLine: row.offerLine, countLine:
  row.terms)`, so the terms stand beside `DesignTokens.Symbols.playerPack`); and the private `answers`, side
  by side or under each other (`ViewThatFits`):
  `AsyncButton(Dashboard.approve) { _ = await viewModel.approve(row.pack) }`, a fitted `lilyProminentButton`
  under `coachingPackApprove(row.id)`, and `Button(Dashboard.decline) { viewModel.askToDecline(row.pack) }`,
  a fitted `lilyGlassButton` in ink under `coachingPackDecline(row.id)`. Since 2026-12-13 the two answers
  stand in the private `actions` with `CoachingChatButton(packRequest: row, viewModel: coaching)`: in one
  row with the circle at the trailing edge, or the circle under the answers where they do not fit
  (`ViewThatFits(in: .horizontal)`), as on a session's request
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard.actions`] (renamed by 2026-12-26:
  `answers`). Since the
  corrections round of the same day the private `actions` is gone: the card's last row is `CardActionsRow {
  CardButtonsRow { answers } } chat: { CoachingChatButton(packRequest: row, viewModel: coaching) }`, the
  answers `lilyCardButton(.primary)` and `lilyCardButton()`, the circle always at the row's trailing end
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard.body`].
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPacksSection]` and
  `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackCard]` (2026-12-12, Phase 4):
  `CoachingPacksSection(rows: [CoachingPackRow], viewModel: CoachingPacksViewModel)`, only while `rows` is
  not empty: `SectionTitle(text: CoachPacks.title)` ("Packs") over one `CoachingPackCard(row:viewModel:)` per
  row in the screen's margin, in a `readableColumn()`, a container under `coachingPacks`. A card is a
  `GlassCard`, a container under `coachingPack(row.id)`: `CoachingPersonHeader(person: row.client, caption:
  row.offerLine, identifier: coachingPackPerson(row.id))` over a `SessionActionRow` of the private `left` (a
  `PackLeftMeter(share: row.pack.leftShare)` beside `row.left` in `.subheadline`, monospaced digits; the
  two are one element labelled `row.left` under `coachingPackLeft(row.id)`, its children ignored) and
  `Button(CoachPacks.close) { viewModel.askToClose(row.pack) }`, a `lilyTextButton(font:
  LilyTheme.Fonts.caption)` under `coachingPackClose(row.id)`. Since 2026-12-13 the header has no caption
  (`caption: nil`) and stands over `PackFactLines(offerLine: row.offerLine, countLine: row.left, leftShare:
  row.pack.leftShare, countIdentifier: coachingPackLeft(row.id))`, the lines the card under "My packs" has;
  the private `left` is gone, and the `SessionActionRow` holds no mark (`EmptyView()`) and the close alone.
  Since the corrections round of the same day the header is `CoachingPackPerson(row: row, caption: nil)`,
  the close is a `lilyCardButton()`, and each card of the section, and the section, wear
  `.transition(.opacity)`. The file also declares
  `View.coachingPackConfirmations(_ viewModel: CoachingPacksViewModel)`, a private `ViewModifier` with two
  shared `alert(item:)`s: over `$viewModel.declining` (`CoachPacks.declineTitle`, `CoachPacks.declineMessage`,
  a destructive `Dashboard.decline` running `viewModel.decline(pack)`, `Dashboard.keepRequest` as cancel)
  and over `$viewModel.closing` (`CoachPacks.closeTitle`, `CoachPacks.closeMessage`, a destructive
  `CoachPacks.close` running `viewModel.close(pack)`, `CoachPacks.keepPack` as cancel)
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:View.coachingPackConfirmations`,
  `lily/Config/AccessibilityIdentifiers+CoachPacks.swift:coachingPacks`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView]` (2026-12-12, Phase 4): one
  more property, `packs: CoachingPacksViewModel`: `CoachingDashboardView(viewModel:packs:dependencies:)`. The
  private `reads` is `dependencies.makeCoachingPaneReads(coaching: viewModel, packs: packs)` (a
  `CoachingPaneReads`), and the pane's task calls `reads.loadIfStale()` (it was `viewModel.loadIfStale()`).
  The private `CoachingDashboardSections(viewModel:packs:reads:moment:)` builds `CoachingToAnswer(agenda:
  packs: packs.layout, bookings: viewModel.state, packsAnswered: packs.hasAnswered)` and hands it to
  `toAnswer(_:_:)`; `answerCards(_:_:)` became `sessionRequests(_:_:)`, which switches on `waiting.lead`;
  `CoachingPacksSection(rows: asked.held, viewModel: packs)` stands between "Later" and "Recent sessions"
  (since 2026-12-13 a pack request's card is made as `CoachingPackRequestCard(row:moment:format:viewModel:
  packs, coaching: viewModel)`, the pane's own view model handed on for the card's chat circle);
  the column wears a second `.animation(motion.allowsMovement ? .arrival : nil, value: packs.hasAnswered)`
  and `.coachingPackConfirmations(packs)`; since the corrections round of 2026-12-13 also `.cardsSettle(on:
  waiting.cards + agenda.cards + [asked.held.map(\.id)])`, and the cards and rows of its sections wear
  `.transition(.opacity)`.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]` (2026-12-12, Phase 4): one more `@State`,
  `coachingPacks: CoachingPacksViewModel` (made in `init` by `dependencies.makeCoachingPacksViewModel()`),
  handed to the Coaching pane. `refresh(_:)` calls `dependencies.refreshMySessions()` for My sessions (it was
  `dependencies.myBookings.reload()`) and `dependencies.makeCoachingPaneReads(coaching:packs:).refresh()` for
  Coaching (it was the list and the own coach read side by side here); `loadCallerIfStale()` reads
  `dependencies.myPacks.loadIfStale(as: .coach, quietly: true)` beside `coaching.preload()`.
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager]` (2026-12-13, the corrections round):
  generic over `Page: View`, `init(weeks: [WeekSpan], shown: WeekSpan, onShow: @escaping (WeekSpan) -> Void,
  page: @escaping (WeekSpan) -> Page)`, the last closure a `@ViewBuilder`, reading `\.motion`, with `@State
  position: ScrollPosition` (made in `init` as `ScrollPosition(id: shown.first)`) and `@State drive =
  WeekPagerDrive()`; the weeks of a page of starts side by side, one to a page. A `GeometryReader` around the
  private `pages(of size: CGSize)`: a horizontal `ScrollView` of an `HStack(spacing: 0)` with one `page(week)`
  per week (`ForEach(weeks, id: \.first)`), each framed to the pager's own width and height, top-aligned,
  `.accessibilityHidden(week != shown)` and `.id(week.first)`; the stack is the `.scrollTargetLayout()` and
  the scroll view wears `.scrollTargetBehavior(.paging)`, `.scrollIndicators(.hidden, axes: .horizontal)`,
  `.scrollPosition($position)`, `.onScrollPhaseChange`, `.onScrollGeometryChange(for: Int?.self, of:action:)`,
  `.onChange(of: shown)`, `.onAppear`, `.onChange(of: size.width)` and `.onChange(of: weeks.first)`. The
  private `slide` is `.snappy(duration: DesignTokens.Duration.normal)` while `motion.allowsMovement`, else
  `nil`; the privates `show(_ index: Int?)` and `rest(on:squarely:)` tell the model. It carries no
  identifier of its own. Same file: `WeekPaging`, a `nonisolated enum` of four static functions,
  `page(at offset: CGFloat, pageWidth: CGFloat, count: Int) -> Int?`, `restsOnAPage(at:pageWidth:) -> Bool`
  and the same two over a `ScrollGeometry` (`page(of:pageWidth:count:)`, `restsOnAPage(_:pageWidth:)`), the
  second judged against `DesignTokens.Layout.weekPageRestTolerance` (1 pt,
  `lily/Config/DesignTokens+Coaches.swift`) [`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPaging`];
  and `WeekPagerDrive`, a `final class` with the nested `nonisolated enum Mover: Equatable, Sendable { nobody,
  user, model }`, `private(set) var page: Int?`, `private(set) var mover`, and three functions (since
  2026-12-14 also `isAtRest` and `slideEnded()`, since 2026-12-15 `slideEnded(headingTo:)` and `takeNext()`,
  and the pager a third `@State`, `stands`; the entry of that
  date at the end of this section):
  `modelShows(_ index: Int?, sliding: Bool) -> Bool`, `phaseChanged(to phase: ScrollPhase, at page: Int?) ->
  Int?` and `reported(_ page: Int?) -> Int?`
  [`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive`].
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker]` (2026-12-13, the corrections
  round): the same two stored properties and no new one. (The layout described here was superseded
  2026-12-14, see the entry of that date at the end of this section: a page is a `CoachStartsPage`, the legend
  stands under the pager, and the privates `page(of:)`, `dayHeader(of:)`, `starts(of:)`, `content(of:)`,
  `cells(of:)` and `scrolling` are gone.) The private `layout` has two forms. At the
  accessibility type sizes one `scrolling { head; starts(of: model.week) }` wearing `.mask {
  BottomEdgeFade().ignoresSafeArea(edges: .top) }`. Otherwise a `VStack` of `head` in the screen's margin over
  `CoachWeekPager(weeks: model.weeks, shown: model.week, onShow: { model.show($0) }, page: { page(of: $0) })`
  wearing `.mask { BottomEdgeFade() }` (`lily/Core/UI/Effects/BottomEdgeFade.swift:BottomEdgeFade`,
  [Effects](../../../Core/UI/Effects/EGM.md)); `page(of week:)` is `dayHeader(of: week)` in the screen's
  margin over `scrolling { starts(of: week) }`. `scrolling` pads its content's bottom by
  `DesignTokens.Spacing.lg + DesignTokens.Layout.pinnedBarFadeHeight`. What the picker reads of its model
  since: `calendar`, `weeks`, `week`, `state(of:)`, `showsOwnZone(in:)`, `isSelected(_:)`,
  `canShowPreviousWeek`, `canShowNextWeek`, and it calls `select(_:)`, `show(_:)`, `showPreviousWeek()`,
  `showNextWeek()` and `reload()` (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking`,
  [`../Interfaces/EGM.md`](../Interfaces/EGM.md))
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.layout`,
  `lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.page(of:)`].
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-13, the corrections
  round): reads `\.motion` (until 2026-12-14); `@State height: RequestSheetHeight`. New privates:
  `halfHoldsTheForm: Bool`
  (`!typeSize.isAccessibilitySize && !layoutMode.isRegular`); `detents: Set<PresentationDetent>`, the stands
  of `height.offered(halfHoldsTheForm:)` through the static `detent(of stand: RequestSheetHeight.Stand) ->
  PresentationDetent` (`.whole` is `.large`, `.half` `.medium`); `detent: Binding<PresentationDetent>`, whose
  getter is the detent of `height.stand(halfHoldsTheForm:)` and whose setter calls `dragged(to:)`;
  `dragged(to stand:)`, which calls `viewModel.finishRequest()` when `height.dragged(to:sent: isSent)` (since
  2026-12-15 `height.dragged(to: stand, sent: isSent, held: viewModel.isSayingHello)`; superseded 2026-12-16, the
  improvements round: `held: host.isHeld`, and the call is `host.finish()`)
  answers true; and `raise()`, which calls `height.holds(packChoice: viewModel.offersPackChoice, sent:
  isSent)`, inside `withoutAnimation` where `motion.allowsMovement` is false (superseded 2026-12-14: `raise()`
  calls it plainly and the branch is gone). The sheet wears
  `.presentationDetents(detents, selection: detent)`, `.onChange(of: viewModel.offersPackChoice) { raise() }`
  and `.onChange(of: isSent) { raise() }`
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.detent`,
  `lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.raise`].
- `[lily/Features/Coaches/Views/SessionOpenCard.swift:SessionOpenCard]` (2026-12-13, the corrections round):
  generic over `Lines: View`, `Actions: View` and `Chat: View`: `(identifier: String, openIdentifier: String,
  spacing: CGFloat = DesignTokens.Spacing.sm, standsApart: Bool = false, onOpen: () -> Void, lines: () ->
  Lines, actions: () -> Actions, chat: () -> Chat)`, the three closures `@ViewBuilder`s, and an extension's
  `init` without `chat` where `Chat == EmptyView`. A session's card as one tap target: the shared
  `OpenableCard(identifier: openIdentifier, inset: DesignTokens.Layout.cardInset, onOpen:)`
  (`lily/Core/UI/Components/OpenableCard.swift:OpenableCard`,
  [Components](../../../Core/UI/Components/EGM.md)) whose card is a `GlassCard` of `lines()` at the card's
  whole width over the controls' room, with, only while `standsApart`, the private `rim` as an overlay (a
  `RoundedRectangle(cornerRadius: DesignTokens.Radius.card)` stroked in `Color.lilyAccent` at
  `DesignTokens.Opacity.nextSessionRim` and `DesignTokens.Layout.nextSessionRim`), and whose controls are
  `CardActionsRow(actions:chat:)`; the whole a container under `identifier`. Same file:
  `CardActionsRow<Actions: View, Chat: View>(actions:chat:)`, an `HStack(alignment: .center, spacing:
  DesignTokens.Layout.cardControlGap)` of `actions()` at the row's whole width, leading, and `chat()` (since
  2026-12-14 it reads `\.dynamicTypeSize`, and at the accessibility type sizes it is a leading `VStack`, spaced
  by `cardControlStackGap`, of `actions()` and then `chat()`)
  [`lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow`]; and `CardChatButton(identifier:
  String, open: () async -> Void)`, an `AsyncButton` around `DesignTokens.Symbols.chat` as a
  `lilyCardIconButton()` (`lily/Core/UI/Components/CardButtonStyle.swift`), labelled
  `AppBranding.People.message`, under `identifier`
  [`lily/Features/Coaches/Views/SessionOpenCard.swift:CardChatButton`]. Four views draw the open card:
  `SessionCard`, `NextSessionCard`, `CoachingRequestCard` and `CoachingSessionCard` (each above); a pack's
  cards do not, and draw a plain `GlassCard` with `CardActionsRow` or `SessionActionRow` inside it.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow]` and
  `[lily/Features/Coaches/Views/SessionCard.swift:SessionMark]` (2026-12-13, the corrections round): the
  row's third form, the two under each other, is spaced by `DesignTokens.Layout.cardControlStackGap`
  (`DesignTokens.Spacing.xs` until then), and in the private `row` the mark wears `.fixedSize(horizontal:
  true, vertical: false)`. (Since 2026-12-14 the row has two forms and no inset and takes the stacked one at
  the accessibility type sizes, and `SessionMark` is one combined accessibility element; the entry of that
  date at the end of this section.) `SessionMark` is `(standing: SessionStanding)`: an `HStack(spacing:
  DesignTokens.Spacing.xs)` of, where the signal has one, its glyph (the file's private
  `SessionStanding.Signal.symbolName`: `DesignTokens.Symbols.chosen` for `.confirmed`, `markWaiting`
  `"hourglass"` for `.waiting`, `markFinished` `"checkmark.circle"` for `.finished`, `markCalledOff` `"xmark"`
  for `.calledOff`, none for `.unnamed`; `lily/Config/DesignTokens+SessionCards.swift`), hidden from
  accessibility, in `Color.lilyAccent` for `.confirmed` and `.secondary` otherwise (the private
  `glyphStyle`), and `standing.text` in `.secondary`, the whole under `lilyOutlinedMark()`
  (`lily/Core/UI/Components/OutlinedMark.swift`). `SessionNotesMark` (`SessionProposalViews.swift`) is drawn
  the same way since: an `HStack` of its accent glyph and its word under `lilyOutlinedMark()`, where it was a
  `Label` as a `lilyChip()` at its own width; `SessionsToAnswerSection`'s rows and the section wear
  `.transition(.opacity)` [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionNotesMark`].
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection]` (2026-12-13, the
  corrections round): generic over `Cards: View`, `(section: FoldedSessions, agenda: SessionsAgenda,
  viewModel: MySessionsViewModel, cards: ([Booking]) -> Cards)`, the closure a `@ViewBuilder` (since
  2026-12-14 also `reveal: (FoldedSessions) -> Void`, before `cards`; the entry of that date at the end of
  this section)
  (`lily/Features/Coaches/Models/SessionsAgenda.swift:FoldedSessions`, [`../Models/EGM.md`](../Models/EGM.md)).
  Only while `agenda.bookings(in: section)` holds a booking: `FoldHeading(title:count:isOpen:
  viewModel.fold(of: section).isOpen, identifier:) { viewModel.toggle(section) }`
  (`lily/Core/UI/Components/FoldHeading.swift:FoldHeading`; since 2026-12-15, the improvements round, with `turn:
  motion.allowsMovement ? .cardsSettle : nil` before the closure), over `cards(viewModel.shown(section, in:
  agenda))`, over `ShowMoreControls(hasMore:canShowLess:moreIdentifier:lessIdentifier:onMore:onLess:)`, which
  call `viewModel.showMore(of:)` and `showLess(of:)` (since 2026-12-15, the improvements round, through the
  private `settling(_:)`, and the cards and the controls stand in a clipped room under the heading; the entry of
  that date); in a `readableColumn()`, a container under the
  section's identifier, wearing `.transition(.opacity)` (since 2026-12-14 `.afterCardsSettle` where motion is
  allowed; renamed `.withCardsSettle` 2026-12-15). A private extension of `FoldedSessions` holds the
  words and the names: `title` (`Sessions.calledOff`, `Sessions.past`), `identifier` (`sessionsCalledOff`,
  `sessionsPast`, as the plain sections had), `foldIdentifier` (`sessionsCalledOffFold`
  `"sessions-called-off-fold"`, `sessionsPastFold` `"sessions-past-fold"`), `moreIdentifier` and
  `lessIdentifier` (`"sessions-called-off-more"`, `"-less"`, `"sessions-past-more"`, `"-less"`)
  [`lily/Config/AccessibilityIdentifiers+SessionCards.swift:sessionsPastFold`].
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection]` (2026-12-13, the corrections round;
  the file is new, the section, the card and `MeetingPointLine` moved here from `CoachPageSections.swift`):
  `(coach: Coach, area: String? = nil, distance: String? = nil)`, a `DetailSection` titled
  `AppBranding.Events.Create.whereSection` around `CoachPlaceCard(coach:area:distance:)` and, only for
  `coach.venue`, `EventLocationMap(location: venue, symbolName:identifier: coachMap)`. `CoachPlaceCard(coach:
  Coach, area: String? = nil, distance: String? = nil)`: a `GlassCard` of `.iconColumn` labels: the venue's
  name (`coach.venueName`) with `DesignTokens.Symbols.location`, or without one the file's private
  `CoachAgreedPlaceLabel(area:)`; then the meeting point's line and the distance as before
  [`lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceCard`]. `CoachAgreedPlaceLabel`: one combined
  element under `coachPagePlaceAgreed` (`"coach-page-place-agreed"`,
  `lily/Config/AccessibilityIdentifiers+CoachContact.swift`), wearing `.arrivalFade(on: area != nil)`: with
  an area a `Label` whose title is the area over `AppBranding.Coaches.Place.agreedWithCoach` (since
  2026-12-14 `Place.toBeAgreed`, the one wording; `agreedWithCoach` and its key are gone) in
  `.subheadline`, `.secondary`; without one that line alone, in `.secondary`
  [`lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachAgreedPlaceLabel`]. `MeetingPointLine` is
  unchanged.
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachVenueFields]` (2026-12-13, the corrections
  round): `(draft: Binding<CoachDraft>, focus: FocusState<Field?>.Binding)` (since 2026-12-14 also `edge:
  CoachFieldsEdge = .flowStep`) with the nested `Field: Hashable {
  venue, meetingPoint }`; the venue a coach may name and, only while `draft.trimmedVenueName` is not `nil`,
  where exactly they meet people there. Each is the private `row(for:text:footnote:)`: a `CaptionedControl`
  (since 2026-12-14 a `DetailSection` where the fields stand on a detail page, through the private
  `captioned(_:content:)`)
  titled by the field around a `TextField` (bound to `$draft.venueName` or `$draft.meetingPoint`,
  `.submitLabel(.done)`, focused by the field's case, labelled by its title, `lilyField()`), `OptionalMarker()`
  and its `CoachFieldFootnote`, the whole wearing `.id(field)`. A private extension of `Field` holds `title`
  (`AppBranding.Coaches.Place.venueTitle`, "Venue"; `MeetingPoint.title`), `placeholder`
  (`Place.venuePlaceholder`, "Club, hall or court"; `MeetingPoint.placeholder`), `capitalization` (`.words`;
  `.sentences`) and `identifier` (`coachVenueName` `"coach-venue-name"`; `coachMeetingPoint`). Same file:
  `CoachFieldFootnote(text: String, issue: String?)`, a `WizardIssueHint` of the issue, or without one the
  text in `LilyTheme.Fonts.caption`, `.secondary`; `CoachAboutFields` draws the name's line through it since
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachFieldFootnote`]. `CoachWizardView`'s map page is
  `WizardMapPage(draft: $editor.draft.area)` since, the area being what the picker fills
  [`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.page(for:onCancel:)`].
- `[lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard]`,
  `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView]` and
  `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet]` (2026-12-13, the corrections
  round): the door card's two buttons stand in a `CardButtonsRow`
  (`lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow`), the first `lilyCardButton(.primary)`, the
  other `lilyCardButton()`. `CoachFindView` is `(viewModel:door:onBecomeCoach:onNotNow:onOpenFilter: () ->
  Void)` and wears a second `.animation(motion.allowsMovement ? .arrival : nil, value: viewModel.filterLine
  != nil)`. The invitation sheet's line under the field is `ApproveInvite.confirmationNote(hasVenue:
  booking.venue != nil)`, a function where it was a property.
- `[lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage]` (2026-12-14, after the judges looked;
  the file is new): `struct CoachStartsPage: View, Equatable`, `init(model: any CoachStartsPicking, week:
  WeekSpan)`, equal by the week and the model's identity (a private `modelID: ObjectIdentifier`; `==` is
  `nonisolated static`), reading `\.weekPagesStand`, with `@State drawn: CoachScheduleState`, made in `init` as
  `model.state(of: week)`. One week as one of the pager's pages: `CoachStartsPageContent(model:week:state:
  drawn, chosen: week.choice(model.selectedStart)).equatable()`, wearing `.onChange(of: held)` (`held` is
  `model.state(of: week)`) and `.onChange(of: pagesStand)`, each of which calls the private `takeUp(_:)`; the
  rule is the static, `nonisolated` `drawing(_ held: CoachScheduleState, over drawn: CoachScheduleState,
  whilePagesMove: Bool) -> CoachScheduleState`. Same file: `CoachStartsPageContent: View, Equatable`,
  `init(model:week:state: CoachScheduleState, chosen: Date?)`, equal by the week, the state, the choice and the
  model's identity: a `VStack(spacing: 0)` of `CoachWeekDayHeader(grid: headGrid, format:)` in the screen's
  margin, animated with `.arrival` on `state.phase`, over `CoachStartsRows(onRefresh: { await model.reload() })
  { CoachWeekStarts(model:week:state:chosen:) }`
  [`lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPageContent`]; `CoachStartsRows<Content:
  View>(onRefresh: () async -> Void, content: () -> Content)`, the closure a `@ViewBuilder`, with `@State
  scrolledUnder: CGFloat`: a `ScrollView` of the content in the screen's margin, padded
  `DesignTokens.Spacing.md` at the top and `Spacing.lg + DesignTokens.Layout.pinnedBarFadeHeight` at the bottom,
  wearing `.refreshable`, `.onScrollGeometryChange(for: CGFloat.self, of:action:)` and `.mask {
  ScrollEdgeFades(top: scrolledUnder, bottom: fade) }`
  [`lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsRows`]; and `ScrollEdgeFades(top: CGFloat,
  bottom: CGFloat)`, a `VStack(spacing: 0)` of a clear-to-black gradient `top` high, a `Rectangle` and a
  black-to-clear gradient `bottom` high, with the static, `nonisolated` `top(scrolledBy offset: CGFloat, limit:
  CGFloat) -> CGFloat` [`lily/Features/Coaches/Views/CoachStartsPage.swift:ScrollEdgeFades`].
  `WeekSpan.choice(_:)` is the models'
  (`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.choice(_:)`,
  [`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/Views/CoachWeekStarts.swift:CoachWeekStarts]` and
  `[lily/Features/Coaches/Views/CoachStartsGrid.swift:CoachStartsGrid]` (2026-12-14, after the judges looked;
  both files are new): `CoachWeekStarts(model: any CoachStartsPicking, week: WeekSpan, state:
  CoachScheduleState, chosen: Date?, carriesLegend: Bool = false)`, reading `\.dynamicTypeSize`: what a week
  holds, wearing `.arrivalFade(on: state.phase)`: for `.loading` a `LoadingSpace`; for `.grid`
  `CoachStartsGrid(grid:chosen:format:listsDays: typeSize.isAccessibilitySize, onSelect: { model.select($0)
  }).equatable()` and, only with `carriesLegend`, `CoachStartsLegend` under it; for `.empty` and `.failed` the
  two `EmptyStateView`s the picker drew, the failed one's action a `Task { await model.reload() }`. Same file:
  `CoachStartsLegend(model:week:)`, the `CoachGridLegend` of Free, Taken and Your pick and, while
  `model.showsOwnZone(in: week)`, the zone's note in `.footnote`, `.secondary`
  [`lily/Features/Coaches/Views/CoachWeekStarts.swift:CoachStartsLegend`]. `CoachStartsGrid: View, Equatable`,
  `(grid: WeekGrid, chosen: Date?, format: SessionTimeFormat, listsDays: Bool, onSelect: (WeekGrid.Cell) ->
  Void)`, equal by the grid, the choice, `listsDays` and the format's calendar and locale, the closure being no
  part of it: `CoachWeekDaysView` where `listsDays`, else `CoachWeekGridView`, a container under
  `coachWeekGrid`, each cell the private `slot(_:day:row:)` the picker had (a free start a plain button under
  `coachSlot(day:time:isFree: true)` that calls `onSelect` and is selected when it is `chosen`; a taken one an
  element that says so; any other a closed cell hidden from accessibility).
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker]` and
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagesStand]` (2026-12-14, after the judges looked): the
  picker keeps `layout`, `head`, `previousWeek` and `nextWeek` and gains the private `legend`; `page(of:)`,
  `dayHeader(of:)`, `headGrid(of:)`, `starts(of:)`, `content(of:)`, `cells(of:)`, `slot`, `spoken` and
  `scrolling` left it for the three new files. At the accessibility type sizes `layout` is a `ScrollView` of
  `head` over `CoachWeekStarts(model:week: model.week, state: model.state(of: model.week), chosen:
  model.week.choice(model.selectedStart), carriesLegend: true)`, `.refreshable`, masked by
  `BottomEdgeFade().ignoresSafeArea(edges: .top)`; otherwise a `VStack` of `head`,
  `CoachWeekPager(weeks:shown:onShow:page: { CoachStartsPage(model: model, week: $0).equatable() })` with no
  mask of its own, and `legend`: `CoachStartsLegend(model:week: model.week)` at opacity 1 only while that week's
  state is a grid, animated with `.arrival`, hidden from accessibility otherwise; the stack is padded
  `Spacing.sm` at the top and the bottom. The pager gained `@State stands = 0` and the private `stand(on:)`, and
  hands its pages `.environment(\.weekPagesStand, WeekPagesStand(drive: drive, count: stands))`.
  `WeekPagesStand` is a `nonisolated struct`, `Sendable` and `Equatable` by `count` alone: `drive:
  WeekPagerDrive?`, `count: Int` and `@MainActor var isAtRest: Bool` (`drive?.isAtRest ?? true`);
  `EnvironmentValues.weekPagesStand` is an `@Entry` whose default has no drive
  [`lily/Features/Coaches/Views/CoachWeekPager.swift:EnvironmentValues.weekPagesStand`]. `WeekPagerDrive` gained
  `var isAtRest: Bool` (`mover == .nobody && heading == nil`) and `slideEnded() -> Bool` (superseded 2026-12-15:
  `slideEnded(headingTo index: Int?) -> Bool`, see the entry of that date)
  [`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.isAtRest`].
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` and
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-14, after the judges
  looked): the page's sheet is `.sheet(item: $viewModel.request, onDismiss: { viewModel.requestSheetGone() },
  content:)` (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:requestSheetGone` (gone by 2026-12-16),
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)) (superseded 2026-12-16, the improvements round: the page has no
  sheet and `requestSheetGone` is gone; the sheet's `onDismiss` is `host.sheetGone`, in `RequestSheetPresenter`).
  The sheet no longer reads `\.motion`: `raise()` is
  `height.holds(packChoice: viewModel.offersPackChoice, sent: isSent)` and nothing else
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.raise`].
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow]`,
  `[lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow]`,
  `[lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard]` and
  `[lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips]` (2026-12-14, after the judges
  looked): `SessionActionRow` reads `\.dynamicTypeSize` and has two private forms, `row` (an `HStack(spacing:
  DesignTokens.Spacing.md)` of the mark at its own width, a `Spacer(minLength: Spacing.sm)` and the action) and
  `stack` (a leading `VStack` spaced by `DesignTokens.Layout.cardControlStackGap`): `stack` at the accessibility
  type sizes, else `ViewThatFits(in: .horizontal) { row; stack }`. `EnvironmentValues.sessionActionsInset` and
  `DynamicTypeSize.sessionActionsInset` are gone, and `SessionCard` hands its `actions()` on as they are.
  `CardActionsRow` reads `\.dynamicTypeSize`: at the accessibility type sizes a leading `VStack(spacing:
  cardControlStackGap)` of `actions()` and `chat()` at the row's whole width, else the `HStack` it was.
  `SessionMark` wears `.accessibilityElement(children: .combine)` after `lilyOutlinedMark()`
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark`]. On `SessionProposalCard` the mark of the
  `.waits` part is `SessionMark(standing: .waiting(waiting))` under `sessionProposalWaiting`, where it was the
  line as text. `CoachingToolChips` reads `\.dynamicTypeSize` and lays its chips out with `FlowLayout(spacing:
  DesignTokens.Spacing.sm, rowSpacing: rowSpacing, centersRows: true)`, the private `rowSpacing` being
  `cardControlStackGap` at the accessibility type sizes and 0 otherwise; `CoachingToolChipLabel`'s label style
  is `.lineHigh` (`lily/Core/UI/Components/CardButtonStyle.swift:LineHighLabelStyle`), `.titleAndIcon` until
  then [`lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChipLabel`].
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection]` and
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-14, after the judges looked): the
  section is `(section:agenda:viewModel:reveal: (FoldedSessions) -> Void, cards:)` and reads `\.motion`; under
  the heading it draws `cards(Array(shown.prefix(1)))` wearing `.id(FirstFoldedCard(section: section))` and then
  `cards(Array(shown.dropFirst()))`, `shown` being `viewModel.shown(section, in: agenda)`; its transition is
  `.afterCardsSettle` where `motion.allowsMovement` and `.opacity` otherwise
  (`lily/Core/UI/Layout/CardsSettle.swift:AnyTransition.afterCardsSettle` (gone 2026-12-15); superseded 2026-12-15: the cards are
  one `ForEach` over `card:`, the first one's name a clear background behind it, and the transition is
  `.withCardsSettle`, see the entry of that date;
  [Layout](../../../Core/UI/Layout/EGM.md)); and `.onChange(of: fold.isOpen)` calls `reveal(section)` when it
  opens. Same file: `FirstFoldedCard`, a `nonisolated struct`, `Hashable`, of the one `section`: the name of
  that card on the page [`lily/Features/Coaches/Views/FoldedSessionsSection.swift:FirstFoldedCard`].
  `MySessionsView` reads `\.motion` again; its private `agenda` is `ScrollViewReader { page in sections(of:
  agenda, revealing: { reveal($0, on: page) }) }`; `sections(of:revealing:)` is the column `agenda` was, handing
  `reveal` to each `FoldedSessionsSection`; and `reveal(_ section: FoldedSessions, on page: ScrollViewProxy)` is
  `page.scrollTo(FirstFoldedCard(section: section))` inside `withAnimation(motion.allowsMovement ? .cardsSettle
  : nil)` (superseded 2026-12-15, the improvements round: where motion is allowed the scroll is asked in the next
  drawn frame, through `FrameAfter`, and plainly, at once, where it is not; the entry of that date)
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)`].
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachFieldsEdge]`,
  `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields]` and
  `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView]` (2026-12-14, after the judges
  looked): `enum CoachFieldsEdge { flowStep, detailPage }` with `inset: CGFloat`, `DesignTokens.Spacing.xs` for
  `.detailPage` and 0 for `.flowStep`. `CoachAboutFields`, `CoachPlaceFields` and `CoachVenueFields` each have
  `var edge = CoachFieldsEdge.flowStep` and pad what stands outside a field (a footnote, `OptionalMarker()`, the
  hint under the map's row) by `edge.inset`; `CoachVenueFields.row` stands its field in the private
  `captioned(_:content:)`, a `DetailSection(title:)` for `.detailPage` and a `CaptionedControl` for `.flowStep`.
  `CoachPlaceFields` has a private `Focus: Hashable { search }` and `@FocusState focus: Focus?`; its field is
  `PlaceNameField(name: $editor.draft.area.locationName, placeholder: Place.areaPlaceholder, identifier:
  coachPlaceName, focus: $focus, equals: .search, suggestions:query: { editor.areaSearchQuery }, search:)`,
  wearing `.onChange(of: focus) { if focus == nil { editor.settleAreaSearch() } }`
  (`lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:areaSearchQuery`, `settleAreaSearch`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `PlaceMapRowLabel.init(editor:)` passes `isSetOnMap:
  editor.draft.area.spotPickedOnMap`; what the label says is `PlaceMapRowText`'s
  (`lily/Features/Create/Models/PlaceMapRowText.swift:PlaceMapRowText`, [Create
  Models](../../Create/Models/EGM.md)). `CoachingProfileView`'s column is `DetailSection(title:
  Become.aboutTitle) { about }`, `DetailSection(title: Profile.sports) { sports }`, `DetailSection(title:
  AppBranding.Coaches.Place.areaTitle) { area }` ("Area"), `CoachVenueFields(draft:focus: $venueField, edge:
  .detailPage)`, `listed`, the page's `WizardIssueHint` padded by `CoachFieldsEdge.detailPage.inset`, and
  `viewPage`; the private `area` is `CoachPlaceFields(editor:edge: .detailPage)` around the map's
  `GlassNavigationRow`, over `Become.placeCaption` padded by the same inset; `about` passes `edge: .detailPage`
  too. `CoachAgreedPlaceLabel` reads `AppBranding.Coaches.Place.toBeAgreed` in both its forms
  [`lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachAgreedPlaceLabel`], and
  `SessionPageContent.placeToBeAgreed` is that `Label` in the `.titleAndIcon` style with no padding of its own,
  where it was `.iconColumn` padded `Spacing.xs`
  [`lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.placeToBeAgreed`].
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton]` (2026-12-14, after the judges
  looked): the sheet's content wears `.presentedFromToolbar()`
  (`lily/Core/UI/Layout/PresentedFromToolbar.swift:presentedFromToolbar`,
  [Layout](../../../Core/UI/Layout/EGM.md)) between `.lilyFormSheet()` and `.errorPopup(errorCenter)`.
  `CoachFindView` declares what it declared; the section it draws, `ActiveFilterSection`, is `Core/UI`'s and
  changed there ([Components](../../../Core/UI/Components/EGM.md)).
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection]` and
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-15, the last wave): the section is
  generic over `Card: View` and takes `(section:agenda:viewModel:reveal:card: (Booking) -> Card)`, the card of
  one session where it took the cards of several. Under the heading it draws one `ForEach(shown)` of
  `card(booking)`, and behind the first of them, in a `.background`, `Color.clear.id(FirstFoldedCard(section:
  section))`: the name `reveal` scrolls to lies behind the card, so every card is its section's own whichever
  is first. Its transition is `.withCardsSettle` where `motion.allowsMovement` and `.opacity` otherwise
  (`lily/Core/UI/Layout/CardsSettle.swift:AnyTransition.withCardsSettle`,
  [Layout](../../../Core/UI/Layout/EGM.md)). `MySessionsView` gained the private `card(_ booking: Booking)`, the
  one `SessionCard` with its margin and its `.transition(.opacity)`; `cards(_:)` is `ForEach(bookings) {
  card($0) }`, and each `FoldedSessionsSection` is handed `card`. The column still wears `.cardsSettle(on:
  [packs.listings.map(\.id)] + agenda.cards)` (since 2026-12-15, the improvements round, `+
  viewModel.foldedCards(in: agenda)`), whose second parameter, `over foot: CGFloat`, it leaves at its
  default, `DesignTokens.Layout.paneFoot` (`lily/Config/DesignTokens+SessionCards.swift`, `Spacing.xxl`), as
  the Coaching pane's column does
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-15, the last wave): the root's
  column pads its foot by `DesignTokens.Layout.paneFoot` (the literal `Spacing.xxl` until then, the same
  number): the room the page keeps under a pane's column and the room `cardsSettle` counts there are one
  token. The Find pane is handed `.environment(\.filterFormIsUp, filterForm.isPresented)`
  (`lily/Core/UI/Components/ActiveFilterSection.swift`, [Components](../../../Core/UI/Components/EGM.md)).
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager]` and
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive]` (2026-12-15, the last wave): the pager's
  `.onChange(of: shown)` calls the private `follow(_ week: WeekSpan)` and a new `.onChange(of: stands)` calls
  the private `followOn()`. `follow` asks `drive.modelShows(index, sliding: slide != nil)`, stands on the week
  at once where nothing slides (`stand(on:)`), and otherwise slides there with `withAnimation(slide,
  { position.scrollTo(id: week.first) }, completion:)`, whose completion counts a stand when
  `drive.slideEnded(headingTo: index)` answers true. `followOn` is `Task { @MainActor in … }`: it takes
  `drive.takeNext()` and, where that names one of the weeks, follows it. The drive gained `private var next:
  Int?` and `takeNext() -> Int?`; `slideEnded()` became `slideEnded(headingTo index: Int?) -> Bool`;
  `modelShows(_:sliding:)` keeps the index as `next` and answers false while a heading is set, and otherwise
  clears `next`, answers false for the page the pages stand on and sets the heading where the pages will
  slide; `phaseChanged(to:at:)` also clears `next` when the user takes the pages.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]` (2026-12-15, the last
  wave): the call is `height.dragged(to: stand, sent: isSent, held: viewModel.isSayingHello)` (superseded
  2026-12-16, the improvements round: `held: host.isHeld`)
  (`lily/Features/Coaches/Models/RequestSheetHeight.swift:dragged(to:sent:held:)`,
  [`../Models/EGM.md`](../Models/EGM.md)). `raise()`, the detents and the binding are as the entries of
  2026-12-13 and 2026-12-14 have them. `CoachStartsPage`, `CoachStartsPageContent`, `CoachStartsRows`,
  `ScrollEdgeFades` and `CoachStartsPicker` declare what the entry of 2026-12-14 says they declare.
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection]` (2026-12-15, the improvements
  round: the folds): the parameters are the last wave's, `(section:agenda:viewModel:reveal:card:)`, and the view reads
  `\.motion`. While the section holds a booking its body is a `VStack(alignment: .leading, spacing: 0)` of the heading
  and of one inner `VStack(alignment: .leading, spacing: DesignTokens.Spacing.md)`. The heading is
  `FoldHeading(title:count:isOpen:identifier:turn:)` with `turn: motion.allowsMovement ? .cardsSettle : nil` and the
  closure `{ viewModel.toggle(section) }`, a plain call (`lily/Core/UI/Components/FoldHeading.swift:FoldHeading.turn`,
  [Components](../../../Core/UI/Components/EGM.md)). The inner stack holds the private `cards(of fold: ListFold)` and
  then `ShowMoreControls(hasMore:canShowLess:moreIdentifier:lessIdentifier:onMore:onLess:)` wearing
  `.geometryGroup()`, with `onMore: { settling { viewModel.showMore(of: section) } }` and `onLess: { settling {
  viewModel.showLess(of: section) } }`, and wears `.clippedWithRoom(under: DesignTokens.Layout.foldClipRoom)`
  (`lily/Config/DesignTokens+SessionCards.swift:foldClipRoom`, which is `Spacing.md`). `cards(of:)` is a
  `VStack(alignment: .leading, spacing: DesignTokens.Spacing.md)` of the one `ForEach(shown)` of `card(booking)`, the
  first card's `Color.clear.id(FirstFoldedCard(section: section))` behind it as before, padded at its top by
  `Spacing.md` while `fold.isOpen` and by nothing while it is not, and clipped the same way. `settling(_ change: () ->
  Void)` runs `change` inside `withAnimation(.cardsSettle)` where `motion.allowsMovement` and plainly where not. A
  private extension of `View` in the file declares `clippedWithRoom(under room: CGFloat)`: `frame(maxWidth: .infinity,
  alignment: .leading)`, `.padding(.bottom, room)`, `.clipped()`, `.padding(.bottom, -room)`. What the section itself
  wears is unchanged: `.readableColumn()`, the container under the section's identifier,
  `.transition(motion.allowsMovement ? .withCardsSettle : .opacity)`, and `.onChange(of: fold.isOpen)`, which calls
  `reveal(section)` when it opens
  [`lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.cards(of:)`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.settling(_:)`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:View.clippedWithRoom(under:)`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-15, the improvements round: the folds):
  one more `@State`, `frameAfter = FrameAfter()` (`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter`,
  [Layout](../../../Core/UI/Layout/EGM.md)). The column of `sections(of:revealing:)` wears `.cardsSettle(on:
  [packs.listings.map(\.id)] + agenda.cards + viewModel.foldedCards(in: agenda))`: the ids of the cards each folding
  section draws, section by section, join the value the column settles on
  (`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:foldedCards(in:)`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `reveal(_ section: FoldedSessions, on page: ScrollViewProxy)`:
  where `motion.allowsMovement` is false it is `page.scrollTo(FirstFoldedCard(section: section))`, at once and inside
  no animation; otherwise it is `frameAfter.run { … }`, whose work returns unless `viewModel.fold(of: section).isOpen`
  and then calls `page.scrollTo(FirstFoldedCard(section: section))` inside `withAnimation(.cardsSettle)`
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)`,
  `lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.sections(of:revealing:)`].
- `[lily/Features/Coaches/Views/RequestSheetPresenter.swift:View.requestSheet(of:content:)]` (2026-12-16, the
  improvements round: the request's sheet): a new file. `func requestSheet<Standing: RequestSheetStanding>(of host:
  RequestSheetHost<Standing>, @ViewBuilder content: @escaping (Standing) -> some View) -> some View` applies the
  private `RequestSheetPresenter<Standing: RequestSheetStanding, Sheet: View>: ViewModifier` (`host`, `sheet:
  (Standing) -> Sheet`), whose body is `content.sheet(item: Binding(get: { host.presented }, set: { if $0 == nil {
  host.dismissed() } }), onDismiss: host.sheetGone, content: sheet)`. The host is another directory's
  (`lily/Features/Coaches/State/RequestSheetHost.swift:RequestSheetHost`, [`../State/EGM.md`](../State/EGM.md)): the
  views of this directory read its `presented`, `sent` and `isHeld` and call its `finish()`, `dismissed()` and
  `sheetGone()`, and, of the pack's host, `raise(_:)`, `takeDown(outdatedBy:)` and `takeDown(goneCoach:)`; what stands
  on a sheet is a `RequestSheetStanding`
  (`lily/Features/Coaches/Interfaces/RequestSheetStanding.swift:RequestSheetStanding`,
  [`../Interfaces/EGM.md`](../Interfaces/EGM.md))
  [`lily/Features/Coaches/Views/RequestSheetPresenter.swift:RequestSheetPresenter`].
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` (2026-12-16, the improvements round: the request's
  sheet): two more modifiers, after the door's `wizardPresenter(…)` and so outside the stack's
  `.id(navigation.coachesStack)`: `.requestSheet(of: dependencies.requestSheet) { standing in CoachRequestSheet(host:
  dependencies.requestSheet, standing: standing, errorCenter: dependencies.errorCenter) }` and `.requestSheet(of:
  dependencies.packSheet) { request in PackRequestSheet(host: dependencies.packSheet, viewModel: request, errorCenter:
  dependencies.errorCenter) }`. The two hosts are the composition root's, held by `CoachDependencies`
  (`lily/App/AppDependencies+CoachRequest.swift:requestSheet`,
  `lily/App/AppDependencies+CoachRequest.swift:packSheet`, [App](../../../App/EGM.md)).
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-16, the improvements round: the
  request's sheet): `init(host: SessionRequestSheetHost, standing: SessionRequestStanding, errorCenter: ErrorCenter)`.
  The sheet keeps `host`; its `viewModel`, still a `@Bindable` `CoachScheduleViewModel`, is `standing.form`, its
  `request` is `standing.request`, its `format` is `SessionTimeFormat(calendar: standing.form.calendar)`, and `height`
  starts as `RequestSheetHeight(offersPackChoice: standing.form.offersPackChoice)`
  (`lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestStanding`,
  `lily/Features/Coaches/State/RequestSheetHost+Sessions.swift:SessionRequestSheetHost`). `isSent` is `host.sent !=
  nil`; `page` is `RequestSentPage(model: sent, format: format) { host.finish() }` while `host.sent` is set and `form`
  otherwise; the lock is `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting ||
  host.isHeld)`; and `dragged(to:)` is `if height.dragged(to: stand, sent: isSent, held: host.isHeld) { host.finish()
  }`. The form, its submit, Cancel (`dismiss()`), the detents and `raise()` are as the entries above have them
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.page`,
  `lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)`].
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet]` (2026-12-16, the improvements round: the
  request's sheet): `PackRequestSheet(host: PackRequestSheetHost, viewModel: PackRequestViewModel, errorCenter:
  ErrorCenter)`, memberwise, still reading `\.dismiss` for Cancel. `isSent` is `host.sent != nil`; `page` is
  `PackRequestSentPage(pack: sent) { host.finish() }` while `host.sent` is set and `form` otherwise; the sheet wears
  `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting)` and no `.onDisappear`. The file
  extends `View` no longer: `packRequestSheet(_:following:errorCenter:)` is removed
  (`lily/Features/Coaches/State/RequestSheetHost+Packs.swift:PackRequestSheetHost`).
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView]` and
  `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations]` (2026-12-16, the improvements
  round: the request's sheet): `init(viewModel: CoachScheduleViewModel)`. The page holds no `ErrorCenter`, its body
  makes no `@Bindable` of the view model and presents no sheet. The bar's "Continue" still calls
  `viewModel.beginRequest()`, and it is the view model that raises the sheet, on the host it was made with
  (`lily/Features/Coaches/Interfaces/RequestSheetRaising.swift:RequestSheetRaising`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The destination builds the page as `CoachScheduleView(viewModel:
  dependencies.makeCoachScheduleViewModel(for: destination))`
  (`lily/App/AppDependencies+CoachRequest.swift:makeCoachScheduleViewModel`).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView]` (2026-12-16, the improvements round: the request's
  sheet): the `@State` `packRequest` and the `.packRequestSheet(…)` modifier are gone. The private
  `askForPack(_:of:from:)`, after the guest's check and its log line, calls
  `dependencies.packSheet.raise(dependencies.makePackRequestViewModel(coach: coach, offer: offer, pack: pack))`; the
  body wears `.onChange(of: viewModel.coach) { _, fresh in dependencies.packSheet.takeDown(outdatedBy: fresh) }`; and
  its `.onChange(of: viewModel.isGone)`, once the coach is gone, calls `dependencies.packSheet.takeDown(goneCoach:
  viewModel.coachID)` and then `dismiss()`
  (`lily/Features/Coaches/State/RequestSheetHost+Packs.swift:takeDown(outdatedBy:)`,
  `lily/Features/Coaches/State/RequestSheetHost+Packs.swift:takeDown(goneCoach:)`,
  `lily/App/AppDependencies+PlayerPacks.swift:makePackRequestViewModel`)
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack(_:of:from:)`].
- `[lily/Features/Coaches/Views/SessionsLandingReveal.swift:View.landingShows(_:on:then:)]`,
  `[lily/Features/Coaches/Views/SessionsLandingReveal.swift:View.landingPlace(_:)]` and
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.landedSection(in:)]` (2026-12-16, the improvements
  round: the request's sheet): a new file. `landingPlace(_ section: SessionsLandingSection)` lays, in a `.background`,
  a `Color.clear` wearing `.id(section)` and `.padding(.top, -DesignTokens.Spacing.md)`. `landingShows(_ section:
  SessionsLandingSection?, on page: ScrollViewProxy, then shown: @escaping () -> Void)` applies the private
  `SessionsLandingReveal: ViewModifier`, which reads `\.motion`, holds a `FrameAfter` of its own as `@State`, and
  wears `.onChange(of: section, initial: true)`: for a section that is not `nil` it runs, in the next drawn frame,
  `shown()` and then `page.scrollTo(section, anchor: .top)`, inside `withAnimation(.cardsSettle)` only where the
  section is another than the one before and `motion.allowsMovement`. In `MySessionsView` the private `agenda` puts
  `.landingShows(landedSection(in: agenda), on: page, then: dependencies.navigation.coachesRequestShown)` on what
  `sections(of:revealing:)` returns, inside the `ScrollViewReader`; `landedSection(in:)` is
  `dependencies.navigation.coachesLandedFor?.section(waiting: agenda.waiting, packs: packs.listings.map(\.id))`;
  `MyPacksSection` wears `.landingPlace(.packs)` and the section of the sessions that wait `.landingPlace(.waiting)`
  (`lily/Features/Coaches/Models/SentRequest.swift:SentRequest.section(waiting:packs:)`,
  `lily/Features/Coaches/Models/SentRequest.swift:SessionsLandingSection`, [`../Models/EGM.md`](../Models/EGM.md);
  `lily/Core/Navigation/AppNavigation.swift:coachesLandedFor`,
  `lily/Core/Navigation/AppNavigation+Coaches.swift:coachesRequestShown`,
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md))
  [`lily/Features/Coaches/Views/SessionsLandingReveal.swift:SessionsLandingReveal`].
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView]` (2026-12-18, the fixes before the merge):
  `init(viewModel:dependencies:)` is unchanged. The view reads `\.scenePhase` and has a private `struct Occasion:
  Hashable` (`version: Int`, `isActive: Bool`) with the private `occasion`, made of `dependencies.coachChanges.version`
  and `scenePhase == .active`. `body` takes the occasion once and wears `.task(id: occasion) { guard occasion.isActive
  else { return }; await viewModel.loadIfStale() }` in the place of `.task(id: dependencies.coachChanges.version)`. The
  sheets, the alert and the content are as they were
  [`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.occasion` (gone by 2026-12-26: the read is
  `taskWhileActive(for:)` on `coachChanges.version`, the occasion a modifier's),
  `lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]` (2026-12-18, the fixes before the merge): the view
  reads `\.scenePhase`. The private `CallerKey` has a third property, `isActive: Bool`, which `callerKey` sets from
  `scenePhase == .active`; `body` takes the key once and wears `.task(id: callerKey) { guard callerKey.isActive else {
  return }; await loadCallerIfStale() }`. The change of pane is `.onChange(of: navigation.coachesSegment) { _, pane in
  filterForm.paneChanged(to: pane); if pane != .coaching { coaching.paneLeft() } }`, and a new `.onChange(of:
  navigation.coachesLanding) { coaching.paneLeft() }` stands beside it. `init`, the toolbar, the list's task and
  `loadCallerIfStale()` itself are unchanged [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.callerKey`,
  `lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-18, the fixes before the merge): the
  view reads `\.scenePhase`. `PacksKey` is a private type of the file, declared after the view, with `userID: String?`,
  `version: Int` and the new `isActive: Bool` (it was nested in the view, with the first two); `packsKey` sets
  `isActive` from `scenePhase == .active`, `body` takes the key once, and the overview's content wears `.task(id:
  packsKey) { guard packsKey.isActive else { return }; await loadPacks() }`
  [`lily/Features/Coaches/Views/MySessionsView.swift:PacksKey`,
  `lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.packsKey`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar]` and
  `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView]` (2026-12-18, the fixes before the merge):
  the bar has one more property with a default, `var isHeldBack = false`, and its button is `.disabled(start == nil ||
  isHeldBack)`. The schedule passes `note: barNote` and `isHeldBack: viewModel.awaitsItsRequest`. `barNote`, private,
  replaces `packNote`: `AppBranding.Coaches.Schedule.requestOut` ("Your request is still being sent") while
  `viewModel.awaitsItsRequest`, else the pack's line as before. The New time page passes neither
  [`lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.proceed`,
  `lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.barNote`,
  `lily/Config/AppBranding+CoachBooking.swift:AppBranding.Coaches.Schedule.requestOut`].
- `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.Words]` (2026-12-18, the fixes before
  the merge): `nonisolated struct Words: Equatable` with `title`, `caption` and `done`, made by `init(for pack:
  SessionPack)`. For a pack the person who asked can close (`pack.canClose(as: .booker)`): `PlayerPacks.alreadyYours`
  ("You already have this pack"), `PlayerPacks.left(pack.remaining, of: pack.sessions)` (since the same day, after the
  last review: `MyPackListing(pack)?.countLine`, which is that line while a session is left and
  `PlayerPacks.noneLeft`, "No sessions left", when none is) and `PlayerPacks.sectionTitle` ("My packs"). For any
  other: `AppBranding.Coaches.RequestSent.title`, `PlayerPacks.approval(pack.shownCoachName)` and `AppBranding.done`.
  The page's `body` is `RequestSentFrame(title: words.title, caption: words.caption, identifier: packRequestSent,
  doneTitle: words.done, onDone: onDone) { summary }`; `init(pack:onDone:)`, `summary` and `standing` are unchanged
  [`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.body`,
  `lily/Config/AppBranding+PlayerPacks.swift:AppBranding.Coaches.PlayerPacks.alreadyYours`].
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentFrame]` (2026-12-18, the fixes before the merge): two
  more properties with defaults, `var title = AppBranding.Coaches.RequestSent.title`, before `caption`, and `var
  doneTitle = AppBranding.done`, before `onDone`. The header is `DetailTitle(title: title, caption: caption)` and the
  button `Button(doneTitle, action: onDone)`, under `requestSentDone` as before. A session's `RequestSentPage` passes
  neither.
- `[lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachCover]` (2026-12-22, photos): `CoachCover(photo:
  CoachPhoto, total: Int, topInset: CGFloat, width: CGFloat, onOpen: () -> Void)`; `ViewedCoachPhoto: Identifiable, Hashable { place:
  Int }`; `View.coverBarTitle(_ title: String, hasCover: Bool)`; `CoachPhotoStrip(photos: [CoachPhoto], onOpen: (Int)
  -> Void)`; `View.coachPhotoViewer(of coach: Coach?, viewing: Binding<ViewedCoachPhoto?>, canReport: Bool, report:
  @escaping (ReportTarget) -> Void)`. Identifiers: `coach-page-cover`, `coach-page-photo-<place>`
  [`lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoStrip`,
  `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:View.coachPhotoViewer(of:viewing:canReport:report:)`].
- `[lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid]` (2026-12-22, photos): `CoachPhotoGrid(model:
  CoachPhotosModel, showsFreePlaces: Bool = true, onAdd: ((PhotoSource) -> Void)?)`; `enum PhotoSource { case
  library, camera }`. Identifiers: `coach-photo-tile-<place>`, `coach-photo-retry-<place>`, `coach-photo-cover`,
  `coach-photo-make-cover`, `coach-photo-remove`, `coach-photos-add`, `coach-photos-library`, `coach-photos-camera`.
- `[lily/Features/Coaches/Views/CoachPhotosScreen.swift:CoachPhotosScreen]` (2026-12-22, photos):
  `CoachPhotosScreen(model: CoachPhotosModel, open: (CoachPhotoStep) -> Void)`. Identifiers: `coach-photos-page` (a
  container), `coach-photos-count`.
- `[lily/Features/Coaches/Views/CoachWizardPhotoPages.swift:CoachPhotosStepPage]` (2026-12-22, photos):
  `CoachPhotosStepPage(wizard: CoachWizardModel, onCancel: () -> Void)` and `CoachWizardPhotoSource(wizard:
  CoachWizardModel, step: CoachWizardStep)`.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.page(_:topInset:width:)]` (2026-12-22, photos): no
  signature of `CoachPageView` changed. New private state `viewing: ViewedCoachPhoto?`, the private
  `page(_:topInset:width:)` and `reportTitle(for:)`. `CoachHero` reads two more things of its coach, the circle's photo
  and whether a cover stands behind it; both its initialisers are as they were
  [`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.reportingPhoto(_:)]` (2026-12-22, the
  follow-up): `func reportingPhoto(_ action: (() -> Void)?) -> CoachHero`, a copy of the hero whose circle can be
  held to report the photo in it; `nil`, the default, offers nothing. The circle wears the file's private
  `ReportablePhoto: ViewModifier` (`onReport: (() -> Void)?`). Identifiers: `coach-page-avatar` (the circle while
  a report is on offer) and `coach-page-avatar-report` (the hold menu's item). `CoachPageView` wires it in its
  private `hero` and titles the sheet in `reportTitle(for:)`
  [`lily/Features/Coaches/Views/CoachPageSections.swift:ReportablePhoto`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.hero`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.photosRow]` (2026-12-22, photos): a
  private row of `CoachingProfileView`, identifier `coach-photos-row`; `CoachDestinationsModifier` registers
  `CoachingDestination.photos` and one more `navigationDestination(for: CoachPhotoStep.self)`, whose page is the
  private `CoachPhotoSourcePage(step:model:navigation:)`; `CoachWizardView`
  routes the three new steps [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.photoPage(_:)`,
  `lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.page(for:onCancel:)`].

## Invariants

- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]`: the Coaches tab has one stack, and its root
  alone registers destinations. Beside the coach destinations it knows the group and event screens, because a
  coach's chat is pushed on this stack and a chat leads on to profiles, groups and games; since 2026-12-07
  (slice Y4) the Coaching pane's cards push a person's profile (`UserProfileDestination`, which
  `groupDestinations(dependencies:)` registers) and the chat with them on it too. Since slice Y6a that chat is a
  value on the bound path, not an item binding of the pane: the dashboard's view model hands the conversation to
  its `onConversation`, which the composition root wires to `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/Core/Navigation/AppNavigation+Coaches.swift:pushOnCoaches`; in `AppNavigation.swift` until
  2026-12-11), and `groupDestinations(dependencies:)` registers
  `ChatDestination` too; so the chat counts in `coachesPath`, by which the bar's fade and a landing judge whether
  the root is on top. Since 2026-12-11 what My sessions opens is on that path the same way: its view model
  appends the session's page (`SessionDestination`) and the conversation with a session's coach
  (`ChatDestination`) through `pushOnCoaches`, and the pane's own cards push `SessionDestination` by value.
  Since 2026-12-11 (Phase 2) so are the conversations a coach's page and a session's page open (their entries
  below), which were item pushes of those views until then: every chat opened from this directory's screens
  is an entry of `coachesPath`. The
  tab bar fades with the bound path's depth, as on the other tabs' stacks.
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` (2026-12-07, slice Y5): the stack's identity
  is `navigation.coachesStack`, which `AppNavigation.showCoaches(_:)` moves only when the landing left pushed
  pages behind ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). Such a landing gets a new
  stack, whose root comes up at rest under its large title: a root whose scroll view is replaced under a pushed
  page would come back with the title it was left with, small over a list at its top. The identity is applied
  after `.animatesTabBar(depth:)`, so the bar's fade is made again with the stack: a bar the old stack's pushed
  page hid would stay hidden under a fade that is kept. A landing from the root itself (nothing pushed) keeps
  the stack and only replaces the root's scroll view (the next entry).
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`: the picker draws only while `segments.count
  > 1`; since 2026-12-07 (slice Y3) `CoachesSegment.offered(isCoach:)` answers `find` and `mySessions` for every
  caller, a guest too, so it draws for everyone, and since slice Y4 it answers `coaching` as well while
  `dependencies.myCoach.isCoach`. The filter button is in the toolbar
  only on the `.find` segment. A segment that is no longer offered is replaced by `.find`
  in `.onChange(of: segments)`, so the root is never without a pane: since slice Y4 that is what happens to a
  caller on Coaching whose own coach is no longer held (a sign-out). `pane(_:)` and `refresh(_:)` switch on the
  segment exhaustively, so a new case does not compile until both name it. Pull to refresh reloads the visible
  pane alone: `coaches.load()` for Find, `dependencies.myBookings.reload()` for My sessions and, for Coaching,
  `coaching.reload()` beside `dependencies.myCoach.reload()` (`async let`), since the rating on the pane's week
  card (in its stats line until 2026-12-11) is the own coach's
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.refresh`]. (Since 2026-12-12, Phase 4, My
  sessions and Coaching each refresh their lists as one, through `AppDependencies.refreshMySessions()` and
  `CoachingPaneReads.refresh()`: the Phase 4 entries at the end of this section.)
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachPanePicker.body]` (2026-12-11, as
  `CoachesView.picker`, removed 2026-12-12; a view of its own since 2026-12-12, Phase 3): a pane's title
  carries the
  number of things that wait on it for the caller's answer. A segmented `Picker` takes text alone, so the count
  rides in the title: each segment reads `segment.title(waiting:)`, the plain name while nothing waits and
  "Coaching · 2" otherwise ([`../Models/EGM.md`](../Models/EGM.md)). Until 2026-12-12 what waited was the
  root's private `waiting(on:)` (removed 2026-12-12),
  exhaustive over the segment: `coaching.waitingCount` for `.coaching`, the requests the coach can still answer
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and 0 for `.find` and `.mySessions`, which counted nothing.
  Since 2026-12-12 (Phase 3) the numbers are `CoachPaneCounts`', which the root builds as the private `counts`:
  on My sessions the new times the caller's coaches proposed and the caller has yet to answer, read off
  `dependencies.myBookings`; on Coaching the requests and the new times clients proposed, read off the
  dashboard view model the root keeps; Find counts nothing. A title asks the backend nothing: both lists are
  the ones the caller's task below keeps fresh, so a count stands while another pane shows, once its list was
  read. The titles are drawn against the minute: the picker stands in a `TimelineView(.everyMinute)` and
  counts at `timeline.date`, the clock the Coaching pane is drawn on, so a request whose start passes and a
  proposed time that has passed leave the title at the minute they leave the pane's "To answer". The titles
  are worded in the picker's own `body` (`counts.title(of:at:)` per segment, the plain `segment.title` where
  the dictionary holds none), so the lists the numbers are read off are observed where they are read
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.counts`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-07): the panes share the root's
  one scroll view, and that scroll view's identity is `navigation.coachesLanding`. A landing asked for from
  elsewhere (`AppNavigation.showCoaches(_:)`, where a request just sent takes the caller and, since slice Y4,
  where the finished become-a-coach flow and a tap on a requested half hour of the coach's schedule do,
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)) moves the count, so the root gets a new
  scroll view and the pane landed on shows from its top, however far the pane before it was scrolled. A pane
  picked on the root's own picker, the fallback and "Find a coach" in My sessions move no landing and keep the
  scroll view. Since slice Y5 a booking notice lands here the same way (the inbox card, the push and the chat's
  request card, through `BookingNoticeOpener`, [`../Services/EGM.md`](../Services/EGM.md)); since 2026-12-11
  that landing, and the one from Home's card of the next session, leaves the session's page as the one page
  over the pane (`AppNavigation.showCoaches(_:pushing:)`), so the pane landed on is what Back leads to. Since
  2026-12-11 the profile's row into coaching lands here too: on Coaching for a coach, and on Find for a caller
  who is none, with the flow asked for (`AppNavigation.requestCoachWizard()`, which the tab's door takes).
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-07, slice Y5): a landing also asks
  the shell to keep the tab bar whole (`AppNavigation.keepsTabBarWhole`, which `MainTabView` turns into
  `tabBarMinimizeBehavior(.never)`), since a bar the list before had minimised would stay a circle over a root
  at rest. The root gives that up at the user's next scroll: `.onScrollPhaseChange` calls
  `navigation.letTabBarMinimize()` when the phase becomes `.interacting`, and for no other phase, so a scroll
  the system makes (the new scroll view settling) lets nothing go. The call is a no-op while nothing is kept.
  The modifier stands before `.id(navigation.coachesLanding)`, so each landing's scroll view carries its own.
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` (2026-12-11; as
  `CoachesView.becomeCoach` and `CoachesView.wizardDismissed`, both removed 2026-12-11, since 2026-12-07,
  slice Y4): the ways into coaching are the tab's, not the root's. The tab owns one `CoachDoor`
  ([`../State/EGM.md`](../State/EGM.md)) as `@State`, made once in `init`, above the stack's identity and above
  both of the presenter's hosts: a landing that replaces the stack (`coachesStack`) makes the root again but
  neither the door nor the flow it holds, so a flow that is up stays up over the new stack, and a width-class
  change mid-flow re-hosts the same flow. The root is handed the door and only draws it: Find gets
  `door.placement`, `door.open` and `door.putCardAway` (`CoachesView.pane`), and the root presents nothing. What
  a tap comes to is the door's rule, as it was the root's: a guest gets `sheet = .signIn` and no flow, a caller
  who is a coach by now `navigation.coachesSegment = .coaching`, a caller the backend answered is none a new
  `CoachWizardModel` (the door's `makeWizard`, `dependencies.makeCoachWizardModel()`) and `sheet = .wizard`;
  new with the door, an ask that cannot be answered at once is kept (a guest's through the sign-in, a
  signed-in caller's until the backend has said whether they are a coach), and an ask made on the profile's
  row (`AppNavigation.requestCoachWizard()`) is taken here. The tab's part is three calls. `.onChange(of:
  door.occasion, initial: true)` runs as the tab appears and whenever anything an ask is judged by changes:
  first `door.recall()` inside `withoutAnimation`
  (`lily/Core/UI/Layout/WithoutAnimation.swift:withoutAnimation`), so what the device kept of the caller's "Not
  now" is read here and never by Find as it draws, and the card or the row it settles is no arrival for Find
  to animate; then `door.settle()`. The presenter is `wizardPresenter(item: $door.sheet, onDismissed:
  door.sheetDismissed, ...)`: the body reads `door.wizard` into a local before it builds the presenter's
  closure, so the body runs again when the model is set, or the cover would be built from the closure of a
  body that never saw it. `door.sheetDismissed` runs on a real dismissal alone (the presenter's rule): with a
  flow it calls the model's `noteClosed()` and drops it; after the sign-in sheet it keeps or drops the ask.
  `CoachesSheet.isWizard` is what lets the presenter put the flow on a full-screen cover on a compact
  width and in a form sheet elsewhere, and leave `signIn` to the sheet
  [`lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.pane]` (2026-12-07, slice Y4): the Coaching pane's
  view model is the root's `@State`, made once with the root, so the pane keeps its list across a change of
  pane, the root's pull to refresh reaches it and, since 2026-12-11, the pane's title can count its requests
  (since 2026-12-12, Phase 3, what waits on it: the requests and the new times clients proposed).
  Since slice Y5 a landing that replaces the tab's stack
  (`coachesStack`) makes the root anew, and this view model with it; the pane then loads through its own task.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale]`: since 2026-12-08 (slice Y7)
  the root keeps fresh through two tasks, each with a key of its own; until then one task, keyed by one
  `LoadKey` (the user's id, the coach-changes version, the filter's sport), ran one `loadIfStale()` for the
  list, the bookings and the own coach together. The caller's task runs once per `CallerKey` (the signed-in user's id,
  `dependencies.coachChanges.version`; since 2026-12-18, the fixes before the merge, also whether the scene is active,
  and the run returns at once while it is not: the entry of that date): a new caller or a change to anything of coaches
  starts
  another. The caller's bookings and own coach are theirs alone, so they wait for
  `dependencies.sessionController.restore()` and then load side by side (`myBookings.loadIfStale()`,
  `myCoach.loadIfStale()`), skipped when the task was cancelled meanwhile; whether either then asks the backend
  is its store's rule ([`../State/EGM.md`](../State/EGM.md)). Since 2026-12-11 the same run then reads a
  coach's requests ahead of the pane, for the count in its title: unless the task was cancelled, the caller is
  no coach or Coaching is the pane on screen, it calls `coaching.preload()`, the pane's own read made quietly
  (a failure is logged and told by the popup only once the pane is looked at; whether it asks the backend at
  all is the view model's freshness rule, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). On screen the pane
  reads its list itself (`CoachingDashboardView`'s task), so the run leaves it alone there. Since 2026-12-12
  (Phase 3) the same two lists carry both titles' numbers: the caller's bookings this run loads are what My
  sessions' title counts, and the coach's bookings `coaching.preload()` reads hold the proposals the Coaching
  pane's title counts beside the requests; no read was added for either. The list's task
  runs once per `ListKey` (whether
  `navigation.coachesSegment` is `.find`, `dependencies.coachChanges.version`, `coaches.filter.sport`): Find
  coming on screen, a change to anything of coaches while it is, or another sport in the filter starts another.
  The list is anyone's and starts at once, the position first (`coaches.loadIfStaleNearTheUser()`), but only
  while Find is the pane on screen: on any other pane the run returns before it asks, so a booking made or
  answered on My sessions or Coaching costs no read of a list nobody is looking at, and the list catches up
  when Find shows again (the key's `showsFind` turns, and the list's own freshness rules decide). The two tasks
  wait for nothing of each other: the list does not wait for the pool, and the caller's loads do not wait for
  the position [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadListIfStale`,
  `lily/Features/Coaches/Views/CoachesView.swift:CoachesView.callerKey`,
  `lily/Features/Coaches/Views/CoachesView.swift:CoachesView.listKey`].
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.content]`: the search field is drawn through
  every state (since 2026-12-11 under the door's card while that stands, the next entry);
  what stands under it follows `viewModel.state` ([`../Models/EGM.md`](../Models/EGM.md)): `.list`
  the cards, then the quiet way into coaching; `.loading` a `LoadingSpace` ([Components](../../../Core/UI/Components/EGM.md):
  nothing to see, the footprint a spinner had, "Loading" for VoiceOver; a `ProgressView` until 2026-12-10);
  `.failed` `EmptyStateView.loadFailed` with
  the title and body of `ErrorMessageMapper.message(for: .coachesUnavailable)`, the list route's fallback copy
  whatever error the popup named, and no button (the retry is the root's pull to refresh); `.empty` the plain
  empty state (`Find.emptyTitle`, `Find.emptyMessage`), then the quiet way into coaching; `.nothingMatches` an
  empty state whose action (`Find.showAll`) runs `viewModel.showEverything`. The quiet way into coaching, the
  row, draws only while `door == .row` (2026-12-11; while `offersCoaching` until then), and never under the
  loading, the failed or the nothing-matches state. Since 2026-12-07
  (slice Y4) it is a row
  with an action, not a link: the view decides nothing about who may coach, it calls `onBecomeCoach` and the
  tab's door (the root until 2026-12-11) opens the flow or the sign-in sheet
  [`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.becomeCoach`].
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.showsCard]` (2026-12-11): where the door
  stands is the caller's answer, `door: CoachDoorPlacement` ([`../Models/EGM.md`](../Models/EGM.md)), which the
  root reads from `CoachDoor.placement` ([`../State/EGM.md`](../State/EGM.md)): `.hidden` draws neither card
  nor row (a coach, a signed-in caller the backend has not yet answered is none, and a caller the device was
  not yet asked about), `.card` the card first, over the search field, `.row` the quiet row under the list;
  never both, so `coachBecome` is on one control at a time. Since slice Y6a what the placement rests on is
  `CoachProfileStore.offersBecomingCoach(signedIn:)`: true for a guest (who
  signs in first) and for a signed-in caller the backend has answered is no coach (`hasLoaded && !loadFailed &&
  !isCoach`), so no door is drawn while that read is out or has failed, when the caller may be a coach this
  device has not heard of (until then the row drew for everyone but a known coach, `!isCoach`; from slice Y6a
  until 2026-12-11 the root handed the answer in as `offersCoaching`). The card stands in the states the row
  stands in, `.list` and `.empty`, and in no other (`showsCard`), so neither is drawn under the loading, the
  failed or the nothing-matches state. The card comes and goes over the field under
  `.animation(motion.allowsMovement ? .arrival : nil, value: showsCard)` on the view's stack: the field and the
  list move for it on the arrival clock and stand at once where movement is off. "Not now" calls `onNotNow` and
  nothing else: the door stores the answer and answers `.row` from then on, so the card leaves and the row is
  under the list.
- `[lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard.body]` (2026-12-11): the accent is on the
  mark, beside the ink: the coaches glyph wears `Color.lilyAccent` and is hidden from accessibility, the title
  is ink and the line `.secondary`. The two buttons stand side by side while they fit and one under the other
  otherwise (`ViewThatFits(in: .horizontal)`: a longer language, the largest type sizes); both are fitted
  capsules at the regular control size, the start prominent, "Not now" glass in ink. The start keeps the
  door's own identifier, `coachBecome`, the one the quiet row carries once the card is put away, so a walk
  finds the door by one name wherever it stands; the card itself is `coachDoorCard` and "Not now"
  `coachDoorNotNow`. `.accessibilityElement(children: .contain)` precedes the card's identifier. The card
  decides nothing: it calls `onStart` or `onNotNow`
  [`lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard.buttons`].
- `[lily/Features/Coaches/Views/CoachDoorCard.swift:CoachDoorCard.body]` (2026-12-20, the redesign): the card
  speaks to someone who has not thought of coaching here: a question ("Are you a coach?"), what a coach's page
  does for them in two sentences, the start of the flow ("Become a coach") and "Not now". Everything is centred:
  the mark beside the question (a `Label` in the card's title font; over it at first, which made the card 209 pt
  tall against 145 before, so it moved the same day), the words, then the buttons; the accent stays on the mark,
  beside the ink, and the mark is hidden from accessibility. The buttons are a card's (`CardButtonsRow(alignment: .center)`, the start
  `lilyCardButton(.primary)`): side by side while they fit, one under the other, centred, where they do not.
  What stood on 2026-12-11 still holds: the start keeps `coachBecome`, the card is `coachDoorCard`, "Not now"
  `coachDoorNotNow`, `.contain` precedes the card's identifier, and the card decides nothing. The quiet row
  under the list keeps the door's own name ("Coach on iskra", `Find.becomeTitle`) and the profile's row that
  name over `Door.message`, neither of which this card shows any more
  [`lily/Config/AppBranding+CoachDoors.swift:AppBranding.Coaches.Door.cardTitle`,
  `AppBranding.Coaches.Door.cardMessage`].
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard.header]` (gone by 2026-12-26: the header is drawn in `body`,
  through `InitialsBeside`): the avatar stands beside the name, the
  headline and the rating (an `HStackLayout`), and over them at the accessibility type sizes
  (`typeSize.isAccessibilitySize`: a `VStackLayout`), where a column beside a fixed circle would hold two words a
  line; one `AnyLayout`, so the card keeps its views across the change.
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard.nextFree]`: the accent is on the glyph
  (`DesignTokens.Symbols.game` in `Color.lilyAccent`) and the line beside it is in `Color.lilyInk`; the distance
  is `.secondary` and draws only when given. `facts` is a `ViewThatFits(in: .horizontal)`: the two on one line,
  or the distance under the next free start where they do not fit.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body]`: the tap calls
  `viewModel.filterPanelOpened()` before it presents the sheet. The glyph is `DesignTokens.Symbols.filterActive`
  while `viewModel.filter.isActive` and `Symbols.filter` otherwise, and the same fact is the button's
  `accessibilityValue` (`AppBranding.Events.Filter.activeValue` / `inactiveValue`), the only cue VoiceOver gets.
  The sheet wears the plain `lilyFormSheet()` and mounts `.errorPopup(errorCenter)` itself: a sport picked in it
  reloads the list from the root's task, and the root's popup would be drawn behind the sheet.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: every change applies at once through
  `viewModel.updateFilter`; the submit only closes the sheet (`onDone`). The submit reads
  `Copy.show(viewModel.visibleCoaches.count)`, and `Copy.showPending`, which promises no number, while
  `viewModel.awaitsAnswerForSport`. Reset shows only while `viewModel.filter.isActive` and runs
  `viewModel.clearFilter()`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.form]` (2026-12-07, slice Y5): the submit
  stands in exactly one place, by the private `submitsInForm` (`typeSize.isAccessibilitySize ||
  layoutMode.isRegular`). While it is false (a compact width below the accessibility type sizes) the submit is
  pinned under the form (`pinnedSubmit` in
  the screen's `.safeAreaInset(edge: .bottom)`, in the screen's margins and a `readableColumn()`), and the three
  sliders share one section so the whole form shows above it at rest. At the accessibility type sizes
  (`typeSize.isAccessibilitySize`) the form is taller than the screen and a pinned submit would stand over its
  rows: the inset is empty and the same button is the form's last row, a section of its own without row insets
  or a row background, so it scrolls with the form. Since 2026-12-08 (slice Y6b) the same holds on a regular
  width (`layoutMode.isRegular`, the window's size class, never the device) at every type size: the form sheet
  there is shorter than the form, and the pinned submit stood over the weekday chips. A compact width draws as
  before. The button, its title and its identifier
  (`coachFilterSubmit`) are the same in both places
  [`lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.submit`,
  `lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.pinnedSubmit`].
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.dayChips]` (2026-12-07, slice Y5): the
  weekday chips wrap without row spacing, since their hit areas keep the lines apart, and with
  `DesignTokens.Spacing.sm` between rows at the accessibility type sizes, where the type outgrows them.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.sportChips]`: one sport at a time, since
  the backend takes one `type`: the picker is handed the chosen sport as a set of one, a tap on the chosen sport
  lifts it and a tap on another replaces it; "Any sport" sets `sport = nil`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.distanceChoice]`: without
  `viewModel.userLocation` the slider is replaced by `AppBranding.Events.Filter.locationUnavailable`, since the
  criterion cannot be judged. With one, the slider runs over `AppConfig.Coaches.Filter.distanceRangeKilometers`
  in `distanceStepKilometers`; its far end stands for anywhere (`maxDistanceMeters = nil`, read as
  `Copy.anyDistance`), a stored radius beyond the range shows at the far end, and any other position is written
  in meters and read back through `Measurement.roadText()`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.priceChoice]`: the row is always drawn,
  and a slider in it is always one that moves (2026-12-07, slice Y6a; until then a list without a scale drew a
  disabled slider at rest). With a `viewModel.priceScale` the slider runs over `scale.range` in `scale.step`,
  standing on `scale.position(of: filter.maxPrice)` and writing `scale.cap(at:)`, and the row's text is the
  cap's `text`, or `Copy.anyPrice`. The scale is `CoachPriceScale.init?(coaches:currencyCode:cap:)` over the
  list, the user's currency and the cap in force ([`../Models/EGM.md`](../Models/EGM.md)): a cap in that
  currency is always on the scale, so the slider can show and move it whatever the list holds, and a list at
  one price runs from nothing up to it. Without a scale (no coach on the list is priced in the user's currency
  and no cap is set in it) there is no slider: the row is `Copy.priceUpTo` over
  `Copy.noPrices(in: viewModel.priceCurrencyCode)` ("No coach here lists prices in ...") in the caption font and
  `.secondary`, as the distance row says why without a position; the two texts are one accessibility element
  under the slider's identifier, `coachFilterPrice`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.ratingStop]`: the rating slider counts
  stops, `0...AppConfig.Coaches.Filter.ratingFloors.count` in steps of one: stop 0 is any rating (`minRating =
  nil`, `Copy.anyRating`), stop `n` the floor at index `n - 1`; a floor the list of stops does not hold reads as
  stop 0.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.dayChips]`: multi-select through
  `CoachFilter.toggle(day:)`; "Any day" is selected while `filter.days` is empty and a tap on it empties the
  selection. The chips stand in the calendar's order (`CoachWeekdays.ordered()`), each identified by its ISO
  number.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.content]`: since 2026-12-10 the page opens on
  whatever is known of the coach. `hero` is `CoachHero(coach:)` for `viewModel.coach` (the page's own read,
  else the opener's copy, else the session's cached coach, which the view observes through the view model, so
  a coach the fetch-ahead stores while the page is open draws at once,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), else `CoachHero(intro:)` for
  `viewModel.intro` (what a booking's card knew: the name and the sports), else `nil`. With a hero the page is
  the scroll view of the hero over `sections`: the coach's sections, or while there is no coach a `LoadingSpace`
  (full width, `Spacing.xxl` above and below), or after a failed read the retry (`viewModel.loadFailed`:
  `EmptyStateView.loadFailed` with the title of `.coachesUnavailable`, the line
  `AppBranding.Groups.loadFailedMessage` and the button `AppBranding.Groups.tryAgain`; the route's own body
  names a pull to refresh the page does not have). The button runs `viewModel.retry()` in a `Task`
  (2026-12-10; `load()` before): the state goes back to `.loading`, so the retry gives way to the
  `LoadingSpace` while its read is out and comes back if it fails again, and a tap while a read is out sends
  nothing ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.retry`]. `sections` wears
  `.arrivalFade(on: viewModel.state)`
  ([Layout](../../../Core/UI/Layout/EGM.md)), so the sections fade in where they were awaited, and the hero
  wears `.animation(motion.allowsMovement ? .arrival : nil, value: viewModel.state)`
  (`lily/Core/UI/Layout/ArrivalFade.swift:Animation.arrival`, `\.motion` of
  `lily/Core/UI/Layout/MotionPreference.swift`, as the Coaching pane's slide reads it;
  a `detailMorph` until the header kept the headline's line): the headline fades into the line the header
  kept for it, on the sections' clock, so nothing under a header with a one-line headline moves when the coach
  arrives; a headline of two lines and a paused chip, which only the coach's record says, make their room on
  the same clock. Under Reduce Motion the header takes the coach's lines at once, grown where it grows, and
  the sections still fade in under it. The header is joined, not swapped. Without a hero
  (a page opened on an id alone with nothing cached) the screen is the retry in a `readableColumn()` or a
  `LoadingSpace` as before, and the whole of `content` wears `.arrivalFade(on: screenPhase)`: `viewModel.state`
  while there is no hero, `.content` from the moment there is one, so a page that opened on its header never
  cross-fades with itself and one that waited whole arrives whole
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.screenPhase`]. Until 2026-12-10 the page drew
  nothing but a `ProgressView` until `viewModel.coach` was set, which a page opened from My sessions (the id
  alone) showed as a dark screen first. The About card draws only when `coach.about` is not
  empty. The distance on the place card is `dependencies.lists.coaches.distanceText(for:)`, the position Find's
  list holds: the page asks for none of its own.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.actionBar]` (gone 2026-12-12: the bar is the view `CoachPageBar`, as this entry says where it ends): the bar's slots follow
  `DetailBarPrimary(offersAction: viewModel.booking != .none, canOpenChat: viewModel.chat != .none, canInvite:
  false)` ([Components](../../../Core/UI/Components/EGM.md)) and the bar mounts only when that is not `.none`, so
  nothing mounts on the caller's own page, for a deleted coach or before there is a coach
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-10 the buttons are `barButtons` and
  `actionBar` is those under `.animation(.arrival, value: [viewModel.chat, viewModel.booking])`
  (`lily/Core/UI/Layout/ArrivalFade.swift:Animation.arrival`), keyed on what the bar draws: the bar of a coach the
  page had to wait for fades in as the sections do, a bar whose offers change when the coach as read differs
  from the copy the page opened on (a coach who paused since) fades from one to the other, and nothing
  stands in for it meanwhile, so the caller's own page gets no empty bar
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.barButtons` (gone 2026-12-12: `CoachPageBar.swift:CoachPageBar.buttons`)]. With a booking on offer the primary is `bookButton` and the
  chat, when offered, is a `lilyGlassIconButton()` circle beside it; where no booking is offered (a coach who
  paused) the chat takes the primary slot as a prominent button labelled `DetailBarPrimaryLabel(title:
  AppBranding.People.message, systemImage: DesignTokens.Symbols.chat)` and no circle is drawn. Both forms of the
  chat are `AsyncButton`s under `coachActionChat` with the accessibility label `AppBranding.People.message`,
  running `openChat`. (Moved 2026-12-12, Phase 4: `actionBar`, `barButtons`, `bookButton`, `bookLabel` and
  `openChat` are no members of `CoachPageView` any more; the bar is the view `CoachPageBar` in
  `CoachPageBar.swift`, with the same rules, see the Phase 4 entries at the end of this section.)
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.bookButton]` (moved 2026-12-12, Phase 4, to
  `[lily/Features/Coaches/Views/CoachPageBar.swift:CoachPageBar.bookButton]`): one identifier, `coachActionBook`,
  one label, `bookLabel`, and one accessibility label, `Page.bookSession`, for both callers. While
  `viewModel.booking == .open` it is a `NavigationLink(value: CoachScheduleDestination(coach:))`, pushed on
  whatever stack the page is on; otherwise (a guest) a `Button` that asks to sign in and pushes nothing.
  `bookLabel` is a `ViewThatFits(in: .horizontal)`: the title on one line while it fits, the
  `DesignTokens.Symbols.addEvent` glyph alone otherwise (the largest type sizes), so the capsule never wraps over
  the page; the button carries the title for VoiceOver either way. `openChat` asks a guest (`viewModel.chat ==
  .signIn`) to sign in too and calls `viewModel.message()` otherwise. `askToSignIn(for:)` logs and sets
  `isSigningIn`.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]`: the chat is pushed over the page, so
  Back returns to the page: until 2026-12-11 (Phase 2) by the view, on the page's own stack through
  `chatDestination(item:dependencies:)` over the view model's `openedConversation`; since then as a value on
  the Coaches path, and the view wears no chat destination and holds no item. `viewModel.message()` hands the
  conversation to the view model's `onConversation`, which the composition root wires to
  `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/App/AppDependencies+Coaches.swift:makeCoachPageViewModel`), and the tab's root registers
  `ChatDestination` (the entry on `CoachesTab` above). So the path says what covers the page: a landing on
  this coach (`AppNavigation.showCoaches(_:pushing:)`, which is where a coach's link leads) shows the page
  without pushing it over itself only while it stands alone on the path where a landing left it, and with a
  chat over it the path has moved on, so the landing starts from the root and pushes the page anew; a
  covered page is never taken for one that stands ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). `.onChange(of:
  viewModel.isGone)` dismisses the page of a coach who is gone. The page has two sheets of its own, the sign-in
  and, since 2026-12-07 (slice Y5), a review's report, and since 2026-12-11 (Phase 2) a third on the caller's
  own page, the share sheet; the review sheet is not one of them (the shell presents
  it).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.shareAction]` (gone by 2026-12-15) (2026-12-11, Phase 2): the
  bar's share draws only while `viewModel.shareLink` is not `nil`: once a coach is on screen, and never for
  an account that is gone ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Anyone's page hands the link to
  the system's share (a `ShareLink(item: link)` labelled `AppBranding.Coaches.Share.action` with
  `DesignTokens.Symbols.share`); the caller's own (`viewModel.isOwnPage`) is a `Button` of the same title and
  glyph that sets `sharing` to `dependencies.makeCoachShareViewModel(for:)` of the coach on screen
  (`lily/App/AppDependencies+CoachShare.swift:makeCoachShareViewModel`), which presents `CoachShareSheet`
  with the QR code; where that answers `nil` no sheet comes up. The page may present the sheet because it
  stands on a tab's stack, never in a sheet. Both forms carry `coachPageShare`
  [`lily/Config/AccessibilityIdentifiers+CoachContact.swift:coachPageShare`]. (Until 2026-12-13. Since then
  the bar holds one item and one `Button` whoever the page is of, and no `ShareLink`: the round's entry
  `CoachPageView.shareItem` at the end of this section.)
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.writeReview]` (2026-12-07, slice Y5): the page
  decides nothing about who may review. `writeReview` is `nil` while `viewModel.sessionToReview` is `nil` (the
  bookings store holds no booking with this coach whose `canReview` the backend set: a guest has none, and a
  reviewed session is none), and the section then draws no "Write a review"; with a session it
  calls `dependencies.reviewPrompt.open(booking)`, which raises the shell's one review sheet for that session
  ([`../State/EGM.md`](../State/EGM.md)). The page presents nothing itself, so the sheet is the same one "Rate"
  and the prompt show. After a posted review the bookings store no longer holds a session to review and the
  button goes; the page reads its coach and reviews again because the post moved the coach-changes counter (the
  page's `.task(id: dependencies.coachChanges.version)`).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.reportAction(for:)]` (2026-12-07, slice Y5):
  answers `nil` for a review the caller may not report (`viewModel.canReport(_:)` is false: a guest, or the
  review's author), so that card has no menu; otherwise a closure that sets `reporting = .review(review)`
  (`ReportTarget.review(_:)`, [Groups Models](../../Groups/Models/EGM.md)), which presents `ReportSheet` over a
  view model titled `AppBranding.Coaches.Review.report`. `CoachReviewsView` keeps the same rule with its own
  view model's `canReport(_:)` and its own `reporting`
  [`lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.reportAction(for:)`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachStatsRow.body]`: a `ViewThatFits(in: .horizontal)`
  over two forms: the three stats side by side with `Divider`s between, each number over its caption (`column`),
  while that fits; one under the other, each caption with its number at the trailing edge (`row`), at the largest
  type sizes. Numbers (`.title2`, semibold, ink) and captions (the caption font, `.secondary`) are `fixedSize()`,
  so none is shrunk, cut or wrapped; no scale factor is used. `.accessibilityElement(children: .contain)` precedes
  the `coachStats` identifier, and the same holds for `coachPrices` and `coachReviews`; each stat, each offer
  row, each distribution bar and each review card is one combined element. The star of the rating is hidden from
  accessibility.
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection.row]`: a `ViewThatFits(in:
  .horizontal)`: the price at the trailing edge while the offer's name fits beside it on one line, under the
  length otherwise, so a long name or a large type size never squeezes the name into a column. The price is
  `monospacedDigit()` and `fixedSize()`.
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection.body]`: the pin wears the symbol of the
  coach's first sport, or `DesignTokens.Symbols.pickedLocation` for a coach without one.
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceCard.body]` (2026-12-11, Phase 2): the place
  in words, in this order: its name; under it where exactly the coach meets people there, only when
  `coach.meetingPoint` is not blank (`nonBlankTrimmed`, so a coach without one, or with spaces alone, gets no
  line); and how far it is from the user, only when `distance` is set. A coach's page draws the card over the
  map (`CoachPlaceSection`, with the distance); the flow's last look draws it alone and passes no distance
  (`CoachPreviewPage`), so the two cannot drift. The meeting point's line is `MeetingPointLine`: the words
  beside a mark of their own (`DesignTokens.Symbols.meetingPoint`), in the card's `.iconColumn`, read to
  VoiceOver as one element with what they are (`AppBranding.Coaches.MeetingPoint.spoken(_:)`, "Meeting
  point: ..."), since the mark alone says it on screen. The card stamps the line `coachPageMeetingPoint`,
  on a coach's page and on the last look alike; a session's page stamps the same view
  `sessionPageMeetingPoint` [`lily/Features/Coaches/Views/CoachPlaceViews.swift:MeetingPointLine.body`].
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.body]`: a coach with reviews
  (`rating.hasReviews`) gets `CoachRatingSummary` and the cards; one without gets a single card reading
  `Find.noReviews`. The cards draw once `hasLoaded`: the reviews handed in, then, only when `seeAll` is set, a
  `ChevronLink(value: seeAll)` reading `Page.seeAllReviews(rating.count)` under `coachReviewsSeeAll`; until then
  a `LoadingSpace` stands where the cards will (a `ProgressView` until 2026-12-10). Since 2026-12-07 (slice Y6a)
  the place has a third, failed state: while not `hasLoaded` and the caller handed an `onRetry`, "Try again"
  (`coachReviewsRetry`) stands there instead and runs it, so a first page that failed does not wait for ever;
  the summary above it is the coach's own and stays. Since 2026-12-10 the three stand in one place that wears
  `.arrivalFade(on: arrival)`, a `ListState` of `.loading` (awaited), `.content` (`hasLoaded`) or `.failed` (the
  retry is out), so the cards fade in under the summary; the cards and the link are their own `VStack` at the
  section's spacing [`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.arrival`,
  `lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.cards`]. The coach's page hands `retryReviews`, which is `nil` unless `viewModel.reviewsFailed`
  (the first page failed and no read has been sent since) and otherwise reads the whole page again
  (`viewModel.retry()` in a `Task` since 2026-12-10, `load()` before: the flag clears as the read goes out, so
  the retry gives way to the `LoadingSpace` meanwhile, and a second tap sends nothing), after which the cards
  or the retry stand as the answer says
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.retryReviews`]. Since 2026-12-07 (slice Y5)
  "Write a review" stands first in
  the section, over the summary or over the "no reviews" card alike, and only while the caller handed an
  `onWrite`; the section never asks whether the caller may review. Each card is given `reportAction(review)` as
  its `onReport`; the default answers `nil`, so a caller that passes none gets cards without a menu.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachRatingSummary.distribution]`: the bars run from five
  stars down (`AppConfig.Coaches.starsRange.reversed()`); a bar's filled width is `rating.share(of: stars)` of
  its track, in ink over a faint ink track, between the number of stars and that number's count (0 when the
  distribution holds no such index). The average and the distribution stand side by side, or stacked where the
  width does not hold both (`ViewThatFits`). The bars are ink, never the star colour: in this directory
  `Color.lilyStar` is read by the stats row's star and, since 2026-12-07 (slice Y5), by the review sheet's lit
  stars, and otherwise only by `RatingStars`.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.author]`: the author reads through
  `Tombstone.displayName(review.authorName, deleted: review.authorDeleted)`, and the avatar's initials are that
  name's. The header is a `ViewThatFits(in: .horizontal)` over three forms: the avatar, the name and the day with
  the stars at the trailing edge; the stars under them where that is too wide; and, at the largest type sizes,
  the day under the name as well, so nothing wraps mid-date. The card links nowhere.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.body]` (2026-12-07, slice Y5): the
  context menu is attached only when it offers something. With an `onReport` the card wears a menu of one entry,
  Report (`AppBranding.Coaches.Review.report` with `DesignTokens.Symbols.report`, under `coachReviewReport`),
  which runs it; without one the body is the bare card, since an empty menu would still open on a long press.
  Either way the card is one combined element under `coachReview(id)`
  [`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.card`].
- `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.body]`: the next page is asked for as the
  last card appears, and only while `viewModel.canLoadMore`. The summary is `viewModel.coach.rating`: the rating
  of the coach the destination carried until, since 2026-12-07 (slice Y5), a refresh reads the coach again with
  the first page, so the average and its bars are those of the reviews listed. Since slice Y5 the list also
  starts over by itself: `.task(id: dependencies.coachChanges.version)` runs `viewModel.refreshIfStale()` on
  every appearance and on every change to anything of coaches, which refreshes only when the counter moved
  since the list was last read ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so a review posted meanwhile
  shows and a plain return to the page asks nothing. The report is the page's one sheet.
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.layout]` (2026-12-07, slice Y3, as
  `CoachScheduleView.layout`; the picker's since 2026-12-12, Phase 3, when this rule and the two after it left
  the booking page for the view that page and the New time page both draw, word for word but for the model
  they read, a `CoachStartsPicking` where it was the page's view model, and for the top, which is whatever
  the page hands in where it was the offer): below
  the accessibility type sizes the page's top (the offer on the booking page, the session being moved on the
  New time page), the week's header and the day columns'
  head (`CoachWeekDayHeader`) stay in place and only the rows scroll, so a start far down the day still stands
  under its date. Since 2026-12-10 the head stands through every state (while the state was `.grid` alone
  before, which moved everything under it as an answer landed): it is drawn from the state's grid, else from
  `WeekGrid(span: model.week)`, the week's days without a cell ([`../Models/EGM.md`](../Models/EGM.md)),
  so the days read as off until an answer holds a start on one, and it wears `.animation(.arrival, value:
  model.state.phase)`
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.dayHeader` (gone by 2026-12-15: the picker's `head` is the top and the week's header, the column heads are the page's),
  `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPageContent.headGrid`]. At the accessibility type
  sizes the head alone would fill the screen: there the top, the
  week's header and the week scroll together and no column head is drawn, since each day carries its own date
  (`CoachWeekDaysView`). Either scroll view is `.refreshable` (`model.reload()`), and its content ends below
  its last line by the
  usual room and the height of the fade the bar's foot begins with (`DesignTokens.Layout.slotBarFade`; since
  2026-12-13 the height of the fade the rows end in above the bar, `DesignTokens.Layout.pinnedBarFadeHeight`,
  the bar having no foot), so the
  last line can be read at full strength above the bar
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.scrolling` (gone by 2026-12-15: the rows scroll in `CoachStartsPage.swift:CoachStartsRows`)]. `previousWeek` and
  `nextWeek` are `nil` where
  `model.canShowPreviousWeek` or `canShowNextWeek` is false, which turns that arrow off. (Since 2026-12-13,
  outside the accessibility type sizes, only the top and the week's header stay in place: the day columns'
  head stands with its week's page and slides with it, and what this entry and the next say of
  `model.state` holds per week, of `model.state(of: week)`; the round's entry `CoachStartsPicker.layout` at
  the end of this section.)
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.week]` (2026-12-07, as
  `CoachScheduleView.week`; the picker's since 2026-12-12, Phase 3): what stands
  under the head follows `model.state` ([`../Models/EGM.md`](../Models/EGM.md)); since 2026-12-10 `week`
  is `weekContent` wearing `.arrivalFade(on: model.state.phase)`, so one state fades into the next where it
  stands while a grid that changes in place (a start chosen) stays the view it was
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.weekContent` (gone by 2026-12-15)] (since 2026-12-13
  `starts(of: week)` is `content(of: week)` wearing `.arrivalFade(on: model.state(of: week).phase)`
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.content(of:)` (gone by 2026-12-15)]). `.loading` is a
  `LoadingSpace` (a `ProgressView` until 2026-12-10). `.grid` is the starts (`CoachWeekGridView`, or `CoachWeekDaysView` at the accessibility type
  sizes) as one container under `coachWeekGrid` (`.accessibilityElement(children: .contain)` first), then a
  `CoachGridLegend` of three items (`Schedule.free`, `Schedule.taken` and `Schedule.yourPick` in the looks
  `free`, `taken` and `chosen`) and, only while `model.showsOwnZone` (since 2026-12-13
  `model.showsOwnZone(in: week)`, judged for the week the page is of), the footnote
  `Schedule.zoneNote(format.zoneName)`. `.empty` is a plain `EmptyStateView` (`DesignTokens.Symbols.game`,
  `Schedule.emptyTitle`, `Schedule.emptyMessage`) with no button: the week's arrows stand over it. `.failed` is
  `EmptyStateView.loadFailed` titled `Schedule.loadFailedTitle` with the line
  `AppBranding.Groups.loadFailedMessage` and the button `AppBranding.Groups.tryAgain`, which runs
  `model.reload()`. Since 2026-12-12 (Phase 3) the New time page draws the same four states in the same
  words, the booking page's copy (`AppBranding.Coaches.Schedule`): a week without a start the booking could
  move to reads as a week without a free start does there.
- `[lily/Features/Coaches/Views/CoachStartsGrid.swift:CoachStartsGrid.slot]` (2026-12-07, as
  `CoachScheduleView.slot`; the picker's since 2026-12-12, Phase 3; the grid's since 2026-12-14, when the
  picker was split and `CoachStartsPicker` kept no `slot`): a `.free` cell
  is a plain-style `Button` that calls the grid's `onSelect(cell)` (the page's closure, `model.select($0)`),
  drawn in the look `chosen` while its start is the grid's own `chosen` and `free` otherwise (until 2026-12-14
  while `model.isSelected(cell)`: the grid reads the model no more, it is handed
  `week.choice(model.selectedStart)`, the chosen start where it is one of that week's, and is `Equatable` on
  it, so neither a start chosen in another week nor a page that slides draws it again), with
  `format.cellTime(start)` as its text; VoiceOver reads
  the day and the full time (`spoken`), with the selected trait on the chosen one. A `.taken` cell is no
  button: the look `taken` as one accessibility element whose label is the spoken start and `Schedule.taken`
  joined by `AppBranding.Groups.caption`. Every other case (`closed`, and the coach's own `open`, `requested`,
  `booked` and, since 2026-12-12, `proposed`, which a slots answer never holds) draws the closed dot, hidden
  from accessibility. A free and a
  taken cell are identified by `coachSlot(day:time:isFree:)`: the column (0 is the week's first day), the digits
  of the row's `wireText` and whether the start can be chosen. `isSelected(_:)` is the protocol's own: the
  cell is `.free` at the model's `selectedStart`
  (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:isSelected` (gone by 2026-12-26: a week's chosen start
  is `WeekSpan.choice(_:)` of `selectedStart`, read by the views)); since 2026-12-14 no view asks it
  (the grid compares starts, above), so a cell's look must not be wired back to it. On the New time page the start
  the session has is drawn as taken, since it is no new time, and its own half hours around it as free: that
  is the grid its view model hands the picker ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and the
  picker draws both pages' cells by one rule.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07): the request is
  the page's one sheet, presented by `viewModel.request` as its item (`BookingRequest.id`), so the sheet is up
  exactly while the view model holds a request: "Continue" raises it through `beginRequest()`, and it goes when
  the view model clears the request (a start the grid no longer offers; until 2026-12-11, Phase 2, the
  booking in hand too) or when it is
  swiped away. Since 2026-12-11 (Phase 2) the booking in hand does not clear the request: the sheet stays
  to say the request was sent (`viewModel.sent`, the entry on `CoachRequestSheet.page` below) and goes when
  Done clears the request (`viewModel.finishRequest()`) or when it is swiped away, which clears it through
  the sheet's binding; either way the request going to `nil` is what the view model leads the caller on by,
  once (since 2026-12-14 only once the sheet has gone from the screen: `.sheet(item:onDismiss:)` calls
  `viewModel.requestSheetGone()`, the entry of that date at the end of this section; superseded 2026-12-16, the
  improvements round, in whose the sheet is and who leads on: the sheet is the tab's and stands on a
  `RequestSheetHost`, the view model raises it and takes it down with its request, a request that went through
  leads the caller on under the sheet, and Done and the swipe are the sheet's leaving alone; the entry of that
  date)
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:requestSheetClosed`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A start the grid no longer offers still closes the sheet
  of a request that has not gone through, and nothing read later closes the sheet of one that has. The page
  mounts no popup of its own: a failed read is drawn by the root's mount, and while the
  sheet is up by the sheet's.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07, slice Y6a): the
  page closes itself when nothing can be asked of the coach any more. `.onChange(of: viewModel.isClosed)` calls
  `dismiss()` once `CoachScheduleViewModel.isClosed` is set
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:isClosed`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)): the coach read again turned out paused (no longer `listed`),
  which closes the page silently, for the coach's page behind to say why (its "paused" chip and no booking), or
  gone (`COACH_NOT_FOUND`), which closes it with one popup. The view model drops the choice and the request
  with it, so a request sheet that is up goes down too, and reads nothing again; since 2026-12-11 (Phase 2)
  not once a request went through, whose page and sheet stay for the caller to be done with
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The view decides nothing: it
  only pops.
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekHeader.arrow]` (2026-12-07): each arrow is a
  glass circle in ink at the regular control size over the dark underlay (the shared
  `lilyGlassIconButton(controlSize: .regular)`), disabled where its action
  is `nil`, with its direction as the accessibility label.
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.body]` (2026-12-07): seven looks since
  2026-12-12 (Phase 3; six until then), four of
  the booking page and, since slice Y4, two of the coach's own grid, three since 2026-12-12. `closed`
  is a small dot in faint ink in the middle of the frame. `free` is the label in ink on the app's glass
  (`lilyGlass(in:)`) in a rounded rectangle. `taken` is the label dimmed on a faint ink ground, both well under
  a free one's. `chosen` is the label in white and bold on `Color.lilyAccent`: the accent is the fill, never the
  text. The label is `.caption2` with monospaced digits and keeps a small inset from the cell's edge. Since
  2026-12-07 (slice Y6a) it is a `ViewThatFits(in: .horizontal)` over two forms: the time on one line at its own
  width (`fixedSize()`) while the column holds it; otherwise (the larger type sizes, where a seventh of the
  width no longer holds "09:30") the hour over the minutes, the label split at
  `AppBranding.Coaches.Schedule.clockSeparator`, each part on one line, which may shrink
  (`DesignTokens.Layout.slotLabelMinimumScale`) before it is cut; so a time is never cut to "09:…" (until then
  the one line shrank and was cut)
  [`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.text`].
  `booked` and `requested` each hand their `CoachSlotRun` to a `CoachSlotBlock`: a confirmed session's ground is
  `Color.lilyAccent` with the label in white, a waiting request's is the app's glass under an accent outline
  (`DesignTokens.Layout.slotOutline`) with the label in ink, so here too the accent is a fill or a stroke, never
  the text.
  `proposed` (2026-12-12, Phase 3) takes no label and is no block: each half hour a proposed time holds is a
  cell of its own, the glyph `DesignTokens.Symbols.newTime` in `.caption2` and `Color.lilyAccent` in the
  middle of the app's glass, under an accent outline as wide as a request's but dashed
  (`DesignTokens.Layout.slotProposedDash`, `lily/Config/DesignTokens+SessionProposals.swift`): held, and not
  agreed yet. The whole rounded rectangle takes the touch (`contentShape`)
  [`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.proposedMark`].
  The corner, the dot, the inset, the outline and the three opacities are tokens of
  `lily/Config/DesignTokens+Coaches.swift`
  ([`../../../Config/EGM.md`](../../../Config/EGM.md)).
- `[lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun.init(start:from:to:step:)]` (2026-12-07, slice
  Y4): a half hour that begins after the booking's start is `.rest`; the one at (or before) the start is
  `.first(span:)`, the span being the booking's length in steps, rounded up and never under one, so a session
  that ends inside a half hour takes it whole, as its hold does. `blockHeight(cellHeight:)` is the span's cells
  and the gaps between them (`DesignTokens.Layout.slotGap`), and zero for `.rest`. `CoachSlotBlock` draws only
  for `.first`: the caller's ground in the cell's rounded rectangle at the cell's width and the block's whole
  height, the label (`.caption2`, bold, one line, the grid's minimum scale and inset) in its middle; it reads
  its cell's size through a `GeometryReader` and so overflows down over the cells after it, which draw nothing
  of their own. The whole cell takes the touch (`contentShape(.rect)`), also where the block is another cell's
  [`lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotBlock.body`].
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView.body]` (2026-12-07): the grid draws
  only rows that hold something: one row per time of day in `grid.rows` (the times that hold a cell on any of
  the seven days; on the coach's own grid also the editor's rows, [`../Models/EGM.md`](../Models/EGM.md)), the
  seven days' cells at one height (`DesignTokens.Layout.slotRowHeight`, scaled with
  `.caption2`) and one gap (`DesignTokens.Layout.slotGap`). Since 2026-12-07 (slice Y6a) the lines are
  `grid.lines(within: editorRange)` (`lily/Features/Coaches/Models/WeekGrid.swift:lines`): wherever a row is
  more than one step (`grid.stepMinutes`) after the row before it, a `.gap` line stands between them, drawn as
  one `CoachGridGap` that names the skipped hours, so a jump in the times at the rows' edge is seen and read
  (until then such a row only got extra room above, the token `slotRowBreak`, which is gone). Without an
  `editorRange` (the booking page) there is no mark before the first row or after the last; with one (the
  coach's own grid) the hours of the range before the first row and after the last are gaps too. A start past
  the booking horizon is no cell at all: the booking page's grid is built by `WeekGrid.init(slots:span:horizon:)`,
  which leaves such starts out (drawn as taken they made the coach look booked out), so a row that held
  nothing else is not drawn and a day that held nothing else reads as off in the head. `axis`
  writes the row's time (`format.rowTime(row, on: grid.span.first)`) on the full hours and on a time off the
  half-hour grid; the half hours between stay bare, since their cells say the time. The axis is hidden from
  accessibility. What stands in a cell is the caller's: the view hands each `WeekGrid.Cell` with its day and
  row to `cell` and only frames the result. `CoachWeekDayHeader` leaves the same scaled axis width
  (`slotAxisWidth`) clear before its columns, so its columns stand over the grid's. On a grid that only shows
  what can be booked (no `onReset`) the date of a day without a single cell is `.secondary`, any other ink; on
  the coach's own grid every day can be given hours, so every date is ink
  (`[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.dateStyle(ofDay:)]`). The weekday
  and the date each keep to one line and may shrink (`slotLabelMinimumScale`) before they are cut, and a column
  that is no menu is one combined element
  [`lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.body`].
- `[lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap.body]` (2026-12-07, slice Y6a): the mark names
  the hours it stands for, from the first skipped time to the end of the last (`format.hours(from:
  range.lowerBound, to: range.upperBound.adding(minutes: stepMinutes))`, "13:30 – 16:00"), in `.caption2` and
  `.secondary` with monospaced digits, on one line at its own width, between two dashed lines in faint ink
  (`DesignTokens.Opacity.slotGapLine`, `DesignTokens.Layout.slotGapLine` and `slotGapDash`) that fill the row;
  the `DesignTokens.Symbols.gridGap` glyph stands in the axis' width, under the rows' times. Without `onExpand`
  (the booking page, where nothing is to be opened) the mark is no control, at least
  `DesignTokens.Layout.slotGapMark` tall and hidden from accessibility. With `onExpand` (the coach's own grid)
  it is a plain-style `Button` whose whole rectangle takes the touch, at least `DesignTokens.Layout.controlHeight`
  tall, with `DesignTokens.Symbols.expandRows` before the hours, the accessibility label
  `AppBranding.Coaches.Hours.showHours(hours)` ("Show ...") and the identifier `coachHoursGap(_:)` of the first
  skipped time; `CoachWeekGridView` hands it `onExpand` with the mark's own range
  [`lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap.mark`].
- `[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.column]` (2026-12-07, slice Y4):
  without `onReset` (the booking page) a column is its label alone and keeps no room for a mark. With `onReset`
  (the coach's own grid) every column keeps the room of a dot (`DesignTokens.Layout.slotDayMark`) under its
  date, filled with `Color.lilyAccent` only where `isMarked(index)` and hidden from accessibility: the accent is
  the mark, the date stays ink. A marked column is a plain-style `Menu` whose one entry
  (`AppBranding.Coaches.ScheduleEditor.resetDay` with `DesignTokens.Symbols.resetDay`, under `coachDayReset`)
  calls `onReset(index)` and stands in a section titled with the day (`format.day`), since the menu may cover
  the date it was opened from; its accessibility label is the day (`format.day`) and `ScheduleEditor.changedDay`
  joined by `AppBranding.Groups.caption`. An unmarked column is no control. Both forms carry `coachDay(index)`
  [`lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.label`].
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekDaysView.body]` (2026-12-07): the form for the
  accessibility type sizes, where seven columns leave a time no room. Only a day that holds a cell is drawn,
  under its date as a header; of its cells only those that are not `.closed`, each in a chip-sized frame
  (`DesignTokens.Layout.slotChipSize`, scaled with `.caption2`), wrapping in a `FlowLayout`. The cells come
  from the same `cell` closure, so they wear the same looks and identifiers as the grid's.
  `CoachGridLegend` hides its swatches from accessibility and words each look in the caption font, `.secondary`
  [`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachGridLegend.body`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.bar]` (2026-12-07; the view's `body`
  since 2026-12-13, when the private `bar` and the `foot` behind it went): "Continue" is
  disabled until a start is chosen (`start == nil`); the session's two lines draw only with both a start and an
  end. Below the accessibility type sizes the bar is a `DetailActionBar` with the session at its own width
  (`fixedSize()`) beside the button; at those sizes the session stands over the button, in the same margins and
  a `readableColumn()`, where the two would squeeze each other side by side. Since 2026-12-12 (Phase 3) the
  button's words and the two identifiers are the caller's, with the booking page's as the defaults: on the
  New time page the button reads "Propose this time" and is held off by the same rule. The bar draws no busy
  state on either page; a second tap while a write is out is the view model's to drop.
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.foot]` (gone by 2026-12-15) (2026-12-07): the grid scrolls
  under the bar, so the bar stands on a dark foot that the rows fade into: a gradient from clear to black that
  begins `DesignTokens.Layout.slotBarFade` above the bar's top edge, then plain black down to the screen's
  bottom edge (it ignores the bottom safe area). The foot is opaque black, not a tint: a bright cell would show
  through anything less. It takes no touches and is hidden from accessibility. (Removed 2026-12-13, with
  `DesignTokens.Layout.slotBarFade`: the bar stands bare over the screen's aurora, as a detail screen's pinned
  bar does, and no cell passes under its words because the rows end in a fade above it, a mask of the
  picker's: the round's entry `CoachStartsPicker.layout` at the end of this section.)
- `[lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView.body]` (2026-12-12, Phase 3): the page where a
  session's new time is picked is the booking page's layout over another question: the picker, the pinned
  bar, the tab bar hidden on a compact width, and no sheet behind the bar's button. The view decides nothing.
  Its one task is keyed on `viewModel.loadKey` (the week on screen and the coach-changes version,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so another week and every change to anything of coaches
  ask for the starts on screen (since 2026-12-13 the reads are the view model's own: the task's restart
  cancels none of them, and `.onDisappear { viewModel.endReads() }` ends what is out when the page leaves the
  screen); pull to refresh and "Try again" are the picker's (`viewModel.reload()`). The
  bar's button starts `viewModel.propose()` in a `Task` and stays as it is while the proposal is out: the view
  model drops a second tap, and the choice stands meanwhile. The page holds no `\.dismiss` and never pops
  itself: once the proposal landed, or once the booking can take no new time any more or is gone, the view
  model leaves through the closure the composition root gave it, which hands the booking as it then stands
  to the session's page under this one and pops this entry only while the Coaches path still is the one the
  page was built on (`lily/Core/Navigation/AppNavigation+CoachesPop.swift:popCoaches`,
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md), [App](../../../App/EGM.md)). A refusal
  that leaves the booking able to move keeps the page, and its starts are read again. The page mounts no
  popup: it is no sheet, so what the view model reports is drawn by the root's mount. It holds no
  `TimelineView`: nothing on it is drawn against the minute.
- `[lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView.session]` (2026-12-12, Phase 3): over the week's
  header the page says what is being moved, with whom, and the time it has now. The first line is the
  sentence the next session's card has (`Notice.session(offer:with:)`), the other side named by
  `booking.counterpart(for: viewModel.role).name`, so a coach reads who booked and the person who booked
  reads the coach. The second is `NewTime.current`, "Now: " and the session's day by its date with its hours
  in the device's calendar (`format.session(from:to:)`, which takes no moment to be relative to, so the line
  never says "Tomorrow"). The two are one combined element under `newTimeCurrent`. They stand where the
  offer stands on the booking page: in place with the week's header below the accessibility type sizes, and
  scrolling with the week at them. The booking is the one the destination carried and the page never reads
  it again, so the lines do not change while the page is up.
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl.isChosen]` (2026-12-07): the entry of
  the selected offer is ticked. Ticking another calls `onChoose` with its id; unticking the chosen one does
  nothing, so an offer is always chosen. A coach with one offer gets no menu and no chevron. The chevron is
  hidden from accessibility, and `.accessibilityElement(children: .combine)` precedes the control's identifier
  in both forms.
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl.terms]` (2026-12-07): the selected
  offer's name (`LilyTheme.Fonts.itemTitle`, ink) over what it comes to (`.subheadline`, `.secondary`), a
  `ViewThatFits(in: .horizontal)`: `termsText`, the length and the price joined, on one line while it fits; the
  length and the price under each other otherwise, so a line never begins with the dot that joins them. The
  menu's entries always read `termsText`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.summary]` (2026-12-07): four lines,
  each a `Label` with its glyph: the coach's `shownName` and the offer's name joined by
  `AppBranding.Groups.caption`; `format.session(from: request.startsAt, to: end)`, where `end` is the start
  plus the offer's minutes; `coach.locationName` (since 2026-12-13 `coach.placeLine`: the venue's name, or
  `AppBranding.Coaches.Place.agreedWithCoach` (since 2026-12-14 `Place.toBeAgreed`) for a coach without one,
  `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.placeLine`); and the price, `offer.priceText` for a free
  offer and
  `Request.paidOnTheSpot(offer.priceText)` for any other. The offer is the coach's offer of `request.offerID`;
  were the coach to hold none of that id, the name and the price line would be left out and the session would
  end as it starts. `.accessibilityElement(children: .contain)` precedes `coachRequestSummary`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.note]` (2026-12-07): the field says
  what it is for in its placeholder (`Request.notePlaceholder`). At the accessibility type sizes a placeholder
  is cut, so the words stand over the field as text hidden from accessibility and the field has no placeholder;
  the field's accessibility label is the same words either way. `ValidationHint(AppBranding.Forms.tooLong(limit:
  AppConfig.Coaches.noteMaxLength))` shows under the field while `viewModel.isNoteTooLong`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.submitAction]` (2026-12-07): `nil`
  while the note is over its limit, which disables the `AsyncButton`; otherwise `viewModel.submitRequest()`. The
  button stays as it is while the request is out and the view model drops a second tap. The sheet never closes
  itself after a submit: the view model clears the request (since 2026-12-11, Phase 2, not with the booking in
  hand: the sheet then turns into "Request sent", the next entry). Cancel calls `dismiss()` and is disabled while
  `viewModel.isRequesting`; the swipe is locked for the same time and the popup is mounted on the sheet
  (`lilyFormSheet(errorCenter:lockedWhile:)`), so a refusal is drawn over it. These, and the detents, are
  the form's rules: since 2026-12-11 (Phase 2) a sheet whose request was sent has no Cancel, takes its whole
  height and locks the swipe only while a first message is on its way (the next entry). The detents are
  medium and large
  (half is room enough for the summary and the button), and large alone at the accessibility type sizes and,
  since 2026-12-08 (slice Y6b), on a regular width (`typeSize.isAccessibilitySize || layoutMode.isRegular`, the
  window's size class, never the device): the form sheet there is shorter than a phone's screen, and its
  `.medium` cut the line under the button ("... approves each request before it is booked."). A compact width
  draws as before
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.body`]. (Since 2026-12-13 that
  condition is the private `halfHoldsTheForm`, its negation, and the detents on offer no longer change with
  what the sheet holds: the round's entry `CoachRequestSheet.detent` at the end of this section.)
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.page]` (2026-12-11, Phase 2): once
  the request went through the sheet does not close: its content turns into "Request sent". It is one sheet
  and one `NavigationStack` throughout and nothing is pushed on it: while `viewModel.sent` is `nil` the
  screen holds `form`, from then on `RequestSentPage` over that model, and the swap is one fade
  (`.arrivalFade(on: isSent)`, [Layout](../../../Core/UI/Layout/EGM.md)). The bar stays so nothing moves
  under the fade, but it empties: the navigation title is `""` (the page carries its own, "Request sent") and
  Cancel is not in the toolbar, since nothing is left to cancel. The sheet takes its whole height on every
  width and type size (`detents` is `[.large]` while `isSent`; since 2026-12-13 the detents on offer stay as
  they were when the sheet opened and the chosen one moves to `.large`, so the sheet grows where it stands
  while the form fades into the page): the page holds more than the form, and a
  field the keyboard must leave in sight. Two ways out, and they come to the same: Done calls the page's
  `onDone`, `viewModel.finishRequest()`, which clears `viewModel.request`, and a swipe down clears it through
  the sheet's binding (since 2026-12-13 a swipe that leaves the sent page at half is the close too: the
  detent's binding calls `viewModel.finishRequest()`); the view model then leads the caller on (My sessions,
  through its `onBooked`) exactly
  once, and opens no other request on a page that is being left
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). While a first message is on its way
  (`viewModel.isSayingHello`, the sent model's `isSending`) the swipe is locked
  (`lockedWhile: viewModel.isRequesting || viewModel.isSayingHello`) and the view model drops a tap on Done,
  so the message's outcome is told on the sheet it was written on; the popup mounted on the sheet draws a
  message that did not go, as it draws a refused request (superseded 2026-12-16, the improvements round, in who
  holds what: what the sheet says, its close and its hold are the host's, `host.sent`, `host.finish()` and
  `host.isHeld`, and the caller is led on under the sheet, which then leaves over My sessions; `finishRequest`,
  `isSayingHello` and `onBooked` are gone from the view model; the entry of that date)
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.detents`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:finishRequest` (gone by 2026-12-16),
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:isSayingHello` (gone by 2026-12-16)].
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage.body]` (2026-12-11, Phase 2): the page
  says that the request was sent and what comes next: the mark in `Color.lilyAccent` (hidden from
  accessibility) over the centred title `RequestSent.title` and, as its caption, the line the form ended on,
  `Request.approval(booking.shownCoachName)` ("... approves each request before it is booked."); the accent is
  on the mark, never on the words. Under it the session as its card in My sessions will show it: the coach's
  initials beside the name and `SessionFacts` with the place (the offer with its length and price, the day
  and the hours, the place), over how the booking stands (`SessionMark(booking:now:)`, "Waiting for
  approval" for a request). The initials stand over the lines at the accessibility type sizes, where a
  column beside would leave them no width (one `AnyLayout`). Everything is drawn from `model.booking`, the
  booking as it was answered, and worded against `model.moment`, the moment the request went through, so
  nothing on the page moves when the coach behind the sheet is read again. "Say hello" draws only while
  `model.offersHello`: chat is in the build and the coach's account is still there
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); without it the page is the header, the card and Done.
  Done is the sheet's one button, under what scrolls (a bottom inset), prominent, in the screen's margin and
  a `readableColumn()`; it is never disabled or dimmed by the view: a tap while a first message is on its
  way is dropped by the view model, and "Say hello", dimmed meanwhile, shows what it waits for. The scroll
  view lets the keyboard go interactively. `.accessibilityElement(children: .contain)` precedes
  `requestSent` and `requestSentSummary`, and how the booking stands is one combined element under
  `requestSentStatus`
  [`lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage.header`,
  `lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage.summary`,
  `lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage.person` (gone by 2026-12-26: the coach stands in
  `summary`, through `InitialsBeside`),
  `lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentPage.done`]. (Since 2026-12-12, Phase 4, the
  header, the scroll view, Done and the page's container with its identifier are `RequestSentFrame`'s, in the
  same file, which a pack's "Request sent" shares: `RequestSentPage.header` and `.done` are
  `RequestSentFrame.header` and `.done`, and the page hands the frame its caption, `requestSent` and its
  card with "Say hello". What the page shows is unchanged; see the Phase 4 entries at the end of this
  section.)
- `[lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.chip]` (2026-12-11, Phase 2): the ready
  lines are three chips, one per `HelloLine` in its declared order (first session, what to bring, where to
  meet), each titled with the words it sends. A tap sends the line (`model.send(line)` in a `Task`). A line
  that went stands as sent: the chip is selected, carries the tick (`DesignTokens.Symbols.chosen`), says
  `RequestSent.sent` as its accessibility value and takes no more taps (`.allowsHitTesting(false)`; the model
  would drop one anyway), at full strength. A line still to send reads as off while a tap would be dropped,
  `!model.canSendNow`: a message is on its way, or the pause the backend asked for runs; it is then
  `.disabled` and drawn at `DesignTokens.Opacity.helloLineOff` (0.5). Nothing spins. The chips wrap
  (`FlowLayout`), without row spacing below the accessibility type sizes, since their hit areas keep two
  lines apart, and with `DesignTokens.Spacing.sm` at those sizes
  [`lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.lines`].
- `[lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.field]` (2026-12-11, Phase 2): the typed
  line. The field says whom it writes to in its placeholder, `RequestSent.writeTo(model.coachCalledName)`
  ("Write to Lena…", the name the coach is called by); at the accessibility type sizes a placeholder is
  cut, so the words stand over the field as text hidden from accessibility and the field has no placeholder;
  the field's accessibility label is the same words either way. It grows to
  `DesignTokens.Layout.helloFieldLines` lines and capitalises sentences. Under it,
  `ValidationHint(AppBranding.Forms.tooLong(limit: AppConfig.Chat.messageMaxLength))` while
  `model.isTextTooLong`, and, while the backend's pause runs, the chat's words for it with the seconds left
  (`AppBranding.Chat.slowDown(seconds:)` over `model.cooldownSeconds`) in `.footnote`, `.secondary`. The
  send control beside the field is the chat composer's (`DesignTokens.Symbols.send`, `lilyIconButton()`,
  labelled `AppBranding.Chat.send`); its action is `nil`, which turns the `AsyncButton` off, unless
  `model.hasTextToSend && model.canSendNow`: the field holds words a message could carry (not blank, not over
  the chat's limit), no message is on its way and no pause runs. Otherwise it calls `model.sendText()`, and
  the field clears when the words went; after a failure they stay to be sent again, and the failure shows
  in the sheet's popup. The field itself is never disabled: words may be typed while a message is on its way
  [`lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.send`,
  `lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.sendAction`].
- `[lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.countDown]` (2026-12-11, Phase 2): after
  a message the backend refused as one too many the chips still to send and the send control stay off for
  the pause it asked (`model.isCoolingDown`; how long is the model's rule,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and the caption counts it down as a chat's composer does.
  The pause follows the clock, not a stored value, so the section keeps itself drawn: `.task(id:
  model.cooldownUntil)` runs `countDown()`, which, while `model.isCoolingDown`, sleeps
  `AppConfig.Chat.cooldownTick` (one second) and advances `tick`, a `@State` the caption reads, so the body
  is drawn again as the clock moves, the controls with the caption. The loop ends when the pause has passed,
  when another pause replaces it or when the section leaves the screen (the task is cancelled). It reads
  nothing and sends nothing. `.accessibilityElement(children: .contain)` precedes `sayHello`
  [`lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.pauseCaption`,
  `lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.body`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.body]` (2026-12-07): a guest, and anyone
  not signed in, gets the sign-in prompt in the agenda's place. A signed-in caller gets what
  `viewModel.state` says, one state fading into the next (`.arrivalFade(on: viewModel.state)`, 2026-12-10):
  `.loading` a `LoadingSpace` (a `ProgressView` until 2026-12-10); `.failed` `EmptyStateView.loadFailed` with
  the title and
  body of `ErrorMessageMapper.message(for: .bookingsUnavailable)`, the bookings route's fallback copy whatever
  error the popup named, and no button (the retry is the root's pull to refresh); `.empty` an empty state
  (`Sessions.emptyTitle`, `Sessions.emptyMessage`) whose action (`Sessions.findCoach`) shows Find by setting
  `dependencies.navigation.coachesSegment = .find`; `.content` the agenda. A section draws only while it holds
  a booking, and `.accessibilityElement(children: .contain)` precedes its identifier
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.content`]. The sections are the four lists
  of `viewModel.agenda` (`SessionsAgenda`, [`../Models/EGM.md`](../Models/EGM.md)), in this order: `waiting`,
  `upcoming`, `calledOff` and `past`. "Called off" (2026-12-07, slice Y6a) holds the declined and cancelled
  bookings whose start is still ahead, the nearest first: they will not take place, and a date next week is
  not past, where they stood until then. Its cards are those of any booking that is over (`actions(for:)`): the
  mark of how it stands, here the declined or the cancelled status' name, and no cancel; once the start has
  passed the booking is among the past ones
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda`]. (Since 2026-12-13 "Called off"
  and "Past" stand folded to their headings until the caller opens one, each a `FoldedSessionsSection`; the
  round's entry at the end of this section.) Since 2026-12-11 the next
  confirmed session stands first, over the sections, on a card of its own: `agenda.next`
  (`lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.next`, the earliest of `upcoming`, one
  under way included), drawn as `NextSessionCard` only while there is one. The same booking still has its
  `SessionCard` under "Upcoming", where its cancel is; the next card carries none. Its body calls
  `viewModel.open(next)`, which pushes the session's page on the tab's path, and its Message is
  `nextMessageAction(for:)` (the `messageAction(for:)` entry below). Since 2026-12-12 (Phase 3) what the
  caller must answer stands over it: the agenda opens on `SessionsToAnswerSection(bookings: agenda.toAnswer,
  moment: viewModel.moment)`, the bookings for which a coach proposed a new time the caller has yet to answer
  (`SessionsAgenda.toAnswer`), and the next session's card is first only while that list is empty, when the
  section draws nothing and takes no room. A booking under "To answer" keeps its place in the agenda too: its
  `SessionCard` still stands in its section (and it may be the next session's card as well), saying the same
  proposed time in one line. The section and the lines are judged at `viewModel.moment`, the view model's
  clock as it reads when the pane is drawn. The pane holds no `TimelineView`: its title in the root's picker
  is on the minute, the pane under it is not, so a proposed time that passes leaves the title at that minute
  and the section when the pane is next drawn.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.actions(for:)]` (2026-12-07): what a card
  offers under its lines, judged at `viewModel.moment`. A booking that is over (`Booking.isOver(now:)`) gets a
  `SessionActionRow` with how it stands (`SessionMark(text: booking.standing(now:))`), since 2026-12-12 (Phase
  3) with `SessionNotesMark(bookingID:)` after it in one `HStack` while `booking.notes` is not `nil` (the
  coach wrote notes, which the session's page behind the card shows; the mark is no button), and, only while
  `booking.canReview`, "Rate": since 2026-12-07 (slice Y5) a `Button` that calls
  `dependencies.reviewPrompt.open(booking)` (before, a `NavigationLink(value: SessionReviewDestination(booking:))`
  to a placeholder page), labelled
  `Sessions.rate` with `DesignTokens.Symbols.starEmpty`, a fitted `lilyGlassButton` in ink (since 2026-12-13
  a `lilyCardButton(.primary)`: on a session that may be reviewed it is the card's one call to action) under
  `sessionRate(id)`. It pushes nothing and presents nothing itself: the shell's one review sheet comes up for
  that session, asked about by the prompt before or not and asked about from then on (since 2026-12-08), and a
  tap while the sheet is already up is dropped by `ReviewPrompt.open` ([`../State/EGM.md`](../State/EGM.md)). The button goes once the booking held by the store
  is no longer `canReview` (a posted review). A booking whose stored status is `.approved` gets its mark
  (`BookingStatus.displayName`
  with the tick; since 2026-12-13 every mark of the pane is `SessionMark(booking:now:)`, whose glyph follows
  how the booking stands) and, only while `booking.canCancel(now:)`, the cancel titled `Sessions.cancelSession`,
  so a
  session that has started offers none. Any other, a request still waiting, gets the cancel titled
  `Sessions.cancelRequest` alone.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.cancelButton]` (2026-12-07): an
  `AsyncButton` that calls `viewModel.askToCancel(booking)`, a `lilyTextButton` in the caption font under
  `sessionCancel(id)` (since 2026-12-13 a plain `Button`, `askToCancel` being synchronous, and a
  `lilyCardButton()`). It stays as it is while a cancel is out: the view asks `Booking.canCancel(now:)`, never
  `viewModel.canCancel(_:)`, so nothing on screen follows `viewModel.cancelling`; the view model drops a second
  cancel. The confirmation of a confirmed session's cancel is the app's centred alert over
  `viewModel.confirmation`: titled `Sessions.cancelTitle` with the message `Sessions.cancelMessage`, the
  destructive `Sessions.cancelSession`, which runs `viewModel.cancel(booking)`, and `Sessions.keepSession` in the
  cancel role, which sends nothing. Since 2026-12-13 either cancel asks first, a request's withdrawal as a
  confirmed session's, since the whole card is a tap target and a tap that meant the card must call nothing
  off: the alert's title, message and two answers are `SessionCancelQuestion(for: booking)`'s, which words a
  request by its own name ("Cancel this request?", `Sessions.cancelRequest`, `keepRequest`) under the same
  message. The alert is attached to the agenda, so it exists only while there is
  content [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda`]. Since 2026-12-10 the
  agenda also runs `viewModel.preloadCoaches()` when it appears and whenever the agenda changes
  (`.onChange(of: agenda, initial: true)`), which offers the cards' coaches to the fetch-ahead
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); since 2026-12-11 a coach's page is one tap further, behind
  the session's page, and the fetch-ahead is why it still opens whole.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.messageAction(for:)]` (2026-12-11): whether
  a card carries the way to the conversation with its coach is the view model's answer, asked per booking:
  `messageAction(for:)` is `nil` unless `viewModel.offersMessage(for: booking)` (a build without chat, a coach
  whose account is gone, a list that leads nowhere, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and
  otherwise a closure that awaits `viewModel.message(booking)`; a card handed `nil` draws no circle, where a
  disabled one would promise something. `nextMessageAction(for:)` is the same rule for the next session's
  Message, a plain button, so its closure starts a `Task` of its own. The view opens nothing itself: the view
  model pushes the conversation on the tab's path
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.nextMessageAction(for:)`].
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionCard.body]` (2026-12-07): the link is the header
  alone, plain-styled, its whole rectangle the hit area, and the actions are its siblings under it, so a tap on
  an action never opens the link. (Since 2026-12-13 the card holds no link: it is a `SessionOpenCard`, one
  real button over the whole card, its padding and the room between two controls included, which calls the
  caller's `onOpen`, on My sessions `viewModel.open(booking)`; the controls stand over the card outside that
  button, so a tap on one is still never the card's, and `sessionOpen(id)` names the button, which reads the
  card's lines. The round's entry `SessionOpenCard.body` at the end of this section.) Since 2026-12-11 the
  link pushes `SessionDestination(booking: booking, role:
  .booker)`, the session's own page, which starts from the booking the card drew (the destination's `preview`,
  [`../Models/EGM.md`](../Models/EGM.md)), and it is never disabled: a session with a coach whose account is
  gone still has its page. The coach's page is reached from that page's header (`SessionPageHeader`), which
  pushes the `CoachDestination(booking: booking)` this card pushed from 2026-12-10 until then
  (`CoachDestination(id: booking.coachId)` before that); the card's link was disabled for a booking whose
  coach's account is gone (`booking.isCoachDeleted`), and now the header's is. Since 2026-12-11 the
  card's last row ends on the Message circle, as the coach's cards do, so the lines keep the card's width:
  the actions take the row's whole width and the circle stands after them, drawn only where the caller handed
  an `onMessage`; it keeps its look while the conversation opens, and a second tap is dropped by whoever opens
  it [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.message` (gone by 2026-12-15)]. Since 2026-12-08 (slice Y7) the
  lines under the coach's name are the shared
  `SessionFacts` with the place (`showsPlace: true`), so the card says what was booked before when and where:
  the offer with its length and price (`booking.offerLine`, [`../Models/EGM.md`](../Models/EGM.md)), which
  tells two sessions with one coach on one day apart; until then the card drew the time and the place alone.
  The time is `SessionTimeFormat().session(from:to:relativeTo: moment)`, in the
  app's language and the device's zone, with "Today", "Tomorrow" and "Yesterday" by name. The initials stand
  beside the lines, and over them at the accessibility type sizes; the actions are inset to stand under the
  lines, not under the initials, and lose the inset at those sizes. Since 2026-12-07 (slice Y6a) the card does
  not pad the actions itself: it hands the inset down as `\.sessionActionsInset` (`actionsInset`: the avatar's
  width, `DesignTokens.Layout.avatarMedium`, and the gap beside it, `DesignTokens.Spacing.md`; 0 at the
  accessibility type sizes), and the row decides whether it can afford it (the next entry)
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.actionsInset` (gone by 2026-12-13)] (since 2026-12-12, Phase 4,
  `[lily/Features/Coaches/Views/SessionCard.swift:DynamicTypeSize.sessionActionsInset]` (gone by 2026-12-15), the same value,
  which a pack's card reads too; removed 2026-12-14: no card insets its last row any more, and a mark and a
  button start at the card's content edge on every card).
  `.accessibilityElement(children: .contain)`
  precedes `sessionRow(id)`, and the link is one combined element under `sessionOpen(id)`, whose label so
  carries the offer too. Since 2026-12-12 (Phase 3) where the initials stand is `InitialsBeside`'s rule, the
  same as before (the card's private `header` and `avatar`, removed 2026-12-12, drew it until then), and the
  card reads the type size for `actionsInset` alone. Since then, too, the facts are handed `proposalReader:
  .booker`, so while a new time stands for the booking the lines end on `SessionProposalLine` and the link's
  combined label carries that sentence ("New time proposed: ..." where the coach proposed, "You proposed
  ..., waiting for ..." where the caller did)
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.lines`].
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionFacts.body]` (2026-12-08, slice Y7; as
  `CoachingSessionFacts` in `CoachingCards.swift` since 2026-12-07, slice Y4): what a booking is about, the
  same on the booker's card and on the coach's two: the offer line, then the day with the hours worded against
  `moment` in the `format` it is handed (`SessionCard` passes a `SessionTimeFormat()` of its own, on the
  device's clock; since 2026-12-11 the coach's two cards pass the one the pane hands them, on the coach's own
  clock, where each made its own until then), then the place only where the caller asks for it:
  `SessionCard`, `CoachingRequestCard` and, since 2026-12-11, `CoachingSessionCard` pass
  `showsPlace: true` (the confirmed card passed `false` until then); the session page's header
  (`SessionPageHeader`, 2026-12-11) passes `false`, since the page draws the place on a map under it. The three
  are `.iconColumn` labels, so their text starts on
  one line whatever the glyph's width, in `.subheadline` and `.secondary`, leading-aligned when they wrap.
  Since 2026-12-12 (Phase 3) a card of the lists ends its facts on the line about a new time: only where the
  caller names the side the card is read from (`proposalReader`), `SessionProposalLine` for that side at
  `moment`, in the format the facts were handed, so on the coach's cards the proposed time is worded on the
  coach's clock like the session's own. The line takes the facts' `.iconColumn` style, so its words start in
  the same column as the three above, but not their colour: its words are ink and its mark the accent (the
  `SessionProposalLine` entry below). Handed no reader the facts draw as before: the session page's header
  passes none, since its page carries the card of the proposal, and neither does "Request sent".
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.body]` (2026-12-07): a `ViewThatFits(in:
  .horizontal)` over three forms since slice Y6a (two until then), the first that fits: the mark at the
  leading edge and the action at the trailing edge on one line, inset by `\.sessionActionsInset` so the row
  stands under the card's lines; the same line at the card's whole width, without the inset, where the two do
  not fit side by side beside the initials (a longer language: "Отменить занятие" dropped under its chip); and
  only then the two under each other, inset again. Without an inset in the environment (0, the default) the
  first two forms are the same line [`lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.row`].
  (Superseded 2026-12-14: two forms and no inset, the stacked one always at the accessibility type sizes; the
  entry of that date at the end of this section.)
  `SessionMark` is the word in `.secondary` as a `lilyChip()` at its own width;
  for a confirmed session the tick (`DesignTokens.Symbols.chosen`) before it wears `Color.lilyAccent` and is
  hidden from accessibility: the accent is on the mark, never on the text
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark.body`]. (Since 2026-12-13 it is no chip but an
  outlined mark, `lilyOutlinedMark()`, lower than any button of a card, with a glyph for each standing and
  the accent still on the confirmed tick alone, and the row's third form stands its two parts
  `DesignTokens.Layout.cardControlStackGap` apart: the round's entries `SessionMark.body` and
  `SessionActionRow.body` at the end of this section.) `SessionMark.init(booking:now:)`
  (2026-12-11) is how a booking stands at `now` in one chip, for the views that draw one booking whatever its
  state (the next session's card, the session page's header): for a booking that is over
  (`booking.isOver(now:)`) what became of it (`booking.standing(now:)`), else its status' name; the tick only
  on a confirmed session that is not over
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark.init(booking:now:)`].
- `[lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard.body]` (2026-12-11): the card of the next
  confirmed session is set apart by an accent hairline, a stroke the accent may colour
  (`DesignTokens.Opacity.nextSessionRim`, `DesignTokens.Layout.nextSessionRim`), drawn as an overlay that takes
  no touches; no text of the card is in the accent. The card's lines are one plain-style button, its whole
  rectangle the hit area, one combined element under `nextSessionOpen`, and the two buttons are its siblings
  under it, so a tap on a button never opens the session. (Since 2026-12-13 the card is a `SessionOpenCard`
  with `standsApart: true`: the hairline is that card's `rim`, part of the button's label, so it is held and
  let go with the card, and a tap anywhere on the card that is not one of its two buttons opens the session.)
  What the lines say: the caption "Your next session"
  joined with the day worded against `moment` ("Tomorrow"); the offer and the coach in one line
  (`AppBranding.Coaches.Notice.session(offer:with:)`, "Lesson with Marta Kowalska") over the hours and the
  place, the day being the caption's; and the mark of how the booking stands at `moment`
  (`SessionMark(booking:now:)`), at the trailing edge while it fits there and under the lines otherwise
  (`ViewThatFits`). The initials stand beside the lines, and over them at the accessibility type sizes (since
  2026-12-12, Phase 3, by `InitialsBeside`; the card no longer reads the type size). The
  times are worded by a `SessionTimeFormat()` of the card's own, on the device's clock. Since 2026-12-12
  (Phase 3) the summary's last line, under the mark and at the summary's whole width, is
  `SessionProposalLine(booking:role: .booker, moment:format:)`: a new time that stands for the next session is
  said on its card, inside the button, so the combined label of `nextSessionOpen` carries it and a tap on it
  opens the session's page, where it is answered. The card draws it on Home too, with the card
  [`lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard.summary`]. Under the lines stand the two
  things one does ahead of a session, side by side while they fit and under each other otherwise: Message,
  the prominent one, drawn only where the caller handed an `onMessage` (`nil` where the screen offers no
  conversation), and Directions, glass in ink, always drawn, which hands the place to Apple Maps itself
  (`booking.place.openInMaps`; since 2026-12-13 drawn only for a session with a venue, `booking.venue`,
  whose `openInMaps` it calls, and the line of hours ends on `booking.placeLine(now: moment)`, the venue or
  "Place to be agreed"; Message is `lilyCardButton(.primary)`, the card's one call to action, Directions
  `lilyCardButton()`, the two in a `CardButtonsRow`). The card decides nothing about where it leads: `onOpen`
  and `onMessage` are
  the caller's, so My sessions pushes on the tab's path and Home lands on the Coaches tab with the same card
  [`lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard.buttons`].
- `[lily/Features/Coaches/Views/InitialsBeside.swift:InitialsBeside.body]` (2026-12-12, Phase 3): one rule for
  where a person's initials stand on the cards and rows of the lists: beside the lines about them, and over
  the lines at the accessibility type sizes, where a column beside would leave the lines no width. Beside,
  the initials stand at the lines' top unless the caller asks for the middle (`alignment: .center`, which
  the coach's cards' header passes). The view only lays out: the link, the hit area and the accessibility of
  what it stands in are the caller's. The session page's header and "Request sent" still lay their initials
  out themselves.
- `[lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLine.body]` (2026-12-12, Phase 3):
  what a card says while a new time stands for its session, in one line. Whether one stands, and what the
  line says, is `ListedProposal`'s ([`../Models/EGM.md`](../Models/EGM.md)): with no proposal, or one that no
  longer stands at `moment` (its start or the session's own has passed, the booking was called off), the
  view draws nothing and takes no room; to the side that did not propose,
  "New time proposed: " and the time; to the side that did, that it waits for the other. The days are named
  by their date, never as "Tomorrow", also on a card whose own time says "Tomorrow" one line above. The line
  stands out among the card's quieter facts without colouring small text: the accent is on the mark
  (`SessionProposalMark`, the one glyph of a new time, `DesignTokens.Symbols.newTime`, hidden from
  accessibility) and the words are ink, said whole on as many lines as they need (`fixedSize` on the
  vertical axis) [`lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLabel.body`]. The
  line is no control: it leads nowhere by itself and offers no answer; it stands inside the part of each
  card that opens the session's page. Five places draw it: `SessionCard`, `NextSessionCard`, the two cards
  of the Coaching pane (through `SessionFacts`) and a row of "Today" (`SessionProposalLabel` over the row's
  own `ListedProposal`).
- `[lily/Features/Coaches/Views/SessionProposalViews.swift:ProposalToAnswerRow.body]` (2026-12-12, Phase 3):
  one new time to answer, the same row under "To answer" on My sessions (`role: .booker`) and on the Coaching
  pane (`role: .coach`); the reader is on `role`'s side and the other side proposed. Top to bottom: who
  proposes ("Marta Kowalska proposes a new time", the counterpart by the name their cards show, whose
  initials stand beside), then, beside the mark, the proposed time in ink over the time the session has
  and its offer in `.secondary` ("Instead of ... · Lesson"); each line is said whole and goes on to the next
  where the row's width does not hold it. The whole row is one link to `SessionDestination(booking:role:)`,
  the session's own page, handing over the booking for its first frame, with a chevron at its trailing edge:
  the answer is given on that page's card, and the row offers none (no Accept, no Decline, no chat circle).
  It is one combined element, so its label is the three lines in order, under `proposalToAnswer(id)`. The
  row checks the proposal again at `moment` and draws nothing once it no longer stands, whatever list it was
  handed.
- `[lily/Features/Coaches/Views/SessionProposalViews.swift:SessionsToAnswerSection.body]` (2026-12-12, Phase
  3): "To answer" on My sessions exists only while something is to answer: with no booking the view is
  nothing, with no heading and no room, and the pane opens on the next session. With bookings it is the
  heading the Coaching pane's first section has (`Dashboard.toAnswer`) with the number of bookings beside it
  (`ToAnswerCount` under `sessionsToAnswerCount`), the number the pane's title carries, over one row per
  booking in the order the agenda holds them, each worded by a `SessionTimeFormat()` of its own, on the
  device's clock. `.accessibilityElement(children: .contain)` precedes `sessionsToAnswer`. `ToAnswerCount`
  is the app's locale's digits in the item-title font, `.secondary`: a count, not a badge, with no accent
  [`lily/Features/Coaches/Views/SessionProposalViews.swift:ToAnswerCount.body`].
- `[lily/Features/Coaches/Views/SessionProposalViews.swift:SessionNotesMark.body]` (2026-12-12, Phase 3): the
  mark of a finished session whose coach wrote notes is drawn as the Confirmed mark is: a chip at its own
  width, the accent on the glyph (`DesignTokens.Symbols.sessionNotes`) and the word beside it ("Notes") in
  `.secondary`. It is one element to assistive technology, which reads the word
  (`.accessibilityElement(children: .ignore)` with the word as the label): left to its glyph and its word,
  the identifier would stand on both. It is no button; the notes are read on the session's page. Two places
  draw it: a card of My sessions that is over, beside how it stands, and a row of "Recent sessions" whose
  notes are written. A row of "Today" that is over draws the bare glyph instead, in `.secondary`.
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.body]` (2026-12-07, slice Y4): the flow
  owns no chrome of its own. The stack over `model.path`, the discard question behind Cancel, the locks while
  the save is out, the popup and the one aurora are `WizardShell`'s
  ([Create Views](../../Create/Views/EGM.md)); this view maps each path entry to its page and reports every
  change of `model.editor.draft` to `model.noteDraftChanged()`, which is how the flow learns that it is dirty.
  `model.prepare()` runs in the view's task, so the first step is editable while the position is still asked
  for. Since 2026-12-08 (slice Y7) the same task fills the name field from the profile, which is a change of
  the draft the view reports like any other; the model does not count it as the user's
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-11 the shell is told the flow is over by
  `model.isLeaving`, not by `model.isDone`: a stored coach sets `isDone` and the flow stays up on its end
  (`.done`, which the model appends to the path), and the shell leaves only when the caller leaves the end
  (`model.finish(_:)`) or the caller turned out to be a coach already. The model clears `isDirty` with the
  save, so the shell asks no discard question on the end, and the sheet may be swiped away there.
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.page(for:onCancel:)]` (2026-12-07, slice
  Y4): exhaustive over `CoachWizardStep`: the seven steps of the walk (five until 2026-12-11) to their pages,
  `.offer(id:)` to
  `CoachOfferEditorPage`, `.rule(index:)` to `CoachRuleEditorPage`, `.map` to `WizardMapPage(draft:
  $editor.draft)` (`lily/Features/Create/Views/CreationWizardView.swift:WizardMapPage`) and, since 2026-12-11,
  `.done` to `CoachWizardEndPage(wizard: model)`. Since 2026-12-11 the switch is three: `page(for:onCancel:)`
  sorts an entry into a step of the walk (`stepPage(_:onCancel:)`: `.intro` to `CoachIntroPage`, `.sports`,
  `.about`, `.offers`, `.place` and `.hours` to their pages, `.preview` to `CoachPreviewPage`), a page a step
  pushes over itself (`pushedPage(_:)`, which alone binds the editor) or the end; each of the two helpers is
  exhaustive too and answers `EmptyView()` for the entries that are not its own, which `page(for:onCancel:)`
  never hands it [`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.stepPage`,
  `lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.pushedPage`]. The editors and the map
  are path entries of the flow's own stack, not sheets and not destinations of the Coaches stack. Inside the
  flow nothing is sent by an editor: both pages are built over the flow's editor with `standsInWizard: true`
  (`CoachOfferEditorPage(editor:offerID:standsInWizard:typed:onTyped:)`,
  `CoachRuleEditorPage(editor:index:standsInWizard:typed:onTyped:)`),
  and for someone who is no coach yet `apply` only changes the draft
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the page leaves at once and the list behind it shows
  the edit. What is typed on a pushed editor is the model's to keep (2026-12-08, slice Y6b): a width change
  re-hosts the flow (cover to sheet or back, `wizardPresenter`) and makes the page again, so each editor is
  given `typed: model.typedOffer(on: step)` or `model.typedRule(on: step)` and reports every change through
  `onTyped` to `model.keep(_:on:)`; the model keeps it only while that entry stands on the path
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The steps' own fields need none of this: they are bound to
  `model.editor.draft`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.init(editor:offerID:standsInWizard:typed:onTyped:)]`
  (2026-12-07, slice Y4): the one way a page is built over a `CoachProfileEditor`, in the flow and behind the
  dashboard alike. The offer's page is given `editor.offerDraft(id:)`, `isNew: offerID == nil`, `canDelete:
  editor.draft.canRemoveOffer` (the last offer cannot be deleted) and, as its `refusal`, `editor.refusal`
  worded by `AppBranding.Coaches.Become.message(for:)`; its `save` and `delete` go through `editor.apply` with
  `CoachDraft.put(_:)` and `removeOffer(id:)`. The rule's is given `editor.ruleDraft(at:)` and `isNew: index
  == nil`, and goes through `put(_:at:)` and `removeRule(at:)`
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.init(editor:index:standsInWizard:typed:onTyped:)`].
  A new coach's editor never sets `refusal`, so the flow's pages show none. `typed` and `onTyped` default to
  `nil` and only the flow passes them (2026-12-08, slice Y6b): `typed` is what an earlier instance of the page
  held, which the page's `@State draft` starts from, while `opened`, what Save compares against, stays the
  editor's draft, so a page made again with a change typed on an offer or a rule that is already listed still
  has something to save; the page
  calls `onTyped` on every change of its draft (`.onChange(of: draft)`). The dashboard's editors pass neither
  (`CoachingOfferEditor`, `CoachingRuleEditor`).
- `[lily/Features/Coaches/Views/CoachWizardPages.swift:CoachSportsPage.body]` (2026-12-07, slice Y4): every
  step's title, caption, submit title and submit identifier are the step's (`CoachWizardStep: WizardStep`,
  [`../Models/EGM.md`](../Models/EGM.md)), and Next, the submit on the last step and the hint that names an
  earlier step that still blocks are the scaffold's; a page adds its fields and, last, the first live issue its
  step owns (`wizard.blockingMessage(on:)`, nothing while the step is clean). Since 2026-12-11 the walk's last
  step is the last look (`CoachWizardStep.preview`, `CoachPreviewPage`), so the scaffold's submit stands there
  and the hours step, the last that asks something, ends on Next like the four before it (until then the hours
  step carried the submit). Every step of this flow ends
  above the bar's button and fades out into it (`fadesIntoBar: true`, all five since 2026-12-07, slice Y6a,
  and the two pages of 2026-12-11 too)
  instead of scrolling on under the button: the honeycomb as on the interests page, and a page with a field so
  that the button, lifted by the keyboard, never stands over the row under the field; no other flow passes the
  option. The bar is the shared chrome's as it stands for every flow: Cancel at the leading edge
  (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardCancelItem`, `.cancellationAction`; slice Y6a had
  moved it to the trailing edge, slice Y6b put it back) and the kind's title (`wizardKindTitle`,
  `AppBranding.Coaches.Find.becomeTitle`) in the principal place, so from the second step on, where Back stands
  beside Cancel, that title is off centre, exactly as in the creation flows. The sports are the interests
  picker's bubbles, a tap going to `CoachDraft.toggle(_:)`, which lets a chosen sport go and takes another only
  while there is room. The about step focuses a field when it appears: since 2026-12-08 (slice Y7) the name
  while the draft has none (`trimmedDisplayName.isEmpty`), else the headline (always the headline until then);
  it drops the focus whenever
  `wizard.path` changes, so a pop-return never re-presents the keyboard over the bar. Since slice Y7 the about
  step's last line is the page's hint only while the name has no issue (`editor.draft.nameIssues.isEmpty`): a
  name issue is said once, by the line right under the name field (`CoachAboutFields`, the next entry), and
  the page's hint then says what the headline or the text still needs. The page has no rule of its own for a
  flow the backend sent back to it for want of a name ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)): the
  path's change drops the focus as on every pop-return, and the emptied field's line asks for the name
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage.body`]. The offers step hands
  `draft.offers` and `draft.canAddOffer` to the list, the hours step `draft.weeklyHours` and `draft.canAddRule`;
  the place step's map row pushes `CoachWizardStep.map` and reads `draft.placeChosen` and whether the draft has
  a coordinate. Since 2026-12-11 (Phase 2) the place step also asks where exactly the coach meets people
  there, which a coach may leave out: `CoachMeetingPointField` (its entry below) stands last on the page,
  under the page's hint. The step owns the meeting point's one issue (`.meetingPointTooLong`,
  [`../Models/EGM.md`](../Models/EGM.md)), so Next is off while the text is over its limit, but the page's
  hint does not say it: the hint is the first of `editor.draft.placeIssues` worded by
  `AppBranding.Coaches.Become.message(for:)` (what the place itself still needs; `wizard.blockingMessage(on:)`
  until then), and the meeting point's own line stands under its field. The page owns the field's focus
  (`@FocusState isMeetingPointFocused`): while the field has the keyboard the scaffold scrolls it into view
  (`scrollTarget: CoachMeetingPointField.scrollID`), and the focus drops whenever `wizard.path` changes, as on
  the about step [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachPlacePage.body`]. Since 2026-12-13
  the step asks for the area, which every coach picks, and under it for the venue and, once one is named,
  the meeting point, both of which a coach may leave out (`CoachVenueFields`). The map row reads the draft's
  area (`PlaceMapRowLabel(editor:)`: `draft.area.isChosen`, whether there is a coordinate, and the area's
  name). The page's hint is the first of `editor.draft.areaIssues` (no spot, or one only proposed); the
  venue's and the meeting point's lines stand under their own fields and the line that asks for the venue's
  own spot (`venueSpotIssues`) under the map's row, each said once; Next is held by any of them, since the
  step owns all five issues (`CoachWizardStep`, [`../Models/EGM.md`](../Models/EGM.md)). The focus is
  `@FocusState focusedField: CoachVenueFields.Field?`, the scaffold scrolls to the focused field's own case,
  and the focus still drops whenever `wizard.path` changes.
- `[lily/Features/Coaches/Views/CoachWizardIntroPage.swift:CoachIntroPage.body]` (2026-12-11): the flow's first
  page says what coaching on iskra comes to before anything is asked, so nobody starts filling a form without
  knowing what follows: four plain statements in the order the flow's pages then follow
  (`CoachIntroStatement.allCases`: what is offered, the hours, the approval of each request, the chat), each a
  card with its mark in `Color.lilyAccent` beside a title in ink and a line in `.secondary`, the four marks in
  one `.iconColumn`, each card read aloud as one. The page owns no issue, so the scaffold's Next is always on,
  and it writes nothing to the draft, so a caller who cancels here is asked nothing by the shell. It is a step
  of the walk like the others: the shared chrome, `fadesIntoBar: true`, the step's title
  (`AppBranding.Coaches.Become.introTitle`, "How coaching works") and no caption. `.accessibilityElement(
  children: .contain)` precedes `coachWizardIntro`
  [`lily/Features/Coaches/Views/CoachWizardIntroPage.swift:CoachIntroCard` (gone 2026-12-20: the shared `StatementCard`, as the next sentence says)]. Since 2026-12-20 each card is the
  shared `StatementCard`, drawn as the private card was (the mark's column, the combined element), so the page
  reads as before [`lily/Features/Coaches/Views/CoachWizardIntroPage.swift:CoachIntroPage.body`,
  `lily/Core/UI/Components/StatementCard.swift:StatementCard`].
- `[lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage.body]` (2026-12-11): the last
  look draws the coach as a player will find them with the views that will draw them: `CoachCard`, Find's own
  card, and `CoachPricesSection`, a coach page's prices, over `wizard.preview()`, the `Coach` the draft would
  make at this moment (`CoachDraft.preview(at:)`: the name typed, no review, the next free start the general
  hours give, [`../Models/EGM.md`](../Models/EGM.md)). The page builds no look of its own for either, so what
  it shows cannot drift from what Find and the page show. While the draft has no spot there is no such coach
  and neither is drawn; the prices draw only while the coach has offers. Since 2026-12-11 (Phase 2) a third
  view of a coach's page follows them, for the same coach and under the same condition: the place in words
  (`CoachPlaceCard`, without a distance) under the heading `AppBranding.Events.Create.whereSection`, with the
  meeting point under the place's name when one was typed (the line carries `coachPageMeetingPoint` here
  too); no map is drawn. Since 2026-12-13 a draft without a venue shows there what a coach's page shows for
  such a coach, the quiet line "Place agreed with the coach" (since 2026-12-14 "Place to be agreed";
  `coachPagePlaceAgreed`), with no "Around …"
  over it, the flow handing the card no area. `.accessibilityElement(children: .contain)` precedes
  `coachPreviewPlace`
  [`lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage.place`]. Under them the general
  hours in
  words, one row per weekly rule as the schedule words it (`SessionTimeFormat().weekdays` against
  `hours(from:to:)`: the hours at the trailing edge while they fit beside the days and under them otherwise,
  each row one combined element), or the line `AppBranding.Coaches.Hours.none`; `.accessibilityElement(
  children: .contain)` precedes `coachPreviewHours`
  [`lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage.hours`]. The preview card is no
  link: it is one combined element under `coachPreviewCard`, not a `NavigationLink`. Three chips lead back,
  each popping the flow to the step its part was set on (`wizard.pop(to: .about)`, `.offers`, `.hours`), from
  which Next leads here again; they are unselected `ChoiceChip`s, never a second submit
  [`lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage.waysBack`]. The page's button is
  the scaffold's submit (`CoachWizardStep.wizardSubmitTitle`, "Start coaching", under `coachWizardSubmit`):
  this is the walk's last step, so the draft is sent from here and from nowhere else.
- `[lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.body]` (2026-12-11): the end
  stands only once the coach is stored (`CoachWizardStep.done`, which the model appends after a save that
  stored a coach), and nothing leads back from it: the back button is hidden, the page is no
  `WizardStepScaffold` and so has no Cancel and no Next, and nothing typed is left to lose, so the shell asks
  no question and the sheet may be swiped away. Either way out ends on the Coaching pane, which the model's `onDone`
  already landed on under the flow (since 2026-12-18, the fixes before the merge, each way lands there itself, since a
  link or a notice may have taken the tab under the flow meanwhile: the entry of that date). The bar's one button calls
  `wizard.finish(.coaching)`; the row
  "Block single days" calls `wizard.finish(.schedule)`, which also opens the coach's schedule over the pane
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The notifications row draws only while
  `wizard.offersNotifications` (the permission is not granted, once the system said how it stands), and comes
  and goes under `.animation(motion.allowsMovement ? .arrival : nil, value: wizard.offersNotifications)`, since
  the permission's answer arrives after the page. Its tap is `turnNotificationsOn`: while the permission was
  never answered it calls `wizard.notifications?.enable()` (the system's prompt; a grant registers the device,
  and the row goes); once it was declined (`wizard.notificationsNeedSystemSettings`) only the system's
  settings turn it on, so the row opens `UIApplication.openSettingsURLString` through `\.openURL`. The page
  asks how the permission stands when it appears and every time the scene becomes active again (back from the
  settings). "Share your coach page" stands first among the rows. Since 2026-12-11 (Phase 2) it is
  `sharePageRow`: drawn as the other rows are (a `GlassCard` with the title `AppBranding.Coaches.Share.title`
  over `Share.subtitle`, the share glyph and a chevron), it is the system's share of the new coach's link
  and nothing more (a `ShareLink(item:)` of `wizard.shareLink`; since 2026-12-13 a `ShareButton` over the
  request `.coachPage(link, coachID:)`, a real button whose tap asks the app's share presenter for the
  system's sheet, [Components](../../../Core/UI/Components/EGM.md)), since the flow is itself a sheet and a
  sheet presents no other; the QR code is on the Coaching pane's chip and on the coach's own page. It draws
  only while `wizard.shareLink` is not `nil` (and, since 2026-12-13, `wizard.storedCoach` is set, whose id
  names the request in the log), the link of the coach the flow stored
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and carries `coachDoneShare`. Until then the place was
  `sharePageSlot`, an `EmptyView` that drew nothing, a coach's page having no link to hand out (removed
  2026-12-11). The rows share the `.iconColumn`
  label style; the accent is on the header's glyph, never on text. Like every page of the flow it is drawn
  over the shell's one aurora (`containerBackground(Color.clear, for: .navigation)`), and its button stands in
  a bottom inset at the metrics every step's bar keeps. `.accessibilityElement(children: .contain)` precedes
  `coachWizardDone` [`lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.rows`,
  `lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.turnNotificationsOn`,
  `lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.sharePageRow`].
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachAboutFields.body]` (2026-12-07, slice Y4): the
  fields the flow's step and the coach profile page share: three since 2026-12-08 (slice Y7), two until then.
  The caller owns the focus, since a wizard step
  scrolls its focused field into view; each field carries its `Field` as its `.id`, the scroll anchor. The
  headline and the text capitalise sentences; the about field is marked optional. The name (slice Y7) is the
  account's display name, typed as on the profile's own page (capitalised by word, the system's name content
  type, no autocorrection) into `draft.displayName`, which never travels with the coach: the editor writes it
  through the profile's rename before it saves ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). One line
  stands right under the field, because the page's own hint, under its last field, is behind the keyboard while
  the name is typed: the first of `draft.nameIssues` worded by `AppBranding.Coaches.Become.message(for:)`
  (`.nameMissing` "Enter your name", `.nameIsPlaceholder` the profile card's nudge
  `AppBranding.DisplayName.defaultSubtitle`, `.nameTooLong` the profile's `DisplayName.tooLong(limit:)`) as a
  `WizardIssueHint`, or, for a name with no issue, where the name shows (`AppBranding.DisplayName.footer`).
  The view judges the draft it is bound to and nothing else: an empty field says so at once, before anything
  was typed. `CoachPlaceFields` picks the place as an event's
  is picked: `PlaceNameField` asks `editor.placeSuggestions(for:)` for `editor.draft.placeSuggestionQuery` and
  fills `suggestions`, which draw in one card right under the field only while there are any; a tapped
  suggestion goes to `editor.draft.apply(_:)` and empties the list. The detail line is marked optional. What
  the pick-on-map row pushes is the caller's, since each stack takes its own values
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body`]. (Since 2026-12-13 the
  fields pick the area the coach is found by, not a place with a name: the query is
  `editor.draft.area.placeSuggestionQuery`, a tapped suggestion goes to `editor.draft.pickArea(_:)`, which
  also names the venue when the place is one ([`../Models/EGM.md`](../Models/EGM.md)), there is no detail
  line, and what the field holds never reaches the wire. The round's entry `CoachPlaceFields.body` at the end
  of this section.)
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachMeetingPointField.body]` (gone by 2026-12-15) (2026-12-11, Phase 2;
  until 2026-12-13, when `CoachVenueFields` took its place and the meeting point's row is drawn only once a
  venue is named: the round's entry `CoachVenueFields.body` at the end of this section; the rules of the
  line under the field are unchanged):
  where exactly the coach meets people at their place, one line a coach may leave empty, shared by the
  flow's place page and the coach profile page. It stands under its name ("Meeting point", the
  `CaptionedControl`'s caption, which is also the field's accessibility label), shows an example as its
  placeholder ("Clubhouse door, court 3") and is marked optional. One line stands right under the field, as
  the name's does: while the draft has no meeting point issue, where the meeting point shows
  (`AppBranding.Coaches.MeetingPoint.footer`, "It shows on your coach page and on every confirmed session.",
  in `LilyTheme.Fonts.caption`, `.secondary`); once the trimmed text is over
  `AppConfig.Coaches.meetingPointLimit` (120, in code points: `draft.meetingPointIssues`,
  [`../Models/EGM.md`](../Models/EGM.md)), a `WizardIssueHint` of `MeetingPoint.tooLong` instead. Each page's
  own hint leaves that issue out, so it is said once. The view judges the draft it is bound to and writes
  `draft.meetingPoint` as typed; trimming, and leaving a blank one out of the save, are the draft's. The
  caller owns the focus, since a wizard step scrolls its focused field into view; the view carries
  `scrollID` (the field's identifier, `coachMeetingPoint`) as its `.id`, the scroll anchor.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachEditorGround.body]` (2026-12-07, slice Y4): the
  ground of a page that is pushed on either stack. In the flow (`standsInWizard`) the content stays transparent
  (`containerBackground(Color.clear, for: .navigation)`) over the shell's one aurora; on the Coaches stack it is
  a `ContentScreen` of its own, tinted `Color.lilyAccent`, wearing `.hidesTabBarOnCompact()`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList.body]` (2026-12-07, slice Y4): the rows
  are the offers in their stored order, each pushing `route(offer.id)`; the way to add one pushes `route(nil)`
  and draws only while `canAdd`, the line `Offers.limit` standing in its place otherwise. The list knows no
  stack: the flow's step passes `CoachWizardStep.offer(id:)`, the Offers page `CoachOfferRoute(offerID:)`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.body]` (2026-12-07, slice Y4): the
  page edits a `CoachOfferDraft` of its own and hands over a finished `CoachOffer`; it knows neither the coach
  nor the store. Save (titled `AppBranding.GroupChats.add` for a new offer, `AppBranding.Events.Edit.save`
  otherwise) is enabled only while `draft.offer != nil`, the draft without an issue, and, for a stored offer,
  only once the draft differs from the one the page opened with (`draft != opened`): a stored offer has nothing
  to save until something changed. It is the app's toolbar text action (`ToolbarSubmitButton`, ink on the
  bar's own capsule; since 2026-12-07, slice Y6a), in this editor, the rule's and the coach profile page alike,
  never a prominent button, which the bar redraws in the accent with a dark label. The slider runs over
  `AppConfig.Coaches.offerMinutesRange` in `offerMinutesStep` and the length it stands on is spelled beside it
  as every card and page words an offer's length (`CoachOffer.lengthText(minutes:)`).
  An empty or zero price is a free offer (`CoachOfferDraft.isFree`); the currency is picked in the field's
  inline menu, bound to `draft.currencyCode`. The hint under the fields is the
  draft's first issue (`Offers.message(for:)`), else the caller's `refusal`. A new offer has no delete. A
  stored one has the delete where the caller lets it go (`canDelete`) and, on a coach's only offer, the line
  `Offers.lastOffer` where the delete would stand
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.deletion`]. Since 2026-12-13 that
  line ("A coach lists at least one offer.") is inset from the cards' edge by `DesignTokens.Spacing.xs` (4 pt)
  on both sides, as the page's other quiet lines are: "Paid on the spot" under the price card
  (`CoachOfferEditorPage.priceCard`) and, in the packs' section, the caption, the list's note and each row's
  line; until then it alone started at the cards' edge. A new offer's name is
  focused on appearance.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.submit]` (2026-12-07, slice Y4):
  single flight over `isBusy`: a second tap while a save or a delete is out is dropped, and the back button is
  hidden for that time (`navigationBarBackButtonHidden(isBusy)`). The page dismisses itself only when the
  caller's `save` (or `delete`) answers true, so a refused or failed write keeps the page and what was typed
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.remove`]. `CoachRuleEditorPage` keeps
  the same two rules [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.submit`,
  `lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.remove`].
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRulesList.body]` (2026-12-07, slice Y4): one row per
  rule in the list's order, identified by its index (`coachRuleRow(index)`) and pushing `route(index)`; without
  a rule the line `Hours.none` stands over the way to add one. "Add hours" pushes `route(nil)` and draws only
  while `canAdd`, the line `Hours.limit` otherwise. `.accessibilityElement(children: .contain)` precedes
  `coachRules`. The flow's step passes `CoachWizardStep.rule(index:)`, the coach's schedule
  `CoachRuleRoute(index:)`.
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.body]` (2026-12-07, slice Y4): the
  page edits a `HoursRuleDraft` and hands over a finished `WeeklyHours`. The weekday chips stand in the
  calendar's order, multi-select through `draft.toggle(day:)`. The start's menu offers `HoursRuleDraft.starts`
  and writes through `draft.setStart(_:)`, so a start moved to or past the end takes the end along; the end's
  menu offers `draft.ends`, the half hours after the start. Save is enabled only while `draft.rule != nil` and,
  for a stored rule, only once the draft differs from the one the page opened with (`draft != opened`); the
  hint is the draft's first issue (`Hours.message(for:)`), else the caller's `refusal`; the delete draws for
  every existing rule (`!isNew`)
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.timesCard`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-11): the pane
  is drawn against the minute it is, the one clock it has. The view is a `TimelineView(.everyMinute)` that
  hands `timeline.date` to the sections as `moment`, and everything the pane says of time is a function of
  that moment and the list the view model holds: `viewModel.agenda(at: moment)`, the cards' days and ages, the
  zone note. So a session that ended dims on today's line, a request whose start passed leaves "To answer"
  (and the count beside the heading follows), and at midnight today is another day, with nothing read for any
  of it; the system redraws the pane at the start of each minute and the pane runs no timer of its own. Since
  2026-12-12 (Phase 3) the same minute moves three more things: a new time a client proposed leaves "To
  answer" once it no longer stands (its start, or the session's own, has passed), the line about a new time
  leaves a card and a row of today with it, and a
  confirmed session joins "Recent sessions" at the minute it ends; the pane's title in the root's picker
  counts on a minute tick of its own (the `CoachPanePicker` entry above). Every
  time the pane words is on one calendar, `viewModel.calendar`, the device's on the coach's own clock
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)): the sections build one `SessionTimeFormat(calendar:)` from
  it and hand it to both cards and to today's line. Where the device's clock shows another time than the
  pane's at `moment` (`viewModel.isOnAnotherClock(at:)`), the pane's first line says whose times these are:
  `Dashboard.zoneNote(format.zoneName)` as a `CoachingQuietLine` under `coachingZoneNote`; on a device on the
  coach's clock no such line is drawn. The list itself is read by the view's task, keyed on the private
  `Occasion` (`dependencies.coachChanges.version` and whether `\.scenePhase` is `.active`): every appearance
  of the pane, every return of the app to it and every change to anything of coaches calls
  `viewModel.loadIfStale()`, which reads unless the list held is still fresh; a run for a scene that is not
  active returns before it asks (until 2026-12-11 the task was keyed on the version alone and a return to the
  app read nothing) [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.occasion`] (gone
  by 2026-12-26: the read is `taskWhileActive(for:)` on `coachChanges.version`, the occasion a modifier's).
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-11, Phase 2):
  approving goes through the invitation's sheet, which this view presents: `.sheet(item:
  $viewModel.inviting)`, so the sheet is up exactly while the view model holds the request Approve was
  tapped on (`Booking.id` is the item's identity). The view model sets it (`askToApprove(_:)`, only where the
  person who booked can be written to; where they cannot, Approve approves at once and no sheet comes up) and
  clears it once the request is no longer one to answer: approved, moved meanwhile, or past its start
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); a swipe or Cancel clears it through the binding and
  approves nothing. The sheet's view model is built by
  `dependencies.makeApproveInviteViewModel(for:approval:)` and kept by the sheet in `@State`, one per
  presentation, and its `approval` is the pane's own write, `viewModel.approve(booking, message:)`, so the
  approval runs as the pane's other writes do and the sheet itself sends no approval. The sheet is attached
  to the view, not to the sections inside the minute's `TimelineView`. It stands over the pane, which is no
  sheet: one layer.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.body]` (2026-12-11): the
  pane reads top-down by what needs the coach: the zone note where it applies, "To answer", "Today", the tool
  chips, the week's card, then the confirmed sessions of the rest of this week and of the weeks after and,
  since 2026-12-12 (Phase 3), last, "Recent sessions", the confirmed sessions that are over. Until
  2026-12-11 the order was the requests, the two sections of sessions, the stats line and the three link rows.
  The headings, the chips and the week's card stand from the first frame; the bookings and what is counted
  from them fade in when they answer. The private `CoachingDashboardSections` holds what
  `CoachingDashboardView` itself held until then (`requests`, `requestCards`, `sessions`, `phase` and the two
  alerts), so the citations below name it; since 2026-12-12 (Phase 3) `requests` is `toAnswer` and
  `requestCards` is `answerCards`, each taking the agenda where it took the requests.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.toAnswer]` (2026-12-07,
  slice Y4, as `CoachingDashboardView.requests` until 2026-12-11 and `CoachingDashboardSections.requests`
  until 2026-12-12): the section always draws. Since
  2026-12-11 its title is `Dashboard.toAnswer` ("To answer") with, only while there is a request, the count
  as the `SectionTitle`'s trailing view: `requests.count` formatted in `AppLocale.locale`, in
  `LilyTheme.Fonts.itemTitle` and `.secondary`, under `coachingRequestsCount` (until then the title was
  `Dashboard.requests`, "Requests", without a request and `Dashboard.requests(_:)`, "Requests (2)", with the
  count; both keys removed 2026-12-11). Since 2026-12-12 (Phase 3) the section holds two kinds of thing to
  answer, and the count is of both: `agenda.toAnswerCount`, the requests and the new times clients proposed
  (`CoachingAgenda.proposals`: confirmed sessions whose proposal the coach must answer at `moment`), drawn
  as the shared `ToAnswerCount` under the same identifier while it is at least 1. Under the heading stands
  what `viewModel.state` says
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.answerCards` (gone: the section is `toAnswer(_:_:)` over `sessionRequests(_:_:)` today)], one phase
  fading into the next (`.arrivalFade(on: phase)`, 2026-12-10; `phase` is `viewModel.state` with `.empty`
  read as `.content`, the two drawing the same views here, so the first booking ever and the last one going
  swap nothing [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.phase`]): `.loading` a
  `LoadingSpace` (a `ProgressView` until 2026-12-10); `.failed` `EmptyStateView.loadFailed` with the title of
  `ErrorMessageMapper.message(for:
  .bookingsUnavailable)`, the line `AppBranding.Groups.loadFailedMessage` and the button
  `AppBranding.Groups.tryAgain`, which runs `viewModel.reload()`; `.empty` and `.content` the cards of
  `agenda.requests`, or, when there is none, since 2026-12-11 one quiet line, `Dashboard.nothingToAnswer`
  ("Nothing to answer") as a `CoachingQuietLine` under `coachingNoRequests` (until then a quiet card,
  `Dashboard.noRequestsTitle` over `Dashboard.noRequestsMessage`, one combined element under the same
  identifier; removed 2026-12-11). So a coach with confirmed
  sessions and no request reads that nothing waits over them. Since 2026-12-12 (Phase 3) the quiet line
  stands only while nothing at all waits (`agenda.toAnswerCount < 1`), and under the request cards, in the
  same stack and at the same margin, stands one `ProposalToAnswerRow(booking:role: .coach, moment:format:)`
  per booking of `agenda.proposals`, worded in the pane's format, on the coach's own clock. A row leads to
  its session's page and offers no answer: the pane approves and declines requests, and a proposed time is
  accepted or declined on the page's card alone. The session a proposal is for keeps its place under its day
  or its week (a row of "Today", a card under "This week" or "Later"), which says the same time in one line.
  (Superseded 2026-12-12, Phase 4, in four points: the count is `CoachingToAnswer.count`, which counts the
  requests for a pack too; `answerCards(_:_:)` is `sessionRequests(_:_:)` and switches on
  `CoachingToAnswer.lead`, not on `viewModel.state`; the retry runs `reads.reload()`; and the requests for a
  pack and the proposals' rows stand under the heading outside the bookings' fade, the quiet line only once
  both lists answered. See the Phase 4 entries at the end of this section.)
  `.accessibilityElement(children: .contain)` precedes `coachingRequests`. Since 2026-12-10 the pane's stack
  wears `.animation(motion.allowsMovement ? .arrival : nil, value: phase)` (`\.motion`,
  [Layout](../../../Core/UI/Layout/EGM.md); a `detailMorph` on `viewModel.state` at first, a spring beside the
  requests' fade): the bookings arrive on the requests' clock, and what stands under them slides down for
  them instead of jumping (until 2026-12-11 that was the sessions arriving between the requests and the
  numbers). Where
  movement is off nothing is animated there: what arrives stands at once and what is under it stands lower
  at once, while the requests still fade
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.body`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.sessions]` (2026-12-07,
  slice Y4, as `CoachingDashboardView.sessions` until 2026-12-11): a section of confirmed sessions draws only
  while it holds a booking; since 2026-12-11 today's sessions stand in neither, since Today has a section of
  its own (`CoachingAgenda.thisWeek`, [`../Models/EGM.md`](../Models/EGM.md)); `.accessibilityElement(children:
  .contain)` precedes its identifier. Declining and cancelling ask first, each in the app's centred alert, not
  a sheet: the decline over `viewModel.declining` (titled `Dashboard.declineTitle`, the destructive
  `Dashboard.decline` running `viewModel.decline(_:)`, `Dashboard.keepRequest` in the cancel role), the cancel
  over `viewModel.cancelling` (titled `AppBranding.Coaches.Sessions.cancelTitle`, the destructive
  `Sessions.cancelSession` running `viewModel.cancel(_:)`, `Sessions.keepSession` in the cancel role); both
  read the message `Dashboard.answerMessage`. The decline's alert is attached to the requests section; the
  cancel's is attached once, to the pane's stack in `body`, whichever of the two sections the session stands
  in [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.body`].
- `[lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodaySection.body]` (2026-12-11): "Today" always
  draws, between the requests and the chips. The heading stands from the first frame; what is under it is
  drawn only once the bookings answered (`hasLoaded`), since an empty day drawn from no bookings would read as
  a fact: until then a hidden copy of the quiet line keeps its room, so a day without a session arrives
  without a jump, and the content wears `.arrivalFade(on: hasLoaded)`. With the bookings in, a day without a
  confirmed session is one quiet line, `Dashboard.noSessionsToday` ("No sessions today") under
  `coachingNoSessionsToday`; any other day is `CoachingTodayLine`. `.accessibilityElement(children: .contain)`
  precedes `coachingToday` [`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodaySection.content`].
- `[lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodayLine.body]` (2026-12-11): the day's
  confirmed sessions in the order of their start (`CoachingAgenda.today`, the ones that are over included,
  [`../Models/EGM.md`](../Models/EGM.md)), each a mark on a rule; the hours between them are not drawn. A row
  is the mark (`DesignTokens.Symbols.todayMark` in `.caption2` and `Color.lilyAccent`, hidden from
  accessibility), then one text: the start (`format.time(row.booking.startsAt)`, on the pane's clock) in bold,
  `AppBranding.Events.captionSeparator` and `row.facts` (who comes, what for and where), in `.subheadline` and
  `Color.lilyInk`: the accent stays on the mark, the words are ink. A session that is over is dimmed
  (`DesignTokens.Opacity.endedSession`) and says so to VoiceOver (the accessibility value
  `AppBranding.Coaches.Sessions.finished`, only while `row.hasEnded`; since 2026-12-12, Phase 3, the value is
  `row.standing`, that word and, once the coach's notes are written, the notes' word after it). Since
  2026-12-12 (Phase 3) a row says two more things. While a new time stands for the session
  (`row.proposal`, the agenda's `ListedProposal` for the coach's side), its line stands under the facts, as
  `SessionProposalLabel` in the pane's format: the proposed time where the client proposed, that it waits
  for the client where the coach did. And a row that is over and whose notes are written (`row.hasNotes`)
  ends on the notes' glyph, `DesignTokens.Symbols.sessionNotes` in `.caption` and `.secondary`, hidden from
  accessibility and dimmed with the row: the bare glyph, not the chip the cards carry, and no accent. The
  whole row is one plain-style link
  to the session's page (`SessionDestination(booking:role: .coach)`), a full control high (`tappableLabel()`),
  under `coachingTodayRow(id)`. The marks share one column, scaled with the type (`@ScaledMetric` over
  `DesignTokens.Layout.todayMarkColumn`), and the rule down its middle is a line in faint ink
  (`DesignTokens.Opacity.todayRule`, `DesignTokens.Layout.todayRuleWidth`), not a border
  [`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodayLine.label`]. `CoachingQuietLine` is the
  one form of "nothing here" on the pane (no request, no session today) and of the zone note: a line in
  `.subheadline`, `.secondary`, at the screen's margin, under the identifier it is handed
  [`lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingQuietLine.body`].
- `[lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips.body]` (2026-12-11): the ways to the
  coach's own pages are one wrapping row of three chips, the hours, the offers and the coach profile, each a
  link pushed by value on the tab's stack (`CoachingDestination.schedule`, `.offers`, `.profile`). They carry
  the identifiers of the three link rows they replace (`coachingSchedule`, `coachingOffers`,
  `coachingProfile`), which stood last on the pane as `GlassNavigationRow(value: CoachingDestination...)` with
  a subtitle each until 2026-12-11 (removed then, with `Dashboard.scheduleSubtitle`, `offersSubtitle` and
  `profileSubtitle`). The chips wrap without row spacing, since their own hit areas keep two lines apart.
  Since 2026-12-13 the row stands centred in the pane's width, each line of chips where they wrap
  (`FlowLayout(…, centersRows: true)` in a frame at the pane's width without an alignment; the row began at
  the leading margin until then). A
  last chip is the caller's to give (`share`, the coach's page to pass on): it leads out of the tab, so the
  row knows no destination for it, and it is spaced and wraps with the three; `init()` gives the three alone.
  Since 2026-12-11 (Phase 2) the pane passes `CoachShareChip` for `viewModel.ownCoach`, the coach the
  own-coach store holds, and nothing while it holds none (the pane passed no share chip until then). A
  chip's face is `CoachingToolChipLabel`: a small glyph and a word in
  ink on the app's glass (`lilyChip(LilyTheme.glass.interactive())`), chip-sized, inside a full control's hit
  area; its label style is set explicitly (`.titleAndIcon`), since a container may restyle labels and a chip
  always shows both [`lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips.chip`,
  `lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChipLabel.body`].
- `[lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip.body]` (2026-12-11, Phase 2): the Coaching
  pane's last tool chip passes the coach's own page on. It draws nothing for a coach whose page has no link:
  an account that is gone (`coach.isDeleted`) or an id no link carries (`CoachShareLink(coachID:).url` is
  `nil`). Its face is the tool chips' (`CoachingToolChipLabel`, the word `AppBranding.Coaches.Share.action`
  with `DesignTokens.Symbols.share`). The chip is handed its coach and nothing else, by a row that knows no
  composition root, so what makes the sheet travels through the environment: where `\.coachSharing` holds a
  `CoachSharing`, a tap sets `presented` to `sharing.makeViewModel(for: coach)`, one model per presentation,
  and the chip's own `.sheet(item:)` raises `CoachShareSheet` with the QR code; where nothing set it (a
  preview) the chip is the system's share of the link alone (`ShareLink`; since 2026-12-13 `ShareButton`
  over the request `.coachPage(link, coachID: coach.id)`). The pane is no sheet, so the
  chip may present one. Both forms carry `coachingShare`
  [`lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip.chip`,
  `lily/Features/Coaches/Views/CoachShareChip.swift:CoachShareChip.label`].
- `[lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing]` (2026-12-11, Phase 2): the
  environment's `coachSharing` is `nil` unless the modifier set it. The modifier keeps one `CoachSharing` in
  `@State` for the life of the view it is on (`dependencies.coachSharing` makes a new one on every read), so
  the environment below does not change with every pass of that view's body. It is applied once, on the
  root, by `inviteLinkSheets(dependencies:)`
  (`lily/Features/GroupChats/Views/InviteLinkPresenter.swift:inviteLinkSheets`,
  [GroupChats Views](../../GroupChats/Views/EGM.md)), the one place over every screen that is given the
  root's dependencies; a screen that holds the dependencies itself (`CoachPageView`) asks them and reads no
  environment [`lily/Features/Coaches/Views/CoachSharingEnvironment.swift:CoachSharingProvider`].
- `[lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet.body]` (2026-12-11, Phase 2): a coach's
  own page to pass on, top to bottom: whose page it is (the name, with the headline as its caption when it
  is not blank); the link as a QR code on its light tile, to scan off the screen or a printed sheet, with
  the line `Share.scanHint` under it; the link in full on a card; the system's share as the call to action
  and Copy as its quiet sibling, which reads `Share.copied` in place while `viewModel.justCopied` and so
  needs no popup (`LinkShareCard`, which the group chat's invite link sheet draws too,
  [Components](../../../Core/UI/Components/EGM.md)). Where the device drew no code (`viewModel.code` is
  `nil`) the code and its line are left out and the sheet shares the link alone. The code is labelled
  `Share.codeLabel` for VoiceOver and stands on white, never on the aurora or on glass (`QRCodeView`). The
  view model is a `let`: the sheet is presented by it as the item, one per presentation. Nothing here can
  fail and nothing is written to a backend, so the sheet mounts no popup and locks no swipe
  (`lilyFormSheet()` without an error center): it may be swiped away at any moment, and Done calls
  `dismiss()`. It is presented by `CoachPageView` (the caller's own page) and by `CoachShareChip`, neither of
  which stands in a sheet [`lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet.code`,
  `lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet.linkIdentifiers`].
- `[lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard.body]` (2026-12-11; it takes the place
  and the identifier, `coachingStats`, of the stats line, `CoachingDashboardView.stats`, which stood on the
  pane from 2026-12-07, slice Y4, and was removed 2026-12-11 with `awaited`, `rating` and `links`): the
  coach's week in one line, under the caption `Dashboard.yourWeek` ("Your week"). The line is
  `CoachingWeekLine` ([`../Models/EGM.md`](../Models/EGM.md)): how many confirmed sessions the week holds,
  how many of the people in them are new to the coach, and the coach's rating; a part with nothing to say is
  left out (no new client, no review yet), and the count of sessions always stands. On screen it is one
  wrapping text in `LilyTheme.Fonts.itemTitle`: the counted parts joined as a caption
  (`AppBranding.Groups.caption(line.counts)`), then, only with a rating, the separator, a lit star and the
  average (`line.ratingText`); the star is text (`Text(Image(systemName: DesignTokens.Symbols.star))` in
  `Color.lilyStar`), so it sits on the line's baseline, and the space between it and the number does not
  break, so the star never ends a line alone. Read aloud the line is `line.spokenText`, the rating named where
  the screen draws a star ("6 sessions · 2 new clients · Rating 4.9"); the stats line it replaces drew the
  shared `RatingLine(average:count:)`, or `AppBranding.Coaches.Find.noReviews` without an average, beside
  `Dashboard.sessionsThisWeek(_:)` (removed 2026-12-11). The card and its caption stand from the first frame;
  the line is drawn only once `hasLoaded` (the bookings answered), since a count drawn from no bookings would
  read as a fact: until then it keeps its room at opacity 0, hidden from accessibility, and it fades in under
  `.animation(.arrival, value: hasLoaded)`, under either motion preference, since nothing moves for it (the
  stats line's count had the same rule since 2026-12-10, through a hidden copy).
  `ValidationHint(Dashboard.paused)` stands under the line only while `isPaused`.
  `.accessibilityElement(children: .contain)` precedes `coachingStats`, and the line itself is
  `coachingWeekLine` [`lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard.text`,
  `lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard.star`].
- `[lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentSection.body]` (2026-12-12, Phase 3):
  "Recent sessions" is the pane's last section, after the sessions still to come, and the coach's way to a
  finished session's page and its notes: until then the pane showed a session that is over only on today's
  line, on its day. The rows are `agenda.recent`
  (`CoachingAgenda.recent`, [`../Models/EGM.md`](../Models/EGM.md)): the confirmed sessions that have ended
  at the pane's `moment`, the latest first, so a session joins the list at the minute it ends, with nothing
  read for it; one that started today stands on today's line as well. With no such session there is no
  section at all, no heading and no quiet line. The section is folded: it shows the first
  `AppConfig.Coaches.recentSessionsBatch` rows (3), "Show more" reveals a batch more each time, and "Show
  less", offered once the section grew, folds it back to the first batch (`ListFold`,
  [Layout](../../../Core/UI/Layout/EGM.md)). The two controls are the shared `ShowMoreControls`
  ([Components](../../../Core/UI/Components/EGM.md)) under `coachingRecentMore` and `coachingRecentLess`;
  they draw only where there is something to show or to fold, and each changes the rows and itself in one
  frame, without an animation (`withoutAnimation`). The fold is the section's `@State`, so it lives as long
  as the pane's view does: the minute's redraws and the pane's reloads keep it, and a pane made anew starts
  folded. It counts rows from the list's first, the latest session. The section has no state of its own for
  loading or failure: while the view model holds no bookings (before the first answer, after a failed first
  read) `agenda.recent` is empty and nothing is drawn.
  `.accessibilityElement(children: .contain)` precedes `coachingRecent`.
- `[lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentRowView.body]` (2026-12-12, Phase 3):
  one finished session: the initials of who came beside their name (`booking.shownBookerName`, the
  placeholder for an account that is gone), what the session was and its day (`row.facts(format, relativeTo:
  moment)`, the offer's name and the day in the pane's format, "Yesterday" for the day before `moment`), and
  what there is to say of its notes: `SessionNotesMark` once they are written (`row.hasNotes`); else, while
  the coach may still write them (`row.invitesNotes`), the quiet label `Notes.write` ("Write notes") with
  the notes' glyph in the caption font and `.secondary`; else nothing (nothing is written and the account of
  the person who booked is gone, for whom the coach may write none). The label is no button: the row is one
  plain-style link to
  `SessionDestination(booking: row.booking, role: .coach)`, the session's page, which offers the notes; a
  chevron ends it. It is one combined element under `coachingRecentRow(id)`, so its label carries the name,
  the facts and the notes' word in that order, read off the views it draws; the model's wording of that
  word, `CoachingRecentRow.notesLine`, is read by no view. Unlike the header of the pane's cards (of a pack's
  cards alone since 2026-12-13), the name leads to the
  session, not to the person's profile, and the row is never disabled
  [`lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentRowView.notes`].
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard.body]` (2026-12-07, slice Y4): what a
  request says, top down: who asks and whether the coach has had them before (`booking.clientLine(format:)`),
  the offer, the session's day and hours worded against `moment`, the place, since 2026-12-12 (Phase 3)
  another time the coach proposed for it while that stands (the `CoachingSessionCard.body` entry below), the
  note only when it is not blank
  (`nonBlankTrimmed`, inside `Dashboard.quoted(_:)`), and `Dashboard.asked(_:)` around `format.ago(booking.
  createdAt, relativeTo: moment)`. `.accessibilityElement(children: .contain)` precedes `coachingRequest(id)`.
  Since 2026-12-11 the card is handed the pane's `format` and `moment`, so its day, its hours and the request's
  age are worded on the coach's own clock against the minute the pane is drawn at, and everything between the
  person's header and the buttons (the facts, the note, the age) is one `CoachingSessionLink`, which opens the
  session's page; the header still opens the person's profile and the buttons are the link's siblings, so a
  tap on Approve never opens the page. (Since 2026-12-13 the card is a `SessionOpenCard`: a tap anywhere on
  it that is not Approve, Decline or the circle opens the session's page through `viewModel.open(booking)`,
  the header among the lines, which no longer opens the person's profile; the profile is one tap further,
  on the session page's header. The buttons stand over the card, outside its button, so a tap on Approve
  still never opens the page, and a tap just beside a capsule, inside its tap room, is the capsule's.)
  The two answers stand side by side with the chat at the trailing edge, or the chat under them where they do
  not fit (`ViewThatFits`; since 2026-12-13 the answers are a `CardButtonsRow`, side by side or under each
  other, Approve `lilyCardButton(.primary)`, the card's one call to action, Decline `lilyCardButton()`, and
  the circle always ends the row, on the card's content edge). Since 2026-12-11 (Phase 2) Approve calls
  `viewModel.askToApprove(booking)`, which
  raises the invitation's sheet and approves at once only for someone who cannot be written to (until then
  it called `viewModel.approve(booking)`, the approval at the tap); Decline only asks
  (`viewModel.askToDecline(booking)`). The buttons stay as they are while an answer is out: the view asks
  nothing of `viewModel.busy`, the view model drops a second tap. The chat is `CoachingChatButton` (its entry
  below); until 2026-12-11 the card drew it itself while the build had chat (`viewModel.offersChat`,
  a property then) and disabled it for a booker whose account is gone (`booking.isBookerDeleted`)
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard.actions`] (the private `actions`
  until 2026-12-13; the private `answers` and the card's `body` since). The conversation is no item
  push of the pane (2026-12-07, slice Y6a): the view model hands it to its `onConversation`, which the container
  wires to `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/App/AppDependencies+CoachingPane.swift:makeCoachingDashboardViewModel`, in
  `AppDependencies+Coaches.swift` until 2026-12-12), so the chat stands on
  `coachesPath`, where a landing on the tab's root sees a page and starts a new stack; pushed as an item it was
  invisible to the path and a landing over it lost the tab bar
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.body]` (2026-12-11, Phase 2): the
  sheet a coach approves a request on, a form sheet. Top to bottom: who asks for what and
  when; the invitation that goes with the approval, in a field of its own; the line that the confirmation in
  the chat says the rest; the switch, when it applies; and the two approvals. Two screens present it, each
  over its own view model's `inviting` and each with its own write as the sheet's `approval`:
  `CoachingDashboardView` (Approve on a request's card) and `SessionPageView` (Approve on a session's page);
  neither stands in a sheet. The sheet never closes itself after an approval: the screen that raised it
  clears `inviting` once the request is answered or can no longer be, and a refusal (a message the backend
  does not take, a request that moved) shows in the popup mounted on the sheet, which stays for another try
  where the request still waits ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). While an approval is out,
  or the save of the usual text that follows it (`viewModel.isApproving`), the swipe is locked and Cancel is
  disabled (`lilyFormSheet(errorCenter:lockedWhile:)`); otherwise Cancel calls `dismiss()` and approves
  nothing. Any scroll lowers the keyboard at once (`.scrollDismissesKeyboard(.immediately)`), since the
  approvals stand under the field. The switch comes and goes with what is typed, and the buttons under it
  make room under `.animation(motion.allowsMovement ? .snappy(duration: DesignTokens.Duration.fast) : nil,
  value: viewModel.invitation.offersSavingUsual)`: where movement is off they stand lower at once.
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.summary]` (2026-12-11, Phase 2):
  three lines, each a `Label` with its glyph in one `.iconColumn`: who asks (`booking.shownBookerName`, the
  tombstone's for an account that is gone), what for (`booking.offerLine`, the offer with its length and
  price; `viewModel.offerLine` since 2026-12-12) and when (`viewModel.format.session(from:to:)`: in the app's
  language, on the coach's own clock, as the Coaching pane words it). Since 2026-12-13 a session taken from a
  pack has a fourth line, under what for and in the same column: `viewModel.packLine`, "From a pack of 5",
  beside the pack's glyph (`DesignTokens.Symbols.playerPack`). It stands in the price's place: the offer's
  line of such a session names the offer and its length alone ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  A session asked for by itself keeps the three. `.accessibilityElement(children: .contain)` precedes
  `approveInviteSummary`.
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.invitation]` (2026-12-11, Phase
  2): the field opens filled in (one generated line that greets the person by their first name and names
  the day, the time and the place, then the coach's usual text when one is stored: `ApproveInvitation`,
  [`../Models/EGM.md`](../Models/EGM.md)), so a placeholder would never show: the field has none, and its
  name stands over it as text hidden from accessibility, `ApproveInvite.fieldTitle(booking.bookerFirstName)`
  ("Your invitation to Piotr"), which is also the field's accessibility label. The field grows from
  four to ten lines (`DesignTokens.Layout.approveInviteLines`), capitalises sentences and writes
  `viewModel.invitation.text`. `ValidationHint(AppBranding.Forms.tooLong(limit:
  AppConfig.Coaches.invitationLimit))` (600) shows under it while `viewModel.invitation.isTooLong`, judged in
  code points on the trimmed text. The line under the field, `ApproveInvite.confirmationNote` ("The
  confirmation in your chat carries the place, directions and the calendar."), always stands. Since
  2026-12-13 it is `ApproveInvite.confirmationNote(hasVenue: booking.venue != nil)`: for a session without a
  venue it reads "The confirmation in your chat carries the day and the time. Say here where you meet.", and
  the line the field opens on names no place for such a session
  ([`../Models/EGM.md`](../Models/EGM.md), `ApproveInvitation`).
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.saveUsual]` (2026-12-11, Phase 2):
  one switch with two titles, drawn only while `viewModel.invitation.offersSavingUsual`: what the coach
  wrote beyond the line for this person is not what is stored, and kept, the next invitation would still fit
  the limit. It reads `ApproveInvite.saveUsual` ("Save as my usual text") where turning it on keeps that
  text, and `ApproveInvite.removeUsual` ("Remove my usual text") while `viewModel.invitation.removesUsual`: a
  usual text is stored and the coach left nothing of it. It is bound to `viewModel.savesUsualText`, off
  until the coach turns it on, and the view model turns it off again whenever what it would do changes from
  keeping to removing or back. A field that holds the invitation as it opened offers no switch. The switch
  fades in and out (`.transition(.opacity)`) and carries `approveInviteSaveUsual`; what is kept, and that it
  is saved only after an approval that landed, are the model's and the view model's rules
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.approvals]` (2026-12-11, Phase 2):
  two buttons, both `AsyncButton`s that stay as they are while the approval is out; the view model drops a
  second tap. "Approve and send" (`ApproveInvite.send`, the prominent one, `approveInviteSend`) calls
  `viewModel.send()`; its action is `nil`, which turns the button off, while `!viewModel.invitation.canSend`:
  there is no text to send, or more than the limit. "Approve without a message"
  (`ApproveInvite.withoutMessage`, a text button in ink, `approveInviteWithoutMessage`) calls
  `viewModel.approveWithoutMessage()` and is never off: an emptied or overlong field still lets the coach
  approve [`lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet.sendAction`].
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionCard.body]` (2026-12-07, slice Y4): the
  mark is the stored status's name with the tick (`SessionMark(text:isConfirmed: true)`; since 2026-12-13
  `SessionMark(booking:now: moment)`, the same words and the same tick while the session is ahead); the
  cancel (a `lilyTextButton` in the caption font, since 2026-12-13 a `lilyCardButton()`, titled
  `Sessions.cancelSession` under `coachingCancel(id)`) draws only
  while `booking.canCancel(now: moment)`, so a session that has begun offers none, and it only asks
  (`viewModel.askToCancel(booking)`). The two share the card's last row, the shared `SessionActionRow`: the
  mark at the card's leading edge and the cancel at its trailing edge, or under each other where they do not
  fit. This card sets no `sessionActionsInset` (`SessionCard` alone does; the inset was removed 2026-12-14),
  so the row's inset form and its
  full-width form are one here. `.accessibilityElement(children: .contain)` precedes
  `coachingSession(id)`. Since 2026-12-11 the row's action is an `HStack` of the cancel, while there is one,
  and the chat circle (`CoachingChatButton`), so a confirmed session carries the way to the conversation too;
  the facts are a `CoachingSessionLink` to the session's page and name the place (`showsPlace: true`), worded
  in the pane's `format`. (Since 2026-12-13 the card is a `SessionOpenCard`: a tap anywhere on it that is not
  the cancel or the circle opens the session's page through `viewModel.open(booking)`, the header leads
  nowhere by itself, the row's action is the cancel alone and the circle ends the card's last row as the
  open card's `chat`. `CoachingSessionLink` is gone.) Since 2026-12-12 (Phase 3) the facts of both cards are
  handed `proposalReader:
  .coach`, so each says, as the last line inside its link, when a new time stands for its booking: on a
  confirmed session's card either side's proposal (the client's reads "New time proposed: ...", the coach's
  own that it waits for the client), on a request's card another time the coach proposed for it. The card
  offers no answer to a proposal; a client's also stands as a row under "To answer", and both lead to the
  session's page.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionLink.body]` (gone by 2026-12-15) (2026-12-11; removed
  2026-12-13, when the whole card became the way to the session's page, `SessionOpenCard`, whose button
  carries `coachingOpen(id)` and reads the card's lines, the person's among them): the part of a card
  on the Coaching pane that opens the session's page: everything between the person's header, which opens
  their profile, and the card's buttons. It is a plain-style `NavigationLink` whose value is
  `SessionDestination(booking: booking, role: .coach)`, so the page opens on the booking the card drew and on
  the coach's side; its label takes the card's whole width and its whole rectangle is the hit area
  (`contentShape(.rect)`). The link is one combined element under `coachingOpen(id)`, on the request's card and
  on the confirmed session's alike, which never stand on the pane together for one booking.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingChatButton.body]` (2026-12-11): the chat circle of
  either card. It draws only while `viewModel.offersChat(for: booking)`: nothing in a build without chat and
  nothing for someone whose account is gone, where until 2026-12-11 the circle stood disabled. It is an
  `AsyncButton` that calls `viewModel.openChat(with: booking)`, keeps its look while the conversation opens
  and carries `coachingChat(id)` with the label `AppBranding.People.message`; a second tap while one is
  opening is dropped behind the view model ([`../Services/EGM.md`](../Services/EGM.md)). Since 2026-12-13
  the same circle stands on a pack request's card (`init(packRequest:viewModel:)`): drawn only while
  `viewModel.offersChat(with: row.client)`, by the rule a session's card has, it calls
  `viewModel.openChat(with: row.client)` and carries `coachingPackChat(id)` with the same label. Both cards'
  circles go through the pane's one view model and its one messenger, so a tap on one while the other's
  conversation is opening is dropped ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader.body]` (2026-12-07, slice Y4): the
  whole header is one plain-style link to the person's profile, one combined element under
  `coachingPerson(id)`, disabled for someone whose account is gone. (Until 2026-12-13. Since then the header
  is no link and carries no identifier: on a session's card it is part of the lines that open the session's
  page, and only a pack's card, which has no page, makes it the way to the person's profile, through the
  private `CoachingPackPerson` under `coachingPackPerson(id)`.) The name is `booking.shownBookerName` (the
  tombstone's for a deleted account) and the initials are that name's. The initials stand beside the lines,
  and over them at the accessibility type sizes, where a column beside would leave the name no width: since
  2026-12-12 (Phase 3) by `InitialsBeside`, handed `alignment: .center` so the initials stay centred on the
  name and its caption as they were; until then by the header's own `layout` (removed 2026-12-12), and the
  header no longer reads the type size
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader.lines` (gone by 2026-12-15)].
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.body]` (2026-12-07, slice Y4):
  the page reads the rules from the store (`store.coach?.weeklyHours`, none without a coach), never from the
  view model, so a rule saved in its editor shows as soon as the store holds it; "Add hours" is offered while
  the rules have room (`[WeeklyHours].hasRoom`, the rule the draft's `canAddRule` reads,
  [`../Models/EGM.md`](../Models/EGM.md)). The week's head is the lazy stack's section
  header and is pinned (`pinnedViews: [.sectionHeaders]`) at every type size, so it stays in place while the
  rows pass under it and a half hour far down the day still stands under its date. The page mounts no popup of
  its own and has no sheet: its editors are pushed on the Coaches stack.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.weekHead]` (2026-12-07, slice
  Y4): the week between its two arrows over the day columns' head, on one plate of the app's glass
  (`lilyGlass(in:)`). `previousWeek` and `nextWeek` are `nil` where `viewModel.canShowPreviousWeek` or
  `canShowNextWeek` is false, which turns that arrow off. The columns' head draws from the first frame (2026-12-10; only once the week had a grid before, so the plate
  grew and shrank with every week shown): from `viewModel.grid`, else from `WeekGrid(span: viewModel.week)`,
  the week's days without a cell, with `isMarked` answering `viewModel.isChanged(day:)` (false before the
  week answered) and `onReset` running `viewModel.resetDay(_:)` in a `Task`; it wears `.animation(.arrival,
  value: viewModel.state.phase)`, as the booking page's head does, so the marks of changed days come with the
  answer on the clock the hours under them fade in on. A reset is seen at once (2026-12-07, slice Y6a): the view model shows
  the general hours the store knows on the column's changed dates before anything is answered, so the day's
  mark and its menu go with the tap, and the week is read again behind it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `ValidationHint(ScheduleEditor.tooManyStretches)` stands
  under the columns' head, on the plate, only while `viewModel.hitStretchLimit`. The head and the grid follow
  the type size only up to
  `DesignTokens.Layout.slotGridLargestType` (`.dynamicTypeSize(...)` on each): seven columns of half hours are
  a chart, and past that size a column no longer holds a weekday or a time; everything around them follows the
  user's size.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.week]` (2026-12-07, slice Y4):
  `.loading` (and `.empty`, which this page's view model never answers) is a `LoadingSpace` (a `ProgressView`
  until 2026-12-10); the three stand in one place that wears `.arrivalFade(on: viewModel.state.phase)`, so a
  week's hours fade in under the head while a grid edited in place stays the view it was; `.grid` is the
  grid as one container under `coachHoursGrid` (`.accessibilityElement(children: .contain)` first) over the
  footnote `ScheduleEditor.bookingsFootnote`; `.failed` is `EmptyStateView.loadFailed` with the title of
  `ErrorMessageMapper.message(for: .scheduleUnavailable)`, the line `AppBranding.Groups.loadFailedMessage` and
  the button `AppBranding.Groups.tryAgain`, which runs `viewModel.reload()`. The grid is always the seven
  columns (`CoachWeekGridView`): this page has no day-by-day form. The legend over it words three looks:
  `ScheduleEditor.open` (`free`), `ScheduleEditor.booked` and `ScheduleEditor.requested`, and since 2026-12-12
  (Phase 3) a fourth, `ScheduleEditor.proposed` ("Proposed time") in the look `proposed`
  [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.singleDays`].
  Which rows the grid draws (2026-12-07, slice Y6a) is the grid's own rule, given to it by the view model
  (`WeekGrid.EditorRows`, [`../Models/EGM.md`](../Models/EGM.md)): the half hours that hold something (an open
  half hour, a request, a session) with `AppConfig.Coaches.scheduleEditorMargin` minutes (an hour) of closed
  rows around each, so a stretch is lengthened by a tap; for a week that holds nothing, every half hour of
  `AppConfig.Coaches.scheduleEditorRows`, so there is something to open; and the hours the coach asked to see.
  Until then the page drew every half hour of the editor's range in every week. Where the rows skip hours, and,
  within `editorRange`, before the first row and after the last, the grid draws one `CoachGridGap` that names
  the hours left out ("13:30 – 16:00"). On this page the mark is a button, since the page passes `onExpand`:
  read aloud as `AppBranding.Coaches.Hours.showHours(_:)` around those hours, identified by `coachHoursGap(_:)`
  with the first time it skips, at least as tall as a control (`DesignTokens.Layout.controlHeight`) and carrying
  `DesignTokens.Symbols.expandRows` before the hours; a tap calls `viewModel.expand(_:)`, which adds the range
  to `expandedRows`, and the grid is built again with those hours as rows of closed half hours to open
  (`lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap`). What was expanded is the view model's, kept
  for every week it shows while the page lives and gone with the page; an empty week shows the whole range
  whatever was expanded.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.cell]` (2026-12-07, slice Y4):
  what stands in a cell of the coach's own grid. `.open` and `.closed` go to `hours`: while
  `viewModel.canToggle(day:row:)` a plain-style `Button` that calls `viewModel.tap(day:row:)`, drawn in the look
  `free` with its time when open and `closed` otherwise, its whole rectangle the hit area; one that can no
  longer change is no button: an open one is drawn in the look `taken`, a closed one as the dot, both hidden
  from accessibility. Since 2026-12-07 (slice Y6a) `canToggle` also answers false while the answer on screen is
  not current (`isCurrent`: its version is the change counter's,
  `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent`):
  a tap is computed from the week on screen, so while a read is owed (a rule was edited, a day is being reset,
  a write failed) no half hour of the week is a button, the open ones stand dim, and the buttons come back with
  the read. `.requested` is a plain-style `Button` that calls the same `tap(day:row:)`, which leads to
  the request ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); `.booked` is no button. Both draw through
  `block`: the look is given `CoachSlotRun(start:from: booking.startsAt, to: booking.endsAt)` and the label is
  the initials of `booking.shownBookerName`, so the booking's first half hour draws the whole block and the
  later ones only take the touch. `.free` and `.taken`, which a schedule answer never holds, draw the closed
  dot, hidden from accessibility. Since 2026-12-12 (Phase 3) a fifth kind of cell: `.proposed(booking,
  start)`, a half hour a new time holds that was proposed for a booking and is not answered yet
  (`WeekGrid.Cell`, [`../Models/EGM.md`](../Models/EGM.md)). It is a plain-style `Button` in the look
  `proposed`, with no label and through no `block`: every half hour of the proposed time is its own dashed
  cell with the mark of a new time, where a request and a session draw one block over their length. A tap
  calls the same `tap(day:row:)`, which for such a cell toggles nothing and lands on the Coaching pane, where
  the booking the time is proposed for stands, as a requested half hour lands there for its request
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), [App](../../../App/EGM.md)). The session's own half hours
  stay as they were, a filled
  block, beside the proposed ones
  [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.
  hours`, `lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.block`].
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.spoken]` (2026-12-07, slice Y4):
  VoiceOver reads a cell as the day and the time joined by `AppBranding.Coaches.Schedule.dayTimeSeparator`,
  then what stands there (`ScheduleEditor.open` or `closed`; the booker's shown name and
  `ScheduleEditor.requested` or `booked`), joined by `AppBranding.Groups.caption`; a closed cell's time is the
  grid's `instant(day:row:)`. Cells are identified by `coachHours(_:day:time:)`: the state (`open`, `closed`,
  `requested`, `booked` and, since 2026-12-12, Phase 3, `proposed`), the column (0 is the week's first day)
  and the digits of the row's `wireText`, so a
  toggled half hour changes its identifier. A proposed half hour is read as the day and the time, the shown
  name of the person the booking is with and `ScheduleEditor.proposed`. An open half hour carries its time
  (`format.cellTime(start)`) at
  every type size the grid follows
  [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.hours`,
  `lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.identifier`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOffersView.body]` (2026-12-07, slice Y4): the
  list is the stored coach's offers (`store.coach?.offers`, none without a coach), read from the store, so an
  offer saved in its editor shows as soon as the store holds it; "Add offer" is offered while they have room
  (`[CoachOffer].hasRoom`, the rule the draft's `canAddOffer` reads, [`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor.body]` (2026-12-07, slice Y4): a
  coach's edit of one offer is saved at once. The editor is made once per page from the stored coach, and the
  page is the shared one over it (`CoachOfferEditorPage(editor:offerID: route.offerID, standsInWizard:
  false)`): for a coach `editor.apply` sends the draft with the edit and answers whether it stands
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the page leaves only when the save landed, and a
  refused edit's reason stands under the fields. `CoachingRuleEditor` does the same for a rule
  (`CoachRuleEditorPage(editor:index: route.index, standsInWizard: false)`); the week grid behind it then
  reads the hours again, since the save moved the coach-changes counter
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingRuleEditor.body`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.body]` (2026-12-07, slice Y4):
  the headline, the text, the sports, the place and whether the coach is listed and, since 2026-12-08 (slice
  Y7), the name the coach is listed under are edited in the editor's
  draft and sent together by Save, which calls `editor.save()` and is enabled while `editor.canSave ||
  editor.isSaving`: something changed, nothing is wrong and, once tapped, unchanged while the save is out. The
  back button is hidden while `editor.isSaving`. Since slice Y7 a changed name alone is something to save, the
  editor writes it through the profile's rename before the coach, and the page drops the save's outcome (`_ =
  await editor.save()`): it stays whatever the answer, a failure is the popup's, and a save the backend refuses
  for want of a name leaves a name field that still showed the stale name empty, with its line asking for one,
  which keeps Save off ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The hint under the fields is the first of
  `editor.draft.issues`, the route's own (the first of `editor.issues` until slice Y7): a name issue is said
  once, by the line under the name field, though it keeps Save off all the same, through `editor.canSave`.
  Since 2026-12-11 (Phase 2) the place section holds the meeting point too (`CoachMeetingPointField` under
  the pick-on-map row, over the page's own `@FocusState isMeetingPointFocused`), edited in the same draft
  and sent by the same Save; a changed meeting point alone is something to save, and an emptied one clears
  what was stored. The page's hint leaves the meeting point's issue out as it leaves the name's: it is the
  first of `editor.draft.issues` that is not `.meetingPointTooLong` (`pageIssue`), the field's own line says
  that one, and Save stays off for it all the same
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.pageIssue`]. Since 2026-12-13
  the section is the area the coach works in (`CoachPlaceFields`, with the line `Become.placeCaption` under
  the map's row) and then `CoachVenueFields`, the venue and, once one is named, its meeting point, over
  `@FocusState venueField: CoachVenueFields.Field?`; an emptied venue is a save that leaves the coach without
  one, and without a meeting point. `pageIssue` leaves three issues out, each said by a line of its own:
  `.placeNameTooLong` (under the venue's field), `.meetingPointTooLong` (under its field) and
  `.venueSpotNotSet` (under the map's row); Save stays off for each. The
  sports are the interests picker as wrapping chips at every type size (`prefersChips: true`), a tap going to
  `CoachDraft.toggle(_:)` (since 2026-12-13 a `FoldedTypePicker` over `.many` of the draft's sports, the
  bubbles at a form's size folded as the event's edit form folds its type, since every sport at once would
  take a page of fields; a tap still goes to `CoachDraft.toggle(_:)`, and the picker offers no "any" entry
  here [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.sports`]). The map is
  pushed on the Coaches stack by `isPickingSpot`
  (`navigationDestination(isPresented:)`), not by value, and writes through `editor.draft.pickSpot(_:)`
  (`editor.draft.area.pickSpot(_:)` since 2026-12-13). "View
  my page" draws only while the store holds a coach and pushes `CoachDestination(coach:)`: the page as anyone
  opens it, showing what is stored, not the edits here. `editor.prepare()` runs in the view's task. The page
  stays after a save [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.viewPage`,
  `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.area`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]` (2026-12-07, slice Y5):
  every destination the modifier registers leads to a built screen. The placeholder page that stood behind the
  schedule and the way into coaching until slices Y3 and Y4, and behind "Rate" until this slice, is removed with
  its last destination (`SessionReviewDestination`): the review is a sheet of the shell, not a page of a stack,
  so nothing of it is registered here.
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page]` (2026-12-08, slice
  Y7): a landing builds no page the path does not hold. `AppNavigation.showCoaches(_:)` empties `coachesPath`
  and, when pages were pushed, replaces the stack (`coachesStack`, the entry on `CoachesTab` above); SwiftUI
  then asks the new stack once for the page the old one had on top, with the path already empty. Built, that
  page was a new view with state of its own, so it made its view model and ran its task again for a screen
  that is gone a moment later: the schedule page read the first offer's current week after every request that
  landed on My sessions. So each of the eight destinations (seven until 2026-12-12, six until 2026-12-11) is
  built inside a `StackPage`
  (`lily/Core/UI/Layout/StackPage.swift:StackPage`), which builds its page only while
  `StackPageRule.builds(_:on:hasStood:)` (`builds(pathHoldsPages:hasStood:)` until 2026-12-11): the path holds
  pages (`!navigation.coachesPath.isEmpty`,
  read in the body, so the page follows the path) or this page has appeared before (`hasStood`, set in
  `onAppear`), which keeps a page that is being popped to the root drawn while it leaves. A page asked for with
  an empty path that never stood on this stack draws nothing, and its closure is not called: no view model is
  made, no task runs, no request goes. Until 2026-12-11 the rule asked whether the path holds any page, not
  which, which was enough while every landing left the path empty: this is the
  one stack these destinations are registered on (`CoachesTab`), and every page it shows by value is an entry
  of `coachesPath`. Since 2026-12-11 a landing may leave one page on the path
  (`AppNavigation.showCoaches(_:pushing:)`: a booking notice and Home's next session land on a pane with the
  session's page over it), and the new stack is then asked for the old one's top page with a path that is not
  empty. So `page(_:_:)` hands `StackPage` the destination it was asked for (`AnyHashable(destination)`) and
  what the path says (`navigation.coachesPagePath`: whether it holds pages, and the page a landing left on it
  while the path still is the landing's), and the rule builds, while the path is a landing's, the landed page
  alone: the session's page is built and the page the old stack had on top is not. Once the path moves on (a
  push over the landed page, a pop) the landing is forgotten (`AppNavigation.coachesLanded`) and any entry the
  path holds is built, as before ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The
  group, event and chat destinations the same root registers are not wrapped
  ([`../../Groups/Views/EGM.md`](../../Groups/Views/EGM.md)). Since 2026-12-12 (Phase 3) the page where a
  session's new time is picked is one of the eight: `NewTimeDestination` is an entry of `coachesPath`, pushed
  over the session's page by that page's view model, and `NewTimeView` is built inside a `StackPage` like
  the others, so a landing that replaces the stack while it stands does not build it again. It is a page of
  the path, not a sheet, and it leaves by the path: its view model pops it, and only it
  (`AppNavigation.popCoaches(from:)`), by the Coaches path as it stood when the page was built
  (`lily/App/AppDependencies+NewTime.swift:makeNewTimeViewModel`, [App](../../../App/EGM.md)).
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body]` (2026-12-11): a session's own
  page, for the person who booked and for the coach, is one view over one view model; which side the caller is
  on is `viewModel.role`, never a second screen. It goes through `LoaderScreen`: titled at once
  (`SessionPage.title`, "Session"), it draws the booking its opener or the caller's bookings hold on the first
  frame and fades in one that had to be read (`viewModel.phase`: `.arrived` with a booking, `.waiting`, `.failed`
  or `.gone` without), under an inline title and with the tab bar hidden on a compact width, both the
  loader's; a booking the backend no longer has for the caller says so (`gone`: the title and body
  of `ErrorMessageMapper.message(for: .bookingNotFound)` under the coaches glyph), and a read that failed with
  nothing to draw offers a retry (`failed`: `EmptyStateView.loadFailed` with the title of
  `.bookingsUnavailable`, the line `AppBranding.Groups.loadFailedMessage` and the button
  `AppBranding.Groups.tryAgain`, which runs `viewModel.retry()` in a `Task` and gives way to the wait while it
  runs). The page is drawn against the minute it is: the content stands in a `TimelineView(.everyMinute)` and
  is handed `minute.date` as `moment`, and what the page offers is the view model's answer at that moment
  (`actions(at:)`, `steps(at:)`, `offersAnswer(at:)`, `cancel(at:)`), so the answers, the cancel, the way there
  and the reminder's step leave when their time passes, with nothing read and no timer of the page's own; a tap
  is judged by the view model's own clock ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The page hosts
  what it presents: until 2026-12-11 (Phase 2) the chat, pushed on the page's own stack through
  `chatDestination(item:dependencies:)`, so
  Back returns to the page (since then the chat is no presentation of the view's: below); the system's
  calendar editor, its one sheet until 2026-12-11 (Phase 2), presented
  by `isAddingToCalendar`
  over `viewModel.calendarDraft` (`dependencies.calendarEditor.editor(for:)`: the system's own editor,
  prefilled, which asks for no permission, [`../../../Core/System/EGM.md`](../../../Core/System/EGM.md)); and
  the app's centred alert over `viewModel.confirmation` before a write that cannot be taken back. Since
  2026-12-11 (Phase 2) the page has two sheets, one at a time: the calendar editor and the invitation a
  coach approves a request on, `ApproveInviteSheet` over `viewModel.inviting`, which Approve sets where the
  person who booked can be written to and the view model clears once the request is answered, gone or past
  its start; the sheet's `approval` is the page's own write, `viewModel.approve(message:)`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The review
  is not one of them: "Rate your session" calls `dependencies.reviewPrompt.open(booking)`, the shell's one
  review sheet ([`../State/EGM.md`](../State/EGM.md)). Since 2026-12-11 (Phase 2) the conversation Message
  opens is a value on the Coaches path, and the view wears no chat destination and holds no item:
  `viewModel.message()` hands the conversation to the view model's `onConversation`, which the composition
  root wires to `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/App/AppDependencies+Sessions.swift:makeSessionPageViewModel`); Back from the chat still returns to
  the page. So the path says what covers the page: a landing on this session
  (`AppNavigation.showCoaches(_:pushing:)`: a booking notice, Home's next session, the session's card in a
  conversation) shows the page without pushing it over itself only while it stands alone on the path where
  a landing left it; from the session's card in the chat that stands over the page the path has moved on,
  so the landing starts from the root and pushes the session's page anew, the conversation gone with the
  old stack ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The page mounts no popup
  of its own; the invitation's sheet mounts its own. Since 2026-12-12 (Phase 3) two more things stand over
  the page without being the page's to present. The page of free starts behind "New time" is an entry of
  the Coaches path: `viewModel.pickNewTime()` hands a `NewTimeDestination` to the view model's `onNewTime`,
  which the composition root wires to `AppNavigation.pushOnCoaches(_:)`
  (`lily/App/AppDependencies+Sessions.swift:makeSessionPageViewModel`); Back from it returns to this page,
  and when that page leaves by itself it hands the booking as it then stands to this page's view model
  first, so the card of the proposal is on the first frame, before any read
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The sheet the coach's notes are written on is
  `SessionNotesSection`'s own, attached to the section inside the page's column, and mounts its own popup.
  So the page still presents two sheets and one alert; the alert now also asks before a proposed time is
  declined or withdrawn (the next entry). The minute the page is drawn at moves these too: the proposal's
  card is `viewModel.proposedTime(at: moment)` and leaves when the proposal no longer stands, and the
  notes' section is judged at the same moment, so the coach's invitation to write appears at the minute the
  session ends, with nothing read
  [`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.gone`,
  `lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.failed`].
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.question(for:)]` (2026-12-11): the
  question before a cancel or a decline is asked in the words the cards ask it with, and is exhaustive over
  `SessionConfirmation`. `.cancelSession`: titled `AppBranding.Coaches.Sessions.cancelTitle`, the destructive
  `Sessions.cancelSession` and `Sessions.keepSession` in the cancel role, with the message of the side that
  asks: `Dashboard.answerMessage` for the coach (the person who booked is told), `Sessions.cancelMessage` for
  the person who booked (the coach is told). `.declineRequest`: titled `Dashboard.declineTitle`, the
  destructive `Dashboard.decline`, `Dashboard.keepRequest` in the cancel role and `Dashboard.answerMessage`.
  The destructive button runs `viewModel.confirm(_:)` in a `Task`; the other sends nothing. A request the
  coach has not answered is withdrawn at the tap and asks nothing, as on My sessions
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) (until 2026-12-13; since then withdrawing a request asks
  first, on the page as on the cards. The switch has a fifth case, `.cancelRequest`, and both cancels are
  `cancelQuestion(_:)`, built where the cards' question is, `SessionCancelQuestion(for:as: viewModel.role)`:
  "Cancel this request?" with `Sessions.cancelRequest` and `keepRequest` for a request, `Sessions.cancelTitle`
  with `cancelSession` and `keepSession` for a session, and for either the message of the side that asks, the
  person who booked being told that the coach is told
  [`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.cancelQuestion`] (moved by 2026-12-26:
  `SessionCancelQuestion` words it and `SessionPageViewModel.askToCancel()` raises it)). Since 2026-12-12
  (Phase 3) the same alert asks before two more writes, so the switch has four cases (five since 2026-12-13).
  `.declineProposal`: titled `NewTime.declineTitle` ("Decline the
  new time?"), the destructive `NewTime.decline`, `NewTime.notNow` ("Not now") in the cancel role, and a
  message that says who is told, by the caller's side: `NewTime.declineMessage(tellingTheCoach:
  viewModel.role != .coach)`, "The coach is told, and the session keeps its time." for anyone but the coach
  and "The person is told, and the session keeps its time." for the coach. `.withdrawProposal`: titled
  `NewTime.withdrawTitle` ("Withdraw the new time?"), the destructive `NewTime.withdraw`, `NewTime.notNow`,
  and `NewTime.withdrawMessage` ("The session keeps its time."). Accept asks nothing and never reaches the
  alert. One alert, one `confirmation`: the page asks one question at a time.
- `[lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.body]` (2026-12-11): the page
  under its title, top to bottom: who it is with, what and when (`SessionPageHeader`); the place on a map that
  hands it to Maps, named under it (since 2026-12-13 only for a session with a venue: without one no map and
  no "Where" section is drawn, the spot alone being the centre of the coach's area, and while such a session
  can still take place, `booking.awaitsPlace(now: moment)`, one quiet line, "Place to be agreed", stands over
  the page's buttons, the first of which is the conversation the two agree the place in; the line stays for
  the whole life of an approved session, also after an invitation named a place, and its wording is the
  owner's open call); what one does with the session (`SessionPageActions`); where it stands
  (`SessionPageTimeline`); the note of the person who booked; and at the foot, apart from the rest, the way
  to call it off. The actions block is drawn only while there is something in it
  (`viewModel.offersAnswer(at: moment) || !viewModel.actions(at: moment).isEmpty`): nothing at all is offered
  for a session that is over with someone whose account is gone, and then no empty block stands there. The
  map's pin wears the symbol of the booking's first sport, or `DesignTokens.Symbols.pickedLocation` without
  one, and is identified by `sessionPageMap`; a tap on it leaves for Apple Maps (`EventLocationMap`). Since
  2026-12-11 (Phase 2) the place's name under the map is followed, on a line of its own, by where exactly the
  two meet there: `MeetingPointLine` under `sessionPageMeetingPoint`, only when `booking.meetingPoint` is not
  blank (`nonBlankTrimmed`). It is the booking's own, the meeting point the coach had when the session was
  asked for ([`../Models/EGM.md`](../Models/EGM.md)), not the coach's of today, on either side's page; the
  two lines share one `.iconColumn` in `.subheadline`, `.secondary`. The note
  draws only when it is not blank (`nonBlankTrimmed`), in quotation marks as the coach's card has it
  (`Dashboard.quoted(_:)`), under the heading `SessionPage.note`. The foot draws only while
  `viewModel.cancel(at: moment)` is not `nil`: titled `Sessions.cancelRequest` for `.request` and
  `Sessions.cancelSession` for `.session`, an `AsyncButton` (a plain `Button` since 2026-12-13, when either
  cancel came to ask first and `askToCancel()` became synchronous) that calls `viewModel.askToCancel()` and
  stays as it is while the cancel is out (the view model drops a second tap); it is a glass button in ink,
  never the prominent one. What a write changes and what the clock takes away morphs in place: the column wears
  `.detailMorph(on: booking)` and `.detailMorph(on: moment)`. Since 2026-12-12 (Phase 3) the column holds two
  more blocks, each drawn only while it has something to say, so the order is: the header; a new time that
  waits for an answer, or the line in its place; the place; the actions; "Where it stands"; the coach's
  notes; the note of the person who booked; the foot. Directly under the header stands
  `SessionProposalCard` while `viewModel.proposedTime(at: moment)` answers a proposal that stands, as the
  caller's side reads it. In its place, and only while no proposal stands, stands one quiet line where the
  caller meant to take a proposal back and the other side's accept came first
  (`viewModel.saysNewTimeWasTaken(at: moment)`): `NewTime.takenFirst`, "The new time was accepted before
  you withdrew it, so the session has moved.", why the session is not where the question before the
  withdrawal said it would stay. Between "Where it stands" and the note stands `SessionNotesSection`, which
  draws nothing for a session that has not ended and for the person who booked while nothing is written
  (its entry below), so on those pages the note follows the timeline as before. A session that moved to
  another time is the same page with that time on it: an accept's answer takes the booking's place, the
  header and the timeline are drawn from it, and the change morphs where it stands
  [`lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.takenFirst`,
  `lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.place`,
  `lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.note`,
  `lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.foot`].
- `[lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.person]` (2026-12-11): the top card
  names the other person of the booking (`booking.counterpart(for: role)`,
  [`../Models/EGM.md`](../Models/EGM.md)) and leads on to them: for the coach a link to the profile of the
  person who booked (`UserProfileDestination(userId:displayName:)`) with `booking.clientLine()` as its
  caption, for the person who booked a link to the coach's page (`CoachDestination(booking: booking)`, the
  value a card of My sessions pushed until 2026-12-11) without one. The link is plain-styled, one combined
  element under `sessionPagePerson`, and disabled for someone whose account is gone, whose name then reads as
  the tombstone's and carries no chevron, the link's cue. The initials stand beside the name, and over it at
  the accessibility type sizes, where a column beside would leave it no width (one `AnyLayout`). Beside the
  person, or under them where the two do not fit (`ViewThatFits`), stands how the booking stands at `moment`
  as a chip (`SessionMark(booking:now:)`; an outlined mark since 2026-12-13, which keeps its own width beside
  the person, `fixedSize(horizontal: true, vertical: false)`, and may take two lines under them), one
  combined element under `sessionPageStatus`
  [`lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.personLabel`,
  `lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.status`].
- `[lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.facts]` (2026-12-11): what was
  booked and when, in the lines the cards have (`SessionFacts` without the place, which the map under the
  card shows); for an offer that is not free, that it is paid on the spot
  (`AppBranding.Coaches.Page.paidOnTheSpot` with `DesignTokens.Symbols.price`), in a line of the same hand.
  The times are the device's (`SessionTimeFormat()`), on either side's page, and the card says so where the
  coach's clock shows another time at the session's start
  (`booking.startsOnAnotherClock(than: format.calendar.timeZone)`): the footnote
  `AppBranding.Coaches.Schedule.zoneNote(format.zoneName)` in the caption font, `.secondary`, the note the
  booking page shows; another zone on the same clock draws none.
- `[lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions.body]` (2026-12-11): what one does
  with a session, as buttons. For the coach of a request that can still be answered
  (`viewModel.offersAnswer(at: moment)`) the two answers stand first, in a row of their own: Approve, the
  prominent one, an `AsyncButton` that since 2026-12-11 (Phase 2) calls `viewModel.askToApprove()`, which
  raises the invitation's sheet and approves at once only for someone who cannot be written to (until then
  it called `viewModel.approve()`), and Decline, glass in ink, which only asks
  (`viewModel.askToDecline()`); the buttons stay as they are while an answer is out and the view model drops a
  second tap. Then the grid of `viewModel.actions(at: moment)`, in the model's order (Message, Directions, Add
  to calendar: `SessionAction`, [`../Models/EGM.md`](../Models/EGM.md)), two to a row
  (`DesignTokens.Layout.sessionActionsPerRow`) and one to a row at the accessibility type sizes, where two
  capsules no longer share a line (`[SessionAction].rows(of:)`; a row is an `AnyLayout`, side by side or under
  each other; since 2026-12-12, Phase 3, that row is `SessionButtonRow`, which the card of a proposed time
  draws too, until 2026-12-13, when that card took the cards' `CardButtonsRow`). Writing to the other side is
  the page's call to action: Message is the prominent button, and a
  glass one in ink where Approve stands over it, so the page never shows two prominent buttons. Since
  2026-12-12 (Phase 3) Message steps back for either answer the caller has to give, not for Approve alone:
  it is glass while `viewModel.hasAnswerToGive(at: moment)` (`offersAnswer(at:)` until then), which is also
  true while the caller is the one to answer a proposed time, whose Accept on the card over the grid is then
  the page's prominent button. Since then, too, the grid may hold a fourth action, "New time"
  (`SessionAction.newTime`, last in the model's order, offered to whoever may propose one: not beside a
  proposal that stands, not once the session has started): a glass button in ink titled `NewTime.title` with
  the glyph of a new time, which calls `viewModel.pickNewTime()`; that pushes the page of free starts over
  this one and does nothing while a write of the page's is out. Directions
  hands the place to Apple Maps (`booking.place.openInMaps`; since 2026-12-13 `venue.openInMaps` of
  `booking.venue`, and no button without one) and "Add to calendar" calls `onAddToCalendar`,
  both glass in ink. Which actions there are is the view model's answer, not the view's: the conversation
  only where one can be offered, the way there and the calendar only while the session can still take place
  and, since 2026-12-13, the way there only to a venue (`Booking.sessionActions`,
  [`../Models/EGM.md`](../Models/EGM.md)).
  A button's label is `DetailBarPrimaryLabel`: the title with its glyph while both fit, then the title alone,
  then the glyph; the button carries the title for VoiceOver whichever is drawn, under
  `sessionPageAction(_:)` [`lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions.button`,
  `lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions.answers`].
- `[lily/Features/Coaches/Views/SessionPageTimeline.swift:SessionPageTimeline.body]` (2026-12-11): "Where it
  stands": what has happened to the booking, each step with its moment, and what is still to come, drawn
  quietly. The steps are the model's (`SessionTimeline.steps(for:role:now:)` through the view model,
  [`../Models/EGM.md`](../Models/EGM.md)); the view draws one line per step: the mark
  (`DesignTokens.Symbols.stepDone` in `Color.lilyAccent` for a step that has happened,
  `Symbols.stepAhead` in `.secondary` for one still ahead, hidden from accessibility), the step's words for
  the caller's side (`step.title(for:role:)`, in ink when done and `.secondary` when ahead) and, where the step
  has one, its moment (`SessionTimeFormat().moment(_:relativeTo: moment)`, "Today, 18:02") in the caption
  font: the accent is on the mark of a step that is done, never on its words. A line is one combined element
  under `sessionPageStep(_:)`, by what it says (`session-step-requested`, `-waiting`, `-confirmed`,
  `-reminder`, `-ended`). The `.review` step is no line but the way to rate the session: a fitted glass button
  in ink, "Rate your session" with `DesignTokens.Symbols.starEmpty` under `sessionPageRate`, which calls
  `onRate`; the model lists that step only for the person who booked, while the session can still be
  reviewed. `.accessibilityElement(children: .contain)` precedes `sessionPageTimeline`
  [`lily/Features/Coaches/Views/SessionPageTimeline.swift:SessionPageTimeline.line`,
  `lily/Features/Coaches/Views/SessionPageTimeline.swift:SessionPageTimeline.rate`].
- `[lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard.body]` (2026-12-12, Phase 3): the
  card of a new time that waits for an answer, on either side's page. It says who proposes
  (`proposed.title`: the other side by the name they are called by, "Marta proposes a new time"; "You
  proposed a new time" to the proposer; "A new time is proposed" where a side this build cannot name is in
  it), the proposed time in full, in semibold, and under it the time the session has, named as what it would
  replace ("Instead of ..."), so the change reads at a glance. Both name their day by its date, never as
  "Tomorrow", in a `SessionTimeFormat()` of the card's own, on the device's clock like the header over it.
  The accent is on the mark beside the lines (`SessionProposalMark`), never on the words. What stands under
  the lines follows `proposed.part` ([`../Models/EGM.md`](../Models/EGM.md)), exhaustively: the side that
  answers (`.answers`) gets Accept and Decline in one `SessionButtonRow`, side by side, and under each other
  at the accessibility type sizes; the side that proposed (`.waits`) reads whose answer it waits for
  ("Waiting for Mia") and gets Withdraw alone; a reader of a proposal a side this build cannot name is in
  (`.reads`) is told and offered nothing. `.accessibilityElement(children: .contain)` precedes
  `sessionProposal`, and each line and each button carries its own identifier
  [`lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard.lines`].
- `[lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard.answers]` (2026-12-12, Phase 3):
  Accept asks nothing: an `AsyncButton`, the prominent one, that awaits `viewModel.acceptProposal()`; the
  session moves to the proposed time, and the answer takes the booking's place on the page. Decline cannot
  be taken back, and the other side may be about to answer a proposal the caller withdraws, so each only
  asks: plain glass buttons in ink (since 2026-12-13 a card's buttons, as on the lists: Accept
  `lilyCardButton(.primary)`, the card's call to action, Decline and Withdraw `lilyCardButton()`; the
  proposer's "Waiting for …" is the leading part of a `SessionActionRow` beside Withdraw, a quiet line of
  text that goes on to a second line where the card is too narrow for it) that call
  `viewModel.askToDeclineProposal()` and
  `viewModel.askToWithdrawProposal()`, which set the page's `confirmation`; the question is the page's
  centred alert (`SessionPageView.question(for:)`), whose destructive button sends the write. The buttons
  stay as they are while an answer is out: the card reads nothing of the view model's busy state, and the
  view model drops a second tap and asks nothing while a write is out
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The card holds no state of its own: it is drawn from the
  `ProposedTime` the page reads at its minute, so it goes when a write's answer carries no proposal and
  when the proposal no longer stands. While the card offers Accept the page's Message is glass (the
  `SessionPageActions.body` entry above), so Accept is the page's one prominent button.
- `[lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.body]` (2026-12-12, Phase 3): what
  a session's page shows of the coach's notes is `SessionNotesContent` for the caller's side at the page's
  minute ([`../Models/EGM.md`](../Models/EGM.md)), exhaustive over its three cases. `.nothing` (the person
  who booked while nothing is written; anyone before the session ended) is no view at all: no heading, no
  room, and nothing a sheet hangs on. `.invitation` (the coach of a finished confirmed session nothing is
  written about, while the account of the person who booked is still there) is one quiet line and the way
  to the sheet, "Write notes", a fitted glass button in ink (a card's quiet capsule, `lilyCardButton()`,
  since 2026-12-13), never the prominent one. `.notes` is the notes
  as both sides read them: what was worked on, in a card; the homework, only where there is some, in a card
  of its own under the heading "Homework", whose glyph wears the accent while the word is ink; and a last
  line that says when they were written (`SessionTimeFormat().moment(notes.writtenAt, relativeTo:
  moment)`, in the device's zone as the page's other moments are) and, once `notes.updatedAt` is set, that
  they were edited (`Notes.stamp(_:isEdited:)`), with the coach's "Edit" at its end, a text button in the
  caption font (a card's quiet capsule, as "Write notes" is, since 2026-12-13), only where `canEdit`. Notes the
  booking carries are shown whatever the device's clock says
  of the session's end. Both texts can be selected, to copy an exercise out of them. The section is one
  container under `sessionNotes` and morphs in place when its content changes (`.detailMorph(on:
  content)`), so the notes take the invitation's place where it stood
  [`lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesBlocks.body`,
  `lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesInvitation.body`].
- `[lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.latest]` (2026-12-12, Phase 3):
  what a save or a removal answers is drawn at once, before the page has read the booking again. The
  sheet's view model is handed a closure that stores what the write left (`written`, a `SessionNotesWrite`:
  the booking as answered, beside the notes the sheet opened on), and the section draws
  `booking.holdingLatestNotes(against: written)`: the page's copy, unless that write is ahead of it. The
  page reads the booking again behind the write, and a copy of the page's that is older than the write
  changes nothing on screen: an older copy does not take a save back, and after a removal none puts the
  notes back ([`../Models/EGM.md`](../Models/EGM.md)). Once the page's copy carries what a save stored, or
  notes changed after it, the answer is let go (`.onChange(of: booking.notes)`, `written?.isReached(by:
  booking)`), so notes taken down elsewhere afterwards do not stay on screen by it; a removal is never
  caught up with by sight, since a copy without notes may as well date from before they were written.
  `written` is the section's `@State`, so it lives as long as the page's view does. The sheet is
  `.sheet(item: $editing)`, the booking whose notes are on it: the invitation's button and "Edit" both set
  it to `latest`, so the sheet opens on the notes as they are drawn, the last write's included. It hangs on
  the `DetailSection`, the one container the invitation and the notes both stand in, so it stays up while
  a write turns one into the other. Its view model is built per presentation by
  `dependencies.makeSessionNotesViewModel(for:onWritten:)` and kept by the sheet in `@State`. The section
  stands on a page, so the sheet is the one layer of sheets
  [`lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.openSheet`,
  `lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.letThePageCount`].
- `[lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesSheet.body]` (2026-12-12, Phase 3): the
  sheet a coach writes a finished session's notes on is a form sheet around the shared `DraftScreen`, as
  the profile's editors are. `lilyFormSheet(errorCenter:lockedWhile:)` gives it the form's sizing and the
  drag indicator, refuses the swipe while `viewModel.isSubmitting` (the save or the removal is out) and
  mounts the popup on the sheet, which is drawn above the root's. `DraftScreen` gives it the inline title
  "Session notes", Cancel at `.cancellationAction` under `sessionNotesCancel`, off while a write is out, and
  Save at `.confirmationAction` under `sessionNotesSave`, on only while the view model can submit (a valid
  draft that says something the booking does not hold already) or is submitting; it runs
  `viewModel.prepare()` as it appears, calls `viewModel.submit()` and dismisses once `viewModel.isDone`,
  which a save and a removal both set. A write that did not land leaves the sheet as it was, with its words;
  what went
  wrong shows in the sheet's popup. Each field stands under its name as text, not as a placeholder: an edit
  opens them filled in, and a placeholder would never show; the name is hidden from accessibility and is
  the field's label instead. The fields grow with their text within their line limits and capitalise
  sentences; the form bounces only when it is longer than the sheet and lets the keyboard go with a drag. A
  field says that it holds too much only while it does: `ValidationHint(AppBranding.Forms.tooLong(limit:))`
  under the field whose issue the draft reports (`.summaryTooLong` against
  `AppConfig.Coaches.notesSummaryLimit`, 1000; `.homeworkTooLong` against
  `AppConfig.Coaches.notesHomeworkLimit`, 600). A missing summary draws no hint and only keeps Save off;
  the homework may be left empty
  [`lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesForm.crossed`,
  `lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesField.body`] (gone by 2026-12-26:
  `SessionNotesForm` draws both fields through `CaptionedTextArea`).
- `[lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesForm.removeButton]` (2026-12-12, Phase 3):
  notes that exist are removed from the sheet that edits them. Under the fields, only while `model.isEdit`
  (the sheet opened on notes; a first write offers nothing to remove), stands "Remove notes" at the column's
  width: a destructive-role text button in red, as the destructive end of a page is, so it never reads as
  another way to save. It asks first: the tap calls `model.askToRemove()`, which sets `removalAsked`, and
  the centred alert over it, attached to the sheet and not to the page under it, is titled
  `Notes.removeTitle` ("Remove these notes?") with the message `Notes.removeMessage` ("Your client will no
  longer see them."), the destructive `Notes.remove`, which runs `viewModel.remove()` in a `Task`, and
  `AppBranding.Forms.cancel` in the cancel role, which sends nothing and keeps the sheet and its words. The
  button stays as it is while a write is out; the view model drops the tap. A removal that lands closes
  the sheet as a save does, and the page under it offers the invitation again.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-07, slice Y5): one sheet
  for the three ways to a review (the prompt, "Rate", "Write a review"); it knows none of them, only its view
  model, which the shell builds per presentation through `dependencies.makeCoachReviewViewModel(for:)`
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`). It is the question first, `question`,
  `starRow` and `notNow`, and the whole form once a star is chosen: `form` draws only while
  `viewModel.isWriting`, under the stars, fading in (`.transition(.opacity)`); where "Post review" and "Not
  now" then stand is `pinsPost`'s rule, below. The sheet closes itself in one case,
  `.onChange(of: viewModel.isDone)` calling `dismiss()`: the review is posted, or the
  session can no longer be reviewed ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). "Not now" calls
  `dismiss()` and a swipe closes it too; "Not now" is disabled and the swipe locked while `viewModel.isPosting`,
  and the popup is mounted on the sheet (`lilyFormSheet(errorCenter:lockedWhile:)`), so a refused post is drawn
  over it. Any drag of the form sends the keyboard away (`.scrollDismissesKeyboard(.immediately)`): until
  2026-12-07 (slice Y6a) that was the one way to reach "Post review", which stood under the keyboard while the
  text was typed, and it still is at the accessibility type sizes, where the button is the form's last row.
  The scroll view bounces only when its content is taller than the sheet
  (`.scrollBounceBehavior(.basedOnSize)`). `.accessibilityElement(children: .contain)` precedes
  `coachReviewSheet`.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.pinsPost]` (2026-12-07, slice Y6a): once
  the form is up (`viewModel.isWriting`) and the type size is no accessibility size, "Post review" and "Not
  now" leave the scrolling column and stand on the sheet's foot, `foot`, under the scroll view, so the keyboard
  lifts the submit into view instead of covering it. While the text field is focused (`isTextFocused`) the
  foot holds the submit alone; "Not now" comes back when the focus leaves. The form's rows fade out above the
  foot instead of running on under its button: under its top fade (the next entry) the scroll view's mask is
  `BottomEdgeFade` (a plain rectangle
  without a foot), and the column carries `DesignTokens.Layout.pinnedBarFadeHeight` under its last row, so
  that row scrolls clear of the fade. The line being typed is kept in view: the field is the form's last row,
  and every change of the focus or of `viewModel.text` while the field is focused (the private `TypingMark`)
  scrolls the column to its bottom edge (`position.scrollTo(edge: .bottom)`). At the accessibility type sizes
  a foot would take the room the form needs, so there is none: "Post review" is the form's last row with "Not
  now" under it in the column, as the whole sheet was built in slice Y5. Before a star is chosen there is no
  foot either: "Not now" is the question's last row, which is what the resting height measures
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.foot`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-08, slice Y7): the form
  fades out under the sheet's grabber instead of running on beneath it. The mask's top is `SheetTopFade`:
  nothing shows in the band the grabber stands in (`DesignTokens.Layout.sheetGrabberRoom`,
  `DesignTokens.Spacing.lg`), and under it the rows fade in over `DesignTokens.Layout.sheetTopFadeHeight`
  (`Spacing.xl`); the rest of the mask is what it was, `BottomEdgeFade` with a foot and a plain rectangle
  without one, so the top fade is there at every type size and before a star is chosen too. The column's top
  padding is the two heights together, so at rest the question begins exactly where the fade ends and nothing
  of it is dimmed; only rows scrolled up past that line fade. The padding is inside the measured column, so
  the resting detent (`restDetent`, below) counts it
  [`lily/Config/DesignTokens+Layout.swift:sheetGrabberRoom`,
  `lily/Config/DesignTokens+Layout.swift:sheetTopFadeHeight`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.restDetent]` (2026-12-07, slice Y5): the
  sheet rests as tall as its question. The detents are `restDetent` and `.large`. `restDetent` is
  `.height(questionHeight)`, which starts at `DesignTokens.Layout.reviewPromptHeight` and is then the column's
  measured height (`onGeometryChange`), taken only while `!viewModel.isWriting` and above zero, so the form's
  height never becomes the resting one; at the accessibility type sizes it is `.large`, where the question
  alone fills the sheet. The selected detent is a binding over `isLarge` that reads `.large` or `restDetent`
  and writes whether the new detent is `.large`, so the detents on offer and the one selected never disagree.
  A tap on a star sets `isLarge`, which grows the sheet to the form; a drag between the detents writes it too,
  and the form stays whichever detent the sheet stands at
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.detent`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.starRow]` (2026-12-07, slice Y5): five
  stars over `AppConfig.Coaches.starsRange`. A star is lit while it is not above `viewModel.stars`:
  `DesignTokens.Symbols.star` in `Color.lilyStar`, otherwise `Symbols.starEmpty` in `.secondary`. A tap calls
  `viewModel.rate(star)`, as often as the caller likes, and grows the sheet. Each star is a plain-style button
  with the shared hit area (`tappableLabel()`), read aloud as `Review.stars(star)`, the chosen number carrying
  the selected trait. The five share a row of `DesignTokens.Layout.reviewStarsWidth` (or the sheet's width where
  that is less), a fifth each with no spacing, so the row is never wider than the sheet's column; the stars
  follow the type size only up to `DesignTokens.Layout.reviewStarsLargestType` (`.xxxLarge`), as far as five
  still stand side by side in that width; everything around the row follows the user's size.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.tags]` (2026-12-07, slice Y5): one
  `ChoiceChip` per `ReviewTag.known`, in that order, titled `tag.displayName`, selected while
  `viewModel.isChosen(tag)`; a tap calls `viewModel.toggle(tag)`, and how many may be chosen is the view
  model's rule, not the view's. The chips wrap in a `FlowLayout` without row spacing, since their hit areas
  keep the lines apart, and with `DesignTokens.Spacing.sm` between rows at the accessibility type sizes, where
  the type outgrows them.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.text]` (2026-12-07, slice Y5): the field
  says what it is for in its placeholder (`Review.textPlaceholder`). At the accessibility type sizes a
  placeholder is cut, so the words stand over the field as text hidden from accessibility and the field has no
  placeholder; the field's accessibility label is the same words either way. It capitalises sentences and
  grows within `DesignTokens.Layout.reviewTextLines`. `ValidationHint(AppBranding.Forms.tooLong(limit:
  AppConfig.Coaches.reviewTextMaxLength))` shows under the field while `viewModel.isTextTooLong`.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.postAction]` (2026-12-07, slice Y5):
  `nil` while the text is over its limit, which disables the `AsyncButton`; otherwise `viewModel.post()`. The
  button stays as it is while the post is out and the view model drops a second tap. Nothing can be posted
  before a star is chosen, since the button (`post`) draws only while `viewModel.isWriting`: on the foot while
  `pinsPost`, as the last row of `form` otherwise
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.form`].
- `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection.body]` (2026-12-12, Phase
  4): the section draws nothing for an offer without a price that holds no pack (`CoachOfferDraft.showsPacks`,
  [`../Models/EGM.md`](../Models/EGM.md)); rows left on an offer whose price was taken away stay, to be
  removed, and the list says why (`.offerIsFree` through `listNote`). "Add pack" stands only while
  `draft.canAddPack` (a price and fewer than `AppConfig.Coaches.packsPerOffer` rows), so a full list offers no
  fourth row and reads `CoachPacks.limit` quietly in its place. The view judges nothing itself: every rule is
  the draft's, and what it words is `CoachPacks.message(for:)` over an `OfferPackDraft.Issue`.
- `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection.binding]` (2026-12-12,
  Phase 4): a row is bound to its pack by the pack's number in the draft (`OfferPackDraft.id`), never by its
  place in the list. A field still being edited while its row is removed reads the row as it last was and
  writes nothing, so a removal never lands a keystroke on the row that moved up.
- `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection.listNote]` and
  `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPackRow.line]` (2026-12-12, Phase 4):
  each pack's line stands under its own row and the list's under the rows; the offer's own `WizardIssueHint`
  stays under the offer's fields and says nothing of packs
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.body`]. A row's line is
  `draft.packNote(under:)`: the first rule the row breaks as a `ValidationHint`, else what the pack comes to
  (`CoachOfferPackSummary.line`, "5 sessions for €180 · save 10%" since 2026-12-13, the terms and the saving
  in the words a player reads them in; "5 sessions · €180 · saves 10%" until then) in `.secondary`, else
  nothing while the row has no price to say. An issue is the shared hint: the accent on its mark, never on the words. Both lines,
  and the list's issue, wear `.accessibilityElement(children: .combine)` before their identifier, since a
  `ValidationHint` is a mark and a text and an identifier put on it otherwise lands on each; the list's quiet
  "full" line is one `Text` and takes `coachOfferPacksNote` as it is.
- `[lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPackRow.removal]` (2026-12-13): "Remove
  pack" is the last line of a row's card and takes the room of its words alone: what is laid out is a
  hidden `Text` of the words in the caption font, so the space under them is the card's own padding, and
  the button is drawn over that room (`overlay(alignment: .leading)`, `fixedSize()`). The button keeps the
  finger-sized hit area a `lilyTextButton` has built in, which reaches over the spacing above the words and
  into the padding under them; the hidden text is hidden from accessibility too, so the row has one "Remove
  pack" and the identifier `coachOfferPackRemove(_:)` is the button's. Until 2026-12-13 the button stood in
  the card's column itself and its hit area's height was laid out under the price.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage]` (2026-12-12, Phase 4): Save is
  enabled by `draft.offer != nil && (isNew || draft != opened)` as before, and `CoachOfferDraft.offer` is now
  `nil` while a pack breaks a rule (`packIssues`), so an offer with such a pack has no Save and a pack that
  was added, changed or removed is a change to save. What the backend refuses of a save (an offer a pack
  holds, `OFFER_HAS_PACKS`) reaches the page as `refusal`, the line under the offer's fields, from the caller
  that saves ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); the view words none of it.
- `[lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachOfferPackRows.row]` (2026-12-12, Phase 4): a
  pack's row is a control only where a pack can be asked for. `CoachPageOffer.none` (the default of
  `CoachPricesSection`, which the flow's last look keeps; the coach's own page and a coach who paused through
  `CoachPageViewModel.packs`) draws the plain line with no chevron; any other value draws the whole row as one
  button with the chevron, so a guest's row is a control too and its tap is the page's to turn into a sign-in.
  The accent is on no word of the row: the mark is the pack glyph and the text is `.secondary`. The
  identifier is put on the row as it is drawn: the button, or the plain line, which is made one element
  first (`.accessibilityElement(children: .combine)`), so the identifier does not land on the mark and the
  words apart. Since 2026-12-13 an offer's rows are one group, spaced by what they are: a row that can be
  tapped brings a finger's height with it (`DesignTokens.Layout.controlHeight`) and the stack puts nothing
  more between two; plain lines, of their words' own height, keep the section's spacing
  (`DesignTokens.Spacing.md`); and an offer without packs is no view at all, so the prices card spaces
  nothing for it. Until then two rows that can be tapped stood 56 pt apart, twice the padding of the offer
  rows around them [`lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachOfferPackRows.body`].
- `[lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachPriceNote]` (2026-12-13): the quiet lines of a
  coach's prices, a pack of an offer and how the offers are paid, are one view, so both start alike whatever
  their marks measure: the mark stands at the card's own edge, where the offers' names start (the icon is
  leading-aligned in the icon column's whole width), and the words on the icon column's text edge. The mark
  is hidden from accessibility, so a line reads as its words; the view words nothing and decides nothing.
  Until 2026-12-13 a pack's row was a `Label` of its own and "Paid on the spot" the section's own label,
  each laid out by its own mark's width.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack]` (2026-12-12, Phase 4): a tap on
  a pack's row raises "Get a pack" only while `viewModel.packs == .open`; any other tap that reaches it is a
  guest's and asks to sign in (`askToSignIn(for: "get a pack")`), raising no sheet. A pack is offered to whom
  a session is: `CoachPageViewModel.packs` is the page's `booking`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the rows are plain lines on the caller's own page and
  on the page of a coach who takes no bookings. The model of the sheet is made per tap by the composition
  root (`AppDependencies.makePackRequestViewModel(coach:offer:pack:)`, [App](../../../App/EGM.md)) from the
  coach and the offer as the page shows them at the tap.
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:View.packRequestSheet]` (gone by 2026-12-16) (2026-12-12, Phase 4): the
  sheet is presented by item, as a sheet of the page on its stack, and follows the coach the page reads: when
  the coach changes and `model.isOutdated(by:)` (a request still to send for a pack the coach no longer
  offers), the item is cleared and the sheet goes, the page behind showing what the coach offers instead. A
  request that went through is never outdated, so "Request sent" stays whatever is read later. (Superseded
  2026-12-16, the improvements round, in how: the extension is removed and the sheet is the tab's; the page asks
  `dependencies.packSheet.takeDown(outdatedBy:)` when its coach changes and `takeDown(goneCoach:)` when its coach
  is gone; the rule stands, a request still to send goes down and one that went through stays. The entry of that
  date.)
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.body]` (2026-12-12, Phase 4): a form
  sheet with a single submit: `lilyFormSheet(errorCenter:lockedWhile:)` mounts the popup on the sheet and
  locks the swipe while the request is out, and Cancel is disabled meanwhile, so a refusal is told on the
  sheet it was asked on. The submit is an `AsyncButton` with no spinner; it is never disabled by the view,
  and the view model drops a second tap (`canSubmit`). Once the request went through the sheet does not
  close: the form gives way to `PackRequestSentPage` in one `arrivalFade(on:)` keyed on whether it was sent,
  the navigation bar staying (with an empty title and no Cancel) so nothing moves under the fade. However the
  sheet goes (Done, a swipe, Cancel, the item cleared under it) the view model is told through
  `.onDisappear`, and Done tells it before it dismisses; the model leads on once, whichever came first
  (`PackRequestViewModel.sheetClosed`). (Superseded 2026-12-16, the improvements round: no `.onDisappear` and no
  `sheetClosed`; the host hears a dismissal through its presenter and Done is `host.finish()`; the entry of that
  date.) The sheet presents no sheet of its own.
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.term]` (2026-12-12, Phase 4): the
  three lines about how a pack works (who approves, that it is paid outside the app, that a session called
  off before its start goes back into the pack) carry the accent on their mark alone; the words are
  `.secondary`, each said whole (`fixedSize(horizontal: false, vertical: true)`). The summary and the terms
  are containers (`.accessibilityElement(children: .contain)`) before their identifiers, so each `Label`
  keeps its own text.
- `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.standing]` (2026-12-12, Phase
  4): the page is drawn from the pack as it was answered and judges by the pack's own rules, not by its
  status' name: a pack the person who asked can close (`canClose(as: .booker)`) reads "Approved" as a
  confirmed `SessionMark`, since a request whose answer was lost and found again may have been approved
  meanwhile; one they can take back (`canWithdraw(as: .booker)`) reads "Waiting for approval" (since the
  corrections round of 2026-12-13 as `SessionMark(standing: .waiting(…))`, the hourglass before the words);
  any other draws
  no mark. The mark is one combined element under `packRequestSentStatus`. The page offers no "Say hello" and no
  further write: Done, or a swipe, closes the sheet (since 2026-12-18, the fixes before the merge, a pack that is
  approved is the caller's already, and the page says that in the place of "Request sent", its button named "My packs":
  the entry of that date).
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentFrame]` (2026-12-12, Phase 4): one frame for
  both pages, so a session's and a pack's "Request sent" keep one look; the accent is on the mark, never on
  the words, and Done is never disabled or dimmed by the frame: a tap the page's model has reason to drop (a
  first message on its way, for a session) is dropped there. Both pages' Done carries `requestSentDone`; the
  pages are told apart by their container's identifier (`requestSent`, `packRequestSent`).
- `[lily/Features/Coaches/Views/CoachPageBar.swift:CoachPageBar]` (2026-12-12, Phase 4): the bar's rules are
  those recorded for `CoachPageView.actionBar` and `bookButton` above, unchanged; the view holds no state and
  reads the page's view model. It offers nothing about packs: a pack is asked for from its row under the
  prices and booked from on the schedule.
- `[lily/Features/Coaches/Views/PackLeftMeter.swift:PackLeftMeter]` and
  `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackFactLines]` (2026-12-12, Phase 4): the meter is
  drawn beside words that say the same and adds nothing to them (the views that use it put their identifier
  on the combined lines); it has one width and follows no type size, and where the words and the meter do not
  fit on one line the meter goes under the words. A count line without a share (a request that waits, the
  sent page) draws no meter. Since 2026-12-13 this is the one layout of a pack's count on both sides: the
  count's words beside the pack's mark, then the meter, on the card under "My packs" and on the coach's card
  of an approved pack alike, and the same two lines without a meter on the coach's request card and on the
  page a request's sheet turns into. Where a card's lines are read one by one, the count's line is named
  (`countIdentifier`): it is then one element whose label is the count's words, its children ignored, so the
  meter is not read and a test finds the words under the identifier
  [`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackFactLines.countLabel`]. Until 2026-12-13 the
  coach's card of an approved pack drew the meter and the words in its last row, with no mark, and its
  request card set the terms beside the price's mark.
- `[lily/Features/Coaches/Views/MyPacksSection.swift:MyPacksSection.body]` (2026-12-12, Phase 4): the section
  is no view at all without a pack to list, and lists only what the person who asked can still do something
  with (`MyPackListing.init?`: a request to take back, an approved pack to close): the approved packs first,
  then the requests that wait (`MyPacksViewModel.listings`). A pack that ended is on no card, here or
  anywhere else on the pane ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/Views/MyPacksSection.swift:MyPackCard.actions]` (2026-12-12, Phase 4): a card
  offers what its listing says and judges nothing itself. A request is the quieter card: "Waiting for <coach>"
  as a mark, and Withdraw. (Since the corrections round of 2026-12-13 the mark is an outlined one with the
  hourglass, `SessionMark(standing: .waiting(_:))`; "Book a session" is `lilyCardButton(.primary)`, the
  card's call to action, Close and Withdraw `lilyCardButton()`. A pack has no page: the card itself opens
  nothing, only its buttons act.) An approved pack has "Book a session" only while a session is left
  (`listing.offersBooking`, `SessionPack.canBook`), so a pack with none left keeps its count line ("No sessions
  left") and its Close alone. "Book a session" is an `AsyncButton` that stays as it is while the pack's coach
  is read (no spinner); the view model drops a second tap and pushes the coach's schedule with the pack's
  offer chosen. Which pack the session is then taken from is the schedule's rule, not the card's: the
  caller's oldest bookable pack of that offer (`CoachScheduleViewModel.bookablePack`), so the card of a newer
  pack of the same offer books from the older one while that has a session left
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The coach's name, the offer and the count are one combined
  element under `myPackLines(_:)`, so a test reads the card's words as one label; the card is a container
  under `myPack(_:)`. Since 2026-12-13 the card's last row starts at the card's own edge, under the initials,
  where the session cards beside it start their marks and buttons: the card hands its `SessionActionRow` no
  `\.sessionActionsInset`, so the row's inset form and its plain form are the same line (the inset itself was
  removed 2026-12-14). Until then the row
  was inset past the initials, under the lines.
- `[lily/Features/Coaches/Views/MyPacksSection.swift:View.packQuestion]` (2026-12-12, Phase 4): closing a pack
  and taking a request back each ask first, in one centred alert that says what a yes means
  (`PackQuestion.title`, `.message`; the destructive button names the write, the cancel keeps the pack or the
  request). The alert is hosted by My sessions' content, not by the section: a host that left with the
  section's last card would leave the question standing for the next pack that arrives to raise. Nothing is
  written before the yes; the yes runs `MyPacksViewModel.confirm(_:)`, and a card whose write is out stays as
  it is.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.paneState]` (2026-12-12, Phase 4): the
  pane's four states are the sessions' and the packs' together (`MyPacksViewModel.paneState(over:)`): the
  sessions speak first; where there are none, packs to list are content of their own, and packs still
  awaited keep the pane on its `LoadingSpace`, so "No sessions yet" never stands for a moment over a pack
  about to arrive, and a caller with packs and no session sees the packs, not the empty state. The pane's
  first fade is keyed on that state.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.loadPacks]` (2026-12-12, Phase 4): the
  packs are read with the pane and again whenever the caller or anything of coaches changed (the task's id is the
  user's id and the coach-changes version; since 2026-12-18, the fixes before the merge, also whether the scene is
  active, so the app's return to the pane runs it again), after `sessionController.restore()`, as the root's read of
  the bookings waits for the pool to confirm the cached user; a cancelled task reads nothing. The read is
  `MyPacksViewModel.load()`, the store's `loadIfStale(as: .booker)`, which tells a failure to the popup. A
  pack the backend no longer has leaves with that read.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda]` (2026-12-12, Phase 4): "My packs"
  stands after "To answer" and the next session and over the four sections. Packs whose answer lands after
  the sessions' fade in (`.transition(.opacity)`) while the sections under them make room, animated on the
  phase of the packs' first load (`packs.phase`), never on the cards: a card that comes or goes later moves
  nothing. The animation reads `\.motion` and is none where nothing may move. (Until 2026-12-13. Since then
  the column moves on which cards stand where, `cardsSettle(on: [packs.listings.map(\.id)] + agenda.cards)`
  (since 2026-12-15, the improvements round, also on `viewModel.foldedCards(in: agenda)`, the cards a fold draws):
  the packs' first answer still brings them in while the sections make room, and a card that leaves later,
  a pack closed or taken back, a session cancelled or answered, fades while the ones under it close the gap;
  the round's entry `MySessionsView.agenda` at the end of this section.)
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.payment]` (2026-12-12, Phase 4):
  what stands in the price's place says what the session is paid from. With a pack the request names
  (`CoachScheduleViewModel.requestPack`) it reads "From your pack · N left", the pack glyph beside it, one
  combined element under `coachRequestPack` (a `Label`'s identifier otherwise lands on its icon and its
  text). While the caller's packs are being read and the last answer held no pack of the offer
  (`awaitsPayment`) it is a `LoadingSpace`, nothing spinning, and what the read answers fades in
  (`arrivalFade(on:)`); a pack already known stays on the sheet while it is read again. Otherwise the price
  as before.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.submitAction]` (2026-12-12, Phase
  4): `nil`, which keeps the button off, also while `viewModel.awaitsPacks`: what the request is paid from
  is not settled until the packs answer, and nothing is sent meanwhile.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.packChoice]` (2026-12-12, Phase 4):
  the switch "Pay for this one instead" draws only while there is a pack to take the session from and the
  request has not gone through (`offersPackChoice`), and is disabled while the request is out: a request
  goes as it was sent. The view binds `paysSingly` and decides nothing; the choice is the view model's and
  stays with the request ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The switch is one `Toggle` in a
  card, so a UI test finds one element under `coachRequestPaySingly`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.detents]` (2026-12-12, Phase 4): a
  request with the choice of a pack holds a card more than half the sheet has room for, so the sheet takes
  its whole height once the choice was offered and keeps it whatever becomes of the pack while it is up
  (`hasOfferedPack` only ever turns on). A sheet that opens with the choice opens at its whole height, not at
  half and then up, which is why the state is set in `init`. (Since 2026-12-13 the same rules are
  `RequestSheetHeight`'s, [`../Models/EGM.md`](../Models/EGM.md): `isWhole` only ever turns on by what the
  sheet holds, a sheet that opens with the choice offers `.large` alone, and one that came to hold it later
  keeps both detents and is not lowered: a drag to half while the choice is held is not followed, and the
  sheet offers no lower height from then on.)
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.barNote]` (2026-12-12, Phase 4; since
  2026-12-18, the fixes before the merge, the property is `barNote`, which says first why Continue is off while the
  page's request is still out: the entry of that date):
  the pinned bar says of the chosen session that it would be taken from the caller's pack and what the pack
  has left, in the words the request's sheet says it in, and nothing for a session paid for by itself
  (`chosenSessionPack`: no start chosen, no bookable pack of the offer, or a request for this session the
  caller chose to pay for). The line is part of the element under `coachScheduleSelection`, so the bar's
  chosen session reads as one label with it.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionFacts.body]` (2026-12-12, Phase 4): a session taken
  from a pack says so where its price would stand, in the words of the side that reads it, and since
  2026-12-13 on a line of its own. The offer's line is `Booking.offerFact`, for such a session the offer and
  its length alone; under it `Booking.packLine(for:)` stands beside the pack's glyph
  (`DesignTokens.Symbols.playerPack`), one more `.iconColumn` label: "From your pack of 5" to the person who
  booked, "From a pack of 5" to the coach. A session asked for by itself has no such line and reads as
  before, the offer with its length and price. The side is `reader`, else the lists' `proposalReader`,
  else the person who booked: the session page's header names its `role`, the coach's cards are worded for
  the coach through `proposalReader`, and the approval sheet words its line for the coach
  (`ApproveInviteViewModel.packLine`). The offer's length keeps to one line, and so does the pack's line
  (`String.unbroken`, [Foundation](../../../Core/Foundation/EGM.md)), so the offer's line breaks before the
  length, never between a number and its unit. Until 2026-12-13 the two were one line
  (`Booking.offerLine(for:)`, gone): the pack's words held together, but the line wrapped before them and
  left the caption's dot hanging at the end of the line above (`docs/notes/coaches.md`, 2026-12-13, the
  follow-up of "the look after the screenshots").
- `[lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.facts]` (2026-12-12, Phase 4): "Paid
  on the spot" is drawn only for a priced session that is not taken from a pack (`booking.packSessions ==
  nil`): a session from a pack is not paid by itself.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.toAnswer]` (2026-12-12,
  Phase 4): what the heading counts is drawn. The number is `CoachingToAnswer.count`, every card and row
  under the heading once: the requests for a session, then the requests for a pack, then the new times
  clients proposed, in that order. The requests for a pack and the proposals stand outside the bookings'
  `arrivalFade`, by their own read: a request for a pack is drawn whatever the bookings' read came to, and
  the bookings' own state (the `LoadingSpace` they are awaited in, the retry after a failed read) stands
  before it and takes nothing away. "Nothing to answer" is said only once both lists answered and nothing
  waits (`CoachingToAnswer.Lead.nothing`), never while the packs' read has said nothing yet. (The Phase 3
  entry above that has the quiet line drawn by `agenda.toAnswerCount < 1` inside `answerCards` is superseded
  by this: the function is `sessionRequests(_:_:)` and the line is the lead's.)
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.sessionRequests]`
  (2026-12-12, Phase 4): the retry after a failed read of the bookings calls `reads.reload()`, which reads
  both lists the block draws, not the bookings alone.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-12, Phase
  4): the pane's list and the packs asked of the coach are one look (`CoachingPaneReads.loadIfStale`), on
  every appearance, every return to the app and every coach-changes bump, unless what is held is fresh; the
  look says a failure once ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The view makes the
  `CoachingPaneReads` value per draw from the two view models the root owns; it holds no state of its own.
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard.answers]` (2026-12-12, Phase
  4): Approve asks nothing and is an `AsyncButton` that stays as it is while the answer is out; Decline asks
  first (`askToDecline`, then the alert of `coachingPackConfirmations`). The view model drops a second tap.
  There is no invitation sheet for a pack: an approval sends no message. The request's age is worded against
  the pane's minute on the coach's own clock (`format.ago(_:relativeTo:)`), as a session request's is.
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard.actions]` (renamed by 2026-12-26:
  `answers`) (2026-12-13): the
  card offers the conversation with whoever asks where a session's request has its chat circle: at the
  trailing edge of the two answers, in their row, or under them where the three do not fit (since the
  corrections round of the same day always at the trailing end of the card's last row, `CardActionsRow`,
  the two answers a `CardButtonsRow` at its leading edge; the private `actions` is gone). The circle is
  the pane's `CoachingChatButton`, handed the pane's bookings model (`coaching`), not the packs': the pane
  has one way to a conversation. It is not drawn in a build without chat or for someone whose account is
  gone. The card's facts are the two lines every pack card has (`PackFactLines`: the offer, then the terms
  beside the pack's mark) over when it was asked, the three one combined element.
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPacksSection]` (2026-12-12, Phase 4): "Packs"
  lists the approved packs clients hold (`CoachingPacks.held`), the ones with nothing left included, since a
  session cancelled before its start goes back into a pack; no section while nobody holds one. It stands
  after the sessions still to come and before "Recent sessions", and makes room for itself when the packs
  answer (the column's animation on `packs.hasAnswered`, none where nothing may move).
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackCard.left]` (2026-12-12, Phase 4): the
  meter and the words say the same; the two are one accessibility element whose label is the words ("4 of 5
  left"), the meter ignored, under `coachingPackLeft(_:)`. Close is a quiet text button (a card's quiet
  capsule, `lilyCardButton()`, since the corrections round of 2026-12-13) and asks first.
  Since 2026-12-13 the private `left` is gone and the same holds through `PackFactLines`: the card names the
  count's line (`countIdentifier: coachingPackLeft(row.id)`), which is one element labelled with the words,
  and the offer stands on a line of its own beside its mark instead of under the client's name
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackCard.body`].
- `[lily/Features/Coaches/Views/CoachingPackViews.swift:View.coachingPackConfirmations]` (2026-12-12, Phase
  4): the decline of a request and the close of an approved pack are writes that cannot be taken back, so
  each is a centred alert that says what the write means, with a destructive button that names it and a
  cancel that keeps the request or the pack. The alerts are mounted on the pane's column, which stays
  whatever the packs do, beside the session alerts the pane already had; nothing is written before the yes.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader]` (2026-12-12, Phase 4): one header
  for a booking's client and a pack's: the whole of it opens the person's profile, someone whose account is
  gone opens nothing, and the identifier is the caller's (`coachingPerson(_:)` for a booking,
  `coachingPackPerson(_:)` for a pack), put on after `.accessibilityElement(children: .combine)`. (Until the
  corrections round of 2026-12-13: the header leads nowhere by itself since. A session's card opens the
  session's page, where the person's profile is one tap further; a pack's card, which has no page, wraps the
  header in `CoachingPackPerson`, a link to the profile under `coachingPackPerson(_:)`, the one place a coach
  can look a stranger up from before answering a pack request
  [`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackPerson.body`].)
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.refresh]` (2026-12-12, Phase 4): pull-to-refresh
  still reloads the visible pane alone, and a pane that reads more than one list refreshes them as one, so a
  refresh that failed is told once: My sessions through `AppDependencies.refreshMySessions()`
  (`MySessionsRefresh`, the sessions and the packs), Coaching through `CoachingPaneReads.refresh()` (the
  list, the packs asked of the coach and the own coach). The root owns the Coaching pane's packs model as it
  owns the dashboard's, so a write that is out outlives a change of pane.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale]` (2026-12-12, Phase 4): for a
  coach, while another pane is on screen, the packs asked of the coach are read beside the pane's list, by
  their store's rules and quietly (`loadIfStale(as: .coach, quietly: true)`): they are what the Coaching
  pane's title counts with the requests and the proposed times, and a failure there is no news about a pane
  nobody is looking at. On screen the pane reads both itself, and tells.
- `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.layout]` (2026-12-13, the
  corrections round): the weeks of a page of starts lie side by side as pages. The page's top and the week's
  header stay in place; under them the weeks page sideways (`CoachWeekPager`), each with the head of its day
  columns in place over rows that scroll, so a start far down the day still stands under its date. An arrow
  of the header slides the next week in, a sideways drag on the grid carries it, and the header's dates are
  the model's week (`format.week(model.week)`), which the pager tells of a drag at the moment most of the
  next page is in view. A week that was read ahead holds its grid before it comes on screen
  (`model.state(of:)`); one never read is a `LoadingSpace` whose answer fades in on its own page. A chosen
  start stays the pick while its week is off screen: a cell asks `model.isSelected(_:)` and the bar reads
  the model's `selectedStart`, not the page on screen. At the accessibility type sizes there is no pager:
  the head alone would fill the screen, so everything scrolls as one page, each day carries its own date,
  and another week takes the place of the one on screen where it stands, since a page that scrolls whole
  has no room of its own for weeks to slide through. In both forms (superseded 2026-12-14 for the paged form,
  see the entry of that date at the end of this section: a page's rows fade at both edges, the legend stands
  under the pager, and a grid is handed its week's choice and asks the model nothing) the rows end in a fade
  above the page's
  pinned bar (`.mask { BottomEdgeFade() }`), so nothing of the grid shows under the bar's words and the bar
  needs no ground of its own; at the accessibility sizes the mask reaches under the navigation bar
  (`.ignoresSafeArea(edges: .top)`), where the page scrolls on, and only its bottom edge fades. Pull to
  refresh is each page's own scroll view's and reads through `model.reload()`
  [`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.page(of:)`] (the private is gone
  since 2026-12-14; `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage`). Not decided here: the
  coach's own schedule (`CoachingScheduleView`) keeps its weeks swapped in place, with no slide and no read
  ahead.
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.pages(of:)]` (2026-12-13, the corrections
  round): a page is the pager's own size, measured by the `GeometryReader`, never the container's: a
  `containerRelativeFrame` would take off a safe area that paging does not, and the pages would drift from
  where they come to rest. Each page scrolls up and down by itself; the two scroll views are the system's
  own, which hands a drag to the one whose way it set off. The pages that are off screen stay built, so a
  week read ahead is there when it slides in, and are hidden from VoiceOver and from a test's queries
  (`accessibilityHidden(week != shown)`), which meet the week on screen alone. `shown`, the model's week,
  moved by anything but the user's drag slides its page in (`withAnimation(slide) { position.scrollTo(id:)
  }`) and, where nothing may move (`motion.allowsMovement` is false, so `slide` is `nil`), stands there at
  once. The pages stand on the model's week when they appear, and again whenever a page changes width (a
  window resized, a device turned) or the pages lose their first (the week's turn, which leaves the rest
  where they stood, a page off). Where the user's drag comes to rest the model hears of that week
  (`onShow`, only for a week other than `shown`), and pages a touch stopped between two weeks (one that
  caught a slide and let go without a drag) are brought to stand on the nearer one
  [`lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.rest(on:squarely:)`]. Open: on the first
  week a drag to the right has no page to go to and may be taken by the system for its way back; whether
  that week should refuse it is to be tried on a phone and is the owner's call.
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPaging]` (2026-12-13, the corrections round): where
  a pager stands is judged by values, never by the view. The page is the one most of which is in view: the
  offset in whole pages, rounded, kept within the pages there are, and `nil` before the pages have a width
  or while there are none. The pages rest on a page while they stand less than
  `DesignTokens.Layout.weekPageRestTolerance` from it (and always while they have no width). The offset
  counts from under the leading inset (`contentOffset.x + contentInsets.leading`), like the top one of a
  scroll view that scrolls down.
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive]` (2026-12-13, the corrections round):
  who moves a pager decides whose word the page it stands on is. While the finger moves the pages, or the
  momentum it left does, or the system scrolls them for the user (VoiceOver's scroll: an `.animating` phase
  nobody asked for), the page they report is the user's choice and goes to the model, at the moment most of
  it is in view (`reported(_:)`) and again where the pages come to rest (`phaseChanged(to:at:)` answers the
  page once the mover goes from the user to nobody). The model's own slide is reported too and tells the
  model nothing, so a slide across two pages never shows the model the one between; nor does a window
  changing width, which moves the pages at rest. The model's week moves the pages only where they do not
  stand on it already or are not on their way to it (`modelShows(_:sliding:)` compares with the page the
  slide is heading to, else the page last reported): a week the drag brought is not sent back to the pager,
  and a second arrow during a slide is judged by where that slide is heading, not by the page it has not
  left yet. (Superseded 2026-12-15: a week the model moves on to while its slide is on its way is kept, and the
  pages are sent there from where that slide comes to rest; see the entry of that date.) What the slide is heading to is forgotten once the pages come to rest or the user takes them.
  The drive is held in `@State` and is no `@Observable`: what the scroll view reports while it moves
  re-runs no body.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.detent]` (2026-12-13, the
  corrections round): the sheet keeps the heights it offers and grows into "Request sent" where it stands.
  The detents on offer are settled by how the sheet opened, not by what it comes to hold: where it rests
  (half while half holds the form, the whole sheet at the accessibility type sizes and on a regular width,
  whose form sheet is shorter than a phone's) and whole; whole alone for a sheet that opened with the choice
  of a pack. What changes is the detent chosen among them: once the sheet holds the choice of a pack, or
  the request went through, `raise()` sets the height whole, the binding's getter answers `.large`, and the
  system animates the sheet's growth while the form fades into the sent page (`arrivalFade(on: isSent)`);
  nothing of the page under the sheet moves with either. Until then the detents themselves were swapped to
  `[.large]`, which moved the sheet within one frame: the form jumped to the enlarged page. Where nothing
  may move the state is changed inside `withoutAnimation`; whether the system then skips its own detent
  animation was not confirmed on a device (open) (settled 2026-12-14: it does not, a transaction without
  animations does not reach the system's change of a sheet's height, so the branch is gone and the growth
  runs under either motion preference). The user's drag is the binding's setter: a drag up
  stands the sheet whole; a drag that leaves "Request sent" below whole ends the page as Done does
  (`viewModel.finishRequest()`, which the view model drops while a first message is on its way, when the
  swipe is locked too; since 2026-12-15 such a drag is not followed while the close is held, so the sent page
  never comes to rest at half; since 2026-12-16, the improvements round, the close is `host.finish()` and the hold
  `host.isHeld`); a drag that would lower a sheet holding the choice of a pack is not followed, and
  the sheet then offers whole alone, which is how such a drag is answered, the card having no room at
  half; any other drag back down lowers the form again. The rules are `RequestSheetHeight`'s
  ([`../Models/EGM.md`](../Models/EGM.md)); the view maps its two stands to `.medium` and `.large` and
  holds no rule of its own [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)`,
  `lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.raise`].
- `[lily/Features/Coaches/Views/SessionOpenCard.swift:SessionOpenCard.body]` (2026-12-13, the corrections
  round): a session's card is one tap target. A tap anywhere on it that is not one of its buttons opens the
  session's page, its padding and the room between two controls included, so nothing on the card leads
  anywhere else by mistake: no line of it opens a profile, a coach's page or a conversation. The card is
  the app's glass card as one real button (`OpenableCard`), which answers the finger, its controls dimming
  and shrinking with it as one surface; the controls stand over the room the card keeps for them as its
  last row, outside the button, so a tap on one is never the card's, and assistive technology finds the
  card and each control apart: the button under `openIdentifier` reads the card's lines as the way to the
  session, and `.accessibilityElement(children: .contain)` precedes the card's own `identifier`. A control
  of a card takes a finger's tap room round its capsule without taking that room in the layout
  (`CardButtonStyle`, [Components](../../../Core/UI/Components/EGM.md)), so a tap just beside a capsule is
  the capsule's and not the card's, by design. The accent hairline of the card that stands apart (the next
  session's) is part of the button's label and is held and let go with it. On My sessions and on Home the
  way to the coach, and on the Coaching pane the way to the person, is the session page's header, one tap
  further; a pack, which has no page, is no open card, and its card opens nothing by itself.
- `[lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow.body]` (2026-12-13, the corrections
  round): one family of controls on every card of the tab. A card's last row holds what the card says and
  offers from its leading edge and, at its trailing end, the circle that opens the conversation with the
  person the card is about, in that one place on every card that has it, its edge on the card's content
  edge; `CardChatButton` is as tall as the capsules beside it, keeps its look while the conversation opens,
  and a second tap is dropped by whoever opens it. A labelled action is `lilyCardButton(_:)`: `.primary`,
  the accent capsule, for the card's one call to action and at most one a card (Approve on a session's and
  on a pack's request, Message on the next session's card, "Rate" on a past session that may be reviewed,
  "Book a session" on a pack with a session left, Accept on a proposed time's card, the first button of
  Find's door card), and the quiet glass capsule (since 2026-12-14 no glass: a shade under the card inside a
  hairline rim) with an ink label for every other, the ones that cancel
  or decline included (Decline, "Cancel session", "Cancel request", Withdraw, "Close pack", Directions on
  the next session's card, "Write notes" and "Edit" in the notes' section, "Rate your session" on a
  session page's timeline). No card of the two panes, of a session's page or of Find draws a caption-sized
  text button or a fitted `lilyGlassButton` or `lilyProminentButton` any more. Two buttons that share a line
  stand in a `CardButtonsRow`, side by side while they fit and under each other otherwise, a gap of the
  row's own between them either way. Left as they were, and the owner's open call: a session page's own
  grid of actions and its foot, which are the page's full-size buttons, with the card-sized Accept of a
  proposed time over them; the coach's editors, whose ways to add an offer, a rule and a pack are still
  fitted glass buttons and whose "Remove pack" is a caption-sized text button (`CoachOffersList`,
  `CoachRulesList`, `CoachOfferPacksSection`); and the inbox's cards, which are another directory's
  [`lily/Features/Coaches/Views/SessionOpenCard.swift:CardChatButton.body`].
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionMark.body]` and
  `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.body]` (2026-12-13, the corrections
  round): how a booking or a pack stands is a mark, not a chip: its glyph and its words in the caption
  font inside a hairline outline with no fill and no glass under it (`lilyOutlinedMark()`), lower than any
  button of a card, so nothing about it asks to be pressed. The glyph says which standing it is
  (`SessionStanding.Signal`: the tick of what is confirmed, an hourglass for what waits for an answer, a
  ringed tick for a session that took place, a cross for what came to nothing, none for a status this
  build cannot name); the accent is on the confirmed tick alone, and every other glyph is as quiet as the
  word. Which words and which signal a booking has at a moment is the model's rule
  (`SessionStanding(booking:now:)`, [`../Models/EGM.md`](../Models/EGM.md)). A mark too long for its place
  goes on to a second line, which the outline holds. Beside something else the mark keeps its own width, so
  the row is taken only where it fits whole: in `SessionActionRow`'s side-by-side forms (one such form since
  2026-12-14, and none at the accessibility type sizes, where the mark has a row of its own), on the next
  session's card and on a session page's header (`fixedSize(horizontal: true, vertical: false)`); under
  the other part it may wrap. In the row's stacked form the two parts stand
  `DesignTokens.Layout.cardControlStackGap` apart, since either may be a button, which brings no room with
  it. `SessionNotesMark` is drawn the same way, with the accent on its glyph, which says there is something
  to read.
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` (2026-12-13, the
  corrections round): "Called off" and "Past" on My sessions stand folded to their headings until the caller
  opens one: what will not take place and what is over ask nothing of the caller. The heading
  (`FoldHeading`) says the section's name, how many sessions it holds, shown or not, and a chevron that
  points the way a tap goes; the whole line is the button and tells assistive technology whether the
  section is open. Opened, the section shows its first `AppConfig.Coaches.foldedSessionsBatch` cards (5),
  "Show more" a batch more each time and "Show less" the first batch again; a tap on the heading folds it
  to the heading (since 2026-12-15, the improvements round, each of these is drawn on the settle where motion is
  allowed, and in one frame under Reduce Motion; the entry of that date).
  How a section stands is the view model's (`MySessionsViewModel.fold(of:)`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), not the view's state, so it stays as it was left for as
  long as the pane's view model does, and a section never touched is folded. The cards are the pane's own
  (`cards`, the closure `MySessionsView.cards(_:)`), drawn from the agenda the pane laid out once for the
  render. No section, and no heading, while it holds no session;
  `.accessibilityElement(children: .contain)` precedes the section's identifier. A session cancelled on
  its card leaves its section and joins "Called off" behind the heading, whose count moves (since 2026-12-14 a
  section that arrives this way fades in only once the cards have settled). Open, and the
  owner's call: a caller whose only sessions are over or called off sees a heading and nothing else (no
  card, no empty state), and "Rate", the one call to action of a past session, is then behind the fold.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda]` and
  `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.body]` (2026-12-13, the
  corrections round): a card that leaves its section (a cancel, a withdrawal, an answer, a pack closed or
  taken back) fades out while the ones under it close the gap, and one that arrives fades in while room is
  made for it. Each column wears `cardsSettle(on:)` ([Layout](../../../Core/UI/Layout/EGM.md)) keyed on which
  cards stand where, by the ids of what they are about: on My sessions the listed packs' ids and
  `SessionsAgenda.cards`, on the Coaching pane `CoachingToAnswer.cards`, `CoachingAgenda.cards` and the held
  packs' ids ([`../Models/EGM.md`](../Models/EGM.md)). So a card whose words change moves nothing, and where
  nothing may move the column stands as it will at once. Every card, row and section of the two columns is
  its own by its id and wears `.transition(.opacity)`; the next session's card is identified by its
  booking (`.id(next.id)`), so another session taking the card is another card and the one that was next
  fades out of it. The pane's first fade and the Coaching column's two arrival animations stand as before.
  (Since 2026-12-14 the modifier also holds the column's foot while it shortens, and an opened fold brings
  its first card into view; the entry of that date at the end of this section.)
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceCard.body]` (2026-12-13, the corrections
  round): a coach's place is a venue or an area. With a venue the section reads as before: its name, where
  exactly the coach meets people there, how far it is, and the map that hands the venue to Apple Maps. A
  coach without one has the words alone: a pin at the centre of their area would send people to a place
  nobody is at, so no map is drawn and nothing leads to Maps. What stands for the venue is one quiet line,
  "Place agreed with the coach" (since 2026-12-14 "Place to be agreed", the one wording on every screen), and,
  once the reader's device has named the coach's area, "Around <town>"
  over it in the words' own ink (`CoachPageViewModel.areaLine`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  Nothing is kept free for the name: when it arrives the label fades over to the one that carries it
  (`arrivalFade(on: area != nil)`), and a page that knows it from the start opens whole. The distance is
  said for either kind of coach, in the list's words (`CoachListViewModel.distanceText(for:)`), which for an
  area are no finer than its spot is kept. The flow's last look draws the card alone, without an area
  [`lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection.body`,
  `lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachAgreedPlaceLabel.body`].
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body]` and
  `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachVenueFields.body]` (2026-12-13, the corrections
  round): where a coach works is asked in two parts, on the flow's place page and on the coach profile
  page alike. The area, which every coach has and is found by, is picked as an event's place is: the search
  field ("City, district or place"; since 2026-12-14 it reads the area's name once the area is chosen) with
  the geocoder's suggestions in one card under it, then the caller's
  pick-on-map row. A tapped suggestion is the area and, when the place is a venue, names the venue too
  (`CoachDraft.pickArea(_:)`). The row's label (`PlaceMapRowLabel(editor:)`) names the area the coach chose
  by what the device calls its surroundings, asked once per chosen spot by the row's task
  (`.task(id: editor.areaToName) { await editor.nameArea() }`), and says that a spot is set while there is
  no name; a spot the flow only proposed is asked about by nobody. The venue is the coach's to name or to
  leave out, in a field of its own under its name, marked optional; the meeting point's field is drawn only
  once a venue is named, since a meeting point goes only with a venue. Each field's line stands right
  under it, because a page's own hint, under its last field, is behind the keyboard while the field is
  typed in: what the field is for ("Directions lead to the venue's spot on the map." under the venue), or,
  while what it holds breaks a rule, what is wrong with it (`CoachFieldFootnote`). While a venue is named
  over a spot that is an area's alone (a town from the suggestions, a spot stored without a venue), the
  line that asks for the venue's own spot stands under the map's row, which is where that is set
  (`CoachDraft.venueSpotIssues`, "Set the venue's spot on the map"). The views judge the draft they are
  bound to and write it as typed; what is trimmed, left off the wire or held back is the draft's
  ([`../Models/EGM.md`](../Models/EGM.md)). The caller owns the focus, and a field's case is its scroll
  anchor.
- `[lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.placeToBeAgreed]` (2026-12-13,
  the corrections round): a session without a venue has no "Where" section, no map, no Directions among
  its actions and no place in its calendar event; while it can still take place the page says so in one
  quiet line over its buttons, "Place to be agreed", one combined element under `sessionPagePlaceToAgree`.
  The cards say the same where they have room for the place (`Booking.placeLine(now:)`: the venue, or that
  line while the session is ahead, nothing once it is over), the next session's card offers no Directions,
  and a request's sheet says "Place agreed with the coach" (since 2026-12-14 "Place to be agreed" there too)
  where the venue's name would stand
  (`Coach.placeLine`). The approval's sheet tells the coach that the confirmation carries the day and the
  time alone and to say in the invitation where the two meet. Open: the line stays for the whole life of
  an approved session, the app holding nothing that says a place was agreed since.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.shareItem]` (2026-12-13, the corrections
  round): the bar's share is one item and one button whoever the page is of. What it does is the view
  model's `share` (`CoachPageShare`): awaited while no coach is on screen and the read may still bring one,
  when the button stands and is off, so the item a finger finds is the one that stood there before the
  page settled; a link for anyone's page, a sheet for the caller's own; none for a page that will have
  nobody to pass on (a first read that failed, an account that is gone), which holds no item. Until then
  the bar's item was built only once the link was known and anyone's page drew the system's `ShareLink`
  there, inside a toolbar whose content was replaced while the page loaded, which could lose a tap ("the
  share button sometimes opens with only second attempt"). A tap on anyone's page asks the app's presenter
  (`dependencies.sharePresenter.share(_:from: shareAnchor)`), with the bar's anchor for the system's sheet
  to point at on a regular width (`barShareAnchor`, [Components](../../../Core/UI/Components/EGM.md)); the
  caller's own page raises `CoachShareSheet` as before, which the page may present because it stands on a
  tab's stack. `coachPageShare` names the button in every form. The same control is the system's share on
  the Coaching chip's fallback, on the flow's end and inside the share sheet's card (`ShareButton`); the
  fix cannot be proven on the simulator and awaits a phone
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.share`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` and
  `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.body]` (2026-12-13, the corrections
  round): while Find's filter narrows the list the pane says so in a section under the search field
  (`ActiveFilterSection`), which fades in and out while the list makes room (`.transition(.opacity)` under
  the pane's animation on whether there is a line, none where nothing may move). Its words open the
  filter's form, the sheet the toolbar's button presents; its Reset lifts the filter. Whether the form is
  up is the root's one value (`FindFilterForm`), bound into `CoachFilterButton`, whose sheet is the one
  presenter: the form is Find's alone, so a change to another pane takes it down, shown or pending
  (`paneChanged(to:)`), and a form left up when a notice's landing changed the pane does not present
  itself again, unasked, the next time Find comes back. The view model is told of every sheet about to
  show, whoever opened it (`filterPanelOpened()` on the binding's change)
  [`lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body`].
- `[lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage.body]` (2026-12-14, after the judges
  looked): a move rebuilds no page. Every move used to rebuild every read week's grid in one frame (stalls of 77
  to 126 ms on film). A page now reads of the model only what its own week holds and the choice in that week
  (`week.choice(model.selectedStart)`: a start chosen in another week is nothing this week's grid draws); it is
  `Equatable` by the model and the week and wrapped in `equatable()`, and what it draws,
  `CoachStartsPageContent`, is equal by the week, its state and the choice, the grid under that by its starts
  and the choice (`CoachStartsGrid`). So the week on screen changing draws no page again, a week that was read
  draws its own page alone, and a choice draws the page of its week. Building a grid takes longer than a frame,
  so a page takes up what was read for its week only while the pages stand (`drawing(_:over:whilePagesMove:)`:
  what it draws while they move, what the week holds once they stand; asked when the week's state changes and
  again each time the pages come to stand): a week read ahead during a slide is built when the slide has ended,
  and the slide draws nothing anew. The cost, known: after two quick taps on a fresh page the third week arrives
  with the head of its day columns, and its starts fade in about 0.45 s later. The head stands through every
  state (`headGrid`: the grid that was read, else an empty one of the week), a day turning on when the answer
  holds a start on it, so nothing under it moves
  [`lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage.takeUp`,
  `lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage.drawing(_:over:whilePagesMove:)`].
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagesStand]` and
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.isAtRest]` (2026-12-14, after the judges
  looked): the pages stand while nobody moves them and no slide the model asked for is on its way, which an
  arrow's slide is from the moment of its tap (`mover == .nobody && heading == nil`). The pager tells its pages
  two things through the environment: whom to ask whether the pages stand right now, which costs nothing and
  observes nothing, and how often they have come to stand, which is all `WeekPagesStand` is equal by, so only
  coming to stand draws the pages again. They come to stand when a scroll phase ends at rest; when the pager
  puts them on a week at once (`stand(on:)`: on appear, on a change of width, on the weeks losing their first,
  and for a model's move where nothing may slide); and when a model's slide that had nowhere to go has run its
  time: the scroll view reports nothing of such a slide, so the slide's completion asks `slideEnded()`, which
  answers true only while the slide is still marked as heading somewhere and nobody moves the pages (since
  2026-12-15 `slideEnded(headingTo:)`, which ends that slide's own heading alone, see the entry of that date).
  Outside a
  pager nothing moves: the default answers at rest
  [`lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.slideEnded`,
  `lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.stand(on:)`].
- `[lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsRows.body]` and
  `[lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker.legend]` (2026-12-14, after the judges
  looked): a week's rows scroll by themselves under the head of their day columns and end in a fade at both
  edges, never in a cut. The lower fade is `DesignTokens.Layout.pinnedBarFadeHeight` tall and stands above the
  legend and the page's pinned bar; the rows' bottom padding keeps the last line clear of it. The upper fade is
  as tall as what has scrolled under the head, up to the lower one's height
  (`ScrollEdgeFades.top(scrolledBy:limit:)`: nothing at rest and while the rows are pulled down), so at rest
  nothing is dimmed, and a row on its way under the head, a chosen start among them, fades out. The legend (what
  a cell's look means and, in a week in which the device's clock is not the coach's, whose clock the times are
  on) stands under the pager, outside what slides, for the week on screen and only while that week holds starts;
  it keeps its room through every state, so the pages over it never change height as the weeks turn. At the
  accessibility type sizes the page scrolls whole and the grid carries its legend (`carriesLegend: true`), which
  ends the page; the one mask there is `BottomEdgeFade`. Pull to refresh is each page's own and reads through
  `model.reload()`. The second judge's report of a start left lit after another was chosen was not reproduced in
  about 3,000 frames, and nothing was changed for it.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` and
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.raise]` (2026-12-14, after the judges
  looked): the caller is led on only once the request's sheet has gone from the screen. Done and the swipe still
  clear the request, which is what closes the sheet; the landing on My sessions, which builds the tab's root
  anew, waits for the sheet's `onDismiss` (`viewModel.requestSheetGone()`) and runs one turn after it
  (superseded 2026-12-16, the improvements round: the sheet hangs from the tab, outside the stack the landing
  replaces, so the caller is led on under it and it leaves over My sessions; only a sent page taken down before
  that leads on once the sheet has gone; the entry of that date). Replacing
  the stack under a sheet that was still up gave a black screen after a swipe: the system clears the sheet's
  item and says the sheet has gone in one update, and a stack replaced in that update is drawn by the sheet's
  own closing. A request that went through after its sheet had closed still leads on at once
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The sheet's growth into "Request sent" is the system's
  change of a sheet's height and runs under either motion preference, as a sheet's rise does: a transaction
  without animations does not reach it, so the branch that wrapped the change in `withoutAnimation` under Reduce
  Motion is gone and the sheet reads no `\.motion`; the form's fade into the sent page is a fade in place under
  either preference.
- `[lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow.body]`,
  `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.body]` and
  `[lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard.answers]` (2026-12-14, after the
  judges looked): a quiet control reads as a button on every card it stands on. `lilyCardButton()` and
  `lilyCardIconButton()` are no glass since this date: a shade under the card inside a hairline rim, every
  capsule one height with a glyph or without, the circle as tall as they are (`CardButtonStyle`,
  [Components](../../../Core/UI/Components/EGM.md)). Glass inside a glass card lost its rim, so "Close pack",
  "Withdraw" and "Decline" on a pack's cards and on a proposed time's card read as bare words (the owner's
  "'Cancel request' is without a background"). The views of this directory changed nothing for it: they name the
  two styles. A status mark starts at the card's content edge on every card, where "Confirmed" stands: no card
  insets its last row any more. Side by side the mark keeps its own width and the action stands at the trailing
  edge; where the two do not fit, and always at the accessibility type sizes, the mark takes a row of its own
  over the action, `cardControlStackGap` between them, so it has the card's whole width before it goes on to a
  second line and never breaks inside a word for want of room. At those sizes the chat circle joins the stack of
  what the card offers, as its last, and leaves the card's whole width to what stands over it. "Waiting for
  <name>" on a proposed time's card is the outlined mark with the hourglass, the mark a pack's request says the
  same in, and goes on to a second line where the card is too narrow; `SessionMark` is one element to assistive
  technology, which reads the words and finds the mark where its outline is drawn. The Coaching pane's tool
  chips are one height whatever their glyphs (the word sets it, `LineHighLabelStyle`), and at the accessibility
  type sizes their lines keep the gap of a card's stacked controls, a chip being no longer lower than its hit
  area there. A pack's card still opens nothing by itself and its header leads to the person's profile
  (`CoachingPackPerson`), and withdrawing a request still asks first, on its card and at the foot of its page:
  both as the entries of 2026-12-13 above have them
  [`lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips.rowSpacing`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)]` and
  `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` (2026-12-14, after the
  judges looked): a page never drops in one frame when its column of cards grows shorter, and an opened fold
  shows what it opened. When a card left at the page's end, or a fold was closed there, the scroll view
  re-clamped its offset in one frame, whatever moved the cards (on film 84 pt at a cancel and 330 pt at the
  closing of a fold). `cardsSettle(on:)` now lays its column out through the shared `HeldFootLayout`
  (`FootHold`, [Layout](../../../Core/UI/Layout/EGM.md)): the column keeps the height that keeps the page where
  it is and gives it up along the cards' settle, or, where it shortens with no motion (a fold closed, nothing
  allowed to move), as the page is scrolled back, so the tapped heading stays under the finger. My sessions' and
  the Coaching pane's columns both wear the modifier and both hold. (Superseded 2026-12-15: whatever shortens
  the column at the page's end, a closed fold and "Show less" included, the held height is given up along the
  settle and the page glides to its new end; where nothing may move nothing is held and the page cuts there; at
  rest the page never stands on empty room. See the entry of that date.) Opening a fold brings its first card whole
  into view by the least the page can move (`page.scrollTo(FirstFoldedCard(section:))`, on the settle's curve
  where motion is allowed and at once otherwise, and not at all for a card already in sight), the heading still
  in sight over it. (Superseded 2026-12-15, the improvements round, in two points: a fold of My sessions no longer
  lengthens or shortens its column "with no motion", its cards are uncovered and drawn in on the settle; and
  where motion is allowed the page is asked to scroll in the next drawn frame, `FrameAfter`, not at the tap. The
  entry of that date.) A section that arrives because a session was just called off takes its room at once and
  fades in only when the cards have settled (`.afterCardsSettle`; since 2026-12-15 `.withCardsSettle`, which
  waits 0.2 s and fades over the settle's last 0.1 s; a plain fade where nothing may move), so its
  heading does not show under the card that is still passing. The films' numbers are in
  `shots/films2/{card-leaves,fold,fold-scrolled}/README.txt` of the round's reviews folder.
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body]` and
  `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.area]` (2026-12-14, after the
  judges looked): the coach's search field never stands empty over an area that is set. The field is a search
  and holds no content of its own: once the area is chosen it reads what the area is called (the tapped place's
  own name, else what the device's geocoder calls the spot); words typed there look for another area
  (`editor.areaSearchQuery` is `nil` while the field holds the area's own name, so the name itself is never
  searched for); and when the field loses the focus with the area still chosen it reads the area's name again
  (`editor.settleAreaSearch()`), while words that still look for another spot stay, the page then asking for a
  choice. The name in the field is no edit of the coach's ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). On
  the coach profile page the area stands under its own heading, "Area", the one part of a coach's place that is
  asked for; the venue and its meeting point are titled blocks of their own after it, each marked optional. A
  page has one leading edge for the words that stand outside a field or a card (`CoachFieldsEdge`): on a step of
  the flow they share the fields' own edge, as the step's title and caption do; on the profile page, a detail
  page, they stand in from it by a detail section's inset, as that page's headings do. The map's row says "Spot
  set on the map" once the area's spot was set there, with the area's name alone under it ([Create
  Models](../../Create/Models/EGM.md)).
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachAgreedPlaceLabel.body]` and
  `[lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.placeToBeAgreed]` (2026-12-14, after
  the judges looked): what stands for a venue where there is none yet is one wording on every screen, "Place to
  be agreed" (`AppBranding.Coaches.Place.toBeAgreed`): a coach's page (under "Around <town>" once the area has a
  name) and the flow's last look, a request's summary before it is sent (`Coach.placeLine`) and "Request sent"
  after, a session's card and its page. "Place agreed with the coach" and its key are gone. On a session's page
  the line stands on the page's own edge, where the card over it and the buttons under it begin: a venue's lines
  stand in from that edge under their map, and this line has no map to stand under. Open as before: the line
  stays for the whole life of an approved session.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body]` and
  `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView]` (2026-12-14, after the judges looked):
  Find's filter form is presented from a toolbar button and so wears `presentedFromToolbar()`: a sheet opened
  from a toolbar inherits the toolbar's large image scale, which drew the form's sport bubbles' glyphs larger
  than everywhere else ([Layout](../../../Core/UI/Layout/EGM.md)). The section that says the filter is on is
  `Core/UI`'s: its Reset is a card's quiet capsule, and the section takes itself away where it stands before it
  lifts the filter, so the list closes over an empty place ([Components](../../../Core/UI/Components/EGM.md));
  `CoachFindView` keeps its `.transition(.opacity)` and its animation on whether there is a line. Known, and
  left for the owner: a session's page opened from a conversation's card appears with no push, and the tab bar
  shows until `hidesTabBarOnCompact` fades it (the page wears it through `LoaderScreen`). The landing swaps in a
  new stack (`lily/Core/Navigation/AppNavigation+Coaches.swift:showCoaches(_:pushing:)`), which is older than
  this round and was not touched.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.sections(of:revealing:)]`,
  `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections]` and
  `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-15, the last wave): at rest a
  pane's page never stands on empty room, and it never drops in one frame. Whenever the column grows shorter
  while the page stands at its end (a card that leaves, a fold that closes, "Show less" under "Called off",
  "Past" or the Coaching pane's "Recent sessions"), `cardsSettle(on:over:)` keeps what the page needs for that
  layout and gives it up along the settle, so the page glides to its new end in the settle's time; where
  nothing may move (`\.motion`) the column keeps nothing and the page cuts to its new end in one step. The
  rule and the layout are the shared `FootHold`, `HeldFoot`, `FootReleases` and `HeldFootLayout`
  ([Layout](../../../Core/UI/Layout/EGM.md)); the modifier releases on the column's own height growing
  shorter, not on which cards stand where, which is why a fold and "Show less" are covered. The column keeps no
  more than the page needs: what the page keeps under the column is `DesignTokens.Layout.paneFoot`, the token
  `CoachesView` pads its column's foot by, so the two cannot drift apart. This supersedes the entry of
  2026-12-14 where the two conflict: a closed fold no longer leaves the tapped heading under the finger, the
  heading ends at the page's foot, where it stood before the fold was opened.
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` (2026-12-15, the last
  wave): the cards of an open fold are one `ForEach`'s, the first like the others, so a card keeps its identity
  when another becomes the first; the first card's name on the page (`FirstFoldedCard`) is a clear view behind
  it. Opening still brings that card into view (`reveal`, the entry of 2026-12-14). A section that arrives
  because a session was just called off takes its room at once, waits while the cards are still close
  (`DesignTokens.Duration.cardsSettleArrivalDelay`, 0.2 s) and fades in over the rest of their way
  (`cardsSettleArrival`, 0.1 s), whole when they stand (`.withCardsSettle`; a plain fade where nothing may
  move): nothing of it shows through a card that passes over where it will be, and its room is not left empty
  once the cards rest. The heading itself moves as one piece (`.geometryGroup()` in `FoldHeading`,
  [Components](../../../Core/UI/Components/EGM.md)).
- `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.follow(_:)]` and
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:WeekPagerDrive.modelShows(_:sliding:)]` (2026-12-15, the
  last wave): a slide the model asked for runs its course. A scroll view sent elsewhere in mid-slide draws its
  pages back to where that slide began, so a week the model moves on to meanwhile (a second arrow) is not
  sent to the scroll view: the drive keeps it (`next`), and when the pages have come to stand the pager goes
  on to it (`followOn()`, `takeNext()`, answered once and only at rest). It goes on one turn later, so the
  pages take up what was read at this stand first and the next slide builds nothing on its way. The user
  taking the pages forgets the kept week: where their drag comes to rest is the model's week. A slide's
  completion ends its own heading alone (`slideEnded(headingTo:)` answers true only for the page that slide
  was heading to, while nobody moves the pages), so the completion of a slide the pages have already been
  sent on from does not report a stand that is none. Known and left: two quick taps on an arrow are therefore
  two slides with a stand of about 0.36 s between them, not one slide across two pages.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]` (2026-12-15, the last
  wave): "Request sent" never comes to rest at half. A drag down on the sent page while a first message is on
  its way is not followed: the close is held (`viewModel.isSayingHello`; since 2026-12-16, the improvements round,
  `host.isHeld`), the sheet stays whole and offers no
  lower height from then on, as it does for a drag that would lower the choice of a pack. Until then the view
  model dropped the close and the sheet stayed at half. The rule is `RequestSheetHeight.dragged(to:sent:held:)`
  ([`../Models/EGM.md`](../Models/EGM.md)).
- Known and left for the owner (2026-12-15, the last wave), each once: the pager's two-slide pause, above; the
  0.5 to 0.8 s between "Request sent" closing and My sessions standing, which is the landing's own cost on a
  simulator's debug build; a notice tapped while the request's sheet stands, which was not filmed; and, as on
  2026-12-14, a session opened from a conversation's card, which cuts in under a tab bar that shows until it
  fades. In the films of week drags the grid "landing in jumps" is the recorder's under load and not the
  pager's (the pager's own offsets come 13 to 21 ms apart through the settles the film shows as jumps:
  `shots/films3/T6-weeks-README.txt` of the round's reviews folder); to be confirmed on a phone.
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` (2026-12-15, the improvements
  round: the folds): "Called off" and "Past" open and fold with motion, and so do "Show more" and "Show less" under
  them; the owner's words after trying the committed build: "Let's add animation to the 'Called off' and 'Past'
  sessions so that it expands/shrinks with animation too". For these two sections, and for them only, this supersedes
  the fold that changed in one frame. There is one clock, the settle's: what a section shows more or fewer of is a
  change to the cards of the pane's column, which moves it as it moves every card (`cardsSettle(on:)` over a value
  that names the cards each fold draws, the next entry), so the heading's tap asks for no animation of its own. An
  explicit `withAnimation` there made the scroll view drop the reveal's `scrollTo`: a page asked to scroll while its
  content changes on such an animation does not move, and an opened section could not bring its first card into view.
  In layout the section takes its new room in one step; the motion is in what is drawn. Folded, the section is as tall
  as its heading: the list under the heading keeps its place and takes no room, not even the gap over the cards, which
  is the cards' own top padding while the section is open. The list's bounds are what a change moves and what they
  clip is what is seen: cards are uncovered from the heading down as they fade in, and drawn in on close. "Show more"
  and "Show less" are one piece of geometry (`.geometryGroup()`) that travels on the edge that covers the cards, so
  the words that go fade on that edge and not where they stood, over a card; the cards are clipped on their own, so
  none shows through those words. The clip leaves `DesignTokens.Layout.foldClipRoom` under the list, room for what a
  card draws just outside itself (the glass's shadow) and no more than the gap that stands under the cards; and what
  is clipped is as wide as the column whatever it holds, since an empty list has no width and bounds that grew from
  none would uncover a card from its corner. "Show more" and "Show less" ask for the settle by name (`settling(_:)`):
  `ShowMoreControls` asks for its change in one frame, which would stop the column's animation with it
  ([Components](../../../Core/UI/Components/EGM.md)). The chevron turns on the same animation (`turn`): a button
  animates its own label on a system curve as the finger lifts (0.47 s, as the round's brief has it), which turned the
  chevron late, and turned it under Reduce Motion. Where nothing may move (`\.motion`) all of it is one frame: no
  animation is asked for, the chevron flips, and the column's settle is none
  ([Layout](../../../Core/UI/Layout/EGM.md)). A section that arrives because a session was just called off is as the
  last wave's entry has it (`.withCardsSettle`)
  [`lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.cards(of:)`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.settling(_:)`,
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:View.clippedWithRoom(under:)`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)]` and
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.sections(of:revealing:)]` (2026-12-15, the
  improvements round: the folds): the page and the section it rises for run as one. The column settles on which folded
  cards are drawn as well as on the packs and the agenda's own cards, so every way a section shows more or fewer cards
  is a change the column moves, and nothing else of a fold is (`foldedCards(in:)` names no card of a folded section).
  A scroll counts its time from when it is asked, and cards move from the frame after the one that builds them, so a
  page asked at the tap led its section (by about five frames, as the round's brief has it); the page is now asked in
  the next drawn frame, the one the cards start moving in (`FrameAfter`). The work that waits for that frame asks
  nothing for a section folded again meanwhile, and a later call drops the work that waited before it. Where nothing
  may move the page cuts in the frame the section does. The page still moves the least that shows the first card
  whole, and not at all for a card already in sight; a fold closed at the page's end still leaves the page at its new
  end, as the last wave's entry has it.
- `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` (2026-12-15, the improvements
  round: the folds): two changes in a row leave a section as two changes always leave it, folded and as tall as its
  heading, also when the second comes before the first has run out: how a section stands is the view model's, and each
  change is whole at once in layout. Whether a second tap reaches the heading is another matter, since the heading
  rises with the page while the section opens: Verification has both the pinned result and the film, and neither makes
  a rule that a second tap is ignored. Left as they are, changing in one frame: Coaching's "Recent sessions"
  (`CoachingRecentSection`, whose `ShowMoreControls` are handed plain closures; its Phase 3 entry stands), and,
  outside this directory, Activity's "Show more" and the sport picker's fold (`FoldedTypePicker`, which the coach
  profile's form holds here). `ShowMoreControls` itself still forces one frame, which is why this section asks for the
  settle by name.
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` and
  `[lily/Features/Coaches/Views/RequestSheetPresenter.swift:RequestSheetPresenter]` (2026-12-16, the improvements
  round: the request's sheet): the sheet of a session's request and "Get a pack" hang from the tab, outside the
  stack's identity, as the door's flow does; the owner's words: "When I book a session and press 'Done' it teleports
  me to the 'My sessions' window instead of smoothly hiding the panel", and, asked where Done should leave them, on My
  sessions, uncovered by the panel leaving. Until this round the sheet was the schedule page's, and the landing, which
  replaces the stack that page stands on, had to wait until the sheet had gone (the entry of 2026-12-14), so My
  sessions cut in after it. Every route to a coach's page lands on the Coaches stack and "Pick a time" never stands
  inside another sheet's stack, so the tab is the lowest host above what the landing replaces: nothing done to the
  stack under the sheet takes the sheet down. The order is the host's ([`../State/EGM.md`](../State/EGM.md)): a
  request that went through leads the caller on under its sheet once "Request sent" stands whole
  (`DesignTokens.Duration.requestSheetGrowth`, 0.7 s after the answer), and from then on Done and the swipe are the
  sheet's leaving alone, which uncovers My sessions in place; Done tapped sooner leads on first and closes a frame
  later; a sent page swiped away sooner leads on once the sheet has gone; a sheet lowered for a screen shown under it
  (a notice, a link) leads nowhere. The presenter is a modifier of its own, so what the host raises and lowers runs
  the presenter's body and not the tab's: the tab's body, run again, had its stack compared and laid out anew in the
  very update that raises a sheet or takes one down. The system clears a sheet's item when it takes the sheet down:
  the binding's setter tells the host (`dismissed()`), which decides the rest, and the sheet's `onDismiss` tells it
  that the sheet has gone (`sheetGone()`). One layer of sheets still holds: neither sheet presents another.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.page]`,
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]` and
  `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.body]` (2026-12-16, the improvements round:
  the request's sheet): once a request went through, its sheet is its host's: what it says (`host.sent`), its close
  (`host.finish()`, for Done and, on a session's sheet, for a drag that leaves "Request sent" below its whole height)
  and, on a session's sheet, its hold (`host.isHeld`, while a first message written on the sent page is on its way:
  the swipe is locked, the drag is not followed and the host drops a tap on Done). The sheet says "Request sent" from
  the host and not from the view model, since the page the view model belongs to is left under the sheet while the
  sheet still stands; the host keeps what the sheet says until the next request is asked for, so a sheet that leaves
  says to the end what it said. The form is still the schedule's view model's (`standing.form`), which sends the
  request and keeps one closed unsent for the next Continue; the form of "Get a pack" is its own view model's. Cancel
  is `dismiss()`, told to the host by the presenter's binding as a swipe is. `PackRequestSheet` tells nothing on
  disappearing: however it goes, the host hears of it from the presenter. The fade into the sent page, the detents and
  the growth are as the entries above have them.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` and
  `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]` (2026-12-16, the improvements round: the
  request's sheet): neither page presents a request's sheet. "Pick a time" raises the session's through its view model
  (`beginRequest()`; a request the sheet cannot be raised for is let go, so a later Continue is not turned away), and
  the sheet stays up when a request that went through leaves the page under it. A coach's page raises "Get a pack" on
  the pack's host and has it taken down again: when the coach, read anew, no longer offers the pack of a request still
  to send (`takeDown(outdatedBy:)`), and when the page closes itself because its coach is gone
  (`takeDown(goneCoach:)`, before `dismiss()`), so a form never stands over another page than the one it was asked on.
  A request that went through stays in both cases: "Request sent" stands whatever is read later. One sheet stands on a
  host at a time [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack(_:of:from:)`].
- `[lily/Features/Coaches/Views/SessionsLandingReveal.swift:SessionsLandingReveal]` and
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.landedSection(in:)]` (2026-12-16, the improvements
  round: the request's sheet): a landing made for a request shows that request. The landing carries the booking's or
  the pack's id (`AppNavigation.coachesLandedFor`, a `SentRequest`), and My sessions brings the heading of the section
  its card stands in ("My packs", or the sessions that wait for their coach) to the top of the page's room, a gap over
  it, or as near as the page's length lets it; once: the pane says that it did (`coachesRequestShown()`) and is not
  asked again. The page is asked only when the card stands in its section (`SentRequest.section(waiting:packs:)` is
  `nil` until then), in the frame after the one that laid the section out (`FrameAfter`). A pane that comes to stand
  with the section already there stands under the sheet that led here: the page cuts to it, with no animation, and the
  sheet uncovers it in place. For a card that arrives after the pane stood the page moves along the settle that makes
  room for the card, where things may move, and cuts where they may not. An ordinary visit asks for nothing:
  `landedSection(in:)` is `nil`, the page starts where the root does and stays the folds' and the settle's alone. The
  names of the two places lie behind their sections, so each section stays its column's own.
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body]` (2026-12-18, the fixes before the merge):
  the page's task runs at its first appearance, at every change to anything of coaches and each time the scene is
  active again; a run started while the scene is not active returns before it asks. Whether a run reads is the model's
  rule (`SessionPageViewModel.loadIfStale()`: the booking was not read at this count of the changes, or the copy on
  screen is from before the app was last in the background; [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). So a scene
  that was only inactive (Control Centre, a system alert, the app switcher's peek) starts a run that reads nothing, and
  a return from the background reads the booking once. Until this round the task ran for the first appearance and a
  change alone: a page left on screen while the app was away kept the booking it had, with that booking's buttons,
  whatever the other side had done meanwhile
  [`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.occasion`] (gone by 2026-12-26: the read is
  `taskWhileActive(for:)` on `coachChanges.version`, the occasion a modifier's).
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body]` (2026-12-18, the fixes before the merge),
  a finding the wiring rests on: SwiftUI runs no `onChange` for a page that stands under a pushed one. A session's page
  under its chat while the app goes to the background and comes back hears nothing of the scene's phase from its own
  view, so a stay counted by the page would be missed on the commonest way out and back (Message, another app, back to
  the chat, Back). The app's stays are therefore counted at the root view, where the scene's phase is read for the
  app's whole life (`countsStays(_:)`, worn by `AppRootView`;
  [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)), and the page does not count: its task starts again
  when the page shows again, the model finds its copy older than the app's return, and reads then, once
  [`lily/Core/Changes/AppStays.swift:StayCounter`, `lily/Core/Changes/AppStays.swift:View.countsStays(_:)`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale]` (2026-12-18, the fixes before the
  merge): the caller's loads also run when the app comes back to the root. The task's key carries whether the scene is
  active, and a run started while it is not returns at once. The run is the one it was (the session's check, the
  caller's bookings and own coach side by side, then for a coach whose pane is off screen the pane's list and the packs
  asked of them, quietly), and each store asks the backend only for what is stale by its own rules: nothing reads while
  the app stays on the root with nothing of coaches changed, and nothing while it is away. Until this round a request
  that reached the backend while the app was away showed in the Coaching title's count only once something else
  recorded a change [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.callerKey`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-18, the fixes before the merge): what the
  Coaching pane presents goes with the pane. The root keeps the pane's model across panes, and the invitation's sheet
  is presented over an item of that model; a sheet's item outlives the presenter a change of pane or a landing takes
  away, so until this round the sheet presented itself again, unasked, when the pane came back, and over a page a
  landing had put on the pane. The root now calls `coaching.paneLeft()` when the segment changes to any pane but
  Coaching and at every landing (`navigation.coachesLanding`), which shows the root anew whatever pane it names;
  `paneLeft()` clears the invitation and the pane's two questions ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The
  questions are alerts: the system takes one down with the pane and its item goes with it, the pack's question
  included, which `paneLeft()` does not touch. The form of Find's filter is told of the same change as before
  (`filterForm.paneChanged(to:)`).
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.loadPacks]` (2026-12-18, the fixes before the
  merge): the caller's packs are asked for again when the app comes back to the pane, as the root's loads are:
  `PacksKey` carries whether the scene is active, a run started while it is not returns at once, and `packs.load()`
  reads only what the packs store finds stale ([`../State/EGM.md`](../State/EGM.md)).
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.proceed]` and
  `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.barNote]` (2026-12-18, the fixes before the
  merge): Continue is off while the page's request is still out with its sheet down (`viewModel.awaitsItsRequest`: the
  sheet went down while the request was out, as when it yields to a screen shown under it), whatever is chosen, and the
  bar says why: "Your request is still being sent" stands where the pack's line stands, under the chosen session's
  hours, so it shows while a start is chosen; with none chosen the button is off as ever. The line is part of the
  element under `coachScheduleSelection`. Once the request is answered the button and the pack's line are back, and a
  start chosen meanwhile is still the choice ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Until this round
  Continue stayed on during that wait.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.body]` (2026-12-18, the fixes before the
  merge; the view did not change): the sheet's lock covers the whole sending, which begins with the wait for the
  caller's packs where they have not answered in this launch. Cancel is `.disabled(viewModel.isRequesting)` and the
  swipe is locked by `lilyFormSheet(errorCenter:lockedWhile: viewModel.isRequesting || host.isHeld)`, and the model
  sets `isRequesting` before that wait, so the request that goes out after it is the one Send was tapped on, on the
  sheet it was tapped on ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `CoachScheduleViewModel.submitRequest`).
- `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.Words]` (2026-12-18, the fixes before
  the merge): what the page says follows the pack's own rules, as its mark does. A pack the caller can close is
  approved, and it was approved before it was asked for here: nothing was asked, so the page is titled "You already
  have this pack", says what the pack has left ("2 of 5 left"; since the same day, after the last review, "No sessions
  left" where it has none, the line My packs says of it,
  `lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing.countLine`) and names its button for where it leads,
  "My packs". The button is `onDone` like Done: the sheet's leaving over My sessions, where the caller was led on
  under the sheet as after any answer ([`../State/EGM.md`](../State/EGM.md)). Any other pack is the request that was
  sent: "Request sent", that the coach approves each pack, and Done. The mark on the card is unchanged, "Approved" for
  the first. Until this round a request taken up under a kept id whose pack had been approved meanwhile said "Request
  sent" though nothing was asked [`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.body`].
- `[lily/Features/Coaches/Views/RequestSentPage.swift:RequestSentFrame]` (2026-12-18, the fixes before the merge): the
  frame is still one look for both pages; a page with something else to say hands in its own title and names its
  button, and one that hands in neither reads "Request sent" and Done. The button carries `requestSentDone` whatever it
  says, and the frame still never disables it.
- `[lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.body]` (2026-12-18, the fixes before the
  merge; the view did not change): each way out of the end lands where it says, whatever came to stand under the flow
  since the submit. "Open my coaching" lands on the Coaching pane's root unless that is what the tabs show already, so
  a landing that still stands is left as it is and nothing is made anew under the flow as it leaves; "Block single
  days" lands on the coach's schedule over the Coaching pane. Until this round both relied on the landing the submit
  had made, so after a link or a notice had landed under the flow the first left onto that screen and the second pushed
  the schedule onto whatever stood there ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), `CoachWizardModel.finish`).
  Left open: "Block single days" always lands again, and the motion under the leaving flow was not filmed on this tree.
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard.body]` and
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.body]` (2026-12-22, photos): the circle on Find's
  card and at the top of a coach's page is `AvatarCircle(... photo: coach.avatar)`, the account's photo over the
  initials. The card shows nothing else of the coach's photos. A hero drawn from what the opener knew
  (`init(intro:)`) has no photo and no cover; the coach's own lines bring them.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.page(_:topInset:width:)]` (2026-12-22, photos): a coach
  with photos has the first as a cover in the scroll content's background, so it scrolls with the page; the hero's
  circle stands lower then, across the cover's lower edge, on a ring in the page's colour. The bar holds no title
  while the cover is under it (the name stands large right below) and takes it, fading in, once the page has
  scrolled past the name under the cover (`coverBarTitle`, by the scroll's offset; the title is hidden from
  VoiceOver until then), and the bar's share glyph is ink over a cover, like the bar's back: the accent does not read
  on a photo. Under the numbers stands `CoachPhotoStrip`. A coach without photos has none of it: no cover, no
  ring, no row, the bar's title as before [`lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoverBarTitle`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.shareItem`].
- `[lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachCover.body]` (2026-12-22, photos): the cover is the
  first photo at its full variant across the whole width, reaching up under the bar by the top safe area, with a
  shade at its top so the bar and the status bar read over any photo, masked out into the page from a share of
  its height down. It is one accessibility element, an image and a button, named "Photo 1 of <total>"; a tap opens
  the photos full screen at the first. The cover draws nothing until its photo has arrived, and the page is then
  as it is for a moment without it. Its decode is sized to the photo, not to the frame: the photo's longest side
  as it fills the page's width and the cover's height (`CoachPhoto.longestSide(filling:)`), so a tall photo
  across a wide cover is not drawn from too few pixels.
- `[lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoStrip.body]` (2026-12-22, photos): the photos
  after the cover as a row of small squares that scrolls sideways, edge to edge, each a plain button named by its
  place, which opens the photos full screen at that one. Nothing is drawn for a coach with one photo or none, and
  the cover is not repeated in the row. Each square's decode is sized to the photo's longest side as it fills the
  square.
- `[lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoViewing]` (private, 2026-12-22, photos): the
  photos open in `PhotoViewer` as a full-screen cover while `viewing` names one, at that place, held within the
  photos the coach has by then. The viewer has its report only where `canReport`
  (`CoachPageViewModel.canReportPhotos`: signed in, and not the coach). A report asked there names the photo
  shown, lowers the cover first and is raised after it is down, since a sheet cannot rise from under a cover: the
  page's one report sheet then stands for `ReportTarget.coachPhoto(_:of:)`, titled "Report photo" where a review's
  is titled as before [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.reportTitle(for:)`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:ReportablePhoto]` (private, 2026-12-22, the follow-up):
  the photo in the coach's circle is their profile photo, and a hold on the circle offers to report it. The
  page hands the hero a report only where `viewModel.avatarReportTarget` names one (signed in, not the coach,
  and a photo in the circle; [`../ViewModels/EGM.md`](../ViewModels/EGM.md); `canReportAvatar` until the review
  of the same day); a hero drawn from the opener's intro, a guest's
  page, the coach's own and a circle of initials get none, and the circle is then as it was. With a report the
  circle takes a context menu whose preview is the circle's own shape and whose one item is "Report photo", and,
  the circle being silent to VoiceOver on its own, becomes one accessibility element named "Photo", with the
  image trait since the review, that carries the report as a named action. The item sets `reporting` to the view
  model's target, `.avatar(of:)` the coach's id, which names the person and
  not the photo, and the page's one report sheet rises for it, titled "Report photo". Since the review
  `reportTitle(for:)` is a switch over every kind with no `default`: the photo's title for `.coachPhoto` and
  `.avatar`, the review's for `.review` and for the kinds this page never raises, so a new kind does not
  compile until it is placed
  [`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.reportingPhoto(_:)`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.hero`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.reportTitle(for:)`].
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]` (2026-12-22, the review of the
  follow-up): the page is read again once its report sheet goes, however it went (`onDismiss` starts
  `viewModel.load()`), so a photo or a review the report found gone does not stay on offer.
- `[lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoViewing]` (private, 2026-12-22, the
  follow-up): the viewer it presents pinches a photo larger and holds its pages still meanwhile
  ([`../../../Core/Media/Views/EGM.md`](../../../Core/Media/Views/EGM.md), `PhotoViewerPage`). Since the review
  it hands the viewer each photo with its shape, `PhotoViewer.Item(photo:aspect:)` from `CoachPhoto.aspect`
  ([`../Models/EGM.md`](../Models/EGM.md)), which is how far a magnified photo can be carried on its page.
- `[lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid.body]` (2026-12-22, photos): tiles in
  `DesignTokens.Layout.coachPhotoColumns` columns: the stored photos in their order, the pictures on their way in
  after them, the tile that adds one while there is a place left and `onAdd` is given, and, where
  `showsFreePlaces`, the places still free as dashed squares hidden from VoiceOver. The first stored tile wears
  "Cover". A stored tile is one element, an image named "Photo <n> of <count>" whose value is "Cover" on the
  first. Held, it opens its menu: "Make it the cover" on every tile but the first, and "Remove photo"; the first
  is disabled while the order is held (`model.holdsOrder`: a write of the order is out, or a picture is landing)
  and the second while a write is out, since a second write would be dropped without a word. VoiceOver changes
  the order without carrying a tile: a stored tile has the actions "Move earlier" and "Move later"
  (`model.step(_:by:)`), each only where there is a place to move to and the order is not held. A stored tile's
  decode is sized to the photo's longest side as it fills a tile of about the grid's side
  (`DesignTokens.Layout.coachPhotoTileSide`). A tile is
  carried by the grid's own gesture, not the system's drag (a system drag armed under a context menu kept the app
  from ever idling while the menu was up): a hold of `AppConfig.Media.reorderHold` lifts it, a little larger and
  over the others, the finger carries it, and let go over another photo it takes that place; let go anywhere else
  it goes back. Carrying is off with fewer than two stored photos and while the order is held
  [`lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid.storedTile(_:place:)`, `CoachPhotoGrid.carry(_:)`].
- `[lily/Features/Coaches/Views/CoachPhotoGrid.swift:CoachPhotoGrid.pendingTile(_:place:)]` (2026-12-22, photos): a
  picture on its way in shows its small copy, dimmed until it is ready, with a `ProgressLine` along its lower
  edge while it uploads and, once it failed, one button over the whole tile, "Try again", for another try with
  the same picture. A ready tile (the flow's) is the cover when it stands first, and its menu makes it the cover
  otherwise; "Remove photo" is offered on a tile that is ready, failed or under way, not on one that waits its
  turn or is still being prepared. The tile is a container, so its line, its retry and its "Cover" keep their own
  identifiers (`coach-photo-cover` is the mark's own there); a stored tile is one element with its children
  ignored, which says "Cover" as its value. Nothing spins.
- `[lily/Features/Coaches/Views/CoachPhotoGrid.swift:AddPhotoTile]` (private, 2026-12-22, photos): the tile that adds
  a photo is a dashed square with a plus, named "Add photos": the library at a tap, or, where the device has a
  camera, a menu of the library and the camera.
- `[lily/Features/Coaches/Views/CoachPhotosScreen.swift:CoachPhotosScreen.body]` (2026-12-22, photos): the page a
  coach manages their photos on, a `ContentScreen` titled "Photos" that hides the tab bar on compact widths, with
  the grid and its free places, the hint about the order only from the second stored photo on, and "<n> of <limit>"
  in the bar, counting stored and pending tiles together. The library and the camera are pages pushed on the
  Coaches stack over it; in a run with the stand-in pick the library's choice adds a drawn picture at once and
  pushes nothing [`lily/Features/Coaches/Views/CoachPhotosScreen.swift:CoachPhotosScreen.add(_:)`] (moved by
  2026-12-26: the grid calls `CoachPhotosModel.pick(from:open:)`, which adds through `add(_:)`).
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.photoPage(_:)]` (2026-12-22,
  photos): the photos page and the two pages over it read the app's one `dependencies.coachPhotos`. The library is
  offered as many pictures as there are places left, one at least. What is picked or shot goes to the model and
  the page over the photos page takes itself off the Coaches path, so the upload is seen on the photos page; a
  pick the library could not hand over is taken off the same way and reported, and a pick some of whose pictures
  could not be had is reported once and the rest added. The page takes itself off only while the path is still
  the one it stood on top of (the path as it appeared on, through `AppNavigation.popCoaches(from:)`): a path that
  moved on meanwhile (a link, a notice) is left as it is
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachPhotoSourcePage`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.photosRow]` (2026-12-22, photos): the
  coach profile editor's first row, shown only where the backend takes photos (`dependencies.offersPhotos`) and
  the caller has a coach: a navigation row to `CoachingDestination.photos` that says how many places are taken
  ("<n> of <limit>") or, with none, what the photos are for. The photos are written apart from the page's Save.
- `[lily/Features/Coaches/Views/CoachWizardPhotoPages.swift:CoachPhotosStepPage.body]` (2026-12-22, photos): the
  flow's photos step is the same grid without the free places, in the wizard's own scaffold, fading into its
  bar. Nothing is owed on it, so Next leads on with none; a picture goes up as it is picked. The library and the
  camera are entries on the flow's own path (`photoLibrary`, `photoCamera`), and what is picked there goes to the
  flow's photos while the flow pops back to the step (`wizard.pop(to: .photos)`); a pick some of whose pictures
  could not be had is reported once and the rest added. Next stays off on the step while a picture is still going
  up ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A flow without a photos model
  has no such step and draws nothing for these three entries
  [`lily/Features/Coaches/Views/CoachWizardPhotoPages.swift:CoachWizardPhotoSource.body`,
  `lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.stepPage(_:onCancel:)`].

- **2026-12-25** (review findings LC-05, LA3-01). `CoachWizardView`'s map page confirms on Done while the area is not
  the coach's choice (`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.pushedPage`).
  `CoachScheduleView` and `NewTimeView` key their task on `StartsOccasion(key: viewModel.loadKey, isActive:)`
  and call `load()` only while the scene is active (`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body`,
  `lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView.body`).
- 2026-12-26. The stack carries `pushesByValue(onto:)` with its bound path, so a chat a pushed page opens in
  place goes onto that path [`lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab`].

- **2026-12-26.** `CoachReviewsView`'s task calls `fillIfEmpty()`, so a list that opens with no review and a next
  page asks for it [`lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView`]. `CoachPageView`'s
  report title switch names `ReportTarget.Kind.user` beside the kinds it never raises
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView`].

## Side Effects

- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`: since 2026-12-08 (slice Y7) two tasks:
  `.task(id: listKey) { await loadListIfStale() }`, which calls `coaches.loadIfStaleNearTheUser()` only while
  `AppNavigation.coachesSegment` is `.find`, and `.task(id: callerKey) { await loadCallerIfStale() }` (since
  2026-12-18, the fixes before the merge, guarded by `callerKey.isActive`, so it also runs when the app comes back to
  the root), which
  calls `dependencies.sessionController.restore()` and then `dependencies.myBookings.loadIfStale()` and
  `dependencies.myCoach.loadIfStale()` (one task until then, `.task(id: loadKey) { await loadIfStale() }`,
  which made all four calls on every run, whichever pane showed); pull to refresh calls
  `coaches.load()` on Find, since 2026-12-07 `dependencies.myBookings.reload()` on My sessions and, since slice
  Y4, `coaching.reload()` with `dependencies.myCoach.reload()` on Coaching (since 2026-12-12, Phase 4,
  `dependencies.refreshMySessions()` and `CoachingPaneReads.refresh()`, which read the packs too: the Phase 4
  entry at the end of this section); the picker
  and the fallback write `AppNavigation.coachesSegment`; the scroll view reads `AppNavigation.coachesLanding`
  and, since 2026-12-07 (slice Y5), calls `AppNavigation.letTabBarMinimize()` each time the user begins to
  scroll it.
  Since slice Y4 `init` builds the Coaching pane's view model (`dependencies.makeCoachingDashboardViewModel()`).
  Since 2026-12-11 the caller's task ends on `coaching.preload()` for a coach while Coaching is not the pane on
  screen, which may read `GET /api/me/bookings?role=coach` through the view model, quietly, and the picker
  reads `coaching.waitingCount`. Since 2026-12-12 (Phase 3) the picker reads its numbers through
  `CoachPaneCounts`, built per body by `dependencies.makeCoachPaneCounts(coaching:)`: the caller's bookings
  the store holds (`dependencies.myBookings`) for My sessions and the dashboard view model's count for
  Coaching, each at the minute a `TimelineView(.everyMinute)` hands the picker. A count requests nothing,
  logs nothing and reports nothing; the minute's redraw is the system's schedule, the third in this
  directory. Until 2026-12-11 the root also opened the way into coaching (it built a
  `CoachWizardModel` per presentation, presented the cover or the sheet, logged a guest's ask and called
  `noteClosed()` on a real dismissal, `CoachesView.becomeCoach`, removed 2026-12-11); the tab's door does now
  (the next entry), and the root only hands Find `door.placement`, `door.open` and `door.putCardAway`
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale`].
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]`: an event's detail pushed on this stack is
  built with an `onChange` that calls `dependencies.eventChanges.recordChange()`. Since 2026-12-07 (slice Y5)
  the tab reads `AppNavigation.coachesStack`; a change of it discards the stack with everything built on it
  (the root, its `@State` and the tasks of its screens) and builds a new one. Since 2026-12-11 `init` builds
  the tab's `CoachDoor` (`dependencies.makeCoachDoor()`), which outlives every such stack. As the tab appears
  and whenever `door.occasion` changes it calls `door.recall()`, which reads the caller's hint from the
  device once per caller (one small file of the session's snapshots,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)), and `door.settle()`, which takes an ask made
  elsewhere (`AppNavigation.takeCoachWizard()`) and settles a kept one. Through the door the way into coaching
  builds a `CoachWizardModel` per presentation (`dependencies.makeCoachWizardModel()`,
  whose `init` logs the flow's beginning, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)) and the tab presents
  the cover or the sheet; a guest's tap presents `SignInSheet`, and the door logs `.auth` info "Sign-in asked
  for to become a coach" (the root logged it through `dependencies.logger` until 2026-12-11); the tap of a
  caller who turned out to be a coach builds no model and writes `AppNavigation.coachesSegment` (`.coaching`);
  a real dismissal calls `door.sheetDismissed()`, which calls the flow's `noteClosed()`. What the door logs
  and writes is its own contract ([`../State/EGM.md`](../State/EGM.md)).
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView]`: writes `viewModel.query` through the search
  field; navigation by value: a card pushes `CoachDestination`; the door, the card's start and the quiet row
  alike, pushes nothing and calls `onBecomeCoach` (2026-12-07, slice Y4); since 2026-12-11 the card's "Not
  now" calls `onNotNow`, through which the door writes the caller's hint to the device and logs it; "Show all
  coaches" calls `viewModel.showEverything()`.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body]`: `viewModel.filterPanelOpened()`
  per tap. `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: every control calls
  `viewModel.updateFilter` (which stores the filter, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); Reset calls
  `viewModel.clearFilter()`. The sheet requests nothing itself: a newly picked sport changes the root's
  `ListKey` (`LoadKey` until 2026-12-08, slice Y7), whose task loads.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]`: `.task(id:
  dependencies.coachChanges.version) { await viewModel.load() }`, so every appearance
  and every change to anything of coaches reads the page again (until 2026-12-07, slice Y6a, the task also
  called `viewModel.recordViewed()`; the view model now records the view itself, once per screen, when the
  coach answered, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); Try again calls `viewModel.retry()` in a
  `Task`, and so does the reviews section's "Try again" (slice Y6a; both called `load()` until 2026-12-10, a
  read per tap);
  the chat buttons call `viewModel.message()`, whose `openedConversation` the view pushed until 2026-12-11
  (Phase 2); since then the view model hands the conversation to its `onConversation`, which appends
  `ChatDestination(group:)` to `AppNavigation.coachesPath` (`pushOnCoaches`), and the view pushes nothing for
  it; "Book a session"
  pushes `CoachScheduleDestination` by value; `dismiss()` when `isGone`. A guest's tap on either action presents
  `SignInSheet` and logs `.auth` info "Guest asked to book a session on a coach's page; showing sign-in" or
  "Guest asked to message the coach on a coach's page; showing sign-in" through `dependencies.logger`. Since
  2026-12-11 this is the only log call in this directory (the root's line for a guest who asks to coach, the
  other one until then, is the door's now). Since 2026-12-07
  (slice Y5) "Write a review" calls `dependencies.reviewPrompt.open(_:)`, which sets `ReviewPrompt.presented`
  (the shell presents the sheet), logs there and, since 2026-12-08, writes the session into the caller's asked
  list; Report on a review's menu sets `reporting`, and presenting the
  sheet builds a `ReportViewModel` through `dependencies.makeReportViewModel(for:title:)`
  (`lily/App/AppDependencies+Groups.swift`), whose submit is the one report sent from this directory's screens,
  by the Groups feature's sheet and moderation repository. Since 2026-12-11 (Phase 2) the bar's share on
  anyone's page hands the page's link to the system's share (`ShareLink`; since 2026-12-13 through
  `dependencies.sharePresenter.share(_:from: shareAnchor)`, the app's presenter, which puts the system's sheet
  up and logs the request by its subject, "the page of coach <id>",
  [Components](../../../Core/UI/Components/EGM.md)), outside the app; on the caller's
  own page it builds a `CoachShareViewModel` through `dependencies.makeCoachShareViewModel(for:)`, whose
  `init` draws the QR code on the device and logs the sheet's opening
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), and presents `CoachShareSheet`; nothing is requested for
  either.
- `[lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection.body]`: a tap on the map leaves the app
  for Apple Maps (`EventLocationMap`, `EventLocation.openInMaps()`). (In `CoachPlaceViews.swift` since
  2026-12-13, and only for a coach with a venue: a coach without one has no map to tap.)
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.cards]`: "See all reviews" pushes
  `CoachReviewsDestination` by value. `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.body]`:
  `viewModel.loadMore()` in a `Task` from the last card's `.onAppear`; `.refreshable` calls `viewModel.refresh()`;
  since 2026-12-07 (slice Y5) `.task(id: dependencies.coachChanges.version) { await viewModel.refreshIfStale()
  }`, which reads the coach and the first page again only when the counter moved, and Report on a card's menu
  sets `reporting`, whose sheet builds a `ReportViewModel` as on the coach's page.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07, slice Y3):
  `.task(id: viewModel.loadKey) { await viewModel.load() }`, so the page's appearance, another offer, another
  week and every change to anything of coaches ask for the starts on screen (since 2026-12-13 also for the
  week the pages lead on to, read with the one on screen or right after it, and for the week of a start
  chosen a page away; the reads are the view model's own, a task that restarts cancels none of them, and
  `.onDisappear { viewModel.endReads() }` ends what is out); pull to refresh and Try again call
  `viewModel.reload()`; a free cell calls `viewModel.select(_:)`, the offer menu `viewModel.chooseOffer(id:)`,
  the arrows `viewModel.showPreviousWeek()` and `showNextWeek()` (and, since 2026-12-13, a sideways drag on
  the grid that comes to rest on another week `viewModel.show(_:)`); "Continue" calls `viewModel.beginRequest()`,
  whose `request` presents the sheet; since slice Y6a `dismiss()` when `viewModel.isClosed` (the coach paused
  or is gone), which pops the page off whatever stack it is on. Since 2026-12-12 (Phase 3) the refresh, the
  retry, a cell's tap and the arrows are `CoachStartsPicker`'s calls on the model it is handed, this page's
  view model; the page itself still makes the load, the offer's choice, "Continue" and the dismissal.
- `[lily/Features/Coaches/Views/NewTimeView.swift:NewTimeView.body]` (2026-12-12, Phase 3): `.task(id:
  viewModel.loadKey) { await viewModel.load() }`, so the page's appearance, another week and every change to
  anything of coaches ask for the starts the booking could move to (`GET /api/bookings/{id}/slots`, through
  the view model, [`../ViewModels/EGM.md`](../ViewModels/EGM.md); since 2026-12-13 also for the week the
  pages lead on to and, once as the page opens a page in, the week before, each read by the view model's own
  flight, which `.onDisappear { viewModel.endReads() }` ends); pull to refresh and "Try again" call
  `viewModel.reload()`, a free cell `viewModel.select(_:)` and the arrows `viewModel.showPreviousWeek()` and
  `showNextWeek()`, all through `CoachStartsPicker`. The bar's button calls `viewModel.propose()` in a
  `Task`: the one proposal sent from this directory (`POST /api/bookings/{id}/proposal`), through the view
  model and `BookingWriting`. The view pushes and pops nothing: when the view model leaves, the closure the
  composition root gave it hands the booking to the session's page and removes this entry from
  `AppNavigation.coachesPath` (`popCoaches(from:)`). The view logs nothing and reports nothing to
  `ErrorCenter` itself.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.body]` (2026-12-07): the field
  writes `viewModel.note`; the submit calls `viewModel.submitRequest()`, the one booking request sent from this
  directory, through the view model and `BookingWriting` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md));
  Cancel calls `dismiss()`, and a dismissal clears `viewModel.request` through the sheet's binding. After a
  request that landed the view model's `onBooked` leaves the page for the tab's root. Since 2026-12-11
  (Phase 2) not at once: the request that landed sets `viewModel.sent` and the sheet stays as "Request
  sent"; Done calls `viewModel.finishRequest()`, which clears `viewModel.request`, and that or a swipe down
  is when `onBooked` runs, once (`AppNavigation.showCoaches(.mySessions)`,
  `lily/App/AppDependencies+CoachRequest.swift:makeCoachScheduleViewModel`). (Superseded 2026-12-16, the improvements
  round: Done calls `host.finish()` and it is the host that leads on, under the sheet; the view model has no
  `onBooked`, and `makeCoachScheduleViewModel(for:)` stands in `lily/App/AppDependencies+CoachRequest.swift`; the
  entry of that date.)
- `[lily/Features/Coaches/Views/SayHelloSection.swift:SayHelloSection.body]` (2026-12-11, Phase 2): a chip
  calls `model.send(_:)` in a `Task` and the send control `model.sendText()`; the field writes `model.text`.
  Each message that goes is one ordinary chat message to the coach, sent by the model through
  `SessionMessaging.send(_:about:as:)` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../Services/EGM.md`](../Services/EGM.md)); a failure reaches the popup mounted on the request's sheet
  through whoever sends, and the model logs the outcome (ids and the line's name, never its words). The view
  itself sends, logs and reads nothing. While the backend's pause runs, `.task(id: model.cooldownUntil)`
  sleeps `AppConfig.Chat.cooldownTick` per turn and writes the view's own `tick`: the one loop on a clock in
  this directory, there to redraw a caption, bounded by the pause and cancelled with the view.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.init]` (2026-12-07): builds its view model
  through `dependencies.makeMySessionsViewModel()`. A cancel calls `viewModel.askToCancel(_:)` and the alert's
  destructive button `viewModel.cancel(_:)` in a `Task`, a booking cancel sent through the view model (the one
  such cancel of this directory until 2026-12-11; a session's page sends one too now; since 2026-12-13
  `askToCancel(_:)` only sets `viewModel.confirmation`, for a request as for a confirmed session, so nothing
  is sent before the alert's yes); "Find
  a coach" writes `AppNavigation.coachesSegment`; navigation by value: since 2026-12-11 a card pushes
  `SessionDestination` (`CoachDestination` until then; since 2026-12-13 a card calls `viewModel.open(_:)`
  as the next session's does, no link), the next session's card calls `viewModel.open(_:)`,
  which appends the same destination to `AppNavigation.coachesPath`, a card's circle and the next card's
  Message call `viewModel.message(_:)`, which starts the direct conversation with the coach and appends
  `ChatDestination(group:)` to that path, and the next card's Directions leaves the app for Apple Maps
  (`EventLocation.openInMaps()`, of the booking's venue since 2026-12-13); since
  2026-12-07 (slice Y5) "Rate" pushes nothing and calls `dependencies.reviewPrompt.open(_:)`, which sets
  `ReviewPrompt.presented`, logs there and, since 2026-12-08, writes the session into the caller's asked list; a guest's "Sign in" presents `SignInSheet` from `GuestSignInPrompt`. The
  view loads no booking itself: the bookings are loaded by the root's task (the caller's, since 2026-12-08, slice
  Y7, which runs whichever pane shows) and reloaded by its pull to refresh. Since 2026-12-10 the agenda calls
  `viewModel.preloadCoaches()` when it appears and whenever it changes, which may start a read of a coach per
  card the session holds no coach for ([`../Implementations/EGM.md`](../Implementations/EGM.md); since
  2026-12-13 per card that is drawn: a folded section draws none, and opening one or "Show more" offers the
  coaches of the cards that come into view): the one
  request this view causes without a tap (since 2026-12-11 a Message tap causes the conversation's, through
  the view model), not repeated for a coach while the cache holds them, while their read is out or
  after it failed in this session. Since 2026-12-12 (Phase 3) a row under "To answer" pushes the same
  `SessionDestination(booking:role: .booker)` by value; the section, the line about a new time on a card and
  the notes' mark read and send nothing, and no answer to a proposal is sent from this pane.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-07, slice Y5): a star
  calls `viewModel.rate(_:)`, a chip `viewModel.toggle(_:)`, the field writes `viewModel.text`; "Post review"
  calls `viewModel.post()`, the one review sent from this directory, through the view model and
  `BookingWriting` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), which reports a failure to the popup
  mounted on the sheet. "Not now" and a finished view model call `dismiss()`; the dismissal clears
  `ReviewPrompt.presented` through the shell's binding. The sheet measures its own height, since slice Y6a
  scrolls its own column to the line being typed, and writes nothing outside its view model.
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.body]` (2026-12-07, slice Y4): `.task {
  await model.prepare() }`, which asks the device's position for the new coach's spot through the editor and,
  since 2026-12-08 (slice Y7), first reads the profile when it is not known yet and fills the name field;
  `model.noteDraftChanged()` on every change of the draft; the scaffold's Next calls `model.advance(from:)`, its
  blocked-step hint `model.pop(to:)` and its last button `model.submit()`, the flow's one save (the whole
  draft through the own-coach store, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); after it the model's
  `onDone` lands the caller on the Coaching pane and, since 2026-12-11, the flow stays up over that pane on
  its end (`CoachWizardEndPage`, below) until the caller leaves it (until then the shell dismissed the flow
  with the save). Since 2026-12-11 that last button stands on the last look (`CoachPreviewPage`), whose three
  chips call `model.pop(to:)` and send nothing; the first page (`CoachIntroPage`) writes nothing at all. Since
  slice Y7 that save is
  up to two writes: a name the profile does not hold is written before the coach, through the profile's
  rename, and the coach only after it landed; a rename that failed is the editor's popup and the flow stays
  where it is; and when
  the backend answers that the account has no name of its own, the model pops the flow to the about step
  (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit`), whose name field the
  editor emptied, under the store's popup. Since 2026-12-07 (slice Y6a)
  that write is a create: the store reads the caller's own coach first and sends the draft only when the
  backend says there is none ([`../State/EGM.md`](../State/EGM.md)); since slice Y7 the rename waits for that
  answer too. Someone who reached the flow as a coach
  (the device had not heard of it when the flow began) is landed on the Coaching pane the same way, over the
  coach they have (the save's `.existing` outcome since 2026-12-08, slice Y7; the editor's `storedCoach`,
  removed then, before), with nothing sent, the account not renamed and no popup, and the model logs it at
  warning (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit`); when that read
  fails nothing is sent either, the save answers `.notStored` and the flow stays open under the store's
  popup. The pages write
  `model.editor.draft` through their bindings; the place field calls `editor.placeSuggestions(for:)` (the
  geocoder) as the name is typed; the offers and hours steps and the place step's map row push
  `CoachWizardStep` values on the flow's path; an editor's Save and Delete call `editor.apply`, which sends
  nothing for someone who is no coach yet, and every change typed on a pushed editor calls `model.keep(_:on:)`
  (2026-12-08, slice Y6b), which writes the model's memory and nothing else.
- `[lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage.body]` (2026-12-11): `.task` and
  every return of the scene to `.active` call `wizard.notifications?.refresh()`, which asks the system how
  the notification permission stands. "Open my coaching" calls `wizard.finish(.coaching)` and "Block single
  days" `wizard.finish(.schedule)`: either closes the flow (the model's `isLeaving`), the second after the model's
  `onSchedule` pushed `CoachingDestination.schedule` on `AppNavigation.coachesPath`
  (`lily/App/AppDependencies+CoachDoors.swift:makeCoachWizardModel`; superseded 2026-12-18, the fixes before the merge:
  the first through the model's `onCoaching`, `navigation.showCoachesRootUnlessShown(.coaching)`, the second through
  `onSchedule`, `navigation.showCoaches(.coaching, pushing: CoachingDestination.schedule)`, both wired in
  `lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel`), and the model logs the exit. "Turn
  notifications on" calls `wizard.notifications?.enable()` in a `Task` (the system's prompt; a grant registers
  the device for pushes, [Profile ViewModels](../../Profile/ViewModels/EGM.md)) or, once the permission was
  declined, opens the
  app's page of the system settings through `\.openURL`, which leaves the app. Since 2026-12-11 (Phase 2)
  "Share your coach page" hands `wizard.shareLink` to the system's share (`ShareLink`; since 2026-12-13 a
  `ShareButton`, whose tap goes through the environment's share presenter), outside the app; it
  closes nothing and calls nothing of the model. The page sends nothing itself.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-07, slice Y4):
  since 2026-12-11 `.task(id: occasion)`, which calls `viewModel.loadIfStale()` only while the scene is
  active, so every appearance of the pane, every return of the app to it and every change to anything of
  coaches reads the coach's bookings again unless the list the view model holds for this caller is still
  fresh by its rules (until then `.task(id: dependencies.coachChanges.version)`, which read unless the list
  was held for this caller and version, and nothing on a return to the app); the minute's redraw
  (`TimelineView(.everyMinute)`) reads nothing. Try again calls `viewModel.reload()` in a `Task`. (Since
  2026-12-12, Phase 4, the task calls `CoachingPaneReads.loadIfStale()` and Try again
  `CoachingPaneReads.reload()`, each the bookings and the packs asked of the coach as one look: the Phase 4
  entry at the end of this section.) Since
  2026-12-11 (Phase 2) Approve calls `viewModel.askToApprove(_:)` (`viewModel.approve(_:)`, the approval at
  the tap, until then): that sets
  `viewModel.inviting`, which presents `ApproveInviteSheet` over a view model built by
  `dependencies.makeApproveInviteViewModel(for:approval:)`, and either of the sheet's buttons then calls
  `viewModel.approve(_:message:)`, with the coach's message or with `nil`; for someone who cannot be written
  to, `askToApprove(_:)` approves at once and no sheet comes up. Decline and "Cancel session" set the alert's
  item through `askToDecline(_:)` and
  `askToCancel(_:)`, and the alerts' destructive buttons call `viewModel.decline(_:)` and `viewModel.cancel(_:)`
  in a `Task`: the three booking writes of the pane, each through the view model and `BookingWriting`. Since
  2026-12-11 (Phase 2) the share chip builds a `CoachShareViewModel` through the environment's `CoachSharing`
  per tap and presents `CoachShareSheet`, or hands the link to the system's share where the environment
  holds none; nothing is requested for it.
  The chat circle, there only where a conversation is offered (`viewModel.offersChat(for:)`, per booking since
  2026-12-11; the property `viewModel.offersChat`, a build with chat, until then), calls
  `viewModel.openChat(with:)`,
  which starts the direct conversation with the booker and calls the view model's `onConversation`: since
  2026-12-07 (slice Y6a) that appends `ChatDestination(group:)` to `AppNavigation.coachesPath`
  (`pushOnCoaches`); the pane itself pushes nothing for it. Navigation by value: a person's header pushes
  `UserProfileDestination` (until 2026-12-13 on every card; since then on a pack's cards alone), since
  2026-12-11 a card's facts and a row of today's line push
  `SessionDestination` (since 2026-12-13 a session's card pushes nothing by value: a tap anywhere on it calls
  `viewModel.open(_:)`, which hands `SessionDestination(booking:role: .coach)` to the view model's
  `onSession`, and the composition root pushes it on the Coaches path; a row of today's line still pushes by
  value), and the three chips (the three rows until 2026-12-11) `CoachingDestination`. Since
  2026-12-12 (Phase 3) a row of a new time under "To answer" and a row of "Recent sessions" push
  `SessionDestination(booking:role: .coach)` too. "Show more" and "Show less" write the recent section's own
  fold and nothing else. The pane still sends three booking writes: a proposed time is answered, and notes
  are written, on the session's page.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.body]` (2026-12-07, slice Y4):
  `.task(id: viewModel.loadKey) { await viewModel.load() }`, so the page's appearance, another week and every
  change to anything of coaches (a rule saved in its editor included) ask for the week on screen; pull to
  refresh and Try again call `viewModel.reload()`; the arrows call `viewModel.showPreviousWeek()` and
  `showNextWeek()`. A tap on an open or closed half hour, and on a request, calls `viewModel.tap(day:row:)` in a
  `Task`: the first writes that date's hours through the own-coach store (only while the answer on screen is
  current, since slice Y6a), the second leads to the Coaching pane through the view model's `onOpenRequest`
  ([`../../../App/EGM.md`](../../../App/EGM.md)); since 2026-12-12 (Phase 3) a tap on a half hour a proposed
  time holds makes the same call and leads to the pane the same way, writing nothing. "Reset day"
  calls `viewModel.resetDay(_:)` in a `Task`, which resets the column's changed dates through the store and
  reads the week again. A tap on a gap's mark calls `viewModel.expand(_:)` (2026-12-07, slice Y6a), which
  writes the view model's `expandedRows` and sends nothing. The rules' rows push `CoachRuleRoute` by value; the
  page reads `store.coach`.
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor.init]` (2026-12-07, slice Y4):
  each of the two editors and the coach profile page builds a `CoachProfileEditor` through
  `dependencies.makeCoachProfileEditor()`, once per page. An offer's and a rule's Save and Delete call
  `editor.apply`, which for a coach saves the stored coach with the edit through the own-coach store; the pages
  dismiss themselves when it landed. The coach profile page's `.task` calls `editor.prepare()`, which lets the
  store load the coach if stale and, since 2026-12-08 (slice Y7), first reads the profile when it is not known
  yet and fills the name field; its Save calls `editor.save()`, which since slice Y7 renames the account first
  when the typed name is not the one the profile holds; its name field writes `editor.draft.displayName`; its
  place field calls
  `editor.placeSuggestions(for:)`; since 2026-12-11 (Phase 2) its meeting point field writes
  `editor.draft.meetingPoint`, which goes out with the same Save (the flow's place page writes the same
  member of the flow's draft, sent with the flow's one save);
  its map row sets `isPickingSpot`, which pushes `LocationPickerView`; "View my
  page" pushes `CoachDestination` by value. The Offers page's rows push `CoachOfferRoute` by value and read
  `store.coach` [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.body`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]`: building a destination
  builds its view model through the container (`makeCoachPageViewModel(for:)`,
  `makeCoachReviewsViewModel(for:)`, since 2026-12-07 `makeCoachScheduleViewModel(for:)`, since slice Y4
  `makeCoachingScheduleViewModel()` and, since 2026-12-11, `makeSessionPageViewModel(for:)`, which starts the
  page from the destination's `preview`, else from the caller's bookings (`myBookings.booking(id:)`), and
  makes a `SessionMessenger` of the page's own; since 2026-12-11 (Phase 2) `makeCoachScheduleViewModel(for:)`
  makes one for the schedule page too, which "Say hello" sends through; since 2026-12-12 (Phase 3)
  `makeNewTimeViewModel(for:)`, which reads `AppNavigation.coachesPath` as it stands when the page is built,
  for the page's way back; the editors and the coach profile
  page build their `CoachProfileEditor`
  themselves, as above). Since 2026-12-08 (slice Y7) a destination is built, and so its view model made and
  its task run, only for an entry `AppNavigation.coachesPath` holds: the modifier reads the path per page
  (`StackPage`), and the page a replaced stack had on top, which the new stack is asked for once, builds
  nothing and so requests nothing, since 2026-12-11 also when the landing left its one page on the path
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page`].
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body]` (2026-12-11): `.task(id:
  dependencies.coachChanges.version) { await viewModel.loadIfStale() }`, so the first appearance and every change to
  anything of coaches read the booking (`GET /api/bookings/{id}`) unless it was read at that version already
  (superseded 2026-12-18, the fixes before the merge: `.task(id: occasion)`, which also runs when the scene is active
  again, and the view model then reads once for each return of the app from the background; the entry of that date);
  the minute's redraw (`TimelineView(.everyMinute)`) reads nothing. "Try again" calls
  `viewModel.retry()` in a `Task`. Since 2026-12-11 (Phase 2) Approve calls `viewModel.askToApprove()`
  (`viewModel.approve()` until then): that sets `viewModel.inviting`, which presents `ApproveInviteSheet`
  over a view model built by `dependencies.makeApproveInviteViewModel(for:approval:)`, and either of the
  sheet's buttons then calls `viewModel.approve(message:)`; for someone who cannot be written to it approves
  at once and no sheet comes up. Decline and a confirmed session's
  cancel set `viewModel.confirmation` (`askToDecline()`, `askToCancel()`), and the alert's destructive button
  calls `viewModel.confirm(_:)` in a `Task`; a request's cancel is sent at the tap (until 2026-12-13; since
  then the foot's cancel sets `viewModel.confirmation` for a request too, `.cancelRequest`, and nothing is
  sent before the alert's yes): the three booking writes
  of the page, each through the view model and `BookingWriting`. Message calls `viewModel.message()`, whose
  `openedConversation` the view pushed on the page's stack until 2026-12-11 (Phase 2); since then the view
  model hands the conversation to its `onConversation`, which appends `ChatDestination(group:)` to
  `AppNavigation.coachesPath` (`pushOnCoaches`), and the view pushes nothing for it. Directions leaves the
  app for Apple Maps
  (`EventLocation.openInMaps()`), and so does a tap on the map (both only for a session with a venue, since
  2026-12-13: without one the page draws neither). "Add to calendar" sets `isAddingToCalendar`,
  which presents the system's calendar editor over `viewModel.calendarDraft`; what the user saves there goes
  to the calendar by the editor's own Add, outside the app, and the app asks for no calendar access
  ([`../../../Core/System/EGM.md`](../../../Core/System/EGM.md)). "Rate your session" calls
  `dependencies.reviewPrompt.open(_:)`, which sets `ReviewPrompt.presented` (the shell presents the sheet).
  Navigation by value: the header pushes `UserProfileDestination` for the coach and `CoachDestination` for the
  person who booked. The page sends nothing itself. Since 2026-12-12 (Phase 3): "New time" calls
  `viewModel.pickNewTime()`, which hands a `NewTimeDestination` to the view model's `onNewTime`, and that
  appends it to `AppNavigation.coachesPath` (`pushOnCoaches`); the view pushes nothing for it. Accept on the
  proposal's card calls `viewModel.acceptProposal()` at the tap; Decline and Withdraw set
  `viewModel.confirmation` (`askToDeclineProposal()`, `askToWithdrawProposal()`), and the alert's destructive
  button calls `viewModel.confirm(_:)` in a `Task`: three more booking writes of the page (`POST
  /api/bookings/{id}/proposal/accept`, `POST /api/bookings/{id}/proposal/decline`, `DELETE
  /api/bookings/{id}/proposal`), each through the view model and `BookingWriting`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md), [`../Implementations/EGM.md`](../Implementations/EGM.md)).
  The page hands `dependencies` down to the notes' section, whose effects are its own (the next entry).
- `[lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.body]` (2026-12-12, Phase 3):
  "Write notes" and "Edit" set the section's `editing`, which presents `SessionNotesSheet` over a view model
  built per presentation by `dependencies.makeSessionNotesViewModel(for:onWritten:)`; the closure it is
  handed writes the section's `written`, and `.onChange(of: booking.notes)` clears it once the page has
  caught up. The section requests nothing, logs nothing and reports nothing: it is drawn from the booking
  the page hands it and from the last write's answer.
- `[lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesSheet.body]` (2026-12-12, Phase 3): the
  two fields write `viewModel.draft.summary` and `viewModel.draft.homework`. Save calls `viewModel.submit()`
  (`PUT /api/bookings/{id}/notes`) and the alert's destructive button `viewModel.remove()` in a `Task`
  (`DELETE /api/bookings/{id}/notes`): the two notes writes of this directory, each through the view model
  and `BookingWriting`, which reports a failure to the `ErrorCenter` whose popup the sheet mounts and tells
  the screens behind of the change ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../Implementations/EGM.md`](../Implementations/EGM.md)). "Remove notes" only sets
  `viewModel.removalAsked` (`askToRemove()`). `DraftScreen`'s task calls `viewModel.prepare()`, which logs
  the sheet's opening in the view model. Cancel calls `dismiss()`, and so does the screen once
  `viewModel.isDone`; a dismissal clears the section's `editing` through the sheet's binding. The sheet
  reads no network: it opens on the notes of the booking it was raised for. The view logs nothing itself,
  and no line of the view model's carries the notes' words.
  field writes `viewModel.invitation.text` and the switch `viewModel.savesUsualText`. "Approve and send"
  calls `viewModel.send()` and "Approve without a message" `viewModel.approveWithoutMessage()`: either runs
  the `approval` the presenting screen handed in (the booking's approval, through that screen's view model
  and `BookingWriting`, with the field's text trimmed or with no message), and, after an approval that
  landed with the switch on, saves or removes the coach's usual text through the own-coach store
  (`CoachProfileStore.saveInvitation(_:)`, [`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  [`../State/EGM.md`](../State/EGM.md)). A refused approval reaches the popup mounted on the sheet through
  `ErrorCenter`; a failed save of the usual text is reported by the store to the same `ErrorCenter`, after
  the presenting screen cleared `inviting`, and changes nothing about the approval. The view reports and
  logs nothing itself. Cancel calls `dismiss()`, and a dismissal
  clears the presenting view model's `inviting` through the sheet's binding. The sheet reads no network: it
  is drawn from the booking it was raised for and the usual text the store already holds.
- `[lily/Features/Coaches/Views/CoachShareSheet.swift:CoachShareSheet.body]` (2026-12-11, Phase 2): Copy calls
  `viewModel.copy()`, which puts the link on the pasteboard and logs it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); the share button hands the link to the system's share
  (`ShareLink` inside `LinkShareCard`; since 2026-12-13 the card is handed `viewModel.shareRequest` and its
  Share is a `ShareButton`, [Components](../../../Core/UI/Components/EGM.md)), outside the app; Done calls
  `dismiss()`, and a dismissal clears the
  presenter's item (`CoachPageView.sharing`, `CoachShareChip.presented`). The sheet requests nothing and
  reports nothing to `ErrorCenter`.
- No view in the directory performs a network call or disk access, and none but one (since 2026-12-11, Phase
  2) keeps a timer of its own; all effects go through the
  view models and stores above. Since 2026-12-11 two views are redrawn by the system's minute tick
  (`TimelineView(.everyMinute)` in `CoachingDashboardView` and `SessionPageView`), which is a schedule of
  SwiftUI's, not a timer or a poll of the app's: nothing is read for it. Since 2026-12-12 (Phase 3) a third
  is, the root's picker of panes (`CoachesView`), for the numbers in its titles. Since 2026-12-11 (Phase 2)
  one view
  does keep a clock of its own: `SayHelloSection` sleeps `AppConfig.Chat.cooldownTick` per turn while the
  backend's pause runs, to count its caption down; nothing is read or sent for it, and it runs only for
  that pause. What leaves the app from this
  directory is a hand-over to Apple Maps (the coach page's map, and since 2026-12-11 the session page's map
  and Directions and the next session's Directions), the system's calendar editor and the system settings
  (both 2026-12-11) and, since 2026-12-11 (Phase 2), the system's share of a coach's link (a coach page's
  bar, the flow's end, the share sheet's card and the Coaching pane's chip where the environment holds no
  `CoachSharing`) and that link on the pasteboard (the share sheet's Copy, through its view model). The
  views of 2026-12-12 (Phase 3) add no way out of the app and no clock of their own: the New time page, the
  proposal's card and the notes' sheet lead to writes of their view models alone, and the rows and lines of
  the lists only navigate.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.body]` (2026-12-12, Phase 4): `init` makes
  one `MyPacksViewModel` beside the sessions' model (`dependencies.makeMyPacksViewModel()`). `.task(id: packsKey)` runs
  `loadPacks()` once per signed-in user and coach-changes version (since 2026-12-18, the fixes before the merge, and
  once more each time the scene is active again, the run returning while it is not):
  `dependencies.sessionController.restore()`, then `packs.load()`, which reads the caller's packs through
  the packs store unless it holds an answer that is still good and reports a failure to the shared popup
  ([`../State/EGM.md`](../State/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). A guest's pane
  draws the sign-in prompt and runs no such task. The alert of `packQuestion(of:)` starts one unstructured
  `Task` per yes, `viewModel.confirm(_:)` (a close or a withdrawal through the pack writer); "Book a session"
  runs `viewModel.book(_:)`, which may read the pack's coach and pushes on the Coaches path. The view itself
  makes no request, writes no disk and logs nothing.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack]` (2026-12-12, Phase 4): one
  `PackRequestViewModel` per tap on a pack's row, from `dependencies.makePackRequestViewModel(coach:offer:
  pack:)`, which hands the model the keeper of the device's request ids (`PackRequestKeeping`), from which
  it takes the id for this coach, offer and pack ([App](../../../App/EGM.md)). Log lines, ids and the pack's size
  only: at info under `.coaches`, `Asking coach <id> for a pack of <n> of offer <id>`; for a guest, at info under
  `.auth`, the page's line `Guest asked to get a pack on a coach's page; showing sign-in` (`askToSignIn(for:)`), and
  the sign-in sheet goes up. No request is made by the tap.
- `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.body]` (2026-12-12, Phase 4): the
  submit runs `viewModel.submit()` (the request through the pack writer, a refusal reported to the popup the
  sheet mounts); `.onDisappear` and Done call `viewModel.sheetClosed()`, after which a request that went
  through leads on once (the composition root's `onDone`: `AppNavigation.showCoaches(.mySessions)`). The
  `.onChange(of: coach)` of `packRequestSheet(_:following:errorCenter:)` clears the item, and with it the
  sheet, when the request still to send is outdated; it reads nothing. (Superseded 2026-12-16, the improvements
  round: Done calls `host.finish()`, nothing is told on disappearing, and it is the page's `.onChange(of:
  viewModel.coach)` that asks the host to take the sheet down; the entry of that date.) The sheet has no clock, no
  disk and no log line of its own.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.packChoice]` (2026-12-12, Phase 4):
  the switch writes `viewModel.paysSingly`, which settles which pack, if any, the request names; nothing is
  sent by it. What the sheet shows of a pack it reads off the schedule's view model, whose own task reads
  the caller's packs quietly beside the coach's times ([`../ViewModels/EGM.md`](../ViewModels/EGM.md),
  `CoachScheduleViewModel.loadPacks`); the view starts no read.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-12, Phase
  4): the pane's task calls `CoachingPaneReads.loadIfStale()` (the coach's bookings and, beside them, the
  packs asked of the coach) where it called the dashboard's `loadIfStale()` alone; the retry under "To
  answer" starts one unstructured `Task` running `reads.reload()`. The alerts of
  `coachingPackConfirmations(_:)` start one `Task` per yes (`viewModel.decline(_:)`, `viewModel.close(_:)`),
  and Approve on a request's card runs `viewModel.approve(_:)`; each is a write through the pack writer,
  which reports a refusal to the shared popup (the pane mounts none of its own). The `CoachingPaneReads`
  value is made per draw through `dependencies.makeCoachingPaneReads(coaching:packs:)`; making it reads
  nothing.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale]` (2026-12-12, Phase 4): for
  a coach while another pane shows, one more read beside `coaching.preload()`:
  `dependencies.myPacks.loadIfStale(as: .coach, quietly: true)`, which the store runs only when what it
  holds is not fresh and whose failure is not told to the popup ([`../State/EGM.md`](../State/EGM.md)). `init` makes
  one `CoachingPacksViewModel` (`dependencies.makeCoachingPacksViewModel()`), kept for the root's lifetime as the
  dashboard's model is. Pull-to-refresh: `dependencies.refreshMySessions()` on My sessions and
  `dependencies.makeCoachingPaneReads(coaching:packs:).refresh()` on Coaching, each one look whose failure is told
  once.
- The views of 2026-12-12 (Phase 4) add no way out of the app, no clock, no disk access and no pasteboard
  write. What they navigate to: a person's profile from a pack's card on the Coaching pane
  (`CoachingPersonHeader`, a `NavigationLink` of `UserProfileDestination`; since the corrections round of
  2026-12-13 the link is `CoachingPackPerson`'s, around the header), and, through `MyPacksViewModel`,
  the schedule of a pack's coach or that coach's page. `CoachOfferPacksSection`, `CoachOfferPackRows`,
  `PackRequestSentPage`, `PackFactLines`, `PackLeftMeter`, `CoachingPackRequestCard`, `CoachingPacksSection`
  and `CoachingPackCard` hold no state and start no task but the buttons' own. Since 2026-12-13 a pack
  request's card also leads, through `CoachingDashboardViewModel.openChat(with:)`, to the conversation with
  whoever asked, pushed on the Coaches path as a session card's is; `CoachPriceNote` has no effect.
- The views of the corrections round (2026-12-13) add no clock, no disk access, no pasteboard write and no
  request of their own; what they start goes through the view models and the app's share presenter.
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.show]`: a drag that brings another week
  on screen calls the caller's `onShow`, on both pages `model.show(_:)`, which changes the model's week and
  so restarts the page's task (`loadKey`); the reads that follow are the view model's own, one request per
  move at most ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The pager writes its own scroll position and
  its drive, logs nothing and reports nothing. `CoachScheduleView` and `NewTimeView` call
  `viewModel.endReads()` when they leave the screen.
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]`: a drag that leaves
  "Request sent" below its whole height calls `viewModel.finishRequest()`, which clears the request and
  leads on to My sessions once, as Done does (superseded 2026-12-16, the improvements round: it calls
  `host.finish()`, the sheet's leaving).
  `[lily/Features/Coaches/Views/SessionOpenCard.swift:SessionOpenCard.body]`: a tap on a card calls the
  caller's `onOpen`: on My sessions `MySessionsViewModel.open(_:)`, which appends
  `SessionDestination(booking:role: .booker)` to `AppNavigation.coachesPath`; on the Coaching pane
  `CoachingDashboardViewModel.open(_:)`, which hands `SessionDestination(booking:role: .coach)` to its
  `onSession`, pushed on the same path by the composition root; on Home the landing on the Coaches tab the
  card always made. No card pushes by value any more, and the Coaching pane's session cards push no
  profile.
  `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]`: the heading and
  the two controls under an open section write the view model's folds (`toggle(_:)`, `showMore(of:)`,
  `showLess(of:)`), each of which offers the coaches of the cards that came into view to the fetch-ahead,
  so opening a section may start a read of a coach per card the session holds none for.
  `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.share]`: on anyone's page the bar's share
  calls `dependencies.sharePresenter.share(_:from:)`, which presents the system's share sheet over the
  window and logs under `LogCategory.ui` that a share was asked for "the page of coach <id>" (the link
  carries no secret), and at error if the sheet could not be put up
  (`lily/Core/UI/Implementations/SharePresenter.swift:SharePresenter.share`). The Coaching chip's fallback,
  the flow's end row and the share sheet's Share are `ShareButton`s and go the same way through the
  environment's `\.sharePresenter`; where none was handed down (a preview) they are SwiftUI's own link.
  `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]`: `.task(id: viewModel.areaSpot) {
  await viewModel.nameArea() }` asks the device's geocoder what the surroundings of a venue-less coach's
  spot are called: one reverse geocode per page and spot at most, none for a coach with a venue or an area
  whose name the session's coach cache already keeps, quiet on failure
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body]`: the map row's task calls
  `editor.nameArea()`, one reverse geocode per spot the coach chose, for the row's label; the name is shown
  to the coach and never sent. A tapped suggestion writes the draft through `pickArea(_:)`, the venue's and
  the meeting point's fields write `draft.venueName` and `draft.meetingPoint`.
  `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.body]`: a tap on the filter's section
  calls `onOpenFilter`, which sets the root's `filterForm.isPresented`; its Reset calls
  `viewModel.clearFilter()`; and `CoachFilterButton` calls `viewModel.filterPanelOpened()` whenever the
  form is about to show. `cardsSettle(on:)`, the pager's slide and the sheet's growth are animations and
  read nothing.
- The views of 2026-12-14 (after the judges looked) add no clock, no disk access and no request of their own.
  `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]`: the sheet's `onDismiss` calls
  `viewModel.requestSheetGone()`, which leads on with a booking that waited for the sheet to go (the landing on
  My sessions, one turn later) and logs it under `LogCategory.coaches`
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) (superseded 2026-12-16, the improvements round: the page has no
  sheet; the presenter's `onDismiss` is `host.sheetGone`, [`../State/EGM.md`](../State/EGM.md)).
  `[lily/Features/Coaches/Views/CoachStartsPage.swift:CoachStartsPage.takeUp]` writes the page's own `drawn`
  when its week's starts changed or the pages came to stand;
  `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.stand(on:)]` and the pager's phase and slide
  handlers write its `stands`; `CoachStartsRows` writes its `scrolledUnder` as the rows scroll, and its pull to
  refresh calls `model.reload()`; none of them logs or reports.
  `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)]` scrolls the root's scroll
  view to an opened fold's first card (since 2026-12-15, the improvements round, in the next drawn frame where
  motion is allowed, through the view's own `FrameAfter`).
  `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body]`: the field losing the focus
  calls `editor.settleAreaSearch()`, which may put the area's name back into the draft's search words and asks
  nothing; the map row's task still asks one reverse geocode per chosen spot (`editor.nameArea()`), whose answer
  now fills the field as well as the row's label.
- (2026-12-15, the last wave) `[lily/Features/Coaches/Views/CoachWeekPager.swift:CoachWeekPager.followOn]`
  starts one main-actor `Task` each time the pages come to stand; it writes the pager's scroll position only
  where the model moved on during the slide that just ended, and nothing otherwise.
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]` no longer calls
  `viewModel.finishRequest()` (since 2026-12-16, the improvements round, `host.finish()`) for a drag on "Request
  sent" while a first message is on its way: such a drag
  writes the sheet's own `height` alone. `MySessionsView`'s and the Coaching pane's columns write nothing new:
  the release of a held height is state of the shared modifier
  (`lily/Core/UI/Layout/CardsSettle.swift`). None of these logs or reports.
- The views of 2026-12-15 (the improvements round: the folds) add no request, no disk access and no log line.
  `[lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection.body]` writes the view model's folds
  as before (`toggle(_:)`, `showMore(of:)`, `showLess(of:)`, each of which still offers the coaches of the cards that
  came into view to the fetch-ahead); `settling(_:)` only puts "Show more" and "Show less" in an animation's
  transaction. `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.reveal(_:on:)]` scrolls the root's
  scroll view, at once where nothing may move and otherwise from the view's `FrameAfter`, which waits for the next
  drawn frame on a display link of its own and holds one piece of work at most
  (`lily/Core/UI/Layout/FrameAfter.swift:FrameAfter.run`, [Layout](../../../Core/UI/Layout/EGM.md)).
- The views of 2026-12-16 (the improvements round: the request's sheet) send no request of their own, read no disk and
  log nothing; what the host logs and when it leads on is [`../State/EGM.md`](../State/EGM.md).
  `[lily/Features/Coaches/Views/RequestSheetPresenter.swift:RequestSheetPresenter]`: the sheet's binding, cleared by
  the system, calls `host.dismissed()`, and the sheet's `onDismiss` calls `host.sheetGone()`, after which the host may
  lead the caller on. `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.page]`,
  `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.dragged(to:)]` and
  `[lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.body]`: Done, and on a session's sent page a
  drag that leaves it below its whole height, call `host.finish()`; Cancel calls `dismiss()`; the submits are the view
  models', as before. `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack(_:of:from:)]`: after
  its log line, `dependencies.packSheet.raise(_:)` with a view model made for the tap; the page's `.onChange(of:
  viewModel.coach)` calls `takeDown(outdatedBy:)`, and its `.onChange(of: viewModel.isGone)` calls
  `takeDown(goneCoach:)` and then `dismiss()`.
  `[lily/Features/Coaches/Views/SessionsLandingReveal.swift:SessionsLandingReveal]` scrolls the root's scroll view
  once a landing at most, from a `FrameAfter` of its own, and first calls `shown`, which on My sessions is
  `AppNavigation.coachesRequestShown()` and clears `coachesLandedFor`.
  `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` presents nothing and writes nothing
  new; `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` presents the two sheets and reads the two
  hosts through the presenter alone.
- `[lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body]` (2026-12-18, the fixes before the merge):
  `.task(id: occasion)` runs once per appearance, per count of the changes to coaches and per change of the scene's
  being active; a run started while the scene is not active does nothing. Through the model a return of the app from
  the background costs one `GET /api/bookings/{id}`, and a scene that was only inactive costs none. The view counts no
  stay, records no change and writes no log line.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-18, the fixes before the merge): one more
  run of `.task(id: callerKey)` each time the scene is active again: `dependencies.sessionController.restore()`,
  `dependencies.myBookings.loadIfStale()` and `dependencies.myCoach.loadIfStale()`, then for a coach whose pane is off
  screen `coaching.preload()` and `dependencies.myPacks.loadIfStale(as: .coach, quietly: true)`; requests only where
  the stores and the pane's model find their lists stale. `coaching.paneLeft()`, on a change of pane away from Coaching
  and at every landing, sets three properties of the pane's model: no request, no log line.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.body]` (2026-12-18, the fixes before the merge):
  one more run of `.task(id: packsKey)` each time the scene is active again:
  `dependencies.sessionController.restore()`, then `packs.load()`, which asks the backend only for a side the packs
  store finds stale.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.barNote]` and
  `[lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.Words]` (2026-12-18, the fixes before the
  merge): neither has an effect of its own. The bar reads `viewModel.awaitsItsRequest` and one line of copy; the page
  reads the pack and its copy, and its button runs the `onDone` it was handed, whatever the button says.
- (2026-12-22, photos) The views start `Task`s for the model's writes (`add`, `retry`, `makeCover`, `move`,
  `step`, `remove`), append to and take from `AppNavigation.coachesPath` or the wizard's path, and present one
  full-screen cover and, after it, the page's report sheet. Photos are drawn through the loader in the
  environment, which may download. None of these views logs
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.photoPage(_:)`,
  `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoViewing.reportIfAsked`].
- (2026-12-22, the follow-up) The circle's hold menu, or VoiceOver's action, sets the page's `reporting`, which
  presents the same report sheet with no cover to lower first; the request and its log lines are the sheet's
  view model's. Since the review the sheet's dismissal starts one `Task` that loads the page again (the coach
  and the first page of reviews), whatever the sheet was up for and whether or not a report was sent
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.hero`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The views hold no logic a unit test reaches; the rules
  they draw are pinned in the models' and view models' suites: `CoachFindStateTests` (which state stands under the
  search field, and who is offered which segment; in `lilyTests/Coaches/CoachPriceScaleTests.swift`),
  `CoachFactsTests` (the price line, an offer's price and length, the next free start, the weekdays' order and
  names), `CoachPriceScaleTests` (what the price slider spans), `CoachFilterTests` (the criteria),
  `CoachListFilterTests`, `CoachPageViewModelTests` (both offers per caller) and `CoachReviewsViewModelTests`,
  with `RatingStarFillTests` for the stars and, since 2026-12-08 (slice Y7),
  `RatingStarFillTests.aRatingLineIsReadAloudWithItsNumberOnce` for what a rating line says aloud
  (`lilyTests/UI/RatingStarFillTests.swift`). For booking and My sessions (2026-12-07, slice Y3):
  `CoachScheduleViewModelTests` (which state stands under the week's header, the arrows' limits, the choice, the
  zone line), `CoachScheduleRequestTests` (when the sheet is up and when it goes, the note's limit),
  `MySessionsViewModelTests` (the pane's states, the two ways a booking is cancelled; since 2026-12-13 one
  way, after a question: `aRequestAsksBeforeItIsWithdrawn`, `theQuestionIsWordedForARequestAndForASession`),
  `SessionsAgendaTests`
  (the sections, four since slice Y6a, how what is over stands, the coach's shown name),
  `SessionTimeFormatTests` (every day,
  time and week the screens word) and `WeekGridTests` (the cells the grid draws).
- The coach's side (2026-12-07, slice Y4), under the same command. One type of this directory is pinned
  directly: `CoachSlotRunTests` in `lilyTests/Coaches/CoachingScheduleViewModelTests.swift`
  (`theFirstHalfHourSpansTheSessionAndTheLaterOnesDrawNothing`,
  `aBlockIsAsTallAsItsCellsAndTheGapsBetweenThem`). The rules the other new views draw are pinned in the models'
  and view models' suites: `CoachWizardModelTests` (the steps, seven since 2026-12-11 and five until then, Next
  gated by the issues a step owns, the
  step an earlier issue names, what makes the flow dirty, the abandoned log; the submit moved to
  `CoachWizardEndTests` 2026-12-11),
  `CoachProfileEditorTests` (a new draft with the first rule offered, the proposed spot, the place lookups'
  bias, an edit that only changes a new draft, a coach's edit saved at once, refused or failed, the profile
  page's Save), `CoachDraftEditingTests` (when a place counts as chosen, up to three sports, an offer put and
  removed but never the last, a rule put and removed) with `WeeklyHoursNormalizedTests` in the same file,
  `CoachOfferDraftTests` (the name's limits, a price the field cannot read or the backend would refuse, the
  slider's steps, a line for every issue), `HoursRuleDraftTests` (a day and an end after the start, the start
  taking the end along, the menus' times), `CoachHoursFormatTests` (weekdays as runs and lists, hours, a time
  of day, the slider's length, how long ago, an ordinal), `CoachingAgendaTests` (the requests still to answer, this week
  and later, since 2026-12-11 today, the client line, the offer line, a deleted booker's name),
  `CoachingDashboardViewModelTests` (the
  sections, the reload once the list is stale or something changed, another caller, a failed load, the chat,
  the rating and the pause),
  `CoachingDashboardAnswerTests` (an approval in place, a decline and a cancel asking first, a second tap
  dropped, a refusal reading the list again), `CoachingScheduleViewModelTests` (this week read once, the weeks'
  limits, what is no toggle, a request leading on, a day reset) and `CoachingScheduleOverrideTests` (a tap
  writing the date's hours, shown at once, two taps in order, a failed write, the stretch limit), all under
  `lilyTests/Coaches/`.
- The review fixes on the coach's side (2026-12-07 and 2026-12-08, slices Y6a and Y6b), under the same command and in the same
  folder; again no type of this directory is pinned directly. `CoachWizardGuardTests`
  (`theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach`,
  `aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile`,
  `aFlowWhoseOwnCoachReadFailsSendsNothing`, `someoneWhoIsNoCoachIsCreated`: what the flow's last button sends
  and where an existing coach lands),
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry`
  (what `typed:` hands an editor made again, and that it goes with its entry), `WeekGridLinesTests`
  (`theCoachsGridDrawsTheHoursThatMatterAndMarksTheRest`, `aGapTheCoachAskedToSeeIsDrawnAsRows`,
  `aWeekThatHoldsNothingShowsEveryRowOfTheEditor`, `theMarginStaysInsideTheDay`: the rows and the gap marks of
  the coach's grid), `CoachingScheduleTruthTests` (`aTapWhileADayIsBeingResetWritesNothing`,
  `theTapAfterAResetEditsTheGeneralHours`,
  `aTapBeforeTheGridReadARuleEditWritesNothingAndTheNextOneEditsTheNewHours`,
  `aTapWhileTheWeekIsBeingReadWritesNothing`,
  `aWriteQueuedBehindOneThatFailedIsNotSentAndTheGridShowsWhatIsStored`,
  `theGridIsBuiltOncePerScheduleHoweverManyCellsAsk`, `aChangeThatArrivedWhileAWriteWasOutIsStillRead`: when a
  half hour of the coach's grid is a button, and what the grid shows after a reset and after a failed write)
  and `CoachesFreshStampTests.theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut` (the pane's
  reload after its own write). The pane's chat as a value on the tab's path is
  `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath`, named with the booker's side below. The
  review sheet's foot, its fade and its scroll to the typed line, the toolbar submit's look, the steps' fade
  into the bar and Cancel's place in it are layout alone and have no unit test.
- Reviews (2026-12-07, slice Y5), under the same command. No type of this directory is pinned directly; the
  rules the review views draw are pinned in `lilyTests/Coaches/CoachReviewViewModelTests.swift`
  (`theQuestionNamesTheCoachAndTheSession`, `aStarMakesItTheForm`,
  `upToFourTagsAreChosenAndATextOverItsLimitIsNotPosted`, `aPostedReviewMarksTheSessionAndClosesTheSheet`,
  `aRepeatAfterALostAnswerIsHarmless`, `aSessionThatCanNoLongerBeReviewedClosesTheSheet`,
  `anotherFailureKeepsTheSheet`), in `ReviewPromptTests.rateAndWriteAReviewOpenTheSheetForTheirSession` (what
  "Rate" and "Write a review" call), in
  `CoachPageViewModelTests.thePageOffersAReviewWhileASessionWithTheCoachIsStillToBeReviewed` and
  `CoachPageViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor` (when the page offers "Write a
  review", which cards get a menu), and in `CoachReviewsViewModelTests.aRefreshBringsTheCoachsRatingToo`,
  `CoachReviewsViewModelTests.theListStartsOverOnlyWhenSomethingOfCoachesChanged`,
  `CoachReviewsViewModelTests.aFailedRefreshKeepsTheListAndTriesAgainNextTime` and
  `CoachReviewsViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor` (the reviews list's summary, its
  task and its menus). What the tab and the root read of a landing is pinned in
  `lilyTests/Navigation/AppNavigationTests.swift`: `AppNavigationTests.aLandingOverPushedPagesStartsANewStack`
  (the stack's identity moves only when pages were pushed) and
  `AppNavigationTests.aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled` (what `letTabBarMinimize()` lets go).
- The review fixes on the booker's side (2026-12-07, slice Y6a), under the same command. No type of this
  directory is pinned directly; the rules the changed views draw are pinned where they are decided:
  `CoachWizardGuardTests.theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach` (when Find draws the way
  into coaching), `AppNavigationCoachesTests.aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack` and
  `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath` (the Coaching pane's chat as a value on the
  tab's path; `lilyTests/Navigation/AppNavigationCoachesTests.swift`),
  `CoachPageViewModelTests.reviewsThatFailBesideTheCoachAreReported` (when the reviews section offers "Try
  again" and when it shows the cards after all), `CoachGoneTests.aCoachWhoPausedClosesTheScheduleWithItsRequest`
  and `CoachGoneTests.aCoachWhoIsGoneClosesTheScheduleAndIsNotAskedForAgain` (when the schedule page closes
  itself: with no popup of its own for a coach who paused, with one for a coach who is gone),
  `WeekGridLinesTests.theBookingGridMarksTheHoursItsRowsSkip` and
  `WeekGridLinesTests.startsPastTheHorizonAreNotDrawn` (the lines the booking grid draws),
  `SessionsAgendaTests.aBookingStandsInTheSectionOfItsStatus` (what stands under "Called off" and until when),
  `CoachPriceScaleTests.thereIsNoScaleWithoutAPriceInTheCurrency`,
  `CoachPriceScaleTests.aListAtOnePriceRunsFromNothingUpToIt` and
  `CoachPriceScaleTests.aCapInForceIsAlwaysOnTheScale` (when the filter's price row has a slider and what it
  spans) and `CoachFactsTests.aFreeOfferBesidePricedOnesIsNamedBesideThem` (the card's price chip). The stacked
  cell label, the gap mark's drawing and the session card's three action rows are layout alone and have no
  unit test.
- The fixes after the first end-to-end run (2026-12-08, slice Y7), under the same command. No type of this
  directory is pinned directly; the rules the changed views draw are pinned where they are decided. The name:
  `CoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`): `theDraftJudgesTheNameByTheProfilesLimits` (the
  three name issues, their step and the three lines under the field),
  `theFieldStartsFromTheChosenNameAndIsRequired` (what the field starts with, and Next off on the about step
  with the name's message), `aNameThatArrivesLaterFillsAnUntouchedFieldAndIsNoEdit` (the field filled by the
  flow's task, a typed name kept, no discard question for a filled one),
  `aCoachsPageSavesAChangedNameThroughTheProfile` (when the coach profile page's Save is on for a name alone),
  `theFlowLeadsBackToTheNameWhenTheBackendAsksForOne` (the flow popped to the about step with the field empty)
  and `aCoachWithoutANameIsToldByThePopupAndAskedOnTheProfilePage` (an offer's editor refused, the profile page
  opened next asking for the name). The pages a landing must not build: `StackPageRuleTests`
  (`lilyTests/UI/StackPageRuleTests.swift`): `aPageIsBuiltForAnEntryThePathHolds`,
  `aPageThatStoodOnThePathStaysWhileItIsPopped` and
  `aPageAskedForWithAnEmptyPathThatNeverStoodThereIsNotBuilt`; what a request that lands costs on the wire,
  with the stores, the writer and the schedule page's view model wired as the app wires them, is
  `CoachRequestCountTests.aRequestThatGoesThroughCostsItsPostAndNoReadAfterIt`
  (`lilyTests/Coaches/CoachRequestCountTests.swift`), which builds no view: that `CoachDestinations` wraps all
  six destinations (seven since 2026-12-11), and that the root's list task returns off Find, is read in the
  code and was seen in the
  app's log, not pinned. What a session card says: `CoachingAgendaTests.aCardNamesTheOfferItsLengthAndItsPrice`
  (the offer line `SessionFacts` draws first). What a rating line says aloud:
  `RatingStarFillTests.aRatingLineIsReadAloudWithItsNumberOnce`. The review sheet's top fade is a mask and has
  no unit test.
- The screens are walked on a simulator by the UI class `lilyUITests/LilyCoachesTests` (`./scripts/ci.sh ui`;
  shard 5 of `UI_SHARDS` in `scripts/ci.sh`), against the mock world as a guest unless said otherwise:
  `testTheCoachesTabOpensWithCoachesAndTheWayIntoCoaching` (the nearest coach's card names the coach, the sport,
  the review count and the next free start; since 2026-12-08 (slice Y7) the card's label counts the reviews in
  words ("9 reviews", where it read "(9)") and holds the word "Rating" once; the picker opens on Find and
  offers a guest My sessions too, and
  nobody who is no coach Coaching; an unreviewed coach reads "New"; since 2026-12-11 the way into coaching
  stands first, as a card over the search field that says "Coach on iskra" ("Are you a coach?" since
  2026-12-20, when the card was redesigned; the quiet row and the profile's row still read "Coach on iskra"),
  and no row repeats the door under the list while it does; from slice Y4 until then the walk ended on the last row asking a guest to
  sign in and opening no flow, which the next test walks now), since 2026-12-11
  `testNotNowPutsTheCardAwayForTheRowUnderTheList` ("Not now" puts the card away; the quiet row under the last
  coach is the one door from then on, and a guest who takes it is asked to sign in and gets no flow) and
  `testAGuestWhoSignsInAtTheDoorGoesStraightOnIntoTheFlow` (a guest's tap on the card's start raises the
  sign-in sheet and no flow; once the sign-in landed the flow opens by itself on its first page; cancelled
  there, where nothing was typed, it closes without a question on the Coaches root, where the door still
  stands), `testSearchNarrowsTheListAndOffersTheWayBack`,
  `testTheFilterNarrowsTheListAndResetLiftsIt` (the button's value, the submit's count, a sport chip, Reset),
  `testACoachsPageShowsPricesAndReviews` (the stats row, the hidden tab bar, one row per offer, "Paid on the
  spot", the newest review with its tags, "See all" pushing the reviews list),
  `testAGuestsBookASessionAsksToSignIn` (the sign-in sheet opens and no schedule is pushed) and, signed in,
  `testASignedInCallerReachesTheBookingAndTheCoachsChat` ("Book a session" pushes the schedule page, titled
  "Pick a time"; the chat circle opens the conversation and Back returns to the page).
- Booking and My sessions (2026-12-07, slice Y3) are walked by the UI class `lilyUITests/LilyCoachBookingTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh` since 2026-12-09), against the
  mock world, signed in unless
  said otherwise: `testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` (a coach's one offer named over the
  grid, "Continue" and the arrow back off at first, a free start of the coming week chosen and spelled in the
  bar, the request sheet naming the coach and the place, a note typed, since 2026-12-11 (Phase 2) the sheet
  turning into "Request sent" and Done closing it (`passRequestSent(with:)`, below), the request landing on
  the tab's root
  with My sessions selected and the picker in reach, however far Find was scrolled, and, since slice Y5, the
  picker standing where it stood when the tab first opened, under the large title, with the whole tab bar under
  it (the Home tab's button can be hit), the request under "Waiting
  for approval", its card, since 2026-12-08 (slice Y7), saying what was booked (the offer's name in its
  label), "Cancel request" moving it, since slice Y6a, to the ones called off and not to the past ones,
  its date being still ahead), `testATakenStartCannotBeChosen` (a held start
  reads "Taken", a tap on it chooses nothing and leaves "Continue" off, another offer picked from the menu
  stands on the control), `testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` (the three
  sections the mock world fills at first, waiting, upcoming and past; "Cancel session" asking first with "Keep
  session" keeping it; the cancelled session, since slice Y6a, under "Called off" and not among the past
  ones; since slice Y5 "Rate" opening the review sheet and "Not now" closing it; since 2026-12-11 the next
  confirmed session standing first, naming its coach, and its card going once the session is cancelled
  (since 2026-12-12, Phase 3: standing on a card of its own over the agenda's sections, and, once it is
  cancelled, the confirmed session after it, with Marta, taking the card, the mock world holding a second
  confirmed session since then), and a
  card opening the session's own page, which says how the booking stands ("Cancelled"), offers no cancel and
  whose header leads on to the coach's page with the coach on it; until then a card opened its coach's
  page) and
  `testAGuestIsAskedToSignInOnMySessions` (a guest is offered the pane and asked to sign in there; signed in,
  the sessions load in place). Since 2026-12-11 two more, in `lilyUITests/LilyCoachBookingTests+Session.swift`,
  an extension of the class:
  `testAConfirmedSessionsPageShowsThePlaceTheActionsAndWhereItStandsAndIsCancelledThere` (the next session's
  card opens the session's page, titled "Session", which covers the tab bar; the chip reads "Confirmed", the
  header names the coach, the place is on a map, Message, Directions and "Add to calendar" are offered, and
  "Where it stands" lists the request, the confirmation and the reminder; the cancel at the foot asks first,
  "Keep session" keeps it, and "Cancel session" leaves the page reading "Cancelled" with the conversation
  alone, the way there and the reminder gone; Back brings the tab bar back, the session stands under "Called
  off" and no session is the next one; since 2026-12-12, Phase 3, the confirmed session after it, with
  Marta, is the next one, and its card says "New time proposed: ", the line about the time she proposed) and
  `testARequestsPageOffersItsWithdrawalAndACardsMessageOpensTheChat` (a request's card opens its page, which
  reads "Waiting for approval", lists the step that waits for the coach's answer, shows the note and offers
  "Cancel request" at its foot, which this walk does not tap (the question it raises since 2026-12-13 is
  walked by `testARequestsPageAsksBeforeItIsWithdrawn`, the round's entry at the end of this section); back
  on My sessions the circle on the card, labelled "Message", opens the
  conversation with the coach, and Back returns to My sessions).
- Reviews (2026-12-07, slice Y5) are walked by the UI class `lilyUITests/LilyCoachReviewTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh` since 2026-12-09), against
  the mock world, signed in:
  `testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage` (launched with `-mock-review-prompt`: the shell
  raises the sheet with the question naming the coach and no "Post review" before a star is
  chosen; "Not now" closes it; "Rate" in My sessions opens the same sheet, and the session asked about is not
  asked about again by itself; a star grows the sheet to the form; a tag is chosen and a text typed and, since
  slice Y6a, with the keyboard still up "Post review" can be hit and stands above the keyboard (until then the
  test dragged the form to send the keyboard away); "Post review" closes the sheet and the session offers no
  "Rate"; the
  coach's page then shows the review's words and no "Write a review"),
  `testWriteAReviewOpensTheSheetAndAReviewCanBeReported` ("Write a review" on a coach's page opens the sheet
  for the session with that coach; "Not now" closes it and the button stays; a long press on a review's card
  offers Report, which opens the report sheet titled "Report review") and, as the mock coach (`-mock-coach`),
  `testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest` (named
  `testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest` until 2026-12-11, when a notice came to
  open the session's page: a request's inbox card opens the session's own page, titled "Session", with
  Approve and Decline and the request's note, and Back from it leads to the tab's
  root with Coaching selected and the requests in reach; the chat circle on Piotr's request opens the
  conversation, a chat pushed on the Coaches stack's path, which covers the tab bar; the request's card in it
  leads to the same page and, since slice Y6a, the walk asserts what the landing leaves: the conversation is
  gone and, Back on the Coaching pane, the tab bar is back whole, its Home tab can be hit and leads to Home).
- The coach's side (2026-12-07, slice Y4) is walked by the UI class `lilyUITests/LilyCoachingTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh`), against the mock world, signed in:
  `testBecomingACoachLandsOnCoaching` ("Coach on iskra" opens the flow, since 2026-12-11 from the card that
  stands first on Find and on its first page, which asks nothing; Next is off without a sport and without
  an offer; a sport is picked, a headline typed, an offer added on its pushed page and listed, a place typed
  and picked from the suggestions; the hours step offers a first rule; until 2026-12-11 that step's submit
  closed the flow on the
  tab's root with Coaching selected, the quiet "no requests" card and the way to the schedule; since
  2026-12-11 Next leads on to the last look, which draws the coach's card as Find will (the name, the
  headline, the sport, "Next free"), the prices and the hours in words, a chip leads back to the offers as
  they were left and Next leads to the last look again, its submit sends the profile, the flow stands on its
  end, which says it worked, has no Cancel and offers the schedule, and its button closes the flow on the
  tab's root with Coaching selected, nothing to answer and the way to the schedule; since
  2026-12-08 (slice Y7) the about step opens with the cursor in the name field (`coach-name`) for an account
  without a name, Next stays off with a headline alone under "Enter your name" and again under the name every
  account starts with, with the profile's nudge as its line, a name of the caller's own lets the flow on, and
  after the flow Find lists the caller's own card under that name and, since 2026-12-11, offers a coach no
  way into coaching; the walk's steps for the sport, the name, the last look and the end are helpers in
  `lilyUITests/LilyCoachingTests+Becoming.swift`) and, as the mock
  coach (`-mock-coach`), `testARequestIsApprovedAndAnotherDeclined` (the section counts two requests, since
  2026-12-11 as the number beside "To answer" (`coaching-requests-count`), which follows an approval; since
  2026-12-11 (Phase 2) Approve raises the invitation's sheet and "Approve and send" on it approves
  (`approveOnTheInvitation()`, below); an
  approved one leaves the requests and stands with the confirmed sessions; Decline asks first, "Keep request"
  keeps it and "Decline" removes it, after which nothing waits: since 2026-12-11 one quiet line, "Nothing to
  answer", under a heading that counts nothing; since 2026-12-12, Phase 3, the heading and the pane's title
  (`assertCoachPane(.coaching, counts:)`) count three at first, the two requests and the new time Felix
  proposed, then two, then one, the row of that new time (`proposal-answer-`) still stands, and no line says
  that nothing waits), `testAHalfHourIsClosedAndTheDayReset` (the
  Hours chip, the Schedule row until 2026-12-11, opens the page with general availability on top; in the
  coming week a tap closes an open half
  hour, the day's date says "Changed day" and its menu's reset brings the open half hour back), since slice Y6a
  `testAGapOnTheGridDrawsItsHoursToOpen` (in the coming week the first hours the grid leaves out are no rows but
  one mark, found by the prefix `coach-hours-gap-` and its time read from the identifier, since the rows stand
  in the device's zone; its label begins "Show"; a tap draws the hours as rows in the mark's place, and a tap
  on the closed half hour at the mark's first time opens it on its date) and
  `testAnOfferIsAdded` (the Offers chip, a row until 2026-12-11, opens the list of the coach's offers; one
  added in the editor returns to the list and
  is listed). Since 2026-12-11 two more, in `lilyUITests/LilyCoachingTests+Pane.swift`, an extension of the
  class, as the mock coach: `testThePaneReadsTopDownAndARequestOpensItsSession` ("To answer" comes first, with
  the count 2 (3 since 2026-12-12, Phase 3, in the heading and in the pane's title: the two requests and the
  new time Felix proposed); "Today" stands under its heading and, the mock world's one confirmed session
  (two since 2026-12-12) never being
  today's, says "No sessions today" and draws no hour; the week's line is drawn once the bookings answered and
  counts the week's sessions and who is new among them (`MockCoachWeek.line()`, which the test computes on the
  coaches' clock in Berlin); the frames stand in the order To answer, Today, the chips, the week, the
  sessions, each under the one before; the facts of Piotr's request (`coaching-open-`) open the session's
  page, titled "Session" with its status chip, and Back returns to the pane) and
  `testTheToolChipsOpenTheirPages` (Hours, Offers and Profile are three chips in one row, each labelled by its
  word and opening its page, "Schedule", "Offers" and "Coach profile", from which Back returns to the pane).
  `openCoaching()` finds the Coaching segment by how its title begins, since the title carries the number of
  requests that wait ("Coaching · 2"); since 2026-12-12 (Phase 3) it does so through `showCoachPane(.coaching)`
  of `lilyUITests/LilyUITestCase+CoachPanes.swift`, the title carrying the number of things that wait
  ("Coaching · 3" in the mock coach's world), and the helper `coachingSegment(in:)` of
  `LilyUITestCase+CoachDoors.swift` is gone (removed 2026-12-12).
- The regular width (2026-12-08, slice Y6b) is walked on an iPad simulator by three tests of
  `lilyUITests/LilyIPadTests+Coaches.swift`, an extension of `LilyIPadTests` (`./scripts/ci.sh ui-ipad`; the
  class is in no shard), against the mock world:
  `testTheCoachesTabOpensOnAGridAndACoachsPageKeepsAReadableColumn` (as a guest: the root opens on Find; two
  coach cards share a row where the column holds two, a lone card stops at the grid's maximum otherwise; a
  coach's stats row keeps the readable column, centred in the window, with "Book a session" inside the same
  column), `testTheCoachesFilterIsAFormSheetWithItsSubmitUnderTheForm` (as a guest: the filter is a centred
  form sheet; its submit is reached by scrolling the form, stands under the weekday chips, counts the coaches
  and closes the sheet) and `testTheSessionRequestShowsItsApprovalLineOnAFormSheet` (signed in: a free start of
  the coming week is chosen and continued with; the request is a form sheet, not a page, and the line that the
  coach approves each request stands under the button and can be hit).
- No test walks the failed and empty states of Find, the page's retry, a paused coach's bar (the chat as the
  primary), the sliders or the weekday chips of the filter, the paging of the reviews list, the map's hand-over
  to Apple Maps or the forms the rows fall back to at the accessibility type sizes: check them as rendered. The
  slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y2, 2026-12-06): three rounds of
  screenshots on the feature's simulator, at the default and the largest type size and in Russian, the captures
  kept under `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y2/`.
- Of slice Y3 no test walks the schedule's empty and failed states, the week after the last one the horizon
  allows, the line that names the device's zone, a twelve-hour clock, the mark where the rows skip hours, the
  bar's foot under scrolled rows (the foot is gone since 2026-12-13; the fade the rows end in above the bar
  is walked by no test either), the note's limit hint, a refused request's popup over the sheet, the failed
  and empty states of My sessions with "Find a coach", a card of a deleted coach, or any of the forms for the
  accessibility type sizes (the day-by-day grid, the stacked bar, the full-height sheet, the stacked card):
  check them as rendered. The slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y3,
  2026-12-07): rounds of screenshots on the feature's simulator, each judged by a separate agent, the captures
  kept under `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y3/`.
- Of slice Y4 no test walks the flow as a form sheet on a regular width, its discard question, the hint that
  names an earlier step that still blocks, the map pushed from the place step, a rule's editor (the weekday
  chips, the two menus, a start that takes the end along), an offer's delete, the limit lines of the two lists,
  a failed or refused save in an editor, the dashboard's loading and failed states, a confirmed session's
  cancel and its alert, the chat circle of a booker who is gone (disabled until 2026-12-11, not drawn since;
  the circle itself is walked by
  `LilyCoachReviewTests`), a person's header opening their profile (since 2026-12-13 only a pack's card's
  header does, which the pack walks of `lilyUITests/LilyCoachingTests+Packs.swift` read and, on Mia's pack,
  tap: the round's entry at the end of this section), the
  paused line, a booked or
  a requested block on the coach's grid and the tap on a request, a half hour that can no longer change, the
  stretch-limit hint, the schedule's failed state, the coach profile page (its Save, the switch, the map,
  "View my page"; since 2026-12-11, Phase 2, its Save and "View my page" are walked, by
  `LilyCoachingTests.testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`, the switch and the map
  still by none), or any of the forms for the accessibility type sizes (the stacked person header, the
  coach's grid and its week head held at their largest type size while the page around them grows): check them
  as rendered.
  The slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y4, 2026-12-07): rounds of
  screenshots on the reserved simulator, each judged by a separate agent, the screens as built kept under
  `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y4/`; the note also lists
  what was not seen rendered because the mock cannot produce it.
- Of slice Y5 no test walks the filter's submit as the form's last row at the accessibility type sizes (on a
  regular width `LilyIPadTests` walks it since slice Y6b), the review sheet at the accessibility
  type sizes (the whole sheet from the start, the words over the field, the chips' rows), the stars held at
  their largest type size, the sheet dragged between its two detents, the text's limit hint, a refused or
  failed post's popup over the sheet, the sheet closing because the session can no longer be reviewed, a
  review card without a menu (a guest, the caller's own review), Report from the reviews list
  (`CoachReviewsView`), that list starting over after a review posted meanwhile, or the tab bar minimising
  again once the landed root is scrolled: check them as rendered. What the sheet shows and why is described in
  `docs/notes/coaches.md` ("Writing a review", 2026-12-07, slice Y5).
- Of slices Y6a and Y6b, on the booker's side, no UI test walks the way into coaching held back while the
  own-coach read is out or failed, a coach's tap on a card drawn too early, the reviews section's "Try again",
  the schedule page closing for a coach who paused or is gone, the filter's price row without a slider ("No
  coach here lists prices in ..."), the gap mark on the booking grid, a cell's hour over its minutes at the
  larger type sizes, or the session card's action row at the card's whole width and stacked: check them as
  rendered. The mock cannot produce the reviews' failure, a coach who is gone under an open schedule or a list
  without a price in the user's currency (its coaches all list euro prices), so those three were pinned by
  unit tests only and seen rendered by nothing. Slice Y6a's captures are kept under
  `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y6/`.
- Of slices Y6a and Y6b, on the coach's side and in the review sheet, no UI test walks the flow's steps ending
  above the bar with the keyboard up, Cancel at the leading edge with the kind's title off centre from the
  second step, a half-typed offer or rule kept across a width change (pinned in the model alone; it takes an
  iPad window resized under the flow), an existing coach's submit landing on Coaching (the way in is offered
  only to someone the backend called no coach, so the mock cannot produce it), the toolbar submit's look in the
  two editors and on the coach profile page, the coach's grid dim and without buttons while a read is owed, the
  marks before the first row and after the last, a week that holds nothing drawn whole, the review sheet's
  "Not now" leaving the foot while the text is typed and coming back, the fade above the foot, the column
  following the typed line, or "Post review" as the form's last row at the accessibility type sizes: check
  them as rendered. Slice Y6a's captures in the folder above show most of them (`01`, `01b` the review form
  and its keyboard; `05` to `08b` the flow and its editors; `10` to `10d`, `21` and `21b` the coach's grid;
  `11` the profile's Save; `12` to `12c` the pane's chat and the landing over it); those of the flow were
  taken while Cancel stood at the trailing edge, where slice Y6a had it.
- Of slice Y7 no UI test walks the name's line for a name over its limit or the line that says where the name
  shows, a name the profile brought after the about step opened, the coach profile page's name field and a
  name saved from it, a flow the backend sent back to the about step or a coach's page asked for the name
  after a refused edit (the mock cannot produce either from the screen, since the draft judges the default
  name itself: only a name set back elsewhere can; both are pinned by unit tests and were seen rendered by
  nothing), a landing over a pushed coach page building nothing (the walk of a request that lands passes
  either way: the page would have been gone a moment later), Find's list left unread while another pane
  shows, the Coaching pane's rating read aloud, a session card's offer line wrapped or at the accessibility
  type sizes, or the review form fading out under the grabber with the keyboard up: check them as rendered.
  What the slice found, the logs that showed the read a landing cost and the captures are recorded in
  `docs/notes/coaches.md` ("After the first end-to-end run", 2026-12-08, slice Y7), the captures kept under
  `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y7/` and `built/final/`.
- The fades and the first frames (2026-12-10) have no unit test in this directory: what they are keyed on is
  pinned where it is decided (`CoachCacheTests` for the page's `state`, `intro` and `title`,
  `MySessionsViewModelTests` and `CoachingDashboardViewModelTests` for the two panes' `ListState`,
  `CoachListViewModelTests` for Find's state). On screen (`./scripts/ci.sh ui`) the walks pass through every
  faded place and none sees a fade, the mock answering at once:
  `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` ends on a
  coach's page with its numbers drawn (`coach-stats`), opened from a card until 2026-12-11 and since then
  from the header of the session's page the card opens. Check as rendered, against a backend
  slow enough to see them: Find, My sessions, the Coaching pane's requests, the page's review cards and both
  week grids fading in where they were awaited, with nothing drawn meanwhile; what stands under the Coaching
  pane's bookings sliding down for them on the requests' clock (jumping under Reduce Motion; the numbers and
  links under the sessions until 2026-12-11), and its week's line
  absent, its room kept, until the first answer; a coach's page opened from a session of My
  sessions whole on its first frame, and, opened before the fetch-ahead answered, on its header (the initials,
  the name, the sports, the bar's title) with the headline fading into the line kept for it, nothing under the
  header moving, and the sections and the bar fading in, as soon as the fetch-ahead or the page's own read
  answers, whichever is first; the same opening under Reduce Motion, where a paused chip or a two-line
  headline must stand at once instead of growing; the page's "Try again" giving way to the wait while its
  read is out (the failed states are not rendered: the mock cannot produce them);
  the booking page's day head standing greyed through loading, an empty week and a failed read, its days
  turning on with the starts; the coach's own week head keeping its size from week to week, its marks fading
  in with the hours.
- The doors, the flow's new pages, a session's page, the next session's card and the Coaching pane read
  top-down (2026-12-11), under `./scripts/ci.sh unit`. One type of this directory is pinned directly:
  `SessionActionTests.theChipSaysHowTheBookingStands` (renamed 2026-12-13
  `theMarkSaysHowTheBookingStands`, which pins `SessionStanding(booking:now:)`, the words and the signal, the
  rule moved to [`../Models/EGM.md`](../Models/EGM.md); `SessionMark.init(booking:now:)`: the status while the
  booking is ahead, the tick on a confirmed session to its last second, what became of one that is over). The
  rules the other new and changed views draw are pinned where they are decided, all under
  `lilyTests/Coaches/` unless said otherwise. The door: `CoachDoorPlacementTests`
  (`theDoorIsTheCardUntilItIsPutAwayAndTheRowFromThenOn`, `drawingTheDoorReadsNothingFromTheDevice`,
  `theHintIsEachCallersOwn`, `theDoorIsOfferedOnlyOnceTheBackendSaidNoCoach`: what `CoachFindView` is handed
  as `door`, and that Find reads no file as it draws), `CoachDoorTests` (what a tap comes to for a guest, a
  coach and a caller who is none, an ask kept through the sign-in or dropped, an ask made on the profile taken
  once, a flow closed and made anew), `CoachDoorWaitTests` (an answer that finds something else presented, the
  wait's end) and `CoachDoorHintsTests` (what the device keeps of "Not now", and with whom it goes), with
  `AppNavigationCoachesTests.askingForTheCoachFlowLandsOnFindAndIsTakenOnce` and
  `AppNavigationCoachesTests.theAskOpensTheFlowForACallerWhoIsNoCoachAndThePaneForACoach`
  (`lilyTests/Navigation/AppNavigationCoachesTests.swift`). The picker's titles: `CoachesSegmentTitleTests`
  (`aPaneWithNothingWaitingKeepsItsName`, `whatWaitsOnAPaneIsCountedAfterItsName`) and
  `CoachingDashboardPreloadTests` (`theTitleCountsTheRequestsThatStillWait`,
  `aReadForTheTitleFailsQuietlyAndThePaneSaysWhyOnceItIsLookedAt`,
  `aPaneShownMidReadJoinsItAndSendsNoSecondRequest`: what the root's quiet `preload()` costs and tells). The
  flow: `CoachWizardModelTests` (`theFlowWalksSevenStepsFromThePageThatAsksNothing`,
  `theFirstPageAsksNothingAndLeavesNoDraftToDiscard`, `theWalkReachesTheLastLookAndPopsBackToAnyStep`),
  `CoachWizardEndTests` (`theLastLookIsTheCoachTheDraftWouldMake`,
  `submitSavesTheDraftLeadsOnAndStandsOnTheEnd`, `theEndLeavesOnce`, `theEndsScheduleRowOpensTheSchedule`,
  `theEndOffersNotificationsWhileTheyAreNotGranted`, `aFlowWithoutAPermissionToOfferOffersNone`,
  `closingOnTheEndIsNoAbandonment`: what `CoachWizardView` hands the shell as done, and what the end's rows
  and button do) and `CoachDraftPreviewTests` (the coach the last look draws: `theDraftIsDrawnAsASaveWouldStoreIt`,
  `theCoachIsNewWithTheNextFreeStartTheGeneralHoursGive`, `aDraftWithoutASpotMakesNoCoach`), with
  `AppNavigationCoachesTests.theNewCoachsEndLeadsOnToTheScheduleOverTheCoachingPane`. A session's page:
  `SessionPageViewModelTests` (the phases `LoaderScreen` draws, one read per change, the retry,
  `whatThePageOffersIsJudgedAtTheMomentItIsDrawnAt`, `theSideIsWhatTheBookingSays`), `SessionPageWriteTests`
  (the foot's cancel at a tap or after the question, since 2026-12-13 always after the question:
  `aRequestAsksBeforeItIsWithdrawnAndTheAnswerTakesThePage`,
  `thePagesQuestionIsTheCardsAndAQuestionLeftOpenPastTheStartSendsNothing`; the coach's two answers, a
  second tap dropped, Message, the calendar draft), `SessionPageNewsTests` (what a read tells the lists behind
  the page),
  `SessionActionTests` (`theGridOffersTheWayThereAndTheCalendarOnlyWhileTheSessionIsAhead`,
  `theGridStandsItsActionsInRowsAndTheLastMayBeShorter`, `theFootOffersTheCancelOfTheCallersSide`,
  `onlyTheCoachAnswersAndOnlyWhileTheRequestWaits`, `theOtherPersonIsTheOtherSideOfTheBooking`,
  `theZoneIsNamedOnlyWhenTheClocksDiffer`), `SessionTimelineTests` (the steps, each side's words, a step's
  moment), `SessionMessengerTests` (where a conversation is offered, a second tap dropped) and, with the
  stores and the writer wired as the app wires them, `AppDependenciesSessionPageTests`
  (`lilyTests/App/AppDependenciesSessionPageTests.swift`). The pages a landing must not build:
  `StackPageRuleTests` (`lilyTests/UI/StackPageRuleTests.swift`:
  `whileThePathIsALandingsOnlyTheLandedPageIsBuilt`,
  `afterALandingWithAPageTheOldTopPageIsNotBuiltAndTheLandedOneIs`,
  `aLandingWithAPageOverTheBareRootBuildsThatPage`, `aPushAfterTheLandingBuildsAsBefore`,
  `aLandingOnTheBareRootBuildsNoPage`, `theLandedPageIsForgottenOnceThePathIsEmptied`),
  `AppNavigationCoachesTests.aLandingWithAPageShowsThePaneFromItsRootWithThatPageAloneOverIt` and
  `BookingNoticeOpenerTests.theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage`
  (`lilyTests/Coaches/BookingNoticeTests.swift`); that `CoachDestinations` wraps all seven destinations
  (eight since 2026-12-12, Phase 3) and
  hands each its own value is read in the code, not pinned. My sessions:
  `SessionsAgendaTests.theNextSessionIsTheEarliestConfirmedOneThatHasNotEnded` and `MySessionsViewModelTests`
  (`aCardOpensTheSessionsPageOnTheTabsPath`, `messageOpensTheConversationWithTheCoachOnTheTabsPath`,
  `aDeletedCoachAFailedStartAndAListThatLeadsNowhereOpenNothing`,
  `aConversationThatAnswersAfterTheCallerLeftOpensNothing`: when a card carries the circle and where it
  leads). The Coaching pane: `CoachingAgendaTests`
  (`todayHoldsTheDaysConfirmedSessionsInOrderAndMarksTheOnesThatAreOver`,
  `aSessionIsOverFromItsEndAndARequestGoneFromItsStart`, `atMidnightTodayIsAnotherDay`,
  `theDayAndTheWeekGoByOneCalendar`: what today's line and the two sections under it hold at a moment),
  `CoachingWeekLineTests` (`theLineCountsTheWeeksSessionsAndThePeopleNewToTheCoach`,
  `aPartWithNothingToSayIsLeftOut`: the week card's line, drawn and read aloud), `CoachingDashboardClockTests`
  (`aRequestWhoseStartPassedLeavesTheRequests`, `todaysLineFollowsTheMomentWithoutARead`,
  `thePaneGoesByTheCoachsClockWhereverTheDeviceIs`, `theClockIsTheOwnCoachsThenTheBookingsThenTheDevices`,
  `theWeekBeginsOnTheDevicesFirstWeekday`: what the minute's redraw changes with nothing read, and when the
  zone note is due) and `CoachingDashboardViewModelTests.theChatCircleOpensTheConversationWithWhoeverBooked`.
  The same card on Home: `HomeNextSessionViewModelTests`. The cards' and the pages' layouts (the card over
  the field, the accent hairline, the chips' row, today's rule, the grid of actions, the timeline's marks)
  have no unit test.
- On screen (2026-12-11, `./scripts/ci.sh ui`) the new surfaces are walked by the tests named with their
  classes above (`LilyCoachesTests`, `LilyCoachBookingTests` with `+Session`, `LilyCoachingTests` with
  `+Becoming` and `+Pane`, `LilyCoachReviewTests`; shard 5) and by two tests of other classes: the profile's
  row into coaching, `LilyProfileTests.testTheCoachingRowOnProfileStartsTheCoachFlow`
  (`lilyUITests/LilyProfileTests+Coaching.swift`, shard 5: the row reads "Coach on iskra", lowers the sheet,
  shows the Coaches tab and starts the flow on its first page; cancelled there the flow closes without a
  question on Find, where the door's card stands), and Home's card of the next session,
  `LilySmokeTests.testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage`
  (`lilyUITests/LilySmokeTests+NextSession.swift`, shard 4: the card stands under the create button on every
  segment and names the coach; its body opens the session's page on the Coaches tab, and Back from there
  leads to My sessions). The door's identifiers and the flow's first-page helpers the walks share are in
  `lilyUITests/LilyUITestCase+CoachDoors.swift`.
- Of 2026-12-11 no UI test walks the door hidden while the own-coach read is out or failed, the card kept away
  on a later launch (the hint read back from the device), an ask dropped because the caller moved on or
  something else was presented, the card's two buttons one under the other, the first page's four statements
  read aloud, the last look without a spot or without hours, the chips back to the profile and the hours, the
  end's notifications row (the prompt, the system settings, the row going once granted), "Block single days"
  opening the schedule over the pane, the end swiped away, the flow as a form sheet on a regular width, a
  session's page for a booking that is gone or whose read failed with nothing to draw, the page on the
  coach's side opened from a confirmed session's card or from today's line, Approve and Decline tapped on the
  page (the walks only find them; since 2026-12-11, Phase 2, Approve is tapped there by
  `LilyCoachingTests.testARequestIsApprovedWithoutAMessageFromItsPage`, Decline still by none), a decline's
  question on the page, the page's actions and its foot leaving
  as the start passes (the minute's redraw), the zone's line on the page and the zone note on the pane (a
  device on another clock than the coach's), "Add to calendar" raising the system's editor, Directions and
  the map leaving for Apple Maps, "Rate your session" on a finished session's page, a deleted counterpart's
  header without a link and a page with no action at all, the next session's card without Message or with its
  buttons under each other, a row of today's line and one that is over and dimmed (the mock world's one
  confirmed session is never today's), a confirmed session's chat circle (walked since 2026-12-11, Phase 2,
  by `LilyCoachingTests.testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession`), a card without
  a circle (a build
  without chat, an account that is gone), the week card's rating and its paused line, the pane's read on a
  return to the app, the count in the pane's title while another pane shows after a quiet read failed, or any
  of the forms for the accessibility type sizes (the stacked header, one action to a row, the stacked
  next-session card): check them as rendered.
- "Request sent" with "Say hello", the invitation's sheet, the meeting point, the share of a coach's page and
  the pages' chats on the tab's path (2026-12-11, Phase 2), under `./scripts/ci.sh unit`. No type of this
  directory is
  pinned directly; the rules the new and changed views draw are pinned where they are decided, under
  `lilyTests/Coaches/` unless said otherwise. The request's sheet: `CoachScheduleRequestTests`
  (`aRequestThatLandsSaysSoOnItsSheetAndDoneLeadsOnOnce`, `aSwipeDownOnRequestSentLeadsOnToo`,
  `doneWaitsForAFirstMessageThatIsOnItsWay`, `aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet`,
  `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`: when `CoachRequestSheet` holds `sent`, what Done
  and a swipe come to and that they lead on once, and what the sheet's lock reads; since 2026-12-14 `aSwipeDownOnRequestSentLeadsOnToo` and `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` live in `CoachScheduleLandingTests`;
  superseded 2026-12-16, the improvements round: the first of these names is now
  `aRequestThatLandsSaysSoOnItsSheet`, `aSwipeDownOnRequestSentLeadsOnToo` is gone, and what Done and a swipe come
  to is pinned on the host, `RequestSheetHostTests`). "Say hello":
  `RequestSentModelTests` (`aReadyLineGoesToTheCoachOnceAndThenStandsAsSent`,
  `theFieldsTextGoesAsOneMessageAndTheFieldClears`, `aMessageThatDidNotGoKeepsItsWordsAndGoesAgainUnderItsId`,
  `aSendWhileOneIsOutIsDropped`, `wordsTypedWhileAMessageWasOnItsWayStay`,
  `aMessageRefusedAsOneTooManyPausesSayHelloForAsLongAsTheBackendAsked`,
  `aRefusalThatNamesNoWaitPausesForTheChatsOwnAndAnyOtherFailurePausesNothing`,
  `whereTheCoachCannotBeWrittenToNothingIsOffered`, `blankWordsAndTooManyAreNotSent`,
  `theCoachIsCalledByTheFirstWordOfTheirName`, `theReadyLinesAreThreeAndNamedForIdentifiersAndLogs`: what a
  chip, the field and the send control read, when they are off, the pause and its seconds, when the section
  draws at all, the name in the placeholder and the three identifiers) and, with the schedule page's view
  model wired as the app wires it, `AppDependenciesRequestSentTests`
  (`lilyTests/App/AppDependenciesRequestSentTests.swift`: `theSchedulePageIsGivenTheWayToWriteToItsCoach`,
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach`); the card's mark is
  `SessionActionTests.theChipSaysHowTheBookingStands` (`theMarkSaysHowTheBookingStands` since 2026-12-13),
  named above. The invitation:
  `ApproveInviteViewModelTests` (`theFieldOpensOnTheGeneratedLineAndTheStoredUsualText`,
  `withoutAUsualTextTheFieldHoldsTheGeneratedLineAndTheSwitchWaitsForMore`,
  `theSessionIsWordedOnTheCoachsClock`, `approveAndSendApprovesWithTheFieldsTextTrimmed`,
  `approveWithoutAMessageSendsNone`, `aBlankOrOverlongTextIsNotSent`,
  `theUsualTextIsSavedAfterTheApprovalLanded`, `theUsualTextIsSavedWithAnApprovalWithoutAMessageToo`,
  `aStoredUsualTextTheCoachDeletedIsRemovedOnlyWithTheSwitchOn`, `theSwitchGoesOffWhenWhatItWouldDoChanges`,
  `nothingIsSavedWhenTheApprovalDidNotLand`, `nothingIsSavedWithTheSwitchOffOrWithNothingNewToKeep`,
  `aFailedSaveOfTheUsualTextLeavesTheApprovalAlone`, `aSecondTapWhileTheApprovalIsOutIsDropped`,
  `theSheetStaysBusyUntilTheUsualTextIsSaved`: what the summary, the field, the switch and the two buttons
  read and call, and how long the sheet is locked), `ApproveInvitationTests` (what the field opens on, when
  "Approve and send" is on, the limit's hint, when the switch is offered and which of its two titles it
  carries) and, for when each presenter's sheet is up and when it closes, `CoachingDashboardInviteTests` and
  `SessionPageInviteTests` (in each: `approveRaisesTheInvitationAndSendsNothingYet`,
  `theSheetsApprovalCarriesTheMessageAndClosesTheSheet`, `theSheetsApprovalWithoutAMessageSendsNone`,
  `whereNoConversationIsOfferedApproveApprovesAtOnce`, `aRefusedMessageKeepsTheSheetForAnotherTry`,
  `aRequestThatMovedUnderTheSheetClosesIt`, `aStartThatPassedUnderTheSheetSendsNothingAndClosesIt`,
  `aSecondTapWhileTheApprovalIsOutIsDropped`). The meeting point: `CoachMeetingPointTests`
  (`theMeetingPointIsHeldToItsLimit`, the limit behind the field's line;
  `aBookingTakesItsCoachsMeetingPointAtTheRequest`, whose meeting point a session's page shows;
  `theMeetingPointGoesFromTheCoachIntoTheDraftAndOutWithTheSave`) and `CoachMeetingPointEditingTests`
  (`aCoachsMeetingPointIsSavedWithTheProfile`, `aMeetingPointTooLongIsNotSentAndAnEmptiedOneClearsIt`: the
  coach profile page's Save; `theFlowsPlacePageHoldsNextWhileTheMeetingPointIsTooLong`: the place step's
  Next, and the coach the last look draws carrying it; `theEndSharesTheStoredCoachsLink`: when the end's
  share row draws). Sharing: `CoachShareViewModelTests` (`theSheetIsOfTheCoachAndTheirLink`,
  `theCodeIsDrawnOnTheDeviceFromTheLink`, `withoutACodeTheSheetStillSharesTheLink`,
  `aCoachWithoutALinkHasNoSheet`, `copyPutsTheLinkOnThePasteboardAndConfirmsInPlace`,
  `theRootMakesTheSheetForTheCallersOwnCoach`: what `CoachShareSheet` draws, when there is no sheet to
  raise, Copy's moment, and that the root's dependencies and what it hands down for the chip make the same
  model), `CoachShareLinkTests` (`theLinkOfACoachIsTheHostsCoachPathAndTheirId`,
  `anIdNoLinkCanCarryHasNoLink`: when the chip and the bar's share have a link) and `MomentaryFlagTests`
  (`lilyTests/Concurrency/MomentaryFlagTests.swift`) for how long "Copied" stands. The pages' chats on the
  path: `CoachPageViewModelTests.theChatCircleOpensTheConversationWithTheCoach` and
  `SessionPageWriteTests.messageOpensTheConversationWithTheOtherSide` (the view model hands the conversation
  on, which is why neither view holds an item to push),
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`
  (`lilyTests/App/AppDependenciesSessionPageTests.swift`: wired as the app wires it, the conversation is an
  entry of the tab's path), and in `lilyTests/Navigation/AppNavigationCoachesTests.swift`
  `AppNavigationCoachesTests.aLandingOnThePageThatStandsShowsItAndPushesNothing` and
  `AppNavigationCoachesTests.aLandingOnAPageCoveredByWhatItPushedLandsAnew` (a landing on a page that stands
  alone shows it; one on a page its chat covers lands anew, the conversation gone), with
  `CoachLinkRouterTests.theSameLinkAgainPushesNothingAndAnotherCoachsTakesItsPlace` (a link to the coach
  whose page stands pushes nothing). That a coach's page wired by the app pushes its chat on the path is
  read in `makeCoachPageViewModel`, not pinned. The fade from the form to "Request sent", the chips
  dimmed, the caption's count-down loop, the switch making room, the code's tile and `CoachSharingProvider`
  keeping one `CoachSharing` are layout or SwiftUI state alone and have no unit test.
- On screen (2026-12-11, Phase 2; `./scripts/ci.sh ui`, shard 5 of `UI_SHARDS`), against the mock world, in
  extensions of the three classes named above. `lilyUITests/LilyCoachBookingTests+RequestSent.swift`, signed
  in: `testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach` (the request goes through
  and its sheet says so; the three ready lines are offered, the first is tapped and stands as selected while
  another, still to send, does not; the field reads "Write to Lena…", the send control is off with nothing
  typed and on
  with words, and once they went the field clears and the control is off again; Done lands on the tab's
  root with My sessions selected and the request waiting, and the circle on its card opens the conversation
  with the coach, where the ready line and the typed words both stand) and
  `testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords` (launched with `-hold-popups`: words the
  mock chat fails are sent; the popup "You're offline" can be hit above the sheet, the words stay in the
  field, the send control and the ready lines are enabled again, and Done
  still leads on to the request that waits). What every walk that books passes is
  `passRequestSent(with:sayingHello:)` in `lilyUITests/LilyUITestCase+RequestSent.swift` (with
  `RequestSentIDs`): the title "Request sent", the line that the coach approves each request, the form's
  submit gone, the card (`request-sent-summary`) naming the coach, the status (`request-sent-status`)
  reading "Waiting for approval", and Done (`request-sent-done`, labelled "Done") closing the sheet;
  `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` passes it too.
  `lilyUITests/LilyCoachBookingTests+MeetingPoint.swift`:
  `testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage` (the next session's page names the
  meeting point, `session-page-meeting-point`, in the words of Aylin, that session's coach in the mock
  world, lower than the map's top; the header leads to her page, which names the same one under the place,
  `coach-page-meeting-point`).
  `lilyUITests/LilyCoachBookingTests+ChatCards.swift`:
  `testAConfirmedSessionsCardInTheConversationOpensTheSession` (the card is
  [Chat Views](../../Chat/Views/EGM.md)'; of this directory: a tap on it opens the session's page,
  "Confirmed", naming the coach, with the conversation left behind; Message on that page opens the
  conversation over it; the card there leaves the conversation and shows the session's page again, the
  landing on a page its own chat covers; Back leads to the root on My sessions).
  `lilyUITests/LilyCoachingTests+ApproveInvite.swift`, as the mock coach (`-mock-coach`):
  `testTheCoachApprovesWithThePrefilledInvitation` (Approve on a request's card opens the sheet titled
  "Approve and invite"; its summary names the person; the field opens on "Hi Piotr, see you on ...", names
  the place and ends on the coach's stored usual text; no switch is drawn and "Approve and send" is enabled;
  sent as it stands, the sheet closes, the request leaves "To answer", the count follows and the session
  stands with the confirmed ones), `testARequestIsApprovedWithoutAMessageFromItsPage` (Approve on the
  request's own page opens the same sheet; "Approve without a message" closes it, the page offers no answer
  and reads "Confirmed", and behind it the request has left "To answer") and
  `testATextOfTheCoachsOwnIsKeptForTheNextInvitation` (no switch at first; words typed at the field's end
  bring it; turned on and approved, the next person's invitation greets them and goes on with the text that
  was kept, with no switch). What every walk that taps Approve passes is
  `approveOnTheInvitation(sendingTheMessage:)` in `lilyUITests/LilyUITestCase+ApproveInvite.swift` (with
  `ApproveInviteIDs` and `invitationField`); `LilyCoachingTests.testARequestIsApprovedAndAnotherDeclined`
  passes it too. `lilyUITests/LilyCoachingTests+Share.swift`:
  `testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode` (as the mock coach: the Profile chip
  opens the coach profile, whose meeting point field holds the stored one over the line that says where it
  shows; Save is off until the field changes; saved, "View my page" opens the coach's own page with the new
  meeting point under the place; the page's share, `coach-page-share`, raises the sheet with the QR code as
  an image, `coach-share-code`, the link in full beginning `https://api.iskra.red/coach/`, the system's
  share and Copy, which reads "Copied" in place; Done closes the sheet over the page) and
  `testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage` (signed in: the flow's place page has the
  field and Next is on with it empty; a meeting point typed there stands on the last look under the place;
  the end offers `coach-done-share`, labelled with "Share your coach page", above "Block single days").
  `lilyUITests/LilyCoachingTests+ChatCards.swift`:
  `testTheCoachsConfirmedSessionCardInTheConversationOpensTheSession` (as the mock coach: the chat circle
  of a confirmed session's card on the pane opens the conversation; its card opens the session's page on
  the coach's side, "Confirmed", and Back leads to the Coaching pane).
  `lilyUITests/LilyCoachesTests+Link.swift` (with `CoachContactIDs`):
  `testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind` (launched with `-start-as-guest` and
  `-open-url` with a coach's link: that coach's page opens, with the meeting point under the place and the
  page's share in its bar; Back leads to Find). The chat card's helpers the two card walks share are in
  `lilyUITests/LilyUITestCase+BookingCards.swift`.
- Of Phase 2 (2026-12-11) no UI test walks the swipe down on "Request sent" or the swipe and Done held while
  a message is on its way (pinned in the view model alone), a ready line or the send control dimmed while a
  message is on its way (the mock answers at once), the pause after a message refused as one too many and
  its caption counting down (the mock chat cannot produce it), the hint for a typed line over the chat's
  limit, "Request sent" without "Say hello" (a build without chat, a coach whose account is gone), the page
  on a regular width, or its forms for the accessibility type sizes (the words over the field, the initials
  over the lines); on the invitation's sheet, Cancel and the swipe, and
  both held while the approval is out, "Approve and send" off for an emptied or overlong field with its
  hint, the switch reading "Remove my usual text", a refused message's popup over the sheet, the sheet
  closing under a request that moved or whose start passed, a failed save of the usual text, or Approve
  approving at once for someone who cannot be written to; the meeting point's line for a text over its
  limit, on either page, or a coach's page, a last look and a session's page without a meeting point; the
  Coaching pane's share chip and the sheet it raises, the system's share itself from any of its places (the
  walks only find the buttons), a share sheet without a code, or the share on another coach's page tapped;
  a second link to a coach whose page stands under its chat: check them as rendered.
- A session's new time, what the lists say of one, the panes' counts, the coach's notes and "Recent
  sessions" (2026-12-12, Phase 3), under `./scripts/ci.sh unit`. No type of this directory is pinned
  directly; the rules the new and changed views draw are pinned where they are decided, under
  `lilyTests/Coaches/` unless said otherwise. The page of free starts: `NewTimeViewModelTests`
  (`thePageOpensOnTheSessionsWeekAndReadsTheStartsTheBookingCouldMoveTo`,
  `theStartTheSessionHasIsNeverAChoiceWhateverTheReadSays`, `theWeeksStopAtThisWeekAndAtTheHorizon`,
  `onlyAFreeStartOfTheWeekOnScreenCanBeChosen` (since 2026-12-13
  `onlyAFreeStartCanBeChosenAndItStaysWhileItsWeekIsOffScreen`),
  `aChosenStartIsProposedAndThePageIsLeftWithTheBooking`,
  `theCoachProposesForASessionTheyCoach`, `nothingIsProposedWithoutAChoice`,
  `aSecondTapWhileTheProposalIsOutIsDropped`, `aChangeAnywhereReadsTheWeekAgainAndKeepsItsGridMeanwhile`,
  `aFailedReadOffersARetryAndAWeekWithoutAStartSaysSo`, `theClockIsNamedOnlyWhereTheDevicesIsNotTheCoachs`:
  which state `CoachStartsPicker` draws under the week's header on `NewTimeView`, which cell is a choice,
  the arrows' limits, the zone's line, what the bar's button sends and that its second tap is dropped) and
  `NewTimeRefusalTests` (`aStartTakenMeanwhileIsReportedAndTheStartsAreReadAgain`,
  `aProposalThatMeetsAnotherOneIsReportedAndThePageIsLeft`, `aBookingThatIsCalledOffOrHasBegunLeavesThePage`,
  `aBookingThatIsGoneLeavesThePageWithNothing`, `startsThatFindTheBookingGoneLeaveThePage`,
  `aRefusalWhoseBookingCannotBeReadKeepsThePage`: when the page stays and when it is left). Wired as the app
  wires it: `AppDependenciesNewTimeTests` (`lilyTests/App/AppDependenciesNewTimeTests.swift`:
  `aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt`,
  `aProposalThatLandsAfterItsPageWasLeftPopsNothing`,
  `theCoachsProposedTimeIsAcceptedOnTheSessionsPageAndTheSessionMoves`,
  `theCoachsProposedTimeIsDeclinedAfterTheQuestion`,
  `theCoachProposesFromASessionsPageAndAnswersAClientsProposal`, `aPageIsPoppedOnlyWhileItStandsOnTop`: that
  the page is an entry of the Coaches path over the session's page, and how it leaves) and
  `AppDependenciesNewTimeMoveTests` (`lilyTests/App/AppDependenciesNewTimeMoveTests.swift`:
  `aSessionIsMovedByHalfAnHourOverItsOwnTime`, `aPausedCoachWhoseOfferIsGoneStillMovesASessionTheyHave`,
  `aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard`). What the picker draws on the
  booking page is still pinned by `CoachScheduleViewModelTests` and `CoachScheduleRequestTests`, named
  above; that both view models stand behind one `CoachStartsPicking` is the compiler's to hold, and the
  protocol's `isSelected(_:)` is exercised through each view model's suite, with none of its own. The card
  of a proposed time and its page:
  `SessionPageProposalTests` (`newTimeLeadsOnToThePageOfFreeStarts`, `aSideThatMayNotProposeIsLedNowhere`,
  `theCardSaysWhoProposesAndWhatTheReaderDoesAboutIt`, `theCardNamesBothDaysByTheirDate`,
  `theCardStandsOnlyWhileTheProposalDoes`, `aDeletedAccountIsNamedByItsPlaceholder`,
  `anAcceptedTimeMovesTheSessionOnItsPage`, `acceptingATimeProposedForARequestConfirmsItOnThePage`,
  `aDeclineAsksFirstAndTheSessionKeepsItsTime`, `theProposerWithdrawsAfterBeingAsked`,
  `eachSideDoesOnlyItsPart`, `anAnswerGivenPastTheStartSendsNothing`: what `SessionProposalCard` says, which
  of its buttons it draws, when it stands, when the page's Message steps back for it, and what "New time",
  Accept, Decline and Withdraw come to),
  `SessionPageProposalOutcomeTests` (`aRefusedAcceptIsReportedAndThePageShowsTheBookingAsItStands`,
  `anAcceptNamesTheProposalOnTheCardAndNeverTakesANewerOne`,
  `aRefusedDeclineIsReportedAndThePageShowsTheBookingAsItStands`,
  `aWithdrawalThatFindsTheTimeAcceptedShowsTheSessionWhereItMovedAndSaysSo`, `aDeclineThatFailsKeepsTheCard`,
  `anAcceptWhoseAnswerWasLostStillMovesThePage`,
  `aDeclineAndAWithdrawalWhoseAnswersWereLostAreReadOffTheBooking`,
  `aSecondTapWhileAnAnswerIsOutIsDropped`, `nothingIsAskedOrOpenedWhileAWriteIsOut`: among them when the
  page draws the line under `sessionProposalTakenFirst`), `SessionPageHandOverTests`
  (`aProposalHandedBackStandsBeforeAnyReadAndThroughAFailedOne`, `aReadOlderThanTheHandOverIsDropped`,
  `aBookingHandedBackAfterARefusalShowsHowItStands`, `aBookingHandedBackAsGoneSaysSo`,
  `theWayBackOutlivesItsPageQuietly`: what the session's page shows when the page of free starts leaves) and
  `SessionActionTests.aNewTimeIsOfferedToWhoeverMayProposeOne` (when the grid holds "New time"). The lists:
  `ListedProposalTests` (`theSideThatDidNotProposeReadsWhichTimeIsProposed`,
  `theSideThatProposedReadsThatItWaitsForTheOther`, `theDaysAreNamedByTheirDate`,
  `theRowsLastLineNamesTheSessionsOwnTimeAndItsOffer`, `nothingIsSaidOnceNoProposalStands`,
  `aSideThisBuildCannotNameAndAnAccountThatIsGoneAreWordedPlainly`: what `SessionProposalLine` and
  `ProposalToAnswerRow` say, and when they draw nothing),
  `SessionsAgendaTests.aNewTimeTheCoachProposedIsTheCallersToAnswerAndStaysWhereItStood` and
  `SessionsAgendaTests.theCallersOwnProposalALapsedOneAndOneByAnUnknownSideAreNotToAnswer` (which bookings
  `SessionsToAnswerSection` is handed), `CoachingAgendaProposalTests`
  (`theNewTimesClientsProposedAreToAnswerBesideTheRequests`,
  `aProposalOfTheCoachsOwnALapsedOneAndARequestsAreNoProposalsToAnswer`,
  `aRowOfTodaySaysTheNewTimeThatStandsAndMarksTheNotesOfOneThatIsOver`: the rows under the Coaching pane's
  requests, the heading's count, and what a row of "Today" says), `CoachingAgendaRecentTests`
  (`theConfirmedSessionsThatAreOverStandLatestFirst`, `aSessionJoinsTheListTheMomentItEnds`,
  `aRowNamesTheSessionAndSaysWhatThereIsOfItsNotes`: the rows of "Recent sessions" and what each says of its
  notes) and, for the fold, `ListFoldTests` (`lilyTests/UI/ListFoldTests.swift`:
  `aSectionOpensOnItsFirstBatchAndGrowsABatchAtATime`, `showLessFoldsBackToTheFirstBatch`,
  `aListNoLongerThanABatchOffersNothing`). The panes' titles: `CoachPaneCountsTests`
  (`withNothingToAnswerEveryPaneKeepsItsName`, `eachPaneCountsWhatWaitsForTheCallerOnIt`,
  `aCountIsReadOffTheListsThatAreHeldAndAsksTheBackendNothing`, `aTitleCountsAtTheMinuteThePaneIsDrawnAt`,
  `aListThatFailedAndAGuestsCountNothing`) with
  `CoachingDashboardPreloadTests.theTitleCountsTheNewTimesClientsProposedBesideTheRequests`. The coach's
  grid: `WeekGridProposalTests` (`aProposedTimeHoldsItsHalfHoursBesideTheSessionsOwn`,
  `aRequestHoldsItsOwnTimeAndTheOneProposedForIt`,
  `aSessionKeepsItsOwnHalfHoursWhereTheProposedTimeOverlapsThem`,
  `aProposalThatPassedHoldsNothingAndOneFromAnotherWeekStandsAlone`,
  `theMockCoachsScheduleHoldsTheEveningFelixProposed`: which cells `CoachingScheduleView` is handed as
  `.proposed`) and `CoachingScheduleProposalTests.aHalfHourAProposedTimeHoldsIsNoToggleAndLeadsToItsBooking`
  (what a tap on one comes to). The notes: `SessionNotesContentTests`
  (`theCoachOfAFinishedSessionIsInvitedToWriteAndThePersonWhoBookedSeesNothing`,
  `nothingIsOfferedBeforeTheSessionEnded`, `onlyAConfirmedSessionTakesNotes`,
  `bothSidesReadTheNotesAndOnlyTheCoachEditsThem`,
  `notesTheBookingCarriesAreShownWhateverTheDevicesClockSays`,
  `withTheBookersAccountGoneTheNotesAreOnlyReadAndNoneAreInvited`: which of its three forms
  `SessionNotesSection` draws; `theSavesAnswerStandsInUntilThePageHasCaughtUp`,
  `aPageThatShowsTheSameNotesIsDrawnFromItsOwnCopy`, `aRemovalIsDrawnAtOnceAndNoOlderCopyPutsTheNotesBack`,
  `notesWrittenAfterARemovalAreNotHiddenByIt`, `aSaveThenARemovalOutlastTheReadsThatTrailThem`,
  `notesWrittenAgainAfterARemovalOutlastTheOlderCopies`,
  `aSaveIsCaughtUpWithOnceThePageCarriesItsNotesOrLaterOnes`, `theAnswerOfAnotherBookingsWriteIsNotDrawn`,
  `notesChangeWhenTheyAreWrittenAndAgainAtAnEdit`: which copy of the booking the section draws after a
  write, and when it lets the write's answer go), `SessionNotesViewModelTests`
  (`aFirstWriteOpensEmptyAndWaitsForWhatWasWorkedOn`, `anEditOpensOnTheStoredNotesAndSaveWaitsForAChange`,
  `saveWritesTheNotesHandsThemToTheSectionAndCloses`, `aRefusedTextKeepsTheSheetAndTheWords`,
  `aSaveThatDidNotLandKeepsTheSheet`, `aSaveWhoseAnswerWasLostStillClosesTheSheetOnTheStoredNotes`,
  `aDraftOverItsLimitsIsNotSent`, `aSecondTapWhileTheSaveIsOutIsDropped`,
  `anEditKeepsWhatWasNotTouchedAndWhenTheNotesWereWritten`, `theSheetLogsIdsAndNeverTheNotes`: what
  `SessionNotesSheet` opens on, when Save is on, when the sheet closes and what locks it),
  `SessionNotesRemovalTests` (`nothingIsRemovedWhereNothingIsWritten`,
  `theRemovalOfNotesThatExistAsksFirst`, `theCoachsWordRemovesTheNotesHandsTheAnswerOnAndCloses`,
  `aRemovalThatDidNotLandIsReportedAndChangesNothing`, `aRemovalWhoseAnswerWasLostStillClosesTheSheet`,
  `whileTheRemovalIsOutNothingElseIsSent`, `whileTheSaveIsOutNoRemovalIsAskedOrSent`: when "Remove notes" is
  drawn, what raises the alert and what its destructive button comes to), `SessionNotesDraftTests`
  (`anEmptyDraftMissesItsSummaryAndABlankOneToo`, `theLimitsAreCountedInCodePointsOfTheTrimmedText`,
  `whatIsSentIsTrimmedAndABlankHomeworkIsNone`, `anEditStartsFromTheStoredNotes`: which field shows the
  limit's hint) and, with the sheet's view model built as the app builds it, `SessionNotesCompositionTests`
  (`theCoachWritesTheNotesOfAFinishedSessionAndItsPageReadsThem`,
  `theCoachRemovesTheNotesAndTheInvitationStandsAgain`,
  `notesWrittenAgainAfterARemovalAreDrawnOverThePagesOlderCopies`,
  `thePersonWhoBookedReadsTheSeededNotesAndIsOfferedNoWayToWrite`,
  `aSaveTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheSheet`,
  `aRemovalTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheNotes`). What these views add of their own has
  no unit test, being layout or SwiftUI state alone: `InitialsBeside`'s two forms, the picker's layout at
  the accessibility type sizes, the dashed cell, the bar's three new parameters, the section's `written`
  and `editing` and the `.onChange` that clears `written`, the recent section's fold as `@State`, the
  `TimelineView` around the root's picker, and the order of the session page's column.
- On screen (2026-12-12, Phase 3; `./scripts/ci.sh ui`, shard 5 of `UI_SHARDS`), against the mock world, in
  extensions of `LilyCoachBookingTests` and `LilyCoachingTests`. How every class finds a pane of the root
  since then is `lilyUITests/LilyUITestCase+CoachPanes.swift`: `CoachPane`, `coachPanes` (the picker),
  `coachPane(_:)` (the segment whose label is the pane's name, or begins with the name and the caption's
  dot), `showCoachPane(_:)`, `assertCoachPaneIsShown(_:_:)` and `assertCoachPane(_:counts:_:)`, which waits
  for the exact title ("My sessions · 1", or the name alone for none). A title carries a number that arrives
  with the lists and goes with each answer, so no walk looks a pane up by one label; `openMySessions()` and
  `openCoaching()` go through the helper. The questions before a decline, a withdrawal and a removal are
  answered through `confirm(_:)` of `lilyUITests/LilyUITestCase+Elements.swift`, which waits for the centred
  alert and taps its button by title, so each of those walks also pins that the question is an alert.
  `lilyUITests/LilyCoachBookingTests+ToAnswer.swift` (with `SessionProposalIDs`), signed in:
  `testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession` ("To answer", `sessions-to-answer`, stands
  under its heading with the count 1, `sessions-to-answer-count`, the pane's title reads "My sessions · 1",
  and the section stands over the next session's card; the row, `proposal-answer-<id>`, says "Marta Kowalska
  proposes a new time", "Instead of " and the offer, stands inside the section and is its one button; the
  session still has its card under Upcoming, whose label carries "New time proposed: " and the time the row
  names; a finished session Marta wrote notes on carries the mark, `session-card-notes-<id>`, inside its own
  card; the row opens the session's page, which names Marta, and Back returns to the pane with the row
  still there and still counted).
  `lilyUITests/LilyCoachBookingTests+NewTime.swift` (with `NewTimeIDs` and `MockNextSession`), signed in:
  `testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt` (the session Marta would move is
  opened from whichever of its cards comes first; the card, `session-proposal`, stands on its page with
  Accept; its title reads "Marta proposes a new time", the line under the proposed time begins "Instead of "
  and names another time, and neither says "Today" or "Tomorrow"; neither "New time" nor Withdraw stands
  beside it; Accept asks nothing: the card goes, the page shows the proposed hours, the chip reads
  "Confirmed" and "New time" is offered again),
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime` (Decline asks first; "Not now"
  keeps the card; "Decline" removes it, the proposed hours are not on the page, the chip reads "Confirmed"
  and "New time" is offered) and `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` (the next session's
  card, with Aylin, opens its page; "New time", `session-action-new-time`, opens the page titled "New time";
  the start half an hour after the session's own is a free cell and the start it has a taken one; the free
  one is tapped and reads as selected; "Propose this time", `new-time-propose`, becomes enabled, and
  proposing leads back to the page titled "Session", which reads "You proposed a new time" and "Waiting for
  Aylin" and offers no "New time").
  `lilyUITests/LilyCoachBookingTests+NewTimeTold.swift` (with `NewTimeToldIDs`), signed in; the card in the
  conversation is [Chat Views](../../Chat/Views/EGM.md)' and the notice is the inbox's, and of this directory
  the walks pin where they lead: `testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession` (a
  tap on the card in the conversation with Marta opens the session's page, with its status and Marta as its
  coach, the conversation left behind, and Back leads to the Coaches root) and
  `testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession` (the notice opens the same page, and Back leads
  to the Coaches tab's root).
  `lilyUITests/LilyCoachBookingTests+Notes.swift` (with `SessionNotesIDs` and, shared with the coach's
  walks, `notesField(_:)` and `assertThePageShowsTheNotes(summary:homework:edited:)`), signed in:
  `testAFinishedSessionsPageShowsTheCoachsNotesAndHomework` (the page of a finished session nothing is
  written about shows "Where it stands", no notes section and no "Write notes"; the page of the one Marta
  wrote notes on shows them under the heading "Session notes", what was worked on and, as a block under it,
  the homework, as seeded, with a last line that does not say "edited"; the section stands under the
  timeline, and the person who booked is offered neither "Edit" nor "Write notes").
  `lilyUITests/LilyCoachingTests+NewTime.swift`, as the mock coach (`-mock-coach`):
  `testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer` (the card of Mia's confirmed session
  opens its page; "New time", labelled so, opens the page titled "New time", whose top, `new-time-current`,
  names Mia; "Propose this time" is off with nothing chosen; the first free start of the week on screen, or
  of the week after, is tapped, reads as selected and is spelled in the bar, `new-time-selection`; proposing
  leads back to the session's page, which reads "You proposed a new time" and "Waiting for Mia", offers
  Withdraw and neither Accept nor "New time"; Withdraw asks first, "Not now" keeps the proposal, and
  "Withdraw" removes the card and brings "New time" back).
  `lilyUITests/LilyCoachingTests+Notes.swift`, as the mock coach:
  `testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem` (a finished session with Piotr is opened from
  its card in the conversation with him; its page offers "Write notes" and shows no notes; the sheet titled
  "Session notes" opens, and Cancel closes it with nothing written; Save is off with nothing written and
  with the homework alone, on with what was worked on, and closes the sheet; the page shows the notes with
  the homework under them, not marked as edited, and no invitation; "Edit" opens the sheet on those words
  with Save off until one changes; the saved change shows on the page, marked as edited) and
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain` (a first write's sheet has no
  "Remove notes"; after a save, Edit's sheet has it under the fields; it raises "Remove these notes?";
  "Cancel" keeps the sheet and its words; "Remove notes" closes the sheet, the page offers "Write notes"
  again with no notes and no "Edit", and the sheet it opens has nothing to remove and starts empty).
  `lilyUITests/LilyCoachingTests+Recent.swift` (with `CoachingRecentIDs`), as the mock coach:
  `testTheCoachOpensAFinishedSessionFromRecentSessions` (the section, `coaching-recent`, stands under the
  heading "Recent sessions", after the sessions of the weeks after; its two rows,
  `coaching-recent-row-<id>`, the later lesson first, each name Piotr and the lesson and say "Write notes";
  the first opens the session's page, which names Piotr and offers "Write notes", and Back returns to the
  pane and the row).
  `lilyUITests/LilyCoachingTests+Pane.swift`: `testThePaneReadsTopDownAndARequestOpensItsSession`, named
  above, also walks the new time a client proposed (the row, `proposal-answer-<id>`, says "Felix proposes a
  new time", stands under both requests' cards and inside "To answer", and no Approve stands for it; his
  session still has its card under the weeks after, whose label carries "New time proposed: " and the time
  the row names; the row opens the session's page, which names Felix, and Back returns to the pane). On an
  iPad, `lilyUITests/LilyIPadTests+Coaches.swift` finds Find through the same helper (`coachPane(.find)`) and
  walks no screen of Phase 3.
- Of Phase 3 (2026-12-12) no UI test walks, on the page of free starts: Back from it without a proposal, its
  empty and failed states, the weeks' arrows at their limits, pull to refresh, the zone's line, a start
  taken meanwhile (the popup over the picker and the starts read again), a proposal that meets another one
  or a booking that is gone (the page left by itself with the popup up), a landing while it stands, the
  day-by-day form at the accessibility type sizes, or the page on a regular width. On the session's page:
  a proposal by a side this build cannot name (no button, "A new time is proposed"), the line under
  `session-proposal-taken-first` (a withdrawal the other side's accept overtook), a refused accept or
  decline (the popup, the page reading again), the card leaving
  at the minute its time passes, Message turning glass under Accept, the two answers under each other at
  the accessibility type sizes, the person who booked withdrawing, the coach accepting or declining a
  client's proposal (the walk opens Felix's page and answers nothing), or a new time proposed for a request
  and accepted. In the lists: the line of the side that proposed ("You proposed ..., waiting for ...") on
  any card, the line on Home's card of the next session, a row of "Today" with a new time or with the
  notes' glyph (no session of the mock world is today's), "To answer" on My sessions going and its title
  counting nothing once the proposal is answered, a title's number turning at the minute, a second row
  under either "To answer", the rows at the accessibility type sizes (the initials over the lines), or the
  proposed half hours on the coach's schedule (the dashed cell, its place in the legend, a tap on it).
  Of the notes: a refused save or removal (the popup on the sheet, the sheet kept), the hint for a field
  over its limit, the swipe and Cancel held while a write is out, the homework's card left out for notes
  without homework (the removal's walk saves such notes and asserts nothing of the card), the texts
  selected, the invitation appearing at the minute a session ends, a page that
  read an older copy behind a write (pinned in `SessionNotesContentTests` alone), the notes' mark on a row
  of "Recent sessions", a session with someone whose account is gone (no invitation, no "Write notes" on
  its row), or the sheet on a regular width. Of "Recent sessions": "Show more" and "Show less" (the mock
  coach has fewer finished sessions than one batch), a pane without the section, or a session joining it
  as it ends. The gaps of 2026-12-11 named above stand too, the system's calendar editor behind "Add to
  calendar" among them. Check them as rendered.
- Session packs (2026-12-12, Phase 4). The rules these views draw are pinned by unit tests of the models and
  view models they read, named with their suites in [`../Models/EGM.md`](../Models/EGM.md) and
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md) (`./scripts/ci.sh unit`): the offer's packs and their lines
  (`OfferPackDraftTests`, `OfferPackTests`, `CoachOfferPackSummaryTests`), what a page offers of a pack
  (`CoachPagePacksTests`), the request and its sheet (`PackRequestViewModelTests`, `PackRequestRepeatTests`),
  "My packs" (`MyPacksViewModelTests`, `MyPacksStaleCardTests`, `MySessionsRefreshTests`), booking from a
  pack (`CoachSchedulePackTests`, `CoachSchedulePackReadTests`), the words of a session taken from one
  (`SessionPackLineTests`), and the Coaching pane (`CoachingPacksTests`, `CoachingPacksViewModelTests`,
  `CoachingPacksRefusalTests`, `CoachingToAnswerTests`, `CoachingPaneReadsTests`, `CoachPaneCountsTests`). No
  unit test builds a view of this directory.
- On screen (2026-12-12, Phase 4; `./scripts/ci.sh ui`, shard 5 of `UI_SHARDS`), against the mock world, in
  five new extension files of three existing classes. `lilyUITests/LilyCoachesTests+Packs.swift` (it also
  holds `PlayerPackIDs`, the identifiers of `AccessibilityIdentifiers+PlayerPacks.swift` mirrored by hand):
  `LilyCoachesTests.testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks` (Marta's private lesson lists its
  packs of five and ten as buttons under its price, the pack of ten with its price and what it saves; that
  row opens "Get a pack" with its summary and its three terms; "Ask for this pack" turns the sheet into "Request
  sent" with the pack's card reading "Waiting for approval"; Done lands on My sessions, where the request
  waits under "My packs" with Withdraw, beside the request that waited before it).
  `lilyUITests/LilyCoachBookingTests+Packs.swift`:
  `LilyCoachBookingTests.testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo` ("My packs" after the
  next session and over the agenda's sections; the approved pack's lines name its coach and offer and read
  "2 of 5 left", with "Book a session" and "Close pack"; since 2026-12-13 "Book a session" starts no further
  right than those lines, whose combined element under `myPackLines` begins at the initials' letters, inside
  the circle's edge where the button stands, so a check that compared the button with that frame was wrong
  and the card right (`docs/notes/build-test-and-simulator.md`, same date); "Book a session" opens Marta's
  schedule, where the
  bar's chosen session and the request's line under `coachRequestPack` read "From your pack" and "2 left",
  no "paid on the spot" stands, and the switch under `coachRequestPaySingly` exists; "Request sent" and the
  request's card under "Waiting for approval" read "From your pack of 5"; back on My sessions the pack reads
  "1 of 5 left") and `testARequestForAPackIsWithdrawnAfterTheQuestion` (the request that waits for Aylin, no
  booking on its card; Withdraw asks first; kept, it stays; withdrawn, it leaves the section and the approved
  pack stays). `lilyUITests/LilyCoachingTests+Packs.swift` (with `CoachingPackIDs`, mirrored from
  `AccessibilityIdentifiers+CoachPacks.swift`):
  `LilyCoachingTests.testTheCoachApprovesAPackRequestAndTheCountFollows` (Piotr's request inside "To answer"
  with its facts, among them "5 sessions for" and the price, the terms in the words every screen has for
  them since 2026-12-13 ("5\u{00A0}sessions", a count built with unbreakable spaces, until then); Decline
  asks first
  and, kept, changes nothing; approved, the request leaves "To answer", the count follows and the pack
  stands under "Packs" reading "5 of 5 left"), `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion`
  ("Packs" after the sessions still to come and before "Recent sessions"; Mia's pack names her and the
  offer and reads "4 of 5 left"; "Close pack" asks "Close this pack?" and says what closing means; kept, the
  pack stays; closed, it is gone and with the last pack the section, the pane's title still counting four)
  and `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage` (the Offers row names the offer's pack and what
  it saves; in the editor the packs stand under the price, a stored offer has nothing to save, "Add pack"
  adds a row whose line asks for its price and holds Save, a price makes the line read "10 sessions for" and
  "save 15%" ("10 sessions" and "saves 15%" until 2026-12-13) and enables Save; saved, the offers list shows
  both packs and the coach's own page lists the new one under the offer's price). Since 2026-12-13 the same
  file has `testAPackRequestsCardOpensTheConversationWithWhoeverAsks`: the card of the pack Piotr asks for
  has a chat circle under `coaching-pack-chat-<id>`, labelled "Message", after Decline and in the answers'
  row; a tap opens the conversation over the pane, Back leaves it, the request still waits and the pane's
  title still counts four. The landings from a pack's card in a conversation and from its notice in
  the inbox, which end on these panes: `lilyUITests/LilyCoachBookingTests+PackCards.swift`
  (`testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions`,
  `testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`) and
  `lilyUITests/LilyCoachingTests+PackCards.swift`
  (`testThePacksCardInAClientsConversationLandsOnTheCoachingPane`,
  `testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`); the cards and the notices themselves
  are [`../../Chat/Views/EGM.md`](../../Chat/Views/EGM.md) and
  [`../../Inbox/Views/EGM.md`](../../Inbox/Views/EGM.md). Walks that existed and count one more under "To
  answer" since the mock coach's world holds Piotr's request for a pack:
  `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession` (four, the pack's card under both
  session requests and over Felix's new time), `testARequestIsApprovedAndAnotherDeclined` (four, three, two,
  the pack's request still standing) and, in `lilyUITests/LilyCoachingTests+ApproveInvite.swift`,
  `testTheCoachApprovesWithThePrefilledInvitation` and `testARequestIsApprovedWithoutAMessageFromItsPage`
  (three after the approval). `LilyCoachBookingTests.chooseAFreeStartOfTheComingWeek(continuingWith:checking:)`
  gained `checking`, which reads the bar's chosen session before Continue.
- Not run after the review's fixes (2026-12-12, Phase 4). After the review fixes of the evening of 2026-12-12
  nothing could be run on a simulator (`docs/notes/build-test-and-simulator.md`, same date): the tree compiles
  for all three targets and lints, and the unit and UI numbers are owed. So nothing in this section is
  recorded as rendered on the tree after those fixes, and no pass is claimed for the walks above.
- Of Phase 4 (2026-12-12) no UI test walks, on the player's side: Close on a pack under "My packs" (the walk
  asserts that the button stands and reads "Close pack" and taps nothing; the question and its "Keep pack"
  are walked on the coach's side alone), a pack with no session left (its "No sessions left" line and a card
  without "Book a session"; no pack of the mock world is spent), the switch "Pay for this one instead"
  turned on (it is asserted to exist) and the price returning under it, the request's sheet while the
  caller's packs are still being read (the `LoadingSpace` in the price's place and the button off), a
  request whose pack ended under the sheet, "Book a session" on the card of a second pack of one offer (the
  mock caller holds one approved pack), a pack whose coach takes no bookings any more (the coach's page in the schedule's place), a guest's
  tap on a pack's row and the sign-in it raises, the plain lines on the caller's own page as the page's
  owner or on a paused coach's page, "Get a pack" closing because the coach no longer offers the pack, a
  refused request (the popup on the sheet), "Request sent" reading "Approved" for a request approved before
  its answer was found, the meter under the words where the two do not fit, or a session's page header
  without "Paid on the spot". On the coach's side: the approval sheet's line for a session taken from a pack
  ("From a pack of 5" in `ApproveInviteSheet`'s summary; no request of the mock coach's world is taken from
  a pack) and the same line on a request's or a session's card of the pane, a declined pack request (the
  walk keeps it), a refused approve, decline or close (the popup), a pack with nothing left under "Packs",
  a request for a pack standing while the bookings' read failed or is awaited (pinned in
  `CoachingToAnswerTests` alone), "Nothing to answer" with packs read and none waiting, the editor's
  removal of a pack, its list's issue and "full" lines and a row that breaks a rule other than the missing
  price, the packs kept on an offer whose price was taken away, a save refused because a pack holds the
  offer (`OFFER_HAS_PACKS`, the line under the offer's fields), or the packs in the become-a-coach flow and
  on its last look. None of these views is walked on a regular width or at the accessibility type sizes.
  Check them as rendered.
- The corrections round (2026-12-13), under `./scripts/ci.sh unit`. Two types of this directory are pinned
  directly, both in `lilyTests/Coaches/WeekPagerTests.swift`: `WeekPaging`
  (`thePageIsTheOneMostOfWhichIsInView`, `thePagesRestOnAPageOnlyWhereTheyStandOnOne`) and `WeekPagerDrive`
  (`theUsersDragTellsTheModelThePage`, `theModelsOwnSlideTellsItNothing`,
  `aTouchThatCatchesASlideMakesThePagesTheUsers`, `anArrowTheOtherWayDuringASlideSendsThePagesBack`,
  `aSlideTheModelDidNotAskForIsTheUsers`); and `SessionMark`'s two inits through the standing they make
  (`SessionActionTests.theMarkSaysHowTheBookingStands`, `aMarkOfWordsAloneSignalsOnlyWhatItIsToldTo`). The
  rules the other new and changed views draw are pinned where they are decided
  ([`../Models/EGM.md`](../Models/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The weeks:
  `KeptWeeksTests`, `CoachScheduleWeeksTests`, `CoachScheduleReadsTests` and `NewTimeWeeksTests` (which
  weeks are the pages, what is read ahead, that a move takes down no read that is out and asks for nothing
  twice, that a start chosen a page away stays chosen, that the page leaving the screen ends what is out).
  The sheet: `RequestSheetHeightTests` (`aRequestThatWentThroughMovesTheChosenHeightAmongTheSameOnesOnOffer`,
  `theChoiceOfAPackRaisesTheSheetAndItsEndDoesNotLowerIt`,
  `theUsersDragMovesTheSheetAndWhereHalfIsTooShortItStandsWhole`,
  `aDragThatLeavesTheSentPageBelowWholeEndsIt`, `aSheetThatHoldsTheChoiceOfAPackIsNotLoweredToHalf`). The
  cards: `CoachingDashboardAnswerTests.aCardOpensItsSessionsPageAsTheCoach`;
  `MySessionsViewModelTests.aRequestAsksBeforeItIsWithdrawn` and
  `theQuestionIsWordedForARequestAndForASession`;
  `SessionPageWriteTests.aRequestAsksBeforeItIsWithdrawnAndTheAnswerTakesThePage` and
  `thePagesQuestionIsTheCardsAndAQuestionLeftOpenPastTheStartSendsNothing`; what `cardsSettle(on:)` is
  keyed on, `SessionsAgendaTests.theCardsChangeWhenABookingChangesItsPlaceAndNotWhenItsWordsDo`,
  `CoachingAgendaTests.theCardsChangeWhenASessionLeavesOrJoinsASection` and
  `CoachingToAnswerTests.theCardsChangeWhenSomethingIsAnsweredAndNotOtherwise`; the folds,
  `MySessionsFoldTests` (`whatWasCalledOffAndWhatIsOverStartFolded`,
  `anOpenSectionShowsItsSessionsABatchAtATime`, `aSessionCancelledJoinsTheFoldedSectionBehindItsHeading`)
  with `ListFoldTests`; the tokens the cards' controls stand by, `CardControlTokensTests`
  (`lilyTests/UI/`). The venue: `SessionVenueTests`
  (`aCardNamesTheVenueOrSaysThePlaceIsToBeAgreedUntilTheSessionIsOver`,
  `thePageOffersNoWayThereWithoutAVenue`, `aRequestsSummaryNamesTheVenueOrSaysThePlaceIsAgreedWithTheCoach`
  (since 2026-12-14 `aRequestsSummaryNamesTheVenueOrSaysThePlaceIsToBeAgreedAsTheSessionDoes`),
  `theInvitationNamesAPlaceOnlyWhereTheSessionHasAVenue`), `CoachPageAreaTests`
  (`thePageSaysRoughlyWhereOnceTheAreaIsNamed`, `theAreaIsNamedOncePerPageAndKeptWithTheCachedCoach`),
  `CoachVenueSpotTests` (`thePlacePageHoldsNextWhileATypedVenueHasNoSpotOfItsOwn`,
  `theProfilePagesSaveIsHeldWhileTheVenueHasNoSpotOfItsOwn`,
  `theAreasRowKeepsItsNameOverASaveThatBringsTheSpotBackCoarser`), `CoachDraftPlaceTests` and
  `CoachDraftVenueNameTests`. The share: `CoachPageShareTests` (what the bar's action is in every phase of
  the page), with the presenter's own suites in `lilyTests/UI/` (`SharePresenterTests`,
  `WindowShareStageTests`). Find's form: `FindFilterFormTests.aLandingOnFindLeavesTheFormUp`.
- On screen (2026-12-13, the corrections round; `./scripts/ci.sh ui`), against the mock world, each walk in
  a new extension file of an existing class; this entry names what they look at and records no run of them.
  `lilyUITests/LilyCoachBookingTests+Weeks.swift`: `testADragOnTheGridPagesToTheComingWeekAndBack` (a drag
  to the left on the grid brings the coming week, the header's dates change and the way back opens; a drag
  to the right brings this week back, where there is no way further back) and
  `testAChosenStartStaysTheBarsWhileAnotherWeekIsOnScreen`. `LilyCoachBookingTests+Cards.swift`:
  `testPastStandsFoldedAndACardsActionsAreOneFamily` ("Past" folded to a heading that counts its sessions and
  says that it is closed, no heading for a section that holds nothing, the heading opening and folding it;
  every action of a card one capsule's height, the chat circle round, in the capsules' row and ending at
  the card's content edge; a mark's outline lower than a capsule) and
  `testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules` (a tap in a card's padding
  and in the empty room of its last row opens the session; a tap just over "Cancel request" is the
  capsule's, which asks, and kept, the request still waits). `LilyCoachBookingTests+Withdrawal.swift`:
  `testAWithdrawnRequestLeavesItsCardInTheConversationWithTheCoach` (a request withdrawn from its card after
  the question stands under "Called off") and `testARequestsPageAsksBeforeItIsWithdrawn` (the page's
  question in the card's words; kept, the request waits; withdrawn, the page offers no cancel).
  `LilyCoachBookingTests+Venue.swift`:
  `testACoachWithoutAVenueIsFoundWithADistanceBookedAndOffersNoWayThere` (Jonas on Find with a distance; his
  page with "Around Berlin" over the line that the place is agreed (since 2026-12-14 "Place to be agreed", as
  on the request, the card and the page), no map; the request and "Request sent"
  saying what stands for the place; the request's page with the conversation and the calendar under
  "Place to be agreed" and no Directions). `LilyCoachingTests+Cards.swift`:
  `testACardIsOneTapToItsSessionAndThePageLeadsOnToThePerson` (a tap where the name stands and one on the
  card's edge open the session; the page's header opens the person's profile; the answers and the circle
  one height), `testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn` and
  `testTheToolChipsStandCentred`. `LilyCoachingTests+Venue.swift`:
  `testTheFlowIsFinishedWithoutAVenueAndTheLastLookSaysSo` (Next held until an area is chosen; a town is the
  area and names no venue, no meeting point is asked for; the last look says the place is agreed with the
  coach; since 2026-12-14 that it is to be agreed). `LilyCoachingTests+Sports.swift`:
  `testTheCoachProfileFoldsTheSportsAndKeepsTheChoiceInSight`.
  `LilyCoachingTests+SystemShare.swift`: `testTheCoachingChipsSheetHandsTheLinkToTheSystemsShare` and
  `testTheFlowsEndRowHandsTheNewPageToTheSystemsShare`. `LilyCoachesTests+Share.swift`:
  `testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap` (a tap sent before the page's content was
  waited for raises the system's share, and again after it was closed) and
  `testACoachsOwnPageRaisesItsSheetOnTheFirstTapAndTheSheetSharesTheLink`.
  `LilyCoachesTests+ActiveFilter.swift`: `testTheFilterSectionOpensFindsFilter`.
  `LilyIPadTests+Share.swift`: `testTheBarsShareAndTheQRSheetsShareRaiseTheSystemsShare`. Older walks changed
  with the views: every walk that looks for a card under "Past" or "Called off" opens the fold first
  (`openSessionsFold(_:)`, `lilyUITests/LilyUITestCase+SessionFolds.swift`); "Request sent" is asserted to
  stand taller than half the window on a phone (`assertTheSentPageStandsWhole`,
  `lilyUITests/LilyUITestCase+RequestSent.swift`); the pack walks find who holds or asks for a pack under
  `coaching-pack-person-<id>`, and `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion` taps Mia's
  header through to her profile and back.
- Of the corrections round (2026-12-13) no UI test walks: an arrow tapped during a slide, a drag caught
  between two weeks, the pages across the week's turn or a change of the window's width, the pager's
  absence at the accessibility type sizes, a week whose read ahead failed, or the first week's drag to the
  right (to be tried on a phone); the fade the rows end in above the bar; the request sheet's growth as
  motion, a swipe down on "Request sent" (pinned in `RequestSheetHeightTests` and
  `CoachScheduleRequestTests` alone; since 2026-12-14 in `CoachScheduleLandingTests`, where the two tests of
  the landing moved; since 2026-12-16, the improvements round, in `RequestSheetHostTests` and
  `RequestSheetPresenterTests`), a drag on a sheet that holds the choice of a pack, or any of these
  with Reduce Motion on; a card leaving its section as motion on either pane, or the next session's card
  changing hands; a mark on two lines, the stacked forms of `CardButtonsRow` and `SessionActionRow`, or a
  card's press feedback; "Show more" and "Show less" under an opened fold, a pane that is a folded heading
  alone, or a fold kept across a change of pane; the venue's and the meeting point's fields on the coach profile
  page, a venue picked from a
  suggestion, the line that asks for the venue's own spot, or the area's name on the map's row; a page of
  a coach without a venue before its area is named, or one whose area has no name; the next session's
  card and Today's line for a session without a venue; the approval sheet's line for such a session; the
  bar's share while the page awaits its coach (off) or after a first read that failed (absent); Find's
  section fading in and out, its Reset on Find (the shared section's Reset is walked on Explore,
  `lilyUITests/LilySmokeTests+ActiveFilter.swift`), or the form taken down by a change of pane. Motion was
  not asserted by any test and is to be filmed; none of the round's views is walked at the accessibility
  type sizes, and on a regular width the share is, and the iPad's booking walk waits for the week's page to
  stand before it picks a start (`waitUntilTheWeekStands`, `lilyUITests/LilyIPadTests+Coaches.swift`).
- After the judges looked (2026-12-14), under `./scripts/ci.sh unit`; this entry names what pins the facts and
  records no run. The pages: `CoachStartsPageTests` (`lilyTests/Coaches/CoachStartsPageTests.swift`:
  `aPageIsTheSameWhateverWeekIsOnScreen`, `whatAPageDrawsIsTheSameWhileItsStartsAndItsChoiceAre`,
  `aGridIsDrawnAgainOnlyForItsStartsAndTheChoiceInIt`, `aStartIsTheChoiceOfItsOwnWeekOnly`,
  `aPageTakesUpWhatWasReadOnceThePagesStand`, `theUpperFadeIsAsTallAsWhatScrolledUnderTheHead`) and
  `WeekPagerTests.thePagesStandWhileNothingMovesThemOrIsAboutTo`. The landing after a request:
  `CoachScheduleLandingTests` (`aSwipeDownOnRequestSentLeadsOnToo`,
  `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`,
  `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone`) and, through the composition root,
  `AppDependenciesRequestSentTests.aRequestFromTheSchedulePageLandsOnMySessions`. (Superseded 2026-12-16, the
  improvements round: `aSwipeDownOnRequestSentLeadsOnToo` and
  `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone` are gone with the rule they pinned; the
  entry of that date names the suite as it is.) The cards' layout:
  `CardControlLayoutTests` (`lilyTests/UI/CardControlLayoutTests.swift`:
  `aCapsulesTapRoomTakesNoRoomInTheLayout`, `everyCapsuleIsOneHeightWithAGlyphOrWithout`,
  `theCircleIsLaidOutAsTheCircleItDraws`, `theToolChipsAreOneHeight`, `atTheLargestSizeAMarkHasARowOfItsOwn`,
  `atTheLargestSizeTheCircleJoinsTheStack`, `atTheDefaultSizeTheMarkAndTheActionShareALine`), which lays out
  this directory's `SessionActionRow`, `CardActionsRow`, `SessionMark` and `CoachingToolChipLabel`; with
  `CardControlTokensTests.aQuietControlIsNoMark` and `LineCapsuleTests` for the shared look. The held foot:
  `FootHoldTests` and `HeldFootLayoutTests` (the shared layout, `lilyTests/UI/`); that the two panes' columns
  wear it, and that a fold's first card is scrolled to, is read off the code (since 2026-12-15 the hosted
  `CardsSettleTests` run the modifier itself, see the entry of that date). The place: `CoachAreaFieldTests`
  (`aStoredCoachsFieldReadsTheAreasNameAndThatIsNoEdit`,
  `aFilledNameLeavesTheDraftAsStoredSoAFresherCoachIsAdopted`,
  `typingSearchesAndTheFieldReadsTheAreaAgainOnceTheSearchIsOver`, `aTappedPlacesOwnNameStandsInTheField`,
  `aSpotSetOnTheMapPutsItsAreasNameInTheField`, `theFieldsWordsShareOneEdgePerPage`, renamed
  `aDetailPagesWordsAreInsetAsASectionsTitleAndAFlowStepsAreNot` 2026-12-15), `PlaceMapRowTextTests`
  (`lilyTests/Create/`: `aRowThatNamesNoSpotSaysWhetherOneIsSet`, `aRowThatNamesItsSpotSaysWhatItIsCalled`,
  `aSpotSetOnTheMapIsSaidInTheTitle`) and
  `SessionVenueTests.aRequestsSummaryNamesTheVenueOrSaysThePlaceIsToBeAgreedAsTheSessionDoes`.
- On screen (2026-12-14, after the judges looked; `./scripts/ci.sh ui`); this entry names what the walks look at
  and records no run of them. A card control's accessibility frame is its 44 pt tap room, not the capsule or the
  circle as drawn, so a walk reads the drawn control from the label element inside it:
  `drawnFrame(ofCardControl:)` (renamed `drawnFrame(ofRoomedControl:)` 2026-12-24) and `tapJustOver(cardControl:by:)`
  (`lilyUITests/LilyUITestCase+CardControls.swift`), which the two card walks measure by
  (`lilyUITests/LilyCoachBookingTests+Cards.swift`, `lilyUITests/LilyCoachingTests+Cards.swift`). One walk is
  new: `LilyCoachingTests.testTheCoachProfilesSearchReadsTheAreaThatIsSet`
  (`lilyUITests/LilyCoachingTests+Venue.swift`: the profile page's search field reads the area's name, under a
  heading on the edge the page's other headings stand on; words typed there look for another area and, left
  without a choice, give way to the name again). Changed with the views: the venue walks look for "Place to be
  agreed" on the coach's page, the request, the card and the session's page
  (`lilyUITests/LilyCoachBookingTests+Venue.swift`) and on the flow's last look
  (`lilyUITests/LilyCoachingTests+Venue.swift`); the two new-time walks assert that "Waiting for Aylin" and
  "Waiting for Mia" stand taller than their words, in the mark's outline
  (`lilyUITests/LilyCoachBookingTests+NewTime.swift`, `lilyUITests/LilyCoachingTests+NewTime.swift`).
- Of 2026-12-14 no UI test walks: a page taking up its week after a slide, the starts of a third week fading in
  after two quick taps, the upper fade under the head of the day columns, or the legend through a week without
  starts; the landing on My sessions after Done or after a swipe as motion, or the sheet's growth with Reduce
  Motion on (the films `shots/films2/request-sent-{done,swipe}-2` of the round's reviews folder are the record);
  a card leaving at the page's end, a fold closed or opened there, a first card scrolled into view, or a section
  arriving after the settle; a mark on a row of its own, the circle in the stack or the tool chips' lines at the
  accessibility type sizes (pinned in `CardControlLayoutTests` alone); the flow's place page with the area's
  name in its field, or the map's row saying "Spot set on the map". Motion is asserted by no test. Open, as
  above: a session opened from a conversation's card appears with no push and under a tab bar that fades late. (Since
  2026-12-15 two of these are walked: a fold closed at the page's end and a week read while the pages moved, see
  the entry of that date.)
- The last wave (2026-12-15), under `./scripts/ci.sh unit`; no run is recorded here. The settle and the page's
  foot: `CardsSettleTests` (`lilyTests/UI/CardsSettleTests.swift`), hosted, so they run the modifier these
  panes wear on a drawn page (`aShorterListAtThePagesEndLetsThePageGlideToItsNewEnd`,
  `midPageTheColumnKeepsWhatThePageNeedsAndNoMore`, `aSecondChangeWithinTheSettleStillEndsAtTheList`,
  `whereNothingMayMoveThePageCutsToItsNewEnd`), with `FootHoldTests` for the rule
  (`atThePagesEndTheColumnKeepsItsHeight`, `midPageTheColumnKeepsNoMoreThanThePageNeeds`,
  `theRoomUnderTheColumnIsNeverKeptTwice`, `aColumnThatStillReachesIsAsTallAsWhatItHolds`,
  `aGrowingColumnAndOneThatKeepsNothingHoldNothing`, `whileCardsSettleTheHeldHeightIsGivenUpAlongTheMotion`,
  `aShorterListIsKeptThenGivenUpFromWhereTheColumnRested`,
  `aSecondChangeWithinTheSettleDoesNotEndTheReleaseEarly`; the names the entry of 2026-12-14 cites from this
  suite are gone with the rule they pinned) and `HeldFootLayoutTests`. That `MySessionsView`, the Coaching pane
  and `CoachesView` read the one token is read off the code. The pager: `WeekPagerTests`
  (`lilyTests/Coaches/WeekPagerTests.swift`) gained `thePagesStandWhileNothingMovesThemOrIsAboutTo`,
  `aSlidesEndEndsItsOwnHeadingAlone` and `aWeekShownDuringASlideIsFollowedWhereTheSlideComesToRest`. The
  sheet: `RequestSheetHeightTests.theSentPageNeverRestsAtHalfWhileItsCloseIsHeld`. A stacked mark:
  `CardControlLayoutTests.atTheLargestSizeAStackedMarkHugsItsWords` lays out this directory's
  `SessionActionRow` and `SessionMark` at the largest type size (the row is as the entry of 2026-12-14 has
  it). The coach's fields' edge: `CoachAreaFieldTests.aDetailPagesWordsAreInsetAsASectionsTitleAndAFlowStepsAreNot`,
  the new name of `theFieldsWordsShareOneEdgePerPage`.
- On screen (2026-12-15, the last wave; `./scripts/ci.sh ui`); this entry names what the walks look at and
  records no run of them. `LilyCoachBookingTests.testAClosedFoldLeavesThePageAtItsNewEnd`
  (`lilyUITests/LilyCoachBookingTests+Cards.swift`): with the page at its end "Past" is opened and the page
  rises to show its first card; closed, the heading stands at the page's foot again, within a point of where
  it stood before, once from where the page had brought the cards and once with the page dragged on to its
  new end first. `LilyCoachBookingTests.testAWeekReadWhileThePagesMovedIsDrawnOnceTheyStand`
  (`lilyUITests/LilyCoachBookingTests+Weeks.swift`): two weeks on by the arrows, the week read while the pages
  slid is there with its free starts. `LilyCoachingTests.testTheCoachProfilesSearchReadsTheAreaThatIsSet`
  (`lilyUITests/LilyCoachingTests+Venue.swift`) is the walk the entry of 2026-12-14 names.
- Of 2026-12-15 no UI test walks: "Show less" under "Called off", "Past" or "Recent sessions" (the mock world
  holds two sessions a list, under a batch, so the control never shows; the films are
  `shots/films3/{show-less-past,show-less-recent}` of the round's reviews folder, beside `fold-close`,
  `fold-close-scrolled`, `card-leaves` and `card-leaves-reduce-motion`, each with a README of its numbers); a
  card leaving at the page's end; the page cutting to its new end under Reduce Motion; a section arriving with
  the settle; two quick taps on a week's arrow and the stand between their slides; a drag down on "Request
  sent" while a first message is on its way; a notice tapped while the request's sheet stands. Motion is
  asserted by no test. Not seen on a phone: the week drags' settle, which the films show in jumps and the
  pager's own offsets do not (`shots/films3/T6-weeks-README.txt`).
- The folds (2026-12-15, the improvements round), under `./scripts/ci.sh unit`; this entry names what pins the facts
  and records no run. `FoldedSessionsSectionTests` (`lilyTests/Coaches/FoldedSessionsSectionTests.swift`) is hosted:
  the section stands on a drawn page, in a column that settles on `foldedCards(in:)` as the pane's does, and each
  height it is laid out at is recorded. `aFoldedSectionIsItsHeadingAndAnOpenedOneTakesItsRoomInOneStep` (folded, the
  heading's height alone; opened, the heading, a gap and its cards a gap apart, at once; folded again in one step: no
  height between the two is laid out), `showMoreAndShowLessGiveTheSectionItsRoomInOneStep` (a batch more over the
  controls and the first batch again, each in one step) and `aSecondTapBeforeTheFirstHasRunOutLeavesTheSectionFolded`:
  the view model's `toggle(.past)` twice, 100 ms apart, ends with the section folded, showing no session, the column
  holding no card of it, and as tall as its heading. That test changes the model and taps nothing. On film
  (`films/fold-double-tap/README.txt` of the round's reviews folder (`2026-12-15-improvements`), read in
  `judge-folds.md` there) a second tap 0.1 s after the first changed nothing, the heading having left the finger as
  the page rose, and the fold rested open. Both stand: two changes that reach the model end folded, and a second tap
  that no longer finds the heading changes nothing; neither is a rule that a second tap is ignored. The model's own
  rule is `ListFoldTests.twoTapsInARowEndWhereTwoTapsAlwaysEnd` (`lilyTests/UI/ListFoldTests.swift`). The column's
  value: `MySessionsFoldTests.theColumnIsToldWhichFoldedCardsAreDrawn` (no card of a folded section; an opened one's
  first batch, more after "Show more", the first batch again after "Show less"; the sections in their order), beside
  the suite's `whatWasCalledOffAndWhatIsOverStartFolded`, `anOpenSectionShowsItsSessionsABatchAtATime` and
  `aSessionCancelledJoinsTheFoldedSectionBehindItsHeading`. The frame: `FrameAfterTests`
  (`lilyTests/UI/FrameAfterTests.swift`: `theWorkRunsOnceInALaterFrame`, `aLaterCallDropsTheWorkThatWaited`,
  `cancelledWorkDoesNotRun`). The settle itself: the hosted `CardsSettleTests` the last wave's entry names. Read off
  the code and pinned by no test: that `MySessionsView` joins `foldedCards(in:)` to its column's value and asks
  `reveal` through `FrameAfter` (the hosted suite hands the section a `reveal` that does nothing), the chevron's turn,
  the clip and its room, and the one frame under Reduce Motion.
- On screen (2026-12-15, the improvements round: the folds); no walk is new or changed, and motion is asserted by no
  test. The walks that open a fold are the ones the entries above name (`openSessionsFold(_:)`,
  `testPastStandsFoldedAndACardsActionsAreOneFamily`, `testAClosedFoldLeavesThePageAtItsNewEnd`); "Show more" and
  "Show less" under an opened fold are still walked by none. The record of the motion is the films, each
  `films/<name>/README.txt` of the round's reviews folder (`2026-12-15-improvements`) with its numbers: `fold-open`,
  `fold-close`, `fold-open-scrolled`, `fold-close-scrolled`, `fold-open-long`, `fold-close-long`,
  `fold-open-reduce-motion`, `fold-close-reduce-motion`, `fold-double-tap`, `show-more` and `show-less`; as the
  round's brief gives them, the largest step is about 16 pt, and the long close's 563.7 pt run in step
  (`films/fold-close-long/README.txt`). Known, for the phone (`judge-folds.md`): a slower second tap by hand lands
  where the first card's rows then stand, the heading having risen with the page, and it is to be tried that it opens
  no session's page. Left as they are, in one frame: Coaching's "Recent sessions", Activity's "Show more" and the
  sport picker's fold, with `ShowMoreControls` forcing that frame.
- The request's sheet (2026-12-16, the improvements round), under `./scripts/ci.sh unit`; this entry names what pins
  the facts and records no run. Of this directory's views, hosted: `RequestSheetPresenterTests`
  (`lilyTests/Coaches/RequestSheetPresenterTests.swift`: `aSheetRaisedAndTakenDownRunsNoBodyOfTheViewItHangsFrom`, a
  sheet raised and lowered on a host while the body of the view it hangs from runs no further time;
  `aSheetTheSystemTakesDownIsToldToItsHost`, the host hearing that its sheet was dismissed and then that it has gone)
  and `SessionsLandingRevealTests` (`lilyTests/Coaches/SessionsLandingRevealTests.swift`:
  `aLandingMadeForARequestBringsItsSectionToTheTop`, the heading at the top of the page's room with the gap over it,
  said once; `anOrdinaryVisitScrollsNowhere`; `aSectionThatArrivesLaterIsShownThen`, once). The rule
  `landedSection(in:)` reads: `SentRequestTests` (`aRequestIsShownInTheSectionItsCardStandsIn`,
  `aRequestWhoseCardHasNotArrivedAsksForNothingYet`; [`../Models/EGM.md`](../Models/EGM.md)). What the sheets read of
  their host and when the caller is led on is pinned where it is decided: `RequestSheetHostTests`,
  `PackSheetHostTests` and `RequestSheetYieldTests` ([`../State/EGM.md`](../State/EGM.md));
  `CoachScheduleLandingTests` (`aRequestThatWentThroughAfterItsPageClosedLeadsOnAtOnce`,
  `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`, `aRequestTheSheetCannotBeRaisedForIsLetGo`) and
  `CoachScheduleRequestTests.aRequestThatLandsSaysSoOnItsSheet` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md));
  `AppNavigationRequestSheetTests` (`lilyTests/Navigation/`); and, through the composition root,
  `AppDependenciesRequestSentTests` (`aRequestFromTheSchedulePageLandsOnMySessions`,
  `theCallerIsLedOnUnderASheetThatStays`, `aSwipeBeforeTheSheetStoodWholeLandsOnceItHasGone`,
  `aNoticeTappedWhileTheRequestsSheetStandsLowersIt`). Read off the code and pinned by no test: that `CoachesTab`
  hangs both sheets outside `.id(navigation.coachesStack)`, that the two sheets read `host.sent` and call
  `host.finish()` and the session's reads `host.isHeld`, that `CoachPageView` asks the pack's host to take its sheet
  down, and that `MySessionsView` names the two places and hands `coachesRequestShown` to the reveal.
- On screen (2026-12-16, the improvements round: the request's sheet; `./scripts/ci.sh ui`); this entry names what the
  walks look at and records no run of them. `passRequestSent(with:sayingHello:)`
  (`lilyUITests/LilyUITestCase+RequestSent.swift`), which every booking walk that sends a request passes through
  (`LilyCoachBookingTests` and its `+RequestSent`, `+Venue`, `+Withdrawal` and `+Packs` files): after what the sent
  page says and, on a phone, its whole height, and before Done is tapped,
  `assertMySessionsStandsUnderTheSheet(leaving: "Pick a time")` asserts that the tab's root stands under the sheet
  with My sessions showing and that no navigation bar is titled "Pick a time", Done still there; then Done is tapped
  and goes, My sessions shows, and the request's card under `sessions-waiting` exists and becomes hittable, with no
  scroll. `passPackRequestSent(with:sessions:)` is private to `lilyUITests/LilyCoachesTests+Packs.swift`, not in the
  shared file: the same assertion before Done, with no navigation bar titled with the coach's name, then Done, the
  tab's root and My sessions showing; `testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks` then finds the request
  under "My packs" and waits until it is hittable. Of the round no UI test walks: the sheet's leaving as motion; a
  swipe down on a sent page, or Done tapped before the sheet stood whole; a notice or a link while a request's sheet
  stands, a form taken down with its coach's page, or an answer that arrives after either (unit tests alone); any of
  it with Reduce Motion on or on a regular width.
- The request's sheet on film and what is known for the phone (2026-12-16, the improvements round); the numbers are
  the round's brief's, measured on the simulator in a debug build, and none is a pass. From Done's tap: the sheet's
  first movement at +0.17 to +0.20 s and My sessions standing at +0.50 to +0.54 s (the committed build: +1.53 s,
  cutting in after a bare "Pick a time"); after a swipe: the sheet gone at +0.39 s and My sessions standing at +0.69
  s; an early Done, 0.48 s after the answer: +0.87 s and +1.25 s, with no black frame. The films, each
  `films/<name>/README.txt` of the round's reviews folder (`2026-12-15-improvements`): `request-sent-done`,
  `request-sent-swipe`, `request-sent-done-early`, `request-sent-growth`, `request-sent-done-reduce-motion`,
  `request-sent-done-ipad`, `request-sent-growth-ipad`, `pack-sent-done` and `pack-sent-swipe`, read in
  `judge-request-sheet.md` and `review-request-sheet.md` there. Known, and to be looked at on the phone: a Done tapped
  while the landing's work runs (about 0.6 s on the simulator) waits for it; after a swipe the sheet's top stands 0.15
  to 0.39 s at the foot of the screen (the system ends the drag in one main-thread turn before its finishing
  animation; the app's share of that turn was the tab's body running again, which `RequestSheetPresenter` removed); on
  a regular width the page behind the form sheet changes in one frame, dimmed; VoiceOver and the keyboard shortcuts
  under the sheet were not checked; and the raising interfaces still name the two view models (`RequestSheetRaising`,
  `PackSheetRaising`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)).
- The fixes before the merge (2026-12-18), under `./scripts/ci.sh unit`; this entry names what pins each fact and
  claims no run and no numbers. The gate is the merge gate of 2026-12-18.
  - The session's page across the app's leaving and coming back, hosted on a phone's screen in the Coaches stack
    (`CoachesRootHost`, `lilyTests/Support/CoachesRootHost.swift`, which hands the scene's phase in and counts the
    stays under it as the root view does): `SessionPageReturnHostedTests`
    (`lilyTests/Coaches/SessionPageReturnHostedTests.swift`), `thePageReadsOnceWhenTheAppComesBackFromTheBackground`
    (no read and no stay for a scene that was only inactive; none while the app is away; one for the return and no
    second) and `aPageUnderAChatWhileTheAppWasAwayReadsOnceForThatReturn` (the chat covers the page, two pages on the
    path; one read by the time the page shows again, one stay counted). The model's rule under them is
    `SessionPageReturnTests`' ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  - The root: `CoachesRootReturnHostedTests.theCallersLoadsRunAgainWhenTheAppComesBackToTheRoot`
    (`lilyTests/Coaches/CoachesRootReturnHostedTests.swift`: the own coach, changed at the backend and marked stale, is
    not read while the app stays on the root nor while it is away, and is read at the return, behind Find, with nothing
    raised). What the pane presents: `CoachingPaneQuestionsHostedTests`
    (`lilyTests/Coaches/CoachingPaneQuestionsHostedTests.swift`),
    `theInvitationDoesNotComeBackAfterALandingTookThePane`, `theInvitationDoesNotStandOverAPageLandedOnItsOwnPane` and
    `aQuestionGoesWithThePaneAndDoesNotComeBack`; the model's half is
    `CoachingDashboardWordTests.whatThePanePresentsGoesWhenThePaneLeaves`.
  - The pack's sent page: `PackRequestSentPageTests` (`lilyTests/Coaches/PackRequestSentPageTests.swift`), on `Words`
    alone: `aRequestThatWaitsWasSent` and `aPackFoundApprovedIsTheCallersAlready` ("You already have this pack", "2 of
    5 left", the button "My packs"). The schedule's bar: the model's `awaitsItsRequest` is pinned by
    `RequestSheetYieldTests.noSecondRequestIsBegunWhileTheFirstIsOut`. The wizard's ways out: `CoachWizardExitTests`
    (`openMyCoachingLandsOnTheCoachingPaneWhateverLandedUnderTheFlow`,
    `blockSingleDaysLandsOnTheScheduleOverTheCoachingPaneWhateverLandedUnderTheFlow`,
    `aLandingThatStillStandsIsLeftAsItIs`). Since the same day, after the last review:
    `PackRequestSentPageTests.aPackFoundApprovedWithNothingLeftSaysSoAsMyPacksDoes` ("No sessions left" under "You
    already have this pack"); and the bar's line going when a Send is lost to a lowered sheet is pinned at the model
    (`CoachScheduleUnreadPacksTests.aSheetLoweredDuringTheWaitLeavesItsRequestUnsentAndSaysSo`).
  - Not pinned by a test: `PacksKey.isActive` on My sessions (the hosted root stands on Find, and no suite hosts My
    sessions across a return); the bar's button being off and its line as drawn (no hosted test and no walk raises a
    sheet, yields it and looks at the bar); that `RequestSentFrame` draws the title and the button's words it is
    handed; and the lock of the request's sheet during the wait for the packs as drawn (`CoachScheduleUnreadPacksTests`
    pins the model's side, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The hosted suites build the tab's stack by
    hand in `CoachesRootHost`, so a change to `CoachesTab`'s wiring is not theirs to notice.
  - On screen (`./scripts/ci.sh ui`): the round added no walk for these views. The coach UI classes were split in two
    each for the CI shards, and no walk was renamed, so the citations above of the moved files and classes (twenty-one
    of files, seven of tests) read by this map. `LilyCoachSetupTests` (`lilyUITests/LilyCoachSetupTests.swift`) took
    from `LilyCoachingTests` the files `+Becoming`, `+Packs`, `+Share`, `+Sports`, `+SystemShare` and `+Venue`, each
    under its new class's name, and four walks of the class's own file: `testBecomingACoachLandsOnCoaching`,
    `testAHalfHourIsClosedAndTheDayReset`, `testAGapOnTheGridDrawsItsHoursToOpen` and `testAnOfferIsAdded`.
    `LilyCoachSessionsTests` (`lilyUITests/LilyCoachSessionsTests.swift`) took from `LilyCoachBookingTests` the files
    `+Cards`, `+ChatCards`, `+MeetingPoint`, `+NewTime`, `+NewTimeTold`, `+Notes`, `+Session` and `+ToAnswer`, and two
    walks of the class's own file: `testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` and
    `testAGuestIsAskedToSignInOnMySessions`. What stayed: `LilyCoachingTests` with
    `testARequestIsApprovedAndAnotherDeclined` and its other files, `LilyCoachBookingTests` with
    `testARequestedSessionWaitsForApprovalAndCanBeWithdrawn`, `testATakenStartCannotBeChosen` and its other files. The
    helpers both booking classes reach My sessions by are in `lilyUITests/LilyUITestCase+MySessions.swift`
    (`openMySessions()`, `session(with:in:)`, `calledOffSession(with:)`, `cancelButton(of:)`).
- **2026-12-22, photos.** The views hold no logic a unit test reaches; the rules under them are pinned by
  `lilyTests/Coaches/CoachPhotosModelTests.swift` (with `CoachPhotosModelTests+Failures.swift`),
  `CoachWizardPhotosTests.swift`, `CoachPhotoWritesTests.swift`
  (with `MockCoachPhotoRulesTests`) and `lilyTests/Media/PhotoWireTests.swift`
  (`aFilledFramesDecodeIsSizedToThePhoto`, the side a cover, a strip square and a tile are decoded at); who
  may report a photo is `lilyTests/Coaches/CoachPageViewModelTests.aPhotoIsReportedBySomeoneSignedInWhoIsNotTheCoach`.
  - On screen (`./scripts/ci.sh ui`), on the mock world with `-mock-attachment-picker`:
    `lilyUITests/LilyCoachesTests+Photos.swift`, `testACoachsPhotosOpenFullScreenAndOneIsReported` (Marta's cover,
    the row starting at the second photo, a tap opening the viewer at "2 of 3", a swipe to "3 of 3", the menu's
    report opening "Report photo"; since the same day's follow-up the photo is pinched larger first, a swipe then
    leaves the count at "2 of 3", and a double tap puts it back before the swipe that moves on; since the last
    review of that day the page is proven and not the count alone, by the frame of the image named "Photo 2 of
    3" at the screen's left edge once the viewer is open and of "Photo 3 of 3" after the last swipe),
    `testACoachsProfilePhotoIsReportedFromTheCircle` (the follow-up: on Marta's page `coach-page-avatar` is there,
    a hold on it offers `coach-page-avatar-report`, and its tap opens "Report photo") and
    `testACoachWithoutPhotosHasNoCover` (Daniel, as a guest);
    `lilyUITests/LilyCoachSetupTests+Photos.swift`, `testACoachAddsPhotosMakesOneTheCoverAndRemovesOne` (the row
    naming what the photos are for, "0 of 10", two stand-in pictures added, a carry that changes places only, the
    menu's cover and removal, the count; since the follow-up the carry and "Make it the cover" are proven by
    what the tiles draw, a tile being named by its place: the two pictures' average colours are read first, once
    each has stopped changing (`settledColor(of:)`, since the review: a picture still fading in is not sampled),
    and each tile is then waited for to show the one or the other, `averageColor(of:)` and
    `waitUntil(_:shows:not:)` of `lilyUITests/LilyUITestCase+Photos.swift`; the carry holds 0.3 s since the
    review, over the grid's own hold and well under the system's hold for a menu) and `testAPhotoPickedInTheFlowIsTheNewCoachsCover` (the flow's step, a
    picture marked "Cover", and the new coach's page opening on it). The helpers and the mirrored identifiers are
    in `lilyUITests/LilyUITestCase+Photos.swift`; the earlier walks of the become-a-coach flow pass the new step
    with `passThePhotosStep()`.
  - Read from the code and not confirmed by a run for this entry: `testACoachAddsPhotosMakesOneTheCoverAndRemovesOne`
    waits for a static text `coach-photo-cover` once the first photo is stored and again after the carry, while
    a stored tile ignores its children for accessibility; whether the mark is still found there is for the next
    run of that test to say.
  - Walked by no test: the camera and the system's library page (so neither a pick with unread pictures nor the
    source page leaving a path that moved on), a failed tile's "Try again", VoiceOver's "Move earlier" and "Move
    later", the menu's items being off while the order is held, the cover's bar title coming in as the page
    scrolls, a report sent to its end (a profile photo's is, from a person's profile:
    `lilyUITests/LilyProfileTests+Photo.swift`), VoiceOver's report action on the circle, a circle of initials or
    the coach's own offering no hold menu, the page read again once the report sheet goes, and a coach's page or
    editor against a backend that takes no photos. The
    carry gesture is checked on the simulator only.

- **2026-12-26**: `lilyUITests/LilyCoachReviewTests.swift` (the reviews walk, run with the step's checks).

- **2026-12-26, the review's low bucket (LA3): written, compiled, not run, not seen on a simulator.**
  - One of each, with every call site's children, modifiers, tokens and identifiers as they were:
    `View.asks(_:in:confirm:)`, the centred question of seven alerts (`lily/Features/Coaches/Views/QuestionAlert.swift:asks`);
    `EmptyStateView.loadFailed(for:retry:)` and `loadFailed(titled:retry:)` (`lily/Features/Coaches/Views/LoadFailedState.swift:loadFailed`);
    `SessionLinkCard` behind `CoachingRecentRowView` and `ProposalToAnswerRow`
    (`lily/Features/Coaches/Views/SessionLinkCard.swift:SessionLinkCard`); `CaptionedTextArea` behind five fields,
    with `caption`, `focus` and `beside` for what differed (`lily/Features/Coaches/Views/CaptionedTextArea.swift:CaptionedTextArea`);
    `InitialsBeside` with `size` and `photo`, used by `RequestSentPage`, `SessionPageHeader` and `CoachCard` too
    (`lily/Features/Coaches/Views/InitialsBeside.swift:InitialsBeside`); `CoachPhotoSource` behind the two
    library-or-camera pages (`lily/Features/Coaches/Views/CoachPhotoSource.swift:CoachPhotoSource`);
    `View.taskWhileActive(for:_:)` for the six pages that read on a return
    (`lily/Features/Coaches/Views/ActiveTask.swift:taskWhileActive`).
  - `CoachPhotoGrid` moves its tiles for a new order, a removal or a landed upload only where `\.motion` allows;
    its `onAdd` speaks `CoachPhotoStep` (the view's `PhotoSource` is gone). `CoachRatingSummary`'s two numbers pass
    `AppLocale.locale`. `CoachingToolChips.init()` is gone. `CoachPageBar.onGuestAsk` hands a `CoachGuestAsk`.
    `MySessionsView.actions(for:)` switches on `Booking.cardFoot(now:)`; `SessionPageView`'s questions are
    `SessionConfirmation.question(as:)`.
  - Verification: none of its own (views); `lilyUITests/LilyCoachesTests.testACoachsPageShowsPricesAndReviews`
    finds `coach-map` on a coach with a venue.
