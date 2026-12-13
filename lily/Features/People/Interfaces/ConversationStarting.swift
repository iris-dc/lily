import Foundation

/// Opens the direct conversation with a person, for whatever screen offers to write to them: a profile's "Message",
/// a coach's chat circle, a session's card or page. One at a time for the screen that holds it, so a caller needs
/// no busy flag of its own to drop a second tap, and pushes the chat the answer names.
protocol ConversationStarting {
    /// The conversation with `userID`, already in Mine so the Chats tab lists it too; `nil` after a failure, which
    /// was reported, after a cancellation, and while another start is out, which is how a second tap is dropped.
    func start(with userID: String) async -> SportGroup?
}
