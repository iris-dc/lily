import Foundation

/// The system rows' facade for `SystemMessageRow`, over `systemRows`; a game that cannot be opened reaches the popup
/// from here. Copying and whether the caller may delete a message are the room's own.
extension ChatViewModel {
    /// A pin's note names what was pinned; once that message is gone here, the note says so in its place.
    func systemText(for message: ChatMessage) -> String {
        let originalGone = message.replyTo.map(quoteIsDeleted) ?? false
        return systemRows.text(for: originalGone ? message.withholdingQuotedWords() : message)
    }

    func loadLinkedContent(for message: ChatMessage) async {
        await systemRows.load(for: message)
    }

    /// Where the row leads; a game that is gone or unreachable reaches the popup and answers `nil`.
    func destination(for message: ChatMessage) async -> SystemRowDestination? {
        switch await systemRows.destination(for: message, roomName: group.name) {
        case .success(let destination):
            return destination
        case .failure(let error):
            report(error, during: "Opening the game behind a system row")
            return nil
        }
    }

    /// The same for a tap: the page behind the row is for the caller who tapped, while they still look at the
    /// chat they tapped in. One that answers after their session would wait on the stack for whoever signs in
    /// next, and one that answers after they went back would be pushed over the list.
    func destination(for message: ChatMessage, heldBy places: any PlaceKeeping) async -> SystemRowDestination? {
        let asked = places.stand()
        guard let destination = await destination(for: message),
              places.stillStands(asked, orDrop: "The page behind system row \(message.id)") else { return nil }
        return destination
    }

    func copy(_ message: ChatMessage) {
        guard let text = message.text else { return }
        pasteboard.copy(text)
    }

    /// The words of a message that was not sent, to be sent another way: a bubble that can send nothing again
    /// (the room refuses what it carries, or its files are gone) can only be deleted otherwise.
    func copyWords(of message: PendingMessage) {
        guard !message.text.isEmpty else { return }
        pasteboard.copy(message.text)
    }

    /// The sender and the group's admins may delete; a tombstone has nothing left to delete.
    func canDelete(_ message: ChatMessage) -> Bool {
        guard message.isLiveMemberMessage else { return false }
        return message.isSent(by: identity.currentUserID) || GroupAccess(group: group, userID: identity.currentUserID).canEdit
    }
}
