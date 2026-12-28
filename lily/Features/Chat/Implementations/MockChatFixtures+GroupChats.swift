import Foundation

#if DEBUG
/// The fixture group chat's thread, voiced by the people in it; a chat made in the run starts empty.
nonisolated extension MockChatFixtures {
    /// Four people settling a Friday game (`nil` = the caller).
    static let groupChatLines: [(sender: String?, text: String)] = [
        ("Noor", "Court two is ours on Friday, seven to nine."),
        ("Tom", "I can bring a spare racket."),
        (nil, "In. I'll be there by seven."),
        ("Ines", "Same. Doubles first, then we switch?"),
        ("Noor", "Deal. See you Friday."),
    ]

    /// The fixture chat's rows, ending at its `lastMessageAt`; any other group chat answers no rows.
    static func groupChatMessages(groupID: String,
                                  callerID: String,
                                  callerName: String,
                                  lastMessageAt: Date) -> [ChatMessage] {
        guard groupID == MockGroupChatFixtures.fridayPadelID else { return [] }
        return scriptedRows(groupChatLines, in: groupID, caller: (callerID, callerName), lastMessageAt: lastMessageAt)
    }
}
#endif
