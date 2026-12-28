import Foundation
import Testing
@testable import lily

@MainActor
struct RemoteEventRepositoryTests {
    /// One known code and the route's fallback; the shared code mapping has tests of its own. `nonisolated`:
    /// `@Test(arguments:)` reads it off the main actor.
    nonisolated private static let codeCases: [(code: String, expected: AppError)] = [
        ("EVENT_FULL", .eventFull), ("VALIDATION_FAILED", .participationFailed),
    ]
    /// Failures without a backend code of their own; what they become depends on what was being asked.
    private static let otherFailures: [APIError] = [
        .http(status: 500, body: nil), .http(status: 403, body: nil), .decodingFailed, .notHTTPResponse,
    ]

    private let client = FakeAPIClient()
    private let event = MockEventFixtures.make(now: .now, count: 1)[0]

    private var repository: RemoteEventRepository { RemoteEventRepository(client: client) }

    @Test func scopesBecomeTheScopeQueryParameter() async throws {
        client.responses = [[SportEvent](), [SportEvent](), [SportEvent]()]

        _ = try await repository.events(in: .upcoming, near: nil)
        _ = try await repository.events(in: .joined, near: nil)
        _ = try await repository.events(in: .past, near: nil)

        #expect(client.requests.map(\.method) == [.get, .get, .get])
        #expect(client.requests.map(\.path) == ["/api/events", "/api/events", "/api/events"])
        let expectedQueries = [
            [URLQueryItem(name: "scope", value: "upcoming")],
            [URLQueryItem(name: "scope", value: "joined")],
            [URLQueryItem(name: "scope", value: "past")],
        ]
        #expect(client.requests.map(\.queryItems) == expectedQueries)
    }

    /// Pins the wire rule: two decimals (about a kilometre), halves away from zero, fixed width, a `.` whatever the locale.
    @Test func upcomingWithAPositionSendsRoundedLatAndLon() async throws {
        client.responses = [[SportEvent]()]

        _ = try await repository.events(in: .upcoming, near: Coordinate(latitude: 52.5449, longitude: -0.125))

        let request = try #require(client.requests.first)
        #expect(request.queryItems == [URLQueryItem(name: "scope", value: "upcoming"),
                                       URLQueryItem(name: "lat", value: "52.54"),
                                       URLQueryItem(name: "lon", value: "-0.13")])
    }

    @Test func aWholeDegreeKeepsItsDecimals() async throws {
        client.responses = [[SportEvent]()]

        _ = try await repository.events(in: .upcoming, near: Coordinate(latitude: 52, longitude: 13.4))

        #expect(client.requests.first?.queryItems.dropFirst().map(\.value) == ["52.00", "13.40"])
    }

    /// Home is the caller's own games; their position has no business in that request.
    @Test func joinedNeverSendsAPosition() async throws {
        client.responses = [[SportEvent]()]

        _ = try await repository.events(in: .joined, near: AppConfig.Location.mockCenter)

        #expect(client.requests.first?.queryItems == [URLQueryItem(name: "scope", value: "joined")])
    }

    @Test func pastNeverSendsAPosition() async throws {
        client.responses = [[SportEvent]()]

        _ = try await repository.events(in: .past, near: Coordinate(latitude: 52.5234, longitude: 13.4056))

        #expect(client.requests.first?.queryItems == [URLQueryItem(name: "scope", value: "past")])
    }

    /// A group's games are a resource of their own, in the backend's start order: no scope, no position.
    @Test func groupScopeGetsTheGroupsEventsResourceWithoutAQuery() async throws {
        client.responses = [[SportEvent]()]

        _ = try await repository.events(in: .group(id: "7b1c2d3e"), near: AppConfig.Location.mockCenter)

        let request = try #require(client.requests.first)
        #expect(request.method == .get)
        #expect(request.path == "/api/groups/7b1c2d3e/events")
        #expect(request.queryItems.isEmpty)
    }

    @Test func eventGetsTheEventResource() async throws {
        client.responses = [event]

        let fetched = try await repository.event(id: "evt_01J")

        #expect(fetched == event)
        let request = try #require(client.requests.first)
        #expect(request.method == .get)
        #expect(request.path == "/api/events/evt_01J")
        #expect(request.queryItems.isEmpty && request.body == nil)
    }

    @Test func joinPostsAndLeaveDeletesTheParticipantsResource() async throws {
        client.responses = [event, event]

        let joined = try await repository.join(eventId: "evt_01J")
        let left = try await repository.leave(eventId: "evt_01J")

        #expect(joined == event)
        #expect(left == event)
        #expect(client.requests.map(\.method) == [.post, .delete])
        #expect(client.requests.map(\.path) == Array(repeating: "/api/events/evt_01J/participants", count: 2))
        #expect(client.requests.allSatisfy { $0.body == nil && $0.queryItems.isEmpty })
    }

    /// The host's removal deletes the person's own row under the participants; the answer is the game as the host
    /// now sees it.
    @Test func removeParticipantDeletesThePersonsRow() async throws {
        client.responses = [event]

        let answered = try await repository.removeParticipant(eventId: "evt_01J", userId: "sub-2")

        #expect(answered == event)
        let request = try #require(client.requests.first)
        #expect(request.method == .delete && request.path == "/api/events/evt_01J/participants/sub-2")
        #expect(request.body == nil && request.queryItems.isEmpty)
    }

    /// Three codes speak of the game on these routes: `NOT_A_PARTICIPANT` on a removal is about the person
    /// removed, `EVENT_STARTED` on a removal closes the removals (on an invite it closes the invites), `BANNED` on
    /// a join is the host's removal. Everything else keeps its meaning, and a leave's `NOT_A_PARTICIPANT` stays
    /// the caller's own.
    @Test func theRosterRoutesRestateThreeCodes() async {
        func coded(_ status: Int, _ code: String) -> APIError {
            .http(status: status, body: APIErrorBody(code: code, message: "m"))
        }
        let removal: [(APIError, AppError)] = [(coded(409, "NOT_A_PARTICIPANT"), .eventRemoval(.alreadyOut)),
                                               (coded(409, "EVENT_STARTED"), .eventRemoval(.gameBegan)),
                                               (coded(403, "NOT_HOST"), .notHost),
                                               (coded(409, "HOST_CANNOT_LEAVE"), .hostCannotLeave),
                                               (coded(404, "EVENT_NOT_FOUND"), .eventNotFound),
                                               (coded(409, "TRY_AGAIN"), .tryAgain),
                                               (.http(status: 500, body: nil), .participationFailed)]
        for (error, expected) in removal {
            client.error = error
            await #expect(throws: expected) { try await repository.removeParticipant(eventId: "e", userId: "u") }
        }
        client.error = coded(403, "BANNED")
        await #expect(throws: AppError.eventRemoval(.removedByHost)) { try await repository.join(eventId: "e") }
        client.error = coded(409, "NOT_A_PARTICIPANT")
        await #expect(throws: AppError.notAParticipant) { try await repository.leave(eventId: "e") }
        client.error = coded(404, "EVENT_NOT_FOUND")
        await #expect(throws: AppError.eventNotFound) { try await repository.leave(eventId: "e") }
    }

    /// The list comes as `{items}` without a cursor; the contract sample is the backend's, host first.
    @Test func participantsGetTheParticipantsResourceAndUnwrapTheItems() async throws {
        let page = try ContractSamples.decode(Page<EventParticipant>.self, from: ContractSamples.eventParticipants)
        client.responses = [page]

        let participants = try await repository.participants(eventId: "evt_01J")

        #expect(participants.map(\.displayName) == ["Marta", "Apple Tester"])
        #expect(participants.map(\.isHost) == [true, false])
        #expect(participants.first?.userId == "seed-marta" && participants.first?.id == "seed-marta")
        let request = try #require(client.requests.first)
        #expect(request.method == .get && request.path == "/api/events/evt_01J/participants")
        #expect(request.queryItems.isEmpty && request.body == nil)
    }

    @Test func createPostsThePayloadToEvents() async throws {
        let draft = EventDraft.fixture()
        client.responses = [event]

        let created = try await repository.create(draft)

        #expect(created == event)
        let request = try #require(client.requests.first)
        #expect(request.method == .post)
        #expect(request.path == "/api/events")
        #expect(request.queryItems.isEmpty)
        let payload = try #require(request.body as? CreateEventPayload)
        #expect(payload == CreateEventPayload(draft: draft))
        let json = try ContractSamples.jsonObject(of: payload)
        #expect(json["clientEventId"] as? String == draft.clientId)
        #expect(TestFixtures.isBackendEventId(draft.clientId))
        #expect(!json.keys.contains("description") && !json.keys.contains("price"))
    }

    @Test func updatePutsThePayloadToTheEvent() async throws {
        let draft = EventDraft(editing: event)
        client.responses = [event]

        let updated = try await repository.update(id: event.id, draft)

        #expect(updated == event)
        let request = try #require(client.requests.first)
        #expect(request.method == .put)
        #expect(request.path == "/api/events/\(event.id)")
        #expect(request.queryItems.isEmpty)
        let payload = try #require(request.body as? UpdateEventPayload)
        #expect(payload == UpdateEventPayload(draft: draft))
    }

    /// The form validates against the backend's limits and the host check is the backend's own code, so anything
    /// without copy on an update (a 500, an unreadable body) becomes the generic update failure.
    @Test func updateFailuresWithoutCopyBecomeEventUpdateFailed() async {
        let coded = APIError.http(status: 400, body: APIErrorBody(code: "VALIDATION_FAILED", message: "m"))
        for error in [coded] + Self.otherFailures {
            client.error = error
            await #expect(throws: AppError.eventUpdateFailed) {
                try await repository.update(id: event.id, EventDraft(editing: event))
            }
        }
        client.error = APIError.http(status: 403, body: APIErrorBody(code: "NOT_HOST", message: "m"))
        await #expect(throws: AppError.notHost) { try await repository.update(id: event.id, EventDraft(editing: event)) }
        await #expect(throws: AppError.eventUpdateFailed) { try await repository.update(id: event.id, .fixture(coordinate: nil)) }
    }

    /// Validated before the request is built: a draft without a spot never reaches the backend.
    @Test func createWithoutACoordinateFailsBeforeAnyRequest() async {
        await #expect(throws: AppError.eventCreationFailed) { try await repository.create(.fixture(coordinate: nil)) }
        #expect(client.requests.isEmpty)
    }

    /// The form validates against the backend's limits, so `VALIDATION_FAILED` has no copy of its own on a create; like
    /// a 500 it becomes the generic creation failure, and so does `EVENT_ID_TAKEN` (another user's id), which has a
    /// case of its own mapping there, so the refetch by client id that follows finds the other host's game.
    @Test func createFailuresWithoutCopyBecomeEventCreationFailed() async {
        let coded = ["VALIDATION_FAILED", "EVENT_ID_TAKEN"].map {
            APIError.http(status: 400, body: APIErrorBody(code: $0, message: "m"))
        }
        for error in coded + Self.otherFailures {
            client.error = error
            await #expect(throws: AppError.eventCreationFailed) { try await repository.create(.fixture()) }
        }
    }

    /// A create that lost a race keeps its own copy and retry hint (repeating it with the same client id is safe);
    /// the create's fallback must not swallow it.
    @Test func createKeepsTryAgainOutOfTheCreationFallback() async {
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "TRY_AGAIN", message: "m"))

        await #expect(throws: AppError.tryAgain) { try await repository.create(.fixture()) }
    }

    /// The same id with other details means our earlier create landed: `CreateFlow` updates it, so the code keeps its
    /// own case while `EVENT_ID_TAKEN` (another user's id) maps to the generic creation failure.
    @Test func createMapsAReusedIdToCreateIdReused() async {
        client.error = APIError.http(status: 409, body: APIErrorBody(code: "EVENT_ID_REUSED", message: "m"))
        await #expect(throws: AppError.createIdReused) { try await repository.create(.fixture()) }

        client.error = APIError.http(status: 409, body: APIErrorBody(code: "EVENT_ID_TAKEN", message: "m"))
        await #expect(throws: AppError.eventCreationFailed) { try await repository.create(.fixture()) }
    }

    @Test(arguments: codeCases)
    func backendCodesMapToAppErrors(code: String, expected: AppError) async {
        client.error = APIError.http(status: 409, body: APIErrorBody(code: code, message: "m"))

        await #expect(throws: expected) { try await repository.join(eventId: "evt_01J") }
    }

    @Test func otherFailuresOnReadsBecomeEventsUnavailable() async {
        for error in Self.otherFailures {
            client.error = error
            await #expect(throws: AppError.eventsUnavailable) { try await repository.events(in: .upcoming, near: nil) }
            await #expect(throws: AppError.eventsUnavailable) { try await repository.event(id: "evt_01J") }
            await #expect(throws: AppError.eventsUnavailable) { try await repository.participants(eventId: "evt_01J") }
        }
    }

    /// A join that fails for no named reason is about the spot, not the list, and must not say "Events unavailable".
    @Test func otherFailuresOnJoinAndLeaveBecomeParticipationFailed() async {
        for error in Self.otherFailures {
            client.error = error
            await #expect(throws: AppError.participationFailed) { try await repository.join(eventId: "evt_01J") }
            await #expect(throws: AppError.participationFailed) { try await repository.leave(eventId: "evt_01J") }
        }
    }
}
