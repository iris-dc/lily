# Premium Models

Source: `lily/Features/Premium/Models/`

## Overview

The value types of Premium, all `nonisolated` and `Sendable`: what the backend answers, what the store sells, a
purchase as the store holds it, the token that ties a purchase to an account, where an offer was asked from, what
Home's card says and remembers, and the words a plan is given on the offer (`PaywallCopy.swift`), each read off the
plan the store gave.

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
  same file: `PaywallStoryPage` (`PaywallCopy.swift:PaywallStoryPage`; `Equatable`; `title`, `body`; `static var
  all: [PaywallStoryPage]`) and `PremiumState.memberNumberText: String?`.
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
  Hashable`; `.welcome`, `.profile`, `.milestone`, `.memberMark`, `.lapsed`; `id` is the raw value.
- `PremiumHomeCard` (`PremiumOffer.swift:PremiumHomeCard`): `Hashable`; `.lapsed(trial: Bool)`, `.milestone(games:
  Int)`.
- `PremiumMomentsRecord` (`PremiumOffer.swift:PremiumMomentsRecord`): `Equatable, Codable`; `joinedGames = 0`,
  `countedGames: Set<String> = []`, `standingMilestone: Int?`, `shownMilestones: [Int] = []`, `lastShown: Date?`,
  `closedLapse: Date?`.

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
- `PaywallStoryPage.all` is read when asked, so it follows the language; it has three pages
  (`PaywallViewModelTests.theStoryStepsThroughItsPagesAndEndsOnThePlans`).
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
`PaywallCopy.swift` are catalog lookups at access (`AppBranding.Premium`) and read `AppConfig.Premium`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Premium/AccountTokenTests.swift`, `PremiumPlanTests.swift`,
  `RemotePremiumRepositoryTests.swift:PremiumWireTests`, `PaywallViewModelTests.swift:PaywallCopyTests`;
  `PremiumMomentsTests.swift` reads and writes `PremiumMomentsRecord` through a snapshot store).
