import Foundation

/// A Premium scene a mock walk starts in (`-mock-premium <scene>`).
enum MockPremiumScene: String {
    /// A registration is followed by the welcome offer, as a real one is.
    case welcome
    /// The caller's next joined game is their tenth.
    case milestone
    /// The caller's free trial has ended.
    case lapsed
}

/// Premium's two boundaries, which come as a pair like the rest of the data layer: the backend with the App Store,
/// or both in memory. A mock run raises no offer by itself, so no other walk meets one: its scene says which.
struct PremiumWiring {
    let repository: any PremiumRepository
    let purchaser: any PremiumPurchasing
    /// Whether a registration is followed by the welcome offer.
    var offersWelcome = true
    /// The joined games a caller without a record starts from.
    var startingGames = 0

    static func remote(client: any APIClient, logger: any Logging) -> PremiumWiring {
        PremiumWiring(repository: RemotePremiumRepository(client: client),
                      purchaser: StoreKitPremiumPurchaser(logger: logger))
    }

    static func mock(identity: any IdentityProvider, logger: any Logging, scene: MockPremiumScene? = nil) -> PremiumWiring {
        if let scene { logger.info(.premium, "Launch argument requested the mock Premium scene \(scene.rawValue)") }
        let lastBeforeMilestone = (AppConfig.Premium.milestones.first ?? 1) - 1
        return PremiumWiring(repository: MockPremiumRepository(identity: identity,
                                                               logger: logger,
                                                               startsLapsed: scene == .lapsed),
                             purchaser: MockPremiumPurchaser(logger: logger),
                             offersWelcome: scene == .welcome,
                             startingGames: scene == .milestone ? lastBeforeMilestone : 0)
    }
}

/// The caller's Premium, built once for the app's lifetime: the store listens to the App Store throughout.
struct PremiumDependencies {
    let store: PremiumStore
    /// Whether the welcome offer is due for an account that registered here.
    let welcome: PremiumWelcome
    /// What Home says about Premium above its lists.
    let moments: PremiumMoments

    var sessionObservers: [any SessionObserver] { [store, welcome, moments] }
}

extension AppDependencies {
    func makePremiumDependencies() -> PremiumDependencies {
        let store = PremiumStore(repository: premiumWiring.repository,
                                 purchaser: premiumWiring.purchaser,
                                 identity: identity,
                                 logger: logger)
        let isEnabled = AppConfig.FeatureFlags.premium
        return PremiumDependencies(store: store,
                                   welcome: PremiumWelcome(store: store,
                                                           identity: identity,
                                                           snapshots: listSnapshots,
                                                           logger: logger,
                                                           isEnabled: isEnabled && premiumWiring.offersWelcome),
                                   moments: PremiumMoments(store: store,
                                                           identity: identity,
                                                           snapshots: listSnapshots,
                                                           logger: logger,
                                                           startingGames: premiumWiring.startingGames,
                                                           isEnabled: isEnabled))
    }

    /// What the shell's sync asks of Premium; nothing in a build without it.
    var shellPremium: ShellSync.Premium? {
        guard AppConfig.FeatureFlags.premium else { return nil }
        return ShellSync.Premium(store: premium.store, welcome: premium.welcome)
    }

    /// The offer's page for where it was asked from.
    func makePaywallViewModel(for offer: PremiumOffer) -> PaywallViewModel {
        PaywallViewModel(offer: offer, store: premium.store, errorCenter: errorCenter, logger: logger)
    }

    /// What the delete-account page offers a member: the store's page, where the subscription that outlives the
    /// account is cancelled; `nil` for anyone else, who gets no note.
    var premiumDeletionNote: (() async -> Void)? {
        guard AppConfig.FeatureFlags.premium, premium.store.isPremium else { return nil }
        return { [weak self] in await self?.managePremium() }
    }

    /// The store's subscriptions page; one that cannot open is said, not a tap that did nothing.
    private func managePremium() async {
        do {
            try await premium.store.manage()
        } catch {
            errorCenter.report(error)
        }
    }

    /// The shell's cover has gone: the profile follows where "See my profile" asked for it, and a caller who
    /// subscribed under the cover is owed no welcome offer at the next launch.
    func premiumOfferDidDismiss() {
        navigation.premiumOfferDidDismiss()
        premium.welcome.dropIfMember()
    }

    /// Profile's card: the store's page for a member, the offer for anyone else, once the sheet has gone (the
    /// offer is the shell's cover, and a cover raised under a sheet on its way down is refused).
    func openPremiumFromProfile() async {
        guard !premium.store.isPremium else {
            await managePremium()
            return
        }
        await navigation.offerPremium(.profile)
    }
}
