import Foundation

#if DEBUG
/// The invite links of the mock's chats, by the backend's rules. A chat has one link, made the first time a member
/// asks for it; the owner resets it, and the old token is dead from that answer on. A token finds its chat only while
/// the chat is live and still holds it (unknown, reset and deleted are one answer); the preview names the chat's size
/// and nobody in it. A join by someone already in answers the chat as it is, a chat without room refuses, and anyone
/// else becomes a member, read up to the room's latest line. Log lines carry chat and user ids, never a token.
extension MockGroupChatRepository {
    func inviteLink(chatID: String) async throws -> URL {
        try await restating(.inviteLinkUnavailable) {
            try requireCaller()
            let chat = try await chat(chatID)
            let token = inviteTokens[chat.id] ?? issueToken(for: chat.id)
            logger.debug(.groups, "Mock invite link of group chat \(chat.id) served")
            return try Self.link(carrying: token)
        }
    }

    func resetInviteLink(chatID: String) async throws -> URL {
        try await restating(.inviteLinkUnavailable) {
            try requireCaller()
            let chat = try await chat(chatID)
            guard chat.role == .owner else { throw AppError.insufficientRole }
            let token = issueToken(for: chat.id)
            logger.info(.groups, "Mock invite link of group chat \(chat.id) reset")
            return try Self.link(carrying: token)
        }
    }

    func previewInvite(token: String) async throws -> GroupChatInvitePreview {
        try requireCaller()
        let chat = try chat(holding: token)
        logger.debug(.groups, "Mock invite preview served for group chat \(chat.id)")
        return GroupChatInvitePreview(chatId: chat.id,
                                      name: chat.name,
                                      memberCount: chat.memberCount,
                                      maxMembers: chat.maxMembers,
                                      isMember: chat.isMember)
    }

    func join(token: String) async throws -> SportGroup {
        try await restating(.inviteLinkUnavailable) {
            let callerID = try requireCaller()
            let chat = try chat(holding: token)
            guard !chat.isMember else { return chat }
            guard !chat.isFull else { throw AppError.groupFull }
            logger.info(.groups, "Mock group chat \(chat.id) joined by link by \(callerID)")
            return groups.store(chat.updatingMembership(groups.membershipOnJoin(of: chat), memberCount: chat.memberCount + 1))
        }
    }

    /// The live chat whose current token this is. Another shape is the backend's 400, the route's own failure; a
    /// well-formed token no live chat holds is the dead link.
    private func chat(holding token: String) throws -> SportGroup {
        guard GroupChatInviteLink.isToken(token) else { throw AppError.inviteLinkUnavailable }
        guard let chatID = inviteTokens.first(where: { $0.value == token })?.key, let chat = groups.find(chatID) else {
            throw AppError.inviteLinkNotFound
        }
        return chat
    }

    /// A new random token for the chat, in place of any it had.
    private func issueToken(for chatID: String) -> String {
        let bytes = (0..<MockGroupChatFixtures.inviteTokenBytes).map { _ in UInt8.random(in: .min ... .max) }
        let token = Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        inviteTokens[chatID] = token
        return token
    }

    private static func link(carrying token: String) throws -> URL {
        guard let url = GroupChatInviteLink.url(carrying: token) else { throw AppError.inviteLinkUnavailable }
        return url
    }
}
#endif
