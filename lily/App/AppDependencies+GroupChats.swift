import Foundation

/// The factories of the group chat screens: the compose sheet on Chats, the chat's info screen and its two sheets.
extension AppDependencies {
    var groupChatRepository: any GroupChatRepository { groups.repositories.groupChats }

    /// `onCreated` opens the chat; it is in Mine by then.
    func makeNewGroupChatViewModel(onCreated: @escaping @MainActor (SportGroup) -> Void) -> NewGroupChatViewModel {
        NewGroupChatViewModel(repository: groupChatRepository,
                              groups: groupRepository,
                              identity: identity,
                              store: myGroups,
                              errorCenter: errorCenter,
                              logger: logger,
                              onCreated: onCreated)
    }

    /// The chat's info screen; the realtime controller ends the room everywhere once the caller is out of it.
    func makeGroupChatInfoViewModel(for chat: SportGroup, context: GroupDetailContext) -> GroupChatInfoViewModel {
        GroupChatInfoViewModel(detail: makeGroupDetailViewModel(for: chat, context: context), rooms: realtime)
    }

    func makeAddGroupChatPeopleViewModel(for chat: SportGroup,
                                         onChange: @escaping @MainActor (SportGroup) -> Void) -> AddGroupChatPeopleViewModel {
        AddGroupChatPeopleViewModel(chat: chat,
                                    repository: groupChatRepository,
                                    groups: groupRepository,
                                    errorCenter: errorCenter,
                                    logger: logger,
                                    onChange: onChange)
    }

    func makeRenameGroupChatViewModel(for chat: SportGroup,
                                      onChange: @escaping @MainActor (SportGroup) -> Void) -> RenameGroupChatViewModel {
        RenameGroupChatViewModel(chat: chat,
                                 repository: groupChatRepository,
                                 errorCenter: errorCenter,
                                 logger: logger,
                                 onChange: onChange)
    }
}
