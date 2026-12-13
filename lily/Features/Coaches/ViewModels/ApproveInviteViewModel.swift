import Foundation
import Observation

/// The sheet a coach approves a request on. It opens on the invitation composed for the request: one generated
/// line, then the coach's usual text as the own-coach store holds it. Either button approves through the screen
/// that raised the sheet, which runs the write as it runs its others and closes the sheet once the request is
/// answered; this model only keeps the sheet locked for the wait. After an approval that landed, and with the
/// switch on, what the coach wrote beyond the line for this person becomes their usual text, and a stored one
/// they left nothing of is removed. A failure of that save was reported by the store and is logged here; it
/// changes nothing about the approval.
@Observable
final class ApproveInviteViewModel {
    let booking: Booking
    /// How the sheet words the session's day and time: in the app's language, on the coach's own clock.
    let format: SessionTimeFormat
    /// The field's text and what is judged of it.
    var invitation: ApproveInvitation {
        // A switch turned on to keep a text never comes to mean removing the stored one, nor the reverse.
        didSet { if invitation.removesUsual != oldValue.removesUsual { savesUsualText = false } }
    }
    /// The switch under the field, "Save as my usual text" or the removal of the stored one: off until the
    /// coach turns it on.
    var savesUsualText = false
    /// An approval is out, or the save of the usual text that follows it. The buttons stay as they are; a
    /// second tap is dropped.
    private(set) var isApproving = false

    private let store: any CoachProfileStore
    private let logger: any Logging
    private let approval: (String?) async -> Bool

    /// `calendar` is the device's; the sheet reads it on the coach's clock, as the Coaching pane does. `approval`
    /// sends the approval with the message it is given, or without one, and answers whether it landed.
    init(booking: Booking,
         store: any CoachProfileStore,
         logger: any Logging,
         locale: Locale = AppLocale.locale,
         calendar: Calendar = .current,
         approval: @escaping (String?) async -> Bool) {
        self.booking = booking
        self.store = store
        self.logger = logger
        self.approval = approval
        var calendar = calendar
        calendar.timeZone = store.coach?.zone ?? booking.zone
        let format = SessionTimeFormat(locale: locale, calendar: calendar)
        self.format = format
        invitation = ApproveInvitation(booking: booking, usualText: store.coach?.invitationText, format: format)
    }

    /// What is asked for, as the request's card on the pane says it to the coach: a session taken from a pack
    /// names the pack where a price would stand, since nothing is paid for it by itself.
    var offerLine: String { booking.offerFact }
    /// "From a pack of 5" for a session taken from a pack, which stands where a price would be told.
    var packLine: String? { booking.packLine(for: .coach) }

    /// "Approve and send": the approval with the field's text. Nothing while there is no text to send, or more
    /// than the backend takes.
    func send() async {
        guard invitation.canSend else { return }
        await approve(with: invitation.message)
    }

    /// "Approve without a message".
    func approveWithoutMessage() async {
        await approve(with: nil)
    }

    private func approve(with message: String?) async {
        guard !isApproving else { return }
        // Read at the tap: the sheet is gone once the approval has landed. The switch counts only while it is
        // drawn, and no usual part with it on is the removal of the stored text, not "do not save".
        let changesUsual = savesUsualText && invitation.offersSavingUsual
        let usual = invitation.usualPart
        isApproving = true
        defer { isApproving = false }
        guard await approval(message), changesUsual else { return }
        let saved = await store.saveInvitation(usual)
        if !saved {
            let wanted = usual == nil ? "removed" : "saved"
            logger.warning(.coaches, "Booking \(booking.id) is approved; the usual invitation was not \(wanted)")
        }
    }
}
