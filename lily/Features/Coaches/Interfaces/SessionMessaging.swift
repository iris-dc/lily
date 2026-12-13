import Foundation

/// The conversation a session's card or page offers: the direct one with the other side of the booking. A card
/// about a person with no booking yet, who asked a coach for a pack, offers the same one by the person alone.
protocol SessionMessaging {
    /// Whether a conversation with `person` is offered: chat can be pulled from a build, and an account that is
    /// gone takes no message.
    func offersChat(with person: SessionCounterpart) -> Bool
    /// Opens (or reopens) the conversation with `person`. `nil` where none is offered, while another one is
    /// opening, and after a failure, which was reported.
    func conversation(with person: SessionCounterpart) async -> SportGroup?
    /// Whether the side `role` is on is offered a conversation about `booking`: chat can be pulled from a build,
    /// and an account that is gone takes no message.
    func offersChat(for booking: Booking, as role: BookingRole) -> Bool
    /// Opens (or reopens) that conversation. `nil` where none is offered, while another one is opening, and after
    /// a failure, which was reported.
    func conversation(for booking: Booking, as role: BookingRole) async -> SportGroup?
    /// Opens that conversation and sends `text` there as one ordinary message, the way a chat sends what is typed
    /// in it. `.dropped` where no conversation is offered, while another message or conversation is on its way and
    /// where the conversation did not open (its starter reported why); `.failed` after a send that failed, which
    /// was reported.
    func send(_ text: String, about booking: Booking, as role: BookingRole) async -> MessageSendOutcome
}
