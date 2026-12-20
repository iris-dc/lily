# Premium

Dated engineering notes for iskra Premium: the subscription, how it is bought, and who is Premium. Rules that apply
in every session are in `AGENTS.md`; this file holds the decisions, the why and the evidence.

## 2026-12-19: the subscription's plumbing, no screen yet

**Decisions (the owner's, the same day).** Premium is a subscription to the account. It is paid through Apple's
In-App Purchase (StoreKit 2), not Stripe: a subscription that unlocks things inside the app is a digital good, which
App Review requires to be sold through the App Store, and Google Play has the same rule for the Android app that is
planned. Stripe was the first idea and was dropped before any of it was committed; it stays the candidate for money
that pays for something in the real world (a coach's session, an event's fee), where the stores do not allow their
own billing. Nothing in the app is locked behind Premium yet, and there is no paywall or entry point: the owner
picks the promotion ideas first (`~/.claude/projects/-Users-makshr-lily/groups-plan/premium-paywall-ideas/`), and
the screen follows. What exists is what every one of those ideas needs.

**Who is Premium.** The backend, per account (`GET /api/me/premium`, `PremiumState`): `premium` judged at the read,
and the subscription on record (`source`, `productId`, `expiresAt`). That is the truth on every device and for every
store, so a subscription bought on a phone counts on a tablet and, later, on Android. The App Store on the device is
where a purchase is made and found again, never where the app reads who is Premium.

**How a purchase reaches the account.** A purchase is made under an account token (`AccountToken`): the user id
itself when it is a UUID, as every Cognito `sub` is, else the name-based UUID of its UTF-8 bytes (version 3, no
namespace, Java's `UUID.nameUUIDFromBytes`). The App Store signs the token into the transaction, the app posts the
signed transaction (`POST /api/me/premium/apple`, `{signedTransaction}`), and Laurel verifies the signature, the
bundle, the product and that the token is the caller's before it records anything. So the store account's
subscription never follows another iskra account that signs in on the same phone: the app claims only a purchase
that carries the caller's token (`PremiumStore`), and Laurel refuses any other (`PURCHASE_NOT_YOURS`). The vectors
`apple-tester` → `d9015b80-d9ca-3b8b-8cb5-61350949f7be` and `local-dev` → `29ad1dc8-6853-37ac-9e7e-9e1b0d1f661c`
are pinned on both sides (`AccountTokenTests`).

**The code** is `lily/Features/Premium/{Models,Interfaces,Implementations,State}`, the configuration
`lily/Config/AppConfig+Premium.swift`:

- Two boundaries, each behind an interface: `PremiumRepository` (Laurel: `state()`, `claim(signedTransaction:)`;
  `RemotePremiumRepository`, `MockPremiumRepository`) and `PremiumPurchasing` (the store: `plans()`,
  `purchase(_:for:)`, `receipts()`, `updates()`, `finish(_:)`, `restore()`; `StoreKitPremiumPurchaser`,
  `MockPremiumPurchaser`). They come as a pair (`PremiumWiring`): the backend with the App Store, or both in memory
  for previews, UI tests and `-mock-events` runs.
- `PremiumStore` (`AppDependencies.premium`, since later the same day `AppDependencies.premium.store`; one for
  the app's lifetime, a session observer) holds what the backend
  last answered and runs the purchase: `buy(_:)` buys under the caller's token and claims; `restore()` asks the store
  account again and claims what it holds for the caller; `listen()` takes what the store sends by itself (a
  renewal, an approval that was waited for) for the app's lifetime; `settle()` is the shell's last step of every
  active run (`ShellSync`, `PremiumSettling`) and hands over a purchase whose claim was lost.
- **When a purchase is finished with the store.** Once Laurel took it, or refused it for good (`PURCHASE_INVALID`,
  `PURCHASE_NOT_YOURS`; remembered for the launch, so the same answer is not earned twice). A claim whose outcome is
  unknown (no connection, a 5xx) leaves the purchase open: the store offers it again, and `settle()` claims it on
  the next run. To the person who just paid that reads "Premium isn't active yet… you won't be charged again"
  (`AppError.premium(.activationFailed)`), never "something went wrong".
- **Cost.** A launch without a subscription on the device makes no request for Premium at all: `settle()` reads the
  store's entitlements, which is local, and stops there. With one, it is one `GET` and, only when the record does
  not yet run as long as the purchase, one `POST`. (Superseded later the same day, see the next section: the state
  is read once a session for every signed-in caller, since Home and Profile now draw from it.)
- **Plans.** `PremiumPlan` carries the price, the store's own wording of it, the period and the free trial the store
  account may still take; `saving(against:)` is the whole percent a month of one plan costs less than a month of
  another, rounded down so the claim is never more than the truth (149.99 a year against 19.99 a month is 37).
  Product ids: `iris.lily.premium.yearly`, `iris.lily.premium.monthly` (`AppConfig.Premium.productIDs`, the same in
  Laurel's `premium.apple.product-ids` and, when they exist, in App Store Connect). The prices are placeholders.
- **Errors.** One `AppError` case, `premium(PremiumFailure)`, so the mapper's exhaustive switch names one case
  however many ways Premium can fail: `PURCHASE_INVALID` → `.notVerified`, `PURCHASE_NOT_YOURS` → `.notYours`,
  `PREMIUM_UNAVAILABLE` → `.unavailable`; the store's own refusal is `.purchaseFailed` ("Nothing was charged");
  copy in `ErrorMessageMapper+Premium.swift`, seven languages, owed a native read like the rest. `AppError`'s two
  helpers moved to `AppError+Wrapping.swift`, the enum's file being at its length limit. A
  purchase the caller closed is an outcome (`.cancelled`), not an error. A backend that does not serve the route yet
  reads as no Premium (`sendIfServed`), so the app may ship before Laurel.
- **The flag.** `AppConfig.FeatureFlags.premium` is on in Debug and Staging and off in Release: while the
  subscription exists in the test store alone, a Release build neither listens to the store nor settles.
- **Logging** (`LogCategory.premium`): what the store offers, a purchase sold, claimed, refused or not claimed, a
  restore, a settle that failed; ids only (user id, the store's transaction id, product id), never the signed
  transaction.

**Testing without Apple.** `lilyTests/Premium/Premium.storekit` is Xcode's local test store: the two products, a
week's free trial on each, the Polish storefront. `StoreKitPremiumPurchaserTests` drives the real StoreKit adapter
against it (`SKTestSession`, no dialogs): the plans in order with their trial, a purchase that carries the account's
token and a signed transaction, the entitlement held afterwards. **The suite runs on request, not in the gate.** The
test store serves only an app that is installed for development (signed, with `get-task-allow`), and `ci.sh` builds
with `CODE_SIGNING_ALLOWED=NO`: there the session's every call is refused ("iris.lily is not installed for
development", `SKInternalErrorDomain` 3, in the simulator's log only; nothing throws) and the store offers no
products, which the first gate run showed as two failures. Signing the built app by hand without entitlements does
not help. So the suite is enabled by an environment variable and a signed build:
`TEST_RUNNER_STOREKIT_OUT=/tmp/premium-storekit xcodebuild test -project lily.xcodeproj -scheme lily -destination
'platform=iOS Simulator,id=<udid>' -derivedDataPath build/DerivedData-signed -skipPackagePluginValidation
-parallel-testing-enabled NO -only-testing:lilyTests/StoreKitPremiumPurchaserTests` (no `CODE_SIGNING_ALLOWED=NO`,
and a derived data folder of its own, so the gate's unsigned products stay as they are). It also leaves the
purchase's signed transaction in that directory (`transaction.jws`), which a local Laurel can be handed with
`curl`. The `lily` scheme's Run action names the
file (`StoreKitConfigurationFileReference`; in Xcode: Product → Scheme → Edit Scheme → Run → Options → StoreKit
Configuration), so a run from Xcode buys from the test store and shows the App Store's own sheet; the reference was
written by hand and is owed one look in Xcode. The scheme is not in git (`lily.xcodeproj/xcshareddata/` is
ignored), so the setting exists on the Mac it was made on only: every other Mac picks
`lilyTests/Premium/Premium.storekit` in that dialog once. A launch from the command line (`simctl launch`, a UI test) has no
test store, so the store offers no plans there. A local Laurel accepts these
transactions in its `local` profile only (they are signed by Xcode, not by Apple).

**Not done, on purpose.** No paywall, no Profile row, no "Manage subscription" (they follow the owner's pick). No
warning on the delete-account page that an Apple subscription keeps renewing until it is cancelled with Apple, which
is owed with the first screen. Nothing reads `PremiumStore.isPremium` yet. (All four built later the same day, see
the next section.)

**What shipping needs** (none of it for testing): the paid Apple Developer Program, the two products in one
subscription group in App Store Connect, the Paid Apps agreement, the App Store Server Notifications URL
(`https://api.iskra.red/api/apple/notifications`) and the app's Apple ID in Laurel's configuration, and at least one
real benefit: Apple refuses an auto-renewing subscription that delivers nothing.

## 2026-12-19, later: the offer the owner picked

**The pick.** From the deck of 27 mock-ups (`premium-paywall-ideas/premium-design-ideas.pdf`, the second version;
the first, a written report, was rejected as "not what I expected... much less text") the owner chose A1, A2, A3,
A4, B3, C1, E1, E2, F1 and G3, at 29,99 a month or 99,99 a year, "no separate subscriptions for coaches yet", and
"we'll add some stuff behind the paywall later, keep it simple for now". Nothing is locked. The trial is the free
week C1 showed; the name stays "iskra Premium" and a subscriber is a "Founding member", as the mock-ups said.

**What was built** (`lily/Features/Premium/{ViewModels,Views}`, `State/PremiumWelcome`, `State/PremiumMoments`):

- **The offer** (`PaywallScreen`, `PaywallViewModel`): a story of three pages under the mark (B3: swiped, or
  stepped with "Continue"; "Skip" goes to the plans), then the plans (C1: a segmented Monthly | Yearly picker,
  yearly first; a month of the plan as the one large figure, "a month, billed 99,99 zł a year" under it, what it
  saves, "7 days free · Cancel any time", the button, what is charged and when in the store's own amount, "Not
  now" (the figure, the trial chip and "Not now" changed the same evening, see below), and Restore purchases,
  Terms of use and Privacy policy, which Apple asks a subscription's page to carry),
  then, after a purchase, the welcome (E2: "Welcome, founding member", "You are member № 0042.", "See my profile",
  "Done"). The button hands over to Apple's own sheet (E1); there is nothing of ours to draw there. Every price on
  the page is the store's: `PremiumPlan.displayPrice` and `monthlyDisplayPrice` (the store's format style), the
  saving computed from the two plans and rounded down. The story's three statements promise only what is true with
  nothing locked: the mark, new Premium features as they arrive, and that Premium pays for the app. The price-lock
  line of the mock-ups ("the launch price for as long as you stay") is not on the page: it is a commitment the
  owner has not made.
- **Where it comes up.** A1: once after a registration, drawn by the root over the shell like the interests page
  and right after it (`PremiumWelcome`, `AppRootView.showsWelcomeOffer`): a registration on the landing is offered
  at once, one made inside the app at the next launch, closing it is final, and what the shell held back for the
  interests page (Explore's loads with their position alert, the notifications offer) now waits for the offer too
  (`ShellSync.entryIsCovered`, `ShellSyncWelcomeTests`). Everywhere else the offer is the shell's one cover
  (`AppNavigation.premiumOffer`, `MainTabView`), which mounts its own error popup. A2: Profile's card under the
  name (`PremiumProfileCard`): the mark's fill and "Become a founding member" for someone who is no member; the
  profile sheet goes down first and the cover follows (`offerPremiumFromProfile`, as the coach flow does). For a
  member the card is glass, says "Founding member" (retitled "iskra Premium" the same evening, see below) and
  "Manage subscription", and raises the App Store's own
  subscriptions page (`PremiumPurchasing.manage`). A3 and G3: one card on Home above the lists
  (`PremiumHomeCardView`, `PremiumMoments`): that a subscription ran out ("Your trial has ended" where the record
  says `trial`, "Your Premium has ended" otherwise), said once per subscription, before a milestone; thanks at the
  10th, 25th, 50th and 100th joined game ("10 games with iskra"), each once and never two within fourteen days.
  The count is this device's since the sign-in (`EventDetailViewModel` tells `GameJoinNoting` of a landed join),
  kept with the session's snapshots, so a card may come late but never names a number the caller has not reached.
  A4: on another person's profile the chip is a button for a caller who is no member: the small sheet
  (`MemberMarkSheet`: "Marta is a founding member", "See iskra Premium", since the same evening "See Premium"
  like Home's card), whose button leads to the offer once
  the sheet has gone; inside the profile sheet, where a second sheet is not allowed, the chip opens the offer at
  once (`\.memberMarkOpensOffer`).
- **The mark** (F1): `PremiumMark` is a white spark (`sparkle`) on the sport fill, the fill every mark of the app
  wears; a member's avatar wears an accent ring (`premiumRing`) and the chip "Founding member" stands under the
  name (`PremiumChip`), on the caller's own profile (from `PremiumStore.isPremium`) and on another person's
  (`UserProfile.premium`).
- **Deleting the account.** A member's delete page carries a note that Apple bills the subscription and a deleted
  account does not end it, with "Manage subscription" (`DeletionPremiumNote`): Apple gives a developer no way to
  cancel a customer's subscription.
- **Who is a member, without a tap.** `PremiumStore.settle()` now reads the state once a session for every
  signed-in caller, at the end of the shell's run, since Profile's card, the mark and Home's card draw from it; the
  claims follow as before. One `GET /api/me/premium` a session; a backend without the route reads as no Premium.
- **Laurel** (same day): `trial` on the subscription, `memberNumber` beside `premium` (an atomic counter on a
  reserved users item; kept after the subscription ends), `premium: true` on `GET /api/users/{userId}` while that
  account is a member. All optional on the wire.
- **Mock runs** raise no offer by themselves, so no other walk meets one. `-mock-premium <scene>` starts a walk in
  one: `welcome` (a registration is followed by the offer), `milestone` (the caller's next joined game is their
  tenth), `lapsed` (the caller's free trial ended yesterday). Marta is a founding member in the fixtures. The mock
  store sells at 99,99 and 29,99 zł with a week's trial; the mock backend numbers members in the order they
  subscribed.
- **Errors.** `PremiumFailure.nothingToRestore` ("Nothing to restore") for a restore that found nothing for the
  caller. A store with nothing to sell is said on the plans page itself, not in a popup over a page that just
  opened.
- **Logging** adds: the offer opened and from where, a purchase started, the offer closed and on which page, the
  welcome offer raised and closed, a milestone reached, Home's card closed, a member's mark tapped.

**Tests.** `PaywallViewModelTests`, `PaywallCopyTests`, `PremiumMomentsTests`, `PremiumWelcomeTests`,
`ShellSyncWelcomeTests`, the wire and mock cases added to `RemotePremiumRepositoryTests` and
`MockPremiumWorldTests`, `AppDependenciesPremiumTests`; UI: `LilyPremiumTests` (five walks, in the shard of
`LilyCoachSetupTests`).

**Open.** The prices are the test store's and the mock's; App Store Connect will hold the real ones. The copy in
six languages is owed a native read. A subscriber sees no renewal date in the app (the store's page has it). The
member number is drawn from one counter for test and real purchases: Laurel's runbook has the reset before
launch. Nothing is locked, and Apple refuses a subscription that delivers nothing: one real benefit is owed
before a submission.

## 2026-12-19, evening: what the screenshots showed

A subagent judged thirteen screenshots of the offer on an iPhone 17 Pro (`/tmp/premium-shots-1`, the throwaway
`LilyPremiumTests+Shots`); what changed, and why:

- **The billed amount is the large figure.** The plans led with a month of the yearly plan ("8,33 zł") and said
  "billed 99,99 zł a year" under it in secondary ink, as mock-up C1 did. App Store guideline 3.1.2 wants the amount
  that is charged to be the most prominent price on the page, a derived monthly figure subordinate to it; a page
  the other way round is a known rejection. Now: "99,99 zł", "a year" in ink, then "8,33 zł a month" in secondary
  ink and the "Save 72%" chip (`PremiumPlan.periodNote`, `breakdown`). This departs from the mock-up the owner
  picked, on purpose.
- **The figure stands still.** The monthly plan has no breakdown and no saving, and the price jumped 22 pt when the
  picker moved. Both lines keep their room when they have nothing to say (drawn clear, hidden from VoiceOver).
- **"Not now" is gone from the plans.** It stood where "Continue" had been on the last story page, so a double tap
  on Continue closed the offer; the bar's close button is the way out, as on the story. "Cancel any time" stood
  twice at the foot (the chip and the billing line): the trial is now a plain line over the button, the billing
  line keeps the sentence.
- **The story.** "Welcome to iskra" stands on the first page only (it repeated on all three), over the mark, and
  the mark is pinned to the page's middle line with the words under it, so neither the mark nor the headline
  moves with a page's line count (measured on the second set: the mark at 265.3 pt on every page). "Skip" is not
  drawn on the last page, where it did what "Continue" does; its room stays, so "Continue" does not move.
- **The member's sheet** (A4) was a fixed 250 pt with about 117 pt of empty glass under the button; its detent is
  now the content's measured height (`onGeometryChange`).
- **Profile's card** is titled "iskra Premium" in both states ("Become a founding member" / "Manage subscription"
  under it): a member read "Founding member" twice, on the chip and on the card. It is laid out as a `Label` like
  the glass rows under it, so the words share their edge.
- **Home's card** closes with "Not now" in both forms ("Later" and "Close" before).
- **The chip on another person's profile** takes taps 9 pt beyond itself above and below (it is 27 pt tall); for a
  guest it is a plain chip, since a guest has no account to subscribe. The profile sheet's
  `\.memberMarkOpensOffer` moved onto the `NavigationStack` itself.

The second set of screenshots (`/tmp/premium-shots-2`) was judged the same way: all six fixes held (the figure at
the same height on both plans, to the pixel; the sheet 190 pt tall, 272 before; the card's icon and words on the
rows' edges within 1.3 pt).

Left as they are: Home's card stands above the session card and pushes the first event down by its height; the
three story pages share one picture (the mark); a few widows; the welcome page's mark stands 9 pt lower than the
story's (the plans always stand between them); the foot's links are drawn like the billing line over them. Both
plans carry the week's trial in the test store and the mock: which products really do is App Store Connect's.

**What reading the code for the contracts showed** (same evening; the agent that wrote `docs/egm/.../Premium`
reported these, each checked against the code before it was changed):

- **A purchase on the welcome offer lost its welcome.** `PremiumWelcome.isDue` was `isOffering && !isPremium`, so
  the claim's answer took the root's page away before "Welcome, founding member" was drawn. The store now says
  whether the caller bought or restored in this session (`PremiumStore.boughtHere`, set ahead of the claim, so it
  stands when the state turns), and the page stays for who subscribed on it; an account the backend already knows
  as a member is still not offered. A caller who subscribes under the shell's cover while an offer is kept for the
  next launch (a registration inside the app) has it dropped when the cover goes (`PremiumWelcome.dropIfMember`,
  `AppDependencies.premiumOfferDidDismiss`). Tests: `whoSubscribesOnThePageKeepsItForItsWelcome`,
  `aSubscriptionMadeElsewhereDropsTheOfferKeptForTheNextLaunch`, UI `testSubscribingOnTheWelcomeOfferEndsWithItsWelcome`.
- **A member's chip inside the profile sheet** raised the cover in the turn that lowered the sheet, which the
  presenter refuses; it now goes the way Profile's card does (`offerPremiumFromProfile(.memberMark)`: the sheet
  first, the cover once it has gone). `AppNavigationPremiumTests`.
- **Screens under the cover.** `lowerShellSheets()` lowers the offer's cover with the shell's sheets, so a
  notification's page or a link no longer lands under it; the keyboard shortcuts stay out from under the welcome
  offer and the cover as they do under the interests page (`ShellCommands.isCovered`).
- **A milestone counts games, not joins.** A game left and joined again counted twice, which let the card name a
  number the caller had not reached. The record keeps which games were counted (`countedGames`, up to the last
  milestone, a hundred ids at most) and `GameJoinNoting.noteJoinedGame(_:)` takes the event's id. A game joined
  from the inbox is still not counted: the card may come late, never early. `aGameLeftAndJoinedAgainCountsOnce`.
- **A member the backend knows is not offered, and stays not offered.** Once the shell has read the caller's
  state it tells the welcome offer (`WelcomeOffering.dropIfMember`, after `PremiumStore.settle()`): a member who
  did not subscribe on the page loses the offer that is up and the one kept for the next launch, so the page does
  not come back at every launch until the state is read. `aMemberFoundWhileTheOfferIsUpIsNotOfferedAgain`,
  `ShellSyncWelcomeTests`.
- **A milestone held back is said later.** The check runs at every join, counted or not, so the hundredth game's
  card, held back by a card that stood or by the fourteen days, comes at a later join
  (`aMilestoneHeldBackAtTheLastCountedGameIsSaidAtALaterJoin`).
- **The caller's own mark on the people route** is read from the store (`UserProfileView.isMember`), which a
  purchase turns at once; the mock users answer `premium` for other people only.
- Left: "Restore purchases" by a caller who closed the store's sign-in says "Nothing to restore" (the device's
  purchases were still read, and held none for them). `AppConfig.Premium.storyLength`, read by one test, is gone.

**The real store adapter is not proven from the command line.** `StoreKitPremiumPurchaserTests` (on request,
`TEST_RUNNER_STOREKIT_OUT=<dir>`) was run twice with a signed build in its own derived data, the second time after
uninstalling the app: the binary carries its entitlements (`__TEXT,__entitlements`), the signature is ad hoc, and
`storekitd` still answers "iris.lily is not installed for development" and offers no products. Xcode's local test
store serves an install Xcode itself made: the suite, and the purchase on a simulator, are to be run from Xcode
(the scheme's Run action names `lilyTests/Premium/Premium.storekit`, on each Mac by hand). Until then `StoreKitPremiumPurchaser`
is covered by reading and by the one test that needs no store.

**Checks on the tree as it stood that evening** (2026-12-19, iPhone 17 Pro simulator, iOS 26.5): `ci.sh
build-and-unit` (lint, the test build, 5,538 unit tests, no warning in `lily/`); UI `LilyPremiumTests` (six
walks), and `LilyProfileTests`, `LilyPeopleTests`, `LilySignInTests`, `LilySettingsTests` (43 tests) on the tree
before the evening's fixes, Profile and People again after them.

## 2026-12-20: the review before the commit

Three reviewers read the uncommitted change by slice (the store and its errors; the screens and the wiring;
Laurel), none finding a way to lose a paid purchase or to claim one for another account. What they did find, and
what changed:

- **A claim that lost a race on the backend is made once more** (`LostRace.attemptTwice` inside
  `PremiumStore.claim`): Laurel answers `409 TRY_AGAIN` when its certificate check got no answer or its write lost
  its races, and the buyer was told "Premium isn't active yet" for a hiccup. A restore's claim that fails for
  anything but a refusal for good now says the same as a purchase's (`claimAsked`): paid, not active yet.
- **A record that ran out is read again** (`PremiumStore.settle`, `hasRunOut`): the state was read once a session,
  so a trial that ended while the app stayed open kept the mark and never raised Home's card. A refund is still
  seen only at the next read (the adapter passes over revoked transactions): open.
- **A cancel the store throws** (the Apple ID sign-in closed before the payment sheet) is a closed sheet, not
  "Couldn't complete your purchase".
- **The record and the receipt are compared to the second** (`reflects`): Laurel keeps whole seconds, and a
  store's date with a fraction was claimed again at every run.
- **"Restore purchases" asks again about a purchase refused earlier in the launch**, and is told why, where it
  said "Nothing to restore".
- **The store's subscriptions page that cannot open is said** (`PremiumPurchasing.manage() throws`, reported by
  `AppDependencies.managePremium`), where the tap did nothing.
- **One way to raise the offer**: `AppNavigation.offerPremium(_:) async` lowers the profile sheet first and
  waits for it; `offerPremiumFromProfile` is gone, and with it the path that raised the cover in the turn that
  lowered a sheet. A place under the cover no longer "stands" (`ShellPlaceKeeper`), so an answer asked for on
  Home before the offer went up does not pull it down; the review prompt looks again when the cover goes.
- **Nothing is kept for the next launch once the caller is a member**, the buyer on the welcome offer included
  (their page stays for its welcome): a process that ended on "Welcome, founding member" no longer opens on the
  story.
- **The plans name what is sold**: "iskra Premium" over "Choose your plan" (guideline 3.1.2 asks for the
  subscription's name on the page; a Skip from the first story page had not shown it). A trial is spoken of only
  where the page can say its length (`buyTitle`, `billingNote`). Seen on the simulator
  (`/tmp/premium-shots-4`).
- The ring and the chip arrive without motion under Reduce Motion; the chip and the delete page's note are one
  accessibility element each; `PremiumFailure` is `CaseIterable` and its copy is an exhaustive switch.
- **Laurel**: signed data is verified without the revocation check first, so forged data on the anonymous route
  costs no request to Apple's responder; unverified Xcode data needs a DynamoDB endpoint override beside the
  local profile; "the App Store sends it again" is true in Production only.

**Owed before a submission, beside what the first section lists:** the terms and the privacy policy (app and
Laurel's pages) say nothing of a paid subscription, billing by Apple, renewal, cancellation or purchase data.
**Left:** a store with nothing to sell shows only Close (no Restore, no links, no retry; purchases the device
holds are still claimed at launch without a tap); "once" in two UI walks is proven by unit tests, not the walk.

**Checks on the committed tree** (2026-12-20, same simulator): `ci.sh build-and-unit` (5,549 unit tests, no
warning in `lily/`), `ci.sh lint`, UI `LilyPremiumTests` (six walks), `LilyProfileTests`, `LilyPeopleTests`.
Laurel: `./gradlew build` (3,504 tests).

