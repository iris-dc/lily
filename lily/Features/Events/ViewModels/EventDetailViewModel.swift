import Foundation
import Observation

/// Owns the event shown on the detail screen, the join/leave action on it and, for signed-in callers, who is in.
/// Whether the game is still there for the caller, and what follows when it is not, is in
/// `EventDetailViewModel+Presence.swift`.
@Observable
final class EventDetailViewModel {
    /// Written by the detail's own answers and, in `+Presence`, by a read made for a change from elsewhere.
    var event: SportEvent
    private(set) var isBusy = false
    /// The game is not there for the caller any more (cancelled, or a private group's game once they are out of
    /// the group): the screen closes. Set in `+Presence`.
    var isGone = false
    /// Who is in, the host first; empty for guests, who see the count only.
    private(set) var participants: [EventParticipant] = []
    private(set) var isLoadingParticipants = false
    /// The room whose chat the view pushes over the detail; SwiftUI clears it when the reader comes back.
    var openedRoom: SportGroup?

    /// The repository, Mine, the tracker and the logger are internal, not private, for the `+Presence` file.
    let repository: any EventRepository
    private let identity: any IdentityProvider
    /// Joining and leaving move the caller's room, so the participation writes sync Mine; the chat opener fetches the
    /// room and pushes it in place.
    let myGroups: MyGroupsStore
    private let groupRepository: any GroupRepository
    /// The chat opener shared with the tournament detail: fetch, remap a missing room, place a member room in Mine.
    private let roomOpener: RoomChatOpener
    /// Where the detail was opened from: from the event room's own chat, Open chat is hidden (the path would cycle).
    private let context: GroupDetailContext
    private let errorCenter: ErrorCenter
    private let recorder: any InteractionRecorder
    let logger: any Logging
    /// Counts the changes made to games anywhere; the version this detail last agreed with is `acknowledgedVersion`.
    let changes: ChangeTracker
    var acknowledgedVersion: Int?
    private let tryAgainDelay: Duration
    private let now: () -> Date
    /// Asked after a successful join: the reminder it buys is for this very game.
    private let pushOptIn: any PushOptIn
    /// Told of a landed join: Home counts them towards its milestones.
    private let joins: (any GameJoinNoting)?
    private let onChange: @MainActor (SportEvent) -> Void
    private var hasRecordedView = false

    init(event: SportEvent,
         repository: any EventRepository,
         identity: any IdentityProvider,
         myGroups: MyGroupsStore,
         groupRepository: any GroupRepository,
         roomOpener: RoomChatOpener,
         context: GroupDetailContext = .standalone,
         errorCenter: ErrorCenter,
         recorder: any InteractionRecorder,
         logger: any Logging,
         changes: ChangeTracker,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now },
         pushOptIn: any PushOptIn = NoPushOptIn(),
         joins: (any GameJoinNoting)? = nil,
         onChange: @escaping @MainActor (SportEvent) -> Void) {
        self.event = event
        (self.pushOptIn, self.joins, self.changes) = (pushOptIn, joins, changes)
        self.repository = repository
        self.identity = identity
        self.myGroups = myGroups
        (self.groupRepository, self.roomOpener) = (groupRepository, roomOpener)
        self.context = context
        self.errorCenter = errorCenter
        self.recorder = recorder
        self.logger = logger
        self.tryAgainDelay = tryAgainDelay
        self.now = now
        self.onChange = onChange
    }

    var participation: Participation {
        Participation(event: event, userID: identity.currentUserID, now: now())
    }

    /// Chat and invite on this detail, from the event on screen and the caller.
    var permissions: EventPermissions {
        EventPermissions(event: event,
                         userID: identity.currentUserID,
                         now: now(),
                         chatEnabled: AppConfig.FeatureFlags.chat,
                         context: context,
                         isGuest: isGuest)
    }

    /// What the map's panel offers for this event.
    var panelAction: EventPanelAction {
        EventPanelAction(event: event, userID: identity.currentUserID, now: now())
    }

    /// The host, and nobody else, may change the game; the detail shows Edit for them.
    var canEdit: Bool { participation == .hosting }

    /// Names are members-level information, like a roster: shown to signed-in callers only.
    var showsParticipants: Bool { identity.currentUserID != nil }

    func isSelf(_ participant: EventParticipant) -> Bool {
        participant.userId == identity.currentUserID
    }

    /// On appear and after every join, leave or refetch; a failure reaches the popup and keeps the last list.
    func loadParticipants() async {
        guard showsParticipants else { return }
        isLoadingParticipants = true
        defer { isLoadingParticipants = false }
        do {
            participants = try await repository.participants(eventId: event.id)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.events, "Loading participants of event \(event.id) failed: \(error)")
            noteGone(by: error)
            errorCenter.report(error)
        }
    }

    /// One view per screen instance, however often the view's task restarts (a sheet over it comes and goes).
    func recordViewed() {
        guard !hasRecordedView else { return }
        hasRecordedView = true
        recorder.record(.viewed(event, at: now()))
    }

    /// A join that landed, directly or by the read-back, puts the event's room into Mine (the Chats tab lists only
    /// rooms Mine holds) and earns the reminder prompt once the control is free: both run after `update` released
    /// `isBusy`, so a Leave tapped during the prompt owns the flag to its own end.
    func join() async {
        let wasIn = event.participates
        guard await update("Join", wantsToParticipate: true, { try await repository.join(eventId: event.id) }) else {
            // Refused, yet the event read back shows the caller in: an earlier try landed behind a lost answer.
            // The popup stands; the room still follows the game into Mine.
            if !wasIn, event.participates, !isGone { await syncRoomAfterJoin() }
            return
        }
        joins?.noteJoinedGame(event.id)
        await syncRoomAfterJoin()
        await pushOptIn.offerReminders()
    }

    /// A landed leave takes the room off Chats at once: Mine reloads for the backend's order, and the room is dropped
    /// whatever the eventually consistent index still answers (the tournament leave's recipe).
    func leave() async {
        let wasIn = event.participates
        let left = await update("Leave", wantsToParticipate: false, { try await repository.leave(eventId: event.id) })
        // Refused, yet the event read back shows the caller out: an earlier try landed behind a lost answer, and
        // the room leaves Chats all the same.
        guard left || (wasIn && !event.participates && !isGone) else { return }
        await myGroups.reload()
        // Re-checked after the await: a Join that landed while the reload was out keeps its room.
        guard !event.participates else { return }
        myGroups.remove(id: event.id)
        // The room leaving Mine tells the lists of games; this screen made the change and needs no second look.
        acknowledgedVersion = changes.version
    }

    /// The room is a group under the event's id: `RoomChatOpener` fetches it, places a member room into Mine and the
    /// view pushes it on the detail's own stack (`openedRoom`), so Back returns to the event, like the tournament's
    /// and the profile's recipe. A room the fetch cannot answer — gone, or private and the caller not in it — is
    /// reported as the event's chat, never as a missing group.
    func openChat() async {
        guard permissions.canOpenChat, !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let what = "Open chat for event \(event.id)"
        await chatGate.run(what,
                           settling: { [self] _ in
                               // A room that cannot be answered may be a game that is no longer there: asked
                               // before the popup.
                               await readAgain(after: what)
                               return false
                           },
                           { [self] in
                               openedRoom = try await roomOpener.room(id: event.id, whenUnavailable: .eventChatUnavailable)
                           })
    }

    /// A landed join entered the caller into the room: Mine reloads (its index may lag), and the room is placed
    /// directly when the backend already serves it with the membership.
    private func syncRoomAfterJoin() async {
        await myGroups.reload()
        guard let room = try? await groupRepository.group(id: event.id), room.isMember else {
            logger.debug(.events, "Event \(event.id) has no fetchable room yet; Mine's reload stands")
            return
        }
        // Re-checked after the awaits: a Leave that landed while the sync was out owns the room's exit.
        guard event.participates else { return }
        myGroups.add(room)
    }

    /// One change at a time, through the shared gate (`WriteGate`: one `TRY_AGAIN` repeated, a cancellation quiet, a
    /// refusal logged at warning). The server's answer replaces the event and goes to `onChange`, so the list behind
    /// this screen is right on the way back without a reload. A refusal because the event moved on is shown, but only
    /// after the event on screen has been read back, so the popup and the numbers agree; a failure that leaves the
    /// outcome unknown is shown only when the read-back does not already show what the user asked for (`LostAnswer`):
    /// Laurel commits a join before it reads the event back, so the write may have landed, and a popup saying otherwise
    /// would only send the user into an "already joined" refusal. Answers whether the change landed; `isBusy` is held
    /// exactly as long as the write is settling.
    @discardableResult
    private func update(_ action: String, wantsToParticipate: Bool, _ change: () async throws -> SportEvent) async -> Bool {
        guard !isBusy else { return false }
        isBusy = true
        defer { isBusy = false }
        let what = "\(action) for event \(event.id)"
        return await gate.run(what,
                              settling: { [self] error in
                                  guard !noteGone(by: error) else { return false }
                                  return await readBack(what, despite: error, wantsToParticipate: wantsToParticipate)
                              },
                              { [self] in
                                  let updated = try await change()
                                  apply(updated)
                                  logSuccess(action, updated)
                                  await loadParticipants()
                              })
    }

    private func logSuccess(_ action: String, _ updated: SportEvent) {
        logger.info(.events, "\(action) succeeded for event \(updated.id): \(updated.countDescription)")
        if updated.isFull { logger.info(.events, "Capacity reached for event \(updated.id)") }
    }

    /// Reads the event back and answers whether the write landed; the roster follows every fresh event.
    private func readBack(_ what: String, despite error: any Error, wantsToParticipate: Bool) async -> Bool {
        let settlement = await eventReadBack.settle(what, despite: error) { $0.participates == wantsToParticipate }
        if settlement != .unresolved { await loadParticipants() }
        return settlement.isLanded
    }

    private var gate: WriteGate {
        WriteGate(category: .events,
                  logger: logger,
                  tryAgainDelay: tryAgainDelay,
                  report: { [errorCenter] in errorCenter.report($0) },
                  isExpected: { $0.isParticipationRefusal })
    }

    /// `openChat`'s gate: the room the backend cannot answer yet (pre-backfill events have none) is its expected
    /// refusal, logged at warning; the participation conflicts stay the write gate's.
    private var chatGate: WriteGate {
        WriteGate(category: .events,
                  logger: logger,
                  tryAgainDelay: tryAgainDelay,
                  report: { [errorCenter] in errorCenter.report($0) },
                  isExpected: { $0 == .eventChatUnavailable })
    }

    /// The event is read back after every refusal (the screen was stale; the popup still explains it) and after a 500
    /// or a lost connection (`participationFailed` is the participation routes' fallback), when a fresh event already
    /// showing the change means the write landed.
    private var eventReadBack: LostAnswer<SportEvent> {
        LostAnswer(category: .events,
                   logger: logger,
                   leavesOutcomeUnknown: { $0 == .participationFailed || $0 == .network },
                   isWorthAnotherLook: { $0.isParticipationConflict },
                   refetch: { [self] in try await repository.event(id: event.id) },
                   apply: { [self] in apply($0) })
    }

    /// Takes the event as the edit sheet saved it, so the detail and the list behind it show the change at once.
    func accept(_ updated: SportEvent) {
        apply(updated)
    }

    /// Takes the list's own newer copy of the event, for a surface that stays up over the list (the map's panel);
    /// the list is not told about a change that came from it.
    func show(_ listed: SportEvent) {
        guard listed.id == event.id else { return }
        event = listed
    }

    /// The lists hear of the change through `onChange` and the tracker moves with them: that version is this
    /// screen's own and costs no second read.
    private func apply(_ updated: SportEvent) {
        event = updated
        onChange(updated)
        acknowledgedVersion = changes.version
    }
}
