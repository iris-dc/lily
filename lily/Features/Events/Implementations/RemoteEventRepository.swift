import Foundation

/// Events from the Laurel backend. Failures arrive as `AppError`, ready for the popup. Two codes speak of the game
/// here and of something else on their own routes: `BANNED` on a join is the host's removal (a group's ban on the
/// group routes), and `NOT_A_PARTICIPANT` on a removal is about the person removed, not the caller.
final class RemoteEventRepository: EventRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    func events(in scope: EventScope, near position: Coordinate?) async throws -> [SportEvent] {
        try await client.send(Self.listRequest(for: scope, near: position), failingWith: .eventsUnavailable)
    }

    /// With `limit` the backend answers `{items, nextCursor}`; one from before the lists were paged ignores it and
    /// answers the bare list, read as the one page. A cursor it refuses (not this caller's, or from before its
    /// reads changed) is the list's failure: the next load starts over without one.
    func page(of scope: EventScope, after cursor: String?) async throws -> Page<SportEvent> {
        guard scope.isPaged else { return Page(items: try await events(in: scope, near: nil)) }
        let request = APIRequest<PageOrList<SportEvent>>.get(AppConfig.API.Paths.events,
                                                             query: Self.pageItems(for: scope, after: cursor))
        return try await client.send(request, failingWith: .eventsUnavailable).page
    }

    func event(id: String) async throws -> SportEvent {
        try await client.send(.get(AppConfig.API.Paths.event(id: id)), failingWith: .eventsUnavailable)
    }

    /// The list comes as `{items: [EventParticipant]}` without a cursor.
    func participants(eventId: String) async throws -> [EventParticipant] {
        let request = APIRequest<Page<EventParticipant>>.get(AppConfig.API.Paths.participants(eventId: eventId))
        let page = try await client.send(request, failingWith: .eventsUnavailable)
        return page.items
    }

    func join(eventId: String) async throws -> SportEvent {
        do {
            return try await client.send(.post(AppConfig.API.Paths.participants(eventId: eventId)),
                                         failingWith: .participationFailed)
        } catch AppError.bannedFromGroup {
            throw AppError.eventRemoval(.removedByHost)
        }
    }

    func leave(eventId: String) async throws -> SportEvent {
        try await client.send(.delete(AppConfig.API.Paths.participants(eventId: eventId)), failingWith: .participationFailed)
    }

    /// Two codes are about the removal here: `NOT_A_PARTICIPANT` names the person removed, not the caller, and
    /// `EVENT_STARTED` closes the removals, as it closes the invites on their route.
    func removeParticipant(eventId: String, userId: String) async throws -> SportEvent {
        do {
            return try await client.send(.delete(AppConfig.API.Paths.participant(eventId: eventId, userID: userId)),
                                         failingWith: .participationFailed)
        } catch AppError.notAParticipant {
            throw AppError.eventRemoval(.alreadyOut)
        } catch AppError.eventStarted {
            throw AppError.eventRemoval(.gameBegan)
        }
    }

    func create(_ draft: EventDraft) async throws -> SportEvent {
        guard let payload = CreateEventPayload(draft: draft) else { throw AppError.eventCreationFailed }
        return try await client.send(.post(AppConfig.API.Paths.events, body: payload), failingWith: .eventCreationFailed)
    }

    /// `EVENT_STARTED` on an edit is about the start, which a game that began keeps; on an invite it closes the
    /// invites, hence the restating. A 429 that names a long wait is the day's moves of this event's start used
    /// up, the one allowance the edit has; a moment's throttle stays the transport's.
    func update(id: String, _ draft: EventDraft) async throws -> SportEvent {
        guard let payload = UpdateEventPayload(draft: draft) else { throw AppError.eventUpdateFailed }
        do {
            return try await client.send(.put(AppConfig.API.Paths.event(id: id), body: payload), failingWith: .eventUpdateFailed)
        } catch AppError.eventStarted {
            throw AppError.overtaken(.eventBegan)
        } catch AppError.rateLimited(let retryAfter?) where retryAfter > AppConfig.API.longRetryAfter {
            throw AppError.startMovesSpent(retryAfter: retryAfter)
        }
    }
}

private extension RemoteEventRepository {
    /// A group's games have a resource of their own; the other scopes are a query on `/api/events`, with the position
    /// only on Explore, which the backend orders by relevance for the caller.
    static func listRequest(for scope: EventScope, near position: Coordinate?) -> APIRequest<[SportEvent]> {
        switch scope {
        case .group(let id):
            .get(AppConfig.API.Paths.groupEvents(id: id))
        case .upcoming:
            .get(AppConfig.API.Paths.events, query: scopeItems(for: scope) + (position?.queryItems ?? []))
        case .joined, .past:
            .get(AppConfig.API.Paths.events, query: scopeItems(for: scope))
        }
    }

    /// A page's query: the scope, the page's size, and the cursor of the page before when there was one.
    static func pageItems(for scope: EventScope, after cursor: String?) -> [URLQueryItem] {
        let limit = URLQueryItem(name: AppConfig.API.Query.limit, value: String(AppConfig.Events.ownGamesPageSize))
        let after = cursor.map { [URLQueryItem(name: AppConfig.API.Query.cursor, value: $0)] } ?? []
        return scopeItems(for: scope) + [limit] + after
    }

    /// The `scope` item, or none for a scope that is a resource of its own.
    private static func scopeItems(for scope: EventScope) -> [URLQueryItem] {
        guard let name = scope.wireName else { return [] }
        return [URLQueryItem(name: AppConfig.API.Query.scope, value: name)]
    }
}
