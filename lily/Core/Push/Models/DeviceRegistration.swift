import Foundation

/// Body of `PUT /api/me/devices`: the token the system handed the app, where it came from, and the language the app
/// shows, which the backend's reminder push follows.
nonisolated struct DeviceRegistrationPayload: Encodable, Equatable, Sendable {
    let token: String
    let platform: String
    let environment: PushEnvironment
    let appVersion: String
    let locale: String
    /// The push kinds this device muted, sorted; empty when everything may come.
    let mutedKinds: [String]
}

/// The registration as the backend stored it; the token comes back in lower case.
nonisolated struct DeviceRegistration: Decodable, Equatable, Sendable {
    let token: String
    let environment: PushEnvironment
    let registeredAt: Date
}

/// Answer of `DELETE /api/me/devices/{token}`; `removed` is false when the token was not registered.
nonisolated struct DeviceRemoval: Decodable, Equatable, Sendable {
    let token: String
    let removed: Bool
}

/// What this device last told the backend, kept in `UserDefaults` so a launch repeats only a changed or stale one.
/// `locale` is optional because registrations stored before the app spoke more than one language have none.
nonisolated struct LastDeviceRegistration: Codable, Equatable, Sendable {
    let token: String
    let userID: String
    let locale: String?
    /// Optional like `locale`: registrations stored before the mutes existed have none, and read as none muted.
    let mutedKinds: [String]?
    let registeredAt: Date

    /// Whether registering `payload` for `userID` at `now` would tell the backend nothing new.
    func isCurrent(for payload: DeviceRegistrationPayload,
                   userID: String,
                   now: Date,
                   within interval: TimeInterval) -> Bool {
        token == payload.token && self.userID == userID && locale == payload.locale
            && (mutedKinds ?? []) == payload.mutedKinds
            && now.timeIntervalSince(registeredAt) < interval
    }
}

/// A device still to be taken off an account that left this phone: its unregistration did not land (no
/// connection, a session the pool gave up), so the backend still pushes that account's notifications to the
/// token. Kept in `UserDefaults` through the sign-out. It names the account by a digest of its user id, never
/// the id or an address, so only that account, signed in here again, is asked to pay it.
nonisolated struct OwedDeviceRemoval: Codable, Equatable, Sendable {
    let token: String
    /// `String.sha256Hex` of the user id the device is registered under.
    let account: String
    let since: Date

    init(token: String, userID: String, since: Date) {
        self.token = token.lowercased()
        account = Self.account(of: userID)
        self.since = since
    }

    static func account(of userID: String) -> String {
        userID.sha256Hex
    }

    /// Whether `userID`'s own session may pay it.
    func isOwed(by userID: String) -> Bool {
        account == Self.account(of: userID)
    }

    /// Whether it names the same device and account as `other`, whenever each came to be owed.
    func isSameDebt(as other: OwedDeviceRemoval) -> Bool {
        token == other.token && account == other.account
    }
}
