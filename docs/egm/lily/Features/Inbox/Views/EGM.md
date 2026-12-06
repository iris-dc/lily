# Inbox Views

Source: `lily/Features/Inbox/Views/`

## Overview

The inbox as a conversation: `InboxView` is the screen (day chips and system cards anchored at the bottom like a chat,
"Load earlier" above the oldest item while an earlier page exists, a spinner, an empty or a failed state), `InboxRow`
is the pinned row on the Chats tab, `InboxItemRow` picks a card per item kind, and `InboxCardParts` plus `InboxItemRow+Tournaments`, `InboxItemRow+Events` (2026-11-15) and
`InboxItemRow+Notices` hold the shared card pieces, the tournament cards, the event invite card and the
account-deletion notices. Cards are
plain fills on the surface
colour, never glass, because the list draws many at once. The model is [ViewModels](../ViewModels/EGM.md).

## Interface

- `InboxView(viewModel: InboxViewModel)` `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`: `ContentScreen` with a
  bottom-anchored `ScrollView` and `LazyVStack` in a `readableColumn()`, title `AppBranding.Inbox.title`,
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
- Card parts `[lily/Features/Inbox/Views/InboxCardParts.swift]`: `View.inboxCard()` (padding `lg`, full width, ink
  text, the surface fill in the bubble radius); `InviteSentence(inviter:target:)` and `NoticeSentence(name:copy:)` over the shared `SentenceEmphasis`;
  `InboxInviteCard<Mark, Details>(item:viewModel:inviter:target:status: String?, mark:details:)`;
  `InboxInviteActions(item:viewModel:)` (Accept prominent, Decline glass, both regular size, identifiers
  `AccessibilityIdentifiers.inboxAccept(id)` and `inboxDecline(id)`);
  `InboxOpenCard<Details>(item:isBusy:symbol:openLabel:details:action:)` (a tappable card with a chevron whose
  accessibility label names the destination).

## Invariants

- Kind to card: `.groupInvite` needs `item.invite`, `.eventReminder` `item.reminder`, `.tournamentInvite`
  `item.tournamentInvite`, `.matchReminder` `item.matchReminder`, `.eventCancelled` `item.eventCancelled`,
  `.groupOwnershipTransferred` `item.groupOwnershipTransferred`; a known kind with its payload missing and `.unknown`
  render nothing (`EmptyView`); the switch is exhaustive, so a new `InboxItemKind` case fails to compile until it has
  a card `[lily/Features/Inbox/Views/InboxItemRow.swift:InboxItemRow]`.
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
- `InboxInviteCard` is `.accessibilityElement(children: .contain)` before `AccessibilityIdentifiers.inboxItem(id)`, so
  the buttons keep their own identifiers; `InboxOpenCard` is one button carrying `inboxItem(id)`
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteCard]`, `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxOpenCard]`.
- `InviteSentence` formats `AppBranding.Inbox.invitedYou(inviter:group:)` with object-replacement markers (`U+FFFC`
  plus `1` or `2`) and `NoticeSentence` its one-name copy with one, each swapping them for strongly emphasised names
  through `SentenceEmphasis`, so the bold runs land wherever a language puts them
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InviteSentence]`,
  `[lily/Features/Inbox/Views/InboxCardParts.swift:NoticeSentence]`.
- "Load earlier" is a button, not a scroll trigger, shown only while `viewModel.hasOlder` and disabled while
  `isLoadingOlder`; the placeholder draws only when `rows` is empty: a spinner while `isInitialLoad`, the failed state
  while `loadFailed`, else the empty state `[lily/Features/Inbox/Views/InboxView.swift:loadEarlierSlot]`,
  `[lily/Features/Inbox/Views/InboxView.swift:placeholder]`.
- The list is anchored at its end (`defaultScrollAnchor(.bottom)`), so an inbox shorter than the screen is
  aligned to the list's end and its cards stand on the bottom safe area. The tab bar holds its room in that area
  until its hide lands, a moment into the push, and the cards stood that room higher for the first frames and
  settled down then. With `standsOnTheWindow()` on the list (2026-12-05), on a compact width of the Chats stack
  the list stands on the window's own bottom inset from the first frame of the push; on a regular width (the
  split view's detail) the safe area is left as it is. `.overlay { placeholder }` goes before the modifier, so
  the placeholder stands with the list; an overlay added after it would be laid out on the container's safe area
  and move when the tab bar gives up its room. The rule is the `lily/Core/UI/Layout` contract's
  `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`, `[lily/Features/Inbox/Views/InboxView.swift:list]`.
- Every time caption takes `viewModel.now()`, never the wall clock `[lily/Features/Inbox/Views/InboxItemRow.swift:ReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:MatchReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:EventCancelledCard]`.

## Side Effects

- `.task { await viewModel.appear() }`, `.refreshable { await viewModel.refresh() }`,
  `.onChange(of: viewModel.newestID) { Task { await viewModel.noteNewItems() } }`, and Load earlier's
  `Task { await viewModel.loadOlder() }` `[lily/Features/Inbox/Views/InboxView.swift:InboxView]`.
- Button actions spawn `Task { await viewModel.accept(item) }`, `decline(item)`, `openEvent(for: item)` and
  `openGroup(for: item)`; `viewModel.openTournament(for: item)` runs synchronously
  `[lily/Features/Inbox/Views/InboxCardParts.swift:InboxInviteActions]`,
  `[lily/Features/Inbox/Views/InboxItemRow.swift:ReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Tournaments.swift:MatchReminderCard]`,
  `[lily/Features/Inbox/Views/InboxItemRow+Notices.swift:GroupOwnershipCard]`.
- `InboxRow` calls `onOpen` on a tap; the container decides whether that pushes the inbox or selects it in a split
  view's detail `[lily/Features/Inbox/Views/InboxRow.swift:InboxRow]`.
- No navigation values, error popups, logging or storage of their own; `#Preview` blocks build
  `AppDependencies.makeMock()`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Inbox/InboxItemRowTests.swift`, `DeletionNoticeTests.swift`).
- Where the cards stand during the push (2026-12-05) has no test here: XCUITest reads frames only once the app is
  idle, after the push. The rules under `standsOnTheWindow()` are pinned by `lilyTests/UI/WindowFootTests.swift`.
  Filmed on the iPhone 17 Pro simulator (iOS 26.5;
  `~/.claude/projects/-Users-makshr-lily/reviews/2026-12-05-corrections/`;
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
- Observed on the two long-inbox sheets and open (the owner's call, not fixed): on the iOS 26.5 simulator an
  inbox taller than the screen opens at its oldest card, the top, not at its newest, despite
  `defaultScrollAnchor(.bottom)`. It is the same with and without `standsOnTheWindow()`, so it is older than that
  change.
