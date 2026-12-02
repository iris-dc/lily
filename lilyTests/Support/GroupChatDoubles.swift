import Foundation
@testable import lily

extension SportGroup {
    /// A group chat as the backend shapes one: private, 50 at most, hosting nothing, its people added by any member;
    /// `role` is the caller's row.
    static func groupChatFixture(id: String = "c",
                                 name: String = "Friday padel",
                                 memberCount: Int = 4,
                                 role: MemberRole? = .member) -> SportGroup {
        fixture(id: id,
                name: name,
                visibility: .private,
                memberCount: memberCount,
                maxMembers: AppConfig.GroupChats.memberRange.upperBound,
                membersCanCreateEvents: false,
                membersCanInvite: true,
                role: role,
                kind: .groupChat)
    }
}

extension GroupChatDraft {
    /// A draft that passes validation: a name and two people.
    static func fixture(clientId: String = "3f2504e0-4f89-11d3-9a0c-0305e82c3301",
                        name: String = "Friday padel",
                        memberIDs: [String] = ["u-2", "u-3"]) -> GroupChatDraft {
        GroupChatDraft(clientId: clientId, name: name, memberIDs: memberIDs)
    }
}

extension ContractSamples {
    /// `200` of `POST /api/group-chats`, Laurel's `GroupChatControllerIt` sample: a `Group` of kind `group_chat` with
    /// the caller's `owner` membership.
    static let groupChat = """
    {"id":"7c9e6679-7425-40de-944b-e07fc1f90ae7","name":"Friday padel","visibility":"private","ownerName":"Marta",\
    "memberCount":3,"maxMembers":50,"channelEpoch":1,"membersCanCreateEvents":false,"membersCanInvite":true,\
    "createdAt":"2026-09-25T10:00:00Z",\
    "membership":{"role":"owner","joinedAt":"2026-09-25T10:00:00Z","hasUnread":false},"kind":"group_chat"}
    """
    /// `200` of both candidates routes, Laurel's sample: one person known through a group, one through a game.
    static let groupChatCandidates = """
    {"items":[{"userId":"sub-2","displayName":"Noor","via":"group","viaName":"Kreuzberg Kickers","isInvited":false},\
    {"userId":"sub-3","displayName":"Tom","via":"event","viaName":"Padel after work","isInvited":false}]}
    """
}

/// Scriptable `GroupChatRepository`: a create answers `createResult` or, without one, a chat built from the draft; the
/// candidates, an add and a rename answer from their results; every call is recorded. `holdsRequests` parks every
/// request until released.
@MainActor
final class FakeGroupChatRepository: GroupChatRepository, HoldsRequests {
    struct Addition: Equatable {
        let chatID: String
        let userIDs: [String]
    }

    struct Rename: Equatable {
        let id: String
        let name: String
    }

    /// Answered instead of a chat built from the draft when set.
    var createResult: Result<SportGroup, AppError>?
    /// Thrown by the next creates, one each, before `createResult` is consulted: a `.tryAgain` that a repeat gets past.
    var transientCreateErrors: [AppError] = []
    var candidatesResult: Result<[InviteCandidate], AppError> = .success([])
    var addResult: Result<SportGroup, AppError> = .success(.groupChatFixture(memberCount: 5))
    /// Answered instead of the fixture under the new name when set.
    var renameResult: Result<SportGroup, AppError>?
    /// Thrown instead of a result when set, for errors that are not `AppError` (such as `CancellationError`).
    var thrownError: (any Error)?
    let hold = RequestHold()
    private(set) var createdDrafts: [GroupChatDraft] = []
    private(set) var candidateRequests: [String?] = []
    private(set) var additions: [Addition] = []
    private(set) var renames: [Rename] = []

    func create(_ draft: GroupChatDraft) async throws -> SportGroup {
        createdDrafts.append(draft)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        if !transientCreateErrors.isEmpty { throw transientCreateErrors.removeFirst() }
        if let createResult { return try createResult.get() }
        return .groupChatFixture(id: draft.clientId,
                                 name: draft.trimmedName,
                                 memberCount: draft.memberIDs.count + 1,
                                 role: .owner)
    }

    func candidates(chatID: String?) async throws -> [InviteCandidate] {
        candidateRequests.append(chatID)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try candidatesResult.get()
    }

    func add(userIDs: [String], to chatID: String) async throws -> SportGroup {
        additions.append(Addition(chatID: chatID, userIDs: userIDs))
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try addResult.get()
    }

    func rename(id: String, to name: String) async throws -> SportGroup {
        renames.append(Rename(id: id, name: name))
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        if let renameResult { return try renameResult.get() }
        return .groupChatFixture(id: id, name: name, role: .owner)
    }
}

/// Records the rooms ended on this device, and answers for them afterwards.
@MainActor
final class SpyRoomEnding: RoomEnding {
    private(set) var endedRoomIDs: [String] = []

    func endRoomLocally(_ groupID: String, reason: String) {
        endedRoomIDs.append(groupID)
    }

    func hasEndedLocally(_ groupID: String) -> Bool {
        endedRoomIDs.contains(groupID)
    }
}
