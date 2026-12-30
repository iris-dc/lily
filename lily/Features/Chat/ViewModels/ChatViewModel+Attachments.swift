import Foundation

/// Attachments in the composer and on the bubbles. The drafts live in the owned `AttachmentComposerModel`; the message
/// draft takes them at the moment of the send (`outgoingDraft`), and the stored message that replaces the bubble seeds
/// the cache with the bubble's files under the ids the backend gave them, so a picture just sent never downloads.
extension ChatViewModel {
    /// Whether the backend takes attachments (`GET /api/me`); the attach button hides otherwise.
    var attachmentsEnabled: Bool { me.attachmentsEnabled }

    /// The draft as it would be sent now: the words with the pictures the composer holds.
    var outgoingDraft: MessageDraft {
        var draft = self.draft
        draft.attachments = attachments.drafts
        return draft
    }

    /// The stored message replaced the bubble of `clientMessageID` (the answer, the live echo or a catch-up, whichever
    /// came first): the bubble's files go into the cache under the stored ids before the bubble goes, since they are
    /// known only through it, and a file the stored message does not name goes with the bubble. `seedCache` claims
    /// each id before its first await, so a second settle copies and deletes nothing.
    func confirmPending(clientMessageID: String, with message: ChatMessage) async {
        if let sent = pendingMessage(clientMessageID), !sent.attachments.isEmpty {
            await attachments.seedCache(sent.attachments, with: message.attachments)
        }
        pending.removeAll { $0.clientMessageID == clientMessageID }
    }

    /// The bubbles whose message the room already holds, by client id: the timeline hides them, and they are to be
    /// retired. The screen watches it, so a catch-up nobody here ran is noticed too.
    var landedBubbleIDs: [String] {
        guard !pending.isEmpty else { return [] }
        return pending.map(\.clientMessageID).filter { landedMessage(for: $0) != nil }
    }

    /// Retires every bubble whose message is in the room, whichever path brought it there: the answer and the live
    /// echo retire their own, this is for a catch-up (the screen's or the controller's) and a history load. A bubble
    /// left hidden keeps its files, comes back as "Not sent" once its row leaves the cache, and a tap on it then
    /// sends the message again.
    func retireLandedBubbles() async {
        for clientMessageID in landedBubbleIDs {
            guard let stored = landedMessage(for: clientMessageID) else { continue }
            await confirmPending(clientMessageID: clientMessageID, with: stored)
            logger.info(.chat, "Unsent message \(clientMessageID) retired in group \(group.id): it is stored as \(stored.id)")
        }
    }

    /// The caller's own stored message under the client id, as the room holds it now. Another member's row
    /// under the same id is theirs, and stands for no bubble here.
    func landedMessage(for clientMessageID: String) -> ChatMessage? {
        room.message(clientMessageID: clientMessageID, from: identity.currentUserID)
    }
}
