import Foundation
import Observation

/// The invite-people sheet: the people the caller shares a group or a game with, narrowed by name as the caller types,
/// and one invite per row into the target, a group or a tournament (the repository decides which routes answer). The
/// invitee answers from their inbox; nothing here waits for that answer.
@Observable
final class InvitePeopleViewModel {
    /// What the sheet shows under its title.
    typealias Content = CandidateListContent

    let target: InviteTarget
    private(set) var candidates: [InviteCandidate] = []
    private(set) var isLoading = false
    private(set) var loadFailed = false
    /// The words of a read the target itself refused: nobody can be invited into it by the caller now.
    private(set) var closure: ErrorMessage?
    /// Rows whose invite is on its way; their button keeps its look and a second tap is dropped.
    private(set) var sendingUserIDs: Set<String> = []
    var query = ""
    private var hasLoaded = false

    private let repository: any InviteRepository
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private let gate: WriteGate

    init(target: InviteTarget,
         repository: any InviteRepository,
         errorCenter: ErrorCenter,
         logger: any Logging,
         tryAgainDelay: Duration = AppConfig.API.tryAgainDelay) {
        self.target = target
        self.repository = repository
        self.errorCenter = errorCenter
        self.logger = logger
        gate = WriteGate(category: target.logCategory,
                         logger: logger,
                         tryAgainDelay: tryAgainDelay,
                         report: { errorCenter.report($0) },
                         isExpected: { $0 == .overtaken(.personOutOfReach) })
    }

    /// The candidates whose name contains the query, every one while the query is blank.
    var visible: [InviteCandidate] { candidates.matching(query) }

    var content: Content {
        if let closure { return .closed(closure) }
        return Content(hasLoaded: hasLoaded, loadFailed: loadFailed, isEmpty: candidates.isEmpty, hasMatches: !visible.isEmpty)
    }

    /// The search field is worth showing once there is someone to search among.
    var showsSearch: Bool { !candidates.isEmpty }

    /// The candidates as the backend sees them now; a failure keeps what is shown and reaches the popup. A game
    /// that answers that it takes no invites, or that it is not there for the caller, is no failure of the read:
    /// the sheet says so in place of the list, with nobody left to invite.
    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            candidates = try await repository.candidates(groupID: target.id)
            hasLoaded = true
            loadFailed = false
            closure = nil
            logger.debug(target.logCategory, "Loaded \(candidates.count) invite candidates for \(target.logName)")
        } catch let refusal as AppError where refusal.closesEventInvites {
            candidates = []
            closure = ErrorMessageMapper.message(for: refusal)
            logger.warning(target.logCategory, "No invites into \(target.logName): \(refusal)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            loadFailed = true
            logger.error(target.logCategory, "Loading invite candidates for \(target.logName) failed: \(error)")
            errorCenter.report(error)
        }
    }

    /// One invite per row at a time; the gate repeats a `TRY_AGAIN` once and sends a failure to the popup; a row
    /// already invited sends nothing more. Somebody the backend answers as out of the caller's reach (they left
    /// what the two shared since the list was read, or their account is gone) leaves the list with the popup, and
    /// the list is read again, since whoever else came from the same place may have gone with them.
    func invite(_ candidate: InviteCandidate) async {
        guard let current = candidates.first(where: { $0.userId == candidate.userId }),
              !current.isInvited, !sendingUserIDs.contains(current.userId) else { return }
        sendingUserIDs.insert(current.userId)
        defer { sendingUserIDs.remove(current.userId) }
        var isOutOfReach = false
        await gate.run("Invite to \(current.userId) for \(target.logName)") {
            do {
                _ = try await repository.invite(groupID: target.id, userID: current.userId)
            } catch AppError.overtaken(.personOutOfReach) {
                isOutOfReach = true
                throw AppError.overtaken(.personOutOfReach)
            }
            markInvited(current.userId)
            logger.info(target.logCategory, "Invite sent to \(current.userId) for \(target.logName)")
        }
        if isOutOfReach { await catchUp(without: current.userId) }
    }

    /// The row goes at once; the list as the backend sees it now takes its place when it can be read, and a
    /// read that fails changes nothing more and raises no second popup.
    private func catchUp(without userID: String) async {
        candidates.removeAll { $0.userId == userID }
        do {
            candidates = try await repository.candidates(groupID: target.id)
            logger.debug(target.logCategory, "Reloaded \(candidates.count) invite candidates for \(target.logName)")
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(target.logCategory, "Reloading invite candidates for \(target.logName) failed: \(error)")
        }
    }

    private func markInvited(_ userID: String) {
        guard let index = candidates.firstIndex(where: { $0.userId == userID }) else { return }
        candidates[index] = candidates[index].markingInvited()
    }
}

private extension AppError {
    /// A game's own word on the read of its candidates: it takes no more invites (its cap, or a game withheld
    /// while its host is suspended), or it is not there for the caller.
    var closesEventInvites: Bool {
        self == .eventInviteLimit || self == .eventNotFound
    }
}
