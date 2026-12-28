import Foundation

/// Keeps the backend's device registry in step with this device, asks for the permission at the right moment and
/// opens the game, the match, the booking's pane or the pack's behind a tapped notification. The registration is
/// repeated when the token, the user or the
/// app's language changed or the last one is a day old, and undone before a sign-out while the Bearer is still there.
/// After the account's sessions were ended everywhere every device registered before then is taken off it
/// first, this one included.
/// Failures are logged, never shown: a reminder that does not arrive is not worth a popup. What a session's end
/// does, however it ends (the device taken off the account or noted as owed, the system told to deliver nothing
/// more, what was delivered removed), is in `PushCoordinator+SessionEnd.swift`.
final class PushCoordinator: PushOptIn, PushSyncing {
    private(set) var registered: LastDeviceRegistration?
    /// A notification tapped and not opened yet: it waits for the session check. Set here, and dropped by the
    /// session's end or by a check that leaves nobody signed in.
    var pendingTap: PushTap?
    /// A round in flight: a registration and the removals its account still owes. A `sync()` made meanwhile
    /// joins it, and a sign-out waits for it before it unregisters.
    private(set) var registration: Task<Void, Never>?
    /// The system handed over no token (a build without the push entitlement, a simulator). It would answer every
    /// foreground the same way, so this process asks no more; the next launch asks again.
    private var tokenRefused = false
    /// The system was told to deliver nothing and has not been asked for a token since.
    var isSilenced = false

    /// Internal, with the repository, the identity, the defaults, the pause, the logger and the clock, for the
    /// session end's file.
    let registrar: any PushRegistrar
    let devices: any DeviceRepository
    /// The sweeps of every device a sign-out everywhere left owed; `nil` where no pool ends sessions (the mock).
    let sweeps: (any DeviceSweepDebts)?
    /// The kinds this device muted; read at each registration, which a flip repeats (`PushSyncing`).
    private let preferences: NotificationPreferences
    let identity: any IdentityProvider
    /// The launch's check of the cached session against the pool, which a tap waits for.
    private let confirmSession: () async -> Void
    private let opener: EventOpener
    private let tournamentOpener: TournamentOpener
    /// Where a tapped booking notification leads; set once the coaches collaborators exist, which is after this.
    var bookingNotices: (any BookingNoticeOpening)?
    /// Where a tapped notification about a pack of sessions leads; set with `bookingNotices`.
    var packNotices: (any PackNoticeOpening)?
    let defaults: UserDefaults
    private let appVersion: AppVersion
    /// The language the app shows, read at each registration so the backend's reminder follows a change.
    private let languageCode: () -> String
    let sleep: Sleep
    let logger: any Logging
    let now: () -> Date

    init(registrar: any PushRegistrar,
         devices: any DeviceRepository,
         sweeps: (any DeviceSweepDebts)? = nil,
         preferences: NotificationPreferences,
         identity: any IdentityProvider,
         confirmSession: @escaping () async -> Void,
         opener: EventOpener,
         tournamentOpener: TournamentOpener,
         relay: PushEventRelay = .shared,
         defaults: UserDefaults,
         appVersion: AppVersion = .current(),
         languageCode: @escaping () -> String,
         sleep: @escaping Sleep = systemSleep,
         logger: any Logging,
         now: @escaping () -> Date = { .now }) {
        self.registrar = registrar
        self.devices = devices
        self.sweeps = sweeps
        self.preferences = preferences
        self.identity = identity
        self.confirmSession = confirmSession
        self.opener = opener
        self.tournamentOpener = tournamentOpener
        self.defaults = defaults
        self.appVersion = appVersion
        self.languageCode = languageCode
        self.sleep = sleep
        self.logger = logger
        self.now = now
        registered = Self.loadRegistration(from: defaults)
        relay.tapHandler = { [weak self] tap in self?.handleTap(tap) }
    }

    /// On every shell sync. For a signed-in user: registers when the permission is granted and the backend is
    /// behind, then takes off the devices the account still owes from an earlier session here. With nobody signed
    /// in the system is told, once a launch, to deliver nothing: a device an account left before the app knew to
    /// say so may still be registered with the system.
    func sync() async {
        guard let userID = identity.currentUserID else {
            if !isSilenced { silenceDevice() }
            return
        }
        await settle(for: userID, registering: await mayRegister())
    }

    private func mayRegister() async -> Bool {
        guard await registrar.authorization() == .authorized else {
            logger.debug(.push, "Device not registered: notifications not authorized")
            return false
        }
        guard !tokenRefused else {
            logger.debug(.push, "Device not registered: the system refused a token this launch")
            return false
        }
        return true
    }

    /// Asks once: when a signed-in user enters the app, and again after a join or create should the first ask not
    /// have happened; a grant registers the device at once. The system remembers the answer, so later calls are no-ops.
    func offerReminders() async {
        guard identity.currentUserID != nil, await registrar.authorization() == .notDetermined else { return }
        let granted = await registrar.requestAuthorization()
        logger.info(.push, granted ? "Notification permission granted" : "Notification permission declined")
        if granted { await sync() }
    }

    /// A tapped notification, opened once the launch's session check has settled. A tap can open the app, and
    /// the user the device remembers may be one the pool no longer has, or not the one it restores: opened
    /// before the check, the screen is read for a session about to end and may land after the shell was reset
    /// for whoever comes next, or is left under the tab a restored session starts on. After the check the tap
    /// is opened for whoever is signed in, once, and dropped where nobody is: a notification names no recipient,
    /// so one kept for the next sign-in could open one account's booking for another. A session the check ended
    /// takes the tap with it. With the check answered nothing is waited for.
    func handleTap(_ tap: PushTap) {
        logger.info(.push, "Notification tapped for \(tap.logName)")
        pendingTap = tap
        Task {
            await confirmSession()
            await openPendingTap()
        }
    }

    func openPendingTap() async {
        guard let tap = pendingTap else { return }
        pendingTap = nil
        guard identity.currentUserID != nil else {
            logger.info(.push, "Notification for \(tap.logName) not opened: nobody is signed in")
            return
        }
        switch tap {
        case .event(let eventID):
            await opener.open(eventID: eventID, from: "a notification")
        case .match(let tournamentID, let matchID):
            await tournamentOpener.open(tournamentID: tournamentID, matchID: matchID, from: "a notification")
        case .booking(let bookingID, let role):
            await bookingNotices?.open(for: role, bookingID: bookingID, from: "a notification")
        case .pack(let packID, let role):
            await packNotices?.open(for: role, packID: packID, from: "a notification")
        }
    }

    /// One round for `userID`, one at a time: the sweep of every device a sign-out everywhere left owed, the
    /// registration when it may be made, then the removals the account still owes. The removals never name the
    /// token the system hands out now, which is the registration's to settle, so a removal and a registration
    /// of one token are never out together.
    private func settle(for userID: String, registering: Bool) async {
        if let registration { return await registration.value }
        let task = Task {
            await sweepOwedDevices(of: userID)
            let live = registering ? await performRegistration(for: userID) : nil
            await removeOwedDevices(of: userID, keeping: live)
        }
        registration = task
        await task.value
        registration = nil
    }

    /// Answers the token the system handed out, `nil` when it gave none. Asking for it turns the system's
    /// delivery on, so a registration that then fails while the token is still owed a removal by an account
    /// that left turns it off again: that account's notifications would otherwise reach whoever is signed in.
    private func performRegistration(for userID: String) async -> String? {
        var live: String?
        do {
            let token = try await registrar.deviceToken()
            live = token
            isSilenced = false
            let payload = DeviceRegistrationPayload(token: token,
                                                    platform: AppConfig.Push.platform,
                                                    environment: .current,
                                                    appVersion: appVersion.headerValue,
                                                    locale: languageCode(),
                                                    mutedKinds: preferences.mutedWireNames)
            let interval = AppConfig.Push.reregisterInterval
            if let registered,
               registered.isCurrent(for: payload, userID: userID, now: now(), within: interval) {
                logger.debug(.push, "Device registration still current")
                return token
            }
            try await register(payload, for: userID)
        } catch {
            if let live { settleFailedRegistration(of: live, for: userID) }
            guard !AppError.isCancellation(error) else { return live }
            if case PushRegistrationError.refused = error { tokenRefused = true }
            logger.warning(.push, "Device registration failed: \(error)")
        }
        return live
    }

    /// A registration that lands for an account that left meanwhile stands at the backend under that account:
    /// it is owed a removal. One that lands for its caller settles what anyone owed for the token, since the
    /// backend moves a token to the account that registers it.
    private func register(_ payload: DeviceRegistrationPayload, for userID: String) async throws {
        let registration = try await devices.register(payload)
        guard identity.isStillCaller(userID, orDrop: "Device registration", logger: logger) else {
            return noteOwed(token: registration.token, by: userID)
        }
        store(LastDeviceRegistration(token: registration.token,
                                     userID: userID,
                                     locale: payload.locale,
                                     mutedKinds: payload.mutedKinds,
                                     registeredAt: now()))
        strikeOwed(token: registration.token)
        logger.info(.push, "Device registered for push (\(registration.environment.rawValue), \(payload.locale))")
    }

    /// The system delivers to `token` now and the backend was not told for `userID`. If the account left
    /// meanwhile the request may still have landed under it, so its removal is owed; and while the token is
    /// owed a removal by an account that is not signed in, the system is told to deliver nothing to it again.
    /// What the signed-in account owes for the token is its own row: its notifications are its to get.
    private func settleFailedRegistration(of token: String, for userID: String) {
        if identity.currentUserID != userID { noteOwed(token: token, by: userID) }
        guard owesRemoval(of: token, byOtherThan: identity.currentUserID) else { return }
        logger.info(.push, "Delivery stopped again: the registration failed while the device is owed a removal")
        registrar.stopDelivery()
        isSilenced = true
    }

    /// Internal for the session end's file.
    func store(_ registration: LastDeviceRegistration?) {
        registered = registration
        let key = AppConfig.Push.lastRegistrationKey
        if let registration, let data = try? JSONEncoder().encode(registration) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }

    private static func loadRegistration(from defaults: UserDefaults) -> LastDeviceRegistration? {
        guard let data = defaults.data(forKey: AppConfig.Push.lastRegistrationKey) else { return nil }
        return try? JSONDecoder().decode(LastDeviceRegistration.self, from: data)
    }
}
