# Tournaments: ViewModels, the room of a started tournament

Source: `lily/Features/Tournaments/ViewModels/` (`TournamentDetailViewModel+Room.swift`,
`TournamentDetailViewModel+RoomRemovals.swift`, and the room's stored properties in
`TournamentDetailViewModel.swift`). One part of the directory's contract; everything else is in
[`EGM.md`](EGM.md).

What the detail's view model does about the chat of a tournament past registration: where the caller stands to
it, a player's leave and return, the organiser's removal of a player, the organiser's list of the players they
took out, and letting one of them back. The models it reads and writes (`TournamentRoomState`,
`TournamentRoomStanding`, `RoomRemoval`, the three permissions) are in [`../Models/EGM.md`](../Models/EGM.md);
the requests are in [`../Implementations/EGM-Room.md`](../Implementations/EGM-Room.md).

The view model never puts anybody into a chat but the caller, by the caller's own tap; it never tells a removed
player anything; and a read of the room or of the removals that fails never raises a popup on the detail.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `TournamentDetailViewModel.init` takes `rooms: any RoomEnding` after `roomOpener`; the model stores `rooms`
  and `room: TournamentRoomState`
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:TournamentDetailViewModel.room`).
- The caller's own place (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:roomStanding`):
  `roomStanding: TournamentRoomStanding`, `closesWithItsChat: Bool`, `readRoom(askedByReader: Bool) async`,
  `noteRoomAnswer(holdsCaller:) -> Bool`, `leaveRoom() async`, `rejoinRoom() async`. `permissions` passes
  `room: roomStanding`.
- The organiser's removal
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:mayRemoveFromRoom`):
  `mayRemoveFromRoom(_ member: EntryMember) -> Bool`, `removeFromRoom(_ member: EntryMember) async`.
- The organiser's list and the undo
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:roomRemovals`):
  `roomRemovals: [RoomRemoval]?`, `roomRemovalsUnavailable: Bool`, `readRoomRemovals() async`,
  `removalToLetBack(_ member: EntryMember) -> RoomRemoval?`, `letBackIntoRoom(_ removal: RoomRemoval) async`.
- `confirmRoom(_ confirmation: TournamentConfirmation) async` runs the chat's three questions (`.leaveRoom`,
  `.removeFromRoom`, `.letBackIntoRoom`) for every screen that asks one and does nothing for the others
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:confirmRoom`).
- `entryReadBack` is internal: the removal reads the detail back through it.

## Invariants

### Where the caller stands

- `roomStanding` is `.member` wherever the room is not the caller's own to leave
  (`Tournament.hasRoomOfItsOwn`) and wherever Mine holds the room as the caller's and `RoomEnding` does not say
  that this device ended it; else what the room last answered (`room.read`); else `.left` once Mine answered in
  this run, `.member` before
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:roomStanding`).
- `load` calls `readRoom(askedByReader:)` with its own `askedByReader` and then `readRoomRemovals()` after
  every answer it showed. `askedByReader` is `true` for the pull and for Try again (the three call sites in
  `Views`), `false` for `loadIfNeeded` and for the read after an entry write
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel.swift:load`).
- `readRoom` asks `RoomChatOpener.isMember(ofRoom:)` only where the room is the caller's own and Mine does not
  hold it, drops an answer for a caller who changed, and on a failure changes and reports nothing. A room that
  does not hold the caller while Mine lists it is ended on this device. A read with `askedByReader` puts a
  refused return (`.removed`) back to `.left` when the room still does not hold the caller: the organiser's
  undo puts nobody into the room and tells nobody, so the room answers the same before and after it, and the
  return is offered once more; a removal that stands refuses it again. A read without it keeps `.removed`
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:readRoom`).
- `openChat` does not open a room that answers without a membership where the room is the caller's own
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:noteRoomAnswer`).

### A player's leave and return

- `leaveRoom` needs `canLeaveRoom` and sends the caller's own id. Landed, it sets `.left`, ends the room on
  this device once (`RoomEnding.endRoomLocally`) and, on a `.fromChat` detail, sets `closesWithItsChat`; the
  detail is not read again
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:leaveRoom`).
- `rejoinRoom` needs `canRejoinRoom`. Landed, it sets `.member` and fetches the room once for Mine
  (`RoomChatOpener.room`). Refused as `.tournamentRoom(.removedFromChat)` it sets `.removed`, which sends no
  second return and which stands over the write's own read-back, the chat opener's answer and every read the
  screen owes itself; only a read the reader asked for unlearns it (`readRoom`)
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:rejoinRoom`).
- A leave or a return that failed with `.network` or `.tournamentActionFailed` reads the detail and the room
  back and reports nothing when the room shows the intent; a refusal in `isWorthAFreshDetail` shows the fresh
  detail (a 404 marks the tournament gone) before its popup
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:roomReadBack`).

### The organiser's removal

- `mayRemoveFromRoom` is `canRemoveFromRoom`, a member with an account that is not deleted, not the caller, and
  nobody whose removal by the organiser stands (`room.removal(of:)`). Somebody who left by themselves is still
  offered: the removal then closes their way back
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:mayRemoveFromRoom`).
- `removeFromRoom` sends the member's id. Landed, the removal stands on the screen at once
  (`room.noteRemoved`, with the device's time) and the backend's list is read after it. Nothing of the detail
  changes, so a lost answer is reported and a repeat is sent
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+Room.swift:removeFromRoom`).

### The organiser's list and the undo

- `readRoomRemovals` asks only for a caller with `canRemoveFromRoom` (the organiser, past registration, chat
  on) and drops an answer for a caller who changed. The backend's list replaces what the screen held. A failed
  read sets `room.removalsUnavailable`, keeps what the screen holds and reports nothing
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:readRoomRemovals`).
- `roomRemovals` is `nil` until the backend listed them or a removal was made on the screen;
  `roomRemovalsUnavailable` is true only while there is no list to show and the last read failed
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:roomRemovalsUnavailable`).
- `removalToLetBack` answers the standing removal of that member for a caller with `canRemoveFromRoom`, else
  `nil`; a row offers the undo or the removal, never both
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:removalToLetBack`).
- `letBackIntoRoom` needs `canRemoveFromRoom` and a removal the screen still holds, and sends the removed
  person's id. Landed, the removal leaves the screen's list; nobody is put into the chat and nothing is sent to
  the player. A lost answer is read off the detail and the list: gone from the list means landed, and nothing
  is reported. A refusal in `isWorthAFreshDetail` shows the fresh detail and list before its popup; when the
  list cannot be read back the detail alone is shown
  (`lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:letBackIntoRoom`,
  `lily/Features/Tournaments/ViewModels/TournamentDetailViewModel+RoomRemovals.swift:removalsReadBack`).
- Every write goes through the detail's one gate (`perform`), so one runs at a time and a `TRY_AGAIN` is
  repeated once.

## Side Effects

- Requests: one `GET /api/groups/{id}` per read of the detail for a player whose room Mine does not hold, and
  one more after a return; one `GET /api/tournaments/{id}/room/removals` per read of the detail for the
  organiser of a tournament past registration, one when the list's page opens or is pulled, and one after each
  removal; the four writes, one per tap.
- State outside the model: a landed leave, and a room that answers without the caller while Mine lists it, end
  the room on this device (`RoomEnding.endRoomLocally`: Mine, the room's cache, its dot, its subscription); a
  landed return places the room in Mine.
- Logs under `.tournaments`, ids only. Info: "Tournament <id>: the caller left its chat; the entry stands",
  "Tournament <id>: the caller is back in its chat", "Tournament <id>: <user> taken out of its chat; their entry
  stands", "Tournament <id>: <user> may come back into its chat", "Tournament <id>: its chat does not hold the
  caller; nothing opened". Debug: "Tournament <id>: its chat holds|does not hold the caller", "Tournament <id>:
  <n> removals from its chat stand". Warning: "Could not ask the chat of tournament <id> who it holds: <error>",
  "Could not place the chat of tournament <id> in Mine: <error>", "Could not list the removals from the chat of
  tournament <id>: <error>". The gate's "<Leave chat|Rejoin chat|Remove from chat|Let back into chat> for
  tournament <id> failed: <error>" is at warning for a refusal and at error otherwise.

## Verification

Written, not run on a simulator at the time of writing; `./scripts/ci.sh unit` runs them.

- `lilyTests/Tournaments/TournamentDetailRoomTests.swift`: the standing, the room's read, the leave and its
  read-back, the chat opener.
- `lilyTests/Tournaments/TournamentDetailRoomReturnTests.swift`: the return and its read-back, a refused return
  that is offered no more, offered again after a read the reader asked for and kept closed over a read the
  screen owes itself, the arrival limit.
- `lilyTests/Tournaments/TournamentRoomRemovalTests.swift`: who is offered the removal, the write, the list
  read after it, the row that then offers the undo.
- `lilyTests/Tournaments/TournamentRoomUndoTests.swift`: the list read with the detail and for whom, the undo's
  request and what the row offers after it, a removal listed at once when the list cannot be read, a refused
  undo's fresh detail and list, a lost answer read off the list, an undo that did not land, a failed list
  asked again without a popup, the three questions answered in one place.
- `lilyTests/Support/TournamentHarness.swift` builds the detail with a `SpyRoomEnding` as `rooms`;
  `lilyTests/Support/FakeTournamentRepository+Room.swift` records the room's writes and answers the list.
