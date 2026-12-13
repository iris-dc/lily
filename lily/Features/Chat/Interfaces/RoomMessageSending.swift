import Foundation

/// Sends a message into a room for a screen that is not the room's chat: the first line to a coach from the page
/// that says a request was sent. A chat on screen sends its own, with a bubble standing for the message meanwhile.
protocol RoomMessageSending {
    /// `.sent` once the room holds the message: stored by this send, or by an earlier one under the draft's id,
    /// which the backend answers again. A failure was reported before it is answered; a cancellation stays quiet.
    func send(_ draft: MessageDraft, to group: SportGroup) async -> MessageSendOutcome
}
