import Foundation

/// Whether the game on the detail is still there for the caller. A game changes under an open detail without the
/// detail's doing: the host takes the caller out, the caller leaves or is taken out of the private group it is
/// hosted in, the host removes somebody on the roster page. The events tracker moves each time, and the detail reads
/// the game again; a game the backend no longer answers closes the screen.
extension EventDetailViewModel {
    /// The caller is in a private group's game without being in the group: they came by an invite. Judged against
    /// Mine once it has answered, so a member is never read as a guest on a first frame.
    var isGuest: Bool {
        guard let group = event.group, group.isPrivate, myGroups.hasLoaded else { return false }
        return !myGroups.communities.contains { $0.id == group.id }
    }

    /// The view's task, keyed by the tracker: runs when the detail appears and whenever a game changed anywhere
    /// while it is up. The version the detail opened at and the ones its own writes made ask for nothing; any
    /// other is a change from elsewhere and the game is read again. A read the task cancelled (a push over the
    /// detail) settled nothing, so the change is heard again on return.
    func followChanges() async {
        let version = changes.version
        guard !isGone, let seen = acknowledgedVersion, seen != version else {
            if acknowledgedVersion == nil { acknowledgedVersion = version }
            return
        }
        acknowledgedVersion = version
        let settled = await readAgain(after: "a change elsewhere")
        if !settled, acknowledgedVersion == version { acknowledgedVersion = seen }
    }

    /// Reads the game as the backend has it now and shows it, the roster with it when it differs; the lists are
    /// not told, they heard the same change. A game that is not there any more closes the detail without a popup
    /// of its own: nothing was asked of it. Answers `false` only when the read was cancelled.
    @discardableResult
    func readAgain(after occasion: String) async -> Bool {
        do {
            let fresh = try await repository.event(id: event.id)
            guard fresh != event else { return true }
            event = fresh
            logger.info(.events, "Event \(event.id) read again after \(occasion): \(fresh.countDescription)")
            if !isLoadingParticipants { await loadParticipants() }
        } catch {
            guard !AppError.isCancellation(error) else { return false }
            if !noteGone(by: error) {
                logger.warning(.events, "Could not read event \(event.id) again after \(occasion): \(error)")
            }
        }
        return true
    }

    /// `EVENT_NOT_FOUND` on any request of this screen: the game was cancelled, it is a private group's and the
    /// caller is out of the group, or it is withheld while its host is suspended and the caller is not in it. The
    /// screen closes (`isGone`), the game's room leaves Mine and every list of games reads again without it.
    /// Answers whether the failure said so.
    @discardableResult
    func noteGone(by error: any Error) -> Bool {
        guard error as? AppError == .eventNotFound else { return false }
        guard !isGone else { return true }
        isGone = true
        myGroups.remove(id: event.id)
        changes.recordChange()
        acknowledgedVersion = changes.version
        logger.info(.events, "Event \(event.id) is no longer there for the caller; closing its detail")
        return true
    }
}
