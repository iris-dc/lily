import Foundation
import Observation

/// The unsent and failed messages of every room, kept while the screen is away: every open builds a new `ChatViewModel`,
/// so a send that fails after Back is still a failed bubble with Retry on the next open. A room's are discarded when its
/// history is cleared, everyone's on sign-out, because one account's unsent pictures must not stay on the device for the
/// next. The work under way for an unsent message (its send, with the wait a held send sits out, or its files going
/// up again) is held here too, so whichever screen shows a bubble can stop it, and it stops before the bubble and
/// the files it reads go: nothing is asked of the backend for a message that was dropped.
@Observable
final class ChatOutbox: SessionObserver {
    private var rooms: [String: [PendingMessage]] = [:]
    /// What stops the work under way for a message, by client message id; a message has one piece at most.
    @ObservationIgnored private var running: [String: () -> Void] = [:]

    func messages(in groupID: String) -> [PendingMessage] {
        rooms[groupID] ?? []
    }

    /// The room's unsent messages as its screen now holds them; an empty list forgets the room.
    func replace(_ messages: [PendingMessage], in groupID: String) {
        rooms[groupID] = messages.isEmpty ? nil : messages
    }

    /// Drops the room's unsent messages with their files: the files of a failed picture must not outlive the bubble.
    func discardAll(in groupID: String) {
        rooms[groupID]?.forEach(drop)
        rooms[groupID] = nil
    }

    func sessionDidEnd() {
        for messages in rooms.values { messages.forEach(drop) }
        rooms.removeAll()
    }

    /// Runs `work` as the one piece of work under way for the message and answers what it answers. It is stopped by
    /// `stop(_:)`, with the room's bubbles, with the session and with the caller's own task; stopped, a wait or a
    /// request in it ends as a cancellation.
    func run<Value: Sendable>(for clientMessageID: String,
                              _ work: @escaping () async throws -> Value) async throws -> Value {
        let task = Task { try await work() }
        running[clientMessageID] = { task.cancel() }
        defer { running[clientMessageID] = nil }
        return try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }

    /// Stops what is under way for the message, when something is: a wait ends, a request or a PUT is cancelled,
    /// and nothing more is asked.
    func stop(_ clientMessageID: String) {
        running[clientMessageID]?()
    }

    /// The work ends first: a PUT must not read a file that is going, and no send may follow for a bubble that is.
    private func drop(_ message: PendingMessage) {
        stop(message.clientMessageID)
        message.deleteLocalFiles()
    }
}
