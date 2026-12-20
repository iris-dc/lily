# Premium ViewModels

Source: `lily/Features/Premium/ViewModels/`

## Overview

`PaywallViewModel` owns one showing of the Premium offer: the plans, the one page a subscription is bought on
wherever the offer was asked from, then, after a purchase or a restore that found a member, the welcome. Where
the app approached the caller (`PremiumOffer.explainsPremium`) a page of what Premium adds stands first; someone
who asked to subscribe pays at once. (Until the rework of 2026-12-20 every offer opened on a story of three
pages, stepped or skipped through.) The plans are read from the store as the offer opens;
the plan a purchase is made of is the one the page shows. It buys and restores through `PremiumStore`
([State](../State/EGM.md)), which it holds as the concrete type, as the two other state holders do. A purchase the
caller closed changes nothing, one that waits for an approval says so, and a failure reaches the shared popup with
the page left for another try. One is made per showing by `AppDependencies.makePaywallViewModel(for:)`
(`lily/App/AppDependencies+Premium.swift`) and kept by `PaywallScreen` ([Views](../Views/EGM.md)).

## Interface

- `PaywallViewModel` (`lily/Features/Premium/ViewModels/PaywallViewModel.swift:PaywallViewModel`): `@Observable
  final class`.
  - `init(offer: PremiumOffer, store: PremiumStore, errorCenter: ErrorCenter, logger: any Logging, advantages:
    [PremiumAdvantage] = PremiumAdvantage.all)` (`advantages` since 2026-12-20).
  - `enum Page: Equatable { case advantages, plans, welcome }` (`story(Int)` in place of `advantages` until
    2026-12-20).
  - State: `let offer: PremiumOffer`, `let advantages: [PremiumAdvantage]`, `private(set) var page: Page`,
    `private(set) var plans: [PremiumPlan]`, `private(set) var plansPhase: LoadPhase` (starts at `.waiting`),
    `var selectedPlanID: String?`, `private(set) var isBuying`, `private(set) var isPending`.
  - Derived: `selectedPlan: PremiumPlan?`, `pickerPlans: [PremiumPlan]`, `saving: Int?`, `memberNumber: String?`
    and, since the merge review of 2026-12-20, `isMember: Bool`.
  - `func load() async`, `func proceed()`, `func buy() async`, `func restore() async`, `func noteClosed()` and,
    since 2026-12-20, `func memberArrived() -> Bool`.
  - Removed 2026-12-20, with the story: `story: [PaywallStoryPage]`, `storyIndex` and `skip()`.

## Invariants

- `advantages` is what `init` was given, `PremiumAdvantage.all` by default, read once: the list is in the
  language of the moment the offer opened.
- The first page is decided once, at `init`: `.advantages` only when `offer.explainsPremium` and the list is not
  empty, else `.plans`. So Profile's card and Home's ended-subscription card open on the plans, the welcome offer, a
  milestone and another member's mark on what Premium adds, and with nothing to explain every offer opens on the
  plans (`anAskToSubscribeOpensOnThePlans(offer:)`, `anOfferTheCallerDidNotAskForSaysFirstWhatPremiumAdds(offer:)`,
  `withNothingToExplainEveryOfferOpensOnThePlans`).
- `load()` runs only while `plansPhase == .waiting`. It reads `store.plans()` and selects the first, which is the
  store's order (`AppConfig.Premium.productIDs`, the yearly plan first); `plansPhase` becomes `.arrived` with
  plans and `.failed` with none or after a thrown error. Neither reaches the popup: the plans page says it. A
  cancelled read leaves `.waiting`, so a later `load()` reads again
  (`PaywallViewModelTests.aStoreWithNothingToSellSaysSoAndNothingCanBeBought`).
- `pickerPlans` is `plans` by the months of their period, the shortest first (Monthly, then Yearly); `saving` is
  the most the selected plan saves against any plan on offer, `nil` with no plan selected or nothing saved
  (`thePlansOpenOnTheFirstOnOfferAndThePickerStartsWithTheShortest`).
- `proceed()`, the advantages' one button, shows the plans; off that page it does nothing. Nothing leads back
  from the plans to the advantages, or from the welcome.
- `buy()` does nothing without a selected plan or while a purchase or a restore is out (`isBuying`, reset by
  `defer`; `aSecondTapWhileAPurchaseRunsBuysNothing`: a second Buy and a Restore while the first claim is with
  the backend ask the store nothing). `.bought` clears `isPending` and shows the welcome; `.pending` sets
  `isPending` and leaves the plans; `.cancelled` changes nothing. A thrown error that is no cancellation goes to
  `errorCenter.report` and the page stays (`aFailedPurchaseReachesThePopupAndThePageStays`).
- `restore()` shares `isBuying` with `buy()`. After `store.restore()` returned, a member is shown the welcome;
  anyone else is reported `.premium(.nothingToRestore)`. The store's restore returns without an error for a guest
  and for a caller who closed the store account's sign-in, so both read "Nothing to restore". A thrown error is
  reported like a purchase's (`restoringWelcomesAMemberBackAndTellsAnyoneElseThereWasNothing`); the store throws
  a held purchase's refusal as it is and any other failed claim as `.premium(.activationFailed)`
  ([State](../State/EGM.md)).
- `memberNumber` is `store.state?.memberNumberText`: `nil` until the backend gave a number.
- `isMember` (2026-12-20) is `store.isPremium`, what the screen watches. `memberArrived()` is for a caller who
  turned out a member while the offer stood, by something else than this page's own answer; it returns whether
  the offer still has a page to show. With no member, or already on the welcome, it changes nothing and returns
  true. For a member who bought here (`store.boughtHere`: a claim that landed after its answer was lost, a
  purchase someone approved) it clears `isPending`, shows the welcome and returns true, so the offer never ends
  on plans a member would buy a second time (`aPurchaseThatLandsWhileTheOfferStandsIsWelcomed`). For a member
  the backend already knew it changes no page, logs once and returns false: the offer has nothing for them, and
  whoever holds the screen closes it (`aMemberTheBackendKnewIsNotWelcomedForAPurchaseTheyNeverMade`).
- `noteClosed()` only logs, with the offer and the page it stood on; the view calls it when it goes.
- No explicit isolation annotation: main-actor by the target's default.

## Side Effects

- Through `PremiumStore`: the store's products read (`plans()`), the store's purchase sheet and the claim
  (`buy(_:)`: `POST /api/me/premium/apple`), the store account asked again and its purchases claimed
  (`restore()`).
- `errorCenter.report` for a failed purchase, a failed restore and a restore that found nothing.
- Logging (`.premium`): info "Premium offer opened from <offer>" when the plans are first read, "Purchase of
  <product> started from <offer>", "Restore found nothing for the caller", "Premium offer from <offer> closed on
  <page>" (the page as "advantages", "plans" or "welcome"; "story <n>" until 2026-12-20), and since 2026-12-20
  that an offer "met a member" (pinned as count plus that fragment); warning "Premium offer has no plans to
  show"; error "Premium offer's plans failed to load". Tests pin these as count plus fragment.
- No spawned tasks, no dismissal, no disk.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/PaywallViewModelTests.swift`, suite `PaywallViewModelTests`:
  `anAskToSubscribeOpensOnThePlans(offer:)`, `anOfferTheCallerDidNotAskForSaysFirstWhatPremiumAdds(offer:)`,
  `withNothingToExplainEveryOfferOpensOnThePlans`, `everyAdvantageHasAMarkATitleAndALineOfItsOwn` (the four of
  2026-12-20, in place of `theStoryStepsThroughItsPagesAndEndsOnThePlans` and `skipGoesStraightToThePlans`),
  `thePlansOpenOnTheFirstOnOfferAndThePickerStartsWithTheShortest`,
  `aStoreWithNothingToSellSaysSoAndNothingCanBeBought`, `aPurchaseEndsOnTheWelcomeWithTheMembersNumber`,
  `aClosedStoreSheetChangesNothingAndAWaitingPurchaseSaysSo`, `aSecondTapWhileAPurchaseRunsBuysNothing`,
  `aPurchaseThatLandsWhileTheOfferStandsIsWelcomed` and
  `aMemberTheBackendKnewIsNotWelcomedForAPurchaseTheyNeverMade` (both 2026-12-20),
  `aFailedPurchaseReachesThePopupAndThePageStays`,
  `restoringWelcomesAMemberBackAndTellsAnyoneElseThereWasNothing`, `theCloseIsLoggedWithWhereThePageStood`).
- Not pinned by a test: a read of the plans cancelled and asked again. The suite as it stands after the rework
  was read in the sources, not run for this entry.
