import Foundation

/// The factories of the group chat screens: the compose sheet on Chats, the chat's info screen with its sheets, and
/// the sheet an invite link opens.
extension AppDependencies {
    var groupChatRepository: any GroupChatRepository { groups.repositories.groupChats }

    /// `onCreated` opens the chat; it is in Mine by then, and its room is cached empty, so it opens on its empty
    /// state with no first page to wait for.
    func makeNewGroupChatViewModel(onCreated: @escaping @MainActor (SportGroup) -> Void) -> NewGroupChatViewModel {
        NewGroupChatViewModel(repository: groupChatRepository,
                              groups: groupRepository,
                              identity: identity,
                              store: myGroups,
                              errorCenter: errorCenter,
                              logger: logger,
                              startRoom: { [chatHistory] chat in
                                  chatHistory.startEmpty(groupID: chat.id, channelEpoch: chat.channelEpoch)
                              },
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

    func makeGroupChatInviteLinkViewModel(for chat: SportGroup) -> GroupChatInviteLinkViewModel {
        GroupChatInviteLinkViewModel(chat: chat,
                                     repository: groupChatRepository,
                                     links: groups.heldInviteLinks,
                                     pasteboard: groups.pasteboard,
                                     errorCenter: errorCenter,
                                     logger: logger)
    }

    /// `onJoined` opens the chat; it is in Mine by then. Nothing is asked before the pool confirmed the cached user,
    /// since a link can open the app.
    func makeJoinGroupChatViewModel(for link: GroupChatInviteLink,
                                    onJoined: @escaping @MainActor (SportGroup) -> Void) -> JoinGroupChatViewModel {
        JoinGroupChatViewModel(link: link,
                               repository: groupChatRepository,
                               identity: identity,
                               store: myGroups,
                               errorCenter: errorCenter,
                               logger: logger,
                               confirmSession: { [sessionController] in await sessionController.restore() },
                               onJoined: onJoined)
    }

    /// `-open-url`: the link a debug launch was opened with, handed over as a universal link would be (an invite
    /// link, or a coach's page) and opened once the session check has settled; a value that is no URL is
    /// ignored with a warning, a URL that is neither by the routers.
    func openingLaunchURL(from arguments: [String]) -> AppDependencies {
        if let url = Self.url(following: AppConfig.LaunchArguments.openURL, in: arguments, logger: logger) {
            receiveLink(url)
        }
        return self
    }
}
