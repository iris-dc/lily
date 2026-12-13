import Foundation

/// What this device remembers of how a caller answered the ways into coaching: whether they put the card on Find
/// away. Kept per caller, a guest being one, and gone with the session; a hint, so a lost one only brings the card
/// back.
protocol CoachDoorHints {
    /// Whether `userID` (`nil` for a guest) put Find's card away on this device.
    func isCardPutAway(for userID: String?) -> Bool
    /// `userID` said "Not now" to Find's card.
    func putCardAway(for userID: String?)
}
