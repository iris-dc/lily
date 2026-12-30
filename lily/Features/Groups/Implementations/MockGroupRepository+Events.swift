import Foundation

#if DEBUG
/// The rooms of the event mock: an event's room is a group of kind `event` under the event's id, owned by its host,
/// which players enter and leave through the event's participation, never through the group routes. The fixtures ship
/// one per fixture event (`MockEventFixtures.rooms`); a created event registers its own here, and every participation
/// write mirrors the event's count and epoch into the room, as the backend's transaction does.
extension MockGroupRepository {
    /// The room of an event the group fixtures do not ship: the caller owns the one they just created; in an event
    /// appended to the fixtures they are a member at most (`role` nil when they never joined). The room is dated no
    /// later than its event's start, as on the backend: a history fixture's room stamped "now" outranked every real
    /// room on Chats, which orders by last activity.
    func registerEventRoom(for event: SportEvent, role: MemberRole? = .owner) {
        guard find(event.id) == nil else { return }
        let membership = role.map { GroupMembership(role: $0, joinedAt: now()) }
        groups.append(MockEventFixtures.room(for: event, membership: membership, createdAt: min(event.startsAt, now())))
        rosters[event.id] = []
        gameStarts[event.id] = event.startsAt
        logger.info(.groups, "Mock room registered for event \(event.id)")
    }

    /// The room follows the event: its name and size after an edit, its count and epoch after every join and leave;
    /// the caller's membership and the chat's bookkeeping stay as they were. A room the caller was taken out of
    /// while the roster kept them counts one fewer than the game.
    func syncEventRoom(for event: SportEvent) {
        guard let index = groups.firstIndex(where: { $0.id == event.id }) else { return }
        if gameStarts[event.id] != nil { gameStarts[event.id] = event.startsAt }
        let stored = groups[index]
        let room = MockEventFixtures.room(for: event,
                                          membership: stored.membership,
                                          lastMessageId: stored.lastMessageId,
                                          lastMessageAt: stored.lastMessageAt,
                                          createdAt: stored.createdAt)
        let rowsGone = roomsLeftOnRoster.contains(event.id) ? 1 : 0
        groups[index] = room.updatingMembership(stored.membership, memberCount: room.memberCount - rowsGone)
    }

    /// The caller joined the event: a member of its room, with the count and epoch the event now carries.
    func admitToEventRoom(for event: SportEvent) {
        if let room = find(event.id), !room.isMember {
            store(room.updatingMembership(membershipOnJoin(of: room), memberCount: room.memberCount))
            logger.info(.groups, "Joined room \(event.id) (event join)")
        }
        syncEventRoom(for: event)
    }

    /// The caller left the event: their membership goes, and the room takes the event's bumped epoch, so the realtime
    /// channel rotates like the backend's. The roster no longer names them, so the room counts what the game does.
    func leaveEventRoom(for event: SportEvent) {
        if let room = find(event.id), room.isMember {
            store(room.updatingMembership(nil, memberCount: room.memberCount))
            logger.info(.groups, "Left room \(event.id) (event leave)")
        }
        roomsLeftOnRoster.remove(event.id)
        syncEventRoom(for: event)
    }

    /// Whether the caller holds a row in the event's room: a departure moves the room only when it takes one.
    func holdsRow(inEventRoom id: String) -> Bool {
        find(id)?.isMember == true
    }

    /// The caller is out of the private group a begun game belongs to, as the backend's departure pass settles
    /// its room: the game keeps its roster, which is history, and their row in the room goes, a host's included,
    /// so the room counts one member fewer than the game has players and takes the epoch the event moved to.
    func leaveBegunEventRoom(for event: SportEvent) {
        guard let room = find(event.id), room.isMember else { return }
        store(room.updatingMembership(nil, memberCount: room.memberCount))
        roomsLeftOnRoster.insert(event.id)
        syncEventRoom(for: event)
        logger.info(.groups, "Left room \(event.id) (its begun game's group was left)")
    }

    /// Like the backend's Mine: the room of a game long over is not listed any more. It still answers by id, so
    /// the chat opens from the game; a room whose game's start is not known here (the fixtures' feed, which is
    /// ahead) is listed.
    func isListedInMine(_ room: SportGroup) -> Bool {
        guard room.isEventRoom, let start = gameStarts[room.id] else { return true }
        return now().timeIntervalSince(start) <= AppConfig.Groups.mineGameRoomsWindow
    }

    /// The game was cancelled: its room goes with it, for everyone.
    func closeEventRoom(id: String) {
        guard let room = find(id) else { return }
        store(room.markingDeleted(at: now()))
        logger.info(.groups, "Mock room \(id) closed (event cancelled)")
    }
}
#endif
