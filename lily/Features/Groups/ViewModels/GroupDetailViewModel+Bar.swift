/// The pinned bar's mount rule, out of the main file, which is at the type-body limit.
extension GroupDetailViewModel {
    /// The pinned bar mounts while it has a button: a join for whoever may ask, the chat, or an action circle
    /// (invite, create). An invite-only group and a member offered none of them get no bar.
    var showsActionBar: Bool {
        switch access {
        case .inviteOnly: false
        case .guest, .canJoin, .full: true
        case .member, .conversation, .room, .groupChat:
            showsOpenChat || access.canInvite(in: group) || access.canCreateEvents(in: group)
        }
    }
}
