import Foundation
import Observation

/// Owns the pushed "Who's in" list: the participants of one event, fetched on appear, and the host's one action on
/// them, taking somebody out of the game. Its own view model, not the detail's, so the screen is pushed by value
/// from any stack (two details of one kind may share a stack) and always shows the list of the event that was
/// tapped; what the host changes here reaches the detail and the lists through the events tracker.
@Observable
final class EventPeopleViewModel {
    private(set) var event: SportEvent
    private(set) var participants: [EventParticipant] = []
    /// At least one fetch answered: the empty Going line is then a fact, never a failure's silence.
    private(set) var hasLoaded = false
    private(set) var isBusy = false
    /// The game is not there for the caller any more: the page has nobody left to list and closes.
    private(set) var isGone = false

    private let repository: any EventRepository
    private let identity: any IdentityProvider
    private let changes: ChangeTracker
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let now: () -> Date
    private let gate: WriteGate

    init(event: SportEvent,
         repository: any EventRepository,
         identity: any IdentityProvider,
         changes: ChangeTracker,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay,
         now: @escaping () -> Date = { .now }) {
        self.event = event
        self.now = now
        self.repository = repository
        self.identity = identity
        self.changes = changes
        self.errorCenter = errorCenter
        self.logger = logger
        gate = WriteGate(category: .events,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0.isExpectedOfARemoval })
    }

    /// The host as the backend lists them; before the list answers (or after a failed fetch), the event's own host
    /// stands in, so the screen never hides who hosts. An event without a host id (old fixtures) waits for the list.
    var hosting: [EventParticipant] {
        let listed = participants.filter(\.isHost)
        if !listed.isEmpty { return listed }
        guard let hostId = event.hostUserId else { return [] }
        return [EventParticipant(userId: hostId,
                                 displayName: Tombstone.displayName(event.hostName, deleted: event.deleted),
                                 joinedAt: event.startsAt,
                                 isHost: true)]
    }

    var going: [EventParticipant] { participants.filter { !$0.isHost } }

    func isSelf(_ participant: EventParticipant) -> Bool {
        participant.userId == identity.currentUserID
    }

    /// The host takes people out of their own game until it begins, never themselves; nobody else is offered it.
    func canRemove(_ participant: EventParticipant) -> Bool {
        isTheHosts(toRemove: participant) && event.startsAt > now()
    }

    /// Whose removal the backend would hear at all. The clock is not part of it: a row drawn before the start
    /// still sends, and the refusal then says that the game began.
    private func isTheHosts(toRemove participant: EventParticipant) -> Bool {
        event.isHosted(by: identity.currentUserID) && !participant.isHost && !isSelf(participant)
    }

    /// On appear; a failure reaches the popup and keeps the last list.
    func load() async {
        do {
            participants = try await repository.participants(eventId: event.id)
            hasLoaded = true
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.events, "Loading participants of event \(event.id) failed: \(error)")
            noteGone(by: error)
            errorCenter.report(error)
        }
    }

    /// One removal at a time, through the shared gate (one `TRY_AGAIN` repeated, a dismissed screen quiet). The
    /// answer is the game as the host now sees it: the row leaves the list and the tracker tells the detail and
    /// the lists. A refusal because the roster or the game moved on (the person had left, the game began) is
    /// shown after the list was read again, so the popup and the rows agree; an answer that was lost is read back
    /// the same way before any popup (`LostAnswer`), because the backend commits before it answers.
    func remove(_ participant: EventParticipant) async {
        guard isTheHosts(toRemove: participant), !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        let what = "Removing \(participant.userId) from event \(event.id)"
        let landed = await gate.run(what,
                                    settling: { [self] error in
                                        guard !noteGone(by: error) else { return false }
                                        return await rosterReadBack.settle(what, despite: error) { roster in
                                            !roster.contains { $0.userId == participant.userId }
                                        }.isLanded
                                    },
                                    { [self] in
                                        event = try await repository.removeParticipant(eventId: event.id,
                                                                                       userId: participant.userId)
                                        participants.removeAll { $0.userId == participant.userId }
                                        logger.info(.events, "\(what) succeeded: \(event.countDescription)")
                                    })
        if landed { changes.recordChange() }
    }

    /// The roster is read back after a refusal that says it was stale and after a 500 or a lost connection, when
    /// a fresh list without the person means the removal landed.
    private var rosterReadBack: LostAnswer<[EventParticipant]> {
        LostAnswer(category: .events,
                   logger: logger,
                   leavesOutcomeUnknown: { $0 == .participationFailed || $0 == .network },
                   isWorthAnotherLook: { $0.isRemovalRefusal },
                   refetch: { [self] in try await repository.participants(eventId: event.id) },
                   apply: { [self] in participants = $0 })
    }

    /// `EVENT_NOT_FOUND`: the game was cancelled, it is a private group's and the caller is out of the group, or
    /// it is withheld while its host is suspended and the caller is not in it.
    /// The tracker tells the detail under this page, which closes too. Answers whether the failure said so.
    @discardableResult
    private func noteGone(by error: any Error) -> Bool {
        guard error as? AppError == .eventNotFound else { return false }
        guard !isGone else { return true }
        isGone = true
        changes.recordChange()
        logger.info(.events, "Event \(event.id) is no longer there for the caller; closing its list of people")
        return true
    }
}

private extension AppError {
    /// The backend's word that the roster or the game moved on under the host: a product state, shown, not a fault.
    var isRemovalRefusal: Bool {
        switch self {
        case .eventRemoval, .notHost, .hostCannotLeave, .tryAgain, .tryAgainLater: true
        default: false
        }
    }

    /// A removal's refusal, or the game gone under it, which closes the page: neither is a fault.
    var isExpectedOfARemoval: Bool { isRemovalRefusal || self == .eventNotFound }
}
