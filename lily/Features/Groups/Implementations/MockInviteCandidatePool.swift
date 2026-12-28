import Foundation

#if DEBUG
/// The people a mock invite may go to, sifted the way the backend sifts them: the live members of the caller's groups
/// and rooms (each with the first group they share) and the people in the caller's own games (under the ids the
/// rosters use for the same names, so one person is one candidate). It is also the backend's rule of whom a request
/// may name at all (`knows`): somebody the caller shares a group, a tournament's room, a group chat or a game with.
/// Shared by the group, event and tournament invite mocks and the group chats.
struct MockInviteCandidatePool {
    let groups: MockGroupRepository
    /// The games whose people the caller knows; a world built without them knows people through its rosters alone.
    let events: MockEventRepository?
    let now: () -> Date

    /// Everyone not in `seen`, by name; `seen` grows with every candidate taken, and `isInvited` answers per target.
    /// `groupID` is the room invited into, whose own roster is no source; `nil` when there is none yet (a new chat).
    func candidates(excludingGroup groupID: String?,
                    seen: inout Set<String>,
                    isInvited: (String) -> Bool) async throws -> [InviteCandidate] {
        var candidates = try await groupCandidates(excludingGroup: groupID, seen: &seen, isInvited: isInvited)
        candidates += try await eventCandidates(seen: &seen, isInvited: isInvited)
        return candidates.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    /// Whether a request of the caller's may name the person: they are on a live roster of one of the caller's
    /// groups, chats or tournament rooms, or in one of the caller's games. Anybody else is answered as no account.
    func knows(_ userID: String) async throws -> Bool {
        var seen: Set<String> = []
        return try await candidates(excludingGroup: nil, seen: &seen) { _ in false }.contains { $0.userId == userID }
    }

    /// Every live member of the caller's groups and tournament rooms but the one invited into, each with the first
    /// group they share; a direct conversation is the one membership that yields nobody, as on the backend.
    private func groupCandidates(excludingGroup groupID: String?,
                                 seen: inout Set<String>,
                                 isInvited: (String) -> Bool) async throws -> [InviteCandidate] {
        var candidates: [InviteCandidate] = []
        let mine = try await groups.groups(in: .mine, cursor: nil, near: nil).items
        // Event rooms stay out: their people reach the pool through the games (`eventCandidates`), and "In <name>"
        // would read an event's title as a group.
        for group in mine where group.id != groupID && !group.isDirect && !group.isEventRoom {
            for member in groups.roster(of: group.id) where member.role != .banned && !seen.contains(member.userId) {
                seen.insert(member.userId)
                candidates.append(InviteCandidate(userId: member.userId,
                                                  displayName: member.displayName,
                                                  via: .group,
                                                  viaName: group.name,
                                                  isInvited: isInvited(member.userId)))
            }
        }
        return candidates
    }

    /// Everybody in the games the caller is in (hosting counts), each with the first such game, upcoming before
    /// past; never the caller, and nobody from a game the caller only sees listed.
    private func eventCandidates(seen: inout Set<String>, isInvited: (String) -> Bool) async throws -> [InviteCandidate] {
        guard let events else { return [] }
        var candidates: [InviteCandidate] = []
        for event in events.gamesOfCaller() {
            for person in try await events.participants(eventId: event.id)
            where person.userId != groups.identity.currentUserID && !seen.contains(person.userId) {
                seen.insert(person.userId)
                candidates.append(InviteCandidate(userId: person.userId,
                                                  displayName: person.displayName,
                                                  via: .event,
                                                  viaName: event.title,
                                                  isInvited: isInvited(person.userId)))
            }
        }
        return candidates
    }
}

extension [InviteCandidate] {
    /// The pool's choice with the assured people among it, by name, as the backend lists them: the people a
    /// host or an organiser took out, whom the pool may not name. Somebody both name keeps the pool's word.
    func withAssured(_ assured: [InviteCandidate]) -> [InviteCandidate] {
        let pooled = Set(map(\.userId))
        return (assured.filter { !pooled.contains($0.userId) } + self)
            .sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }
}

/// The invites a mock sent, per target and invitee, for the run: `isInvited` follows them and a repeat answers the
/// same invite, as the backend replays a pending one.
final class MockInviteLedger {
    private var sent: [String: [String: SentInvite]] = [:]
    private var sentCount = 0
    private static let idPrefix = "01J8MOCKIV"
    private static let idDigits = 16

    func isInvited(_ userID: String, into targetID: String) -> Bool {
        existing(for: userID, into: targetID) != nil
    }

    /// The one send behind the invite mocks, after their own refusals: a pending invite into `target` is replayed,
    /// otherwise a new one is recorded; the log lines carry ids only.
    func send(to candidate: InviteCandidate, into target: InviteTarget, now: Date, logger: any Logging) -> SentInvite {
        let userID = candidate.userId
        if let existing = existing(for: userID, into: target.id) {
            logger.info(target.logCategory, "Mock invite \(existing.id) replayed for \(userID) in \(target.logName)")
            return existing
        }
        let invite = record(candidate, into: target, now: now)
        logger.info(target.logCategory, "Mock invite \(invite.id) into \(target.logName) sent to \(userID)")
        return invite
    }

    private func existing(for userID: String, into targetID: String) -> SentInvite? {
        sent[targetID]?[userID]
    }

    /// The invites into `targetID` nobody answered and that still stand, newest first.
    func pending(into targetID: String, now: Date) -> [SentInvite] {
        (sent[targetID] ?? [:]).values.filter { $0.status == .pending && $0.expiresAt > now }.sorted { $0.id > $1.id }
    }

    /// Withdrawn, the invite is gone from the run: the person can be invited again. Answers whether one was there.
    @discardableResult
    func withdraw(_ userID: String, from targetID: String) -> Bool {
        sent[targetID]?.removeValue(forKey: userID) != nil
    }

    /// A new invite into `target` for the candidate, dated `now` and expiring a mock week later.
    private func record(_ candidate: InviteCandidate, into target: InviteTarget, now: Date) -> SentInvite {
        sentCount += 1
        let groupID: String? = if case .group(let id) = target { id } else { nil }
        let tournamentID: String? = if case .tournament(let id) = target { id } else { nil }
        let eventID: String? = if case .event(let id) = target { id } else { nil }
        let invite = SentInvite(id: Self.idPrefix + String(format: "%0\(Self.idDigits)d", sentCount),
                                groupId: groupID,
                                tournamentId: tournamentID,
                                eventId: eventID,
                                inviteeUserId: candidate.userId,
                                inviteeName: candidate.displayName,
                                status: .pending,
                                createdAt: now,
                                expiresAt: now.addingTimeInterval(AppConfig.Inbox.mockInviteExpiry))
        sent[target.id, default: [:]][candidate.userId] = invite
        return invite
    }
}
#endif
