import Foundation

/// The collaborators of chat attachments, held as one value so `GroupDependencies` gains a single stored property: the
/// bytes on disk (keyed by id; the loader fills it, the composer seeds it with what was just sent), the loader over
/// the data layer's session, the uploader and preparer the data layer chose (bucket or mock, pickers or the
/// bundled photo), and the folder the preparer writes the unsent files to, as the data layer names it.
struct AttachmentDependencies {
    let cache: DiskAttachmentCache
    let loader: AttachmentLoader
    let uploader: any AttachmentUploader
    let preparer: any MediaPreparer
    let unsentFiles: UnsentFiles

    init(repositories: GroupRepositories, logger: any Logging) {
        let cache = DiskAttachmentCache(logger: logger)
        self.cache = cache
        unsentFiles = UnsentFiles(directory: repositories.unsentDirectory, logger: logger)
        loader = AttachmentLoader(repository: repositories.chat,
                                  cache: cache,
                                  session: repositories.attachmentSession,
                                  logger: logger)
        uploader = repositories.attachmentUploader
        preparer = repositories.mediaPreparer
    }
}

extension AppDependencies {
    var chatRepository: any ChatRepository { groups.repositories.chat }
    var chatHistory: InMemoryChatHistoryCache { groups.chatHistory }
    var outbox: ChatOutbox { groups.outbox }
    var unsentFiles: UnsentFiles { groups.attachments.unsentFiles }
    var unreadCenter: UnreadCenter { groups.unreadCenter }
    var realtime: RealtimeSessionController { groups.realtime }
    /// For a screen that shows a room's live state without being its chat.
    var roomWatching: any RoomWatching { groups.realtime }

    /// The `-realtime-endpoint` value when it is a URL with a scheme and a host; `nil` leaves discovery to `GET /api/me`.
    static func realtimeEndpoint(from arguments: [String], logger: any Logging) -> URL? {
        guard let url = url(following: AppConfig.LaunchArguments.realtimeEndpoint, in: arguments, logger: logger) else {
            return nil
        }
        logger.info(.chat, "Realtime endpoint overridden by launch argument")
        return url
    }

    /// Mine changed (a load, a join, a leave): the room subscriptions follow it.
    func myGroupsDidChange() {
        realtime.syncRooms()
    }

    /// Mine was loaded: the unread set merges the snapshot, bar the room on screen, which is being read. A local
    /// change never drives it (see `MyGroupsStore.loadVersion`).
    func myGroupsDidLoad() {
        unreadCenter.apply(groups: myGroups.groups, openRoomID: realtime.openRoom?.groupID)
    }

    func makeChatViewModel(for group: SportGroup) -> ChatViewModel {
        ChatViewModel(group: group,
                      repository: chatRepository,
                      groups: groupRepository,
                      links: SystemRowLinks(events: eventRepository,
                                            tournaments: tournamentRepository,
                                            eventChanges: eventChanges,
                                            tournamentChanges: tournamentChanges,
                                            coachChanges: coachChanges),
                      pasteboard: groups.pasteboard,
                      cache: chatHistory,
                      realtime: realtime,
                      catchUp: groups.catchUp,
                      unread: unreadCenter,
                      me: me,
                      blocks: groups.blocks,
                      attachments: makeAttachmentComposer(for: group),
                      attachmentLoader: groups.attachments.loader,
                      identity: identity,
                      errorCenter: errorCenter,
                      outbox: outbox,
                      recorder: interactionRecorder,
                      logger: logger)
    }

    /// The pictures picked for one room's composer; its uploads go through the room's repository and the shared uploader.
    func makeAttachmentComposer(for group: SportGroup) -> AttachmentComposerModel {
        AttachmentComposerModel(groupID: group.id,
                                caps: .caps(for: group),
                                repository: chatRepository,
                                uploader: groups.attachments.uploader,
                                preparer: groups.attachments.preparer,
                                cache: groups.attachments.cache,
                                errorCenter: errorCenter,
                                logger: logger)
    }

    /// Warms the Chats list's top rooms with their first pages, so they open on their rows instead of an empty page;
    /// the list's load task calls it after Mine, and `ChatCatchUp` holds the budget and debounce rules.
    func preloadTopRooms() async {
        await groups.catchUp.preloadRooms(myGroups.groups,
                                          limit: AppConfig.Chat.preloadedRoomCount,
                                          maxConcurrent: AppConfig.Chat.maxConcurrentCatchUps)
    }

    /// Clears a room for the caller alone; a Chats row's context menu goes through it.
    func makeChatHistoryClearer() -> ChatHistoryClearer {
        ChatHistoryClearer(repository: chatRepository,
                           cache: chatHistory,
                           outbox: outbox,
                           realtime: realtime,
                           unread: unreadCenter,
                           errorCenter: errorCenter,
                           logger: logger)
    }
}
