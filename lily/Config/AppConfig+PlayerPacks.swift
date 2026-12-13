import Foundation

nonisolated extension AppConfig.Lists {
    /// The pack requests a caller sent from this device and never saw land, each with the id it went out under.
    static let packRequestsSnapshot = "pack-requests"
}

nonisolated extension AppConfig.Coaches {
    /// How many such requests the device keeps per caller; the oldest goes first.
    static let keptPackRequests = 20
}
