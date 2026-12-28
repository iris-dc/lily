import Foundation

/// Opens the chat behind an event or a tournament: the room is a group under the surface's id, fetched for the chat,
/// placed in Mine when the caller is a member and Mine lacks it (the by-user index may still miss a room just
/// entered, and the Chats tab lists only rooms Mine holds; a held copy is never replaced and no change is recorded —
/// opening a chat is a read) and handed back for the caller to push in place. A room that answers after the caller's
/// session is nobody's here: Mine is by then the next person's, so nothing is placed and nothing handed back.
struct RoomChatOpener {
    let groupRepository: any GroupRepository
    let myGroups: MyGroupsStore
    let places: any PlaceKeeping

    /// `group(id:)` answers `.groupNotFound` both for a room the backend does not hold and for a private room the
    /// caller is not in; either way the popup must name the surface's chat, never a missing group, so the caller's
    /// error replaces it. Every other failure keeps its own copy. `nil` for a room that is no longer the caller's
    /// to open.
    func room(id: String, whenUnavailable unavailable: AppError) async throws -> SportGroup? {
        let asked = places.stand()
        let room: SportGroup
        do {
            room = try await groupRepository.group(id: id)
        } catch AppError.groupNotFound {
            throw unavailable
        }
        guard places.isStillCaller(at: asked, orDrop: "Room \(id)") else { return nil }
        if room.isMember && !myGroups.groups.contains(where: { $0.id == room.id }) {
            myGroups.add(room)
        }
        return room
    }

    /// Whether the room holds the caller, as the backend answers it: a public room without a membership and a
    /// private room that is not there for them both say no. A read alone: nothing is placed in Mine. Where a
    /// room is left and entered on its own (a tournament's, past registration), this is the one authority; Mine
    /// is a bounded listing, so its silence proves nothing.
    func isMember(ofRoom id: String) async throws -> Bool {
        do {
            return try await groupRepository.group(id: id).isMember
        } catch AppError.groupNotFound {
            return false
        }
    }
}
