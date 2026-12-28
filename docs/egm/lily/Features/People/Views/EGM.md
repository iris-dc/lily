# People Views

Source: `lily/Features/People/Views/`

## Overview

Five views: `PersonRow` (a roster or participant row that links to a person's profile unless it is the caller),
`SharedGroupRow` (a "Groups in common" row linking to the group's detail), `SharedEventRow` (a "Games together" row, a
row alone on a profile; Activity links it to the detail and marks it "Ended", 2026-11-26), `SharedTournamentRow` (a "Tournaments together" row linking to the tournament's detail) and `UserProfileView`
(the profile screen: avatar, name, the bio and the three shared sections, with Message pinned in a bottom
`DetailActionBar` when allowed, 2026-11-28). Loading and writes belong to
[ViewModels](../ViewModels/EGM.md); the views log nothing, report nothing and mutate no store (since 2026-12-19
`UserProfileView` logs one line, a tapped member's mark, and asks the navigation for the Premium offer; see that
date in each section; since 2026-12-22 its bar has a menu that reports the person's photo through the shared
report sheet).

## Interface

- `PersonRow<Badge: View>(userID: String, displayName: String, isSelf: Bool, identifier: String, deleted: Bool? =
  nil, badge: () -> Badge)` (since 2026-12-22 with `photo: RemotePhoto? = nil` after `deleted:`, their photo when
  they have one)
  `[lily/Features/People/Views/PersonRow.swift:PersonRow]`: pushes `UserProfileDestination(userId:displayName:)`
  (context `.standalone`); the identifier is caller-supplied; the name comes from `AppBranding.People.name(_:isSelf:)`
  over `Tombstone.displayName(_:deleted:)` (2026-11-07).
- `SharedGroupRow(group: GroupSummary)` `[lily/Features/People/Views/SharedGroupRow.swift:SharedGroupRow]`:
  `GroupRowContent(name:visibility:caption:hasUnread: false)` in a `NavigationLink(value: group.ref)`; identifier
  `AccessibilityIdentifiers.groupRow(group.id)` (`group-row-<id>`).
- `SharedEventRow(event: EventSummary, historyAt: Date? = nil)`
  `[lily/Features/People/Views/SharedHistoryRows.swift:SharedEventRow]`:
  `GroupRowContent(name: title, visibility: nil, caption: event.historyCaption(at:) for a history row read at
  `historyAt` and `event.caption` for any other,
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
- **2026-12-19, the founding member's mark** (iskra Premium; the mark's views are
  [Premium Views](../../Premium/Views/EGM.md); since 2026-12-20 it is the subscriber's mark, its chip reading
  "Premium": nothing says "Founding member" any more, and nothing in this view's code changed but its comments).
  `UserProfileView` gained `@State showsMemberMark` and `wantsOffer`, reads `\.memberMarkOpensOffer` and
  `\.motion`, and presents `.sheet(isPresented: $showsMemberMark, onDismiss: memberMarkDismissed) {
  MemberMarkSheet(name: viewModel.displayName) { … } }`. Private: `isMember` (in a build with Premium: on the
  caller's own profile what the store knows, `dependencies.premium.store.isPremium`, on anyone else's a loaded
  profile whose `premium` is true), `memberChip`, `openMemberMark()`, `memberMarkDismissed()`. The header's
  `AvatarCircle` wears `.premiumRing(isMember)`, and for a member the chip (`PremiumChip`, `premium-member-chip`)
  stands under the name, in a `VStack` with the `ScreenTitle`
  `[lily/Features/People/Views/UserProfileView.swift:header]`,
  `[lily/Features/People/Views/UserProfileView.swift:memberChip]`.
- **2026-12-22, reporting the photo.** `UserProfileView` gained `@State reporting: ReportTarget?`, `.toolbar {
  menuItem }` and `.sheet(item: $reporting, onDismiss:content:)` (the `onDismiss` since the review of the same
  day), which presents the shared `ReportSheet`
  ([Groups Views](../../Groups/Views/EGM.md)) over `dependencies.makeReportViewModel(for: target, title:
  AppBranding.Photos.report)` with `dependencies.errorCenter`. The private `menuItem` is a
  `ToolbarItem(placement: .topBarTrailing)` holding a `Menu` (label `AppBranding.Photos.more` with
  `DesignTokens.Symbols.more`, identifier `AccessibilityIdentifiers.profileMore`, `profile-more`) whose one item
  is "Report photo" (`AppBranding.Photos.report` with `DesignTokens.Symbols.report`, identifier
  `profileReportPhoto`, `profile-report-photo`)
  `[lily/Features/People/Views/UserProfileView.swift:menuItem]`.

## Invariants

- `PersonRow` for the caller (`isSelf`) or a deleted account (`deleted == true`: the `Tombstone.symbol` avatar and
  the localized name, 2026-11-07) renders plain content with no link; otherwise the content sits in a
  `NavigationLink` with `.buttonStyle(.plain)`, `.lilyHoverable()` and the identifier on the link itself (a
  `.contextMenu` around the row would swallow one applied outside) `[lily/Features/People/Views/PersonRow.swift:body]`;
  the content is `.accessibilityElement(children: .combine)` with a one-line name and `badge().fixedSize()`
  `[lily/Features/People/Views/PersonRow.swift:content]`.
- A person's photo (2026-12-22): `PersonRow` hands `photo` to its `AvatarCircle`, so a roster's or a game's row
  wears the photo over the initials; a deleted account's row draws the tombstone glyph and takes no photo, whatever
  it was handed. `UserProfileView`'s header circle takes `viewModel.avatar`: the initials stand on the first frame
  and the photo joins them once the profile has answered, under the member's ring where there is one. The caller's
  own profile opened as a person's page shows their own photo the same way. A tap on a person's photo opens
  nothing: there is no viewer for it; its report, since the same day's follow-up, is in the profile's bar (the
  entry of that date below), and a row offers none
  `[lily/Features/People/Views/PersonRow.swift:content]`, `[lily/Features/People/Views/UserProfileView.swift:header]`.
- `SharedGroupRow` always passes `hasUnread: false` and links to `group.ref` (`isDeleted: false`)
  `[lily/Features/People/Views/SharedGroupRow.swift:body]`, `[lily/Features/People/Models/GroupSummary.swift:ref]`.
- The Message bar renders only `if viewModel.canMessage` (the bottom inset adds nothing otherwise); while
  a conversation is being opened the button keeps its look — no spinner (2026-11-28) and no disable; the view
  model's own flag is gone (2026-12-11), `ConversationStarter` dropping a second start while one is out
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
- **2026-12-19, the ring and the chip come with the answer.** For anyone but the caller `isMember` is false
  until the profile loaded, so the opener's header draws without them and they fade in under the header's own
  `.animation(..., value: isMember)`, which is `nil` unless `motion.allowsMovement` (they move the header, and
  that is not the user's own drag); the header is otherwise still outside the content's fade. On the caller's own
  profile (`viewModel.isSelf`) it is the store's word, `dependencies.premium.store.isPremium`, whatever the
  profile says and whether it loaded: a purchase turns the mark at once, and it goes when the store's state does.
  In a build without Premium (`AppConfig.FeatureFlags.premium`) it is always false
  `[lily/Features/People/Views/UserProfileView.swift:isMember]`.
- **2026-12-19, who the chip is a door for.** The chip is a plain `PremiumChip` for a caller who is a member
  (`dependencies.premium.store.isPremium`), on the caller's own profile (`viewModel.isSelf`) and for a guest
  (no signed-in user: no account to subscribe). For a signed-in caller who is no member it is a plain-style
  button that takes taps `DesignTokens.Layout.premiumChipTapRoom` (9 pt) above and below the chip without taking
  that room in the header (the padding inside the label, the same amount negative outside)
  `[lily/Features/People/Views/UserProfileView.swift:memberChip]`. Since the merge review of 2026-12-20 the
  rule is a type of its own: the chip is the button only where `MemberMarkDoor.isOpen(isSelf: viewModel.isSelf,
  isSignedIn: sessionController.state.user != nil, viewer: premium.store.state)` says so, and a plain
  `PremiumChip` for anyone else. What changed is the caller the backend has not answered for yet
  (`premium.store.state == nil`): the chip was a button for them, and is only a mark now, so nobody is offered
  what they may already have
  `[lily/Features/Premium/Models/MemberMarkDoor.swift:MemberMarkDoor.isOpen(isSelf:isSignedIn:viewer:)]`
  (`MemberMarkDoorTests`, `lilyTests/Premium/MemberMarkDoorTests.swift`).
- **2026-12-19, the sheet first, then the offer.** A tap shows `MemberMarkSheet`; its button sets `wantsOffer`
  and lowers the sheet, and the sheet's `onDismiss` starts `Task { await navigation.offerPremium(.memberMark) }`
  only then, so the shell's cover is raised once the sheet has gone and a swipe leads nowhere. Where the page
  already stands in a sheet (`\.memberMarkOpensOffer`, which the profile sheet sets for its stack) no second
  sheet is presented: the tap starts the same `Task`, and the navigation lowers the profile sheet and raises the
  cover once it has gone, as for Profile's own card (a cover raised under a sheet on its way down is refused).
  Both paths go through the navigation's one way up
  `[lily/Features/People/Views/UserProfileView.swift:openMemberMark]`,
  `[lily/Features/People/Views/UserProfileView.swift:memberMarkDismissed]`,
  `[lily/Core/Navigation/AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)]`.
- **2026-12-22, the bar's menu reports the photo.** The menu is in the bar only while
  `viewModel.canReportPhoto` ([ViewModels](../ViewModels/EGM.md)): a profile that shows initials has no menu,
  nor has the caller's own profile, nor a guest's view of anyone; it comes with the profile's answer, which
  brings the photo. Its one item sets `reporting = viewModel.photoReportTarget`, which names the person, and the
  report sheet is titled "Report photo". It is presented as a sheet, like every other report in the app, also
  where the profile was pushed inside the caller's profile sheet: a sheet over a sheet there, as the group's and
  the tournament's report sheets already are on that stack. Since the review of the same day the profile is
  read again once the sheet goes, however it went: a photo the report found gone leaves the circle and takes the
  menu with it, so it does not stay on offer
  `[lily/Features/People/Views/UserProfileView.swift:menuItem]`,
  `[lily/Features/People/Views/UserProfileView.swift:body]`.

- **2026-12-26.** `UserProfileView`'s bar menu is shown where `viewModel.canReport`: Report person (`profile-report`),
  Report photo where `canReportPhoto` (`profile-report-photo`), a destructive Block where `canBlock`
  (`profile-block`), which the centered alert confirms; the report sheet is titled for what is reported
  [`lily/Features/People/Views/UserProfileView.swift:UserProfileView`].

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
- No `ErrorCenter` (handed on to the report sheet since 2026-12-22, below), `.errorPopup`, logging (one line since
  2026-12-19, below), `.refreshable` or store mutation;
  the `#Preview` builds `AppDependencies.makeMock()` and `makeUserProfileViewModel(for:)`.
- **2026-12-19.** `UserProfileView` logs: one info line under `.premium` when a member's chip is tapped, with
  the profile's user id. It reads `dependencies.premium.store.isPremium` and the session's user, presents
  `MemberMarkSheet`, and spawns one `Task` for `AppNavigation.offerPremium(.memberMark)`, from the small
  sheet's dismissal (the cover raised) or, inside the profile sheet, from the tap (the profile sheet lowered,
  the cover raised after it). Still no `ErrorCenter`, no request and no store mutation of its own
  `[lily/Features/People/Views/UserProfileView.swift:openMemberMark]`.
- **2026-12-22.** `UserProfileView` presents `ReportSheet` and hands it `dependencies.errorCenter`, on which the
  sheet mounts its own popup; the request (`POST /api/reports`), its log lines and its failures are the sheet's
  view model's ([Groups ViewModels](../../Groups/ViewModels/EGM.md)). The view itself still reports nothing and
  logs nothing for it. Since the review of the same day the sheet's dismissal spawns one
  `Task { await viewModel.load() }`, whether or not a report was sent
  `[lily/Features/People/Views/UserProfileView.swift:body]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/People`); `./scripts/ci.sh ui` (`LilyPeopleTests.testEventDetailListsParticipantsAndOpensAProfile`
  reads the bio, a game together and opens a tournament together).
- **2026-12-19.** `./scripts/ci.sh ui`: `LilyPremiumTests.testAnotherMembersMarkOpensItsSheetAndThenTheOffer`
  (`lilyUITests/LilyPremiumTests.swift`): Marta's profile, reached from a game's people, shows the chip as a
  button once it answered; its tap shows "Marta is a founding member"; the sheet's button raises the offer, and
  Close returns to her profile (since 2026-12-20 the walk finds the chip by its label "Premium", reads "Marta has
  iskra Premium" on the sheet, and steps from what Premium adds to the plans before it closes the offer). No unit
  test covers the chip, the ring or the sheet: they are view code; the route the chip takes inside the profile
  sheet is pinned at the navigation
  (`AppNavigationPremiumTests.anAskFromInsideTheProfileSheetWaitsForTheSheetToGo`,
  `lilyTests/Navigation/AppNavigationPremiumTests.swift`). Walked by no test: the plain chip of a member, of the
  caller's own profile and of a guest, a swipe that closes the sheet, and the chip on a profile pushed inside the
  profile sheet.
- **2026-12-22, photos.** View code with no unit test: the rows and the header are seen as rendered in the walks
  of the mock world, where two people in three wear a drawn portrait; what they are handed is pinned by
  `lilyTests/Media/PhotoWireTests`. No test asserts a photo on a person's row; on a profile, only the walk
  below, by the menu a photo brings.
- **2026-12-22, reporting the photo.** `./scripts/ci.sh ui`:
  `LilyProfileTests.testAnotherPersonsPhotoIsReportedFromTheirProfile`
  (`lilyUITests/LilyProfileTests+Photo.swift`): Marta's profile, reached from a game's people, has `profile-more`
  in its bar; its `profile-report-photo` opens the sheet titled "Report photo"; a picked reason enables Send,
  the sheet thanks the caller, and Done returns to the profile. Who is offered the menu is pinned by
  `lilyTests/Media/PhotoReportTests.aProfilePhotoIsReportedBySomeoneSignedInWhoIsNotThePerson`. Walked by no
  test: a profile without a photo having no menu, the caller's own profile, a guest, the report raised from a
  profile pushed inside the profile sheet, and the reload once the sheet goes taking a gone photo's menu away
  (the walk only finds the menu still there after Done).

- **2026-12-26**: `lilyUITests/LilyPeopleTests+Moderation.swift` (`testAPersonIsReportedAndBlockedFromTheirProfile`),
  `lilyUITests/LilyProfileTests+Photo.swift` (`testAnotherPersonsPhotoIsReportedFromTheirProfile`, unchanged).

### Corrections of 2026-12-26 (part 11, track t2)

- Invariants: `UserProfileView` draws `SectionNote(text: AppBranding.People.gone)` ("This account is no longer
  available.") for `.gone`, in the place of the retry state [`lily/Features/People/Views/UserProfileView.swift:UserProfileView`].
- Interface, Side Effects: none changed.
- Verification: not walkable in the mock world; read from the code.
