import Foundation

#if DEBUG
/// The invite links of the mock's chats, by the backend's rules. Every ask of a member makes a new link and
/// answers it; none is answered twice. A chat holds `AppConfig.InviteLinks.maxLivePerChat` links at a time: one
/// more ends the asker's own, oldest first, and the chat's oldest only for what the asker's own do not cover.
/// The owner's reset ends them all, whoever asked for them, and answers the only one that joins from then on.
/// A token finds its chat only while the chat is live and still holds it (unknown, reset, dropped and deleted
/// are one answer); the preview names the chat's size and nobody in it. A join by someone already in answers
/// the chat as it is, a chat without room refuses, and anyone else becomes a member, read up to the room's
/// latest line. The backend's allowance for asks is not kept here. Log lines carry chat and user ids, never a
/// token.
extension MockGroupChatRepository {
    func inviteLink(chatID: String) async throws -> URL {
        try await restating(.inviteLinkUnavailable) {
            let callerID = try requireCaller()
            let chat = try await chat(chatID)
            var live = inviteLinks[chat.id] ?? []
            // Room for the new link: the asker's own go first, oldest first, then the chat's oldest.
            while live.count >= AppConfig.InviteLinks.maxLivePerChat {
                live.remove(at: live.firstIndex { $0.askedBy == callerID } ?? 0)
            }
            let link = MockInviteLink(token: Self.newToken(), askedBy: callerID)
            inviteLinks[chat.id] = live + [link]
            logger.debug(.groups, "Mock invite link of group chat \(chat.id) made for \(callerID): \(live.count + 1) live")
            return try Self.link(carrying: link.token)
        }
    }

    func resetInviteLink(chatID: String) async throws -> URL {
        try await restating(.inviteLinkUnavailable) {
            let callerID = try requireCaller()
            let chat = try await chat(chatID)
            guard chat.role == .owner else { throw AppError.insufficientRole }
            let link = MockInviteLink(token: Self.newToken(), askedBy: callerID)
            inviteLinks[chat.id] = [link]
            logger.info(.groups, "Mock invite links of group chat \(chat.id) reset")
            return try Self.link(carrying: link.token)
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

    /// The live chat one of whose live links carries this token. Another shape is the backend's 400, the route's
    /// own failure; a well-formed token no live chat holds is the dead link.
    private func chat(holding token: String) throws -> SportGroup {
        guard GroupChatInviteLink.isToken(token) else { throw AppError.inviteLinkUnavailable }
        let holder = inviteLinks.first { $0.value.contains { $0.token == token } }
        guard let chatID = holder?.key, let chat = groups.find(chatID) else { throw AppError.inviteLinkNotFound }
        return chat
    }

    /// A new random token, shaped as the backend's.
    private static func newToken() -> String {
        let bytes = (0..<MockGroupChatFixtures.inviteTokenBytes).map { _ in UInt8.random(in: .min ... .max) }
        return Data(bytes).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func link(carrying token: String) throws -> URL {
        guard let url = GroupChatInviteLink.url(carrying: token) else { throw AppError.inviteLinkUnavailable }
        return url
    }
}
#endif
