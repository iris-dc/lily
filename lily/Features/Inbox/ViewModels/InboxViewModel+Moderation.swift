import Foundation

/// Reporting and blocking the sender of an invite, from its card's menu: an invite reaches anyone its sender
/// shares a group or a game with, so the card is where somebody who never wrote a line can be stopped. The
/// invite stands after its sender left what the two shared; a report is then answered as a person out of reach,
/// and the block still works. A block takes what the sender sent off the inbox at once (the backend leaves it
/// out of the next page) and their messages out of every chat, as a block made from a bubble does.
extension InboxViewModel {
    /// Whether the card offers its menu: for a signed-in caller where the block list and the report sheet are
    /// wired, on an invite somebody else sent.
    func canModerate(_ sender: InviteSender) -> Bool {
        blocks != nil && makeReport != nil && identity.currentUserID != nil && sender.id != identity.currentUserID
    }

    /// One blocked already is not offered a second block.
    func canBlock(_ sender: InviteSender) -> Bool {
        guard let blocks, canModerate(sender) else { return false }
        return !blocks.blockedUserIDs.contains(sender.id)
    }

    func askToReport(_ sender: InviteSender) {
        reporting = .user(sender.id)
    }

    func askToBlock(_ sender: InviteSender) {
        blocking = sender
    }

    /// The report sheet's model for the person `reporting` names.
    func reportViewModel(for target: ReportTarget) -> ReportViewModel? {
        makeReport?(target)
    }

    /// Blocks the sender, drops what they sent from the inbox and reads the inbox again, which the backend now
    /// answers without it. A refusal reaches the popup and leaves the inbox as it was.
    func block(_ sender: InviteSender) async {
        guard let blocks, canBlock(sender) else { return }
        do {
            try await blocks.block(userID: sender.id)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            let isExpected = (error as? AppError) == .blockLimitReached || (error as? AppError)?.isRateLimit == true
            logger.log(isExpected ? .warning : .error, .inbox, "Blocking invite sender \(sender.id) failed: \(error)")
            errorCenter.report(error)
            return
        }
        store.dropItems(of: sender.id)
        logger.info(.inbox, "Blocked invite sender \(sender.id); their items left the inbox")
        await store.reload()
    }
}
