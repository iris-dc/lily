# Coaches: Views: a session's page

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `SessionPageView`, `SessionPageContent`, `SessionPageHeader`, `SessionPageActions`, `SessionPageTimeline`,
`SessionProposalCard`, `SessionProposalViews`, `SessionNotesSection`, `SessionNotesSheet`, `ApproveInviteSheet`.

One page per session, for the person who booked and for the coach: who, what and when, a new time that waits for
an answer, the place, what one does with the session, where it stands, the coach's notes, and the cancel at the
foot. `SessionPageViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) decides what is offered at the
minute the page is drawn at; these views draw it and host the page's sheets and question. They never write a
booking themselves, never run a timer of their own, and never present the chat or the page of free starts (the
model pushes both on the tab's path).

## Interface

- `lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView`: the page, built for a `SessionDestination`.
- `lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent`: the page under its title (`booking`,
  `viewModel`, `moment`, `dependencies`, `onAddToCalendar`, `onRate`).
- `lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader`: the top card: the other person, the
  standing as a chip, what was booked and when.
- `lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions` and
  `lily/Features/Coaches/Views/SessionPageActions.swift:SessionButtonRow`: what one does with the session, as
  buttons, and the row buttons share.
- `lily/Features/Coaches/Views/SessionPageTimeline.swift:SessionPageTimeline`: "Where it stands".
- `lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard`: the card of a new time that waits
  for an answer.
- `lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLine`,
  `lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalLabel`,
  `lily/Features/Coaches/Views/SessionProposalViews.swift:SessionProposalMark`: the one line a session's card
  says while a new time stands for it, drawn by the cards of My sessions and the Coaching pane.
- `lily/Features/Coaches/Views/SessionProposalViews.swift:ProposalToAnswerRow`,
  `lily/Features/Coaches/Views/SessionProposalViews.swift:SessionsToAnswerSection`,
  `lily/Features/Coaches/Views/SessionProposalViews.swift:ToAnswerCount`: "To answer" on a pane: its rows, its
  section on My sessions and the number beside its heading.
- `lily/Features/Coaches/Views/SessionProposalViews.swift:SessionNotesMark`: the mark a finished session's card
  carries once its coach wrote notes.
- `lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection`: the coach's notes on the page, and
  the way to the sheet for the coach.
- `lily/Features/Coaches/Views/SessionNotesSheet.swift:SessionNotesSheet`: the sheet the coach writes or edits the
  notes on.
- `lily/Features/Coaches/Views/ApproveInviteSheet.swift:ApproveInviteSheet`: the sheet a coach approves a request
  on, presented by this page and by the Coaching pane.

## Invariants

The page:

- It is drawn through `LoaderScreen`: titled at once, it draws the booking its opener or the caller's bookings
  hold and fades in one that had to be read; a booking that is gone says so with the bookings route's copy
  (`AppError.bookingNotFound`); a failed read with nothing to draw offers a retry
  (`lily/Features/Coaches/Views/SessionPageView.swift:SessionPageView.body`,
  `lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`).
- The content is drawn inside `TimelineView(.everyMinute)`: what is offered and how days are worded are judged
  against the minute the system hands in, so the answers and the cancel leave when the start passes. The page
  runs no timer of its own.
- The booking is read through `taskWhileActive(for: coachChanges.version)` calling `viewModel.loadIfStale()`: on
  the first appearance, after every coach change and each time the scene is active again; the model decides
  whether a run reads.
- The page presents two sheets, one at a time: the system's calendar editor for `viewModel.calendarDraft`, and
  `ApproveInviteSheet` while `viewModel.inviting` is set; the approval goes through `viewModel.approve(message:)`.
- A cancel, a decline, and a proposed time's decline or withdrawal ask first in the centred alert
  (`asks($viewModel.confirmation, ...)`); the confirm runs `viewModel.confirm(_:)`.
- "Rate" opens the shell's one review sheet through `ReviewPrompt.open`.

The content:

- The order is: the header; the proposal's card while a new time stands, or one line when the other side took
  the proposed time first; the venue's map with its name and meeting point; the actions, under one line that the
  place is to be agreed where there is no venue; "Where it stands"; the notes; the booker's note; the cancel at
  the foot (`lily/Features/Coaches/Views/SessionPageContent.swift:SessionPageContent.body`).
- A session without a venue draws no map.
- The cancel's button stays as it is while the cancel is out; the model drops a second tap.
- In the header, the other person opens their page (the coach's page for the booker, the profile for the coach);
  someone whose account is gone opens nothing (`lily/Features/Coaches/Views/SessionPageHeader.swift:SessionPageHeader.person`).
- The header's times are the device's, and the card says so where the coach's clock shows another.
- A priced session reads as paid on the spot; a session taken from a pack reads so in the price's place.

The actions and the proposal:

- For the coach of an unanswered request, Approve and Decline stand first; then the grid of actions, two to a
  row, one to a row at the accessibility type sizes (`lily/Features/Coaches/Views/SessionPageActions.swift:SessionPageActions.perRow`).
- Approve raises the invitation's sheet, or approves at once for someone who cannot be written to; Decline asks
  first.
- Writing to the other side is the call to action, and a quiet button where an answer of the caller's stands
  over it.
- An action's label is its title with its glyph while both fit, then the title alone, then the glyph; VoiceOver
  gets the title whichever is drawn.
- On the proposal's card the side that answers gets Accept, which asks nothing, and Decline, which asks first;
  the side that proposed reads whose answer it waits for and may withdraw, which asks first
  (`lily/Features/Coaches/Views/SessionProposalCard.swift:SessionProposalCard.answers`).
- The accent is on a mark, never on the words, on the card, the line and the timeline.
- `ProposalToAnswerRow` leads to the session's page and offers no answer itself; it draws nothing once the
  proposal no longer stands. `SessionsToAnswerSection` is no view at all with nothing to answer.
- The timeline ends on the way to rate for a finished session the person who booked may still review.

The notes:

- The section draws nothing for the person who booked while nothing is written, and for anyone before the
  session ended (`lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.body`).
- The coach of a finished session is offered "Write notes", or the edit of notes that exist; the sheet is the
  section's own, built by `makeSessionNotesViewModel(for:)`.
- What a save or a removal answered is drawn at once and is let go once the page's copy carries it
  (`lily/Features/Coaches/Views/SessionNotesSection.swift:SessionNotesSection.letThePageCount`).
- Both texts of the notes can be selected.
- `SessionNotesSheet` is a `lilyFormSheet(errorCenter:lockedWhile:)`, locked while a write is out; Save is off
  until there is something valid and new; the removal asks first in the centred alert; the sheet closes once the
  notes are saved or removed.
- A field of the notes says so when it holds more than its limit (`SessionNotesDraft.Issue`).
- `ApproveInviteSheet` is a `lilyFormSheet(errorCenter:lockedWhile:)`, locked while the approval is out; "Send"
  is off while there is no text or more than the limit; one switch keeps the text as the coach's usual one, or
  removes the stored one; the screen that raised the sheet closes it when the request is answered.

Identifiers: `sessionPageStatus`, `sessionPagePerson`, `sessionPageAction(_:)`, `sessionPageApprove`,
`sessionPageDecline`, `sessionPageCancel`, `sessionPageNote`, `sessionPageMeetingPoint`,
`sessionPagePlaceToAgree`, `sessionPageTimeline`, `sessionPageStep(_:)`, `sessionPageRate`, `sessionProposal`,
`sessionProposalTitle`, `sessionProposalTime`, `sessionProposalInstead`, `sessionProposalAccept`,
`sessionProposalDecline`, `sessionProposalWaiting`, `sessionProposalWithdraw`, `sessionProposalTakenFirst`,
`sessionsToAnswer`, `sessionNotes`, `sessionNotesWrite`, `sessionNotesEdit`, `sessionNotesStamp`,
`sessionNotesRemove`, `sessionNotesMark(_:)`, `approveInviteSummary`, `approveInviteSaveUsual`,
`approveInviteSend`, `approveInviteWithoutMessage`.

## Side Effects

- Reads: `SessionPageViewModel.loadIfStale`.
- Writes: every answer, cancel, proposal answer and approval goes through the page's model; the notes through
  `SessionNotesViewModel`; a refusal shows in the popup of the screen or sheet it was written on.
- Sheets: the calendar editor (`CalendarEditing`), the invitation's sheet and the notes' sheet; the review sheet
  through `ReviewPrompt`.
- Navigation: the other person's page is pushed by value; the chat and the new-time page are pushed by the model.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/SessionPageViewModelTests.swift`, `lilyTests/Coaches/SessionPageWriteTests.swift`,
  `lilyTests/Coaches/SessionPageWordTests.swift`, `lilyTests/Coaches/SessionPageProposalTests.swift`,
  `lilyTests/Coaches/SessionPageCancelQuestionTests.swift`, `lilyTests/Coaches/SessionPageInviteTests.swift`,
  `lilyTests/Coaches/SessionPageReturnTests.swift`, `lilyTests/Coaches/SessionPageReturnHostedTests.swift`: the
  page's model, and the page hosted.
- `lilyTests/Coaches/SessionActionTests.swift`, `lilyTests/Coaches/SessionTimelineTests.swift`,
  `lilyTests/Coaches/SessionQuestionTests.swift`, `lilyTests/Coaches/ListedProposalTests.swift`,
  `lilyTests/Coaches/SessionVenueTests.swift`: what the views word and offer.
- `lilyTests/Coaches/SessionNotesViewModelTests.swift`, `lilyTests/Coaches/SessionNotesDraftTests.swift`,
  `lilyTests/Coaches/SessionNotesContentTests.swift`, `lilyTests/Coaches/SessionNotesRemovalTests.swift`,
  `lilyTests/Coaches/SessionNotesCompositionTests.swift`: the notes.
- `lilyTests/Coaches/ApproveInviteViewModelTests.swift`, `lilyTests/Coaches/ApproveInvitationTests.swift`: the
  approval.
- UI: `lilyUITests/LilyCoachSessionsTests+Session.swift`, `lilyUITests/LilyCoachSessionsTests+NewTime.swift`,
  `lilyUITests/LilyCoachSessionsTests+Notes.swift`, `lilyUITests/LilyCoachSessionsTests+ToAnswer.swift`,
  `lilyUITests/LilyCoachingTests+ApproveInvite.swift`, `lilyUITests/LilyUITestCase+ApproveInvite.swift`,
  `lilyUITests/LilyCoachingTests+Notes.swift`.
