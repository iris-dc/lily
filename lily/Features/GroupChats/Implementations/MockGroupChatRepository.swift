import Foundation

#if DEBUG
/// Group chats without a backend, over the shared group mock, so Mine, the rooms and the rosters treat a chat made
/// here like any group. The refusals are the backend's, in its order, and reach the caller in the words the remote
/// repository gives them (`AppError.inAGroupChat`): a guest's write is the 401; a body the backend would answer 400
/// is the route's failure; then a held id, where a repeat of the creation answers the chat as it is now, other
/// details are `GROUP_ID_REUSED` and anything else under the id is taken; the cap on owned chats; a person the
/// caller shares no group, room or game with, answered like an account that is gone.
/// An outsider of a private chat finds none, a room that is no chat and a rename by anyone but the owner are
/// forbidden, and people who do not fit are refused. The invite links are in `+InviteLinks`.
final class MockGroupChatRepository: GroupChatRepository {
    /// What a repeated create is compared with: the name and the people the chat was created with, whatever it was
    /// renamed to and whoever joined or left since.
    private struct Creation: Equatable {
        let name: String
        let people: Set<String>

        init(_ draft: GroupChatDraft) {
            name = draft.trimmedName
            people = Set(draft.memberIDs)
        }
    }

    /// Internal, not private, where the `+InviteLinks` sibling reads it.
    let groups: MockGroupRepository
    private let pool: MockInviteCandidatePool
    private let identity: any IdentityProvider
    let logger: any Logging
    private let now: () -> Date
    private var creations: [String: Creation] = [:]
    /// The invite token of each chat that has one: the fixtures' from the start, any other chat's from the first time
    /// a member asks for its link.
    var inviteTokens = MockGroupChatFixtures.inviteTokens

    init(groups: MockGroupRepository,
         events: MockEventRepository? = nil,
         identity: any IdentityProvider,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.groups = groups
        self.identity = identity
        self.logger = logger
        self.now = now
        pool = MockInviteCandidatePool(groups: groups, events: events, now: now)
    }

    func create(_ draft: GroupChatDraft) async throws -> SportGroup {
        let callerID = try requireCaller()
        guard draft.isValid, Self.areDistinct(draft.memberIDs, without: callerID) else {
            throw AppError.groupChatCreationFailed
        }
        // An id the backend holds is judged before the cap and the people, so a repeat is answered even at the cap or
        // after a picked person has gone.
        if let existing = groups.groups.first(where: { $0.id == draft.clientId }) {
            return try replay(existing, for: draft)
        }
        let owned = groups.groups.count { $0.isGroupChat && !$0.isDeleted && $0.membership?.role == .owner }
        guard owned < AppConfig.GroupChats.maxChats else { throw AppError.groupChatLimit }
        let people = try await named(draft.memberIDs)
        let createdAt = now()
        let chat = MockGroupChatFixtures.chat(id: draft.clientId,
                                              name: draft.trimmedName,
                                              ownerName: AppBranding.Groups.Create.mockOwnerName,
                                              memberCount: people.count + 1,
                                              membership: GroupMembership(role: .owner, joinedAt: createdAt))
        groups.groups.append(chat)
        groups.rosters[chat.id] = people.map { Self.row(for: $0, at: createdAt) }
        creations[chat.id] = Creation(draft)
        logger.info(.groups, "Mock group chat \(chat.id) created with \(people.count) people")
        return chat
    }

    func candidates(chatID: String?) async throws -> [InviteCandidate] {
        try await restating(.groupChatPeopleUnavailable) {
            var seen: Set<String> = [try requireCaller()]
            if let chatID {
                _ = try await chat(chatID)
                seen.formUnion(groups.roster(of: chatID).map(\.userId))
            }
            let candidates = try await pool.candidates(excludingGroup: chatID, seen: &seen) { _ in false }
            logger.debug(.groups, "Mock chat candidates served (\(candidates.count))")
            return candidates
        }
    }

    func add(userIDs: [String], to chatID: String) async throws -> SportGroup {
        try await restating(.groupChatUpdateFailed) {
            let callerID = try requireCaller()
            guard !userIDs.isEmpty, Self.areDistinct(userIDs, without: callerID) else {
                throw AppError.groupChatUpdateFailed
            }
            let chat = try await chat(chatID)
            let present = Set(groups.roster(of: chatID).map(\.userId))
            let people = try await named(userIDs.filter { !present.contains($0) })
            guard chat.memberCount + people.count <= chat.maxMembers else { throw AppError.groupFull }
            let joinedAt = now()
            groups.rosters[chatID, default: []] += people.map { Self.row(for: $0, at: joinedAt) }
            logger.info(.groups, "Mock group chat \(chatID) took \(people.count) more people")
            return groups.store(chat.updatingMembership(chat.membership, memberCount: chat.memberCount + people.count))
        }
    }

    func rename(id: String, to name: String) async throws -> SportGroup {
        try await restating(.groupChatUpdateFailed) {
            _ = try requireCaller()
            guard GroupChatDraft.nameIssues(of: name).isEmpty else { throw AppError.groupChatUpdateFailed }
            let chat = try await chat(id)
            guard chat.role == .owner else { throw AppError.insufficientRole }
            logger.info(.groups, "Mock group chat \(id) renamed")
            return groups.store(chat.renamed(to: name.trimmed))
        }
    }

    /// The backend's answer to a create under an id it holds: the caller's own chat when it was created from these
    /// details, `GROUP_ID_REUSED` for other details, `GROUP_ID_TAKEN` for anything else under that id.
    private func replay(_ existing: SportGroup, for draft: GroupChatDraft) throws -> SportGroup {
        guard !existing.isDeleted, existing.isGroupChat, existing.role == .owner else {
            throw AppError.groupChatCreationFailed
        }
        guard creations[draft.clientId] == Creation(draft) else { throw AppError.createIdReused }
        logger.info(.groups, "Mock create replayed for group chat \(existing.id)")
        return existing
    }

    /// The group routes' refusals as a chat route words them, like the remote repository.
    func restating<Answer>(_ fallback: AppError, _ work: () async throws -> Answer) async throws -> Answer {
        do {
            return try await work()
        } catch let error as AppError {
            throw error.inAGroupChat(fallback: fallback)
        }
    }

    @discardableResult
    func requireCaller() throws -> String {
        guard let callerID = identity.currentUserID else { throw AppError.sessionExpired }
        return callerID
    }

    /// The chat as one of its members reads it: a private room is not there for an outsider, a readable one the
    /// caller is not in refuses them, and a room that is no group chat is forbidden.
    func chat(_ id: String) async throws -> SportGroup {
        let group = try await groups.group(id: id)
        guard group.isMember else { throw AppError.notAMember }
        guard group.isGroupChat else { throw AppError.insufficientRole }
        return group
    }

    /// Each id with the name the caller knows it by. Like the backend, a chat takes only people the caller shares
    /// a group, a room or a game with (the pool); the first one who is not refuses the request whole.
    private func named(_ userIDs: [String]) async throws -> [Counterpart] {
        guard !userIDs.isEmpty else { return [] }
        var seen: Set<String> = []
        let known = try await pool.candidates(excludingGroup: nil, seen: &seen) { _ in false }
        return try userIDs.map { userID in
            guard let name = known.first(where: { $0.userId == userID })?.displayName else {
                throw AppError.overtaken(.personOutOfReach)
            }
            return Counterpart(userId: userID, displayName: name, avatar: MockPhotoStore.fixturePortrait(of: userID))
        }
    }

    private static func areDistinct(_ userIDs: [String], without callerID: String) -> Bool {
        Set(userIDs).count == userIDs.count && !userIDs.contains(callerID)
    }

    private static func row(for person: Counterpart, at joinedAt: Date) -> GroupMember {
        GroupMember(userId: person.userId, displayName: person.displayName, role: .member, joinedAt: joinedAt)
    }
}
#endif
