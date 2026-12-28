import Foundation

nonisolated extension AppConfig {
    /// Push notifications: the device registration with the backend and the payload the backend sends.
    enum Push {
        /// A registration older than this is repeated on the next sync, so a token the system rotated reaches the backend;
        /// an unchanged, younger one costs no request.
        static let reregisterInterval: TimeInterval = 24 * 60 * 60
        /// How long the registrar waits for the system to answer `registerForRemoteNotifications` before giving up.
        static let tokenTimeout: Duration = .seconds(10)
        /// How long a sign-out waits for the device to be unregistered before it goes on without it.
        static let unregisterTimeout: Duration = .seconds(3)
        /// The platform the backend keys a registration by.
        static let platform = "ios"
        /// `UserDefaults` key of the last registration (token, user, date), so a launch skips an unchanged one.
        static let lastRegistrationKey = "push.lastRegistration"
        /// Where `NotificationPreferences` keeps the kinds this device muted.
        static let mutedKindsKey = "push.mutedKinds"
        /// `UserDefaults` key of the devices still to be taken off accounts that left this phone
        /// (`OwedDeviceRemoval` as JSON); kept through a sign-out, which is when one comes to be owed.
        static let owedRemovalsKey = "push.owedRemovals"
        /// How long the backend keeps a device that is not registered again (Laurel's `push.devices.retention`):
        /// a removal owed for longer has no row left to remove.
        static let deviceRowLifetime: TimeInterval = 90 * .day
        /// The token the mock registrar answers: 64 hex characters, like a real one.
        static let mockToken = String(repeating: "ab", count: 32)
        /// Stands in for the device token in log lines: not a credential, but an identifier that should not sit in a
        /// persisted warning.
        static let redactedToken = "<token>"

        /// Keys of the notification payload, as Laurel's `ReminderPush`, `MatchReminderPush`, `BookingUpdatePush` and
        /// `BookingReminderPush` write them beside `aps`. A booking push's `kind` is its mute name.
        enum Payload {
            static let kind = "kind"
            static let eventID = "eventId"
            static let eventReminder = "event_reminder"
            static let matchReminder = "match_reminder"
            static let tournamentID = "tournamentId"
            static let matchID = "matchId"
            static let bookingUpdate = "booking_update"
            static let bookingReminder = "booking_reminder"
            static let bookingID = "bookingId"
            static let recipientRole = "recipientRole"
        }
    }
}

nonisolated extension AppConfig.LaunchArguments {
    /// With `-mock-events`, keeps the system's permission prompt and device token instead of the mock registrar, so a
    /// developer can see the prompt and a `simctl push` banner on a simulator without a backend.
    static let systemPush = "-system-push"
}

nonisolated extension AppConfig.API.Paths {
    static let devices = "\(me)/devices"

    static func device(token: String) -> String {
        "\(devices)/\(token)"
    }
}
