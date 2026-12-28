import Foundation

/// What a session's end does about this device, however it ends (the user's sign-out, a session the pool gave
/// up, a cached one the launch's check dropped, a deleted account). The device is taken off the account while
/// its session can still say so; where it cannot (no connection, no token any more) the removal is noted as
/// owed, and paid by that account's next session here or settled by the next registration of the token, which
/// the backend moves to the account that registers it. Whatever became of the backend's row, the system is told
/// to deliver nothing more and what was delivered already is removed, so nothing of the account that left shows
/// on the phone. A removal owed by an account that never comes back here is only dropped once the backend's
/// own row has expired: no session on this phone may remove another account's device.
extension PushCoordinator: SessionObserver {
    /// Runs while the Bearer is still sent, so the backend stops pushing to this device before the session is gone.
    /// The removal is owed from the start, so one whose answer is lost, or whose process is killed, is still paid
    /// later. A round in flight is awaited first, or its PUT could leave the device registered to the departed
    /// account. The whole waits `AppConfig.Push.unregisterTimeout` at most.
    func sessionWillEnd() async {
        guard let leaving = identity.currentUserID,
              registered != nil || registration != nil || owesRemoval(by: leaving) else { return }
        noteRegisteredDeviceOwed()
        do {
            try await Deadline.within(AppConfig.Push.unregisterTimeout,
                                      sleep: sleep,
                                      orThrow: PushRegistrationError.timedOut) { [self] in
                // Awaited, never cancelled: a cancelled PUT may have landed, and nothing here would know its token.
                await registration?.value
                noteRegisteredDeviceOwed()
                try await payOwedRemovals(of: leaving, keeping: nil)
            }
        } catch {
            logger.warning(.push, "Device unregistration failed, the removal stays owed: \(error)")
        }
        store(nil)
    }

    /// The account-deleted end (the deletion contract): the job removed this device's rows with the account, so there
    /// is nothing to DELETE and no live token to send it with; the stored registration and what the account
    /// owed are dropped without the network.
    func sessionWillEndWithoutNetwork() async {
        store(nil)
        guard let deleted = identity.currentUserID else { return }
        saveOwedRemovals(owedRemovals().filter { !$0.isOwed(by: deleted) })
    }

    /// A registration still stored here landed after the last word: it stands under the account that left.
    func sessionDidEnd() {
        noteRegisteredDeviceOwed()
        store(nil)
        pendingTap = nil
        silenceDevice()
    }

    /// The system delivers nothing more to the app and shows nothing it delivered before, until the next
    /// registration asks it for a token.
    func silenceDevice() {
        registrar.stopDelivery()
        registrar.removeDelivered()
        isSilenced = true
        logger.info(.push, "Device silenced: nothing is delivered or shown while nobody is signed in")
    }

    /// After the account's sessions were ended everywhere the phones that were signed out still stand under it
    /// at the backend: every device registered before the sessions ended is taken off the account, this one
    /// included, and the round's registration puts this one back. The sweep names that time, since it may be
    /// paid days later: a device the account signed in on since is not its to remove. What the account owed
    /// before then for single devices went with them; a removal owed since is paid by its own request. A sweep
    /// that does not land stays owed and the next round tries again; one whose account left meanwhile is
    /// settled by nobody, so that account's next session here repeats it, which costs one request and removes
    /// nothing twice.
    func sweepOwedDevices(of userID: String) async {
        guard let sweeps, let ended = sweeps.owedDeviceSweep(of: userID), identity.currentUserID == userID else { return }
        do {
            try await devices.unregisterAll(before: ended)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.push, "Devices not swept after the sign-out everywhere, the sweep stays owed: \(error)")
            return
        }
        sweeps.settleDeviceSweep(of: userID, endedAt: ended)
        saveOwedRemovals(owedRemovals().filter { !($0.isOwed(by: userID) && $0.since < ended) })
        // Forgotten even when it was made since: one more registration costs a request, while a row wrongly
        // taken for standing would cost its reminders for a day.
        if registered?.userID == userID { store(nil) }
        logger.info(.push, "Every device taken off the account after its sign-out everywhere")
    }

    /// The removals `userID` still owes, paid as that account and logged, never thrown: a later round tries again.
    func removeOwedDevices(of userID: String, keeping live: String?) async {
        do {
            try await payOwedRemovals(of: userID, keeping: live)
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.warning(.push, "Device unregistration failed, the removal stays owed: \(error)")
        }
    }

    /// Takes every device `userID` owes off the account, through the account's own route, and strikes each as
    /// it lands. `live` is the token the system hands out now: a registration that stands for it settles the
    /// debt with no request, and one still to be made will. A request goes out as whoever is signed in when it
    /// is sent, so once the account is no longer the caller nothing more is sent for it.
    private func payOwedRemovals(of userID: String, keeping live: String?) async throws {
        var removed = false
        for debt in owedRemovals() where debt.isOwed(by: userID) {
            if let live, debt.token == live.lowercased() {
                if registered?.token.lowercased() == debt.token { strike(debt) }
                continue
            }
            guard identity.currentUserID == userID else { break }
            _ = try await devices.unregister(token: debt.token)
            strike(debt)
            if registered?.token.lowercased() == debt.token { store(nil) }
            removed = true
        }
        if removed { logger.info(.push, "Device unregistered for push") }
    }

    /// The stored registration as a removal its account owes; the registration itself stays until the end.
    private func noteRegisteredDeviceOwed() {
        guard let registered else { return }
        noteOwed(token: registered.token, by: registered.userID)
    }

    func noteOwed(token: String, by userID: String) {
        let debt = OwedDeviceRemoval(token: token, userID: userID, since: now())
        let owed = owedRemovals()
        guard !owed.contains(where: debt.isSameDebt) else { return }
        saveOwedRemovals(owed + [debt])
        logger.debug(.push, "Device removal owed until it lands")
    }

    /// The backend moved the token to the account that just registered it: nobody owes its removal any more.
    func strikeOwed(token: String) {
        let owed = owedRemovals()
        let standing = owed.filter { $0.token != token.lowercased() }
        if standing.count != owed.count { saveOwedRemovals(standing) }
    }

    /// Whether `token` still stands at the backend under an account other than `userID`, as far as is known here.
    func owesRemoval(of token: String, byOtherThan userID: String?) -> Bool {
        owedRemovals().contains { debt in
            debt.token == token.lowercased() && userID.map(debt.isOwed) != true
        }
    }

    private func owesRemoval(by userID: String) -> Bool {
        owedRemovals().contains { $0.isOwed(by: userID) }
    }

    private func strike(_ debt: OwedDeviceRemoval) {
        saveOwedRemovals(owedRemovals().filter { !$0.isSameDebt(as: debt) })
    }

    /// What is still owed; a removal older than the backend keeps a device has no row left and is dropped.
    private func owedRemovals() -> [OwedDeviceRemoval] {
        guard let data = defaults.data(forKey: AppConfig.Push.owedRemovalsKey) else { return [] }
        guard let stored = try? JSONDecoder().decode([OwedDeviceRemoval].self, from: data) else {
            logger.warning(.cache, "Stored owed device removals unreadable, discarding")
            defaults.removeObject(forKey: AppConfig.Push.owedRemovalsKey)
            return []
        }
        let standing = stored.filter { now().timeIntervalSince($0.since) < AppConfig.Push.deviceRowLifetime }
        if standing.count != stored.count { saveOwedRemovals(standing) }
        return standing
    }

    private func saveOwedRemovals(_ owed: [OwedDeviceRemoval]) {
        let key = AppConfig.Push.owedRemovalsKey
        if !owed.isEmpty, let data = try? JSONEncoder().encode(owed) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
