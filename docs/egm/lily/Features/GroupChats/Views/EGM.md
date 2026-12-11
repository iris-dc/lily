# GroupChats Views

Source: `lily/Features/GroupChats/Views/`

## Overview

Ten files. Six from 2026-12-01: `NewChatComposer` (the Chats roots' compose button and the sheet it opens, applied through
`View.newChatComposer(dependencies:)`), `NewGroupChatSheet` (the name, one status line and the people to pick),
`PeoplePickList` with `PeoplePickRow` (the searchable multi-select both people sheets share),
`AddGroupChatPeopleSheet`, `RenameGroupChatSheet` and `GroupChatInfoView` (the screen the chat's info button pushes:
header, roster, pinned bar, menu and confirmations). The three sheets are the shared `DraftSheet`
(`lily/Core/UI/Components/DraftSheet.swift`) around their own form; the list states are the shared
`CandidateListView` ([Groups Views](../../Groups/Views/EGM.md)). Loading and writes belong to
[ViewModels](../ViewModels/EGM.md); the views log nothing and mutate no store. Four for invite links (2026-12-02):
`GroupChatInfoView+Bar` (the info screen's pinned bar, moved out with the link's action added),
`GroupChatInviteLinkSheet` (the link with Share, Copy and the owner's reset), `JoinGroupChatSheet` (what a link
opens) and `InviteLinkPresenter` (the root's `View.inviteLinkSheets(dependencies:)`: the two ways a universal link
arrives and the sign-in and join sheets the waiting link asks for).

## Interface

- `View.newChatComposer(dependencies: AppDependencies)`
  `[lily/Features/GroupChats/Views/NewChatComposer.swift:View.newChatComposer(dependencies:)]`, applying the private
  `NewChatComposer` modifier: a `.topBarTrailing` toolbar button titled `AppBranding.GroupChats.newChat` with
  `DesignTokens.Symbols.newChat`, identifier `AccessibilityIdentifiers.chatsNewChat` (`chats-new-chat`), and a
  `.sheet(isPresented:)` with `NewGroupChatSheet`. `ChatsView` and `ChatsSplitView`'s sidebar column wear it.
- `NewGroupChatSheet(viewModel: NewGroupChatViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/NewGroupChatSheet.swift:NewGroupChatSheet]`: a `DraftSheet` titled
  `AppBranding.GroupChats.newChat` with submit `AppBranding.GroupChats.create`, identifiers `newChatCancel`
  (`new-chat-cancel`) and `newChatCreate` (`new-chat-create`); the private `NewGroupChatForm` draws the name field
  (`newChatName`, `new-chat-name`, prompt `namePrompt`, `lilyField()`), the status line (`newChatStatus`,
  `new-chat-status`) and `PeoplePickList(picker: viewModel.picker)` in a `readableColumn()`.
- `PeoplePickList(picker: PeoplePicker)` `[lily/Features/GroupChats/Views/PeoplePickList.swift:PeoplePickList]`:
  `CandidateListView` over `picker.content`, `picker.visible`, `$picker.query` and `picker.showsSearch`, with
  `emptyTitle: AppBranding.GroupChats.emptyTitle` and one `PeoplePickRow` per candidate.
- `PeoplePickRow(candidate: InviteCandidate, isPicked: Bool, isEnabled: Bool, onToggle: () -> Void)`
  `[lily/Features/GroupChats/Views/PeoplePickList.swift:PeoplePickRow]`: a `ConversationRow` (the initials in an
  `AvatarCircle` of `avatarMedium`, the name, `candidate.caption`, the pick's mark trailing) as one `.plain` button;
  identifier `AccessibilityIdentifiers.peoplePick(candidate.userId)` (`people-pick-<userID>`).
- `AddGroupChatPeopleSheet(viewModel: AddGroupChatPeopleViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/AddGroupChatPeopleSheet.swift:AddGroupChatPeopleSheet]`: a `DraftSheet` titled
  `AppBranding.GroupChats.addPeopleTitle` with submit `AppBranding.GroupChats.add`, identifiers `addPeopleCancel`
  (`add-people-cancel`) and `addPeopleSubmit` (`add-people-submit`), over `PeoplePickList` in a `readableColumn()`.
- `RenameGroupChatSheet(viewModel: RenameGroupChatViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/RenameGroupChatSheet.swift:RenameGroupChatSheet]`: a `DraftSheet` titled
  `AppBranding.GroupChats.renameTitle` with submit `AppBranding.GroupChats.save`, identifiers `renameChatCancel`
  (`rename-chat-cancel`) and `renameChatSave` (`rename-chat-save`), at `.presentationDetents([.medium])`; the
  private `RenameGroupChatForm` draws the one field (`renameChatName`, `rename-chat-name`) and its hint.
- `GroupChatInfoView(viewModel: GroupChatInfoViewModel, dependencies: AppDependencies)`
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:GroupChatInfoView]`: owns `@State` `viewModel`,
  `members: MembersViewModel` (built once in `init` through `dependencies.makeMembersViewModel(for:onChange:)` with
  `viewModel.accept`), `presentedSheet: InfoSheet?` (`addPeople`, `inviteLink`, `rename`, `report`) and
  `confirmation: GroupConfirmation?`; reads `@Environment(\.dismiss)`; `actionBar` (in `+Bar`, 2026-12-02, for which
  `viewModel`, `presentedSheet` and `InfoSheet` are internal), private `menu`, `sheet(for:)`,
  `accept(_:)`, `title(for:)`, `confirmationButton(for:)`, `buttonTitle(for:)`, `run(_:)`, and the keys `StoreKey`
  (Mine's `changes` and `loads`) and, in `+Bar`, `BarKey` (`canAddPeople`, `canShareInviteLink`, `showsChat`). Identifiers: `groupChatMore`
  (`group-chat-more`), `groupChatOpenChat` (`group-chat-open-chat`), `groupChatAddPeople` (`group-chat-add-people`),
  `groupChatRename` (`group-chat-rename`), `groupChatLeave` (`group-chat-leave`), `groupChatDelete`
  (`group-chat-delete`) `[lily/Config/AccessibilityIdentifiers+GroupChats.swift:AccessibilityIdentifiers]`.
- Copy: `AppBranding.GroupChats` (`newChat`, `namePrompt`, `create`, `picked(_:)`, `emptyTitle`, `addPeople`, `addPeopleTitle`, `add`,
  `rename`, `renameTitle`, `save`, `leave`, `delete`, `report`, `more`, `deleteConfirmation`,
  `removeConfirmation(memberName:)`, `hint(for:)`), `AppBranding.Groups.membersSection`, `openChat` and
  `leaveConfirmation(groupName:)`, `AppBranding.Forms.cancel`, `AppBranding.remove`
  `[lily/Config/AppBranding+GroupChats.swift:AppBranding.GroupChats]`.
- `GroupChatInviteLinkSheet(viewModel: GroupChatInviteLinkViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:GroupChatInviteLinkSheet]` (2026-12-02): a
  `NavigationStack` titled `InviteLink.title` with Done (`inviteLinkDone`, `invite-link-done`); the link in a
  `GlassCard` (`inviteLinkValue`, `invite-link-value`), the note, a `ShareLink` (`inviteLinkShare`,
  `invite-link-share`), Copy (`inviteLinkCopy`, `invite-link-copy`) and, for the owner, Reset link
  (`inviteLinkReset`, `invite-link-reset`); private `ResetRequest`, `content`, `loaded(_:)`, `actions(for:)`,
  `copyLabel`.
- `JoinGroupChatSheet(viewModel: JoinGroupChatViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/JoinGroupChatSheet.swift:JoinGroupChatSheet]` (2026-12-02): Close as a text capsule at
  `.cancellationAction` (`joinChatClose`, `join-chat-close`), off while `viewModel.isJoining`, the chat's `DetailHeader`, the pinned button (`joinChatSubmit`,
  `join-chat-submit`), the dead state (`joinChatDead`, `join-chat-dead`); private `content`, `invitation(to:)`,
  `joinBar(for:)`, `joinAction(for:)`, `closeButton`.
- `View.inviteLinkSheets(dependencies: AppDependencies)`
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets(dependencies:)]` (2026-12-02),
  applying the private `InviteLinkPresenter`; `AppRootView` wears it.
- Copy (2026-12-02): `AppBranding.GroupChats.InviteLink` (`action`, `title`, `share`, `copy`, `copied`, `note`,
  `reset`, `resetConfirmation`, `resetMessage`, `join`, `open`, `deadTitle`, `deadMessage`),
  `AppBranding.GroupChats.chatFull`, `AppBranding.done`, `AppBranding.Forms.close`, `AppBranding.Groups.tryAgain`
  `[lily/Config/AppBranding+GroupChats.swift:AppBranding.GroupChats.InviteLink]`.

## Invariants

- The compose button shows only while `HomeContent(for: dependencies.sessionController.state) == .overview`, the
  rule the Chats root shows its rooms by: a signed-in caller alone sees it. The sheet's view model comes from
  `dependencies.makeNewGroupChatViewModel`, whose `onCreated` calls `dependencies.navigation.open(chat:)`, so the
  created chat (in Mine by then) opens on the Chats stack
  `[lily/Features/GroupChats/Views/NewChatComposer.swift:NewChatComposer]`,
  `[lily/Features/Shell/Models/HomeContent.swift:HomeContent]`.
- The three sheets take everything a `DraftSheet` gives: Cancel and the submit button in the bar, the popup mounted
  and the swipe locked while submitting, `prepare()` once on appearance, closing once `isDone`
  `[lily/Core/UI/Components/DraftSheet.swift:DraftSheet]`.
- The new-chat status line follows `NewGroupChatViewModel.status`: `.nameIssue` is the only case drawn as a
  `ValidationHint` (the hint's mark); `.needsPeople` reads `hint(for: .tooFewPeople)`, `.needsName`
  `hint(for: .nameTooShort)`, `.full` `hint(for: .tooManyPeople)` and `.picked(n)` `picked(n)`, each a `.secondary`
  caption `[lily/Features/GroupChats/Views/NewGroupChatSheet.swift:NewGroupChatForm]`.
- `PeoplePickRow`: the whole row is the button; it is `.disabled(!isEnabled)` (`picker.canToggle`: a row that no
  longer fits takes no tap and dims as a disabled button does); a picked row carries the `.isSelected` trait; the
  mark is `DesignTokens.Symbols.picked` in the accent or `pickable` in `.secondary`, hidden from accessibility, so
  the accent never colours the name `[lily/Features/GroupChats/Views/PeoplePickList.swift:PeoplePickRow]`.
- `AddGroupChatPeopleSheet` shows `hint(for: .tooManyPeople)` above the list only while `picker.isFull`: why the
  other rows take no tap `[lily/Features/GroupChats/Views/AddGroupChatPeopleSheet.swift:AddGroupChatPeopleSheet]`.
- `RenameGroupChatSheet` is half height, focuses its field on appearance and shows a `ValidationHint` for the first
  of `viewModel.issues` `[lily/Features/GroupChats/Views/RenameGroupChatSheet.swift:RenameGroupChatForm]`.
- `GroupChatInfoView` roots in `ContentScreen { ScrollView }` with `.refreshable` (the roster), `detailMargin`
  padding, `readableColumn()` and `.detailMorph(on: chat)`: a `DetailHeader` (`DesignTokens.Symbols.groupChat` in the
  `.secondary` tint, the name, `chat.caption()`) over a `DetailSection` titled `AppBranding.Groups.membersSection`
  holding `MembersList`; inline title, `.hidesTabBarOnCompact()`, the bar in `pinnedBottomBar { actionBar }`
  (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`, 2026-12-05; `safeAreaInset(edge: .bottom)`
  before), and the
  shared `chatDestination(item: $detail.openedChat, dependencies:)`, so Open chat pushes the chat in place
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:GroupChatInfoView]`. Why the bar is pinned that way:
  the tab bar holds its room in the bottom safe area until its hide lands, a moment into the push, and a bar
  pinned to that safe area stood that room higher and dropped; on a compact width of a tab's stack the screen
  now stands on the window's own bottom inset from the first frame, and on a regular width and in the profile
  sheet the safe area is left as it is (the `lily/Core/UI/Layout` contract; filmed,
  `docs/notes/shell-and-navigation.md`, 2026-12-05).
- The pinned bar: while `viewModel.detail.showsOpenChat` (the screen was not reached from the chat) the primary is
  the prominent Open chat, with Add people (while `viewModel.canAddPeople`) and the invite link (while
  `canShareInviteLink`, 2026-12-02) as `lilyGlassIconButton()`s beside it; otherwise, while `canAddPeople`, Add
  people is the prominent primary and the invite link the icon; a chat with no room left keeps the invite link
  alone, as the primary; a caller offered none gets no bar. Both forms of each action share one identifier
  (`groupChatAddPeople`, `groupChatInviteLink` = `group-chat-invite-link`); the link's glyph is
  `DesignTokens.Symbols.inviteLink` and its label `AppBranding.GroupChats.InviteLink.action`; the bar wears
  `.detailMorph(on: BarKey)` `[lily/Features/GroupChats/Views/GroupChatInfoView+Bar.swift:actionBar]`.
- The menu is mounted only while `viewModel.showsMenu` and offers, in this order with the destructive items last:
  Rename (`canRename`), Report (`canReport`, no identifier), Leave (`canLeave`), Delete (`canDelete`)
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:menu]`.
- Leave, Delete and a roster row's Remove never run directly: each sets `confirmation` and runs only from the
  destructive button of a centered `.alert(item:)` with an explicit Cancel. Titles: `leaveConfirmation(groupName:)`,
  `deleteConfirmation` ("Delete this chat for everyone?"), `removeConfirmation(memberName:)`. `.remove` and `.ban`
  both perform `members.perform(.remove, on:)`: a chat keeps no bans, so the roster never asks for one
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:run]`,
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:title(for:)]`.
- The screen dismisses itself when `viewModel.hasEnded || viewModel.detail.isGone` turns true (left or deleted here,
  ended from a screen above, or found gone) `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:body]`.
- The members model follows the chat through `onChange(of: chat)` → `members.update(group:)`; people added through
  the sheet reach the view model's `accept(_:)` and reload the roster for their rows; a rename reaches
  `viewModel.accept` alone `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:accept]`.
- No file branches on `LayoutMode`.
- `GroupChatInviteLinkSheet` is a `lilyFormSheet(errorCenter:lockedWhile:)` (popup mounted, swipe locked while a
  reset runs) that loads the link in `.task`. Three states, crossing under `arrivalFade(on: viewModel.phase)`
  (2026-12-10; `lily/Core/UI/Layout/ArrivalFade.swift`), so a reset swaps the link in place: a `LoadingSpace`
  filling the sheet until the link or a failure (invisible, "Loading" to VoiceOver; a `ProgressView` until then;
  the title and Done are all the sheet knows before the read, since the note and the actions stand under a card
  whose height is the link's); after a failed
  read `EmptyStateView.loadFailed` with the `.inviteLinkUnavailable` copy and Try again; else the link in full,
  drawn through `String.breakingAnywhere` with no line limit (it wraps wherever the line ends and is never
  truncated or hyphenated inside its token), not selectable (Copy and Share carry the link itself) and with the
  plain URL as its accessibility label; the note,
  the prominent `ShareLink(item: link)`, the glass Copy whose label reads `copied` with a checkmark while
  `viewModel.justCopied` (no popup), and Reset link only while `viewModel.canReset`
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:loaded]`.
- Done is `.disabled(viewModel.isResetting)`, like the swipe: while a reset is out the link on screen may be dead
  already `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:body]`.
- Reset never runs directly: the text button sets `resetRequest`, and the reset runs from the destructive button of
  the shared centered `.alert(item:)` titled `resetConfirmation` over `resetMessage`, with Cancel
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:body]`.
- `JoinGroupChatSheet` is a `lilyFormSheet(errorCenter:lockedWhile:)` at `[.medium, .large]` (`[.large]` at the
  accessibility type sizes) that loads in `.task` and dismisses once `viewModel.joinedChat` is set. `.ready` draws
  the `DetailHeader` (the bubbles in the `.secondary` tint, the name, `preview.caption`, and `chatFull` as its status
  while `preview.isClosedToCaller`) over the pinned prominent button: `InviteLink.join`, or `InviteLink.open` for a
  member; while the chat is closed to the caller the button has no action (off) under the `.tooManyPeople` hint. A
  join that is out leaves the button as it is. `.dead` is an `EmptyStateView` with `deadTitle`, `deadMessage` and
  Close; `.failed` the load-failed state with Try again; `.loading` a `LoadingSpace` filling the sheet (2026-12-10;
  a `ProgressView` until then: the link names nothing of the chat, so nothing is drawn before the read). The
  four cross under `arrivalFade(on: viewModel.state.phase)`, keyed by the case and never by the preview
  `[lily/Features/GroupChats/Views/JoinGroupChatSheet.swift:content]`,
  `[lily/Features/GroupChats/Views/JoinGroupChatSheet.swift:joinBar]`.
- `InviteLinkPresenter` hands every URL of `.onOpenURL` and every `webpageURL` of
  `.onContinueUserActivity(NSUserActivityTypeBrowsingWeb)` to `dependencies.inviteLinks.receive(_:)`. It presents
  `SignInSheet` while `router.needsSignIn(in: session.state)` and `JoinGroupChatSheet` for
  `router.joinable(in: session.state)`, keyed on the pending link's count. The sign-in binding's setter calls
  `router.signInDismissed(in:)` with the state read at that moment (closed by a sign-in, the link stays; closed by
  hand, it is dropped); the join binding's setter calls `router.drop()`. The join sheet wears `.id(pending.id)`:
  it keeps its view model in state, so another link while it is up must build a new one, or the sheet would go on
  showing, and joining, the first link's chat. The joined chat opens through
  `dependencies.navigation.open(chat:)`. The modifier sits on the root's `ZStack`, under the root's environment
  writes, so both sheets read the locale, the frozen aurora and the motion preference
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:InviteLinkPresenter]`,
  `[lily/Core/Navigation/InviteLinkRouter.swift:InviteLinkRouter]`.

## Side Effects

- `.task(id: StoreKey(changes: dependencies.groupChanges.version, loads: dependencies.myGroups.loadVersion))` runs
  `viewModel.refreshFromStore()`; `MembersList` loads the roster keyed on the members model, pull-to-refresh and a
  landed add run `members.load()` `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:body]`.
- View-model calls: `viewModel.detail.openChat()` from the bar; `viewModel.leave()`, `viewModel.delete()` and
  `members.perform(.remove, on:)` from the alert, each in a `Task`; `picker.load()` from the list's retry in a
  `Task`; `picker.toggle(_:)` from a row; the sheets' `prepare()` and `submit()` through `DraftSheet`
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:run]`,
  `[lily/Features/GroupChats/Views/PeoplePickList.swift:PeoplePickList]`.
- Sheets presented: `NewGroupChatSheet` from the composer; from the info screen `AddGroupChatPeopleSheet`
  (`makeAddGroupChatPeopleViewModel(for:onChange:)`), `RenameGroupChatSheet`
  (`makeRenameGroupChatViewModel(for:onChange:)`) and `ReportSheet`
  (`makeReportViewModel(for: viewModel.detail.reportTarget, title:)`), each with `dependencies.errorCenter`
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:sheet(for:)]`.
- Navigation: `dependencies.navigation.open(chat:)` after a create; the chat pushed in place through
  `chatDestination`; `dismiss()` when the chat ended
  `[lily/Features/GroupChats/Views/NewChatComposer.swift:NewChatComposer]`.
- Bindings written: `viewModel.name` on the new-chat and rename forms, `picker.query` through `CandidateListView`.
- No `ErrorCenter` calls, logging or store mutation; the `#Preview`s build `AppDependencies.makeMock()` and the
  fixture chat `MockGroupChatFixtures.fridayPadel(now:)`.
- Invite links (2026-12-02): the info screen presents `GroupChatInviteLinkSheet`
  (`makeGroupChatInviteLinkViewModel(for:)`); the link sheet calls `viewModel.load()`, `copy()` and `reset()`, each
  in a `Task`, and the system share sheet through `ShareLink`; the join sheet calls `viewModel.load()` and `join()`;
  the presenter writes `InviteLinkRouter` and builds `makeJoinGroupChatViewModel(for:onJoined:)`
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:actions]`,
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:InviteLinkPresenter]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats`, the view models these screens drive); `./scripts/ci.sh ui`
  (`lilyUITests/LilyGroupChatTests`, shard 3: `testCreatingAGroupChatOpensItAndListsItOnChats`,
  `testTheOwnerAddsRenamesRemovesAndDeletes`, `testAMemberLeavesTheChat`; and from `+Invites`, each launched with
  `-open-url` where a link opens the app: `testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt`,
  `testAnInviteLinkOpensTheJoinSheetAndJoiningOpensTheChat`, `testAGuestSignsInFirstAndTheJoinSheetFollows`,
  `testClosingTheSignInDropsTheInviteLink`, `testADeadInviteLinkSaysItNoLongerWorks`).
