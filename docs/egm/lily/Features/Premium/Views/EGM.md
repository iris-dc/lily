# Premium Views

Source: `lily/Features/Premium/Views/`

## Overview

Ten files. Four make the offer: `PaywallScreen`, full screen with a stack of its own, and its three pages,
`PaywallStoryView`, `PaywallPlansView` and `PaywallWelcomeView`, driven by `PaywallViewModel`
([ViewModels](../ViewModels/EGM.md)). The others are what the rest of the app draws of Premium: `PremiumProfileCard`
(Profile, under the name), `PremiumHomeCardView` (Home, above the lists), `PremiumMark`, `PremiumChip` and
`premiumRing(_:)` (the founding member's mark, in one file), `MemberMarkSheet` with the environment value
`\.memberMarkOpensOffer` (behind another member's chip), and `DeletionPremiumNote` (the delete-account page). None of
them decides who is a member or when a card is due: each is told. Who mounts what is in the feature's blueprint
([../EGM.md](../EGM.md)).

## Interface

- `PaywallScreen` (`lily/Features/Premium/Views/PaywallScreen.swift:PaywallScreen`): `init(viewModel:
  PaywallViewModel, language: AppLanguage, onClose: @escaping () -> Void, onSeeProfile: @escaping () -> Void)`;
  keeps the view model in `@State`; `@State legal: LegalDocument?`; reads `\.motion`. Identifiers: `premium-offer`
  (the root container, `.contain` first) and `premium-close`.
- `PaywallStoryView` (`lily/Features/Premium/Views/PaywallStoryView.swift:PaywallStoryView`): `@Bindable var
  viewModel: PaywallViewModel`; reads `\.motion`. Identifiers: `premium-continue`, `premium-skip`.
- `PaywallPlansView` (`lily/Features/Premium/Views/PaywallPlansView.swift:PaywallPlansView`): `@Bindable var
  viewModel: PaywallViewModel`, `let onClose: () -> Void` (the way out of a page that has nothing to sell), `let
  onLegal: (LegalDocument) -> Void`. Identifiers: `premium-plan-picker`, `premium-price`, `premium-buy`,
  `premium-restore`, `premium-terms`, `premium-privacy`.
- `PaywallWelcomeView` (`lily/Features/Premium/Views/PaywallWelcomeView.swift:PaywallWelcomeView`): `let
  memberNumber: String?`, `let onSeeProfile: () -> Void`, `let onDone: () -> Void`. Identifiers: `premium-welcome`
  (the title and the number as one element), `premium-see-profile`, `premium-done`.
- `PremiumProfileCard` (`lily/Features/Premium/Views/PremiumProfileCard.swift:PremiumProfileCard`): `let isMember:
  Bool`, `let action: () -> Void`. Identifier: `profile-premium`.
- `PremiumHomeCardView` (`lily/Features/Premium/Views/PremiumHomeCardView.swift:PremiumHomeCardView`): `let card:
  PremiumHomeCard`, `let onOpen: () -> Void`, `let onClose: () -> Void`. Identifiers: `home-premium-card` (the
  container, `.contain` first), `home-premium-open`, `home-premium-close`.
- `PremiumMark` (`lily/Features/Premium/Views/PremiumMark.swift:PremiumMark`): `var size: CGFloat =
  DesignTokens.Layout.premiumCardMark`. `PremiumChip` (`PremiumMark.swift:PremiumChip`): no inputs; identifier
  `premium-member-chip`. `View.premiumRing(_ isMember: Bool)` (`PremiumMark.swift:premiumRing`).
- `MemberMarkSheet` (`lily/Features/Premium/Views/MemberMarkSheet.swift:MemberMarkSheet`): `let name: String`, `let
  onOpen: () -> Void`; `@State height`, the content's measured height. Identifiers: `member-mark-sheet` (the
  container, `.contain` first), `member-mark-open`.
- `EnvironmentValues.memberMarkOpensOffer: Bool` (`lily/Features/Premium/Views/MemberMarkEnvironment.swift`):
  `@Entry`, `false` by default.
- `DeletionPremiumNote` (`lily/Features/Premium/Views/DeletionPremiumNote.swift:DeletionPremiumNote`): `let
  onManage: () async -> Void`. Identifiers: `deletion-premium-note`, `deletion-premium-manage`.
- Copy is `AppBranding.Premium` (`lily/Config/AppBranding+Premium.swift`), tokens `lily/Config/DesignTokens+Premium.swift`,
  identifiers `lily/Config/AccessibilityIdentifiers+Premium.swift`.

## Invariants

- `PaywallScreen.body` is a `NavigationStack` around a `ContentScreen` whose page follows `viewModel.page`: the
  story, the plans or the welcome, each in a `readableColumn()` with an opacity transition, animated only while
  `motion.allowsMovement`. The bar carries no title and one item, Close (`onClose`), on every page but the welcome,
  whose two buttons are the ways on; on the plans it is the one way out. The terms and the privacy policy are
  pages pushed on this stack (`navigationDestination(item: $legal)` to `LegalDocumentScreen`): the offer presents
  no sheet.
- `PaywallScreen` mounts no popup: whoever mounts it does, above it (the root's for the welcome offer, the cover's
  own in `MainTabView`).
- The story (`PaywallStoryView`) is a paging `TabView` bound to `viewModel.storyIndex`, one statement a page. The
  mark, at `DesignTokens.Layout.premiumHeroMark`, stands on the page's middle line and the words hang under it,
  two halves of equal height, so the mark keeps its place whatever a page or a language has to say. The line
  "Welcome to iskra" stands above the mark on the first page alone, and only when `viewModel.offer == .welcome`.
  Under the pager: the dots (hidden from accessibility; each page is one element that says itself), Continue
  (`viewModel.proceed()`, in an animation only while the motion preference allows) and Skip (`viewModel.skip`). A
  swipe moves within the story; only Continue and Skip reach the plans. On the last page Skip is not drawn, since
  Continue does the same there: it keeps its room, at no opacity, disabled and hidden from accessibility, so
  Continue does not move.
- The plans (`PaywallPlansView`) follow `viewModel.plansPhase` under `arrivalFade(on:)`: `.waiting` is a
  `LoadingSpace`, `.failed` (and `.gone`) an `EmptyStateView` that says Premium is not available and offers Close
  (`onClose`), `.arrived` the page. Nothing spins.
- On the page: "iskra Premium" (`AppBranding.Premium.name`, the subscription's name on the page that sells it,
  which the store asks for) small over the title "Choose your plan", the two one accessibility element, and a
  segmented picker over `viewModel.pickerPlans` by each plan's `name`. Then, for the
  selected plan, the amount it is billed (`displayPrice`) as the page's one large figure, the most prominent
  price as the App Store asks, with `periodNote` under it in ink (it belongs to the figure), then `breakdown` (a
  month of it) in the secondary colour and the saving as a chip. The last two keep their room on a plan that has
  neither (drawn at no opacity and hidden from accessibility), so the figure stands still when the picker moves.
  At the foot: the trial line as plain text
  when the plan has one, the buy button titled `buyTitle` (`AsyncButton` → `viewModel.buy()`), under it
  `billingNote`, or the pending line while `viewModel.isPending`, and the row Restore purchases (`AsyncButton` →
  `viewModel.restore()`), Terms of use and Privacy policy (`onLegal`). Every amount on the page is a string of
  the plan (`PaywallCopy.swift`).
- The welcome (`PaywallWelcomeView`) shows the mark, "Welcome, founding member" and, only when it is given a
  number, the member number line; See my profile calls `onSeeProfile`, Done `onDone`.
- `PremiumProfileCard` is one button, laid out as a `Label` like the glass rows under it so their words share an
  edge: the spark, "iskra Premium" (`AppBranding.Premium.name`) over one line, and a chevron. For a member the
  line is "Manage subscription", the spark is in the accent and the card is glass like its neighbours; for anyone
  else it is "Become a founding member", white on the mark's fill (`sportFill(in:)`), the one coloured card of
  the sheet. What the tap does is the caller's.
- `PremiumHomeCardView` is a glass card with the mark, two lines and two card buttons. A milestone reads "<n> games
  with iskra" and opens with See Premium; an ended subscription reads "Your trial has ended" when the card says
  trial, "Your Premium has ended" otherwise, and opens with Come back. Either closes with Not now. It draws at the
  screen margin in a `readableColumn()`.
- `PremiumMark` is the spark (`DesignTokens.Symbols.premium`, `sparkle`) in white on the sport fill, a circle of
  `size`, hidden from accessibility. `PremiumChip` is "Founding member" in ink beside the spark in the accent: the
  accent is on the mark, never on the words. The chip is one accessibility element (`.accessibilityElement(children:
  .combine)` ahead of the identifier, which on a bare label would be stamped on the glyph and the word alike).
  `premiumRing(true)` pads the view by the ring's gap and width and overlays an accent circle;
  `premiumRing(false)` is the view itself, so nobody else's avatar changes size.
- `MemberMarkSheet` is content for a sheet as tall as what it says: the mark, "<name> is a founding member", one
  line of why and one button, "See Premium" (`AppBranding.Premium.seePremium`, the words of Home's milestone
  card), which calls `onOpen`. Its one detent is the content's own height, measured with
  `onGeometryChange`; `DesignTokens.Layout.memberMarkSheetHeight` only holds the first frame. It shows the grabber,
  sets no popup and cannot fail.
- `\.memberMarkOpensOffer` is true where the page that draws a member's chip already stands in a sheet
  (`ProfileView` sets it on its `NavigationStack`, whose pushed pages read it); the chip's owner then skips
  `MemberMarkSheet` and asks for the offer at the tap, which the navigation raises once the profile sheet has
  gone (`lily/Features/People/Views/UserProfileView.swift:UserProfileView.openMemberMark`,
  `lily/Core/Navigation/AppNavigation+Premium.swift:AppNavigation.offerPremium(_:)`).
- `DeletionPremiumNote` is a glass card: the warning that Apple bills the subscription and a deleted account does
  not end it, and Manage subscription (`AsyncButton` → `onManage`). The warning's label is one accessibility
  element and carries `deletion-premium-note` (combined ahead of the identifier, as on the chip); the button
  keeps `deletion-premium-manage`.
- Buttons go through the shared styles (`lilyProminentButton()`, `lilyTextButton(...)`, `lilyCardButton(_:)`,
  `lilyChip()`); no view here puts a frame on a capsule label, and none reads `LayoutMode` or the device.

## Side Effects

- `PaywallScreen`: `.task { await viewModel.load() }` (the store's products) and `.onDisappear {
  viewModel.noteClosed() }` (one log line); the buy and restore buttons spawn the view model's work through
  `AsyncButton`, which may raise the store's purchase sheet or its sign-in.
- `DeletionPremiumNote`'s button awaits `onManage`, in the app the store's subscriptions page.
- `MemberMarkSheet` writes its own `height` as the layout reports it, and nothing else.
- Every other view only calls the closure it was given. No view here logs, reads a store or touches the network
  or the disk itself, and the only navigation is `PaywallScreen`'s push of a legal page on its own stack; the
  `#Preview` blocks use `AppDependencies.makeMock()` or plain values.

## Verification

- Run: `./scripts/ci.sh ui` (`lilyUITests/LilyPremiumTests.swift`, in the shard of `LilyCoachSetupTests`), over
  the mock store and backend: `testProfilesCardLeadsThroughTheOfferToAPurchaseAndTheMark` (the card, the three
  story pages by Continue, the plans with what is billed a year and what it saves, the picker changing the plan
  in view, the purchase, the welcome with "0001", See my profile, the chip and the member's card),
  `testARegistrationIsFollowedByTheWelcomeOfferOnce` ("Welcome to iskra", Skip, the bar's Close, the shell out
  of reach meanwhile), `testSubscribingOnTheWelcomeOfferEndsWithItsWelcome` (a purchase on the welcome offer
  stays for its welcome, and See my profile closes it and brings the profile up over the shell with the mark),
  `testAnotherMembersMarkOpensItsSheetAndThenTheOffer`,
  `testTheTenthJoinedGameIsThankedOnHomeOnce` (Not now closes the card),
  `testAnEndedTrialIsSaidOnHomeAndLeadsBackToTheOffer`. Six walks.
- The views have no unit test; what they draw from is pinned in `lilyTests/Premium/PaywallViewModelTests.swift`
  (`PaywallViewModelTests`, `PaywallCopyTests`) and `PremiumMomentsTests.swift`.
- Walked by no test: Restore purchases, the two legal links, the pending line, the page of a store with nothing to
  sell, a swipe through the story, the tap on a member's "Manage subscription", the note on the delete page, the
  sheet's measured height, and a member's chip tapped on a profile inside the profile sheet.
