import Foundation

/// The ending of earlier sessions a password reset owes. The pool keeps the refresh tokens it issued before a
/// reset, so whoever was signed in under the old password would stay in; only a sign-out everywhere, made as the
/// account, ends them. It is owed from the moment the request that sets the new password may have reached the
/// pool, a lost answer included, and stays owed until it lands.
/// It is paid only where the user loses nothing by it: right after the reset, before the sign-in that follows;
/// at each sign-in of the account, which is signed in, signed out everywhere and signed in again as one step;
/// and at the user's own sign-out of it. Never at a launch: that would end the session the user is in, without
/// a word, at every launch the pool refused. An account deleted on this device owes nothing any more, and a
/// debt older than a refresh token lives is dropped. A sign-out everywhere also ends the sessions the account
/// opened on other devices after the reset: the pool ends all of an account's sessions or none. An access token
/// issued before it lands is good at the backend until it expires, at most an hour; nothing on the device can
/// end that. What is kept of a debt is a digest of the address and a time, never the address or a user id.
extension CognitoAuthService {
    /// One sign-in with the new password, signed out everywhere, ends the earlier sessions and leaves nobody
    /// signed in here; the caller's own sign-in follows. Never throws: the password is set either way. A failure
    /// on the way is followed by a sign-out of this device, so the pool is never left with a session the app
    /// knows nothing of.
    func endEarlierSessions(email: String, password: String) async {
        let occasion = "after the password reset"
        do {
            let step = try await client.signIn(username: email, password: password)
            guard step == .done else {
                logger.warning(.auth, "Earlier sessions not ended \(occasion), the ending stays owed: stopped at \(step)")
                return
            }
        } catch {
            logger.warning(.auth, "Earlier sessions not ended \(occasion), the ending stays owed: \(error)")
            await signOutOfPool(after: "a reset that could not end earlier sessions")
            return
        }
        if await !payOwedSignOut(of: email, occasion) {
            await signOutOfPool(after: "a reset that could not end earlier sessions")
        }
    }

    /// Signs the signed-in account out everywhere and, when the pool did, strikes the debt and notes the sweep of
    /// the account's devices the backend is then owed (`CognitoAuthService+DeviceSweep.swift`). Amplify ends the
    /// device's own session with it whether or not the pool did. `occasion` is for the log, which names no address.
    @discardableResult
    func payOwedSignOut(of address: String, _ occasion: String) async -> Bool {
        do {
            try await client.signOutEverywhere()
        } catch {
            logger.warning(.auth, "Earlier sessions not ended \(occasion), the ending stays owed: \(error)")
            return false
        }
        settleSignOutEverywhere(of: address)
        noteDeviceSweepOwed(by: address)
        logger.info(.auth, "Earlier sessions ended \(occasion)")
        return true
    }

    /// What a session's end does about the ending its account may owe: the user's own sign-out pays it while the
    /// pool session still stands, a deleted account's is struck without a request (the backend ends that
    /// account's sessions itself), and any other end leaves it owed.
    func settleOwedSignOut(at ending: SessionEnding) async {
        switch ending {
        case .userSignedOut(let account?) where owesSignOutEverywhere(account):
            await payOwedSignOut(of: account, "at a sign-out")
        case .accountDeleted(let account?) where owesSignOutEverywhere(account):
            settleSignOutEverywhere(of: account)
            logger.info(.auth, "Earlier sessions no longer owed an ending: the account was deleted")
        case .userSignedOut, .accountDeleted, .unasked:
            break
        }
    }

    func owesSignOutEverywhere(_ address: String) -> Bool {
        signOutEverywhereOwedSince(address) != nil
    }

    /// Since when the account owes the ending, `nil` when it owes none.
    func signOutEverywhereOwedSince(_ address: String) -> Date? {
        standingDebts()[Self.debtKey(for: address)]
    }

    func noteSignOutEverywhereOwed(by address: String) {
        setSignOutEverywhereOwed(by: address, since: now())
    }

    /// A reset the pool refused set no password: the account owes what it owed before the request, an older
    /// debt with its own date, none where none stood.
    func restoreSignOutEverywhereOwed(by address: String, since earlier: Date?) {
        setSignOutEverywhereOwed(by: address, since: earlier)
    }

    private func settleSignOutEverywhere(of address: String) {
        setSignOutEverywhereOwed(by: address, since: nil)
    }

    private func setSignOutEverywhereOwed(by address: String, since date: Date?) {
        var owed = standingDebts()
        owed[Self.debtKey(for: address)] = date
        store.saveOwedSignOuts(owed)
    }

    /// A debt older than a refresh token lives has nothing left to end and is dropped.
    private func standingDebts() -> [String: Date] {
        let stored = store.loadOwedSignOuts()
        let standing = stored.filter { now().timeIntervalSince($0.value) < AppConfig.Cognito.refreshTokenLifetime }
        if standing.count != stored.count { store.saveOwedSignOuts(standing) }
        return standing
    }

    /// The account as the store names it: an unsalted SHA-256 of the address as the pool reads it, so no address
    /// is written to the device for a debt. A pseudonym, not a secret: whoever knows an address can check it
    /// against the digest.
    static func debtKey(for address: String) -> String {
        address.trimmed.lowercased().sha256Hex
    }
}
