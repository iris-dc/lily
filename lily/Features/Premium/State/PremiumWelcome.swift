import Foundation
import Observation

/// Whether the welcome offer is due: once, for an account that registered on this device, after the interests
/// page. A registration on the landing is offered at once; one made inside the app at the next launch, like the
/// interests, so nothing is drawn over the screen the person was on. That the account still owes the offer is
/// kept with the session's snapshots, a hint: lost, the account is not offered. Closing the page is final. An
/// account the backend knows as a member, and a build without Premium, are never offered; whoever subscribes on
/// the page keeps it, for the welcome it ends with.
@Observable
final class PremiumWelcome: WelcomeOffering, SessionObserver {
    /// The offer was raised and has not been closed.
    private var isOffering = false

    private let store: PremiumStore
    private let identity: any IdentityProvider
    private let snapshots: any ListSnapshotStore
    private let logger: any Logging
    private let isEnabled: Bool

    init(store: PremiumStore,
         identity: any IdentityProvider,
         snapshots: any ListSnapshotStore,
         logger: any Logging,
         isEnabled: Bool = AppConfig.FeatureFlags.premium) {
        self.store = store
        self.identity = identity
        self.snapshots = snapshots
        self.logger = logger
        self.isEnabled = isEnabled
        guard isEnabled, let userID = identity.currentUserID, isPending(userID) else { return }
        isOffering = true
        logger.info(.premium, "Welcome offer not shown yet to user \(userID), registered on this device; offering at launch")
    }

    var isDue: Bool { isOffering && (!store.isPremium || store.boughtHere) }

    /// The caller is a member: no offer is kept for the next launch, and the one that is up goes, unless they
    /// subscribed on it, which leaves the page to its welcome.
    func dropIfMember() {
        guard store.isPremium, let userID = identity.currentUserID else { return }
        let staysForItsWelcome = isOffering && store.boughtHere
        guard isOffering && !staysForItsWelcome || isPending(userID) else { return }
        if !staysForItsWelcome { isOffering = false }
        setPending(false, for: userID)
        let scope = staysForItsWelcome ? " for later launches" : ""
        logger.info(.premium, "User \(userID) is a member; the welcome offer is dropped\(scope)")
    }

    func sessionDidSignIn(overShell: Bool, isNewAccount: Bool) {
        guard isEnabled, isNewAccount, let userID = identity.currentUserID else { return }
        setPending(true, for: userID)
        guard !overShell else {
            logger.info(.premium, "User \(userID) registered inside the app; the next launch makes the welcome offer")
            return
        }
        isOffering = true
        logger.info(.premium, "User \(userID) just registered; the welcome offer follows the interests")
    }

    /// The page closed, whatever was chosen on it.
    func settle() {
        guard isOffering else { return }
        isOffering = false
        if let userID = identity.currentUserID {
            setPending(false, for: userID)
        }
        logger.info(.premium, "Welcome offer closed")
    }

    func sessionDidEnd() {
        isOffering = false
    }

    private func isPending(_ userID: String) -> Bool {
        snapshots.load(Bool.self, for: key(for: userID)) ?? false
    }

    private func setPending(_ isPending: Bool, for userID: String) {
        snapshots.save(isPending, for: key(for: userID))
    }

    private func key(for userID: String) -> ListSnapshotKey {
        ListSnapshotKey(list: AppConfig.Lists.premiumWelcomeSnapshot, userID: userID)
    }
}
