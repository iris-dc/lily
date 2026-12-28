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
picks the promotion ideas first (`~/.claude/projects/<project>/groups-plan/premium-paywall-ideas/`), and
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

A subagent judged thirteen screenshots of the offer on an iPhone 17 Pro (`/tmp/premium-shots-1`, emptied by the reboot of 2026-12-20 and not kept; the throwaway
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

The second set of screenshots (`/tmp/premium-shots-2`, lost the same way) was judged the same way: all six fixes held (the figure at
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
is covered by reading and by the one test that needs no store (which the gated suite held too, so it never ran
in a gate; since 2026-12-20 it is `StoreKitPremiumPurchaserOfflineTests`, ungated).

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
  (`/tmp/premium-shots-4`, lost with the reboot).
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

## 2026-12-20, later: one page to buy on, and no "Founding member"

**The owner, after the commit** (their words): "Let's standardize the screen of buying subscriptions, it should be
the same from everywhere and simple for users. If user pressed to subscribe themselves, then we don't need to
explain why subscription is needed, but instead let them pay right away easily. What we can do is to show in some
cases like after user registration or after some milestones advantages of subscriptions (right now there are none,
I'll add later) in a scrolling like way and offer to subscribe very easily. Also I don't quite like the idea of
'Founding member' what is it? I offer additional functionality behind the paywall, so maybe let's change the
naming."

**What changed.**

- **The plans are the one page a subscription is bought on**, wherever the offer was asked from
  (`PaywallPlansView`, unchanged). Someone who asked to subscribe gets it at once: Profile's card
  (`PremiumOffer.profile`) and "Come back" on Home's card after a subscription ran out (`.lapsed`).
- **The story is gone** (`PaywallStoryView`, three swiped pages with Continue and Skip). Where the app approaches
  the caller (`PremiumOffer.explainsPremium`: after a registration, Home's milestone card, another member's
  chip) one page stands before the plans: `PaywallAdvantagesView`, the mark and "iskra Premium" over what Premium
  adds, a card each (`StatementCard`, the coach flow's statement card made shared), scrolling once the list
  outgrows the page, and one button, "See plans".
- **The advantages are one list in one file**: `PremiumAdvantage.all` (a mark, a title, a line; copy in
  `AppBranding.Premium`). The owner said there are none yet and will add them: the list holds what is true today
  (the mark on the profile, new Premium features as they arrive, that Premium pays for the app), as a stand-in so
  the page can be seen and judged. With the list empty every offer opens on the plans
  (`withNothingToExplainEveryOfferOpensOnThePlans`).
- **Naming** (my choice, the owner asked only for a change): the product stays "iskra Premium" and a subscriber
  has "Premium"; "Founding member" is said nowhere. The chip reads "Premium" (the brand word, not translated), the
  welcome "Welcome to iskra Premium", Profile's card "See plans", the sheet behind another member's chip "Marta has
  iskra Premium" / "Premium is iskra's subscription.", Home's milestone card "Thank you for playing. See what
  Premium adds.", and the card after a subscription ran out "Subscribe again to get Premium back." (it said
  "Everything you use stays free", which stops being true the day something is locked). "You are member № 0042."
  stays on the welcome. Laurel's wire and notes are untouched: nothing there names it to a user.
- **Supersedes**, in the sections above: the story (B3) and its "Skip", the kicker's place, "Founding member"
  wherever it is quoted, and "Become a founding member".

**Checked when written:** `ci.sh lint` (SwiftLint strict, the l10n check at 1,369 keys, the shard check), and a
type check of the three modules without a simulator: the app's `swiftc` invocation from the last good build log
(`build/results/build.log`), run again with `-typecheck -whole-module-optimization` over the current file list,
then the app's module emitted to a scratch folder and `lilyTests` and `lilyUITests` type-checked against it
(`xcodebuild` itself cannot build with the service down: its asset catalog step asks for a simulator runtime, for
a device build too). No error, no warning in `lily/`. **Not run:** the unit tests, the UI tests and every screenshot: on
2026-12-20 the simulator runtime on this Mac was "unavailable, liblaunch_sim.dylib could not be opened"
(CoreSimulatorService; the fix is a reboot, never `launchctl`). Nothing of this section was committed unverified.

**After the owner's reboot, the same day.** `ci.sh build-and-unit` (5,551 unit tests, no warning in `lily/`); UI:
`LilyPremiumTests` (six walks, rewritten for the new flow), `LilyCoachesTests` (14), `LilyCoachSetupTests` (15),
`LilyProfileTests` (11), `LilyPeopleTests` (4), `LilyChatTests` (25), all passing; Premium and Coaches again on
the final tree. Fourteen captures (`~/.claude/projects/<project>/reviews/2026-12-20-premium-merge/shots/round2-1`, the three redrawn pages again in `round2-2`) were judged by a
subagent that measured them:

- The plans reached from Profile and through the advantages are one page, to the pixel. Nothing says "Founding
  member". The coach flow's first page is unchanged by the shared `StatementCard`, to the pixel.
- **What the captures changed on the advantages page:** a list of three left 142 to 172 pt of empty page over
  the button, which read as a hole on the offer without the greeting, so a list shorter than the page now stands
  in its middle (it scrolls from the top once it outgrows the page); the cards moved from the screen margin to
  the detail margin, the button's own edge and the plans'; the second and third marks are filled like the spark
  (`gift.fill`, `leaf.fill`; the outlines had half its ink).
- **Left for the owner:** three advantages do not scroll, so nothing shows that the page does until more are
  added; two-word last lines in two cards and on Home's milestone card.
- **Found beside the round, not touched:** the corner profile button draws the caller's initial in the accent on
  the maroon circle (about 2:1) and stands 10 pt right of the large title's edge once the name is known
  (`ProfileCornerButton`, `AvatarCircle`'s initials take the toolbar's tint); Profile's "Activity" line breaks
  early. Both predate Premium.

## 2026-12-20: the review before the merge into `main`

The owner asked for the round on `main` ("Let's commit it to main then"). Three reviewers read everything
`main..staging` and the working tree would bring (the store; the screens and the wiring; the coach card, the shared
components, Chats and the documentation), none finding a must-fix.

**The store** (`PremiumStore`):

- **A claim whose answer was lost is read back before anyone is told** (`claimAsked`): Laurel commits before it
  answers, so "Premium isn't active yet" could follow a claim that had landed, and the buyer stood on the plans
  as a member. The record is read once; when it runs as long as the purchase, the claim went through
  (`aClaimWhoseAnswerWasLostIsReadBackBeforeAnyoneIsTold`).
- **The offer ends on its welcome whenever the caller becomes a member under it** (`PaywallViewModel.memberArrived`,
  from `PaywallScreen`'s `onChange` of `isMember`): a claim that the shell's run lands later, or a purchase someone
  approved, no longer leaves a member on "Start free trial", where picking the other plan is a real plan switch.
- **No purchase is claimed twice by itself**: a claim that is out (`claiming`) is skipped by the shell's run and by
  the store's own word, and one the backend took in this session (`claimed`) is not handed over again, which a
  purchase the backend takes without adopting (an older one beside a running record) was at every run.
- **A renewal the device holds is claimed before a run-out record is re-read**, so the mark does not drop and
  Home does not say "Your Premium has ended" for the length of the claim.
- Tests that could not fail were repaired (the guest's join read a key nothing writes), and the session's end
  clearing what was refused is pinned.

**The rest**: three stray `*.swiftconstvalues` files of the manual type check were removed before they could be
committed; `README.md`, `AGENTS.md`, `localization.md` and `design-and-ui.md` name Premium, the rework and the
first centred card; the captures moved out of `/tmp`
(`~/.claude/projects/<project>/reviews/2026-12-20-premium-merge/shots`). The coach card was captured at
the largest type size and in French (`round2-3`): the question wraps beside its mark and the card grows with the
type; the French words fit on three lines with both buttons side by side. **Still without a capture:** Chats with
no rooms (the mock caller always has rooms).

**The screens and the wiring** (third reviewer, same round):

- **Nobody is drawn as "no member" before the backend has answered** (`PremiumStore.isKnown`): the state is read
  at the end of the shell's run and nothing keeps it between launches, so a subscriber who opened Profile first saw
  "See plans", and a tap sold them what they have. Profile's card is drawn once the state is known, and another
  subscriber's chip is a way to the offer only then (`MemberMarkDoor`, the rule out of the view, with its cases).
- **A member the backend already knew is not welcomed for a purchase they never made**: `memberArrived()` ends
  the offer on its welcome only for the caller's own purchase (`boughtHere`, now set for a purchase left waiting
  for approval too); for anyone else the offer closes.
- **The buy page and the welcome scroll where they do not fit** (`ViewThatFits(in: .vertical)`): at the largest
  type sizes the plain stack squeezed the billing line and pushed the links off the page. The three links stand
  under each other where a row would break them inside their words: at the largest type size, and in Russian at
  the default one. Captures: `~/.claude/projects/<project>/reviews/2026-12-20-premium-merge/shots/round2-5` (default, AccessibilityXXXL top and end, Russian); the default pages
  are unchanged to the pixel.
- **"Come back"** on the ended-subscription card read as the navigation's "Back" in five languages and is now
  "See plans", which is what it opens.
- `lowerShellSheets()` clearing "See my profile" is pinned (`aPageShownWhileTheCoverGoesTakesTheProfilesPlace`).

**Left for the owner:** the direct routes to the plans (Profile's card, an ended subscription) say what is sold
and for how much, not what Premium includes; guideline 3.1.2 wants a description on the route a reviewer takes,
and the owner asked for no explanation there ("let them pay right away"). One quiet line or a "What Premium adds"
link on the plans would settle it once there are real advantages to name.

**The gate before the merge** (2026-12-20, 17:58 to 19:04, on the tree that was committed: the code's fingerprint
is the same in its first and last line and after the commit): lint; the test build with no warning in `lily/`;
5,563 unit tests; the Release build; the nine UI shards on three phone simulators (241 tests) and the iPad class
(15), none failing. `~/.claude/projects/<project>/reviews/2026-12-20-premium-merge/gate/summary.txt`.
A first run was stopped eight minutes in, for one more fix the contracts' check turned up (a purchase confirmed
by the read-back was not finished with the store), so the gate ran on the final code.


## 2026-12-25: the delete page warns before Premium was read, and a purchase made under no account (review findings LF-03, LF-04)

- **Unread is not "no member" on the delete page (LF-03).** The note "Apple bills the subscription, deleting
  does not cancel it" was drawn for `store.isPremium`, which is false until the state is read: the shell's last
  step, after the push offer and the device token, never kept between launches, unread after a failed read. The
  page now reads for itself (`PremiumStore.readBilling()`, from `DeleteAccountViewModel.prepare()`, beside the
  preview): first what the store account on this device holds for the caller (local, so it answers offline and
  for a purchase whose claim never landed), then the state where nobody read it. `PremiumStore.billing` is
  `.subscribed` for a member or a purchase held here, `.none` for a caller the backend says is no member, and
  `.unknown` otherwise; the note is withheld for `.none` alone. For `.unknown` it says what holds if there is a
  subscription ("If you have a Premium subscription, Apple bills it. ..."), since the outright sentence would be
  untrue for most. A caller whose state is known at once, which is every launch that went well, sees what they
  saw before. `AppDependencies.premiumDeletionNote` is gone: the view model holds the store behind
  `SubscriptionBillingReading`.
- **A purchase that carries no account (LF-04): the app's half, with the verdict left to Laurel.** What the code
  proves: the app claimed only a receipt whose `appAccountToken` is the caller's, on "Restore purchases" too, so
  a subscription the App Store made without the app's purchase call could reach no account, and Restore said
  "Nothing to restore". Such transactions exist whatever the open question's answer (an offer code redeemed in
  the App Store has no purchase call behind it). `restore()` now hands a receipt with no token to the backend
  after the caller's own (`offerUnaccountedPurchases`): taken, the caller is a member; refused or unanswered, it
  is one info line and the restore goes on, so today, with a Laurel that refuses every such claim
  (`PURCHASE_NOT_YOURS`), the person reads "Nothing to restore" as before. Only the caller's tap hands one
  over: `settle()`, the store's updates and a purchase never do, so nothing is asked at every launch.
  **Left:** the sandbox run (subscribe in the app, change the plan and resubscribe on the store's
  subscriptions page, redeem an offer code in the App Store; read `appAccountToken` of each transaction), and
  Laurel's half (adopt a tokenless transaction whose `originalTransactionId` is the one on the caller's own
  record, in the claim and in the notification handler).
- **Tests.** `PremiumStoreBillingTests` (new, 11), `DeleteAccountSubscriptionTests` (new, 6),
  `AppDependenciesPremiumTests.aMemberIsLedToTheStoresPageAndAnyoneElseToTheOffer`.
- **Every subscription the store account holds is handed over, and the backend says whose it is (2026-12-26, step Y7;
  Laurel's part 4).** Before, `PremiumStore` handed over only what carried the caller's `AccountToken`, so a
  renewal made on the store's own pages (no token) and a subscription bought under an account since deleted
  never reached Laurel, and Restore said "Nothing to restore". Now `settle()` (launch, sign-in), `take(_:)`
  (the store's updates) and `restore()` hand over every receipt not refused in this launch, the caller's own
  first. `200` is Premium; `409 PURCHASE_NOT_YOURS` and an unverifiable purchase are verdicts: quiet at launch
  (the receipt is asked no more in this launch and the next one is still handed over), and told on Restore
  only when the caller is no member at the end. A record that ran out is read again after the claims.
  `offerUnaccountedPurchases` is gone (its case is the general one now). **The mock store and backend mirror
  Laurel:** a receipt carries its account token or none and its subscription's id; a tokenless transaction of
  the recorded subscription is accepted, one of a subscription nobody holds refused; a deleted account's
  purchase goes once to whoever presents it first; a refunded transaction posted again answers the record as
  it stands (`MockPremiumRepository.holders`, `noteDeleted(userID:)`, `takeBack(transactionID:)`;
  `MockPremiumPurchaser.renew(_:until:keepingToken:)`, `refund(_:)`). Tests: `PremiumStoreBillingTests` (5 new
  or rewritten), `PremiumStoreSettleTests` (4), `MockPremiumHoldersTests` (new, 8). The real StoreKit path
  still needs a run from Xcode.

- **Two reads of the state (2026-12-26, the review's low bucket: LF-10, LF-11, LF-18).**
  - A backend that does not serve `GET /api/me/premium` answered "no member", which is a known state: the offer
    was drawn and the same backend could not take the claim. `RemotePremiumRepository.state()` now throws
    `.premium(.unavailable)` for a missing route, so the state stays unknown, nothing is offered, and each run
    asks again (one GET; a roll-out's window only).
  - "No member" was read once a session. `PremiumStore.settle()` reads it again once the answer is
    `AppConfig.Premium.nonMemberReadInterval` (one hour) old: what another store account bought for the caller,
    or a billing retry that recovered, is known to the backend alone. A member's record is read again only when
    it has run out, as before. Still open: the state is not kept between launches, and the paywall does not read
    it when it opens.
  - `PremiumWelcome` and `InterestsPrompt` wrote "registered on this device, not shown yet" twice: one
    `PendingEntryFlag` (`Core/Changes`) now.
  - Tests (written, not run): `PremiumStoreReadTests` (2), `RemotePremiumRepositoryTests` (one rewritten).

- **`PremiumStoreBillingTests` runs on the samples' clock (2026-12-27, the final review's Y-UI-03).** The suite
  built its store on the wall clock while its claims answer `PremiumSamples.later` (2027-02-14): from that day
  `settle()` would have found the record run out, read the state again and failed
  `aPurchaseMadeUnderNoAccountIsHandedOverAtLaunchToo` with no code change. The store is built with
  `now: { PremiumSamples.now }`, as `PremiumStoreSettleTests` builds its own. No other Premium suite calls
  `settle()` over a member's record on the wall clock.
- **A refunded copy is refused, and the app reads the record again (2026-12-27, after Laurel's change of the same
  day).** Laurel answers `400 PURCHASE_INVALID` to the buyer or holder who posts a transaction the subscription
  remembers as refunded (it answered `200` with the record as it stood until then; another account still reads
  `409 PURCHASE_NOT_YOURS`, which says nothing of a refund). Only a device that holds a copy signed before the
  refund meets it: `StoreKitPremiumPurchaser.receipt(from:)` passes a transaction over once the device knows it
  revoked. **The mock** follows: `MockPremiumRepository.claim` asks whose the purchase is first, then refuses one
  the store took back as `.premium(.notVerified)` and makes nobody its subscription's holder
  (`MockPremiumHoldersTests.aRefundedPurchasePostedAgainIsRefusedForItsBuyerToo`,
  `aRefundedPurchaseStaysAnotherAccountsToAStranger`, `aRefundedPurchaseOfADeletedAccountIsTakenByNobody`).
  **The store**, path by path. `PURCHASE_INVALID` was a verdict already (`isVerdict`): the purchase is finished
  with the store and asked about no more in the launch, and neither `listen()`'s `take` nor `settle()` can raise
  a popup, since neither throws. What did not hold: the old `200` carried the record, and applying it was what
  turned a member read before the refund into a non-member; the `400` carries none, so after "Restore purchases"
  (which posts the caller's own purchase whatever the record says) the caller stayed a member on the old answer,
  and `restore()`, seeing a member, threw nothing. `PremiumStore.claim` now reads the record again after a
  `.notVerified` refusal while the caller is a member on record (`confirmMembership(of:)`, one `GET`); a read
  that fails leaves the state unread, so nobody is called a member on it, and the next `settle()` reads it.
  `.notYours` reads nothing again. Tests, one per path, in `PremiumStoreRefundedCopyTests`:
  `aCopyTheStoreSendsAtALaunchIsDoneWithQuietly`, `aCopyHeldAtALaunchIsRefusedQuietlyAndTheMemberOnRecordIsReadAgain`,
  `aRestoredCopyEndsAStaleMembershipAndIsToldToTheCallerWhoAsked` (the one that fails without the change),
  `aClaimKeptAcrossAFailedPostIsDroppedOnceItIsRefused`, `aMemberWhoseRecordCannotBeReadAgainIsNotCalledOne`,
  `aPurchaseRefusedAsAnotherAccountsReadsNothingAgain`. `restore()` moved to `PremiumStore+Restore.swift` for the
  type's length, unchanged. **Left as it is, on purpose:** what was refused is remembered for the launch, not on
  disk, so an entitlement the store account still lists is posted once more at the next launch (as one the
  backend took without adopting is) until StoreKit hears of the refund and drops it; a list of refused
  transactions kept across launches would also keep a purchase from ever being posted again after a refusal
  that was the backend's mistake. And a member whose purchase is refunded while the app runs stays a member on
  screen until the next launch or the record's own end: the store passes the revoked transaction over and
  nothing reads the record again; not new, not changed here.
