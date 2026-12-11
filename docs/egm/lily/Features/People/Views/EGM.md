# People Views

Source: `lily/Features/People/Views/`

## Overview

Five views: `PersonRow` (a roster or participant row that links to a person's profile unless it is the caller),
`SharedGroupRow` (a "Groups in common" row linking to the group's detail), `SharedEventRow` (a "Games together" row, a
row alone on a profile; Activity links it to the detail and marks it "Ended", 2026-11-26), `SharedTournamentRow` (a "Tournaments together" row linking to the tournament's detail) and `UserProfileView`
(the profile screen: avatar, name, the bio and the three shared sections, with Message pinned in a bottom
`DetailActionBar` when allowed, 2026-11-28). Loading and writes belong to
[ViewModels](../ViewModels/EGM.md); the views log nothing, report nothing and mutate no store.

## Interface

- `PersonRow<Badge: View>(userID: String, displayName: String, isSelf: Bool, identifier: String, deleted: Bool? =
  nil, badge: () -> Badge)`
  `[lily/Features/People/Views/PersonRow.swift:PersonRow]`: pushes `UserProfileDestination(userId:displayName:)`
  (context `.standalone`); the identifier is caller-supplied; the name comes from `AppBranding.People.name(_:isSelf:)`
  over `Tombstone.displayName(_:deleted:)` (2026-11-07).
- `SharedGroupRow(group: GroupSummary)` `[lily/Features/People/Views/SharedGroupRow.swift:SharedGroupRow]`:
  `GroupRowContent(name:visibility:caption:hasUnread: false)` in a `NavigationLink(value: group.ref)`; identifier
  `AccessibilityIdentifiers.groupRow(group.id)` (`group-row-<id>`).
- `SharedEventRow(event: EventSummary, marksEnded: Bool = false)`
  `[lily/Features/People/Views/SharedHistoryRows.swift:SharedEventRow]`:
  `GroupRowContent(name: title, visibility: nil, caption: marksEnded ? event.endedCaption : event.caption,
  hasUnread: false, avatarSymbol: event.type.symbolName, markTint: .sport)` (the game's sport as a filled mark since
  2026-11-06), one accessibility element (`children: .combine`) with identifier
  `AccessibilityIdentifiers.sharedEventRow(event.id)` (`shared-event-row-<id>`); no link of its own — Activity wraps
  it in a `NavigationLink` to `EventDestination` (2026-11-26).
- `SharedTournamentRow(tournament: TournamentSummary)` `[lily/Features/People/Views/SharedHistoryRows.swift:SharedTournamentRow]`:
  the same content with `DesignTokens.Symbols.tournament` in the mark, in a `NavigationLink(value: tournament.destination)`;
  identifier `AccessibilityIdentifiers.tournamentRow(tournament.id)` (`tournament-row-<id>`).
- `UserProfileView(viewModel: UserProfileViewModel, dependencies: AppDependencies)`
  `[lily/Features/People/Views/UserProfileView.swift:UserProfileView]`:
  `ContentScreen` with a `ScrollView` in a `readableColumn()`, inline title `viewModel.displayName` worn with
  `.hidesTabBarOnCompact()` (2026-11-24, the detail-subpage rule: on a compact width the floating tab bar fades
  away with the push and back in with the pop, the stack root's `animatesTabBar` owning the animation, by the
  bar's opacity since 2026-12-04; nothing changes on a regular width); the
  shared `chatDestination(item: $viewModel.openedConversation, dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`, extracted 2026-11-15) building `ChatView` on this stack, so Back
  from the chat Message opened returns to the profile (before 2026-11-05 it was pushed on the Chats tab and Back landed on the Chats
  list); the helper registers the chat's hide under its own token (`\.tabBarHideToken`), released when the item
  binding clears (2026-11-19) — an item push never moves the bound path, so no prune would free the hide (the
  group detail's lesson); private `header`,
  `messageButton` (an `AsyncButton` since 2026-11-29 — no spinner, no dimming in flight, the view model guarding
  the second tap; a `BusyButton` with `showsSpinner: false` the day before — with
  `lilyProminentButton()`, identifier `AccessibilityIdentifiers.profileMessage`,
  `profile-message`, standing in the primary slot of a `DetailActionBar` pinned with `pinnedBottomBar { … }`
  (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`, 2026-12-05; `safeAreaInset(edge: .bottom)`
  before: the tab bar holds its room in the bottom safe area until its hide lands, a moment into the push, and
  the bar stood that room higher and dropped; now, on a compact width of a tab's stack, the profile stands on the
  window's own bottom inset from the first frame, while on a regular width and on the stack of the caller's own
  profile sheet (`ProfileView`) the safe area is left as it is; the `lily/Core/UI/Layout` contract; filmed,
  `docs/notes/shell-and-navigation.md`, 2026-12-05) and mounted only while `canMessage`, its icons slot empty,
  the modifier applied either way; in the content column until 2026-11-28),
  `content` (the state switch, in a `VStack` of its own under the header that wears
  `.arrivalFade(on: viewModel.phase)`, 2026-12-10), `loaded(_:)` (the bio `Text`, identifier
  `AccessibilityIdentifiers.profileBio`, then the three sections), the three sections drawn with the shared `RowsSection`
  (`lily/Core/UI/Components/RowsSection.swift`, extracted 2026-11-25 for Profile's Activity screen: a `SectionTitle`
  over a `LazyVStack` of rows each followed by `AvatarRowDivider()`, or over the empty `SectionNote`; no container
  identifier), `loadFailed`.
- Copy: `AppBranding.People.message`, `sharedGroupsTitle`, `noSharedGroups`, `sharedEventsTitle`, `noSharedEvents`,
  `sharedTournamentsTitle`, `noSharedTournaments`, `loadFailedTitle`, `AppBranding.Groups.tryAgain`
  `[lily/Features/People/Views/UserProfileView.swift:UserProfileView]`.

## Invariants

- `PersonRow` for the caller (`isSelf`) or a deleted account (`deleted == true`: the `Tombstone.symbol` avatar and
  the localized name, 2026-11-07) renders plain content with no link; otherwise the content sits in a
  `NavigationLink` with `.buttonStyle(.plain)`, `.lilyHoverable()` and the identifier on the link itself (a
  `.contextMenu` around the row would swallow one applied outside) `[lily/Features/People/Views/PersonRow.swift:body]`;
  the content is `.accessibilityElement(children: .combine)` with a one-line name and `badge().fixedSize()`
  `[lily/Features/People/Views/PersonRow.swift:content]`.
- `SharedGroupRow` always passes `hasUnread: false` and links to `group.ref` (`isDeleted: false`)
  `[lily/Features/People/Views/SharedGroupRow.swift:body]`, `[lily/Features/People/Models/GroupSummary.swift:ref]`.
- The Message bar renders only `if viewModel.canMessage` (the bottom inset adds nothing otherwise); while
  `viewModel.isStartingConversation` the button keeps its look — no spinner (2026-11-28) and no disable; the view
  no longer reads the flag (2026-11-29), `UserProfileViewModel.message()` ignoring a second tap by it
  `[lily/Features/People/Views/UserProfileView.swift:body]`, `[lily/Features/People/Views/UserProfileView.swift:messageButton]`.
- State to content: `.loading` an invisible `LoadingSpace` under the header (no section titles yet; a
  `ProgressView` until 2026-12-10, when the app stopped spinning); `.failed` the failed state with
  Try again; `.loaded` the bio when there is one, then the three sections in the order groups, games, tournaments, each
  with its rows in the order received (no filtering or sorting), each row followed by `AvatarRowDivider()`, or the
  section's "none yet" note `[lily/Features/People/Views/UserProfileView.swift:content]`,
  `[lily/Features/People/Views/UserProfileView.swift:loaded]`, `[lily/Core/UI/Components/RowsSection.swift:RowsSection]`.
- What the opener knew draws on the first frame and stays out of the fade: the header (the mark and the name from
  `viewModel.displayName`, the destination's until the profile answers), the title and the Message bar. What the
  profile brings fades in under the header through `arrivalFade(on: viewModel.phase)`, keyed by the phase and
  never by the profile, so a reload over a loaded profile swaps nothing and the scroll view, which is outside
  the fade, keeps its offset (2026-12-10) `[lily/Features/People/Views/UserProfileView.swift:body]`,
  `[lily/Core/UI/Layout/ArrivalFade.swift:View.arrivalFade]`.
- The rows container carries no accessibility element or identifier of its own, so each row keeps
  its `group-row-<id>`, `shared-event-row-<id>` or `tournament-row-<id>` `[lily/Core/UI/Components/RowsSection.swift:RowsSection]`.
- No `LayoutMode` references in the four files.

## Side Effects

- `.task { await viewModel.load() }` `[lily/Features/People/Views/UserProfileView.swift:body]`; the Message
  `AsyncButton` awaits `viewModel.message()`, whose success pushes the chat through the shared
  `chatDestination(item:dependencies:)`
  `[lily/Features/People/Views/UserProfileView.swift:messageButton]`;
  Try again spawns `Task { await viewModel.load() }` `[lily/Features/People/Views/UserProfileView.swift:loadFailed]`.
- Navigation values: `UserProfileDestination` from `PersonRow`, `EventGroupRef` from `SharedGroupRow`,
  `TournamentDestination` from `SharedTournamentRow` (every stack root registers all three through `.groupDestinations`)
  `[lily/Features/People/Views/PersonRow.swift:body]`, `[lily/Features/People/Views/SharedGroupRow.swift:body]`,
  `[lily/Features/People/Views/SharedHistoryRows.swift:SharedTournamentRow]`.
- No `ErrorCenter`, `.errorPopup`, logging, `.refreshable` or store mutation; the `#Preview` builds
  `AppDependencies.makeMock()` and `makeUserProfileViewModel(for:)`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/People`); `./scripts/ci.sh ui` (`LilyPeopleTests.testEventDetailListsParticipantsAndOpensAProfile`
  reads the bio, a game together and opens a tournament together).
