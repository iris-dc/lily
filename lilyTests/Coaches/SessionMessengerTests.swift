import Foundation
import Testing
@testable import lily

/// The conversation a session's card or page opens, and the message one is sent from outside its chat: with the
/// other side of the booking, one thing at a time, and only where a conversation can be offered.
@MainActor
struct SessionMessengerTests {
    private let conversations = FakeConversationStarter()
    private let sender = FakeRoomMessageSender()
    private let logger = SpyLogger()
    private let booking = Booking.fixture(id: "session")
    private let conversation = SportGroup.conversationFixture()

    private func makeMessenger(chatIsOn: Bool = true) -> SessionMessenger {
        SessionMessenger(conversations: conversations, sender: sender, logger: logger, chatIsOn: chatIsOn)
    }

    @Test func theConversationIsWithTheOtherSideOfTheBooking() async {
        let messenger = makeMessenger()
        #expect(messenger.offersChat(for: booking, as: .booker) && messenger.offersChat(for: booking, as: .coach))

        let withCoach = await messenger.conversation(for: booking, as: .booker)
        let withBooker = await messenger.conversation(for: booking, as: .coach)

        #expect(withCoach == conversations.result && withBooker == conversations.result)
        #expect(conversations.startedWith == ["coach-1", TestFixtures.user.id])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "opened from booking session") == 2)
    }

    /// Chat can be pulled from a build, and an account that is gone takes no message: nothing is offered and
    /// nothing is started.
    @Test func noConversationIsOfferedWithoutChatOrWithADeletedAccount() async {
        let gone = Booking.fixture(coach: .fixture(deleted: true))
        let messenger = makeMessenger()
        #expect(!messenger.offersChat(for: gone, as: .booker))
        #expect(messenger.offersChat(for: gone, as: .coach), "the person who booked is still there for the coach")
        #expect(await messenger.conversation(for: gone, as: .booker) == nil)

        let withoutChat = makeMessenger(chatIsOn: false)
        #expect(!withoutChat.offersChat(for: booking, as: .booker))
        #expect(await withoutChat.conversation(for: booking, as: .booker) == nil)
        #expect(conversations.startedWith.isEmpty)
    }

    /// A second tap while a conversation is opening is dropped, and the circle is free again after it.
    @Test func aSecondTapWhileOneIsOpeningIsDropped() async {
        let messenger = makeMessenger()
        conversations.holdsRequests = true

        let first = Task { await messenger.conversation(for: booking, as: .booker) }
        await settle { conversations.isHolding }
        #expect(await messenger.conversation(for: booking, as: .booker) == nil)
        #expect(conversations.startedWith.count == 1)

        conversations.releaseRequests()
        #expect(await first.value == conversations.result)
        #expect(await messenger.conversation(for: booking, as: .booker) == conversations.result)
    }

    /// A conversation that did not start was reported by the starter; nothing opens and nothing is logged as open.
    @Test func aConversationThatDidNotStartOpensNothing() async {
        conversations.result = nil

        #expect(await makeMessenger().conversation(for: booking, as: .booker) == nil)
        #expect(conversations.startedWith == ["coach-1"])
        #expect(!logger.hasLine(in: .coaches, mentioning: "opened from booking"))
    }

    /// A card about someone with no booking, who asks for a pack, opens the conversation by the person alone:
    /// by the rules a booking's has, and through the same gate, so one screen still opens one at a time.
    @Test func aPersonWithNoBookingIsWrittenToByTheSameRules() async {
        let messenger = makeMessenger()
        let piotr = SessionCounterpart(id: "u-piotr", name: "Piotr", isDeleted: false)
        let gone = SessionCounterpart(id: "u-gone", name: AppBranding.DeletedUser.name, isDeleted: true)
        #expect(messenger.offersChat(with: piotr) && !messenger.offersChat(with: gone))
        #expect(!makeMessenger(chatIsOn: false).offersChat(with: piotr))

        conversations.holdsRequests = true
        let first = Task { await messenger.conversation(with: piotr) }
        await settle { conversations.isHolding }
        #expect(await messenger.conversation(for: booking, as: .booker) == nil, "a booking's waits for the person's")
        #expect(await messenger.conversation(with: piotr) == nil)
        conversations.releaseRequests()
        #expect(await first.value == conversations.result)
        #expect(await messenger.conversation(with: gone) == nil)

        #expect(conversations.startedWith == ["u-piotr"], "one start: not for a tap while it was out, nor for one who is gone")
        #expect(logger.count(in: .coaches, at: .info, mentioning: "opened from the card of user u-piotr") == 1)
        #expect(!logger.hasLine(in: .coaches, mentioning: "opened from booking"))
    }

    /// A message goes into the conversation with the other side as one draft carrying the words; the next one
    /// goes into the conversation the first opened, at the cost of its send alone. No line carries the words.
    @Test func aMessageGoesIntoTheConversationAndTheNextCostsItsSendAlone() async {
        let messenger = makeMessenger()

        #expect(await messenger.send("Hello", about: booking, as: .booker).isSent)
        #expect(await messenger.send("See you", about: booking, as: .booker).isSent)

        #expect(sender.sent.map(\.draft.text) == ["Hello", "See you"])
        #expect(sender.sent.map(\.groupID) == [conversation.id, conversation.id])
        #expect(conversations.startedWith == ["coach-1"], "the conversation is opened once")
        let line = "sent to conversation \(conversation.id) from booking session"
        #expect(logger.count(in: .coaches, at: .info, mentioning: line) == 2)
        #expect(!logger.entries.contains { $0.message.contains("Hello") || $0.message.contains("See you") })
    }

    /// The coach's message goes to whoever booked.
    @Test func theCoachsMessageGoesToWhoeverBooked() async {
        #expect(await makeMessenger().send("See you", about: booking, as: .coach).isSent)
        #expect(conversations.startedWith == [TestFixtures.user.id] && sender.sent.count == 1)
    }

    /// Words that did not go keep their message id for the next try, so the backend answers a message it stored
    /// after all instead of storing a second; the conversation is opened anew for that try. Once they went, the
    /// same words are another message.
    @Test func wordsThatDidNotGoAreSentAgainUnderTheSameId() async {
        let messenger = makeMessenger()
        sender.result = false
        #expect(await messenger.send("Hello", about: booking, as: .booker).isSent == false)

        sender.result = true
        #expect(await messenger.send(" Hello ", about: booking, as: .booker).isSent)
        #expect(await messenger.send("Hello", about: booking, as: .booker).isSent)

        let ids = sender.sent.map(\.draft.clientMessageID)
        #expect(ids.count == 3 && ids[0] == ids[1] && ids[2] != ids[0])
        #expect(conversations.startedWith.count == 2, "a send that failed opens the conversation again; one that went keeps it")
    }

    /// What failed a message is answered to the screen, which paces itself by it; a message whose conversation
    /// did not open tells of no failure of the sender's.
    @Test func aMessageThatFailedAnswersWhatFailedIt() async {
        let messenger = makeMessenger()
        sender.result = false
        sender.failure = .rateLimited(retryAfter: 30)

        let refused = await messenger.send("Hello", about: booking, as: .booker)
        #expect(refused == .failed(.rateLimited(retryAfter: 30)))

        conversations.result = nil
        let unopened = await messenger.send("Hello", about: booking, as: .booker)
        #expect(unopened == .dropped && sender.sent.count == 1, "the starter reported that one")

        conversations.result = conversation
        sender.failure = .network
        let offline = await messenger.send("Hello", about: booking, as: .booker)
        #expect(offline == .failed(.network))

        sender.result = true
        let went = await messenger.send("Hello", about: booking, as: .booker)
        #expect(went == .sent)
    }

    /// Nothing is sent where no conversation is offered, by a messenger that only opens conversations, or after
    /// a conversation that did not open, which the starter reported.
    @Test func nothingIsSentWhereNoConversationIsOfferedOrOpens() async {
        let gone = Booking.fixture(coach: .fixture(deleted: true))
        #expect(await makeMessenger().send("Hello", about: gone, as: .booker).isSent == false)
        #expect(await makeMessenger(chatIsOn: false).send("Hello", about: booking, as: .booker).isSent == false)
        let opensOnly = SessionMessenger(conversations: conversations, logger: logger, chatIsOn: true)
        #expect(await opensOnly.send("Hello", about: booking, as: .booker).isSent == false)
        #expect(conversations.startedWith.isEmpty && sender.sent.isEmpty)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "only opens conversations") == 1)

        conversations.result = nil
        #expect(await makeMessenger().send("Hello", about: booking, as: .booker).isSent == false)
        #expect(conversations.startedWith == ["coach-1"] && sender.sent.isEmpty)
    }

    /// While a message is on its way a second one is dropped, and so is a conversation asked for: one screen
    /// does one thing at a time. The messenger is free again once the message went.
    @Test func aSecondMessageWhileOneIsOnItsWayIsDropped() async {
        let messenger = makeMessenger()
        sender.holdsRequests = true

        let first = Task { await messenger.send("Hello", about: booking, as: .booker).isSent }
        await settle { sender.isHolding }
        #expect(await messenger.send("Again", about: booking, as: .booker).isSent == false)
        #expect(await messenger.conversation(for: booking, as: .booker) == nil)
        #expect(sender.sent.count == 1 && conversations.startedWith.count == 1)

        sender.releaseRequests()
        #expect(await first.value)
        #expect(await messenger.send("Again", about: booking, as: .booker).isSent)
        #expect(sender.sent.map(\.draft.text) == ["Hello", "Again"])
    }
}
