import Foundation
import Observation

/// What a session request's sheet shows once the request went through: the booking as it now waits, and "Say
/// hello", a first message to the coach one tap away. A ready line and the field's text each go out as one
/// ordinary chat message. A ready line goes once and then stands as sent; the field clears when its text went and
/// keeps it after a failure, which whoever sends reported. One message is on its way at a time, and after one the
/// backend refused as one too many nothing goes for as long as it asked, as in a chat: the page shows its controls
/// off meanwhile (`canSendNow`), and what is asked for all the same is dropped. Where no conversation is offered
/// with the coach, nothing of "Say hello" is.
@Observable
final class RequestSentModel {
    let booking: Booking
    /// When the request went through: what the card words the session's day against.
    let moment: Date
    /// What the field holds.
    var text = ""
    private(set) var sentLines: Set<HelloLine> = []
    /// A message is on its way; the sheet stays until it is answered.
    private(set) var isSending = false
    /// Until when the backend asked for no more messages; one that has passed asks nothing.
    private(set) var cooldownUntil: Date?

    private let messaging: (any SessionMessaging)?
    private let logger: any Logging
    private let now: () -> Date

    init(booking: Booking,
         moment: Date,
         messaging: (any SessionMessaging)?,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.booking = booking
        self.moment = moment
        self.messaging = messaging
        self.logger = logger
        self.now = now
    }

    /// Whether the coach can be written to: chat is in the build and their account is still there.
    var offersHello: Bool { messaging?.offersChat(for: booking, as: .booker) ?? false }

    /// The coach as the field names them.
    var coachCalledName: String { booking.shownCoachName.calledName }

    var isTextTooLong: Bool { draft.issues.contains(.tooLong) }

    /// Whether the field holds words a message could carry, whether or not one can go right now.
    var hasTextToSend: Bool { draft.isValid }

    /// The pause the backend asked for has not passed. It follows the clock, not a stored value: the page reads
    /// it again as its caption counts down.
    var isCoolingDown: Bool { cooldownUntil.map { $0 > now() } ?? false }

    /// Whole seconds left of that pause, for the page's caption; `nil` when none runs.
    var cooldownSeconds: Int? {
        cooldownUntil.map { Int($0.timeIntervalSince(now()).rounded(.up)) }.flatMap { $0 > 0 ? $0 : nil }
    }

    /// Whether a tap sends: no message is on its way and no pause runs. The page draws the ready lines and the
    /// send control off while it does not, so a tap that would be dropped is not offered.
    var canSendNow: Bool { !isSending && !isCoolingDown }

    func isSent(_ line: HelloLine) -> Bool {
        sentLines.contains(line)
    }

    /// Sends a ready line, once: a line that went is not sent again.
    func send(_ line: HelloLine) async {
        guard !isSent(line), await deliver(line.text, named: line.rawValue) else { return }
        sentLines.insert(line)
    }

    /// Sends what the field holds. The field clears when it went, unless other words were typed meanwhile.
    func sendText() async {
        let words = text
        guard hasTextToSend, await deliver(words, named: Self.typedName) else { return }
        if text == words { text = "" }
    }

    /// How a log line names the field's text, beside the ready lines' names.
    private static let typedName = "typed"

    /// The field's text as a chat judges what is typed in it: neither blank words nor too many are sent.
    private var draft: MessageDraft {
        var typed = MessageDraft(clientMessageID: Self.typedName)
        typed.text = text
        return typed
    }

    private func deliver(_ words: String, named name: String) async -> Bool {
        guard let messaging, offersHello else { return false }
        guard !isSending else {
            logger.debug(.coaches, "A message is on its way from booking \(booking.id); the \(name) one is dropped")
            return false
        }
        guard !isCoolingDown else {
            logger.debug(.coaches, "Messages from booking \(booking.id) are paused; the \(name) one is dropped")
            return false
        }
        isSending = true
        defer { isSending = false }
        let outcome = await messaging.send(words, about: booking, as: .booker)
        guard outcome.isSent else {
            pause(after: outcome)
            logger.warning(.coaches, "The \(name) message from booking \(booking.id) did not go; it stays to be sent again")
            return false
        }
        logger.info(.coaches, "The \(name) message from booking \(booking.id) went to its coach")
        return true
    }

    /// The rule a chat keeps after a message refused as one too many: nothing more is sent for as long as the
    /// backend asked, or for the chat's own pause where it named none. Any other failure pauses nothing.
    private func pause(after outcome: MessageSendOutcome) {
        guard case .failed(.rateLimited(let retryAfter)) = outcome else { return }
        let seconds = retryAfter ?? AppConfig.Chat.rateLimitCooldownFallback
        cooldownUntil = now().addingTimeInterval(seconds)
        logger.warning(.coaches, "Messages from booking \(booking.id) are paused for \(seconds) s, as the backend asked")
    }
}
