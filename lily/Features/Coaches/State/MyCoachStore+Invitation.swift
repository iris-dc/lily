import Foundation

/// The text the coach usually sends with an approval, which the invitation's sheet starts from.
extension MyCoachStore {
    /// The usual invitation has a route of its own and shows nowhere but on the coach's own screens, so its
    /// answer moves this store's coach alone: no list or page of coaches is told. A lost answer is read off the
    /// own coach. A read of the own coach that was out while the write landed may have left before it and
    /// answer after it, so it runs once more; with none out the store is current and nothing more is read.
    func saveInvitation(_ text: String?) async -> Bool {
        guard let userID = identity.currentUserID, coach != nil else { return false }
        let usual = text.nonBlankTrimmed
        var fresh: Coach?
        let what = "Saving the usual invitation of user \(userID)"
        let readBack = LostAnswer<Coach?>(category: .coaches,
                                          logger: logger,
                                          leavesOutcomeUnknown: { $0 == .network || $0 == .coachUpdateFailed },
                                          refetch: { [repository] in try await repository.coach() },
                                          apply: { fresh = $0 })
        let gate = writeGate(expecting: { $0 == .contentRejected || $0 == .coachNotFound })
        let landed = await gate.run(what,
                                    settling: { error in
                                        let settlement = await readBack.settle(what, despite: error) { own in
                                            own.map { $0.invitationText == usual } ?? false
                                        }
                                        return settlement.isLanded
                                    },
                                    { [repository] in try await repository.saveInvitation(usual) })
        guard landed, identity.isStillCaller(userID, orDrop: "Usual invitation answer", logger: logger),
              let stored = fresh ?? coach else {
            return false
        }
        keep(stored.settingInvitationText(usual), for: userID)
        let before = ownChanges.version
        ownChanges.recordChange()
        loader.acknowledge(version: ownChanges.version, after: before)
        logger.info(.coaches, "Usual invitation \(usual == nil ? "cleared" : "saved") for user \(userID)")
        return true
    }
}
