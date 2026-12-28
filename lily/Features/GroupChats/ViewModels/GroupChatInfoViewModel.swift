import Foundation
import Observation

/// A group chat's info screen. The chat is a group on the wire, so reading it, leaving, deleting, keeping Mine in
/// step and ending the room everywhere once the caller is out of it are the group detail's (`detail`); this adds
/// what only a chat has: which of its actions the caller is offered, and closing the screen with the chat.
@Observable
final class GroupChatInfoViewModel {
    let detail: GroupDetailViewModel
    /// The caller left or deleted the chat here; the screen closes.
    private(set) var hasEnded = false

    private let rooms: any RoomEnding

    init(detail: GroupDetailViewModel, rooms: any RoomEnding) {
        self.detail = detail
        self.rooms = rooms
    }

    var chat: SportGroup { detail.group }
    var access: GroupAccess { detail.access }

    /// Every member adds people while the chat has room.
    var canAddPeople: Bool { access.canAddPeople && !chat.isFull }
    /// Whoever may add people may hand out the chat's invite link: one rule for bringing someone in.
    var canShareInviteLink: Bool { access.canAddPeople }
    var canRename: Bool { access.canEdit }
    var canLeave: Bool { access.canLeave }
    var canDelete: Bool { access.canDelete }
    var canReport: Bool { detail.canReport }

    var showsMenu: Bool { detail.showsMenu }

    func leave() async {
        await detail.leave()
        closeIfOut()
    }

    func delete() async {
        await detail.delete()
        closeIfOut()
    }

    /// The chat as a sheet or the roster just changed it (people added, a rename, a removal). An answer that arrives
    /// after the chat ended (a removal still out when the delete landed) must not put it back in Mine.
    func accept(_ updated: SportGroup) {
        guard !hasEnded, !detail.isGone else { return }
        detail.accept(updated)
    }

    /// Mine moved under the open screen: the chat follows it (read again when Mine dropped it), and a chat the
    /// caller ended from a screen pushed over this one, or was taken out of, closes this one too.
    func followStore() async {
        await detail.followStore()
        if rooms.hasEndedLocally(chat.id) { hasEnded = true }
    }

    /// Once the write settled with the caller out (the answered chat carries no membership, or it is gone), the
    /// detail has ended the room everywhere and this screen closes. An answer dropped for a previous caller
    /// settles nothing.
    private func closeIfOut() {
        guard !hasEnded, detail.isGone || !chat.isMember else { return }
        hasEnded = true
    }
}
