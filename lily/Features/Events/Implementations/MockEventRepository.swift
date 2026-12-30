import Foundation

#if DEBUG
/// Fixture events with in-memory joins, for previews, UI tests and `-mock-events` runs without a backend. The rooms
/// live in the group mock (`rooms`), which every create and participation write mirrors into, as the backend's
/// transactions do. Who is in a game, the host taking somebody out and what a departure from a private group does
/// to its games are in `MockEventRepository+Roster.swift`; what times a create and an edit may carry is in
/// `MockEventRepository+Schedule.swift`.
final class MockEventRepository: EventRepository {
    /// Stored state is internal, not private, so the `+Roster` file can reach it.
    var events: [SportEvent]
    /// The people the host took out of a game, by event id: none of them joins again.
    var removed: [String: Set<String>] = [:]
    /// `-mock-hosted-game`, `-mock-begun-game`: the game the caller hosts is still to be added, on the first read
    /// made by somebody signed in, who is then its host.
    var owedHostedGame: MockHostedGame?
    var owesHostedGame: Bool { owedHostedGame != nil }
    /// The group mock the rooms live in; wired right after construction (`GroupRepositories.mock`), absent in tests
    /// that need no rooms. Wiring registers a room for any event the group fixtures do not ship (the appended
    /// deleted-host game, the history fixtures): every event has a room, as on the backend.
    var rooms: MockGroupRepository? {
        didSet {
            guard let rooms else { return }
            for event in events + MockEventFixtures.pastGames(now: launch) where rooms.find(event.id) == nil {
                rooms.registerEventRoom(for: event, role: event.participates ? .member : nil)
            }
            rooms.onPrivateDeparture.append { [weak self] groupID in self?.withdrawFromGames(ofGroup: groupID) }
        }
    }
    /// Who creates events; the backend takes the host from the token, the mock from here.
    let identity: any IdentityProvider
    /// The instant the fixtures are laid out around, fixed at launch.
    let launch: Date
    /// What divides upcoming from history and what a write's times are judged by: the launch's instant, like the
    /// fixtures' starts, unless a clock is handed in.
    private let clock: () -> Date
    var now: Date { clock() }
    let logger: any Logging
    /// `-mock-events-fail`: the next list load throws, the reads by id, joins and creates never do.
    private var failsNextLoad: Bool
    /// The draft behind each game made here, by client id: Laurel compares a repeated create with what it stored and
    /// refuses other details under the same id. It compares what reached it, so the drafts are compared as the
    /// bodies they send (`sendsTheSame`).
    private var drafts: [String: EventDraft] = [:]
    /// When each event's start was moved, by event id: the backend counts the moves of a day.
    var startMoves: [String: [Date]] = [:]
    /// The mock world's bucket, where the caller's own photo is read for their row among the participants.
    var photos = MockPhotoStore()
    /// The rows of one page of the caller's own games, the backend's fifty unless a test asks for fewer.
    let pageSize: Int

    init(now: Date = .now,
         clock: (() -> Date)? = nil,
         identity: any IdentityProvider,
         logger: any Logging,
         failsFirstLoad: Bool = false,
         deletedHost: Bool = false,
         sharedVenue: Bool = false,
         hostedGame: MockHostedGame? = nil,
         pageSize: Int = AppConfig.Events.ownGamesPageSize) {
        var events = MockEventFixtures.feed(now: now).enumerated().map { index, event in
            event.updatingParticipation(count: event.participantCount,
                                        isJoined: MockEventFixtures.isInitiallyJoined(index: index))
        }
        if deletedHost { events.append(MockEventFixtures.deletedHostEvent(now: now)) }
        if sharedVenue { events.append(contentsOf: MockEventFixtures.sharedVenueEvents(now: now)) }
        self.events = events
        launch = now
        self.clock = clock ?? { now }
        self.identity = identity
        self.logger = logger
        self.failsNextLoad = failsFirstLoad
        owedHostedGame = hostedGame
        self.pageSize = pageSize
    }

    /// The position is ignored: the fixtures keep their start order. Like the backend, Explore never lists a private
    /// group's game; its group's scope and Home do. Explore and Home hold the games that have not started; one that
    /// began is the history's. `.past` adds the dedicated history fixtures, which live outside the feed but resolve
    /// by id and keep a room, so a history row opens the detail as on the backend.
    func events(in scope: EventScope, near position: Coordinate?) async throws -> [SportEvent] {
        if failsNextLoad {
            failsNextLoad = false
            logger.warning(.events, "Mock events failing the first load on request")
            throw AppError.network
        }
        logger.debug(.events, "Mock events served for scope \(scope)")
        addHostedGameIfOwed()
        let moment = now
        switch scope {
        case .upcoming: return events.filter { $0.isListed && $0.startsAt >= moment }
        case .joined: return events.filter { $0.participates && $0.startsAt >= moment && isThere($0) }
        case .past:
            return (events + MockEventFixtures.pastGames(now: launch))
                .filter { $0.participates && $0.startsAt < moment && isThere($0) }
                .sorted { $0.startsAt > $1.startsAt }
        case .group(let id):
            // Like the backend: a private group's games are listed for its members alone.
            if let group = rooms?.find(id), !group.isPublic, !group.isMember { throw AppError.groupNotFound }
            return events.filter { $0.group?.id == id }
        }
    }

    /// Like the backend: the caller's own games `pageSize` at a time, the cursor naming the game the next page
    /// starts with (opaque to the caller); one that names no game of the list is refused, as the backend refuses
    /// a cursor that is not the caller's. A scope that is not paged is its whole list.
    func page(of scope: EventScope, after cursor: String?) async throws -> Page<SportEvent> {
        let all = try await events(in: scope, near: nil)
        guard scope.isPaged else { return Page(items: all) }
        var start = 0
        if let cursor {
            guard let index = all.firstIndex(where: { $0.id == cursor }) else { throw AppError.eventsUnavailable }
            start = index
        }
        let end = min(start + pageSize, all.count)
        return Page(items: Array(all[start..<end]), nextCursor: end < all.count ? all[end].id : nil)
    }

    func event(id: String) async throws -> SportEvent {
        logger.debug(.events, "Mock event \(id) served")
        return try find(id)
    }

    /// Like the backend: somebody the host took out is refused before anything else about the game is judged.
    func join(eventId: String) async throws -> SportEvent {
        let event = try find(eventId)
        guard !isRemoved(identity.currentUserID, from: eventId) else { throw AppError.eventRemoval(.removedByHost) }
        guard !event.participates else { throw AppError.alreadyJoined }
        guard !event.isFull else { throw AppError.eventFull }
        let joined = store(event.updatingParticipation(count: event.participantCount + 1, isJoined: true))
        rooms?.admitToEventRoom(for: joined)
        return joined
    }

    /// Like the backend: the host is refused before participation is judged (`HOST_CANNOT_LEAVE` first).
    func leave(eventId: String) async throws -> SportEvent {
        let event = try find(eventId)
        guard !event.isHosted(by: identity.currentUserID) else { throw AppError.hostCannotLeave }
        guard event.participates else { throw AppError.notAParticipant }
        // A leave that takes the caller's row out of the room bumps the epoch mirror, as the backend's room
        // transaction does, and the room follows it; one by somebody who holds no row there moves nothing.
        let rowGoes = rooms.map { $0.holdsRow(inEventRoom: eventId) } ?? true
        let left = store(event.updatingParticipation(count: event.participantCount - 1,
                                                     isJoined: false,
                                                     channelEpoch: event.channelEpoch + (rowGoes ? 1 : 0)))
        rooms?.leaveEventRoom(for: left)
        return left
    }

    /// Like the backend: the times are judged first (`hasTimesInWindow`); the draft's client id is the event id, so
    /// a repeated create answers the same event, and the same id with other details is `EVENT_ID_REUSED`. A replay
    /// is never held to the cap on upcoming events; a new one is (`EVENT_LIMIT`).
    func create(_ draft: EventDraft) async throws -> SportEvent {
        guard hasTimesInWindow(draft) else { throw AppError.eventCreationFailed }
        if let existing = events.first(where: { $0.id == draft.clientId }) {
            guard sendsTheSame(drafts[draft.clientId], draft) else { throw AppError.createIdReused }
            logger.info(.events, "Mock create replayed for event \(existing.id)")
            return existing
        }
        guard hostedUpcomingCount < AppConfig.Events.maxHostedUpcoming else { throw AppError.eventLimit }
        guard let coordinate = draft.coordinate else { throw AppError.eventCreationFailed }
        let event = draft.makeEvent(hostUserId: identity.currentUserID,
                                    hostName: AppBranding.Events.Create.mockHostName,
                                    coordinate: coordinate)
        events.append(event)
        drafts[draft.clientId] = draft
        rooms?.registerEventRoom(for: event)
        logger.info(.events, "Mock event \(event.id) created (\(event.spotsDescription))")
        return event
    }

    /// Like the backend: a set finish after the start before anything is read, then the host alone, then the times
    /// against the stored ones (`requireEditedSchedule`), the day's moves of the start (`requireStartMoveAllowed`),
    /// and never a cap below the people already in.
    func update(id: String, _ draft: EventDraft) async throws -> SportEvent {
        guard Self.finishesAfterStart(draft) else { throw AppError.eventUpdateFailed }
        let event = try find(id)
        guard event.isHosted(by: identity.currentUserID) else { throw AppError.notHost }
        try requireEditedSchedule(draft, of: event)
        try requireStartMoveAllowed(draft, of: event)
        guard draft.playerLimit != .maximum || draft.capacity >= event.participantCount else { throw AppError.capacityTooLow }
        let updated = store(event.updating(with: draft))
        noteStartMove(from: event.startsAt, by: draft, of: id)
        drafts[id] = draft
        rooms?.syncEventRoom(for: updated)
        logger.info(.events, "Mock event \(updated.id) updated (\(updated.spotsDescription))")
        return updated
    }

    /// Whether a repeated create carries what the stored one carried: what never reaches the wire (the stepper
    /// under "Any number", a free game's currency, the place bookkeeping) is no other detail.
    private func sendsTheSame(_ stored: EventDraft?, _ repeated: EventDraft) -> Bool {
        guard let stored else { return false }
        return CreateEventPayload(draft: stored) == CreateEventPayload(draft: repeated)
    }

    /// The events the caller hosts that start after now: what the backend counts against its cap.
    private var hostedUpcomingCount: Int {
        events.count { $0.isHosted(by: identity.currentUserID) && $0.startsAt > now }
    }

    /// The stored event behind an id, for the sibling mocks (the invite mock's gate); `EVENT_NOT_FOUND` otherwise.
    func stored(_ eventId: String) throws -> SportEvent {
        try find(eventId)
    }

    /// The feed and the history fixtures both resolve: a history row's detail fetches by id like any other. A
    /// private group's game is not there for somebody outside the group, as on the backend.
    func find(_ eventId: String) throws -> SportEvent {
        addHostedGameIfOwed()
        guard let event = (events + MockEventFixtures.pastGames(now: launch)).first(where: { $0.id == eventId }),
              isThere(event) else {
            throw AppError.eventNotFound
        }
        return event
    }

    @discardableResult
    func store(_ event: SportEvent) -> SportEvent {
        if let index = events.firstIndex(where: { $0.id == event.id }) {
            events[index] = event
        }
        return event
    }
}
#endif
