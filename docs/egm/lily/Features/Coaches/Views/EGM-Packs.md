# Coaches: Views: packs

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `PackRequestSheet`, `PackRequestSentPage`, `PackLeftMeter`, `MyPacksSection`, `CoachingPackViews`,
`CoachOfferPacksSection`.

A pack of sessions as the views show it: "Get a pack" on the tab's sheet and the page it turns into, "My packs"
on My sessions, the pack requests and the held packs on the Coaching pane, and an offer's packs in the offer's
editor. `PackRequestViewModel`, `MyPacksViewModel` and `CoachingPacksViewModel`
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) decide and write. A pack has no page: no card here opens one.
These views never write a pack themselves and never present "Get a pack" (the tab does, from
`PackRequestSheetHost`: [`EGM-Root.md`](EGM-Root.md)). An offer's packs on a coach's page are in
[`EGM-CoachPage.md`](EGM-CoachPage.md).

## Interface

- `lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet`: "Get a pack" (`host`, `viewModel`,
  `errorCenter`), built by `CoachesTab` for what stands on the pack's host.
- `lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage`: what the sheet turns into once the
  request went through (`pack`, `onDone`); `lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.Words`
  is what it says over the pack's card and on its button.
- `lily/Features/Coaches/Views/PackRequestSentPage.swift:PackFactLines`: what a pack is of and what it holds, on
  either side's card (`offerLine`, `countLine`, `leftShare`, `countIdentifier`).
- `lily/Features/Coaches/Views/PackLeftMeter.swift:PackLeftMeter`: the short meter of what a pack has left.
- `lily/Features/Coaches/Views/MyPacksSection.swift:MyPacksSection`,
  `lily/Features/Coaches/Views/MyPacksSection.swift:MyPackCard`,
  `lily/Features/Coaches/Views/MyPacksSection.swift:packQuestion(of:)`: "My packs" on My sessions, one pack's card,
  and the host of the question before a close or a withdrawal.
- `lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackRequestCard`,
  `lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPacksSection`,
  `lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackCard`,
  `lily/Features/Coaches/Views/CoachingPackViews.swift:coachingPackConfirmations(_:)`: a pack request to answer,
  "Packs" on the Coaching pane, one held pack, and the host of the pane's two pack questions.
- `lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection`: an offer's packs in its
  editor (`draft`).

## Invariants

"Get a pack":

- The sheet is a `lilyFormSheet(errorCenter:lockedWhile:)`: the popup is mounted on it, and the swipe is locked
  while the request is out (`lily/Features/Coaches/Views/PackRequestSheet.swift:PackRequestSheet.body`).
- The model sends the request; the button stays as it is while the request is out, and the model drops a second
  tap.
- Once the request went through (`host.sent`) the form fades into `PackRequestSentPage` in place; Done there
  calls `host.finish()`.
- The sent page is drawn from the pack as it was answered, in the frame a session request's page has
  (`RequestSentFrame`).
- A pack that is already approved when answered is the caller's own: the page says that instead of "Request
  sent", with what the pack has left, and names where its button leads
  (`lily/Features/Coaches/Views/PackRequestSentPage.swift:PackRequestSentPage.Words`).

The cards:

- A pack's card opens nothing; only its buttons act. On the Coaching pane who asks or holds the pack is the way
  to their profile, and someone whose account is gone opens nothing
  (`lily/Features/Coaches/Views/CoachingPackViews.swift:CoachingPackPerson`).
- Each card is its own by the pack's id, so one that is closed or taken back fades out of its list.
- `MyPacksSection` is no view at all without a pack to list; `CoachingPacksSection` draws nothing while nobody
  holds a pack.
- Under "My packs" the approved packs stand before the requests that wait.
- An approved pack's card offers the booking of its next session while one is left, as the card's call to
  action, with a quiet Close beside it; a request's card says whose answer it waits for and offers its
  withdrawal (`lily/Features/Coaches/Views/MyPacksSection.swift:MyPackCard.actions`).
- "Book a session" on a pack's card keeps its look while the pack's coach is read; the model drops a second tap.
- Closing a pack and taking a request back ask first, in one centred question; the question is hosted by the
  pane (`packQuestion(of:)`), on a view that stays whatever the packs do.
- On the Coaching pane, Approve is the request card's call to action; Decline and the close of a held pack ask
  first (`coachingPackConfirmations`); the chat circle opens the conversation with who asked, through the pane's
  one way to a conversation (`CoachingChatButton`).
- `PackLeftMeter` fills with the pack's own share (`SessionPack.leftShare`) and is not read aloud; the words
  beside it are. The meter stands beside the words while both fit one line, and under them otherwise.
- A count's line that carries an identifier is one accessibility element that reads the count's words.

An offer's packs in its editor:

- The section draws nothing for an offer without a price; rows left on an offer whose price is taken away stay,
  to be removed, and the list says so (`lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection.body`).
- Each row is a number of sessions on a stepper and the whole pack's price in the offer's own currency, with
  what the pack comes to under it or, in its place, what keeps the row from being saved.
- A row is bound by the pack's number in the draft, not by its place in the list
  (`lily/Features/Coaches/Views/CoachOfferPacksSection.swift:CoachOfferPacksSection.binding`).
- Under the rows stands what the list itself breaks, then the way to add a row, or that the list is full.
- An issue's accent is on its mark, never on its words.

Identifiers: `packRequestSummary`, `packRequestTerms`, `packRequestSubmit`, `packRequestSentSummary`,
`packRequestSentStatus`, `myPacks`, `myPack(_:)`, `myPackLines(_:)`, `myPackBook(_:)`,
`coachingPackRequest(_:)`, `coachingPackApprove(_:)`, `coachingPackDecline(_:)`, `coachingPackPerson(_:)`,
`coachingPacks`, `coachingPack(_:)`, `coachingPackClose(_:)`, `coachOfferPacks`, `coachOfferPackAdd`,
`coachOfferPacksNote`, `coachOfferPackSessions(_:)`, `coachOfferPackLine(_:)`, `coachOfferPackRemove(_:)`.

## Side Effects

- Writes: the request through `PackRequestViewModel`; a close and a withdrawal through `MyPacksViewModel`; an
  approval, a decline and a close through `CoachingPacksViewModel`; a refusal shows in the popup of the sheet or
  the shared one.
- The host: the sheet calls `RequestSheetHost.finish`.
- Navigation: "Book a session" on a pack's card is the model's (it reads the pack's coach and pushes their
  schedule); a person's header pushes their profile.
- The editor's section writes the offer's draft only.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/PackRequestSentPageTests.swift`, `lilyTests/Coaches/PackRequestRepeatTests.swift`: the sent
  page's words.
- `lilyTests/Coaches/PackRequestViewModelTests.swift`, `lilyTests/Coaches/PackSheetHostTests.swift`: "Get a pack".
- `lilyTests/Coaches/MyPacksViewModelTests.swift`, `lilyTests/Coaches/MyPacksStaleCardTests.swift`: "My packs".
- `lilyTests/Coaches/CoachingPacksViewModelTests.swift`, `lilyTests/Coaches/CoachingPacksTests.swift`,
  `lilyTests/Coaches/CoachingPacksRefusalTests.swift`, `lilyTests/Coaches/CoachingPackChatTests.swift`: the
  Coaching pane's packs.
- `lilyTests/Coaches/OfferPackDraftTests.swift`, `lilyTests/Coaches/CoachOfferPackSummaryTests.swift`,
  `lilyTests/Coaches/SessionPackLineTests.swift`: the editor's rows and the lines the cards word.
- UI: `lilyUITests/LilyCoachesTests+Packs.swift`, `lilyUITests/LilyCoachBookingTests+Packs.swift`,
  `lilyUITests/LilyCoachBookingTests+PackCards.swift`, `lilyUITests/LilyCoachingTests+PackCards.swift`,
  `lilyUITests/LilyCoachSetupTests+Packs.swift`.
