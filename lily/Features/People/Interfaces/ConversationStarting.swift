import Foundation

/// Opens the direct conversation with a person, for whatever screen offers to write to them: a profile's "Message",
/// a coach's chat circle. The caller keeps its own busy flag and pushes the chat the answer names.
protocol ConversationStarting {
    /// The conversation with `userID`, already in Mine so the Chats tab lists it too; `nil` after a failure, which
    /// was reported, or a cancellation.
    func start(with userID: String) async -> SportGroup?
}
