# GroupChats Views

Source: `lily/Features/GroupChats/Views/`

## Overview

Six files: `NewChatComposer` (the Chats roots' compose button and the sheet it opens, applied through
`View.newChatComposer(dependencies:)`), `NewGroupChatSheet` (the name, one status line and the people to pick),
`PeoplePickList` with `PeoplePickRow` (the searchable multi-select both people sheets share),
`AddGroupChatPeopleSheet`, `RenameGroupChatSheet` and `GroupChatInfoView` (the screen the chat's info button pushes:
header, roster, pinned bar, menu and confirmations). The three sheets are the shared `DraftSheet`
(`lily/Core/UI/Components/DraftSheet.swift`) around their own form; the list states are the shared
`CandidateListView` ([Groups Views](../../Groups/Views/EGM.md)). Loading and writes belong to
[ViewModels](../ViewModels/EGM.md); the views log nothing and mutate no store.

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
  `viewModel.accept`), `presentedSheet: InfoSheet?` (`addPeople`, `rename`, `report`) and
  `confirmation: GroupConfirmation?`; reads `@Environment(\.dismiss)`; private `actionBar`, `menu`, `sheet(for:)`,
  `accept(_:)`, `title(for:)`, `confirmationButton(for:)`, `buttonTitle(for:)`, `run(_:)`, and the keys `StoreKey`
  (Mine's `changes` and `loads`) and `BarKey` (`canAddPeople`, `showsChat`). Identifiers: `groupChatMore`
  (`group-chat-more`), `groupChatOpenChat` (`group-chat-open-chat`), `groupChatAddPeople` (`group-chat-add-people`),
  `groupChatRename` (`group-chat-rename`), `groupChatLeave` (`group-chat-leave`), `groupChatDelete`
  (`group-chat-delete`) `[lily/Config/AccessibilityIdentifiers+GroupChats.swift:AccessibilityIdentifiers]`.
- Copy: `AppBranding.GroupChats` (`newChat`, `namePrompt`, `create`, `picked(_:)`, `emptyTitle`, `addPeople`, `addPeopleTitle`, `add`,
  `rename`, `renameTitle`, `save`, `leave`, `delete`, `report`, `more`, `deleteConfirmation`,
  `removeConfirmation(memberName:)`, `hint(for:)`), `AppBranding.Groups.membersSection`, `openChat` and
  `leaveConfirmation(groupName:)`, `AppBranding.Forms.cancel`, `AppBranding.remove`
  `[lily/Config/AppBranding+GroupChats.swift:AppBranding.GroupChats]`.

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
  holding `MembersList`; inline title, `.hidesTabBarOnCompact()`, the bar in `safeAreaInset(edge: .bottom)`, and the
  shared `chatDestination(item: $detail.openedChat, dependencies:)`, so Open chat pushes the chat in place
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:GroupChatInfoView]`.
- The pinned bar: while `viewModel.detail.showsOpenChat` (the screen was not reached from the chat) the primary is
  the prominent Open chat and Add people is a `lilyGlassIconButton()` beside it, drawn only while
  `viewModel.canAddPeople`; otherwise, while `canAddPeople`, Add people is the prominent primary; a caller offered
  neither gets no bar. Both Add people forms share `groupChatAddPeople`; the bar wears `.detailMorph(on: BarKey)`
  `[lily/Features/GroupChats/Views/GroupChatInfoView.swift:actionBar]`.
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

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats`, the view models these screens drive); `./scripts/ci.sh ui`
  (`lilyUITests/LilyGroupChatTests`, shard 3: `testCreatingAGroupChatOpensItAndListsItOnChats`,
  `testTheOwnerAddsRenamesRemovesAndDeletes`, `testAMemberLeavesTheChat`).
