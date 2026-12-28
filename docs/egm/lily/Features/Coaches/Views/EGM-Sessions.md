# Coaches: Views: My sessions and the Coaching pane

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `MySessionsView`, `SessionCard`, `SessionOpenCard`, `SessionLinkCard`, `NextSessionCard`,
`FoldedSessionsSection`, `CoachingDashboardView`, `CoachingCards`, `CoachingTodayLine`, `CoachingToolChips`,
`CoachingWeekCard`, `CoachingRecentSection`.

The two panes of the Coaches root that list sessions: the caller's own as the person who booked, and a coach's
side. `MySessionsViewModel`, `MyPacksViewModel`, `CoachingDashboardViewModel`, `CoachingPacksViewModel` and
`CoachingPaneReads` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) decide what is listed and offered; these
views draw it against the minute and host the panes' questions. They never scroll or refresh by themselves (the
root does, [`EGM-Root.md`](EGM-Root.md)), never run a timer of their own, and never answer a proposed time on a
list: that is the session's page's ([`EGM-Session.md`](EGM-Session.md)). The packs' cards are in
[`EGM-Packs.md`](EGM-Packs.md).

## Interface

- `lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView`: the My sessions pane, built by the root with
  the dependencies; it makes its own two models.
- `lily/Features/Coaches/Views/SessionCard.swift:SessionCard`: one booking in My sessions (`booking`, `moment`,
  `onOpen`, `onMessage`, `actions`).
- `lily/Features/Coaches/Views/SessionCard.swift:SessionFacts`: what a booking is about, on either side's card
  (`booking`, `moment`, `format`, `showsPlace`, `proposalReader`, `reader`).
- `lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow` and
  `lily/Features/Coaches/Views/SessionCard.swift:SessionMark`: a card's last row (a mark and one action), and how
  a booking or a pack stands, as a mark.
- `lily/Features/Coaches/Views/SessionOpenCard.swift:SessionOpenCard`,
  `lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow`,
  `lily/Features/Coaches/Views/SessionOpenCard.swift:CardChatButton`: a session's card as one tap target, its last
  row, and the circle that opens a conversation.
- `lily/Features/Coaches/Views/SessionLinkCard.swift:SessionLinkCard`: a card that is one link to a session's page
  (`destination`, `name`, `identifier`, `lines`); the rows of "To answer" and of "Recent sessions" are such cards.
- `lily/Features/Coaches/Views/NextSessionCard.swift:NextSessionCard`: the next confirmed session, set apart;
  drawn here and on Home (`booking`, `moment`, `onOpen`, `onMessage`).
- `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection` and
  `lily/Features/Coaches/Views/FoldedSessionsSection.swift:FirstFoldedCard`: a section folded to its heading
  ("Called off", "Past"), and the name of its first card on the page.
- `lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView`: the Coaching pane, built by the
  root with the two models the root keeps.
- `lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard`,
  `lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionCard`,
  `lily/Features/Coaches/Views/CoachingCards.swift:CoachingChatButton`,
  `lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader`: a request to answer, a confirmed session,
  the chat circle and who a card is about.
- `lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodaySection`,
  `lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodayLine`,
  `lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingQuietLine`: "Today" as a line of hours, and the
  quiet line of a section with nothing to show.
- `lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChips` and
  `lily/Features/Coaches/Views/CoachingToolChips.swift:CoachingToolChipLabel`: the ways to the coach's own pages
  as chips, with the caller's last chip (`share`).
- `lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard`: the coach's week in one line.
- `lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentSection` and
  `lily/Features/Coaches/Views/CoachingRecentSection.swift:CoachingRecentRowView`: "Recent sessions".

## Invariants

My sessions:

- A guest sees the sign-in prompt and nothing else (`HomeContent(for:)`)
  (`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.body`).
- The pane's state is the sessions' and the packs' together (`packs.paneState(over:)`): a caller with packs and
  no session sees the packs, not the empty state; the first answer fades in where a `LoadingSpace` stood; a
  failed state uses the bookings route's fallback copy (`AppError.bookingsUnavailable`).
- The packs are read through `taskWhileActive`, keyed by the user and the coach-changes version, after
  `SessionController.restore()` (`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.loadPacks`). The
  bookings are read by the root.
- The order is: "To answer"; the next confirmed session; "My packs"; then the agenda's sections: what waits for
  the coach, the confirmed sessions, and the folded "Called off" and "Past".
- A request's withdrawal and a confirmed session's cancel ask first (`SessionCancelQuestion`, through `asks`); a
  pack's close or withdrawal asks in a question the pane hosts (`packQuestion(of:)`).
- "Rate" on a finished session not reviewed yet opens the shell's review sheet through `ReviewPrompt.open`.
- The coaches of the cards drawn are fetched ahead whenever the agenda changes (`viewModel.preloadCoaches()`).
- A card that leaves or joins a section moves the ones under it through `cardsSettle(on:)`
  (`lily/Core/UI/Layout/CardsSettle.swift:cardsSettle`).
- A landing made for a request that went through brings the heading of the section its card stands in to the top
  once, and then tells the navigation (`coachesRequestShown`)
  (`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.landedSection`).
- The empty state's action selects Find (`coachesSegment = .find`).

The cards:

- A tap anywhere on a session's card that is not one of its buttons opens the session's page: the card is one
  button (`OpenableCard`), and its lines are what assistive technology reads as the way there
  (`lily/Features/Coaches/Views/SessionOpenCard.swift:SessionOpenCard`).
- The chat circle stands at the trailing end of the card's last row on every card that has it; at the
  accessibility type sizes it joins the stack of what the card offers, as its last
  (`lily/Features/Coaches/Views/SessionOpenCard.swift:CardActionsRow`).
- A card's buttons keep their look while a write or a conversation is out; the model drops a second tap.
- In a card's last row the mark stands at the leading edge and the action at the trailing one; where they do not
  fit side by side, and always at the accessibility type sizes, the mark takes a row of its own over the action
  (`lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow`).
- `SessionMark` is one accessibility element; the accent is on the tick of what is confirmed and on nothing else.
- `SessionFacts` says a session taken from a pack where its price would stand, and the place only where the card
  has room for it (`showsPlace`).
- `NextSessionCard` offers Message as its one call to action and the way to the venue; a session without a venue
  says the place is to be agreed and offers no way there.
- A folded section draws nothing while it holds no session; its open state is the model's; opened, it brings its
  first card into view; "Show more" and "Show less" move the column through the cards' settle, and only where
  `\.motion` allows movement (`lily/Features/Coaches/Views/FoldedSessionsSection.swift:FoldedSessionsSection`).
- The heading's tap asks for no animation of its own.

The Coaching pane:

- The pane is drawn inside `TimelineView(.everyMinute)`: a session that ended dims, a request whose start passed
  and a proposed time that has passed leave "To answer", and nothing is read for any of it
  (`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body`).
- The pane's lists (the coach's bookings and the packs asked of the coach) are read as one look through
  `CoachingPaneReads.loadIfStale()`, by `taskWhileActive(for: coachChanges.version)`; a failure is told once.
- The order is: "To answer" with its count (session requests, pack requests, proposed times); "Today"; the tool
  chips; the week's card; the confirmed sessions of the rest of the week and of later weeks; "Packs"; "Recent
  sessions".
- The headings, the chips and the week's card stand from the first frame; the bookings and what is counted from
  them fade in when they answer (`arrivalFade`), and a count is never drawn from no bookings
  (`lily/Features/Coaches/Views/CoachingWeekCard.swift:CoachingWeekCard`,
  `lily/Features/Coaches/Views/CoachingTodayLine.swift:CoachingTodaySection`).
- A list with no booking and one with some are one phase of the pane's fade
  (`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardSections.phase`).
- Approve goes through `ApproveInviteSheet`, presented by this pane while `viewModel.inviting` is set, or
  approves at once for someone who cannot be written to; Decline and Cancel ask first (`asks` on
  `viewModel.declining` and `viewModel.cancelling`).
- A request's card and a session's card open the session's page; the person's profile is reached from there. A
  pack's card opens nothing.
- `CoachingChatButton` draws nothing where no conversation is offered.
- The tool chips push `CoachingDestination` values by value; the share chip is handed in by the pane and is not
  a destination of the stack.
- "Recent sessions" shows `AppConfig.Coaches.recentSessionsBatch` rows at first and a batch more for every "Show
  more"; it draws nothing while no session is over (`lily/Config/AppConfig+CoachingRecent.swift:recentSessionsBatch`).
- The pane's times are on the coach's own clock, and a device on another clock is told whose times they are.

Identifiers: `sessionRate(_:)`, `sessionCancel(_:)`, `nextSessionMessage`, `nextSessionDirections`,
`coachingRequests`, `coachingApprove(_:)`, `coachingDecline(_:)`, `coachingCancel(_:)`, `coachingToday`,
`coachingTodayRow(_:)`, `coachingWeekLine`, `coachingStats`, `coachingRecent`; the cards and the folds take their
identifiers from the pane that draws them.

## Side Effects

- Reads: `MyPacksViewModel.load`, `CoachingPaneReads.loadIfStale`, `MySessionsViewModel.preloadCoaches`.
- Writes: withdrawals, cancels, approvals and declines through the panes' models; a refusal shows in the shared
  popup.
- Navigation: a card pushes `SessionDestination` through its model; chips push `CoachingDestination`; the empty
  state selects Find; a shown landing clears `AppNavigation.coachesLandedFor`.
- Sheets: `ApproveInviteSheet` on the Coaching pane; the review sheet through `ReviewPrompt`.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/FoldedSessionsSectionTests.swift`: the folded section hosted.
- `lilyTests/UI/CardControlLayoutTests.swift`: the cards' last rows, the mark and the chips' label.
- `lilyTests/Coaches/CoachingPaneQuestionsHostedTests.swift`: the Coaching pane's questions hosted.
- `lilyTests/Coaches/MySessionsViewModelTests.swift`, `lilyTests/Coaches/MySessionsFoldTests.swift`,
  `lilyTests/Coaches/MySessionsCancelQuestionTests.swift`, `lilyTests/Coaches/SessionsAgendaTests.swift`,
  `lilyTests/Coaches/SessionsLandingRevealTests.swift`: My sessions.
- `lilyTests/Coaches/CoachingDashboardViewModelTests.swift`, `lilyTests/Coaches/CoachingDashboardClockTests.swift`,
  `lilyTests/Coaches/CoachingDashboardAnswerTests.swift`, `lilyTests/Coaches/CoachingPaneReadsTests.swift`,
  `lilyTests/Coaches/CoachingAgendaTests.swift`, `lilyTests/Coaches/CoachingToAnswerTests.swift`,
  `lilyTests/Coaches/CoachingWeekLineTests.swift`: the Coaching pane.
- UI: `lilyUITests/LilyCoachSessionsTests.swift` with `+Cards`, `+ChatCards`, `+Session` and `+ToAnswer`,
  `lilyUITests/LilyUITestCase+SessionFolds.swift`, `lilyUITests/LilyUITestCase+BookingCards.swift`,
  `lilyUITests/LilyCoachingTests.swift` with `+Pane`, `+Cards`, `+ChatCards`, `+Cancel` and `+Recent`,
  `lilyUITests/LilySmokeTests+NextSession.swift`.
