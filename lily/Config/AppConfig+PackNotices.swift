import Foundation

nonisolated extension AppConfig.Push.Payload {
    /// The pack of sessions a pack's push is about, as Laurel's `PackUpdatePush` writes it beside
    /// `recipientRole`. Such a push goes out under the bookings' `kind` (`bookingUpdate`, the one name a device
    /// mutes both by) and carries no `bookingId`.
    static let packID = "packId"
}
