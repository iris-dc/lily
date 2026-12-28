import Foundation

#if DEBUG
/// Invites into an event without a backend, behind the same seam as the group invites: the candidates are the people
/// of the caller's groups and rooms and of the caller's games minus everyone already in the event
/// (`MockInviteCandidatePool`); sent invites are remembered per event for the run (`MockInviteLedger`). The refusals
/// follow the backend's, in its order: only the host and participants invite, the invitee must be somebody the
/// caller can reach (or somebody the host took out of this very game, whom the host alone invites back) and not be
/// in already, and the send refuses a started event (the candidates still answer for one, as the backend's do).
/// The host's candidates carry the people they took out, as met in the game itself, so a removal is theirs to undo.
/// Nothing lands in an inbox: the mock user's inbox is the only one there is.
final class MockEventInviteRepository: InviteRepository {
    private let ledger = MockInviteLedger()
    private let pool: MockInviteCandidatePool
    private let events: MockEventRepository
    private let identity: any IdentityProvider
    private let logger: any Logging
    private let now: () -> Date

    init(groups: MockGroupRepository,
         events: MockEventRepository,
         identity: any IdentityProvider,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.events = events
        self.identity = identity
        self.logger = logger
        self.now = now
        pool = MockInviteCandidatePool(groups: groups, events: events, now: now)
    }

    func candidates(groupID eventID: String) async throws -> [InviteCandidate] {
        let event = try requireInviteRights(in: eventID)
        let candidates = try await self.candidates(for: event)
        logger.debug(.events, "Mock invite candidates served for event \(eventID) (\(candidates.count))")
        return candidates
    }

    /// The backend's refusals in its order: nobody invites themselves (its `400` before any read, which the app
    /// reads as the route's fallback), the event and the caller's right, then whether the caller can reach the
    /// invitee, their participation and the start; a pending invite is replayed.
    func invite(groupID eventID: String, userID: String) async throws -> SentInvite {
        guard userID != identity.currentUserID else { throw AppError.inviteUnavailable }
        let event = try requireInviteRights(in: eventID)
        let people = try await peopleIn(event)
        let invitedBack = invitedBack(userID, into: event)
        let isKnown = try await pool.knows(userID)
        guard invitedBack != nil || people.contains(userID) || isKnown else { throw AppError.overtaken(.personOutOfReach) }
        guard !people.contains(userID) else { throw AppError.inviteeAlreadyJoined }
        guard event.startsAt > now() else { throw AppError.eventStarted }
        let listed = try await candidates(for: event).first { $0.userId == userID }
        guard let candidate = listed ?? invitedBack else { throw AppError.overtaken(.personOutOfReach) }
        return ledger.send(to: candidate, into: .event(id: eventID), now: now(), logger: logger)
    }

    /// The host inviting back somebody they took out of this very game: the two met in it, whatever else they
    /// share. `nil` for anybody else.
    private func invitedBack(_ userID: String, into event: SportEvent) -> InviteCandidate? {
        guard event.isHosted(by: identity.currentUserID), events.isRemoved(userID, from: event.id),
              let name = pool.groups.displayName(ofUser: userID) else { return nil }
        return InviteCandidate(userId: userID,
                               displayName: name,
                               via: .event,
                               viaName: event.title,
                               isInvited: ledger.isInvited(userID, into: event.id))
    }

    /// The pool minus everyone in the event, for a caller whose right was checked; for the host, with the people
    /// they took out of it, by name among the rest. Somebody the pool names too keeps what the pool says of them.
    private func candidates(for event: SportEvent) async throws -> [InviteCandidate] {
        let inEvent = try await peopleIn(event)
        var seen = inEvent
        // The event's own room (under its id) is left out, as the backend leaves the target out of the pool.
        let pooled = try await pool.candidates(excludingGroup: event.id, seen: &seen) {
            ledger.isInvited($0, into: event.id)
        }
        let assured = events.removedUserIDs(from: event.id)
            .filter { !inEvent.contains($0) }
            .compactMap { invitedBack($0, into: event) }
        return pooled.withAssured(assured)
    }

    /// Like the backend: the signed-in host or a participant. The start closes only the send, never the list.
    private func requireInviteRights(in eventID: String) throws -> SportEvent {
        guard identity.currentUserID != nil else { throw AppError.sessionExpired }
        let event = try events.stored(eventID)
        guard event.participates || event.isHosted(by: identity.currentUserID) else { throw AppError.cannotInviteToEvent }
        return event
    }

    /// Everyone in the event as its roster knows them, the caller included; none of them is a candidate.
    private func peopleIn(_ event: SportEvent) async throws -> Set<String> {
        var people = Set(try await events.participants(eventId: event.id).map(\.userId))
        if let callerID = identity.currentUserID { people.insert(callerID) }
        return people
    }
}
#endif
