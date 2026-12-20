import Foundation

/// The Premium offer as the shell's one cover: asked for from Home's card, another member's mark or Profile's
/// card, closed by its own buttons or by a screen shown under it (`lowerShellSheets()`).
extension AppNavigation {
    /// Raises the offer. Asked inside the profile sheet, the sheet goes down first and the offer is raised once it
    /// has gone (a cover raised under a sheet on its way down is refused); with no sheet up it is raised at once.
    /// A session that ended meanwhile took the ask with it.
    func offerPremium(_ offer: PremiumOffer) async {
        let generation = shellGeneration
        await closeProfile()
        guard generation == shellGeneration else { return }
        premiumOffer = offer
    }

    /// The offer closes; `showingProfile` raises the profile once the cover has gone.
    func closePremiumOffer(showingProfile: Bool = false) {
        showsProfileAfterOffer = showingProfile
        premiumOffer = nil
    }

    /// The cover has finished going away.
    func premiumOfferDidDismiss() {
        guard showsProfileAfterOffer else { return }
        showsProfileAfterOffer = false
        isProfilePresented = true
    }
}
