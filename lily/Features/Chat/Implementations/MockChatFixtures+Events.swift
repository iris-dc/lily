import Foundation

#if DEBUG
/// The sunset event room's thread; a file of its own so the fixtures enum stays under the type-body limit. Every
/// other event room starts empty (`rowCount`), like the just-announced badminton open's.
nonisolated extension MockChatFixtures {
    /// The host sorting out the evening, short and read on arrival (`nil` = the caller).
    static let eventRoomLines: [(sender: String?, text: String)] = [
        ("Marta", "Pitch is booked from seven, usual gate."),
        ("Jonas", "I'll bring the bibs and a pump."),
        (nil, "Count me in, leaving work at five."),
        ("Marta", "Gate code is 4311 if you're early."),
        ("Ayşe", "Perfect. See everyone at sunset."),
    ]

    /// The sunset room's rows, ending at the room's `lastMessageAt`; any other event room answers no rows.
    static func eventRoomMessages(groupID: String,
                                  callerID: String,
                                  callerName: String,
                                  lastMessageAt: Date) -> [ChatMessage] {
        guard groupID == MockEventFixtures.sunsetEventID else { return [] }
        return scriptedRows(eventRoomLines, in: groupID, caller: (callerID, callerName), lastMessageAt: lastMessageAt)
    }

    /// A scripted thread as a room's rows, nine minutes apart like every room's and ending at `lastMessageAt`; a line
    /// without a sender is the caller's and carries a client id like every message the caller sent.
    static func scriptedRows(_ lines: [(sender: String?, text: String)],
                             in groupID: String,
                             caller: (id: String, name: String),
                             lastMessageAt: Date) -> [ChatMessage] {
        let start = lastMessageAt.addingTimeInterval(-Double(lines.count - 1) * secondsBetweenMessages)
        return lines.enumerated().map { index, line in
            ChatMessage(id: messageID(groupID: groupID, index: index),
                        groupId: groupID,
                        senderUserId: line.sender.map(MockGroupFixtures.memberID(for:)) ?? caller.id,
                        senderName: line.sender ?? caller.name,
                        text: line.text,
                        clientMessageId: line.sender == nil ? "mock-client-\(index)" : nil,
                        sentAt: start.addingTimeInterval(Double(index) * secondsBetweenMessages))
        }
    }
}
#endif
