# Inbox Views

Source: `lily/Features/Inbox/Views/`

## Overview

The inbox as a conversation: `InboxView` is the screen (day chips and system cards resting on the list's end like a
chat, "Load earlier" above the oldest item while an earlier page exists, an empty or a failed state, and nothing drawn
while the first page is awaited), `InboxRow`
is the pinned row on the Chats tab, `InboxItemRow` picks a card per item kind, and `InboxCardParts` plus `InboxItemRow+Tournaments`, `InboxItemRow+Events` (2026-11-15),
`InboxItemRow+Notices` and `InboxItemRow+Bookings` (2026-12-07) hold the shared card pieces, the tournament cards,
the event invite card, the account-deletion notices and the booking notices. Cards are
plain fills on the surface
colour, never glass, because the list draws many at once. The model is [ViewModels](../ViewModels/EGM.md).

Since 2026-12-12 (Phase 4, session packs) one more file, `InboxItemRow+Packs`, holds the card of the four
notices about a pack of sessions, `PackNoticeCard`, in the family of the booking notices: the coaches' mark,
what happened as the caption, who and which offer in one line, and the pack's size and price. Its tap lands on
a pane of the Coaches root and on no page, since a pack has none.

## Interface

- `InboxView(viewModel: InboxViewModel)` `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`: `ContentScreen` with a
  `ScrollView` that rests on its end (`restsOnItsEnd(marker:)`, `lily/Core/UI/Layout/RestsOnItsEnd.swift:restsOnItsEnd`,
  2026-12-07; a bare `defaultScrollAnchor(.bottom)` before). Its content is a `VStack(spacing: 0)` of two: the cards
  in a plain `VStack` (2026-12-07; a `LazyVStack` before) with the screen margin in a `readableColumn()`, then a
  zero-height `Color.clear` with the id `inbox-end` (private `InboxView.endID`), the marker the list rests on. Title
  `AppBranding.Inbox.title`,
  `hidesTabBarOnCompact()`; rows from `viewModel.rows` (`DaySeparator` for `.day`, `InboxItemRow` for `.item`); the
  "Load earlier" button carries no identifier (no test reads it). The list wears `.overlay { placeholder }` and
  then `standsOnTheWindow()` (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.standsOnTheWindow`, 2026-12-05), in
  that order.
- `InboxRow(inbox: InboxStore, isSelected: Bool = false, onOpen: () -> Void)` `[lily/Features/Inbox/Views/InboxRow.swift:InboxRow]`:
  a `ConversationRow` button with the inbox symbol avatar, the `inbox.hasUnread` dot and the caption
  `inbox.newestVisible?.caption ?? AppBranding.Inbox.emptyCaption`; identifier `AccessibilityIdentifiers.inboxRow`.
- `InboxItemRow(item: InboxItem, viewModel: InboxViewModel)` `[lily/Features/Inbox/Views/InboxItemRow.swift:InboxItemRow]`:
  switches on `item.kind`; private `InviteCard` (group invite) and `ReminderCard` (event reminder);
  `EventInviteCard(item:invite:viewModel:)` in `InboxItemRow+Events.swift` (2026-11-15): the calendar-mark avatar
  over the shared invite card, the details a `Label` of type · start (`EventInvitePayload.details(now:)`).
- `TournamentInviteCard(item:invite: TournamentInvitePayload, viewModel:)` and
  `MatchReminderCard(item:reminder: MatchReminderPayload, viewModel:)`
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:TournamentInviteCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:MatchReminderCard]`.
- `EventCancelledCard(item:payload: EventCancelledPayload, viewModel:)` (a plain card: the warning mark, the bolded
  title sentence, the start-time caption; the event is gone, so there is nothing to open) and
  `GroupOwnershipCard(item:payload: GroupOwnershipTransferredPayload, viewModel:)` (an `InboxOpenCard` with the owner's
  mark whose tap opens the group) `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:EventCancelledCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:GroupOwnershipCard]`.
- `BookingNoticeCard(item:booking: BookingNoticePayload, viewModel:)` (2026-12-07; one card for the booking
  kinds, five until 2026-12-12, nine since and twelve since 2026-12-13): an `InboxOpenCard` with the coaches mark
  (`DesignTokens.Symbols.coaches`, `figure.2` since 2026-12-11,
  the stopwatch before) whose details
  are the kind's title as a secondary caption (`BookingNoticePayload.title(for:)`), a `BookingNoticeSentence` in
  the body font, a `Label` of the day and hours the notice is about
  (`booking.sessionLine(for: item.kind, now: viewModel.now())` since 2026-12-12, Phase 3;
  `booking.sessionLine(now: viewModel.now())`, always the session's own, until then; `DesignTokens.Symbols.time`),
  since 2026-12-12 (Phase 3) a secondary `Text` of `booking.replacedTimeLine(for: item.kind)` under it where that
  answers a line (a new time proposed: "Instead of" and the time it would replace), and a `Label` of the place
  (`booking.locationName`, `DesignTokens.Symbols.location`; since 2026-12-13 of the venue, `booking.venueName`,
  and only where the notice names one: a session whose coach named no venue draws no place line);
  `BookingNoticeSentence(kind: InboxItemKind, booking: BookingNoticePayload)`, a view whose `body` is a `Text`: the
  notice's sentence with the person and the offer in bold
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeSentence]`.
- `PackNoticeCard(item:pack: PackNoticePayload, viewModel:)` (2026-12-12, Phase 4; one card for the four pack
  kinds, five since 2026-12-13 with `pack_cancelled`, whose caption is "Request withdrawn"): an `InboxOpenCard` with the coaches mark (`DesignTokens.Symbols.coaches`) and the open label
  `viewModel.openLabel(for: pack)`, whose details are the kind's title as a secondary caption
  (`PackNoticePayload.title(for: item.kind)`), the notice's sentence in the body font with the person and the
  offer in bold (a private `sentence(person:offer:)` over `BookingCardSentence.text(person:offer:copy:)`,
  `lily/Features/Chat/Views/BookingCardSurface.swift`), and a secondary `Label` of the pack's terms
  (`pack.termsLine` beside `DesignTokens.Symbols.playerPack`, the pack's mark, since 2026-12-13;
  `DesignTokens.Symbols.price` until then); the action is `Task { await viewModel.openPack(for: item) }`
  `[lily/Features/Inbox/Views/InboxItemRow+Packs.swift:PackNoticeCard]`.
- Card parts `[lily/Features/Inbox/Views/InboxCardParts.swift]`: `View.inboxCard()` (padding `lg`, full width, ink
  text, the surface fill in the bubble radius); `InviteSentence(inviter:target:)` and `NoticeSentence(name:copy:)` over the shared `SentenceEmphasis`
  (`enum SentenceEmphasis`, `static replace(_:with:in:)`; internal since 2026-12-07, private to the file before, so
  `BookingNoticeSentence` in another file shares it; since 2026-12-12, Phase 3, its caller for a booking is
  `BookingCardSentence` in `lily/Features/Chat/Views/BookingCardSurface.swift`, which that sentence goes through);
  `InboxInviteCard<Mark, Details>(item:viewModel:inviter:target:status: String?, mark:details:)`;
  `InboxInviteActions(item:viewModel:)` (a card's own buttons: Accept `lilyCardButton(.primary)`, Decline
  `lilyCardButton()`, identifiers `AccessibilityIdentifiers.inboxAccept(id)` and `inboxDecline(id)`; side by
  side or under each other, see Invariants);
  `InboxOpenCard<Details>(item:isBusy:symbol:openLabel:details:action:)` (a tappable card with a chevron whose
  accessibility label names the destination).

- **2026-12-26.** `struct InviteSenderMenu: View` (`sender`, `viewModel`)
  [`lily/Features/Inbox/Views/InboxCardParts.swift:InviteSenderMenu`].

## Invariants

- Kind to card: `.groupInvite` needs `item.invite`, `.eventReminder` `item.reminder`, `.tournamentInvite`
  `item.tournamentInvite`, `.matchReminder` `item.matchReminder`, `.eventCancelled` `item.eventCancelled`,
  `.groupOwnershipTransferred` `item.groupOwnershipTransferred`, and the booking kinds (`.bookingRequested`,
  `.bookingApproved`, `.bookingDeclined`, `.bookingCancelled`, `.bookingReminder`, one `case`, 2026-12-07; since
  2026-12-12, Phase 3, `.bookingTimeProposed`, `.bookingTimeAccepted`, `.bookingTimeDeclined` and `.bookingNotes`
  in that same `case`; since 2026-12-13 `.bookingExpired`, `.bookingTimeWithdrawn` and `.bookingWithdrawn` there
  too) `item.booking`, all nine (twelve since 2026-12-13) drawn by `BookingNoticeCard`; since 2026-12-12
  (Phase 4) the
  four pack kinds (`.packRequested`, `.packApproved`, `.packDeclined`, `.packClosed`, one `case`; since
  2026-12-13 `.packCancelled` in it as well) need
  `item.pack` and are drawn by `PackNoticeCard`; a known kind with its payload
  missing and `.unknown`
  render nothing (`EmptyView`); the switch is exhaustive, so a new `InboxItemKind` case fails to compile until it has
  a card `[lily/Features/Inbox/Views/InboxItemRow.swift:InboxItemRow]`.
- A booking notice answers nothing: the card has no Accept or Decline, only the tap, which opens the session's
  own page over a pane of the Coaches tab (2026-12-11; the pane alone before): since 2026-12-12 (Phase 3) the
  pane of the caller's own side of the booking, Coaching for its coach and My sessions for the person who booked;
  the side the notice was written for until then (the rule is the model's, [ViewModels](../ViewModels/EGM.md)).
  A notice of a new time proposed is no exception: its card offers no Accept or Decline, the proposal is answered
  on the session's page the tap opens ([Coaches Views](../../Coaches/Views/EGM.md)). The card's accessibility
  label says what the tap does, the same for both sides since 2026-12-11: `AppBranding.Coaches.SessionPage.open`
  ("Open session"; `Notice.openCoaching` and `openSessions`, which named the pane by `booking.recipientRole`, are
  gone). The card is disabled while `viewModel.isBusy(item)`, like the other open
  cards `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`.
- A pack's notice answers nothing either (2026-12-12, Phase 4): a request for a pack has no Approve or Decline
  on its card, only the tap, and the coach answers it on the Coaching pane the tap lands on
  ([Coaches Views](../../Coaches/Views/EGM.md)). The tap lands on the pane the pack stands on for the reader,
  Coaching for the pack's coach and My sessions for the person who asked, at the pane's root: not on a page
  and not "at the pack" (the rule and the open call about it are the model's and the opener's,
  [ViewModels](../ViewModels/EGM.md)). Unlike a booking notice's, the card's accessibility label differs by
  side, because the two sides land on different panes with nothing over them: the chevron reads
  `viewModel.openLabel(for: pack)`, "Open my coaching" or "Open my sessions", as the opener would land the
  tap at the moment the card is drawn. The card is disabled while `viewModel.isBusy(item)`
  `[lily/Features/Inbox/Views/InboxItemRow+Packs.swift:PackNoticeCard]`.
- What a pack's card draws follows what its notice names (2026-12-12, Phase 4). The caption is drawn for each
  of the four kinds. The sentence is drawn only when the notice names both the person the kind's sentence is
  about and the offer, each non-blank after trimming (`pack.personName(for: item.kind)`, `pack.offerName`).
  `BookingCardSentence` words the line round two stand-ins, which is `pack.sentence(for:person:offer:)` (the
  offer's stand-in alone should that answer nothing, which it does not for a pack kind), and then sets the two
  names in bold in their place, wherever the localized line puts them. Since 2026-12-13 the line reads
  "**Piotr** asks for the **Lesson** pack" (until then "**Piotr** asks for a pack of **Lesson**"). The terms'
  line ("5 sessions for €210", the words every screen says a pack's terms in; "5 sessions · €210" until
  2026-12-13) is drawn only when `termsLine` answers one. So a notice that names no person or no offer keeps
  the caption and that line, and a bare one the caption alone; no clock and no place are drawn, since a pack
  has neither
  `[lily/Features/Inbox/Views/InboxItemRow+Packs.swift:PackNoticeCard]`.
- An invite shows Accept and Decline only while `statusCaption(now:)` is `nil` (open); otherwise the status text
  takes their place `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow.swift:InviteCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:TournamentInviteCard]`.
- Accept and Decline keep their look while an answer is out: no spinner beside them and no in-flight disable
  (2026-11-29; before, both were disabled while `viewModel.isBusy(item)` with a spinner hidden from accessibility
  beside them) — `InboxViewModel`'s `answer` ignores a second tap on an item whose answer is out
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteActions]`. The open cards are still disabled while
  their `isBusy` (the callers pass `viewModel.isBusy(item)`)
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxOpenCard]`.
- Accept and Decline stand side by side while both fit on one line there, else under each other, with the
  cards' own gaps (`CardButtonsRow`), so the two forms hold the same buttons and identifiers
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteActions]`.
- Accept and Decline are never the system's glass capsules (`lilyProminentButton`, `lilyGlassButton`): the menu
  of the inbox's last card stands over the card above it, and a glass capsule under a context menu's item takes
  the first tap meant for the item (the menu stays open, nothing happens). A plain capsule
  (`lilyCardButton(_:)`) under the item does not. Pinned by the walk
  `LilyPeopleTests.testAnInvitesSenderIsReportedAndBlockedFromItsCard`, which taps Block once, at its middle
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteActions]`.
- `InboxInviteCard` is `.accessibilityElement(children: .contain)` before `AccessibilityIdentifiers.inboxItem(id)`, so
  the buttons keep their own identifiers; `InboxOpenCard` is one button carrying `inboxItem(id)`
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteCard]`, `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxOpenCard]`.
- `InviteSentence` formats `AppBranding.Inbox.invitedYou(inviter:group:)` with object-replacement markers (`U+FFFC`
  plus `1` or `2`) and `NoticeSentence` its one-name copy with one, each swapping them for strongly emphasised names
  through `SentenceEmphasis`, so the bold runs land wherever a language puts them
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InviteSentence]`,
  `[lily/Features/Inbox/Views/InboxCardParts.swift:NoticeSentence]`. `BookingNoticeSentence` does the same with
  two markers over `booking.sentence(for:person:offer:)`: the first becomes `booking.personName(for: kind)`, the
  second `booking.offerName`; a kind that is no booking notice yields an empty `Text`. Since 2026-12-12 (Phase 3)
  the two markers and the swap are `BookingCardSentence.text(person:offer:copy:)`'s
  (`lily/Features/Chat/Views/BookingCardSurface.swift:BookingCardSentence`), which a conversation's booking card
  uses too, so the inbox's notice and that card set their bold runs one way; until then `BookingNoticeSentence`
  held its own two markers and called `SentenceEmphasis` itself. The four new kinds' sentences come through the
  same `sentence(for:person:offer:)`, so they are set in bold like the first five
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeSentence]`,
  `[lily/Features/Inbox/Views/InboxCardParts.swift:SentenceEmphasis]`.
- The card's clock line follows the kind (2026-12-12, Phase 3). The `Label` under the sentence is
  `booking.sessionLine(for: item.kind, now: viewModel.now())`: the proposed day and hours on a new time proposed
  or accepted that names them, the session's own on every other notice. Where
  `booking.replacedTimeLine(for: item.kind)` answers a line, which is a new time proposed that names its time and
  no other notice, a `Text` in the same subheadline, secondary style stands between the clock line and the place:
  "Instead of" and the session's present day and hours; it has no glyph of its own. On that card both lines spell
  their dates, on every other the one line names its day as an agenda does ("Tomorrow"). The rules are the
  payload's ([Models](../Models/EGM.md)); the card adds none
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`.
- The four kinds of 2026-12-13 are the same two cards. A request that reached its start unanswered ("Request
  expired"), a proposed time taken back ("New time withdrawn") and a request taken back ("Request withdrawn")
  are `BookingNoticeCard`s: the caption, the sentence the payload words for the side that reads it (of a lapse
  what became of the request, blaming nobody; of a time taken back that the session keeps its time; of a
  request taken back who took it back) with the person and the offer in bold, one clock line (the time that was
  asked for, or the time the session keeps; none sets a second line), and the venue where the notice names one.
  A pack request taken back is a `PackNoticeCard` under the caption "Request withdrawn". Their taps are the
  cards' own: a booking's opens the session's page on the reader's side, the pack's lands on the Coaching pane
  ([ViewModels](../ViewModels/EGM.md)). The card adds no rule and no button; an inbox card's Accept and Decline
  (`InboxCardParts`) were not restyled as the Coaches cards' buttons were on this date, which is an open call
  (`docs/notes/coaches.md`, 2026-12-13). `InboxItemRow+Bookings.swift` gained a preview, "Lapsed and taken
  back", that draws the four
  `[lily/Features/Inbox/Views/InboxItemRow.swift:InboxItemRow]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Packs.swift:PackNoticeCard]`.
- "Load earlier" is a button, not a scroll trigger, shown only while `viewModel.hasOlder` and disabled while
  `isLoadingOlder`; the placeholder follows `viewModel.listState` (2026-12-10): nothing over the cards
  (`.content`), a `LoadingSpace` while the first page is awaited (`.loading`: invisible, "Loading" to VoiceOver; a
  `ProgressView` until then), the failed state (`.failed`), else the empty state
  `[lily/Features/Inbox/Views/InboxView.swift:loadEarlierSlot]`,
  `[lily/Features/Inbox/Views/InboxView.swift:placeholder(for:)]`.
- What a load brings fades in (2026-12-10): the placeholder, over the list, and the cards' stack, inside the scroll
  view, each cross under `arrivalFade(on:)` (`lily/Core/UI/Layout/ArrivalFade.swift`), keyed by
  the state and never by the cards, so a card that lands or changes keeps the stack's identity. The scroll view is
  outside both, so `restsOnItsEnd(marker:)` keeps its position. An inbox the store already holds starts in
  `.content` and fades nothing. `body` reads `viewModel.listState` once and hands it to `list(in:)` and
  `placeholder(for:)`, since each read builds the timeline `[lily/Features/Inbox/Views/InboxView.swift:InboxView.body]`,
  `[lily/Features/Inbox/Views/InboxView.swift:list(in:)]`.
- The list rests on its end (2026-12-07): `restsOnItsEnd(marker: InboxView.endID)` opens it on its newest card
  and brings it back to the end marker after every change of the content's height, of the room's height or of the
  bars' insets, for as long as it follows its end; a scroll, the reader's or the system's to the top, that leaves
  it away from the end stops the following, and one that brings it back (within
  `DesignTokens.Layout.atBottomThreshold`) resumes it. The pure rule is `ScrollEnd`
  (`lily/Core/UI/Layout/RestsOnItsEnd.swift:ScrollEnd`), the modifier `View.restsOnItsEnd(marker:)` beside it. It
  needs the content to end in a zero-height view with the marker's id, outside any lazy stack: the marker follows
  the cards in a stack without spacing, so its foot is the content's end. The cards are not lazy: a lazy stack
  anchored at its end places the viewport by the heights it guesses, and where every card is taller than the
  screen (the largest type sizes) the guess was an empty stretch; an inbox is a page of cards at a time
  (`AppConfig.Inbox.pageSize`), each a few lines of text, so every held card is built. Before, the list wore
  only `defaultScrollAnchor(.bottom)`, which places the end once,
  against the first layout: the bars' insets arrive after it on a push and left a list taller than the screen
  short of its end `[lily/Features/Inbox/Views/InboxView.swift:list(in:)]`,
  `[lily/Features/Inbox/Views/InboxView.swift:endID]`.
- `restsOnItsEnd(marker:)` keeps the default anchor at the bottom, so an inbox shorter than the screen is
  aligned to the list's end and its cards stand on the bottom safe area. The tab bar holds its room in that area
  until its hide lands, a moment into the push, and the cards stood that room higher for the first frames and
  settled down then. With `standsOnTheWindow()` on the list (2026-12-05), on a compact width of the Chats stack
  the list stands on the window's own bottom inset from the first frame of the push; on a regular width (the
  split view's detail) the safe area is left as it is. `.overlay { placeholder }` goes before the modifier, so
  the placeholder stands with the list; an overlay added after it would be laid out on the container's safe area
  and move when the tab bar gives up its room. The rule is the `lily/Core/UI/Layout` contract's
  `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`, `[lily/Features/Inbox/Views/InboxView.swift:list(in:)]`.
- Every time caption takes `viewModel.now()`, never the wall clock `[lily/Features/Inbox/Views/InboxItemRow.swift:ReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:MatchReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:EventCancelledCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`.
- 2026-12-25: the group, event and tournament invite cards take their status line from
  `InboxViewModel.statusCaption(for:)`, so a pending invite the backend refused draws "Expired" in place of its
  buttons [`lily/Features/Inbox/Views/InboxItemRow.swift`, `InboxItemRow+Events.swift`, `InboxItemRow+Tournaments.swift`].

- **2026-12-26.** `InboxInviteCard` attaches its context menu only where `viewModel.canModerate(sender)`; the menu
  holds Report person (`inbox-report-sender`) and, where `canBlock`, a destructive Block (`inbox-block-sender`);
  the card lifts in the bubble radius [`lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteCard`].
  `InboxView` raises `ReportSheet` for `viewModel.reporting` and the centered alert for `viewModel.blocking`,
  whose destructive button calls `block` [`lily/Features/Inbox/Views/InboxView.swift:InboxView`].
- **2026-12-26.** `InboxRow`'s title is a label whose icon, after the words, is `DesignTokens.Symbols.appsOwn` in the
  accent, and the label is read as the title and `AppBranding.Inbox.appsOwnMark` [`lily/Features/Inbox/Views/InboxRow.swift:InboxRow`].

## Side Effects

- `.task { await viewModel.appear() }`, `.refreshable { await viewModel.refresh() }`,
  `.onChange(of: viewModel.newestID) { Task { await viewModel.noteNewItems() } }`, and Load earlier's
  `Task { await viewModel.loadOlder() }` `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`.
- Button actions spawn `Task { await viewModel.accept(item) }`, `decline(item)`, `openEvent(for: item)`,
  `openGroup(for: item)`, for a booking notice `openBooking(for: item)` (2026-12-07) and, for a pack's notice,
  `openPack(for: item)` (2026-12-12, Phase 4; `[lily/Features/Inbox/Views/InboxItemRow+Packs.swift:PackNoticeCard]`);
  `viewModel.openTournament(for: item)` runs synchronously
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteActions]`,
  `[lily/Features/Inbox/Views/InboxItemRow.swift:ReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:MatchReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:GroupOwnershipCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Bookings.swift:BookingNoticeCard]`.
- `InboxRow` calls `onOpen` on a tap; the container decides whether that pushes the inbox or selects it in a split
  view's detail `[lily/Features/Inbox/Views/InboxRow.swift:InboxRow]`.
- No navigation values, error popups, logging or storage of their own; `#Preview` blocks build
  `AppDependencies.makeMock()`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxItemRowTests.swift`, `DeletionNoticeTests.swift`).
- The booking notices (2026-12-07). What the card says is the payload's, pinned in
  `lilyTests/Coaches/BookingNoticeTests.swift` (`BookingNoticeTests.theCardSaysWhoAndWhat`,
  `theSentenceTakesStandInsForItsBoldRuns`, `theSessionsDayAndHoursFollowTheClock`); the tap in
  `BookingNoticeTests.aTapOpensThePaneOfTheSideItWasWrittenFor`. The card on screen, run with
  `./scripts/ci.sh ui` (or `ui-shard 5`): `lilyUITests/LilyCoachReviewTests.swift`,
  `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest` (renamed
  2026-12-11; as the mock coach, the
  request's card `inbox-item-01J8MOCKNA0000000000000004` is tapped in the inbox and the Coaches tab shows the
  session's page, titled "Session", with the request's note and the coach's two answers; Back from it shows the
  Coaching pane with the request). The bold runs of `BookingNoticeSentence` have no test of their own, and no
  test reads the card's "Open session" label.
- The four notices about a session's change (2026-12-12, Phase 3). What their card says and which time it shows
  are the payload's, pinned in `lilyTests/Coaches/BookingSessionChangeNoticeTests.swift`
  (`BookingSessionChangeNoticeTests.theCardSaysWhoAndWhat`, `eachNoticeShowsTheTimeItIsAbout`) and
  `lilyTests/Coaches/BookingSessionChangeNoticeTimeTests.swift`
  (`BookingSessionChangeNoticeTimeTests.aProposalsNoticeNamesBothItsDaysByTheDate`,
  `aNewTimeAcceptedIsReadOffTheSessionThatMoved`); the tap in
  `BookingSessionChangeNoticeTests.aTapOpensTheSessionOnTheReadersOwnSide`. The card on screen, run with
  `./scripts/ci.sh ui` (or `ui-shard 5`): `lilyUITests/LilyCoachBookingTests+NewTimeTold.swift`,
  `LilyCoachBookingTests.testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession` (in the mock inbox the card
  `inbox-item-01J8MOCKNA0000000000000007`, Marta's proposal, is scrolled into view; its label contains "New time
  proposed", "Private lesson" and "Instead of"; a tap shows the session's page, titled "Session", which names
  Marta Kowalska; Back shows the Coaches tab's root). Not walked: no UI test draws the card of a new time
  accepted or declined (the mock inbox holds neither) or reads or taps the notes' card; the UI test does not ask
  whether the inbox card's two lines spell their dates (the same file's
  `testANewTimeProposedStandsInTheConversationAndItsCardOpensTheSession` asks that of the conversation's card);
  the bold runs, now `BookingCardSentence`'s, still have no test of their own.
- Where the inbox rests (2026-12-07): `lilyUITests/LilyChatTests+Inbox.swift`,
  `LilyChatTests.testTheInboxOpensOnItsNewestCard`, run with `./scripts/ci.sh ui` (at the default type size under
  `-mock-deleted-user`, the mock's longest inbox, and again at `UICTContentSizeCategoryAccessibilityXXXL` on the
  plain mock inbox, since the relaunch for that leg drops the argument: the newest card's Decline,
  `inbox-decline-01J8MOCKNB0000000000000007`, is hittable and rests within 100 pt of the screen's foot; at the
  default size the card before it, "Friday 5-a-side was cancelled", is in view; the longest inbox at the largest
  size is not walked). The pure
  rule (the bars settling after a push and cards arriving keep the following, a scroll away ends it and one back
  resumes it): `lilyTests/UI/ScrollEndTests.swift`, suite `ScrollEndTests`. No test covers "Load earlier" (the
  mock never has a second page) or a card landing while the inbox is open (the rule alone, in `ScrollEndTests`);
  Accept and Decline under each other have no test. Captured on the iPhone simulator (iOS 26.5;
  `~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/y6/`): the inbox at rest at
  the default size (`24`, `24b`, `24c`) and at the largest (`20`, `23`, `23f`), the reader's scroll left alone
  (`20b`, `20c`), the two buttons under each other at the largest size (`23`…`23e`).
- Where the cards stand during the push (2026-12-05) has no test here: XCUITest reads frames only once the app is
  idle, after the push. The rules under `standsOnTheWindow()` are pinned by `lilyTests/UI/WindowFootTests.swift`.
  Filmed on the iPhone 17 Pro simulator (iOS 26.5;
  `~/.claude/projects/<project>/reviews/2026-12-05-corrections/`;
  `docs/notes/inbox-people-and-push.md`, 2026-12-05). An inbox of two cards (a scratch cut of the mock,
  reverted): `sim-before-short-inbox-drops-frames.png`, without the modifier the cards stand higher for the
  first frames and settle down; `sim-after-short-inbox-in-place-frames.png`, with it they stand in place from
  the first frame. The push and the pop on the tree as it stands: `sim-final-tree-inbox-push-frames.png`,
  `sim-final-tree-inbox-pop-frames.png`. The mock's five-card inbox at open and at its end is identical with and
  without the modifier, its last card clear of the home indicator
  (`sim-final-tree-long-inbox-open-and-end.png`, `sim-before-long-inbox-open-and-end.png`). The short inbox's
  "after" sheet and the push were filmed again on 2026-12-06, when `standsOnTheWindow()` took to adding the
  window's room as a clear bottom inset in place of `safeAreaPadding` (the `lily/Core/UI/Layout` contract); the
  pop and the long-inbox pair remain from the padding form, the same layout at rest. The phone (iOS 27) has not
  been checked.
- Observed on the two long-inbox sheets of 2026-12-05: on the iOS 26.5 simulator an inbox taller than the screen
  opened at its oldest card, the top, not at its newest, despite `defaultScrollAnchor(.bottom)`, the same with and
  without `standsOnTheWindow()`. Answered 2026-12-07 by `restsOnItsEnd(marker:)` and the test above; the phone
  (iOS 27) has not been checked.
- The four notices about a pack (2026-12-12, Phase 4). What their card says is the payload's, pinned in
  `lilyTests/Inbox/PackNoticeTests.swift` (`PackNoticeTests.theCardSaysWhoAndWhat`,
  `aNoticeThatNamesNobodyReadsAsItsCaption`); the tap and the label in
  `PackNoticeTests.aTapLandsOnThePaneOfTheReadersSide` and `theCardSaysWhereItsTapLandsAsTheOpenerWouldLandIt`.
  The card on screen, run with `./scripts/ci.sh ui`: `lilyUITests/LilyCoachBookingTests+PackCards.swift`,
  `LilyCoachBookingTests.testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions` (in the mock inbox the
  card `inbox-item-01J8MOCKNA0000000000000009` is scrolled into view; its label contains "Pack confirmed",
  "Marta Kowalska", "Private lesson", "5 sessions for" (the terms' words since 2026-12-13) and "Open my
  sessions"; a tap shows the Coaches root on My
  sessions) and `lilyUITests/LilyCoachingTests+PackCards.swift`,
  `LilyCoachingTests.testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane` (under `-mock-coach`
  the card `inbox-item-01J8MOCKNA0000000000000010` reads "Pack requested", "Piotr", "Lesson", "5 sessions for" and
  "Open my coaching", and a tap shows the Coaching pane). Not walked: no UI test draws the card of a pack
  declined or closed (the mock inbox holds neither), a card that names no person or no offer is drawn by no
  test, and the bold runs have no test of their own. Nothing here was run after the review's fixes of the
  evening of 2026-12-12: no simulator could be reached (`docs/notes/build-test-and-simulator.md`, same date);
  the tree compiles for all three targets and lints, and the unit and UI numbers are owed.
- The four notices of 2026-12-13. What their cards say is the payload's, pinned in
  `lilyTests/Inbox/UntoldChangeNoticeTests.swift` and `lilyTests/Inbox/BookingWithdrawnNoticeTests.swift`
  ([Models](../Models/EGM.md)); where a tap leads in `UntoldChangeNoticeOpeningTests.aTapLeadsToTheSessionOrThePaneOnTheReadersSide`
  and `BookingWithdrawnNoticeTests.aTapOpensTheSessionForTheCoachAndThePushRoutesAsEveryCoachingUpdate`; that a
  notice without a venue says no place in `SessionVenueTests.aNoticeNamesTheVenueOnlyWhereThereIsOne`
  (`lilyTests/Coaches/SessionVenueTests.swift`). Not walked: no UI test draws any of the four cards (the mock
  inbox files one only after the change it tells of, and no walk makes that change and then opens the inbox),
  and a booking notice without a venue is drawn by no test. No run and no screenshot of these cards is recorded
  here; check them as rendered (the file's preview draws all four).

- **2026-12-26**: `lilyUITests/LilyPeopleTests+Moderation.swift`
  (`testAnInvitesSenderIsReportedAndBlockedFromItsCard`: the row's label holds "The app's own messages", the
  card's menu, the report sheet, the alert, the cards gone); pictures in English and Russian under
  `fix/p3-y7-shots/` of the review folder.
