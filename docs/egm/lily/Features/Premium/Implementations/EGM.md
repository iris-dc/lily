# Premium Implementations

Source: `lily/Features/Premium/Implementations/`

## Overview

The conformers of the two boundaries ([Interfaces](../Interfaces/EGM.md)): the backend with the App Store for a live
run, both in memory for previews, UI tests and `-mock-events` runs (`PremiumWiring.remote`, `.mock` in
`lily/App/AppDependencies+Premium.swift`). All four classes are main-actor isolated by the target's default.

## Interface

- `RemotePremiumRepository` (`lily/Features/Premium/Implementations/RemotePremiumRepository.swift`): `init(client:
  any APIClient)`.
- `StoreKitPremiumPurchaser` (`lily/Features/Premium/Implementations/StoreKitPremiumPurchaser.swift`):
  `init(productIDs: [String] = AppConfig.Premium.productIDs, logger: any Logging)`. The only file that imports
  StoreKit; it imports UIKit too, for the scene `manage()` raises the store's page over.
- `MockPremiumRepository` (`lily/Features/Premium/Implementations/MockPremiumRepository.swift`): `init(identity:
  any IdentityProvider, logger: any Logging, startsLapsed: Bool = false, now: @escaping () -> Date = { .now })`.
- `MockPremiumPurchaser` (`lily/Features/Premium/Implementations/MockPremiumPurchaser.swift`): `init(logger: any
  Logging, now: @escaping () -> Date = { .now })`; `private(set) var held: [PremiumReceipt]`; `static func end(of:
  from:calendar:) -> Date`.

- **2026-12-26.** `MockPremiumRepository.noteDeleted(userID:)`, `takeBack(transactionID:)`
  [`lily/Features/Premium/Implementations/MockPremiumRepository.swift:MockPremiumRepository`];
  `MockPremiumPurchaser.renew(_:until:keepingToken:) -> PremiumReceipt?`, `refund(_:)`
  [`lily/Features/Premium/Implementations/MockPremiumPurchaser.swift:MockPremiumPurchaser`].

## Invariants

- `RemotePremiumRepository.state` is `GET /api/me/premium` through `sendIfServed`: a backend that does not serve the
  route reads as `PremiumState.none`; any other failure without a code is `.premium(.unavailable)`.
- `RemotePremiumRepository.claim` is one `POST /api/me/premium/apple` with `PremiumClaim`; no retry here (the one
  repeat after `TRY_AGAIN` is `PremiumStore`'s, [State](../State/EGM.md)). A failure without a code is
  `.premium(.activationFailed)` (the purchase is paid by then); `PURCHASE_INVALID`, `PURCHASE_NOT_YOURS` and
  `PREMIUM_UNAVAILABLE` keep their own cases (`RemotePremiumRepositoryTests`).
- `StoreKitPremiumPurchaser` turns only a transaction the device verified into a receipt, and passes over a revoked
  one and one of a product that is not in `productIDs` (`receipt(from:)`). The receipt's `signedTransaction` is the
  verification result's `jwsRepresentation`.
- `StoreKitPremiumPurchaser.purchase` needs the product from the last `plans()` (else `.premium(.unavailable)`),
  buys with `.appAccountToken(token)`, and maps the result: verified success to `.bought`, an unverified one to
  `.premium(.notVerified)`, `.pending`, `.userCancelled` to `.cancelled`. A thrown `StoreKitError.userCancelled`
  is `.cancelled` too, with no log line: a caller who closed the store's sheet asked for nothing. Any other
  thrown store error is `.premium(.purchaseFailed)`, a `StoreKitError.networkError` `.network`.
- A plan's `trial` is the introductory offer only when it is a free trial and the store account is still eligible;
  a product that is no subscription yields no plan. Its `displayPrice` is the product's, and its
  `monthlyDisplayPrice` the price divided by the period's months in the product's own `priceFormatStyle`: the price
  itself for a monthly plan, `nil` for a period no month divides (`plan(from:)`).
- `finish` finishes the transaction behind a receipt handed out by this instance, once.
- `restore` is `AppStore.sync()`; a caller who closes the store's sign-in is not an error.
- `StoreKitPremiumPurchaser.manage` raises `AppStore.showManageSubscriptions(in:)` over the foreground-active
  window scene, else the first connected one. With no scene it logs a warning and throws
  `.premium(.unavailable)`; a failure of the store's page is logged as an error and thrown as
  `.premium(.unavailable)` too, whatever it was: the caller is told rather than left with a tap that did nothing.
  `MockPremiumPurchaser.manage` logs one line and never throws.
- `MockPremiumRepository.claim` keeps Laurel's rules: text the mock store never signed, or a product that is not on
  sale, is `.premium(.notVerified)`; a transaction made for another account is `.premium(.notYours)`; an older
  transaction never replaces a later expiry; `premium` is judged against `now()` at every read; a guest is
  `.sessionExpired` (`MockPremiumWorldTests`).
- `MockPremiumRepository` numbers members in the order they first subscribed: `memberNumber` is the caller's place
  in that order, from 1, and stays after the subscription ended; an account that never subscribed reads
  `PremiumState.none`. A subscription claimed from a transaction with `isTrial` is recorded with `trial: true`,
  any other without the key (`MockPremiumWorldTests.aMemberKeepsTheNumberOfTheirPlaceAmongTheMembers`).
- `MockPremiumRepository(startsLapsed: true)` (`-mock-premium lapsed`): a caller it meets for the first time, on a
  read or a claim, is entered as a member whose free trial of the first product ended a day before `now()`, so the
  first `state()` answers not Premium with a lapsed trial (`MockPremiumWorldTests.aMockRunCanStartFromAnEndedTrial`).
- `MockPremiumPurchaser` sells at once: a yearly plan at 99.99 and a monthly at 29.99 PLN, each worded through
  `Price`, the yearly's month computed the same way, with a week's trial on both until something was bought. A
  purchase runs to the end of the trial when the plan has one, else of the period, from `now()`, and its
  transaction says whether it was the trial. It sends nothing by itself (`updates()` finishes at once); `finish`
  and `restore` do nothing.

- **2026-12-26.** `MockPremiumRepository.claim` judges whose a purchase is as Laurel does: one that carries the
  caller's token is theirs; one that carries none is theirs when it belongs to the subscription on their record
  and `.premium(.notYours)` otherwise; one that carries another account's token is refused while that account
  stands, and goes once, to whoever presents it first, when the account was deleted; a transaction taken back
  (a refund) answers the record as it stands (superseded 2026-12-27, the next entry) [`lily/Features/Premium/Implementations/MockPremiumRepository.swift:MockPremiumRepository.claim(signedTransaction:)`].
- **2026-12-27.** A transaction the store took back is refused, as Laurel refuses it since the same day
  (`400 PURCHASE_INVALID`): whose it is comes first, so to an account it is not theirs to claim it stays
  `.premium(.notYours)`; to its buyer, its subscription's holder and a deleted account's successor it is
  `.premium(.notVerified)`, one warning under `.premium` ("the store took the purchase back"), and it makes
  nobody the subscription's holder [`lily/Features/Premium/Implementations/MockPremiumRepository.swift:MockPremiumRepository.claim(signedTransaction:)`].

## Side Effects

- Network (`RemotePremiumRepository`): the two routes above (`AppConfig.API.Paths.premium`, `premiumApple`).
- The App Store (`StoreKitPremiumPurchaser`): `Product.products(for:)`, `Product.purchase(options:)` (the system's
  purchase sheet), `Transaction.currentEntitlements`, `Transaction.updates` (a task per `updates()` call, cancelled
  when the stream ends), `Transaction.finish()`, `AppStore.sync()` (may ask for the store account's sign-in),
  `AppStore.showManageSubscriptions(in:)` (the system's subscriptions sheet) with a read of
  `UIApplication.shared.connectedScenes`.
- Logging (`.premium`): what the store offers ("Store offers N of M plans"), products that failed to load, a purchase
  that failed, an unverified transaction passed over, a restore closed or failed, no scene for the store's page
  (warning) and that page failing to open (error); the mocks log a sale, a claim recorded, a claim refused and
  that the store's page was asked for. Ids only, never the signed transaction.
- In-memory state: the purchaser's products and unfinished transactions; the mocks' receipts, subscriptions, the
  order of members and the callers met.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/RemotePremiumRepositoryTests.swift`, `MockPremiumWorldTests.swift`).
- On request: `lilyTests/Premium/StoreKitPremiumPurchaserTests.swift` drives the real adapter against Xcode's local
  test store (`lilyTests/Premium/Premium.storekit`). It is skipped in the gate, whose unsigned build the test store
  refuses to serve, and runs with a signed build and `TEST_RUNNER_STOREKIT_OUT=<directory>` (the command is in
  `docs/notes/premium.md`).
- No test calls `StoreKitPremiumPurchaser.manage()`: it needs a window scene and the system's sheet.
- Since the merge review of 2026-12-20 the same file holds a second suite that runs in every gate,
  `StoreKitPremiumPurchaserOfflineTests`: what the adapter decides without a store
  (`aPlanTheStoreWasNeverAskedForCannotBeBought`: a plan the store was never asked for is
  `.premium(.unavailable)`). The gated suite keeps `theStoreOffersBothPlansInOrderWithTheirTrial` and
  `aPurchaseCarriesTheAccountsTokenAndIsHeldUntilItEnds`.

- **2026-12-26**: `lilyTests/Premium/MockPremiumWorldTests.swift` (`MockPremiumHoldersTests`, 8).

- **2026-12-26, the low bucket (T3).** `RemotePremiumRepository.state()` throws `.premium(.unavailable)` for a
  backend that does not serve the route (it answered `.none`): the state stays unknown and nothing is offered
  [`lily/Features/Premium/Implementations/RemotePremiumRepository.swift:RemotePremiumRepository.state()`].
  `MockPremiumRepository` and `MockPremiumPurchaser` are built into debug builds alone. Test (unrun):
  `RemotePremiumRepositoryTests.aBackendWithoutTheRouteLeavesTheStateUnknown`.
- **2026-12-27**: `lilyTests/Premium/MockPremiumWorldTests.swift`, suite `MockPremiumHoldersTests`:
  `aRefundedPurchasePostedAgainIsRefusedForItsBuyerToo`, `aRefundedPurchaseStaysAnotherAccountsToAStranger`,
  `aRefundedPurchaseOfADeletedAccountIsTakenByNobody`.

