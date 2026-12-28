import Foundation

/// Group chats from the Laurel backend. Failures arrive as `AppError`, ready for the popup. A chat is a group on the
/// wire, so three of the group table's codes are restated here in a chat's words: an id someone else owns is the
/// chat's creation failure, a chat that cannot take the people (an add, a join by link) is `groupChatFull`, and a
/// `FORBIDDEN` (a rename or a link reset by someone who is not the owner, a room that is no chat) is the route's own
/// failure rather than a line about admins. `USER_NOT_FOUND` (a create or an add naming somebody the caller shares
/// nothing with any more, or an account that is gone) is the person out of reach.
final class RemoteGroupChatRepository: GroupChatRepository {
    private let client: any APIClient

    init(client: any APIClient) {
        self.client = client
    }

    /// `CreateFlow` still looks the id up after the restated failure.
    func create(_ draft: GroupChatDraft) async throws -> SportGroup {
        let request = APIRequest<SportGroup>.post(AppConfig.API.Paths.groupChats, body: CreateGroupChatPayload(draft: draft))
        return try await send(request, failingWith: .groupChatCreationFailed)
    }

    func candidates(chatID: String?) async throws -> [InviteCandidate] {
        let path = chatID.map(AppConfig.API.Paths.groupChatCandidates(id:)) ?? AppConfig.API.Paths.groupChatCandidates
        return try await send(APIRequest<Page<InviteCandidate>>.get(path), failingWith: .groupChatPeopleUnavailable).items
    }

    func add(userIDs: [String], to chatID: String) async throws -> SportGroup {
        let request = APIRequest<SportGroup>.post(AppConfig.API.Paths.groupChatMembers(id: chatID),
                                                  body: AddGroupChatMembersPayload(userIds: userIDs))
        return try await send(request, failingWith: .groupChatUpdateFailed)
    }

    func rename(id: String, to name: String) async throws -> SportGroup {
        let request = APIRequest<SportGroup>.put(AppConfig.API.Paths.groupChat(id: id),
                                                 body: RenameGroupChatPayload(name: name))
        return try await send(request, failingWith: .groupChatUpdateFailed)
    }

    func inviteLink(chatID: String) async throws -> URL {
        let request = APIRequest<GroupChatInviteLinkAnswer>.post(AppConfig.API.Paths.groupChatInviteLink(id: chatID))
        return try await GroupChatInviteLink.handedOut(send(request, failingWith: .inviteLinkUnavailable).url)
    }

    func resetInviteLink(chatID: String) async throws -> URL {
        let request = APIRequest<GroupChatInviteLinkAnswer>.post(AppConfig.API.Paths.groupChatInviteLinkReset(id: chatID))
        return try await GroupChatInviteLink.handedOut(send(request, failingWith: .inviteLinkUnavailable).url)
    }

    /// The token rides in the body, never in the path the client logs.
    func previewInvite(token: String) async throws -> GroupChatInvitePreview {
        let request = APIRequest<GroupChatInvitePreview>.post(AppConfig.API.Paths.groupChatInvitePreview,
                                                              body: GroupChatInviteTokenPayload(token: token))
        return try await send(request, failingWith: .inviteLinkUnavailable)
    }

    func join(token: String) async throws -> SportGroup {
        let request = APIRequest<SportGroup>.post(AppConfig.API.Paths.groupChatInviteJoin,
                                                  body: GroupChatInviteTokenPayload(token: token))
        return try await send(request, failingWith: .inviteLinkUnavailable)
    }

    private func send<Response: Decodable>(_ request: APIRequest<Response>,
                                           failingWith fallback: AppError) async throws -> Response {
        do {
            return try await client.send(request, failingWith: fallback)
        } catch let error as AppError {
            throw error.inAGroupChat(fallback: fallback)
        }
    }
}

nonisolated extension AppError {
    /// The group table's answer as a chat route means it; every other error is itself. The mock answers through it
    /// too, so both repositories refuse in the same words.
    func inAGroupChat(fallback: AppError) -> AppError {
        switch self {
        case .groupCreationFailed, .insufficientRole: fallback
        case .groupFull: .groupChatFull
        default: asInviteRefusal
        }
    }
}
