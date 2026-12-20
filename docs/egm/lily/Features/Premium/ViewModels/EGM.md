# Premium ViewModels

Source: `lily/Features/Premium/ViewModels/`

## Overview

`PaywallViewModel` owns one showing of the Premium offer: a story of three pages, then the plans, then, after a
purchase or a restore that found a member, the welcome. The plans are read from the store while the story is up;
the plan a purchase is made of is the one the page shows. It buys and restores through `PremiumStore`
([State](../State/EGM.md)), which it holds as the concrete type, as the two other state holders do. A purchase the
caller closed changes nothing, one that waits for an approval says so, and a failure reaches the shared popup with
the page left for another try. One is made per showing by `AppDependencies.makePaywallViewModel(for:)`
(`lily/App/AppDependencies+Premium.swift`) and kept by `PaywallScreen` ([Views](../Views/EGM.md)).

## Interface

- `PaywallViewModel` (`lily/Features/Premium/ViewModels/PaywallViewModel.swift:PaywallViewModel`): `@Observable
  final class`.
  - `init(offer: PremiumOffer, store: PremiumStore, errorCenter: ErrorCenter, logger: any Logging)`.
  - `enum Page: Equatable { case story(Int), plans, welcome }`.
  - State: `let offer: PremiumOffer`, `let story: [PaywallStoryPage]`, `private(set) var page: Page` (starts at
    `.story(0)`), `private(set) var plans: [PremiumPlan]`, `private(set) var plansPhase: LoadPhase` (starts at
    `.waiting`), `var selectedPlanID: String?`, `private(set) var isBuying`, `private(set) var isPending`.
  - Derived: `selectedPlan: PremiumPlan?`, `pickerPlans: [PremiumPlan]`, `saving: Int?`, `memberNumber: String?`,
    `storyIndex: Int` (get and set, for the pager).
  - `func load() async`, `func proceed()`, `func skip()`, `func buy() async`, `func restore() async`, `func
    noteClosed()`.

## Invariants

- `story` is `PaywallStoryPage.all` read once, at `init`: the pages are in the language of the moment the offer
  opened.
- `load()` runs only while `plansPhase == .waiting`. It reads `store.plans()` and selects the first, which is the
  store's order (`AppConfig.Premium.productIDs`, the yearly plan first); `plansPhase` becomes `.arrived` with
  plans and `.failed` with none or after a thrown error. Neither reaches the popup: the plans page says it. A
  cancelled read leaves `.waiting`, so a later `load()` reads again
  (`PaywallViewModelTests.aStoreWithNothingToSellSaysSoAndNothingCanBeBought`).
- `pickerPlans` is `plans` by the months of their period, the shortest first (Monthly, then Yearly); `saving` is
  the most the selected plan saves against any plan on offer, `nil` with no plan selected or nothing saved
  (`thePlansOpenOnTheFirstOnOfferAndThePickerStartsWithTheShortest`).
- `proceed()` steps the story and, after its last page, shows the plans; `skip()` shows the plans from any story
  page; both do nothing off the story. `storyIndex` reads the story's page, or its last one off the story, and a
  write (the pager's swipe, either way) is taken only on the story and for a page it has. Nothing leads back from
  the plans to the story, or from the welcome.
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
- `noteClosed()` only logs, with the offer and the page it stood on; the view calls it when it goes.
- No explicit isolation annotation: main-actor by the target's default.

## Side Effects

- Through `PremiumStore`: the store's products read (`plans()`), the store's purchase sheet and the claim
  (`buy(_:)`: `POST /api/me/premium/apple`), the store account asked again and its purchases claimed
  (`restore()`).
- `errorCenter.report` for a failed purchase, a failed restore and a restore that found nothing.
- Logging (`.premium`): info "Premium offer opened from <offer>" when the plans are first read, "Purchase of
  <product> started from <offer>", "Restore found nothing for the caller", "Premium offer from <offer> closed on
  <page>" (the page as "story <n>", "plans" or "welcome"); warning "Premium offer has no plans to show"; error
  "Premium offer's plans failed to load". Tests pin these as count plus fragment.
- No spawned tasks, no dismissal, no disk.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/PaywallViewModelTests.swift`, suite `PaywallViewModelTests`:
  `theStoryStepsThroughItsPagesAndEndsOnThePlans`, `skipGoesStraightToThePlans`,
  `thePlansOpenOnTheFirstOnOfferAndThePickerStartsWithTheShortest`,
  `aStoreWithNothingToSellSaysSoAndNothingCanBeBought`, `aPurchaseEndsOnTheWelcomeWithTheMembersNumber`,
  `aClosedStoreSheetChangesNothingAndAWaitingPurchaseSaysSo`, `aSecondTapWhileAPurchaseRunsBuysNothing`,
  `aFailedPurchaseReachesThePopupAndThePageStays`,
  `restoringWelcomesAMemberBackAndTellsAnyoneElseThereWasNothing`, `theCloseIsLoggedWithWhereThePageStood`).
- Not pinned by a test: a read of the plans cancelled and asked again.
