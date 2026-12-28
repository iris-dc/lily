# Coaches: Models, part 3: bookings and their states, the session page, My sessions and the Coaching pane

Source: `lily/Features/Coaches/Models/` (the files named below). One part of the directory's contract; the head
and the index of the parts are in [`EGM.md`](EGM.md).

A booking as the backend sends it and every question a screen asks of it: who may do what at a moment, what a
proposed new time and the coach's notes come to, the request and the review as their sheets fill them, the words
of the questions asked before a write, the values a session's page is built from, and the two layouts of a list
of bookings (My sessions for the person who booked, the Coaching pane for the coach). Every rule is judged at a
`now` that is passed in, as the backend judges a write: a list loaded a while ago never decides by its stored
status alone.

## Interface

### The booking

- `lily/Features/Coaches/Models/Booking.swift:Booking`: the backend's `Booking`, decoded directly: one session a
  person asked a coach for; the id is the `clientBookingId` the booker's device chose; the offer, the sports,
  the place and the zone are the coach's as they stand at the request.
  - Wire fields: `lily/Features/Coaches/Models/Booking.swift:Booking.id`, `coachId`, `coachName`,
    `coachDeleted`, `bookerId`, `bookerName`, `bookerDeleted`, `offer`, `startsAt`, `endsAt`, `status`,
    `cancelledBy`, `note`, `types`, `locationName`, `latitude`, `longitude`, `meetingPoint`, `timeZone`,
    `createdAt`, `answeredAt`, `reviewed`, `canReview`, `sessionsTogether`, `proposal`, `notes`, `packId`,
    `packSessions`.
  - Derived: `lily/Features/Coaches/Models/Booking.swift:Booking.coordinate`, `zone`, `isCoachDeleted`,
    `isBookerDeleted`, `isNewClient`, `role(of:)`, `hasStarted(now:)`, `hasEnded(now:)`, `status(now:)`,
    `canCancel(now:)`, `canAnswer(now:)`, `holdsTime(now:)`.
  - Copies the mock stores and answers:
    `lily/Features/Coaches/Models/Booking.swift:Booking.init(id:coach:bookerId:bookerName:offer:startsAt:note:createdAt:)`,
    `approving(at:)`, `declining(at:)`, `cancelling(by:)`, `proposing(_:)`, `acceptingProposal(at:)`,
    `droppingProposal()`, `writingNotes(_:at:)`, `removingNotes()`, `takenFromPack(id:sessions:)`,
    `markingReviewed()`, `read(by:now:sessionsTogether:)`, `replacingUser(_:with:)`.
- `lily/Features/Coaches/Models/Booking.swift:BookingStatus`: `pending`, `approved`, `declined`, `cancelled`,
  `expired`, `unknown(String)`; a `WireNamedKind` with a display name.
- `lily/Features/Coaches/Models/Booking.swift:BookingRole`: a side of a booking: `booker`, `coach`,
  `unknown(String)`;
  `lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane(callerIsCoach:)` is the pane
  a notice read from that side lands on.
- `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.venueName`, `venue`, `awaitsPlace(now:)`,
  `placeLine(now:)`: the session's venue, read off the snapshot of the coach's place.
- `lily/Features/Coaches/Models/BookingProposal.swift:BookingProposal`: a new time one side proposed and the
  other has yet to answer: `id`, `startsAt`, `endsAt`, `by`, `createdAt`.
- `lily/Features/Coaches/Models/BookingProposal.swift:BookingNotes`: what the coach wrote after a session:
  `summary`, `homework`, `writtenAt`, `updatedAt`;
  `lily/Features/Coaches/Models/SessionNotesContent.swift:BookingNotes.changedAt`.
- Rules of a new time and the notes:
  `lily/Features/Coaches/Models/BookingProposal.swift:Booking.standingProposal(now:)`, `canPropose(as:now:)`,
  `mustAnswerProposal(as:now:)`, `canWithdrawProposal(as:now:)`, `canWriteNotes(as:now:)`,
  `heldHalfHours(now:)`, `proposedHalfHours(now:)`, `holdsTime(in:now:)`.
- `lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)`, `isCalledOffAhead(now:)`,
  `standing(now:)`, `shownCoachName`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.shownBookerName`, `waitsForCoach(now:)`,
  `clientLine(format:)`, `offerLine`: how a booking reads on a row.

### Requests, reviews, notes and the invitation

- `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest`: one request for a session, as the request
  sheet fills it: `id`, `clientBookingId`, `coachID`, `offerID`, `minutes`, `price`, `startsAt`, `note`,
  `packID`, `trimmedNote`, `isNoteTooLong`, `agrees(with:)`, `askedAnew()`, `describes(_:askedFor:)`.
- `lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft`: a review as its sheet fills it: `stars`,
  `tags`, `text`, `trimmedText`, `isTextTooLong`, `isValid`, `toggle(_:)`.
- `lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft`: the coach's notes as their sheet
  fills them: `init(notes:)`, `trimmedSummary`, `trimmedHomework`, `issues`, `isValid`, `describes(_:)`.
- `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent`: what a session's page shows of
  the notes to one side at one moment: `nothing`, `invitation`, `notes(_:canEdit:)`.
- `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite`: what the sheet's last write left
  of a session's notes: `latest(over:)`, `isReached(by:)`;
  `lily/Features/Coaches/Models/SessionNotesContent.swift:Booking.holdingLatestNotes(against:)`.
- `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation`: the text a coach sends with an
  approval, as the sheet's field holds it: `init(booking:usualText:format:)`, `text`, `message`, `isTooLong`,
  `canSend`, `usualPart`, `offersSavingUsual`, `removesUsual`;
  `lily/Features/Coaches/Models/ApproveInvitation.swift:Booking.bookerFirstName`,
  `lily/Features/Coaches/Models/ApproveInvitation.swift:SessionTimeFormat.spelledDay(_:)`.

### A word on a booking and its questions

- `lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy`: a screen's own copy of a booking and the
  stay of the app it is read in; `isNoOlder(than:)`.
- `lily/Features/Coaches/Models/BookingStanding.swift:BookingStanding`: how a booking stands for a word the
  caller gave on it: `stands`, `moved`, `gone`, `unread`.
- `lily/Features/Coaches/Models/BookingStanding.swift:BookingsRead` and
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps`: a list of bookings with the stay it is
  asked in, and the stay each copy in a list is read in (`listRead(in:)`, `bookingRead(_:in:)`, `stay(of:)`).
- `lily/Features/Coaches/Models/SessionCancelQuestion.swift:BookingWord`: what the caller's word is about:
  `booking` or `proposal`; `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionConfirmation.word`,
  `lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:about:)`.
- `lily/Features/Coaches/Models/SessionAction.swift:SessionConfirmation`: a write that cannot be taken back,
  waiting for the caller's word: `cancelSession`, `cancelRequest`, `declineRequest`, `declineProposal`,
  `withdrawProposal`; `lily/Features/Coaches/Models/ConfirmQuestion.swift:SessionConfirmation.question(as:)`.
- `lily/Features/Coaches/Models/ConfirmQuestion.swift:QuestionWording` and
  `lily/Features/Coaches/Models/ConfirmQuestion.swift:ConfirmQuestion`: the four words of such a question:
  title, message, the answer that writes, the answer that keeps.
- `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion`: what is asked before a
  booking is called off: `init(for:as:)`, `init(for:)`.

### The session's page

- `lily/Features/Coaches/Models/SessionDestination.swift:SessionDestination`: a session's own page, pushed by
  value: the booking's id, the side the opener says the caller is on, and the opener's copy for the first frame.
- `lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination`: the page where another start is
  picked for a session, pushed over the session's page;
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver` is the way back for the booking as
  that page leaves it (`hand(_:)`).
- `lily/Features/Coaches/Models/SessionAction.swift:SessionAction`: what the page offers in its grid: `message`,
  `directions`, `calendar`, `new-time`; `lily/Features/Coaches/Models/SessionAction.swift:rows(of:)`;
  `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionActions(as:now:offersChat:)`.
- `lily/Features/Coaches/Models/SessionAction.swift:SessionCancel`: the way out at the page's foot (`request`,
  `session`) with its `confirmation`;
  `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionCancel(for:now:)`, `isAnswerable(by:now:)`.
- `lily/Features/Coaches/Models/SessionCounterpart.swift:SessionCounterpart`: the other person of a booking as
  one side sees them; `lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.counterpart(for:)`,
  `startsOnAnotherClock(than:)`.
- `lily/Features/Coaches/Models/SessionCalendarDraft.swift:Booking.calendarDraft(for:)`: the session as a
  calendar event.
- `lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding`: how a booking or a pack stands, as its
  mark says it: the words and a `Signal`; `init(booking:now:)`, `waiting(_:)`.
- `lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.steps(for:role:now:)`: "Where it stands",
  as `lily/Features/Coaches/Models/SessionTimeline.swift:SessionStep` values with a kind, whether it is done and
  its date; `title(for:role:)`,
  `lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeFormat.moment(_:relativeTo:)`.
- `lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime`: a new time that waits for an answer, as one
  side reads it on the page: `Part` (`answers`, `waits`, `reads`), `title`, `waitingLine`, `proposedLine(_:)`,
  `replacedLine(_:)`; `lily/Features/Coaches/Models/ProposedTime.swift:Booking.proposedTime(for:now:)`.
- `lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat`: how the booking screens word a day,
  a time and a span: `day(_:relativeTo:)`, `time(_:)`, `hours(from:to:)`, `session(from:to:relativeTo:)`,
  `week(_:)`, `weekday(_:)`, `dayOfMonth(_:)`, `cellTime(_:)`, `rowTime(_:on:)`, `zoneName`.
- `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight`: how tall the sheet of a session
  request stands: `rest(halfHoldsTheForm:)`, `offered(halfHoldsTheForm:)`, `stand(halfHoldsTheForm:)`,
  `holds(packChoice:sent:)`, `dragged(to:sent:held:)`.

### My sessions and the Coaching pane

- `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda`: the caller's bookings as My sessions lays
  them out at one moment: `toAnswer`, `waiting`, `upcoming`, `calledOff`, `past`, `isEmpty`, `next`,
  `bookings(in:)`, `cards`; `lily/Features/Coaches/Models/SessionsAgenda.swift:FoldedSessions` are the sections
  that stand folded.
- `lily/Features/Coaches/Models/ConfirmQuestion.swift:SessionCardFoot` and
  `lily/Features/Coaches/Models/ConfirmQuestion.swift:Booking.cardFoot(now:)`: what a card of My sessions
  carries under its lines.
- `lily/Features/Coaches/Models/SentRequest.swift:SentRequest`: a request that went through, by what waits for
  the coach on My sessions (`session(id:)`, `pack(id:)`); `section(waiting:packs:)` answers the
  `lily/Features/Coaches/Models/SentRequest.swift:SessionsLandingSection` its card stands in.
- `lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal`: a new time that stands for a booking, as
  the lists tell the side that reads them: `init(booking:role:now:)`, `isReadersOwn`, `counterpart`, `title`,
  `newTime(_:)`, `currentTime(_:)`, `sessionLine(_:)`, `cardLine(_:)`.
- `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda`: the coach's bookings as the Coaching pane
  lays them out at one moment: `requests`, `proposals`, `today`, `thisWeek`, `later`, `recent`,
  `sessionsThisWeek`, `newClientsThisWeek`, `toAnswerCount`, `cards`.
- `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow` and
  `lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow`: one confirmed session on today's
  line, and one finished session under "Recent sessions", each with its facts and whether notes are written or
  invited.
- `lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer`: what stands under "To answer": `lead`,
  `requests`, `packRequests`, `proposals`, `count`, `cards`.
- `lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine`: the pane's week in one line: `counts`,
  `ratingText`, `spokenText`.

## Invariants

### The booking and what may be done with it

- `lily/Features/Coaches/Models/Booking.swift:Booking` keeps the backend's key names and optionality and decodes
  with the synthesized `Codable`; the place, the meeting point, the sports and the zone are snapshots of the
  coach at the request.
- `lily/Features/Coaches/Models/Booking.swift:Booking.status(now:)` reads a pending request whose start passed
  as `expired`, whatever a list loaded earlier still says.
- `lily/Features/Coaches/Models/Booking.swift:Booking.canCancel(now:)` is a request or a confirmed session
  before its start, for either side; `lily/Features/Coaches/Models/Booking.swift:Booking.canAnswer(now:)` is a
  request before its start, for the coach.
- `lily/Features/Coaches/Models/Booking.swift:Booking.holdsTime(now:)` is a confirmed session for good and a
  request until its start.
- `lily/Features/Coaches/Models/Booking.swift:Booking.role(of:)` is `nil` for a guest and for an outsider.
- `lily/Features/Coaches/Models/Booking.swift:Booking.zone` reads a zone name the device does not know as GMT.
- `lily/Features/Coaches/Models/Booking.swift:Booking.cancelling(by:)` is no answer: `answeredAt` stays as it
  is, and a proposed time goes with the cancel; the coach's answer drops a proposed time too
  (`lily/Features/Coaches/Models/Booking.swift:Booking.approving(at:)`).
- `lily/Features/Coaches/Models/Booking.swift:Booking.acceptingProposal(at:)` moves the session to the proposed
  start and end, drops the proposal, and approves a request, which is its answer.
- `lily/Features/Coaches/Models/Booking.swift:Booking.writingNotes(_:at:)` stamps `writtenAt` at the first save
  and keeps it beside `updatedAt` at a later one.
- `lily/Features/Coaches/Models/Booking.swift:Booking.read(by:now:sessionsTogether:)` follows the backend's read
  rules: an unanswered request past its start reads expired; a proposed time is left out once it no longer
  stands; `canReview` is the booker's alone, for an approved session that ended, not yet reviewed, within
  `AppConfig.Coaches.reviewWindow`, and never for a coach whose account is gone; `sessionsTogether` is the
  coach's alone.
- `lily/Features/Coaches/Models/Booking.swift:BookingStatus` and
  `lily/Features/Coaches/Models/Booking.swift:BookingRole` keep a name a newer backend sends (`unknown`);
  nothing is offered for such a booking, and its mark shows the raw name.
- `lily/Features/Coaches/Models/BookingRole+NoticePane.swift:BookingRole.noticePane(callerIsCoach:)` is Coaching
  only for the coach's side while the caller is a coach; every other case lands on My sessions.
- `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.venue` is `nil` without a venue's name: the spot
  alone is the centre of the coach's area and no place to send anybody to.
- `lily/Features/Coaches/Models/Booking+Venue.swift:Booking.placeLine(now:)` is the venue, or "to be agreed"
  while the session can still take place, and nothing for a session without a venue that is over.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.standingProposal(now:)` is `nil` once the
  proposal's start or the booking's own passed, and once the booking is neither a request nor a confirmed
  session; what a screen offers goes by it, never by
  `lily/Features/Coaches/Models/Booking.swift:Booking.proposal` alone.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canPropose(as:now:)` is either side of a confirmed
  session and the coach of a request, before the start, with no proposal standing.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.mustAnswerProposal(as:now:)` is the side that did
  not propose; a proposal by, or read from, a side this build cannot name is nobody's to answer.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWithdrawProposal(as:now:)` is the side that
  proposed, while the proposal stands.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.canWriteNotes(as:now:)` is the coach of a
  confirmed session that ended, while the booker's account is still there.
- `lily/Features/Coaches/Models/BookingProposal.swift:Booking.heldHalfHours(now:)` are the booking's own half
  hours while it holds its time, plus the proposed ones while the proposal stands.
- `lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)` is a confirmed session that ended,
  and anything declined, cancelled, expired or of an unknown status; a pending request is never over.
- `lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.shownCoachName` and
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.shownBookerName` read as the localized "Deleted
  user" once the account is gone (`Tombstone.displayName`).
- `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.clientLine(format:)` says "New client" for nobody
  coached before, else which session with the coach this one is (the earlier ones plus one).

### Requests, reviews, notes and the invitation

- `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.clientBookingId` is chosen once and stays
  whatever is edited: it becomes the booking's id; only
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.askedAnew()` gives the request a new one,
  for an earlier sending the backend holds as ended, and
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id` keeps naming the request on its sheet.
- `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.agrees(with:)` needs the same offer id,
  length and price: the offer travels as the person saw it.
- `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes(_:askedFor:)` is how a replay is
  told from a reused id: the same id, coach, offer terms, start (the one first asked for when the session moved
  afterwards), trimmed note and pack.
- `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.isNoteTooLong` counts the trimmed note's
  wire length against `AppConfig.Coaches.noteMaxLength`.
- `lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft.isValid` needs stars within
  `AppConfig.Coaches.starsRange`, at most `AppConfig.Coaches.maxReviewTags` tags each named once, and a text
  within `AppConfig.Coaches.reviewTextMaxLength`;
  `lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft.toggle(_:)` adds a tag only while there is
  room.
- `lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.issues` lists the summary's rules
  first; lengths are counted in code points against `AppConfig.Coaches.notesSummaryLimit` and
  `AppConfig.Coaches.notesHomeworkLimit`; a blank homework is not sent.
- `lily/Features/Coaches/Models/SessionNotesDraft.swift:SessionNotesDraft.describes(_:)` is how a save whose
  answer is lost is recognised, and how a sheet tells that nothing is edited.
- `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesContent.init(booking:role:now:)` shows
  notes the booking carries whatever the device's clock says of the session's end; `canEdit` and the invitation
  go by `canWriteNotes` at that moment.
- `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.latest(over:)` draws the write's
  answer unless the page's copy shows the same notes or is ahead: a copy without notes dates from before a save,
  and a copy with notes is ahead only when they changed after the ones the write stored or took down.
- `lily/Features/Coaches/Models/SessionNotesContent.swift:SessionNotesWrite.isReached(by:)` is true once the
  page carries what a save stored or newer notes; a removal is never caught up with by sight.
- `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.init(booking:usualText:format:)` opens
  on one generated line (the booker's first name, the day spelled with its date, the time, the venue where there
  is one) and then the coach's usual text on a line of its own.
- `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.message` is the field's text trimmed;
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.canSend` needs a message within
  `AppConfig.Coaches.invitationLimit` code points.
- `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.usualPart` never holds the line for
  this person: it is what follows the generated line while the text starts with it; the stored usual text while
  the text still ends with it; otherwise the text without the generated line and without every leading line that
  still says whom (`WrittenName`) or when.
- `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.offersSavingUsual` is false when the
  usual part is what is stored, and when the next invitation would not open within the limit with it kept;
  `lily/Features/Coaches/Models/ApproveInvitation.swift:ApproveInvitation.removesUsual` is a stored text the
  coach left nothing of.

### A word on a booking and its questions

- `lily/Features/Coaches/Models/BookingStanding.swift:BookingCopy.isNoOlder(than:)` is false for a copy without
  a stay: one the screen is handed and has not read itself counts as older than any.
- `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps.stay(of:)` is the stay of the booking's own
  read or answer, else the list's;
  `lily/Features/Coaches/Models/BookingStanding.swift:BookingStamps.listRead(in:)` forgets the single stamps.
- `lily/Features/Coaches/Models/SessionCancelQuestion.swift:Booking.standsAs(_:about:)` is the same booking at
  the same status and start; a word about a proposed time also needs the same proposal id.
- `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionConfirmation.word` is `.booking` for the two
  cancels and a request's decline, `.proposal` for a proposed time's decline and withdrawal.
- `lily/Features/Coaches/Models/ConfirmQuestion.swift:SessionConfirmation.question(as:)` words a cancel as the
  cards do (`lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion.init(for:as:)`): the
  coach hears that the person is told, anyone else that the coach is; a proposed time's decline says who is
  told, and its withdrawal that the session keeps its time.
- `lily/Features/Coaches/Models/SessionCancelQuestion.swift:SessionCancelQuestion.init(for:)` asks about a
  confirmed session's cancel, or else a request's withdrawal, as the person who booked.

### The session's page

- `lily/Features/Coaches/Models/NewTimeDestination.swift:NewTimeDestination` equals and hashes by the booking
  and the side alone; the way back is no part of the value.
- `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver` is bound to the main actor so the
  value that carries it stays `Sendable`; whoever makes one holds the session's page weakly;
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver.hand(_:)` takes `nil` for a booking the
  backend no longer has for the caller.
- `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionActions(as:now:offersChat:)` offers the
  message whenever a conversation can be offered, directions and the calendar only while the session can still
  take place, directions only to a venue, and a new time to whoever may propose one, in that order.
- `lily/Features/Coaches/Models/SessionAction.swift:Booking.sessionCancel(for:now:)` is `.session` for either
  side of a confirmed session and `.request` for the person who booked; a coach answers a request instead.
- `lily/Features/Coaches/Models/SessionAction.swift:Booking.isAnswerable(by:now:)` is the coach's alone, while
  the request can still be answered.
- `lily/Features/Coaches/Models/SessionCounterpart.swift:Booking.counterpart(for:)` is the booker for the coach
  and the coach for anyone else, a side this build cannot name included.
- `lily/Features/Coaches/Models/SessionCalendarDraft.swift:Booking.calendarDraft(for:)` names the event by the
  offer and the other person, in the coach's zone, with a place only where the session has a venue.
- `lily/Features/Coaches/Models/SessionStanding.swift:SessionStanding.init(booking:now:)` judges at that moment:
  a session reads confirmed to its last second and finished after it, a request expired from its start;
  `confirmed` is the one signal the accent colours.
- `lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.steps(for:role:now:)` always begins with
  the request; a pending one waits for the coach, or for the booker while a time the coach proposed stands; an
  approved one adds the reminder only while it is still to come (`AppConfig.Coaches.reminderLead` before the
  start), and after its end "finished" and, for the person who booked while `canReview`, the way to rate it.
- A cancelled booking shows "confirmed" only when it carries `answeredAt`: a cancel is no answer
  (`lily/Features/Coaches/Models/SessionTimeline.swift:SessionTimeline.steps(for:role:now:)`).
- `lily/Features/Coaches/Models/ProposedTime.swift:Booking.proposedTime(for:now:)` is `nil` while no proposal
  stands; the reader `answers`, `waits` or, where a side cannot be named, `reads`; the other person is called by
  their first name unless their account is gone.
- `lily/Features/Coaches/Models/ProposedTime.swift:ProposedTime.replacedLine(_:)` and
  `lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.cardLine(_:)` name days by their date, never
  "Tomorrow": a relative day inside a sentence reads wrong in most of the app's languages.
- `lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat` words everything in the app's
  language and in the zone of the calendar it is given;
  `lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.day(_:relativeTo:)` says "Today",
  "Tomorrow" and "Yesterday" for those three days only.
- `lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.cellTime(_:)` builds the twelve-hour
  form itself ("6:00"), because the system's style pads the hour once the half of the day is left out.
- `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight` settles the heights on offer when
  the sheet opens: where it rests (half, or whole where half cannot hold the form) and whole; whole alone for a
  sheet that opens with the choice of a pack.
- `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.holds(packChoice:sent:)` raises the
  sheet for the choice of a pack and for "Request sent", and nothing that goes again lowers it.
- `lily/Features/Coaches/Models/RequestSheetHeight.swift:RequestSheetHeight.dragged(to:sent:held:)` answers true
  only for a drag that leaves "Request sent" below whole while it can close: that drag ends the page; a drag
  that would lower the choice of a pack, or "Request sent" while its close is held, is not followed and takes
  the lower height off offer.

### My sessions and the Coaching pane

- `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.init(bookings:now:)` takes the bookings in
  the backend's order: `waiting` are pending at `now`, `upcoming` are approved and not ended, `calledOff` are
  declined or cancelled with their start still ahead, `past` is everything else that is over, latest first;
  `toAnswer` points at bookings that still stand in their own section.
- `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.next` is the confirmed session that comes
  first, one under way included, by start and then id.
- `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.cards` and
  `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.cards` are ids by section: what a card's
  leaving or arrival is animated on, the same while the same bookings stand in the same places.
- `lily/Features/Coaches/Models/ConfirmQuestion.swift:Booking.cardFoot(now:)` asks first whether the session is
  over, so a list read a while ago is judged by the clock.
- `lily/Features/Coaches/Models/SentRequest.swift:SentRequest.section(waiting:packs:)` is `nil` while the
  request's card has not arrived in its section.
- `lily/Features/Coaches/Models/ListedProposal.swift:ListedProposal.init(booking:role:now:)` is `nil` while no
  proposal stands; a proposal by a side this build cannot name reads as somebody else's.
- `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.init(bookings:now:calendar:)` is a function
  of the bookings, the moment and one calendar, whose zone says which day is today and whose first weekday where
  the week ends; today's confirmed sessions, the finished ones included, stand in `today` and in neither list
  under it.
- `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.recent` holds every confirmed session that
  ended, latest first, as far back as the bookings reach; one that started today stands in `today` as well.
- `lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.newClientsThisWeek` counts each new person
  once.
- `lily/Features/Coaches/Models/CoachingToAnswer.swift:CoachingToAnswer.init(agenda:packs:bookings:packsAnswered:)`
  draws what it counts: a pack request stands whatever the bookings' read came to; `lead` is `waiting` or
  `failed` by the bookings' state, and `nothing` only when both lists answered and nothing waits.
- `lily/Features/Coaches/Models/CoachingTodayRow.swift:CoachingTodayRow.hasNotes` marks only a row that is over;
  `lily/Features/Coaches/Models/CoachingRecentRow.swift:CoachingRecentRow.invitesNotes` needs no notes yet and a
  coach who may write.
- `lily/Features/Coaches/Models/CoachingWeekLine.swift:CoachingWeekLine.counts` always names the sessions and
  leaves out a part with nothing to say (no new client, no review yet).

## Side Effects

- None: no network, disk, log or navigation, and no clock.
  `lily/Features/Coaches/Models/NewTimeDestination.swift:SessionHandOver.hand(_:)` calls the closure it is made
  with on the main actor; the wording members read `AppBranding` and `AppLocale`.

## Verification

Run `./scripts/ci.sh unit`. Suites, under `lilyTests/Coaches/` unless a folder is named:

- The booking: `CoachCodingTests.swift`, `CoachModelTests.swift`, `BookingProposalRulesTests.swift`,
  `BookingSessionChangeCodingTests.swift`, `SessionVenueTests.swift`, `CoachVenueCodingTests.swift`,
  `BookingNoticeTests.swift` (`noticePane`), `MockBookingRulesTests.swift`.
- Requests, reviews, notes, the invitation: `BookingWriterTests.swift`, `BookingWriterPackReplayTests.swift`,
  `OfferChangedTests.swift`, `MockReviewRulesTests.swift`, `SessionNotesDraftTests.swift`,
  `SessionNotesContentTests.swift`, `SessionNotesCompositionTests.swift`, `SessionNotesRemovalTests.swift`,
  `ApproveInvitationTests.swift`, `ApproveInvitationNameTests.swift`.
- A word and its questions: `BookingWordGateTests.swift`, `MyBookingsStoreRereadTests.swift`,
  `SessionQuestionTests.swift`, `SessionPageWordTests.swift`, `SessionPageCancelQuestionTests.swift`,
  `MySessionsCancelQuestionTests.swift`.
- The session's page: `SessionActionTests.swift`, `SessionTimelineTests.swift`, `SessionTimeFormatTests.swift`,
  `SessionPageHandOverTests.swift`, `SessionPageProposalTests.swift`, `RequestSheetHeightTests.swift`,
  `lilyTests/Localization/SessionAwaitedCatalogTests.swift`.
- The lists: `SessionsAgendaTests.swift`, `MySessionsFoldTests.swift`, `SentRequestTests.swift`,
  `SessionsLandingRevealTests.swift`, `ListedProposalTests.swift`, `CoachingAgendaTests.swift`,
  `CoachingAgendaProposalTests.swift`, `CoachingAgendaRecentTests.swift`, `CoachingToAnswerTests.swift`,
  `CoachingWeekLineTests.swift`, `CoachingDashboardClockTests.swift`.
