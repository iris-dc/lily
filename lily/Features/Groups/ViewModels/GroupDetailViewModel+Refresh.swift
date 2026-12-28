import Foundation

/// What a read of the group answered.
enum GroupRefetch {
    case fresh(SportGroup)
    /// `GROUP_NOT_FOUND`: deleted, or private and the caller is no longer in it.
    case gone
    case unavailable
}

/// Reading the group again: after a write whose outcome is worth another look, on the reader's pull, and when
/// Mine no longer holds a group this screen still shows as the caller's (they were removed or banned, or it was
/// deleted, while the detail was open).
extension GroupDetailViewModel {
    /// The reader's pull: the group as the backend holds it now, so a member count, a freed seat and the caller's
    /// own standing are no older than the pull. A read that fails changes nothing and stays a warning; the
    /// segment's own reload reports what the pull could not reach.
    func refresh() async {
        guard !isGone else { return }
        let wasMember = group.isMember
        await readAgain("on a refresh", as: "Group refresh", for: identity.currentUserID)
        endRoomIfOut(wasMember: wasMember)
    }

    /// Mine moved: its copy is taken, and a group it dropped while this screen calls it the caller's is read.
    func followStore() async {
        guard refreshFromStore() else { return }
        logger.info(.groups, "Group \(group.id) left Mine under its detail; reading it again")
        await refresh()
    }

    /// Fetches, checks the caller, then writes: a fresh group answered after a sign-out or a switch is dropped
    /// (`name` is what the dropped answer is called in the log). A guest's read stays a guest's.
    @discardableResult
    func readAgain(_ occasion: String, as name: String, for caller: String?) async -> GroupRefetch {
        let answer = await fetchFresh(occasion)
        if let caller {
            guard identity.isStillCaller(caller, orDrop: name, logger: logger) else { return .unavailable }
        } else if identity.currentUserID != nil {
            return .unavailable
        }
        switch answer {
        case .fresh(let fresh):
            apply(fresh)
            logger.info(.groups, "Refreshed group \(group.id) \(occasion)")
        case .gone:
            markGone()
            logger.info(.groups, "Group \(group.id) is gone for the caller \(occasion)")
        case .unavailable:
            break
        }
        return answer
    }

    private func fetchFresh(_ occasion: String) async -> GroupRefetch {
        do {
            let fresh = try await repository.group(id: group.id)
            return .fresh(fresh)
        } catch AppError.groupNotFound {
            return .gone
        } catch {
            if !AppError.isCancellation(error) {
                logger.warning(.groups, "Could not refresh group \(group.id) \(occasion)")
            }
            return .unavailable
        }
    }
}
