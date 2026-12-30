import Foundation

#if DEBUG
/// Who is in a mock game and who is kept out of it: the roster, the host taking somebody out, and what a departure
/// from a private group does to that group's games. The rules are the backend's.
extension MockEventRepository {
    /// The host (the fixture's name, or the caller for a game created here), then `participantCount - 1` deterministic
    /// roster names, then the caller as "You" when they joined; ids resolve against the group mock's rosters.
    func participants(eventId: String) async throws -> [EventParticipant] {
        let event = try find(eventId)
        let hostID = event.hostUserId ?? MockGroupFixtures.memberID(for: event.hostName)
        let hostJoinedAt = event.startsAt.addingTimeInterval(-MockEventFixtures.hostJoinLead)
        let host = EventParticipant(userId: hostID,
                                    displayName: event.hostName,
                                    joinedAt: hostJoinedAt,
                                    isHost: true,
                                    avatar: avatar(of: hostID))
        let caller = identity.currentUserID.flatMap { $0 == hostID || !event.participates ? nil : $0 }
        let othersCount = max(event.participantCount - 1 - (caller == nil ? 0 : 1), 0)
        // The names are drawn in one order for a game, so the people the host took out still take their turn in
        // it and are left out after.
        let kept = removed[eventId] ?? []
        let drawn = MockEventFixtures.participantNames(for: event, count: othersCount + kept.count)
            .filter { !kept.contains(MockGroupFixtures.memberID(for: $0)) }
            .prefix(othersCount)
        let others = drawn.enumerated().map { index, name in
            EventParticipant(userId: MockGroupFixtures.memberID(for: name),
                             displayName: name,
                             joinedAt: hostJoinedAt.addingTimeInterval(Double(index + 1) * MockEventFixtures.joinSpacing),
                             isHost: false,
                             avatar: avatar(of: MockGroupFixtures.memberID(for: name)))
        }
        let you = caller.map {
            [EventParticipant(userId: $0,
                              displayName: AppBranding.Events.Create.mockHostName,
                              joinedAt: hostJoinedAt.addingTimeInterval(Double(others.count + 1) * MockEventFixtures.joinSpacing),
                              isHost: false,
                              avatar: avatar(of: $0))]
        }
        logger.debug(.events, "Mock participants served for event \(eventId)")
        return [host] + others + (you ?? [])
    }

    /// The caller's own photo off the mock world's bucket, anyone else's drawn portrait.
    private func avatar(of userID: String) -> RemotePhoto? {
        photos.avatar(of: userID, caller: identity.currentUserID)
    }

    /// Like the backend, in its order: a signed-in caller, a game that is there for them, the host alone, never
    /// the host themselves; somebody this host already took out answers the game as it is, anybody else who is not
    /// in is `NOT_A_PARTICIPANT`; then the start, after which nobody is taken out (`EVENT_STARTED`, as the app's
    /// repository restates it for a removal). The person leaves the count and the roster, is kept out of a later
    /// join, and the room's epoch moves as on every departure.
    func removeParticipant(eventId: String, userId: String) async throws -> SportEvent {
        guard let caller = identity.currentUserID else { throw AppError.sessionExpired }
        let event = try find(eventId)
        guard event.isHosted(by: caller) else { throw AppError.notHost }
        guard userId != caller else { throw AppError.hostCannotLeave }
        guard try await participants(eventId: eventId).contains(where: { $0.userId == userId }) else {
            guard isRemoved(userId, from: eventId) else { throw AppError.eventRemoval(.alreadyOut) }
            logger.info(.events, "Mock participant \(userId) was removed from event \(eventId) already")
            return event
        }
        guard event.startsAt > now else { throw AppError.eventRemoval(.gameBegan) }
        removed[eventId, default: []].insert(userId)
        let updated = store(event.updatingParticipation(count: event.participantCount - 1,
                                                        isJoined: event.participates,
                                                        channelEpoch: event.channelEpoch + 1))
        rooms?.syncEventRoom(for: updated)
        logger.info(.events, "Mock participant \(userId) removed from event \(eventId) by the host")
        return updated
    }

    func isRemoved(_ userID: String?, from eventId: String) -> Bool {
        userID.map { removed[eventId]?.contains($0) == true } ?? false
    }

    /// The people the host took out of the game and has not let back, in the order of their ids.
    func removedUserIDs(from eventId: String) -> [String] {
        (removed[eventId] ?? []).sorted()
    }

    /// The mock world has one actor, so nobody ever takes the caller out of a game: a test (or a preview) says a
    /// host did, and the game then reads to the caller as the backend's would, out of it and kept out.
    func noteRemovedByHost(_ userID: String, from eventId: String) {
        removed[eventId, default: []].insert(userID)
        guard userID == identity.currentUserID, let event = events.first(where: { $0.id == eventId }),
              event.participates, !event.isHosted(by: userID) else { return }
        let left = store(event.updatingParticipation(count: event.participantCount - 1,
                                                     isJoined: false,
                                                     channelEpoch: event.channelEpoch + 1))
        rooms?.leaveEventRoom(for: left)
    }

    /// The game of `-mock-hosted-game` or `-mock-begun-game`, added once for the caller of the moment, with its
    /// room, which they own. It takes its place by its start, as the lists read the games.
    func addHostedGameIfOwed() {
        guard let owed = owedHostedGame, let caller = identity.currentUserID else { return }
        owedHostedGame = nil
        let game = MockEventFixtures.hostedGame(owed, now: launch, hostUserId: caller)
        events.insert(game, at: events.firstIndex { $0.startsAt > game.startsAt } ?? events.endIndex)
        rooms?.registerEventRoom(for: game)
        logger.info(.events, "Mock event \(game.id) added: the caller hosts it")
    }

    /// The games the caller is in, hosting included, in the order the backend's candidate lists read them: the
    /// upcoming ones soonest first, then the past ones latest first; a private group's game only while it is
    /// still there for the caller.
    func gamesOfCaller() -> [SportEvent] {
        addHostedGameIfOwed()
        let caller = identity.currentUserID
        let mine = (events + MockEventFixtures.pastGames(now: launch))
            .filter { ($0.participates || $0.isHosted(by: caller)) && isThere($0) }
        let moment = now
        return mine.filter { $0.startsAt >= moment }.sorted { $0.startsAt < $1.startsAt }
            + mine.filter { $0.startsAt < moment }.sorted { $0.startsAt > $1.startsAt }
    }

    /// Like the backend: a private group's game is there for the group's members alone. The mock keeps no guests
    /// (people outside the group who came by an invite), and a game whose group it does not hold has nobody to ask.
    func isThere(_ event: SportEvent) -> Bool {
        guard let group = event.group, group.isPrivate, let rooms, let stored = rooms.find(group.id) else { return true }
        return stored.isMember
    }

    /// The caller left a private group, as the backend's departure pass settles it: an upcoming game they host
    /// there is cancelled with its room, one they joined loses them, and a game that started, however long ago
    /// and whoever hosts it, keeps its roster and loses their row in its room. Nothing is touched for somebody
    /// who is in the group again, and what an earlier pass took stays taken.
    func withdrawFromGames(ofGroup groupID: String) {
        guard rooms?.find(groupID)?.isMember != true else {
            logger.info(.events, "Mock games of group \(groupID) left as they are: the caller is in it again")
            return
        }
        let caller = identity.currentUserID
        for event in events where event.group?.id == groupID {
            if event.startsAt <= now {
                leaveBegunRoom(of: event, groupID: groupID)
            } else if event.isHosted(by: caller) {
                events.removeAll { $0.id == event.id }
                rooms?.closeEventRoom(id: event.id)
                logger.info(.events, "Mock event \(event.id) cancelled: its host left group \(groupID)")
            } else if event.participates {
                let left = store(event.updatingParticipation(count: event.participantCount - 1,
                                                             isJoined: false,
                                                             channelEpoch: event.channelEpoch + 1))
                rooms?.leaveEventRoom(for: left)
                logger.info(.events, "Mock event \(event.id) left: the caller left group \(groupID)")
            }
        }
    }

    /// A begun game's roster is history and stays, its host too; the row that put the caller in its room goes,
    /// and the event mirrors the epoch the room moves to. Nothing where they hold no row.
    private func leaveBegunRoom(of event: SportEvent, groupID: String) {
        guard let rooms, rooms.holdsRow(inEventRoom: event.id) else { return }
        let moved = store(event.updatingParticipation(count: event.participantCount,
                                                      isJoined: event.participates,
                                                      channelEpoch: event.channelEpoch + 1))
        rooms.leaveBegunEventRoom(for: moved)
        logger.info(.events, "Mock event \(event.id) keeps its roster: the caller left group \(groupID) and its room")
    }
}
#endif
