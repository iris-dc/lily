import Foundation
import Observation

/// A group chat's info screen. The chat is a group on the wire, so reading it, leaving, deleting and keeping Mine in
/// step are the group detail's (`detail`); this adds what only a chat has: which of its actions the caller is
/// offered, and ending the room everywhere, an open chat included, the moment the caller is out of it.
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
        endIfOut()
    }

    func delete() async {
        await detail.delete()
        endIfOut()
    }

    /// The chat as a sheet or the roster just changed it (people added, a rename, a removal). An answer that arrives
    /// after the chat ended (a removal still out when the delete landed) must not put it back in Mine.
    func accept(_ updated: SportGroup) {
        guard !hasEnded, !detail.isGone else { return }
        detail.accept(updated)
    }

    /// Mine moved under the open screen: the chat follows it, and a chat the caller ended from a screen pushed over
    /// this one closes this one too.
    func refreshFromStore() {
        detail.refreshFromStore()
        if rooms.hasEndedLocally(chat.id) { hasEnded = true }
    }

    /// Once the write settled with the caller out (the answered chat carries no membership, or it is gone): the room
    /// leaves Mine, the cache and the subscriptions at once and the chat under this screen closes on its way back,
    /// with or without a connection to echo it. An answer dropped for a previous caller settles nothing.
    private func endIfOut() {
        guard !hasEnded, detail.isGone || !chat.isMember else { return }
        hasEnded = true
        rooms.endRoomLocally(chat.id, reason: "left or deleted on this device")
    }
}
