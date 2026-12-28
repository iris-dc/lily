import Foundation
import Testing
@testable import lily

/// The Premium offer as the navigation knows it: the shell's one cover, raised at once with no sheet up and after
/// the profile sheet when asked from inside it, and lowered with the shell's sheets by whatever shows a screen
/// under it.
@MainActor
struct AppNavigationPremiumTests {
    private let navigation = AppNavigation()

    @Test func withNoSheetUpTheOfferGoesUpAtOnce() async {
        await navigation.offerPremium(.milestone)

        #expect(navigation.premiumOffer == .milestone)
    }

    /// What the keyboard's shortcuts ask: a create or a tab asked for under the profile sheet or the offer's
    /// cover would land out of sight and pop up when it closes.
    @Test func theProfileSheetAndTheOffersCoverStandOverTheTabs() async {
        #expect(!navigation.holdsShellSheet)

        navigation.isProfilePresented = true
        #expect(navigation.holdsShellSheet)
        navigation.isProfilePresented = false
        #expect(!navigation.holdsShellSheet)

        await navigation.offerPremium(.milestone)
        #expect(navigation.holdsShellSheet)
        navigation.lowerShellSheets()
        #expect(!navigation.holdsShellSheet)
    }

    /// The session ended while the sheet went down: the ask went with it.
    @Test func anAskIsDroppedWhenTheSessionEndsWhileTheSheetGoesDown() async {
        navigation.isProfilePresented = true

        let ask = Task { await navigation.offerPremium(.profile) }
        await Task.yield()
        navigation.sessionDidEnd()
        navigation.profileDidDismiss()
        await ask.value

        #expect(navigation.premiumOffer == nil)
    }

    @Test func anAskFromInsideTheProfileSheetWaitsForTheSheetToGo() async {
        navigation.isProfilePresented = true

        let ask = Task { await navigation.offerPremium(.memberMark) }
        await Task.yield()
        #expect(navigation.premiumOffer == nil && !navigation.isProfilePresented, "the sheet goes first")

        navigation.profileDidDismiss()
        await ask.value
        #expect(navigation.premiumOffer == .memberMark)
    }

    @Test func aPageShownUnderTheCoverLowersIt() async {
        await navigation.offerPremium(.profile)

        navigation.openFromNotification("page")

        #expect(navigation.premiumOffer == nil)
    }

    /// "See my profile", then a notification's page before the cover has gone: the page wins, and no profile is
    /// raised over it.
    @Test func aPageShownWhileTheCoverGoesTakesTheProfilesPlace() async {
        await navigation.offerPremium(.profile)
        navigation.closePremiumOffer(showingProfile: true)

        navigation.openFromNotification("page")
        navigation.premiumOfferDidDismiss()

        #expect(!navigation.isProfilePresented)
    }

    @Test func seeMyProfileRaisesTheProfileOnceTheCoverHasGone() async {
        await navigation.offerPremium(.profile)

        navigation.closePremiumOffer(showingProfile: true)
        #expect(navigation.premiumOffer == nil && !navigation.isProfilePresented)

        navigation.premiumOfferDidDismiss()
        #expect(navigation.isProfilePresented)
        navigation.isProfilePresented = false
        navigation.premiumOfferDidDismiss()
        #expect(!navigation.isProfilePresented, "asked for once")
    }
}
