import Foundation

/// The device sweep a landed sign-out everywhere owes. The pool ended the account's sessions on every phone, but
/// the backend still holds those phones' device rows, so they would be sent the account's notifications until
/// the rows expire. The sweep is owed from the moment the pool took the sign-out everywhere and is paid by the
/// account's next session on this device (`PushCoordinator`), which is the sign-in that follows a reset; a
/// sign-out everywhere made at the user's own sign-out leaves nobody signed in to pay it, so it waits for the
/// account's next sign-in here and is dropped once the backend's own rows have expired. Kept like the owed
/// sign-out: a digest of the address and a time. The time is the sweep's reach: a sweep paid days later takes
/// the devices registered before it and leaves the ones the account signed in on since.
extension CognitoAuthService: DeviceSweepDebts {
    func noteDeviceSweepOwed(by address: String) {
        var owed = standingDeviceSweeps()
        owed[Self.debtKey(for: address)] = now()
        store.saveOwedDeviceSweeps(owed)
    }

    func owedDeviceSweep(of userID: String) -> Date? {
        let owed = standingDeviceSweeps()
        guard !owed.isEmpty, let address = signedInAddress(of: userID) else { return nil }
        return owed[Self.debtKey(for: address)]
    }

    func settleDeviceSweep(of userID: String, endedAt moment: Date) {
        guard let address = signedInAddress(of: userID) else { return }
        var owed = standingDeviceSweeps()
        let key = Self.debtKey(for: address)
        // The sweep took the devices registered before `moment`: sessions ended later left theirs standing.
        guard let noted = owed[key], noted <= moment else { return }
        owed[key] = nil
        store.saveOwedDeviceSweeps(owed)
    }

    /// The address of `userID` while that account is the one signed in here; nobody else's debt is read or struck.
    private func signedInAddress(of userID: String) -> String? {
        guard case .signedIn(let session) = store.load(), session.user.id == userID else { return nil }
        return session.user.email
    }

    /// A sweep owed for longer than the backend keeps a device has no row left to remove.
    private func standingDeviceSweeps() -> [String: Date] {
        let stored = store.loadOwedDeviceSweeps()
        let standing = stored.filter { now().timeIntervalSince($0.value) < AppConfig.Push.deviceRowLifetime }
        if standing.count != stored.count { store.saveOwedDeviceSweeps(standing) }
        return standing
    }
}
