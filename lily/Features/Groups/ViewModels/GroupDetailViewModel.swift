import Foundation
import Observation

/// Owns the group shown on the detail screen and the join, leave and delete actions on it. The server's answer
/// replaces the group here and in Mine through `MyGroupsStore`, whose write bumps `groupChanges`, which the lists
/// behind reload on. A caller found out of a group they were in (they left or deleted it here, or a read found
/// them removed) has its room ended on this device, so a chat under this screen closes without asking for it.
/// The group is read again on the reader's pull and when Mine drops it (`GroupDetailViewModel+Refresh.swift`).
@Observable
final class GroupDetailViewModel {
    private(set) var group: SportGroup
    let context: GroupDetailContext
    private(set) var isBusy = false
    /// The caller is out of the group and cannot see it any more (left a private group, or it was deleted).
    private(set) var isGone = false
    /// The group whose chat the view pushes on its own stack; SwiftUI clears it when the reader comes back.
    var openedChat: SportGroup?

    let repository: any GroupRepository
    let identity: any IdentityProvider
    let store: MyGroupsStore
    private let rooms: any RoomEnding
    private let errorCenter: ErrorCenter
    private let recorder: any InteractionRecorder
    let logger: any Logging
    private let tryAgainDelay: Duration
    private let now: () -> Date
    private var hasRecordedView = false
    /// Where Mine stood (loads answered, changes written) when the detail last looked, so a store that has not moved
    /// since never replaces the group here.
    private var storeMark: (loads: Int, changes: Int)

    /// What the user asked for; an unknown outcome is settled by whether a fresh group shows it.
    private enum Intent {
        case join, leave, delete

        var name: String {
            switch self {
            case .join: "Join"
            case .leave: "Leave"
            case .delete: "Delete"
            }
        }
    }

    init(group: SportGroup,
         context: GroupDetailContext,
         repository: any GroupRepository,
         identity: any IdentityProvider,
         store: MyGroupsStore,
         rooms: any RoomEnding,
         errorCenter: ErrorCenter,
         recorder: any InteractionRecorder,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now }) {
        self.group = group
        self.context = context
        self.repository = repository
        self.identity = identity
        self.store = store
        self.rooms = rooms
        self.errorCenter = errorCenter
        self.recorder = recorder
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
        self.now = now
        storeMark = (store.loadVersion, store.changesVersion)
    }

    var access: GroupAccess {
        GroupAccess(group: group, userID: identity.currentUserID)
    }

    /// Members, and every signed-in caller of a public group; guests never.
    var showsRoster: Bool {
        access.canSeeMembers(in: group)
    }

    /// Members get "Open chat", except from the chat itself (the path would cycle) and while chat is switched off.
    var showsOpenChat: Bool {
        access.canChat && context == .standalone && AppConfig.FeatureFlags.chat
    }

    var canReport: Bool {
        access.canReport(in: group)
    }

    var reportTarget: ReportTarget {
        .group(id: group.id)
    }

    /// The toolbar menu shows while it has an item: edit, leave or delete for whoever may, and "Report group" (alone
    /// for a signed-in reader of a public group).
    var showsMenu: Bool {
        access.canEdit || access.canLeave || access.canDelete || canReport
    }

    /// One view per screen instance, however often the view's task restarts.
    func recordViewed() {
        guard !hasRecordedView else { return }
        hasRecordedView = true
        recorder.record(.groupViewed(group, at: now()))
    }

    /// The chat is pushed on the stack the detail is on, so Back returns here, never to the Chats root (the profile's
    /// rule). A member's detail reached outside Mine (Discover) puts the group into Mine, so the Chats tab lists the
    /// room; one Mine already holds is left alone, so no sibling list reloads.
    func openChat() {
        guard showsOpenChat else { return }
        if !store.groups.contains(where: { $0.id == group.id }) {
            store.add(group)
        }
        openedChat = group
    }

    func join() async {
        await update(.join) { try await repository.join(id: group.id) }
    }

    func leave() async {
        await update(.leave) { try await repository.leave(id: group.id) }
    }

    func delete() async {
        await update(.delete) { try await repository.delete(id: group.id) }
    }

    /// The group as a sibling screen just changed it (the roster removing a member, the edit sheet saving): shown
    /// here and written to Mine exactly like the detail's own writes.
    func accept(_ updated: SportGroup) {
        apply(updated)
    }

    /// Mine moved since the detail last looked (a reload, a live update, a sibling's write): the group as Mine now has it
    /// replaces the copy here. A group Mine does not hold (a non-member's public group) keeps its copy, and a group pushed
    /// fresher than Mine's copy is not replaced on appearance, because the store has not moved since. Answers whether
    /// the copy is owed a read: a loaded Mine no longer holds a group this copy calls the caller's.
    @discardableResult
    func refreshFromStore() -> Bool {
        let mark = (loads: store.loadVersion, changes: store.changesVersion)
        guard mark != storeMark, !isGone else { return false }
        storeMark = mark
        guard let stored = store.groups.first(where: { $0.id == group.id }) else {
            return group.isMember && store.hasLoaded && !store.isLoading
        }
        group = stored
        return false
    }

    /// One change at a time; `TRY_AGAIN` is repeated once. A refusal is shown after the group on screen was brought
    /// up to date, so the popup and the buttons agree. A failure that leaves the outcome unknown is shown only when
    /// the refetched group does not already show what was asked for: the backend commits before it answers. An answer
    /// for a caller who signed out or changed meanwhile is dropped, nothing written or shown.
    private func update(_ intent: Intent, _ change: () async throws -> SportGroup) async {
        guard !isBusy else { return }
        guard let caller = identity.currentUserID else {
            logger.debug(.groups, "\(intent.name) ignored for a guest")
            return
        }
        isBusy = true
        defer { isBusy = false }
        let wasMember = group.isMember
        do {
            let updated = try await LostRace.attemptTwice(delay: tryAgainDelay,
                                                          logger: logger,
                                                          category: .groups,
                                                          retrying: "\(intent.name) for group \(group.id)",
                                                          change)
            guard identity.isStillCaller(caller, orDrop: "\(intent.name) answer", logger: logger) else { return }
            apply(updated)
            // A private group is not there for somebody outside it: every read from this screen would now be
            // refused, so the leave closes it.
            if intent == .leave, updated.isCommunity, !updated.isPublic { isGone = true }
            endRoomIfOut(wasMember: wasMember)
            logSuccess(intent, updated)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            guard identity.isStillCaller(caller, orDrop: "\(intent.name) failure", logger: logger) else { return }
            logFailure(intent, error)
            let hasLanded = await landed(intent, despite: error, for: caller)
            endRoomIfOut(wasMember: wasMember)
            if hasLanded {
                logger.info(.groups, "\(intent.name) landed for group \(group.id) despite \(error); nothing to report")
                return
            }
            guard identity.isStillCaller(caller, orDrop: "\(intent.name) failure", logger: logger) else { return }
            errorCenter.report(error)
        }
    }

    /// Refetches when the outcome is worth another look and answers whether the fresh state already shows the intent.
    /// Refusals are never skipped, except `NOT_A_MEMBER` on a leave: the caller is out, which is what they asked.
    private func landed(_ intent: Intent, despite error: any Error, for caller: String) async -> Bool {
        guard let appError = error as? AppError, appError.needsGroupRefresh else { return false }
        let fresh = await readAgain("after \(appError)", as: "\(intent.name) refetch", for: caller)
        guard appError.leavesOutcomeUnknown || (intent == .leave && appError == .notAMember) else { return false }
        switch (intent, fresh) {
        case (.join, .fresh(let group)): return group.isMember
        case (.leave, .fresh(let group)): return !group.isMember
        case (.leave, .gone): return true
        case (.delete, .fresh(let group)): return group.isDeleted
        case (.delete, .gone): return true
        default: return false
        }
    }

    /// The caller is out of a group they were in when this screen last knew: the room goes everywhere on this
    /// device, and a chat this screen covers closes on its way back instead of asking for a room that is not theirs.
    func endRoomIfOut(wasMember: Bool) {
        guard wasMember, isGone || !group.isMember else { return }
        rooms.endRoomLocally(group.id, reason: "the caller is out of the group")
    }

    func apply(_ updated: SportGroup) {
        group = updated.keepingOwnerName(of: group)
        if updated.isMember, !updated.isDeleted {
            store.add(updated)
        } else if store.groups.contains(where: { $0.id == updated.id }) {
            store.replace(updated)
        }
        isGone = updated.isDeleted
    }

    func markGone() {
        isGone = true
        store.remove(id: group.id)
    }

    private func logSuccess(_ intent: Intent, _ updated: SportGroup) {
        switch intent {
        case .join: logger.info(.groups, "Joined group \(updated.id) (public)")
        case .leave: logger.info(.groups, "Left group \(updated.id)")
        case .delete: logger.info(.groups, "Group \(updated.id) deleted")
        }
    }

    /// A refusal is an expected product state (the group moved on) and stays a warning; anything else is an error.
    private func logFailure(_ intent: Intent, _ error: any Error) {
        let message = "\(intent.name) failed for group \(group.id): \(error)"
        if let appError = error as? AppError, appError.isGroupConflict {
            logger.warning(.groups, message)
        } else {
            logger.error(.groups, message)
        }
    }
}

private extension AppError {
    /// Refusals that mean the group changed under the caller, or the caller's standing did.
    var isGroupConflict: Bool {
        switch self {
        case .groupFull, .bannedFromGroup, .notAMember, .ownerCannotLeave, .membershipLimitReached, .tryAgain,
             .tryAgainLater, .groupNotFound, .insufficientRole:
            true
        default:
            false
        }
    }

    /// A 500 or a lost connection after the backend may already have committed the change.
    var leavesOutcomeUnknown: Bool {
        self == .groupActionFailed || self == .network
    }

    /// Worth another look: every refusal and every unknown outcome.
    var needsGroupRefresh: Bool {
        isGroupConflict || leavesOutcomeUnknown
    }
}
