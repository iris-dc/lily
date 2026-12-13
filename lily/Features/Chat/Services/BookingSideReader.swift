import Foundation

/// Which side of a booking the caller reads one of its rows from, for the tap that opens the session over that
/// side's pane. The conversation's rows say where they can (`bookingSide(of:reading:)`). Where none does (a new
/// time whose request stands on an earlier page or went with a cleared chat), what the app already holds settles
/// it, with nothing asked of the backend: a booking among the caller's own is read as the person who booked; any
/// other is a client's to a caller who is a coach, since the coach's bookings are kept by the Coaching pane alone
/// and by no store; and whoever is no coach reads as the booker, whose pane everyone has. The session's page
/// takes the booking's own word once it is read.
struct BookingSideReader {
    let identity: any IdentityProvider
    /// The caller's bookings as the person who booked.
    let bookings: any BookingsStore
    /// The caller's own coach, when there is one.
    let coach: any CoachProfileStore
    let logger: any Logging

    func side(reading row: ChatMessage, among rows: [ChatMessage]) -> BookingRole {
        if let told = rows.bookingSide(of: identity.currentUserID, reading: row) { return told }
        guard let bookingID = row.booking?.bookingId else { return .booker }
        let role = side(ofUntold: bookingID)
        logger.debug(.coaches, "Booking \(bookingID) names no side in its conversation; read as the \(role.wireName)")
        return role
    }

    /// The caller's side of a booking no row places them on.
    private func side(ofUntold bookingID: String) -> BookingRole {
        if bookings.booking(id: bookingID) != nil { return .booker }
        return coach.isCoach ? .coach : .booker
    }
}
