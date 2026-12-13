import Foundation

/// The `pack` a `pack_update` row carries: which pack of sessions it is about and whose (the id and the coach
/// together find it), the offer's name, the pack's size and price as they stood when the row was posted, what
/// happened, and on a close which side closed it. Only the id is counted on: everything else is read where the
/// row brings it, so a row of a backend that sends less still decodes and draws what it has. The row carries
/// neither the pack's status nor what is left of it: the pack does.
nonisolated struct PackRef: Hashable, Codable, Sendable {
    let packId: String
    let coachId: String?
    let offerName: String?
    /// How many sessions the pack holds.
    let sessions: Int?
    /// The whole pack's price.
    let price: Price?
    let event: PackEvent?
    let closedBy: BookingRole?

    init(packId: String,
         coachId: String? = nil,
         offerName: String? = nil,
         sessions: Int? = nil,
         price: Price? = nil,
         event: PackEvent? = nil,
         closedBy: BookingRole? = nil) {
        self.packId = packId
        self.coachId = coachId
        self.offerName = offerName
        self.sessions = sessions
        self.price = price
        self.event = event
        self.closedBy = closedBy
    }

    /// The side of the pack `userID` reads the row from: the coach's exactly when they are the pack's coach, the
    /// side of the person who asked otherwise, which is also the pane everyone has (a guest, a row that names no
    /// coach).
    func side(of userID: String?) -> BookingRole {
        guard let userID, let coachId else { return .booker }
        return coachId == userID ? .coach : .booker
    }
}
