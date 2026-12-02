import Foundation

nonisolated extension AppBranding {
    /// Group chats: the compose sheet on Chats, the people picker, and the chat's info screen with its actions.
    enum GroupChats {
        /// What the room is, leading its Chats caption ("Group chat · 6 members").
        static var kind: String { localized("Group chat") }
        /// The compose button and the sheet it opens; short, since a sheet's title sits between two capsules.
        static var newChat: String { localized("New chat") }
        static var namePrompt: String { localized("Chat name") }
        static var create: String { AppBranding.Events.Create.menu }

        /// Under the name: what is still missing, then how many are picked.
        static func pickAtLeast(_ count: Int) -> String {
            localized("Pick at least \(count) people")
        }

        static func picked(_ count: Int) -> String {
            localized("\(count) picked")
        }

        static var emptyTitle: String { localized("Nobody to add yet") }

        /// The info screen: adding people, and the menu with its confirmations.
        static var addPeople: String { localized("Add people") }
        /// The add sheet's title: its own key, since the phrase is too long between two capsules in some languages.
        static var addPeopleTitle: String { localized("Add people (title)") }
        static var add: String { localized("Add") }
        static var rename: String { localized("Rename chat") }
        /// The rename sheet's title, short for the same reason as `newChat`.
        static var renameTitle: String { localized("Rename (title)") }
        static var save: String { AppBranding.Events.Edit.save }
        static var leave: String { localized("Leave chat") }
        static var delete: String { AppBranding.Chat.deleteChat }
        static var report: String { localized("Report chat") }
        static var more: String { localized("Chat actions") }

        /// Asked on the chat's own screen, so it needs no name.
        static var deleteConfirmation: String { localized("Delete this chat for everyone?") }

        static func removeConfirmation(memberName: String) -> String {
            localized("Remove \(memberName) from the chat?")
        }

        /// The form's hints, in the draft's words.
        static func hint(for issue: GroupChatDraft.Issue) -> String {
            let limits = AppConfig.Groups.nameLength
            return switch issue {
            case .nameTooShort: localized("Give the chat a name of at least \(limits.lowerBound) characters")
            case .nameTooLong: Forms.nameTooLong(limit: limits.upperBound)
            case .tooFewPeople: pickAtLeast(AppConfig.GroupChats.pickedRange.lowerBound)
            case .tooManyPeople: localized("A chat holds at most \(AppConfig.GroupChats.memberRange.upperBound) people")
            }
        }
    }
}
