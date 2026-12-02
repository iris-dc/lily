import Foundation

/// Group chats: the compose sheet, the people picker, the chat's info screen, its invite link sheet and the sheet a
/// link opens. A UI test that reads one mirrors the literal.
nonisolated extension AccessibilityIdentifiers {
    static let chatsNewChat = "chats-new-chat"
    static let newChatName = "new-chat-name"
    static let newChatCreate = "new-chat-create"
    static let newChatCancel = "new-chat-cancel"
    static let newChatStatus = "new-chat-status"
    static let groupChatMore = "group-chat-more"
    static let groupChatOpenChat = "group-chat-open-chat"
    static let groupChatAddPeople = "group-chat-add-people"
    static let groupChatRename = "group-chat-rename"
    static let groupChatLeave = "group-chat-leave"
    static let groupChatDelete = "group-chat-delete"
    static let addPeopleSubmit = "add-people-submit"
    static let addPeopleCancel = "add-people-cancel"
    static let renameChatName = "rename-chat-name"
    static let renameChatSave = "rename-chat-save"
    static let renameChatCancel = "rename-chat-cancel"
    static let groupChatInviteLink = "group-chat-invite-link"
    static let inviteLinkValue = "invite-link-value"
    static let inviteLinkShare = "invite-link-share"
    static let inviteLinkCopy = "invite-link-copy"
    static let inviteLinkReset = "invite-link-reset"
    static let inviteLinkDone = "invite-link-done"
    static let joinChatSubmit = "join-chat-submit"
    static let joinChatClose = "join-chat-close"
    static let joinChatDead = "join-chat-dead"

    static func peoplePick(_ userID: String) -> String {
        "people-pick-\(userID)"
    }
}
