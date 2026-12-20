# Premium State

Source: `lily/Features/Premium/State/`

## Overview

Three holders, each one instance for the app's lifetime and a session observer (`PremiumDependencies`,
`lily/App/AppDependencies+Premium.swift`). `PremiumStore` is the caller's Premium as the backend last answered it,
the purchase, and the ways a purchase the store holds reaches the backend; Profile's card, the mark and the two
holders below draw from it. `PremiumWelcome` decides whether the welcome offer is due: once, for an account that
registered on this device, after the interests page. `PremiumMoments` decides what Home says about Premium above
its lists: that a subscription ran out, once per subscription, or thanks at a milestone of joined games. Both read
the store and keep their own hint with the session's snapshots (`ListSnapshotStore`), per user.

## Interface

- `PremiumStore` (`lily/Features/Premium/State/PremiumStore.swift:PremiumStore`): `@Observable final class`,
  `PremiumSettling`, `SessionObserver`; `init(repository: any PremiumRepository, purchaser: any PremiumPurchasing,
  identity: any IdentityProvider, logger: any Logging, sleep: @escaping Sleep = systemSleep, now: @escaping () ->
  Date = { .now })`; `private(set) var state: PremiumState?`; `private(set) var boughtHere: Bool`; `var isPremium:
  Bool`; `func manage() async throws`; `func load() async throws`; `func plans() async throws -> [PremiumPlan]`;
  `func buy(_ plan: PremiumPlan) async throws -> PremiumPurchaseOutcome`; `func restore() async throws`; `func
  settle() async`; `func listen()`; `func sessionDidEnd()`; private `take(_:)`, `hasRunOut`, `claimAsked(_:for:)`,
  `claim(_:for:)`, `apply(_:for:)`, `heldReceipts(for:)`, `reflects(_:)`, `isVerdict(_:)`.
- `PremiumWelcome` (`lily/Features/Premium/State/PremiumWelcome.swift:PremiumWelcome`): `@Observable final class`,
  `WelcomeOffering`, `SessionObserver`; `init(store: PremiumStore, identity: any IdentityProvider, snapshots: any
  ListSnapshotStore, logger: any Logging, isEnabled: Bool = AppConfig.FeatureFlags.premium)`; `var isDue: Bool`;
  `func dropIfMember()`; `func sessionDidSignIn(overShell:isNewAccount:)`; `func settle()`; `func sessionDidEnd()`;
  private `isOffering` and the pending snapshot's `isPending(_:)`, `setPending(_:for:)`, `key(for:)`.
- `PremiumMoments` (`lily/Features/Premium/State/PremiumMoments.swift:PremiumMoments`): `@Observable final class`,
  `GameJoinNoting`, `SessionObserver`; `init(store: PremiumStore, identity: any IdentityProvider, snapshots: any
  ListSnapshotStore, logger: any Logging, startingGames: Int = 0, isEnabled: Bool = AppConfig.FeatureFlags.premium,
  now: @escaping () -> Date = { .now })`; `var card: PremiumHomeCard?`; `func noteJoinedGame(_ eventID: String)`;
  `func close(_ card: PremiumHomeCard)`; `func sessionDidSignIn(overShell:isNewAccount:)`, `func
  sessionDidRestore()`, `func sessionDidEnd()`; private `record`, `current`, `read()`, `save(_:)`, `isFree(_:)`,
  `key(for:)`.

## Invariants

`PremiumStore`:

- `state` is the backend's answer and nothing else; `nil` until it was asked and after the session ended. An answer
  that arrives for a previous caller is dropped (`apply`, `IdentityProvider.isStillCaller`). `isPremium` is
  `state?.premium ?? false`: until the backend answered, nobody is a member.
- `boughtHere` says the caller bought, or restored a purchase, in this session: a member by their own tap just
  now, not one the backend already knew. It is set by `claimAsked(_:for:)`, the claim the caller asked for and
  waits on: in `buy` once the store sold, and in `restore` for each receipt the store holds for the caller, each
  ahead of the claim, so it stands when the state turns. A purchase closed or left pending does not set it, nor
  does a restore that found nothing; `sessionDidEnd` clears it
  (`PremiumStoreTests.aPurchaseOrARestoredOneMadeHereIsKnownUntilTheSessionEnds`). A claim made by `settle()`
  or by `listen()` does not set it: nobody tapped.
- A purchase is made under `AccountToken.token(for:)` of the caller, and only a receipt that carries that token is
  ever claimed (`buy`, `heldReceipts`, `take`): the store account's subscription never follows another account that
  signs in on the same device. A receipt without a token is nobody's.
- Every claim goes through `claim(_:for:)`, which repeats it once when the backend answers `TRY_AGAIN`
  (`LostRace.attemptTwice`, after `AppConfig.API.tryAgainDelay` on the injected `sleep`): a claim that lost a
  race is made once more before anyone is told; a second `TRY_AGAIN` is a failure like any other
  (`PremiumStoreTests.aClaimThatLostARaceIsMadeOnceMore`, `aClaimThatLosesTwiceLeavesAPaidPurchaseToBeClaimedLater`).
- A receipt is finished with the store once the backend took it or refused it for good (`.premium(.notVerified)`,
  `.premium(.notYours)`); a refused one is remembered and passed over by `settle()` and `listen()` until the
  session ends or the caller restores
  (`PremiumStoreSettleTests.aPurchaseTheBackendRefusedIsNotOfferedAgainInThisLaunch`). A claim whose outcome is
  unknown leaves it open.
- `buy`: a guest is `.sessionExpired` and the store is not asked; `.pending` and `.cancelled` claim nothing; after
  `.bought` the claim runs through `claimAsked`: a refusal for good is thrown as it is, a cancellation as it is,
  and any other failure as `.premium(.activationFailed)` whatever it was (the purchase is paid).
- `restore` does nothing for a guest. It asks the store first, and a store failure claims nothing. Then it
  forgets the refusals of the launch (the caller asked, and is owed the answer) and claims each receipt held for
  the caller through `claimAsked`, so a purchase refused earlier is asked about again and its own refusal told,
  and a failure that is no verdict reads `.premium(.activationFailed)` as after a purchase
  (`PremiumStoreTests.restoringAsksAgainAboutAPurchaseRefusedEarlier`). The first failed claim ends the restore.
- `settle` does nothing for a guest. For a signed-in caller it reads the state when `state` is `nil`, so once a
  session once the read answered (`PremiumStoreSettleTests.theStateIsReadOnceASessionAndNothingIsClaimedWithoutAPurchase`),
  and again when the record on file has run out (`hasRunOut`: the record says member, carries a subscription,
  and that subscription's `expiresAt` is not after `now()`): it was renewed or it ended, and either is news. A
  record that still runs, and one that says not Premium, is not read again
  (`PremiumStoreSettleTests.aRecordThatRanOutIsReadAgainAndOneStillRunningIsNot`). Then it claims each receipt the
  store holds for the caller that the record does not yet reflect. A failed read claims nothing; any failure is
  one warning and the next run tries again; a cancellation is silent.
- `reflects(_:)` compares to the second: the record reflects a receipt when its `expiresAt` is less than a second
  short of the receipt's `expires` (the backend keeps whole seconds, a store's date may carry more), so the same
  purchase is not claimed again for a fraction
  (`PremiumStoreSettleTests.aRecordThatRunsAsLongToTheSecondIsNotClaimedAgain`). No record, or a receipt without
  an expiry, is not reflected.
- `listen` starts one task for the store's lifetime however often it is called; the task holds the store weakly and
  is cancelled in `deinit`.
- `manage` hands on to `PremiumPurchasing.manage()` and nothing else; what the store throws when its page cannot
  open is the caller's to report (`PremiumStoreTests.theStoresPageThatCannotOpenIsTold`).
- `sessionDidEnd` forgets the state, `boughtHere` and the refusals of the launch.

`PremiumWelcome`:

- `isDue` is `isOffering && (!store.isPremium || store.boughtHere)`: the offer was raised and has not been closed,
  and the caller is no member as far as the backend has said, or became one by a purchase or a restore in this
  session. So an account the backend already knows as a member is not offered, and whoever subscribes on the page
  keeps it, for the welcome it ends with (`PremiumWelcomeTests.whoSubscribesOnThePageKeepsItForItsWelcome`).
- The offer is raised in two places, both for an account that registered on this device: `init`, when a user is
  signed in and the pending snapshot for that user reads true (the first frame of a later launch), and
  `sessionDidSignIn(overShell:isNewAccount:)` for a new account on the landing. A new account inside the shell
  only has the snapshot saved as true and is offered at the next launch, so nothing is drawn over the screen the
  person was on. An account that existed is not offered and nothing is saved. `sessionDidRestore()` is left at the
  protocol's default.
- With `isEnabled` false nothing is read, saved or raised by `init`, `sessionDidSignIn` or `settle()`. The
  composition root passes the flag and, in a mock run, `PremiumWiring.offersWelcome`
  (`lily/App/AppDependencies+Premium.swift:AppDependencies.makePremiumDependencies`).
- `settle()`, the page closed whatever was chosen on it, does nothing unless the offer was raised; it lowers it and
  saves the pending snapshot as false for the current user: closing is final
  (`PremiumWelcomeTests.aRegistrationOnTheLandingIsOfferedAtOnceAndClosingIsFinal`).
- `dropIfMember()` does nothing for a caller who is no member, or with nobody signed in. For a member, what was
  kept for the next launch goes whoever they are: the pending snapshot is saved as false. The page that is up
  goes with it, unless they subscribed on it (`isOffering && store.boughtHere`), which leaves the page to its
  welcome; there only the snapshot is cleared, so a process that ends under the welcome raises nothing at the
  next launch. It acts once: with no page to lower and no snapshot reading true it writes and logs nothing
  (`PremiumWelcomeTests.aMemberFoundWhileTheOfferIsUpIsNotOfferedAgain`,
  `whoSubscribesOnThePageKeepsItForItsWelcome`, `aSubscriptionMadeElsewhereDropsTheOfferKeptForTheNextLaunch`).
  Two callers: the shell's run, right after the caller's state was read and the held purchases claimed
  (`lily/Features/Shell/Services/ShellSync.swift:ShellSync.offerPushThenSettlePremium()`), and the composition root
  when the shell's cover has gone (`lily/App/AppDependencies+Premium.swift:AppDependencies.premiumOfferDidDismiss()`).
- `sessionDidEnd()` lowers the offer and writes nothing: the pending snapshot goes with the session's snapshots.
- The pending snapshot is a hint: a `Bool` under `ListSnapshotKey(list: AppConfig.Lists.premiumWelcomeSnapshot,
  userID:)` ("premium-welcome"), read in `init` and by `dropIfMember()`, a miss reading as false. Lost, the account
  is not offered. A mock run keeps no snapshots (`NoOpListSnapshotStore`), so there only a registration on the
  landing raises the offer.
- That the offer follows the interests page is the root's rule, not this type's
  (`lily/App/AppRootView.swift:AppRootView.showsWelcomeOffer`).
- Until the session's state was read `store.isPremium` is false, so an offer raised in `init` for a member the
  backend knows stands from the first frame until the shell's run, after its other loads for the caller, has read the
  state and called `dropIfMember()`; it is then dropped for good. A purchase that arrives by itself
  (`PremiumStore.listen()`) while the page is up lowers `isDue` at once, without the welcome (`boughtHere` is not
  set), and the snapshot stays true until one of the two callers above runs again; a process that ended before
  that raises the page once more at the next launch, until that launch's run drops it.

`PremiumMoments`:

- `card` is `nil` unless the type is enabled, the caller's record was read, and the store's state is known and
  says not Premium: nothing is said to a guest, to a member, in a build without Premium, or before the backend
  answered (`PremiumMomentsTests.nothingIsSaidUntilTheStateIsKnown`). An ended subscription comes first:
  `.lapsed(trial:)` while `state.lapsed` is a subscription whose expiry is not the one the caller closed the card
  of (`trial` is the record's, absent reading as paid). Otherwise `.milestone(games:)` while one stands.
- `noteJoinedGame(_:)` counts a game once, by its id, for a signed-in caller: a game left and joined again is one
  (`PremiumMomentsTests.aGameLeftAndJoinedAgainCountsOnce`). Nothing is counted in a build without Premium, or once
  the count has come to the last of `AppConfig.Premium.milestones` (10, 25, 50, 100): past it there is nothing
  left to count for, and the ids kept stop growing.
- The milestone check runs at every noted join, counted or not. The milestone reached is the largest the count has
  come to that no card was shown for. Its card goes up only when none stands, the store does not say member, and
  `AppConfig.Premium.momentInterval` (14 days) has passed since the last one went up; it then marks that milestone
  and every lower one as shown. A milestone reached while one of those holds it back is not marked, so a later
  join raises it under its own number, the last milestone too, by a join past the hundredth or of a game already
  counted: a card may come late but never names a number the caller has not reached
  (`PremiumMomentsTests.twoMilestoneCardsNeverComeWithinTheInterval`,
  `aMilestoneHeldBackAtTheLastCountedGameIsSaidAtALaterJoin`).
- What is counted is a join that landed on this device since the sign-in; a join made elsewhere, or an invitation
  accepted in the inbox, is not.
- `close(_:)`: a lapsed card records the expiry of the subscription that ran out, so it is said once per
  subscription and another one that runs out is said again; a milestone card clears the standing milestone, which
  stays among the shown. Either way the card does not come back.
- The record is the caller's: read in `init` and when a session is signed in or restored, for a user whose record
  is not held yet, from the snapshot under `ListSnapshotKey(list: AppConfig.Lists.premiumMomentsSnapshot, userID:)`
  ("premium-moments"), else a new one that starts at `startingGames` with no game counted. `sessionDidEnd()` drops
  it and writes nothing; a guest has none, and nothing is saved for one
  (`PremiumMomentsTests.theRecordIsKeptForTheCallerAndGoesWithTheSession`).
- Membership is judged by `store.isPremium`, which is false until the state was read: a join counted before the
  session's first answer is judged as a non-member's.

## Side Effects

- Through the boundaries: the store's sheets and the two backend routes (see [Implementations](../Implementations/EGM.md)).
- Disk through the injected `ListSnapshotStore` only: `PremiumWelcome` reads in `init` and in `dropIfMember()` and
  saves on a new account's sign-in, on a `settle()` that closed the offer and on a `dropIfMember()` that acted;
  `PremiumMoments` reads when a caller arrives and saves at every noted join and every closed card. In a mock
  run the store is `NoOpListSnapshotStore`, which keeps nothing: the welcome's flag is never read back, and the
  moments' record lives in memory until the session ends.
- Tasks: `PremiumStore.listen()`'s one unstructured task; the two other holders spawn none and make no request.
  A claim repeated after `TRY_AGAIN` waits `AppConfig.API.tryAgainDelay` (400 ms) on the store's `sleep`.
- Logging (`.premium`), `PremiumStore`: info "Purchase <id> of <product> claimed for <user>; premium <bool>",
  "Purchase of <product> by <user> ended pending|cancelled", "Purchases restored for <user>; premium <bool>",
  "Purchase <id> from the store is not the caller's to claim; left open", and one line that a claim "lost a
  race; retrying once" (`LostRace`'s, pinned as count plus "retrying once"); warning "Purchase <id> of <product>
  refused for <user>", "Premium of <user> not settled", "Purchase <id> from the store not claimed"; error "Purchase
  <id> of <product> not claimed for <user>"; and `.cache` debug for a state dropped for a previous caller.
  `PremiumWelcome`: info when the offer is raised at launch, when a registration inside the app leaves it to the
  next launch, when a registration on the landing raises it, "Welcome offer closed", and that a member's "welcome
  offer is dropped", ending "for later launches" when the page stays for its welcome. `PremiumMoments`: info
  "Milestone of <n> joined games reached; Home's card is up" and "Home's Premium card closed". Ids only. Tests
  pin these as count plus fragment.

## Verification

- Run: `./scripts/ci.sh unit`: `lilyTests/Premium/PremiumStoreTests.swift`, `PremiumStoreSettleTests.swift`;
  `lilyTests/Premium/PremiumMomentsTests.swift`, which holds both `PremiumMomentsTests` and `PremiumWelcomeTests`
  (among them `aMemberTheBackendKnowsAndABuildWithoutPremiumAreNeverOffered`); the wiring in
  `lilyTests/App/AppDependenciesPremiumTests.swift`; the shell's use in
  `lilyTests/Shell/ShellSyncPremiumTests.swift` (`ShellSyncPremiumTests`, `ShellSyncWelcomeTests`, whose
  `thePermissionOfferWaitsForTheWelcomeOfferToClose` also pins that an active run calls `dropIfMember()` once).
- Run: `./scripts/ci.sh ui` (`LilyPremiumTests.testARegistrationIsFollowedByTheWelcomeOfferOnce` and
  `testSubscribingOnTheWelcomeOfferEndsWithItsWelcome` under `-mock-premium welcome`,
  `testTheTenthJoinedGameIsThankedOnHomeOnce` under `milestone`,
  `testAnEndedTrialIsSaidOnHomeAndLeadsBackToTheOffer` under `lapsed`).
- Not pinned by a test: a purchase that arrives by itself while the welcome offer is up; a milestone reached
  before the state was read; the "for later launches" ending of the welcome's log line; that a restore clears
  the refusals only after the store answered.
