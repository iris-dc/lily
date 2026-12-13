import Foundation

/// Which side of its booking a booking's row was posted by, and which side a reader is on. The wire says who
/// posted a row and what happened; the two sides follow from that, so a tap on the row opens the session's page
/// over the reader's own pane. A row that tells neither is settled by `BookingSideReader`.
nonisolated extension ChatMessage {
    /// The side that posted the row, where the row itself says: the booker asks, the coach approves, declines
    /// and writes the notes, and a cancellation names its side. `nil` where it does not: a row that is no
    /// booking's, an update this build cannot name, a cancellation without a side this build knows, and a row
    /// about a new time, which either side may propose and answer.
    var bookingActor: BookingRole? {
        guard let booking, kind.isBookingNote else { return nil }
        if kind == .bookingRequested { return .booker }
        switch booking.event {
        case .approved, .declined, .notes: return .coach
        case .cancelled: return booking.cancelledBy.flatMap { $0.isUnknown ? nil : $0 }
        case .timeProposed, .timeAccepted, .timeDeclined, .timeWithdrawn, .unknown, nil: return nil
        }
    }

    /// The side `userID` reads the row from: the poster's for whoever posted it, the other one for the other
    /// person of the conversation. `nil` for a row that does not say who acted.
    func bookingSide(of userID: String?) -> BookingRole? {
        guard let actor = bookingActor else { return nil }
        if isSent(by: userID) { return actor }
        return actor == .coach ? .booker : .coach
    }
}

nonisolated extension Sequence where Element == ChatMessage {
    /// The side `userID` reads `row` from, with the conversation's other rows to go by. A row about a new time
    /// does not say which side posted it, but a person is on one side of a booking in all of its rows: any row
    /// of the same booking that names its side (the request, the coach's answer, a cancellation, the notes)
    /// places the reader for this one too. `nil` where the rows hold none: the request stands on an earlier
    /// page, went with a cleared chat, or was never posted.
    func bookingSide(of userID: String?, reading row: ChatMessage) -> BookingRole? {
        if let told = row.bookingSide(of: userID) { return told }
        guard let bookingID = row.booking?.bookingId else { return nil }
        let telling = first { $0.booking?.bookingId == bookingID && $0.bookingActor != nil }
        return telling?.bookingSide(of: userID)
    }

    /// Whether a row after `confirmation` called its session off or moved it to another time: the confirmation
    /// stays in the conversation, and then offers neither the way there nor the calendar, which are the later
    /// row's to offer or nobody's. Rows are compared by id, which is their order in time.
    func supersede(_ confirmation: ChatMessage) -> Bool {
        guard let bookingID = confirmation.booking?.bookingId else { return false }
        return contains { row in
            guard row.kind == .bookingUpdate, row.id > confirmation.id, let later = row.booking else { return false }
            return later.bookingId == bookingID && (later.event == .cancelled || later.event == .timeAccepted)
        }
    }
}
