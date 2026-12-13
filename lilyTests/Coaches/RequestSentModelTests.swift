import Foundation
import Testing
@testable import lily

/// "Say hello" on the page of a request that was sent: a ready line goes to the coach once, the field's text goes
/// and the field clears, a message that did not go leaves everything to be sent again, one message is out at a
/// time, one refused as one too many pauses the page as it would a chat, and nothing is offered where the coach
/// cannot be written to.
@MainActor
struct RequestSentModelTests {
    private let conversations = FakeConversationStarter()
    private let sender = FakeRoomMessageSender()
    private let logger = SpyLogger()
    private let clock = DateClock()
    private let booking = Booking.fixture(id: "session")
    private let conversation = SportGroup.conversationFixture()

    private func makeModel(for booking: Booking? = nil, chatIsOn: Bool = true) -> RequestSentModel {
        let messenger = SessionMessenger(conversations: conversations, sender: sender, logger: logger, chatIsOn: chatIsOn)
        return RequestSentModel(booking: booking ?? self.booking,
                                moment: Date(timeIntervalSince1970: 1_799_000_000),
                                messaging: messenger,
                                logger: logger,
                                now: { [clock] in clock.now })
    }

    @Test func aReadyLineGoesToTheCoachOnceAndThenStandsAsSent() async {
        let model = makeModel()
        #expect(model.offersHello && !model.isSent(.firstSession))

        await model.send(.firstSession)
        await model.send(.firstSession)

        #expect(model.isSent(.firstSession) && !model.isSent(.whatToBring) && !model.isSending)
        #expect(sender.sent.map(\.draft.text) == [HelloLine.firstSession.text])
        #expect(sender.sent.map(\.groupID) == [conversation.id] && conversations.startedWith == ["coach-1"])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "first-session message from booking session went") == 1)
        let words = HelloLine.firstSession.text
        #expect(!logger.entries.contains { $0.message.contains(words) }, "no line carries the words")
    }

    @Test func theFieldsTextGoesAsOneMessageAndTheFieldClears() async {
        let model = makeModel()
        #expect(!model.hasTextToSend)
        model.text = "  See you on Saturday  "
        #expect(model.hasTextToSend)

        await model.sendText()

        #expect(model.text.isEmpty && !model.hasTextToSend && !model.isSending)
        #expect(sender.sent.map(\.draft.trimmedText) == ["See you on Saturday"])
        #expect(logger.count(in: .coaches, at: .info, mentioning: "typed message from booking session went") == 1)
        #expect(!logger.entries.contains { $0.message.contains("Saturday") }, "no line carries the words")
    }

    /// A failure was reported by whoever sends. The text stays in the field and the line stays to be tapped
    /// again, and the next try carries the id of the first, so a message stored after all is not stored twice.
    @Test func aMessageThatDidNotGoKeepsItsWordsAndGoesAgainUnderItsId() async {
        let model = makeModel()
        sender.result = false
        model.text = "See you on Saturday"

        await model.sendText()
        await model.send(.whatToBring)

        #expect(model.text == "See you on Saturday" && !model.isSent(.whatToBring) && !model.isSending)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "did not go") == 2)

        sender.result = true
        await model.sendText()
        await model.send(.whatToBring)

        #expect(model.text.isEmpty && model.isSent(.whatToBring))
        let ids = sender.sent.map(\.draft.clientMessageID)
        #expect(ids.count == 4 && ids[0] == ids[2] && ids[1] == ids[3] && ids[0] != ids[1])
    }

    /// A conversation that did not open was reported by the starter: nothing is sent and nothing is lost.
    @Test func aConversationThatDidNotOpenSendsNothing() async {
        let model = makeModel()
        conversations.result = nil
        model.text = "Hello"

        await model.sendText()
        await model.send(.whereToMeet)

        #expect(sender.sent.isEmpty && model.text == "Hello" && !model.isSent(.whereToMeet))
    }

    @Test func aSendWhileOneIsOutIsDropped() async {
        let model = makeModel()
        sender.holdsRequests = true
        let first = Task { await model.send(.firstSession) }
        await settle { sender.isHolding }
        #expect(model.isSending && !model.canSendNow && !model.isSent(.firstSession))

        model.text = "Hello"
        #expect(model.hasTextToSend, "the field keeps its say; the page shows its controls off by `canSendNow`")
        await model.sendText()
        await model.send(.whatToBring)
        #expect(sender.sent.count == 1 && model.text == "Hello" && !model.isSent(.whatToBring))
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "is dropped") == 2)

        sender.releaseRequests()
        await first.value
        #expect(model.isSent(.firstSession) && !model.isSending && model.canSendNow)

        await model.sendText()
        #expect(sender.sent.count == 2 && model.text.isEmpty, "what was dropped can be sent once the first went")
    }

    /// Words typed while their message was on its way are not the words that went: they stay.
    @Test func wordsTypedWhileAMessageWasOnItsWayStay() async {
        let model = makeModel()
        model.text = "Hello"
        sender.holdsRequests = true
        let send = Task { await model.sendText() }
        await settle { sender.isHolding }

        model.text = "Hello, and one more thing"
        sender.releaseRequests()
        await send.value

        #expect(model.text == "Hello, and one more thing" && sender.sent.map(\.draft.text) == ["Hello"])
    }

    /// The backend refused a message as one too many and named its wait: "Say hello" pauses for that long, as a
    /// chat's composer does, so no tap earns a second refusal. What was asked for meanwhile is dropped and stays
    /// to be sent, the refused line under the id it first went out with.
    @Test func aMessageRefusedAsOneTooManyPausesSayHelloForAsLongAsTheBackendAsked() async {
        let model = makeModel()
        sender.result = false
        sender.failure = .rateLimited(retryAfter: 7)
        model.text = "Hello"

        await model.send(.firstSession)

        #expect(model.isCoolingDown && model.cooldownSeconds == 7 && !model.canSendNow && !model.isSending)
        #expect(logger.count(in: .coaches, at: .warning, mentioning: "booking session are paused for") == 1)

        sender.result = true
        await model.send(.firstSession)
        await model.send(.whatToBring)
        await model.sendText()
        #expect(sender.sent.count == 1 && !model.isSent(.firstSession) && !model.isSent(.whatToBring))
        #expect(model.text == "Hello" && model.hasTextToSend)
        #expect(logger.count(in: .coaches, at: .debug, mentioning: "are paused", "is dropped") == 3)

        clock.advance(by: 6)
        #expect(model.isCoolingDown && model.cooldownSeconds == 1)
        clock.advance(by: 1)
        #expect(!model.isCoolingDown && model.cooldownSeconds == nil && model.canSendNow)

        await model.send(.firstSession)
        await model.sendText()
        #expect(model.isSent(.firstSession) && model.text.isEmpty)
        let ids = sender.sent.map(\.draft.clientMessageID)
        #expect(ids.count == 3 && ids[0] == ids[1] && ids[2] != ids[0])
    }

    /// A refusal that names no wait pauses for the chat's own; any other failure pauses nothing, so the next
    /// tap is a try.
    @Test func aRefusalThatNamesNoWaitPausesForTheChatsOwnAndAnyOtherFailurePausesNothing() async {
        let model = makeModel()
        sender.result = false
        await model.send(.whatToBring)
        #expect(!model.isCoolingDown && model.cooldownUntil == nil && model.canSendNow, "a lost connection pauses nothing")

        sender.failure = .rateLimited(retryAfter: nil)
        await model.send(.whatToBring)

        #expect(sender.sent.count == 2 && !model.canSendNow)
        #expect(model.cooldownUntil == clock.now.addingTimeInterval(AppConfig.Chat.rateLimitCooldownFallback))
        #expect(model.cooldownSeconds == Int(AppConfig.Chat.rateLimitCooldownFallback))
    }

    /// Chat can be pulled from a build, a coach's account can be gone, and a page can be built with no way to
    /// write: nothing of "Say hello" is offered, and nothing is sent.
    @Test func whereTheCoachCannotBeWrittenToNothingIsOffered() async {
        let unwired = RequestSentModel(booking: booking, moment: .now, messaging: nil, logger: logger)
        let gone = Booking.fixture(coach: .fixture(deleted: true))
        let models = [makeModel(for: gone), makeModel(chatIsOn: false), unwired]

        for model in models {
            #expect(!model.offersHello)
            model.text = "Hello"
            await model.send(.firstSession)
            await model.sendText()
            #expect(!model.isSent(.firstSession) && model.text == "Hello" && !model.isSending)
        }
        #expect(sender.sent.isEmpty && conversations.startedWith.isEmpty)
    }

    @Test func blankWordsAndTooManyAreNotSent() async {
        let model = makeModel()
        model.text = "   \n "
        #expect(!model.hasTextToSend && !model.isTextTooLong)
        await model.sendText()

        model.text = String(repeating: "a", count: AppConfig.Chat.messageMaxLength + 1)
        #expect(model.isTextTooLong && !model.hasTextToSend)
        await model.sendText()
        #expect(sender.sent.isEmpty)

        model.text = String(repeating: "a", count: AppConfig.Chat.messageMaxLength)
        #expect(!model.isTextTooLong && model.hasTextToSend)
    }

    /// The field names the coach by the first word of their name; a first word that is an initial or a title is
    /// no name to call someone by, so the whole name stands.
    @Test func theCoachIsCalledByTheFirstWordOfTheirName() {
        #expect(makeModel().coachCalledName == "Marta")
        #expect("Marta".calledName == "Marta" && "  Marta  Kowalska".calledName == "Marta")
        #expect("Dr. Anna Schmidt".calledName == "Dr. Anna Schmidt" && "J. Okafor".calledName == "J. Okafor")
        #expect("".calledName.isEmpty)
    }

    @Test func theReadyLinesAreThreeAndNamedForIdentifiersAndLogs() {
        #expect(HelloLine.allCases.map(\.rawValue) == ["first-session", "what-to-bring", "where-to-meet"])
        #expect(Set(HelloLine.allCases.map(\.text)).count == HelloLine.allCases.count)
        #expect(AccessibilityIdentifiers.sayHelloLine(.whatToBring) == "say-hello-line-what-to-bring")
    }
}
