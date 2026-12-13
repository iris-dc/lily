import Foundation

/// `SessionMessaging` over the app's one way to start a direct conversation and its one way to send into a room
/// from outside the room's chat. One thing at a time for the screen that holds it: a tap while a conversation is
/// opening or a message is on its way is dropped, so one screen never opens two or sends twice. The conversation
/// a message went into is kept for the next message, which then costs its send alone. Words that did not go
/// through keep their message id for the next try, so the backend answers a message it stored after all instead
/// of storing a second, and what failed them is kept for the screen, which paces itself by it.
final class SessionMessenger: SessionMessaging {
    /// Words on their way into a conversation.
    private struct Unsent: Hashable {
        let groupID: String
        let text: String
    }

    private let conversations: any ConversationStarting
    /// `nil` for a messenger that only opens conversations.
    private let sender: (any RoomMessageSending)?
    private let logger: any Logging
    private let chatIsOn: Bool
    private var isBusy = false
    /// The conversations messages went into, by the other person's id.
    private var written: [String: SportGroup] = [:]
    private var unsent: [Unsent: MessageDraft] = [:]

    init(conversations: any ConversationStarting,
         sender: (any RoomMessageSending)? = nil,
         logger: any Logging,
         chatIsOn: Bool = AppConfig.FeatureFlags.chat) {
        self.conversations = conversations
        self.sender = sender
        self.logger = logger
        self.chatIsOn = chatIsOn
    }

    func offersChat(with person: SessionCounterpart) -> Bool {
        chatIsOn && !person.isDeleted
    }

    func offersChat(for booking: Booking, as role: BookingRole) -> Bool {
        offersChat(with: booking.counterpart(for: role))
    }

    func conversation(with person: SessionCounterpart) async -> SportGroup? {
        await conversation(with: person, openedFrom: "the card of user \(person.id)")
    }

    func conversation(for booking: Booking, as role: BookingRole) async -> SportGroup? {
        await conversation(with: booking.counterpart(for: role), openedFrom: "booking \(booking.id)")
    }

    /// One conversation at a time, whatever it is opened from; `source` names that in the log, by ids alone.
    private func conversation(with person: SessionCounterpart, openedFrom source: String) async -> SportGroup? {
        guard offersChat(with: person), !isBusy else { return nil }
        isBusy = true
        defer { isBusy = false }
        guard let conversation = await conversations.start(with: person.id) else { return nil }
        logger.info(.coaches, "Conversation \(conversation.id) opened from \(source)")
        return conversation
    }

    func send(_ text: String, about booking: Booking, as role: BookingRole) async -> MessageSendOutcome {
        guard offersChat(for: booking, as: role), !isBusy else { return .dropped }
        guard let sender else {
            logger.warning(.coaches, "Nothing is sent from booking \(booking.id): this messenger only opens conversations")
            return .dropped
        }
        isBusy = true
        defer { isBusy = false }
        let userID = booking.counterpart(for: role).id
        guard let conversation = await writtenOrStarted(with: userID) else { return .dropped }
        let (key, draft) = keptDraft(of: text, in: conversation.id)
        let outcome = await sender.send(draft, to: conversation)
        guard outcome.isSent else {
            // The next try opens the conversation anew: one that is gone is found again by its two people.
            written[userID] = nil
            return outcome
        }
        unsent[key] = nil
        written[userID] = conversation
        logger.info(.coaches,
                    "Message \(draft.clientMessageID) sent to conversation \(conversation.id) from booking \(booking.id)")
        return outcome
    }

    /// The conversation an earlier message went into, else the one the starter opens.
    private func writtenOrStarted(with userID: String) async -> SportGroup? {
        if let kept = written[userID] { return kept }
        return await conversations.start(with: userID)
    }

    /// The draft of an earlier try with these words in this conversation, else a new one; kept until it went.
    private func keptDraft(of text: String, in groupID: String) -> (key: Unsent, draft: MessageDraft) {
        var fresh = MessageDraft()
        fresh.text = text
        let key = Unsent(groupID: groupID, text: fresh.trimmedText)
        let kept = unsent[key] ?? fresh
        unsent[key] = kept
        return (key, kept)
    }
}
