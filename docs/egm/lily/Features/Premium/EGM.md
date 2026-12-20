# lily/Features/Premium

Source: `lily/Features/Premium/`

## Overview

iskra Premium: a subscription to the account, sold through the App Store (StoreKit 2) and kept per account by Laurel
(`GET /api/me/premium`, `POST /api/me/premium/apple`). The directory has no source files of its own; its six folders
follow the project's layer split. `Models` holds the `nonisolated` value types and the words a plan is given on the
offer; `Interfaces` the two boundaries (`PremiumRepository`, the backend; `PremiumPurchasing`, the store) and the
three small protocols other features hold (`PremiumSettling`, `GameJoinNoting`, `WelcomeOffering`);
`Implementations` the remote repository, the StoreKit purchaser and the mock pair; `State` the `PremiumStore` and the
two holders that decide when Premium is spoken of unasked (`PremiumWelcome`, `PremiumMoments`); `ViewModels` the
`PaywallViewModel`; `Views` the offer's pages, the cards, the mark and the small sheet behind it. Data flows Views →
ViewModels → State → Interfaces → Implementations → the App Store and Laurel. The backend's answer is the truth about
who is Premium; the store on the device is where a purchase is made and found again.

Nothing in the app is locked behind Premium (2026-12-19): a member wears the mark, and the offer sells that. Since the
owner's rework of 2026-12-20 the offer is the plans, with one page of what Premium adds ahead of them only where the
app approached the caller or they asked what the mark is (`PremiumOffer.explainsPremium`); the story of three pages
every offer opened on is gone, and nothing says "Founding member" any more: the mark's word is "Premium". The
feature's screens are mounted from outside the folder: the welcome offer by `AppRootView`, the offer as the shell's
one cover by `MainTabView`, the card, the ring and the chip by `ProfileView`, Home's card by `HomeOverview`, another
member's chip and its sheet by `UserProfileView`, the note on the delete page by `DeleteAccountScreen`. Everything is
behind `AppConfig.FeatureFlags.premium` (on in Debug and Staging, off in Release) and wired in
`lily/App/AppDependencies+Premium.swift`. Decisions and evidence: `docs/notes/premium.md`.

## Subdirectories & Boundaries

- Models: [./Models/EGM.md](./Models/EGM.md) - `PremiumState` (with `memberNumber`, `Subscription.trial` and
  `lapsed`) and `PremiumSource` (wire), `PremiumClaim` (the claim's body), `PremiumPlan` (price, the store's own
  wording of it and of a month of it, period, trial, `saving(against:)`), `PremiumReceipt` and
  `PremiumPurchaseOutcome`, `AccountToken` (the UUID a purchase is made under; a contract with Laurel),
  `MockPremiumTransaction`, `PremiumOffer` (where an offer was asked from, and whether it explains Premium
  first), `MemberMarkDoor` (for whom a subscriber's chip is a way to the offer, 2026-12-20), `PremiumHomeCard`
  and `PremiumMomentsRecord` (Home's card and what it remembers), `PremiumAdvantage` (what Premium adds, one
  list; `PaywallStoryPage` until 2026-12-20) and the plan's words on the offer (`PaywallCopy.swift`).
- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `PremiumRepository`, `PremiumPurchasing` (with
  `manage()`), `PremiumSettling` (what the shell's sync asks), `GameJoinNoting` (what the event detail tells of a
  landed join), `WelcomeOffering` (whether the welcome offer covers the shell's entry, and the shell's word that
  a member is owed none).
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemotePremiumRepository`,
  `StoreKitPremiumPurchaser` (the only file that imports StoreKit), `MockPremiumRepository` (Laurel's rules, member
  numbers, a run that starts lapsed), `MockPremiumPurchaser`.
- State: [./State/EGM.md](./State/EGM.md) - `PremiumStore`: the state, read once a session and again once the
  record ran out with nothing owed, `buy`, `restore`, `listen`, `settle`, `manage`, a claim repeated once after
  `TRY_AGAIN` and read back when its answer was lost, one claim of a purchase at a time, and the rule that only a
  purchase made for the caller is ever claimed; `PremiumWelcome`: the offer an account that registered on this
  device is made once; `PremiumMoments`: Home's card, an ended subscription once and a milestone of joined games.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `PaywallViewModel`: which page an offer opens on (what
  Premium adds, or the plans at once), the plans read from the store, the purchase and the restore, the welcome.
- Views: [./Views/EGM.md](./Views/EGM.md) - `PaywallScreen` with `PaywallAdvantagesView` (`PaywallStoryView`
  until 2026-12-20), `PaywallPlansView` and `PaywallWelcomeView`; `PremiumProfileCard`, `PremiumHomeCardView`,
  `PremiumMark`, `PremiumChip` and `premiumRing(_:)`, `MemberMarkSheet` with `\.memberMarkOpensOffer`,
  `DeletionPremiumNote`.