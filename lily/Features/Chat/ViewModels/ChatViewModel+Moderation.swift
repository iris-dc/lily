import Foundation

/// The moderation item of a bubble's long-press menu: blocking its sender. A message itself is not reported.
extension ChatViewModel {
    /// Every room hides the sender's lines at once, because the block list feeds `rows`; the backend omits them from the
    /// next pages.
    func block(senderOf message: ChatMessage) async {
        do {
            try await blocks.block(userID: message.senderUserId)
            logger.info(.chat, "Blocked user \(message.senderUserId) from group \(group.id)")
        } catch {
            report(error, during: "Block")
        }
    }
}
