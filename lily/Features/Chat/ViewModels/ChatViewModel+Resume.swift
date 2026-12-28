import Foundation

/// What of a room changes while another screen covers the chat: the room's info screen renames it and adds or
/// removes people, and an owner elsewhere may have changed what the caller is in it, which decides whether
/// Delete and Pin are theirs to offer.
nonisolated struct RoomStanding: Equatable, Sendable {
    let name: String
    let memberCount: Int
    let channelEpoch: Int
    let role: MemberRole?

    init(_ group: SportGroup) {
        name = group.name
        memberCount = group.memberCount
        channelEpoch = group.channelEpoch
        role = group.role
    }
}

/// Coming back on screen after another screen covered this one (the room's info, a profile). The live task was not
/// listening meanwhile, so what happened to the room is read where it was recorded.
extension ChatViewModel {
    /// False when the caller ended the room on this device meanwhile: the screen leaves without asking the backend
    /// for a room that is no longer theirs. Otherwise the room as Mine holds it is adopted when its name, size,
    /// epoch or the caller's role there changed since this screen last looked; a copy that only moved with a
    /// message is left alone, since this screen's own count may be the fresher one.
    func resumeFromMine() -> Bool {
        guard !closesAsEndedLocally() else { return false }
        let stored = realtime.roomInMine(group.id)
        let standing = stored.map(RoomStanding.init)
        if let stored, let seenInMine, standing != seenInMine {
            group = stored
        }
        seenInMine = standing
        return true
    }

    /// True, with the screen closing, when the caller ended the room on this device. Asked again after a page and
    /// before a popup: a leave confirmed on the info screen may answer while this screen is already loading.
    func closesAsEndedLocally() -> Bool {
        guard realtime.hasEndedLocally(group.id) else { return false }
        logger.info(.chat, "Group \(group.id) was ended on this device; the chat closes")
        isGone = true
        return true
    }

    /// A live event just made this screen's copy the fresher one, so what Mine holds now is no news on the way back.
    func noteMineSeen() {
        seenInMine = realtime.roomInMine(group.id).map(RoomStanding.init)
    }
}
