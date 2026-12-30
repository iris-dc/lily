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
arrives and the sign-in and join sheets the waiting link asks for). Since 2026-12-11 (Phase 2) the link sheet
draws its link, note, Share and Copy through the shared `LinkShareCard`
([Components](../../../Core/UI/Components/EGM.md)), which the coach share sheet
(`lily/Features/Coaches/Views/CoachShareSheet.swift`) mounts too, and the presenter hands every link the app is
opened with to `AppDependencies.receiveLink(_:)`, which asks the invite links' router first and offers the rest
to the coach links; the root's modifier also hands down what makes a coach's share sheet.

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
  `GlassCard` (`inviteLinkValue`, `invite-link-value`), the note, a `ShareLink` (a `ShareButton` since
  2026-12-13) (`inviteLinkShare`,
  `invite-link-share`), Copy (`inviteLinkCopy`, `invite-link-copy`) and, for the owner, Reset link
  (`inviteLinkReset`, `invite-link-reset`); private `ResetRequest`, `content`, `loaded(_:)` and, since
  2026-12-11 (Phase 2), `linkIdentifiers` (a `LinkShareIdentifiers` of the link's, Share's and Copy's
  identifiers, unchanged). Since then the card, the note, Share and Copy are one
  `LinkShareCard(link:note:labels:identifiers:isCopied:onCopy:)`
  (`LinkShareCard(request:note:labels:identifiers:isCopied:onCopy:)` since 2026-12-13)
  (`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`); until then the sheet drew them itself in
  `loaded(_:)`, `actions(for:)` and `copyLabel`, the last two of which are gone.
- `JoinGroupChatSheet(viewModel: JoinGroupChatViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/GroupChats/Views/JoinGroupChatSheet.swift:JoinGroupChatSheet]` (2026-12-02): Close as a text capsule at
  `.cancellationAction` (`joinChatClose`, `join-chat-close`), off while `viewModel.isJoining`, the chat's `DetailHeader`, the pinned button (`joinChatSubmit`,
  `join-chat-submit`), the dead state (`joinChatDead`, `join-chat-dead`); private `content`, `invitation(to:)`,
  `joinBar(for:)`, `joinAction(for:)`, `closeButton`.
- `View.inviteLinkSheets(dependencies: AppDependencies)`
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets(dependencies:)]` (2026-12-02),
  applying the private `InviteLinkPresenter` and, since 2026-12-11 (Phase 2), `.coachSharing(dependencies:)`
  over it (`lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing(dependencies:)`);
  `AppRootView` wears it.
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
  reset runs) that calls `load()` in `.task`: a link the session holds is on the first frame (and gives way to
  a new one when the backend says it joins no longer), else one is asked for. Three states, crossing under `arrivalFade(on: viewModel.phase)`
  (2026-12-10; `lily/Core/UI/Layout/ArrivalFade.swift`), so a reset swaps the link in place: a `LoadingSpace`
  filling the sheet until the link or a failure (invisible, "Loading" to VoiceOver; a `ProgressView` until then;
  the title and Done are all the sheet knows before the read, since the note and the actions stand under a card
  whose height is the link's); after a failed
  read `EmptyStateView.loadFailed` with the `.inviteLinkUnavailable` copy and Try again; else the link in full,
  drawn through `String.breakingAnywhere` with no line limit (it wraps wherever the line ends and is never
  truncated or hyphenated inside its token), not selectable (Copy and Share carry the link itself) and with the
  plain URL as its accessibility label; the note,
  the prominent `ShareLink(item: link)` (the app's `ShareButton` since 2026-12-13), the glass Copy whose label reads `copied` with a checkmark while
  `viewModel.justCopied` (no popup), and Reset link only while `viewModel.canReset`
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:loaded]`. Since 2026-12-11 (Phase 2) the link,
  the note, Share and Copy are drawn by the shared `LinkShareCard`, which the sheet gives the link, `Copy.note`,
  `LinkShareLabels(share: Copy.share, copy: Copy.copy, copied: Copy.copied)`, its three identifiers,
  `viewModel.justCopied` as `isCopied` and `viewModel.copy()` as `onCopy`; the sheet itself draws only the
  owner's Reset link under the card, a `lilyTextButton()` that is off while `viewModel.isResetting`. What the
  card draws and how is its contract ([Components](../../../Core/UI/Components/EGM.md))
  `[lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard]`.
- Done is `.disabled(viewModel.isResetting)`, like the swipe: while a reset is out the link on screen may be dead
  already `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:body]`.
- Reset never runs directly: the text button sets `resetRequest`, and the reset runs from the destructive button of
  the shared centered `.alert(item:)` titled `resetConfirmation` over `resetMessage` ("Every link to this chat
  stops working.", one short sentence so that the system's alert shows it whole at the largest type size), with
  Cancel
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:body]`. The failed state's action calls
  `viewModel.retry()`, which makes an owed reset or asks
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:content]`.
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
  `.onContinueUserActivity(NSUserActivityTypeBrowsingWeb)` to `dependencies.receiveLink(_:)` since 2026-12-11
  (Phase 2), until then to `dependencies.inviteLinks.receive(_:)`: the invite links' router is still asked
  first, and a URL it does not take is offered to the coach links, which present nothing here (a coach's page
  is shown on its tab; `lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink(_:)`; since
  2026-12-18 either is asked only once the launch's session check has settled, see that date below). It presents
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
- `inviteLinkSheets(dependencies:)` also wears `.coachSharing(dependencies:)` (2026-12-11, Phase 2), outside the
  presenter: it puts one `CoachSharing`, made from the root's dependencies and kept in state for the life of the
  view the modifier is on, into
  the environment (`\.coachSharing`), from which the Coaching pane's share chip makes a coach's share sheet. It
  stands here because this modifier is the one place over every screen that is given the root's dependencies;
  it presents nothing and has no part in an invite link
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:View.inviteLinkSheets(dependencies:)]`,
  `[lily/Features/Coaches/Views/CoachSharingEnvironment.swift:View.coachSharing(dependencies:)]`.
- **2026-12-13.** `GroupChatInviteLinkSheet.content` shows the loaded state while `viewModel.shareRequest`
  is set and hands that request to `LinkShareCard(request:…)`: the card draws the link from it, and its Share
  is `ShareButton`, which asks the app's presenter (`\.sharePresenter`) for the system's sheet instead of
  presenting through a `ShareLink`. The sheet's texts, identifiers, Copy and the owner's Reset are unchanged
  [`lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:GroupChatInviteLinkSheet.content`, `GroupChatInviteLinkSheet.loaded(_:)`].
- **2026-12-18, a link waits for the session check.** The presenter's two hand-overs are unchanged in the
  view (`dependencies.receiveLink(_:)` from `.onOpenURL` and from the continued browsing activity), but
  `receiveLink` no longer routes at once: it starts `AppDependencies.openLink(_:)`, which joins
  `sessionController.restore()` and then asks the invite links and the coach links. A link can open the
  app; its first frame stands on the cached session, and a link routed before the check was swept with a
  cached session the pool no longer had, or was left under the tab a restored session starts on. Routed
  after the check, the link is kept for whoever is signed in then, or waits under the landing for the
  sign-in sheet. With the check answered nothing is waited for, so a link opened in a running app is routed
  as before
  [`lily/Features/GroupChats/Views/InviteLinkPresenter.swift:InviteLinkPresenter`,
  `lily/App/AppDependencies+CoachShare.swift:AppDependencies.openLink(_:)`].
- 2026-12-26. The task on Mine's versions awaits `viewModel.followStore()`
  [`lily/Features/GroupChats/Views/GroupChatInfoView.swift:GroupChatInfoView`].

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
  in a `Task`, and the system share sheet through `ShareLink` (through the app's share presenter since
  2026-12-13); the join sheet calls `viewModel.load()` and `join()`;
  the presenter writes `InviteLinkRouter` and builds `makeJoinGroupChatViewModel(for:onJoined:)`
  `[lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:loaded]`,
  `[lily/Features/GroupChats/Views/InviteLinkPresenter.swift:InviteLinkPresenter]`. Since 2026-12-11 (Phase 2)
  the link sheet's `copy()` runs from the `AsyncButton` of the `LinkShareCard` and the system share sheet comes up
  from the card's `ShareLink` (the sheet's own `actions(for:)` until then; the card's `ShareButton` since
  2026-12-13); the presenter receives a link through
  `AppDependencies.receiveLink(_:)`, so a URL the invite links' router does not take may land the shell on a
  coach's page (`CoachLinkRouter`, through `AppNavigation.showCoaches(_:pushing:)`), while its two sheets'
  bindings still write the router directly (`signInDismissed(in:)`, `drop()`); and `coachSharing(dependencies:)`
  writes `\.coachSharing` into the environment
  `[lily/App/AppDependencies+CoachShare.swift:AppDependencies.receiveLink(_:)]`.
- **2026-12-13.** Share calls `SharePresenting.share(_:from:)` (one info line naming the chat, the system's
  sheet presented over this sheet; `docs/egm/lily/Core/UI/Implementations/EGM.md`)
  [`lily/Features/GroupChats/Views/GroupChatInviteLinkSheet.swift:GroupChatInviteLinkSheet.loaded(_:)`].

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats`, the view models these screens drive); `./scripts/ci.sh ui`
  (`lilyUITests/LilyGroupChatTests`, shard 3: `testCreatingAGroupChatOpensItAndListsItOnChats`,
  `testTheOwnerAddsRenamesRemovesAndDeletes`, `testAMemberLeavesTheChat`; and from `+Invites`, each launched with
  `-open-url` where a link opens the app: `testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt`,
  `testAnInviteLinkOpensTheJoinSheetAndJoiningOpensTheChat`, `testAGuestSignsInFirstAndTheJoinSheetFollows`,
  `testClosingTheSignInDropsTheInviteLink`, `testADeadInviteLinkSaysItNoLongerWorks`).
- Since 2026-12-11 (Phase 2): the link sheet through the shared card is still walked by
  `testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt` (the link in full under `invite-link-value`, Share, the
  note, Copy reading "Copied" in place, the reset, and a member's sheet without it; the identifiers did not
  change). That `AppDependencies.receiveLink(_:)`, which the presenter calls, leaves an invite link to its
  router and gives a coach's link to the coach links is `lilyTests/Coaches/CoachLinkRouterTests.swift`
  (`aSignedInCallerIsShownTheCoachAndAnInviteLinkKeepsItsRouter`, `aGuestIsShownTheCoachByTheLink`,
  `aDebugLaunchOpensTheCoachsPage`), and on a simulator
  `LilyCoachesTests.testACoachLinkOpensThatCoachsPageForAGuestAndBackLeadsToFind`
  (`lilyUITests/LilyCoachesTests+Link.swift`, launched with `-open-url`). The `onOpenURL` and user-activity
  wiring itself is reached by no test: a UI test cannot tap a universal link.
- **2026-12-13.** `LilyGroupChatTests.testAnInviteLinkOnTheFormerHostOpensTheJoinSheet`
  (`lilyUITests/LilyGroupChatTests+FormerHostLink.swift`); the walks of `LilyGroupChatTests+Invites.swift` read
  and open `https://iskra.red/join#…` links. The sheet's Share is asserted to exist and is not tapped by a
  walk; the presenter behind it is walked on the coach screens.
- **2026-12-18.** `AppDependenciesOpenedLinkTests.anInviteLinkOutlivesACachedSessionThePoolNoLongerHas` and
  `aLinkAfterTheCheckIsRoutedAtOnce` (`lilyTests/App/AppDependenciesOpenedLinkTests.swift`), over the root
  with the pool's answer held; `AppDependenciesGroupChatTests.openURLKeepsAnInviteLinkAndIgnoresAnythingElse`
  now reads the kept link once the check has answered. The view's two hand-overs are still reached by no
  test. The merge gate of 2026-12-18.

### The follow-up after the merge, 2026-12-26 (part 11)

- `EmptyStateView.inviteLinkFailed(retry:)` is the failed state of `JoinGroupChatSheet` and
  `GroupChatInviteLinkSheet`: the same title, message, action and retry both drew before
  [`lily/Features/GroupChats/Views/InviteLinkFailedState.swift:EmptyStateView.inviteLinkFailed(retry:)`].
- Every `#Preview` of this directory stands inside `#if DEBUG` (`ci.sh lint`).
