# Groups Views

Source: `lily/Features/Groups/Views/`

## Overview

Twenty-eight SwiftUI files: the Discover screen with its card list, carousel and tiles; the group detail (redesigned
2026-11-27: the centered `DetailHeader`, the place, People and About cards in `GroupDetailView+Content.swift`, the
access-driven pinned action bar, the toolbar menu and the Events | Tournaments segments, with the roster pushed from
the People card onto `GroupMembersView`); the edit draft form and sheet with its standalone visibility and permission section contents
(extracted 2026-11-10 for the creation wizard's pages; creating walks the wizard since slice 3, 2026-11-11, seeded
from the detail's create affordances); the invite and report sheets, and `CandidateListView`, the list body the
invite sheet shares with a group chat's people picker (2026-12-01); roster, group and conversation
rows; and `groupDestinations`, the `View` modifier that registers every typed navigation destination a stack needs
for groups. Views own or receive the view models of [ViewModels](../ViewModels/EGM.md) through `AppDependencies` and
call them from `task`, `refreshable`, `onChange` and button actions; role gating comes from `GroupAccess` and
`GroupDetailSection.available` in [Models](../Models/EGM.md), and every destructive action waits for a
`GroupConfirmation` dialog (leave and delete in `GroupDetailView`, the roster's remove and ban in
`GroupMembersView`).

## Interface

- `GroupDetailView(viewModel: GroupDetailViewModel, dependencies: AppDependencies)`: owns `@State` `viewModel`,
  `events: EventListViewModel` (scope `.group(id:)`), `tournaments: TournamentListViewModel`, `members:
  MembersViewModel?`, `section: GroupDetailSection`, `presentedSheet: DetailSheet?` (`invite`, `edit`, `createEvent`,
  `createTournament`, `signIn`, `report`; `isWizard` marks the two create cases — `WizardPresentable` since
  2026-11-14, so the cover rule is the shared `presentsAsCover(on:)`, read as `presentsWizardAsCover`), `wizardModel:
  AppCreationWizardModel?` (made once per presentation in `GroupDetailView+Create.swift`'s `presentWizard`, owned
  above both presenters), `confirmation: GroupConfirmation?`; reads `@Environment(\.dismiss)` and `\.layoutMode`; binds
  `$viewModel.openedChat` into the shared `chatDestination(item:dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`, 2026-11-15); mounts the pinned bar with
  `pinnedBottomBar { actionBar }` (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`, 2026-12-05;
  `safeAreaInset(edge: .bottom)` before: the tab bar holds its room in the bottom safe area until its hide lands,
  a moment into the push, and the bar stood that room higher and dropped; now, on a compact width of a tab's
  stack, the detail stands on the window's own bottom inset from the first frame and the bar is in its place as
  the detail slides in, while on a regular width and in the profile sheet the safe area is left as it is; the
  `lily/Core/UI/Layout` contract; filmed, `docs/notes/shell-and-navigation.md`, 2026-12-05) and registers
  `navigationDestination(for: GroupMembersDestination.self)`, drawn only while a members
  model exists (2026-11-27); wears `.hidesTabBarOnCompact()` after its inline
  title (2026-11-24, the detail-subpage rule: on a compact width the floating tab bar fades away with the push and
  back in with the pop, the stack root's `animatesTabBar` owning the animation, by the bar's opacity since
  2026-12-04; nothing changes on a regular width);
  stamps `AccessibilityIdentifiers.groupSection`
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- `GroupDetailView+Content.swift` (2026-11-27, replacing `GroupHeader` and `GroupActionRow`): the detail's blocks as
  an extension — `header` (`DetailHeader`: the sport's mark, or the generic groups mark in the `.secondary` tint for
  a group without a type, the name, visibility · member count as the caption, and since 2026-12-01 the `status`
  chip `Copy.inviteOnly` exactly while `access == .inviteOnly`), `detailsSection` (a `GlassCard`
  `PlaceLine` with the distance from `events.userLocation`, only when the group has a location), `peopleSection`
  (the People card: one `PeopleSummaryRow` since 2026-11-28 — title `AppBranding.People.organisedBy(name:
  group.ownerName)`, caption `AppBranding.Groups.members(group.memberCount)`, the stack the roster's first names,
  which the owner leads, and since 2026-12-22 their photos by the same places (`members.map(\.avatar)`) — identifier `peopleRow`, opening
  `GroupMembersDestination` only while `viewModel.showsRoster`; the Organised-by and Members row pair until
  then), `aboutSection` (the description card, only when one
  exists) and `actionBar` (the pinned `DetailActionBar`)
  [`lily/Features/Groups/Views/GroupDetailView+Content.swift`:`GroupDetailView.header`];
  `GroupDetailMenu(viewModel:, onEdit:, onLeave:, onReport:, onDelete:)` (`onInvite` and `onCreateTournament` left
  2026-11-29 with their items: inviting and creating are the pinned bar's)
  (identifiers `groupLeave`, `groupReport`, `groupMore`) [`lily/Features/Groups/Views/GroupDetailMenu.swift`:`GroupDetailMenu`];
  `GroupEventsSegment(viewModel: EventListViewModel)` [`lily/Features/Groups/Views/GroupEventsSegment.swift`:`GroupEventsSegment`].
- `GroupLoaderView(viewModel: GroupLoaderViewModel, dependencies:)` drawing the detail from
  `GroupLoaderViewModel.group` under a waiting screen keyed by `GroupLoaderViewModel.phase` (2026-12-10; a switch
  on the `State` before), through the shared `LoaderScreen` ([Components](../../../Core/UI/Components/EGM.md)),
  which wears `.hidesTabBarOnCompact()` like the detail (2026-11-24; on this view itself until 2026-12-10)
  [`lily/Features/Groups/Views/GroupLoaderView.swift`:`GroupLoaderView`].
- `DiscoverGroupsView(dependencies:)` owning a `DiscoverGroupsViewModel` from `makeDiscoverGroupsViewModel()`,
  started in `init` from what Explore's carousel shows (`viewModel.start(from: dependencies.lists.discover)`,
  2026-11-30), so the push lands on content, binding
  `$viewModel.query` (searchable) and `$viewModel.typeFilter` (identifier `groupsTypeFilter`)
  [`lily/Features/Groups/Views/DiscoverGroupsView.swift`:`DiscoverGroupsView`]; `DiscoverGroupList(viewModel:)`
  [`lily/Features/Groups/Views/DiscoverGroupList.swift`:`DiscoverGroupList`]; `GroupCarousel(viewModel:)` (identifiers
  `groupsSeeAll`, `groupCarousel`) and `GroupTileGrid(groups:, distance:)` with `static tile(for:distance:fillsWidth:)`
  [`lily/Features/Groups/Views/GroupCarousel.swift`:`GroupTileGrid`]; `GroupTile(group:, distance:, fillsWidth:)`
  [`lily/Features/Groups/Views/GroupTile.swift`:`GroupTile`]; `GroupCard(group:, distance:)`
  [`lily/Features/Groups/Views/GroupCard.swift`:`GroupCard`]; `GroupBadge(ref: EventGroupRef, capsWidth:)`
  [`lily/Features/Groups/Views/GroupBadge.swift`:`GroupBadge`]; `HostedInLine(group: EventGroupRef)`
  [`lily/Features/Groups/Views/HostedInLine.swift`:`HostedInLine`], a `ChevronLink` (`lily/Core/UI/Components`) when
  the group is linkable, the same label in `.secondary` otherwise; `HostedInCard(group: EventGroupRef)`
  [`lily/Features/Groups/Views/HostedInCard.swift`:`HostedInCard`] (2026-11-28), the event detail's prominent form of
  the same rule — the group's mark (`Symbols.groups`, `.secondary` tint, `avatarMedium`), "Group" (or "Members only"
  for a private group's game) over the name in `Fonts.itemTitle`, a `.plain` `NavigationLink` with the chevron when
  `isLinkable` and a plain card otherwise, identifier `eventHostedGroup`; the tournament detail keeps `HostedInLine`.
- `GroupDraftSheet<Model: GroupDraftEditing>(viewModel:, title:, submitTitle:, errorCenter:)`
  over the shared `DraftSheet` (identifiers `createGroupCancel`, `createGroupSubmit`)
  [`lily/Features/Groups/Views/GroupDraftSheet.swift`:`GroupDraftSheet`]; `GroupDraftForm(draft: Binding<GroupDraft>,
  issues:)` (identifiers `createGroupName`, `createGroupDescription`, `createGroupLocationName`,
  `createGroupLocationDetail` — the optional detail line, 2026-11-12 — `createGroupPickOnMap`; the description row wears the shared `OptionalMarker` (2026-11-11; below the
  field since 2026-11-13, the seventh round), and a private draft's name field wears it too (`nameMarked`,
  2026-11-13, like the wizard's place page) — the where section's
  footer still says "Optional for a private group.")
  [`lily/Features/Groups/Views/GroupDraftForm.swift`:`GroupDraftForm`], and
  `GroupPermissionToggles(membersCanCreateEvents:, membersCanInvite:)`, the two member-permission toggles
  [`lily/Features/Groups/Views/GroupPermissionToggles.swift`:`GroupPermissionToggles`] — the permissions section
  content, standalone since 2026-11-10; `EditGroupSheet(viewModel:, errorCenter:)`
  [`lily/Features/Groups/Views/EditGroupSheet.swift`:`EditGroupSheet`] (creating walks the wizard; `CreateGroupSheet`
  deleted with slice 3, 2026-11-11; the visibility section, `GroupVisibilityChoice`, `allowsVisibilityChoice` and the
  `createGroupVisibility` identifier deleted 2026-11-11 — the visibility is fixed once created and the wizard's
  visibility page owns the create pick as cards, so the form never offers it).
- `InvitePeopleSheet(viewModel:, errorCenter:)`: `InvitePeoplePage(viewModel:, closesWithDone: true)` at the root
  of a stack of its own. `InvitePeoplePage(viewModel:, closesWithDone: Bool = false)` is the page itself (a
  `CandidateListView` with one `InviteCandidateRow` per candidate; it holds the view model and loads it): at a
  sheet's root it carries Done (`lilyToolbarTextButton()`), pushed on a stack the bar's back button is the way
  out. `InviteCandidateRow(candidate:, onInvite:)` (identifiers `inviteCandidate(id)`, `inviteSend(id)`;
  `isSending` and the spinner it drew left 2026-11-29)
  [`lily/Features/Groups/Views/InvitePeopleSheet.swift`:`InvitePeopleSheet`, `InvitePeoplePage`]
  [`lily/Features/Groups/Views/InviteCandidateRow.swift`:`InviteCandidateRow`].
- `CandidateListView<Row: View>(content: CandidateListContent, candidates: [InviteCandidate], query:
  Binding<String>, showsSearch: Bool, emptyTitle: String, onRetry: () -> Void, row: (InviteCandidate) -> Row)`
  (2026-12-01, extracted from `InvitePeopleSheet`): the body of a people sheet under its bar — the name search
  (identifier `inviteSearch`, prompt `AppBranding.Groups.Invite.searchPrompt`) while `showsSearch`, then the list's
  state; the invite sheet and `PeoplePickList` ([GroupChats Views](../../GroupChats/Views/EGM.md)) draw their own
  rows in it [`lily/Features/Groups/Views/CandidateListView.swift`:`CandidateListView`].
- `MembersList(viewModel: MembersViewModel, confirm: (GroupConfirmation) -> Void)` (identifier `membersList`) and
  `MemberRow(member:, isSelf:)` (identifier `memberRow(id)`; since 2026-12-22 it hands `member.avatar` to its
  `PersonRow`, so a roster row wears the member's photo) [`lily/Features/Groups/Views/MembersList.swift`:`MembersList`]
  [`lily/Features/Groups/Views/MemberRow.swift`:`MemberRow`].
- `GroupMembersView(viewModel: MembersViewModel)` and the navigation value `GroupMembersDestination { groupId }`
  (`lily/Features/Groups/Views/GroupMembersView.swift`, 2026-11-27): the members screen the People card's row pushes —
  `MembersList` in a `ContentScreen { ScrollView }` under the detail's margins, titled
  `AppBranding.Groups.membersSection`, wearing `.hidesTabBarOnCompact()`; it owns the remove/ban confirmation — a
  centered `.alert(item:)` with an explicit Cancel since 2026-11-29, a `.confirmationDialog(item:)` before (its
  `run` ignores `.leave` and `.delete`, which stay with the detail) — and reads the
  detail's own members model, so a change made here reaches the People card on the way back. The detail's
  destination closure gives it `.id(ObjectIdentifier(members))` (2026-11-30): the screen keeps the model it was
  built with in `@State`, so when an access change rebuilds the detail's model the roster on top is re-identified
  onto the new one instead of drawing the old role's menus.
- `ReportSheet(viewModel: ReportViewModel, errorCenter:)` (identifiers `reportComment`, `reportDone`, `reportSubmit`;
  Done and Cancel are `lilyToolbarTextButton()`) [`lily/Features/Groups/Views/ReportSheet.swift`:`ReportSheet`].
- `GroupRow(group:, hasUnread:)`, `GroupRowContent(name:, visibility:, caption:, hasUnread:, isPerson:,
  avatarSymbol:, markTint: AvatarCircle.Tint = .secondary)` [`lily/Features/Groups/Views/GroupRow.swift`:`GroupRow`,
  `GroupRowContent`] (`markTint` is the non-person mark's tint: `.sport` for a game's type, 2026-11-06; since
  2026-12-22 `GroupRowContent` also takes `photo: RemotePhoto?` after `isPerson:`, drawn only on a person's
  circle, and `GroupRow` hands a direct conversation's row its counterpart's `avatar`, so the Chats list shows
  the other person's photo; a group's, a room's and a group chat's mark never takes one);
  `GroupRowList<RowMenu: View>(groups:,
  unread: UnreadCenter?, selectedID:, rowMenu:, onOpen:)` (identifier `groupRow(id)` per row) and its `RowMenu ==
  EmptyView` convenience `init(groups:, unread:, onOpen:)` [`lily/Features/Groups/Views/GroupRowList.swift`:`GroupRowList`].
- `View.groupDestinations(dependencies:, onTournamentChange: (@MainActor (Tournament) -> Void)? = nil)`, applying
  the private `GroupDestinations` modifier that registers `navigationDestination(for:)` `SportGroup`,
  `GroupInfoDestination`, `EventGroupRef`, `ChatDestination`, `DiscoverGroupsDestination`, `UserProfileDestination`,
  `TournamentDestination`, `DiscoverTournamentsDestination`, `EventDestination` (2026-11-15)
  [`lily/Features/Groups/Views/GroupDestinations.swift`:`groupDestinations`].
- **2026-12-13.** `GroupDraftForm`'s type row is Core's `FoldedTypePicker(caption: Copy.eventType, anyTitle:
  Copy.anyType, selection: .oneOrAny(draft.type), onSelect: { draft.type = $0 }, identifiers:)` with the
  identifiers `create-group-type-any`, `create-group-type-search`, `create-group-type-expand` and
  `create-group-type-<wire name>` (`AccessibilityIdentifiers+FoldedTypes.swift`); it was every sport at once as
  `EventTypeChips` under a `CaptionedControl` [`lily/Features/Groups/Views/GroupDraftForm.swift:GroupDraftForm.typeChoice`]. Discover's
  type filter (`TypeFilterButton`, Core) draws its panel as type bubbles and opens on the chosen sport
  (`docs/egm/lily/Core/UI/Components/EGM.md`).
- Since 2026-12-25: `PendingInvitesView`, `PendingInviteRow`, `PendingInvitesDestination`
  [`lily/Features/Groups/Views/PendingInvitesView.swift`]; `GroupDetailMenu.onPendingInvites`
  [`lily/Features/Groups/Views/GroupDetailMenu.swift:GroupDetailMenu`].

## Invariants

- The pinned bar (2026-11-27) holds everything a member does in the group, each its own button, and none of it
  repeats in the toolbar menu (2026-11-29, the same split on events, groups and tournaments): the invite icon shows
  under `access.canInvite(in:)` (`groupInvite`), the create-event
  icon under `canCreateEvents(in:)` (`groupCreateEvent`) and the create-tournament icon
  (`DesignTokens.Symbols.tournament`, accessibility label `AppBranding.Tournaments.Create.menuItem`, identifier
  `groupCreateTournament` = "group-create-tournament", running `presentCreateTournament()`; 2026-11-29, the menu's
  item before) under the private `canCreateTournaments`, `AppConfig.FeatureFlags.tournaments &&
  access.canCreateEvents(in:)`, all three `lilyGlassIconButton()`; the primary slot switches
  exhaustively on `access` — `.member`/`.conversation`/`.room`/`.groupChat` (the last since 2026-12-01) draw the prominent Open chat (`groupOpenChat`) only
  while `showsOpenChat`, its label a `DetailBarPrimaryLabel` (the title with the chat glyph, then the title alone,
  then the glyph alone, so three circles beside it never wrap the capsule to two lines) with the button itself
  carrying `Copy.openChat` as its accessibility label, whichever form is drawn (2026-11-29; a plain `Label`
  before); `.canJoin` an `AsyncButton` (join) and `.guest` a sign-in button, both
  `lilyProminentButton()`, `.inviteOnly` nothing in the slot (`EmptyView`) and, since 2026-12-01, no bar at all:
  `actionBar` mounts the private `buttonsBar` (the `DetailActionBar`) only while `viewModel.showsActionBar`
  (see [ViewModels](../ViewModels/EGM.md): never for `.inviteOnly`, nor for a member with no chat, invite or
  create button), inside a `Group` wearing the bar's `detailMorph(on: BarKey)`, so the bar fades when it comes or
  goes, and the
  line reads in the header — `DetailHeader`'s `status` is `Copy.inviteOnly` exactly while `access == .inviteOnly`,
  `nil` otherwise (the bar's `notice`, centred above the buttons row, 2026-11-30; a `DetailBarNotice` in the
  primary slot before that) — `.full` an action-less (so disabled) `AsyncButton`
  reading "Group is full" in the prominent style (no spinner and no dimming in flight, the view model's `isBusy`
  guarding the second tap; spinnerless `BusyButton`s 2026-11-28, `AsyncButton`s since 2026-11-29); the join,
  sign-in and full buttons share `groupJoin`; the bar wears
  `.detailMorph(on:)` keyed on a private `Equatable` `BarKey` (the `access` plus `canInvite(in:)`,
  `canCreateEvents(in:)` and `showsOpenChat`; the tournament circle follows `canCreateEvents(in:)`, the flag being
  constant) and the three icon circles `.detailBarIconTransition()`, so a landed
  join cross-fades the primary and scales the circles in as the layout slides (2026-11-29)
  [`lily/Features/Groups/Views/GroupDetailView+Content.swift`:`GroupDetailView.actionBar`,
  `GroupDetailView.buttonsBar`, `GroupDetailView.header`]; the detail's scroll
  content wears `.detailMorph(on:)` keyed on a private `ContentKey` (the group plus the roster's display names), so
  the People stack and the header's count slide too (2026-11-29)
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- `GroupDetailMenu` manages the group itself and its items are gated, in this order with the destructive ones last
  (2026-11-29): Edit by `canEdit`, Report by `viewModel.canReport`, Leave (destructive) by `canLeave`, Delete
  (destructive) by `canDelete`. Before 2026-11-29 it also held Invite (by `canInvite`) and Create tournament (by
  `AppConfig.FeatureFlags.tournaments && canCreateEvents`), and Leave stood before Report; the file no longer reads
  the feature flag [`lily/Features/Groups/Views/GroupDetailMenu.swift`:`GroupDetailMenu`]; the toolbar
  item is added only when `viewModel.showsMenu`, which is true exactly when one of the four items shows
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- `GroupDetailView` roots in `ContentScreen { ScrollView }` with `.refreshable`, `detailMargin` padding and
  `readableColumn()`, in order header, details, People, about, picker, segment (2026-11-27); `sections =
  GroupDetailSection.available(for:in:)` (events and tournaments only — the roster is no segment), the segmented
  picker shows only for more than one section, and a selection that disappears falls back to `.events` (an
  `onChange(of: sections)` resets it): the private `shownSection` (`.tournaments` only when `sections` offers it,
  else `.events`) drives both `segment` and the pull-to-refresh `refresh()`, which also reloads the members model
  behind the People card, so the two cannot drift; `segment` wears `.segmentFade(on: shownSection)`, so the
  picker's panes cross-fade in place (2026-11-30; `lily/Core/UI/Layout/SegmentFade.swift`)
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- Leave, Delete, Remove and Ban never run directly: each sets a `confirmation` and runs only from the destructive
  button of a centered `.alert(item:)` titled by `GroupConfirmation.title(groupName:)` and carrying an explicit
  Cancel (2026-11-29; a `.confirmationDialog(item:)` bottom sheet before) — the menu's Leave and
  Delete in `GroupDetailView`, the roster's Remove and Ban in `GroupMembersView` (2026-11-27), whose `run` ignores
  the detail's two cases; `MembersList` routes
  any action with a `confirmation(for:)` to `confirm(_:)` and shows a context menu only for a non-empty `actions(for:)`
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`]
  [`lily/Features/Groups/Views/GroupMembersView.swift`:`GroupMembersView`]
  [`lily/Features/Groups/Views/MembersList.swift`:`MembersList`].
- The members model is rebuilt on every `access` change (`showsRoster ? makeMembersViewModel : nil`), loads with the
  detail keyed on its identity — the People card's stack needs the first names (2026-11-27) — and follows the group
  through `onChange(of: viewModel.group)` → `members?.update(group:)`; tournament
  loads are gated by `AppConfig.FeatureFlags.tournaments`; the detail dismisses itself when `isGone` turns true
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- Open chat never switches tabs: the bar's primary button calls `viewModel.openChat()` and the chat is pushed on
  the detail's own stack through the shared `chatDestination(item: $viewModel.openedChat, dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`, extracted 2026-11-15 from the three identical pushes), so Back
  returns to the group (the 2026-11-05 profile rule, adopted 2026-11-15); the helper registers the pushed chat's
  hide under its own token (`\.tabBarHideToken`) and releases it when the item binding clears (2026-11-19) — an
  item push never moves the stack's bound path, so no prune would free the hide after the pop — and since the
  detail hides the bar too (2026-11-24) the pop lands with it still away; a room deleted while open is covered by `ChatView`'s own
  `isGone` dismissal [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- `GroupDestinations` never opens `GroupDetailView` for a conversation, a room or a group chat: a `counterpart` goes to
  `UserProfileView`, `isTournamentRoom` to `TournamentDetailView`, `isEventRoom` to `EventLoaderView` over its
  `EventDestination`, both carrying the push's own `context` (2026-11-15; forwarded 2026-11-23), and `isGroupChat`
  to `GroupChatInfoView` over `dependencies.makeGroupChatInfoViewModel(for:context:)` with the same `context`
  (2026-12-01), checked in that order before the group detail; a `SportGroup`
  push is `.standalone`, a
  `GroupInfoDestination` push `.fromChat`; a nil `onTournamentChange` defaults to
  `dependencies.tournamentChanges.recordChange()` [`lily/Features/Groups/Views/GroupDestinations.swift`:`GroupDestinations`].
- `GroupDraftForm` offers no visibility choice (fixed once created; the wizard's visibility page owns the create
  pick, 2026-11-11); the permissions section content is `GroupPermissionToggles`; each section's footer stays in the
  form and shows the first matching `GroupDraft.Issue` (name and description issues under the group section, the
  four location issues under "where", `placeNotChosen` among them since round 5, 2026-11-12; the where section
  hands `draft.placeChosen` and the detail binding to `PlaceFields`); the form uses
  `readableColumn()` [`lily/Features/Groups/Views/GroupDraftForm.swift`:`GroupDraftForm`].
- `DiscoverGroupList` shows an invisible `LoadingSpace` while `isInitialLoad` (a `ProgressView` until 2026-12-10),
  an `EmptyStateView` in a refreshable scroll when
  `nothingMatched`, else an `AdaptiveCardGrid`; one state cross-fades into the next under
  `.animation(.easeInOut(duration: DesignTokens.Duration.normal), value: [isInitialLoad, nothingMatched])`
  (2026-11-30); `loadMore` fires only when the appearing card is the last and
  `canLoadMore`, and the next page lands under the last card with no mark in between (the "loading more" row and
  the `VStack` that held it left 2026-12-10; `isLoadingMore` now only keeps one page request in flight);
  `DiscoverGroupsView` roots in `ContentScreen` with an always-shown navigation-drawer search
  [`lily/Features/Groups/Views/DiscoverGroupList.swift`:`DiscoverGroupList`]. Since 2026-11-30 the screen's view
  model starts from `dependencies.lists.discover` (the carousel's groups and position, a first-frame hint — the
  rule is `DiscoverGroupsViewModel.start(from:)`'s, [ViewModels](../ViewModels/EGM.md)), so the wait remains
  only for a screen opened with nothing to start from, and the `.task` still searches
  [`lily/Features/Groups/Views/DiscoverGroupsView.swift`:`DiscoverGroupsView.init`].
- `GroupLoaderView` (2026-12-10) is `LoaderScreen(title: viewModel.ref.name, phase: viewModel.phase, gone:,
  failed:)` over its detail, the screen it shares with `EventLoaderView`
  ([Components](../../../Core/UI/Components/EGM.md), where the `ZStack`, the `FadingPresence` over `.arrival` and
  the reason for them live). The detail, `GroupDetailView(context: .standalone)`, is built inside the view's own
  `if let group = viewModel.group` and mounts whole and unanimated as soon as the group is there; the reference's
  name is on the bar from the first frame; `gone` is the "no longer available" `EmptyStateView` and `failed` the
  failed state whose retry runs `viewModel.load()`. The view keeps the `.task` that runs `loadIfNeeded()`. Before
  2026-12-10 each state was its own `ContentScreen` under a `Group`, `.loading` a `ProgressView` with no title,
  and the detail popped in [`lily/Features/Groups/Views/GroupLoaderView.swift`:`GroupLoaderView`, `gone`,
  `failed`], [`lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`].
- Identified containers set `.accessibilityElement(children: .contain)` before their identifier (`InviteCandidateRow`,
  `MembersList`); the Invite button is disabled only when `isInvited`, reads "sent" once invited and keeps its look
  while the invite is on its way — no spinner and no in-flight disable since 2026-11-29 (`isInvited || isSending`
  with a `BusyLabel` spinner before); `InvitePeopleViewModel.invite` ignores the second tap
  [`lily/Features/Groups/Views/InviteCandidateRow.swift`:`InviteCandidateRow`].
- `CandidateListView` switches on `CandidateListContent`: `.loading` an invisible `LoadingSpace` filling the sheet,
  `.failed` the failed state with Try again running `onRetry`, `.closed` an `EmptyStateView` with the invite glyph
  under the refusal's own title and sentence and no retry, `.nobody` an `EmptyStateView` under the caller's `emptyTitle` (the invite
  sheet's "Nobody to invite yet", the picker's "Nobody to add yet") over the shared
  `AppBranding.Groups.Invite.emptyMessage`, `.noMatches` the nobody-found state, `.people` a `ScrollView` of rows
  each followed by `AvatarRowDivider()`, with `scrollDismissesKeyboard(.interactively)`; the search field shows only
  while `showsSearch`; it wears no `readableColumn()` of its own, the hosting sheet does. The whole body, search
  field and list, wears `arrivalFade(on: content.phase)`: the answer fades in as one, and because
  the phase is the load's (`.waiting`, `.failed`, `.gone`, `.arrived`) and not the content's, a typed name that turns the
  rows into "no matches" and back swaps nothing and the field keeps its focus
  [`lily/Features/Groups/Views/CandidateListView.swift`:`CandidateListView`],
  [`lily/Features/Groups/Models/CandidateList.swift`:`CandidateListContent.phase`].
- `MembersList` keeps a full-width `LoadingSpace` while `awaitsRoster` (`isLoading` with no member to show; a
  `ProgressView` until 2026-12-10) and wears `arrivalFade(on: awaitsRoster)` on its rows' stack, so the first
  rows fade into that room; the fade sits inside the identified container and inside
  `.task(id: ObjectIdentifier(viewModel))`, whose load a swap of identity would otherwise restart
  [`lily/Features/Groups/Views/MembersList.swift`:`MembersList`, `awaitsRoster`].
- Sheets are forms: `InvitePeopleSheet` (around `InvitePeoplePage`) and `ReportSheet` root in a `NavigationStack`
  over a `ContentScreen` and mount their own popup; `InvitePeopleSheet` through `.lilyFormSheet()` and `.errorPopup(errorCenter)`, `ReportSheet` through
  `.lilyFormSheet(errorCenter:lockedWhile: viewModel.isSubmitting)` after detents `.medium`/`.large` (the grabber, the
  dismissal lock while submitting and the popup in one modifier); its Cancel reads `AppBranding.Forms.cancel` and is
  disabled while submitting, its Send is a `DraftSubmitButton(isEnabled: viewModel.canSubmit ||
  viewModel.isSubmitting)`, so it keeps its look through its own request (2026-11-29), and it
  shows only Done once submitted
  [`lily/Features/Groups/Views/ReportSheet.swift`:`ReportSheet`].
- Rows: `GroupRow` draws a person row for a `counterpart`, else a group row with the visibility glyph and
  `avatarSymbol` (in a `markTint` mark; a person's avatar keeps the accent); a group chat's row passes
  `visibility: nil`, so no lock follows its name (it is always private; 2026-12-01), and its mark is the bubbles
  through `avatarSymbol`,
  adding "Active today" only when `isActive(on: .now)`; `GroupRowList` attaches a context menu only when
  a `rowMenu` is given; `MemberRow` shows a role chip for owner and admin only; `GroupCard`/`GroupTile` add the joined
  caption only for members; `HostedInLine` links only when `ref.isLinkable`, and the chevron, never a colour, is the
  link's cue
  [`lily/Features/Groups/Views/GroupRow.swift`:`GroupRow`] [`lily/Features/Groups/Views/HostedInLine.swift`:`HostedInLine`].
- No file branches on `LayoutMode`; adaptive layout is delegated to `AdaptiveCardGrid`, `TileCarousel` and `TileGrid`
  [`lily/Features/Groups/Views/GroupCarousel.swift`:`GroupCarousel`].
- **2026-12-13.** The group form folds its sports as the event's edit form folds its type: "Any type", the
  head of the list and whatever is chosen, a search, and "See all" for the rest, so a choice is never hidden
  and the form does not grow by a screen of circles. The picker draws its own caption, so the fold stays one
  `Form` row whose identity changes with it and nothing slides. One sport or none: `nil` (the "any" entry) is
  written to `draft.type` like a type [`lily/Features/Groups/Views/GroupDraftForm.swift:GroupDraftForm.typeChoice`].
- **2026-12-14.** `DiscoverGroupsView` keeps its bottom safe area in `@State footInset` (`onGeometryChange` of
  `safeAreaInsets.bottom`) and hands it to `TypeFilterButton(typeFilter:identifier:footInset:)`, so the type
  panel ends above the tab bar (`DropdownPanelRoom`, `docs/egm/lily/Core/UI/Layout/EGM.md`)
  [`lily/Features/Groups/Views/DiscoverGroupsView.swift:DiscoverGroupsView`]. The group form's folded picker is four across on a
  phone and keeps the chosen sport in sight while a search is typed; nothing in `GroupDraftForm` changed for it.
- 2026-12-25: the menu shows "Pending invites" (`group-pending-invites`) only for `GroupAccess.canManageInvites`; the
  detail pushes the page by item on the stack it is on. The page keeps `LoadingSpace` while the list is awaited,
  an empty state when nothing is pending, a retry state after a failed first load, else one `ConversationRow` a
  person with a glass "Withdraw" (`pending-invite-withdraw-<user>`) that asks in a centered destructive alert;
  the page hides the tab bar on compact. The leave's alert shows `GroupConfirmation.message(in:)` under its
  title [`lily/Features/Groups/Views/GroupDetailView.swift:GroupDetailView`].

- **2026-12-25** (review finding XA-02). `DiscoverGroupList` draws the empty state for `nothingMatched` and for
  `foundNothingSoFar`, the second with the action "Keep looking"; under cards it draws the same words as a text
  button (`groups-look-further`) while `canLookFurther`; both call `loadMore()`
  (`lily/Features/Groups/Views/DiscoverGroupList.swift:DiscoverGroupList.states`, `.lookFurtherButton`). Not
  under a UI walk: the mock answers one page.
- 2026-12-26. `GroupDetailView`'s task on Mine's versions awaits `viewModel.followStore()`; the pull awaits
  `viewModel.refresh()` first and reloads nothing for a group found gone
  [`lily/Features/Groups/Views/GroupDetailView.swift:GroupDetailView`]. Verified by the walk
  `LilyGroupsTests.testLeavingFromTheChatsInfoShowsNoRefusal`.

## Side Effects

- View-model calls: `loadIfStaleNearTheUser()` on Discover's `.task`, `cancel()` on disappear, `loadMore()` when the
  last card appears, `search()` on pull; `recordViewed()`, `events.loadIfStale()` keyed on `eventChanges.version`,
  `refreshFromStore()` keyed on `(groupChanges.version, myGroups.loadVersion)`, `tournaments.loadIfStale()` keyed on
  `tournamentChanges.version`, `loadUserLocation()` for both lists on the detail; `join()` from the bar, whose three
  circles present the invite sheet and the two creation wizards (the tournament one from the menu before
  2026-11-29);
  `leave()`, `delete()` after the detail's confirmation and `members.perform(.remove|.ban, on:)` after
  `GroupMembersView`'s (2026-11-27); `loadIfNeeded()`/`load()` on the
  loader; `load()`/`invite(_:)` on the invite sheet; `submit()` on the report sheet
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`]
  [`lily/Features/Groups/Views/DiscoverGroupsView.swift`:`DiscoverGroupsView`]; `members.load()` keyed on the model's
  identity on the detail (the People card's stack), `unban(_:)` and `perform(_:on:)` from the roster menu
  [`lily/Features/Groups/Views/MembersList.swift`:`MembersList`].
- Navigation: `NavigationLink(value:)`/`TileLink(value:)` push a `SportGroup`, "See all" a `DiscoverGroupsDestination`,
  `HostedInLine` an `EventGroupRef`, the People card's row a `GroupMembersDestination` (2026-11-27); Open chat sets `viewModel.openedChat`, pushed in place through the shared `chatDestination` (2026-11-15);
  `GroupDestinations`
  builds the destination view models through `AppDependencies` (`makeGroupDetailViewModel`, `makeGroupLoaderViewModel`,
  `makeChatViewModel`, `makeUserProfileViewModel`, `makeTournamentDetailViewModel`, `makeGroupChatInfoViewModel`)
  [`lily/Features/Groups/Views/GroupDestinations.swift`:`GroupDestinations`].
- Sheets presented from the detail: `InvitePeopleSheet`, `EditGroupSheet` (`onChange: viewModel.accept`),
  `SignInSheet`, `ReportSheet`, each with `dependencies.errorCenter`, and the creation wizard for the two create
  cases — seeded `CreationSeed(kind:, lockedGroup: group.ref)` with `onCreatedEvent` adding to `events` then
  opening the game's detail through `dependencies.navigation.open(event:)` (the fourth round, 2026-11-11) and
  `onCreatedTournament` adding to `tournaments` then opening the tournament's detail through
  `dependencies.navigation.open(tournament:)` (the merge review, 2026-11-12), a full-screen cover on compact and a `lilyFormSheet()` with
  `presentationDragIndicator(.hidden)` otherwise — the wizard's dirty lock is not transient, so the grabber would lie
  (2026-11-15) — (the cover claim through the shared
  `WizardPresentable.presentsAsCover(on:)` since 2026-11-14), the two
  presenters split over one `presentedSheet` so a width-class change re-hosts the flow, and
  `clearWizardAfterDismiss` booking the close only on a real dismissal
  [`lily/Features/Groups/Views/GroupDetailView+Create.swift`:`GroupDetailView.presentWizard`]; `dismiss()` from the
  sheets' Done/Cancel and when the group is gone
  [`lily/Features/Groups/Views/GroupDetailView.swift`:`GroupDetailView`].
- Bindings written: `viewModel.query` and `typeFilter` on Discover; `draft.*` fields through `GroupDraftForm`;
  `viewModel.query` on the invite sheet; `reason` and `comment` on the report sheet
  [`lily/Features/Groups/Views/GroupDraftForm.swift`:`GroupDraftForm`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the view models these screens drive are covered under
  `lilyTests/Groups`; Discover's start from the carousel in
  `DiscoverGroupsSnapshotTests.aPushedScreenStartsFromWhatTheCarouselShows`). The rendered screens are exercised by
  `./scripts/ci.sh ui` (`lilyUITests/LilyGroupsTests`; the loader behind a game's "Hosted in" card by
  `LilyGroupsTests.testTheHostedInCardOpensTheGroupsDetail`, 2026-12-10; a group chat's row on Chats and its info
  screen by `LilyGroupChatTests`) and checked by screenshot on a simulator per `AGENTS.md`; the
  cross-fades and the arrival fades have no test of their own.
- **2026-12-13.** No walk opens the folded picker on the group form; its rule is pinned in Core
  (`TypeSelectionTests.aFoldedListOfAChoiceLeftOpenIsTheHeadAlone`,
  `EventTypeChipSubsetTests`). Discover's panel: `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport`
  (`lilyUITests/LilyDiscoverTests+TypePanel.swift`).
- **2026-12-14.** `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport` asserts that the panel
  (`filter-panel`) ends above the tab bar; `lilyTests/UI/DropdownPanelRoomTests.swift` pins the rule.
- **2026-12-22, photos.** The roster rows, the People card's stack and a conversation's row in the Chats list draw
  a person's photo over their initials. View code with no unit test: what the rows are handed is pinned by
  `lilyTests/Media/PhotoWireTests`, and the circles are seen as rendered in the group and chat walks of the mock
  world. No test asserts a photo on these screens.
- 2026-12-25: the walks `LilyGroupsTests.testAnOwnerSeesAndWithdrawsAPendingInvite` and
  `LilyRosterTests.testLeavingAPrivateGroupSaysWhatGoesWithItAndClosesItsDetail`.
