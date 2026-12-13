import Foundation

/// Body of `POST /api/bookings/{id}/approve` when the coach sends a message with the approval. An approval
/// without one has no body at all, so there is no payload for a blank message.
nonisolated struct ApproveBookingPayload: Encodable, Equatable, Sendable {
    let message: String

    init?(message: String?) {
        guard let message = message.nonBlankTrimmed else { return nil }
        self.message = message
    }
}

/// Body of `PUT /api/me/coach/invitation`: the text the coach usually sends with an approval. A blank text is
/// omitted, never sent as `null`, and clears what is stored.
nonisolated struct CoachInvitationPayload: Encodable, Equatable, Sendable {
    let text: String?

    init(text: String?) {
        self.text = text.nonBlankTrimmed
    }
}
