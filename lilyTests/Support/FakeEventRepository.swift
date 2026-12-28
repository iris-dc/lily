import Foundation
@testable import lily

/// Scriptable `EventRepository`: answers from `result` and records every call; while `holdsRequests`, every request
/// records its call and then suspends until `releaseRequests()`.
@MainActor
final class FakeEventRepository: EventRepository, HoldsRequests {
    var result: Result<[SportEvent], AppError> = .success([])
    /// Thrown instead of `result` when set, for errors that are not `AppError` (such as `CancellationError`).
    var thrownError: (any Error)?
    /// Thrown by `join` and `leave` when set; otherwise they answer with the event from `result`, adjusted.
    var participationError: (any Error)?
    /// Thrown by the next `join` or `leave` only, ahead of `participationError`: for answers that change between
    /// attempts (a `TRY_AGAIN`, then success).
    var nextParticipationError: (any Error)?
    /// Thrown by `create` when set; otherwise the draft becomes an event hosted by `hostUserID`, joined, 1 of N.
    var createError: (any Error)?
    /// Thrown by the next `create` only, ahead of `createError`: a `TRY_AGAIN` that a repeat gets past.
    var nextCreateError: (any Error)?
    /// Thrown by `update` when set; otherwise the stored event takes the draft's fields.
    var updateError: (any Error)?
    /// Thrown by the next `update` only, ahead of `updateError`: a `TRY_AGAIN` that a repeat gets past.
    var nextUpdateError: (any Error)?
    var hostUserID = "host"
    /// Answered by `participants(eventId:)`, which honours `thrownError` first like `events` and `event`.
    var participantsResult: Result<[EventParticipant], AppError> = .success([])
    let hold = RequestHold()
    /// The pages of a paged list by the cursor that asks for them (`nil`: the first); see `page(of:after:)`.
    var pagesByCursor: [String?: Page<SportEvent>] = [:]
    /// The cursor each `page(of:after:)` carried, `nil` included, in call order.
    private(set) var requestedCursors: [String?] = []
    private(set) var requestedScopes: [EventScope] = []
    /// The position each `events(in:near:)` carried, `nil` included, in call order.
    private(set) var requestedPositions: [Coordinate?] = []
    private(set) var fetchedEventIDs: [String] = []
    private(set) var participantsRequests: [String] = []
    private(set) var joinedEventIDs: [String] = []
    private(set) var leftEventIDs: [String] = []
    /// Thrown by `removeParticipant` when set; otherwise it answers the stored event with one participant fewer.
    var removalError: (any Error)?
    private(set) var removals: [(eventID: String, userID: String)] = []
    private(set) var createdDrafts: [EventDraft] = []
    private(set) var updatedDrafts: [(id: String, draft: EventDraft)] = []

    func events(in scope: EventScope, near position: Coordinate?) async throws -> [SportEvent] {
        requestedScopes.append(scope)
        requestedPositions.append(position)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try result.get()
    }

    /// A page is asked like the list (recorded, held and failed the same way, with no position), then answered
    /// from `pagesByCursor` when the cursor has a script, else with `result` as the one page.
    func page(of scope: EventScope, after cursor: String?) async throws -> Page<SportEvent> {
        requestedCursors.append(cursor)
        let whole = try await events(in: scope, near: nil)
        return pagesByCursor[cursor] ?? Page(items: whole)
    }

    /// Answers from `result` like `events(in:near:)`, so a test sets the "server state" once for both.
    func event(id: String) async throws -> SportEvent {
        fetchedEventIDs.append(id)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try stored(id)
    }

    func participants(eventId: String) async throws -> [EventParticipant] {
        participantsRequests.append(eventId)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try participantsResult.get()
    }

    func join(eventId: String) async throws -> SportEvent {
        joinedEventIDs.append(eventId)
        return try await participationResult(for: eventId, delta: 1, isJoined: true)
    }

    func leave(eventId: String) async throws -> SportEvent {
        leftEventIDs.append(eventId)
        return try await participationResult(for: eventId, delta: -1, isJoined: false)
    }

    func removeParticipant(eventId: String, userId: String) async throws -> SportEvent {
        removals.append((eventId, userId))
        try await hold.waitOrThrow()
        if let removalError { throw removalError }
        let event = try stored(eventId)
        return event.updatingParticipation(count: event.participantCount - 1, isJoined: event.participates)
    }

    func create(_ draft: EventDraft) async throws -> SportEvent {
        createdDrafts.append(draft)
        try await hold.waitOrThrow()
        if let error = nextCreateError {
            nextCreateError = nil
            throw error
        }
        if let createError { throw createError }
        return draft.makeEvent(hostUserId: hostUserID,
                               hostName: TestFixtures.displayName,
                               coordinate: draft.coordinate ?? AppConfig.Location.mockCenter)
    }

    func update(id: String, _ draft: EventDraft) async throws -> SportEvent {
        updatedDrafts.append((id, draft))
        try await hold.waitOrThrow()
        if let error = nextUpdateError {
            nextUpdateError = nil
            throw error
        }
        if let updateError { throw updateError }
        return try stored(id).updating(with: draft)
    }

    private func participationResult(for eventId: String, delta: Int, isJoined: Bool) async throws -> SportEvent {
        try await hold.waitOrThrow()
        if let error = nextParticipationError {
            nextParticipationError = nil
            throw error
        }
        if let participationError { throw participationError }
        let event = try stored(eventId)
        return event.updatingParticipation(count: event.participantCount + delta, isJoined: isJoined)
    }

    private func stored(_ eventId: String) throws -> SportEvent {
        guard let event = try result.get().first(where: { $0.id == eventId }) else { throw AppError.eventNotFound }
        return event
    }
}
