import Foundation

/// Group chats boundary: what only a chat has. Reading, leaving, removing a member and deleting go through
/// `GroupRepository`, since a chat is a group on the wire. Every write answers the chat as the server now sees it;
/// failures arrive as `AppError`, ready for the popup.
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
}
