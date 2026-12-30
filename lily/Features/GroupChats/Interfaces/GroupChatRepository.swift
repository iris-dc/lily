import Foundation

/// Group chats boundary: what only a chat has. Reading, leaving, removing a member and deleting go through
/// `GroupRepository`, since a chat is a group on the wire. Every write on a chat answers it as the server now sees
/// it, the two link routes a link of it; failures arrive as `AppError`, ready for the popup.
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
    /// A new invite link of the chat, made by this ask: the backend keeps no link to answer again, so two asks
    /// are answered two links, and both join. A chat holds `AppConfig.InviteLinks.maxLivePerChat` at a time; one
    /// more ends the asker's own oldest, else the chat's oldest. Whoever holds a link may join while the chat
    /// has room, so it is never logged.
    func inviteLink(chatID: String) async throws -> URL
    /// Owner only: every link of the chat stops working with this answer, which is the only one that joins from
    /// then on. An answer that was lost is settled by resetting again, never by asking for a link.
    func resetInviteLink(chatID: String) async throws -> URL
    /// What the holder of a link sees before joining. A link that was reset or dropped, or whose chat is gone,
    /// throws `AppError.inviteLinkNotFound`.
    func previewInvite(token: String) async throws -> GroupChatInvitePreview
    /// Puts the caller into the link's chat as a member; one already in it gets the chat as it is, so a repeat is no
    /// error. Throws `AppError.inviteLinkNotFound` for a dead link and `AppError.groupChatFull` when there is no room.
    func join(token: String) async throws -> SportGroup
}
