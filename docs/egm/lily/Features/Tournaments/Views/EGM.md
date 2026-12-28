# Tournaments: Views

Source: `lily/Features/Tournaments/Views/`

The tournament screens: the detail with its header, facts, People card, Your team card, segments and pinned action
bar; the full entries list; the bracket, the standings table and the match list with the match sheet and its
schedule page; the cards, tiles and carousel that list tournaments; the map panel's tournament page; and the edit
form whose field groups the creation wizard recomposes.

The views decide nothing about what the caller may do: `TournamentDetailViewModel` and the models of
`lily/Features/Tournaments/Models` (`TournamentPermissions`, `TournamentParticipation`, `MatchActions`, the drafts)
decide, and the views draw. No view calls a repository. No `ProgressView` stands anywhere, and a sheet never presents
another sheet.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

### The detail

- `TournamentDetailView`: one tournament, fetched by id over an optional preview; hosts the sheets (`Sheet`: `edit`,
  `teamName`, `invite`, `report`, `match(id:)`, `addPlayer(entryID:)`) and the confirmations
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView`].
- `TournamentEmptyState`: what a tournament's screen says while it has no tournament to draw
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentEmptyState`].
- `TournamentFacts`, `TournamentOutcomeLine`: the Details card and the winner or cancelled line
  [`lily/Features/Tournaments/Views/TournamentFacts.swift:TournamentFacts`].
- `TournamentTeamCard`, `TournamentTeamPlaceholder`: the caller's own team, and the room kept for it under a preview
  [`lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard`].
- `TeamMemberRow`: one member of a team, on the team card and in the Teams list
  [`lily/Features/Tournaments/Views/TeamMemberRow.swift:TeamMemberRow`].
- `TournamentMenu`: the detail's "more" menu
  [`lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu`].
- `TournamentChatRemovalsView`, `ChatRemovalRow`: the page of the players the organiser took out of the chat,
  pushed from the menu, and one row of it
  [`lily/Features/Tournaments/Views/TournamentChatRemovalsView.swift:TournamentChatRemovalsView`].
- `TournamentResultsSegment`: the Bracket or Standings segment and the Matches segment
  [`lily/Features/Tournaments/Views/TournamentResultsSegment.swift:TournamentResultsSegment`].
- `TournamentPeopleView`, `TournamentPeopleDestination`: the full entries list and the value that pushes it
  [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView`].
- `TournamentEntriesSegment`, `EntryRow`: every entry in seed order
  [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentEntriesSegment`].
- `TournamentSegmentSlot`, `TournamentPreviewRoom`: the one footprint of the segment's slot, and what a preview keeps
  there [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentSegmentSlot`].

### Matches

- `BracketView`: one column per round, scrolling sideways edge to edge; `contentInset` lines it up with the text
  above [`lily/Features/Tournaments/Views/BracketView.swift:BracketView`].
- `MatchList`: every match by round, with status, time and place
  [`lily/Features/Tournaments/Views/MatchList.swift:MatchList`].
- `MatchCell`, `MatchButton`, `RoundTitle`: one match, the button that opens its sheet, a round's caption
  [`lily/Features/Tournaments/Views/MatchCell.swift:MatchCell`].
- `StandingsTable`: a round robin's table as the backend ranks it
  [`lily/Features/Tournaments/Views/StandingsTable.swift:StandingsTable`].
- `MatchSheet`: one match and what the caller may do with it
  [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet`].
- `MatchScheduleView`: the organiser's time and place for a match, pushed in the match sheet's stack
  [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView`].

### Sheets and forms

- `TeamNameSheet`: "Create team" [`lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet`].
- `AddPlayerSheet`: "Add player", a hand-added teammate
  [`lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet`].
- `EditTournamentSheet`, `TournamentDraftSheet`: the organiser's edit in the shared `DraftSheet`
  [`lily/Features/Tournaments/Views/TournamentDraftSheet.swift:EditTournamentSheet`].
- `TournamentDraftForm`: every editable field, generic over `TournamentDraftEditing`
  [`lily/Features/Tournaments/Views/TournamentDraftForm.swift:TournamentDraftForm`].
- `TournamentScheduleFields`, `TournamentEntriesFields`: the When and Entries field groups, which the wizard's pages
  recompose [`lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields`;
  `lily/Features/Tournaments/Views/TournamentEntriesFields.swift:TournamentEntriesFields`].

### Lists and the map

- `TournamentCard`, `TournamentStatusChip`, `TournamentCardList`: a tournament in a list, and the list of links to
  details [`lily/Features/Tournaments/Views/TournamentCard.swift:TournamentCardList`].
- `TournamentTile`, `TournamentCarousel`: Explore's row of tournament tiles with "See all"
  [`lily/Features/Tournaments/Views/TournamentCarousel.swift:TournamentCarousel`].
- `DiscoverTournamentsView`: every public tournament open for entries, pushed from "See all"
  [`lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView`].
- `GroupTournamentsSegment`: the Tournaments segment of a group's detail
  [`lily/Features/Tournaments/Views/GroupTournamentsSegment.swift:GroupTournamentsSegment`].
- `TournamentMapPanelPage`: one tournament in the Explore map's panel
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage`].

## Invariants

### The detail's frame

- The previewed and the loaded detail are one branch and one phase, so the scroll view keeps its identity and offset
  when the fetch answers [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The detail hides the tab bar on compact and pins its bar with `pinnedBottomBar`, never a bottom safe-area inset
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The detail reads through one task keyed on `TournamentReadOccasion` (the tournament-changes version and whether
  the scene is active) and reads nothing while the app is not in front
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`;
  `lily/Features/Tournaments/Models/TournamentReadOccasion.swift:TournamentReadOccasion`].
- A turn to another segment and the opening of a match sheet ask `loadIfNeeded()` too; the view model reads only
  when its copy is owed one [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.readIfOwed()`].
- The detail keeps the tournament's room subscribed while it is shown (`watchesRoom`)
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`;
  `lily/Core/UI/Layout/RoomWatch.swift:watchesRoom`].
- A linked match (`linkedMatchToShow`) raises its sheet on the Matches segment once per screen, and never takes a
  sheet the user opened from under them [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The detail dismisses itself when the tournament is gone while on screen, or when the chat that opened it is
  left (`closesWithItsChat`) [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- A team-name sheet that closes with the caller entered is followed by the invite sheet; a cancelled one opens
  nothing [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The chat is pushed on the detail's stack (`chatDestination(item:)` on `openedRoom`), so Back returns to the detail
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The entries list of this detail rides its own view model; another tournament's push builds a fresh one from the
  value [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- Every sheet receives `dependencies.errorCenter` and mounts the popup itself; the edit sheet hands its answer to
  `viewModel.accept` [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.sheet(_:)`].
- Confirmations are one centered alert over `TournamentConfirmation`; a start that brings matches turns to the
  results segment, and the chat's three questions go to the view model's `confirmRoom(_:)`
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.run(_:)`].
- The page of chat removals is pushed on the detail's stack (`navigationDestination(isPresented:)`) over the
  detail's own view model, so what is let back there is let back in the roster's menus too
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- The toolbar menu mounts only while `permissions.showsMenu`
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].

### The detail's content

- Everything sits in the readable column except a bracket, which keeps the whole width and starts at
  `bracketInset` [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.segment(_:)`].
- A preview draws the header, the facts and the People card, and keeps the room for the segment (`loadingSlot`),
  where a failed fetch offers Try again [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.loadingSlot`].
- The segment picker and the segment mount only while `permissions.showsEntries`
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.content(_:isPreview:)`].
- The team placeholder stands only for a previewed team tournament the caller entered whose load has not failed
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.showsTeamPlaceholder(for:isPreview:)`].
- The People card names the organiser through `Tombstone.displayName` and opens the full list only for a caller who
  sees entries and once the detail answered
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.entriesDestination(_:isPreview:)`].
- The header's chip comes from `TournamentCallerStanding`
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.callerStatus(in:)`;
  `lily/Features/Tournaments/Models/TournamentCallerStanding.swift:TournamentCallerStanding`].
- The bar's primary slot is decided by `DetailBarPrimary`: the caller's action (or "Rejoin chat"), else the chat,
  else the invite; nothing mounts when it is `.none`
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.barPrimary`;
  `lily/Core/UI/Components/DetailBarPrimary.swift:DetailBarPrimary`].
- The chat and the invite stand as quiet circles only while they are not the primary; the chat keeps one identifier
  in either slot [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.barButtons`].
- The primary control follows `TournamentParticipation`: Join, "Join with a team" (opens the team-name sheet), Leave
  (asks first), the Full notice; the other states draw "Rejoin chat" when `canRejoinRoom`
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.primaryControl`].
- The bar morphs on a change of participation or permissions (`detailMorph` on `BarKey`)
  [`lily/Features/Tournaments/Views/TournamentDetailView+Content.swift:TournamentDetailView.actionBar`].
- `TournamentFacts` shows the registration deadline only while the status is `registration`
  [`lily/Features/Tournaments/Views/TournamentFacts.swift:TournamentFacts.body`].
- `TournamentOutcomeLine` draws the winner only for a completed tournament with a winner's name, the cancelled
  notice for a cancelled one, nothing otherwise
  [`lily/Features/Tournaments/Views/TournamentFacts.swift:TournamentOutcomeLine.body`].

### The menu, the team and the entries

- Menu items follow `permissions`: Start (disabled with its reason while `!canStart`), Edit, "Removed from chat"
  (while `canRemoveFromRoom`: the organiser, once registration is over, also after the tournament ended), Report,
  Leave chat, Cancel last [`lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu.body`].
- What an entrant does (chat, invite, enter, leave) lives in the bar, never in the menu; a player's Leave chat of a
  started tournament is the one exception [`lily/Features/Tournaments/Views/TournamentMenu.swift:TournamentMenu`].
- The page of chat removals reads the list when it appears and on a pull. It draws one row per removal (the
  person's mark and name, "Removed <date>", a "Let back" button), "Nobody is removed" for an empty list, a
  failed state with Try again while there is no list and the last read failed, and room kept (`LoadingSpace`)
  until then; the answer fades in. Let back asks first in the centered alert, which says that the player
  rejoins by themselves and is not told
  [`lily/Features/Tournaments/Views/TournamentChatRemovalsView.swift:TournamentChatRemovalsView.body`].
- The page's list and each row take `.contain` before their identifier, so a row's button keeps its own
  [`lily/Features/Tournaments/Views/TournamentChatRemovalsView.swift:ChatRemovalRow.body`].
- The team card's removal menu stands on every member but the caller while `mayRemovePlayers(from:)`, and asks
  first [`lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard.removalMenu(for:)`].
- Invite and Add player stand only while the caller manages the team and it has a seat left; Invite also needs
  `mayInvitePlayers(to:)` [`lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard.actions`].
- A hand-added member's row opens no profile; a member with an account is the shared `PersonRow`, the captain
  wearing the chip [`lily/Features/Tournaments/Views/TeamMemberRow.swift:TeamMemberRow.body`].
- The team card and a team's entry row take `.contain` before their identifier, so the member rows keep theirs
  [`lily/Features/Tournaments/Views/TournamentTeamCard.swift:TournamentTeamCard.body`].
- An entry row carries the organiser's "Remove entry" context menu only while `canRemoveEntries`; a row the caller
  can do nothing to has no menu [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentEntriesSegment.row(for:)`].
- A player's row carries one chat item at most, and it asks first: "Let back into chat" while the organiser's
  removal of that player stands (`removalToLetBack(_:)`), else "Remove from chat" while `mayRemoveFromRoom(_:)`
  [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:EntryRow.removableFromChat(_:row:)`].
- "Join team" stands on a team only while `canJoin(_:)`
  [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:EntryRow.team`].
- `TournamentSegmentSlot` fixes one floor from hidden copies of its taller occupants, so the content below keeps its
  place when the fetch answers [`lily/Features/Tournaments/Views/TournamentEntriesSegment.swift:TournamentSegmentSlot.body`].
- `TournamentPeopleView` keeps its view model in `@State`, so a re-run of the destination closure never replaces
  the loaded entries [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView.viewModel`].
- The entries list reads on the same occasions as the detail, through its own task
  [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView.body`].
- The entries list runs only its own confirmations (`removeEntry`, `removeFromRoom`, `letBackIntoRoom`)
  [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView.run(_:)`].
- The organiser's row leads the list and stands while the entries land under it
  [`lily/Features/Tournaments/Views/TournamentPeopleView.swift:TournamentPeopleView.list(_:)`].

### Matches

- A match cell is a plain fill, never glass
  [`lily/Features/Tournaments/Views/MatchCell.swift:MatchCell.body`].
- The winner reads semibold, the loser faded, a draw fades neither; an empty side reads "Bye" for a bye and what
  `TournamentDetail.entryName` answers otherwise [`lily/Features/Tournaments/Views/MatchCell.swift:MatchCell.name(of:)`].
- The dispute flag stands on the first side only; the caller's own match carries a faint accent border
  [`lily/Features/Tournaments/Views/MatchCell.swift:MatchCell.body`].
- The list variant's caption leaves out a bye's status, and an open dispute wins over the status
  [`lily/Features/Tournaments/Views/MatchCell.swift:MatchCell.details`].
- A match button is identified `match-<id>` through `AccessibilityIdentifiers.match(_:)`
  [`lily/Features/Tournaments/Views/MatchCell.swift:MatchButton.body`].
- The bracket and the match list take their columns from `BracketLayout.columns(of:)` and their titles from
  `BracketLayout.roundTitle` [`lily/Features/Tournaments/Views/BracketView.swift:BracketView.body`;
  `lily/Features/Tournaments/Models/BracketLayout.swift:BracketLayout`].
- The bracket undoes the detail's margin and puts the inset back as a content margin, so its columns scroll under
  the screen edge; its container takes `.contain` before its identifier
  [`lily/Features/Tournaments/Views/BracketView.swift:BracketView.body`].
- The standings keep `detail.standings` order, show the drawn column only while draws are permitted, and combine
  each row into one accessibility element [`lily/Features/Tournaments/Views/StandingsTable.swift:StandingsTable.row(_:)`].
- `TournamentResultsSegment` shows an empty state while there are no matches, else the list, the bracket (a format
  that draws one) or the table [`lily/Features/Tournaments/Views/TournamentResultsSegment.swift:TournamentResultsSegment.body`].

### The match sheet

- The sheet reads its match from the detail by id on every pass, so a write's answer changes it under the sheet
  [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.match`].
- Buttons follow `MatchActions`: Correct, else Record, else Report for the score; Confirm; Dispute; the walkover
  menu; the schedule link [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.actionButtons(_:actions:)`;
  `lily/Features/Tournaments/Models/MatchActions.swift:MatchActions`].
- Report and Record are enabled only when `MatchScoreDraft.canSubmit(permitsDraws:)`; Correct also needs a score
  that does not restate the one that stands [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.correctButton(_:)`].
- The walkover menu offers `MatchCorrection.walkoverSides(of:)` and, while correcting, writes through `correct`
  [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.walkoverMenu(_:correcting:)`].
- A write that goes through closes the sheet; the sheet has no Done button and is locked while the view model is
  busy [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.actionButton(_:identifier:_:)`].
- The notice says, in this order: an open dispute, a correction, the caller's own report waiting, or who reported
  which score [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.notice(for:actions:)`].
- A score field is labelled by whose score it takes
  [`lily/Features/Tournaments/Views/MatchSheet.swift:MatchSheet.scoreField(_:text:identifier:)`].
- `MatchScheduleView` is pushed in the match sheet's stack, never a second sheet; Save and Clear close the sheet
  once the write went through [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView.send(_:)`].
- Save is enabled only while `MatchScheduleDraft.isValid(now:)`; Clear stands only while the match has a schedule
  and sends an empty `MatchSchedule` [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView.body`].
- The schedule's draft opens from `MatchSchedule.proposal(for:in:now:)` and the stored time
  [`lily/Features/Tournaments/Views/MatchScheduleView.swift:MatchScheduleView.init(viewModel:match:onDone:)`].

### Sheets and forms

- `TeamNameSheet` and `AddPlayerSheet` judge the name by `TeamNameIssue` and are `lilyFormSheet`s locked while the
  view model is busy [`lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet.body`].
- `TeamNameSheet` closes when the write says so, or once the caller's entry shows up through a live change
  [`lily/Features/Tournaments/Views/TeamNameSheet.swift:TeamNameSheet.body`].
- `AddPlayerSheet` keeps one `clientMemberID` while the trimmed name stands and takes a fresh one when it changes,
  so a repeat after a lost answer names the same player
  [`lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet.clientMemberID`].
- `AddPlayerSheet` reads its entry from the detail by id and dismisses itself when the entry is gone
  [`lily/Features/Tournaments/Views/AddPlayerSheet.swift:AddPlayerSheet.entry`].
- The form's section order is fixed: the tournament, where, when, entries, the hosting group (only while
  `showsGroupRow`), details; Where follows the first section so the place field is reachable without a scroll
  [`lily/Features/Tournaments/Views/TournamentDraftForm.swift:TournamentDraftForm.body`].
- Each section's footer shows the first issue of its group through `viewModel.issue(for:)`
  [`lily/Features/Tournaments/Views/TournamentDraftForm+Schedule.swift:whenSection`].
- Each date picker's range is widened to the time the draft holds (`holding(_:)`), so the row shows that time and
  the hint says what is wrong with it [`lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields.body`;
  `lily/Core/System/ClosedRange+Holding.swift:holding`].
- Switching the deadline to "earlier" proposes `proposedDeadline()`; "at start" clears it
  [`lily/Features/Tournaments/Views/TournamentScheduleFields.swift:TournamentScheduleFields.deadline`].
- The schedule controls, the entries cap and the draws picker are disabled while `isLocked`; the team size stepper
  stands only while `allowsStructureChanges`
  [`lily/Features/Tournaments/Views/TournamentEntriesFields.swift:TournamentEntriesFields.body`].
- The draws picker is left out for a single-elimination draft and shows the draft's `resolvedAllowsDraws`
  [`lily/Features/Tournaments/Views/TournamentEntriesFields.swift:TournamentEntriesFields.allowsDraws`].

### Lists and the map

- `TournamentCardList` links each card to `tournament.destination` and identifies it with `tournamentRow(_:)`;
  inside a readable column it keeps one column [`lily/Features/Tournaments/Views/TournamentCard.swift:TournamentCardList.body`].
- `DiscoverTournamentsView` opens on what Explore's list holds (`start(from:)` on `lists.exploreTournaments`) and
  re-reads on the tournament-changes version through `loadIfStaleNearTheUser()`
  [`lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView.init(dependencies:)`].
- Its first load draws `LoadingSpace`; an empty answer draws the failed, the filtered or the plain empty state,
  each refreshable [`lily/Features/Tournaments/Views/DiscoverTournamentsView.swift:DiscoverTournamentsView.emptyState`].
- `GroupTournamentsSegment` owns no scroll view, refresh or load: the group's detail does
  [`lily/Features/Tournaments/Views/GroupTournamentsSegment.swift:GroupTournamentsSegment.body`].
- The map panel's page draws the view model's tournament over the list's copy, and takes the list's copy again when
  it changes [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.shown`].
- The panel's primary follows `panelAction`: one Join for a guest and an entrant-to-be (a guest is shown sign-in), a
  link to the tournament's page for a team, the Full notice, or a line of words
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.primary`].
- The panel never offers a leave: its confirmation lives on the detail
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.primary`].
- A tournament with neither a description nor a registration deadline has nothing to pull up
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.hasDetails`].
- A join morphs the panel in place (`detailMorph` on `MapPanelMorphKey`, keyed on the action as drawn), so a guest
  who signs in swaps nothing [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.body`].
- The panel asks its host for the invite sheet (`.inviteToTournament`) and presents nothing itself
  [`lily/Features/Tournaments/Views/TournamentMapPanelPage.swift:TournamentMapPanelPage.actions`].

## Side Effects

- Network and stores only through the view models: `TournamentDetailViewModel` (`load`, `loadIfNeeded`, `join`,
  `leave`, `start`, `cancel`, `createTeam`, `addPlayer`, `removeEntry`, `removePlayer`, `report`, `confirm`,
  `dispute`, `walkover`, `correct`, `schedule`, `openChat`, `rejoinRoom`, `readRoomRemovals` and, through
  `confirmRoom`, `leaveRoom`, `removeFromRoom` and `letBackIntoRoom`) and
  `TournamentListViewModel` (`load`, `loadIfStaleNearTheUser`)
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.run(_:)`].
- The view model built for another tournament's entries list records `tournamentChanges.recordChange()` when its
  tournament changes [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- Realtime: the detail keeps its room watched through `dependencies.roomWatching` while shown
  [`lily/Features/Tournaments/Views/TournamentDetailView.swift:TournamentDetailView.body`].
- Navigation: pushes of `TournamentDestination`, `TournamentPeopleDestination`, `DiscoverTournamentsDestination` and
  the chat item; the map panel presents through `MapPanelChrome.host`
  [`lily/Features/Tournaments/Views/TournamentCarousel.swift:TournamentCarousel.body`].
- Errors: each sheet mounts the shared popup through `lilyFormSheet(errorCenter:lockedWhile:)` or its own
  `errorCenter`; the views log nothing.

## Verification

Unit tests (`lilyTests/Tournaments/`):

- Hosted views: `TournamentPeopleHostedTests.swift`, `TournamentDetailWatchHostedTests.swift`,
  `TournamentDetailReturnHostedTests.swift`, `TournamentScheduleFieldsTests.swift`.
- What the views draw from: `BracketLayoutTests.swift`, `MatchActionsTests.swift`, `MatchCorrectionTests.swift`,
  `MatchScoreDraftTests.swift`, `MatchScheduleDraftTests.swift`, `TeamNameIssueTests.swift`,
  `TournamentConfirmationTests.swift`, `TournamentPermissionsTests.swift`, `TournamentRoomPermissionsTests.swift`,
  `TournamentParticipationTests.swift`, `TournamentPanelActionTests.swift`, `TournamentSymbolsTests.swift`,
  `TournamentDetailPreviewTests.swift`, `TournamentDetailRoomTests.swift`,
  `TournamentDetailRoomReturnTests.swift`, `TournamentRoomRemovalTests.swift`,
  `TournamentRoomUndoTests.swift`, `TournamentDetailViewModelTests.swift`.

UI tests (`lilyUITests/`): `LilyTournamentTests.swift`, `LilyTournamentTests+ActionRow.swift`,
`LilyTournamentTests+Team.swift`, `LilyTournamentTests+Dispute.swift`, `LilyTournamentTests+Correction.swift`,
`LilyTournamentTests+Room.swift` (the leave, the return, the organiser's removal, and letting the removed player
back from the menu's page; helpers in `LilyTournamentTests+Helpers.swift`).

Every change here is checked as rendered on a simulator, by screenshot.
