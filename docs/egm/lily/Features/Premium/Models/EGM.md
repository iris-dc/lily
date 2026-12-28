# Premium Models

Source: `lily/Features/Premium/Models/`

## Overview

The value types of Premium, all `nonisolated` and `Sendable`: what the backend answers, what the store sells, a
purchase as the store holds it, the token that ties a purchase to an account, where an offer was asked from, what
Home's card says and remembers, the words a plan is given on the offer (`PaywallCopy.swift`), each read off the
plan the store gave, and, since 2026-12-20, the list of what Premium adds (`PremiumAdvantage`), which replaced
the offer's story of three pages.

## Interface

- `PremiumState` (`lily/Features/Premium/Models/PremiumState.swift:PremiumState`): `Hashable, Codable`; `premium:
  Bool`, `memberNumber: Int?`, `subscription: Subscription?` (`source: PremiumSource`, `productId: String`,
  `expiresAt: Date`, `trial: Bool?`); `init(premium:memberNumber: = nil, subscription:)`,
  `Subscription.init(source:productId:expiresAt:trial: = nil)`; `static let none`; `var lapsed: Subscription?`.
- `PremiumSource` (`PremiumState.swift:PremiumSource`): `WireNamedKind`; `.apple` (`"apple"`), `.unknown(String)`.
- `PremiumClaim` (`PremiumState.swift:PremiumClaim`): `Equatable, Codable`; `signedTransaction: String`.
- `PremiumPlan` (`lily/Features/Premium/Models/PremiumPlan.swift:PremiumPlan`): `Equatable, Identifiable`; `id`
  (the product id), `price: Decimal`, `displayPrice: String`, `monthlyDisplayPrice: String?`, `period: Period`,
  `trial: Period?`; `Period` has `unit` (`.day`, `.week`, `.month`, `.year`), `count`, `days: Int?` and `months:
  Int?`; `monthlyPrice: Decimal?`; `saving(against:) -> Int?`.
- The plan's words (`lily/Features/Premium/Models/PaywallCopy.swift`, a `nonisolated extension PremiumPlan`):
  `name`, `periodNote: String?`, `breakdown: String?`, `trialLine: String?`, `buyTitle`, `billingNote: String?`. The
  same file: `PremiumState.memberNumberText: String?`. `PaywallStoryPage`, one page of the offer's story, stood
  in this file until 2026-12-20 (removed with the story).
- `PremiumAdvantage` (`lily/Features/Premium/Models/PremiumAdvantage.swift:PremiumAdvantage`, 2026-12-20):
  `Equatable, Identifiable`; `symbol`, `title`, `body`, each a `String`; `id` is the title; `static var all:
  [PremiumAdvantage]`.
- `PremiumReceipt` (`lily/Features/Premium/Models/PremiumReceipt.swift:PremiumReceipt`): `id: UInt64`, `productID`,
  `signedTransaction`, `expires: Date?`, `accountToken: UUID?`.
- `PremiumPurchaseOutcome` (`PremiumReceipt.swift:PremiumPurchaseOutcome`): `.bought(PremiumReceipt)`, `.pending`,
  `.cancelled`.
- `AccountToken` (`lily/Features/Premium/Models/AccountToken.swift:AccountToken`): `static func token(for userID:
  String) -> UUID`.
- `MockPremiumTransaction` (`lily/Features/Premium/Models/MockPremiumTransaction.swift:MockPremiumTransaction`):
  `Equatable, Codable`; `productID`, `accountToken`, `expires`, `isTrial`; `init(productID:accountToken:expires:
  isTrial: = false)`; `signed: String`; `init?(signed:)`.
- `PremiumOffer` (`lily/Features/Premium/Models/PremiumOffer.swift:PremiumOffer`): `enum: String, Identifiable,
  Hashable`; `.welcome`, `.profile`, `.milestone`, `.memberMark`, `.lapsed`; `id` is the raw value; since
  2026-12-20 `var explainsPremium: Bool`.
- `MemberMarkDoor` (`lily/Features/Premium/Models/MemberMarkDoor.swift:MemberMarkDoor`, 2026-12-20, the merge
  review): a caseless `enum`; `static func isOpen(isSelf: Bool, isSignedIn: Bool, viewer: PremiumState?) -> Bool`.
- `PremiumHomeCard` (`PremiumOffer.swift:PremiumHomeCard`): `Hashable`; `.lapsed(trial: Bool)`, `.milestone(games:
  Int)`.
- `PremiumMomentsRecord` (`PremiumOffer.swift:PremiumMomentsRecord`): `Equatable, Codable`; `joinedGames = 0`,
  `countedGames: Set<String> = []`, `standingMilestone: Int?`, `shownMilestones: [Int] = []`, `lastShown: Date?`,
  `closedLapse: Date?`.

- **2026-12-25** (LF-03). `SubscriptionBilling` (`nonisolated enum: Equatable, Sendable`, cases `none`, `subscribed`,
  `unknown`; `lily/Features/Premium/Models/SubscriptionBilling.swift:SubscriptionBilling`).

- **2026-12-26.** `MockPremiumTransaction` carries `accountToken: UUID?` (none for a renewal made on the store's own
  pages), `id: UInt64` and `subscriptionID: String` [`lily/Features/Premium/Models/MockPremiumTransaction.swift:MockPremiumTransaction`].

## Invariants

- `PremiumState` keeps Laurel's key names, omits optionals, reads ISO-8601 instants through the client's decoder,
  and keeps a `source` this build does not know by name. `memberNumber`, `subscription` and `trial` are optional on
  the wire: a backend that does not send them decodes (`PremiumWireTests`).
- `PremiumState.lapsed` is the subscription on record of an account that is not Premium now; `nil` for a member and
  for an account without a record, a member number alone being no record
  (`PremiumWireTests.aTrialAndAMemberNumberDecodeWhereTheBackendSendsThem`).
- `AccountToken.token(for:)` is the user id itself when it parses as a UUID (any case), otherwise the version-3
  name-based UUID of its UTF-8 bytes with no namespace, byte for byte what Java's `UUID.nameUUIDFromBytes` gives.
  Laurel derives the same before it grants a purchase; the vectors `apple-tester` →
  `d9015b80-d9ca-3b8b-8cb5-61350949f7be` and `local-dev` → `29ad1dc8-6853-37ac-9e7e-9e1b0d1f661c` are pinned on both
  sides (`AccountTokenTests`). Changing the rule strands every purchase made under the old one.
- `Period.months` is `count` for months and `count * AppConfig.Premium.monthsPerYear` for years, `nil` for days and
  weeks; `Period.days` is `count` for days and `count * AppConfig.Premium.daysPerWeek` for weeks, `nil` for months
  and years, whose days vary. `monthlyPrice` is `nil` without whole months.
- `saving(against:)` is the whole percent a month of the plan costs less than a month of the other, rounded down;
  `nil` when it saves nothing, saves under one percent, or either plan has no monthly price (`PremiumPlanTests`).
- No type here formats money. `displayPrice` and `monthlyDisplayPrice` are the store's own strings (the purchaser
  fills them); the offer's large figure is `displayPrice`, the amount that is billed, and every other amount in
  the plan's words is one of the two, so the offer names no amount the store did not.
- The plan's words (`PaywallCopyTests`): `name` is "Monthly" for one month and "Yearly" for one year, and the
  plan's `displayPrice` for any other period; `periodNote`, what the billed price is for, is "a month" or "a
  year", `nil` for another period; `breakdown` is "<monthlyDisplayPrice> a month" only for a plan billed for
  longer than a month that has such a price, `nil` for a monthly plan (a month of it is its price) and for a
  period no month divides; `trialLine` is "<n> days free" only for a trial counted in days or weeks
  (`trial?.days`), so a trial counted in months names no days. A trial is spoken of only where the page can say
  how long it is: `buyTitle` is "Start free trial" where `trialLine` exists and "Subscribe" otherwise, and
  `billingNote` is one of four sentences (a year or a month; "Then ..." where `trialLine` exists, the plain
  charge otherwise) with the plan's `displayPrice`, `nil` for another period. So a plan whose trial is counted
  in months reads as a plan without one.
- `PremiumAdvantage.all` (2026-12-20) is the one place the advantages are named, read when asked, so it follows
  the language: three, each a mark of its own (`DesignTokens.Symbols.premium`, `premiumNew`, `premiumSupport`)
  with a title and a line from `AppBranding.Premium` (the mark on the profile, new Premium features first,
  keeping iskra growing). The titles differ, since the title is the `id`
  (`PaywallViewModelTests.everyAdvantageHasAMarkATitleAndALineOfItsOwn`). An empty list means there is nothing
  to explain, and the offer then opens on the plans ([ViewModels](../ViewModels/EGM.md)). Until 2026-12-20 the
  same three statements were `PaywallStoryPage.all`, a page each.
- `PremiumOffer.explainsPremium` (2026-12-20) says whether the offer first says what Premium adds: true where
  the app approached the caller or they asked what the mark is (`.welcome`, `.milestone`, `.memberMark`), false
  for someone who asked to subscribe or to come back (`.profile`, `.lapsed`), who gets the plans at once
  (`PaywallViewModelTests.anAskToSubscribeOpensOnThePlans(offer:)`,
  `anOfferTheCallerDidNotAskForSaysFirstWhatPremiumAdds(offer:)`).
- `MemberMarkDoor.isOpen(isSelf:isSignedIn:viewer:)` (2026-12-20) says whether a subscriber's chip on a profile
  is a way to the offer for whoever looks at it: only on someone else's profile, for a signed-in caller whose
  own state the backend has answered and says no member (never a member, an ended subscription too). Before
  that answer (`viewer` is `nil`) the chip is only a mark, so nobody is offered what they may already have; a
  guest has no account to subscribe; a member and the caller's own profile need no door
  (`MemberMarkDoorTests`, three tests). One reader, `UserProfileView.memberChip`
  ([People Views](../../People/Views/EGM.md)).
- `memberNumberText` pads the number with zeros to `AppConfig.Premium.memberNumberDigits` (4: "0042"), leaves a
  longer one as it is, and is `nil` without a number.
- `PremiumOffer`'s raw value is the word the log names an offer by. `PremiumMomentsRecord` is a hint kept with the
  session's snapshots, per user: lost with a sign-out, after which the count starts again. `countedGames` holds
  the ids of the games counted, so one left and joined again is one; it is kept up to the last milestone, and
  `joinedGames` may be more than its size (a mock walk's seed starts the count with no game named).
- `PremiumReceipt.signedTransaction` is the backend's to verify and is never logged.
- `MockPremiumTransaction.signed` is JSON; `init?(signed:)` is `nil` for any other text; `isTrial` says that the
  period bought is the plan's free trial.

## Side Effects

None: pure values. `AccountToken` hashes with CryptoKit's `Insecure.MD5`, as a name, not as a secret. The words in
`PaywallCopy.swift` and in `PremiumAdvantage.all` are catalog lookups at access (`AppBranding.Premium`); the
first also read `AppConfig.Premium`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/AccountTokenTests.swift`, `PremiumPlanTests.swift`,
  `RemotePremiumRepositoryTests.swift:PremiumWireTests`, `PaywallViewModelTests.swift:PaywallCopyTests`;
  `PremiumMomentsTests.swift` reads and writes `PremiumMomentsRecord` through a snapshot store). Since 2026-12-20
  `PremiumAdvantage.all` and `PremiumOffer.explainsPremium` are pinned in `PaywallViewModelTests` (the four tests
  named above, with `withNothingToExplainEveryOfferOpensOnThePlans`); those were read in the sources, not run
  for this entry. `MemberMarkDoor` is pinned by `lilyTests/Premium/MemberMarkDoorTests.swift`
  (`aSignedInCallerWhoIsNoMemberIsLedToTheOffer`, `aMemberTheirOwnProfileAndAGuestSeeOnlyAMark`,
  `aCallerTheBackendHasNotAnsweredForSeesOnlyAMark`), read the same way.

- **2026-12-26**: `lilyTests/Premium/MockPremiumWorldTests.swift` (`MockPremiumHoldersTests`).

- **2026-12-26, the low bucket (T3).** `MockPremiumTransaction` is built into debug builds alone (`#if DEBUG`).
