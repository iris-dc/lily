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
    /// `200` of `POST /api/group-chats/{chatId}/invite-link` and of its `/reset`, Laurel's `GroupChatLinkControllerIt`
    /// sample byte for byte: the chat's link on the API's host, where Laurel writes it, the token in the fragment.
    static let groupChatInviteLink = """
    {"url":"https://api.iskra.red/join#Zm9yLXRlc3RzLW9ubHktMQ"}
    """
    /// The same answer from a backend whose base URL for invite links has moved to the site's host.
    static let groupChatInviteLinkOnTheSite = """
    {"url":"https://iskra.red/join#Zm9yLXRlc3RzLW9ubHktMQ"}
    """
    /// `200` of `POST /api/group-chats/invite-links/preview`, Laurel's sample: the chat's id, name and size and
    /// whether the caller is in it.
    static let groupChatInvitePreview = """
    {"chatId":"7c9e6679-7425-40de-944b-e07fc1f90ae7","name":"Friday padel","memberCount":3,"maxMembers":50,\
    "isMember":false}
    """
    /// `200` of `POST /api/group-chats/invite-links/join`, Laurel's sample: a `Group` of kind `group_chat` with the
    /// caller's `member` membership.
    static let groupChatJoined = """
    {"id":"7c9e6679-7425-40de-944b-e07fc1f90ae7","name":"Friday padel","visibility":"private","ownerName":"Noor",\
    "memberCount":4,"maxMembers":50,"channelEpoch":1,"membersCanCreateEvents":false,"membersCanInvite":true,\
    "createdAt":"2026-09-25T10:00:00Z",\
    "membership":{"role":"member","joinedAt":"2026-09-25T10:00:00Z","hasUnread":false},"kind":"group_chat"}
    """
}

extension GroupChatInviteLink {
    /// A well-formed token no test backend holds, and the link that carries it.
    static let fixtureToken = "Zm9yLXRlc3RzLW9ubHktMQ"

    static func fixture(token: String = fixtureToken) -> GroupChatInviteLink {
        // A fixture's token is well formed by construction.
        GroupChatInviteLink(url: url(carrying: token)!)!
    }
}

extension GroupChatInvitePreview {
    static func fixture(chatId: String = "c",
                        name: String = "Friday padel",
                        memberCount: Int = 3,
                        maxMembers: Int = AppConfig.GroupChats.memberRange.upperBound,
                        isMember: Bool = false) -> GroupChatInvitePreview {
        GroupChatInvitePreview(chatId: chatId, name: name, memberCount: memberCount, maxMembers: maxMembers, isMember: isMember)
    }
}

/// Scriptable `GroupChatRepository`: a create answers `createResult` or, without one, a chat built from the draft; the
/// candidates, an add, a rename and the four invite link calls answer from their results; every call is recorded.
/// `holdsRequests` parks every request until released.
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
    /// The asks' answers, one per call, the last one repeated; the resets' likewise.
    var linkResults: [Result<URL, AppError>] = [.success(FakeGroupChatRepository.link("first"))]
    var resetResults: [Result<URL, AppError>] = [.success(FakeGroupChatRepository.link("second"))]
    /// Every reset's answer from now on.
    var resetResult: Result<URL, AppError> {
        get { resetResults[0] }
        set { resetResults = [newValue] }
    }
    /// The previews' answers, one per call, the last one repeated.
    var previewResults: [Result<GroupChatInvitePreview, AppError>] = [.success(.fixture())]
    var joinResult: Result<SportGroup, AppError> = .success(.groupChatFixture(memberCount: 4))
    /// Thrown instead of a result when set, for errors that are not `AppError` (such as `CancellationError`).
    var thrownError: (any Error)?
    let hold = RequestHold()
    private(set) var createdDrafts: [GroupChatDraft] = []
    private(set) var candidateRequests: [String?] = []
    private(set) var additions: [Addition] = []
    private(set) var renames: [Rename] = []
    private(set) var linkRequests: [String] = []
    private(set) var resetRequests: [String] = []
    private(set) var previewedTokens: [String] = []
    private(set) var joinedTokens: [String] = []

    /// A link whose fragment tells the answers apart; no test parses it.
    static func link(_ name: String) -> URL {
        URL(string: "https://iskra.red/join#\(name)")!
    }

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

    func inviteLink(chatID: String) async throws -> URL {
        linkRequests.append(chatID)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try Self.next(of: &linkResults).get()
    }

    func resetInviteLink(chatID: String) async throws -> URL {
        resetRequests.append(chatID)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try Self.next(of: &resetResults).get()
    }

    func previewInvite(token: String) async throws -> GroupChatInvitePreview {
        previewedTokens.append(token)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try Self.next(of: &previewResults).get()
    }

    func join(token: String) async throws -> SportGroup {
        joinedTokens.append(token)
        try await hold.waitOrThrow()
        if let thrownError { throw thrownError }
        return try joinResult.get()
    }

    /// The first scripted answer, kept when it is the last one.
    private static func next<Answer>(of answers: inout [Answer]) -> Answer {
        answers.count > 1 ? answers.removeFirst() : answers[0]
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

/// A group chat backend reached over a connection that can be gone: while `isOffline`, an ask for a link and a
/// reset fail with `.network` before they reach `backend`, as a request that never left the phone does.
@MainActor
final class UnsteadyGroupChats: GroupChatRepository {
    var isOffline = false
    /// The asks and resets that never left.
    private(set) var refused = 0
    private let backend: any GroupChatRepository

    init(over backend: any GroupChatRepository) {
        self.backend = backend
    }

    func create(_ draft: GroupChatDraft) async throws -> SportGroup { try await backend.create(draft) }
    func candidates(chatID: String?) async throws -> [InviteCandidate] { try await backend.candidates(chatID: chatID) }
    func add(userIDs: [String], to chatID: String) async throws -> SportGroup {
        try await backend.add(userIDs: userIDs, to: chatID)
    }

    func rename(id: String, to name: String) async throws -> SportGroup { try await backend.rename(id: id, to: name) }
    func previewInvite(token: String) async throws -> GroupChatInvitePreview { try await backend.previewInvite(token: token) }
    func join(token: String) async throws -> SportGroup { try await backend.join(token: token) }

    func inviteLink(chatID: String) async throws -> URL {
        try requireConnection()
        return try await backend.inviteLink(chatID: chatID)
    }

    func resetInviteLink(chatID: String) async throws -> URL {
        try requireConnection()
        return try await backend.resetInviteLink(chatID: chatID)
    }

    private func requireConnection() throws {
        guard isOffline else { return }
        refused += 1
        throw AppError.network
    }
}
