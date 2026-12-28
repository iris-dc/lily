import Foundation

/// What arrives live for the open room. Messages are already in the cache when they get here (the controller puts
/// them there); this side settles optimistic bubbles, follows epoch changes and notices when the room is gone. A
/// read of the room over REST, this screen's or the controller's, is news too: the rows it brought are on screen.
extension ChatViewModel {
    func startLive() {
        liveTask?.cancel()
        let stream = realtime.news(for: group.id)
        liveTask = Task { [weak self] in
            for await news in stream {
                guard let self, !Task.isCancelled else { return }
                switch news {
                case .event(let envelope): await handle(envelope)
                case .caughtUp: await roomWasCaughtUp()
                }
            }
        }
    }

    /// Rows no event announced may stand in the room: they are read like a live line, and one of them may be the
    /// message a failed bubble still stands for.
    private func roomWasCaughtUp() async {
        noteRead()
        await retireLandedBubbles()
    }

    func handle(_ envelope: RealtimeEnvelope) async {
        switch envelope {
        case .message(let message):
            if let clientMessageID = message.clientMessageId, message.isSent(by: identity.currentUserID) {
                await confirmPending(clientMessageID: clientMessageID, with: message)
            }
            // A game, a tournament's progress, a session or a pack of sessions announced here changed elsewhere:
            // the lists behind this screen must reload. The controller counts such a row only for a room that
            // is not open, so each counts once.
            systemRows.recordChange(for: message.kind)
            noteRead()
        case .memberJoined(_, _, let memberCount, let epoch):
            group = group.updatingMembership(group.membership, memberCount: memberCount, channelEpoch: epoch)
            noteMineSeen()
            await adoptEpoch(epoch)
        case .memberLeft(_, let userID, let epoch, let memberCount):
            guard userID != identity.currentUserID else {
                isGone = true
                return
            }
            group = group.updatingMembership(group.membership, memberCount: memberCount, channelEpoch: epoch)
            noteMineSeen()
            await adoptEpoch(epoch)
        case .groupUpdated(let updated):
            group = updated.keepingMembership(of: group)
            noteMineSeen()
            await adoptEpoch(updated.channelEpoch)
        case .groupDeleted:
            isGone = true
        case .tournamentChanged, .matchUpdated:
            // The controller records the change for every subscribed room, open or not; nothing in the room moved.
            break
        case .messageDeleted, .membershipChanged, .inboxItem, .unknown:
            break
        }
    }
}
