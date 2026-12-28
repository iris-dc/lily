# Premium Interfaces

Source: `lily/Features/Premium/Interfaces/`

## Overview

The boundaries of Premium and the three small protocols other features hold. `PremiumRepository` (the backend) and
`PremiumPurchasing` (the store) come as a pair, which `AppDependencies` binds (`PremiumWiring`). `PremiumSettling`
and `WelcomeOffering` are what the shell's sync knows of Premium (`ShellSync.Premium`); `GameJoinNoting` is what the
event detail knows. All five are main-actor isolated by the target's default.

## Interface

- `PremiumRepository` (`lily/Features/Premium/Interfaces/PremiumRepository.swift:PremiumRepository`): `func state()
  async throws -> PremiumState`; `func claim(signedTransaction: String) async throws -> PremiumState`.
- `PremiumPurchasing` (`lily/Features/Premium/Interfaces/PremiumPurchasing.swift:PremiumPurchasing`): `func plans()
  async throws -> [PremiumPlan]`; `func purchase(_ plan: PremiumPlan, for token: UUID) async throws ->
  PremiumPurchaseOutcome`; `func receipts() async -> [PremiumReceipt]`; `func updates() ->
  AsyncStream<PremiumReceipt>`; `func finish(_ receipt: PremiumReceipt) async`; `func restore() async throws`;
  `func manage() async throws`.
- `PremiumSettling` (`lily/Features/Premium/Interfaces/PremiumSettling.swift:PremiumSettling`): `func settle() async`.
- `GameJoinNoting` (`lily/Features/Premium/Interfaces/GameJoinNoting.swift:GameJoinNoting`): `func
  noteJoinedGame(_ eventID: String)`.
- `WelcomeOffering` (`lily/Features/Premium/Interfaces/WelcomeOffering.swift:WelcomeOffering`): `var isDue: Bool {
  get }`; `func dropIfMember()`.

- **2026-12-25** (LF-03). `SubscriptionBillingReading: AnyObject` with `billing: SubscriptionBilling { get }`,
  `readBilling() async`, `manage() async throws`
  (`lily/Features/Premium/Interfaces/SubscriptionBillingReading.swift:SubscriptionBillingReading`); met by
  `PremiumStore`.

## Invariants

- `claim` is idempotent: the same transaction again answers the same state.
- `plans()` answers in the order of `AppConfig.Premium.productIDs`, and none where the store has none.
- `purchase` never throws for a caller who closed the store's sheet: that is `.cancelled`.
- `receipts()` answers what the store account holds now, whoever each was bought for; the caller of the interface
  decides whose it is (`PremiumStore`).
- A receipt that is never passed to `finish` is offered again among `updates()` at a later launch.
- `manage()` raises the store's own page, where a subscription is changed or cancelled; it answers nothing, and
  throws when the page cannot be raised, so the caller is told rather than left with a tap that did nothing
  (the App Store's conformer throws `.premium(.unavailable)`; the mock's never throws).
- `settle()` is what the shell asks on every active run: the caller's state read once a session, then the
  purchases the store holds for them handed to the backend. It never throws and never raises the popup: nobody
  asked.
- `noteJoinedGame(_:)` is told once per landed join, with the game's id (`EventDetailViewModel.join`),
  synchronously; a game left and joined again is told again, and the conformer (`PremiumMoments`) decides what a
  join counts for: there, a game counts once.
- `WelcomeOffering.isDue` is true while the welcome offer covers the shell's entry: while it is, the shell loads
  nothing that would ask for a permission over it (`ShellSync.entryIsCovered`). The conformer is `PremiumWelcome`.
- `WelcomeOffering.dropIfMember()` is told once the shell has read who is a member
  (`ShellSync.offerPushThenSettlePremium()`, right after `PremiumSettling.settle()`): a member is owed no offer.
  It is synchronous, answers nothing, and what it drops is the conformer's to decide.

## Side Effects

None in this directory: protocol declarations only.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/`; the doubles are `lilyTests/Support/PremiumDoubles.swift`:
  `FakePremiumRepository`, `FakePremiumPurchaser`, `SpyPremiumSettling`, `SpyGameJoinNoting`,
  `StubWelcomeOffering`). The event detail's harness hands its view model the spy
  (`lilyTests/Support/EventDetailHarness.swift`), and `EventDetailViewModelTests` pins a landed join told once
  with the game's id and a refused one not told.
