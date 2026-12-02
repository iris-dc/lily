import Foundation

/// Group chats boundary: what only a chat has. Reading, leaving, removing a member and deleting go through
/// `GroupRepository`, since a chat is a group on the wire. Every write on a chat answers it as the server now sees
/// it, the two link routes its link; failures arrive as `AppError`, ready for the popup.
protocol GroupChatRepository {
    /// Creates the chat for the caller, who owns it, with the picked people in it at once. Repeating a create with the
    /// same `GroupChatDraft.clientId` answers the same chat instead of a second one; the same id with another name or
    /// other people throws `AppError.createIdReused`.
    func create(_ draft: GroupChatDraft) async throws -> SportGroup
    /// The people the caller may pick, by name: everyone they share a group, a room or a game with for a new chat
    /// (`nil`), the same minus its members for the chat named.
    func candidates(chatID: String?) async throws -> [InviteCandidate]
    /// Puts people into a chat the caller is in; ids already in it are skipped, so a repeat answers the same chat.
    func add(userIDs: [String], to chatID: String) async throws -> SportGroup
    /// Owner only.
    func rename(id: String, to name: String) async throws -> SportGroup
    /// The chat's one invite link, made the first time a member asks; whoever holds it may join while the chat has
    /// room, so it is never logged.
    func inviteLink(chatID: String) async throws -> URL
    /// Owner only: the old link stops working with this answer, which is the new one.
    func resetInviteLink(chatID: String) async throws -> URL
    /// What the holder of a link sees before joining. A link that was reset or whose chat is gone throws
    /// `AppError.inviteLinkNotFound`.
    func previewInvite(token: String) async throws -> GroupChatInvitePreview
    /// Puts the caller into the link's chat as a member; one already in it gets the chat as it is, so a repeat is no
    /// error. Throws `AppError.inviteLinkNotFound` for a dead link and `AppError.groupChatFull` when there is no room.
    func join(token: String) async throws -> SportGroup
}
