# Tournaments: Implementations, the room of a started tournament

Source: `lily/Features/Tournaments/Implementations/` (the room's requests of `RemoteTournamentRepository.swift`,
`MockTournamentRepository+Room.swift`, `MockTournamentRepository+RoomRemovals.swift`). One part of the
directory's contract; everything else is in [`EGM.md`](EGM.md).

Once registration is over, a tournament's chat is a thing of its own: a player leaves it and comes back, the
organiser takes a player out and lets them back, and none of it touches an entry or a match. The remote
repository sends the five requests and restates the codes a group uses as the room's own failures; the mock
keeps the backend's rules in memory, in the order the backend reads its refusals.

Nothing here retries or reads back (the view model's `WriteGate` and `LostAnswer` do), and nothing here puts a
person into a room they did not ask to enter: the organiser's undo only gives the way back.

Citations are `lily/<path>/<File>.swift:Symbol`, from the repository root.

## Interface

- `RemoteTournamentRepository.leaveRoom(id:userID:)` and `removeFromRoom(id:userID:)` send `DELETE
  /api/tournaments/{id}/room/members/{userID}`, `rejoinRoom(id:userID:)` sends `POST` on the same path, and
  `allowBackIntoRoom(id:userID:)` sends `DELETE /api/tournaments/{id}/room/removals/{userID}`: no body, the
  answer a `NoContent`, the fallback `.tournamentActionFailed`
  (`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.leaveRoom`,
  `lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.allowBackIntoRoom`).
- `RemoteTournamentRepository.roomRemovals(id:)` sends `GET /api/tournaments/{id}/room/removals` and answers the
  `items` of a `Page<RoomRemoval>`, the fallback `.tournamentsUnavailable`
  (`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.roomRemovals`).
- `MockTournamentRepository` answers the same five. Its room state is `roomMarkers: [String: [String:
  RoomMarker]]` (`RoomMarker`: `.left`, `.removed`, `.removedByOperator`) and `roomDepartures: [String:
  [String: Date]]`, by tournament and person
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:RoomMarker`,
  `lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:roomDepartures`).
- The mock's questions and seam: `isInRoom(_:in:)`, `isInRoom(_:)`, `roomSize(of:)`, `holdsRoomRow(_:in:)`,
  `markRoom(_:for:in:)` (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:markRoom`)
  and `isOrganizerOrPlayer`
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository.swift:MockTournamentRepository.isOrganizerOrPlayer`).

## Invariants

### The remote repository

- On the room's routes alone a group's code is restated: `.bannedFromGroup` is
  `.tournamentRoom(.removedFromChat)`, `.notAMember` is `.tournamentRoom(.notInChat)` (`leaveRoom`,
  `rejoinRoom`) or `.tournamentRoom(.personNotInChat)` (`removeFromRoom`, `allowBackIntoRoom`),
  `.insufficientRole` is `.tournamentRoom(.followsEntry)`, `.ownerCannotLeave` is
  `.tournamentRoom(.organizerStays)`. Every other failure keeps its meaning, and the same codes on the
  tournament's other routes keep the reading they have there
  (`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:writeRoom`,
  `lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:restatedForRoom`).
- On the undo `FORBIDDEN` is the removal itself (an operator's, or registration is open, where nobody is taken
  out): it is `.tournamentRoom(.removalNotOrganizers)`, never `.followsEntry`, which would send the organiser to
  an entry that is not theirs
  (`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.allowBackIntoRoom`).
- The list of removals is whole, never paged, and read row by row: a row the app cannot read is left out and
  logged, the list is not failed for it
  (`lily/Features/Tournaments/Implementations/RemoteTournamentRepository.swift:RemoteTournamentRepository.roomRemovals`).

### The mock's departure

- `leaveRoom` and `removeFromRoom` are one routine, refusing in the backend's order: a guest `.sessionExpired`;
  `.tournamentNotFound` for whom the tournament is not there; `.notOrganizer` for anybody but the player named
  and the organiser; `.tournamentRoom(.organizerStays)` when the organiser is named;
  `.tournamentRoom(.followsEntry)` while the status is `registration`; `.tournamentRoom(.notInChat)` or
  `(.personNotInChat)` for whoever holds no row (no entry names them, or they were added by hand)
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:takeOut`).
- With no marker the person departs: the marker is `.left` for the player's own leave and `.removed` for the
  organiser's, the moment is kept in `roomDepartures`, the caller's membership of the room goes or the player
  leaves its roster, the room counts one fewer, and the epoch the room and the root share moves once;
  `updatedAt`, the entries, the matches and the standings are untouched
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:depart`).
- A marker `.left` named by the organiser becomes `.removed` and nothing else moves, the departure's moment
  included; any other marker changes nothing
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:takeOut`).

### The mock's return

- `rejoinRoom` refuses in order: `.sessionExpired`; `.tournamentNotFound`; `.tournamentRoom(.followsEntry)` for
  another id in the path or while registration is open; a caller in the room is answered as done;
  `.tournamentRoom(.notInChat)` without a row; `.tournamentRoom(.removedFromChat)` unless the marker is `.left`,
  so for the organiser's removal that stands and for an operator's for good. Then the marker and the moment go,
  the caller is a member again and the room counts one more, the epoch as it was. The return's `429` is not
  mirrored (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:rejoinRoom`).

### The mock's removals and the undo

- `roomRemovals` refuses as the organiser's other reads do (a guest, a tournament that is not there, anybody but
  the organiser) and answers the `.removed` markers: each under the name the roster carries for that player,
  with the moment of the departure, the latest first. A marker `.removedByOperator` or `.left` is not listed
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+RoomRemovals.swift:roomRemovals`).
- `allowBackIntoRoom` refuses in the backend's order: the same three, then
  `.tournamentRoom(.removalNotOrganizers)` while the status is `registration`,
  `.tournamentRoom(.personNotInChat)` for whoever holds no row, and `.tournamentRoom(.removalNotOrganizers)` for
  a marker `.removedByOperator`. A marker `.removed` becomes `.left` and nothing else moves: nobody is put
  back, the room's count and epoch stand, and the player's own `rejoinRoom` is what brings them back. For
  somebody in the room, or out by a marker `.left`, nothing changes and nothing is refused
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+RoomRemovals.swift:allowBackIntoRoom`).
- `markRoom(_:for:in:)` is how the one-actor mock comes to hold somebody else's write (a rival's own leave, the
  organiser's removal of the caller, an operator's removal). Somebody in the room departs under the marker;
  for somebody already out the marker alone changes
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:markRoom`).

### Who a mock tournament is listed for

- `tournaments(in: .mine)`, `isThere` and the invite rights read `isOrganizerOrPlayer`: Mine keeps the
  tournament of a player who is out of its room. The cap on open tournaments (`openInRoomsCount`,
  `requireRoomSlot`) and `MockUserRepository`'s tournaments in common read `isInRoom`
  (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:isInRoom`).
- The room's size is `roomSize(of:)`, the entries' players less the markers, at every `syncRoom`, an edit after
  the start included (`lily/Features/Tournaments/Implementations/MockTournamentRepository+Room.swift:roomSize`).

## Side Effects

- Requests: the five routes above through the shared `APIClient`; nothing else.
- Logs, the mock only, at info under `.tournaments`, ids only: "Mock tournament <id>: <user> left its room; the
  entry and the matches stand", "... was taken out of its room ...", "... the organiser closed the way back",
  "... was out of its room already; nothing changes", "... the caller came back into its room", "... their
  return changes nothing", "... <user> may come back into its room; nobody was put back", "... <user> is not
  out of its room by a removal; nothing changes".
- The mock mirrors a departure and a return into `MockGroupRepository`'s room (its roster, its count, its
  epoch); the undo mirrors nothing, since it moves nobody.

## Verification

Written, not run on a simulator at the time of writing; `./scripts/ci.sh unit` runs them.

- `lilyTests/Tournaments/RemoteTournamentRoomTests.swift`: the routes and bodies of the five requests, each
  restated code on each route, the undo's `FORBIDDEN`, the answers the list and the undo share with every
  route; `RoomRemovalTests.theListDecodesRowByRow` (in `lilyTests/Tournaments/TournamentRoomUndoTests.swift`):
  the list read row by row.
- `lilyTests/Tournaments/MockTournamentRoomTests.swift` and `MockTournamentRoomRefusalsTests.swift`: the
  departure, the seal, the return and their refusals in order.
- `lilyTests/Tournaments/MockTournamentRoomRemovalsTests.swift`: the list under the roster's name with its
  moment, the undo that puts nobody back and leaves an own departure, the undo of no removal, an operator's
  removal neither listed nor taken back, the refusals in order, the player who comes back by themselves.
