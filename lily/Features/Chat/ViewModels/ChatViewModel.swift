import Foundation
import Observation

/// One open chat room. The room's messages live in the shared `ChatHistoryCache` (the realtime controller writes
/// there too, so this screen never holds a stale copy) and its unsent messages in the shared `ChatOutbox` (so a send
/// that fails after Back is still a failed bubble with Retry on the next open); this owns only what is local to the
/// screen: the draft, the attachments being composed, the roster for live names, the read marker, the content behind
/// the system rows, the history paging and the live subscription.
@Observable
final class ChatViewModel {
    var group: SportGroup
    var draft = MessageDraft()
    /// The pictures picked for the draft, with their uploads.
    let attachments: AttachmentComposerModel
    private(set) var members: [GroupMember] = []
    var isLoadingHistory = false
    /// How many `loadHistory()` runs have ended: the transcript tells a load's last page from a live message by it.
    var historyLoadsFinished = 0
    /// A `loadHistory()` run brought the history in, so the rows are the room's, none included.
    var hasLoadedHistory = false
    /// The last `loadHistory()` failed while the room stays readable, so the empty state offers Try again; cleared by
    /// the next load.
    var historyLoadFailed = false
    /// The older page in flight: the transcript's scroll never asks beside it, a quote tap waits for it.
    var olderPageTask: Task<Bool, Never>?
    /// Set after a 429: the composer stays closed until then.
    var cooldownUntil: Date?
    /// The caller is out of the group or the group is gone; the screen should leave.
    var isGone = false
    var liveTask: Task<Void, Never>?
    /// The app is in the background: nothing here runs at a pace until it is back.
    var isInBackground = false
    /// This screen's hold on the open room; two screens of one room each have their own.
    let openRoomHold = UUID()
    /// The epoch this screen made sure it is subscribed at; epochs only grow, so a newer one is adopted once.
    var subscribedEpoch: Int
    var hasRecordedOpen = false
    /// What Mine said of the room when this screen last looked; a change since is another screen's and is adopted.
    var seenInMine: RoomStanding?
    /// How the room stood when its roster was last read; the roster is asked for again only once that moved.
    @ObservationIgnored private var rosterStanding: RoomStanding?

    let repository: any ChatRepository
    let groups: any GroupRepository
    let systemRows: SystemRowContent
    let pasteboard: any Pasteboard
    let cache: any ChatHistoryCache
    let realtime: RealtimeSessionController
    let catchUp: ChatCatchUp
    let readMarker: ReadMarkerFlusher
    /// Whether the backend takes attachments comes from here.
    let me: MeStore
    let blocks: BlockListStore
    /// The bytes of stored pictures, for the bubbles and the viewer.
    let attachmentLoader: AttachmentLoader
    let identity: any IdentityProvider
    /// Failures reach the shared popup through it.
    let errorCenter: ErrorCenter
    let outbox: ChatOutbox
    let recorder: any InteractionRecorder
    let logger: any Logging
    let now: () -> Date
    /// What the wait before a write's one repeat sleeps through.
    let sleep: Sleep
    let tryAgainDelay: Duration

    init(group: SportGroup,
         repository: any ChatRepository,
         groups: any GroupRepository,
         links: SystemRowLinks,
         pasteboard: any Pasteboard,
         cache: any ChatHistoryCache,
         realtime: RealtimeSessionController,
         catchUp: ChatCatchUp,
         unread: UnreadCenter,
         me: MeStore,
         blocks: BlockListStore,
         attachments: AttachmentComposerModel,
         attachmentLoader: AttachmentLoader,
         identity: any IdentityProvider,
         errorCenter: ErrorCenter,
         outbox: ChatOutbox,
         recorder: any InteractionRecorder,
         logger: any Logging,
         now: @escaping () -> Date = { .now },
         sleep: @escaping Sleep = systemSleep,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.group = group
        self.subscribedEpoch = group.channelEpoch
        self.repository = repository
        self.groups = groups
        self.systemRows = SystemRowContent(links: links, groupID: group.id, logger: logger)
        self.pasteboard = pasteboard
        self.cache = cache
        self.realtime = realtime
        self.catchUp = catchUp
        self.readMarker = ReadMarkerFlusher(groupID: group.id,
                                            repository: repository,
                                            cache: cache,
                                            unread: unread,
                                            logger: logger,
                                            now: now,
                                            sleep: sleep)
        self.me = me
        self.blocks = blocks
        self.attachments = attachments
        self.attachmentLoader = attachmentLoader
        self.identity = identity
        self.errorCenter = errorCenter
        self.outbox = outbox
        self.recorder = recorder
        self.logger = logger
        self.now = now
        self.sleep = sleep
        self.tryAgainDelay = tryAgainDelay
        readMarker.onEpoch = { [weak self] epoch in await self?.adoptEpoch(epoch) }
    }

    /// The room as the cache holds it, for reading; an empty stub while none is cached. Writes go through `mutateRoom`.
    var room: ChatRoomState {
        cache.room(for: group.id) ?? ChatRoomState(groupID: group.id, channelEpoch: group.channelEpoch)
    }

    /// This room's unsent and failed messages, as the shared outbox holds them.
    var pending: [PendingMessage] {
        get { outbox.messages(in: group.id) }
        set { outbox.replace(newValue, in: group.id) }
    }

    /// The senders whose lines `rows` hides, as the caller's block list holds them; the store is observable, so a
    /// block made in any room re-renders this transcript.
    var blockedUserIDs: Set<String> { blocks.blockedUserIDs }

    /// The timeline rows, rebuilt only when their inputs change (`ChatTimeline.Memo`): the transcript's body runs
    /// once a frame while a row arrives, and reading the inputs here still registers the same observations.
    @ObservationIgnored private var timeline = ChatTimeline.Memo()

    var rows: [ChatRow] {
        timeline.rows(for: ChatTimeline.Input(messages: room.messages,
                                              pending: pending,
                                              blockedUserIDs: blockedUserIDs,
                                              members: members,
                                              currentUserID: identity.currentUserID))
    }

    var hasOlder: Bool { room.hasOlder }
    var isCoolingDown: Bool { cooldownUntil.map { $0 > now() } ?? false }
    /// Whole seconds left on the cooldown, for the composer's caption; `nil` when the composer is open.
    var cooldownSeconds: Int? {
        cooldownUntil.map { Int($0.timeIntervalSince(now()).rounded(.up)) }.flatMap { $0 > 0 ? $0 : nil }
    }
    var canSend: Bool { outgoingDraft.isValid && !attachments.isBusy && !isCoolingDown && !isGone }

    /// Subscribe, then history (the first page, or a catch-up from the watermark), then live events and the marker.
    func appear() async {
        guard resumeFromMine() else { return }
        recordOpened()
        let subscription = RoomSubscription(groupID: group.id, epoch: room.channelEpoch)
        // Live events move the cache's epoch, never Mine's row that seeded `subscribedEpoch`; left behind, the
        // catch-up's answer would read as an epoch change and be caught up a second time.
        subscribedEpoch = max(subscribedEpoch, subscription.epoch)
        realtime.setOpenRoom(subscription, heldBy: openRoomHold)
        await realtime.ensureSubscribed(subscription)
        await loadHistory()
        // The screen may have gone (and `cancel()` run) while the page was loading; a live task now would outlive it,
        // and the open room is `cancel()`'s to clear (another screen may hold it by now).
        guard !Task.isCancelled else { return }
        // The caller may have ended the room from another screen while the page was loading; nobody was listening.
        guard !closesAsEndedLocally() else { return }
        // The page found the caller out of the room and `report` dropped it everywhere, the open room included: no
        // live task, marker or roster.
        guard !isGone else { return }
        startLive()
        await readMarker.opened()
        await loadMembers()
    }

    /// Leaving the screen: the live task and the older page in flight end, this screen lets go of the open room (the
    /// next room on an iPad switch may have registered first, and a second screen of this room keeps it open), the
    /// marker is flushed. The rows stay: the controller compacts a room once another one is looked at, so a reader
    /// coming back from a profile finds their place.
    func cancel() async {
        liveTask?.cancel()
        liveTask = nil
        olderPageTask?.cancel()
        realtime.closeRoom(group.id, heldBy: openRoomHold)
        await readMarker.flush()
    }

    func sceneDidEnterBackground() async {
        isInBackground = true
        await readMarker.flush()
    }

    func sceneDidBecomeActive() {
        isInBackground = false
    }

    /// Whether someone is looking at the room through this screen: it is listening and the app is in front.
    var isOnScreen: Bool { liveTask != nil && !isInBackground }

    /// The caller has seen everything on screen (a live line, an own send).
    func noteRead() {
        readMarker.noteRead()
    }

    /// Changes the room as the cache holds it and answers the result, or `nil` when the room is not cached: it was
    /// dropped while a request was in flight (the caller lost the group, or signed out), and a late answer must not
    /// bring it back. `loadNewest` caches the stub a room starts from, so nothing here ever needs to create one.
    @discardableResult
    func mutateRoom(_ change: (inout ChatRoomState) -> Void) -> ChatRoomState? {
        cache.update(groupID: group.id, change)
        return cache.room(for: group.id)
    }

    /// Cancellation stays quiet, and so does a failure in a room the caller ended on this device, which closes the
    /// screen; a room the caller lost access to is dropped everywhere (Mine, cache, dot, subscription), as when a
    /// `member_left` names the caller; everything else reaches the popup.
    func report(_ error: any Error, during step: String) {
        guard !AppError.isCancellation(error), !closesAsEndedLocally() else { return }
        logger.log(AppError.chatLogLevel(for: error), .chat, "\(step) failed in group \(group.id): \(error)")
        if let appError = error as? AppError, appError.endsRoomAccess {
            realtime.removeGroupLocally(group.id, reason: "\(appError)")
            isGone = true
        }
        errorCenter.report(error)
    }

    /// The roster, for the names and photos the rows show. Read on the first appearance, and after that only
    /// when the room's size, epoch or name or the caller's role moved since (someone joined, left or was
    /// removed): coming back from a profile or another tab asks for nothing.
    private func loadMembers() async {
        let standing = RoomStanding(group)
        guard rosterStanding != standing else { return }
        do {
            members = try await groups.members(id: group.id)
            rosterStanding = standing
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.chat, "Roster unavailable for group \(group.id): \(error)")
        }
    }

    private func recordOpened() {
        guard !hasRecordedOpen else { return }
        hasRecordedOpen = true
        recorder.record(.chatOpened(groupID: group.id, at: now()))
    }
}

extension AppError {
    /// A 500 or a lost connection after the backend may already have stored the message.
    var leavesSendOutcomeUnknown: Bool {
        self == .network || self == .messageSendFailed
    }

    /// A 500 or a lost connection after the backend may already have counted the vote (`voteFailed` is the vote
    /// route's fallback for an answer without a known code).
    var leavesVoteOutcomeUnknown: Bool {
        self == .network || self == .voteFailed
    }

    /// A 500 or a lost connection after the backend may already have changed the pins (`pinFailed` is the pin routes'
    /// fallback for an answer without a known code).
    var leavesPinOutcomeUnknown: Bool {
        self == .network || self == .pinFailed
    }

    /// The room is no longer the caller's to read.
    var endsRoomAccess: Bool {
        self == .notAMember || self == .groupNotFound
    }

    /// Refusals a room expects as product states, logged at warning so that error-level lines stay faults; files
    /// the device no longer keeps for an unsent message are such a state too.
    var isChatRefusal: Bool {
        switch self {
        case .rateLimited, .replyTargetNotFound, .tryAgain, .tryAgainLater, .notAMember, .groupNotFound,
             .messageNotFound, .eventNotFound, .pollsNotAllowed, .notAPoll, .pollAnonymous, .notPinnable, .tooManyPins,
             .insufficientRole, .attachmentFilesGone:
            true
        default:
            false
        }
    }

    static func chatLogLevel(for error: any Error) -> LogLevel {
        (error as? AppError)?.isChatRefusal == true ? .warning : .error
    }
}
