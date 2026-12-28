The contract of `lily/Features/Coaches/ViewModels` as it stood on 2026-12-26: an append-only history kept for its reasons and dates; superseded entries are NOT marked reliably.
The present contract is `docs/egm/lily/Features/Coaches/ViewModels/EGM.md`, with its parts beside it.

# Coaches: ViewModels

Source: `lily/Features/Coaches/ViewModels/`

## Overview

The twenty view models of the Coaches screens (three since 2026-12-06, slice Y2 of the
coaches plan; two more since 2026-12-07, slice Y3, booking and My sessions; four more since 2026-12-07, slice
Y4, the coach's side; one more since 2026-12-07, slice Y5, the review of a session; two more since 2026-12-11,
a session's own page and Home's next session; three more since 2026-12-11 (Phase 2), the page a sent
request's sheet turns into, the sheet a coach approves a request on and the share sheet of a coach's page,
twelve until then; two more since 2026-12-12 (Phase 3), the page where a session's new time is picked and the
sheet a coach writes a finished session's notes on, fifteen until then; three more since 2026-12-12 (Phase 4,
session packs), the sheet a pack is asked for on, "My packs" on My sessions and the packs on the Coaching pane,
seventeen until then), nineteen of them `@Observable final
class`es and `HomeNextSessionViewModel` a plain `final class` that holds no state of its own, and beside them,
since 2026-12-12 (Phase 3), `CoachPaneCounts`, a plain `struct` of two references (three since Phase 4, the
same day: the caller's packs store is the third) that counts what waits on
each pane for the panes' titles, and, since 2026-12-12 (Phase 4), `CoachingPaneReads`, a plain `struct` of three
references that runs the Coaching pane's reads as one look,
all without an isolation annotation and so main-actor isolated under the app target's default.
`CoachListViewModel` (with its `+Filter` file) drives Find: the listed coaches as the backend ranks them around the
user, narrowed on the device by the search field and the filter; `ShellLists` owns it for the app's lifetime
([`../../Shell/Services/EGM.md`](../../Shell/Services/EGM.md)), it starts from the last answer kept on the device
and reloads on the lists' shared rules (`ContentFreshness`), on the coach-changes counter and when the filter names
another sport, the one criterion the backend applies. `CoachPageViewModel` owns a coach's page: the opener's copy
of the coach first, then the backend's answer with the first page of reviews beside it, what the pinned bar offers
(the chat, the booking) and the direct conversation with the coach; since 2026-12-07 (slice Y5) it also says
which finished session of the caller with this coach is still to be reviewed, read from the bookings store, and
whether the caller may report a review; since 2026-12-11 (Phase 2) it also hands out the link to the page
(`shareLink`), once a coach whose account is not gone is on screen, and hands the conversation it opens to an
`onConversation` closure, which the composition root pushes on the Coaches path (until then it kept the
conversation for its view to push). `CoachReviewsViewModel` pages every review
of a coach, starting from
what the page had already loaded; since slice Y5 it starts over when anything of coaches changed and reads the
coach again with the first page, so the rating over the list is that of the reviews listed.
`CoachScheduleViewModel` (2026-12-07) owns the schedule
page of one coach: which offer and which week of the device's calendar are on screen, the starts of that pair
as a `WeekGrid`, kept per offer and week while the screen lives, the start the caller chose and the request for
it, which it sends; since slice Y5 it reads the coach again when anything of coaches changed, and lets the choice
and the request go when the chosen offer's length or price is no longer what the screen showed. Since
2026-12-11 (Phase 2) a request that went through keeps its sheet, which then shows `sent`, a
`RequestSentModel`; the caller is led on when that sheet closes, once, and nothing read meanwhile closes the
sheet or the page under it (until then the sheet closed and the caller was led on at once). Since 2026-12-12
(Phase 3) it conforms to `CoachStartsPicking` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)): its week of
starts is drawn by the one picker the page of a session's new time draws its own with (`CoachStartsPicker`,
[`../Views/EGM.md`](../Views/EGM.md)), and what both pages ask of a week (which weeks lie around it, whose
clock its times are on) is `WeekSpan`'s ([`../Models/EGM.md`](../Models/EGM.md)); the page's rules did not
change.
`MySessionsViewModel` (2026-12-07) lays the caller's bookings out as an agenda over the
bookings store and cancels one; since 2026-12-10 it also offers the cards' coaches to the fetch-ahead
(`CoachPreloading`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md)), and Find's list and a coach's page fill the
session's `CoachCache`, which a page whose opener holds no copy of the coach starts from; since 2026-12-11 it
also says where a card leads: the session's own page and the conversation with its coach, both pushed on the
Coaches path. Since 2026-12-12 (Phase 3) the agenda it builds also names what the caller must answer, the new
times their coaches proposed (`SessionsAgenda.toAnswer`, [`../Models/EGM.md`](../Models/EGM.md)); the view
model itself did not change. `CoachReviewViewModel` (2026-12-07, slice Y5) is the review of one finished
session behind the review sheet: the stars, up to four tags, an optional text and the one post; the sheet
starts as the question and the first star makes it the form. `CoachProfileEditor` (2026-12-07, slice Y4) holds
the caller's coach profile as
a `CoachDraft`, the one model behind every screen that edits it: the become-a-coach flow fills a new one and
sends it from its last step; behind the dashboard an offer's and a rule's editor save their one edit at once and the
coach profile page sends the draft with its own Save. Since 2026-12-08 (slice Y7) the draft also carries the
name the coach is listed under, which is the account's display name and no part of the coach's route: the
editor fills the field from the profile and, before it sends the whole draft, writes a name the profile does
not hold through the profile's one rename (`DisplayNaming`,
[`../../Profile/Interfaces/EGM.md`](../../Profile/Interfaces/EGM.md)).
`CoachWizardModel` (2026-12-07) is the become-a-coach
flow's state behind the shared wizard chrome (`WizardControlling` with `CoachWizardStep` as its step,
[`../../Create/Interfaces/EGM.md`](../../Create/Interfaces/EGM.md)): the seven steps (five until 2026-12-11),
the path of entered pages, the gate on Next, the dirty flag behind the discard question, the submit on the last
step and, since 2026-12-11, the end the flow stands on once the coach is stored; its draft is its editor's.
Since 2026-12-11 (Phase 2) it keeps the coach the flow stored (`storedCoach`) and hands out the link to that
coach's page for the end's share row (`shareLink`), and its place step holds Next while the draft's meeting
point is too long.
`CoachingDashboardViewModel` (2026-12-07) owns the Coaching pane: the coach's side of the bookings, read when
the pane shows and, since 2026-12-11, ahead of that for the count in the pane's title, then again once the list
is stale by the lists' shared rules (`ContentFreshness`) or anything of coaches changed, one request at a time
(`SingleFlight`); laid out as a `CoachingAgenda` at a moment the view names, on one calendar, the device's on
the coach's own clock; with the approve, the decline and the cancel of one and the chat with whoever booked
(since 2026-12-11 these in the `+Answers` file). Since 2026-12-11 (Phase 2) Approve on a card raises the
invitation's sheet (`inviting`) wherever the person who booked can be written to, and the sheet's approval,
with the coach's message or without one, runs through the pane's own write; where they cannot be written to,
Approve approves at once, as before. Since 2026-12-12 (Phase 3) what is to answer on the pane is the requests
and the new times clients proposed (`CoachingAgenda.proposals`), which the title counts too; a proposed time is
answered on the session's own page, never on the pane; the agenda also carries the confirmed sessions that are
over (`CoachingAgenda.recent`, "Recent sessions": the way to a finished session's page and its notes,
[`../Models/EGM.md`](../Models/EGM.md)); and a write made on another screen for a booking the caller coaches
(a new time answered on the session's page, the notes written there) shows on the pane at once: its answer,
kept by `CoachSideAnswers` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), stands in for the list's older
copy until the list is read again. `CoachingScheduleViewModel` (2026-12-07)
owns the coach's own schedule page: one week of the device's calendar as a `WeekGrid` of half hours, kept per
week while the screen lives, a tap that opens or closes a half hour on its date and the return of a day's own
hours to the general ones; since 2026-12-12 (Phase 3) a half hour a proposed new time holds is no toggle, and a
tap on it leads to the booking it is proposed for, as a requested one leads to its request.
`SessionPageViewModel` (2026-12-11) owns a session's own page, for the person who
booked and for the coach: it draws at once the booking its opener or the caller's bookings hold, reads `GET
/api/bookings/{id}` behind that once per change to anything of coaches,
(since 2026-12-18, the fixes before the merge, also once each time the app comes back to the page from the background)
says what the page offers at the
minute its view names (the grid's actions, "Where it stands", the coach's two answers, the cancel) and sends
the cancel, the approval and the decline; since 2026-12-11 (Phase 2) its Approve raises the invitation's sheet
as the pane's does (`inviting`), and the conversation with the other side is handed to an `onConversation`
closure, which the composition root pushes on the Coaches path (until then the model kept it for its view to
push). Since 2026-12-12 (Phase 3) the page also carries a new time for the session: "New time" for a side
that may propose one hands the booking on to the page of free starts (`onNewTime`, a `NewTimeDestination`
with the way back to this page); a proposal that stands is read as the caller's side reads it
(`proposedTime(at:)`), accepted at the tap, declined or taken back after a question, the accept and the
decline naming the proposal the page's copy carries (`proposalId`, sent by the writer); the booking as the
page of starts leaves it is taken at once, before any read (`take(_:)`); and a withdrawal the other side's
accept overtook is told in one line (`saysNewTimeWasTaken(at:)`). The way to the page of starts, the card
and its answers stand in the extension file `SessionPageViewModel+NewTime`, the writes that ask first, and
the cancel, in `SessionPageViewModel+Confirmations`. The coach's notes are no member of this model: the
page's section reads them off `booking` and raises a sheet of its own ([`../Views/EGM.md`](../Views/EGM.md)).
`HomeNextSessionViewModel` (2026-12-11) is Home's card of the
caller's next confirmed session, read from the bookings store at the moment Home names: it opens the session's
page on the Coaches tab, over My sessions, and the conversation with the coach on Home's own stack.
`RequestSentModel` (2026-12-11, Phase 2) is what a session request's sheet shows once the request went
through: the booking as it now waits and "Say hello", a first message to the coach, as one of three ready
lines (`HelloLine`, [`../Models/EGM.md`](../Models/EGM.md)) or as words typed in a field, each sent as one
ordinary chat message through `SessionMessaging`; one message at a time, and none for as long as the backend
asked after one it refused as one too many. `ApproveInviteViewModel` (2026-12-11, Phase 2) is the sheet a
coach approves a request on: its field opens on the invitation composed for the request (`ApproveInvitation`,
[`../Models/EGM.md`](../Models/EGM.md): one generated line, then the coach's usual text as the own-coach
store holds it), its two buttons approve through the screen that raised it, with the field's text or without
a message, and after an approval that landed, with its switch on, what the coach wrote beyond the line for
this person is saved as their usual text, or a stored one they left nothing of is removed.
`CoachShareViewModel` (2026-12-11, Phase 2) is the share sheet of a coach's page: whose page, its link
(`CoachShareLink`, [`../Models/EGM.md`](../Models/EGM.md)), the link as a QR code drawn once on the device,
and Copy, which says so for a moment; it asks the network for nothing.
`NewTimeViewModel` (2026-12-12, Phase 3) is the page where another start is picked for a session, pushed over
the session's own page: the starts this booking could move to (`BookingRepository.moveSlots`, `GET
/api/bookings/{id}/slots`: the booking's own read, never the public slots a new request picks from), a week
of the device's calendar at a time from the week the session stands in, the one choice, and the proposal,
sent through the booking writer by the one tap on the page's bar; the page is left for the session's own,
with the booking as it then stands, once the proposal landed or the booking can take no new time any more or
is gone, and stays, its starts read again, after any other refusal. `SessionNotesViewModel` (2026-12-12,
Phase 3) is the sheet a coach writes a finished session's notes on: a `SessionNotesDraft` that opens on the
notes the booking carries, Save once the draft is valid and says something new, Remove notes after a
question, both through the booking writer, and the answer handed to the section that raised the sheet
(`SessionNotesWrite`, [`../Models/EGM.md`](../Models/EGM.md)). `CoachPaneCounts` (2026-12-12, Phase 3) is
what the Coaches root reads its panes' titles from ("My sessions · 1", "Coaching · 3"): how many things wait
for the caller's answer on each pane at the minute the root names, read off the caller's bookings in their
store and the Coaching pane's own list, with nothing asked of the backend. Every
dependency is a protocol (`CoachRepository`, `MyCoachRepository`,
`BookingRepository`, `CoachProfileStore`, `IdentityProvider`, `LocationService`, `GeocodingService`,
`CoachFilterStore`, `ListSnapshotStore`, `ConversationStarting`, `InteractionRecorder`, `BookingWriting`,
`BookingsStore`, `DisplayNaming`, `Logging`, since 2026-12-11 `SessionMessaging`, the conversation a
session's card or page offers, [`../Interfaces/EGM.md`](../Interfaces/EGM.md), since 2026-12-11
(Phase 2) `Pasteboard`, `lily/Core/System/Interfaces/Pasteboard.swift`, and, since 2026-12-12 (Phase 3),
`CoachSideAnswers`, what the writes of other screens answered for the coach's side, which the Coaching pane
takes as an optional) or a shared object
(`ChangeTracker`, `ErrorCenter` and, since 2026-12-11, `AppNavigation`, which `MySessionsViewModel` and
`HomeNextSessionViewModel` open their pages on);
`CoachWizardModel` takes
a class of this directory, its `CoachProfileEditor` (alone in that until 2026-12-12 (Phase 3), since when
`CoachPaneCounts` takes one too, the `CoachingDashboardViewModel` whose list it counts), and since 2026-12-11
an optional `NotificationsViewModel`
(`lily/Features/Profile/ViewModels/NotificationsViewModel.swift`), the permission its end offers, and
`CoachReviewViewModel` a value of the feature's models,
the `SessionTimeFormat` its session line is worded with. Since 2026-12-11 (Phase 2) `CoachScheduleViewModel`
makes a class of this directory itself, the `RequestSentModel` of a request that went through;
`ApproveInviteViewModel` takes the approval as a closure, the write of the screen that raised it; and
`CoachShareViewModel` makes its own `MomentaryFlag` (`lily/Core/Concurrency/MomentaryFlag.swift`) over an
injected `Sleep` and takes the drawing of the QR code as an optional closure. Since 2026-12-12 (Phase 3)
`NewTimeViewModel` takes a value of the feature's models, the `NewTimeDestination` it was pushed with, and
where it leads when it leaves as a closure (`onLeave`); `SessionNotesViewModel` takes where a write's answer
goes as a closure (`onWritten`); `SessionPageViewModel` takes where the page of free starts goes as a closure
(`onNewTime`) and makes the `SessionHandOver` that page hands the booking back by, which holds the session's
page weakly ([`../Models/EGM.md`](../Models/EGM.md)). None of the three knows the navigation. Bookings are
written only
through `BookingWriting`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), which repeats, reads back, reports and tells the store and
the sibling screens: the two view models of slice Y3 send a request and a cancel, `CoachingDashboardViewModel`
the coach's approve, decline and cancel, since 2026-12-07 (slice Y5) `CoachReviewViewModel` the review of a
session and, since 2026-12-11, `SessionPageViewModel` either side's cancel and the coach's two answers. Since
2026-12-11 (Phase 2) an approval carries the coach's message or none (`approve(_:message:)`), and
`ApproveInviteViewModel` writes no booking itself. Since 2026-12-12 (Phase 3) `NewTimeViewModel` sends the
proposal of a new time (`propose(_:startsAt:)`), `SessionPageViewModel` its accept, its decline and its
withdrawal (`acceptProposal(_:)`, `declineProposal(_:)`, `withdrawProposal(_:)`) and `SessionNotesViewModel`
the save and the removal of the notes (`saveNotes(_:_:)`, `removeNotes(_:)`); the writer the composition root
hands every screen is the one that also keeps what a write answered for the coach's side
(`CoachSideBookingWriter`, [`../Implementations/EGM.md`](../Implementations/EGM.md)). The
caller's coach and a date's hours are written only through
`CoachProfileStore` ([`../State/EGM.md`](../State/EGM.md)), which does the same for them: `CoachProfileEditor`
saves the coach, `CoachingScheduleViewModel` sets and resets a date's hours and, since 2026-12-11 (Phase 2),
`ApproveInviteViewModel` saves or removes the usual invitation (`saveInvitation(_:)`). A first message to a
coach goes only through `SessionMessaging.send(_:about:as:)` ([`../Services/EGM.md`](../Services/EGM.md)),
which opens the conversation, sends and reports a failure: `RequestSentModel` is its one caller here. The
account's name is written only
through `DisplayNaming.rename(to:)`, the profile's own write; a rename that failed is reported by
`CoachProfileEditor` itself, since no store stands between them. A review is reported through the
groups' report flow ([`../../Groups/Models/EGM.md`](../../Groups/Models/EGM.md)), not from here: the two review
lists only say who may report one. The values they hold are in
[`../Models/EGM.md`](../Models/EGM.md), the screens in [`../Views/EGM.md`](../Views/EGM.md), the factories in
`lily/App/AppDependencies+Coaches.swift` and, since 2026-12-11 (Phase 2), those of the invitation's sheet and
the share sheet in `lily/App/AppDependencies+ApproveInvite.swift` and `lily/App/AppDependencies+CoachShare.swift`;
since 2026-12-12 (Phase 3) those of the page of free starts, the notes' sheet, and the Coaching pane with the
panes' counts in `lily/App/AppDependencies+NewTime.swift`, `lily/App/AppDependencies+SessionNotes.swift` and
`lily/App/AppDependencies+CoachingPane.swift`
([`../../../App/EGM.md`](../../../App/EGM.md)).

The review-fix pass of 2026-12-07 (slice Y6a) changed seven of them, and the directory then held thirteen files
(sixteen since 2026-12-11, nineteen since Phase 2 of that day, twenty-four since 2026-12-12, Phase 3):
three types keep part of themselves in an extension file with no stored property (`CoachListViewModel+Filter`,
and new in that pass `CoachScheduleViewModel+Request` and `CoachingScheduleViewModel+Cells`), since
2026-12-11 a fourth, `CoachingDashboardViewModel+Answers`, and since 2026-12-12 (Phase 3) a fifth,
`SessionPageViewModel`, in two (`SessionPageViewModel+Confirmations` and `SessionPageViewModel+NewTime`). In
short, with the
detail under Invariants: Find's load is the list's own task, which a second caller joins and which goes on until
the list is the one the filter names; a coach's page stops reading once the coach is gone, records its view
itself and says when its reviews failed; the schedule page, refused because the offer or the coach is gone,
reads the coach once and shows what they offer now or closes; the Coaching pane hands the conversation it opened
to the Coaches stack's path and stamps a write's answer only when nothing else changed meanwhile; the coach's
own schedule page runs every read and write through one queue and takes a tap only on a week that is current;
the profile editor creates through the store's guarded create, and the flow leads a caller who is a coach
already on to their coach. The close-out (slice Y6b) added one thing here: `CoachWizardModel` keeps what is
typed on its pushed offer and rule editors while their entry stands on the path, so a width change that makes
the pages again loses nothing.

Slice Y7 (2026-12-08) changed two of them, `CoachProfileEditor` and `CoachWizardModel`: a coach is listed under
a real name. In short, with the detail under Invariants: the editor's draft carries the name, filled from the
profile and judged first among the issues; a save of the whole draft answers a `CoachSaveOutcome`
([`../Models/EGM.md`](../Models/EGM.md)) instead of an optional coach, and renames the account before the coach
is saved when the typed name is not the one the profile holds, for a new coach only once the backend has
answered that the caller is none; a create for a caller who is a coach already answers `.existing` with that
coach, which the flow leads on to with nothing written, the name included; a save the backend refuses for want
of a name tells the profile its name is unset and empties a name field nobody touched; the flow, sent back so,
stands on the about page, which holds the field, and a name the profile filled in is no edit to ask about on
Cancel.

Phase 1 of the coaches' second round (2026-12-11: doors, sessions, contact) changed four of them and added two.
In short, with the detail under Invariants: the become-a-coach flow walks seven steps, sends its draft from the
last one, a look at what players will see, and then stands on an end of its own until the caller leaves it
(`isDone` now says the coach is stored, `isLeaving` that the shell goes); the Coaching pane is a function of
its list and a moment the view names, on one calendar, is read ahead for the count in its title, one request
at a time and by the lists' freshness rules, and opens its chats through `SessionMessaging`; My sessions says
where its cards lead, the session's own page and the conversation with its coach, on the Coaches path; a
coach's page keeps no conversation flag of its own, since the starter opens one at a time; a session has a page
of its own (`SessionPageViewModel`), and Home a card of the next one (`HomeNextSessionViewModel`).

Phase 2 of that round (2026-12-11: request sent, approve and invite, the meeting point, a coach's page passed
on) changed five of them and added three. In short, with the detail under Invariants: a request that went
through keeps its sheet, which says so and offers "Say hello" (`RequestSentModel`), and the schedule page
leads the caller on when that sheet closes, exactly once, Done and the swipe being refused while a first
message is on its way; Approve on the Coaching pane and on a session's page raises the invitation's sheet
(`ApproveInviteViewModel`) where the person who booked can be written to and approves at once where they
cannot, the approval going out first and the usual text being saved only after it landed; a coach's page and
a session's page hand the conversation they open to `onConversation`, as the Coaching pane does, so the chat
is a page on the Coaches path and a landing on a page its own chat covers lands anew; a coach's page and the
flow's end hand out the page's link, and the share sheet copies it (`CoachShareViewModel`). The meeting point
has no member
in this directory: it is a field of the `CoachDraft` the profile editor holds and of the `Coach` and the
`Booking` the pages hold ([`../Models/EGM.md`](../Models/EGM.md)), so the editor's issues, its saves and the
flow's gate carry it with no code of their own here.

Phase 3 of that round (2026-12-12: propose a new time, session notes and homework) changed four of them
(`SessionPageViewModel`, `CoachingDashboardViewModel`, `CoachingScheduleViewModel` with its `+Cells` file and
`CoachScheduleViewModel` with its `+Request` file) and added two, and `CoachPaneCounts` beside them. In
short, with the detail under Invariants: a session's new time is picked on a page of
its own (`NewTimeViewModel`) that reads the booking's own starts, where the session's own half hours are free
and the start it has is never one to pick, and proposes the one chosen start; a proposal that landed, and a
refusal after which the booking can take no new time any more or is gone, leave that page for the session's
own with the booking as it stands, while a start somebody took meanwhile keeps the page and reads its starts
again; the session's page takes the booking handed back at once and drops a read sent before it; Accept asks
nothing, Decline and Withdraw ask first, and all three go the page's one write path, so a refusal
(`PROPOSAL_NOT_FOUND` when the proposal on the card no longer stands) was reported by the writer and the page
reads the booking again quietly; a withdrawal that finds the time accepted shows the session where it moved
and says so in one line, until the booking changes again; the notes' sheet (`SessionNotesViewModel`) saves
and removes through the writer, one write at a time, keeps its draft after a refusal and hands a landed
write's answer to the page's section, which draws it while the page's own copy is behind it; the panes'
titles count what waits for the caller (`CoachPaneCounts`), read off lists that are held already and judged
at the minute the root names; the Coaching pane's "To answer" and its title count the new times clients
proposed beside the requests, and the pane shows at once what another screen's write answered for a booking
the caller coaches; on the coach's schedule a half hour a proposed time holds is no toggle and leads to its
booking; and the booking page's week of starts is drawn by the picker it shares with the page of a new time
(`CoachStartsPicking`).

Since 2026-12-12 (Phase 4 of that round: session packs, the owner's "session packets, like 5, 10 sessions with
possible discount"; a pack is an agreement and a count, never a payment) the directory has three more view
models, one more plain `struct` and one more extension file, and six of the older files changed
(`ApproveInviteViewModel`, `CoachPageViewModel`, `CoachPaneCounts`, `CoachScheduleViewModel` with its
`+Request` file and `CoachingDashboardViewModel`). None of them holds a list of packs: the caller's packs on
both sides live in the packs store (`PacksStore`, `MyPacksStore` in the app,
[`../Interfaces/EGM.md`](../Interfaces/EGM.md), [`../State/EGM.md`](../State/EGM.md)), every pack write goes
through the pack writer (`PackWriting`, [`../Implementations/EGM.md`](../Implementations/EGM.md)), which
reports a failure, puts the answer into the store and records the change, and a session is booked from a
pack through the booking writer as any session is (`BookingRequest.packID`,
[`../Models/EGM.md`](../Models/EGM.md)). In short, with the detail under Invariants:

- **The person who books.** `PackRequestViewModel` is "Get a pack": one request for one of an offer's packs,
  sent under the id the device keeps for that coach, offer and pack (`PackRequestKeeping`), so a repeat after a
  lost answer, on this sheet or a later one, finds the stored pack; once the pack is in hand the sheet turns
  into "Request sent" and its closing leads on once, as a booking request's does. `MyPacksViewModel` is "My
  packs" on My sessions: the approved packs, then the requests that wait, Close and Withdraw each after a
  question, and "Book a session", which pushes the schedule of the pack's coach with the pack's offer chosen.
  `CoachScheduleViewModel` (`+Pack`) reads the caller's packs beside the starts, quietly, and takes a session
  of an offer they hold a pack of from that pack by default, with the switch "Pay for this one instead"; a
  request is not sent while that read is out. `CoachPageViewModel.packs` offers a pack to whom a booking is
  offered.
- **The coach.** `CoachingPacksViewModel` is the packs on the Coaching pane: the requests under "To answer"
  with Approve and Decline, the approved packs under "Packs" with Close, read off the coach's side of the
  store. `CoachingPaneReads` runs the pane's reads (the bookings, the packs, and for a refresh the own coach)
  as one look that tells one failure. `CoachPaneCounts` adds the pack requests to the Coaching title's number,
  and `ApproveInviteViewModel.offerLine` words a session taken from a pack as one, with no price.

What is left open here on purpose, each stated where its rule is under Invariants: "Book a session" on the
card of a newer pack books from the caller's oldest bookable pack of that offer; a request whose answer was
lost keeps its booking id when "Pay for this one instead" is flipped; and a failed read of the packs on the
Coaching pane, hidden behind a failed read of the bookings, is told only at the first look the bookings
answer.

The corrections round (2026-12-13, the owner's thirteen points after trying coaching round two on a phone)
changed five things here; where a sentence above says otherwise, the dated bullets under Interface,
Invariants and Side Effects are the truth. The weeks of the booking page and of the New time page lie side by
side as pages (`weeks`, `state(of:)`, `show(_:)`), the week after the one on screen is read with it or as
soon as it is the next, the choice stays while its week is off screen, and the reads are the view models'
own, one at a time (`StartsFlight`, the `+Starts` files). A request's withdrawal asks first, on a card and
on the session's page, as a confirmed session's cancel does. A card of the Coaching pane opens its session
wherever it is tapped (`CoachingDashboardViewModel.open(_:)`), and My sessions keeps "Called off" and "Past"
folded until the caller opens one. The coach's place is an area with an optional venue: the editor names the
area for the coach (`CoachProfileEditor+Area`), a page says roughly where a coach without a venue works
(`CoachPageArea`, a new `@Observable final class` beside the view models), and such a coach's distance is
said no finer than the spot is kept. The bar's share of a coach's page is one value from the opener's copy
to the answer (`CoachPageViewModel.share`). Open on purpose: whether the folds should start open when
nothing else stands on the pane.
The round's last wave (2026-12-15, after the second-look reviews; `docs/notes/coaches.md`, same date) changed
what four models do and added no type. A cancel's question holds for the booking it named: `MySessionsViewModel`
and `SessionPageViewModel` send the cancel only while the booking still stands as it stood when asked
(`Booking.standsAs(_:)`), and otherwise put the question again in the words of what the booking now is, or
drop it.
(Superseded in part 2026-12-18, the fixes before the merge: the question is put again only where its words change, a
request that became a session; a session that only moved in time drops it with a word to the caller. The paragraph of
that date below.)
On the two pages of starts a tap never keeps a start the newest answer holds as taken. The schedule
page's landing never waits for a sheet's word that cannot come.
(Superseded 2026-12-16, the improvements round: the landing is no longer the page's; the paragraph below.)
And the area's search field does not keep the
last area's name after a save that answered before the geocoder.
The improvements round (2026-12-15 and 2026-12-16; `docs/notes/coaches.md`, same dates) changed two things here.
`MySessionsViewModel.foldedCards(in:)` names the cards the folding sections draw, so the pane's column settles
on a fold that is opened, closed, shown longer or shorter. And the sheet of a request is no longer the schedule
page's or the coach's page's: `CoachScheduleViewModel` and `PackRequestViewModel` hand it to a host above the
tab's stack (`RequestSheetRaising`, `PackSheetRaising`, [`../Interfaces/EGM.md`](../Interfaces/EGM.md);
`RequestSheetHost`, [`../State/EGM.md`](../State/EGM.md)), which leads the caller on under the sheet;
`onBooked`, `onDone` and everything that waited for a sheet to go are gone from both.
The fixes before the merge (2026-12-18, what the review of everything `main` lacked found; `docs/notes/coaches.md`,
the section of that date) changed what nine models do, added two files and no model. Where a sentence above says
otherwise, the items of that date at the end of Interface, Invariants and Side Effects are the truth. Three rules,
each with one mechanism. A screen that an answer opens after a wait belongs to whoever asked, where they asked:
`CoachPageViewModel`, `SessionPageViewModel`, `MySessionsViewModel`, `MyPacksViewModel`, `CoachingDashboardViewModel`
and `HomeNextSessionViewModel` take the caller's place before the wait and open nothing unless it still stands
(`PlaceKeeping`, [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)); a model built without the
shell's keeper holds `NoPlace` and opens nothing. A write that is the caller's word on a booking (a cancel, a decline,
an approval, an answer to a proposed time) is sent only on a copy no older than the app's last return from the
background, which is read first where it is older, and only while the booking still stands as the caller saw it:
`SessionPageViewModel.write(for:about:_:)`, `MySessionsViewModel.cancel(_:)` and the Coaching pane's
`give(_:while:_:)` all ask `BookingWordGating` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)); the session's page
also reads once on each return, and a cancel's question is put again only where its words change. And a request is one
tap's: `CoachScheduleViewModel` begins none while one is out, reads the caller's packs first where they have not
answered, sends the request that was tapped or none, and asks anew under an id of its own where the earlier sending
has ended; `PackRequestViewModel` asks for nothing where the pack turns out to be the caller's already and has the
sheet say so. Beside these, `CoachingDashboardViewModel.paneLeft()` takes down what the pane presents when the pane
leaves, and `CoachWizardModel.finish(_:)` leads each of the end's two ways itself. The new files are
`CoachingDashboardViewModel+Agenda.swift` and `SessionPageViewModel+Offers.swift`, members moved out of their main
files. Left open on purpose: a sheet other than the profile's is no part of a place, so a conversation asked for
before a sheet was raised opens under it; and packs read earlier in the launch, made stale since and failing quietly,
still let a request go out at the price.

Photos (2026-12-22; `docs/notes/photos.md`) added two files, 38 in all, and changed two: `CoachPhotosModel.swift`
and `CoachPhotosModel+Queue.swift`, the extension that holds the upload queue (the pictures on their way: each
prepared once, uploaded once and then added). `CoachPhotosModel` is a coach's photos
while they are managed: the stored ones in their order, and the pictures on their way in, one upload at a time so
they land in the order they were picked; a picture is prepared, uploaded and then added to the coach, and a
failure leaves its tile offering another try. On the coach's own page each landing is the store's, and so are the
order and the removals. In the become-a-coach flow there is no coach yet: uploads wait as ready tiles and are
added once the coach is stored. What is on its way belongs to the caller who picked it: it goes when the session
ends or the flow is left. `CoachWizardModel` holds such a model where the backend takes photos, walks one more
step for it, neither leaves that step nor sends anything while a picture is still going up, adds the flow's
pictures to the coach it stored, and gives them up when the flow is left without one. `CoachPageViewModel` says
whether the caller may report a photo of the page's coach.

## Interface

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.init]`:
  `init(repository: any CoachRepository, identity: any IdentityProvider, locationService: any LocationService,
  changes: ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, currencyCode: @escaping () -> String, now:
  @escaping () -> Date = { .now }, sleep: @escaping Sleep = systemSleep, filterStore: any CoachFilterStore =
  NoOpCoachFilterStore(), snapshots: any ListSnapshotStore = NoOpListSnapshotStore(), cache: any CoachCache =
  NoOpCoachCache())` (`cache` since 2026-12-10); reads the stored filter and
  the snapshot under `ListSnapshotKey(list: AppConfig.Lists.coachesSnapshot, userID: identity.currentUserID)`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.coaches]`: state `private(set)
  coaches: [Coach]`, `private(set) filter: CoachFilter`, `var query = ""` (what is typed in the search field,
  never sent), `private(set) isLoading`, `private(set) userLocation: Coordinate?`, `private(set) contentSport:
  EventType?` (the sport `coaches` was asked for), `private(set) startedFromSnapshot` (not observed),
  `private(set) freshness = ContentFreshness.standard`. `identity`, `changes`, `logger`, `now` and `currencyCode`
  are internal `let`s for the `+Filter` file; `repository`, `locationService`, `errorCenter`, `sleep`,
  `filterStore`, `snapshots`, `attemptedSport`, `loadGeneration` and, since 2026-12-07 (slice Y6a), `loadRun:
  Task<Void, Never>?` (the run of loads in flight, not observed) are private, as is the nested `Snapshot:
  Codable { sport: EventType?; coaches: [Coach] }` the device keeps between launches.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale]`: `loadIfStale()
  async`, `load() async` (pull to refresh), `loadIfStaleNearTheUser() async` (the tab's load: the position first,
  then the list), `loadUserLocation() async`, `updateFilter(_ change: (inout CoachFilter) -> Void)`, `replace(_
  coach: Coach)`, `clear()`, `distanceText(for coach: Coach) -> String?`, `stalenessReason: String?`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches]`: computed
  `visibleCoaches: [Coach]`, `isInitialLoad`, `loadFailed`, `awaitsAnswerForSport`, `state: CoachFindState`,
  `priceScale: CoachPriceScale?`, `priceCurrencyCode: String` (2026-12-07, slice Y6a); `clearFilter()`,
  `showEverything()`, `filterPanelOpened()`. The file holds no stored property.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.init]`: `init(destination:
  CoachDestination, repository: any CoachRepository, bookings: any BookingsStore, identity: any IdentityProvider,
  conversations: any ConversationStarting, changes: ChangeTracker, errorCenter: ErrorCenter, recorder: any
  InteractionRecorder, logger: any Logging, now: @escaping () -> Date = { .now }, cache: any CoachCache =
  NoOpCoachCache(), onChange: @escaping @MainActor (Coach) -> Void = { _ in }, onConversation: @escaping
  (SportGroup) -> Void = { _ in })` (`cache` since 2026-12-10; `onConversation` since 2026-12-11 (Phase 2):
  where the conversation with the coach goes; since 2026-12-13 also `geocoder: any GeocodingService =
  MockGeocodingService()`, between `cache` and `onChange`, which the initializer hands with the cache and
  the logger to the page's `CoachPageArea`); the initializer reads nothing:
  `coach` is computed. `bookings` (2026-12-07, slice Y5) is the
  caller's bookings store, private like every other collaborator.
  (Since 2026-12-18, the fixes before the merge: one more parameter, `places: (any PlaceKeeping)? = nil`, between
  `onChange` and `onConversation`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.coach]`: state `destination`,
  `private(set) isGone`, `private(set) reviews:
  [CoachReview]`, `private(set) hasLoadedReviews`, `private(set) reviewsFailed` (2026-12-07, slice Y6a).
  There is no `openedConversation` any more (until 2026-12-11 (Phase 2) a plain `var`, the conversation
  whose chat the view pushed by item and SwiftUI cleared on Back): the model hands the conversation to
  `onConversation` and holds none; nor the flag `private(set) isStartingConversation` that
  stood before it (removed 2026-12-11: the starter drops a second tap itself, see `message` under
  Invariants). Computed `coach: Coach?` and `loadFailed: Bool`
  (both stored until 2026-12-10; the page's own copy and whether its read failed are private), `coachID`,
  `title`, `isOwnPage`, `chat:
  CoachPageOffer`, `booking: CoachPageOffer`, `shownReviews`, `reviewsDestination: CoachReviewsDestination?` and,
  since 2026-12-10, `intro: CoachIntro?` and `state: ListState`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.intro`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.state`]; since 2026-12-11
  (Phase 2) `shareLink: URL?`, the link to this page for the bar's share
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.shareLink`];
  `load() async`, `message() async` and, since 2026-12-10, `retry() async`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.retry`]. Since 2026-12-07
  (slice Y5): computed `sessionToReview: Booking?` and
  `canReport(_ review: CoachReview) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.sessionToReview`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport`]. The public
  `recordViewed()` was removed 2026-12-07 (slice Y6a): the view records nothing, `load()` does (see
  `recordViewedOnce` under Invariants). Both of the page's "Try again" buttons, the screen's and the reviews
  section's, call `retry()` (until 2026-12-10 the view called `load()` for both)
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.init]`: `init(destination:
  CoachReviewsDestination, repository: any CoachRepository, identity: any IdentityProvider, changes:
  ChangeTracker, errorCenter: ErrorCenter, logger: any Logging)` (`identity` and `changes` since 2026-12-07, slice
  Y5); state `private(set) coach: Coach` (a `private(set) var` since slice Y5: a refresh replaces it),
  `private(set) reviews: [CoachReview]`, `private(set) isLoadingMore`; computed `canLoadMore`; `loadMore() async`,
  `refresh() async` and, since slice Y5, `refreshIfStale() async` and `canReport(_ review: CoachReview) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale`,
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.canReport`]. Private:
  `nextCursor`, `generation`, `version` (the coach-changes version the list on screen is good for) and the
  injected collaborators.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.init]` (2026-12-07,
  slice Y3): `init(coach: Coach, repository: any CoachRepository, writer: any BookingWriting, bookings: any
  BookingsStore, changes: ChangeTracker, errorCenter: ErrorCenter, messaging: (any SessionMessaging)? = nil,
  logger: any Logging, calendar: Calendar = .current, now: @escaping () -> Date = { .now }, onBooked:
  @escaping @MainActor (Booking) -> Void = { _ in })`
  (superseded 2026-12-16, the improvements round: `onBooked` is gone; the last parameter is `sheet: any
  RequestSheetRaising`, with no default; the bullet of that date at the end of this section)
  (`messaging` since 2026-12-11 (Phase 2): what sends a
  first message to the coach from a request that was sent; `nil` offers none);
  `offer` starts as `coach.offers.first` and `week` as `WeekSpan(containing: now(), calendar: calendar)`.
  (Since 2026-12-12, Phase 4, the initializer also takes `offerID: String? = nil` after `coach` and `packs:
  (any PacksStore)? = nil` after `bookings`, and `offer` starts as the offer of that id where the coach has
  it; see the Phase 4 bullets at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state]` (2026-12-07):
  state `private(set) coach: Coach` (a `let` until 2026-12-07, slice Y5: the coach is read again when anything of
  coaches changed), `let calendar: Calendar` (the device's week and zone, which the grid is drawn in),
  `private(set) offer: CoachOffer?`, `private(set) week: WeekSpan`, `private(set) selectedStart: Date?`, `var
  request: BookingRequest?` (a plain `var`: the request the sheet fills and the sheet's item; SwiftUI clears it
  when the sheet is swiped away), `isRequesting`, since 2026-12-07 (slice Y6a) `private(set) isClosed` (the
  coach is gone or takes no bookings any more: the view pops the page) and, since 2026-12-11 (Phase 2), `var
  sent: RequestSentModel?` (what the sheet shows once its request went through; set once, by
  `submitRequest()`, and not for a view to set)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.sent`]. Nested
  `LoadKey: Hashable { offerID:
  String?; week: CalendarDay; version: Int }`.
  (Superseded 2026-12-16, the improvements round: the key gained `returns: Int`, how often the page stood again
  after a request that led nowhere.)
  Computed `loadKey: LoadKey`, `state: CoachScheduleState` (until
  2026-12-13; since then the function `state(of week: WeekSpan) -> CoachScheduleState`, beside the computed
  `coachZone: TimeZone` and `weeks: [WeekSpan]`: the corrections round's bullets at the end of this section),
  `canShowPreviousWeek`, `canShowNextWeek`. `isSelected(_ cell: WeekGrid.Cell) -> Bool`, `select(_ cell:
  WeekGrid.Cell)`, `chooseOffer(id: String)`, `showNextWeek()`, `showPreviousWeek()`, `load() async`, `reload()
  async`. Since 2026-12-12 (Phase 3) the class conforms to `CoachStartsPicking`
  (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking`): `calendar`, `week`, `state`,
  `selectedStart`, `showsOwnZone`, `canShowPreviousWeek`, `canShowNextWeek`, `select(_:)`, `showPreviousWeek()`,
  `showNextWeek()` and `reload()` are what the shared picker reads and calls (since 2026-12-13 the protocol
  asks for `coachZone`, `weeks`, `state(of:)` and `show(_:)` where it asked for `state` and `showsOwnZone`,
  and `showsOwnZone(in:)` is its extension's), and `isSelected(_:)` is no member
  of the class any more (removed 2026-12-12): it is the one the protocol's extension gives every picker
  [`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.isSelected`] (gone by 2026-12-26: a
  week's chosen start is `WeekSpan.choice(_:)` of `selectedStart`, read by the views).
  Private: until 2026-12-13 the answers kept per offer and week (`answers`, keyed by the nested `WeekKey`,
  each an `Answer` with its grid and the coach-changes version it was asked at) and `failed`, all four gone
  since: the starts read so far are the internal `var kept: [String: KeptWeeks]`, by the offer's id
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.kept`];
  `hasLoggedOpen`, since 2026-12-07 (slice
  Y5) `coachVersion` (the coach-changes version the coach on screen was read at), and the collaborators
  `repository`, `changes` and `errorCenter` (until 2026-12-11 (Phase 2) also `logger` and `now`, which the
  `+Request` file reads since and which are internal for it; since 2026-12-13 `repository`, `changes` and
  `errorCenter` are internal too, for the `+Starts` file). Since 2026-12-11 (Phase 2) the reading of the
  coach again and what a fresh answer does to the choice (`readCoach`, `close`, `adopt`, `dropChoiceIfGone`,
  `logOpenOnce`, all private; since 2026-12-13 `readCoach` and `dropChoiceIfGone` are internal, for the
  `+Starts` file) stand in an extension in the same file.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest]` (in
  a file of its own since 2026-12-07, slice Y6a): the request for the chosen start, what the pinned bar and the
  sheet read of it and, since 2026-12-11 (Phase 2), how a request that went through leads on. Computed
  `selectedEnd: Date?`, `showsOwnZone` (removed 2026-12-13: a week says whose clock its times are on through
  the protocol's `showsOwnZone(in:)`), `var note: String` (read and written through
  `request`), `isNoteTooLong`, `canSubmitRequest`; `beginRequest()`, `submitRequest() async`. Since 2026-12-11
  (Phase 2) also computed `isSayingHello: Bool`, `finishRequest()` (Done on "Request sent") and
  `requestSheetClosed(holding closed: BookingRequest)`, which the `didSet` of `request` calls and no view does
  (since 2026-12-14 also `requestSheetGone()`, which the view's sheet calls from its `onDismiss`, and on the
  main type the two unobserved `requestSheetStands` and `landing`; the bullet of that date at the end of this
  section)
  (superseded 2026-12-16, the improvements round: `isSayingHello`, `finishRequest()`, `requestSheetGone()`,
  `requestSheetStands` and `landing` are gone, and `requestSheetClosed()` takes no argument and is called by the
  sheet's host, not by the `didSet`; what stands in their place is `RequestSheetHost`,
  [`../State/EGM.md`](../State/EGM.md), and the bullet of that date at the end of this section)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.isSayingHello` (gone by 2026-12-16),
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.finishRequest` (gone by 2026-12-16),
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed`].
  The extension holds
  no stored property, so what it needs of the main type is internal there, not private, and is not for a view to
  set: `var isRequesting`, `var lastRequest: BookingRequest?`, `var hasBooked` (slice Y5: the request went through
  and the caller is being led on), since 2026-12-11 (Phase 2) `var sent`, and the `let`s `writer`, `bookings`
  and `onBooked`
  (superseded 2026-12-16, the improvements round: `sheet` in the place of `onBooked`)
  and, since 2026-12-11 (Phase 2), `messaging`, `logger` and `now`.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.init]` (2026-12-07, slice Y3):
  `init(store: any BookingsStore, writer: any BookingWriting, logger: any Logging, preloader: any CoachPreloading
  = NoOpCoachPreloader(), now: @escaping () -> Date = { .now }, routes: Routes? = nil)` (`preloader` since
  2026-12-10; `routes` since 2026-12-11: the nested `Routes { messaging: any SessionMessaging; identity: any
  IdentityProvider; navigation: AppNavigation }`, what the cards' ways out run on, `nil` for a list that leads
  nowhere)
  (superseded 2026-12-18, the fixes before the merge: the initializer takes `words: any BookingWordGating` after
  `writer`, and `Routes` holds `places: any PlaceKeeping` where `identity` stood; the item of that date at the end of
  this section)
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.Routes`]; state `var
  confirmation: Booking?` (a plain `var`: the confirmed session whose cancel waits for the
  caller's word, the alert's item; since 2026-12-13 also a request whose withdrawal waits for it),
  `private(set) cancelling: Set<String>` (the ids of the bookings a cancel is out
  for; their buttons stay as they are and a second tap is dropped); computed `state: ListState`, `agenda:
  SessionsAgenda`, `moment: Date`; `canCancel(_ booking: Booking) -> Bool`, `askToCancel(_ booking: Booking)
  async` (since 2026-12-13 not `async`: it only raises the question), `cancel(_ booking: Booking) async`,
  `reload() async`, since 2026-12-10 `preloadCoaches()`
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.preloadCoaches`] and, since
  2026-12-11, `open(_ booking: Booking)`, `offersMessage(for booking: Booking) -> Bool` and `message(_ booking:
  Booking) async` [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.open`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.offersMessage`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.init]` (2026-12-07, slice
  Y5): `init(booking: Booking, writer: any BookingWriting, bookings: any BookingsStore, format: SessionTimeFormat
  = SessionTimeFormat(), logger: any Logging, now: @escaping () -> Date = { .now })`; state `let booking:
  Booking` (the finished session the review is of), `private(set) draft: ReviewDraft` (starts as
  `ReviewDraft()`: no star, no tag, no text), `private(set) isPosting`, `private(set) isDone` (the sheet has
  nothing more to do and closes); computed `title: String`, `sessionLine: String`, `stars: Int`, `isWriting`,
  `isTextTooLong`, `canPost`, `var text: String` (read and written through `draft`); `rate(_ stars: Int)`,
  `isChosen(_ tag: ReviewTag) -> Bool`, `toggle(_ tag: ReviewTag)`, `post() async`. Private: the injected
  collaborators.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.init]` (2026-12-07, slice Y4;
  the signature since 2026-12-08, slice Y7): `init(store: any CoachProfileStore, names: any DisplayNaming,
  services: Services, errorCenter: ErrorCenter, logger: any Logging, timeZone: TimeZone = .current)`, where the
  nested `Services { location: any LocationService; geocoder: any GeocodingService; currencyCode: () -> String }`
  is what the draft's place and prices lean on
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.Services`]; until slice Y7 the
  three were parameters of their own and the editor took neither `names` nor `errorCenter`. State `var draft:
  CoachDraft` (a plain `var`: the forms bind to it), `private(set) isSaving`, `private(set) refusal:
  CoachDraft.Issue?` (why the last single edit was not saved) and, since slice Y7, `private(set) filledName:
  String` (the name the field was last filled with from the profile)
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.filledName`]; computed `isNew`,
  `issues: [CoachDraft.Issue]`, `hasChanges`, `canSave`; `prepare() async`, `placeSuggestions(for query: String)
  async -> [PlaceSuggestion]`, `offerDraft(id: String?) -> CoachOfferDraft`, `ruleDraft(at index: Int?) ->
  HoursRuleDraft`, `apply(_ change: (inout CoachDraft) -> Void) async -> Bool`, `save() async ->
  CoachSaveOutcome` (`Coach?` until slice Y7; `lily/Features/Coaches/Models/CoachSaveOutcome.swift`). The
  computed `storedCoach: Coach?` of 2026-12-07 (slice Y6a) is gone (removed 2026-12-08, slice Y7): the outcome
  says what it was read for. Private: `saved: CoachDraft?` (the draft as the stored
  coach reads, `nil` for someone who is no coach yet), `position: Coordinate?` (the user's position as
  `prepare()` read it), the injected collaborators, the steps of a write (`send(_:)`, a single edit's;
  `settle(_:)`, what an outcome means for the draft; `adopt(_:)`) and, since slice Y7, those of the name
  (`fillName()`, `refillName()`, `saveName()`).
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.init]` (2026-12-07, slice Y4):
  `init(editor: CoachProfileEditor, logger: any Logging, notifications: NotificationsViewModel? = nil, onDone:
  @escaping @MainActor (Coach) -> Void, onSchedule: @escaping @MainActor () -> Void = {})` (`notifications` and
  `onSchedule` since 2026-12-11: the permission the end offers, `nil` where there is none to offer, and what
  opens the coach's schedule for a new coach who leaves the end that way);
  (since 2026-12-18, the fixes before the merge, also `onCoaching: @escaping @MainActor () -> Void = {}`, between
  `onDone` and `onSchedule` and private like them: what leads a new coach to the Coaching pane from the end's other
  way)
  the
  class conforms to `WizardControlling` (`lily/Features/Create/Interfaces/WizardControlling.swift`) with
  `CoachWizardStep` as its `Step`. State `let editor: CoachProfileEditor`, since 2026-12-11 `let notifications:
  NotificationsViewModel?`, `var path: [CoachWizardStep]` (a plain
  `var`: the flow's stack is bound to it), `private(set) isDirty`, `private(set) isDone` (since 2026-12-11 "the
  backend answered and the caller is a coach", no longer "the shell leaves") and, since 2026-12-11,
  `private(set) isLeaving` (the flow is over; the shell leaves)
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.isDone`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.isLeaving`] and, since 2026-12-11
  (Phase 2), `private(set) storedCoach: Coach?` (the coach the flow stored; `nil` until then)
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.storedCoach`]; computed `steps:
  [CoachWizardStep]`, `isSubmitting`, `canSubmit`, since 2026-12-11 `offersNotifications` and
  `notificationsNeedSystemSettings` and, since 2026-12-11 (Phase 2), `shareLink: URL?`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.shareLink`]; `prepare() async`,
  `noteDraftChanged()`, `advance(from step:
  CoachWizardStep)`, `pop(to step: CoachWizardStep)`, `allowsNext(from step: CoachWizardStep) -> Bool`,
  `blockingMessage(on step: CoachWizardStep) -> String?`, `blockedEarlierStep(before step: CoachWizardStep) ->
  CoachWizardStep?`, `submit() async`, `noteClosed()`; since 2026-12-08 (slice Y6b) `typedOffer(on step:
  CoachWizardStep) -> CoachOfferDraft?`, `typedRule(on step: CoachWizardStep) -> HoursRuleDraft?`, `keep(_ draft:
  CoachOfferDraft, on step: CoachWizardStep)` and `keep(_ draft: HoursRuleDraft, on step: CoachWizardStep)`;
  since 2026-12-11 `preview(at now: Date = .now) -> Coach?` and `finish(_ exit: CoachWizardExit)`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.preview`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.finish`].
  Private: `pristine: CoachDraft` (the editor's draft as the flow began), `hasClosed`, `logger`, `onDone`, since
  2026-12-11 `onSchedule` and,
  since slice Y6b, `typedOffers: [CoachWizardStep: CoachOfferDraft]` and `typedRules: [CoachWizardStep:
  HoursRuleDraft]`, both `@ObservationIgnored`; `path` has a `didSet` that forgets what was typed on an entry
  that left it.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.init]`
  (2026-12-07, slice Y4): `init(repository: any BookingRepository, identity: any IdentityProvider, writer: any
  BookingWriting, store: any CoachProfileStore, messaging: any SessionMessaging, changes: ChangeTracker,
  errorCenter: ErrorCenter, logger: any Logging, calendar: Calendar = .current, now: @escaping () -> Date = {
  .now }, onConversation: @escaping @MainActor (SportGroup) -> Void = { _ in })` (since 2026-12-13 also a last parameter,
  `onSession: @escaping @MainActor (SessionDestination) -> Void = { _ in }`, kept as the internal `let
  onSession`: where the page of the session a card was tapped on goes). `messaging` (2026-12-11) took
  the place of `conversations: any ConversationStarting`: the conversation a session's card offers
  ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)). `calendar` is the device's; the pane reads it on the
  coach's clock (`calendar` under Invariants). `onConversation` (2026-12-07,
  slice Y6a) is where the conversation a card's chat circle opened goes; it took the place of the state
  `openedConversation`. Since 2026-12-12 (Phase 3) one more parameter, after `changes`: `answers: (any
  CoachSideAnswers)? = nil`, what the writes of other screens answered for the coach's side
  (`lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers`); `nil` for a pane that stands
  alone. The composition root passes the app's `CoachAnswerLedger`
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`].
  (Since 2026-12-18, the fixes before the merge: two more parameters, `words: any BookingWordGating` after `answers`
  and `places: (any PlaceKeeping)? = nil` after `now`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings]`
  (2026-12-07): `bookings: [Booking]`, the coach's bookings by start: stored state, `private(set)`, until
  2026-12-12 (Phase 3); since then computed, read-only, over the private `list: [Booking]` (the bookings as
  they were last read, with this pane's own writes in place) and `listVersion: Int` (the count of coach
  changes `list` was read at), with a booking a write answered since in place of the list's copy of it
  (`bookings` under Invariants). State `var
  declining: Booking?`, `var cancelling: Booking?` (plain `var`s: the request whose decline and the confirmed
  session whose cancel wait for the coach's word, each an alert's item), since 2026-12-11 (Phase 2) `var
  inviting: Booking?` (a plain `var`: the request whose approval waits on the invitation's sheet, the sheet's
  item) [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.inviting`],
  `private(set) busy: Set<String>` (the ids
  of the bookings a write is out for). There is no `openedConversation` any more (removed 2026-12-07, slice Y6a):
  the pane pushes no chat of its own. Computed `hasLoaded` and `loadFailed` (stored `private(set)` flags until
  2026-12-11; now the freshness's), `state: ListState` (`lily/Core/Changes/ListState.swift`), `rating:
  CoachRating`, `isPaused`, since 2026-12-11 `calendar: Calendar`, `agenda: CoachingAgenda` (the pane by
  the clock the writes are judged by) and `waitingCount: Int`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.calendar`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.waitingCount`]
  and, since 2026-12-11 (Phase 2), `ownCoach: Coach?` (the coach whose pane this is, for the page they pass
  on) [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.ownCoach`].
  `loadIfStale() async`, `reload() async` (since 2026-12-12, Phase 4, both are `@discardableResult` and
  answer `Bool`, whether the list stands read; see the Phase 4 bullets at the end of this section) and, since
  2026-12-11, `preload() async`, `agenda(at moment: Date) ->
  CoachingAgenda` and `isOnAnotherClock(at moment: Date) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.preload`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.agenda(at:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.isOnAnotherClock`].
  Since 2026-12-12 (Phase 3) also `waitingCount(at moment: Date) -> Int`, the number for the pane's title at
  a moment the caller names, which `CoachPaneCounts` calls; the property `waitingCount` is the same at `now()`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.waitingCount(at:)`].
  The computed `moment: Date` is gone (removed 2026-12-11): the view names the moment, its timeline's minute
  ([`../Views/EGM.md`](../Views/EGM.md)). Private since 2026-12-11: `freshness = ContentFreshness.standard`
  (when the list was last read, for whom and at which count of the changes to coaches), `holder: String?`
  (whose list, and whose failed read, is held), `untoldFailure: (any Error)?` (the failure of a read made for
  the title, which nobody has been told of yet), `reads = SingleFlight()`, `deviceCalendar`, the nested `Asker
  { pane, title, write }` (who asked for a read, which says who is told when it fails) and the collaborators
  `repository`, `identity`, `store`, `changes`, `errorCenter` and `logger` and, since 2026-12-12 (Phase 3),
  `answers`. `loadedFor` with its nested
  `LoadKey: Equatable { userID: String; version: Int }` and `isOpeningChat` are gone (removed 2026-12-11): the
  freshness and the messenger took their places. What the `+Answers` file needs is internal here, not private,
  and is not for a view to call: the `let`s `writer`, `messaging`, `now` and `onConversation` and
  `@discardableResult write(on booking: Booking, _ send: () async -> Booking?) async -> Bool` (it answers
  whether the write landed since 2026-12-11 (Phase 2); it answered nothing until then).
  (Superseded in part 2026-12-18, the fixes before the merge: `rating`, `ownCoach`, `isPaused`, `calendar`,
  `isOnAnotherClock(at:)`, `agenda(at:)`, `agenda`, `waitingCount(at:)` and `waitingCount` stand in the new file
  `CoachingDashboardViewModel+Agenda.swift`, so the citations above that name the main file for them are that file's;
  `busy` is a plain `var`; and `store`, `logger`, `deviceCalendar`, `words` and `places` are internal for the two
  extension files. The items of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve]`
  (2026-12-11: a file of its own; the members are of 2026-12-07): what a card of the pane does. `canAnswer(_
  booking: Booking) -> Bool`, `canCancel(_ booking: Booking) -> Bool`, `approve(_ booking: Booking) async`,
  `askToDecline(_ booking: Booking)`, `decline(_ booking: Booking) async`, `askToCancel(_ booking: Booking)`,
  `cancel(_ booking: Booking) async`, `openChat(with booking: Booking) async` and `offersChat(for booking:
  Booking) -> Bool`, a function of the booking since 2026-12-11 (it was the computed `offersChat: Bool`, removed
  2026-12-11). Since 2026-12-11 (Phase 2) also `askToApprove(_ booking: Booking) async`, what a card's Approve
  calls, and `approve(_ booking: Booking, message: String?) async -> Bool`, the approval the invitation's
  sheet sends, which answers whether it landed; `approve(_:)` is that approval without a message, its answer
  dropped; the private `isStillToAnswer(_ booking: Booking) -> Bool`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToApprove`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve(_:message:)`].
  Since 2026-12-13 also `offersChat(with person: SessionCounterpart) -> Bool` and `openChat(with person:
  SessionCounterpart) async`, the conversation with someone who has no booking on the card, the person who
  asks for a pack
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.offersChat(with:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.openChat(with:)`].
  The extension holds no stored property.
  (Since 2026-12-18, the fixes before the merge: also `paneLeft()` and the private `give(_:while:_:)` with its nested
  `Given`; `approve(_:message:)`, `decline(_:)` and `cancel(_:)` keep their signatures and read their argument as the
  booking the coach gave their word on. The items of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.init]`
  (2026-12-07, slice Y4): `init(repository: any MyCoachRepository, store: any CoachProfileStore, changes:
  ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, calendar: Calendar = .current, now: @escaping ()
  -> Date = { .now }, onOpenRequest: @escaping @MainActor (Booking) -> Void = { _ in })`; `week` starts as
  `WeekSpan(containing: now(), calendar: calendar)`.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.state]`
  (2026-12-07): state `let calendar: Calendar` (the device's week and zone, which the grid is drawn in),
  `private(set) week: WeekSpan`, `private(set) hitStretchLimit`, and since 2026-12-07 (slice Y6a)
  `private(set) expandedRows: [ClosedRange<ClockTime>]` (the hours the coach asked to see whole, kept while the
  page lives) and `private(set) gridBuilds: Int` (how often a grid was built, not observed, read by a test).
  Nested `LoadKey: Hashable { week: CalendarDay; version: Int }`. Computed `loadKey: LoadKey`, `state:
  CoachScheduleState`, `grid: WeekGrid?`, `canShowPreviousWeek`, `canShowNextWeek`. `showNextWeek()`,
  `showPreviousWeek()`, `load() async`, `reload() async`, `expand(_ range: ClosedRange<ClockTime>)` (slice Y6a),
  `canToggle(day: Int, row: ClockTime) -> Bool`, `tap(day: Int, row: ClockTime) async`, `resetDay(_ column: Int)
  async`. Private: `failed`, `hasLoggedOpen`, and since slice Y6a `lastAsked: Task<Void, Never>?` (the read or
  write asked for last; it took the place of `lastWrite: Task<Bool, Never>?`), `writeEpoch` (bumped by a write
  that failed), `builtGrid` (the grid of the week on screen with the week and the minute it was built for, not
  observed), and the collaborators `repository`, `store`, `errorCenter`, `logger` and `onOpenRequest`.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent]`
  (2026-12-07, slice Y6a: a file of its own): what a cell and a column of the grid are. Computed `isCurrent:
  Bool`; `isChanged(day column: Int) -> Bool`; `canToggle(day: Int, row: ClockTime, on grid: WeekGrid, of
  schedule: CoachSchedule) -> Bool` and `changedDates(inColumn column: Int) -> [CalendarDay]`, internal for the
  main file. The extension holds no stored property, so what it reads of the main type is internal there and
  not for a view to set: `var answers: [CalendarDay: Answer]` (the answers kept per week, keyed by the week's
  first day), the nested `Answer { var schedule: CoachSchedule; var version: Int }` (what the grid shows, the
  week as last read with this screen's edits since, and the coach-changes version it is good for), and the
  `let`s `changes` and `now`.
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.init]` (2026-12-11):
  `init(destination: SessionDestination, starting: Booking?, repository: any BookingRepository, writer: any
  BookingWriting, messaging: any SessionMessaging, identity: any IdentityProvider, changes: ChangeTracker,
  errorCenter: ErrorCenter, logger: any Logging, now: @escaping () -> Date = { .now }, onConversation:
  @escaping (SportGroup) -> Void = { _ in })` (`onConversation` since 2026-12-11 (Phase 2): where the
  conversation with the other side goes); `starting` is the
  booking the page draws before its read answers, `nil` when nothing is known of it. The initializer reads
  nothing. Since 2026-12-12 (Phase 3) one more parameter, last: `onNewTime: @escaping (NewTimeDestination) ->
  Void = { _ in }`, where the page of free starts for a new time goes; the composition root passes
  `navigation.pushOnCoaches(_:)`, the tab's path
  [`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`].
  (Since 2026-12-18, the fixes before the merge: two more parameters, `words: any BookingWordGating` after `changes`
  and `places: (any PlaceKeeping)? = nil` after `now`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.booking]` (2026-12-11):
  state `let destination: SessionDestination`, `private(set) booking: Booking?` (the booking on screen), `var
  confirmation: SessionConfirmation?` (a plain `var`: the write that waits for the caller's word, the alert's
  item), since 2026-12-11 (Phase 2) `var inviting: Booking?` (a plain `var`: the request whose approval waits
  on the invitation's sheet, the sheet's item)
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.inviting`],
  `private(set) isWriting` (a write is out). There is no `openedConversation` any more (until 2026-12-11
  (Phase 2) a plain `var`, the conversation whose chat the view pushed by item and SwiftUI cleared on Back):
  the model hands the conversation to `onConversation` and holds none. Computed `phase: LoadPhase`
  (`lily/Core/Changes/LoadPhase.swift`), `role: BookingRole`, `calendarDraft: CalendarDraft?`
  (`lily/Core/System/Models/CalendarDraft.swift`) and, by the page's own clock, `actions: [SessionAction]`,
  `steps: [SessionStep]`, `offersAnswer: Bool` and `cancel: SessionCancel?`. The same four at a moment the view
  names: `actions(at moment: Date) -> [SessionAction]`, `steps(at moment: Date) -> [SessionStep]`,
  `offersAnswer(at moment: Date) -> Bool`, `cancel(at moment: Date) -> SessionCancel?`. `loadIfStale() async`,
  `retry() async`, `message() async`, `approve() async`, `askToDecline()`, `askToCancel() async` (since
  2026-12-13 not `async`: it only raises the question), `confirm(_
  confirmation: SessionConfirmation) async` (the last three in the `+Confirmations` file since 2026-12-12,
  Phase 3; the next entry but one). Since 2026-12-11 (Phase 2) also `askToApprove()
  async`, what the page's Approve calls, and `approve(message: String?) async -> Bool`, the approval the
  invitation's sheet sends, which answers whether it landed; `approve()` is that approval without a message,
  its answer dropped
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToApprove`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve(message:)`].
  Since 2026-12-12 (Phase 3) also `var tookNewTimeFirst = false` (a plain `var`, internal for the `+NewTime`
  file and not for a view to set: the other side took the caller's proposed time before its withdrawal
  landed, and the booking on screen is the session where that moved it) and `take(_ fresh: Booking?)`, which
  takes the booking as a write made on a page pushed over this one left it, `nil` for a booking the backend
  no longer has for the caller; the page of free starts calls it through the `SessionHandOver` of its
  destination and no view does
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.tookNewTimeFirst`].
  Private: `isGone`, `readFailed`, `readAt: Int?` (the coach-changes
  version the booking on screen is good for), `readingAt: Int?` (the version a read that is out was sent at),
  `readsOut`, `writesLanded`, `hasLoggedOpen` and the injected collaborators
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.phase`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.actions(at:)`]. Since
  2026-12-12 (Phase 3) the two extension files hold no stored property, so what they need of the main type is
  internal here, not private, and is not for a view to call: the `let`s `writer`, `logger`, `now` and
  `onNewTime`, and `@discardableResult write(_ send: (Booking) async -> Booking?) async -> Bool`, the page's
  one write path (private until then).
  (Superseded 2026-12-18, the fixes before the merge: the write path is `write(for:about:_:)`, which answers a
  `WriteOutcome`; `readingAt` is gone, `readsOut` holds the reads that are out by their occasion, `isGone` is
  `private(set)` and `shownInStay` is new; `message()`, the four offers and `calendarDraft` stand in the new file
  `SessionPageViewModel+Offers.swift`, and `askToApprove()`, `approve()` and `approve(message:)` in `+Confirmations`,
  so the citations above that name the main file for them are those files'. The items of that date at the end of this
  section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.proposedTime(at:)]`
  (2026-12-12, Phase 3: a file of its own): a new time for the session on its page. `proposedTime(at moment:
  Date) -> ProposedTime?` (the proposal that stands at the moment the view names, as the caller's side reads
  it; `ProposedTime` is the models', [`../Models/EGM.md`](../Models/EGM.md)) and the computed `proposedTime`,
  the same at `now()`; `hasAnswerToGive(at moment: Date) -> Bool` (an answer of the caller's stands over the
  grid: the coach's to a request, or either side's to a proposed time); computed `answersProposal: Bool` and
  `withdrawsProposal: Bool`, by the page's own clock; computed `newTimeDestination: NewTimeDestination?`
  (what "New time" leads on to, `nil` for a side that may not propose); `pickNewTime()`; `acceptProposal()
  async`; `askToDeclineProposal()`; `askToWithdrawProposal()`; `withdrawProposal() async`, which
  `confirm(.withdrawProposal)` calls and no view does;
  (since 2026-12-18 `withdrawProposal(_ asked: Booking) async`: it is handed the booking its question was raised over)
  `saysNewTimeWasTaken(at moment: Date) -> Bool`
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.pickNewTime`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.acceptProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.saysNewTimeWasTaken`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm]`
  (2026-12-12, Phase 3: a file of its own; `askToDecline()`, `askToCancel() async` and `confirm(_:)` are of
  2026-12-11 and stood in the main file until then): the writes of the page that ask first, and the cancel at
  its foot. `confirm(_ confirmation: SessionConfirmation) async` takes two more cases since Phase 3,
  `.declineProposal` and `.withdrawProposal` (`SessionConfirmation`, [`../Models/EGM.md`](../Models/EGM.md)),
  and since 2026-12-13 a fifth, `.cancelRequest`, the withdrawal of a request, which it sends as it sends
  `.cancelSession`; `askToCancel()` is synchronous since that date;
  the private `cancelNow()` (gone since 2026-12-15: the private `cancelAsAsked()` in its place, and on the
  main type `var cancelAsked: Booking?`; the item of that date at the end of this section)
  (both gone since 2026-12-18, the fixes before the merge: `var asked: Booking?`, `raise(_:)`, `send(_:on:_:)` and the
  private `callOff(_:)` stand in their place; the items of that date at the end of this section)
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToDecline`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToCancel`].
- `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.init]` (2026-12-11):
  `init(store: any BookingsStore, identity: any IdentityProvider, messaging: any SessionMessaging, navigation:
  AppNavigation, logger: any Logging)`.
  (Superseded 2026-12-18, the fixes before the merge: `places: any PlaceKeeping` stands between `messaging` and
  `navigation`, with no default.)
  No state of its own and not `@Observable`: what it answers is read from
  the bookings store, the identity and the navigation at the call. `booking(at moment: Date) -> Booking?`,
  `offersMessage(for booking: Booking) -> Bool`, `open(_ booking: Booking)`, `message(_ booking: Booking)
  async`; every collaborator is private.
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.init]` (2026-12-11, Phase 2):
  `init(booking: Booking, moment: Date, messaging: (any SessionMessaging)?, logger: any Logging, now: @escaping
  () -> Date = { .now })`; `messaging` is what writes to the coach, `nil` for a page that offers no "Say
  hello". The initializer reads and sends nothing. State `let booking: Booking` (the request as it now waits),
  `let moment: Date` (when the request went through: what the card words the session's day against), `var
  text = ""` (a plain `var`: what the field holds), `private(set) sentLines: Set<HelloLine>`, `private(set)
  isSending` (a message is on its way), `private(set) cooldownUntil: Date?` (until when the backend asked for
  no more messages). Computed `offersHello: Bool`, `coachCalledName: String`, `isTextTooLong: Bool`,
  `hasTextToSend: Bool`, `isCoolingDown: Bool`, `cooldownSeconds: Int?` and `canSendNow: Bool`. `isSent(_
  line: HelloLine) -> Bool`, `send(_ line: HelloLine) async`, `sendText() async`. Private: the collaborators,
  the field's text as a `MessageDraft` (`draft`), the one send both ways share (`deliver(_:named:)`) and the
  pause (`pause(after:)`)
  [`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.send`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.sendText`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.canSendNow`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.init]` (2026-12-11,
  Phase 2): `init(booking: Booking, store: any CoachProfileStore, logger: any Logging, locale: Locale =
  AppLocale.locale, calendar: Calendar = .current, approval: @escaping (String?) async -> Bool)`; `calendar`
  is the device's, which the sheet reads on the coach's clock; `approval` sends the approval with the message
  it is given, or without one, and answers whether it landed. State `let booking: Booking`, `let format:
  SessionTimeFormat` (how the sheet words the session's day and time), `var invitation: ApproveInvitation` (a
  plain `var`: the field binds to its `text`), `var savesUsualText = false` (a plain `var`: the switch under
  the field), `private(set) isApproving` (an approval is out, or the save of the usual text that follows it).
  `send() async` ("Approve and send") and `approveWithoutMessage() async` ("Approve without a message").
  Private: `store`, `logger`, `approval` and the one path both buttons share (`approve(with:)`)
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.send`,
  `lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.approveWithoutMessage`].
- `[lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.init]` (2026-12-11,
  Phase 2): the class is `Identifiable` (by its instance: each presentation of the sheet has its own model,
  which is the sheet's item). A failable `init?(coach: Coach, pasteboard: any Pasteboard, logger: any Logging,
  sleep: @escaping Sleep = systemSleep, drawing draw: ((String) -> CGImage?)? = nil)`; `draw` makes the QR
  code of a text, the device's own generator where none is given (`QRCodeImage.make(encoding:)`,
  `lily/Core/UI/Components/QRCodeView.swift`). State, all `let`: `coachID: String`, `name: String`, `headline:
  String`, `link: URL`, `code: CGImage?` (the link as a QR code; `nil` when none could be drawn). Computed
  `justCopied: Bool`; `copy() async`. Private: `pasteboard`, `logger` and `copied: MomentaryFlag`
  [`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.copy`,
  `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.justCopied`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.init]` (2026-12-12, Phase 3):
  `@Observable final class NewTimeViewModel: CoachStartsPicking`. `init(destination: NewTimeDestination,
  bookings: any BookingRepository, writer: any BookingWriting, changes: ChangeTracker, errorCenter:
  ErrorCenter, logger: any Logging, calendar: Calendar = .current, now: @escaping () -> Date = { .now },
  onLeave: @escaping (Booking?) -> Void = { _ in })`; `destination` carries the booking as the session's page
  held it and the side the caller is on (`NewTimeDestination`, [`../Models/EGM.md`](../Models/EGM.md)); the
  model reads neither its `handOver` nor any navigation: `onLeave` is where the page leads once it has
  nothing more to offer, with the booking as it then stands or `nil` for one that is gone. The initializer
  reads nothing; `week` starts as `WeekSpan(containing: max(booking.startsAt, now()), calendar: calendar)`.
  State `let booking: Booking`, `let role: BookingRole`, `let calendar: Calendar` (the device's week and
  zone, which the grid is drawn in), `private(set) week: WeekSpan`, `private(set) selectedStart: Date?`,
  `private(set) isProposing` (the proposal is out), `private(set) hasLeft` (the page is being left for the
  session's own). Nested `LoadKey: Hashable { week: CalendarDay; version: Int }`. Computed `loadKey: LoadKey`,
  `state: CoachScheduleState`, `selectedEnd: Date?`, `showsOwnZone`, `canShowPreviousWeek`, `canShowNextWeek`
  (since 2026-12-13 `state` is the function `state(of week: WeekSpan)`, `showsOwnZone` is gone for the
  protocol's `showsOwnZone(in:)`, and `coachZone: TimeZone` and `weeks: [WeekSpan]` joined them: the
  corrections round's bullets at the end of this section).
  `select(_ cell: WeekGrid.Cell)`, `showNextWeek()`, `showPreviousWeek()`, `load() async`, `reload() async`
  and `@discardableResult propose() async -> Bool`, which answers whether the proposal landed;
  `isSelected(_:)` is the protocol's. Private: until 2026-12-13 the answers kept per week (`answers`, keyed
  by the week's first day, each a nested `Answer` with its grid and the coach-changes version it was asked
  at) and `failed`, gone since for the internal `var kept = KeptWeeks()`;
  `hasLoggedOpen`, the nested `Standing { movable, settled(Booking), gone }` (how the booking stands after a
  refusal, as far as the picking goes), `settle(refusedAt:)`, `standing()`, `leave(with:)`, `newTimes(in:)`,
  `show(_:)`, `dropChoiceIfGone()`, `logOpenOnce()` and the collaborators (since 2026-12-13 `show(_:)` is
  the protocol's member, and `leave(with:)`, `newTimes(in:)`, `dropChoiceIfGone()` and the collaborators
  `bookings`, `changes`, `errorCenter`, `logger` and `now` are internal, for the `+Starts` file; `writer`
  and `onLeave` stay private)
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.load`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.propose`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.select`].
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.init]` (2026-12-12,
  Phase 3): `@Observable final class SessionNotesViewModel: DraftSubmitting`
  (`lily/Core/UI/Interfaces/DraftSubmitting.swift:DraftSubmitting`, with `SessionNotesDraft.Issue` as its
  issue). `init(booking: Booking, writer: any BookingWriting, logger: any Logging, onWritten: @escaping
  (SessionNotesWrite) -> Void)`; `onWritten` takes what a write left of the notes: the booking as it was
  answered, with the notes of a save or without any after a removal, beside the notes the sheet opened on
  (`SessionNotesWrite`, [`../Models/EGM.md`](../Models/EGM.md)). The initializer reads and sends nothing;
  `draft` starts as `SessionNotesDraft(notes: booking.notes)`. State `let booking: Booking`, `var draft:
  SessionNotesDraft` (a plain `var`: the two fields as they are typed), `var removalAsked: BookingNotes?` (a
  plain `var`: the notes whose removal waits for the coach's word, the question's item), `private(set)
  isSubmitting` (a write is out, the save or the removal), `private(set) isDone`. Computed `issues:
  [SessionNotesDraft.Issue]`, `isEdit: Bool`, `canSubmit: Bool`, `canRemove: Bool`. `prepare() async`,
  `submit() async`, `askToRemove()`, `remove() async`. Private: `writer`, `logger`, `onWritten`,
  `hasLoggedOpen`, `isUnchanged` and `finish(with:)`
  [`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.submit`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.remove`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.askToRemove`].
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts]` (2026-12-12, Phase 3): a plain
  `struct`, no `@Observable` and no state of its own: `let bookings: any BookingsStore` (the caller's
  bookings) and `let coaching: CoachingDashboardViewModel` (the Coaching pane's model, whose list it reads),
  through the memberwise initializer. `waiting(on segment: CoachesSegment, at moment: Date) -> Int` and
  `title(of segment: CoachesSegment, at moment: Date) -> String`, the pane's title in the picker: its name,
  and after it the number that waits on it at `moment` (`CoachesSegment.title(waiting:)`,
  [`../Models/EGM.md`](../Models/EGM.md)). The Coaches root makes it over the caller's bookings store and
  the dashboard it keeps [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachPaneCounts`]
  [`lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting`,
  `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.title`]. (Since 2026-12-12, Phase 4,
  a third member, `let packs: any PacksStore`, the caller's packs, which the root hands it as `myPacks`; see
  the Phase 4 bullets below.)
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel]` (2026-12-12, Phase 4):
  `@Observable final class PackRequestViewModel: Identifiable`. `init(coach: Coach, offer: CoachOffer, pack:
  OfferPack, requests: any PackRequestKeeping, writer: any PackWriting, packs: any PacksStore, logger: any
  Logging, onDone: @escaping @MainActor (SessionPack) -> Void = { _ in })`. `let id = UUID()` (one sheet,
  whatever id its request goes out under: the sheet's item), `let coach: Coach` and `let offer: CoachOffer`
  (as the page showed them when the pack's row was tapped), `private(set) var request: PackRequest` (the
  request as it goes out next), `private(set) var isRequesting`, `private(set) var sent: SessionPack?` (the
  pack as it waits for the coach; `nil` until the request went through). Computed `pack: OfferPack`
  (`request.pack`), `savingText: String?` (`offer.savingPercentText(with:)`,
  `lily/Features/Coaches/Models/PackFacts.swift`) and `canSubmit: Bool`. `submit() async`, `sheetClosed()`,
  `isOutdated(by fresh: Coach?) -> Bool`. The coach's page makes one per tap on a pack's row
  [`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makePackRequestViewModel`], with
  `packRequests` (a `SnapshotPackRequestLedger`), `packWriter` and `myPacks`, and `onDone` set to
  `navigation.showCoaches(.mySessions)`.
  (Superseded 2026-12-16, the improvements round: the class is a `RequestSheetStanding`, the initializer's last
  parameter is `sheet: any PackSheetRaising` where `onDone` stood, `sheetClosed()` is gone, the composition root
  hands the model `packSheet`, and the coach's page raises it on that sheet and keeps none itself; the bullet of
  that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel]` (2026-12-12, Phase 4):
  `@Observable final class MyPacksViewModel`. `init(store: any PacksStore, writer: any PackWriting, changes:
  ChangeTracker, errorCenter: ErrorCenter, logger: any Logging, routes: Routes? = nil)`. Nested `struct
  Routes` (`coaches: any CoachRepository`, `cache: any CoachCache`, `identity: any IdentityProvider`,
  `navigation: AppNavigation`): what "Book a session" runs on; `nil` for a list that leads nowhere. `var
  question: PackQuestion?` (settable: the section's centred alert binds it), `private(set) var writing:
  Set<String>` (the packs a write is out for), `private(set) var opening: String?` (the pack whose coach is
  being read). Computed `listings: [MyPackListing]` and `phase: LoadPhase` (`phase` removed 2026-12-13: the
  pane moves its cards on which packs are listed); `paneState(over sessions:
  ListState) -> ListState`, `load() async`, `askToClose(_ pack: SessionPack)`, `askToWithdraw(_ pack:
  SessionPack)`, `confirm(_ question: PackQuestion) async`, `book(_ pack: SessionPack) async`. Made by
  [`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makeMyPacksViewModel`] over `myPacks`,
  `packWriter`, the coach-changes counter and routes of `coachRepository`, `coachCache`, `identity` and
  `navigation`.
  (Superseded 2026-12-18, the fixes before the merge: `Routes` holds `places: any PlaceKeeping` where `identity: any
  IdentityProvider` stood, and the root hands it `places`.)
- `[lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel]` (2026-12-12, Phase
  4): `@Observable final class CoachingPacksViewModel`. `init(store: any PacksStore, writer: any PackWriting,
  logger: any Logging)`. `var declining: SessionPack?` and `var closing: SessionPack?` (settable: the pane's
  two questions bind them), `private(set) var busy: Set<String>`. Computed `layout: CoachingPacks`
  (`lily/Features/Coaches/Models/CoachingPacks.swift:CoachingPacks`) and `hasAnswered: Bool`.
  `@discardableResult func loadIfStale(quietly: Bool = false) async -> Bool` and `reload(quietly: Bool =
  false) async -> Bool`; `canAnswer(_ pack: SessionPack) -> Bool`, `canClose(_ pack: SessionPack) -> Bool`;
  `@discardableResult approve(_:) async -> Bool`, `askToDecline(_:)`, `decline(_:) async -> Bool`,
  `askToClose(_:)`, `close(_:) async -> Bool`. Made by
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingPacksViewModel`] over `myPacks`
  and `packWriter`.
- `[lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads]` (2026-12-12, Phase 4): a plain
  `struct`, no `@Observable` and no state of its own: `let bookings: CoachingDashboardViewModel`, `let packs:
  CoachingPacksViewModel`, `let ownCoach: any CoachProfileStore`, through the memberwise initializer.
  `@discardableResult func loadIfStale() async -> Bool`, `@discardableResult func reload() async -> Bool`,
  `refresh() async`. Made by
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingPaneReads`] over the pane's two
  models and `myCoach`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.settleRequestPack]`
  (2026-12-12, Phase 4; the model's third file): a session booked from a pack. Computed `bookablePack:
  SessionPack?`, `awaitsPacks: Bool`, `requestPack: SessionPack?`, `offersPackChoice: Bool`, `var paysSingly:
  Bool` (read and written: the sheet's switch binds it) and `chosenSessionPack: SessionPack?`; `loadPacks()
  async` and `settleRequestPack()`.
  (Since 2026-12-18, the fixes before the merge, also `paysAsShown() async -> Bool` and `holdRequestToPacks()`; the
  item of that date at the end of this section.)
  The extension holds no stored property; on the main type, internal for
  it, are `var singlyPaidRequestID: String?` (the request the caller chose to pay for by itself), `var
  packReadsOut = 0` (the reads of the caller's packs that are out) and `let packs: (any PacksStore)?` (`nil`
  books every session by itself)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.singlyPaidRequestID`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.packReadsOut`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.packs`]. The
  initializer is now `init(coach: Coach, offerID: String? = nil, repository: any CoachRepository, writer: any
  BookingWriting, bookings: any BookingsStore, packs: (any PacksStore)? = nil, changes: ChangeTracker,
  errorCenter: ErrorCenter, messaging: (any SessionMessaging)? = nil, logger: any Logging, calendar: Calendar
  = .current, now: @escaping () -> Date = { .now }, onBooked: @escaping @MainActor (Booking) -> Void = { _ in
  })`
  (superseded 2026-12-16, the improvements round: `sheet: any RequestSheetRaising` where `onBooked` stood, and
  the composition root makes the page in `lily/App/AppDependencies+CoachRequest.swift`, no longer in
  `AppDependencies+Coaches.swift`)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.init`]; the
  composition root hands it `destination.offerID` and `myPacks`
  (`lily/App/AppDependencies+CoachRequest.swift:AppDependencies.makeCoachScheduleViewModel`). The `+Request` file
  gained computed `resumableRequest: BookingRequest?`, the request of the sheet as it last closed while it is
  for the session now chosen
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.resumableRequest`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`
  (2026-12-12, Phase 4): `@discardableResult func loadIfStale() async -> Bool` and `@discardableResult func
  reload() async -> Bool` (both answered nothing until then); private computed `standsRead: Bool` (`hasLoaded
  && !loadFailed`). `preload()` and every other member are as they were
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.reload`].
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts]` (2026-12-12, Phase 4): `let packs:
  any PacksStore` beside `bookings` and `coaching`; the two functions keep their signatures. The root makes
  it as `CoachPaneCounts(bookings: myBookings, coaching: coaching, packs: myPacks)`
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachPaneCounts`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.packs]` (2026-12-12, Phase 4):
  computed `packs: CoachPageOffer`, what the rows of an offer's packs lead to; `booking` reads
  `coach.takesBookings` (`lily/Features/Coaches/Models/CoachPageOffer.swift:Coach.takesBookings`, `listed &&
  !isDeleted`) where it spelled the two conditions out, with the same meaning.
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.offerLine]`
  (2026-12-12, Phase 4): computed `offerLine: String`, what is asked for as the request's card on the pane
  says it to the coach: `booking.offerFact` since 2026-12-13
  (`lily/Features/Coaches/Models/PackFacts.swift:Booking.offerFact`; `booking.offerLine(for: .coach)` until
  then). Since that date also the computed `packLine: String?`, `booking.packLine(for: .coach)`
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.packLine`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.weeks]` (2026-12-13,
  the corrections round): the booking page as `CoachStartsPicking` now asks it
  ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)): computed `coachZone: TimeZone` and `weeks: [WeekSpan]`,
  `func state(of week: WeekSpan) -> CoachScheduleState` in the place of the computed `state`, and `func
  show(_ span: WeekSpan)`, internal where it was private. New members: `var kept: [String: KeptWeeks]` (the
  starts read so far, by the offer's id; internal for the `+Starts` file and not for a view to set), `let
  reads = StartsFlight()` (`lily/Features/Coaches/Services/StartsFlight.swift:StartsFlight`) and `func
  endReads()`, which the view calls as the page leaves the screen. Private: `read(waitingForNextWeek:
  Bool) async`, what `load()` and `reload()` both run. Gone: `state`, the nested `WeekKey` and `Answer`,
  `answers`, `failed`, `readStarts(recovering:)`, `saysTheCoachMoved(_:)` and `staleVersion` from the main
  file (the last three live on in `+Starts` and in `KeptWeeks`), and `showsOwnZone` from `+Request`
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state(of:)`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.show`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.endReads`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readShownWeek]`
  (2026-12-13, the corrections round; a new file): the reads of the starts. Computed `nextWeek: WeekSpan?`
  (the week the pages lead on to, `nil` on the last one) and `chosenWeek: WeekSpan?` (the week that holds
  the chosen start); `readShownWeek() async`, `readChosenWeek() async`, `readNextWeek() async` and
  `followWithNextWeek()`, the last the same read as `readNextWeek()` behind a caller that does not wait.
  Called by the main file alone, never by a view. Private: `shownAsk: StartsAsk?`, `aheadAsk(of:)`,
  `keptWeeks(of:)`, `readShown(_:recovering:)`, `readOffScreen(_:)`, `logUntold(_:reading:of:)`,
  `fetch(_:of:)` and the static `saysTheCoachMoved(_:)`
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readChosenWeek`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readNextWeek`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.followWithNextWeek`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.weeks]` (2026-12-13, the
  corrections round): the same change on the page of a session's new time. Computed `coachZone: TimeZone`
  and `weeks: [WeekSpan]`, `func state(of week: WeekSpan) -> CoachScheduleState`, `func show(_ span:
  WeekSpan)` and `func endReads()`; `var kept = KeptWeeks()`, `let reads = StartsFlight()` and `var
  weekBeforeOpening: WeekSpan?` (the week before the one the page opened on, where there is one, until it
  is read ahead), all three internal for the `+Starts` file. Gone: the computed `state` and `showsOwnZone`,
  the nested `Answer`, `answers`, `failed` and `staleVersion`
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.state(of:)`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.show`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.endReads`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readShownWeek]`
  (2026-12-13, the corrections round; a new file): `nextWeek`, `chosenWeek`, `readShownWeek() async`,
  `readChosenWeek() async`, `readNextWeek() async` and `followWithNextWeek()` as on the booking page, and
  `readWeekBeforeOpening() async`, which that page has no need of. Private: `shownAsk`, `aheadAsk(of:)`,
  `readShown(_:)`, `readOffScreen(_:)`, `logUntold(_:reading:)` and `fetch(_:)`
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readWeekBeforeOpening`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.fold(of:)]` (2026-12-13,
  the corrections round): how "Called off" and "Past" stand (`FoldedSessions`,
  [`../Models/EGM.md`](../Models/EGM.md)). `fold(of section: FoldedSessions) -> ListFold`
  (`lily/Core/UI/Layout/ListFold.swift:ListFold`), `shown(_ section: FoldedSessions) -> [Booking]`,
  `shown(_ section: FoldedSessions, in agenda: SessionsAgenda) -> [Booking]` (the same of an agenda already
  in hand), `toggle(_ section: FoldedSessions)`, `showMore(of section: FoldedSessions)` and `showLess(of
  section: FoldedSessions)`. Private: the stored `folds: [FoldedSessions: ListFold]`, the static `folded`
  and `change(_:_:)`. `askToCancel(_:)` lost its `async`
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.shown`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.toggle`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.showMore(of:)`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.showLess(of:)`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.open]`
  (2026-12-13, the corrections round): `open(_ booking: Booking)`, what a tap on a card of the pane calls,
  beside the internal `let onSession: @MainActor (SessionDestination) -> Void` the initializer takes; the
  composition root passes `navigation.pushOnCoaches`
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.share]` (2026-12-13, the
  corrections round): computed `share: CoachPageShare`
  (`lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare`: `awaited`, `none`,
  `link(ShareRequest)`, `sheet`), what the bar's share does; `shareLink` stays. `let area: CoachPageArea`,
  made by the initializer from its `geocoder`, its `cache` and its `logger`; the composition root passes
  the app's geocoder. In the new `CoachPageViewModel+Area.swift`: computed `areaSpot: Coordinate?` (what
  the page's task is keyed on), `areaLine: String?` and `nameArea() async`
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.areaSpot`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.areaLine`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.nameArea`].
- `[lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea]` (2026-12-13, the corrections round;
  a new file): `@Observable final class CoachPageArea`, roughly where a coach without a venue works, in
  words, for a reader of their page; no view model, and a page's alone. `init(geocoder: any
  GeocodingService, cache: any CoachCache, logger: any Logging)`; `name(for coach: Coach) -> String?` and
  `load(for coach: Coach) async`. Private: `named: NamedArea?` (observed) and `asked: Coordinate?`
  (`@ObservationIgnored`) [`lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.name(for:)`,
  `lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.load(for:)`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea]` (2026-12-13,
  the corrections round; a new file): computed `areaToName: Coordinate?` (what the area row's task is keyed
  on), `areaName: String?` and `nameArea() async`. The main file gained `var namedArea: NamedArea?`
  (`lily/Features/Coaches/Models/NamedArea.swift:NamedArea`; written by `nameArea()` alone), and its
  `geocoder` and `logger` are internal for the extension, where they were private
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaToName`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaName`].
- `[lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.shareRequest]` (2026-12-13,
  the corrections round): computed `shareRequest: ShareRequest`, the sheet's link for the system's share
  (`lily/Core/UI/Interfaces/SharePresenting.swift:ShareRequest`), which the sheet's `LinkShareCard` takes
  where it took the bare `link`. `MyPacksViewModel.phase` is gone and `CoachListViewModel.distanceText(for:)`
  keeps its signature (what it answers changed: Invariants).
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetGone]` (gone by 2026-12-16)
  (2026-12-14, after the judges looked)
  (superseded 2026-12-16, the improvements round: `requestSheetGone()`, the private `leadOn(with:)`,
  `requestSheetStands` and `landing` are all gone; the sheet stands on `RequestSheetHost`, which the view tells
  that it has gone and which leads on, [`../State/EGM.md`](../State/EGM.md)):
  `func requestSheetGone()`, the view's word that the request's sheet
  has gone from the screen, called from the sheet's `onDismiss` ([`../Views/EGM.md`](../Views/EGM.md)), and
  the private `leadOn(with booking: Booking)`, which every way a request leads on now goes through. The main
  type gained two stored properties the extension needs, both `@ObservationIgnored` and internal, neither
  for a view to set: `var requestSheetStands = false` (set by the `didSet` of `request` when a request is
  given, cleared by `requestSheetGone()`; since 2026-12-15 `requestSheetGone()` sets it to whether a request
  is up again, and `close()` clears it) and `var landing: Booking?` (the booking the caller is led on with
  once the sheet has gone)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestSheetStands` (gone by 2026-12-16),
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.landing` (gone by 2026-12-16)].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.settleAreaSearch]`
  (2026-12-14, after the judges looked): the `+Area` file gained computed `areaSearchQuery: String?` (what
  the area's search field asks the geocoder about), `func settleAreaSearch()` (the view calls it when the
  field loses the keyboard) and the private `showAreaName(over held: String)` (since 2026-12-15
  `showAreaName(over held: String, or last: String?)`); `nameArea() async` keeps its
  signature. The main file gained `func fill(_ change: (inout CoachDraft) -> Void)`, a change the editor
  makes to its own draft that is none of the coach's
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaSearchQuery`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.fill`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-15, the
  last wave): `func cancel(_ asked: Booking) async`; the signature is the one it had, and the argument is now
  read as the booking the question named. `askToCancel(_:)` and `confirmation: Booking?` are unchanged.
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.cancelAsAsked]` (gone by 2026-12-18)
  (2026-12-15, the last wave): the private `cancelAsAsked() async`, which `confirm(_:)` calls for
  `.cancelSession` and `.cancelRequest`, in the place of the private `cancelNow()`, which is gone. The main
  type gained one stored property, internal and observed like `confirmation`: `var cancelAsked: Booking?`,
  the booking as it stood when the cancel's question was raised, set by `askToCancel()` and taken by
  `cancelAsAsked()`
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.cancelAsked` (gone by 2026-12-18),
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToCancel`].
  (Superseded 2026-12-18, the fixes before the merge: `cancelAsAsked()` and `cancelAsked` are gone; the items of that
  date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea]` (2026-12-15,
  the last wave): the private `showAreaName(over held: String, or last: String?)` (it was
  `showAreaName(over:)`); `nameArea() async`, `settleAreaSearch()` and `areaSearchQuery` keep their
  signatures. No signature changed on `CoachScheduleViewModel` or `NewTimeViewModel`.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.foldedCards(in:)]`
  (2026-12-15, the improvements round: the folds): `func foldedCards(in agenda: SessionsAgenda) -> [[String]]`,
  in the extension that holds `shown(_:in:)`: the ids of the bookings the folding sections draw, one array per
  case of `FoldedSessions`, in `allCases` order ("Called off", then "Past"). Nothing else of the model's
  interface changed for the folds.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.sheet]` (2026-12-16,
  the improvements round: the request's sheet): the initializer's last parameter is `sheet: any
  RequestSheetRaising`, with no default, where `onBooked` stood; it is kept as `let sheet`, internal, since the
  `+Request` file calls it. `LoadKey` is `{ offerID: String?; week: CalendarDay; version: Int; returns: Int }`,
  `returns` being a private stored count on the main type. New: `func requestLedNowhere()`, in the main file.
  (since 2026-12-18 `func requestLedNowhere(after asked: BookingRequest)`)
  Changed: `func requestSheetClosed()` takes no argument. Gone: `onBooked`, `requestSheetStands`, `landing`,
  `requestSheetGone()`, `finishRequest()`, `isSayingHello` and the private `leadOn(with:)`. `request`, `sent`,
  `lastRequest`, `hasBooked`, `beginRequest()` and `submitRequest()` keep their names and types; what they do
  now is under Invariants. The composition root makes the page with the session request's host as `sheet`, in
  `lily/App/AppDependencies+CoachRequest.swift` (`makeCoachScheduleViewModel(for:)`, moved there from
  `AppDependencies+Coaches.swift`)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.init`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.LoadKey`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed`].
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel]` (2026-12-16, the
  improvements round: the request's sheet): `@Observable final class PackRequestViewModel: RequestSheetStanding`
  (`Identifiable` through that protocol), with `typealias Sent = SessionPack`. The initializer's last parameter
  is `sheet: any PackSheetRaising`, with no default, where `onDone` stood (a private `let`). New: the computed
  `logName: String`, `func sentRequest(of sent: SessionPack) -> SentRequest`, `func sheetClosedUnsent()` and
  `func ledNowhere()`. Gone: `sheetClosed()` and the private `isClosed`, `hasLedOn` and `leadOn()`. `id`,
  `coach`, `offer`, `request`, `isRequesting`, `sent`, `pack`, `savingText`, `canSubmit`, `submit()` and
  `isOutdated(by:)` keep their signatures. The composition root hands the model `packSheet`
  (`lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makePackRequestViewModel`), and the coach's page
  raises it there [`lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.init`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.logName`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.sentRequest(of:)`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write(for:about:_:)]`
  (2026-12-18, the fixes before the merge): the initializer is `init(destination: SessionDestination, starting:
  Booking?, repository: any BookingRepository, writer: any BookingWriting, messaging: any SessionMessaging, identity:
  any IdentityProvider, changes: ChangeTracker, words: any BookingWordGating, errorCenter: ErrorCenter, logger: any
  Logging, now: @escaping () -> Date = { .now }, places: (any PlaceKeeping)? = nil, onConversation: @escaping
  (SportGroup) -> Void = { _ in }, onNewTime: @escaping (NewTimeDestination) -> Void = { _ in })`. `words` (no
  default) is the rule every write on the booking goes by and the stay of the app a read is stamped with
  (`lily/Features/Coaches/Interfaces/BookingWordGating.swift:BookingWordGating`); `places` is whether a conversation
  that was waited for may still open (`lily/Core/Navigation/Interfaces/PlaceKeeping.swift:PlaceKeeping`), `NoPlace`
  where none is handed; both are internal `let`s. New: the nested `enum WriteOutcome: Equatable { landed, refused,
  moved, unsent }` and the one write path, `@discardableResult func write(for asked: Booking, about word: BookingWord
  = .booking, _ send: (Booking) async -> Booking?) async -> WriteOutcome`, in the place of `write(_:)`, which answered
  `Bool`; `var asked: Booking?` (observed and internal: the booking as it stood when the question on screen was
  raised), in the place of `cancelAsked`. `isGone` is `private(set)`, and `messaging`, `onConversation` and
  `bookingID` are internal, for the extension files. Private: the nested `Occasion: Hashable { version: Int; stay: Int
  }` (what a read was sent for), `shownInStay: Int` (the stay the booking on screen was asked in; superseded the same
  day, after the last review: `Int?`, `nil` for the opener's copy), `readsOut: [Occasion: Task<Void, Never>]` (a count
  until now) and `readOnce(for:quietly:)`; `readingAt` is gone, and `put` is `put(_ fresh: Booking, askedIn stay:
  Int)`. The class conforms to `BookingHolding` in an extension of the main file: `func copy(of bookingID: String) ->
  BookingCopy?` and `func read(_ bookingID: String) async`. The composition root passes `bookingWords` and `places`
  (`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`)
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.WriteOutcome`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.asked`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.copy(of:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.init`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.message]` (2026-12-18, the
  fixes before the merge: a file of its own): what the page offers at a moment, and the conversation. `actions(at:)`,
  `steps(at:)`, `offersAnswer(at:)`, `cancel(at:)`, the same four by the page's own clock (`actions`, `steps`,
  `offersAnswer`, `cancel`), `calendarDraft` and `message() async` stand here with the signatures they had in the main
  file; the file holds no stored property. In `+Confirmations` since the same date, moved from the main file with
  their signatures: `askToApprove() async`, `approve() async` and `approve(message: String?) async -> Bool`. New
  there: `func raise(_ question: SessionConfirmation)`, `@discardableResult func send(_ confirmation:
  SessionConfirmation, on asked: Booking, _ write: (Booking) async -> Booking?) async -> WriteOutcome` and the private
  `callOff(_ asked: Booking) async`; the private `cancelAsAsked()` is gone. In `+NewTime`, `withdrawProposal(_ asked:
  Booking) async` takes the booking its question was raised over, where it took nothing
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.raise`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.send(_:on:_:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve(message:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawProposal`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.init]` (2026-12-18,
  the fixes before the merge): `init(repository: any BookingRepository, identity: any IdentityProvider, writer: any
  BookingWriting, store: any CoachProfileStore, messaging: any SessionMessaging, changes: ChangeTracker, answers: (any
  CoachSideAnswers)? = nil, words: any BookingWordGating, errorCenter: ErrorCenter, logger: any Logging, calendar:
  Calendar = .current, now: @escaping () -> Date = { .now }, places: (any PlaceKeeping)? = nil, onConversation:
  @escaping @MainActor (SportGroup) -> Void = { _ in }, onSession: @escaping @MainActor (SessionDestination) -> Void =
  { _ in })`: `words` has no default, and `places` is `NoPlace` where none is handed. Internal now, for the two
  extension files: the `let`s `words`, `places`, `store`, `logger` and `deviceCalendar`, and `var busy: Set<String>`
  (it was `private(set)`), the bookings a word is out for, read or written. Private and new: `stamps =
  BookingStamps()` (the stay of the app each copy was read in,
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps`), `reread: BookingReread`
  (`lily/Features/Coaches/Services/BookingReread.swift:BookingReread`) and `place(_ fresh: Booking, readIn stay:
  Int)`. The class conforms to `BookingHolding` in an extension of the main file: `copy(of:)` and `read(_:)`. The
  composition root passes `bookingWords` and `places`
  (`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingDashboardViewModel`)
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.copy(of:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.read`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.busy`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.agenda(at:)]`
  (2026-12-18, the fixes before the merge: a file of its own, the main file being at the type-body limit): the pane as
  it reads at a moment. `rating`, `ownCoach`, `isPaused`, `calendar`, `isOnAnotherClock(at:)`, `agenda(at:)`,
  `agenda`, `waitingCount(at:)` and `waitingCount` stand here with the signatures they had in the main file; the file
  holds no stored property, and nothing of what they answer changed. In `+Answers` since the same date: `func
  paneLeft()`, and the private `give(_ asked: Booking, while mayStill: (Booking) -> Bool, _ send: @escaping (Booking)
  async -> Booking?) async -> Given` with the private nested `enum Given: Equatable { landed, refused, moved(Booking),
  unsent }`. `approve(_:message:)`, `decline(_:)` and `cancel(_:)` keep their signatures; their argument is named
  `asked`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.paneLeft`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.give`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.init]` (2026-12-18, the fixes
  before the merge): `init(store: any BookingsStore, writer: any BookingWriting, words: any BookingWordGating, logger:
  any Logging, preloader: any CoachPreloading = NoOpCoachPreloader(), now: @escaping () -> Date = { .now }, routes:
  Routes? = nil)`, `words` a private `let` with no default; `Routes` is `{ messaging: any SessionMessaging; places:
  any PlaceKeeping; navigation: AppNavigation }`. `MyPacksViewModel.Routes` is `{ coaches: any CoachRepository; cache:
  any CoachCache; places: any PlaceKeeping; navigation: AppNavigation }`. In both, `places` stands where `identity:
  any IdentityProvider` stood. `CoachPageViewModel.init` gained `places: (any PlaceKeeping)? = nil`, between
  `onChange` and `onConversation`, a private `let` that is `NoPlace` where none is handed.
  `HomeNextSessionViewModel.init` is `init(store: any BookingsStore, identity: any IdentityProvider, messaging: any
  SessionMessaging, places: any PlaceKeeping, navigation: AppNavigation, logger: any Logging)`, and its private
  `showsHomeRoot` is gone. The composition root hands all four the app's `places`
  (`lily/App/AppDependencies+Places.swift:AppDependencies.places`) and My sessions `bookingWords` as well
  (`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeMySessionsViewModel`,
  `lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel`,
  `lily/App/AppDependencies+PlayerPacks.swift:AppDependencies.makeMyPacksViewModel`,
  `lily/App/AppDependencies+HomeNextSession.swift:AppDependencies.makeHomeNextSessionViewModel`)
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.Routes`,
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.Routes`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.init`,
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.init`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.init]` (2026-12-18, the fixes before the
  merge): `init(editor: CoachProfileEditor, logger: any Logging, notifications: NotificationsViewModel? = nil, onDone:
  @escaping @MainActor (Coach) -> Void, onCoaching: @escaping @MainActor () -> Void = {}, onSchedule: @escaping
  @MainActor () -> Void = {})`; `onCoaching` is a private `let` like the other two, and `finish(_:)` keeps its
  signature. The composition root makes the flow in
  `lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel`, moved there from
  `AppDependencies+Coaches.swift`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.awaitsItsRequest]`
  (2026-12-18, the fixes before the merge): computed `awaitsItsRequest: Bool`, which the pinned bar reads
  ([`../Views/EGM.md`](../Views/EGM.md)); private `send(_ request: BookingRequest) async -> Booking?`, `asItStands(_
  request: BookingRequest) -> BookingRequest?` and `carryOn(as anew: BookingRequest)`. In `+Pack`: `func paysAsShown()
  async -> Bool` and `func holdRequestToPacks()`, internal for `submitRequest()` and not for a view to call. In the
  main file, `func requestLedNowhere(after asked: BookingRequest)`, where `requestLedNowhere()` took nothing.
  `beginRequest()`, `submitRequest()`, `requestSheetClosed()`, `settleRequestPack()`, `canSubmitRequest` and `LoadKey`
  keep their signatures. What names a request on the page is `BookingRequest.id`
  ([`../Models/EGM.md`](../Models/EGM.md)), the id it was first given, which stays when the request goes out under
  another `clientBookingId`: `singlyPaidRequestID` holds it. Of the sheet's interface the page now calls
  `leadOn(with:of:)` and `cameToNothing(_:)` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)). `PackRequestViewModel`
  changed no signature: `sent` is also the pack the caller turns out to hold already
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysAsShown`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.holdRequestToPacks`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere(after:)`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.sent`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel]` (2026-12-22, photos): `@Observable final
  class CoachPhotosModel: SessionObserver`. `init(store: any CoachProfileStore, writer: any CoachPhotoWriting, photos: PhotoDependencies, errorCenter:
  ErrorCenter, logger: any Logging, defersAdding: Bool = false)`. Read: `var pending: [PendingCoachPhoto]`
  (internal for the queue's file; only the model writes it), `private(set) var isWriting: Bool` (an order or a
  removal is on the wire), `stored:
  [CoachPhoto]`, `let limit` (`AppConfig.Media.coachPhotosMax`), `count`, `placesLeft`, `isUploading`,
  `holdsOrder: Bool` (the order cannot be changed now), `standInPick: Data?`, `offersCamera`, `let defersAdding`.
  Write: `func add(_ pictures: [Data]) async`,
  `func reportFailedPick()`, `func retry(_ id: UUID) async`, `func discard(_ id: UUID)`, `func abandon()`,
  `func sessionDidEnd()`,
  `func makePendingCover(_ id: UUID)`, `func makeCover(_ photoID: String) async`,
  `func move(_ photoID: String, before otherID: String) async`, `func step(_ photoID: String, by places: Int) async`,
  `func remove(_ photoID: String) async`,
  `func addReady() async -> Bool`. Built by the composition root: one for the app's lifetime behind the coach's
  own page (`AppDependencies.coachPhotos`, registered with the session's observers) and one per become-a-coach
  flow, which defers adding
  (`lily/App/AppDependencies+CoachPhotos.swift:AppDependencies.makeCoachPhotosModel(defersAdding:)`).
  The upload queue is an extension in a file of its own
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel`]: `drain()`, `send(_:)`,
  `upload(_:for:)`, `settle(_:after:)`, `note(_:for:)`, `holds(_:)`, `files(for:)`, `set(_:for:)` and
  `forget(_:)`, internal so the main file can call them and called by nothing else. For that file the stored
  properties stay in the main one and are internal where they were private: `picked`, `prepared`, `uploaded`,
  `isDraining`, `store`, `writer`, `photos`, `errorCenter` and `logger`.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.photos]` (2026-12-22, photos):
  `let photos: CoachPhotosModel?` (`nil` where the backend takes no photos, and the flow then has no such step)
  and `private(set) var isAddingPhotos: Bool`; the `init` takes `photos: CoachPhotosModel? = nil` after
  `notifications:`. `steps` is `CoachWizardStep.walk(photos: photos != nil)`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.steps`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReportPhotos]` (2026-12-22,
  photos): `var canReportPhotos: Bool`.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.avatarReportTarget]`
  (2026-12-22, the follow-up): `var avatarReportTarget: ReportTarget?`. It replaced `var canReportAvatar: Bool`
  in the review of the same day, so the view no longer builds the target.

- **2026-12-25** (review finding LA2-01). `CoachingScheduleViewModel`: `edits: PendingScheduleEdits`;
  `shownSchedule: CoachSchedule?`, `draw(_:in:)`, `settle(_:landed:)`, `callOffEdits(of:notStandingOn:)`,
  `write(_:in:_:)`, `askForOwedRead()` (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Edits.swift`).
- **2026-12-25** (review finding LA3-01). `CoachScheduleViewModel.init` and `NewTimeViewModel.init` take `stay:
  @escaping () -> Int = { 0 }`; both have `startsVersion: Int` and `readAfterAStartsTimeCame()`
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift`); `CoachScheduleViewModel.LoadKey` is
  declared in the `+Starts` file.

- **2026-12-26.** `CoachReviewsViewModel.fillIfEmpty() async`
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.fillIfEmpty()`].

## Invariants

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.init]`: the filter is the stored
  one, else the default, passed through `CoachFilter.judged(in: currencyCode())`. A snapshot is a hint for the
  first frame, never an answer: `freshness` stays `ContentFreshness.standard` after seeding, so the first
  `loadIfStale` still requests. A snapshot kept for another sport than the filter names is not used. Since 2026-12-10 the coaches of a
  snapshot that is used go into `cache` (`cache.store(snapshot.coaches)`): what Find shows on its first frame
  is what a page opened elsewhere may start from.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.updateFilter]`: the one way the
  filter changes. The change is applied to a copy, judged in the user's currency again (a price cap set in another
  currency goes), stored through `filterStore.save` and logged; nothing is requested here. A new sport reaches the
  backend through the next `loadIfStale`, which the root's task starts
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale]`: loads only for a
  reason. `freshness.decision(now:version:userID:position:)` answers `.stale(reason)` (never loaded, changed
  elsewhere, caller changed, older than `AppConfig.Lists.staleAfter`, a position that arrived or moved), which
  loads; `.fresh`, which loads only when `contentSport != filter.sport`; or `.waitAfterFailure`
  (`AppConfig.Lists.retryAfterFailure`), which loads only when the filter names another sport than the one the
  failed request carried (`attemptedSport`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load]` (rewritten 2026-12-07,
  slice Y6a; it was a `guard !isLoading` inside the caller's task): the load is the model's own task. A call
  made while a run is in flight (`loadRun` set) awaits that run and asks nothing itself; otherwise the load
  generation is captured, an unstructured `Task` holding the model weakly is stored in `loadRun` and awaited.
  The run belongs to the list, not to the view's task that asked: that task is keyed on the sport and cancelled
  by every change of it, and a caller cancelled meanwhile takes no request down with it.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.runLoads]` (2026-12-07, slice
  Y6a): one request after another until the list is the one the filter names. `isLoading` is true for the whole
  run. Each turn is one `performLoad(near: userLocation, sport: filter.sport)`, both read at that moment. After
  an answer that was kept, a non-nil `stalenessReason` (a sport picked, a sign-in, a position that arrived or
  moved, a change recorded while the request was out) earns the next request at once; after one that was not (a
  failure, a cancellation, an answer dropped for a caller who signed out) the run goes on only when the filter
  has since named another sport than the one the request carried (`attemptedSport != filter.sport`). A `clear()`
  meanwhile ends the run right after its request, without touching `isLoading` or `loadRun`, which `clear()`
  already reset for the next caller. The run ends by clearing `isLoading` and `loadRun`.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad]`: the version, the
  caller and the sport are taken before the request. A signed-in caller's answer is dropped when
  `identity.currentUserID` changed in flight; a guest's is kept. A kept answer sets `contentSport`, goes through
  `keep`, goes into `cache` (2026-12-10: `cache.store(loaded)`, after the caller's check, so an answer for a
  caller who signed out is not kept for the next) and records a success; a cancellation is swallowed; any other failure records a failure, is logged at
  error and reported, and the coaches on screen stay.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.keep]`: every list write goes
  through `keep(_:for:)`, which sets `coaches` and saves the snapshot (the sport with the coaches) in one step: a
  load saves under the caller captured before the request, `replace` under the current caller; `clear()` saves
  nothing.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStaleNearTheUser]`:
  `HeadStart.give(AppConfig.Location.firstFixWait, ...)` lets `loadUserLocation` run before `loadIfStale`, so the
  first answer is the one ranked around the user. `loadUserLocation` asks for the position on every call, keeps a
  fix, and calls `loadIfStale` when the position is not the one the content was loaded for and no load is in
  flight.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.replace]`: takes a coach as their
  page just read them. A coach the list does not hold is not added (the backend's order cannot be guessed), an
  equal one changes nothing, one who is no longer `listed` leaves the list, any other replaces the card in place.
  It records no change on the tracker.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.clear]`: bumps the load
  generation, cancels and forgets the run in flight (`loadRun`, since 2026-12-07, slice Y6a), resets `isLoading`,
  `coaches`, `query`, `contentSport`, `attemptedSport`, `startedFromSnapshot` and `freshness`. The filter stays:
  it is the device's, not the account's.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches]`: the
  coaches that pass `filter.matches(_:from: userLocation)` and answer the search, in the backend's order. The
  search reads the name, the headline and the sports' names through `String.matchesSearch`
  (`lily/Core/Localization/String+SearchMatching.swift`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.state]`:
  `CoachFindState.resolve` over `isInitialLoad || awaitsAnswerForSport`, `loadFailed`, whether coaches are held
  for the sport the filter names, whether any is visible, and whether the filter is active or the trimmed query
  non-empty. `isInitialLoad` is `!startedFromSnapshot && !freshness.hasLoaded && !loadFailed`, false when any
  snapshot (even an empty one) was found. `awaitsAnswerForSport` is true while the held coaches were asked for
  another sport than the filter names and no load failed.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.filterLine]` (2026-12-10):
  `CoachFilterLine(filter).text` while `filter.isActive`, else `nil`: the criteria in words, what Find says
  beside the button's count ([Models](../Models/EGM.md); `CoachFilterLineTests`).
- `[lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.filterPanelOpened]`: drops
  a price cap kept from before the user changed their currency, through `updateFilter`, and does nothing
  otherwise. `showEverything()` empties the query and clears the filter; `priceScale` is cut to `coaches` (not the
  visible ones) in the user's currency. Since 2026-12-07 (slice Y6a) it is `CoachPriceScale(coaches:
  currencyCode: cap: filter.maxPrice)`: a cap in force is always on the scale, a list at one price runs from
  nothing up to it, and the scale is `nil` only when no coach on the list is priced in the user's currency and
  no cap is set in it ([`../Models/EGM.md`](../Models/EGM.md)); the filter's price row then names the currency
  from `priceCurrencyCode` (`currencyCode()`) instead of showing a slider that cannot move.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.chat]`: `.none` with
  `AppConfig.FeatureFlags.chat` off, before there is a coach, for a deleted coach and on the caller's own page;
  otherwise `.signIn` for a guest and `.open` for a signed-in caller. `booking` is `.none` before there is a
  coach, for one who is not `listed`, for a deleted one and on the caller's own page; otherwise the same two. A
  paused coach therefore offers the chat alone.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]`: reads the coach and the
  first page of reviews side by side (`async let`). A read coach becomes the page's own copy, which `coach`
  answers first, clears the failure, goes
  into `cache` (2026-12-10) and is handed to `onChange`. `.coachNotFound` sets `isGone`, keeps the coach the
  page was drawing as its own copy (it closes on what it shows), removes the coach from
  `cache` (2026-12-10) and records a change on the tracker; any other failure is noted, and `loadFailed` is
  that note while there is no coach to show, so a failed reload keeps the page. Such a failure also makes the
  coach the page was drawing its own copy (2026-12-10): a page that drew the cache's coach keeps them when the
  cache lets them go (pushed out by newer ones, swept with the session), so what is on screen never gives way
  to the retry; with nothing drawn there is nothing to keep, and a coach stored later is still read from the
  cache. One popup at most: the
  coach's failure is reported, the reviews' failure only when the coach was read. A cancellation is silent in
  both. A reviews answer replaces `reviews` and the cursor and sets `hasLoadedReviews`.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.retry]` (2026-12-10): every
  `load()` that sends its reads first clears both failure notes (the coach's and `reviewsFailed`), so what
  failed last time is awaited again while the reads are out: `state` goes from `.failed` back to `.loading`
  and the reviews section from its retry to its wait, and a read that fails again brings the retry back. A
  cancelled read leaves the notes cleared; the view's task reads again. `load()` counts the reads that are out
  (`readsOut`), and `retry()` is `load()` unless one is: a second tap, or a tap beside the view's own reload,
  sends nothing and reports nothing, since the answer on its way is the one awaited. `load()` itself is not
  held back by the count: the view's task restarts it on every change to coaches, and that read must go out.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]` (2026-12-07, slice Y6a):
  a coach who is gone is not asked for again. `load()` returns at once while `isGone`, before the "opened" line
  and before either request: the change the gone coach recorded restarts the view's task, which is keyed on the
  counter, and that run must ask nothing. So a gone coach costs one read of the coach, one popup, one change
  recorded and the pop, however often the page is asked to load. It is logged at warning, not at error: a state
  the page expects.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsFailed]` (2026-12-07,
  slice Y6a): true when the reviews were asked for and never answered: a failed reviews read sets it to
  `!hasLoadedReviews`, so reviews already on the page keep it false, and an answer clears it. Since 2026-12-10
  the start of every read clears it too (`retry`, below), so a cancellation leaves it false. The section
  offers "Try again" where the cards were awaited, which reads the page again (`retry()`).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.coach]` (2026-12-10): a coach's
  page never opens on nothing when anything is known of the coach. `coach` is computed on every read: what the
  page read itself, else the opener's copy (`destination.preview`), else the coach the session's cache holds
  for the id; the opener's copy wins over the cache, since the list that handed it over is kept current by
  `onChange`. The cache is observable ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) and is read only while
  the page has neither of the other two, so a coach the fetch-ahead stores while the page is open, its own
  read still out or failed, shows at once with the bar, and a view that drew the page without a coach is told.
  The cache is a hint: `load()` reads the coach on every call whatever the page draws, and stores what
  it read. `loadFailed` is true while the page's last read failed, none has been sent since, and there is no
  coach to show, so a coach stored after a failed read takes the retry's place. `intro` is `destination.intro` while there is no coach and `nil` once there is one: what a booking's
  card knew of the coach (the name and the sports, [`../Models/EGM.md`](../Models/EGM.md)), which the header
  draws meanwhile. `title` is the coach's shown name, else the intro's, else empty (a page opened on an id
  alone), so the bar is titled from the first frame whenever a name is known. `chat` and `booking` stay
  `.none` while only the intro is known: nothing can be offered of a coach who was not read
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.title`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.intro`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.state]` (2026-12-10): how far
  the page has come, as a `ListState` its view's fades are keyed on: `.content` with a coach, whatever a later
  read does; without one `.loading` until a read failed and `.failed` from then (`loadFailed`), `.loading`
  again while the next read is out, and `.content` when one answers or the cache gains the coach. Never
  `.empty`.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsDestination]`: `nil` until
  the reviews loaded and while `coach.rating.count` is not greater than `shownReviews.count`; otherwise the coach,
  every loaded review and the next cursor. `shownReviews` is the first `AppConfig.Coaches.pageReviewCount` (4).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message]`: runs only while
  `chat == .open`. Since 2026-12-11 the page keeps no flag of its own (`isStartingConversation` and its `guard`,
  removed 2026-12-11): the single flight is the starter's. `ConversationStarter.start(with:)` opens one
  conversation at a time and answers `nil` to a start asked for while another is out, whoever it is for, so a
  second tap while one is opening is dropped there, with no request and no popup; a starter is one screen's
  own, never shared, and the composition root makes one per page (`makeConversationStarter()`)
  [`lily/Features/People/Implementations/ConversationStarter.swift:ConversationStarter.start`].
  A conversation that `conversations.start(with:)` answers, which is then already in Mine
  ([`../../People/Implementations/EGM.md`](../../People/Implementations/EGM.md)), is handed to
  `onConversation` (2026-12-11, Phase 2) and not kept; after a failure, which the starter reported, nothing
  is handed on.
  (Since 2026-12-18, the fixes before the merge, it is handed on only while the page still stands for the caller who
  asked, `PlaceKeeping`; the item of that date at the end of this section.)
  Until then it was kept in `openedConversation` for the view to push by item. The composition
  root passes `navigation.pushOnCoaches(ChatDestination(group:))`
  [`lily/App/AppDependencies+Coaches.swift:AppDependencies.makeCoachPageViewModel`], so the page's chat is a
  page on the Coaches path, as the Coaching pane's is, and the path says what covers the page: a landing on
  this coach's page while its chat stands over it finds a path that moved on and lands anew, the page alone
  over its pane and the chat gone ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The
  view model holds no conversation and knows no navigation.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.recordViewedOnce]` (private;
  2026-12-07, slice Y6a, in place of the public `recordViewed()` the view called on appearance): one
  `coach_viewed` per instance, recorded from `load()` once the coach answered, however often the page loads
  after that. Never for the caller's own page (a coach looking at their own page is no visitor) and never for a
  page whose coach did not answer (one that is gone, a failed read). One "opened" log line per instance
  (`logOpenOnce`), however often the view's task restarts.
  `title` is `coach.shownName` (the tombstone's name for a deleted coach, [`../Models/EGM.md`](../Models/EGM.md)),
  empty until a coach opened by id alone answered.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.sessionToReview]` (2026-12-07,
  slice Y5): `bookings.bookingToReview(coachID: coachID)`, read on every access: the first of the caller's
  bookings with this coach whose `canReview` the backend set ([`../State/EGM.md`](../State/EGM.md)), `nil` when
  there is none, for a session with another coach and once the session was reviewed. The view model holds no
  booking and judges no eligibility itself; while the value is non-nil the page offers "Write a review"
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport]` (2026-12-07, slice
  Y5): a review may be reported by anyone signed in but its author: `false` for a guest
  (`identity.currentUserID == nil`) and for a review whose `authorId` is the caller's id, `true` otherwise. It
  reads the identity at the call and sends nothing. `CoachReviewsViewModel.canReport(_:)` is the same rule
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.canReport`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.shareLink]` (2026-12-11,
  Phase 2): the link to this page, for the bar's share: `CoachShareLink(coachID: coach.id).url`
  ([`../Models/EGM.md`](../Models/EGM.md)), built on every read from the coach on screen. `nil` while no
  coach is held (a page that waits or draws the opener's intro alone, and one that turns out to be nobody's,
  so it hands out nothing), for a coach whose account is gone (`isDeleted`) and for an id no link can carry.
  A paused coach's page and the caller's own have one. The view model only hands the link out: whether it
  goes to the system's share or, on the caller's own page, raises the sheet with the QR code is the view's
  ([`../Views/EGM.md`](../Views/EGM.md)) (until 2026-12-13: since then the view model says which, as
  `share: CoachPageShare`, and the view only carries it out; the corrections round's bullets at the end of
  this section). The meeting point has no member here: it is a field of the `Coach`
  that `coach` answers, which the page's "Where" reads.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore]`: runs only with
  a cursor and no page in flight (`canLoadMore`); the page is appended without a review already held (by id) and
  the cursor moves on, so the last page ends the paging. `refresh()` bumps a generation, and a page that answers
  for an older generation is dropped; its own answer replaces `reviews` and the cursor. A failure of either keeps
  the list, is logged at error and reported; a cancellation is silent.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refresh]` (2026-12-07,
  slice Y5): a refresh reads the coach and the first page side by side (`async let`), having taken
  `changes.version` before the two requests. Only with both in hand, and only for the newest generation, `coach`,
  `reviews` and the cursor are replaced and `version` becomes the version taken, so the average and its bars are
  those of the reviews listed. When either read fails nothing is replaced and `version` stays, so the list is
  still stale for the next occasion. `version` starts as `changes.version` in `init`: the page handed its reviews
  over at that one.
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale]`
  (2026-12-07, slice Y5): does nothing while `version == changes.version`; otherwise it is `refresh()`. The view
  runs it on every appearance and on every change to anything of coaches
  ([`../Views/EGM.md`](../Views/EGM.md)), so a review just posted starts the list over and an unchanged counter
  costs no request.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state]` (2026-12-07,
  slice Y3): `.empty` without an offer (a coach who has none). With an answer kept for the offer and week on
  screen, `.empty` when its grid holds no cell and `.grid` otherwise; without one, `.failed` when the pair's read
  failed and `.loading` until then. `loadKey` is the offer's id, the week's first day and `changes.version`: the
  view keys its task on it, so another offer, another week and every change to anything of coaches ask for the
  starts on screen. Since 2026-12-13 the computed `state` is the function `state(of week: WeekSpan)`, asked
  of any week of `weeks` and not of the one on screen alone: `.empty` without an offer, else what
  `KeptWeeks.state(of:)` of the offer on screen answers by the same four rules, `.loading` while nothing is
  kept for that offer; a week that was read ahead holds its grid before it comes on screen
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.state(of:)`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load]` (2026-12-07):
  does nothing without an offer, and nothing when the answer kept for the pair was asked at the current
  coach-changes version, so going back to a week or an offer the screen has seen costs no request. Otherwise it
  asks for the starts of the offer over `week.query(in: coach.zone)`, the coach's dates the device's week
  touches (seven, or eight where the zones differ), and keeps `WeekGrid(slots:span:horizon:)` (since 2026-12-07,
  slice Y6a, with `now()` plus `AppConfig.Coaches.bookingHorizon` as the horizon: a start past it is left out of
  the grid rather than drawn as taken, [`../Models/EGM.md`](../Models/EGM.md)) under the pair and the
  version taken before the request, so an answer that lands after the week was flipped is stored for its own
  week and never drawn as another's. A kept answer clears the pair's failure and is followed by
  `dropChoiceIfGone()`. A change to anything of coaches makes every kept answer stale, not gone: the pair on
  screen is read again while its old grid stays up, another week when it is next shown. A cancellation is
  silent; any other failure is logged at error and reported, and marks the pair failed only when no answer is
  kept for it, so a failed first read offers a retry and a failed re-read keeps the grid. The method is not
  single flight; the view's task cancels the read it replaces (both superseded 2026-12-13: the reads are the
  page's own, one at a time through `StartsFlight`, each in a task of its own, so the view's task, restarted
  by every move, takes no request down and a week whose read is out is waited for, never asked for twice;
  the week on screen brings the week after it in the same request where one request holds the days of both,
  and `load()` then reads, quietly, the week of the choice and the week the pages lead on to: the corrections
  round's bullets at the end of this section). Since 2026-12-07 (slice Y5) two steps come before
  all of this: once `hasBooked` is set (a request went through, below) `load()` reads nothing at all, and the
  coach is read again first when the counter moved (`readCoach`, below), so the starts are asked for the offer
  as it now is. Since 2026-12-07 (slice Y6a) a page that closed (`isClosed`) reads nothing either, and the read
  of the starts is the private `readStarts(recovering:)`, which `load()` runs once with `recovering: true` (the
  entry after next; since 2026-12-13 it is the private `readShown(_:recovering:)` of the `+Starts` file, run
  through `readShownWeek()`). Since 2026-12-11 (Phase 2) `hasBooked` holds while the sheet that says the request was
  sent stands, and after it: a `load()` started meanwhile reads nothing, and one that was already out when the
  request went through finishes its reads and keeps the coach and the grid it read, but closes neither that
  sheet nor the page under it (`close`, `adopt` and `dropChoiceIfGone` below).
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach]` (private;
  2026-12-07, slice Y5 as `refreshCoachIfStale`, renamed and widened in slice Y6a): a change to anything of
  coaches may be an offer the coach edited or removed (a request refused as `OFFER_CHANGED`, `OFFER_NOT_FOUND`
  or `COACH_NOT_FOUND` says so, and the writer then records a change,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)). `coachVersion` starts as `changes.version` in
  `init`: the opener's copy counts as read when it was handed over. `load()` calls `readCoach()` only while
  `coachVersion` differs from the counter's version. It asks `repository.coach(id:)`; with an answer,
  `coachVersion` becomes the version taken before the request and the answer goes through `adopt(_:)`. It
  answers whether the page now shows a coach who can be asked: `true` for a listed coach; `false`, after
  `close()`, for one who is no longer `listed` (adopted first, closed silently: a warning line and no popup, the
  page behind says why) and for `AppError.coachNotFound` (a warning line and that error reported, the one popup
  of a coach who is gone); `false` without closing for any other failure, which is logged at warning and not
  reported: the starts' read that follows reports its own, one popup; `coachVersion` stays, so the next load
  asks again. A cancellation is silent. `reload()` does not force this read: it runs through `load()` and reads
  the coach only when the counter moved.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readStarts]` (gone by 2026-12-15) (private;
  2026-12-07, slice Y6a): a read of the starts refused as `AppError.offerNotFound` or `AppError.coachNotFound`
  says the coach on screen is not the coach the backend holds (the page was opened on a copy that is no longer
  true, a Find card kept from the last launch). It earns, once per `load()`: a warning line, one `readCoach()`
  and, when that answered `true`, one more read of the starts with `recovering: false`, now for the offer
  `adopt(_:)` left on screen (the same id if the coach still has it, else their first offer; none asks nothing
  and the page is `.empty`). No error line and no popup for the refusal in that case. When `readCoach()` closed
  the page nothing more is read, and the refusal itself is neither logged at error nor reported (the popup of a
  coach who is gone is `readCoach`'s). When the coach could not be read for another reason, or the second read
  is refused again, the refusal is an ordinary failure: logged at error, reported, and the pair marked failed
  when no answer is kept for it. Since 2026-12-13 the method is `readShown(_ ask: StartsAsk, recovering:
  Bool)` in the `+Starts` file, with the same recovery, and three rules more: the second read is made only
  where the page, with the coach as read, still asks for these very starts (`shownAsk == ask`; starts the
  coach as read asks for instead are the next read's); a failure of a read the page no longer asks for (it
  moved to another week or offer, or a change made the read an old one) is logged and told to nobody, since
  the read the page asks for now speaks for it; and nothing is marked or reported on a page that closed, or
  whose task was cancelled, while the coach was read
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readShownWeek`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.isClosed]` (2026-12-07,
  slice Y6a): set by the private `close()` and never cleared: `selectedStart`, `request` and `lastRequest` go
  with it, which closes the request sheet, and the view pops the page when the flag turns true
  ([`../Views/EGM.md`](../Views/EGM.md)). A closed page reads neither the coach nor the starts again, however
  often its task restarts. The same path serves a refusal under a request: the writer reports it (its popup) and
  records a change for `OFFER_NOT_FOUND` and `COACH_NOT_FOUND`, the view's task restarts, and `load()` reads the
  coach: an offer that is gone closes the sheet over what the coach offers now (`adopt`), a paused coach closes
  the page with no second popup, and a coach who is gone closes it with `readCoach`'s report after the writer's:
  the same refusal is presented twice, the second popup taking the first one's place (`ErrorCenter` keeps one).
  No test pins that last case. Since 2026-12-11 (Phase 2) `close()` does nothing once `hasBooked`: a request
  that went through meanwhile keeps the page its sheet stands on, so `isClosed` stays `false` and neither the
  choice nor the request goes; the read that found the coach paused or gone still writes its warning line,
  and still reports a coach who is gone
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.close`]. Since
  2026-12-13 `close()` also ends the reads of the starts that are out (`reads.end()`), before the choice and
  the request go.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.adopt]` (2026-12-07,
  slice Y5): the coach as just read replaces `coach`. The offer on screen follows its id (`Coach.offer(id:)`);
  when the coach no longer has it, `offer` becomes the coach's first offer, `nil` for a coach without one. While
  the offer found has the same terms as the one the screen showed (`CoachOffer.hasSameTerms(as:)`: the id, the
  length and the price; the name is no term, [`../Models/EGM.md`](../Models/EGM.md)) nothing else changes, so a
  renamed offer, or an edit of another offer, keeps the choice and the request sheet. Otherwise (another length,
  another price, or the offer is gone) every answer kept for the shown offer's id is dropped, `selectedStart`,
  `request` and `lastRequest` are cleared, which closes the request sheet, and the drop is logged at info; the
  starts of the offer now on screen are then asked for anew, and the next request is a new one with a new id
  and the new terms. A page that showed no offer adopts the coach and its first offer and drops nothing. Since
  2026-12-11 (Phase 2) nothing is dropped once `hasBooked` either: the coach and the offer on screen are
  still replaced, and the kept answers, the choice and the request stay, whatever became of the offer's terms.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.reload]` (2026-12-07):
  pull to refresh and Try again. Every kept answer is marked stale (a version no counter holds), the failure of
  the pair on screen is cleared, so the page shows the awaited week's empty place or its old grid, and `load()` runs.
  Since 2026-12-13 the marking is `KeptWeeks.renewed()` on every offer's weeks (each grid stays up, every
  failure is cleared), and what runs is the private `read(waitingForNextWeek: false)`: the coach where a
  change may have been theirs, the week on screen and the week of the choice are awaited, and the week the
  pages lead on to follows through `followWithNextWeek()` with nobody held until it answers, so the
  pull-to-refresh control lets go once the week on screen is read.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.canShowPreviousWeek]`
  (2026-12-07): false on the week that holds `now()`, so the page never shows a week before this one.
  `canShowNextWeek` is false when the next week begins later than `AppConfig.Coaches.bookingHorizon` from
  `now()`: nothing in it could be asked for. `showPreviousWeek()` and `showNextWeek()` do nothing where the
  matching flag is false; a week that is shown clears the choice (until 2026-12-13: since then the choice
  stays where it was made while another week is on screen, and the two methods go through the protocol's
  `show(_:)`, which takes any week of `weeks` but the one on screen). Since 2026-12-12 (Phase 3) the two flags
  ask the week itself (`week.hasPrevious(at: now(), calendar: calendar)` and `week.hasNext(at: now())`,
  `lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.hasPrevious`), as the page of a session's new
  time does; the rules are the ones above.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.select]` (2026-12-07):
  the choice is always a free start of the grid on screen, one at a time (since 2026-12-13: a free start of
  the offer on screen, which stays chosen while its week is a page away; the pinned bar keeps spelling it).
  Only a `.free` cell is a choice: a
  tap on it sets `selectedStart`, a tap on the chosen one clears it, and a taken or closed cell changes nothing
  (since 2026-12-15 `select(_:)` ends with `dropChoiceIfGone()`: a tapped start the newest answer for its
  week holds as taken is cleared at once).
  `chooseOffer(id:)` with the offer on screen, or with an id the coach does not have, changes nothing; another
  offer replaces `offer` and clears the choice, since it has other starts. `selectedEnd` is the chosen start
  plus the offer's minutes, `nil` without a choice. `isSelected(_:)` is true for the `.free` cell of the chosen
  start alone; since 2026-12-12 (Phase 3) it is the one the protocol's extension gives both pages that pick a
  start (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.isSelected` (gone by
  2026-12-26: a week's chosen start is `WeekSpan.choice(_:)` of `selectedStart`, read by the views)), read off
  `selectedStart`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.dropChoiceIfGone]`
  (2026-12-07): after every answer that lands, a chosen start the grid kept for the pair on screen no longer
  offers free (`WeekGrid.isFree(_:)`) is cleared, and `request` with it, which closes the request sheet; logged
  at info. A re-read that still offers the start leaves the choice and the sheet alone. This is how a start
  taken meanwhile closes the sheet: the view model never looks at the refusal, the writer makes the grid stale
  (`BookingWriter`, [`../Implementations/EGM.md`](../Implementations/EGM.md)) and the fresh grid says so.
  Since 2026-12-11 (Phase 2) nothing is dropped once `hasBooked`: the start of a request that went through is
  taken by that very request, and the sheet that says so stays. Since 2026-12-13 the grid asked is the one
  kept for the week that holds the choice (`chosenWeek`), on screen or not, so a start chosen a page away is
  judged by its own week's newest answer; that week is read again, quietly, by `readChosenWeek()` after the
  week on screen (the `+Starts` file).
- `[lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showsOwnZone(in:)]`
  (2026-12-07): true when the device's offset from GMT differs from the coach's at the week's first instant or
  at its last second. It compares clocks, not zone names: a device in Warsaw under a coach in Berlin is false.
  Since 2026-12-12 (Phase 3) it is `week.isOnAnotherClock(than: coach.zone)`
  (`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.isOnAnotherClock`), the same comparison, the
  week's zone being the device's calendar's. Removed 2026-12-13: the model answers `coachZone` (`coach.zone`)
  and the protocol's extension asks the same comparison of whichever week a page draws
  (`lily/Features/Coaches/Interfaces/CoachStartsPicking.swift:CoachStartsPicking.showsOwnZone(in:)`).
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest]`
  (2026-12-07): needs an offer, a chosen start and no request up; an open request is never replaced. Since
  2026-12-11 (Phase 2) it also needs `sent == nil`: a page whose sheet said its request was sent is being
  left and asks for no other (since 2026-12-15 the guard is `!hasBooked`, which is set before `sent` and also
  where a request went through with no sheet to say it on).
  (Since 2026-12-18, the fixes before the merge, also `!isRequesting`: no request is begun while the page's request is
  out; the item of that date at the end of this section.)
  The
  `didSet` of `request` remembers the request as its sheet last closed (`lastRequest`, set whenever `request`
  goes from a value to `nil`; since 2026-12-11 (Phase 2) through `requestSheetClosed(holding:)`, and only
  while `sent` is `nil`, below).
  (Superseded 2026-12-16, the improvements round: the `didSet` keeps the request itself, only while `sent` is
  `nil`, and has the sheet's host take the form down, `sheet.takeDown(_:)`; `requestSheetClosed()` is what the
  host calls for a form that went down unsent.)
  A request started again for the same offer and start takes that one up, its
  `clientBookingId` and its note with it, so a repeat after an answer that never arrived finds the stored
  booking instead of asking for a second; another offer or start gets a new `BookingRequest` with a new id.
  Since 2026-12-07 (slice Y5) "the same offer" is `lastRequest.agrees(with: offer)`: the offer's id, length and
  price as the request carries them ([`../Models/EGM.md`](../Models/EGM.md)), and a new request is
  `BookingRequest(coachID:offer:startsAt:)`, which takes the length and the price of the offer on screen.
  `note` reads `request?.note` (empty without a request) and writes it; `isNoteTooLong` is the request's;
  `canSubmitRequest` is a request up, a note within `AppConfig.Coaches.noteMaxLength` and no request out and,
  since 2026-12-11 (Phase 2), `sent == nil`: the sheet that says a request was sent sends none (since
  2026-12-12, Phase 4, also no read of the caller's packs out, `!awaitsPacks`, and `beginRequest()` holds the
  request, new or taken up, to the caller's packs; see the Phase 4 bullets at the end of this section)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.canSubmitRequest`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-07): single flight (`guard let request, canSubmitRequest`; `isRequesting` is set for the length of
  `writer.request(_:)`).
  (Superseded 2026-12-18, the fixes before the merge: `isRequesting` is set from the tap, over the wait on the
  caller's packs too; what goes out is the request that was tapped, still standing, or nothing; and a booking found
  under the id that has ended is asked anew. The item of that date at the end of this section.)
  With the booking in hand, from the writer's answer or, when the writer answered `nil`,
  from `bookings.booking(id: request.clientBookingId)` (the earlier request under this id stands and the writer
  read the caller's bookings again), since 2026-12-11 (Phase 2) the sheet stays and turns into "Request sent":
  `sent` becomes `RequestSentModel(booking:moment:messaging:logger:now:)`, its moment `now()` and its
  `messaging` the page's, `request` is left as it is, one info line is written and nothing leads on yet
  (`requestSheetClosed`, below); until then `request` was cleared, which closed the sheet, and
  `onBooked(booking)` led on at once. When the sheet closed under the request while it was out (`request` is
  `nil` by then: the grid, read meanwhile, showed its start taken) there is nothing left to say it on: `sent`
  stays `nil`, one info line is written and `onBooked(booking)` leads on at once (since 2026-12-14 through
  `leadOn(with:)`: at once only where the view has said that the sheet has gone, else once it says so; the
  bullet of that date at the end of this section).
  (Superseded 2026-12-16, the improvements round: with its sheet up the page hands `sent` to the sheet's host,
  `sheet.say(_:of:on:)`, which leads the caller on; with the sheet down it writes no line and calls
  `sheet.leadOn(with:)`, and the host leads on at once, or nowhere where the sheet had yielded; and `sent` may
  be cleared again, `requestLedNowhere()`. The bullets of that date at the end of this section.)
  Without a booking nothing
  changes here: the writer reported the refusal, and the sheet stays for another try
  with the same request unless the grid, read again, no longer offers the start (since 2026-12-12, Phase 4,
  one thing does change: a refused request is held to the caller's packs again, after a read of them when
  it named a pack, so its `packID` may move; see the Phase 4 bullets at the end of this section). The view
  model reports no
  error of a request itself. Since 2026-12-07 (slice Y5) `hasBooked` is set with the booking in hand, before the
  sheet closes: the change the writer recorded restarts the view's task, and `load()` then reads neither the
  coach nor the starts on a page that is being left. A request refused because the coach changed the offer
  (`AppError.offerChanged`) leaves the sheet up at first like any other refusal; the load the recorded change
  starts reads the coach again and `adopt(_:)` closes the sheet. Since 2026-12-07 (slice Y6a) a request refused
  as `AppError.offerNotFound` or `AppError.coachNotFound` goes the same way: the offer that is gone, the paused
  coach and the coach who is gone are settled by that load (`isClosed`, above), not here.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed]`
  (2026-12-11, Phase 2)
  (superseded 2026-12-16, the improvements round: `requestSheetClosed()` takes no argument, is called by the
  sheet's host for a form that went down unsent, and only lets the request go; a sent page's closing and the
  leading on are the host's, and `sent` is no longer set once and never cleared; the bullets of that date at the
  end of this section):
  what the `didSet` of `request` runs whenever `request` goes from a value to `nil`:
  Done, a swipe down, Cancel, or the page's own drop of the choice. While `sent` is `nil` the closed request
  is kept as `lastRequest` for the next Continue on the same session, as before. Once the sheet said its
  request was sent, the caller is led on: one info line and `onBooked(sent.booking)` (superseded 2026-12-14:
  one info line and `leadOn(with: sent.booking)`, which runs `onBooked` only once the sheet has gone from the
  screen, `requestSheetGone()`; the bullet of that date at the end of this section). Exactly once: `sent` is
  set once and never cleared, `beginRequest()` opens no request while it is set, nothing else gives `request`
  a value, and `close()`, `adopt(_:)` and `dropChoiceIfGone()` leave `request` alone once `hasBooked`, so
  `request` goes to `nil` one time and no read closes the sheet behind the caller's back. With the case in
  `submitRequest` above (the sheet had closed under the request), a request that went through leads on once,
  whichever way its sheet closed.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.finishRequest]` (gone by 2026-12-16)
  (2026-12-11, Phase 2)
  (superseded 2026-12-16, the improvements round: `finishRequest()` and `isSayingHello` are gone; Done and the
  drag that ends the sent page are `RequestSheetHost.finish()`, dropped while
  `SessionRequestStanding.holdsSheet(saying:)` answers `sent.isSending`, and the view locks the swipe by the
  host's `isHeld`, [`../State/EGM.md`](../State/EGM.md)):
  Done on "Request sent". Nothing unless `sent` is set, and nothing while a first
  message is on its way (`isSayingHello`, which is `sent?.isSending ?? false`): the tap is dropped, so the
  message's outcome is told on the sheet it was written on. Otherwise `request` becomes `nil`, which closes
  the sheet and leads on through `requestSheetClosed` (since 2026-12-14 once the sheet has gone, not while it
  is closing); a second call finds `request` `nil` already and leads
  nowhere. A swipe down clears `request` the same way; the view locks the swipe while `isRequesting` or
  `isSayingHello` holds (`lilyFormSheet(errorCenter:lockedWhile:)`, [`../Views/EGM.md`](../Views/EGM.md)), and
  the model itself does not refuse a `request` set to `nil` from outside
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.isSayingHello` (gone by 2026-12-16)].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.agenda]` (2026-12-07, slice
  Y3): the bookings store is the truth and loads on its own rules ([`../State/EGM.md`](../State/EGM.md)); this
  type holds no booking. `state` is `store.listState`; `agenda` is `SessionsAgenda(bookings: store.bookings, now:
  now())`, built on every read, so a row moves to the past ones by the clock alone; `moment` is `now()`, the
  moment the rows are worded against. `reload()` is `store.reload()`.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.preloadCoaches]` (2026-12-10):
  hands the agenda's bookings to the preloader in the order their cards stand (waiting, upcoming, called off,
  past), so the coaches of the first cards are asked for first (since 2026-12-13 only the bookings whose
  cards are drawn: waiting, upcoming, then what "Called off" and "Past" show, `shown(_:in:)`, which is none
  while a section is folded; opening a section or "Show more" offers the coaches of the cards that came into
  view, since each change of a fold calls it). It decides nothing else: which coaches are
  missing, what is out or failed already, the bound on what is out and the guest are the preloader's
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). The view calls it when the agenda appears and
  whenever it changes ([`../Views/EGM.md`](../Views/EGM.md)); the bookings store, which also loads at launch
  for the review prompt, never does, so a caller who does not open My sessions costs no coach read.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.askToCancel]` (2026-12-07): does
  nothing unless `canCancel(_:)` (so neither the alert nor a cancel is raised for a booking that started, is over
  or has a cancel out). A
  booking whose stored status is `.approved` sets `confirmation` and sends nothing; any other goes to
  `cancel(_:)` at once, so a request the coach has not answered is withdrawn at the tap (until 2026-12-13).
  Since 2026-12-13 the method is synchronous and every booking that can be cancelled sets `confirmation`:
  nothing is sent before the caller's word, for a request the coach has not answered as for a confirmed
  session, because a card is one tap target and a tap that meant the card must call nothing off, and the
  coach is now told of a withdrawal. The question's words are `SessionCancelQuestion(for: booking)`
  ([`../Models/EGM.md`](../Models/EGM.md)); the view sends `cancel(_:)` on the caller's yes. `confirmation` is
  cleared by whoever presents it (the alert's binding), never here.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-07): runs
  only while `canCancel(_:)`: the booking can be cancelled at `now()` (`Booking.canCancel(now:)`: pending or
  approved before its start) and no cancel is out for it, so a second tap is dropped and nothing that started or
  is over is sent (superseded 2026-12-15: the cancel is the caller's word on a question, judged by the booking
  the question named and no longer by the clock; one that still stands as asked is sent also past its start,
  and one that changed behind the question is not sent on that word: the item of that date at the end of this
  section).
  (Since 2026-12-18, the fixes before the merge, the word goes by the rule every word on a booking goes by,
  `BookingWordGating`, and the id stands in `cancelling` from before the gate's look until after the write; the item
  of that date at the end of this section.)
  The id stands in `cancelling` for the length of `writer.cancel(_:)` (removed by `defer`). The
  row moves because the writer puts the answer into the store; nothing is reloaded. A `nil` answer is logged at
  debug and changes nothing here: the writer reported the failure and, for a refusal a stale row earned, put the
  booking as the backend now holds it into the store
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.canCancel`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.open]` (2026-12-11): a card
  opens the session's own page, no longer the coach's: `routes.navigation.pushOnCoaches(SessionDestination(booking:
  booking, role: .booker))`, so the page stands on the Coaches path, the pane being the stack's root, and starts
  from the card's copy of the booking ([`../Models/EGM.md`](../Models/EGM.md)). Without `routes` nothing opens.
  The next session's card, which the view draws from `agenda.next` above the sections, opens the same way
  ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.offersMessage]` (2026-12-11):
  `routes.messaging.offersChat(for: booking, as: .booker)`, `false` without `routes`: no conversation in a build
  without chat, nor with a coach whose account is gone ([`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message]` (2026-12-11): the
  caller is taken before the start (`routes.identity.currentUserID`; without `routes` and for a guest nothing
  starts), then `routes.messaging.conversation(for: booking, as: .booker)`, which answers `nil` where none is
  offered, while another is opening and after a failure, which the starter reported. A conversation that
  answers is pushed on the Coaches path as `ChatDestination(group:)`, where a landing must find it, and only
  while the caller is still the one who asked (`IdentityProvider.isStillCaller`): one that answers after a
  sign-out is dropped, with one debug line, so nothing waits on the stack for whoever comes next.
  (Superseded 2026-12-18, the fixes before the merge: the caller's place is taken before the start,
  `routes.places.stand()`, and the conversation is pushed only while it still stands, `stillStands(_:orDrop:)`: the
  same caller, in the same session, still on the pane. The item of that date at the end of this section.)
  The view
  model keeps no flag and reports no error of a conversation itself.
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.title]` (2026-12-07, slice
  Y5): `AppBranding.Coaches.Review.title(coach:)` over `booking.shownCoachName` (the tombstone's name for a
  deleted coach). `sessionLine` is `AppBranding.Groups.caption` over the offer's name and
  `SessionTimeFormat.session(from:to:relativeTo:)` of the session's start and end worded against `now()`: which
  session the question is about. Both are computed from the booking the sheet was opened with, which never
  changes here
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.sessionLine`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.rate]` (2026-12-07): a tap
  on a star sets that many, as often as the caller likes; a number outside `AppConfig.Coaches.starsRange`
  (`1...5`) and a tap while the post is out change nothing, so a rating once given never goes back to none.
  `stars` is the draft's; `isWriting` is `draft.stars > 0`: the sheet is the question until the first star and
  the whole form from then on
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.isWriting`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.toggle]` (2026-12-07):
  dropped while the post is out; otherwise `ReviewDraft.toggle(_:)`: a tag that was off goes on while fewer than
  `AppConfig.Coaches.maxReviewTags` (4) are chosen, one that was on goes off, the tags kept in the order they
  were chosen. `isChosen(_:)` is whether the draft holds the tag. `text` reads and writes `draft.text` and is
  not gated by the post; `isTextTooLong` is the draft's (the trimmed text over
  `AppConfig.Coaches.reviewTextMaxLength`, 600). `canPost` is `draft.isValid && !isPosting`: at least one star, a
  text within its length and no post out ([`../Models/EGM.md`](../Models/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.canPost`].
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` (2026-12-07): single
  flight (`guard canPost`; `isPosting` is set for the length of `writer.review(_:_:)`), so a second tap while the
  post is out is dropped and a draft without a star or with a text over its limit is never sent. A posted review
  sets `isDone`. When the writer answers `false` it has reported why, and `isDone` is set only when the bookings
  store no longer says the session can be reviewed (`bookings.booking(id:)?.canReview != true`: the booking the
  writer read back after `REVIEW_NOT_ALLOWED`, or a booking the store no longer holds), which is logged at info;
  after any other failure the sheet stays with the stars, the tags and the text for another try. A repeat after
  a lost answer is the backend's stored review again
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). `isDone` is never reset: the sheet closes on it
  ([`../Views/EGM.md`](../Views/EGM.md)). The view model reports no error itself.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.init]` (2026-12-07, slice Y4):
  with a coach in the store, `draft` and `saved` both start as `CoachDraft(coach:)` of it; without one the
  draft is `CoachDraft(timeZone:)` (the device's zone unless one is given) with `weeklyHours` set to
  `[.firstOffered]`, the first rule of general availability, and `saved` stays `nil`. Since 2026-12-08 (slice
  Y7) either draft, and `saved` with it, starts under `names.chosenName ?? ""` as its `displayName`, which is
  also `filledName`: an account still under the backend's default name, or a profile not known yet, starts the
  field empty. `isNew` is `saved == nil`: the edits of someone who is no coach yet stay in the draft until the
  flow sends it. `issues` is `draft.nameIssues + draft.issues` since slice Y7 (`draft.issues` alone before):
  everything that keeps the whole draft from being saved, the name's first, as the about page asks the name
  first. `hasChanges` is true for a new draft and otherwise whether the draft says anything the stored coach
  does not (`!draft.hasSameContent(as:)`, the place bookkeeping aside,
  [`../Models/EGM.md`](../Models/EGM.md)); the name counts, so a coach's changed name alone is something to
  save. `canSave` is no save out, no issue and `hasChanges`
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.canSave`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.issues`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.filledName]` (2026-12-08,
  slice Y7): the name field follows the profile only while nobody touched it. `filledName` is the name the
  field was last filled with from the profile (in `init`, by a fill and whenever a stored coach is adopted). A
  fill (the private `refillName`) reads `names.chosenName ?? ""` and does nothing when that is `filledName`
  already or when `draft.displayName` is no longer `filledName`, which is a name the user typed; otherwise the
  name becomes `draft.displayName`, `saved?.displayName` and `filledName` at once, so a name the profile brought
  is no change (`hasChanges` stays as it was) and no edit of the user's (`CoachWizardModel.noteDraftChanged`
  below). A fill runs at the start of every `prepare()`, after `names.loadIfNeeded()`, and after a write the
  backend refused for want of a name (`save` below). Adopting a stored coach (the private `adopt`, after a
  write that landed and from a coach's `prepare()`) makes `draft` and `saved` `CoachDraft(coach:)` under
  `names.chosenName ?? ""`, never under the coach's own `displayName`: the profile is the one source of the
  name here [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.refillName`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.adopt`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.prepare]` (2026-12-07): since
  2026-12-08 (slice Y7) it first reads the profile when it is not known yet (`names.loadIfNeeded()`) and fills
  the name field, for a coach's editor and a new one alike. Then two
  cases. A coach's editor calls `store.loadIfStale()` and then takes the store's coach as `draft` and `saved`,
  but only while `draft == saved`: an edit is never overwritten by an answer, and an edit never starts from the
  last launch's snapshot. A new editor does nothing when the draft already has a coordinate; otherwise it reads
  `locationService.currentLocation()`, keeps the answer as `position` and sets it as the draft's `coordinate`
  only if the draft still has none when the answer arrives, so a spot chosen meanwhile is kept. The proposed
  spot sets neither `spotPickedOnMap` nor `suggestedName`: it is a proposal, not the user's choice. Without a
  position the coordinate stays `nil` and the spot is left to the map. Since 2026-12-13 the draft's place is
  an area (`CoachDraft.area`, a `CoachAreaDraft`, [`../Models/EGM.md`](../Models/EGM.md)), and `coordinate`
  is read off it: the proposal is written to `draft.area.coordinate` and still sets neither of the area's
  marks, so the area reads as not chosen (`area.isChosen` is false, `areaIssues` is `.placeNotChosen`) until
  the coach taps a suggestion or sets a spot on the map.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.placeSuggestions(for:)]`
  (2026-12-07): `geocoder.suggestions(for:near:)` biased to the draft's `coordinate`, else to `position`, else
  to nothing. `offerDraft(id:)` is `CoachOfferDraft(offer:currencyCode:)` of the draft's offer with that id,
  and `CoachOfferDraft(currencyCode:)`, a new one, for `nil` or an id the draft does not hold; the currency is
  `currencyCode()` as read at the call. `ruleDraft(at:)` is `HoursRuleDraft(rule:)` of the draft's rule at that
  index, and a new `HoursRuleDraft()` for `nil` or an index the rules do not have
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.offerDraft(id:)`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.ruleDraft(at:)`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.apply]` (2026-12-07): one edit
  of the offers or the rules; it answers whether the edit stands. Dropped (`false`) while a save is out. The
  change is made to a copy of the draft. For a new editor the copy becomes the draft and the answer is `true`:
  nothing is judged, nothing is sent and `refusal` is not touched. For a coach's editor `refusal` becomes the
  copy's first issue; with one the answer is `false` and the draft stays; a copy equal to the draft answers
  `true` and sends nothing; any other copy is sent through `store.save` and the answer is whether it landed.
  The draft follows only a save that landed (the stored coach becomes `draft` and `saved`), so after a failed
  save it still reads as stored. What is sent is the draft with the edit, which is the stored coach with the
  edit while the editor holds no other change (the offer's and the rule's editor make none,
  [`../Views/EGM.md`](../Views/EGM.md)). Since 2026-12-08 (slice Y7) a single edit is judged by the route's
  issues only (`changed.issues`, never `nameIssues`) and writes no name: an offer or a rule is not held back by
  a name field the page that edits it does not show. `isSaving` is set here for the length of the store's write
  (reset with `defer`). When the store answers `.nameRequired` the edit does not stand (`false`), `refusal`
  stays `nil` (the store's popup says why), the profile is told its name is unset and an untouched name is
  emptied, as under `save` below, so the coach profile page, opened next, asks for the name before its Save.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]` (2026-12-07): sends the
  whole draft: the flow's last step and the coach profile page's Save. Since 2026-12-08 (slice Y7) it answers a
  `CoachSaveOutcome`, how the save ended, where it answered the stored coach or `nil`. `.notStored`, and nothing
  sent, while a save is out or `issues` holds one, the name's included; it does not ask `hasChanges` (the
  page's button does, through `canSave`). `isSaving` is set for the length of the rename and the store's write
  (reset with `defer`). The name is written before the coach is saved (the private `saveName`): when
  `names.chosenName` is not `draft.trimmedDisplayName` (a name that is new, or an account that never chose
  one) the editor calls `names.rename(to:)` with the trimmed name, so the coach is stored under it and the
  profile agrees; a profile that already holds the name is not written. A rename that throws ends the save as
  `.notStored` with no save sent: a cancellation silently, anything else logged at error and reported through
  `errorCenter`, the one error the editor reports itself. Since 2026-12-07 (slice Y6a) the write depends on
  the editor, and since 2026-12-08 (slice Y7) so does the moment of the rename. A coach's draft: `saveName()`
  first, then `store.save(_:)`. A new editor's (`isNew`): `store.create(draft, after: saveName)`, so the store
  reads the own coach first, sends nothing when that read fails or a coach exists, and runs `saveName` only
  once the backend answered that the caller is no coach; the save follows a rename that went through
  ([`../State/EGM.md`](../State/EGM.md)). Every outcome of the store passes through the private `settle` and
  is answered as it is. `.stored(coach)` is adopted as `draft` and `saved`, under the profile's name;
  `.notStored` (a failure, which whoever found it reported) changes nothing. `.existing(coach)`, a create for
  a caller who is a coach already, changes nothing either: a flow begun before the device heard of the
  caller's coach never replaces the stored profile and never renames the account; the draft and `isNew` stay
  as they were, and the store now holds the coach. `.nameRequired` (the backend holds no name of the
  account's own, `DISPLAY_NAME_REQUIRED`, which the store reported) says the name held here was stale:
  `settle` calls `names.noteNameIsUnset()`, so the profile says so too without a read, and fills the name
  again, which empties a field that still showed the stale name and leaves a typed one. With the field empty
  `issues` starts with `.nameMissing`, and the next save, the name typed, renames before it saves. A coach's
  single edit (`apply`) goes through the private `send`, which is `store.save(_:)` and the same `settle`, and
  never writes a name. (From slice Y6a until `.existing` was added in slice Y7 the editor had a computed
  `storedCoach`, `store.coach` read at every access, by which the flow told a caller who was a coach already
  from a failure; and in slice Y7 at first a new editor renamed before the store had read the own coach.)
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.saveName`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.send`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.settle`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.issues]` (2026-12-11, Phase 2):
  the meeting point is a field of the draft (`CoachDraft.meetingPoint`, [`../Models/EGM.md`](../Models/EGM.md))
  and the editor has no code of its own for it; the file did not change. What follows from the draft: `issues`
  holds `.meetingPointTooLong` while the trimmed text is over `AppConfig.Coaches.meetingPointLimit` code
  points, after the place's issues and before the hours', so `canSave` is off and `save()` answers
  `.notStored` with nothing sent; `hasChanges` counts a meeting point the stored coach does not hold, so it
  alone is something to save; `save()` sends it with the rest, trimmed, and an emptied one clears what was
  stored; a single edit (`apply`) sends the draft with the edit, so the stored meeting point goes along, since
  the save replaces the whole coach. Since 2026-12-13 (the venue is optional, the area required) the draft's
  place issues are `areaIssues`, `venueSpotIssues` and `venueIssues`, in that order before the meeting
  point's: no spot or a spot only proposed, a venue named over a spot that is an area's alone
  (`.venueSpotNotSet`), a venue's name over its limit; a draft without a venue's name is no issue. A meeting
  point counts, and is sent, only beside a venue (`CoachDraft.trimmedMeetingPoint` is `nil` without one), so
  one typed beside no venue neither holds a save nor is something to save. The editor still has no code of
  its own for any of it; what it gained is the name of the area for the coach's own eyes (the `+Area` file,
  the corrections round's bullets at the end of this section).
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.steps]` (2026-12-07, slice Y4):
  `CoachWizardStep.walk`, the seven steps since 2026-12-11 (`intro`, `sports`, `about`, `offers`, `place`,
  `hours`, `preview`; the five in the middle until then; since 2026-12-22 `CoachWizardStep.walk(photos: photos !=
  nil)`, eight with `photos` before `preview` where the flow was handed a photos model), so the stack's root is the page that asks nothing and
  the last step is the look at what players will see. `path` holds the
  entries beyond the stack's root: steps, the pages a step pushes over itself (`.offer(id:)`,
  `.rule(index:)`, `.map`) and, once the coach is stored, the end (`.done`, since 2026-12-11). `isSubmitting` is
  `editor.isSaving`; `canSubmit` is no save out, no issue in
  `editor.issues`, the name's included since 2026-12-08 (slice Y7), and since 2026-12-11 not `isDone`: a coach
  who is stored is not sent again from the end. `prepare()` is `editor.prepare()`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.canSubmit`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.preview]` (2026-12-11):
  `editor.draft.preview(at: now)`, built on every call: the coach the draft would make, as the last step draws
  it with Find's card and a coach page's prices; `nil` while the draft has no spot
  ([`../Models/EGM.md`](../Models/EGM.md)). It sends nothing and changes nothing.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.offersNotifications]` (2026-12-11):
  the end's notifications row. `false` without a `NotificationsViewModel` and until the system said how the
  permission stands (`authorization == nil`); otherwise true for every answer but `.authorized`, so the row
  goes once the permission is granted. `notificationsNeedSystemSettings` is `authorization == .denied`: the
  system's prompt will not come again, only its settings turn the permission on. The model asks for nothing
  itself: the end's page refreshes and enables through `notifications` ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.notificationsNeedSystemSettings`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteDraftChanged]` (2026-12-07):
  a latch while the flow is filled in. Once `isDirty` it stays; until then it is `isUserEdit(since: pristine)`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`) of the editor's draft, where `pristine` is the
  editor's draft as the flow began, so the spot `prepare()` proposed is no edit and a picked sport or a spot set
  on the map is. Since 2026-12-08 (slice Y7) the draft is judged with its name put back to `pristine`'s while it
  is still `editor.filledName`: a name the profile filled in after the flow began is no edit and the flow closes
  without the discard question, and a name the user typed is one. Since 2026-12-11 the latch ends with the
  submit: it does nothing once `isDone`, so the stored coach taking the draft's place is no edit, and a submit that
  stored the coach clears `isDirty` (`submit` below): nothing typed is left to lose, and the end is left
  without the discard question. A meeting point typed on the place page (2026-12-11, Phase 2) is a field of
  the draft the latch compares whole, so it is an edit like any other; not pinned by a test.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.advance(from:)]` (2026-12-07): only
  the page on top may advance (`path.last ?? steps.first` must be the step), so a double-tapped Next never skips
  a step and a step under one of its pushed pages does not move. A step that owns a live issue is refused.
  Otherwise the step after it on the walk is appended to `path`; from the last step nothing is pushed.
  `pop(to:)` makes `path` the steps up to and including the one named, minus the first, which is the root; a
  value that is not on the walk changes nothing
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.pop(to:)`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.allowsNext(from:)]` (2026-12-07):
  true exactly when the step owns none of the live issues: the step's issue is the first of `editor.issues`, in
  the editor's order (the name's issues, then the draft's own), that `CoachWizardStep.owning(_:)` gives to it;
  since 2026-12-08 (slice Y7) the three name issues are the about step's, so Next is off there until the name
  field holds a name of the caller's own. Since 2026-12-11 (Phase 2) `.meetingPointTooLong` is the place
  step's: a meeting point over its limit holds Next there and nowhere else, keeps `canSubmit` off and names
  the place step to the last one (`blockedEarlierStep(before:)`); the model has no code of its own for it.
  Since 2026-12-13 the place step owns `.coordinateMissing`, `.placeNotChosen`, `.placeNameTooLong` (the
  venue's name), `.venueSpotNotSet` and `.meetingPointTooLong`; `.placeNameMissing` is gone with the
  required name, so a place page with a chosen area and no venue lets Next through, and one whose typed
  venue has no spot of its own holds it (`CoachWizardStep.owning(_:)`, [`../Models/EGM.md`](../Models/EGM.md)).
  The first and the last step (`intro` and `preview`, 2026-12-11) own
  no issue: Next is always on on the page that asks nothing. `blockingMessage(on:)` is
  `AppBranding.Coaches.Become.message(for:)` of that issue and `nil` for a clean page.
  `blockedEarlierStep(before:)` is the earliest step of the walk before the one named that does not allow Next,
  `nil` when none does and for a value that is not on the walk
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.blockedEarlierStep(before:)`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit]` (2026-12-07): runs only while
  `canSubmit`, and sends the draft once through `editor.save()`, the name before the coach when it is new.
  Since 2026-12-08 (slice Y7) it switches on the four outcomes of that save and reads nothing else of the
  editor. `.stored`: `isDone` is set, one info line is written and `onDone(coach)` leads on; since 2026-12-11
  `isDirty` is cleared with it and `.done` is appended to `path` before `onDone` is called, so the flow stands
  on its end, over the pane `onDone` led to, until the caller leaves it (`finish`, below); until 2026-12-11
  `isDone` itself closed the shell. Since 2026-12-11 (Phase 2) the coach of that answer is kept as
  `storedCoach`, before `.done` is appended. `.notStored`:
  nothing changes: the failure was reported, by the store or, for the rename, by the editor, and the flow
  stays for another try; a read of the own coach that failed ends here, with the store's popup. `.existing`,
  the guard of 2026-12-07 (slice Y6a) for a caller who is a coach already (the own-coach store's create found
  a coach the device had not heard of when the flow began): `isDone` is set, since 2026-12-11 together with
  `isLeaving`, so the shell leaves at once and nothing is appended to `path` (the end is a new coach's), one
  warning line is written and
  `onDone` leads on with the coach the caller has, the one the outcome carries; nothing was sent, the
  account was not renamed and nothing reaches the popup. (Until slice Y7 that answer was `nil`, and then
  `.notStored`, like a failure's, and the model told the two apart by `editor.storedCoach`, which is gone.)
  `.nameRequired` (slice Y7): the backend asks for a name first, because it does not hold the one this
  device believed it did. One warning line is written and the flow pops to the about step (`pop(to: .about)`),
  the page that holds the name field, which the editor emptied; `isDone` stays `false`, `onDone` is not called,
  and the store's popup says why. The refusal is a state the screen expects, not a fault: nothing is logged at
  error. `noteClosed()` is the flow's
  one real dismissal as its presenter reports it: the first call marks the flow closed and, unless `isDone`, counts
  as abandoned; every later call does nothing. A flow closed on its end, by a button or by a swipe, made a
  coach and is no abandonment
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteClosed`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.finish]` (2026-12-11): the end's
  ways on, `CoachWizardExit.coaching` and `.schedule` ([`../Models/EGM.md`](../Models/EGM.md)). It runs only
  while `isDone` and not yet `isLeaving`, so only from the end and once: a flow still being filled in and one
  that is already leaving do nothing. It sets `isLeaving`, which is what the shell reads as the flow being over
  (the view hands `isLeaving`, not `isDone`, to the shell, [`../Views/EGM.md`](../Views/EGM.md)), writes one
  info line naming the exit and, for `.schedule`, calls `onSchedule()`; `.coaching` calls nothing more, since
  `onDone` already led to the pane under the flow.
  (Superseded 2026-12-18, the fixes before the merge: `.coaching` calls `onCoaching()`, since a link or a notice may
  have landed under the flow after the submit; the item of that date at the end of this section.)
  `isDone` and `isLeaving` are never reset
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.isLeaving`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.shareLink]` (2026-12-11, Phase 2):
  the link to the new coach's page, for the end's share row: `CoachShareLink(coachID: storedCoach.id).url`
  ([`../Models/EGM.md`](../Models/EGM.md)), `nil` before the coach is stored and for an id no link can carry.
  `storedCoach` is set only by a submit that stored the coach (`.stored`) and never reset. A flow that found
  the caller a coach already (`.existing`) keeps none: it leaves at once and has no end to share from. The
  model only hands the link out; the row and the system's share are the view's
  ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.storedCoach`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.keep]` (2026-12-08, slice Y6b):
  what is typed on a pushed offer or rule editor is the model's while that editor's entry (`.offer(id:)`,
  `.rule(index:)`) stands on `path`. A width change re-hosts the flow (cover to sheet or back) and makes its
  pages again from the path; a page made again starts from `typedOffer(on:)` or `typedRule(on:)` instead of
  from nothing, and reports every change of its draft through `keep(_:on:)`
  ([`../Views/EGM.md`](../Views/EGM.md)). `keep` stores only for a step that is on the path at that moment, so a
  page that has already left cannot bring its draft back. Every change of `path` (`didSet`, the private
  `forgetLeftEditors`) drops what was kept for an entry no longer on it: an editor that was saved, deleted or
  backed out of takes its typed draft along, and the next one opened for the same offer or rule starts from
  the editor's draft. The two dictionaries are not observed: a page reads them once, as it is made, and typing
  redraws nothing through the model. Nothing here touches `editor.draft` or `isDirty`
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.typedOffer`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.typedRule`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.forgetLeftEditors`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.state]`
  (2026-12-07, slice Y4): the view model has no store: it holds the coach's side of the bookings itself. `state` is
  `ListState(isInitialLoad: !hasLoaded && !loadFailed, isEmpty: bookings.isEmpty, loadFailed:)`, judged over the
  bookings held, not over the agenda: a list of bookings that are all over reads `.content`, and a failed reload
  keeps what is held. Since 2026-12-11 `hasLoaded` and `loadFailed` are the freshness's (`freshness.hasLoaded`,
  `freshness.loadFailed`: true from a failed read until the next one that answers), no flags of the view
  model's own. `rating` is the store's coach's, `.none` without one; `isPaused` is true only for a stored coach
  who is not `listed`. Since 2026-12-11 (Phase 2) `ownCoach` is the store's coach itself (`store.coach`, read
  on every access), `nil` until the store holds one: the coach the pane's share chip is drawn for
  ([`../Views/EGM.md`](../Views/EGM.md)); no unit test reads it.
  `canAnswer(_:)` is `Booking.canAnswer(now:)` at `now()` and no write out for the booking;
  `canCancel(_:)` the same over `Booking.canCancel(now:)`
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.canAnswer`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.agenda(at:)]`
  (2026-12-11): what the pane shows is a function of the list held and a moment the caller names, on one
  calendar: `CoachingAgenda(bookings: bookings, now: moment, calendar: calendar)`, built on every call
  ([`../Models/EGM.md`](../Models/EGM.md)). The view names the minute its timeline is at, so a request whose
  start passed leaves "To answer", a session that ended is marked on today's line and at midnight today is
  another day, with nothing read for any of it. `agenda`, the property, is `agenda(at: now())`: the pane by the
  clock the writes are judged by. The computed `moment` (`now()`, the moment the cards were worded against) is
  gone (removed 2026-12-11). `waitingCount` is the number of held bookings whose `canAnswer(now:)` holds at
  `now()` (until 2026-12-12 (Phase 3), when the new times clients proposed joined the requests: the entry
  after next): the number in the pane's title, counted by the clock at every read, with nothing read for it
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.agenda`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.waitingCount`].
  Since 2026-12-12 (Phase 3) the agenda built here also carries `proposals`, the confirmed sessions whose
  client proposed a new time the coach has yet to answer, which stand under "To answer" beside the requests
  while each still stands under its day or its week, and `recent`, the confirmed sessions that are over, the
  latest first ("Recent sessions"); both are the model's ([`../Models/EGM.md`](../Models/EGM.md)), and the
  fold of "Recent sessions" is its section's own state, not this type's (`ListFold`,
  [`../Views/EGM.md`](../Views/EGM.md)). The pane answers no proposed time: the `+Answers` file holds the
  approve, the decline and the cancel alone, and a proposal's row leads to the session's own page, where
  `SessionPageViewModel` answers it.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings]`
  (2026-12-12, Phase 3): what the pane holds is `list`, the coach's bookings as they were last read with this
  pane's own writes in place, and `listVersion`, the count of coach changes that read was sent at. `bookings`,
  which the agenda, the state, the count, the clock and the `+Answers` file read, is `list` itself for a pane
  without `answers`. With it, each booking of the list is replaced by what `answers.answer(to: id, after:
  listVersion)` gives, where it gives anything: the booking as a write of any screen answered it for the
  caller as its coach after the list was read (a new time accepted on the session's page, the notes written
  there). Where nothing was replaced the list is returned as it is; otherwise the result is sorted by start
  and then by id, the backend's order, since such an answer may carry another start (a new time that was
  taken). An answer never adds a booking the list does not hold and never removes one. A list read at or
  after the count a write brought the counter to holds that write already, so the answer no longer stands in
  (`CoachAnswerLedger`, [`../State/EGM.md`](../State/EGM.md)); a list dropped for another caller or a guest
  resets `listVersion` to 0 with it. The property is read on every access and observes the ledger, so the
  pane and its title redraw when an answer arrives, with nothing read
  [`lily/Features/Coaches/Interfaces/CoachSideAnswers.swift:CoachSideAnswers.answer`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.keep`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.waitingCount(at:)]`
  (2026-12-12, Phase 3): how many things wait for the coach's answer at the moment named: the bookings of
  `bookings` for which `Booking.waitsForCoach(now:)` holds, a request that can still be answered or a new
  time the client proposed that still stands, each booking once
  (`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.waitsForCoach`). The coach's own proposal waits
  for the client and counts nothing; a request leaves the count at the instant of its start and a proposal at
  its own start or the session's, whichever comes first, with nothing read. It is the same number as
  `agenda(at:).toAnswerCount` at that moment, so a title and the heading under it turn together (since
  2026-12-12, Phase 4, it is the bookings' part of both: the title and the heading add the requests for a
  pack, `CoachPaneCounts.waiting` and `CoachingToAnswer.count`, see the Phase 4 bullets at the end of this
  section). The property `waitingCount` is `waitingCount(at: now())`.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.calendar]`
  (2026-12-11): the pane's one calendar is the device's (`deviceCalendar`, the `calendar` the initializer took)
  with its zone set to the coach's own clock, so its first weekday says where the week begins and its zone
  which day is today, and the day and the week never disagree wherever the device is. The clock is the own
  coach's (`store.coach?.zone`); until the store holds one, the one the bookings carry
  (`bookings.first?.zone`); with neither, the device's. It is computed on every read, so it follows the store.
  `isOnAnotherClock(at:)` is whether the device's zone and the pane's differ in their offset from GMT at the
  moment named: it compares clocks, not zone names (a device in Warsaw under a coach in Berlin is false), and
  the pane then says whose clock its times are on ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Agenda.swift:CoachingDashboardViewModel.isOnAnotherClock`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`
  (2026-12-07; the rule since 2026-12-11): never polled. Every read begins with the private `enter()`: a
  guest's list is cleared without a request, and a list held for another caller, or for nobody, is dropped
  (`bookings`, the freshness, `holder` and the untold failure; since 2026-12-12 (Phase 3) the stored list is
  `list`, emptied with `listVersion` set to 0) before the caller becomes its `holder`. The list
  is then read by the lists' shared rule, `freshness.decision(now:version:userID:)`
  (`lily/Core/Changes/ContentFreshness.swift`): `.stale(reason)` reads (never loaded, changed elsewhere, caller
  changed, older than `AppConfig.Lists.staleAfter`, a retry after a failure once its cooldown passed); `.fresh`
  reads nothing; `.waitAfterFailure` reads nothing either, while a read failed within
  `AppConfig.Lists.retryAfterFailure` and nothing changed since, so a pane shown again while the backend is
  down neither asks again nor repeats the popup. Until 2026-12-11 the one test was the coach-changes version
  the list was read at (`loadedFor`, removed 2026-12-11): the list knew no age and no cooldown.
  `loadIfStale()` is that read for the pane on screen, whose failure reaches the popup at once, and it then
  tells a failure that a read made for the title left untold (`preload`, below). `reload()` (pull to refresh
  and Try again) asks nothing of the freshness: it always reads, unless a read is out, which it joins, and
  tells the same. The pane keys its task on the counter's version and, since 2026-12-11, on the app being
  active ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.reload`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.readIfStale`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.preload]`
  (2026-12-11): the same stale-or-not read ahead of the pane, for the count in its title; the root runs it for
  a coach while another pane shows ([`../Views/EGM.md`](../Views/EGM.md)). It is quiet: a failure is logged at
  error and kept (`untoldFailure`), and nobody is told while the pane is not looked at. The pane's next
  `loadIfStale()` or `reload()` reports it, once (`tellUntoldFailure`), also when it comes within the cooldown
  and reads nothing itself, and also when the pane joined the title's read while it was out; a read that
  answers first clears it, so a quiet failure the next read made good is never told
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.tellUntoldFailure`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.read]`
  (private; 2026-12-11): one read at a time, through `SingleFlight.run(key: userID)`
  (`lily/Core/Concurrency/SingleFlight.swift`): a call made while a read is out for the caller joins it, so a
  pane shown mid-read sends no second request, and the run is a task of its own, which a caller cancelled
  meanwhile does not take down. A run is one `readOnce` and, when anything of coaches changed while that
  request was out, exactly one more in the same run: what changed may be missing from the first answer, which
  is kept all the same.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.readOnce]`
  (private; 2026-12-11, the private `load(reporting:)` of 2026-12-07 until then): one request. The version is
  taken before `repository.bookings(as: .coach)`. An answer for a caller who changed in flight is dropped
  (`IdentityProvider.isStillCaller`); a kept one replaces `bookings` (since 2026-12-12 (Phase 3) the stored
  `list`, with `listVersion` set to the version taken, so an answer a write gave after that count still
  stands in for the list's copy and one given at or before it does not), records a success on the freshness
  for the version taken and clears the untold failure, and it earns the run's second request when the counter
  no longer stands at that version. `.coachNotFound` (the snapshot said coach and the backend says otherwise) is
  no failure: for a caller who is still the one, the bookings are emptied and kept as an answer for that
  version, and `store.reload()` settles whether the caller is a coach, the pane going with it. A cancellation
  is silent and records nothing. Any other failure, for a caller who is still the one, is recorded on the
  freshness (`loadFailed` and the cooldown), keeps the bookings, is logged at error and goes to whoever asked
  (the private `Asker`): the pane's read reports it, the title's keeps it untold, and the quiet read after a
  write without an answer tells nobody, since the writer reported that itself
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.tell`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve]`
  (2026-12-07; in the `+Answers` file since 2026-12-11, each judged by the clock at the tap, whatever the card
  still shows): `decline(_:)` runs only while `canAnswer(_:)`, `cancel(_:)` only while
  `canCancel(_:)`, so a second tap while a write is out is dropped and nothing whose start passed is sent.
  (Since 2026-12-18, the fixes before the merge, each is the coach's word on the booking its question named and goes
  through `give(_:while:_:)`; the item of that date at the end of this section.)
  So
  did `approve(_:)` until 2026-12-11 (Phase 2); since then it is `approve(_:message:)` without a message, its
  answer dropped, and is judged as that is (the entry after next): by no write being out for the booking and
  by the list's own copy of the request at `now()`.
  `askToDecline(_:)` and `askToCancel(_:)` send nothing: under the same guards they set `declining` and
  `cancelling`, which whoever presents them clears (the alerts' bindings), never this type. Until 2026-12-11
  (Phase 2) an approval asked nothing first; since then a card's Approve is `askToApprove(_:)` (the next
  entry)
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToDecline`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToCancel`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToApprove]`
  (2026-12-11, Phase 2): Approve on a card. Nothing unless `canAnswer(_:)`: the request can still be answered
  at `now()` and no write is out for it. Where the person who booked can be written to (`offersChat(for:)`,
  the messenger's rule: chat is in the build and their account is still there) it sends nothing and sets
  `inviting`, the item of the invitation's sheet, which the view presents over an `ApproveInviteViewModel`
  whose `approval` is `approve(booking, message:)` ([`../Views/EGM.md`](../Views/EGM.md)). Where they cannot
  be written to there is no sheet: the request is approved at once, without a message, as Approve did before
  there was one.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve(_:message:)]`
  (2026-12-11, Phase 2): the approval the invitation's sheet sends, with the coach's message or with `nil`;
  it answers whether the approval landed. `false`, with nothing sent, while a write is out for the booking
  (`busy`). The request is then judged as the list holds it now, not as the sheet was raised with it (the
  private `isStillToAnswer`: the held booking of that id and its `canAnswer(now:)` at `now()`): only then
  does `writer.approve(booking, message:)` go out, through `write(on:_:)`. So a tap that reaches a sheet on
  its way out, after the approval landed, sends nothing again, and nothing is sent for a request past its
  start or for a booking the list no longer holds. Afterwards `inviting` is cleared when it is this booking
  and the list no longer holds it as a request to answer: approved; moved meanwhile, which the writer's popup
  said and the quiet read showed; or past its start, where nothing was sent and nothing reported. A refusal
  that leaves the request waiting (the word filter refused the message, `AppError.contentRejected`, or the
  write failed) keeps `inviting`: the popup says why and the sheet stays for another wording. `inviting` is
  otherwise cleared by whoever presents it (the sheet's binding), never elsewhere in this type
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.isStillToAnswer`].
  (Superseded in part 2026-12-18, the fixes before the merge: the approval is the coach's word on the request the
  sheet was raised for, held against the pane's copy by `give(_:while:_:)`; a request that moved behind the sheet is
  not approved, which one warning line says and no popup; `isStillToAnswer` reads the pane's copy through `copy(of:)`
  and only decides whether the sheet closes; and `paneLeft()` clears `inviting` too. The items of that date at the end
  of this section.)
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.write]`
  (2026-12-07): every write goes through the booking writer with the booking's id in `busy` for its length (removed
  by `defer`). The writer's answer is the booking as the backend now holds it: it takes the place of the held
  booking of its id, and the list's freshness moves to the counter's version after the write, so the change the
  writer recorded costs no second read. Since 2026-12-07 (slice Y6a) that stamp is conditional: the counter's
  version is taken before the write, and the freshness moves only when the list was held at that version and the
  counter then stands exactly one step further, the write's own (since 2026-12-11
  `freshness.acknowledge(version:after:)`, run only when `changes.version == before + 1`; the stamp was
  `loadedFor`, removed 2026-12-11). A change that arrived while the write was out (a request just
  made) or one the list had not read before it leaves the freshness as it was, so the next `loadIfStale` still
  reads; the answer takes the card's place either way. Without an answer the writer reported why (a refusal, a
  failure) and the list is read again without reporting (a read for the `.write` asker, on the pane's one
  flight), so a booking that moved meanwhile shows as it stands and one that
  did not keeps its card for another try. The view model reports no error of a write itself. The method is
  internal since 2026-12-11, for the `+Answers` file alone. Since 2026-12-11 (Phase 2) it answers whether the
  write landed: `true` with the writer's answer, `false` after the quiet read that follows a write without
  one; the approval hands that answer to the invitation's sheet, the decline and the cancel drop it. Since
  2026-12-12 (Phase 3) the answer is put into `list`, `listVersion` staying at the read's count. The writer
  the composition root hands the pane is the `CoachSideBookingWriter` every screen writes through
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)), so the pane's own answer is kept in the ledger
  as well: it is the same booking the list now holds and changes nothing on screen, and the next list read
  after a later change is the newer word, whatever was kept.
  (Since 2026-12-18, the fixes before the merge, the answer goes into `list` through the private `place(_:readIn:)`,
  which stamps it with the stay of the app it was answered in, and the id stands in `busy` from the gate's look on.)
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.openChat(with:)]`
  (2026-12-07; through the messenger since 2026-12-11): the view model keeps no flag of its own (`isOpeningChat`,
  removed 2026-12-11): a second tap while a conversation is opening is dropped by the messenger, which also
  answers nothing where no conversation is offered ([`../Services/EGM.md`](../Services/EGM.md)). What
  `messaging.conversation(for: booking, as: .coach)` answers, the conversation with whoever booked, is handed to
  `onConversation` (2026-12-07,
  slice Y6a; until then it was kept in `openedConversation` for a push by item); after a failure, which the starter
  reported, nothing is handed on ([`../../People/Implementations/EGM.md`](../../People/Implementations/EGM.md)).
  The composition root passes `navigation.pushOnCoaches(ChatDestination(group:))`, so the chat stands on the
  Coaches stack's path, which a landing judges the stack by
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)); the view model itself holds no
  conversation. `offersChat(for:)` is `messaging.offersChat(for: booking, as: .coach)` since 2026-12-11 (until
  then the computed `offersChat`, `AppConfig.FeatureFlags.chat` alone): a build without chat offers no
  conversation from a card, nor does a booking of someone whose account is gone, and `openChat(with:)` then
  starts nothing
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.offersChat(for:)`].
  Since 2026-12-13 a card about a person with no booking on it, the request for a pack, takes the same way:
  `offersChat(with: person)` is `messaging.offersChat(with:)`, the rule a session's card has, and
  `openChat(with: person)` hands what `messaging.conversation(with:)` answers to the same `onConversation`.
  (Since 2026-12-18, the fixes before the merge, both hand the conversation on only while the pane still stands for
  the coach who asked, `places.stillStands(_:orDrop:)`; the item of that date at the end of this section.)
  Both go through the pane's one messenger, so a tap on a pack request's circle while a session's
  conversation is opening is dropped, and the other way round; the pack request's card is handed this view
  model for it beside the packs' own ([`../Views/EGM.md`](../Views/EGM.md), `CoachingPackRequestCard`)
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.offersChat(with:)`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.state]` (2026-12-07,
  slice Y4): `.grid` once the schedule of the week on screen answered, however few hours it holds; without an
  answer `.failed` when the week's read failed and `.loading` until then. It never answers `.empty`. `grid` is
  `WeekGrid(schedule:span:now:editor:)` over the kept schedule at `now()`, `nil` until the week answered. Since
  2026-12-07 (slice Y6a) its editor rows are `WeekGrid.EditorRows(whole: AppConfig.Coaches.scheduleEditorRows,
  margin: AppConfig.Coaches.scheduleEditorMargin, expanded: expandedRows)`: every row of the editor on a week that
  holds nothing, so the coach has rows to open; otherwise an hour of closed rows around the hours that hold
  something, the rest behind a gap's mark, and the ranges the coach asked to see whole
  ([`../Models/EGM.md`](../Models/EGM.md)). It is no longer built on every read: every cell asks for it, so the
  grid is kept for the week and the minute it was built in (a request whose start passed leaves the grid with the
  minute) and dropped by whatever changes what it shows: a read that landed, an edit or a reset put into the kept
  answer, `expand(_:)`. `gridBuilds` counts the builds. `loadKey` is the week's first day and `changes.version`:
  the view keys its task on it, so another week and every change to anything of coaches ask for the week on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.grid`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.expand]`
  (2026-12-07, slice Y6a): a tap on a gap's mark. The range the mark stood for is appended to `expandedRows` and
  the kept grid dropped, so the next grid draws those hours as rows, closed half hours to open. The ranges are
  never removed: they hold for every week while the page lives. Nothing is read or written.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.enqueue]`
  (private; 2026-12-07, slice Y6a): one serial queue for the page. Every read the view asks for (`load()`,
  `reload()`) and every write (a toggle, a reset) is a piece of work that runs in an unstructured task of its own
  after everything asked before it (`lastAsked`), and the caller awaits it; the read that follows a failed write
  or a reset is no piece of its own: it runs inside that write's, before anything queued behind it. So an
  answer is never applied over a write sent after it, a read's answer is the week as stored once every write
  asked before it was answered and takes the kept answer's place whole, and the view's task that asked may be
  cancelled (another week) without the order changing or the work being dropped.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent]`
  (2026-12-07, slice Y6a): whether the week on screen is, as far as the device knows, what the backend holds:
  the version of its kept answer equals `changes.version`. An answer is current when it was read at the
  counter's version or brought to it by this screen's own write alone (see `write`). It is not while a read is
  owed: a change anywhere moved the counter (a rule edited, a request made), `reload()` or a failed write
  marked the answer stale, or a day is being reset. Only a current week is a base for an edit.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.load]` (2026-12-07):
  reads nothing when the answer kept for the week is good for the current coach-changes version, so going back to a
  week the screen has seen costs no request. Otherwise it asks `repository.schedule(from:days:)` for the coach's
  dates the device's week touches (`week.query(in:)` in the store's coach's zone, the week's own zone without a
  coach) and keeps the answer under the week and the version taken before the request. Since 2026-12-07 (slice Y6a)
  the read runs in its turn on the page's queue (the private `read(_:force:)` behind `enqueue`), and the version is
  taken, and the kept answer judged, when that turn comes, not when `load()` was called: a write asked before it
  has moved the counter and stamped the answer by then. A kept answer clears the week's failure. A change to
  anything of coaches makes every kept answer stale, not gone: the week on screen is read again while its old grid
  stays up. A cancellation is silent; any other failure is reported and marks the week failed only when no answer
  is kept for it, so a failed first read offers a retry and a failed re-read keeps the grid. A grid kept over a
  failed re-read is not current, so it takes no taps until a read lands. `reload()` (pull to refresh and Try again)
  marks every kept answer stale (a version no counter holds) and reads the week on screen whatever it holds
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.reload`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canShowPreviousWeek]`
  (2026-12-07): false on the week that holds `now()`: a past date takes no hours. `canShowNextWeek` is false
  when the next week begins later than `AppConfig.Coaches.bookingHorizon` from `now()`: no date in it takes
  hours of its own. `showPreviousWeek()` and `showNextWeek()` do nothing where the matching flag is false; a
  flip changes `week` and clears `hitStretchLimit`, which spoke of a tap on the week that was on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.show`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canToggle(day:row:)]`
  (2026-12-07): true only for an `.open` or a `.closed` cell of the grid on screen whose instant
  (`WeekGrid.instant(day:row:)`) is later than `now()` and falls, in the schedule's zone, on a date no later
  than the date `AppConfig.Coaches.bookingHorizon` from `now()` falls on. A requested or a booked half hour is
  no toggle, nothing of the past is, and neither is a cell of a week without an answer or a time its day does
  not have. Since 2026-12-12 (Phase 3) neither is a half hour a proposed new time holds (`.proposed`, a cell
  of the coach's own grid, [`../Models/EGM.md`](../Models/EGM.md)), though it stands inside the open hours:
  nobody else can ask for it until the proposal is answered. Since 2026-12-07 (slice Y6a) no cell is a toggle
  while the week is not current (`isCurrent`), so
  the view, which makes a half hour a button only where this answers true, offers no toggle while a read is
  owed ([`../Views/EGM.md`](../Views/EGM.md)). The cell's own rule is the internal
  `canToggle(day:row:on:of:)` of the `+Cells` file, which the public one hands the grid on screen
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.canToggle`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.tap(day:row:)]`
  (2026-12-07): does nothing without an answer for the week. A `.requested` cell hands its booking to
  `onOpenRequest` and writes nothing, current week or not; a `.booked` one does nothing. Since 2026-12-12
  (Phase 3) the cell says itself whether a tap leads on (`WeekGrid.Cell.waitingBooking`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Cell.waitingBooking`): a `.requested` cell hands on
  its request and a `.proposed` one the booking the new time is proposed for, whichever side proposed it,
  both to `onOpenRequest`, which the composition root makes a landing on the Coaching pane
  (`navigation.showCoaches(.coaching)`), where the booking stands
  [`lily/App/AppDependencies+CoachingPane.swift:AppDependencies.makeCoachingScheduleViewModel`]. A session's
  own half hours stay `.booked` whatever is proposed for it, so a tap on them still does nothing. Since
  2026-12-07 (slice
  Y6a) a toggle is taken only while the week is current (`isCurrent`): a tap while a rule edit has not been
  read, while the week is being read, or while a day is being reset waits for nothing and writes nothing,
  because it would be computed from hours that are no longer the date's. A cell that `canToggle` is toggled on
  its date in the coach's zone (`CoachSchedule.toggling(_:)`, the date's hours with the half hour opened or
  closed). A result of more stretches than `AppConfig.Coaches.maxOverrideIntervals` (6) sets `hitStretchLimit`
  and writes nothing; any other clears the flag, puts the date's new hours into the kept answer as an
  overridden day, so the grid shows them at once, and writes them through `store.setHours(_:on:)`. The edit is
  computed from the kept answer, so a second tap on a day starts from the first one's hours; a tap while an
  earlier toggle is still out is taken (the week is current until that write is answered) and waits its turn
  behind it. The toggle rule reads the grid the tap already holds (`canToggle(day:row:on:of:)`).
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.write]` (2026-12-07;
  rewritten 2026-12-07, slice Y6a): writes go out one after another in the order of the taps, on the queue the
  reads share (`enqueue`; it was a chain of writes alone, `lastWrite`), so two quick taps on one day never undo
  each other. A write that landed leaves the kept answer as shown; it is stamped good for the version the write
  moved the counter to only when the answer was good for the version before the write and the counter then stands
  exactly one step further, the write's own, so no read follows. A change that arrived while the write was out (a
  request just made) leaves the answer owed a read, which the next `load()` makes. A write that failed, which the
  store reported, bumps `writeEpoch`, marks the week's answer stale and reads the week again in the same turn, so
  the grid shows what is stored. A write remembers the epoch it was asked in and is not sent when its turn comes in
  another: the writes queued behind one that failed are called off, because they were computed over hours that
  never landed; the coach sees the stored grid and taps again. It answers whether the write landed. The view model
  reports no error of a write itself.
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isChanged(day:)]`
  (2026-12-07): whether any of the coach's dates the column's day touches has hours of its own: the schedule's
  days that are `overridden`, are today or later in the coach's zone and overlap the device's day of that
  column (one date where the two share a clock, two where they do not). A column outside the week and a week
  without an answer are false. `resetDay(_:)` does nothing for a column that is not changed; otherwise it
  clears `hitStretchLimit`, returns each of those dates to the general hours through `store.resetHours(on:)`,
  one after another in one piece of work that waits its turn on the queue, and then reads the week again,
  forced, in the same turn: what the general hours of those dates are is the backend's to say. Since 2026-12-07
  (slice Y6a) the reset shows at once (it put nothing into the kept answer before): each date is put into the
  kept answer as not overridden with the general hours the store's coach holds for its weekday
  (`[WeeklyHours].hours(onWeekday:)`, merged; nothing is shown without a stored coach), and the week's answer
  is marked stale before the first reset goes out, so the week is no base for an edit, and takes no toggle,
  until that read is in. Every date is attempted even when an earlier one failed; a reset that did not land
  was reported by the store and bumps `writeEpoch`, calling off the toggles queued behind it, and the read
  brings back what is stored, so the day stays changed. The week is read once either way. A reset is not held
  back by a week that is not current, nor called off by an earlier write that failed
  [`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.resetDay`,
  `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.changedDates`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.phase]` (2026-12-11): a
  session's page never opens on nothing when anything is known of the booking: `booking` starts as `starting`,
  which the composition root makes the opener's copy (`destination.preview`), else the caller's bookings' copy
  (`myBookings.booking(id:)`), so only a coach's session opened by its id alone waits for its read
  [`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`]. `phase` is how far the
  page has come, as its view's fades are keyed: `.gone` once the backend no longer has the booking for the
  caller; else `.arrived` with a booking, whatever a later read does (a booking read again in place is no new
  arrival); without one `.failed` when the last read failed and `.waiting` until then. `role` is the side the
  caller is on: what the booking says once it is known (`booking.role(of: identity.currentUserID)`), else what
  the opener said (`destination.role`, the side a notice was written for)
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.role`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.actions(at:)]` (2026-12-11):
  what the page offers is judged at the moment its view hands in, the minute it is drawn at, so the controls
  leave when the start passes, with nothing read for it; a tap is judged by the page's own clock, whatever the
  screen drew a moment ago (the properties `actions`, `steps`, `offersAnswer` and `cancel` are the same four at
  `now()`). The rules are the models' ([`../Models/EGM.md`](../Models/EGM.md)): `actions(at:)` is
  `booking.sessionActions(now:offersChat:)` with `messaging.offersChat(for: booking, as: role)`, the
  conversation among them only where one can be offered, and empty without a booking (since 2026-12-12
  (Phase 3) `booking.sessionActions(as: role, now:offersChat:)`: `.newTime` stands last among them, and only
  for a side that may propose one at that moment, `Booking.canPropose(as:now:)`); `steps(at:)` is
  `SessionTimeline.steps(for:role:now:)`, "Where it stands"; `offersAnswer(at:)` is `booking.isAnswerable(by:
  role, now:)`, the coach's two answers while the request can still be answered; `cancel(at:)` is
  `booking.sessionCancel(for: role, now:)`, what the page's foot calls off, if anything. `calendarDraft` is
  `booking.calendarDraft(for: role)`, what the system's calendar editor is filled in with; `nil` without a
  booking [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.steps(at:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.offersAnswer(at:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.cancel(at:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.calendarDraft`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale]` (2026-12-11):
  the view's task, keyed on the coach-changes counter ([`../Views/EGM.md`](../Views/EGM.md)): the first
  appearance and every change to anything of coaches read the booking, never on a timer and never twice for
  one version of those changes. It reads nothing while the booking is gone (`isGone`), when the booking on screen
  is good for the counter's version (`readAt`) and while a read sent at that version is still out
  (`readingAt`), so an appearance beside a read starts no second one. `retry()` ("Try again") starts nothing
  beside a read that is out (`readsOut`); otherwise it clears the failure, so `phase` goes from `.failed` back
  to `.waiting`, and reads [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.retry`].
  (Superseded 2026-12-18, the fixes before the merge: an occasion is one version of those changes in one stay of the
  app, so the task also reads once after each return from the background; `readingAt` is gone, a call made while a
  read for its occasion is out joins that one, and `readsOut` holds the reads that are out by their occasion. The item
  of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.read]` (private;
  2026-12-11): `repository.booking(id:)`, `GET /api/bookings/{id}`. A guest reads nothing. The caller, the
  counter's version and the count of the writes that landed are taken before the request. An answer for a
  caller who changed in flight is dropped (`IdentityProvider.isStillCaller`), and so is one sent before a
  write landed, which answers an older booking than the write's (logged at debug; since 2026-12-12 (Phase 3)
  a booking handed back by a page pushed over this one counts as a write that landed, `take`); a kept one
  goes through `show`. `AppError.bookingNotFound` marks the booking gone (`markGone`). A cancellation is
  silent. Any other
  failure is logged at error and reported, and what is on screen stays: only a page with nothing to draw is
  marked failed and offers the retry. The quiet read (`quietly: true`, the one that follows a refused write)
  reports nothing and records no change: the writer reported the refusal and told the lists of the booking it
  read back.
  (Since 2026-12-18, the fixes before the merge: the request runs in a task of the page's own, the private
  `readOnce(for:quietly:)`, one per occasion; an answer is also dropped when it was asked in a stay before the one the
  booking on screen was asked in, and the debug line reads "was read before what is on screen". The item of that date
  at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.show]` (private;
  2026-12-11): the booking a read answered takes the page, clears the failure and is good for the version the
  read was sent at (`readAt`). The page's first read is judged against the copy the page opened on: a booking
  that moved since is news to the lists behind the page, which a change tells them (`changes.recordChange()`,
  one `.cache` debug line), and `readAt` then moves to the version that change made, when the counter stands
  exactly one step past the read's, so the page's own task, started again by that change, reads nothing; a
  change that arrived while the read was out is still owed a read. Nothing is recorded for a first read that
  finds the same booking, for a page that opened with no copy, for the quiet read, or for any later read: that
  one follows a change somebody recorded, which told the lists already, so no read leads to another. Since
  2026-12-12 (Phase 3) every booking that takes the page, a read's, a write's answer or one handed back, goes
  on screen through the private `put(_:)`, which lets go of what the page said of the booking it replaces:
  `tookNewTimeFirst` is cleared whenever the new booking differs from the one on screen, and kept for the
  same booking read again
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.put`].
  (Superseded in part 2026-12-18, the fixes before the merge: a read after the app's return is judged against the copy
  from before it, as the first read is against the opener's, so it may record the change too; and `put(_:askedIn:)`
  also notes the stay the booking was asked in. The item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.markGone]` (private;
  2026-12-11): the backend has no such booking for the caller (`AppError.bookingNotFound`; a booking of other
  people reads the same). Once per instance: `isGone` is set, which is `phase == .gone` and stops `loadIfStale()` for
  good, one warning line is written (a state the page expects, nothing at error, no popup) and one change is
  recorded, so the lists that still show the booking read again. A booking found gone twice is told once.
  Since 2026-12-12 (Phase 3) it is also what `take(nil)` runs: a booking the page of free starts found gone.
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take]` (2026-12-12,
  Phase 3): the hand-over from a page pushed over this one, the page of free starts for a new time. The
  booking as that page's write left it takes this page the way the answer of the page's own write does: at
  once, through `put(_:)`, with `writesLanded` counted up, so a read of this page sent before it answers an
  older booking and is dropped; one debug line, "handed back to its page as a write elsewhere left it". So
  the proposal's card stands, and "New time" is no longer offered, before any read of the page's own.
  `readAt` is not moved: the write that was handed back recorded its change, so the page's own task reads
  the booking once more as the confirmation, and whether that read answers or fails (reported, as any read
  of the page that is not the quiet one), what was handed over stands meanwhile. The booking handed back
  need not carry the caller's proposal: after a refusal that ended the picking it is the booking as it
  stands, the other side's proposal on it, or called off, and the page offers what that booking offers.
  `nil` is a booking the backend no longer has for the caller: `markGone()`, once, with no popup here (the
  page of starts reported the refusal). The page holds no reference to the pushed page; the pushed page
  reaches this one through the `SessionHandOver` its destination carries, which holds this model weakly, so a
  page that is gone by then takes nothing
  [`lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver.hand`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToCancel]`
  (2026-12-11; `askToDecline()`, `askToCancel()` and `confirm(_:)` in the `+Confirmations` file since
  2026-12-12, Phase 3, unchanged in what they do for a request and a cancel):
  the page's writes, each judged by the page's own clock at the tap. `approve()` runs only while `offersAnswer`;
  until 2026-12-11 (Phase 2) it asked nothing first and was what the page's Approve called; since then it is
  `approve(message: nil)` with its answer dropped, and the page's Approve is `askToApprove()` (the next two
  entries). `askToDecline()` sends nothing: while `offersAnswer` and no write is out it sets
  `confirmation = .declineRequest`, since a decline cannot be taken back. `askToCancel()` does nothing while a
  write is out; otherwise by `cancel`: `.request`, a request the coach has not answered, is withdrawn at the
  tap (until 2026-12-13; since then it sets `confirmation = .cancelRequest` and sends nothing, as a session's
  does: `confirmation = cancel.confirmation`, since the other side is told of either, and the method is
  synchronous); `.session`, a confirmed one, sets `confirmation = .cancelSession` and sends nothing; `nil` does nothing.
  `confirm(_:)` is the caller's word on a write that asked first: `.cancelSession` (and since 2026-12-13
  `.cancelRequest`) cancels while `cancel` is
  still non-nil, `.declineRequest` declines while `offersAnswer` still holds, so a question left open past the
  start sends nothing (superseded 2026-12-15 for the two cancels: they are judged by the booking their
  question named, `cancelAsAsked()`, and a cancel left open past the start is sent, the backend's refusal
  saying what happened; a decline is still judged by the clock. The item of that date at the end of this
  section). `confirmation` is cleared by whoever presents it (the alert's binding), never here
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToDecline`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm`].
  Since 2026-12-12 (Phase 3) `confirm(_:)` is also the caller's word on the two questions about a proposed
  time: `.declineProposal` sends `writer.declineProposal(_:)` through `write` only while `answersProposal`
  still holds at `now()`, and `.withdrawProposal` runs `withdrawProposal()`, which is guarded the same way by
  `withdrawsProposal`; so neither sends anything for a question left open past the session's start or the
  proposed one, nor for a side whose part it is not.
  (Since 2026-12-18, the fixes before the merge, each of the five questions keeps the booking it was raised over,
  `asked`, and its yes is sent through `write(for:about:_:)`, which holds the page's copy against it; the items of
  that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToApprove]` (2026-12-11,
  Phase 2): Approve on the page. It does nothing without a booking, while the page does not offer the answer
  (`offersAnswer`: the caller is the coach and the request can still be answered at `now()`) and while a
  write is out. Where the person who booked can be written to (`messaging.offersChat(for: booking, as:
  role)`) it sends nothing and sets `inviting` to the booking on screen, the item of the invitation's sheet,
  which the view presents over an `ApproveInviteViewModel` whose `approval` is `approve(message:)`
  ([`../Views/EGM.md`](../Views/EGM.md)).
  Where they cannot be written to there is no sheet: the request is approved at once, without a message, as
  Approve did before there was one.
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve(message:)]`
  (2026-12-11, Phase 2): the approval the invitation's sheet sends, with the coach's message or with `nil`; it
  answers whether the approval landed. `false`, with nothing sent, while a write is out. It is sent only while
  `offersAnswer` holds at `now()`: `writer.approve(_:message:)` through the page's `write`, which hands the
  writer the booking on screen, not the sheet's copy; so the person who booked sends none, and nothing is sent
  past the start. Afterwards `inviting` is cleared when the booking is gone for the caller (`isGone`) or the
  page no longer offers the answer: approved; moved meanwhile, which the writer's popup said and the quiet
  read showed; gone, which that read found; or past its start, where nothing was sent and nothing reported. A
  refusal that leaves the request waiting (the word filter refused the message, `AppError.contentRejected`,
  or the write failed) keeps `inviting`: the popup says why and the sheet stays for another wording.
  `inviting` is otherwise cleared by whoever presents it (the sheet's binding), never elsewhere in this type.
  (Superseded in part 2026-12-18, the fixes before the merge: the approval is the coach's word on the request the
  sheet was raised for, `inviting`, sent through `write(for:about:_:)`, which hands the writer the page's copy only
  while it still stands as that request did; one that moved behind the sheet is not approved, which one warning line
  says and no popup. The method stands in the `+Confirmations` file. The items of that date at the end of this
  section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write]` (2026-12-11;
  private until 2026-12-12, Phase 3): every write goes through the booking writer (`writer.cancel`, `approve`,
  `decline`), needs a
  booking and runs one at a time: `isWriting` is set for its length (reset with `defer`), the buttons stay as
  they are and a second tap is dropped. The writer's answer is the booking as the backend now holds it and
  takes the page; `writesLanded` counts it, so a read sent before it cannot undo it; and `readAt` moves to the
  counter's version only when the booking was good for the version before the write and the counter then
  stands exactly one step further, the write's own, so no second read follows and a change that arrived while
  the write was out is still owed one. Without an answer the writer reported why, and the booking is read
  again quietly so the page shows it as it stands. The view model reports no error of a write itself. Since
  2026-12-11 (Phase 2) it answers whether the write landed: `true` with the writer's answer, `false` after
  the quiet read that follows a write without one, and `false` at once without a booking or beside a write
  that is out; the approval hands that answer to the invitation's sheet, the cancel and the decline drop it.
  Since 2026-12-12 (Phase 3) the method is internal, for the two extension files alone, and three more writes
  go through it: `writer.acceptProposal`, `declineProposal` and `withdrawProposal`. Each is handed the
  booking on screen, so the accept and the decline name the proposal the page's copy carries (the writer
  sends its id as `proposalId`, [`../Implementations/EGM.md`](../Implementations/EGM.md)): a page that is
  stale cannot take or turn down a time its reader did not see. The backend then refuses with
  `PROPOSAL_NOT_FOUND` (`AppError.proposalNotFound`), which the writer reports on the shared popup, once, and
  the quiet read that follows shows the booking as it stands: without the card where the proposal was taken
  back, with the newer card where another one stands in its place. The answer takes the page through
  `put(_:)`; the withdrawal uses the answer `write` gives to tell an accept that came first (`withdrawProposal`).
  (Superseded 2026-12-18, the fixes before the merge: the method is `write(for:about:_:)`. It answers a `WriteOutcome`
  and is the caller's word on the booking as they saw it, sent only on a copy no older than the app's last return and
  only while that still stands as asked. The items of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.proposedTime(at:)]`
  (2026-12-12, Phase 3): the proposal that stands, as the caller's side reads it:
  `booking.proposedTime(for: role, now: moment)`, `nil` without a booking and while none stands. The rules
  are the models' ([`../Models/EGM.md`](../Models/EGM.md)): a proposal stands until its own start or the
  session's passes and while the booking is a request or a confirmed session; its `part` is `.answers` for
  the side that did not propose, `.waits` for the side that did, `.reads` where a side this build cannot
  name is in it, which is told and offered nothing. Like the page's other offers it is judged at the minute
  the view names, so the card leaves when the proposal lapses, with nothing read; the property `proposedTime`
  is the same at `now()`. `answersProposal` is `booking.mustAnswerProposal(as: role, now: now())` and
  `withdrawsProposal` `booking.canWithdrawProposal(as: role, now: now())`, both `false` without a booking:
  what a tap is judged by. `hasAnswerToGive(at:)` is `offersAnswer(at:)` or a proposal whose part is
  `.answers` at that moment: an answer of the caller's then stands over the grid, and the view draws Message
  as a quiet button under it ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.answersProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawsProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.hasAnswerToGive`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.pickNewTime]`
  (2026-12-12, Phase 3): "New time". `newTimeDestination` is `nil` without a booking and for a side that may
  not propose at `now()` (`Booking.canPropose(as:now:)`: either side of a confirmed session and the coach of
  a request, before the start, and nobody beside a proposal that stands); otherwise a
  `NewTimeDestination(booking:role:handOver:)` of the booking on screen, the caller's side and a
  `SessionHandOver` made for it, whose closure calls `take(_:)` on this model, held weakly, so a destination
  on the path does not keep the page alive. The way back is no part of the destination's value: two
  destinations of one booking and side are equal ([`../Models/EGM.md`](../Models/EGM.md)). `pickNewTime()`
  does nothing while a write is out (`isWriting`) or without a destination; otherwise it writes one info
  line and hands the destination to `onNewTime`, which the composition root pushes on the Coaches path. It
  writes and reads nothing
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.newTimeDestination`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.acceptProposal]`
  (2026-12-12, Phase 3): Accept asks nothing first. It runs only while `answersProposal` holds at `now()`,
  so the side that proposed accepts nothing and nothing is sent once the proposal lapsed; then
  `writer.acceptProposal(_:)` through `write`, one write at a time, a second tap being dropped.
  (Since 2026-12-18, the fixes before the merge, as the caller's word on the proposal the card showed,
  `write(for:about:_:)` about `.proposal`: one taken back and replaced behind the tap is not accepted, with one
  warning line.)
  The answer
  is the session at its new time and takes the page; for a request the coach proposed another time for, the
  accept of the person who booked is its approval, and the page reads confirmed at the new time. What the
  page draws of the session follows that booking with no second read: its time, the calendar's draft, the
  reminder's step, and "New time" offered again.
  `askToDeclineProposal()` sends nothing: while `answersProposal` holds and no write is out it sets
  `confirmation = .declineProposal`, since a decline cannot be taken back. `askToWithdrawProposal()` the
  same over `withdrawsProposal`, with `.withdrawProposal`: the other side may be about to answer, so a
  withdrawal asks first. Neither question is raised while a write is out
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.askToDeclineProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.askToWithdrawProposal`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.withdrawProposal]`
  (2026-12-12, Phase 3): the caller's word on the withdrawal. It runs only while `withdrawsProposal` holds at
  `now()` and remembers the booking it asked about; then `writer.withdrawProposal(_:)` through `write`.
  (Since 2026-12-18, the fixes before the merge, the booking asked about is the one the question was raised over,
  handed in as `asked`, and a proposal that is another by then is not taken back.)
  The
  other side's accept may have come first: the backend then answers the session where it moved, the writer
  counts that as landed (no proposal is left to take back) and reports nothing. Only when the write landed
  and the booking now on screen starts at another time than the one asked about is `tookNewTimeFirst` set,
  with one info line, "moved before its new time was taken back". `saysNewTimeWasTaken(at:)` is that flag
  while no proposal stands for the booking at the moment named: the page then says in one line why the
  session is not where the question said it would stay ([`../Views/EGM.md`](../Views/EGM.md)). The flag goes
  with the next booking that differs from the one on screen (`put(_:)`) and does not come back, also when a
  later read answers the moved session again; a withdrawal that kept the session's time never sets it
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.saysNewTimeWasTaken`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.message]` (2026-12-11):
  needs a booking. What `messaging.conversation(for: booking, as: role)` answers, the conversation with the
  other side (the coach for the person who booked, that person for the coach), is handed to `onConversation`
  (2026-12-11, Phase 2) and not kept. Where none is offered, while another is opening and after a failure,
  which the starter reported, the messenger answers `nil` and nothing is handed on
  ([`../Services/EGM.md`](../Services/EGM.md)). Until then the model kept the conversation in
  `openedConversation` and the view pushed its chat by item. The composition root passes
  `navigation.pushOnCoaches(ChatDestination(group:))`
  [`lily/App/AppDependencies+Sessions.swift:AppDependencies.makeSessionPageViewModel`], so the chat is a page
  on the Coaches path over the session's page, and Back returns to the page. The path therefore says what
  covers the page: a landing on this session while its chat stands over it (the session's card tapped in the
  conversation the page opened) finds a path that moved on and lands anew, the page alone over its pane and
  the chat gone; a landing on the page while it stands alone shows it and pushes nothing
  [`lily/Core/Navigation/AppNavigation+Coaches.swift:AppNavigation.showCoaches(_:pushing:)`]
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). The view model holds no
  conversation, knows no navigation and is asked nothing by a landing.
  (Since 2026-12-18, the fixes before the merge, the conversation is handed on only while the page still stands for
  the caller who asked, `places.stillStands(_:orDrop:)`, and `message()` stands in the `+Offers` file; the item of
  that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.booking(at:)]`
  (2026-12-11): the session Home's card shows at the moment Home names; `nil` hides the card. `nil` in a build
  without the Coaches tab (`navigation.shows(.coaches)`) and for a guest; otherwise
  `SessionsAgenda(bookings: store.bookings, now: moment).next`, built on every call: the earliest confirmed
  session that has not ended, one under way included ([`../Models/EGM.md`](../Models/EGM.md)). The bookings
  store is the truth and loads on its own rules ([`../State/EGM.md`](../State/EGM.md)); this type holds no
  booking and reads nothing itself, so a session gives way from the instant of its end with nothing read for
  it. `offersMessage(for:)` is `messaging.offersChat(for: booking, as: .booker)`: no conversation in a build
  without chat, nor with a coach whose account is gone
  [`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.offersMessage`].
- `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open]`
  (2026-12-11): nothing in a build without the Coaches tab. Otherwise `navigation.showCoaches(.mySessions,
  pushing: SessionDestination(booking: booking, role: .booker))`: the caller lands on My sessions with the
  session's page alone over it, opened on the card's copy of the booking, so Back leads to their other
  sessions ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)); one info line.
- `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message]`
  (2026-12-11): the caller is taken before the start (a guest starts nothing), then
  `messaging.conversation(for: booking, as: .booker)`, `nil` where none is offered, while another is opening
  and after a failure, which the starter reported. A conversation that answers opens as a page on Home's own
  stack (`navigation.openInHome(ChatDestination(group:))`) only when two things still hold. The caller is the
  one who asked (`IdentityProvider.isStillCaller`): otherwise it would wait on Home for whoever comes next.
  And the caller still looks at what the card stands on (the private `showsHomeRoot`: Home is the selected
  tab, its path is empty and the profile sheet is not up): otherwise opening it would pull them back to Home
  and lower the sheet they opened; it is dropped with one debug line and stands in Chats, since the starter
  put it into Mine. The view model keeps no flag and reports no error itself.
  (Superseded 2026-12-18, the fixes before the merge: both checks are the shell's place keeper's, `places.stand()`
  before the start and `stillStands(_:orDrop:)` after it; `showsHomeRoot` is gone, and the line that says a
  conversation was not opened is the keeper's. The item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.offersHello]` (2026-12-11,
  Phase 2): whether the coach can be written to: `messaging?.offersChat(for: booking, as: .booker) ?? false`,
  so `false` for a model made without a `messaging`, in a build without chat and for a coach whose account is
  gone ([`../Services/EGM.md`](../Services/EGM.md)). Where it is `false` nothing of "Say hello" is offered,
  and `send(_:)` and `sendText()` send nothing, change nothing and log nothing. `coachCalledName` is
  `booking.shownCoachName.calledName`: the first word of the coach's name, the whole name where that word
  ends in a period ([`../Models/EGM.md`](../Models/EGM.md)). `moment` is when the request went through, as
  whoever made the model named it (`CoachScheduleViewModel.submitRequest()` passes its `now()`); the model
  holds the booking it was made with and reads no other
  [`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.coachCalledName`].
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.send]` (2026-12-11, Phase 2): a
  ready line and the field's text each go out as one ordinary chat message, through the one private
  `deliver(_:named:)`. A ready line goes once: `send(_:)` does nothing for a line that went (`isSent`);
  otherwise its words (`HelloLine.text`, in the app's language) are sent, and only an outcome of `.sent` puts
  the line into `sentLines`, where it stands as sent; after any other outcome it stays to be tapped again.
  `sendText()` does nothing unless `hasTextToSend`, the field's text judged as a chat judges what is typed in
  it (a `MessageDraft`: not blank, and not over `AppConfig.Chat.messageMaxLength`; `isTextTooLong` is that
  draft's `.tooLong`). The words are taken before the send, and after `.sent` the field clears only if it
  still holds them: words typed while their message was on its way are not the words that went, and stay.
  After any other outcome the field keeps its text
  [`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.sendText`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.hasTextToSend`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.isTextTooLong`].
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.deliver]` (private; 2026-12-11,
  Phase 2): one message at a time, and none during a pause. In this order: nothing without a `messaging` or
  where `offersHello` is `false`; dropped, with one debug line, while a message is on its way (`isSending`);
  dropped, with one debug line, while the pause runs (`isCoolingDown`); otherwise `isSending` is set for the
  length of `messaging.send(words, about: booking, as: .booker)` (reset with `defer`). What the
  `MessageSendOutcome` (`lily/Features/Chat/Models/MessageSendOutcome.swift`) then does: `.sent` writes one
  info line and answers `true`, so the line stands as sent or the field clears.
  `.failed(.rateLimited(retryAfter:))`, a message the backend refused as one too many (a 429), starts the
  pause (`pause(after:)`, below) and then counts as a message that did not go; whoever sends reported it.
  `.failed` with any other error pauses nothing: whoever sends reported it, and the next tap is a try.
  `.dropped` (the conversation did not open, which its starter reported, or the messenger was busy) pauses
  nothing either. After each of those three one warning line is written and
  `false` is answered: the line is not marked, the field keeps its words, and everything stays to be sent
  again; after a send that failed the messenger keeps the message's id for the next try with the same words
  ([`../Services/EGM.md`](../Services/EGM.md)). The model has no `ErrorCenter` and reports no error itself.
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.canSendNow]` (2026-12-11,
  Phase 2): `!isSending && !isCoolingDown`: whether a tap sends. The page draws the ready lines and the send
  control off while it is `false`, so a tap that would be dropped is not offered
  ([`../Views/EGM.md`](../Views/EGM.md)); `hasTextToSend` does not follow it, it says only whether the field
  holds words a message could carry. `isSending` is also what the schedule page refuses Done by and the view
  locks the swipe by (`CoachScheduleViewModel.isSayingHello`, above)
  (superseded 2026-12-16, the improvements round: through `SessionRequestStanding.holdsSheet(saying:)`, read as
  `RequestSheetHost.isHeld`, [`../State/EGM.md`](../State/EGM.md)):
  the sheet stays until the message is
  answered. The pause is the rule a chat keeps after a message refused as one too many
  (`pause(after:)`): `cooldownUntil` becomes `now()` plus the seconds the backend named, or
  `AppConfig.Chat.rateLimitCooldownFallback` where it named none, and one warning line is written; no other
  failure sets it. It pauses the ready lines and the field's text alike. `isCoolingDown` is `cooldownUntil >
  now()`, read off the clock at every access, so the pause ends by the clock alone: `cooldownUntil` is never
  cleared, and one that has passed asks nothing. `cooldownSeconds` is the whole seconds left, rounded up,
  `nil` when no pause runs. The model has no timer: the page reads it again as its caption counts down
  [`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.pause`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.isCoolingDown`,
  `lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.cooldownSeconds`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.init]` (2026-12-11,
  Phase 2): what the sheet opens on. Its clock is the device's calendar with the zone set to the coach's own
  (`store.coach?.zone`), as the Coaching pane reads it; until the store holds the own coach, the zone the
  request was made in (`booking.zone`). `format` is `SessionTimeFormat(locale:calendar:)` over that calendar,
  and `invitation` is `ApproveInvitation(booking:usualText:format:)` with `store.coach?.invitationText`: the
  field opens on one generated line (the person's first name, the day, the time and the place), then the
  coach's usual text on a line of its own where one is stored, and on the generated line alone where none is
  ([`../Models/EGM.md`](../Models/EGM.md)). The store is read here and not again: a sheet raised for another
  request while the save of a usual text from the sheet before it is still out opens on the text the store
  held then; not pinned by a test. `savesUsualText` starts `false`: the switch is off until the coach turns
  it on [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.format`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.invitation]`
  (2026-12-11, Phase 2): the switch under the field has two meanings, told apart by
  `invitation.removesUsual`. "Save as my usual text" keeps what the coach wrote beyond the line for this
  person (`invitation.usualPart`); where a usual text is stored and the coach left nothing of it, the same
  switch reads "Remove my usual text" and removes the stored one. The view draws it only while
  `invitation.offersSavingUsual` holds: the usual part is not what is stored and, kept, would let the next
  invitation still open within the limit ([`../Models/EGM.md`](../Models/EGM.md),
  [`../Views/EGM.md`](../Views/EGM.md)). The switch never changes its meaning while it is on: the `didSet` of
  `invitation` turns `savesUsualText` off whenever `removesUsual` is no longer what it was, so a switch
  turned on to keep a text never comes to mean removing the stored one, nor the reverse; it stays on while
  the coach only writes on
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.savesUsualText`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.send]` (2026-12-11,
  Phase 2): "Approve and send" is the approval with `invitation.message`, the field's text trimmed. It does
  nothing while `invitation.canSend` is `false`: nothing but whitespace to send, or more than
  `AppConfig.Coaches.invitationLimit` code points, the limit of an approval's message and of the usual text
  alike. `approveWithoutMessage()`, "Approve without a message", is the approval with `nil`, whatever the
  field holds, a blank or an overlong text included
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.approveWithoutMessage`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.approve]` (private;
  2026-12-11, Phase 2): the one path of both buttons, and the order of the approval and the save. Dropped
  while `isApproving`. What is to become of the usual text is read at the tap, since the sheet is gone once
  the approval has landed: whether it changes at all (`savesUsualText && invitation.offersSavingUsual`: the
  switch counts only while it is drawn) and the usual part, where `nil` with the switch on is the removal of
  the stored text, not "do not save". `isApproving` is then set, for the approval and for the save that
  follows it (reset with `defer`). The approval goes first: `approval(message)`, the write of the screen that
  raised the sheet, which runs it as it runs its others and closes the sheet once the request is answered
  (`inviting`, above). Only when that answered `true` and the usual text is to change does
  `store.saveInvitation(usual)` follow: never before the approval and never without one that landed, and
  with the switch off or nothing new to keep nothing is asked of the store. The switch says what to keep
  whichever button approves: an approval without a message saves the usual part too. What a failure of each
  leaves: an approval that did not land (refused, failed, or dropped by the raising screen) saves nothing;
  its writer reported it, the field and the switch are as they were, and whether the sheet stays is the
  raising screen's. A save that failed after an approval that landed was reported by the store and is logged
  here at warning, with the booking's id and never the text; the approval stands, neither undone nor sent
  again, and the stored usual text is as it was. `isApproving` holds until the save has answered, so a tap
  that still reaches a sheet on its way out approves nothing again and saves nothing twice; the view locks
  the sheet's swipe and its Cancel by it ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.isApproving`].
- `[lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.init]` (2026-12-11,
  Phase 2): `nil` for a coach whose page has no link to hand out: an account that is gone (`coach.isDeleted`)
  or an id no link carries (`CoachShareLink(coachID:).url` is `nil`, [`../Models/EGM.md`](../Models/EGM.md));
  nothing is drawn or logged for it. Otherwise `coachID` is the coach's id, `name` their `shownName`,
  `headline` their headline and `link` the share link, `https://<AppConfig.AssociatedLinks.host>/coach/<id>`.
  `code` is drawn once, in `init`, from `link.absoluteString` and nothing else: by `draw` where one was
  given, else by the device's own generator (`QRCodeImage.make(encoding:)`); `nil` when none could be drawn,
  which one warning line says, and the sheet then shows the link alone. One info line per model, which is
  per presentation. Nothing here asks the network
  [`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.link`,
  `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.code`].
- `[lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.copy]` (2026-12-11,
  Phase 2): puts `link.absoluteString` on the pasteboard, writes one info line and raises the model's
  `MomentaryFlag`, returning when that raise's moment is over. `justCopied` is the flag's `isRaised`: true
  from the copy for `AppConfig.AssociatedLinks.copiedDuration`, on the injected `sleep`, while the button
  says so. A second copy while it stands copies again and starts the moment again, and the earlier copy's
  timer ends nothing; a caller cancelled meanwhile ends its own moment at once and does not lower a flag a
  later copy holds up ([`../../../Core/Concurrency/EGM.md`](../../../Core/Concurrency/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.justCopied`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.state]` (2026-12-12, Phase 3):
  the page opens where the session stands: `week` starts as the week of the device's calendar that holds the
  session's start, or today's when that start is behind `now()`, since a session is mostly moved by hours or
  a day. `state` is `.grid` once the week on screen answered with a start in it and `.empty` when its answer
  holds none; without an answer `.failed` when the week's read failed and `.loading` until then. `loadKey`
  is the week's first day and `changes.version`: the view keys its task on it, so another week and every
  change to anything of coaches ask for the starts on screen. `selectedEnd` is the chosen start plus the
  booking's own length (`endsAt` less `startsAt`), `nil` without a choice: the session keeps its length.
  `showsOwnZone` is `week.isOnAnotherClock(than: booking.zone)`: whether the device's clock shows another
  time than the coach's at either end of the week. `canShowPreviousWeek` and `canShowNextWeek` are the
  week's own answers (`WeekSpan.hasPrevious(at:calendar:)`, `hasNext(at:)`): never a week before the one that
  holds `now()`, never one that begins past `AppConfig.Coaches.bookingHorizon`. `showPreviousWeek()` and
  `showNextWeek()` do nothing where the matching flag is false and nothing while the proposal is out; a week
  that is shown clears the choice
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.loadKey`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.selectedEnd`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.show`]. Since 2026-12-13:
  `state` is `state(of week: WeekSpan)`, `KeptWeeks.state(of:)` of any week of `weeks` by the same four
  rules; `showsOwnZone` is gone, the model answers `coachZone` (`booking.zone`) and the protocol's extension
  asks `showsOwnZone(in:)` of the week a page draws; the page also opens knowing the week before the one it
  opened on (`weekBeforeOpening`, set where that week exists, read ahead once); and `show(_:)`, the
  protocol's member, takes any week of `weeks` but the one on screen, whether or not the proposal is out,
  and leaves the choice where it was made, so a week that is shown no longer clears it.
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.load]` (2026-12-12, Phase 3):
  the starts are the booking's own, never the public slots a new request picks from:
  `bookings.moveSlots(bookingID:from:days:)` (`GET /api/bookings/{id}/slots`) for the coach's dates the
  device's week touches (`week.query(in: booking.zone)`). That read is for the booking's own length, counts
  the half hours the booking itself holds as free (a move by half an hour) and is answered whether or not
  the coach still takes new requests ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)); the offer and the
  coach are never asked for here. The start the session has is never one to pick, whatever the read says:
  the slot at `booking.startsAt` is made not free before the grid is built (the private `newTimes(in:)`), so
  it reads taken. The grid is `WeekGrid(slots:span:horizon:)` with the horizon
  `AppConfig.Coaches.bookingHorizon` from `now()`, kept under the week's first day with the version taken
  before the request. `load()` reads nothing when the answer kept for the week is good for the current
  coach-changes version, so going back to a week the screen has seen costs no request, and nothing at all
  once the page was left (`hasLeft`). A kept answer clears the week's failure and is followed by
  `dropChoiceIfGone()`. A change to anything of coaches makes every kept answer stale, not gone: the week on
  screen is read again while its old grid stays up. A cancellation is silent. Any other failure is logged
  at error and reported; `AppError.bookingNotFound` then leaves the page with nothing to hand on (`leave`),
  since a retry could never pass, and the week is not marked failed; any other marks the week failed only
  when no answer is kept for it, so a failed first read offers a retry and a failed re-read keeps the grid.
  `reload()` (pull to refresh and Try again) marks every kept answer stale (a version no counter holds),
  clears the failure of the week on screen and runs `load()`
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.reload`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.newTimes`]. Since 2026-12-13
  the reads stand in the `+Starts` file and are the page's own (`reads`, a `StartsFlight`): the week on
  screen is asked for with the week after it in one request where the days hold both
  (`KeptWeeks.read(showing:next:at:in:)`), and `load()` then reads, quietly and each only where its answer
  is not good, the week of the choice, the week the pages lead on to and, once, the week before the one a
  page that opened a page in opened on. `reload()` is `kept.renewed()`, then the week on screen and the
  choice's week awaited and the next week followed (`followWithNextWeek()`), so a refused proposal, whose
  `settle` awaits `reload()`, is not held by a read nobody waits for. A failure of a read the page no longer
  asks for is told to nobody; the corrections round's bullets at the end of this section say the rest.
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.select]` (2026-12-12, Phase 3):
  the choice is always a free start of the grid on screen, one at a time (since 2026-12-13: a free start,
  which stays chosen while its week is a page away). Only a `.free` cell whose start is
  not the session's own is a choice: a tap on it sets `selectedStart`, a tap on the chosen one clears it,
  and a taken or closed cell changes nothing. Nothing is chosen or let go while the proposal is out: the
  choice stands for its length. After every answer that lands (since 2026-12-15 also at the end of
  `select(_:)` itself), a chosen start the new grid no longer offers
  free (`WeekGrid.isFree(_:)`) is cleared, with one info line; a re-read that still offers it leaves the
  choice alone [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.dropChoiceIfGone`]
  (since 2026-12-13 the grid asked is the one kept for the week that holds the choice, on screen or not).
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.propose]` (2026-12-12, Phase 3):
  the one confirmation of the page: the bar's button, which spells the chosen start, proposes it, and no
  question is raised first ([`../Views/EGM.md`](../Views/EGM.md)). It needs a choice, no proposal out
  and a page that was not left; otherwise it answers `false` and sends nothing. `isProposing` is set for its
  length (reset with `defer`), the button stays as it is and a second tap is dropped. The write is
  `writer.propose(booking, startsAt:)` with the booking as the page was opened with it, the same for either
  side; `role`, the side the destination named, is not sent: it words the log lines and is what `settle`
  judges by. With the writer's answer in hand, the booking carrying the caller's proposal, one info line is
  written, the page is left with that booking (`leave`) and `true` is answered; nothing more is asked of the
  booking. Without an answer the writer reported why, `false` is answered, and what follows is `settle`'s
  (the next entry). The view model reports no error of the write itself.
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.settle]` (private; 2026-12-12,
  Phase 3): after a refusal the booking is read once, quietly (`bookings.booking(id:)`, the private
  `standing()`), and judged by `Booking.canPropose(as: role, now: now())`, so no refusal leaves a button that
  could only earn the same popup again. The view model never looks at the refusal itself, only at the
  booking. A booking that can take no new time any more ends the picking: the other side's proposal got
  there first (the write was refused as `PROPOSAL_EXISTS`), the session was called off
  (`BOOKING_NOT_ACTIVE`) or it has begun (`BOOKING_STARTED`); one info line, and the page is left with the
  booking as that read answered it, which the session's page then shows, the other side's card included. A
  booking the backend no longer has (`AppError.bookingNotFound` from that read) ends it too: one warning
  line, and the page is left with `nil`. Otherwise the page stays, with one debug line: the booking can
  still take a new time (a start somebody took meanwhile, `SLOT_UNAVAILABLE`, `AppError.slotUnavailable`), or
  nothing was learnt of it because that read failed, which is logged at debug and reported to nobody. The
  starts are then read again by `reload()`, but only when the change counter still stands where it stood
  before the write: a refusal after which the writer read the booking back was told to every screen as a
  change, which the view's task reads on, while a start that was taken changed nothing anyone was told of.
  The fresh grid drops a choice it no longer offers, and another start can be proposed
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.standing`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.leave]` (private; 2026-12-12,
  Phase 3): the page is left once: `hasLeft` is set and `onLeave` is called with the booking as it stands, or
  `nil` for one that is gone; a second call does nothing, and after it nothing is read (`load()`, and so
  `reload()`) or sent (`propose()`). What leaving does is the composition root's: the booking is handed to
  the session's page the destination was made by (`destination.handOver?.hand(_:)`, which that page takes at
  once, `SessionPageViewModel.take`), and then the entry on top of the Coaches path is popped, but only
  while the path still is the one that stood when the page's model was made
  (`AppNavigation.popCoaches(from:)`, [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md));
  a path that moved on meanwhile (the caller went back, a landing took the stack) is left as it is, and the
  session's page still takes the booking
  [`lily/App/AppDependencies+NewTime.swift:AppDependencies.makeNewTimeViewModel`]. The view model itself
  knows neither the path nor the session's page.
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.canSubmit]`
  (2026-12-12, Phase 3): the sheet opens on the notes the booking carries: `draft` is
  `SessionNotesDraft(notes: booking.notes)`, both fields as stored for an edit and empty for a first write,
  and `isEdit` is whether the booking carried notes. The model does not judge who may write: the page's
  section raises the sheet only for the coach of a confirmed session that has ended whose client's account
  is still there (`Booking.canWriteNotes(as:now:)` through `SessionNotesContent`,
  [`../Models/EGM.md`](../Models/EGM.md), [`../Views/EGM.md`](../Views/EGM.md)), and a sheet that is asked to
  write for anyone else is refused by the backend, which the writer reports. `issues` are the draft's, the
  summary's first: what was worked on is required (`.summaryMissing`), it may hold at most
  `AppConfig.Coaches.notesSummaryLimit` code points (`.summaryTooLong`) and the homework, which is optional,
  at most `AppConfig.Coaches.notesHomeworkLimit` (`.homeworkTooLong`), each counted after trimming.
  `canSubmit` needs no write out, a draft without an issue, and a draft that says something the booking
  does not hold already: for an edit the draft as it would be sent (both fields trimmed, a blank homework as
  none) must differ from the notes the sheet opened on (`SessionNotesDraft.describes(_:)`), so blanks typed
  around the words are no edit and taking the homework out is one; a first write has nothing to compare
  with. `canRemove` is `isEdit` and no write out: only notes that exist can be removed
  [`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.isEdit`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.canRemove`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.issues`].
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.submit]` (2026-12-12,
  Phase 3): Save. Nothing unless `canSubmit`, so a draft over its limits, a blank summary and an unchanged
  edit never reach the writer. `isSubmitting` is set for its length (reset with `defer`): the sheet is
  locked, and a tap on Save or on the removal while it is out is dropped. The write is
  `writer.saveNotes(booking, draft)`, which sends both parts every time (an edit of one sends the other as
  it stands in the draft), repeats, reads a lost answer back, reports a failure and tells the screens behind
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)). With an answer the sheet is done (`finish`, the
  entry after next); a save whose answer was lost and found on the booking closes the sheet as an answer
  does. Without one the writer reported why (the word filter, `AppError.contentRejected`; a session that has
  not ended by the backend's clock, `AppError.bookingNotEnded`; the network), one debug line is written and
  the sheet stays as it was, every word kept and Save offered again. `prepare()` writes one info line per
  sheet, however often its task restarts, saying whether it is an edit or a first write
  [`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.prepare`].
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.remove]` (2026-12-12,
  Phase 3): Remove notes. A removal cannot be taken back, so it asks first: `askToRemove()` sends nothing
  and, while `canRemove`, sets `removalAsked` to the notes the sheet opened on, the question's item, which
  whoever presents it clears (the alert's binding), never this type. `remove()` is the coach's word: nothing
  unless `canRemove`; then `isSubmitting` for its length and `writer.removeNotes(booking)`, whatever the
  draft says by now. With an answer, the booking without notes, the sheet is done (`finish`). Without one
  the writer reported why, one debug line is written, and the sheet stays on its notes and its draft, both
  ways offered again. The save and the removal share `isSubmitting`, so the two are never out together: a
  save, a second word and another question are dropped while a removal is out, and no removal is asked or
  sent while a save is. A first write has nothing to remove: no question is raised and nothing is sent
  [`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.askToRemove`,
  `lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.removalAsked`].
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.finish]` (private;
  2026-12-12, Phase 3): what a write that landed hands on. `onWritten` is called once per landed write with
  `SessionNotesWrite(answer:replaced:)`: the booking as the writer answered it, with the notes of a save or
  without any after a removal, beside the notes the sheet opened on (`nil` for a first write); then `isDone`
  is set, on which the view closes the sheet. `isDone` is never cleared, and neither `submit()` nor
  `remove()` is guarded by it. The sheet is raised by the page's section, which keeps that write and draws
  it at once, before the page's own read of the booking: the section draws the answer while the page's copy
  shows other notes and is not ahead of it (a copy without notes dates from before a save; a copy with notes
  is ahead only when they changed after the ones this write stored or took down), lets the answer go once
  the page's copy carries what a save stored or notes changed after it, and never takes a removal for caught
  up with by sight, since a copy without notes may as well date from before they were written. That rule is
  the models' and the section's, not this type's
  [`lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.latest`,
  `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.isReached`,
  `lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection`]
  ([`../Models/EGM.md`](../Models/EGM.md), [`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting]` (2026-12-12, Phase 3):
  what waits for the caller's answer on a pane at the moment named. Find counts nothing. My sessions counts
  the bookings of the caller's bookings store for which `Booking.mustAnswerProposal(as: .booker, now:
  moment)` holds: the new times the caller's coaches proposed that still stand; a proposal the caller made
  waits for the coach and counts nothing, and neither does a request. Coaching counts
  `coaching.waitingCount(at: moment)`: the requests and the new times clients proposed, each booking once
  (since 2026-12-12, Phase 4, plus the requests for a pack that wait for the coach, read off the caller's
  packs store; see the Phase 4 bullets at the end of this section).
  Each number is read off a list that is held already and kept fresh by its own rules: the caller's
  bookings in their store, which the root, the shell and Home load ([`../State/EGM.md`](../State/EGM.md)),
  and the Coaching pane's own list, which the root reads ahead of the pane (`preload()`). A count sends no
  request, reports nothing and logs nothing; before the lists answered, after a read that failed with
  nothing held, and for a guest, whose lists are cleared, it is none. It is judged at the moment the root
  names, the minute the Coaching pane is drawn at ([`../Views/EGM.md`](../Views/EGM.md)), not at a clock of
  its own: a proposed time that has passed, or whose session began, counts no more from that minute, with
  nothing read, and the title and the heading under it show one number. `title(of:at:)` is
  `segment.title(waiting:)` over that count: the pane's name alone for none, else the name and the number
  ("My sessions · 1", "Coaching · 3")
  [`lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)`,
  `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.title`].
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.init]` (2026-12-12, Phase
  4): the request is not made here but asked of the ledger, `requests.request(coachID: coach.id, offer:
  offer, pack: pack)` (`lily/Features/Coaches/Interfaces/PackRequestKeeping.swift:PackRequestKeeping`): under
  the id an earlier request for the same coach, offer, length and pack went out with while that one may still
  wait unseen, under a new id otherwise. So the id is the device's and the caller's, not the sheet's: a
  repeat on a later sheet, after an answer that never arrived, finds the stored pack instead of asking for a
  second that would wait beside it. `id` is a `UUID` of the sheet, so the sheet's identity does not move
  when the request is asked anew under another id.
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]` (2026-12-12,
  Phase 4): single flight (`canSubmit` is `sent == nil && !isRequesting`; a second tap while the request is
  out is dropped). One sending keeps the id first (`requests.keep(request)`: the answer may never arrive),
  then calls `writer.request(request)`; the pack in hand is the writer's answer or, when the writer answered
  `nil`, `packs.pack(id: request.clientPackId)`: the earlier request under this id is the one that stands,
  and the writer read the caller's packs. A pack found that way which has ended (`SessionPack.endedAt` is
  set: turned down, taken back or closed) is no request sent: one info line, the id is spent
  (`requests.settle`), the ledger is asked for the request again, which is then under an id of its own, and
  that one is sent, once. With a pack that has not ended the id is spent, `sent` is the pack and one info
  line is written; when the sheet closed meanwhile the model leads on at once. Without one nothing changes:
  the writer reported the refusal (the day's cap, `.rateLimited`, among them), the sheet stays and the next
  try goes out under the same id, which the ledger still keeps. The view model reports no error itself
  [`lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.canSubmit`].
  (Since 2026-12-18, the fixes before the merge: a pack found approved is told to the sheet as the caller's already,
  with nothing asked, and a `submit()` that ends with no pack to say tells the sheet's host,
  `sheet.cameToNothing(self)`; the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.sheetClosed]` (gone by 2026-12-13) (2026-12-12,
  Phase 4)
  (superseded 2026-12-16, the improvements round: `sheetClosed()`, `hasLedOn` and `onDone` are gone; the sheet's
  closing and the leading on are `RequestSheetHost`'s, [`../State/EGM.md`](../State/EGM.md), and the model is
  told `sheetClosedUnsent()` or `ledNowhere()`, which both do nothing; the bullets of that date at the end of
  this section):
  the sheet closed, by Done, a swipe or Cancel. A request that went through leads on, once
  (`onDone(sent)`, guarded by `hasLedOn`: neither a second close nor a `submit()` that lands after the close
  leads on twice), with one info line; in the app that is `navigation.showCoaches(.mySessions)`,
  where the request waits under "My packs". A request still to send is let go: its id stays in the ledger
  and nobody learnt what became of it; one that is out when the sheet closes leads on by itself once it
  lands.
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.isOutdated]` (2026-12-12,
  Phase 4): whether the coach as the page behind the sheet now reads them no longer offers what the sheet
  asks for: `false` once the request went through (that sheet stays whatever is read later) and for no coach;
  otherwise `true` when the coach takes no bookings (`Coach.takesBookings`) or their offer of that id is
  gone, no longer lists this pack (`CoachOffer.lists(_:)`, `lily/Features/Coaches/Models/OfferPack.swift`) or
  lists it for sessions of another length. The view closes the sheet on it
  ([`../Views/EGM.md`](../Views/EGM.md)), as the schedule closes a request for an offer that changed; the
  model changes nothing of its own.
  (Superseded 2026-12-16, the improvements round: also `false` for another coach than the sheet's, `fresh.id ==
  coach.id`, since the sheet stands above every page of the tab; and the sheet is taken down by its host,
  `RequestSheetHost.takeDown(outdatedBy:)`, which the coach's page calls when its coach changes.)
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.listings]` (2026-12-12, Phase 4):
  the cards of "My packs" are `store.packs(as: .booker)` as `MyPackListing`s
  (`lily/Features/Coaches/Models/MyPackListing.swift:MyPackListing`), the approved packs first and then the
  requests that wait, each group in the store's order, the newest first. A pack that ended, or stands in a
  way this build cannot name, has no listing and no card. The store is the truth: the model keeps no copy,
  so a card changes or leaves the moment the writer put an answer into the store. Until 2026-12-13 a
  computed `phase` (`.arrived` once the booker's side had an answer since the sign-in, `.failed` after a
  failed read with none, `.waiting` otherwise) was what the section's arrival was animated on, so that a card
  that came or went afterwards was no arrival. It is gone: which packs are listed is what the pane moves its
  cards on (`cardsSettle(on:)` over the listings' ids, [`../Views/EGM.md`](../Views/EGM.md)), so the first
  answer brings the cards in and one that is closed or taken back leaves.
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.paneState]` (2026-12-12, Phase 4):
  what My sessions shows, the caller's sessions and packs together. The sessions' state stands unless it is
  `.empty`; then packs to list are `.content`, packs still awaited (`store.listState(as: .booker) ==
  .loading`) keep the pane `.loading`, and only then is it `.empty`: "No sessions yet" never stands over a
  pack that is about to arrive. A failed read of the packs under no sessions is `.empty`, not `.failed`: the
  store told the failure. `load()` is `store.loadIfStale(as: .booker)`, read aloud
  [`lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.load`].
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.confirm]` (2026-12-12, Phase 4):
  Close and Withdraw ask first (`askToClose`, `askToWithdraw`: only for a pack the booker may close or take
  back, `SessionPack.canClose(as:)` and `canWithdraw(as:)`, and not while a write is out for it; each sets
  `question`). The yes runs one write per pack at a time (`writing`): `.close` is `writer.close(pack)`,
  `.withdraw` is `writer.cancel(pack)`. The model does nothing with the answer: the writer put the pack into
  the store, reported a failure, read a pack that moved back, and recorded a change for one the backend no
  longer has, on which the pane's next read takes the card away. Without an answer one debug line
  [`lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.askToClose`,
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.askToWithdraw`].
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book]` (2026-12-12, Phase 4):
  "Book a session" opens nothing without routes, for a pack that cannot be booked from (`SessionPack.canBook`:
  approved, with a session left), while another pack is opening, or for a guest. The pack's coach is the
  session's copy where the cache holds one (`CoachCache.coach(id:)`), else `CoachRepository.coach(id:)`; a
  failed read is reported to `ErrorCenter` and opens nothing (a cancellation is silent; `.coachNotFound` is
  logged at warning and records one change on the coach-changes counter, since a coach who is gone takes
  their packs along; anything else is logged at error). An answer for a caller who left meanwhile is dropped
  (`IdentityProvider.isStillCaller`).
  (Superseded 2026-12-18, the fixes before the merge: the caller's place is taken before the read,
  `routes.places.stand()`, and the schedule opens only while it still stands, so neither for a caller who moved on
  from the pane; the item of that date at the end of this section.)
  The coach is stored in the cache; one who takes no bookings any more
  gets their page pushed (`CoachDestination`), which says so, and otherwise the schedule is pushed on the
  Coaches path as `CoachScheduleDestination(coach:offerID:)` with the pack's offer. Left open: the
  destination names the offer and not the pack, and the schedule takes a session from
  `PacksStore.bookablePack(coachID:offerID:)`, the oldest of the caller's bookable packs of that offer
  (`lily/Features/Coaches/State/MyPacksStore.swift:MyPacksStore.bookablePack`), so "Book a session" on the
  card of a newer pack books from the older one while that has a session left.
- `[lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.layout]` (2026-12-12,
  Phase 4): the model holds no list. `layout` is `CoachingPacks(packs: store.packs(as: .coach))`: the
  requests the coach can still answer, the one that has waited longest first, and the approved packs, the
  newest first, the ones with nothing left included ([`../Models/EGM.md`](../Models/EGM.md)). `hasAnswered`
  is true once the store has said how the coach's side stands, with packs or by failing: until then the
  pane does not say that nothing waits (`CoachingToAnswer`, below). `loadIfStale(quietly:)` and
  `reload(quietly:)` are the store's reads of the coach's side and answer whether the side stands read
  (loaded, and the last read no failure); a quiet read reports nothing, and the store tells that failure at
  the side's next read that is not quiet, unless one answered first
  [`lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.loadIfStale`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.reload`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.hasAnswered`].
- `[lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.approve]` (2026-12-12,
  Phase 4): a write is judged by the pack as the store holds it now, whatever a row drawn earlier still
  shows: `canAnswer(_:)` is no write out for the pack and `SessionPack.canAnswer(as: .coach)` on the store's
  copy, `canClose(_:)` the same with `canClose(as: .coach)`; a pack the store no longer holds answers
  neither. `approve`, `decline` and `close` send nothing otherwise and answer `false`. A decline and a close
  cannot be taken back and ask first (`askToDecline`, `askToClose` set `declining` and `closing` under the
  same guards); Approve asks nothing. One write per pack at a time (`busy`); the answer is whether it
  landed. The writer keeps what the backend answered in the store, landed or refused, so a row leaves "To
  answer" the moment its approval landed and stands under "Packs" with no second read; a refusal was
  reported by the writer, a pack that moved meanwhile was read back and shows as it stands, and for one the
  backend no longer has the writer recorded a change, on which the pane reads the side again. Without an
  answer one debug line
  [`lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.canAnswer`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.canClose`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.decline`,
  `lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.close`].
- `[lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.loadIfStale]` (2026-12-12,
  Phase 4): one look of the Coaching pane. The two lists are asked together (`async let`): the bookings
  aloud (`CoachingDashboardViewModel.loadIfStale()`), the packs quietly
  (`CoachingPacksViewModel.loadIfStale(quietly: true)`); each keeps its own state, so one that failed takes
  nothing from the other (a pack request is counted and drawn whatever the bookings' read came to). Then the
  packs' turn to speak: when the bookings stand read, `packs.loadIfStale()` runs aloud, which asks nothing
  while what the store holds is fresh and tells the failure the quiet read kept; when they do not, nothing
  more is asked and the look answers `false`. So a look that failed on both lists is told once, by the
  bookings. `reload()` is the same over the two `reload`s (Try again). `refresh()` (pull to refresh) is
  `reload()` and then `ownCoach.reload()`, which is not asked after a list that failed. Left open: a failed
  read of the packs that stands behind a failed read of the bookings is not told at that look; the store
  keeps it and tells it at the first look the bookings answer, unless a read of the packs answered first
  [`lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.reload`,
  `lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.refresh`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.loadIfStale]`
  (2026-12-12, Phase 4): `loadIfStale()` and `reload()` read and tell as before and now answer whether the
  list stands read (`hasLoaded && !loadFailed`): `false` after a failed read, told here or left alone within
  its cooldown, and from `reload()` for a guest. That answer is what lets the reads beside this one keep
  quiet (`CoachingPaneReads`). `preload()` answers nothing, as before.
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting]` (2026-12-12, Phase 4):
  Coaching counts `coaching.waitingCount(at: moment) + CoachingPacks(packs: packs.packs(as:
  .coach)).toAnswerCount`: the bookings that wait for the coach and the requests for a pack the coach can
  still answer, each once. The packs' part names no moment (a request for a pack has no start that passes)
  and is read off what the store holds: none before the coach's side answered, none for a guest, whose
  packs are cleared, and no request is made for a count. The packs the caller asked of their own coaches
  count on no pane. The number under the title is the heading's: the pane's "To answer" block is
  `CoachingToAnswer` (`lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer.count`), which
  adds the same three lists.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.loadPacks]`
  (2026-12-12, Phase 4): the booking page reads the caller's packs beside the coach and the starts: `load()`
  starts `loadPacks()` as a child task before it reads anything else and awaits it last. `loadPacks()` does
  nothing on a page made without a packs store; otherwise it counts itself in `packReadsOut`, calls
  `packs.loadIfStale(as: .booker, quietly: true)` (quietly: the page shows a coach's times, and a failure to
  read the packs is told where the packs are shown), counts itself out and holds the request to what the
  packs say (`settleRequestPack()`). While a read is out (`awaitsPacks`) the request is not sent:
  `canSubmitRequest` is off, since what the request is paid from is still open, and the sheet stands a space
  where the price or the pack will be ([`../Views/EGM.md`](../Views/EGM.md)). The page opens on the offer
  named by `offerID` where the coach has it, else on the coach's first
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.awaitsPacks`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.init`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.settleRequestPack]`
  (2026-12-12, Phase 4): a request is taken from the caller's pack of its offer unless they chose to pay for
  it by itself. `bookablePack` is `packs?.bookablePack(coachID:offerID:)` for the chosen offer: approved,
  with a session left, the oldest first, so one pack is used up before the next is begun. `settleRequestPack()`
  sets the request's `packID` to that pack's id, or to `nil` when the request is the one named by
  `singlyPaidRequestID` or the caller holds no such pack; it runs when a request is begun (`beginRequest()`,
  for a new request and for one taken up again, `resumableRequest`), after every read of the packs, when
  the switch is flipped and after a refused request. So a pack read after the request was begun is its
  default all the same, and a request whose pack ended or has none left goes on to the caller's next pack
  of the offer, or to the price. A request that is out or went through is left as it was sent (`sent ==
  nil`, `!isRequesting`).
  (Since 2026-12-18, the fixes before the merge, the hold itself is `holdRequestToPacks()`, which `paysAsShown()` also
  runs once the sending has begun and before anything went out; the item of that date at the end of this section.)
  Two info lines, ids only: `Request <id> for coach <id> is taken from pack <id>`
  when a pack is set, and `Pack <id> gives no session any more; the request for coach <id> falls back to the
  price` (or `goes on to the caller's next pack`) when the pack a request named gives way without the
  caller's choosing the price
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.bookablePack`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysSingly]`
  (2026-12-12, Phase 4): the sheet's switch "Pay for this one instead". It reads `request?.packID == nil`;
  set, it names the request as paid singly (`singlyPaidRequestID` is the request's `clientBookingId`, or
  `nil` again)
  (since 2026-12-18 the request's own `id`, which stays when the request goes out under another `clientBookingId`)
  and settles the pack, and it does nothing while the request is out or once it went through.
  The choice stays with the request, also while its sheet is closed: `resumableRequest` takes the request
  up under its id. `offersPackChoice` (the switch is shown) is a request up, not sent, and a pack to take
  the session from; `requestPack` is the pack the sheet names in the price's place, only while the request's
  `packID` is the bookable pack's; `chosenSessionPack` is the same for the pinned bar, for the session chosen
  on the grid before a sheet is up: the bookable pack, unless the request for this session, up or kept, is
  the one paid singly. Left open: the switch changes `packID` and leaves `clientBookingId` as it is, so a
  request whose answer was lost and which is then flipped goes out again under the same id with another
  pack. `BookingRequest.describes(_:askedFor:)` counts the pack as part of what was asked
  (`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes`), so where the first sending
  had landed the repeat is refused as a reused id (`.bookingAlreadyRequested`, on the popup), the writer
  reads the caller's bookings again, and the sheet turns into "Request sent" for the booking as it was
  stored, not as the switch stood at the second tap
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.offersPackChoice`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.requestPack`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.chosenSessionPack`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-12, Phase 4): the request goes out with its `packID` as it stands (`BookingWriting.request`); what
  the pack has left then follows the booking through the writer and the store
  (`PacksStore.countSession`, [`../Implementations/EGM.md`](../Implementations/EGM.md)), with nothing done
  here. After a refusal (no booking from the answer or the caller's bookings) a request that named a pack
  earns one quiet read of the caller's packs (`loadPacks()`: the writer recorded a change for
  `PACK_NOT_FOUND`, `PACK_NOT_ACTIVE` and `PACK_EXHAUSTED`, so the store reads), after which a pack that can
  give no session any more leaves the request to the caller's next pack of the offer, or to the price; a
  refusal that is not the pack's keeps the pack on the request. A refused request that named none is held
  to the packs as they stand, with no read. The sheet stays for another try either way, and says what the
  request is now paid from.
  (Since 2026-12-18, the fixes before the merge: a caller whose packs have not answered in this launch has them read
  first, aloud, and a session is not asked for at the price on a tap made before its pack was shown, `paysAsShown()`;
  the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.packs]` (2026-12-12, Phase 4):
  a pack is asked of whom a session is, by the same people: `packs` is `booking`, so the rows of an offer's
  packs lead on to "Get a pack" for a signed-in caller (`.open`), to the sign-in for a guest (`.signIn`), and
  are plain lines (`.none`) on the caller's own page and for a coach who takes no bookings
  (`Coach.takesBookings`: listed, account standing).
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.offerLine]`
  (2026-12-12, Phase 4): the sheet says what is asked for as the request's card on the pane does, in two
  lines since 2026-12-13. `offerLine` is `booking.offerFact`: the offer with its length and price, or for a
  session taken from a pack the offer and its length alone. `packLine` is `booking.packLine(for: .coach)`,
  "From a pack of 5", and `nil` for a session asked for by itself: a session taken from a pack names the pack
  where a price would stand, since nothing is paid for it by itself. Until 2026-12-13 the one `offerLine`
  carried both (`booking.offerLine(for: .coach)`). The approval, the message and the usual text are untouched
  [`lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.packLine`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.weeks]` (2026-12-13,
  the corrections round): the weeks lie side by side as pages. `weeks` is `week.pageable(at: now(),
  calendar: calendar)` (`lily/Features/Coaches/Models/WeekSpan+Booking.swift:WeekSpan.pageable`): from the
  week that holds today to the last that begins within the booking horizon, the week on screen always one
  of them; it is computed from the clock on every read and kept nowhere. `show(_:)` takes one of `weeks`
  other than the week on screen and changes `week` alone: the choice stays where it was made, and another
  offer still lets it go (`chooseOffer(id:)`). `state(of:)` answers for any of the pages, so a week that
  was read ahead draws its grid before it comes on screen. `endReads()` ends what the page has out
  (`reads.end()`); a page that comes back on screen reads anew through its view's task
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.show`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.endReads`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readShownWeek]`
  (2026-12-13, the corrections round): which starts are read, and when. The reads are the view model's own,
  not its view's task's: each goes through `reads`, one at a time, in a task of its own
  ([`../Services/EGM.md`](../Services/EGM.md)), so the view's task, which every move restarts, takes no
  request down with it, a read asked for while the same one is out shares that one's outcome, and one asked
  for while another is out waits and then decides anew, since the answer it waited for may have brought its
  week. What to ask for is `KeptWeeks`' to say ([`../Models/EGM.md`](../Models/EGM.md)), at the
  coach-changes version read when the ask is made. `load()` runs, in this order and after the coach where
  the counter moved: (1) `readShownWeek()`, the week on screen unless its answer is fresh, with the week
  after it in the same request where that one is not fresh either and one request may ask for the days of
  both (`AppConfig.Coaches.daysPerRequestRange`, up to fourteen of the coach's dates: two weeks of a device
  on the coach's clock; a device on another clock touches fifteen and reads each week by itself);
  (2) `readChosenWeek()`, the week that holds the choice where that is another week and its answer is not
  fresh, so a start chosen a page away is judged by what the coach offers now; (3) `readNextWeek()`, the
  week the pages lead on to (`nextWeek`, `nil` on the last page) where step 1 did not bring it. Steps 2 and
  3 ask for nothing while the week on screen is not fresh: a read that failed for the week on screen is not
  followed by one nobody waits for. So a move onto a page whose week was read ahead costs one request at
  most, the read of the new next week; a move onto a week whose read is out waits for that read; and a
  finger that crosses the half-way point back and forth makes one request. A change anywhere, or a
  pull-to-refresh, can cost more, each once: the coach, the week on screen, the choice's week and the next
  week, four requests at most (a device not on the coach's clock with a start chosen two or more pages
  away). Never a loop and never a timer: nothing is read further ahead than one page, and a week behind is
  read when it is shown
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readChosenWeek`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readNextWeek`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readNextWeek]`
  (2026-12-13, the corrections round): what a failure costs. Only the read of the week on screen speaks:
  its failure is logged at error and reported, and marks the week failed where it has nothing to show
  (`KeptWeeks.fail(_:)`; the week read along with it is not marked and is asked for again once it is on
  screen). A read of a week off screen (`readOffScreen(_:)`) is told to nobody: no popup, no mark, one log
  line, at error for a fault (the network, a 5xx) and at warning for a refusal the next read on screen will
  meet (`OFFER_NOT_FOUND`, `COACH_NOT_FOUND`); so is a failure of a read on screen that the page no longer
  asks for. A cancellation is silent everywhere. An answer is kept for each week of its read at the version
  taken before the request, each week taking the starts that fall in it up to the horizon, and is followed
  by `dropChoiceIfGone()`. On a closed page, and once a request went through, nothing is asked: every ask
  answers `nil` for a page that `isClosed`, and `load()` returns before the reads once `hasBooked`.
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readShownWeek]`
  (2026-12-13, the corrections round): the page of a session's new time reads by the same rules through a
  `StartsFlight` of its own, over `bookings.moveSlots(bookingID:from:days:)` and one `KeptWeeks`, with the
  start the session has made not free in every answer (`newTimes(in:)`). `load()` runs `readShownWeek()`,
  `readChosenWeek()`, `readNextWeek()` and then `readWeekBeforeOpening()`: the page opens on the week the
  session stands in, which may be a page in, so the week before the one it opened on is read ahead too,
  once, as the page opens and only once the week on screen is fresh; any other week behind is read when it
  is shown, and a page that opens on its first week reads none behind. A failed read of the week on screen
  is logged at error and reported; `AppError.bookingNotFound` then leaves the page (`leave(with: nil)`),
  and any other failure marks the week failed where it has nothing to show. A read off screen that fails
  is told to nobody and logged at error, at warning where it found the booking gone, which the next read
  on screen will meet. Nothing is asked once the page was left (`hasLeft`), and `leave(with:)` ends the
  reads that are out
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readWeekBeforeOpening`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.leave`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.fold(of:)]` (2026-12-13,
  the corrections round): "Called off" and "Past" stand folded to their headings until the caller opens
  one. A section that was never touched answers `ListFold(batch: AppConfig.Coaches.foldedSessionsBatch,
  startsClosed: true)`, five sessions a batch; `toggle(_:)` opens it on its first batch or folds it again,
  `showMore(of:)` and `showLess(of:)` are the fold's own. `shown(_:in:)` is the fold's visible part of the
  agenda's bookings of that section (`SessionsAgenda.bookings(in:)`), none while it is folded. How each
  section stands is kept in the model, which the pane's view holds as its state
  (`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView`), so a section stays as it was left for
  as long as that view does and no longer; nothing of it is stored. A session that is cancelled
  joins "Called off" behind its heading, open or folded as that section stands. Whether the two sections
  should start open when nothing else stands on the pane, or "Past" while one of its sessions can still be
  rated, is the owner's open call: today they start folded whatever the pane holds
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.shown`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.toggle`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.open]`
  (2026-12-13, the corrections round): a tap anywhere on a card of the pane that is not one of its controls
  hands `SessionDestination(booking: booking, role: .coach)` to `onSession`, the booking as the card shows
  it for the page's first frame. It asks nothing, writes nothing and is not guarded: the page reads its
  booking as it opens. The way to the person who booked is on that page, no longer on the card's header.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.share]` (2026-12-13, the
  corrections round): what the bar's share does, as one value from the opener's copy of the coach to the
  backend's answer, so the bar's item stands unchanged under a finger while the page settles. With a link
  (`shareLink`: a coach on screen whose account is not gone, with an id a link can carry) it is `.sheet`
  on the caller's own page and `.link(.coachPage(link, coachID:))` on anyone else's, whatever the load's
  phase and after a failed re-read too. Without one it is `.awaited` while no coach is on screen and the
  read may still bring one (the action stands in the bar, off), and `.none` once the first read failed with
  nobody on screen, the coach is gone (`isGone`), or the coach on screen has no link (an account that is
  gone): the bar then holds no share. `isOffered` and `isReady` are the value's own
  ([`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.load(for:)]` (2026-12-13, the
  corrections round): the wire carries a venue-less coach's spot alone, so what its surroundings are called
  is asked of the device's geocoder at an area's grain (`GeocodingService.localityName(for:)`, the town).
  `name(for:)` is `nil` for a coach with a venue (`Coach.areaSpot` is `nil`); else the name this page was
  given for that very spot, else the one the session's cache keeps for the coach's spot
  (`CoachCache.areaName(of:)`). `load(for:)` asks at most once per page and spot: not for a coach with a
  venue, not while a name is known, and not again for a spot this page asked about, whatever came of it. A
  name found is trimmed, kept with the spot it is of and stored with the cached coach
  (`CoachCache.store(areaName:of:)`), so the next page of the same coach opens with it and asks nothing. No
  name, and a failure, are quiet: the page reads as it does without a name, nothing is reported, and the
  failure is not tried again on this page; a cancelled caller has not asked, so a page that left before
  the answer may ask when it is back. A coach whose spot moved is asked about again.
  `CoachPageViewModel.areaLine` is `AppBranding.Coaches.Place.around(_:)` of that name ("Around Gdańsk"),
  `nil` for a coach with a venue and until the area has a name; `areaSpot` is the coach's `areaSpot`, `nil`
  until a coach is on screen
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.areaLine`,
  `lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.name(for:)`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea]` (2026-12-13,
  the corrections round): the name of the coach's area, for the coach's own eyes and never sent.
  `areaToName` is the draft's spot once the coach chose it (`draft.area.isChosen`) and `nil` while it is
  only proposed, so the device's position is not reverse-geocoded before it is anybody's choice.
  `nameArea()` asks `geocoder.localityName(for:)` once per chosen spot (nothing while `namedArea` is of
  that spot), drops an answer for a spot the draft has left meanwhile or for a cancelled caller, and after
  a geocoder that could not be asked leaves the row without a name rather than under the last spot's (one
  warning line). `areaName` is the last name given, `nil` while the spot is only proposed: it stays while
  the next spot's name is awaited, so a save that only brought the spot back coarser changes nothing on the
  row. `hasChanges` is not moved by any of it: a stored coach's area being named is nothing to save.
- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.distanceText(for:)]`
  (2026-12-13, the corrections round): the road distance a card and the page say is
  `coach.shownDistance(from: userLocation)?.roadText()`
  (`lily/Features/Coaches/Models/Coach+Venue.swift:Coach.shownDistance`): to a venue as measured, to a
  coach without one in whole steps of `AppConfig.Coaches.areaDistanceStepMeters` and never less than one
  step, since the spot is kept coarse; `nil` while the position is unknown. `CoachShareViewModel.shareRequest`
  is `.coachPage(link, coachID: coachID)`: the link the sheet shows, named in the log by the coach's id.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetGone]` (gone by 2026-12-16)
  (2026-12-14, after the judges looked)
  (superseded 2026-12-16, the improvements round: the sheet no longer hangs from the stack the landing replaces,
  so the caller is led on under it; a sent page the system took down before that still leads on one turn after
  the view's word that it has gone, now in the host, `RequestSheetHost.sheetGone()`; `requestSheetStands`,
  `landing`, `leadOn(with:)` and `requestSheetGone()` are gone from the view model;
  [`../State/EGM.md`](../State/EGM.md) and the bullets of that date at the end of this section):
  a request that went through never leads on under a sheet that is
  still up. The landing (`onBooked`, in the app `showCoaches(.mySessions)`) builds the tab's root anew, and a
  stack replaced in the update that clears the item of a sheet it presents was drawn by the sheet's own
  closing: after a swipe on "Request sent" the screen was black and My sessions grew in from a corner (the
  second judge's D10). So `requestSheetStands` is true from the moment `request` is given a value until the
  view says the sheet has gone (since 2026-12-15: until the view says so with no request up again, or the
  page closes; the item of that date below), and `leadOn(with:)` runs `onBooked` at once only while it is false; while it
  is true the booking is kept as `landing`. `requestSheetGone()` clears `requestSheetStands` and, where a
  landing waits, clears it and runs `onBooked` in a `Task` of its own, so the landing is one turn after the
  call and never within the update in which the system cleared the sheet's item and said the sheet had gone
  (after a swipe both come in one update). The three ways a request leads on are unchanged in what they
  mean, and each goes through `leadOn(with:)`: the sent page closed by Done or a swipe
  (`requestSheetClosed(holding:)`), a request that went through after its sheet had closed (`submitRequest()`:
  at once where the sheet had gone already, once it has gone where the grid closed it and it is still
  leaving). Still exactly once: `landing` is taken when it is used, and a later `requestSheetGone()` finds
  none. A sheet closed with no request sent leaves nothing to lead on with (`lastRequest` is kept as before)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request`].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.settleAreaSearch]`
  (2026-12-14, after the judges looked): the area's search field holds no content of its own and never
  stands empty over an area that is set (the second judge's D3: the coach profile page showed an empty field
  over a chosen area). Once the area is chosen the field reads what the area is called: the tapped place's
  own name (`draft.area.suggestedName`), else the name the geocoder gave the spot (`areaName`). `nameArea()`
  puts the name it was given into the field through `showAreaName(over:)`, only where no suggestion names
  the field, the field still holds what it held when the spot was chosen (nothing, the last area's name, the
  words that found a place the map then moved away from) and the name differs (since 2026-12-15 also where
  the field holds the last area's name, which a save that answered before the geocoder put there:
  `showAreaName(over:or:)`, the item of that date below); a spot nobody names leaves
  the field empty, and what was typed while the name was awaited stays. `settleAreaSearch()`, on the field
  losing the keyboard, puts the area's name back whatever was typed or cleared there, while the area still
  counts as chosen; words that look for another spot (a tapped place's name edited, so the area is no
  longer chosen) stay, since the page is then asking for a choice. `areaSearchQuery` is the draft's
  `placeSuggestionQuery` unless that equals `areaName`: the area's own name in the field is nothing to search
  for. None of it is an edit of the coach's: the field's words are no content of the draft
  (`CoachDraft.hasSameContent(as:)`, so `hasChanges` stays false and nothing asks to be saved), and the
  field is written through `fill(_:)`, which keeps `saved` in step with a draft that read as the stored coach
  (`draft == saved`), so `prepare()` still adopts a fresher coach; `adopt(_:)` gives the adopted draft's field the name the area
  was last given, which stays there, as on the row, while the stored spot's own is awaited
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaSearchQuery`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.fill`,
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.adopt`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.areaLine]` (2026-12-14,
  after the judges looked): unchanged in what it answers ("Around <town>"); the line it stands over on the
  page of a coach without a venue is "Place to be agreed" now, the one wording for no venue on every screen
  (`AppBranding.Coaches.Place.toBeAgreed`; "Place agreed with the coach" and its key are gone,
  [`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-15, the
  last wave): the caller's word on a cancel's question holds for the booking the question named. A question
  stands open while the backend goes on: with "Cancel this request?" up, the coach approves, the approval's
  row or notice makes the pane read its bookings again, and until this wave a yes then cancelled the
  confirmed session, which the caller was never asked about (N1 of `LAST-FIX-BRIEF.md`). `cancel(_ asked:)`
  takes the booking as the question named it, reads the store's copy of it (`store.booking(id:)`, or `asked`
  itself where the store lists none) and sends only while that copy still stands as asked
  (`Booking.standsAs(_:)`: the same booking, status and start, [`../Models/EGM.md`](../Models/EGM.md)).
  Otherwise nothing is sent on that word: `confirmation` is cleared and `askToCancel(_:)` is run on the
  booking as it now is, which puts the question again in the words of what it now is (a request the coach
  approved is asked about as a session, a session that moved by its new time) or, where it can no longer be
  cancelled (declined, called off, over), drops it, the list already showing how the booking stands. A
  booking that stands as asked is cancelled through the writer also past its start: the clock is no longer
  asked here (`canCancel(_:)` guards the question, not the answer), so a question left open past the start
  earns the backend's refusal, which the writer reports, where the card would otherwise change without a
  word (N4). A second answer while the cancel is out is still dropped (`cancelling`)
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.askToCancel`,
  `lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:)`].
  (Superseded in part 2026-12-18, the fixes before the merge: a booking the store no longer holds is not cancelled on
  the question's own copy; a copy from before the app's last return is read first; and the question is put again only
  where its words change, a request that became a session, while a session that only moved in time drops it with the
  "try again" popup. The item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.cancelAsAsked]` (gone by 2026-12-18)
  (2026-12-15, the last wave): the same rule on the session's page. `askToCancel()` keeps the booking on the
  page as `cancelAsked` beside raising the question; the caller's yes (`confirm(.cancelSession)` or
  `.cancelRequest`) takes it and compares the page's booking as it is by then, which the page reads again on
  every change of coaches. One that no longer stands as asked is not called off: `confirmation` is cleared
  and `askToCancel()` runs again, so the page asks by the name of what the booking now is, or asks nothing
  where `cancel` is `nil`, which the page already shows. One that stands as asked goes the page's one way
  (`write`), also past its start, and the refusal is told. What changed behind the question without
  answering or moving the booking leaves the word standing: a time the coach proposed for the request goes
  with the request. Nothing is sent while a write is out or without a question having been raised. The
  decline and the two questions about a proposed time are judged as before, by the page's own clock
  (`offersAnswer`, `answersProposal`)
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.cancelAsked`].
  (Superseded 2026-12-18, the fixes before the merge: `cancelAsAsked()` and `cancelAsked` are gone. Every question
  keeps the booking it was raised over, `asked`; the decline and the two questions about a proposed time are held
  against it as the cancel is; and a cancel's question is put again only where its words change. The items of that
  date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.select]` (2026-12-15,
  the last wave): a tap never keeps a start the newest answer holds as taken. A page draws an answer only
  once the pages stand ([`../Views/EGM.md`](../Views/EGM.md), 2026-12-14), so a tap can land on a start the
  newest answer for its week took away; `select(_:)` now ends with `dropChoiceIfGone()`, which asks the grid
  kept for the choice's week, and such a start is no choice (cleared at once, with the info line of a
  choice that is no longer free); one the answer still offers is. `NewTimeViewModel.select(_:)` ends the
  same way (T2 of `LAST-FIX-BRIEF.md`)
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.select`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.dropChoiceIfGone`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetGone]` (gone by 2026-12-16)
  (2026-12-15, the last wave)
  (superseded 2026-12-16, the improvements round: `requestSheetStands` and `requestSheetGone()` are gone, and
  `close()` has nothing of the sheet's to clear; one sheet stands at a time on the host, a request the sheet
  cannot be raised for is let go, and a request that went through with its sheet down leads on at once through
  `sheet.leadOn(with:)`; `beginRequest()` still refuses once `hasBooked`):
  a landing never waits for a sheet's word that cannot come, and a sheet raised
  again is not forgotten (T4). `requestSheetStands` is what the request is: `requestSheetGone()` sets it to
  `request != nil` instead of clearing it, so after Cancel and then Continue before the form's sheet had
  gone, the word that the first sheet has gone leaves the second one standing, and a request sent from it
  leads on once its own sheet has gone. `close()` (the coach is gone or takes no bookings: the view pops
  the page) clears it, since the page takes the sheet with it and nobody is left to say the sheet has gone:
  a request that went through after that leads on at once, where it waited for an `onDismiss` before.
  `beginRequest()` refuses once `hasBooked`: the page is being left and stands for a moment after its sheet
  has gone, Continue still on it, and a request that went through with no sheet to say it on never set
  `sent`
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.close`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestSheetStands` (gone by 2026-12-16)].
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea]` (2026-12-15,
  the last wave): the awaited name replaces the one a save put in the field. A coach picks an area in
  another town and saves before the new spot's name has answered: the save's answer is adopted
  (`adopt(_:)`), which gives the field the last area's name, as the row has it; when the geocoder then
  answered, the field no longer held what it held when the spot was chosen, so the new name was not put
  there and the last town's stayed (Q3 of `LAST-FIX-BRIEF.md`). `nameArea()` now remembers the name the
  area had before its answer (`last`) and `showAreaName(over:or:)` fills the field where it still holds
  what it held when the spot was chosen or that last name; a geocoder that could not be asked leaves the
  field, like the row, without a name rather than under the last spot's. A tapped place's own name and
  anything typed meanwhile still stay
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.adopt`].
- (2026-12-15, the last wave) Unchanged and pinned once more through the editor: on the coach profile page
  a coach stored without a venue who types one is held under the line that asks for the venue's spot until
  one is set on the map, as the flow holds it, and a coach stored at a venue renames it freely over the
  stored spot ([`../Models/EGM.md`](../Models/EGM.md), `CoachAreaDraft.pinsVenue`)
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.canSave`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.foldedCards(in:)]`
  (2026-12-15, the improvements round: the folds): the owner, after trying the committed build: "Let's add
  animation to the 'Called off' and 'Past' sessions so that it expands/shrinks with animation too".
  `foldedCards(in:)` answers `FoldedSessions.allCases.map { shown($0, in: agenda).map(\.id) }`: an empty array
  for a section that is folded and its visible batch for one that is open, so `toggle(_:)`, `showMore(of:)` and
  `showLess(of:)` each change the value and nothing else of a fold does. `MySessionsView` joins it to the value
  its column settles on (`cardsSettle(on:)`, [`../Views/EGM.md`](../Views/EGM.md)): the heading's tap stays a
  plain change of the model, with no animation of its own, and the section's cards move on the settle's clock,
  as a card that leaves does on the agenda's own cards. The function reads the model's folds and the agenda it
  is handed, and keeps nothing; the fold's rules of 2026-12-13 stand
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.shown`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.toggle`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request]` (2026-12-16,
  the improvements round: the request's sheet): the request's sheet is not the page's. The owner: "When I book a
  session and press 'Done' it teleports me to the 'My sessions' window instead of smoothly hiding the panel";
  asked where they should be after Done, they chose My sessions, uncovered by the panel leaving. A sheet the
  schedule page presented went with the stack the landing replaces, so the sheet stands above the tab's stack,
  behind `RequestSheetRaising` ([`../Interfaces/EGM.md`](../Interfaces/EGM.md)), and the page tells it four
  things and decides nothing of its closing. `beginRequest()` sets `request` and raises the sheet,
  `sheet.raise(request, on: self)`; where the host refuses, another request's sheet standing, `request` is set
  back to `nil`, so a request never stands without a sheet and the page's next Continue is not turned away by
  one. The `didSet` of `request`, on a value going to `nil`, keeps the request as `lastRequest` while `sent` is
  `nil` and calls `sheet.takeDown(oldValue)`: every way the page drops a request (`dropChoiceIfGone()`,
  `adopt(_:)`, `close()`) takes the form down, and the host leaves a sheet that already says "Request sent"
  standing. `requestSheetClosed()` is the host's word that the form went down unsent (Cancel, a swipe, a screen
  shown under it): nothing once `sent` is set, else `request = nil`, which keeps the request for the next
  Continue on the same session, as before
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-16, the improvements round: the request's sheet): with the booking in hand `hasBooked` is set first,
  as before. With the request still standing, `sent` is made as before, one info line is written and the page
  hands over, `sheet.say(sent, of: standing, on: self)`: from there the sheet is its host's, which leads the
  caller on under it and closes it ([`../State/EGM.md`](../State/EGM.md)), and the page does nothing more: it
  has no Done, hears of no `onDismiss` and keeps no landing. With `request` `nil` by then (the grid, read
  meanwhile, showed its start taken; the page closed; the sheet yielded to a screen shown under it) the page
  writes no line and calls `sheet.leadOn(with: booking)`: the host leads on at once, or nowhere where the sheet
  had yielded or the session has ended. The page calls `say` or `leadOn` once per request that went through
  (`canSubmitRequest` is false once `sent` is set, and `beginRequest()` refuses once `hasBooked`), and that the
  caller is led on at most once is the host's to keep. What a refusal leaves and reads is unchanged.
  (Since 2026-12-18, the fixes before the merge: the call is `sheet.leadOn(with: booking, of: request)`, and a request
  that was refused or not sent is told to the host, `sheet.cameToNothing(_:)`; the item of that date at the end of
  this section.)
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere]`
  (2026-12-16, the improvements round: the request's sheet): a request that went through and led nowhere leaves
  a page that works. Its sheet yielded to a screen the caller asked for (a notice's page, an invite link's
  sheet) before they were led on, so the page is still on the stack, and is where they find themselves when they
  come back; `hasBooked` was set on it, which stops every read and every request. `requestLedNowhere()`, which
  the host calls through `SessionRequestStanding.ledNowhere()`, does nothing unless `hasBooked`; else it clears
  `hasBooked`, `sent`, `selectedStart`, `request` and `lastRequest`, raises `returns` and writes one info line.
  (Since 2026-12-18, the fixes before the merge, the method is `requestLedNowhere(after asked:)` and clears
  `selectedStart` only while it is still the start that was asked for: one chosen since stays the choice.)
  `returns` is part of `loadKey`, so the view's task restarts and the page reads again while it is on screen:
  the start just asked for shows as taken, and Continue takes another request. `sent` is therefore no longer set
  once and never cleared, and `hasBooked` is the one mark of a page that is being left (`load()`, `close()`,
  `adopt(_:)`, `dropChoiceIfGone()`, `beginRequest()`). Once the caller was led on under the sheet the host
  tells the page nothing: it is the page they left
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.loadKey`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.hasBooked`].
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]` (2026-12-16, the
  improvements round: the request's sheet): "Get a pack" stands on the tab's sheet too, and the model is what
  stands on it (`RequestSheetStanding`). `submit()` is as it was up to the pack in hand; then `sent` is set, one
  info line is written and the host is told, `sheet.say(landed, of: self)`:
  (since 2026-12-18 also for a pack found approved, which is the caller's already and was not asked for; the item of
  that date at the end of this section)
  with this model's sheet up the host
  says "Request sent" and leads on under it, with it down it leads on at once, or nowhere where the sheet had
  yielded or the session has ended ([`../State/EGM.md`](../State/EGM.md)). The model keeps no record of its
  sheet (`isClosed` and `hasLedOn` are gone), and that the caller is led on once is the host's to keep.
  `sentRequest(of:)` answers `.pack(id: sent.id)`, what the landing shows; `logName` is "pack request <id>", by
  the `clientPackId` the request goes out under; `sheetClosedUnsent()` and `ledNowhere()` do nothing: the id of
  a request let go stays in the ledger as before, and the coach's page the pack was asked on asks for nothing of
  its own, so nothing has to stand again. `holdsSheet(saying:)` is the protocol's default, `false`: nothing is
  written on a pack's sent page. `isOutdated(by:)` also answers `false` for another coach than the sheet's
  (`fresh.id == coach.id`): the sheet stands above every page of the tab, and another coach's page says nothing
  of this one [`lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.isOutdated`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.sheetClosedUnsent`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.ledNowhere`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.message]` (2026-12-18, the
  fixes before the merge): a screen that an answer opens after a wait belongs to whoever asked, where they asked.
  Seven ways out of these models wait for the backend and then open a screen: the conversation from a coach's page
  (`CoachPageViewModel.message()`), from a session's page (`message()`), from a card of My sessions
  (`MySessionsViewModel.message(_:)`), from a card of the Coaching pane, for a booking and for a person (the two
  `CoachingDashboardViewModel.openChat(with:)`), from Home's next session (`HomeNextSessionViewModel.message(_:)`),
  and the schedule of a pack's coach (`MyPacksViewModel.book(_:)`). Until this date Home's alone asked both who the
  caller was and what they looked at; My sessions' and My packs' asked only whether the caller was still the one
  signed in; the others asked nothing. So an answer that came after a sign-out could leave a conversation or a page on
  the stack for whoever signed in next, and one that came after the caller had gone on was pushed over what they had
  opened meanwhile. Each now takes the caller's place before the wait (`places.stand()`: the user, the shell's
  generation, the tab and its stack, the pane of the Coaches root, the profile sheet up or down) and opens only while
  it still stands (`places.stillStands(_:orDrop:)`), through the one `PlaceKeeping` the composition root hands them
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). A guest starts nothing where the model asked
  for a caller before (`asked.userID != nil` on My sessions, My packs and Home). For the same caller what was started
  is not undone: the conversation stands in Chats, since the starter put it into Mine. `CoachPageViewModel`,
  `SessionPageViewModel` and `CoachingDashboardViewModel` hold `NoPlace` unless they are handed a keeper, and
  `NoPlace` answers that nothing stands: a model wired without the shell's keeper opens nothing and says so at
  warning. The two `Routes` and Home's model take the keeper with no default. Known and left: a sheet other than the
  profile's is no part of the place, so a conversation asked for before a sheet was raised is pushed under that sheet
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message`,
  `lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message`,
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.openChat(with:)`,
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.loadIfStale]` (2026-12-18, the
  fixes before the merge): the page reads once each time the app comes back to it from the background. What happens to
  a booking while the app is away reaches the page by no notice, and until this date a page left open across an
  absence kept the old booking, showed it and wrote on it. The app counts its stays (`AppStays`, told by the root view
  when the scene reaches the background; a scene that was only inactive kept its connection and counts nothing,
  [`../../../Core/Changes/EGM.md`](../../../Core/Changes/EGM.md)); the model reads the stay through `words.stay` and
  notes the stay the booking on screen was asked in (`shownInStay`, set by `put(_:askedIn:)`: at `init` the stay the
  page was made in (superseded the same day, after the last review: none at `init`, the opener's copy is unstamped;
  the entry so dated), for a read the stay it was sent in, for a write's answer the stay the write was sent in, for a
  booking handed back the stay it arrives in). `loadIfStale()` reads unless the booking is gone, or it is good for the
  counter's version and no older than the app's last return. A read is sent for an occasion, the counter's version in
  one stay (`Occasion`): `read(quietly:)` runs it in a task of the page's own, kept in `readsOut` under that occasion
  until it ends, and a call made for an occasion a read is out for waits for that one, the view's task and a write's
  read alike; one for another occasion is sent beside it. So a return costs one request however often the view's task
  runs, a restarted task takes no request down with it, and `retry()` starts nothing while any read is out. An answer
  is dropped when a write landed since it was sent, as before, and when it was asked in a stay before the one the
  booking on screen was asked in. `show(_:readFor:tellingTheLists:)` judges a read after a return against the copy
  from before it, as it judges the first read against the opener's copy: a booking that differs is news to the lists
  behind the page, which one recorded change tells them. A read that fails after a return is reported and leaves the
  old booking on screen with its old buttons; nothing reads again until the next occasion, and no write goes out on
  that copy (the next item) [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.read`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.show`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.put`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write(for:about:_:)]`
  (2026-12-18, the fixes before the merge): every write of the page is the caller's word on the booking as they saw
  it. Until this date only the cancel's question was held against the booking it named; a decline, an approval and the
  answers to a proposed time were sent on whatever the page held by then, so a yes could decline a time the caller
  never saw proposed, and a page that came back from the background wrote on a copy from before it. `write(for: asked,
  about: word)` runs one write at a time (`isWriting`, which also covers the read below; a call beside it answers
  `.unsent`) and asks the one rule, `words.standing(of: asked, about: word, in: self)` (`BookingWordGating`,
  [`../Interfaces/EGM.md`](../Interfaces/EGM.md); the page is the `BookingHolding`: `copy(of:)` is the booking on
  screen with `shownInStay`, none once the booking is gone or for another id, and `read(_:)` is the page's read,
  aloud). A copy older than the app's last return is read first; when that read fails, which it reported, nothing is
  sent (`.unsent`). A copy that no longer stands as `asked` did sends nothing (`.moved`): the same booking, status and
  start for a word about the booking, and the same proposal as well for a word about the proposed time
  (`Booking.standsAs(_:about:)`, [`../Models/EGM.md`](../Models/EGM.md)). Otherwise the writer is handed the page's
  copy, never `asked`; its answer takes the page (`.landed`), and without one the booking is read again quietly
  (`.refused`), as before. What `asked` is: for a question, the booking on screen when it was raised (`raise(_:)` sets
  `asked` beside `confirmation`, and `confirm(_:)` takes it once, so a second yes sends nothing); for the approval,
  the request the invitation's sheet was raised for (`inviting`, else the booking on screen); for Accept, which asks
  nothing first, the booking on screen at the tap. `confirm(_:)` still asks the page's clock for a decline and for the
  two questions about a proposed time (`offersAnswer`, `answersProposal`, `withdrawsProposal`), then sends through
  `send(_:on:_:)`, which writes one warning line when the booking moved behind the question; the approval and the
  accept write their own. A cancel that still stands as asked is sent, also past its start. One that moved clears
  `confirmation`, and the question is raised again only where `words.asksAgain(toCancel:after:at:)` says its words
  changed, a request that became a session. Where the session only moved in time the caller is told to look again,
  through the popup, and the page shows the new time, so a cancel of that is a new tap; where nothing is left to
  cancel the page already shows why. Until this date a moved session's question was put again word for word, which
  read as a tap that had not registered
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.raise`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.send(_:on:_:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.approve(message:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.acceptProposal`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.copy(of:)`].
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.copy(of:)]` (2026-12-18, after
  the last review of the fixes before the merge): the copy a page opens on is its opener's (a card of My sessions,
  Home's next session, a card of the Coaching pane), read by that list in a stay the page does not know, so it may be
  from before the app's last return. Stamped at `init` with the stay the page was made in, it passed for a copy of
  this stay, and a word given before the page's own read had answered was written on it. `shownInStay` is optional and
  `nil` until a read or a write of the page's own has answered (`put(_:askedIn:)`); `copy(of:)` hands the rule a
  `BookingCopy` with no stay, which is older than any ([`../Models/EGM.md`](../Models/EGM.md)), so the rule asks for
  the page's read first. A word given while the first read is out joins it (the same occasion in `readsOut`); where
  that read failed, the word repeats it, aloud; nothing is sent until one has answered, and then only on a booking
  that still stands as the caller saw it. `loadIfStale()` reads on the first appearance as before (a copy with no stay
  is older than the return), and no answer is dropped for the stay of an unstamped copy
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.shownInStay`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.readOnce(for:quietly:)`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.give]`
  (2026-12-18, the fixes before the merge): the coach's word on a card goes by the same rule. Until this date the
  pane's decline and cancel were judged by the clock alone and its approval by the list's copy as it stood at the tap,
  so a yes to the cancel's question cancelled a session that had moved to a time the client took behind the question,
  and after an absence the pane wrote on a list from before it. `give(_:while:_:)` is the one way: one word on a
  booking at a time (`busy`, from before the gate's look until the write ended; a second answers `.unsent`);
  `words.standing(of: asked, about: .booking, in: self)`, with the pane as the `BookingHolding`; then, on a copy that
  stands as asked, the clock (`canAnswer(now:)` for an approval and a decline, `canCancel(now:)` for a cancel, else
  `.unsent`) and the pane's `write(on:_:)`, which is handed the pane's copy. `approve(_:message:)`, `decline(_:)` and
  `cancel(_:)` are the coach's word on `asked`: the request the invitation's sheet was raised for, or the booking a
  question was raised over. One that moved is not written on: the approval and the decline write one warning line and
  report nothing, the pane showing how the booking stands; the cancel clears `cancelling` and, by
  `words.asksAgain(toCancel:after:at:)`, raises the question again on the booking as the pane now holds it only where
  its words changed. One the pane holds no more, or could not read after a return, sends nothing. The pane's copies
  carry the stay they were read in (`stamps`: the list's own, set when a list answer is kept, and a booking's own, set
  when a write's answer or a booking read again is put in place, `place(_:readIn:)`); nothing is read on a return for
  them, only a word asks. `read(_:)` is the one booking read again (`BookingReread`, `GET /api/bookings/{id}`, aloud,
  [`../Services/EGM.md`](../Services/EGM.md)): an answer equal to the pane's copy only becomes a copy of this stay;
  one that differs records a change, is kept for the coach's side (`answers?.keep(_:at:)`) and takes the copy's place,
  and the change has the pane's own list read again; a booking the backend no longer has records the change and stays
  as old as it was, so nothing is written on it, until that list read drops it; no answer changes nothing.
  `isStillToAnswer(_:)` reads the pane's copy (`copy(of:)`) and only decides whether the invitation's sheet closes
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.approve(_:message:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.decline`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.cancel`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.copy(of:)`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.read`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.place`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.paneLeft]`
  (2026-12-18, the fixes before the merge): what the pane presents goes with the pane. The root keeps this model
  across panes, and an item that outlived its presenter presented its sheet again, unasked, when the pane came back,
  or over a page a landing had put on it. `paneLeft()` clears `inviting`, `declining` and `cancelling`; the root calls
  it when another pane is selected and on every landing ([`../Views/EGM.md`](../Views/EGM.md)). The two questions
  about a pack are `CoachingPacksViewModel`'s and are not touched here.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-18, the fixes
  before the merge): the card's cancel goes by the same rule, over the bookings store. `cancel(_ asked:)` drops a
  second answer while one is out (`cancelling`, from before the gate's look until after the write) and asks
  `words.standing(of: asked, about: .booking, in: store)`: the store is the `BookingHolding`, its copies stamped with
  the stay they were read in ([`../State/EGM.md`](../State/EGM.md)). A copy from before the app's last return is read
  first; one that stands as asked is cancelled through the writer, also past its start; one the store holds no more,
  or could not read, sends nothing; one that moved clears `confirmation` and is asked about again only where the
  question's words changed (`words.asksAgain(toCancel:after:at:)`), a request that became a session, while a session
  that only moved in time is told through the popup and shows on its card. Until this date a booking the store did not
  list was cancelled on the question's own copy, a copy read before an absence was written on, and a session that
  moved was asked about again in the same words
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.askToCancel`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.finish]` (2026-12-18, the fixes before
  the merge): each of the end's two ways leads where it says. `onDone` led to the Coaching pane at the submit, but the
  end stands for as long as the new coach leaves it, and a link or a notice may land under the flow meanwhile; until
  this date the first way then left onto whatever stood there, and the second pushed the schedule over it.
  `finish(.coaching)` calls `onCoaching()` and `finish(.schedule)` calls `onSchedule()`, still only from the end and
  once. The composition root passes `navigation.showCoachesRootUnlessShown(.coaching)`, which leaves a landing that
  still stands as it is, and `navigation.showCoaches(.coaching, pushing: CoachingDestination.schedule)`
  (`lily/App/AppDependencies+CoachDoors.swift:AppDependencies.makeCoachWizardModel`). Known and left: the schedule's
  way always lands anew, so the root is made again under the flow as it leaves; that motion is owed a film.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-18, the fixes before the merge): a request is one tap's. Three things were wrong. A second request could be
  begun while the first was out with its sheet lowered for another screen. A caller whose packs had not answered
  (their quiet read beside the page failed) was asked for the price of a session their pack would have given. And a
  request found under its id as a booking that had ended (declined or cancelled since, the answer never seen here)
  said "Request sent". Now `beginRequest()` also needs `!isRequesting`, and while the page's request is out with its
  sheet down (`awaitsItsRequest`: `isRequesting && request == nil`) the bar's Continue is off and says why
  ([`../Views/EGM.md`](../Views/EGM.md)). `submitRequest()` notes the request that was tapped, sets `isRequesting`,
  which is what the sheet locks its Cancel and its swipe on, and waits on `paysAsShown()`; only when that holds, the
  request on the sheet is still the one tapped (`request.id`) and its note is within the limit, does anything go out.
  Otherwise `isRequesting` is cleared and the host is told the request came to nothing (`sheet.cameToNothing(_:)`)
  (since the same day, after the last review, a request whose sheet went down during the wait is also told to the
  caller; the entry so dated), so a sheet that yielded meanwhile waits for no answer of it, and a request that came to
  stand on a sheet raised during the wait is not sent on a tap it never had. `paysAsShown()` answers `true` at once
  where the page reads no packs or the caller's side has answered in this launch (`packs.hasLoaded(as: .booker)`).
  Else it reads the packs, aloud (`packs.reload(as: .booker)`, counted in `packReadsOut`, so `awaitsPacks` holds
  meanwhile): without an answer nothing is sent, with one warning line, the failure having been told; with one the
  request is held to the packs (`holdRequestToPacks()`, which unlike `settleRequestPack()` runs while `isRequesting`),
  and the answer is whether the request still names the pack it named at the tap. (Since the same day, after the last
  review: only of the request that was shown as the read began; one whose sheet went down meanwhile answers `true`,
  and its sender says what became of it.) One that now takes the session from a pack is not sent on a tap made before
  the sheet said so, and the sheet stands with the pack and its switch for the next tap. One sending (`send(_:)`) is
  the writer's answer or, where that is `nil`, the caller's booking under the request's `clientBookingId`. A booking
  in hand that holds no time any more (`Booking.holdsTime(now:)`) is no request sent: one info line, the request as it
  stands by then (`asItStands(_:)`: what was typed meanwhile is in it) is given an id of its own
  (`BookingRequest.askedAnew()`), put back where it stands (`carryOn(as:)`: on its sheet, or kept for the next
  Continue) and sent once more. With a booking the page goes on as before, calling `sheet.leadOn(with:of:)` where its
  sheet is down; without one it tells the host the request came to nothing and then, as before, reads the caller's
  packs again where the request named one, else holds it to them. `requestLedNowhere(after:)` clears the choice only
  while it is still the start that was asked for. Known and left: packs read earlier in this launch and made stale
  since, whose quiet read fails, still let a request go out at the price; and an id reused with other details whose
  booking has ended still raises the popup of a request already sent before it is asked anew
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.beginRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.awaitsItsRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysAsShown`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.holdRequestToPacks`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere(after:)`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestToSend(for:)]`
  (2026-12-18, after the last review of the fixes before the merge): a Send whose sheet was lowered for another screen
  while it waited on the packs is not sent, and says so. Such a request was dropped without a word: the caller had
  tapped Send, the sheet was gone, and nothing told them that nothing went out. `requestToSend(for: submitted)`,
  private, answers what `submitRequest()` sends, or `nil`: once `paysAsShown()` holds, the request still standing on
  the sheet under the id that was tapped, with its note within the limit. Where no such request stands (the sheet went
  down for a screen shown under it, or because the grid showed its start taken) it logs one warning and reports
  `AppError.bookingRequestFailed` ("Couldn't send your request") to the shared popup. `submitRequest()` then clears
  `isRequesting`, so `awaitsItsRequest` no longer holds and the bar's "Your request is still being sent" goes at that
  moment, and tells the host the request came to nothing; the request is kept for the next Continue on the same
  session (`lastRequest`). `paysAsShown()` notes the request shown as its read begins and judges the pack of that one
  alone: a request whose sheet went down during the read has nothing shown to differ from, whatever it was paid from,
  so the word that it was not sent is its sender's in every case. `PackRequestViewModel.isOut` (`isRequesting`) is
  what the sheet's host asks of a form that yields ([`../State/EGM.md`](../State/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysAsShown`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.isOut`].
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]` (2026-12-18, the fixes
  before the merge): a pack found approved asks for nothing. A kept id taken up on a later sheet while the caller's
  packs were unread could find its pack approved since, and the sheet then said "Request sent" over a pack nobody had
  asked for on that tap. The pack in hand after a sending is told apart by `SessionPack.canWithdraw(as: .booker)`: one
  that still waits for the coach is the request that went through, as before; any other that has not ended is the
  caller's already. Either way the id is spent, `sent` is the pack and the sheet's host is told the same way
  (`sheet.say(_:of:)`); the sheet's page says which it is, with what the pack has left and a button that names My
  packs ([`../Views/EGM.md`](../Views/EGM.md)), and the caller is led on as for a request. Nothing more is sent on
  that tap: whoever wants another pack of the kind asks on a new sheet, which the ledger gives a new id. A `submit()`
  that ends with no pack in hand, or with an ended one, tells the host the request came to nothing
  (`sheet.cameToNothing(self)`), so a sheet that yielded while it was out waits for no answer of it.
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.add(_:)]` (2026-12-22, photos): takes as
  many of the picked pictures as there are places left, in the order picked, and no more; each becomes a pending
  tile at once. Uploads run one at a time in that order, and a second call while one runs leaves the work to it.
  A picture is prepared once as a coach's photo, uncut (`PhotoSpec.coachPhoto`), its small copy becoming the
  tile's preview, and its files are kept for another try. It is sent with the writer's ticket (`PhotoSender`), the
  tile's share following the upload; a share that lands after the upload ended changes nothing. On the coach's
  own page the upload is then added to the coach: when it lands, the photo is kept for the loader under its new
  addresses, the tile goes and the stored photo stands in its place; when it does not, the store told why and
  the refusal decides what becomes of the tile (`settle(_:after:)`, below). A tile given up while its picture
  went up adds nothing and keeps no upload id behind. A tile given up while its picture was still being prepared takes the prepared files with
  it: they are discarded as soon as the preparer answers, the step ends as a cancellation, and nothing is
  uploaded
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.drain`, `CoachPhotosModel.send`,
  `CoachPhotosModel.files(for:)`, `CoachPhotosModel.note(_:for:)`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.send]` (2026-12-22, photos): a
  failure of the prepare, the ticket or the upload is logged and reported, and the tile is `failed`, offering
  another try with the same files; a picture the device cannot read (`.photo(.notAPicture)`) has nothing to try
  again with, and its tile goes. A cancelled upload is told to nobody; its tile offers another try and the queue
  moves on. A failure that finds its tile given up meanwhile is told to nobody and logged by nobody. A failed add
  was reported by the writer. `retry(_:)` acts only on a `failed` tile; `discard(_:)`
  drops a tile that is not stored, with its picture, its files and its upload's id
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.retry(_:)`, `CoachPhotosModel.discard(_:)`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.settle(_:after:)]` (2026-12-22,
  photos): what becomes of a tile whose add was refused. Where the coach can hold no more or takes no photos
  (`.photo(.limitReached)`, `.photo(.disabled)`) another try has nothing to gain and the tile goes. Where the
  answer never came or the write may be tried again as it is (`.network`, `.photo(.updateFailed)`,
  `.photo(.uploadFailed)`, `.rateLimited`, `.tryAgain`) the tile is `failed` and the upload stands: its id is
  kept by tile until the picture is stored, so another try sends the add alone under the same id and the picture
  never goes up twice. Any other refusal (`.photo(.notFound)` among them) spent the upload: the tile is `failed`
  and another try uploads anew under a new ticket, with the files prepared the first time
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.upload(_:for:)`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.abandon()]` (2026-12-22, photos): gives
  up everything on its way, tiles, pictures, files and upload ids, and the order shown; an upload still out ends
  alone and finds its tile gone. `sessionDidEnd()` is `abandon()`: what is on its way belongs to the caller who
  picked it and never joins the next caller's coach. The stored photos are the own-coach store's and go with it.
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.stored]` (2026-12-22, photos): the
  coach's photos off the store, in their order; none where adding is deferred, since there is no coach. While an
  order's write is out the order asked for is shown, so the tiles do not jump back before it answers, and they
  go back if it fails. `count` is the stored photos and the pending tiles together, `placesLeft` what the limit
  leaves, never below zero. `makeCover(_:)` moves a photo before the first; `move(_:before:)` puts one stored
  photo where another stands, the rest closing up, and writes the whole order; `step(_:by:)` moves one a place
  towards the start (`-1`) or the end (`1`) through `move`, and does nothing past either end: how the order is
  changed without carrying a tile; `remove(_:)` removes one. Only one order or removal is out at a time: another
  asked meanwhile does nothing. The order is also held while a picture is landing (`holdsOrder` is `isWriting ||
  isUploading`), since a landing changes the set an order must name; a removal waits only for a write.
  `makePendingCover(_:)` is the
  flow's, where nothing is stored: the picture that will be added first, and so be the cover
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.move(_:before:)`,
  `CoachPhotosModel.step(_:by:)`, `CoachPhotosModel.holdsOrder`,
  `CoachPhotosModel.makeCover(_:)`, `CoachPhotosModel.remove(_:)`, `CoachPhotosModel.makePendingCover(_:)`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.addReady()]` (2026-12-22, photos): the
  flow's last word once the coach is stored. Every ready picture is added, in order and quietly, and kept for the
  loader as it lands; a picture still uploading or failed counts as one that did not land. Every tile is then
  dropped with its files, since the flow is over. It answers whether all of them landed; when not, the lot is
  told once (`.photo(.notAllAdded)`, which says where to add them later) and no picture's failure by itself. With
  `defersAdding` an upload stops at `ready` and nothing is added before this call
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.defersAdding`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.standInPick]` (2026-12-22, photos): asks
  the root's stand-in for another picture at every read, so it is read at the tap and never while drawing; `nil`
  outside a mock run with `-mock-attachment-picker`. `offersCamera` is `CameraPicker.isAvailable`.
  `reportFailedPick()` reports `.photo(.notAPicture)` for a pick whose bytes never came.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.canSubmit]` (2026-12-22, photos): also
  false while a picture of the flow is still going up, since the coach would be stored without it; a failed tile
  does not hold the flow back. `isSubmitting` is also true while the flow's pictures are added. The photos step
  owns no issue, but `allowsNext(from: .photos)` is false while a picture is still going up: the step is left
  once its pictures are up, and the last look sends them with the coach. `submit()`, once the coach is stored and
  before the end is
  pushed, adds the flow's pictures (`photos.addReady()`); the coach stands whatever becomes of them, and the flow
  goes on to its end and calls `onDone` either way. A flow without pending pictures, or without a photos model,
  adds nothing. A flow that ends without storing a coach gives its pictures up (`photos.abandon()`): when the
  caller turned out to be a coach already, and when the flow is closed before its end (`noteClosed()`)
  [`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit`,
  `CoachWizardModel.addPhotos`, `CoachWizardModel.isSubmitting`, `CoachWizardModel.allowsNext(from:)`,
  `CoachWizardModel.noteClosed()`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReportPhotos]` (2026-12-22,
  photos): a photo may be reported by anyone signed in but the coach: true with a caller who is not the page's
  coach, false for a guest and on the caller's own page. It does not ask whether the coach has photos.
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.avatarReportTarget]`
  (2026-12-22, the follow-up; `canReportAvatar` until its review): the photo in the coach's circle is their
  profile photo, reported by the same people while there is one. It answers `ReportTarget.avatar(of: coachID)`,
  the person's id ([Groups Models](../../Groups/Models/EGM.md)), where `canReportPhotos && coach?.avatar !=
  nil`, and `nil` otherwise. So a guest is offered nothing, the coach does not report their own, and a circle
  that shows initials (no photo, or no coach read yet) has nothing to report. The view model names the target;
  the view only raises the sheet for it.

- **2026-12-24.** `CoachProfileEditor.saveName` logs a refused rename at warning when it is `.rateLimited`,
  else at error [`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.saveName`];
  `CoachPhotosModel.settle(_:after:)` keeps the upload after `.tryAgainLater` as after `.tryAgain`.
- `canReport` since 2026-12-25 (superseding the entry that compares `authorId`): signed in
  (`identity.currentUserID != nil`) and the review is not the caller's (`!review.isMine`), in both view models
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport`,
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.canReport`].

- **2026-12-25.** The coach's grid, `canToggle` and `changedDates` read `shownSchedule`: the week's answer with
  its pending edits over it. A tap or a reset draws an edit and queues its write; a read replaces the answer
  and calls off the edits that no longer stand on it; a write is sent only while its epoch is current and its
  edit is still held; a landed write's date joins the answer, any other outcome only removes the edit. A tap
  on a week that is not current asks for its read without waiting for it and changes nothing.
- **2026-12-25.** `startsVersion` is `changes.version + stay()`; kept weeks are stamped with it and held against it,
  so they are stale after a change to coaches and after the app was in the background. `select(_:)`,
  `beginRequest()` and `propose()` take no start that fails `CoachSlot.canBeAskedFor(_:at: now())`; each then
  logs one info line ("came too close") and reloads.

- **2026-12-26.** `CoachReviewsViewModel.loadMore` follows a page that added no review while it names a next one,
  `AppConfig.Coaches.reviewPagesPerAsk` requests at most in one ask; a short page that added something ends
  the ask and keeps its cursor for the last card [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore()`].
  `CoachPageViewModel.reviewsDestination` is offered when the first page named a next one or the count exceeds
  what is shown [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsDestination`].
- **2026-12-26.** `CoachListViewModel` notes the start a page read (`replace(_:)`) and applies it to a list answered
  within the minute; `clear()` forgets every read [`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.replace(_:)`].

## Side Effects

- `[lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad]`:
  `repository.coaches(near:type:)`; `filterStore.load()` and `snapshots.load` in `init`, `filterStore.save` on
  every `updateFilter`, `snapshots.save` on every kept answer and every `replace`; `cache.store` of the snapshot's coaches in
  `init` and of every kept answer (2026-12-10);
  `locationService.currentLocation()` per `loadUserLocation`; a `HeadStart` sleeping at most
  `AppConfig.Location.firstFixWait` on the injected `sleep`; `errorCenter.report` on a failed load. Logs:
  `.coaches` info "Loaded N coaches; with position: ..., sport: ..." (flags, never the sport or the position),
  error "Loading coaches failed: <error>", debug "Loading coaches cancelled" and "Coach filter changed; active:
  ..., visible: N"; `.cache` debug for every skip, reload, dropped answer and "Coach <id> replaced on Find"
  ("Coaches need no reload", "Coaches are stale (<reason>); reloading", "Coaches changed while loading; reloading",
  "Coaches answered for a caller who signed out; dropped"). The query and the filter's criteria are never logged.
  Since 2026-12-07 (slice Y6a) one unstructured `Task` per run of loads, held in `loadRun`, holding the model
  weakly, cancelled by `clear()`
  [`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load`].
- `[lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load]`: `repository.coach(id:)`
  and `repository.reviews(coachID:cursor: nil)` on every call until the coach is gone; `onChange(coach)` after a
  read (the composition root passes Find's `replace`); since 2026-12-10 `cache.coach(id:)` on every read of
  `coach` while the page has no copy of its own and the opener gave none (`load()` itself no longer asks the
  cache), `cache.store` after a read and `cache.remove(id:)` when the coach
  is gone; `changes.recordChange()` when the coach is gone, once per
  instance; `errorCenter.report` as above; `recorder.record(.coachViewed(coachID:at:))` once, after the first read
  that answered a coach who is not the caller; `conversations.start(with: coachID)` from `message()` and, with
  a conversation, `onConversation(_:)` (2026-12-11, Phase 2: the composition root pushes the chat on the
  Coaches path, [`../../../App/EGM.md`](../../../App/EGM.md); until then the view pushed it by item). No
  request at all once the coach is gone. Logs under `.coaches`: info "Coach <id> opened" once and "Loaded
  coach <id>", warning
  (2026-12-07, slice Y6a) "Coach <id> is gone; the page closes", error "Loading coach <id> failed: <error>" (any
  other failure) and "Loading reviews of coach <id> failed: <error>". Since 2026-12-10, for a page opened
  without the opener's copy, one line under `.cache` at debug beside "opened": "Coach <id> opens on the cached
  coach", or "Coach <id> opens with no cached coach; header known: <true|false>"
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.logOpenOnce`]. Since 2026-12-07 (slice Y5) `sessionToReview`
  reads the bookings store (`bookings.bookingToReview(coachID:)`) and `canReport(_:)` the identity, each on every
  access; neither asks the backend, writes or logs. Since 2026-12-11 (Phase 2) `shareLink` builds the link in
  memory on every read (`CoachShareLink(coachID:).url`) and asks, writes and logs nothing
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.shareLink`].
- `[lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore]`:
  `repository.reviews(coachID:cursor:)` per page and per refresh; `errorCenter.report` on a failure. Logs under
  `.coaches`: debug "Reviews page appended for coach <id>: N reviews" and "Reviews of coach <id> refreshed: N
  reviews", error "Paging the reviews of coach <id> failed: <error>" and "Refreshing the reviews of coach <id>
  failed: <error>". Since 2026-12-07 (slice Y5) a refresh also asks `repository.coach(id:)`, beside the first page,
  and `refreshIfStale()` asks for both only when the counter moved; the view model reads `changes.version` and
  records no change itself
  [`lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refresh`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.load]` (2026-12-07,
  slice Y3): `repository.slots(coachID:offerID:from:days:)` for a pair without a good answer;
  `errorCenter.report` on a failed read; `writer.request(_:)` from `submitRequest()`, which sends the request,
  reports a refusal, puts the booking into the caller's bookings and records the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); a read of `bookings.booking(id:)` when the writer
  answered `nil`; `onBooked(booking)`, once per page (the composition root passes
  `navigation.showCoaches(.mySessions)`, [`../../../App/EGM.md`](../../../App/EGM.md)): since 2026-12-11
  (Phase 2) when the sheet that says the request was sent closes, or at once where the sheet had closed under
  the request; until then as soon as the booking was in hand (since 2026-12-14 never under a sheet that is
  still up: one turn after the view's word that the sheet has gone, or at once where it had gone already).
  (Superseded 2026-12-16, the improvements round: the page runs no `onBooked`. It calls `sheet.raise(_:on:)`,
  `sheet.takeDown(_:)`, `sheet.say(_:of:on:)` or `sheet.leadOn(with:)`, and the sheet's host leads on; the
  bullet of that date at the end of this section.)
  It reads
  `changes.version` and records no change itself. Logs under `.coaches`: info "Schedule of coach <id> opened"
  once per instance, however often the view's task restarts, "Loaded N starts of coach <id>, offer <id>, week
  of <date>" and "The chosen start of coach <id> is no longer free; the choice is dropped"; error "Loading
  starts of coach <id>, offer <id>, week of <date> failed: <error>". The note is never logged. Since 2026-12-07
  (slice Y5): `repository.coach(id:)` before the starts whenever the counter moved since the coach was read, and
  no request at all once a request went through (from a `load()` started after it; one that was already out
  finishes its reads); two more lines under `.coaches`: warning "Reading coach <id>
  again for the schedule failed: <error>" and info "Offer <id> of coach <id> changed; the choice is dropped"
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readCoach`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.adopt`]. Since
  2026-12-07 (slice Y6a): one more `repository.coach(id:)` and at most one more
  `repository.slots(coachID:offerID:from:days:)` per `load()` after a read of the starts refused as
  `OFFER_NOT_FOUND` or `COACH_NOT_FOUND`; `errorCenter.report(AppError.coachNotFound)` when that read, or the
  one a moved counter earned, finds the coach gone, and no report for a coach who paused; no request at all
  once the page closed; three more lines under `.coaches`, all at warning: "Starts of coach <id>, offer <id>
  refused (<error>); reading the coach again", "Coach <id> takes no bookings any more; the schedule closes" and
  "Coach <id> is gone; the schedule closes"
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.readStarts` (gone by 2026-12-15)]
  (`readStarts` is `readShown(_:recovering:)` in the `+Starts` file since 2026-12-13, when the requests of
  one `load()` became up to three of the starts beside the coach's: the week on screen, with the week after
  it where one request holds both, the week of a choice made a page away, and the week the pages lead on to;
  what each costs and logs is the corrections round's bullet at the end of this section). Since
  2026-12-11 (Phase 2): one `RequestSentModel` for a request that went through with its sheet up, made with
  the page's `messaging` (the composition root passes `makeSessionMessenger()`), `logger` and `now`; the page
  itself sends no message. Three more lines under `.coaches`, all at info: "Request <id> went through; its
  sheet says so", "Request <id> went through after its sheet closed; leading on" and "The sent page of
  request <id> closed; leading on", the last two each with `onBooked` (superseded 2026-12-14: the two read
  "Request <id> went through after its sheet closed" and "The sent page of request <id> closed", neither runs
  `onBooked` under a sheet that still stands, and a fourth info line, "The sheet of request <id> has gone;
  leading on", is written by `requestSheetGone()` with the `onBooked` it defers)
  (superseded 2026-12-16, the improvements round: of these the page writes only "Request <id> went through; its
  sheet says so"; the others are the host's, reworded, [`../State/EGM.md`](../State/EGM.md); and a new info
  line, "The request made of coach <id> led nowhere; the schedule stands again", is `requestLedNowhere()`'s)
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetClosed`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-07):
  `writer.cancel(_:)`, which reports a failure and keeps the store right either way; `store.reload()` from
  `reload()`; reads of `store.bookings` and `store.listState`; since 2026-12-10
  `preloader.preload(coachesOf:)` from `preloadCoaches()`, which returns at once and logs nothing here. One log line, under `.coaches` at debug: "Booking
  <id> was not cancelled; the row stays as the store has it". It reports no error itself. Since 2026-12-11,
  through `routes`: `navigation.pushOnCoaches(SessionDestination(booking:role:))` from `open(_:)`;
  `messaging.conversation(for:as:)` from `message(_:)`, which starts the direct conversation through its
  starter, reports a failure and logs the open ([`../Services/EGM.md`](../Services/EGM.md)), and then
  `navigation.pushOnCoaches(ChatDestination(group:))`; reads of `identity.currentUserID` before and after the
  start; one more log line, under `.cache` at debug: "The conversation with a session's coach for a previous
  caller dropped" (`IdentityProvider.isStillCaller`). It records no change
  [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message`].
  (Superseded in part 2026-12-18, the fixes before the merge: the model reads no identity; `routes.places.stand()` and
  `stillStands(_:orDrop:)` stand around the start, the line about a conversation that was dropped is the keeper's, and
  a cancel first asks `words.standing(of:about:in:)` over the store. The item of that date at the end of this
  section.)
- `[lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post]` (2026-12-07, slice
  Y5): `writer.review(_:_:)`, which posts the review, reads the booking back after a lost answer and after a
  refusal a stale screen earned, reports a failure, puts the booking into the caller's bookings and so records
  the change, and logs the post ([`../Implementations/EGM.md`](../Implementations/EGM.md)); a read of
  `bookings.booking(id:)` after a post that did not land; `now()` per read of `sessionLine`. It records no
  change and reports no error itself. One log line, under `.coaches` at info: "Booking <id> can no longer be
  reviewed; the review sheet closes". The stars, the tags and the text are never logged here.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save]` (2026-12-07, slice Y4):
  `store.save(_:)` from a coach's `save()` and `apply(_:)`, which sends `PUT /api/me/coach`, reads a lost answer
  back, reports a failure, keeps the coach, records the change on the coach-changes counter and logs the save
  ([`../State/EGM.md`](../State/EGM.md)); since 2026-12-07 (slice Y6a) `store.create(_:after:)` (`create(_:)`
  until slice Y7) from a new editor's `save()`, which reads the own coach (`GET /api/me/coach`), then, for a
  caller who is no coach, runs the editor's rename and only then does the same; `store.loadIfStale()` from
  a coach's `prepare()`; `locationService.currentLocation()` from a new editor's `prepare()`, at most once per
  call; `geocoder.suggestions(for:near:)` per `placeSuggestions(for:)`; `currencyCode()` per `offerDraft(id:)`; a
  read of `store.coach` in `init` and after a coach's `prepare()` (and, until it was removed in slice Y7, per
  `storedCoach`). Since 2026-12-08 (slice
  Y7), through `names` ([`../../Profile/State/EGM.md`](../../Profile/State/EGM.md)): `names.loadIfNeeded()` per
  `prepare()`, which reads the profile (`GET /api/profile`) only when it is not loaded for the caller;
  `names.rename(to:)` from `save()`, at most once per call and only when the profile does not hold the typed
  name (a new editor's only after the store's read answered "no coach": none for a caller who is a coach
  already or whose coach could not be read), which writes the display name (`PUT /api/profile`), keeps the
  profile and its snapshot and tells whoever listens for a rename; `names.noteNameIsUnset()` after a write
  the store answered `.nameRequired`,
  from `save()` and `apply(_:)` alike, which sets a profile that held a name, and its snapshot, to the default
  name without a request; a read of `names.chosenName` in `init`, per fill, per adopted coach and per `save()`.
  It records no change. It reports one error itself, the failed rename (`errorCenter.report`), which no store
  stands behind; every other failure is the store's to report. Two log lines: under `.location` at debug, from
  a new editor's `prepare()`, "No position for the new coach; the spot is set on the map" or "New coach proposed
  at the user's position"; under `.coaches` at error, since slice Y7, "Coach name update failed: <error>" from
  a rename that threw anything but a cancellation. Nothing of the draft is logged: the error line carries the
  error, never the name.
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit]` (2026-12-07, slice Y4):
  `editor.save()`, with the effects above, and `onDone(coach)` once the coach is stored (the composition root
  passes `navigation.showCoaches(.coaching)`, [`../../../App/EGM.md`](../../../App/EGM.md)); `editor.prepare()`
  from `prepare()`. Since 2026-12-11: `onSchedule()` from `finish(.schedule)`, at most once (the composition
  root passes `navigation.pushOnCoaches(CoachingDestination.schedule)`, the schedule over the pane `onDone` led
  to);
  (superseded 2026-12-18, the fixes before the merge: `finish(.coaching)` runs `onCoaching()`, for which the root
  passes `navigation.showCoachesRootUnlessShown(.coaching)`, and for `onSchedule` it passes
  `navigation.showCoaches(.coaching, pushing: CoachingDestination.schedule)`; each at most once)
  a read of `notifications?.authorization` per `offersNotifications` and
  `notificationsNeedSystemSettings`, which asks the system for nothing; `editor.draft.preview(at:)` per
  `preview(at:)`, which builds a coach in memory and sends nothing. Logs under `.coaches`: info "Coach wizard
  begun" from `init`, "Coach wizard submitted", since 2026-12-11 "Coach wizard left for <exit>" from
  `finish(_:)` (`coaching` or `schedule`), once, and,
  from `noteClosed()`, "Coach wizard abandoned", once and never after a submit that landed or that found the
  caller a coach already; warning (2026-12-07, slice Y6a) "Coach wizard closed: the caller is a coach already",
  with `onDone(coach)` of the `.existing` outcome; warning (2026-12-08, slice Y7) "Coach wizard sent back to
  the name: the backend asks for one first", with the path set to the about step; debug "Coach wizard refused
  Next: <issue>" with the
  issue's case name, never what was typed. The typed drafts of slice Y6b are kept in memory only and never
  logged. Since 2026-12-11 (Phase 2) the stored coach is kept in memory (`storedCoach`) and `shareLink` builds
  its link per read; nothing is asked or logged for either, and the meeting point, like the rest of the
  draft, is never logged.
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.readOnce]`
  (2026-12-07, slice Y4; `load` until 2026-12-11): `repository.bookings(as: .coach)` per request, one or two
  per run of reads and one run at a time; `store.reload()` when the backend answers
  `.coachNotFound`; `errorCenter.report` on a failed read made for the pane, at once, and on one made for the
  title once the pane is looked at; `writer.approve(_:message:)` (`writer.approve(_:)` until 2026-12-11
  (Phase 2); the message is the coach's from the invitation's sheet, or `nil`), `writer.decline(_:)`
  and `writer.cancel(_:)`, which send the write, report a refusal and record the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); since 2026-12-11
  `messaging.conversation(for:as:)` from `openChat(with:)` (`conversations.start(with:)` until then), which
  starts the direct conversation through its starter and logs the open
  ([`../Services/EGM.md`](../Services/EGM.md)), and since 2026-12-13 `messaging.conversation(with:)` from the
  `openChat(with:)` of a person, the same start with the log naming the card of that user,
  and, with a conversation, `onConversation(_:)` (the composition root pushes the chat on the Coaches path,
  [`../../../App/EGM.md`](../../../App/EGM.md)); reads of `store.coach` for the rating, the pause and, since
  2026-12-11, the pane's clock. It reads
  `changes.version` and records no change itself.
  (Superseded 2026-12-18, the fixes before the merge: the one booking read again for the coach's word, `read(_:)`,
  records a change when its answer differs from the pane's copy or the booking is gone; the item of that date at the
  end of this section.)
  Since 2026-12-11 one unstructured `Task` per run of reads,
  the `SingleFlight`'s, which holds the view model for its length. Logs under `.coaches`: info "Loaded N
  bookings of the caller's
  coach", warning "The caller's coach is gone; reading the own coach again", error "Loading the coach's bookings
  failed: <error>", debug "Booking <id> was not changed; the coach's list is read again"; under `.cache` at debug
  "The coach's bookings for a previous caller dropped" (`IdentityProvider.isStillCaller`) and, since
  2026-12-11, one line per look at the list, "Not retrying the coach's bookings yet: a load failed recently",
  "Reusing the coach's bookings: fresh" or "Reloading the coach's bookings: <reason>", and "Coaches changed
  while the coach's bookings were out; reading once more" before a run's second request. The note of a request
  and the booker's name are never logged. Since 2026-12-11 (Phase 2): `inviting` is set by `askToApprove(_:)`
  and cleared by `approve(_:message:)`, which raises and lowers the invitation's sheet
  ([`../Views/EGM.md`](../Views/EGM.md)); a read of `messaging.offersChat(for:as:)` per `askToApprove(_:)`
  and of `store.coach` per `ownCoach`. No log line of this type's own for an approval: the writer logs it,
  and the message is never logged here
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.askToApprove`].
  Since 2026-12-12 (Phase 3): a read of `answers.answer(to:after:)` per booking of the list on every read
  of `bookings`, for a pane that was given `answers`; it asks the backend for nothing, and the pane writes
  nothing into the ledger itself (the writer does, [`../Implementations/EGM.md`](../Implementations/EGM.md)).
  `waitingCount(at:)` and the agenda's `proposals` and `recent` are computed from what is held, with no
  request. The pane sends no write about a proposed time or the notes. "Loaded N bookings of the caller's
  coach" counts the answer just read. No new log line
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.bookings`].
- `[lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.load]` (2026-12-07,
  slice Y4): `repository.schedule(from:days:)` for a week without a good answer, on a reload, after a write that
  failed and after a reset; `errorCenter.report` on a failed read; `store.setHours(_:on:)` per toggled half hour
  and `store.resetHours(on:)` per date a reset returns, each of which sends the write, reads a lost answer back,
  reports a failure and records the change ([`../State/EGM.md`](../State/EGM.md)); `onOpenRequest(booking)` from a
  tap on a requested half hour and, since 2026-12-12 (Phase 3), on a half hour a proposed new time holds
  (the composition root passes `navigation.showCoaches(.coaching)`); a read of
  `store.coach` for the zone to ask in and, in a reset, for the general hours shown meanwhile. Since 2026-12-07
  (slice Y6a) one unstructured `Task` per read the view asks for and per write (it was per write), which waits
  for the one asked before it; the read after a failed write or a reset shares its write's task; the work it runs
  holds the view model weakly, and a write queued behind one that failed is not sent.
  It reads `changes.version` and records no change itself. Logs under `.coaches`: info "The coach's schedule
  opened" once per instance, however often the view's task restarts, and "Loaded the coach's schedule, week of
  <date> (N bookings)"; error "Loading the coach's schedule, week of <date>, failed: <error>".
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.read]` (2026-12-11):
  `repository.booking(id:)` (`GET /api/bookings/{id}`) on the first appearance, once per change to anything of
  coaches after that, per `retry()` and after a write without an answer; no request once the booking is gone
  and none for a guest; `errorCenter.report` on a failed read that is not the quiet one; `writer.cancel(_:)`,
  `writer.approve(_:message:)` (`writer.approve(_:)` until 2026-12-11 (Phase 2); the message is the coach's
  from the invitation's sheet, or `nil`) and `writer.decline(_:)`, which send the write, report a refusal,
  keep the caller's
  bookings right and record the change ([`../Implementations/EGM.md`](../Implementations/EGM.md));
  `messaging.conversation(for:as:)` from `message()`, which starts the direct conversation through its starter
  and logs the open ([`../Services/EGM.md`](../Services/EGM.md)), and, with a conversation,
  `onConversation(_:)` (2026-12-11, Phase 2: the composition root pushes the chat on the Coaches path,
  [`../../../App/EGM.md`](../../../App/EGM.md); until then the view pushed it by item); reads of
  `identity.currentUserID` for the
  side and around every read. It reads `changes.version` and records a change itself (`changes.recordChange()`),
  at most twice per instance: once when its first read finds the booking moved since the copy it opened on,
  once when the booking is gone
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.show`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.markGone`]. No timer and no
  spawned task: the minute the page is drawn at is its view's.
  (Superseded 2026-12-18, the fixes before the merge: one unstructured `Task` per read, the page's own; one more read
  per return of the app from the background, which may record the change of a booking that moved meanwhile; and the
  debug line of a dropped answer reads "was read before what is on screen". The item of that date at the end of this
  section.)
  Logs under `.coaches`: info "Session <id>
  opened as the <role>, booking known: <true|false>" once per instance, however often the view's task
  restarts, and "Loaded booking <id>"; warning "Booking <id> is gone; its page says so"; error "Loading booking
  <id> failed: <error>"; debug "Booking <id> was read before a write landed; the answer is dropped" and
  "Booking <id> was not changed; the session is read again"; under `.cache` at debug "Booking <id> moved behind
  its page; sibling screens invalidated" and "Session answer for a previous caller dropped"
  (`IdentityProvider.isStillCaller`). The note, the names and the place are never logged
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.logOpenOnce`]. Since
  2026-12-11 (Phase 2): `inviting` is set by `askToApprove()` and cleared by `approve(message:)`, which raises
  and lowers the invitation's sheet ([`../Views/EGM.md`](../Views/EGM.md)); a read of
  `messaging.offersChat(for:as:)` per `askToApprove()`. No log line of this type's own for an approval or
  for a conversation handed on: the writer and the messenger log theirs. The coach's message and the meeting
  point are never logged
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.askToApprove`]. Since
  2026-12-12 (Phase 3): `writer.acceptProposal(_:)`, `writer.declineProposal(_:)` and
  `writer.withdrawProposal(_:)`, each through `write`, which send the write (`POST
  /api/bookings/{id}/proposal/accept` and `/proposal/decline`, each with the proposal's id, and `DELETE
  /api/bookings/{id}/proposal`), read back after a lost answer and after a refusal a stale page earned,
  report a failure, keep the caller's bookings or the coach's side right and record the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `onNewTime(_:)` per `pickNewTime()` that leads
  on (the composition root pushes the destination on the Coaches path); `confirmation` is set by
  `askToDeclineProposal()` and `askToWithdrawProposal()`, which raises the question
  ([`../Views/EGM.md`](../Views/EGM.md)). `take(_:)` asks the backend for nothing; with `nil` it records the
  one change of a booking found gone, as a read that finds it gone does, so the count of changes the page
  records itself is still at most two per instance. Three more lines under `.coaches`: info "New time asked
  for booking <id> by the <role>" and "Booking <id> moved before its new time was taken back; its page says
  so"; debug "Booking <id> handed back to its page as a write elsewhere left it". The proposed times are
  never logged here
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+NewTime.swift:SessionPageViewModel.pickNewTime`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.take`].
- `[lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.open]`
  (2026-12-11): reads of `store.bookings`, `identity.currentUserID` and `navigation.shows(.coaches)` per
  `booking(at:)`; `navigation.showCoaches(.mySessions, pushing:)` from `open(_:)`, which selects the Coaches
  tab, lowers the shell's sheets and leaves the session's page alone on its path;
  `messaging.conversation(for:as:)` from `message(_:)` and, with a conversation the caller still stands before,
  `navigation.openInHome(ChatDestination(group:))`. It asks the backend for nothing itself, writes nothing,
  records no change and reports no error. Logs under `.coaches`: info "Session <id> opened from Home", debug
  "Conversation <id> answered after the caller moved on from Home; not opened"; under `.cache` at debug "The
  conversation with a session's coach for a previous caller dropped" (`IdentityProvider.isStillCaller`)
  [`lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message`].
  (Superseded 2026-12-18, the fixes before the merge: the lines about a conversation that was not opened are the place
  keeper's, by the booking's id; the model writes neither.)
- `[lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.deliver]` (2026-12-11, Phase 2):
  `messaging.send(_:about:as:)` per message that goes out, as the person who booked, which opens or reuses
  the direct conversation with the coach, sends the words there as one ordinary chat message and reports a
  failure ([`../Services/EGM.md`](../Services/EGM.md)); a read of `messaging.offersChat(for:as:)` per
  `offersHello` and per send; `now()` per read of the pause and when one starts. It asks the backend for
  nothing itself, writes no store, leads nowhere, records no change and reports no error; no timer and no
  spawned task. Logs under `.coaches`, the message named by its ready line's raw value (`first-session`,
  `what-to-bring`, `where-to-meet`) or `typed`, never by its words: info "The <name> message from booking
  <id> went to its coach"; warning "The <name> message from booking <id> did not go; it stays to be sent
  again" and "Messages from booking <id> are paused for <seconds> s, as the backend asked"; debug "A message
  is on its way from booking <id>; the <name> one is dropped" and "Messages from booking <id> are paused; the
  <name> one is dropped" [`lily/Features/Coaches/ViewModels/RequestSentModel.swift:RequestSentModel.pause`].
- `[lily/Features/Coaches/ViewModels/ApproveInviteViewModel.swift:ApproveInviteViewModel.approve]`
  (2026-12-11, Phase 2): `approval(message)` once per approval, the write of the screen that raised the
  sheet: the Coaching pane's `approve(_:message:)` or a session page's `approve(message:)`, as their views
  hand them over ([`../Views/EGM.md`](../Views/EGM.md)), each through the booking writer (`POST
  /api/bookings/{id}/approve`, the message in its body or no message,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)). After one that landed, with the usual text to
  change, `store.saveInvitation(_:)` once, which sends `PUT /api/me/coach/invitation` with the text, or
  without one to clear it, reads a lost answer back, reports a failure and keeps the store's coach in step
  ([`../State/EGM.md`](../State/EGM.md)). Reads of `store.coach` in `init`, for the clock and the usual text.
  It reports no error itself, leads nowhere and records no change. One log line, under `.coaches` at
  warning: "Booking <id> is approved; the usual invitation was not saved" (or "was not removed", where the
  stored text was to go). The invitation's text is never logged.
- `[lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.copy]` (2026-12-11,
  Phase 2): `pasteboard.copy(link.absoluteString)` per `copy()` (the composition root passes
  `groups.pasteboard`, the system's, [`../../../App/EGM.md`](../../../App/EGM.md)); one sleep of
  `AppConfig.AssociatedLinks.copiedDuration` per copy, on the injected `sleep` and in the caller's task; one
  QR code drawn in `init`, on the device (CoreImage's generator unless a drawing was given). No network, no
  store, no navigation, no error reported. Logs under `.coaches`: info "Share sheet of coach <id> opened"
  once per model and "Link to the page of coach <id> copied" per copy; warning "No QR code could be drawn for
  the page of coach <id>". The id is the coach's, which the link itself carries
  [`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.init`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.load]` (2026-12-12, Phase 3):
  `bookings.moveSlots(bookingID:from:days:)` (`GET /api/bookings/{id}/slots`) for a week without a good
  answer, on a reload and after a refused proposal that left the booking movable and recorded no change;
  `errorCenter.report` on a failed read of the starts; `writer.propose(_:startsAt:)` per `propose()` (`POST
  /api/bookings/{id}/proposal`), which sends the write, reads the booking back after a lost answer and after
  a refusal that says the booking moved, reports a failure, keeps the caller's bookings or the coach's side
  right and records the change ([`../Implementations/EGM.md`](../Implementations/EGM.md)); one
  `bookings.booking(id:)` (`GET /api/bookings/{id}`) after a proposal without an answer, whose failure is
  reported to nobody; `onLeave(_:)` at most once per instance, with the booking or `nil` (the composition
  root hands the booking to the session's page and pops the entry on top of the Coaches path,
  [`../../../App/EGM.md`](../../../App/EGM.md)). It reads `changes.version` and records no change itself;
  no timer and no spawned task (until 2026-12-13: since then every read of the starts runs in a task of its
  own inside the page's `StartsFlight`, and `reload()` leaves one unstructured task behind for the week the
  pages lead on to; still no timer; the corrections round's bullet at the end of this section). Logs under
  `.coaches`: info "New time of booking <id> opened by the <role>"
  once per instance, however often the view's task restarts, "Loaded N starts for a new time of booking
  <id>, week of <date>", "The start chosen for a new time of booking <id> is no longer free; the choice is
  dropped", "New time of booking <id> proposed by the <role>; leading back to the session" and "Booking <id>
  can take no new time any more; leading back to the session"; warning "Booking <id> is gone; leading back
  to the session"; error "Loading the starts for a new time of booking <id>, week of <date> failed:
  <error>"; debug "Booking <id> took no new time; its starts are read again" and "Reading booking <id> after
  its refused new time failed: <error>". The lines carry the booking's id, the side, a week's first date and
  an error: no name and no chosen time
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.propose`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.logOpenOnce`].
- `[lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.submit]` (2026-12-12,
  Phase 3): `writer.saveNotes(_:_:)` per save (`PUT /api/bookings/{id}/notes`) and `writer.removeNotes(_:)`
  per removal (`DELETE /api/bookings/{id}/notes`), each of which sends the write, reads a lost answer back,
  reports a failure, keeps what it answered for the coach's side and records the change
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `onWritten(_:)` once per write that landed
  (the composition root's factory passes the section's closure through,
  `lily/App/AppDependencies+SessionNotes.swift:AppDependencies.makeSessionNotesViewModel`). It reads nothing
  from the backend itself, reports no error, leads nowhere and records no change; no timer and no spawned
  task. Logs under `.coaches`: info "Notes sheet opened for booking <id>: an edit" or "a first write", once
  per sheet; debug "Notes of booking <id> were not saved; the sheet keeps its draft" and "Notes of booking
  <id> were not removed; the sheet keeps them". The notes' words are never logged, here or by the writer
  [`lily/Features/Coaches/ViewModels/SessionNotesViewModel.swift:SessionNotesViewModel.remove`].
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting]` (2026-12-12, Phase 3):
  reads of `bookings.bookings` (the caller's bookings store) and of `coaching.waitingCount(at:)` per count,
  which observe both lists where a title is worded. No request, no write, no change recorded, no error
  reported, no navigation and no log line.
- The injected `CoachFilterStore` (`UserDefaults`) and `ListSnapshotStore` (files under Caches) are the only
  storage reached from this directory, beside, since 2026-12-11 (Phase 2), the system's pasteboard, which
  `CoachShareViewModel.copy()` writes a coach's link to through the injected `Pasteboard`; no timers or
  notifications, and three kinds of spawned task (two since
  2026-12-07, slice Y6a, before which it was the write of a date's hours alone; the third since 2026-12-11):
  Find's run of loads (`CoachListViewModel.loadRun`),
  the reads and writes of the coach's schedule page on its queue (`CoachingScheduleViewModel`, above) and the
  Coaching pane's run of reads (`CoachingDashboardViewModel`, its `SingleFlight`). What the
  become-a-coach flow keeps of its pushed editors (slice Y6b) is memory of the model, gone with it. The three
  view models of Phase 2 spawn no task: the pause of "Say hello" is a date compared with the clock, and
  Copy's moment a sleep in the task that called it. Neither do the types of Phase 3 (2026-12-12), which
  reach no storage either: `NewTimeViewModel` and `SessionNotesViewModel` run in the task of the view that
  calls them, what the page of starts keeps per week and what the notes' sheet holds of its draft is memory
  of the model, gone with it, and `CoachPaneCounts` holds two references and nothing else (three since
  2026-12-12, Phase 4; what the types of Phase 4 reach and spawn is the last bullet of this section).
  Since 2026-12-13 there is a fourth kind of spawned task, and `NewTimeViewModel` no longer runs in its
  view's task alone: the reads of the starts of `CoachScheduleViewModel` and `NewTimeViewModel` each run in
  a task of their own inside the page's `StartsFlight`, and a reload's read ahead is an unstructured task
  (`StartsFlight.follow`, [`../Services/EGM.md`](../Services/EGM.md)); all of them end with `endReads()`.
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]` (2026-12-12,
  Phase 4): through the injected `PackRequestKeeping`, one `request(coachID:offer:pack:)` at `init` and one
  more when an earlier request is found ended, one `keep(_:)` per sending and one `settle(_:)` per pack
  found (in the app the ledger is `SnapshotPackRequestLedger`, which writes the session's snapshots,
  [`../Implementations/EGM.md`](../Implementations/EGM.md)); `PackWriting.request(_:)` once per sending, two
  sendings at most per tap; a read of `PacksStore.pack(id:)` when the writer answered `nil`. The writer
  reports, records the change and reads back; the model reports nothing to `ErrorCenter`, records no
  change and navigates nowhere itself: `onDone` runs once, from `sheetClosed()` or from a `submit()` that
  lands after it. Log lines, all at info under `.coaches`, the pack's id only: `Pack request <id> had ended
  before it was asked again; asking anew`, `Pack request <id> went through; its sheet says so` and `The
  sent page of pack request <id> closed; leading on`.
  (Superseded 2026-12-16, the improvements round: a request that went through is told to the sheet's host,
  `sheet.say(_:of:)`, once per `submit()` that lands, and `onDone` and `sheetClosed()` are gone; the second line
  reads `Pack request <id> went through`, and the third is gone: the host writes its own.)
- `[lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book]` (2026-12-12, Phase 4):
  `PacksStore.loadIfStale(as: .booker)` from `load()`; `PackWriting.close(_:)` and `cancel(_:)` from
  `confirm(_:)`, one write per pack at a time; from `book(_:)`, `CoachRepository.coach(id:)` once when the
  cache holds no copy, `CoachCache.store(_:)`, and one push on the Coaches path
  (`AppNavigation.pushOnCoaches`, a `CoachScheduleDestination` or, for a coach who takes no bookings, a
  `CoachDestination`); a failed read of the coach is reported to `ErrorCenter` (a cancellation is not), and
  `.coachNotFound` records one change on the coach-changes counter. Log lines under `.coaches`, ids only:
  at debug `Pack <id> was not changed; its card stays as the store has it`; at info `Coach <id> of pack <id>
  takes no bookings; their page says so` and `Booking from pack <id>: the schedule of coach <id>, offer
  <id>`; at warning `Coach <id> of pack <id> is gone`; at error `Reading coach <id> for pack <id> failed:
  <error>`; and the identity's own line for an answer that found the caller gone (`The schedule of a pack's
  coach`, `lily/Core/Auth/Interfaces/IdentityProvider.swift:IdentityProvider.isStillCaller`).
  (Superseded 2026-12-18, the fixes before the merge: the place keeper's lines, which name the answer `The schedule of
  the coach of pack <id>`.)
- `[lily/Features/Coaches/ViewModels/CoachingPacksViewModel.swift:CoachingPacksViewModel.approve]`
  (2026-12-12, Phase 4): `PacksStore.loadIfStale(as: .coach, quietly:)` and `reload(as: .coach, quietly:)`;
  `PackWriting.approve(_:)`, `decline(_:)` and `close(_:)`, one write per pack at a time; reads of
  `packs(as: .coach)`, `hasLoaded(as:)` and `loadFailed(as:)`, which observe the store where the pane is
  drawn. No request of its own, no error reported, no change recorded, no navigation. One log line, at debug
  under `.coaches`: `Pack <id> was not changed; its row follows what the writer left in the store`.
- `[lily/Features/Coaches/ViewModels/CoachingPaneReads.swift:CoachingPaneReads.loadIfStale]` (2026-12-12,
  Phase 4): per look one read of the bookings (`CoachingDashboardViewModel.loadIfStale()` or `reload()`) and
  one quiet read of the packs, run together as child tasks, then at most one more
  `CoachingPacksViewModel.loadIfStale()`, which reaches the backend only when the store holds nothing fresh;
  `refresh()` adds `CoachProfileStore.reload()` once both lists stand read. It logs nothing and reports
  nothing itself: the dashboard and the packs store do.
- `[lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting]` (2026-12-12, Phase 4): one
  more read per count on Coaching, `packs.packs(as: .coach)`, which observes the packs store where a title
  is worded. Still no request, no write, no change recorded, no error reported and no log line.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.loadPacks]`
  (2026-12-12, Phase 4): `PacksStore.loadIfStale(as: .booker, quietly: true)` once per `load()` of a page
  made with a packs store and once after a refused request that named a pack; reads of
  `PacksStore.bookablePack(coachID:offerID:)` where the bar and the sheet are drawn. A request carries its
  `packID` to `BookingWriting.request(_:)`; the count of the pack is the writer's and the store's to move.
  Nothing is reported for a failed read of the packs. Two log lines at info under `.coaches`, ids only:
  `Request <id> for coach <id> is taken from pack <id>` and `Pack <id> gives no session any more; the request
  for coach <id> falls back to the price` (or `... goes on to the caller's next pack`).
  `ApproveInviteViewModel.offerLine` and `CoachPageViewModel.packs` are computed from what the models hold,
  with no effect.
- The types of Phase 4 (2026-12-12) reach no storage from this directory (the pack requests' ids are the
  ledger's to keep, behind `PackRequestKeeping`) and spawn no unstructured task: the booking page's read of
  the packs and the two reads of a look at the Coaching pane are child tasks (`async let`) of the task that
  called them, the writes run in the task of the view that calls them, what `MyPacksViewModel` and
  `CoachingPacksViewModel` hold of a question and of the writes that are out is memory of the model, gone
  with it, and `CoachingPaneReads` and `CoachPaneCounts` hold references and nothing else.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.readShownWeek]`
  (2026-12-13, the corrections round): one `repository.slots(coachID:offerID:from:days:)` per read, for
  seven or eight of the coach's dates, or for up to fourteen where the week on screen brings the next
  along; per `load()` at most one read of the week on screen, one of the choice's week and one of the next
  week, and none of those on a move onto a week kept fresh but the read of the new next week. Each request
  runs in a task of its own inside `reads` (`StartsFlight`); `reload()` leaves one unstructured task behind
  for the next week (`followWithNextWeek()`); `endReads()`, which the view calls from `onDisappear`, and
  `close()` cancel the request that is out and drop what waited behind it. `errorCenter.report` for a failed read of the
  week on screen alone. Log lines under `.coaches`, ids and a week's first date only: info "Loaded N starts
  of coach <id>, offer <id>, week of <date>", ending " and the week after" where the answer filled two
  weeks; warning "Starts of coach <id>, offer <id> refused (<error>); reading the coach again"; error
  "Loading starts of coach <id>, offer <id>, week of <date> failed: <error>"; and for a failure nobody is
  told of, "Reading ahead the starts of coach <id>, offer <id>, week of <date> failed: <error>", at error
  for a fault and at warning for `AppError.offerNotFound` or `.coachNotFound`. No timer, no storage, no
  change recorded
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Starts.swift:CoachScheduleViewModel.followWithNextWeek`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.endReads`].
- `[lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readShownWeek]`
  (2026-12-13, the corrections round): one `bookings.moveSlots(bookingID:from:days:)` per read, by the
  same count, and one more as the page opens where it opened a page in (the week before). Tasks as on the
  booking page; `endReads()` from the view's `onDisappear` and `leave(with:)` end what is out.
  `errorCenter.report` for a failed read of the week on screen alone. Log lines under `.coaches`: info
  "Loaded N starts for a new time of booking <id>, week of <date>", ending " and the week after" where the
  answer filled two weeks; error "Loading the starts for a new time of booking <id>, week of <date> failed:
  <error>"; and "Reading ahead the starts for a new time of booking <id>, week of <date> failed: <error>",
  at error for a fault and at warning where the booking is gone
  [`lily/Features/Coaches/ViewModels/NewTimeViewModel+Starts.swift:NewTimeViewModel.readWeekBeforeOpening`,
  `lily/Features/Coaches/ViewModels/NewTimeViewModel.swift:NewTimeViewModel.endReads`].
- `[lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.load(for:)]` (2026-12-13, the
  corrections round): at most one `GeocodingService.localityName(for:)` per page and spot, a request to the
  device's geocoder and none to the backend; one `CoachCache.store(areaName:of:)` for a name found, and
  reads of `CoachCache.areaName(of:)`, which observe the cache where the page's "Where" is drawn. Nothing
  is reported and no change is recorded. Log lines under `.location`, the coach's id and never the name or
  the spot: debug "The area of coach <id> was named" and "The area of coach <id> has no name on this
  device"; warning "The area of coach <id> could not be named".
  `CoachProfileEditor.nameArea()` makes one `localityName(for:)` per spot the coach chose, writes
  `namedArea` and nothing else, and logs under `.location`: debug "The coach's area was named" or "The
  coach's area has no name on this device", warning "The coach's area could not be named: <error>"
  [`lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.toggle]` (2026-12-13, the
  corrections round): `toggle(_:)`, `showMore(of:)` and `showLess(of:)` change the model's own `folds` and
  call `preloadCoaches()`, so cards that come into view have their coaches offered to the fetch-ahead;
  nothing is asked of the backend by the fold itself, nothing stored and nothing logged. `askToCancel(_:)`
  sends nothing any more. `CoachingDashboardViewModel.open(_:)` calls `onSession` once per tap (in the app
  one push on the Coaches path) and logs nothing; `SessionPageViewModel.askToCancel()` sends nothing, and
  `confirm(.cancelRequest)` is one `writer.cancel(_:)` through the page's `write`, as a session's cancel is.
  `CoachPageViewModel.share`, `CoachShareViewModel.shareRequest` and `CoachListViewModel.distanceText(for:)`
  are computed from what the models hold, with no effect: the share itself is the view's, through the
  app's share presenter ([`../Views/EGM.md`](../Views/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.open`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.confirm`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestSheetGone]` (gone by 2026-12-16)
  (2026-12-14, after the judges looked)
  (superseded 2026-12-16, the improvements round: none of this is the page's any more; the `Task`, "The sheet of
  request <id> has gone; leading on" and "The sent page of request <id> closed" are `RequestSheetHost`'s,
  [`../State/EGM.md`](../State/EGM.md), and "Request <id> went through after its sheet closed" reads "The sheet
  of request <id> was down when it went through; leading on" there):
  `onBooked(landing)` from a `Task` of its own, at most once per page,
  with one info line under `.coaches`, "The sheet of request <id> has gone; leading on"; `leadOn(with:)`
  runs `onBooked` directly only where the sheet had gone already. The two older lines lost their tail and
  read "Request <id> went through after its sheet closed" and "The sent page of request <id> closed"; the
  suites pin them by those fragments. Nothing else is sent or read by the landing.
- `[lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea]` (2026-12-14,
  after the judges looked): beside its one `localityName(for:)` per chosen spot, `nameArea()` and
  `settleAreaSearch()` write `draft.area.locationName` (and `saved` with it where the draft read as stored),
  which never reaches the wire. No suggestions are asked for while the field holds the area's own name
  (`areaSearchQuery` is `nil`), so a field filled by the editor costs no geocoder request.
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-15, the
  last wave): a cancel that meets a booking changed behind its question sends nothing and writes one line
  under `.coaches` at warning, "Booking <id> changed behind its cancel's question: the question is put
  again" or "… nothing is left to cancel"; `SessionPageViewModel.cancelAsAsked()` writes the same line.
  (Superseded 2026-12-18, the fixes before the merge: the line is the gate's, `BookingWordGate.asksAgain`, with a
  third ending, "it moved in time, and the caller is told to look again", beside which it reports `AppError.tryAgain`;
  `cancelAsAsked()` is gone.)
  A
  cancel that stands as asked is one `writer.cancel(_:)` as before, past the start too, where the backend's
  refusal is the writer's to report. `CoachScheduleViewModel.select(_:)` and `NewTimeViewModel.select(_:)`
  may now write the info line of a choice dropped because its start is no longer free, at the tap;
  `requestSheetGone()` and `close()` send and log nothing new;
  (superseded 2026-12-16, the improvements round: `requestSheetGone()` is gone)
  `nameArea()` asks the geocoder as before and
  may write `draft.area.locationName` once more per answer
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel+Confirmations.swift:SessionPageViewModel.cancelAsAsked` (gone by 2026-12-18)].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.foldedCards(in:)]`
  (2026-12-15, the improvements round: the folds): no effect: nothing is asked of the backend, stored or logged.
  The fold's own effect is as it was: each change of a fold calls `preloadCoaches()`.
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest]`
  (2026-12-16, the improvements round: the request's sheet): through `sheet`, and nothing else new:
  `raise(_:on:)` once per `beginRequest()` that opens a request; `takeDown(_:)` each time `request` goes from a
  value to `nil`, also where the host closed the sheet itself and finds nothing to take down; `say(_:of:on:)` or
  `leadOn(with:)` once per request that went through.
  (Since 2026-12-18, the fixes before the merge: `leadOn(with:of:)`, and `cameToNothing(_:)` once per request that was
  refused or not sent.)
  The page navigates nowhere and starts no `Task` for a
  landing. Lines under `.coaches`, at info: "Request <id> went through; its sheet says so", unchanged, and the
  new "The request made of coach <id> led nowhere; the schedule stands again", by the coach's id. "Request <id>
  went through after its sheet closed", "The sent page of request <id> closed" and "The sheet of request <id>
  has gone; leading on" are no longer written here; the host's lines are in
  [`../State/EGM.md`](../State/EGM.md). `requestLedNowhere()` moves `loadKey`, which restarts the view's task:
  one more `load()`, with the reads any change of the key costs
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.requestLedNowhere`,
  `lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:CoachScheduleViewModel.request`].
- `[lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit]` (2026-12-16, the
  improvements round: the request's sheet): `sheet.say(_:of:)` once per `submit()` that lands; the ledger, the
  writer and the store as before. Lines at info under `.coaches`: `Pack request <id> had ended before it was
  asked again; asking anew`, unchanged, and `Pack request <id> went through`, which lost its tail; `The sent
  page of pack request <id> closed; leading on` is gone, the host writes its own. `sheetClosedUnsent()` and
  `ledNowhere()` have no effect.
  (Since 2026-12-18, the fixes before the merge, also `sheet.cameToNothing(self)` once per `submit()` that ends with
  no pack to say, and a second info line for a pack found approved; the item of that date at the end of this section.)
- `[lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.read]` (2026-12-18, the fixes
  before the merge): `repository.booking(id:)` once more per return of the app from the background to the page, and
  before a write on a copy older than that return; each read in an unstructured `Task` of the page's own, kept until
  it ends. `words.standing(of:about:in:)` per write, and `words.asksAgain(toCancel:after:at:)` per cancel that met a
  moved booking, which may report `AppError.tryAgain` on the shared popup
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)); `places.stand()` and `places.stillStands(_:orDrop:)`
  around `message()`. A read after a return that finds the booking moved records one change, as the first read does,
  so the changes the page records itself are no longer two at most per instance: one per return that finds news,
  beside the first read's and the gone booking's. Lines under `.coaches`: debug "Booking <id> was read before what is
  on screen; the answer is dropped", in the place of "was read before a write landed"; warning "Booking <id> changed
  behind its approval; nothing is sent", "Booking <id> changed behind the question <case>; nothing is sent" (the
  confirmation's case name) and "Booking <id> changed behind its new time's accept; nothing is sent". The gate's lines
  (a copy read before the word on it, one held no more, one not read since the return, a cancel's question whose
  booking moved) and the keeper's (an answer dropped for a previous caller, for a session that ended, or after the
  caller moved on, named "The conversation about booking <id>") are theirs, not this type's
  [`lily/Features/Coaches/ViewModels/SessionPageViewModel.swift:SessionPageViewModel.write(for:about:_:)`,
  `lily/Features/Coaches/ViewModels/SessionPageViewModel+Offers.swift:SessionPageViewModel.message`].
- `[lily/Features/Coaches/ViewModels/CoachingDashboardViewModel.swift:CoachingDashboardViewModel.read]` (2026-12-18,
  the fixes before the merge): `BookingReread.read(_:)` (`GET /api/bookings/{id}`, which reports a failure and writes
  its own lines, [`../Services/EGM.md`](../Services/EGM.md)) before a word on a copy from before the app's last
  return; with an answer that differs from the pane's copy, or a booking that is gone, `changes.recordChange()` and
  one line under `.cache` at debug, "Booking <id> moved behind the Coaching pane; sibling screens invalidated", and
  for a booking that differs `answers?.keep(_:at:)`. So the pane records a change itself, where it recorded none.
  `words.standing(of:about:in:)` per word and `words.asksAgain(toCancel:after:at:)` per cancel that met a moved
  booking; `places.stand()` and `stillStands(_:orDrop:)` around each `openChat`. Two more lines under `.coaches` at
  warning: "Booking <id> changed behind its approval; nothing is sent" and "Booking <id> changed behind its decline's
  question; nothing is sent". `paneLeft()` clears three items and does nothing else. The keeper names the
  conversations "The conversation about booking <id>" and "The conversation with user <id>"
  [`lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.give`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.paneLeft`,
  `lily/Features/Coaches/ViewModels/CoachingDashboardViewModel+Answers.swift:CoachingDashboardViewModel.openChat(with:)`].
- `[lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.cancel]` (2026-12-18, the fixes
  before the merge): `words.standing(of:about:in:)` over the bookings store per cancel, which has the store read the
  one booking again where its copy is from before the app's last return ([`../State/EGM.md`](../State/EGM.md));
  `writer.cancel(_:)` only for a booking that stands as asked; `words.asksAgain(toCancel:after:at:)` for one that
  moved. The line "Booking <id> changed behind its cancel's question: …" is the gate's now. `message(_:)`,
  `MyPacksViewModel.book(_:)`, `CoachPageViewModel.message()` and `HomeNextSessionViewModel.message(_:)` call
  `places.stand()` before their wait and `stillStands(_:orDrop:)` after it, and read no identity for it; what the
  keeper logs is named "The conversation about booking <id>", "The schedule of the coach of pack <id>" and "The
  conversation with coach <id>". `HomeNextSessionViewModel` no longer writes "Conversation <id> answered after the
  caller moved on from Home; not opened". `CoachWizardModel.finish(_:)` runs `onCoaching()` or `onSchedule()`, one of
  them, once [`lily/Features/Coaches/ViewModels/MySessionsViewModel.swift:MySessionsViewModel.message`,
  `lily/Features/Coaches/ViewModels/MyPacksViewModel.swift:MyPacksViewModel.book`,
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message`,
  `lily/Features/Coaches/ViewModels/HomeNextSessionViewModel.swift:HomeNextSessionViewModel.message`,
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.finish`].
- `[lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Pack.swift:CoachScheduleViewModel.paysAsShown]`
  (2026-12-18, the fixes before the merge): `packs.reload(as: .booker)`, aloud, at most once per `submitRequest()` and
  only while the caller's side has not answered in this launch; `writer.request(_:)` twice at most per tap, the second
  under a new id after an earlier booking found ended; `sheet.cameToNothing(_:)` once per request that was refused or
  not sent, and `sheet.leadOn(with:of:)` in the place of `leadOn(with:)`. Lines under `.coaches`: warning "The
  caller's packs did not answer; the request for coach <id> is not sent"; info "Request <id> had ended before it was
  asked again; asking anew". `PackRequestViewModel.submit()`: `sheet.cameToNothing(self)` once per `submit()` that
  ends with no pack to say; info "Pack <id> is the caller's already; nothing was asked", in the place of "Pack request
  <id> went through", for a pack found approved
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.submitRequest`,
  `lily/Features/Coaches/ViewModels/PackRequestViewModel.swift:PackRequestViewModel.submit`]. Since the same day,
  after the last review: one warning under `.coaches`, "Request <id> was not sent: its sheet went down while the
  caller's packs were read" (the id it would have gone out under), and `AppError.bookingRequestFailed` to the shared
  popup, once per Send lost to a lowered sheet
  [`lily/Features/Coaches/ViewModels/CoachScheduleViewModel+Request.swift:CoachScheduleViewModel.requestToSend(for:)`].
- `[lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel]` (2026-12-22, photos): the preparer's two
  temporary files per picture (kept until the tile lands or is given up, then discarded), the ticket and the
  three writes through `CoachPhotoWriting`, two presigned PUTs per upload, two files copied into the photo cache
  per photo that landed, and `ErrorCenter.report(_:)`. Logs under `.coaches`: warning `Picking a coach photo gave
  no picture`; `Coach photo upload failed: <error>` (the error, never an address) for a failure of the prepare,
  the ticket or the upload whose tile still stands, at warning for a refusal the screen expects
  (`PhotoFailure.isExpected`: a picture over its cap, one that is no picture, photos switched off, no place
  left) and at error for a fault, and not at all for a cancellation or a tile that was given up. The writes' own
  lines are the store's ([`../State/EGM.md`](../State/EGM.md))
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.send`].
- `[lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.addPhotos]` (private, 2026-12-22,
  photos): one line under `.coaches` once the flow's pictures were tried: info `Coach wizard added its photos`, or
  warning `Coach wizard could not add every photo`; none for a flow with no pending picture.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `CoachListViewModelTests` (the first load with the
  position, a guest's load, freshness and the TTL, another sport asked for, a criterion judged on the device
  asking nothing, a sport picked mid-flight earning one reload and a second caller joining the run
  (`aSportPickedWhileALoadIsOutEarnsOneReload`), the failure cooldown and its exception, a
  cancelled load, a late position, the snapshot as the first frame, an empty one, one kept for another sport, the
  session's end disowning a load, `replace`), `CoachListSportChangeTests` (2026-12-07, slice Y6a, over a held
  load: `aSportPickedWhileALoadIsOutIsLoadedThoughTheTaskOfThatLoadWasCancelled` and
  `aSportPickedWhileALoadThatFailsIsOutIsStillAskedFor`), `CoachListFilterTests` (the search, the filter on the
  device, the filter kept for the next launch, the states, the price scale, a cap in another currency),
  `CoachPriceScaleTests` (the scale's rule: `aCapInForceIsAlwaysOnTheScale`,
  `aListAtOnePriceRunsFromNothingUpToIt`, `thereIsNoScaleWithoutAPriceInTheCurrency`),
  `CoachPageViewModelTests` (the preview then the read, the retry, a failed reload, a coach who is gone, the shown
  reviews and the hand-over, reviews that fail beside the coach reported and offered again
  (`reviewsThatFailBesideTheCoachAreReported`), both offers per caller, the view recorded once on a read that
  answered (`openingThePageIsRecordedOnce`) and not for a page that is gone or the caller's own
  (`aPageThatIsGoneAndTheCallersOwnPageAreNotRecorded`), the chat circle handing the conversation on (since
  2026-12-11 (Phase 2) through `onConversation`, which the suite records; it named the conversation for the
  view until then) and a start
  that failed opening nothing; the conversation's single flight is no longer the page's and its test here,
  `aSecondTapWhileTheConversationStartsIsDropped`, went with the flag (removed 2026-12-11) for
  `ConversationStarterTests.aStartAskedForWhileAnotherIsOutIsDropped` and
  `ConversationStarterTests.aStartThatDidNotAnswerFreesTheStarter`
  (`lilyTests/People/ConversationStarterTests.swift`)),
  `CoachGoneTests.aCoachWhoIsGoneIsReadOnceHoweverOftenThePageIsAskedToLoad` (2026-12-07, slice Y6a: one read,
  one popup, one change, no error line) and
  `CoachReviewsViewModelTests` (the hand-over, paging without repeats, the last page, a refresh, a failed page),
  over `lilyTests/Support/CoachScreenDoubles.swift` (`CoachListHarness`, `SpyCoachFilterStore`,
  `FakeConversationStarter`) and `lilyTests/Support/CoachDoubles.swift` (`FakeCoachRepository`).
- Reviews and the changed offer (2026-12-07, slice Y5), under the same command: `CoachReviewViewModelTests` (the
  question naming the coach and the session, a star making it the form and a number off the scale being no
  rating, up to four tags and a text over its limit not posted, a posted review marking the session and closing
  the sheet, a repeat after a lost answer, a session that can no longer be reviewed closing the sheet, another
  failure keeping the sheet with what was written), over `lilyTests/Support/CoachDoubles.swift` (`CoachHarness`:
  the booking writer and the bookings store real over `FakeBookingRepository`);
  `CoachPageViewModelTests.thePageOffersAReviewWhileASessionWithTheCoachIsStillToBeReviewed` and
  `CoachPageViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor`;
  `CoachReviewsViewModelTests.aRefreshBringsTheCoachsRatingToo`,
  `CoachReviewsViewModelTests.theListStartsOverOnlyWhenSomethingOfCoachesChanged`,
  `CoachReviewsViewModelTests.aFailedRefreshKeepsTheListAndTriesAgainNextTime` and
  `CoachReviewsViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor`; and `OfferChangedTests`
  (`lilyTests/Coaches/OfferChangedTests.swift`, over `CoachScheduleHarness`): the schedule page reading the coach
  again after a request refused as `OFFER_CHANGED`, showing the offer as it now is, closing the sheet and asking
  for the starts anew, the next request being a new one with the new length
  (`theSchedulePageReadsTheCoachAgainAndClosesTheSheet`, which also pins the info line by its fragment), a change
  that leaves the terms alone keeping the choice and the sheet (`aChangeThatLeavesTheTermsAloneKeepsTheSheet`), a
  coach that cannot be read again raising no popup and logging one warning
  (`aCoachThatCannotBeReadAgainLeavesThePageAsItIs`) and a request that landed reading nothing more
  (`aRequestThatLandedReadsNothingMore`; since 2026-12-11 (Phase 2) neither while its sheet stands nor after
  `finishRequest()`).
  (Superseded 2026-12-16, the improvements round: nor after Done on the sheet's host,
  `CoachScheduleHarness.tapDone()`, and the host's word that the sheet has gone.)
  The three as the composition root wires them:
  `AppDependenciesCoachNoticeTests.aReviewPostedThroughTheSheetShowsOnTheCoachsPage`
  (`lilyTests/App/AppDependenciesCoachNoticeTests.swift`: a review posted through `makeCoachReviewViewModel(for:)`
  shows on the coach's page and in the list of all reviews, the page then offers no review and no report of the
  caller's own). No unit test pins a star, a tag or a second post tapped while the post is out, or a refresh
  whose answer arrives after a newer one began.
- Booking and My sessions (2026-12-07, slice Y3), under the same command: `CoachScheduleViewModelTests` (the
  first offer and this week, the starts as the grid, answers kept per offer and week, a change anywhere reading
  the week again while its grid stays, the weeks stopping at this week and at the horizon, only a free start
  chosen, another offer or week letting the choice go (since 2026-12-13
  `anotherOfferLetsTheChoiceGoAndAnotherWeekKeepsIt`: another week keeps it), a device in New York asking
  for eight of the coach's
  dates and saying whose clock the times are on, the zone named only when the clocks differ, a failed read and a
  failed re-read, a cancelled read (since 2026-12-13 `aCancelledCallerAsksForNothing`), a coach with one
  offer and with none), `CoachScheduleRequestTests` (Continue
  opening the request, a request that lands, a start taken meanwhile closing the sheet once the grid says so, a
  re-read that still offers the start, another refusal keeping the sheet and the same request, a request started
  again for the same session keeping its id, an earlier request that stands, a lost answer, a note over the
  limit, no caller; since 2026-12-11 (Phase 2) a request that lands stays on its sheet, which says so, and
  these tests lead on through `finishRequest()`: under "Request sent" below)
  (superseded 2026-12-16, the improvements round: they end on the sheet's host, which leads on; the item of that
  date at the end of this section)
  and `MySessionsViewModelTests`
  (the awaited list, the empty and the failed state, the agenda
  judged by the clock, a request withdrawn at once (until 2026-12-13; since then
  `aRequestAsksBeforeItIsWithdrawn` and `theQuestionIsWordedForARequestAndForASession`), a confirmed session
  asking first, a failed cancel, a cancel
  refused by a stale row, only what is still ahead being cancelled; since 2026-12-11 also where a card leads,
  under "Doors, sessions and contact" below), over
  `lilyTests/Support/CoachScheduleHarness.swift` (`CoachScheduleHarness`: the slots boundary scripted, the
  booking writer and the bookings store real over a fake bookings boundary, the clock held) and
  `lilyTests/Support/CoachDoubles.swift` (`CoachHarness`, `FakeCoachRepository`, `FakeBookingRepository`). The
  two as the composition root wires them: `AppDependenciesCoachTests.aRequestFromTheSchedulePageLandsOnMySessions`
  (`lilyTests/App/AppDependenciesCoachTests.swift`; since 2026-12-11 (Phase 2) the landing follows
  `finishRequest()`).
  (Superseded 2026-12-16, the improvements round: the test is in `AppDependenciesRequestSentTests`, and the
  landing is made by the sheet's host, under the sheet; the item of that date at the end of this section.)
- The coach's side (2026-12-07, slice Y4), under the same command: `CoachProfileEditorTests` (someone who is no
  coach starting from an empty draft with the first rule offered, the device's position proposed and a chosen
  spot kept, no position leaving the spot to the map, the place lookups' bias, an edit of a new draft sending
  nothing, a coach's edit saved at once, one that breaks a rule refused, one that fails to save keeping the
  draft as stored, the whole draft sent once it has no issue, the coach profile page saving only what changed
  and is valid, the offer's and the rule's drafts, a fresher coach adopted only while nothing was edited),
  `CoachWizardModelTests` (the seven steps from the page that asks nothing, five until 2026-12-11
  (`theFlowWalksSevenStepsFromThePageThatAsksNothing`), Next gated by the issues the step owns, the first page
  asking nothing and leaving no draft to discard, only the page
  on top advancing and a refused Next logged, the walk to the last look and the pop back to any step, an issue
  on an earlier page blocking the submit and naming its step, the proposed spot as no edit and a picked sport
  or a spot set on the map as one, abandoned logged once, every issue with a step
  of the walk and a message; the submit, a draft with an issue not sent and a failed save keeping the flow open
  moved to `CoachWizardEndTests` 2026-12-11, below), `CoachingDashboardViewModelTests` (the first load in
  sections, with today's on its own line since 2026-12-11, the list read again only once it is stale or
  something of coaches changed, another
  caller's list dropped and a guest's cleared without a request, a coach the backend does not know left to the
  store, a failed load reported and left alone for its cooldown, a failed reload, a cancelled load, the chat
  with whoever booked and a conversation that did not start, the rating and the
  pause following the store's coach; a request whose start passed leaving the requests moved to
  `CoachingDashboardClockTests` 2026-12-11, below),
  `CoachingDashboardAnswerTests` (an approval standing at once without a
  second read, a decline and a confirmed session's cancel asking first, a second tap while a write is out
  dropped, a refusal reading the list again, a failed write keeping the card, nothing asked or sent once the
  start passed; its approvals are `approve(_:)`, since 2026-12-11 (Phase 2) the approval without a message,
  while a card's Approve is `askToApprove(_:)`: under "Approve and invite" below),
  `CoachingScheduleViewModelTests` (this week read once, a change elsewhere reading the week
  again while its grid stays, the weeks stopping at this week and at the horizon, a half hour that began and a
  date past the horizon as no toggle, a requested half hour leading to its request and a booked one doing
  nothing, a changed day reset, a past date's own hours not offered for reset, a failed reset, a failed read
  and a failed re-read, a cancelled read) and `CoachingScheduleOverrideTests` (a tap writing its date's hours
  with the half hour toggled, a date with hours of its own edited from them, the grid showing the edit at once
  and a landed write costing no read, two taps on one day written in order, a failed write reading the week
  again, a tap that would make a seventh stretch writing nothing), over
  `lilyTests/Support/CoachingHarness.swift` (`CoachingDashboardHarness`: the bookings boundary scripted, the
  booking writer and the own-coach store real, the clock held; `ParkedBookingWriter`;
  `ScriptedScheduleRepository`; `CoachingScheduleHarness`), `lilyTests/Support/CoachDoubles.swift`
  (`CoachHarness`, `FakeMyCoachRepository`, `FakeBookingRepository`), `lilyTests/Support/LocationDoubles.swift`
  (`FakeLocationService`, `FakeGeocodingService`) and `lilyTests/Support/CoachScreenDoubles.swift`
  (`FakeConversationStarter`). The flow and the pane as the composition root wires them:
  `AppDependenciesCoachTests.becomingACoachLandsOnTheCoachingPane` and
  `AppDependenciesCoachTests.theMockCoachsPaneListsTheRequestsAndAnApprovalMovesOne`
  (`lilyTests/App/AppDependenciesCoachTests.swift`).
  `CoachingScheduleViewModelTests.aResetThatFailedIsReportedAndTheDayStaysChanged` pins that a reset which did
  not land costs one more read of the week, not two, and
  `CoachingScheduleOverrideTests.aTapThatWouldMakeASeventhStretchWritesNothing` that another week clears the
  stretch hint. No unit test pins a reset that waits behind a toggle still out. The pane without chat, unpinned
  until 2026-12-11, is now the messenger's rule
  (`SessionMessengerTests.noConversationIsOfferedWithoutChatOrWithADeletedAccount`,
  `lilyTests/Coaches/SessionMessengerTests.swift`); the pane's own suites run with chat on.
- The review fixes (2026-12-07, slice Y6a), under the same command. The offer or the coach that is gone:
  `CoachGoneTests` (`lilyTests/Coaches/CoachGoneTests.swift`, over `CoachScheduleHarness`):
  `aCoachWhoIsGoneIsReadOnceHoweverOftenThePageIsAskedToLoad` (the coach's page),
  `aScheduleOpenedOnAnOfferThatIsGoneShowsWhatTheCoachOffersNow` (two reads of the starts, no popup),
  `anOfferRemovedUnderARequestClosesTheSheetOverWhatTheCoachOffersNow`,
  `aCoachWhoPausedClosesTheScheduleWithItsRequest` (the writer's popup, once),
  `aCoachWhoIsGoneClosesTheScheduleAndIsNotAskedForAgain` and
  `aRequestRefusedBecauseTheOfferOrTheCoachIsGoneMarksTheCoachStale` (the writer's bump, for both codes). No
  unit test pins a second refusal after the coach was read again, or the schedule page's three warning lines.
  The coach's grid: `CoachingScheduleTruthTests` (`lilyTests/Coaches/CoachingScheduleTruthTests.swift`, over
  `CoachingScheduleHarness` with held reads and writes): `aTapWhileADayIsBeingResetWritesNothing`,
  `theTapAfterAResetEditsTheGeneralHours`,
  `aTapBeforeTheGridReadARuleEditWritesNothingAndTheNextOneEditsTheNewHours`,
  `aTapWhileTheWeekIsBeingReadWritesNothing`,
  `aWriteQueuedBehindOneThatFailedIsNotSentAndTheGridShowsWhatIsStored`,
  `theGridIsBuiltOncePerScheduleHoweverManyCellsAsk` (through `gridBuilds`) and
  `aChangeThatArrivedWhileAWriteWasOutIsStillRead`. No unit test calls `expand(_:)` on the view model: the rows
  it asks for are pinned on the model (`WeekGridLinesTests.aGapTheCoachAskedToSeeIsDrawnAsRows`) and the tap by
  `LilyCoachingTests.testAGapOnTheGridDrawsItsHoursToOpen` (since 2026-12-18 in `LilyCoachSetupTests`). The Coaching
  pane:
  `CoachesFreshStampTests.theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut` (the conditional stamp)
  and `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath`
  (`lilyTests/Navigation/AppNavigationCoachesTests.swift`: `onConversation` as the composition root wires it).
  The become-a-coach flow: `CoachWizardGuardTests` (`lilyTests/Coaches/CoachWizardGuardTests.swift`, the editor
  over a real own-coach store): `aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` (since
  2026-12-08, slice Y7, `.existing` with the stored coach, nothing saved and no rename, though the draft's
  name was another), `aFlowWhoseOwnCoachReadFailsSendsNothing` (`.notStored`, the popup),
  `theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach` (the flow done on the stored coach with nothing
  saved, and two warnings mentioning `the caller is a coach already`: the store's and the flow's; since
  2026-12-11 also `isLeaving` with an empty path: the shell leaves at once, with no end to stand on),
  `theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach` and `someoneWhoIsNoCoachIsCreated`.
- The close-out (2026-12-08, slice Y6b), under the same command:
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry` (nothing kept for a page
  that is not on the path, a page made again starting from what was typed, an editor backed out of or popped
  taking its draft along). The width change itself is not walked by a test.
- The name a coach is listed under (2026-12-08, slice Y7), under the same command. Since this slice every
  suite that makes an editor of its own builds it through `CoachHarness.makeEditor` over a `FakeDisplayNames`
  (`lilyTests/Support/CoachEditorDoubles.swift`: the chosen name, what a load brings, the renames asked for, an
  error to refuse them with, the unset notes). `CoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`):
  `theFieldStartsFromTheChosenNameAndIsRequired` (the field under the chosen name, empty for an account still
  under the default, `.nameMissing` the first of `issues`, Next off on the about step with the name's message),
  `aNameThatArrivesLaterFillsAnUntouchedFieldAndIsNoEdit` (one load of the profile per `prepare()`, the filled
  name leaving `isDirty` off, a typed one setting it, a typed name never overwritten by a fill),
  `aNameThatIsNewIsRenamedBeforeTheCoachIsSaved` (one rename with the trimmed name, one save, the draft adopted
  under that name with nothing to save, and no rename by a later editor whose profile holds the name),
  `aRenameThatFailsIsReportedAndTheCoachIsNotSent` (one rename asked for, one read of the own coach, which
  the create asks first, and no save; the popup, the flow where it was and still able to submit, one error
  line mentioning `Coach name update failed`, the name in no
  error line), `aCoachsPageSavesAChangedNameThroughTheProfile` (a changed name alone as `hasChanges` and
  `canSave`), `theFlowLeadsBackToTheNameWhenTheBackendAsksForOne` (the path set to the about step, `isDone`
  off, the popup, one unset note and no rename, the field emptied and Next off, one warning mentioning `sent
  back to the name`, nothing at error, and the next try writing the typed name before its save) and
  `aCoachWithoutANameIsToldByThePopupAndAskedOnTheProfilePage` (a single edit answered `.nameRequired`: not
  applied, `refusal` still `nil`, one unset note; the page's editor made next starting empty, and the default
  name typed there as `.nameIsPlaceholder`). The outcome's other answers:
  `CoachProfileEditorTests.saveSendsTheWholeDraftOnceItHasNoIssue` (`.notStored` while an issue stands, and no
  rename when the profile already holds the name),
  `CoachWizardGuardTests.aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` (`.existing` for a
  caller who is a coach already, and the account not renamed) and, for the order the store keeps,
  `MyCoachStoreFreshnessTests.aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach`
  (`lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`). As the composition root wires them, over the mock
  world: `MockCoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`):
  `theMockCallerWhoIsACoachHasAName`, `theFlowNamesTheAccountAndListsTheCoachUnderIt` and
  `aNameTheBackendNoLongerHoldsIsAskedForAgain`. On screen:
  `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (since 2026-12-18 in `LilyCoachSetupTests`) (no way on without
  a name or under the name every
  account starts with, and Find listing the new coach under the typed one). No unit test pins a cancelled
  rename (silent, nothing sent), a typed name left in the field after `.nameRequired`, or a rename that landed
  before a save that failed.
- The screens over these view models are walked by `lilyUITests/LilyCoachesTests`, for booking and My
  sessions `lilyUITests/LilyCoachBookingTests`, for the coach's side (2026-12-07, slice Y4)
  `lilyUITests/LilyCoachingTests` (`testBecomingACoachLandsOnCoaching`,
  `testARequestIsApprovedAndAnotherDeclined`, `testAHalfHourIsClosedAndTheDayReset`,
  `testAGapOnTheGridDrawsItsHoursToOpen`, `testAnOfferIsAdded`)
  (since 2026-12-18 all but `testARequestIsApprovedAndAnotherDeclined` are `lilyUITests/LilyCoachSetupTests`': the
  coach UI classes were split for the CI shards, the item of that date at the end of this section)
  and,
  for the review sheet and a review's report (2026-12-07, slice Y5), `lilyUITests/LilyCoachReviewTests`
  (`testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage`,
  `testWriteAReviewOpensTheSheetAndAReviewCanBeReported` and, since slice Y6a,
  `testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`, the pane's chat on the
  path; named `testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest` until 2026-12-11, when a
  notice began to open the session's page over the pane)
  (`./scripts/ci.sh ui`). Since 2026-12-11 also: `lilyUITests/LilyCoachingTests+Pane.swift`
  (`testThePaneReadsTopDownAndARequestOpensItsSession`, `testTheToolChipsOpenTheirPages`),
  `lilyUITests/LilyCoachBookingTests+Session.swift` (since 2026-12-18 `LilyCoachSessionsTests+Session.swift`)
  (`testAConfirmedSessionsPageShowsThePlaceTheActionsAndWhereItStandsAndIsCancelledThere`,
  `testARequestsPageOffersItsWithdrawalAndACardsMessageOpensTheChat`),
  `lilyUITests/LilySmokeTests+NextSession.swift`
  (`testHomeShowsTheNextSessionAndItsBodyOpensTheSessionsPage`) and
  `lilyUITests/LilyProfileTests+Coaching.swift` (`testTheCoachingRowOnProfileStartsTheCoachFlow`);
  `testBecomingACoachLandsOnCoaching` now walks the seven steps and the end, its helpers in
  `lilyUITests/LilyCoachingTests+Becoming.swift` (since 2026-12-18 `LilyCoachSetupTests+Becoming.swift`). Since
  2026-12-11 (Phase 2) a test that books passes the
  page its request's sheet turns into (`passRequestSent(with:sayingHello:)`,
  `lilyUITests/LilyUITestCase+RequestSent.swift`: `testARequestedSessionWaitsForApprovalAndCanBeWithdrawn`)
  and a test that approves passes the invitation (`approveOnTheInvitation(sendingTheMessage:)`,
  `lilyUITests/LilyUITestCase+ApproveInvite.swift`: `testARequestIsApprovedAndAnotherDeclined`); the tests
  Phase 2 added are listed under it below.
- The first frame of a coach's page (2026-12-10), under `./scripts/ci.sh unit`: `CoachCacheTests`
  (`lilyTests/Coaches/CoachCacheTests.swift`): `aCachedCoachIsTheFirstFrameAndTheReadStillRuns` (a page opened
  from a booking starts on the cached coach with its bar, reads once and stores the answer, one `.cache` debug
  line mentioning `opens on the cached coach`), `theOpenersCopyWinsOverTheCache`,
  `aPageWithNothingCachedDrawsWhatItsOpenerKnew` (`.loading`, the title and the intro from the booking, both
  offers `.none`, then `.content` and no intro; one line mentioning `no cached coach` and `header known: true`),
  `aFailedReadKeepsTheOpenersHeader` (`.failed` with the intro kept, `.content` after the retry),
  `aCoachCachedAfterThePageWasMadeIsShownWhenItLoads`,
  `aCachedCoachOnScreenAfterAFailedReadOutlivesTheCache` (a cached coach, a read that fails, then the cache
  swept with the session: the page still draws the coach, `.content`, no retry),
  `aCoachStoredWhileThePageReadsShowsBeforeItsOwnAnswer` (the page's read parked on
  `FakeCoachRepository.coachHold`: a store tells whoever observed `coach`, the cached coach and the bar show,
  and the read, released, still decides; one read in all),
  `aCoachStoredAfterAFailedReadTakesTheRetrysPlace`, `aCoachWhoIsGoneLeavesTheCache` (the closing page keeps
  the coach it drew; a page made after it finds none),
  `findsListFillsTheCacheFromItsAnswersAndItsSnapshot` (one list request, the second cache filled by the
  snapshot alone) and `aListAnswerForACallerWhoLeftIsNotCached`; `CoachPreloaderTests`
  (`lilyTests/Coaches/CoachPreloaderTests.swift`): `mySessionsOffersItsCoachesInTheCardsOrder` and
  `mySessionsFetchesEachCoachOfItsCardsOnce` (two coaches over three bookings, offered twice: two reads). On
  screen: `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` (since
  2026-12-18 in `LilyCoachSessionsTests`) now
  ends on the coach's page with its numbers drawn (since 2026-12-11 one tap further: the card opens the
  session's page, whose header leads on to the coach's). Through the composition root:
  `AppDependenciesCoachTests.theCoachCacheIsFilledByFindAndTheFetchAheadAndEmptiedWithTheSession`
  (`lilyTests/App/AppDependenciesCoachTests.swift`): a page made by id draws from the cache Find filled, loses
  the coach with the cache's entry and draws them again once My sessions' fetch-ahead stored them. The retry:
  `CoachPageViewModelTests.aRetryWaitsAgainAndASecondTapStartsNoOtherRead`
  (`lilyTests/Coaches/CoachPageViewModelTests.swift`): after a failed read of a page opened by id, `retry()`
  with the coach's read parked on `FakeCoachRepository.coachHold` shows `.loading` and no `loadFailed`, a
  second `retry()` meanwhile leaves the reads at two (the page's and the one retry), and the released read
  ends on `.content`. No test taps the reviews section's retry twice, or a retry beside the view's own
  reload. No test
  walks the two reads of one coach racing (the fetch-ahead and the page's own, both out);
  `CoachPreloaderTests.anAnswerThatAPageReadOvertookIsDropped` pins that the page's answer is the one kept.
- Doors, sessions and contact (2026-12-11), under `./scripts/ci.sh unit`. The flow: `CoachWizardModelTests`
  (`theFlowWalksSevenStepsFromThePageThatAsksNothing`, `theFirstPageAsksNothingAndLeavesNoDraftToDiscard`,
  `theWalkReachesTheLastLookAndPopsBackToAnyStep`) and `CoachWizardEndTests`
  (`lilyTests/Coaches/CoachWizardEndTests.swift`, over `CoachWizardHarness`,
  `lilyTests/Support/CoachDoorDoubles.swift`: a real profile editor and own-coach store on fakes, a
  `FakePushRegistrar` behind the permission, what `onDone` and `onSchedule` were handed):
  `theLastLookIsTheCoachTheDraftWouldMake` (and none for a draft without a spot),
  `submitSavesTheDraftLeadsOnAndStandsOnTheEnd` (`isDone` without `isLeaving`, `.done` last on the path, one
  `onDone`, one info line mentioning `wizard submitted`, the dirty flag cleared and staying so, a second submit
  sending nothing), `theEndLeavesOnce` (nothing to leave before the coach is stored, a second way on not
  taken, one info line mentioning `wizard left`),
  (renamed 2026-12-18 `theEndLeavesOnceOntoTheCoachingPane`, with what it pins: the way on runs `onCoaching` once, and
  the submit does not)
  `theEndsScheduleRowOpensTheSchedule`,
  `theEndOffersNotificationsWhileTheyAreNotGranted` (nothing before the system answered, the row while not
  determined and while denied, the settings only when denied, gone once granted),
  `aFlowWithoutAPermissionToOfferOffersNone`, `aDraftWithAnIssueIsNotSent`, `aFailedSaveKeepsTheFlowOpen` (on
  the last step, the popup, then `.done` after the next try), `aNameTheBackendAsksForPopsBackToTheAboutPage`
  (the path `[.sports, .about]`, neither done nor leaving, one warning mentioning `sent back to the name`) and
  `closingOnTheEndIsNoAbandonment`; `CoachWizardGuardTests.theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach`
  for the flow that leaves at once. The Coaching pane, over `CoachingDashboardHarness` (its chat through a real
  `SessionMessenger` over the scripted starter): `CoachingDashboardViewModelTests`
  (`theFirstLoadListsTheCoachsSideInSections` with `waitingCount` and `agenda == agenda(at:)` at the model's
  clock, `theListIsReadAgainOnlyOnceItIsStaleOrSomethingOfCoachesChanged`,
  `aFailedLoadIsReportedAndLeftAloneForItsCooldown`, `theChatCircleOpensTheConversationWithWhoeverBooked`: none
  offered for an account that is gone, one start for two taps, one hand-over, one info line mentioning `opened
  from booking`; `aConversationThatDidNotStartOpensNothing`), since 2026-12-13 `CoachingPackChatTests`
  (`lilyTests/Coaches/CoachingPackChatTests.swift`, over the same harness and its `seedPackRequest(_:)`:
  `theCircleOpensTheConversationWithWhoeverAsksForThePack`, offered for the person who asked and not over
  `NoChatMessaging`, one start with that person's id, one hand-over, one info line mentioning `opened from
  the card of user`; `aTapWhileASessionsConversationIsOpeningIsDropped`, one start and one hand-over while
  the session's is held, and a second of each once it is open;
  `nothingOpensForADeletedAccountOrAfterAStartThatFailed`), `CoachingDashboardPreloadTests`
  (`lilyTests/Coaches/CoachingDashboardPreloadTests.swift`: `theTitleCountsTheRequestsThatStillWait`,
  `aReadForTheTitleFailsQuietlyAndThePaneSaysWhyOnceItIsLookedAt` (one error line, no popup until the pane is
  shown, then one, with no second request inside the cooldown),
  `aQuietFailureThatTheNextReadMadeGoodIsNeverTold`, `aPaneShownMidReadJoinsItAndSendsNoSecondRequest`,
  `aPaneThatJoinedAReadForTheTitleIsToldOfItsFailure`, `aListThatWentStaleIsReadAgainForTheTitle`,
  `aChangeThatArrivedMidReadEarnsOneMoreRequest` (one `.cache` debug line mentioning `reading once more`),
  `aGuestIsAskedNothing`) and `CoachingDashboardClockTests`
  (`lilyTests/Coaches/CoachingDashboardClockTests.swift`: `aRequestWhoseStartPassedLeavesTheRequests`,
  `todaysLineFollowsTheMomentWithoutARead`, `thePaneGoesByTheCoachsClockWhereverTheDeviceIs`,
  `theClockIsTheOwnCoachsThenTheBookingsThenTheDevices`, which also pins the zone note following the clocks, not
  the zones' names, and `theWeekBeginsOnTheDevicesFirstWeekday`);
  `CoachesFreshStampTests.theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut` still pins the
  conditional stamp, now the freshness's. My sessions: `MySessionsViewModelTests`
  (`aCardOpensTheSessionsPageOnTheTabsPath`, `messageOpensTheConversationWithTheCoachOnTheTabsPath`,
  `aDeletedCoachAFailedStartAndAListThatLeadsNowhereOpenNothing`,
  `aConversationThatAnswersAfterTheCallerLeftOpensNothing`, one `.cache` debug line mentioning `previous
  caller dropped`). A session's page, over `SessionPageHarness` (`lilyTests/Support/SessionDoubles.swift`: the
  page reading through `HeldBookingRepository`, whose reads can be held, the booking writer real over the fake
  behind it, both counting their changes on one tracker, the clock held): `SessionPageViewModelTests`
  (`thePageOpensOnWhatItsOpenerHoldsAndTheReadTakesItsPlace`, `theBookingIsReadOncePerChange`,
  `anAppearanceWhileTheReadIsOutStartsNoSecondRead`, `aPageOpenedByItsIdAloneWaitsForItsRead`,
  `aReadThatFailsBesideABookingOnScreenIsReportedAndKeepsThePage`,
  `aReadThatFailsWithNothingToDrawOffersARetryThatWaitsAgain`, `aBookingTheBackendNoLongerHasIsGone`,
  `aBookingReadAgainStaysOnScreenMeanwhile`, `anAnswerForACallerWhoLeftIsDropped`,
  `whatThePageOffersIsJudgedAtTheMomentItIsDrawnAt`, `theSideIsWhatTheBookingSays`; the log lines pinned by
  count and fragment: `opened as`, `Loaded booking session`, `Loading booking session failed`, `Booking gone
  is gone`),
  `SessionPageWriteTests` (`aRequestIsWithdrawnAtTheTapAndTheAnswerTakesThePage`, re-pinned 2026-12-13 as
  `aRequestAsksBeforeItIsWithdrawnAndTheAnswerTakesThePage`,
  `aConfirmedSessionAsksBeforeItIsCancelled`, `aSessionThatStartedOffersNoCancel`,
  `aRefusedCancelIsReportedAndThePageShowsTheBookingAsItStands`, `aCancelThatFailsKeepsThePage` (one popup),
  `anAnswerSentBeforeAWriteLandedDoesNotUndoIt`, `theCoachApprovesARequestFromThePage`, `aDeclineAsksFirst`,
  `onlyTheCoachAnswers`, `aSecondTapWhileAWriteIsOutIsDropped`, `messageOpensTheConversationWithTheOtherSide`,
  `theCalendarDraftIsTheSessionOnScreen`) and `SessionPageNewsTests`
  (`aReadThatFindsTheBookingMovedTellsTheListsBehindThePage`, one change and one `.cache` debug line mentioning
  `moved behind its page`, the page's own change costing it no read;
  `aReadThatFindsTheSameBookingRecordsNothing`, `aReadThatFollowsAChangeMadeElsewhereRecordsNothing`,
  `aChangeThatArrivesWhileAReadIsOutIsStillOwedARead`, `aBookingFoundGoneTwiceIsToldOnce`). Home's card:
  `HomeNextSessionViewModelTests` (`lilyTests/Coaches/HomeNextSessionViewModelTests.swift`, over
  `SpyBookingsStore`, a real `AppNavigation` and a real `SessionMessenger` over `FakeConversationStarter`):
  `theCardShowsTheEarliestConfirmedSessionThatHasNotEnded`, `aGuestAndABuildWithoutCoachesSeeNoCard`,
  `theCardOpensTheSessionsPageOverMySessions` (one info line mentioning `opened from Home`),
  `messageOpensTheConversationWithTheCoachOnHomesStack`,
  `aConversationThatAnswersAfterTheCallerMovedOnOpensNothing` (another tab, a page on Home's path, the profile
  sheet: three debug lines mentioning `moved on from Home`) and
  `aFailedStartADeletedCoachAndACallerWhoLeftOpenNothing`. A coach's page:
  `CoachPageViewModelTests.theChatCircleOpensTheConversationWithTheCoach` and
  `CoachPageViewModelTests.aConversationThatFailedToStartOpensNothing`, the second tap being the starter's
  (`ConversationStarterTests.aStartAskedForWhileAnotherIsOutIsDropped`: nothing sent, no popup, two debug lines
  mentioning `dropped`). Since 2026-12-11 (Phase 2) these two, and
  `SessionPageWriteTests.messageOpensTheConversationWithTheOtherSide`, pin the hand-over to `onConversation`
  (one conversation handed on per start that answered, none after one that failed), not a conversation kept
  by the model. As the composition root wires them: `AppDependenciesSessionPageTests`
  (`lilyTests/App/AppDependenciesSessionPageTests.swift`):
  `aConfirmedSessionOpensOnTheCallersBookingsAndIsCalledOffFromItsPage`,
  `aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage` (since 2026-12-11 (Phase 2) the
  conversation stands on the Coaches path),
  `aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered` and `aBookingOfOtherPeopleIsGone`. No unit test pins
  the pane's run of reads outliving a caller cancelled mid-read, a decline confirmed on a session's page after
  the start passed (the cancel is: `SessionPageWriteTests.aSessionThatStartedOffersNoCancel`), or `finish(_:)`
  called on a flow that left because the caller was a coach already.
- Request sent, approve and invite, the meeting point and a coach's page passed on (2026-12-11, Phase 2),
  under `./scripts/ci.sh unit`. "Request sent": `RequestSentModelTests`
  (`lilyTests/Coaches/RequestSentModelTests.swift`, over a real `SessionMessenger` on
  `FakeConversationStarter` and `FakeRoomMessageSender`, `lilyTests/Support/SessionDoubles.swift`, the clock
  held): `aReadyLineGoesToTheCoachOnceAndThenStandsAsSent` (one message for two taps, one info line
  mentioning `first-session message from booking session went`, the words in no line),
  `theFieldsTextGoesAsOneMessageAndTheFieldClears` (one info line mentioning `typed message from booking
  session went`), `aMessageThatDidNotGoKeepsItsWordsAndGoesAgainUnderItsId` (two warning lines mentioning
  `did not go`), `aConversationThatDidNotOpenSendsNothing`, `aSendWhileOneIsOutIsDropped` (`canSendNow` off
  and `hasTextToSend` still on meanwhile, two debug lines mentioning `is dropped`),
  `wordsTypedWhileAMessageWasOnItsWayStay`,
  `aMessageRefusedAsOneTooManyPausesSayHelloForAsLongAsTheBackendAsked` (the seconds the refusal named
  counted down by the clock, one warning line mentioning `are paused for`, three debug lines mentioning `are
  paused` and `is dropped` for a line, another line and the field's text, and all of them going once the
  pause passed), `aRefusalThatNamesNoWaitPausesForTheChatsOwnAndAnyOtherFailurePausesNothing`
  (`AppConfig.Chat.rateLimitCooldownFallback`), `whereTheCoachCannotBeWrittenToNothingIsOffered` (a coach
  whose account is gone, a build without chat, a model without a messenger), `blankWordsAndTooManyAreNotSent`
  and `theCoachIsCalledByTheFirstWordOfTheirName`. The schedule page's hand-over: `CoachScheduleRequestTests`
  (`lilyTests/Coaches/CoachScheduleRequestTests.swift`): `aRequestThatLandsSaysSoOnItsSheetAndDoneLeadsOnOnce`
  (`sent` with the booking and the moment, `request` kept, nothing led on and `canSubmitRequest` off, one
  info line mentioning `Request <id> went through`; then two calls of `finishRequest()`, one `onBooked` and
  one info line mentioning `sent page of request`), `aSwipeDownOnRequestSentLeadsOnToo` (and `beginRequest()`
  then opens none), `doneWaitsForAFirstMessageThatIsOnItsWay`,
  `aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet`
  (gone since 2026-12-18: its case is
  `CoachScheduleSentReadsTests.aReadThatShowsTheStartTakenLeavesTheSheetAndItsRequest`)
  and `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` (one info line mentioning `went through after
  its sheet closed`, none mentioning `sent page of request`, and nothing leading on a second time; since 2026-12-14 `aSwipeDownOnRequestSentLeadsOnToo` and `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` live in `CoachScheduleLandingTests`, see the items of that date); the
  suite's earlier tests of a request that lands now end on `sent` and lead on through `finishRequest()`
  (superseded 2026-12-16, the improvements round: the first test is `aRequestThatLandsSaysSoOnItsSheet`,
  `aSwipeDownOnRequestSentLeadsOnToo` is removed, the line `went through after its sheet closed` is gone (the
  host's reads `sheet of request <id> was down when it went through`), and no test calls `finishRequest()`: Done
  is `CoachScheduleHarness.tapDone()`, on the host; the item of that date at the end of this section)
  (`anotherRefusalKeepsTheSheetAndTheNextTryIsTheSameRequest`, `anEarlierRequestThatStandsCountsAsBooked`,
  `aLostAnswerIsFoundAndLeadsOn`), over `CoachScheduleHarness`, whose writer since Phase 2 writes through a
  `HeldBookingRepository`, a request a test can park, and whose page has a real `SessionMessenger`. As the
  composition root wires them: `AppDependenciesRequestSentTests`
  (`lilyTests/App/AppDependenciesRequestSentTests.swift`): `theSchedulePageIsGivenTheWayToWriteToItsCoach` and
  `aFirstMessageFromARequestThatWasSentStandsInTheConversationWithItsCoach`. Approve and invite:
  `ApproveInviteViewModelTests` (`lilyTests/Coaches/ApproveInviteViewModelTests.swift`, over
  `SpyCoachProfileStore`, the approval a closure that records what it was asked):
  `theFieldOpensOnTheGeneratedLineAndTheStoredUsualText`,
  `withoutAUsualTextTheFieldHoldsTheGeneratedLineAndTheSwitchWaitsForMore`,
  `theSessionIsWordedOnTheCoachsClock` (a device in New York: the own coach's zone, the booking's until the
  own coach is known), `approveAndSendApprovesWithTheFieldsTextTrimmed`, `approveWithoutAMessageSendsNone`,
  `aBlankOrOverlongTextIsNotSent` (`AppConfig.Coaches.invitationLimit`),
  `theUsualTextIsSavedAfterTheApprovalLanded` (the approval first),
  `theUsualTextIsSavedWithAnApprovalWithoutAMessageToo`,
  `aStoredUsualTextTheCoachDeletedIsRemovedOnlyWithTheSwitchOn`, `theSwitchGoesOffWhenWhatItWouldDoChanges`,
  `nothingIsSavedWhenTheApprovalDidNotLand`, `nothingIsSavedWithTheSwitchOffOrWithNothingNewToKeep`,
  `aFailedSaveOfTheUsualTextLeavesTheApprovalAlone` (one warning line mentioning the booking's id and `usual
  invitation was not saved`, the text in no line), `aSecondTapWhileTheApprovalIsOutIsDropped` and
  `theSheetStaysBusyUntilTheUsualTextIsSaved` (over a real own-coach store whose save is parked). The pane:
  `CoachingDashboardInviteTests` (`lilyTests/Coaches/CoachingDashboardInviteTests.swift`, over
  `CoachingDashboardHarness`): `approveRaisesTheInvitationAndSendsNothingYet`,
  `theSheetsApprovalCarriesTheMessageAndClosesTheSheet` (and the list is not read again),
  `theSheetsApprovalWithoutAMessageSendsNone`, `whereNoConversationIsOfferedApproveApprovesAtOnce` (over
  `NoChatMessaging`, `lilyTests/Support/ApproveInviteDoubles.swift`),
  `aRefusedMessageKeepsTheSheetForAnotherTry`, `aRequestThatMovedUnderTheSheetClosesIt`,
  `aStartThatPassedUnderTheSheetSendsNothingAndClosesIt`, `aTapOnASheetOnItsWayOutSendsNothingAgain` and
  `aSecondTapWhileTheApprovalIsOutIsDropped`. A session's page: `SessionPageInviteTests`
  (`lilyTests/Coaches/SessionPageInviteTests.swift`, over `SessionPageHarness`):
  `approveRaisesTheInvitationAndSendsNothingYet`, `theSheetsApprovalCarriesTheMessageAndClosesTheSheet`,
  `theSheetsApprovalWithoutAMessageSendsNone`, `onlyTheCoachIsOfferedTheInvitation`,
  `whereNoConversationIsOfferedApproveApprovesAtOnce`, `aRefusedMessageKeepsTheSheetForAnotherTry`,
  `aRequestThatMovedUnderTheSheetClosesIt`, `aRequestThatIsGoneClosesTheSheet`,
  `aStartThatPassedUnderTheSheetSendsNothingAndClosesIt` and `aSecondTapWhileTheApprovalIsOutIsDropped`;
  `SessionPageWriteTests.theCoachApprovesARequestFromThePage` still pins `approve()`, the approval without a
  message. A page's conversation: `SessionPageWriteTests.messageOpensTheConversationWithTheOtherSide` and
  `CoachPageViewModelTests.theChatCircleOpensTheConversationWithTheCoach` (the conversation handed to
  `onConversation`); on the path, through the composition root:
  `AppDependenciesSessionPageTests.aRequestOpensTheConversationWithItsCoachAndIsWithdrawnFromItsPage`
  (`lilyTests/App/AppDependenciesSessionPageTests.swift`); and what a landing then does:
  `AppNavigationCoachesTests.aLandingOnAPageCoveredByWhatItPushedLandsAnew` and
  `AppNavigationCoachesTests.aLandingOnThePageThatStandsShowsItAndPushesNothing`
  (`lilyTests/Navigation/AppNavigationCoachesTests.swift`). No unit test pins the coach page's chat on the
  path as the composition root wires it. A coach's page passed on: `CoachShareViewModelTests`
  (`lilyTests/Coaches/CoachShareViewModelTests.swift`, over `SpyPasteboard` and a `HeldSleep`):
  `theSheetIsOfTheCoachAndTheirLink` (one info line mentioning the coach's id and `opened`),
  `theCodeIsDrawnOnTheDeviceFromTheLink`, `withoutACodeTheSheetStillSharesTheLink` (one warning line
  mentioning `QR code`), `aCoachWithoutALinkHasNoSheet` (nothing logged, nothing copied),
  `copyPutsTheLinkOnThePasteboardAndConfirmsInPlace` (the sleep asked for
  `AppConfig.AssociatedLinks.copiedDuration`, a later copy's moment outliving an earlier one's cancelled
  timer, two info lines mentioning `copied`) and `theRootMakesTheSheetForTheCallersOwnCoach`; the page's
  link: `CoachLinkRouterTests.aGuestIsShownTheCoachByTheLink` and
  `CoachLinkRouterTests.aLinkToNobodyOpensAPageThatFindsNoCoach` (`lilyTests/Coaches/CoachLinkRouterTests.swift`:
  `shareLink` of a page that read its coach, and none for a page of nobody); the flow's:
  `CoachMeetingPointEditingTests.theEndSharesTheStoredCoachsLink`. The meeting point:
  `CoachMeetingPointEditingTests` (`lilyTests/Coaches/CoachMeetingPointEditingTests.swift`, over
  `CoachWizardHarness`: a real profile editor and own-coach store on fakes):
  `aCoachsMeetingPointIsSavedWithTheProfile`, `aMeetingPointTooLongIsNotSentAndAnEmptiedOneClearsIt`,
  `anEditOfAnOfferCarriesTheMeetingPointAlong` and `theFlowsPlacePageHoldsNextWhileTheMeetingPointIsTooLong`.
  No unit test pins `shareLink` of a page whose coach's account is gone (the sheet's model is:
  `aCoachWithoutALinkHasNoSheet`), `CoachingDashboardViewModel.ownCoach`, a sheet raised while the save of a
  usual text is still out, a typed meeting point latching the flow's dirty flag, or a `load()` already out
  that finds the coach paused or gone after the request went through (the start found taken is:
  `aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet`).
  (Since 2026-12-18 the start found taken, the offer found changed and the coach found paused are pinned by
  `CoachScheduleSentReadsTests`, which took that test's place.)
  On screen (`./scripts/ci.sh ui`):
  `lilyUITests/LilyCoachBookingTests+RequestSent.swift`
  (`testARequestSentSaysHelloAndTheMessagesStandInTheConversationWithTheCoach`,
  `testAHelloThatDoesNotGoShowsThePopupOnTheSheetAndKeepsItsWords`),
  `lilyUITests/LilyCoachingTests+ApproveInvite.swift` (`testTheCoachApprovesWithThePrefilledInvitation`,
  `testARequestIsApprovedWithoutAMessageFromItsPage`, `testATextOfTheCoachsOwnIsKeptForTheNextInvitation`),
  `lilyUITests/LilyCoachingTests+Share.swift` (since 2026-12-18 `LilyCoachSetupTests+Share.swift`)
  (`testACoachChangesTheMeetingPointAndTheirOwnPageOffersItsQRCode`,
  `testTheFlowTakesAMeetingPointAndItsEndOffersToShareThePage`),
  `lilyUITests/LilyCoachBookingTests+MeetingPoint.swift` (since 2026-12-18
  `LilyCoachSessionsTests+MeetingPoint.swift`)
  (`testASessionsPageSaysWhereExactlyTheTwoMeetAndSoDoesTheCoachsPage`) and
  `lilyUITests/LilyCoachBookingTests+ChatCards.swift` (since 2026-12-18 `LilyCoachSessionsTests+ChatCards.swift`)
  (`testAConfirmedSessionsCardInTheConversationOpensTheSession`: the card tapped in the conversation a
  session's page opened shows the session again, the conversation gone). The pause after a message refused
  as one too many, the removal
  of a stored usual text and the Coaching pane's share chip are not walked by a UI test.
- A new time, the notes and the panes' counts (2026-12-12, Phase 3), under `./scripts/ci.sh unit`. The page
  of free starts: `NewTimeViewModelTests` (`lilyTests/Coaches/NewTimeViewModelTests.swift`, over
  `NewTimeHarness`, `lilyTests/Support/NewTimeHarness.swift`: the starts a booking could move to scripted on
  the fake bookings boundary, the booking writer real over a `HeldBookingRepository` whose proposal can be
  parked, the clock held, what the page handed on each time it was left recorded):
  `thePageOpensOnTheSessionsWeekAndReadsTheStartsTheBookingCouldMoveTo` (one `moveSlots` request for the
  booking and the session's week, none for a second `load()`, the session's own hour `.taken`, one info line
  mentioning `New time of booking session opened by the booker`),
  `theStartTheSessionHasIsNeverAChoiceWhateverTheReadSays` (a read that calls it free: still `.taken`, no
  choice, nothing proposed), `theWeeksStopAtThisWeekAndAtTheHorizon` (and a session of this week opens on
  it), `onlyAFreeStartOfTheWeekOnScreenCanBeChosen` (`selectedEnd` an hour on, one choice at a time, another
  week lets it go; re-pinned 2026-12-13 as `onlyAFreeStartCanBeChosenAndItStaysWhileItsWeekIsOffScreen`:
  another week keeps it), `aChosenStartIsProposedAndThePageIsLeftWithTheBooking` (one write, one hand-over with
  the booker's proposal and the session's time kept, My sessions following, then no read, no second write
  and no look-up of the booking; one info line mentioning `New time of booking session proposed by the
  booker`), `theCoachProposesForASessionTheyCoach` (one change recorded), `nothingIsProposedWithoutAChoice`,
  `aSecondTapWhileTheProposalIsOutIsDropped` (the choice and the week standing meanwhile),
  `aChangeAnywhereReadsTheWeekAgainAndKeepsItsGridMeanwhile`,
  `aFailedReadOffersARetryAndAWeekWithoutAStartSaysSo` (`.failed` with the popup, the grid after `reload()`,
  `.empty` for a week none of the starts falls in) and `theClockIsNamedOnlyWhereTheDevicesIsNotTheCoachs`.
  What a refusal does: `NewTimeRefusalTests` (`lilyTests/Coaches/NewTimeRefusalTests.swift`, same harness):
  `aStartTakenMeanwhileIsReportedAndTheStartsAreReadAgain` (`.slotUnavailable`, one popup, two `moveSlots`
  requests, the choice gone with the start, the page not left, and another start then proposed),
  `aProposalThatMeetsAnotherOneIsReportedAndThePageIsLeft` (`.proposalExists`, one popup, one hand-over
  carrying the coach's proposal, one info line mentioning `can take no new time any more`, then nothing read
  or sent), `aBookingThatIsCalledOffOrHasBegunLeavesThePage` (`.bookingNotActive` and `.bookingStarted`),
  `aBookingThatIsGoneLeavesThePageWithNothing` (`.bookingNotFound`, `nil` handed on),
  `startsThatFindTheBookingGoneLeaveThePage` (never `.failed`, left once, nothing read by a `reload()`
  after) and `aRefusalWhoseBookingCannotBeReadKeepsThePage` (one popup: the read after a refusal is quiet).
  Through the composition root, on the mock world: `AppDependenciesNewTimeTests`
  (`lilyTests/App/AppDependenciesNewTimeTests.swift`):
  `aNewTimeIsPickedOverTheSessionsPageAndTheProposalLeadsBackToIt` (the page of starts on the Coaches path
  over the session's, popped by the proposal, the card on the session's page before its own read, which
  then confirms it; the withdrawal after its question), `aProposalThatLandsAfterItsPageWasLeftPopsNothing`,
  `theCoachsProposedTimeIsAcceptedOnTheSessionsPageAndTheSessionMoves`,
  `theCoachsProposedTimeIsDeclinedAfterTheQuestion`,
  `theCoachProposesFromASessionsPageAndAnswersAClientsProposal` and `aPageIsPoppedOnlyWhileItStandsOnTop`;
  `AppDependenciesNewTimeMoveTests` (`lilyTests/App/AppDependenciesNewTimeMoveTests.swift`):
  `aSessionIsMovedByHalfAnHourOverItsOwnTime` (the start half an hour later free on the page though the
  public slots read it taken), `aPausedCoachWhoseOfferIsGoneStillMovesASessionTheyHave` and
  `aProposalThatMeetsTheOtherSidesLeadsBackToTheSessionsPageWithItsCard`. No unit test pins a re-read of the
  starts that fails beside a grid on screen, or a cancelled read of the starts.
  A new time on a session's page, over `SessionPageHarness` (`lilyTests/Support/SessionDoubles.swift`, which
  since Phase 3 records the destinations a page handed to `onNewTime`, seeds a session with a proposal by
  either side and makes a writer whose writes about a new time can be parked;
  the fake's new writes are in `lilyTests/Support/SessionChangeDoubles.swift`): `SessionPageProposalTests`
  (`lilyTests/Coaches/SessionPageProposalTests.swift`): `newTimeLeadsOnToThePageOfFreeStarts` (`.newTime`
  last among the actions, one destination of the booking and the side with a way back, nothing written, one
  info line mentioning `New time asked for booking session by the booker`),
  `aSideThatMayNotProposeIsLedNowhere` (the booker of a request, anyone beside a proposal that stands,
  anything that has begun), `theCardSaysWhoProposesAndWhatTheReaderDoesAboutIt` (`.answers` with
  `answersProposal` and `hasAnswerToGive(at:)`; `.waits` with `withdrawsProposal` and the line that names
  whose answer is waited for), `theCardNamesBothDaysByTheirDate`, `theCardStandsOnlyWhileTheProposalDoes`
  (gone at the session's start and at the proposed one, to the second; `.reads` for a side this build cannot
  name), `aDeletedAccountIsNamedByItsPlaceholder`, `anAcceptedTimeMovesTheSessionOnItsPage` (no question,
  the time, the calendar's draft and the reminder following, My sessions following, no second read, one
  info line mentioning `moved to its proposed time`), `acceptingATimeProposedForARequestConfirmsItOnThePage`,
  `aDeclineAsksFirstAndTheSessionKeepsItsTime`, `theProposerWithdrawsAfterBeingAsked` (one change, the
  write's own; `saysNewTimeWasTaken(at:)` false), `eachSideDoesOnlyItsPart` and
  `anAnswerGivenPastTheStartSendsNothing`; `SessionPageProposalOutcomeTests`
  (`lilyTests/Coaches/SessionPageProposalOutcomeTests.swift`):
  `aRefusedAcceptIsReportedAndThePageShowsTheBookingAsItStands` (`.proposalNotFound`, one popup, no card),
  `anAcceptNamesTheProposalOnTheCardAndNeverTakesANewerOne` (the id the fake was named is the card's own;
  refused as `.proposalNotFound`, nothing moved, the page then showing the newer proposal),
  `aRefusedDeclineIsReportedAndThePageShowsTheBookingAsItStands` (`.bookingNotActive`, the session cancelled),
  `aWithdrawalThatFindsTheTimeAcceptedShowsTheSessionWhereItMovedAndSaysSo` (no popup,
  `saysNewTimeWasTaken(at:)` true, one info line mentioning `moved before its new time was taken back`; gone
  with the next change to the booking and not back when the moved session is read again),
  `aDeclineThatFailsKeepsTheCard`, `anAcceptWhoseAnswerWasLostStillMovesThePage`,
  `aDeclineAndAWithdrawalWhoseAnswersWereLostAreReadOffTheBooking`, `aSecondTapWhileAnAnswerIsOutIsDropped`
  and `nothingIsAskedOrOpenedWhileAWriteIsOut` (no second question during a withdrawal, no page of starts
  during an approval); `SessionPageHandOverTests` (`lilyTests/Coaches/SessionPageHandOverTests.swift`):
  `aProposalHandedBackStandsBeforeAnyReadAndThroughAFailedOne` (the card and no "New time" with nothing read;
  the confirming read failing with its popup and taking neither away), `aReadOlderThanTheHandOverIsDropped`,
  `aBookingHandedBackAfterARefusalShowsHowItStands`, `aBookingHandedBackAsGoneSaysSo` (`.gone`, one change
  for two hand-overs, no popup) and `theWayBackOutlivesItsPageQuietly` (the destination does not keep the
  page alive). `SessionPageViewModelTests.whatThePageOffersIsJudgedAtTheMomentItIsDrawnAt` now also pins
  `.newTime` among the actions until the start, for the coach of a request too. No unit test pins a booking
  handed back while a write of the page's own is out.
  The notes' sheet, over `SessionNotesHarness` (`lilyTests/Support/SessionNotesDoubles.swift`: the real
  booking writer behind `HeldNotesWriter`, whose save and removal can be parked and are recorded, and what a
  sheet handed to the section that raised it): `SessionNotesViewModelTests`
  (`lilyTests/Coaches/SessionNotesViewModelTests.swift`):
  `aFirstWriteOpensEmptyAndWaitsForWhatWasWorkedOn` (the homework alone is no notes),
  `anEditOpensOnTheStoredNotesAndSaveWaitsForAChange` (blanks around the words change nothing, taking the
  homework out is an edit), `saveWritesTheNotesHandsThemToTheSectionAndCloses` (one write, `replaced` `nil`,
  one change recorded, and the section's drawing of the answer over a page that still holds no notes),
  `aRefusedTextKeepsTheSheetAndTheWords` (`.contentRejected`, Save offered again, one debug line mentioning
  the id and `were not saved`), `aSaveThatDidNotLandKeepsTheSheet` (`.bookingNotEnded` and `.network`),
  `aSaveWhoseAnswerWasLostStillClosesTheSheetOnTheStoredNotes`, `aDraftOverItsLimitsIsNotSent` (each limit
  itself within it, counted in code points; nothing reached the writer),
  `aSecondTapWhileTheSaveIsOutIsDropped`, `anEditKeepsWhatWasNotTouchedAndWhenTheNotesWereWritten` (one
  save with both parts, `replaced` the notes the sheet opened on, one info line mentioning `Notes of booking
  c1 edited`) and `theSheetLogsIdsAndNeverTheNotes` (one line mentioning `Notes sheet opened` per sheet, `a
  first write` or `an edit`, and no word of the notes in any line); `SessionNotesRemovalTests`
  (`lilyTests/Coaches/SessionNotesRemovalTests.swift`): `nothingIsRemovedWhereNothingIsWritten`,
  `theRemovalOfNotesThatExistAsksFirst`, `theCoachsWordRemovesTheNotesHandsTheAnswerOnAndCloses` (whatever
  was typed meanwhile; the answer without notes beside the notes it took down; one info line mentioning
  `Notes of booking c1 removed`; the section drawing the invitation over a page that still holds the notes),
  `aRemovalThatDidNotLandIsReportedAndChangesNothing` (`.notYourBooking` and `.network`, two debug lines
  mentioning `were not removed`, the next try removing them), `aRemovalWhoseAnswerWasLostStillClosesTheSheet`,
  `whileTheRemovalIsOutNothingElseIsSent` and `whileTheSaveIsOutNoRemovalIsAskedOrSent`. Through the
  composition root, on the mock world: `SessionNotesCompositionTests`
  (`lilyTests/Coaches/SessionNotesCompositionTests.swift`):
  `theCoachWritesTheNotesOfAFinishedSessionAndItsPageReadsThem` (the page's read behind the save reaching
  what the write stored), `theCoachRemovesTheNotesAndTheInvitationStandsAgain`,
  `notesWrittenAgainAfterARemovalAreDrawnOverThePagesOlderCopies`,
  `thePersonWhoBookedReadsTheSeededNotesAndIsOfferedNoWayToWrite`,
  `aSaveTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheSheet` (`.bookingNotEnded` for a session still
  ahead, which the section offers no sheet for) and
  `aRemovalTheBackendRefusesIsToldOnTheSharedPopupAndKeepsTheNotes` (`.notYourBooking`). No unit test pins a
  tap on Save or on the removal after `isDone`.
  The panes' titles: `CoachPaneCountsTests` (`lilyTests/Coaches/CoachPaneCountsTests.swift`, over
  `CoachingDashboardHarness`, `lilyTests/Support/CoachingHarness.swift`, and the real bookings store, one
  scripted boundary answering both lists): `withNothingToAnswerEveryPaneKeepsItsName`,
  `eachPaneCountsWhatWaitsForTheCallerOnIt` ("My sessions · 2" and "Coaching · 3": the coach's proposals on
  the one, a request and the clients' proposals on the other),
  `aCountIsReadOffTheListsThatAreHeldAndAsksTheBackendNothing`
  (no number before the lists answered, two list requests in all, a proposal lapsing by the moment named
  with nothing read), `aTitleCountsAtTheMinuteThePaneIsDrawnAt` (equal to `agenda(at:).toAnswerCount` at
  the minute before a request's start and at it, whatever the model's own clock says) and
  `aListThatFailedAndAGuestsCountNothing`; as the root wires them,
  `AppDependenciesCoachTests.theMockWorldsNewTimesAreToAnswerAndCountedInThePanesTitles`
  (`lilyTests/App/AppDependenciesCoachTests.swift`). The Coaching pane:
  `CoachingDashboardPreloadTests.theTitleCountsTheNewTimesClientsProposedBesideTheRequests` (the coach's own
  proposal counting nothing, a session that began leaving the count by the clock),
  `CoachingDashboardViewModelTests.aNewTimeAnsweredOnTheSessionsPageLeavesToAnswerAtOnce` (accepted through
  the harness's `screensWriter`, a `CoachSideBookingWriter` over the pane's ledger: out of "To answer" and
  the count with no list request, the session at its new time, and the pane's next read agreeing) and
  `CoachSideAnswersTests` (`lilyTests/Coaches/CoachSideAnswersTests.swift`):
  `anAnswerIsNewerOnlyThanAListReadBeforeItsWrite`, `theScreensWriterKeepsWhatItAnswersForTheCoachsSideAlone`,
  `aPanesOwnWriteShowsOnceAndALaterReadIsTheNewerWord` and `anAnswerAtAnotherStartStandsWhereThatStartBelongs`
  (the backend's order restored). What the agenda holds of proposals and of the sessions that are over is
  pinned with the models (`CoachingAgendaProposalTests`, `CoachingAgendaRecentTests`,
  [`../Models/EGM.md`](../Models/EGM.md)), the fold with `ListFoldTests` (`lilyTests/UI/ListFoldTests.swift`).
  No unit test pins notes written on a session's page showing on the pane before its next read. The
  coach's schedule: `CoachingScheduleProposalTests.aHalfHourAProposedTimeHoldsIsNoToggleAndLeadsToItsBooking`
  (`lilyTests/Coaches/CoachingScheduleProposalTests.swift`: `.proposed` cells for the proposed hour, no
  toggle on them and toggles around them, the booking handed to `onOpenRequest`, nothing written). My
  sessions: `MySessionsViewModelTests.aNewTimeToAnswerStandsFirstUntilItIsAnswered` (the agenda's `toAnswer`,
  emptied by a decline through the writer with no list request). The booking page has no new test in this
  phase: `CoachScheduleViewModelTests` (`theWeeksStopAtThisWeekAndAtTheHorizon`, `onlyAFreeStartCanBeChosen`,
  `theZoneIsNamedOnlyWhenTheClocksDiffer`) still pins the week's arrows, the choice with `isSelected(_:)`
  and the zone note, now through `WeekSpan` and the protocol's extension.
  On screen (`./scripts/ci.sh ui`): `lilyUITests/LilyCoachBookingTests+NewTime.swift` (since 2026-12-18
  `LilyCoachSessionsTests+NewTime.swift`)
  (`testACoachsProposedTimeIsAcceptedOnTheSessionsPageWhichThenShowsIt`,
  `testACoachsProposedTimeIsDeclinedAfterAQuestionAndTheSessionKeepsItsTime`,
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime`: on the page of starts the start the session has
  reads taken and the one half an hour later free; proposed, the page leaves for the session's, which says
  at once whom the new time waits for), `lilyUITests/LilyCoachingTests+NewTime.swift`
  (`testTheCoachProposesANewTimeFromASessionsPageAndWaitsForTheAnswer`: the bar's button off until a start
  is chosen, the proposal leading back to the session, no second "New time", Withdraw after its question),
  `lilyUITests/LilyCoachBookingTests+ToAnswer.swift` (since 2026-12-18 `LilyCoachSessionsTests+ToAnswer.swift`)
  (`testMySessionsOpensOnWhatIsToAnswerAndItsRowOpensTheSession`: the pane's title counting one, before and
  after the row's page), `lilyUITests/LilyCoachingTests+Pane.swift`
  (`testThePaneReadsTopDownAndARequestOpensItsSession`: the heading and the title counting three, the new
  time a client proposed under the requests with no answer of its own; four since 2026-12-12, Phase 4, with
  the pack Piotr asks for), `lilyUITests/LilyCoachingTests.swift`
  (`testARequestIsApprovedAndAnotherDeclined`: the heading and the title counting down from three to the
  proposal alone, which the pane cannot answer; since 2026-12-12, Phase 4, from four to two, the pack's
  request and that proposal), `lilyUITests/LilyCoachingTests+Notes.swift`
  (`testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem`,
  `testTheCoachRemovesTheNotesAfterTheQuestionAndTheInvitationStandsAgain`),
  `lilyUITests/LilyCoachBookingTests+Notes.swift` (since 2026-12-18 `LilyCoachSessionsTests+Notes.swift`)
  (`testAFinishedSessionsPageShowsTheCoachsNotesAndHomework`)
  and `lilyUITests/LilyCoachingTests+Recent.swift` (`testTheCoachOpensAFinishedSessionFromRecentSessions`).
  The tests find a pane by `lilyUITests/LilyUITestCase+CoachPanes.swift` (`coachPane(_:)`,
  `assertCoachPane(_:counts:_:)`: a title that is the pane's name alone or its name and a count), never by
  its exact label. No UI test walks a refused save or removal of the notes, a refusal's popup over the page
  of starts, the line of a withdrawal the other side's accept overtook, or a tap on a half hour a proposed
  time holds on the coach's schedule.
- Phase 4 (2026-12-12, session packs), how it stands: the suites and walks below pin the rules. After the
  review's fixes of 2026-12-12 evening nothing could be run on a simulator (a fault of the machine's
  simulator service, `docs/notes/build-test-and-simulator.md`, same date): the tree compiles for all three
  targets and lints, and the unit and UI numbers are owed (`./scripts/ci.sh unit`, `./scripts/ci.sh ui`,
  from the repository root, once it can run again). No number is claimed here.
- "Get a pack" (2026-12-12, Phase 4), `./scripts/ci.sh unit`: `PackRequestViewModelTests` in
  `lilyTests/Coaches/PackRequestViewModelTests.swift`, over `PlayerPackHarness`
  (`lilyTests/Support/PlayerPackDoubles.swift`: a scripted packs boundary, `FakePackRepository` of
  `lilyTests/Support/PackDoubles.swift`, under the real `MyPacksStore`, the real `PackWriter` through
  `HeldPackRepository`, which can hold a write while a test acts, and the real `SnapshotPackRequestLedger`):
  `aRequestThatLandsSaysSoOnItsSheetAndItsClosingLeadsOnOnce` (`sent` with the pack, one
  `went through` line and one `sent page ... closed` line, led on once),
  (superseded 2026-12-16, the improvements round: renamed `aRequestThatLandsSaysSoOnItsSheet`, which ends on the
  sheet still up and nobody led on; the closing and the leading on are the host's, pinned by
  `PackSheetHostTests`)
  `aRefusalKeepsTheSheetAndTheNextTryKeepsTheClientId`, `aRequestOverTheDaysCapIsReportedAndKeepsTheSheet`
  (the writer's `Create failed for pack` line at warning), `aRequestWhoseAnswerWasLostIsFoundUnderTheIdTheSheetKept`,
  `aSecondTapWhileTheRequestIsOutIsDropped`, `anOfferThatChangedClosesTheSheetOnceTheCoachIsReadAgain`
  (`isOutdated(by:)`, another length among the cases), `nothingReadLaterClosesTheSheetOfARequestThatWentThrough`
  and `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`. The id across sheets, over the same harness:
  `PackRequestRepeatTests` in `lilyTests/Coaches/PackRequestRepeatTests.swift`
  (`aRepeatOnANewSheetFindsTheStoredPackUnderTheIdTheDeviceKept`,
  `anotherPackAnotherPriceAnotherLengthAndAnotherCallerGetIdsOfTheirOwn`,
  `theIdOutlivesItsSheetAndGoesWithTheSession`, `theIdIsKeptOnlyWhileItsRequestMayStillWait`,
  `aRepeatThatFindsTheEarlierRequestEndedAsksAnew`: one `had ended` line, the second request under another
  id); the ledger's own rules are in [`../Implementations/EGM.md`](../Implementations/EGM.md). What the
  coach's page offers: `CoachPagePacksTests` in `lilyTests/Coaches/CoachPagePacksTests.swift`
  (`aPackIsOfferedToWhomABookingIs`, `thePageReadAgainClosesASheetWhosePackTheOfferNoLongerLists`). Not
  pinned by a test: a second sending that also finds an ended pack (the sheet then stays, its id kept).
- "My packs" (2026-12-12, Phase 4), same command: `MyPacksViewModelTests` in
  `lilyTests/Coaches/MyPacksViewModelTests.swift` over `PlayerPackHarness`
  (`theSectionListsApprovedPacksThenRequestsAndLeavesOutTheEnded`, `eachCardSaysWhatItsStatusShows`,
  `aPackWithNothingLeftSaysSoAndOffersNoBooking`, `closeAsksFirstAndAClosedPackLeavesTheSection`,
  `withdrawAsksFirstAndAWithdrawnRequestLeavesTheSection`, `aRefusedCloseIsReportedAndKeepsTheCard` (one
  `was not changed` line at debug), `bookASessionOpensTheCoachsScheduleOnThePacksOffer` (the path's top is
  `CoachScheduleDestination(coach:offerID:)` with the pack's offer),
  `aSecondTapWhileTheCoachIsReadOpensNothingMore`, `aPausedCoachGetsTheirPageAndAFailedReadOpensNothing`,
  `aCallerWhoLeftAndAListThatLeadsNowhereOpenNothing`,
  `thePaneWaitsForThePacksBeforeItSaysThereAreNoSessions`) and `MyPacksStaleCardTests` in
  `lilyTests/Coaches/MyPacksStaleCardTests.swift` (`aPackTheBackendNoLongerHasLeavesWithThePanesNextRead`,
  `aRequestTheCoachAnsweredMeanwhileBecomesTheApprovedPacksCard`,
  `aSecondTapWhileACloseOrAWithdrawalIsOutIsDropped`, `theSectionsArrivalFollowsTheReadAndNotTheCards`
  (re-pinned 2026-12-13 as `theCardsFollowWhichPacksAreListed`, with `phase` gone),
  `aCountOutOfRangeFillsTheMeterWithinItsBounds`), over the same harness. Not
  pinned by a test: the info, warning and error lines of `book(_:)`, the change recorded for a coach who
  is gone, and the open point of `book(_:)`: the suite pins that the schedule opens on the pack's offer, the
  store's oldest-first rule is pinned in `MyPacksStoreTests` ([`../State/EGM.md`](../State/EGM.md)), and
  no test holds two bookable packs of one offer and taps the newer one's card.
- The packs on the Coaching pane and the pane's reads (2026-12-12, Phase 4), same command:
  `CoachingPacksViewModelTests` in `lilyTests/Coaches/CoachingPacksViewModelTests.swift`, over
  `CoachingPacksHarness` (`lilyTests/Support/CoachingPackDoubles.swift`: the store and the real pack writer
  on a fake boundary, the test user as the coach), with `ParkedPackWriter` for the writes that are out
  (`thePaneReadsTheCoachsSideOfTheStoreAndLaysItOut`, `aFailedReadIsReportedByTheStoreAndCountsNothing`,
  `aQuietReadAnswersItsFailureAndLeavesTheTellingToTheNextThatIsNot`,
  `anApprovalLeavesToAnswerAtOnceAndStandsUnderPacksWithoutASecondRead`,
  `aDeclineAsksFirstAndThenTurnsTheRequestDown`, `aCloseAsksFirstAndThenEndsThePack`,
  `aSecondTapWhileAWriteIsOutIsDropped`, `aSecondTapWhileACloseIsOutIsDropped`,
  `aRowThatIsNoLongerToAnswerSendsNothing`, `aGuestIsAskedNothing`; the log lines they count are the
  writer's, `Pack <id> approved`, `declined` and `closed by the coach`). `CoachingPaneReadsTests` in
  `lilyTests/Coaches/CoachingPaneReadsTests.swift`, over `CoachingDashboardHarness`
  (`lilyTests/Support/CoachingHarness.swift`, which since Phase 4 carries a `FakePackRepository`, a
  `MyPacksStore` on the harness's caller and change counter, `makePacksViewModel()` and
  `seedPackRequest(_:)`): `aLookReadsBothListsAndAsksNothingWhileTheyAreFresh`,
  `aLookThatFailedOnBothListsIsToldOnce` (one popup per look, and a refresh that failed does not go on to
  the own coach), `aFailedReadOfThePacksAloneIsToldOnceAndLeavesTheBookingsRead`,
  `aFailedReadOfTheBookingsLeavesThePacksReadAndCounted`,
  `whatTheTitlesQuietReadsKeptIsToldOnceWhenThePaneIsLookedAt`,
  `thePacksKeptFailureIsToldOnceTheBookingsAnswer` (the open point as built: the packs' failure stands
  silent behind the bookings' and is told by the first look the bookings answer, if the packs still fail),
  `aLookAfterAWriteOnAPackThatIsGoneTakesItsRowAway`, `aRefreshReadsTheOwnCoachOnceBothListsAnswered` and
  `aGuestIsAskedNothing`. That the dashboard's reads answer:
  `CoachingDashboardPreloadTests.thePanesReadsAnswerWhetherTheListStandsRead`. The title:
  `CoachPaneCountsTests` (`thePacksAskedOfTheCoachCountOnCoaching`: counted once the coach's side answered,
  an approved pack counts no more, the caller's own request counts nowhere;
  `aCountOfPacksIsReadOffTheStoreAndAsksNothing`: one read by the store, none for a count, and a guest's
  packs count none). The sheet's lines: `ApproveInviteViewModelTests.aSessionTakenFromAPackIsWordedAsOneNotWithAPrice`
  (since 2026-12-13: `offerLine` is the booking's `offerFact`, without a price for a session taken from a
  pack, and `packLine` is "From a pack of 5" for it and `nil` for a session asked for by itself).
  Not pinned by a test: the debug line of `CoachingPacksViewModel`.
- A session from a pack on the booking page (2026-12-12, Phase 4), same command, both suites over
  `CoachScheduleHarness` (`lilyTests/Support/CoachScheduleHarness.swift`, which since Phase 4 carries a
  `FakePackRepository` and a `MyPacksStore`, and makes a page `withPacks` or without): `CoachSchedulePackTests`
  in `lilyTests/Coaches/CoachSchedulePackTests.swift`
  (`aSessionOfAnOfferTheCallerHoldsAPackOfIsTakenFromItByDefault`, `theSwitchPaysForThisOneInsteadAndBack`
  (the request keeps its `clientBookingId` across the switch), `withoutAPackOfTheOfferASessionIsBookedByItself`,
  `aPackWithNoSessionLeftIsReportedReadAgainAndTheRequestFallsBackToThePrice`,
  `aPackThatIsNoLongerActiveIsReportedReadAgainAndTheRequestFallsBackToThePrice`,
  `aPackThatIsGoneIsReportedReadAgainAndTheRequestFallsBackToThePrice` (one `falls back to the price`
  line), `aRefusalThatIsNotThePacksKeepsThePackOnTheRequest`,
  `aKeptRequestWhosePackEndedIsTakenUpAgainAtThePrice`, `thePageOpensOnTheOfferItWasOpenedFor`) and
  `CoachSchedulePackReadTests` in `lilyTests/Coaches/CoachSchedulePackReadTests.swift`
  (`aRequestBegunBeforeThePacksAnsweredIsTakenFromThePackOnceTheyDo` (one `is taken from pack` line),
  `aKeptRequestTakesThePackThatArrivedSinceUnlessTheCallerChoseThePrice`,
  `theSwitchDoesNothingWhileTheRequestIsOut`, `aRefusedPackLeavesTheRequestToTheCallersNextPackOfTheOffer`
  (one `goes on to the caller's next pack` line), `whatThePackHasLeftFollowsTheSessionBookedFromIt`). The
  writer's and the store's side of the count is in [`../Implementations/EGM.md`](../Implementations/EGM.md)
  and [`../State/EGM.md`](../State/EGM.md) (`BookingWriterPackTests`, `BookingWriterPackCountTests`,
  `MyPacksStoreTests`). Not pinned by a test: the open point of the switch, a request whose answer was lost
  and which is flipped before it is sent again (the suites pin that the id stays, not what the repeat under
  it earns), and that a failed quiet read of the packs leaves the request at the price with nothing told on
  the page.
- Phase 4 as rendered, against the mock world (`./scripts/ci.sh ui`, each a file of an existing class, so
  no shard changed): `lilyUITests/LilyCoachesTests+Packs.swift`
  (`testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks`), `lilyUITests/LilyCoachBookingTests+Packs.swift`
  (`testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo`,
  `testARequestForAPackIsWithdrawnAfterTheQuestion`), `lilyUITests/LilyCoachBookingTests+PackCards.swift`
  (`testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions`,
  `testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`), `lilyUITests/LilyCoachingTests+Packs.swift`
  (since 2026-12-18 `LilyCoachSetupTests+Packs.swift`)
  (`testTheCoachApprovesAPackRequestAndTheCountFollows`,
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion`,
  `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage`) and `lilyUITests/LilyCoachingTests+PackCards.swift`
  (`testThePacksCardInAClientsConversationLandsOnTheCoachingPane`,
  `testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`). The Coaching walks that count "To
  answer" count the pack Piotr asks for since Phase 4 (marked above). The switch "Pay for this one instead"
  is seen on the request's sheet (`testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo`) and never
  flipped. No UI test walks Close on a pack from My sessions, a pack with nothing left, a refused request
  for a pack on its sheet, a failed read of either list on the Coaching pane, or the approval sheet's line
  for a session taken from a pack.
- The corrections round (2026-12-13), under the same command; this entry names what pins each fact and
  claims no run. The weeks as pages and what is read ahead: `CoachScheduleWeeksTests`
  (`lilyTests/Coaches/CoachScheduleWeeksTests.swift`: `theWeeksAreThePagesFromThisWeekToTheHorizon`,
  `theWeekAfterIsThereBeforeItIsShownAndTheOneAfterItIsReadAsThePageMoves`,
  `aFailedReadAheadIsQuietAndItsWeekIsReadAgainOnceItIsOnScreen` (no popup and no mark; a fault counted at
  error, a refusal at warning, both by the fragment `Reading ahead`),
  `aStartChosenAPageAwayStaysChosenAndIsJudgedByItsOwnWeek`). The reads as the page's own:
  `CoachScheduleReadsTests` (`lilyTests/Coaches/CoachScheduleReadsTests.swift`:
  `aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice`,
  `aFingerCrossingTheHalfWayPointBackAndForthMakesOneRequest`, `aMoveTakesDownNoReadThatIsOut`,
  `aReadThatFailsAfterThePageMovedOnIsToldToNobody`, `thePageThatLeavesTheScreenEndsWhatIsOut`,
  `aReloadWaitsForTheWeekOnScreenAndTheReadAheadFollows`; over `CoachScheduleHarness` with
  `lilyTests/Support/HeldCoachRepository.swift`). The page of a new time: `NewTimeWeeksTests`
  (`lilyTests/Coaches/NewTimeWeeksTests.swift`:
  `theWeekAfterIsReadWithTheOneOnScreenAndTheWeekBeforeOnceAsThePageOpens`,
  `noWeekIsReadBehindAPageThatOpensOnItsFirstAndAWeekBehindIsReadWhenItIsShown`, `aFailedReadAheadIsQuiet`
  (the same two levels), `aStartChosenAPageAwayIsReadAgainAfterARefusal`,
  `aMoveOntoAWeekWhoseReadAheadIsOutWaitsForItAndAsksForNothingTwice`,
  `aRefusedProposalIsNotHeldByTheReadAhead`, `thePageThatLeavesTheScreenEndsWhatIsOut`). Re-pinned in the
  older suites: `CoachScheduleViewModelTests.anotherOfferLetsTheChoiceGoAndAnotherWeekKeepsIt` and
  `aCancelledCallerAsksForNothing`,
  `NewTimeViewModelTests.onlyAFreeStartCanBeChosenAndItStaysWhileItsWeekIsOffScreen`. What a page keeps
  and asks for next is pinned on the value, `KeptWeeksTests` ([`../Models/EGM.md`](../Models/EGM.md)).
  `StartsFlight` has no suite of its own: it is exercised through the two pages' suites above, whose reads
  are held and released through `CoachScheduleHarness`. The recovery after a refused read is still
  `CoachGoneTests`' (`lilyTests/Coaches/CoachGoneTests.swift`). The worst case named under Invariants, four
  requests after a change anywhere, is read off the code: no suite was found that counts it.
- The corrections round (2026-12-13), cards and folds: `MySessionsFoldTests`
  (`lilyTests/Coaches/MySessionsFoldTests.swift`: `whatWasCalledOffAndWhatIsOverStartFolded`,
  `anOpenSectionShowsItsSessionsABatchAtATime`, `aSessionCancelledJoinsTheFoldedSectionBehindItsHeading`),
  `MySessionsViewModelTests` (`aRequestAsksBeforeItIsWithdrawn`,
  `theQuestionIsWordedForARequestAndForASession`), `SessionPageWriteTests`
  (`aRequestAsksBeforeItIsWithdrawnAndTheAnswerTakesThePage`,
  `thePagesQuestionIsTheCardsAndAQuestionLeftOpenPastTheStartSendsNothing`; renamed 2026-12-15 with what it
  pins, `thePagesQuestionIsTheCardsAndAConfirmPastTheStartIsToldByTheRefusal`),
  `CoachingDashboardAnswerTests.aCardOpensItsSessionsPageAsTheCoach` and
  `MyPacksStaleCardTests.theCardsFollowWhichPacksAreListed`. Not pinned by a unit test: that a fold's
  change offers the coaches of the cards that came into view to the fetch-ahead. On screen
  (`./scripts/ci.sh ui`): `lilyUITests/LilyCoachBookingTests+Cards.swift` (since 2026-12-18
  `LilyCoachSessionsTests+Cards.swift`)
  (`testPastStandsFoldedAndACardsActionsAreOneFamily`,
  `testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`),
  `lilyUITests/LilyCoachBookingTests+Withdrawal.swift`
  (`testAWithdrawnRequestLeavesItsCardInTheConversationWithTheCoach`,
  `testARequestsPageAsksBeforeItIsWithdrawn`), `lilyUITests/LilyCoachingTests+Cards.swift`
  (`testACardIsOneTapToItsSessionAndThePageLeadsOnToThePerson`) and
  `lilyUITests/LilyCoachBookingTests+Weeks.swift` (`testADragOnTheGridPagesToTheComingWeekAndBack`,
  `testAChosenStartStaysTheBarsWhileAnotherWeekIsOnScreen`). No UI test taps "Show more" under a folded
  section (no identifier of it is read in `lilyUITests`), and none walks a week whose read failed.
- The corrections round (2026-12-13), the share, the area and the venue: `CoachPageShareTests`
  (`lilyTests/Coaches/CoachPageShareTests.swift`: `theShareStandsAndActsFromTheOpenersCopyToTheAnswer`,
  `aPageOpenedOnTheCachedCoachSharesBeforeItsRead`, `aPageOpenedByIdAloneAwaitsItsCoachWithTheActionOff`,
  `aPageWhoseFirstReadFailedOffersNoShareUntilItIsReadAgain`, `aFailedReadKeepsTheShare`,
  `theCallersOwnPageRaisesItsSheetInEveryPhase`, `aCoachWhoseAccountIsGoneHasNothingToPassOn`),
  `CoachShareViewModelTests.theSheetsShareHandsOnItsLinkNamedByTheCoach`, `CoachPageAreaTests`
  (`lilyTests/Coaches/CoachPageAreaTests.swift`: `theAreaIsNamedOncePerPageAndKeptWithTheCachedCoach`,
  `aCoachWithAVenueIsNeverAskedAbout`, `aFailureIsQuietLoggedOnceAndNotTriedAgain`,
  `aCoachWhoMovedIsAskedAboutAgain`, `theCacheKeepsANameWithItsCoachAndForItsSpot`,
  `thePageSaysRoughlyWhereOnceTheAreaIsNamed`, `theMockNamesEverySpotAfterTheDemoCity`),
  `CoachProfileEditorTests` (`theAreaIsNamedOnTheDeviceOncePerSpotAndOnlyOnceChosen`,
  `aStoredCoachsAreaIsNamedForTheCoachAndIsNothingToSave`) and `CoachVenueSpotTests`
  (`lilyTests/Coaches/CoachVenueSpotTests.swift`:
  `thePlacePageHoldsNextWhileATypedVenueHasNoSpotOfItsOwn`,
  `theProfilePagesSaveIsHeldWhileTheVenueHasNoSpotOfItsOwn`,
  `theAreasRowKeepsItsNameOverASaveThatBringsTheSpotBackCoarser`). The step a venue-less coach's distance
  is said in is pinned on the model (`CoachStoredSpotTests.theDistanceToAnAreaIsNeverSaidFinerThanItsSpotIsKept`,
  [`../Models/EGM.md`](../Models/EGM.md)); no test asks `CoachListViewModel.distanceText(for:)` of a coach
  without a venue. On screen: `lilyUITests/LilyCoachesTests+Share.swift`
  (`testTheShareOfACoachsPageRaisesTheSystemsSheetOnTheFirstTap`,
  `testACoachsOwnPageRaisesItsSheetOnTheFirstTapAndTheSheetSharesTheLink`),
  `lilyUITests/LilyCoachBookingTests+Venue.swift`
  (`testACoachWithoutAVenueIsFoundWithADistanceBookedAndOffersNoWayThere`) and
  `lilyUITests/LilyCoachingTests+Venue.swift` (since 2026-12-18 `LilyCoachSetupTests+Venue.swift`)
  (`testTheFlowIsFinishedWithoutAVenueAndTheLastLookSaysSo`). The share button's lost tap was found by
  reading and cannot be proven on the simulator; it is unverified on a phone.
- (2026-12-14, after the judges looked) Under `./scripts/ci.sh unit`. When a request leads on
  (superseded 2026-12-16, the improvements round: of the three tests named next only
  `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` remains; no suite calls `finishRequest()` or
  `requestSheetGone()`, which are gone; and `CoachScheduleView` presents no sheet and has no `onDismiss`; the
  item of that date at the end of this section):
  `CoachScheduleLandingTests` (`lilyTests/Coaches/CoachScheduleLandingTests.swift`:
  `aSwipeDownOnRequestSentLeadsOnToo`, nothing within the update that cleared the sheet's request and one
  landing a turn later; `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce`, the sheet gone before the
  answer; `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone`), and the suites that led on
  through `finishRequest()` alone now say the sheet has gone first (`requestSheetGone()`):
  `CoachScheduleRequestTests` (`aRequestThatLandsSaysSoOnItsSheetAndDoneLeadsOnOnce`,
  `doneWaitsForAFirstMessageThatIsOnItsWay`, `anEarlierRequestThatStandsCountsAsBooked`,
  `aLostAnswerIsFoundAndLeadsOn`), `AppDependenciesRequestSentTests.aRequestFromTheSchedulePageLandsOnMySessions`,
  `CoachRequestCountTests.aRequestThatGoesThroughCostsItsPostAndNoReadAfterIt` and
  `OfferChangedTests.aRequestThatLandedReadsNothingMore`. The area's search field: `CoachAreaFieldTests`
  (`lilyTests/Coaches/CoachAreaFieldTests.swift`: `aStoredCoachsFieldReadsTheAreasNameAndThatIsNoEdit`,
  `aFilledNameLeavesTheDraftAsStoredSoAFresherCoachIsAdopted`,
  `typingSearchesAndTheFieldReadsTheAreaAgainOnceTheSearchIsOver`, `aTappedPlacesOwnNameStandsInTheField`,
  `aSpotSetOnTheMapPutsItsAreasNameInTheField`). Not pinned by a unit test: the black screen itself, which is
  the system's drawing of a stack replaced under a closing sheet and was seen on film only (the round's
  `shots/films2/request-sent-done-2` and `request-sent-swipe-2`); that the view calls `requestSheetGone()`
  from `onDismiss` is read from `CoachScheduleView`. No run and no numbers are recorded here.
- (2026-12-15, the last wave) Under `./scripts/ci.sh unit`; the suites were read, not run, and no numbers
  are recorded here.
  - A cancel's question: `MySessionsCancelQuestionTests` (`lilyTests/Coaches/MySessionsCancelQuestionTests.swift`:
    `aRequestApprovedBehindItsQuestionIsNotCancelledOnIt`, the question put again by the session's name and
    a yes to that one cancelling; `aRequestDeclinedBehindItsQuestionDropsTheQuestion`;
    `aSessionMovedBehindItsQuestionIsAskedAboutAgain`; `aConfirmAfterTheStartIsToldByTheBackendsRefusal`;
    `aBookingTheStoreDoesNotListIsSentAsAsked`) and `SessionPageCancelQuestionTests`
    (superseded 2026-12-18, the fixes before the merge: the two are
    `aSessionMovedBehindItsQuestionIsToldAndNotAskedAboutAgain`, in both suites, and
    `aBookingTheStoreDoesNotHoldIsNotCancelled`, each renamed with what it pins; the item of that date at the end of
    this section)
    (`aRequestApprovedBehindItsQuestionIsNotCancelledOnIt`, `aRequestDeclinedBehindItsQuestionDropsTheQuestion`,
    `aSessionMovedBehindItsQuestionIsAskedAboutAgain`, `aBookingThatStillStandsAsAskedIsCancelledOnTheCallersWord`,
    `aBookingStandsAsAskedWhileItsStatusAndStartHold`), with
    `SessionPageWriteTests.thePagesQuestionIsTheCardsAndAConfirmPastTheStartIsToldByTheRefusal` (renamed from
    `…AQuestionLeftOpenPastTheStartSendsNothing` with what it pins). Not seen on a simulator: the alert put
    again, since no mock route approves or moves a booking behind a question that stands.
  - The pages of starts: `CoachScheduleWeeksTests.aStartTheNewestAnswerHoldsAsTakenIsNoChoice` and
    `NewTimeWeeksTests.aStartTheNewestAnswerHoldsAsTakenIsNoChoice`.
  - The landing: `CoachScheduleLandingTests` has five tests now, with
    `aSheetRaisedAgainBeforeTheFirstHadGoneIsNotForgotten` and
    `aRequestThatWentThroughAfterItsPageClosedLeadsOnWithoutTheSheetsWord` beside the three of 2026-12-14;
    that the page being left opens no other request is part of `aSwipeDownOnRequestSentLeadsOnToo`.
    (Superseded 2026-12-16, the improvements round: three tests now.
    `aRequestThatWentThroughAfterItsPageClosedLeadsOnAtOnce` is the renamed `…LeadsOnWithoutTheSheetsWord`,
    `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` now also pins that the page being left opens no
    other request, and `aRequestTheSheetCannotBeRaisedForIsLetGo` is new; `aSwipeDownOnRequestSentLeadsOnToo`,
    `aSheetRaisedAgainBeforeTheFirstHadGoneIsNotForgotten` and
    `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone` are removed.)
  - The area's field: `CoachAreaFieldTests.aSaveThatAnswersBeforeTheGeocoderDoesNotLeaveTheLastAreasNameInTheField`
    (the field follows the row to the new town, and a geocoder that could not be asked leaves neither under
    the last one's). The typed venue over a stored area:
    `CoachVenueSpotTests.aVenueTypedByACoachStoredWithoutOneIsHeldAndAStoredVenueIsRenamedFreely`.
  - Known and left, each open: a notice tapped while the request's sheet stands on the schedule page was
    not filmed; the 0.5 to 0.8 s between "Request sent" closing and My sessions standing is the landing's
    own cost (simulator, debug build), measured and not changed.
    (Superseded 2026-12-16, the improvements round: a notice tapped while the request's sheet stands is decided
    and pinned, the sheet yields to the notice's screen and the request leads nowhere, and is still not filmed;
    and the caller is led on under the sheet, so no landing is waited for after it closes. The item of that date
    below.)
- (2026-12-15 and 2026-12-16, the improvements round) Under `./scripts/ci.sh unit`; the suites were read, not
  run, and no numbers are recorded here.
  - The folds (2026-12-15): `MySessionsFoldTests.theColumnIsToldWhichFoldedCardsAreDrawn` (new, beside the three
    of 2026-12-13): `[[], []]` while both sections are folded, the first batch once "Past" is opened, every card
    after `showMore(of:)`, the batch again after `showLess(of:)`, both sections in their order once "Called off"
    is opened too, and an empty array again for a section folded.
    `ListFoldTests.twoTapsInARowEndWhereTwoTapsAlwaysEnd` (`lilyTests/UI/ListFoldTests.swift`, new) pins the
    fold's rule under it: two toggles leave a folded section folded and an open one open on its first batch. How
    the section is drawn is the view's (`FoldedSessionsSectionTests`, [`../Views/EGM.md`](../Views/EGM.md)).
  - The schedule page and its sheet (2026-12-16), over `CoachScheduleHarness`, which now gives the page a real
    `SessionRequestSheetHost`: the wait for the sheet to stand whole and the frame of an early Done are held
    (`letTheSheetStandWhole()`, `tapDone()`), and `ledOnUnderSheet` and `booked` record the two ways the host
    leads on, as `SentRequest`s. `CoachScheduleRequestTests` has twelve tests:
    `aRequestThatLandsSaysSoOnItsSheet` (renamed from `aRequestThatLandsSaysSoOnItsSheetAndDoneLeadsOnOnce`: the
    sheet still up, the host's `sent` the page's own, nobody led on, one line mentioning `Request <id> went
    through`; after Done one landing under the sheet and none without it, and Continue opening no second
    request), `doneWaitsForAFirstMessageThatIsOnItsWay` (now by the host's `isHeld` and `finish()`) and the
    others under the names they had. `CoachScheduleLandingTests` has three:
    `aRequestThatWentThroughAfterItsPageClosedLeadsOnAtOnce` (renamed from `…LeadsOnWithoutTheSheetsWord`: one
    landing with no sheet up, none under one, one line mentioning `sheet of request <id> was down when it went
    through`), `aRequestThatWentThroughAfterItsSheetClosedLeadsOnAtOnce` (the same line, none mentioning `sent
    page of request`, the page being left opening no other request, nothing leading on a second time) and the
    new `aRequestTheSheetCannotBeRaisedForIsLetGo` (a second page's request let go while the first's sheet
    stands, one warning mentioning `No sheet raised for request`, and that page's Continue working once the
    sheet is down). Removed: `aSwipeDownOnRequestSentLeadsOnToo`,
    `aSheetRaisedAgainBeforeTheFirstHadGoneIsNotForgotten` and
    `aRequestThatWentThroughWhileItsSheetWasLeavingLeadsOnOnceItHasGone`; a swipe on the sent page and a sheet
    that is leaving are the host's now (`RequestSheetHostTests`, [`../State/EGM.md`](../State/EGM.md)).
  - A request that led nowhere (2026-12-16): `RequestSheetYieldTests`
    (`lilyTests/Coaches/RequestSheetYieldTests.swift`, new, over the same harness) pins `requestLedNowhere()`
    through the host: `aRequestAnsweredAfterItsSheetYieldedLeadsNowhereAndItsPageStandsAgain` (nobody led, the
    booking in the caller's list, no popup, `hasBooked`, `sent` and the choice cleared, `loadKey.returns` at 1,
    one line mentioning `led nowhere; the schedule stands again`, then a read that shows the start taken and
    another request raised), `aRefusalAfterItsSheetYieldedIsStillToldOnce`,
    `aSentPageThatYieldsBeforeTheCallerWasLedOnLeavesAPageThatWorks` (the page reads again and takes another
    request), `aSentPageThatYieldsAfterTheCallerWasLedOnTellsItsPageNothing` (`returns` stays 0),
    `anAnswerAfterTheSessionEndedLandsNobody` and `whatASheetOwedIsNotPaidByTheNext`. The suites that led on
    through `finishRequest()` and `requestSheetGone()` go through the host:
    `CoachRequestCountTests.aRequestThatGoesThroughCostsItsPostAndNoReadAfterIt`,
    `OfferChangedTests.aRequestThatLandedReadsNothingMore` (one landing under the sheet, none without it) and
    `CoachSchedulePackTests`, where each page's request is closed before the next page asks, since one sheet
    stands at a time.
  - "Get a pack" (2026-12-16), over `PlayerPackHarness` (`lilyTests/Support/PlayerPackDoubles.swift`), which
    holds a real `PackRequestSheetHost` and raises a model on it (`makeRaisedRequest(pack:)`):
    `PackRequestViewModelTests` has eight tests, `aRequestThatLandsSaysSoOnItsSheet` (renamed from
    `…AndItsClosingLeadsOnOnce`: `sent` with the pack, the host's `sent` the same and its sheet still up, nobody
    led on, one line mentioning `Pack request <id> went through`) and the seven others under the names they had;
    `anOfferThatChangedClosesTheSheetOnceTheCoachIsReadAgain` now also pins that another coach's page says
    nothing of this sheet, and takes the sheet down through the host (`takeDown(outdatedBy:)`).
    `PackRequestRepeatTests` (five, names unchanged) closes a sheet through the host (`dismissed()`,
    `sheetGone()`) where it called `sheetClosed()`. The closing, the leading on and the yield are pinned on the
    host: `PackSheetHostTests` ([`../State/EGM.md`](../State/EGM.md)).
  - As the composition root wires the two, in `lilyTests/App`: `AppDependenciesRequestSentTests` and
    `AppDependenciesPlayerPackTests`, whose hosts are made in `lily/App/AppDependencies+CoachRequest.swift`. On
    screen (`./scripts/ci.sh ui`): the walks `passRequestSent` (`lilyUITests/LilyUITestCase+RequestSent.swift`)
    and `passPackRequestSent` (`lilyUITests/LilyCoachesTests+Packs.swift`) assert My sessions under the sheet
    before Done and the request's card hittable after it.
  - Not pinned by a unit test: that the view's task restarts when `returns` moves (read from
    `CoachScheduleView`, `task(id: viewModel.loadKey)`), and that `MySessionsView` joins `foldedCards(in:)` to
    its settle (read from the view). Known and left: the two raising interfaces name the view models themselves
    (`CoachScheduleViewModel`, `PackRequestViewModel`), so the pages are not behind a protocol of their own
    there. Nothing of the round is recorded here as seen on a phone.
- (2026-12-18, the fixes before the merge) Under `./scripts/ci.sh unit`; the suites were read for this entry, not run
  by it. The run is the merge gate of 2026-12-18.
  - A screen opened after a wait: `CoachesAwaitedPlaceTests` (`lilyTests/Coaches/CoachesAwaitedPlaceTests.swift`:
    `aCoachPagesConversationOpensOnlyOverThePageItWasAskedOn`,
    `aSessionPagesConversationOpensOnlyOverThePageItWasAskedOn`,
    `aSessionCardsConversationOpensOnlyOnThePaneItWasAskedOn`, `aPacksScheduleOpensOnlyOnThePaneItWasAskedOn`,
    `theCoachingPanesConversationsOpenOnlyOnThePaneTheyWereAskedOn`) and
    `HomeNextSessionViewModelTests.aConversationThatAnswersAfterTheCallerMovedOnOpensNothing`, re-pinned to the
    keeper's line under `.ui` (it counted "moved on from Home" under `.coaches`). The keeper's own rule and `NoPlace`
    are pinned in `ShellPlaceKeeperTests` (`lilyTests/Navigation/ShellPlaceKeeperTests.swift`;
    `whatLeadsNowhereHoldsNoPlaceAndSaysSo`).
  - The session's page after a return: `SessionPageReturnTests` (`aReturnReadsTheBookingOnceHoweverOftenTheTaskRuns`,
    `whatHappenedWhileTheAppWasAwayShowsAtTheReturnAndTheListsAreTold`, `noCancelIsSentOnACopyOlderThanTheReturn`,
    `aWordOnWhatStillStandsIsSentOnceTheReturnWasRead`, `aWordGivenWhileTheBookingCannotBeReadSendsNothing`,
    `anAnswerGivenAfterTheReturnIsJudgedOnAFreshCopy`, `aReadSentBeforeTheAppLeftDoesNotStandForTheReturn`) and,
    hosted on `CoachesRootHost` (`lilyTests/Support/CoachesRootHost.swift`), `SessionPageReturnHostedTests`
    (`thePageReadsOnceWhenTheAppComesBackFromTheBackground`,
    `aPageUnderAChatWhileTheAppWasAwayReadsOnceForThatReturn`). Since the same day, after the last review, the
    opener's copy: `SessionPageOpenerCopyTests`
    (`aWordOnTheOpenersCopyWaitsForThePagesFirstReadAndIsNotSentOnWhatItShows`,
    `aWordOnTheOpenersCopyIsNotSentWhileThePagesFirstReadFails`,
    `aWordOnAnOpenersCopyThatStillStandsIsSentOnceThePageHasReadIt`).
  - A word on what was asked: the rule itself in `BookingWordGateTests`
    (`aCopyOfThisStayIsJudgedAsItIsHeldAndNothingIsRead`,
    `aCopyFromBeforeTheAppWasAwayIsReadOnceAndJudgedAsItThenStands`, `aCopyThatCouldNotBeReadIsNotWrittenOn`,
    `aBookingTheScreenHoldsNoMoreIsNotWrittenOn`, `aWordAboutAProposalIsHeldAgainstTheProposal`,
    `aCancelsQuestionIsPutAgainOnlyWhereItsWordsChange`). On the page: `SessionPageWordTests`
    (`aNewTimeProposedBehindTheDeclinesQuestionIsNotDeclinedOnIt`,
    `aWithdrawalWhoseProposalWasReplacedBehindItsQuestionSendsNothing`, `aWordOnAProposalThatStillStandsIsSent`,
    `aWordWithoutAQuestionSendsNothing`, `aWordAboutANewTimeHoldsForThatProposalAlone`) and
    `SessionPageCancelQuestionTests.aSessionMovedBehindItsQuestionIsToldAndNotAskedAboutAgain` (renamed from
    `…IsAskedAboutAgain`, with what it pins). On My sessions: `MySessionsCancelQuestionTests`, eight now: the same
    rename, `aBookingTheStoreDoesNotHoldIsNotCancelled` in the place of `aBookingTheStoreDoesNotListIsSentAsAsked`,
    and the new `aCancelOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst`,
    `aCancelOnWhatStillStandsAfterTheAppWasAwayIsSentOnceItWasRead` and
    `aCancelWhoseBookingCannotBeReadAfterTheAppWasAwaySendsNothing`. On the Coaching pane:
    `CoachingDashboardWordTests` (`aSessionMovedBehindItsCancelsQuestionIsNotCancelledAndTheCoachIsTold`,
    `aSessionCalledOffBehindItsCancelsQuestionDropsTheQuestion`,
    `aRequestConfirmedBehindItsDeclinesQuestionIsNotDeclinedOnIt`,
    `aBookingThatStillStandsAsAskedIsWrittenOnTheCoachsWord`,
    `aWordOnACopyFromBeforeTheAppWasAwayReadsTheBookingFirst`,
    `aWordOnWhatStillStandsAfterTheAppWasAwayIsSentOnceItWasRead`,
    `aWordWhoseBookingCannotBeReadAfterTheAppWasAwaySendsNothing`, `aBookingThePaneDoesNotHoldIsNotWrittenOn`,
    `whatThePanePresentsGoesWhenThePaneLeaves`) and, hosted, `CoachingPaneQuestionsHostedTests`
    (`theInvitationDoesNotComeBackAfterALandingTookThePane`, `theInvitationDoesNotStandOverAPageLandedOnItsOwnPane`,
    `aQuestionGoesWithThePaneAndDoesNotComeBack`). `SessionPageInviteTests`, `SessionPageProposalTests` and
    `SessionPageProposalOutcomeTests` keep their names over the new write path.
  - Requests and packs: `RequestSheetYieldTests`, ten now, with the new `noSecondRequestIsBegunWhileTheFirstIsOut`
    (also `awaitsItsRequest`, and the choice that stays), `aYieldedRequestsAnswerLeavesAnotherPagesSheetAlone`,
    `twoRequestsThatYieldedAreEachOwedTheirOwnAnswer` and `aYieldedRequestThatIsRefusedIsLetGo`;
    `CoachScheduleUnreadPacksTests` (`aPackHoldersSessionIsNotAskedForAtThePriceWhileTheirPacksAreUnread`,
    `withoutAnAnswerFromThePacksNothingIsSentAndTheFailureIsTold`, `aCallerWhoHoldsNoPackSendsOnTheSameTap`,
    `aSendThatWaitsOnThePacksSendsItsOwnRequestOrNone`, `aRequestThatCameToStandDuringTheWaitIsNotSent`);
    `CoachScheduleRepeatTests` (`aRepeatThatFindsTheEarlierRequestDeclinedAsksAnew`,
    `aRequestAskedAnewKeepsItsNewIdAndTheChoiceOfThePrice`,
    `whatWasTypedWhileTheFirstSendingWasOutGoesWithTheRequestAskedAnew`); `CoachScheduleSentReadsTests`
    (`aReadThatShowsTheStartTakenLeavesTheSheetAndItsRequest`,
    `aReadThatShowsTheOfferChangedLeavesTheSheetAndItsRequest`,
    `aReadThatShowsTheCoachPausedLeavesThePageItsSheetStandsOn`), which took the place of
    `CoachScheduleRequestTests.aReadThatAnswersAfterTheRequestWentThroughLeavesItsSheet`; and
    `PackRequestRepeatTests`, eight now, with the new
    `aRepeatThatFindsThePackApprovedAsksForNothingAndSaysItIsTheirs`, `aFailedTapMakesNoPackThisSheetsRequest` and
    `aPackThisSheetAskedForAndFindsApprovedIsTheirsToo`. The page's words for a pack found approved are the view's
    (`PackRequestSentPageTests`, [`../Views/EGM.md`](../Views/EGM.md)). Since the same day, after the last review:
    `CoachScheduleUnreadPacksTests` (`aSheetLoweredDuringTheWaitLeavesItsRequestUnsentAndSaysSo`: nothing sent, the
    popup, one warning, `awaitsItsRequest` gone, the same request taken up by the next Continue;
    `aSheetLoweredDuringTheWaitSaysSoWhateverItsRequestIsPaidFrom`, for a request that showed a pack).
  - The flow's two ways out: `CoachWizardExitTests` (`openMyCoachingLandsOnTheCoachingPaneWhateverLandedUnderTheFlow`,
    `blockSingleDaysLandsOnTheScheduleOverTheCoachingPaneWhateverLandedUnderTheFlow`,
    `aLandingThatStillStandsIsLeftAsItIs`) and `CoachWizardEndTests.theEndLeavesOnceOntoTheCoachingPane` (renamed from
    `theEndLeavesOnce`).
  - On screen (`./scripts/ci.sh ui`): the coach UI classes were split for the CI shards, and the walks this section
    names moved with their files, their names unchanged. Of `LilyCoachBookingTests`, the files `+Cards`, `+ChatCards`,
    `+MeetingPoint`, `+NewTime`, `+Notes`, `+Session` and `+ToAnswer` are `LilyCoachSessionsTests`' files of the same
    names, and `testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` is that class's. Of
    `LilyCoachingTests`, `+Becoming`, `+Packs`, `+Share` and `+Venue` are `LilyCoachSetupTests`', with
    `testBecomingACoachLandsOnCoaching`, `testAHalfHourIsClosedAndTheDayReset`, `testAGapOnTheGridDrawsItsHoursToOpen`
    and `testAnOfferIsAdded`.
  - Read from the code and pinned by no suite of its own: that `CoachPageViewModel`, `SessionPageViewModel` and
    `CoachingDashboardViewModel` hold `NoPlace` unless they are handed a keeper (`NoPlace` is named by
    `ShellPlaceKeeperTests` alone). Known and left, as under Invariants: a sheet other than the profile's is no part
    of a place; packs made stale since their last read, whose quiet read fails, still let a request go out at the
    price; and the schedule's way out of the flow lands anew, which is owed a film.
- **2026-12-22, photos.** `lilyTests/Coaches/CoachPhotosModelTests.swift` with
  `CoachPhotosModelTests+Failures.swift`, and `lilyTests/Coaches/CoachWizardPhotosTests.swift` (the wizard's
  suite, in a file of its own), over `FakePhotoPreparer`,
  `FakePhotoUploader`, `FakePhotoLoader` (`lilyTests/Support/PhotoDoubles.swift`) and the real own-coach store over
  `FakeMyCoachRepository`.
  - `CoachPhotosModelTests`: `aPickedPictureIsPreparedUploadedAndAdded`, `picturesGoUpOneAtATimeInTheOrderPicked`,
    `onlyAsManyAsThereArePlacesAreTaken`, `theOrderIsHeldWhileAPictureIsLanding`,
    `aPhotoMovesOnePlaceWithoutBeingCarried` (`step(_:by:)`), `whatIsOnItsWayGoesWithTheSession`
    (`sessionDidEnd()`), `aTileGivenUpWhileItsPictureGoesUpAddsNothing`, `aPickThatGaveNoPictureIsTold`,
    `theCoverAndTheOrderAreWrittenAsWholeOrders`, `aCarriedTileTakesThePlaceUnderTheFinger`,
    `aRefusedOrderPutsTheTilesBack`, `aRemovedPhotoLeavesTheCoach`,
    `inTheFlowUploadsWaitForTheCoach` (which also moves a ready picture to the front with
    `makePendingCover(_:)`) and `inTheFlowAPictureThatDidNotMakeItIsToldOnceWithTheLot`.
  - The same suite's failures, in `lilyTests/Coaches/CoachPhotosModelTests+Failures.swift`:
    `aFailedUploadOffersAnotherTryWithTheSameFiles` (prepared once, a fresh ticket, one error line),
    `aRefusedAddLeavesTheTileToTryAgainWithANewUpload` (a refusal spent the upload),
    `anAddWhoseAnswerNeverCameIsSentAgainWithoutThePicture` (the add alone, under the same upload id),
    `whereNoMoreFitTheTileGoes`, `aTileGivenUpWhileItsUploadFailsTellsNobody` (no popup and no error line) and
    `aPictureTheDeviceCannotReadLeavesNoTile`.
  - `CoachWizardPhotosTests`: `thePhotosStepStandsBeforeTheLastLookOnlyWherePhotosAreTaken`,
    `nothingIsSentWhileAPictureIsGoingUp` (neither Next from the photos step nor the submit),
    `thePicturesJoinTheCoachTheFlowStores`, `aFlowThatIsLeftTakesItsPicturesAlong` (`noteClosed()`) and
    `aPictureThatCannotBeAddedDoesNotUndoTheCoach`.
  - On screen: `lilyUITests/LilyCoachSetupTests+Photos.swift` (`testACoachAddsPhotosMakesOneTheCoverAndRemovesOne`,
    `testAPhotoPickedInTheFlowIsTheNewCoachsCover`) and, for the report's gate,
    `lilyUITests/LilyCoachesTests+Photos.swift` (`testACoachsPhotosOpenFullScreenAndOneIsReported`).
  - `lilyTests/Coaches/CoachPageViewModelTests.aPhotoIsReportedBySomeoneSignedInWhoIsNotTheCoach`:
    `canReportPhotos` for someone signed in, for the coach on their own page and for a guest. Since the same
    day's follow-up it also reads `avatarReportTarget` (`canReportAvatar` until the review): `nil` for a coach
    who shows initials, `.avatar(of: "coach-1")` once the coach read again wears a photo, `nil` on the coach's
    own page. On screen:
    `lilyUITests/LilyCoachesTests+Photos.swift` (`testACoachsProfilePhotoIsReportedFromTheCircle`).
  - Not pinned: a cancelled upload, a tile given up while its picture is still being prepared (the fake
    preparer cannot be held, so neither the discarded files nor the upload that does not start), the warning
    level of the upload's line for an expected refusal (the one line a test counts is a fault's, at error),
    `.photo(.disabled)` and the other refusals of `settle(_:after:)` beyond the four the failure tests name, and
    the pictures given up when the caller turned out to be a coach already.
- 2026-12-25: `CoachReviewsViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor`, `CoachPageViewModelTests`.
- **2026-12-25.** `CoachingScheduleEditsTests`; `CoachStartsReturnTests`; `CoachScheduleReturnHostedTests`.

- **2026-12-26**: `lilyTests/Coaches/CoachReviewsViewModelTests.swift` (`aPageThatBringsNothingAndNamesANextIsFollowed`,
  `aShortPageWithANextIsKeptAndTheNextIsLeftToTheLastCard`, `pagesOfNothingAreFollowedOnlySoFar`,
  `aListThatOpensEmptyWithANextAsksForIt`), `lilyTests/Coaches/CoachListViewModelTests.swift`
  (`aListAnswerWithinTheMinuteDoesNotTakeBackTheStartThePageRead`).

- **2026-12-26, the review's low bucket (LA2, LA3-18, XB-03): written, compiled, not run.**
  - `CoachReviewViewModel.post` closes the sheet after a failed post only on a copy that says the session can no
    longer be reviewed; a store without one keeps the sheet (`lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:post`).
  - `CoachPhotosModel`: `.limitReached` and `.disabled`, from the add or from the ticket, end the queue (every
    picture still `queued` goes untold, one warning line), `pick(from:open:)` is the tap on the adding tile
    (`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:endQueue`,
    `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:pick`).
  - `CoachPageViewModel.noteGuestAsk(_:)` logs the guest's ask (category auth, "Guest asked to … on a coach's
    page; showing sign-in"); `shareLink` and `chat` no longer ask whether the coach is deleted, nor does
    `CoachShareViewModel.init` (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:noteGuestAsk`).
  - The five conversation openers go through `PlaceKeeping.conversation(_:refusingGuests:_:)`; both `canReport`
    ask `CoachReview.canBeReported(by:)`; the two pages of starts take their paging from `CoachStartsPicking`'s
    extension, and `CoachingScheduleViewModel` asks `WeekSpan.hasPrevious(at:calendar:)` and `hasNext(at:)`.
  - Verification: `CoachReviewViewModelTests.aFailureWithNoCopyInTheStoreKeepsTheSheet`,
    `CoachPhotosModelTests.aRefusalThatHoldsForEveryPictureEndsTheQueue`, `aTicketRefusedBecausePhotosAreOffEndsTheQueueToo`,
    `aTapOnTheAddingTileOpensItsPageOrTakesTheStandIn`, `CoachPagePacksTests.aGuestsAskIsLoggedByWhatWasAskedFor`,
    `CoachingScheduleTruthTests.aGapThatIsExpandedIsDrawnAsRowsAtOnce` (`expand(_:)` and the grid it must drop).

### The follow-up after the merge, 2026-12-26 (part 11)

- `CoachPhotosModel.settle(_:after:)` discards the tile on `.photo(.notAPicture)` (the backend's verdict), as
  the device's own verdict does; the pictures behind it still take their turn
  [`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.settle`]. Tests (unrun):
  `CoachPhotosModelTests.aPhotoTheBackendCallsNoPictureLeavesNoTileToTryAgain`.
- `CoachPageViewModel.init` takes `geocoder:` from its caller (no mock default)
  [`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel`].
