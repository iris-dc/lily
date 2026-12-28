import Foundation

/// A message of the caller's that the backend has not confirmed: shown at once as a faded bubble, replaced by the
/// stored message when the answer or the live echo arrives, or marked failed with Retry. In memory only.
nonisolated struct PendingMessage: Identifiable, Hashable, Sendable {
    enum State: Hashable, Sendable {
        case sending
        case failed
    }

    /// What a refused send left of the attachments, which decides what Retry does.
    enum AttachmentLoss: Hashable, Sendable {
        /// The backend no longer holds the uploads the message names (it keeps an unsent one for a day): Retry puts
        /// the files up again under new tickets before it sends.
        case uploads
        /// A file is no longer on the device either: nothing is left to send, and the bubble offers Delete alone.
        case files
    }

    /// Why another try of the same message cannot go through, which leaves the bubble Delete alone. A room the
    /// caller is out of is none: its bubbles go with it (`RealtimeSessionController.onRoomRemoved`). What a
    /// message says is none either: nothing judges its words.
    enum DeadEnd: Hashable, Sendable {
        /// The room takes no attachment of this kind or size, or no poll, and would refuse it again.
        case refused

        /// The refusals of a send that no repeat of the same message changes; `nil` for every other failure.
        init?(_ refusal: AppError) {
            switch refusal {
            case .attachmentTypeNotAllowed, .attachmentTooLarge, .pollsNotAllowed: self = .refused
            default: return nil
            }
        }
    }

    let clientMessageID: String
    let text: String
    let sentAt: Date
    /// The quote the bubble shows and the retry sends; dropped once the backend said the original is gone.
    private(set) var replyTo: ReplyQuote?
    /// The pictures the bubble previews from their files on the device, and the retry names again; replaced by the
    /// same files under new tickets once they went up again.
    private(set) var attachments: [AttachmentDraft]
    /// A poll the bubble previews without votes, and the retry sends again.
    let poll: PollDraft?
    var state: State = .sending
    private(set) var attachmentLoss: AttachmentLoss?
    private(set) var deadEnd: DeadEnd?
    /// The share of each file's bytes sent so far while the files go up again, by draft id; `nil` when none does.
    private(set) var uploadShares: [String: Double]?

    var id: String { clientMessageID }
    var hasFailed: Bool { state == .failed }
    /// Whether a tap may send it again: never once its files left the device or the backend refused it for good.
    var canRetry: Bool { hasFailed && attachmentLoss != .files && deadEnd == nil }
    /// Whether the files go up again before the next send.
    var needsUpload: Bool { attachmentLoss == .uploads }
    /// The files are going up again right now: the bubble shows their rings and offers Stop.
    var isUploadingAgain: Bool { state == .sending && uploadShares != nil }
    /// The attachments as the bubble draws them: each under its ring while the files go up again.
    var shownAttachments: [AttachmentDraft] {
        guard let uploadShares else { return attachments }
        return attachments.map { $0.updating(state: .uploading(uploadShares[$0.id] ?? 0)) }
    }

    init(draft: MessageDraft, sentAt: Date) {
        clientMessageID = draft.clientMessageID
        text = draft.trimmedText
        replyTo = draft.replyTo
        attachments = draft.attachments
        poll = draft.poll
        self.sentAt = sentAt
    }

    /// The draft to send again, with the same id so the backend replays instead of duplicating.
    var draft: MessageDraft {
        var draft = MessageDraft(clientMessageID: clientMessageID)
        draft.text = text
        draft.replyTo = replyTo
        draft.attachments = attachments
        draft.poll = poll
        return draft
    }

    func deleteLocalFiles() {
        attachments.forEach { $0.deleteLocalFiles() }
    }

    /// The send failed and said this of the attachments, or that no repeat can go through; `nil` leaves what an
    /// earlier failure said. An upload made again is over either way.
    mutating func fail(losing loss: AttachmentLoss? = nil, for deadEnd: DeadEnd? = nil) {
        state = .failed
        attachmentLoss = loss ?? attachmentLoss
        self.deadEnd = deadEnd ?? self.deadEnd
        uploadShares = nil
    }

    /// The files start going up again, none of their bytes sent yet.
    mutating func beginUpload() {
        uploadShares = [:]
    }

    /// One file's share of bytes sent, while the files go up again; told later than that, it is dropped.
    mutating func noteUpload(of draftID: String, share: Double) {
        uploadShares?[draftID] = share
    }

    /// The files went up again: the next send names these uploads.
    mutating func adopt(_ uploaded: [AttachmentDraft]) {
        attachments = uploaded
        attachmentLoss = nil
        uploadShares = nil
    }

    /// The same message as a plain one, for a retry after `REPLY_TARGET_NOT_FOUND`.
    func droppingReply() -> PendingMessage {
        var copy = self
        copy.replyTo = nil
        return copy
    }
}
