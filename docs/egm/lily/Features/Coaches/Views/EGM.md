# Coaches: Views

Source: `lily/Features/Coaches/Views/`

## Overview

The SwiftUI surfaces of the Coaches feature (2026-12-06, slice Y2 of the coaches plan; booking and My sessions
since 2026-12-07, slice Y3; the coach's side since 2026-12-07, slice Y4; writing and reporting a review since
2026-12-07, slice Y5; the review fixes and the iPad pass of 2026-12-07 and 2026-12-08, slices Y6a and Y6b; the
coach's name, the pages a landing must not build, the root's two loads, what a session card says and the
review sheet's top edge since 2026-12-08, slice Y7), 31 files, all
`import SwiftUI` structs but the
two enums `CoachesSheet` and `CoachSlotRun`.
The tab: `CoachesTab` is the tab's one `NavigationStack`, bound to `AppNavigation.coachesPath` and, since slice
Y5, keyed on `AppNavigation.coachesStack`, around the root
`CoachesView`, which shows one pane at a time by `AppNavigation.coachesSegment`, behind a segmented picker. The
panes are Find (`CoachFindView`): the search field over the coach cards (`CoachCard`, `CoachRatingLine`) and,
last, the row that opens the way into coaching oneself, drawn for a guest and, since slice Y6a, for a signed-in
caller only once the backend has answered that they are no coach; since 2026-12-07, My sessions
(`MySessionsView`): the
caller's bookings as an agenda of four sections (three until slice Y6a, which added "Called off"), each booking
a `SessionCard` over its row of actions
(`SessionActionRow`, `SessionMark`), or the sign-in prompt for a guest; and, since slice Y4, Coaching
(`CoachingDashboardView`), which only a coach is offered: the requests to answer and the confirmed sessions as
cards (`CoachingCards.swift`: `CoachingRequestCard`, `CoachingSessionCard`, `CoachingPersonHeader`), a quiet
line of numbers and the three rows that lead to the coach's own pages. What a booking is about (the offer with
its length and price, the day with the hours, the place) is one view on either side's card, `SessionFacts` in
`SessionCard.swift`: until 2026-12-08 (slice Y7) it was `CoachingSessionFacts` in `CoachingCards.swift`, the
coach's cards alone drew it, and a card of My sessions said when and where but not what was booked. The
filter: `CoachFilterButton` in the root's toolbar presents `CoachFilterSheet`, a
full-screen form sheet like the events filter. A coach's page: `CoachPageView` keeps the wiring and the pinned bar
(the chat and "Book a session") while `CoachPageSections.swift` and `CoachReviewViews.swift` hold the blocks it
draws (`CoachHero`, `CoachStatsRow`, `CoachPricesSection`, `CoachPlaceSection`, `CoachReviewsSection`,
`CoachRatingSummary`, `CoachReviewCard`); every review of a coach is the pushed `CoachReviewsView`.
Reviews (2026-12-07, slice Y5): `CoachReviewSheet` is the review of one finished session, the question with five
stars that a chosen star grows into the form. No view of this directory presents it: the shell does, once, for
`ReviewPrompt.presented` ([Shell Views](../../Shell/Views/EGM.md), [`../State/EGM.md`](../State/EGM.md)), and
"Rate" in My sessions and "Write a review" on a coach's page only name their session to
`dependencies.reviewPrompt.open(_:)`. A review card's long press offers Report where the caller may report it,
and the coach's page and the reviews list each present the shared `ReportSheet`
([Groups Views](../../Groups/Views/EGM.md)) for it.
Booking (2026-12-07): "Book a session" pushes the schedule page, `CoachScheduleView`: the offer
(`CoachOfferControl`) over the week of the device's calendar as a grid of the offer's starts
(`CoachWeekGridView.swift`: `CoachWeekHeader`, `CoachSlotCell`, `CoachWeekGridView`, `CoachWeekDaysView` and
`CoachGridLegend`; `CoachWeekDayHeader.swift`: the day columns' head; since slice Y6a `CoachGridGap.swift`: the
mark that names the hours the grid's rows skip), with the pinned bar `CoachScheduleBar`,
which spells the chosen session and leads on to `CoachRequestSheet`, the page's one sheet. The page closes
itself when the coach paused or is gone (slice Y6a).
The coach's side (2026-12-07, slice Y4): the row under Find's list opens the become-a-coach flow,
`CoachWizardView`, which fills the creation wizard's shared chrome (`WizardShell`, `WizardStepScaffold`,
[Create Views](../../Create/Views/EGM.md)) with five step pages (`CoachWizardPages.swift`: `CoachSportsPage`,
`CoachAboutPage`, `CoachOffersPage`, `CoachPlacePage`, `CoachHoursPage`) and is hosted by the root through
`wizardPresenter` over `CoachesSheet`. What the flow shares with the coach's own pages is in
`CoachProfileFields.swift` (`CoachAboutFields`, since 2026-12-08, slice Y7, with the name the coach is listed
under as its first field, and `CoachPlaceFields`), `CoachOfferViews.swift`
(`CoachEditorGround`, `CoachOffersList`, `CoachOfferEditorPage`) and `CoachHoursViews.swift` (`CoachRulesList`,
`CoachRuleEditorPage`). Behind the Coaching pane's rows stand the coach's schedule (`CoachingScheduleView`:
general availability over one week of the coach's own half hours, drawn with the booking page's grid views,
two further looks of `CoachSlotCell`, the block of `CoachSlotRun.swift`: `CoachSlotRun`, `CoachSlotBlock`, and,
since slice Y6a, the mark of the hours the grid leaves out, `CoachGridGap`, which on this page is a button that
draws them)
and, in `CoachingEditorViews.swift`, the offers (`CoachingOffersView`), the coach profile
(`CoachingProfileView`) and the two editors a coach's row pushes (`CoachingOfferEditor`, `CoachingRuleEditor`).
`CoachDestinationsModifier.swift` registers the six coach destinations on a stack's root
(`coachDestinations(dependencies:)`); since 2026-12-08 (slice Y7) each is built inside a `StackPage`
([Layout](../../../Core/UI/Layout/EGM.md)), so a landing, which replaces the stack, builds no page the path
does not hold. Until slice Y5 it registered a seventh, `SessionReviewDestination`, and
held `CoachPlaceholderPage`, the page that stood behind "Rate"; both were removed 2026-12-07 with the review
sheet, and no destination of the feature shows a placeholder. `CoachesSegment` has three cases (`find`,
`mySessions`, `coaching`): the first two are offered to everyone, `coaching` to a coach alone, so the root
draws its picker for every caller. View models
are in [`../ViewModels/EGM.md`](../ViewModels/EGM.md); the values
the views switch on and the wording of a card come from the models ([`../Models/EGM.md`](../Models/EGM.md):
`CoachesSegment`, `CoachFindState`, `CoachPageOffer`, `CoachScheduleState`, `SessionsAgenda`, `CoachingAgenda`,
`SessionTimeFormat` with its `CoachHoursFormat.swift` extension, the destinations and routes
(`CoachDestination`, `CoachReviewsDestination`, `CoachScheduleDestination`,
`CoachingDestination`, `CoachOfferRoute`, `CoachRuleRoute`), `CoachWizardStep`, the drafts (`CoachDraft`,
`CoachOfferDraft`, `HoursRuleDraft`), `CoachPriceScale`, the `CoachFacts.swift`
extensions and `CoachWeekdays`). No file here branches on `AppConfig.FeatureFlags`. Wide screens
are handled with `readableColumn()` and `AdaptiveCardGrid`, and until 2026-12-08 (slice Y6b) no file branched
on `LayoutMode` (whether the flow rides a cover or a sheet is `wizardPresenter`'s choice, which reads the
layout mode itself). Since slice Y6b two files read `\.layoutMode` (`isRegular`, the window's size class,
never the device), each for one rule of a sheet that is a form sheet on a regular width and so shorter than a
phone's screen: `CoachFilterSheet` (the submit is the form's last row) and `CoachRequestSheet` (`.large` is
the only detent); a compact width draws exactly as before. Eight files branch on the accessibility type sizes
(`\.dynamicTypeSize`, `isAccessibilitySize`): `CoachCard`, `CoachScheduleView`, `CoachScheduleBar`,
`CoachRequestSheet`, `SessionCard`, since slice Y4 `CoachingCards.swift` (`CoachingPersonHeader`) and, since
slice Y5, `CoachFilterSheet` and `CoachReviewSheet`.
`CoachingScheduleView` does not branch: it caps the type size its week head and its grid follow
(`DesignTokens.Layout.slotGridLargestType`), so the chart keeps one form; the review sheet caps its row of
stars the same way (`DesignTokens.Layout.reviewStarsLargestType`). Every write a view leads to goes through a
view model or the
profile editor: the request sheet's submit and My sessions' cancel (slice Y3); since slice Y4 the Coaching
pane's approve, decline and cancel (`CoachingDashboardViewModel`), the flow's submit (`CoachWizardModel`), an
offer or a rule saved or deleted behind the dashboard and the coach profile's Save (`CoachProfileEditor`), and
a half hour toggled or a day reset on the coach's schedule (`CoachingScheduleViewModel`); since slice Y5 the
review sheet's "Post review" (`CoachReviewViewModel`). A review's report is sent by the shared `ReportSheet`
over its own `ReportViewModel`, which the two presenting views only build.

## Interface

- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab]`: `(dependencies: AppDependencies)`, a
  `NavigationStack(path: $navigation.coachesPath)` whose root is `CoachesView(dependencies:)` wearing
  `coachDestinations(dependencies:)`, `groupDestinations(dependencies:)`
  (`lily/Features/Groups/Views/GroupDestinations.swift`) and a `navigationDestination(for: SportEvent.self)` that
  builds `EventDetailView` through `dependencies.makeEventDetailViewModel(for:)`; the stack wears
  `.animatesTabBar(depth: navigation.coachesPath.count)` and, since 2026-12-07 (slice Y5), after it
  `.id(navigation.coachesStack)`.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView]`: `init(dependencies: AppDependencies)`; `@State
  coaching: CoachingDashboardViewModel` (2026-12-07, slice Y4; built once in `init` by
  `dependencies.makeCoachingDashboardViewModel()`), `@State wizardModel: CoachWizardModel?` and `@State
  presentedSheet: CoachesSheet?` (both slice Y4); reads
  `dependencies.lists.coaches` (the app-lifetime `CoachListViewModel`), `CoachesSegment.offered(isCoach:
  dependencies.myCoach.isCoach)` and, since 2026-12-07 (slice Y6a), the private `offersCoaching`:
  `dependencies.myCoach.offersBecomingCoach(signedIn:)` over the session's `isSignedIn`
  (`lily/Features/Coaches/Interfaces/CoachProfileStore.swift:offersBecomingCoach`). A `ContentScreen { ScrollView }`
  titled `AppTab.coaches.title`: the segmented
  `Picker` (`coachesSegment`, labelled `AppBranding.Home.segmentPicker`, in a `readableColumn()`) only while more
  than one segment is offered, then the pane of `navigation.coachesSegment` under `.segmentFade(on:)`:
  `CoachFindView(viewModel:offersCoaching:onBecomeCoach:)` for `.find`, since 2026-12-07 (slice Y3)
  `MySessionsView(dependencies:)` for `.mySessions` and, since slice Y4, `CoachingDashboardView(viewModel:
  coaching, dependencies:)` for `.coaching`. Toolbar:
  `ProfileCornerButton(dependencies:)` and, while the segment is `.find`,
  `CoachFilterButton(viewModel:errorCenter:)` at `.topBarTrailing`. The scroll view wears
  `.scrollDismissesKeyboard(.immediately)`, `.refreshable` and, since 2026-12-07,
  `.id(navigation.coachesLanding)`; since slice Y5, before that identity, `.onScrollPhaseChange`, which calls
  `navigation.letTabBarMinimize()`. Since slice Y4 the screen wears `.wizardPresenter(item: $presentedSheet,
  onDismissed: wizardDismissed, wizard:sheetContent:)`
  (`lily/Features/Create/Views/CreationWizardPresenter.swift:View.wizardPresenter`,
  [Create Views](../../Create/Views/EGM.md)): the wizard is `CoachWizardView(model:errorCenter:)` over
  `wizardModel`, the other item's content `SignInSheet(session:errorCenter:language:)`. Same file (slice Y4):
  `CoachesSheet`, an `enum` over `String` that is `Identifiable` and `WizardPresentable`, with the cases `wizard`
  and `signIn`, `id` its raw value and `isWizard` true for `wizard` alone
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesSheet`].
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView]`: `(viewModel: CoachListViewModel,
  offersCoaching: Bool, onBecomeCoach: () -> Void)` with `@Bindable viewModel` (`offersCoaching` since 2026-12-07,
  slice Y6a; it was `isCoach`). A `TypeSearchField(query: $viewModel.query,
  identifier: coachesSearch, prompt:
  AppBranding.Coaches.Find.searchPrompt)` ([Components](../../../Core/UI/Components/EGM.md)) over `content`, which
  switches on `viewModel.state` and, since 2026-12-10, wears `.arrivalFade(on: viewModel.state)`
  ([Layout](../../../Core/UI/Layout/EGM.md)), so one state fades into the next under the field, which keeps its
  focus; a state that also draws the way into coaching stacks the two itself (`withBecomeCoach(_:)`, at the
  screen's own spacing) [`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.withBecomeCoach`]. The cards are an `AdaptiveCardGrid` of `viewModel.visibleCoaches`, each a
  `NavigationLink(value: CoachDestination(coach: coach))` around `CoachCard(coach:distance:
  viewModel.distanceText(for: coach))`, `.buttonStyle(.plain)`, `.lilyHoverable()`, stamped `coachRow(id)`. The way
  into coaching is a `GlassNavigationRow(title: Copy.becomeTitle, subtitle: Copy.becomeSubtitle, systemImage:
  DesignTokens.Symbols.coaches, identifier: coachBecome, action: onBecomeCoach)`: since 2026-12-07 (slice Y4)
  the row runs the root's action and pushes nothing. The view has no scroll
  view of its own: scrolling and pull to refresh are the root's.
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard]`: `(coach: Coach, distance: String? = nil, now: Date =
  .now)`, reading `\.dynamicTypeSize`; a `GlassCard`: an `AvatarCircle` of the initials of `coach.shownName`
  (`DesignTokens.Layout.coachCardAvatar`, 64) with that name (`LilyTheme.Fonts.cardTitle`), the headline
  (`.subheadline`, `.secondary`) and `CoachRatingLine(rating:)` in the private `header` layout; a `FlowLayout` of
  one `EventTypeChip` per sport and, when `coach.priceLine` is set,
  the price as a `lilyChip()` (the one price, "from €30" where the priced offers differ and, since 2026-12-07,
  slice Y6a, "Free · from €30" where a free offer stands beside priced ones: `Coach.priceLine`,
  [`../Models/EGM.md`](../Models/EGM.md)); then `facts`, the next free start (`coach.nextFreeLine(now:)`) and the
  distance.
  Same file: `CoachRatingLine(rating: CoachRating)`, the shared `RatingLine(average:count:)` when there is an
  average, else `AppBranding.Coaches.Find.new` in ink beside `Find.noReviews` in `.secondary`, in the caption font
  [`lily/Features/Coaches/Views/CoachCard.swift:CoachRatingLine`]. Since 2026-12-08 (slice Y7) the shared line
  is one accessibility element labelled `RatingLine.spokenText(average:count:)`, the rating once and then the
  number of reviews (`lily/Core/UI/Components/RatingStars.swift:RatingLine.spokenText`,
  [Components](../../../Core/UI/Components/EGM.md)), so a card is read aloud with one rating, not the stars'
  and the average's.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton]`: `(viewModel: CoachListViewModel,
  errorCenter: ErrorCenter)` with `@State isPresented`; a `Button` labelled `AppBranding.Events.Filter.title` under `coachesFilter`, whose
  `.sheet(isPresented:)` holds `CoachFilterSheet(viewModel:) { isPresented = false }.lilyFormSheet()`. Since
  2026-12-10 its label is `FilterButtonLabel(title:activeCount: viewModel.filter.activeCount)`
  ([Components](../../../Core/UI/Components/EGM.md)): the glyph turns accent and the criteria are counted beside
  it while the filter narrows the list.
- The filter's line (2026-12-10): while `viewModel.filterLine` is not `nil`, `CoachFindView` draws
  `FilterLineBar(text:onReset: viewModel.clearFilter)` between the search field and the content, naming the
  criteria on one line with Reset
  (`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.body`; UI
  `LilyCoachesTests.testTheFilterNarrowsTheListAndResetLiftsIt`, whose own Reset is asked of the sheet's bar,
  the line having one too).
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: `(viewModel: CoachListViewModel,
  onDone: () -> Void)`, since 2026-12-07 (slice Y5) reading `\.dynamicTypeSize` and, since slice Y6b,
  `\.layoutMode`, in its own `NavigationStack`,
  titled `AppBranding.Events.Filter.title` inline, tinted
  `Color.lilyAccent`. A `Form` in a `readableColumn()` with three sections: the sport (`Copy.sport`: an
  `EventTypeMultiCompactPicker` with `anyTitle: Copy.anySport`, `anyIdentifier: coachFilterSportAny`; its chips
  are the shared `filterType(_:)`), one section of three slider rows (distance `coachFilterDistance`, price
  `coachFilterPrice`, rating `coachFilterRating`, each through the private `sliderRow(_:text:control:)`: the name
  with what the slider stands on at the trailing edge, the slider under them at full width; since slice Y6a the
  price row without a scale is the name over a note instead, Invariants) and the weekdays
  (`Copy.availableOn`: a `FlowLayout` of `ChoiceChip`s, `coachFilterDayAny` then `coachFilterDay(day)` for each of
  `CoachWeekdays.ordered()`, titled `CoachWeekdays.shortName(day)`). Reset
  (`AppBranding.Events.Filter.reset`, a `lilyToolbarTextButton()` at `.topBarLeading`) and the submit
  (`coachFilterSubmit`, a `lilyProminentButton()`): the private `submit`, drawn either by `pinnedSubmit` in a
  `.safeAreaInset(edge: .bottom)` of the sheet's screen or, since slice Y5, as a fourth section's one row of the
  form, by the private `submitsInForm` (Invariants).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView]`: `init(viewModel: CoachPageViewModel,
  dependencies: AppDependencies)`; `@State viewModel`, `@State isSigningIn`, since 2026-12-07 (slice Y5) `@State
  reporting: ReportTarget?`, `@Environment(\.dismiss)` and, since 2026-12-10, `@Environment(\.motion)`. A
  `ContentScreen` titled `viewModel.title` inline, wearing `.hidesTabBarOnCompact()` and `.pinnedBottomBar {
  actionBar }` (`lily/Core/UI/Layout/PinnedBottomBar.swift:View.pinnedBottomBar`), the shared
  `chatDestination(item: $viewModel.openedConversation, dependencies:)`
  (`lily/Features/Chat/Views/ChatDestinations.swift`), a `.sheet(isPresented: $isSigningIn)` holding
  `SignInSheet(session:errorCenter:language:)` and, since slice Y5, a `.sheet(item: $reporting)` holding
  `ReportSheet(viewModel: dependencies.makeReportViewModel(for: target, title: AppBranding.Coaches.Review.report),
  errorCenter: dependencies.errorCenter)` (`lily/Features/Groups/Views/ReportSheet.swift:ReportSheet`). `content`
  draws a `ScrollView` of the `hero` over `sections` (since 2026-12-10; one stack of all of them before), padded by
  `DesignTokens.Layout.detailMargin` in a `readableColumn()`; `sections` is, for `viewModel.coach`,
  `CoachStatsRow`, the About card (a `DetailSection` titled `AppBranding.People.aboutSection` around a
  `GlassCard`), `CoachPricesSection`, `CoachPlaceSection` and `CoachReviewsSection(rating:reviews:hasLoaded:
  onRetry: retryReviews, seeAll:onWrite: writeReview, reportAction: reportAction(for:))` (`onRetry` since
  2026-12-07, slice Y6a)
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.hero`,
  `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.sections`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero]`: `init(coach: Coach)` and, since 2026-12-10,
  `init(intro: CoachIntro)` ([`../Models/EGM.md`](../Models/EGM.md)); the centred top of the
  page: an `AvatarCircle` of the name's initials (`DesignTokens.Layout.coachHeroAvatar`, 96), `DetailTitle(title:
  caption:)` of the shown name over the headline (the name a deleted coach's page shows is the tombstone's, as in
  the page's title), the sports as `EventTypeChip`s in a `FlowLayout(centersRows:
  true)` and, for a coach who is not `listed`, `DetailStatusChip(text: AppBranding.Coaches.Page.paused)`
  (`DetailTitle` and `DetailStatusChip` are [Components](../../../Core/UI/Components/EGM.md)'). Made from an
  intro it draws the name and the sports alone: no headline and no paused chip, which only the coach's own
  record says. The headline's line is kept free under the name meanwhile: while there is no headline the
  title stands in a `ZStack(alignment: .top)` over a hidden `DetailTitle` with a one-line caption, which
  fixes the height and is neither drawn nor read aloud; the caption is `AppBranding.lineHolder`, the one
  constant for text that only holds a line's height ([Config](../../../Config/EGM.md); a private constant of
  the view until the second review of 2026-12-10)
  [`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.title`].
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachStatsRow]`: `(coach: Coach)`, a `GlassCard` of three
  numbers with their captions (`Page.ratingStat`, `reviewsStat`, `sessionsStat`): the rating (one
  `DesignTokens.Symbols.star` in `Color.lilyStar` before `RatingStars.text(average)`, or `Find.new`),
  `coach.rating.count` and `coach.sessionCount`, the counts formatted in `AppLocale.locale`, in one of two forms
  (Invariants); container `coachStats`.
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection]`: `(offers: [CoachOffer])`, a
  `DetailSection` titled `Page.prices` around a `GlassCard` (`coachPrices`): one row per offer (`coachOffer(id)`:
  the name over `offer.lengthText`, with `offer.priceText` at the trailing edge or under them), a `Divider` after
  each, then the `Page.paidOnTheSpot` label.
  `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPlaceSection]`: `(coach: Coach, distance: String? =
  nil)`, a `DetailSection` titled `AppBranding.Events.Create.whereSection`: a
  `GlassCard` with the place's name and, when `distance` is set, `Page.fromYou(distance)`, over
  `EventLocationMap(location: coach.place, symbolName:, identifier: coachMap)`
  ([Events Views](../../Events/Views/EGM.md)).
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection]`: `(rating: CoachRating, reviews:
  [CoachReview], hasLoaded: Bool, seeAll: CoachReviewsDestination?)` and, since 2026-12-07 (slice Y5), two
  parameters with defaults: `onWrite: (() -> Void)?` (`nil`) and `reportAction: (CoachReview) -> (() -> Void)?`
  (answers `nil` for every review); since slice Y6a a third, `onRetry: (() -> Void)?` (`nil`), which stands
  between `hasLoaded` and `seeAll` in the memberwise initialiser; a `DetailSection` titled `Page.reviews`
  under `coachReviews`. Since slice Y5 its first row, only with `onWrite`, is "Write a review": a `Button`
  labelled `AppBranding.Coaches.Review.write` with `DesignTokens.Symbols.writeReview`, a `lilyGlassButton` in ink
  under `coachWriteReview`. Since slice Y6a, where the cards would stand and only with `onRetry`, "Try again": a
  `Button` titled `AppBranding.Groups.tryAgain`, a `lilyTextButton()` under `coachReviewsRetry` (Invariants).
  `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachRatingSummary]`: `(rating:
  CoachRating)`, a `GlassCard` with the average large (`DesignTokens.Typography.ratingAverageSize`, 48, bold) over
  `RatingStars` and `Page.reviewCount(count)`, and beside them the distribution, one bar per number of stars.
  `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard]`: `(review: CoachReview, onReport: (() ->
  Void)? = nil)` (`onReport` since slice Y5), a `GlassCard`
  with the author's small `AvatarCircle`, name and the day (`LilyTheme.DateStyles.date`), `RatingStars(rating:
  Double(review.stars), font: .footnote)`, the text when there is one and `review.shownTags` as `lilyChip()`s;
  stamped `coachReview(id)`. With `onReport` the card wears a `.contextMenu` of one `Button`
  (`AppBranding.Coaches.Review.report` with `DesignTokens.Symbols.report`, under `coachReviewReport`).
- `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView]`: `init(viewModel:
  CoachReviewsViewModel, dependencies: AppDependencies)` (`dependencies` since 2026-12-07, slice Y5) with `@State
  viewModel` and, since slice Y5, `@State reporting: ReportTarget?`; a `ContentScreen { ScrollView { LazyVStack }
  }` of
  `CoachRatingSummary(rating: viewModel.coach.rating)`, one `CoachReviewCard(review:onReport:)` per
  `viewModel.reviews`, in a `readableColumn()` (until 2026-12-10 a spinner row stood under the cards while
  `isLoadingMore`; the next page now joins the list with nothing standing in for it); titled `Page.reviews`
  inline, wearing
  `.hidesTabBarOnCompact()`, `.refreshable` and, since slice Y5, `.task(id: dependencies.coachChanges.version)`
  and a `.sheet(item: $reporting)` holding the same `ReportSheet` as the coach's page.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet]` (2026-12-07, slice Y5): `init(viewModel:
  CoachReviewViewModel, errorCenter: ErrorCenter)`; `@State viewModel`, `@State isLarge` (false), `@State
  questionHeight` (from `DesignTokens.Layout.reviewPromptHeight`, 296), since 2026-12-07 (slice Y6a)
  `@FocusState isTextFocused` and `@State position` (a `ScrollPosition` from the top edge),
  `@Environment(\.dismiss)` and
  `\.dynamicTypeSize`. A `ContentScreen { VStack(spacing: 0) { ScrollView; foot } }` (a lone `ScrollView` until
  slice Y6a): the private `foot`, the post over `notNow` in a `readableColumn()`, stands under the scroll view
  only while the private `pinsPost`, and the scroll view's one column (`readableColumn()`, padded by
  `DesignTokens.Layout.screenMargin` at its sides and its bottom and, since 2026-12-08 (slice Y7), by
  `DesignTokens.Layout.sheetGrabberRoom + sheetTopFadeHeight` at its top, where it was the margin and
  `DesignTokens.Spacing.xl`) holds `question` (`viewModel.title` in `LilyTheme.Fonts.sectionTitle`, a
  header, over `viewModel.sessionLine` in `.subheadline`, `.secondary`, both centred), `starRow` (one plain-style
  `Button` per star of `AppConfig.Coaches.starsRange`, under `coachReviewStar(star)`, labelled
  `AppBranding.Coaches.Review.stars(star)`), `form` only while `viewModel.isWriting`, and, while `!pinsPost`,
  `notNow` (a
  `lilyTextButton()` titled `Review.notNow` under `coachReviewNotNow`). `form` is `tags` (the caption
  `Review.tagsCaption` over a `FlowLayout` of one `ChoiceChip` per `ReviewTag.known`, under
  `coachReviewTag(tag)`), `text` (a `TextField` on the vertical axis bound to `$viewModel.text`, limited to
  `DesignTokens.Layout.reviewTextLines` lines, wearing `lilyMultilineField()`, under `coachReviewText`) and,
  while `!pinsPost`, the private
  `post` (`AsyncButton(Review.post, action: postAction)` as a `lilyProminentButton()` under `coachReviewPost`),
  which otherwise stands on the foot. The scroll view wears `.scrollBounceBehavior(.basedOnSize)`,
  `.scrollDismissesKeyboard(.immediately)`, `.scrollPosition($position)` and a `.mask`: since 2026-12-08 (slice
  Y7) a `VStack(spacing: 0)` of `SheetTopFade` (`lily/Core/UI/Effects/BottomEdgeFade.swift:SheetTopFade`,
  [Effects](../../../Core/UI/Effects/EGM.md)) over `BottomEdgeFade`
  (`lily/Core/UI/Effects/BottomEdgeFade.swift:BottomEdgeFade`) while `pinsPost` and over a plain `Rectangle`
  otherwise; until then `BottomEdgeFade` or the rectangle alone. The
  sheet is one container under `coachReviewSheet` and wears `.presentationDetents([restDetent, .large], selection:
  detent)`, `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isPosting)` and `.onChange(of:
  viewModel.isDone)`. It has no `NavigationStack`, no title bar and no toolbar.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView]` (2026-12-07, slice Y3):
  `init(viewModel: CoachScheduleViewModel, errorCenter: ErrorCenter)`; `@State viewModel`, reading
  `\.dynamicTypeSize` and, since slice Y6a, `\.dismiss`. A `ContentScreen` whose `layout` stands in a
  `readableColumn()`, titled
  `AppBranding.Coaches.Schedule.title` inline, wearing `.hidesTabBarOnCompact()`, `.pinnedBottomBar {
  CoachScheduleBar(start: viewModel.selectedStart, end: viewModel.selectedEnd, format: format) {
  viewModel.beginRequest() } }`, `.task(id: viewModel.loadKey)`, since slice Y6a `.onChange(of:
  viewModel.isClosed)` and `.sheet(item: $viewModel.request)` holding
  `CoachRequestSheet(viewModel:request:format:errorCenter:)`. The private `head` is `CoachOfferControl(offers:
  viewModel.coach.offers, selected: offer) { viewModel.chooseOffer(id: $0) }` (only with an offer) over
  `CoachWeekHeader(title: format.week(viewModel.week), onPrevious: previousWeek, onNext: nextWeek)`; `week`
  switches on `viewModel.state`. `format` is `SessionTimeFormat(calendar: viewModel.calendar)`, the one wording
  the page, its bar and its sheet share.
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekHeader]` (2026-12-07): `(title: String,
  onPrevious: (() -> Void)?, onNext: (() -> Void)?)`, the title (`LilyTheme.Fonts.cardTitle`, a header, under
  `coachWeekTitle`) between two round glass arrows: `DesignTokens.Symbols.chevronBack` labelled
  `Schedule.previousWeek` under `coachWeekPrevious`, and `Symbols.chevron` labelled `Schedule.nextWeek` under
  `coachWeekNext`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell]`: `(look: Look, label: String = "")`,
  where `Look` is `closed | free | taken | chosen` and, since slice Y4, `booked(CoachSlotRun) |
  requested(CoachSlotRun)` (`Hashable`); it fills the frame it is given.
  `[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader]` (in a file of its own since slice
  Y4): `(grid: WeekGrid, format: SessionTimeFormat, isMarked: (Int) -> Bool = { _ in false }, onReset: ((Int) ->
  Void)? = nil)`, one column per day of `grid.days`, the weekday (`format.weekday`) over the day of the
  month (`format.dayOfMonth`), after a clear spacer as wide as the grid's column of row times; each column is
  stamped `coachDay(index)`. `isMarked` and `onReset` (slice Y4) are the coach's own grid's: whether the column's
  day carries the mark of a changed day, and what resets it.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView]`: generic over `Cell: View`, `(grid:
  WeekGrid, format: SessionTimeFormat, editorRange: ClosedRange<ClockTime>? = nil, onExpand:
  ((ClosedRange<ClockTime>) -> Void)? = nil, cell: (_ cell: WeekGrid.Cell, _ day: Int, _ row: ClockTime) ->
  Cell)`, the closure a `@ViewBuilder` (`editorRange` and `onExpand` since 2026-12-07, slice Y6a; the booking page
  passes neither); one line per `WeekGrid.Line` of `grid.lines(within: editorRange)`: for `.row` an `HStack` of
  the row's time and the seven days' cells, each handed to `cell` and framed by the view, for `.gap` a
  `CoachGridGap` (until slice Y6a one `HStack` per time of day in `grid.rows`).
  `[lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap]` (2026-12-07, slice Y6a): `(range:
  ClosedRange<ClockTime>, format: SessionTimeFormat, stepMinutes: Int, axisWidth: CGFloat, onExpand: (() ->
  Void)?)`, the mark of the hours the grid leaves out between two rows: a `DesignTokens.Symbols.gridGap` glyph
  in the axis' width, then a dashed line on either side of the hours as text; with `onExpand` a plain-style
  `Button` labelled `AppBranding.Coaches.Hours.showHours(hours)` under `coachHoursGap(range.lowerBound)`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekDaysView]`: `(grid:format:cell:)`, the grid's
  three parameters without the editor's two; the week
  day by day, each day that holds a cell under its date (`format.day`), its cells in a `FlowLayout`.
  `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachGridLegend]`: `(items: [Item])` with the nested
  `Item: Hashable { look: CoachSlotCell.Look; title: String }`, a centred `FlowLayout` of a small `CoachSlotCell`
  in each look beside its title.
- `[lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun]` (2026-12-07, slice Y4): a `nonisolated enum`,
  `Hashable, Sendable`, `first(span: Int) | rest`: where a half hour stands in the booking it belongs to on the
  coach's own grid. `init(start: Date, from first: Date, to end: Date, step: Int =
  AppConfig.Coaches.slotStepMinutes)`; `blockHeight(cellHeight: CGFloat) -> CGFloat`. Same file: `CoachSlotBlock`,
  generic over `Ground: View`, `(run: CoachSlotRun, label: String, labelColor: Color, ground: (RoundedRectangle)
  -> Ground)`, the closure a `@ViewBuilder`: a booking's block as its first cell draws it
  [`lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotBlock`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar]` (2026-12-07): `(start: Date?, end:
  Date?, format: SessionTimeFormat, onContinue: () -> Void)`, reading `\.dynamicTypeSize`. The chosen session
  (`format.day(start)` in `LilyTheme.Fonts.itemTitle` over `format.hours(from:to:)` in the caption font, one
  combined element under `coachScheduleSelection`) beside "Continue" (`AppBranding.Coaches.Schedule.proceed`, a
  `lilyProminentButton()` under `coachScheduleContinue`), in a `DetailActionBar`
  ([Components](../../../Core/UI/Components/EGM.md)) with the session in the icons' slot and the button as the
  primary, over the private `foot` as its background.
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl]` (2026-12-07): `(offers: [CoachOffer],
  selected: CoachOffer, onChoose: (String) -> Void)`. With more than one offer a `Menu`: its label a `GlassCard`
  with the selected offer's name over its terms (the private `terms`) and a `DesignTokens.Symbols.chevronDown`
  glyph, its entries one `Toggle` per offer (the name over its `termsText`, under `coachScheduleOffer(id)`). With
  one offer the same `terms` as plain lines. Either form is one combined element under `coachScheduleOffer`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet]` (2026-12-07): `(viewModel:
  CoachScheduleViewModel, request: BookingRequest, format: SessionTimeFormat, errorCenter: ErrorCenter)` with
  `@Bindable viewModel`, `@Environment(\.dismiss)`, `\.dynamicTypeSize` and, since 2026-12-08 (slice Y6b),
  `\.layoutMode`. Its own `NavigationStack` around a
  `ContentScreen { ScrollView }` in a `readableColumn()`, titled `AppBranding.Coaches.Request.title` inline,
  tinted `Color.lilyAccent`, with Cancel (`AppBranding.Forms.cancel`, a `lilyToolbarTextButton()` at
  `.cancellationAction`). Three blocks: `summary` (a `GlassCard` of `Label`s in the `.iconColumn` style under
  `coachRequestSummary`), `note` (a `TextField` on the vertical axis bound to `$viewModel.note`, limited to
  `DesignTokens.Layout.requestNoteLines` lines, wearing `lilyMultilineField()`, under `coachRequestNote`) and
  `submit`
  (`AsyncButton(Request.submit, action: submitAction)` as a `lilyProminentButton()` under `coachRequestSubmit`,
  over the line `Request.approval(coach.shownName)`). The sheet wears `.presentationDetents` and
  `.lilyFormSheet(errorCenter: errorCenter, lockedWhile: viewModel.isRequesting)`.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView]` (2026-12-07): `init(dependencies:
  AppDependencies)`; `@State viewModel`, built by `dependencies.makeMySessionsViewModel()`. For a guest
  (`HomeContent(for: dependencies.sessionController.state)` is `.signInPrompt`) a `GuestSignInPrompt(symbolName:
  DesignTokens.Symbols.coaches, message: AppBranding.Coaches.Sessions.guestMessage, dependencies:)`
  ([Shell Views](../../Shell/Views/EGM.md)); otherwise `content`, which switches on `viewModel.state`. The
  agenda is up to four sections in this order, `Sessions.waiting` under `sessionsWaiting`, `Sessions.upcoming`
  under `sessionsUpcoming`, since 2026-12-07 (slice Y6a) `Sessions.calledOff` ("Called off") under
  `sessionsCalledOff`, and `Sessions.past` under `sessionsPast`, each a `SectionTitle` over one
  `SessionCard(booking:moment:actions:)` per booking in a `readableColumn()`, and wears the shared `.alert(item:
  $viewModel.confirmation, title:actions:message:)` (`lily/Core/UI/Layout/Binding+IsPresent.swift`). The view
  has no scroll view of its own: scrolling and pull to refresh are the root's.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionCard]` (2026-12-07): generic over `Actions: View`,
  `(booking: Booking, moment: Date, actions: () -> Actions)`, reading `\.dynamicTypeSize`; a `GlassCard` under
  `sessionRow(id)`: a `NavigationLink(value: CoachDestination(booking: booking))` (since 2026-12-10; the id alone
  before) under `sessionOpen(id)`
  around the `header` (an `AvatarCircle` of the initials of `booking.shownCoachName`,
  `DesignTokens.Layout.avatarMedium`, with that name in `LilyTheme.Fonts.itemTitle` over, since 2026-12-08
  (slice Y7), `SessionFacts(booking:moment:format: SessionTimeFormat(), showsPlace: true)`; until then the card
  drew the time and `booking.locationName` itself, as two labels), over `actions()`, which since
  2026-12-07 (slice Y6a) are handed `.environment(\.sessionActionsInset, actionsInset)`. Same file:
  `SessionFacts(booking: Booking, moment: Date, format: SessionTimeFormat, showsPlace: Bool)` (slice Y7; it was
  `CoachingSessionFacts` in `CoachingCards.swift`), what a booking is about on either side's card: `.iconColumn`
  labels in `.subheadline`, `.secondary`, leading-aligned: `booking.offerLine` under
  `DesignTokens.Symbols.coachOffers`, `format.session(from:to:relativeTo: moment)` under `Symbols.time` and,
  only with `showsPlace`, `booking.locationName` under `Symbols.location`
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionFacts`];
  `SessionActionRow(mark:action:)`, generic over `Mark: View` and `Action: View`, both closures
  `@ViewBuilder`s, reading `\.sessionActionsInset` (slice Y6a)
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow`]; `EnvironmentValues.sessionActionsInset`
  (slice Y6a), an `@Entry` of `CGFloat` that is 0 unless a card sets it: how far a card's last row stands in
  from the card's edge [`lily/Features/Coaches/Views/SessionCard.swift:sessionActionsInset`]; and
  `SessionMark(text: String,
  isConfirmed: Bool = false)`, a `lilyChip()` [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark`].
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView]` (2026-12-07, slice Y4): `init(model:
  CoachWizardModel, errorCenter: ErrorCenter)`; `@State model`. A `WizardShell(path: $model.path, first:
  model.steps.first, isSubmitting: model.isSubmitting, isDirty: model.isDirty, isDone: model.isDone,
  errorCenter:)` (`lily/Features/Create/Views/WizardShell.swift:WizardShell`,
  [Create Views](../../Create/Views/EGM.md)) whose page closure is the private `page(for:onCancel:)`, wearing
  `.task { await model.prepare() }` and `.onChange(of: model.editor.draft) { model.noteDraftChanged() }`.
- `[lily/Features/Coaches/Views/CoachWizardPages.swift:CoachSportsPage]` (2026-12-07, slice Y4): the flow's five
  step pages, each `(wizard: CoachWizardModel, onCancel: () -> Void)` and each a `WizardStepScaffold(wizard:
  step:fadesIntoBar: true, onCancel:)` (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardStepScaffold`;
  all five pass `fadesIntoBar` since 2026-12-07, slice Y6a, before that the first alone) around its content
  with `WizardIssueHint(message: wizard.blockingMessage(on:))` last (on the about step, since 2026-12-08, slice
  Y7, only while the name has no issue: Invariants). `CoachSportsPage`: `InterestsPicker(offered:
  AppConfig.Interests.offered, isSelected:toggle:)` ([Interests Views](../../Interests/Views/EGM.md)).
  `CoachAboutPage`: `CoachAboutFields(draft:focus:)` over its own
  `@FocusState focusedField: CoachAboutFields.Field?`, which is also the scaffold's `scrollTarget`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage`]. `CoachOffersPage`:
  `CoachOffersList(offers:canAdd:route:)` whose rows push `CoachWizardStep.offer(id:)`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachOffersPage`]. `CoachPlacePage`:
  `CoachPlaceFields(editor:mapRow:)` whose map row is `WizardPlaceMapRow(mapStep: CoachWizardStep.map,
  identifier: coachPlaceMap, placeChosen:hasSpot:)`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachPlacePage`]. `CoachHoursPage`:
  `CoachRulesList(rules:canAdd:route:)` whose rows push `CoachWizardStep.rule(index:)`
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachHoursPage`].
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachAboutFields]` (2026-12-07, slice Y4): `(draft:
  Binding<CoachDraft>, focus: FocusState<Field?>.Binding)` with the nested `Field: Hashable { name, headline,
  about }` (`name` since 2026-12-08, slice Y7). Since slice Y7 its first field is the name the coach is listed
  under: a `TextField` bound to `$draft.displayName` (`AppBranding.DisplayName.placeholder`, capitalised by
  word, `.textContentType(.name)`, autocorrection off, `.submitLabel(.done)`, `coachName`, `lilyField()`,
  `.id(Field.name)`) over one line: `WizardIssueHint(message: AppBranding.Coaches.Become.message(for:))` of the
  first of `draft.nameIssues`, or, for a name with no issue, `AppBranding.DisplayName.footer` in
  `LilyTheme.Fonts.caption`, `.secondary`
  [`lily/Config/AccessibilityIdentifiers+Coaches.swift:coachName`]. Then
  the headline `TextField` (`AppBranding.Coaches.Become.headlinePlaceholder`, `coachHeadline`, `lilyField()`,
  `.id(Field.headline)`) and the text about the coach, a `TextField` on the vertical axis
  (`Become.aboutPlaceholder`, `coachAbout`, limited to `DesignTokens.Layout.multilineFieldLines`,
  `lilyMultilineField()`, `.id(Field.about)`) over `OptionalMarker()`. Same file: `CoachPlaceFields`, generic
  over `MapRow: View`, `(editor: CoachProfileEditor, mapRow: () -> MapRow)` with `@Bindable editor` and `@State
  suggestions: [PlaceSuggestion]`: `PlaceNameField(name: $editor.draft.locationName, identifier: coachPlaceName,
  suggestions:query:search:)` as a `lilyField()`, the suggestions in one `GlassCard` of `PlaceSuggestionRows`,
  `PlaceDetailField(detail: $editor.draft.locationDetail, identifier: coachPlaceDetail)` over `OptionalMarker()`
  ([Events Views](../../Events/Views/EGM.md)), then `mapRow()`
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields`].
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList]` (2026-12-07, slice Y4): generic over
  `Route: Hashable`, `(offers: [CoachOffer], canAdd: Bool, route: (String?) -> Route)`: one
  `GlassNavigationRow(value: route(offer.id), identifier: coachOfferRow(id))` per offer (its name over
  `offer.termsText`), then a `NavigationLink(value: route(nil))` labelled `AppBranding.Coaches.Offers.add` with
  `DesignTokens.Symbols.create`, a fitted `lilyGlassButton` in ink under `coachOfferAdd`. Same file:
  `CoachEditorGround`, generic over `Content: View`, `(standsInWizard: Bool, content: () -> Content)`
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachEditorGround`]; and `CoachOfferEditorPage`:
  `init(draft: CoachOfferDraft, typed: CoachOfferDraft? = nil, isNew: Bool, canDelete: Bool, standsInWizard:
  Bool, refusal: String? = nil, save: @escaping (CoachOffer) async -> Bool, delete: @escaping () async -> Bool)`
  with `@State draft` (which starts from `typed ?? draft`), `@State
  isBusy`, the private `opened` (the draft as the page opened with it, never `typed`), the private `onTyped:
  ((CoachOfferDraft) -> Void)?` (`typed` and `onTyped` since 2026-12-08, slice Y6b), `@FocusState isNameFocused`
  and `@Environment(\.dismiss)`. A `CoachEditorGround` around a `ScrollView`
  (`.scrollDismissesKeyboard(.interactively)`) in a `readableColumn()`: the name field
  (`Offers.namePlaceholder`, `coachOfferName`, `lilyField()`), the
  length card (a `GlassCard`: `Offers.length` with `CoachOffer.lengthText(minutes:)` of the slider's value
  beside it under
  `coachOfferLengthValue`, over a `Slider` bound to `draft.sliderMinutes` under `coachOfferLength`), the price
  card (a `GlassCard`: `Offers.price` beside `PriceAmountField` bound to `draft.priceText` and
  `draft.currencyCode` under `coachOfferPrice` and `coachOfferPriceCurrency`, over the line
  `AppBranding.Coaches.Page.paidOnTheSpot`), a `WizardIssueHint` and, for a stored offer, the private
  `deletion`: the delete (an `AsyncButton` labelled
  `Offers.delete` with `DesignTokens.Symbols.delete`, a `lilyTextButton()` under `coachOfferDelete`) or the line
  `Offers.lastOffer` in its place. Titled
  `Offers.newTitle` or `Offers.editTitle` inline; the toolbar's `.confirmationAction` is a `ToolbarSubmitButton`
  (`lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`, the app's toolbar text action; a
  `DraftSubmitButton` until 2026-12-07, slice Y6a)
  under `coachOfferSave` [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage`]. An
  extension in the same file gives the initialiser every caller uses, `init(editor: CoachProfileEditor,
  offerID: String?, standsInWizard: Bool, typed: CoachOfferDraft? = nil, onTyped: ((CoachOfferDraft) -> Void)? =
  nil)`, which makes the arguments above from the editor and sets `onTyped`.
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRulesList]` (2026-12-07, slice Y4): generic over
  `Route: Hashable`, `(rules: [WeeklyHours], canAdd: Bool, route: (Int?) -> Route)`: one `GlassNavigationRow(value:
  route(index), identifier: coachRuleRow(index))` per rule (`SessionTimeFormat().weekdays(rule.days)` over
  `hours(from: rule.from, to: rule.to)`), then a `NavigationLink(value: route(nil))` labelled
  `AppBranding.Coaches.Hours.add`, a fitted `lilyGlassButton` in ink under `coachRuleAdd`; the whole list is one
  container under `coachRules`. Same file: `CoachRuleEditorPage`: `init(draft: HoursRuleDraft, typed:
  HoursRuleDraft? = nil, isNew: Bool, standsInWizard: Bool, refusal: String? = nil, save: @escaping (WeeklyHours)
  async -> Bool, delete: @escaping () async -> Bool)` with `@State draft` (which starts from `typed ?? draft`),
  `@State isBusy`, the private `opened` (the draft as the page opened with it, never `typed`), the private
  `onTyped: ((HoursRuleDraft) -> Void)?` (`typed` and `onTyped` since 2026-12-08, slice Y6b) and
  `@Environment(\.dismiss)`. A `CoachEditorGround` around
  a `ScrollView` in a `readableColumn()`: a `DetailSection` titled `Hours.days` around a `FlowLayout` of
  `ChoiceChip`s (`coachRuleDay(day)` for each of `CoachWeekdays.ordered()`, titled
  `CoachWeekdays.shortName(day)`), a `GlassCard` of two `LabeledContent` rows (`Hours.from` under
  `coachRuleFrom`, `Hours.to` under `coachRuleTo`), each a menu-style `Picker` of times worded by
  `SessionTimeFormat().clock(_:)`, a `WizardIssueHint` and the delete (`Hours.delete`, a `lilyTextButton()` under
  `coachRuleDelete`). Titled `Hours.newTitle` or `Hours.editTitle` inline; the toolbar's `.confirmationAction` is
  a `ToolbarSubmitButton` (a `DraftSubmitButton` until slice Y6a) under `coachRuleSave`
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage`]. An extension in the same file
  gives the initialiser every caller uses, `init(editor: CoachProfileEditor, index: Int?, standsInWizard:
  Bool, typed: HoursRuleDraft? = nil, onTyped: ((HoursRuleDraft) -> Void)? = nil)`, which makes the arguments
  above from the editor and sets `onTyped`.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView]` (2026-12-07, slice Y4):
  `(viewModel: CoachingDashboardViewModel, dependencies: AppDependencies)` with `@Bindable viewModel`; it reads
  `\.motion` (2026-12-10). A `VStack`
  over `viewModel.agenda` (`CoachingAgenda`): the requests (a `SectionTitle` over the pane's state or one
  `CoachingRequestCard` per request, one container under `coachingRequests`), the confirmed sessions of this
  week (`AppBranding.Coaches.Dashboard.thisWeek`, `coachingThisWeek`) and of the weeks after (`Dashboard.later`,
  `coachingLater`), each a `SectionTitle` over one `CoachingSessionCard` per booking, the stats line
  (`coachingStats`) and the three link rows, `GlassNavigationRow`s whose values are `CoachingDestination.schedule`
  (`coachingSchedule`), `.offers` (`coachingOffers`) and `.profile` (`coachingProfile`); each block is a
  `readableColumn()` of its own. It wears `.task(id:
  dependencies.coachChanges.version)` and the shared `.alert(item:title:
  actions:message:)` (`lily/Core/UI/Layout/Binding+IsPresent.swift`), over `viewModel.declining` on the
  requests and over `viewModel.cancelling` once, on the pane's stack. It registers no destination: the shared
  `chatDestination(item: $viewModel.openedConversation, dependencies:)` it wore until 2026-12-07 (slice Y6a) is
  gone with `openedConversation`, and the conversation a card's chat circle opens is pushed on the Coaches
  stack's path by the view model's `onConversation`. The view has no scroll view
  of its own: scrolling and pull to refresh are the root's, which also owns the view model.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard]` (2026-12-07, slice Y4): `(booking:
  Booking, moment: Date, viewModel: CoachingDashboardViewModel)`, a `GlassCard` under `coachingRequest(id)`:
  `CoachingPersonHeader(booking:caption: booking.clientLine(format:))`, `SessionFacts(booking:moment:
  format:showsPlace: true)`, the note, how long ago the request was made and the private `actions`: Approve (an
  `AsyncButton` titled `Dashboard.approve`, a fitted `lilyProminentButton` under `coachingApprove(id)`), Decline
  (a `Button` titled `Dashboard.decline`, a fitted `lilyGlassButton` in ink under `coachingDecline(id)`) and the
  chat (an `AsyncButton` around `DesignTokens.Symbols.chat`, a `lilyGlassIconButton(controlSize: .regular)`
  labelled `AppBranding.People.message` under `coachingChat(id)`, drawn only while `viewModel.offersChat`).
  Same file: `CoachingSessionCard(booking:
  moment:viewModel:)`, a `GlassCard` under `coachingSession(id)`: the header without a caption, the facts
  without the place and a `SessionActionRow` of `SessionMark(text: booking.status.displayName, isConfirmed:
  true)` and the cancel [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionCard`];
  `CoachingPersonHeader(booking: Booking, caption: String?)`, reading `\.dynamicTypeSize`: a
  `NavigationLink(value: UserProfileDestination(userId: booking.bookerId, displayName:
  booking.shownBookerName))` under `coachingPerson(id)` around an `AvatarCircle` of that name's initials
  (`DesignTokens.Layout.avatarMedium`), the name (`LilyTheme.Fonts.itemTitle`) and the caption
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader`]. The facts of both cards are the
  shared `SessionFacts` of `SessionCard.swift` (above); until 2026-12-08 (slice Y7) this file held them as
  `CoachingSessionFacts`, with the same four parameters and the same labels.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView]` (2026-12-07, slice Y4):
  `init(viewModel: CoachingScheduleViewModel, store: any CoachProfileStore)`; `@State viewModel`. A
  `ContentScreen { ScrollView { LazyVStack } }` in a `readableColumn()`, titled
  `AppBranding.Coaches.Dashboard.schedule` inline, wearing `.hidesTabBarOnCompact()`, `.refreshable` and
  `.task(id: viewModel.loadKey)`. Three blocks: `general` (the heading `AppBranding.Coaches.Hours.title` and
  `Hours.caption` over `CoachRulesList(rules:canAdd:route:)` of the stored coach's `weeklyHours`, pushing
  `CoachRuleRoute(index:)`), `singleDays` (the heading `ScheduleEditor.weekTitle` and `weekCaption` over a
  `CoachGridLegend` of three items) and a `Section` whose header is `weekHead` (`CoachWeekHeader` over
  `CoachWeekDayHeader(grid:format:isMarked:onReset:)`) and whose content is `week`, which switches on
  `viewModel.state` and wears `.arrivalFade(on: viewModel.state.phase)` (2026-12-10); the grid is a `CoachWeekGridView(grid:format:editorRange:onExpand:cell:)` under
  `coachHoursGrid`, given `editorRange: AppConfig.Coaches.scheduleEditorRows` and `onExpand: {
  viewModel.expand($0) }` (both since 2026-12-07, slice Y6a), its cells the private `cell(_:day:row:)`. `format`
  is `SessionTimeFormat(calendar: viewModel.calendar)`.
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOffersView]` (2026-12-07, slice Y4): `(store:
  any CoachProfileStore)`, a `ContentScreen { ScrollView }` in a `readableColumn()`: the line
  `AppBranding.Coaches.Become.offersCaption` over `CoachOffersList(offers:canAdd:route:)` of the stored coach's
  offers, pushing `CoachOfferRoute(offerID:)`; titled `AppBranding.Coaches.Offers.title` inline, wearing
  `.hidesTabBarOnCompact()`. Same file: `CoachingOfferEditor`, `init(route: CoachOfferRoute, dependencies:
  AppDependencies)`, and `CoachingRuleEditor`, `init(route: CoachRuleRoute, dependencies: AppDependencies)`, each
  with a `@State editor: CoachProfileEditor` built by `dependencies.makeCoachProfileEditor()` and each the shared
  editor page (`CoachOfferEditorPage`, `CoachRuleEditorPage`) with `standsInWizard: false`
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor`,
  `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingRuleEditor`]; and `CoachingProfileView`,
  `init(dependencies: AppDependencies)`, with `@State editor` (the same factory), `@State isPickingSpot`,
  `@FocusState focusedField: CoachAboutFields.Field?` and the store `dependencies.myCoach`. A `ContentScreen {
  ScrollView }` in a `readableColumn()`: a `DetailSection` titled `AppBranding.Coaches.Become.aboutTitle`
  around `CoachAboutFields` (since 2026-12-08, slice Y7, the name first), a `DetailSection` titled
  `AppBranding.Coaches.Profile.sports` around `InterestsPicker(offered:isSelected:toggle:prefersChips: true)`, a
  `DetailSection` titled `Profile.place` around `CoachPlaceFields` whose map row is a `GlassNavigationRow` with
  an action under `coachPlaceMap`, labelled `PlaceMapRowLabel(placeChosen:hasSpot:)`
  (`lily/Features/Create/Views/WizardPlaceMapRow.swift:PlaceMapRowLabel`), a `GlassCard` with the `Toggle`
  `Profile.listed` (`coachProfileListed`) over the line `Profile.listedFootnote`, a `WizardIssueHint` and the row
  `Profile.viewPage` (`coachProfileViewPage`). Titled `AppBranding.Coaches.Dashboard.profile` inline, tinted
  `Color.lilyAccent`, wearing `.hidesTabBarOnCompact()`, `.task { await editor.prepare() }`, a
  `ToolbarSubmitButton` (a `DraftSubmitButton` until 2026-12-07, slice Y6a) titled `AppBranding.Events.Edit.save`
  under `coachProfileSave` at `.confirmationAction` and
  `.navigationDestination(isPresented: $isPickingSpot)` to `LocationPickerView(coordinate:)`
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]`:
  `coachDestinations(dependencies: AppDependencies)`, the private `CoachDestinations` modifier: six
  `navigationDestination`s, `CoachDestination` to `CoachPageView` (view model from
  `dependencies.makeCoachPageViewModel(for:)`), `CoachReviewsDestination` to `CoachReviewsView`
  (`makeCoachReviewsViewModel(for:)`, with `dependencies` since slice Y5), since 2026-12-07 (slice Y3)
  `CoachScheduleDestination` to
  `CoachScheduleView` (`makeCoachScheduleViewModel(for:)`, with `dependencies.errorCenter`)
  and, since slice Y4, `CoachingDestination` to the coach's
  own pages (`.schedule` to `CoachingScheduleView(viewModel: dependencies.makeCoachingScheduleViewModel(), store:
  dependencies.myCoach)`, `.offers` to `CoachingOffersView(store: dependencies.myCoach)`, `.profile` to
  `CoachingProfileView(dependencies:)`), `CoachOfferRoute` to `CoachingOfferEditor(route:dependencies:)` and
  `CoachRuleRoute` to `CoachingRuleEditor(route:dependencies:)`. Since 2026-12-08 (slice Y7) every one of the
  six closures hands its screen to the private `page(_:)`, which wraps it in `StackPage(pathHoldsPages:page:)`
  (`lily/Core/UI/Layout/StackPage.swift:StackPage`, [Layout](../../../Core/UI/Layout/EGM.md)) with
  `pathHoldsPages` reading `!dependencies.navigation.coachesPath.isEmpty` (Invariants)
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page`]. Removed 2026-12-07
  (slice Y5): the seventh
  destination, `SessionReviewDestination`, and the page it showed, `CoachPlaceholderPage(title:message:)`, an
  empty state reading `AppBranding.Coaches.Page.comingSoon`; the file holds the modifier alone.

## Invariants

- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]`: the Coaches tab has one stack, and its root
  alone registers destinations. Beside the coach destinations it knows the group and event screens, because a
  coach's chat is pushed on this stack and a chat leads on to profiles, groups and games; since 2026-12-07
  (slice Y4) the Coaching pane's cards push a person's profile (`UserProfileDestination`, which
  `groupDestinations(dependencies:)` registers) and the chat with them on it too. Since slice Y6a that chat is a
  value on the bound path, not an item binding of the pane: the dashboard's view model hands the conversation to
  its `onConversation`, which the composition root wires to `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/Core/Navigation/AppNavigation.swift:pushOnCoaches`), and `groupDestinations(dependencies:)` registers
  `ChatDestination` too; so the chat counts in `coachesPath`, by which the bar's fade and a landing judge whether
  the root is on top. The tab bar fades with the bound path's depth, as on the other tabs' stacks.
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]` (2026-12-07, slice Y5): the stack's identity
  is `navigation.coachesStack`, which `AppNavigation.showCoaches(_:)` moves only when the landing left pushed
  pages behind ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). Such a landing gets a new
  stack, whose root comes up at rest under its large title: a root whose scroll view is replaced under a pushed
  page would come back with the title it was left with, small over a list at its top. The identity is applied
  after `.animatesTabBar(depth:)`, so the bar's fade is made again with the stack: a bar the old stack's pushed
  page hid would stay hidden under a fade that is kept. A landing from the root itself (nothing pushed) keeps
  the stack and only replaces the root's scroll view (the next entry).
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`: the picker draws only while `segments.count
  > 1`; since 2026-12-07 (slice Y3) `CoachesSegment.offered(isCoach:)` answers `find` and `mySessions` for every
  caller, a guest too, so it draws for everyone, and since slice Y4 it answers `coaching` as well while
  `dependencies.myCoach.isCoach`. The filter button is in the toolbar
  only on the `.find` segment. A segment that is no longer offered is replaced by `.find`
  in `.onChange(of: segments)`, so the root is never without a pane: since slice Y4 that is what happens to a
  caller on Coaching whose own coach is no longer held (a sign-out). `pane(_:)` and `refresh(_:)` switch on the
  segment exhaustively, so a new case does not compile until both name it. Pull to refresh reloads the visible
  pane alone: `coaches.load()` for Find, `dependencies.myBookings.reload()` for My sessions and, for Coaching,
  `coaching.reload()` beside `dependencies.myCoach.reload()` (`async let`), since the rating in the pane's stats
  line is the own coach's [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.refresh`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-07): the panes share the root's
  one scroll view, and that scroll view's identity is `navigation.coachesLanding`. A landing asked for from
  elsewhere (`AppNavigation.showCoaches(_:)`, where a request just sent takes the caller and, since slice Y4,
  where the finished become-a-coach flow and a tap on a requested half hour of the coach's schedule do,
  [`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)) moves the count, so the root gets a new
  scroll view and the pane landed on shows from its top, however far the pane before it was scrolled. A pane
  picked on the root's own picker, the fallback and "Find a coach" in My sessions move no landing and keep the
  scroll view. Since slice Y5 a booking notice lands here the same way (the inbox card, the push and the chat's
  request card, through `BookingNoticeOpener`, [`../Services/EGM.md`](../Services/EGM.md)).
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]` (2026-12-07, slice Y5): a landing also asks
  the shell to keep the tab bar whole (`AppNavigation.keepsTabBarWhole`, which `MainTabView` turns into
  `tabBarMinimizeBehavior(.never)`), since a bar the list before had minimised would stay a circle over a root
  at rest. The root gives that up at the user's next scroll: `.onScrollPhaseChange` calls
  `navigation.letTabBarMinimize()` when the phase becomes `.interacting`, and for no other phase, so a scroll
  the system makes (the new scroll view settling) lets nothing go. The call is a no-op while nothing is kept.
  The modifier stands before `.id(navigation.coachesLanding)`, so each landing's scroll view carries its own.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.becomeCoach]` (2026-12-07, slice Y4): the way into
  coaching. A caller who is not signed in (`!dependencies.sessionController.state.isSignedIn`) gets
  `presentedSheet = .signIn` and no flow; since slice Y6a a caller who is a coach by now
  (`dependencies.myCoach.isCoach`: the card was drawn before the caller's coach answered) gets
  `navigation.coachesSegment = .coaching`, the pane they have, and no flow; anyone else gets a new
  `CoachWizardModel` from
  `dependencies.makeCoachWizardModel()` and `presentedSheet = .wizard`. The model is made once per presentation
  and held by the root, above both of the presenter's hosts, so a width-class change mid-flow re-hosts the same
  flow; the body reads `wizardModel` into a local before it builds the presenter's closure, so the body runs
  again when the model is set. `wizardDismissed` runs on a real dismissal alone (the presenter's rule): it calls
  `wizardModel?.noteClosed()` and drops the model, and after the sign-in sheet it finds no model and does
  nothing. `CoachesSheet.isWizard` is what lets the presenter put the flow on a full-screen cover on a compact
  width and in a form sheet elsewhere, and leave `signIn` to the sheet
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.wizardDismissed`].
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.pane]` (2026-12-07, slice Y4): the Coaching pane's
  view model is the root's `@State`, made once with the root, so the pane keeps its list across a change of
  pane and the root's pull to refresh reaches it. Since slice Y5 a landing that replaces the tab's stack
  (`coachesStack`) makes the root anew, and this view model with it; the pane then loads through its own task.
- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadCallerIfStale]`: since 2026-12-08 (slice Y7)
  the root keeps fresh through two tasks, each with a key of its own; until then one task, keyed by one
  `LoadKey` (the user's id, the coach-changes version, the filter's sport), ran one `loadIfStale()` for the
  list, the bookings and the own coach together. The caller's task runs once per `CallerKey` (the signed-in
  user's id, `dependencies.coachChanges.version`): a new caller or a change to anything of coaches starts
  another. The caller's bookings and own coach are theirs alone, so they wait for
  `dependencies.sessionController.restore()` and then load side by side (`myBookings.loadIfStale()`,
  `myCoach.loadIfStale()`), skipped when the task was cancelled meanwhile; whether either then asks the backend
  is its store's rule ([`../State/EGM.md`](../State/EGM.md)). The list's task runs once per `ListKey` (whether
  `navigation.coachesSegment` is `.find`, `dependencies.coachChanges.version`, `coaches.filter.sport`): Find
  coming on screen, a change to anything of coaches while it is, or another sport in the filter starts another.
  The list is anyone's and starts at once, the position first (`coaches.loadIfStaleNearTheUser()`), but only
  while Find is the pane on screen: on any other pane the run returns before it asks, so a booking made or
  answered on My sessions or Coaching costs no read of a list nobody is looking at, and the list catches up
  when Find shows again (the key's `showsFind` turns, and the list's own freshness rules decide). The two tasks
  wait for nothing of each other: the list does not wait for the pool, and the caller's loads do not wait for
  the position [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.loadListIfStale`,
  `lily/Features/Coaches/Views/CoachesView.swift:CoachesView.callerKey`,
  `lily/Features/Coaches/Views/CoachesView.swift:CoachesView.listKey`].
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.content]`: the search field stays put through
  every state; what stands under it follows `viewModel.state` ([`../Models/EGM.md`](../Models/EGM.md)): `.list`
  the cards, then the way into coaching; `.loading` a `LoadingSpace` ([Components](../../../Core/UI/Components/EGM.md):
  nothing to see, the footprint a spinner had, "Loading" for VoiceOver; a `ProgressView` until 2026-12-10);
  `.failed` `EmptyStateView.loadFailed` with
  the title and body of `ErrorMessageMapper.message(for: .coachesUnavailable)`, the list route's fallback copy
  whatever error the popup named, and no button (the retry is the root's pull to refresh); `.empty` the plain
  empty state (`Find.emptyTitle`, `Find.emptyMessage`), then the way into coaching; `.nothingMatches` an empty
  state whose action (`Find.showAll`) runs `viewModel.showEverything`. The way into coaching draws only while
  `offersCoaching`, and never under the loading, the failed or the nothing-matches state. Since slice Y6a the
  root answers `offersCoaching` with `CoachProfileStore.offersBecomingCoach(signedIn:)`: true for a guest (who
  signs in first) and for a signed-in caller the backend has answered is no coach (`hasLoaded && !loadFailed &&
  !isCoach`), so the card is not drawn while that read is out or has failed, when the caller may be a coach this
  device has not heard of (until then it drew for everyone but a known coach, `!isCoach`). Since 2026-12-07
  (slice Y4) it is a row
  with an action, not a link: the view decides nothing about who may coach, it calls `onBecomeCoach` and the
  root opens the flow or the sign-in sheet
  [`lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView.becomeCoach`].
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard.header]`: the avatar stands beside the name, the
  headline and the rating (an `HStackLayout`), and over them at the accessibility type sizes
  (`typeSize.isAccessibilitySize`: a `VStackLayout`), where a column beside a fixed circle would hold two words a
  line; one `AnyLayout`, so the card keeps its views across the change.
- `[lily/Features/Coaches/Views/CoachCard.swift:CoachCard.nextFree]`: the accent is on the glyph
  (`DesignTokens.Symbols.game` in `Color.lilyAccent`) and the line beside it is in `Color.lilyInk`; the distance
  is `.secondary` and draws only when given. `facts` is a `ViewThatFits(in: .horizontal)`: the two on one line,
  or the distance under the next free start where they do not fit.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body]`: the tap calls
  `viewModel.filterPanelOpened()` before it presents the sheet. The glyph is `DesignTokens.Symbols.filterActive`
  while `viewModel.filter.isActive` and `Symbols.filter` otherwise, and the same fact is the button's
  `accessibilityValue` (`AppBranding.Events.Filter.activeValue` / `inactiveValue`), the only cue VoiceOver gets.
  The sheet wears the plain `lilyFormSheet()` and mounts `.errorPopup(errorCenter)` itself: a sport picked in it
  reloads the list from the root's task, and the root's popup would be drawn behind the sheet.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: every change applies at once through
  `viewModel.updateFilter`; the submit only closes the sheet (`onDone`). The submit reads
  `Copy.show(viewModel.visibleCoaches.count)`, and `Copy.showPending`, which promises no number, while
  `viewModel.awaitsAnswerForSport`. Reset shows only while `viewModel.filter.isActive` and runs
  `viewModel.clearFilter()`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.form]` (2026-12-07, slice Y5): the submit
  stands in exactly one place, by the private `submitsInForm` (`typeSize.isAccessibilitySize ||
  layoutMode.isRegular`). While it is false (a compact width below the accessibility type sizes) the submit is
  pinned under the form (`pinnedSubmit` in
  the screen's `.safeAreaInset(edge: .bottom)`, in the screen's margins and a `readableColumn()`), and the three
  sliders share one section so the whole form shows above it at rest. At the accessibility type sizes
  (`typeSize.isAccessibilitySize`) the form is taller than the screen and a pinned submit would stand over its
  rows: the inset is empty and the same button is the form's last row, a section of its own without row insets
  or a row background, so it scrolls with the form. Since 2026-12-08 (slice Y6b) the same holds on a regular
  width (`layoutMode.isRegular`, the window's size class, never the device) at every type size: the form sheet
  there is shorter than the form, and the pinned submit stood over the weekday chips. A compact width draws as
  before. The button, its title and its identifier
  (`coachFilterSubmit`) are the same in both places
  [`lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.submit`,
  `lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.pinnedSubmit`].
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.dayChips]` (2026-12-07, slice Y5): the
  weekday chips wrap without row spacing, since their hit areas keep the lines apart, and with
  `DesignTokens.Spacing.sm` between rows at the accessibility type sizes, where the type outgrows them.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.sportChips]`: one sport at a time, since
  the backend takes one `type`: the picker is handed the chosen sport as a set of one, a tap on the chosen sport
  lifts it and a tap on another replaces it; "Any sport" sets `sport = nil`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.distanceChoice]`: without
  `viewModel.userLocation` the slider is replaced by `AppBranding.Events.Filter.locationUnavailable`, since the
  criterion cannot be judged. With one, the slider runs over `AppConfig.Coaches.Filter.distanceRangeKilometers`
  in `distanceStepKilometers`; its far end stands for anywhere (`maxDistanceMeters = nil`, read as
  `Copy.anyDistance`), a stored radius beyond the range shows at the far end, and any other position is written
  in meters and read back through `Measurement.roadText()`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.priceChoice]`: the row is always drawn,
  and a slider in it is always one that moves (2026-12-07, slice Y6a; until then a list without a scale drew a
  disabled slider at rest). With a `viewModel.priceScale` the slider runs over `scale.range` in `scale.step`,
  standing on `scale.position(of: filter.maxPrice)` and writing `scale.cap(at:)`, and the row's text is the
  cap's `text`, or `Copy.anyPrice`. The scale is `CoachPriceScale.init?(coaches:currencyCode:cap:)` over the
  list, the user's currency and the cap in force ([`../Models/EGM.md`](../Models/EGM.md)): a cap in that
  currency is always on the scale, so the slider can show and move it whatever the list holds, and a list at
  one price runs from nothing up to it. Without a scale (no coach on the list is priced in the user's currency
  and no cap is set in it) there is no slider: the row is `Copy.priceUpTo` over
  `Copy.noPrices(in: viewModel.priceCurrencyCode)` ("No coach here lists prices in ...") in the caption font and
  `.secondary`, as the distance row says why without a position; the two texts are one accessibility element
  under the slider's identifier, `coachFilterPrice`.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.ratingStop]`: the rating slider counts
  stops, `0...AppConfig.Coaches.Filter.ratingFloors.count` in steps of one: stop 0 is any rating (`minRating =
  nil`, `Copy.anyRating`), stop `n` the floor at index `n - 1`; a floor the list of stops does not hold reads as
  stop 0.
- `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet.dayChips]`: multi-select through
  `CoachFilter.toggle(day:)`; "Any day" is selected while `filter.days` is empty and a tap on it empties the
  selection. The chips stand in the calendar's order (`CoachWeekdays.ordered()`), each identified by its ISO
  number.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.content]`: since 2026-12-10 the page opens on
  whatever is known of the coach. `hero` is `CoachHero(coach:)` for `viewModel.coach` (the page's own read,
  else the opener's copy, else the session's cached coach, which the view observes through the view model, so
  a coach the fetch-ahead stores while the page is open draws at once,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), else `CoachHero(intro:)` for
  `viewModel.intro` (what a booking's card knew: the name and the sports), else `nil`. With a hero the page is
  the scroll view of the hero over `sections`: the coach's sections, or while there is no coach a `LoadingSpace`
  (full width, `Spacing.xxl` above and below), or after a failed read the retry (`viewModel.loadFailed`:
  `EmptyStateView.loadFailed` with the title of `.coachesUnavailable`, the line
  `AppBranding.Groups.loadFailedMessage` and the button `AppBranding.Groups.tryAgain`; the route's own body
  names a pull to refresh the page does not have). The button runs `viewModel.retry()` in a `Task`
  (2026-12-10; `load()` before): the state goes back to `.loading`, so the retry gives way to the
  `LoadingSpace` while its read is out and comes back if it fails again, and a tap while a read is out sends
  nothing ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.retry`]. `sections` wears
  `.arrivalFade(on: viewModel.state)`
  ([Layout](../../../Core/UI/Layout/EGM.md)), so the sections fade in where they were awaited, and the hero
  wears `.animation(motion.allowsMovement ? .arrival : nil, value: viewModel.state)`
  (`lily/Core/UI/Layout/ArrivalFade.swift:Animation.arrival`, `\.motion` of
  `lily/Core/UI/Layout/MotionPreference.swift`, as the Coaching pane's slide reads it;
  a `detailMorph` until the header kept the headline's line): the headline fades into the line the header
  kept for it, on the sections' clock, so nothing under a header with a one-line headline moves when the coach
  arrives; a headline of two lines and a paused chip, which only the coach's record says, make their room on
  the same clock. Under Reduce Motion the header takes the coach's lines at once, grown where it grows, and
  the sections still fade in under it. The header is joined, not swapped. Without a hero
  (a page opened on an id alone with nothing cached) the screen is the retry in a `readableColumn()` or a
  `LoadingSpace` as before, and the whole of `content` wears `.arrivalFade(on: screenPhase)`: `viewModel.state`
  while there is no hero, `.content` from the moment there is one, so a page that opened on its header never
  cross-fades with itself and one that waited whole arrives whole
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.screenPhase`]. Until 2026-12-10 the page drew
  nothing but a `ProgressView` until `viewModel.coach` was set, which a page opened from My sessions (the id
  alone) showed as a dark screen first. The About card draws only when `coach.about` is not
  empty. The distance on the place card is `dependencies.lists.coaches.distanceText(for:)`, the position Find's
  list holds: the page asks for none of its own.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.actionBar]`: the bar's slots follow
  `DetailBarPrimary(offersAction: viewModel.booking != .none, canOpenChat: viewModel.chat != .none, canInvite:
  false)` ([Components](../../../Core/UI/Components/EGM.md)) and the bar mounts only when that is not `.none`, so
  nothing mounts on the caller's own page, for a deleted coach or before there is a coach
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Since 2026-12-10 the buttons are `barButtons` and
  `actionBar` is those under `.animation(.arrival, value: [viewModel.chat, viewModel.booking])`
  (`lily/Core/UI/Layout/ArrivalFade.swift:Animation.arrival`), keyed on what the bar draws: the bar of a coach the
  page had to wait for fades in as the sections do, a bar whose offers change when the coach as read differs
  from the copy the page opened on (a coach who paused since) fades from one to the other, and nothing
  stands in for it meanwhile, so the caller's own page gets no empty bar
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.barButtons`]. With a booking on offer the primary is `bookButton` and the
  chat, when offered, is a `lilyGlassIconButton()` circle beside it; where no booking is offered (a coach who
  paused) the chat takes the primary slot as a prominent button labelled `DetailBarPrimaryLabel(title:
  AppBranding.People.message, systemImage: DesignTokens.Symbols.chat)` and no circle is drawn. Both forms of the
  chat are `AsyncButton`s under `coachActionChat` with the accessibility label `AppBranding.People.message`,
  running `openChat`.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.bookButton]`: one identifier, `coachActionBook`,
  one label, `bookLabel`, and one accessibility label, `Page.bookSession`, for both callers. While
  `viewModel.booking == .open` it is a `NavigationLink(value: CoachScheduleDestination(coach:))`, pushed on
  whatever stack the page is on; otherwise (a guest) a `Button` that asks to sign in and pushes nothing.
  `bookLabel` is a `ViewThatFits(in: .horizontal)`: the title on one line while it fits, the
  `DesignTokens.Symbols.addEvent` glyph alone otherwise (the largest type sizes), so the capsule never wraps over
  the page; the button carries the title for VoiceOver either way. `openChat` asks a guest (`viewModel.chat ==
  .signIn`) to sign in too and calls `viewModel.message()` otherwise. `askToSignIn(for:)` logs and sets
  `isSigningIn`.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]`: the chat is pushed on the page's own
  stack through `chatDestination(item:dependencies:)`, so Back returns to the page. `.onChange(of:
  viewModel.isGone)` dismisses the page of a coach who is gone. The page has two sheets of its own, the sign-in
  and, since 2026-12-07 (slice Y5), a review's report; the review sheet is not one of them (the shell presents
  it).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.writeReview]` (2026-12-07, slice Y5): the page
  decides nothing about who may review. `writeReview` is `nil` while `viewModel.sessionToReview` is `nil` (the
  bookings store holds no booking with this coach whose `canReview` the backend set: a guest has none, and a
  reviewed session is none), and the section then draws no "Write a review"; with a session it
  calls `dependencies.reviewPrompt.open(booking)`, which raises the shell's one review sheet for that session
  ([`../State/EGM.md`](../State/EGM.md)). The page presents nothing itself, so the sheet is the same one "Rate"
  and the prompt show. After a posted review the bookings store no longer holds a session to review and the
  button goes; the page reads its coach and reviews again because the post moved the coach-changes counter (the
  page's `.task(id: dependencies.coachChanges.version)`).
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.reportAction(for:)]` (2026-12-07, slice Y5):
  answers `nil` for a review the caller may not report (`viewModel.canReport(_:)` is false: a guest, or the
  review's author), so that card has no menu; otherwise a closure that sets `reporting = .review(review)`
  (`ReportTarget.review(_:)`, [Groups Models](../../Groups/Models/EGM.md)), which presents `ReportSheet` over a
  view model titled `AppBranding.Coaches.Review.report`. `CoachReviewsView` keeps the same rule with its own
  view model's `canReport(_:)` and its own `reporting`
  [`lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.reportAction(for:)`].
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachStatsRow.body]`: a `ViewThatFits(in: .horizontal)`
  over two forms: the three stats side by side with `Divider`s between, each number over its caption (`column`),
  while that fits; one under the other, each caption with its number at the trailing edge (`row`), at the largest
  type sizes. Numbers (`.title2`, semibold, ink) and captions (the caption font, `.secondary`) are `fixedSize()`,
  so none is shrunk, cut or wrapped; no scale factor is used. `.accessibilityElement(children: .contain)` precedes
  the `coachStats` identifier, and the same holds for `coachPrices` and `coachReviews`; each stat, each offer
  row, each distribution bar and each review card is one combined element. The star of the rating is hidden from
  accessibility.
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection.row]`: a `ViewThatFits(in:
  .horizontal)`: the price at the trailing edge while the offer's name fits beside it on one line, under the
  length otherwise, so a long name or a large type size never squeezes the name into a column. The price is
  `monospacedDigit()` and `fixedSize()`.
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPlaceSection.body]`: the pin wears the symbol of the
  coach's first sport, or `DesignTokens.Symbols.pickedLocation` for a coach without one.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.body]`: a coach with reviews
  (`rating.hasReviews`) gets `CoachRatingSummary` and the cards; one without gets a single card reading
  `Find.noReviews`. The cards draw once `hasLoaded`: the reviews handed in, then, only when `seeAll` is set, a
  `ChevronLink(value: seeAll)` reading `Page.seeAllReviews(rating.count)` under `coachReviewsSeeAll`; until then
  a `LoadingSpace` stands where the cards will (a `ProgressView` until 2026-12-10). Since 2026-12-07 (slice Y6a)
  the place has a third, failed state: while not `hasLoaded` and the caller handed an `onRetry`, "Try again"
  (`coachReviewsRetry`) stands there instead and runs it, so a first page that failed does not wait for ever;
  the summary above it is the coach's own and stays. Since 2026-12-10 the three stand in one place that wears
  `.arrivalFade(on: arrival)`, a `ListState` of `.loading` (awaited), `.content` (`hasLoaded`) or `.failed` (the
  retry is out), so the cards fade in under the summary; the cards and the link are their own `VStack` at the
  section's spacing [`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.arrival`,
  `lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.cards`]. The coach's page hands `retryReviews`, which is `nil` unless `viewModel.reviewsFailed`
  (the first page failed and no read has been sent since) and otherwise reads the whole page again
  (`viewModel.retry()` in a `Task` since 2026-12-10, `load()` before: the flag clears as the read goes out, so
  the retry gives way to the `LoadingSpace` meanwhile, and a second tap sends nothing), after which the cards
  or the retry stand as the answer says
  [`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.retryReviews`]. Since 2026-12-07 (slice Y5)
  "Write a review" stands first in
  the section, over the summary or over the "no reviews" card alike, and only while the caller handed an
  `onWrite`; the section never asks whether the caller may review. Each card is given `reportAction(review)` as
  its `onReport`; the default answers `nil`, so a caller that passes none gets cards without a menu.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachRatingSummary.distribution]`: the bars run from five
  stars down (`AppConfig.Coaches.starsRange.reversed()`); a bar's filled width is `rating.share(of: stars)` of
  its track, in ink over a faint ink track, between the number of stars and that number's count (0 when the
  distribution holds no such index). The average and the distribution stand side by side, or stacked where the
  width does not hold both (`ViewThatFits`). The bars are ink, never the star colour: in this directory
  `Color.lilyStar` is read by the stats row's star and, since 2026-12-07 (slice Y5), by the review sheet's lit
  stars, and otherwise only by `RatingStars`.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.author]`: the author reads through
  `Tombstone.displayName(review.authorName, deleted: review.authorDeleted)`, and the avatar's initials are that
  name's. The header is a `ViewThatFits(in: .horizontal)` over three forms: the avatar, the name and the day with
  the stars at the trailing edge; the stars under them where that is too wide; and, at the largest type sizes,
  the day under the name as well, so nothing wraps mid-date. The card links nowhere.
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.body]` (2026-12-07, slice Y5): the
  context menu is attached only when it offers something. With an `onReport` the card wears a menu of one entry,
  Report (`AppBranding.Coaches.Review.report` with `DesignTokens.Symbols.report`, under `coachReviewReport`),
  which runs it; without one the body is the bare card, since an empty menu would still open on a long press.
  Either way the card is one combined element under `coachReview(id)`
  [`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.card`].
- `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.body]`: the next page is asked for as the
  last card appears, and only while `viewModel.canLoadMore`. The summary is `viewModel.coach.rating`: the rating
  of the coach the destination carried until, since 2026-12-07 (slice Y5), a refresh reads the coach again with
  the first page, so the average and its bars are those of the reviews listed. Since slice Y5 the list also
  starts over by itself: `.task(id: dependencies.coachChanges.version)` runs `viewModel.refreshIfStale()` on
  every appearance and on every change to anything of coaches, which refreshes only when the counter moved
  since the list was last read ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so a review posted meanwhile
  shows and a plain return to the page asks nothing. The report is the page's one sheet.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.layout]` (2026-12-07, slice Y3): below
  the accessibility type sizes the offer, the week's header and the day columns'
  head (`CoachWeekDayHeader`) stay in place and only the rows scroll, so a start far down the day still stands
  under its date. Since 2026-12-10 the head stands through every state (while the state was `.grid` alone
  before, which moved everything under it as an answer landed): it is drawn from the state's grid, else from
  `WeekGrid(span: viewModel.week)`, the week's days without a cell ([`../Models/EGM.md`](../Models/EGM.md)),
  so the days read as off until an answer holds a start on one, and it wears `.animation(.arrival, value:
  viewModel.state.phase)`
  [`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.dayHeader`,
  `lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.headGrid`]. At the accessibility type sizes the head alone would fill the screen: there the offer, the
  week's header and the week scroll together and no column head is drawn, since each day carries its own date
  (`CoachWeekDaysView`). Either scroll view is `.refreshable`, and its content ends below its last line by the
  usual room and the height of the fade the bar's foot begins with (`DesignTokens.Layout.slotBarFade`), so the
  last line can be read at full strength above the bar
  [`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.scrolling`]. `previousWeek` and
  `nextWeek` are `nil` where
  `viewModel.canShowPreviousWeek` or `canShowNextWeek` is false, which turns that arrow off.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.week]` (2026-12-07): what stands
  under the head follows `viewModel.state` ([`../Models/EGM.md`](../Models/EGM.md)); since 2026-12-10 `week`
  is `weekContent` wearing `.arrivalFade(on: viewModel.state.phase)`, so one state fades into the next where it
  stands while a grid that changes in place (a start chosen) stays the view it was
  [`lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.weekContent`]. `.loading` is a
  `LoadingSpace` (a `ProgressView` until 2026-12-10). `.grid` is the starts (`CoachWeekGridView`, or `CoachWeekDaysView` at the accessibility type
  sizes) as one container under `coachWeekGrid` (`.accessibilityElement(children: .contain)` first), then a
  `CoachGridLegend` of three items (`Schedule.free`, `Schedule.taken` and `Schedule.yourPick` in the looks
  `free`, `taken` and `chosen`) and, only while `viewModel.showsOwnZone`, the footnote
  `Schedule.zoneNote(format.zoneName)`. `.empty` is a plain `EmptyStateView` (`DesignTokens.Symbols.game`,
  `Schedule.emptyTitle`, `Schedule.emptyMessage`) with no button: the week's arrows stand over it. `.failed` is
  `EmptyStateView.loadFailed` titled `Schedule.loadFailedTitle` with the line
  `AppBranding.Groups.loadFailedMessage` and the button `AppBranding.Groups.tryAgain`, which runs
  `viewModel.reload()`.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.slot]` (2026-12-07): a `.free` cell
  is a plain-style `Button` that calls `viewModel.select(cell)`, drawn in the look `chosen` while
  `viewModel.isSelected(cell)` and `free` otherwise, with `format.cellTime(start)` as its text; VoiceOver reads
  the day and the full time (`spoken`), with the selected trait on the chosen one. A `.taken` cell is no
  button: the look `taken` as one accessibility element whose label is the spoken start and `Schedule.taken`
  joined by `AppBranding.Groups.caption`. Every other case (`closed`, and the coach's own `open`, `requested`
  and `booked`, which a slots answer never holds) draws the closed dot, hidden from accessibility. A free and a
  taken cell are identified by `coachSlot(day:time:isFree:)`: the column (0 is the week's first day), the digits
  of the row's `wireText` and whether the start can be chosen.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07): the request is
  the page's one sheet, presented by `viewModel.request` as its item (`BookingRequest.id`), so the sheet is up
  exactly while the view model holds a request: "Continue" raises it through `beginRequest()`, and it goes when
  the view model clears the request (the booking in hand, or a start the grid no longer offers) or when it is
  swiped away. The page mounts no popup of its own: a failed read is drawn by the root's mount, and while the
  sheet is up by the sheet's.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07, slice Y6a): the
  page closes itself when nothing can be asked of the coach any more. `.onChange(of: viewModel.isClosed)` calls
  `dismiss()` once `CoachScheduleViewModel.isClosed` is set
  (`lily/Features/Coaches/ViewModels/CoachScheduleViewModel.swift:isClosed`,
  [`../ViewModels/EGM.md`](../ViewModels/EGM.md)): the coach read again turned out paused (no longer `listed`),
  which closes the page silently, for the coach's page behind to say why (its "paused" chip and no booking), or
  gone (`COACH_NOT_FOUND`), which closes it with one popup. The view model drops the choice and the request
  with it, so a request sheet that is up goes down too, and reads nothing again. The view decides nothing: it
  only pops.
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekHeader.arrow]` (2026-12-07): each arrow is a
  glass circle in ink at the regular control size over the dark underlay (the shared
  `lilyGlassIconButton(controlSize: .regular)`), disabled where its action
  is `nil`, with its direction as the accessibility label.
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.body]` (2026-12-07): six looks, four of
  the booking page and, since slice Y4, two of the coach's own grid. `closed`
  is a small dot in faint ink in the middle of the frame. `free` is the label in ink on the app's glass
  (`lilyGlass(in:)`) in a rounded rectangle. `taken` is the label dimmed on a faint ink ground, both well under
  a free one's. `chosen` is the label in white and bold on `Color.lilyAccent`: the accent is the fill, never the
  text. The label is `.caption2` with monospaced digits and keeps a small inset from the cell's edge. Since
  2026-12-07 (slice Y6a) it is a `ViewThatFits(in: .horizontal)` over two forms: the time on one line at its own
  width (`fixedSize()`) while the column holds it; otherwise (the larger type sizes, where a seventh of the
  width no longer holds "09:30") the hour over the minutes, the label split at
  `AppBranding.Coaches.Schedule.clockSeparator`, each part on one line, which may shrink
  (`DesignTokens.Layout.slotLabelMinimumScale`) before it is cut; so a time is never cut to "09:…" (until then
  the one line shrank and was cut)
  [`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachSlotCell.text`].
  `booked` and `requested` each hand their `CoachSlotRun` to a `CoachSlotBlock`: a confirmed session's ground is
  `Color.lilyAccent` with the label in white, a waiting request's is the app's glass under an accent outline
  (`DesignTokens.Layout.slotOutline`) with the label in ink, so here too the accent is a fill or a stroke, never
  the text.
  The corner, the dot, the inset, the outline and the three opacities are tokens of
  `lily/Config/DesignTokens+Coaches.swift`
  ([`../../../Config/EGM.md`](../../../Config/EGM.md)).
- `[lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotRun.init(start:from:to:step:)]` (2026-12-07, slice
  Y4): a half hour that begins after the booking's start is `.rest`; the one at (or before) the start is
  `.first(span:)`, the span being the booking's length in steps, rounded up and never under one, so a session
  that ends inside a half hour takes it whole, as its hold does. `blockHeight(cellHeight:)` is the span's cells
  and the gaps between them (`DesignTokens.Layout.slotGap`), and zero for `.rest`. `CoachSlotBlock` draws only
  for `.first`: the caller's ground in the cell's rounded rectangle at the cell's width and the block's whole
  height, the label (`.caption2`, bold, one line, the grid's minimum scale and inset) in its middle; it reads
  its cell's size through a `GeometryReader` and so overflows down over the cells after it, which draw nothing
  of their own. The whole cell takes the touch (`contentShape(.rect)`), also where the block is another cell's
  [`lily/Features/Coaches/Views/CoachSlotRun.swift:CoachSlotBlock.body`].
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekGridView.body]` (2026-12-07): the grid draws
  only rows that hold something: one row per time of day in `grid.rows` (the times that hold a cell on any of
  the seven days; on the coach's own grid also the editor's rows, [`../Models/EGM.md`](../Models/EGM.md)), the
  seven days' cells at one height (`DesignTokens.Layout.slotRowHeight`, scaled with
  `.caption2`) and one gap (`DesignTokens.Layout.slotGap`). Since 2026-12-07 (slice Y6a) the lines are
  `grid.lines(within: editorRange)` (`lily/Features/Coaches/Models/WeekGrid.swift:lines`): wherever a row is
  more than one step (`grid.stepMinutes`) after the row before it, a `.gap` line stands between them, drawn as
  one `CoachGridGap` that names the skipped hours, so a jump in the times at the rows' edge is seen and read
  (until then such a row only got extra room above, the token `slotRowBreak`, which is gone). Without an
  `editorRange` (the booking page) there is no mark before the first row or after the last; with one (the
  coach's own grid) the hours of the range before the first row and after the last are gaps too. A start past
  the booking horizon is no cell at all: the booking page's grid is built by `WeekGrid.init(slots:span:horizon:)`,
  which leaves such starts out (drawn as taken they made the coach look booked out), so a row that held
  nothing else is not drawn and a day that held nothing else reads as off in the head. `axis`
  writes the row's time (`format.rowTime(row, on: grid.span.first)`) on the full hours and on a time off the
  half-hour grid; the half hours between stay bare, since their cells say the time. The axis is hidden from
  accessibility. What stands in a cell is the caller's: the view hands each `WeekGrid.Cell` with its day and
  row to `cell` and only frames the result. `CoachWeekDayHeader` leaves the same scaled axis width
  (`slotAxisWidth`) clear before its columns, so its columns stand over the grid's. On a grid that only shows
  what can be booked (no `onReset`) the date of a day without a single cell is `.secondary`, any other ink; on
  the coach's own grid every day can be given hours, so every date is ink
  (`[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.dateStyle(ofDay:)]`). The weekday
  and the date each keep to one line and may shrink (`slotLabelMinimumScale`) before they are cut, and a column
  that is no menu is one combined element
  [`lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.body`].
- `[lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap.body]` (2026-12-07, slice Y6a): the mark names
  the hours it stands for, from the first skipped time to the end of the last (`format.hours(from:
  range.lowerBound, to: range.upperBound.adding(minutes: stepMinutes))`, "13:30 – 16:00"), in `.caption2` and
  `.secondary` with monospaced digits, on one line at its own width, between two dashed lines in faint ink
  (`DesignTokens.Opacity.slotGapLine`, `DesignTokens.Layout.slotGapLine` and `slotGapDash`) that fill the row;
  the `DesignTokens.Symbols.gridGap` glyph stands in the axis' width, under the rows' times. Without `onExpand`
  (the booking page, where nothing is to be opened) the mark is no control, at least
  `DesignTokens.Layout.slotGapMark` tall and hidden from accessibility. With `onExpand` (the coach's own grid)
  it is a plain-style `Button` whose whole rectangle takes the touch, at least `DesignTokens.Layout.controlHeight`
  tall, with `DesignTokens.Symbols.expandRows` before the hours, the accessibility label
  `AppBranding.Coaches.Hours.showHours(hours)` ("Show ...") and the identifier `coachHoursGap(_:)` of the first
  skipped time; `CoachWeekGridView` hands it `onExpand` with the mark's own range
  [`lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap.mark`].
- `[lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.column]` (2026-12-07, slice Y4):
  without `onReset` (the booking page) a column is its label alone and keeps no room for a mark. With `onReset`
  (the coach's own grid) every column keeps the room of a dot (`DesignTokens.Layout.slotDayMark`) under its
  date, filled with `Color.lilyAccent` only where `isMarked(index)` and hidden from accessibility: the accent is
  the mark, the date stays ink. A marked column is a plain-style `Menu` whose one entry
  (`AppBranding.Coaches.ScheduleEditor.resetDay` with `DesignTokens.Symbols.resetDay`, under `coachDayReset`)
  calls `onReset(index)` and stands in a section titled with the day (`format.day`), since the menu may cover
  the date it was opened from; its accessibility label is the day (`format.day`) and `ScheduleEditor.changedDay`
  joined by `AppBranding.Groups.caption`. An unmarked column is no control. Both forms carry `coachDay(index)`
  [`lily/Features/Coaches/Views/CoachWeekDayHeader.swift:CoachWeekDayHeader.label`].
- `[lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachWeekDaysView.body]` (2026-12-07): the form for the
  accessibility type sizes, where seven columns leave a time no room. Only a day that holds a cell is drawn,
  under its date as a header; of its cells only those that are not `.closed`, each in a chip-sized frame
  (`DesignTokens.Layout.slotChipSize`, scaled with `.caption2`), wrapping in a `FlowLayout`. The cells come
  from the same `cell` closure, so they wear the same looks and identifiers as the grid's.
  `CoachGridLegend` hides its swatches from accessibility and words each look in the caption font, `.secondary`
  [`lily/Features/Coaches/Views/CoachWeekGridView.swift:CoachGridLegend.body`].
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.bar]` (2026-12-07): "Continue" is
  disabled until a start is chosen (`start == nil`); the session's two lines draw only with both a start and an
  end. Below the accessibility type sizes the bar is a `DetailActionBar` with the session at its own width
  (`fixedSize()`) beside the button; at those sizes the session stands over the button, in the same margins and
  a `readableColumn()`, where the two would squeeze each other side by side.
- `[lily/Features/Coaches/Views/CoachScheduleBar.swift:CoachScheduleBar.foot]` (2026-12-07): the grid scrolls
  under the bar, so the bar stands on a dark foot that the rows fade into: a gradient from clear to black that
  begins `DesignTokens.Layout.slotBarFade` above the bar's top edge, then plain black down to the screen's
  bottom edge (it ignores the bottom safe area). The foot is opaque black, not a tint: a bright cell would show
  through anything less. It takes no touches and is hidden from accessibility.
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl.isChosen]` (2026-12-07): the entry of
  the selected offer is ticked. Ticking another calls `onChoose` with its id; unticking the chosen one does
  nothing, so an offer is always chosen. A coach with one offer gets no menu and no chevron. The chevron is
  hidden from accessibility, and `.accessibilityElement(children: .combine)` precedes the control's identifier
  in both forms.
- `[lily/Features/Coaches/Views/CoachOfferControl.swift:CoachOfferControl.terms]` (2026-12-07): the selected
  offer's name (`LilyTheme.Fonts.itemTitle`, ink) over what it comes to (`.subheadline`, `.secondary`), a
  `ViewThatFits(in: .horizontal)`: `termsText`, the length and the price joined, on one line while it fits; the
  length and the price under each other otherwise, so a line never begins with the dot that joins them. The
  menu's entries always read `termsText`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.summary]` (2026-12-07): four lines,
  each a `Label` with its glyph: the coach's `shownName` and the offer's name joined by
  `AppBranding.Groups.caption`; `format.session(from: request.startsAt, to: end)`, where `end` is the start
  plus the offer's minutes; `coach.locationName`; and the price, `offer.priceText` for a free offer and
  `Request.paidOnTheSpot(offer.priceText)` for any other. The offer is the coach's offer of `request.offerID`;
  were the coach to hold none of that id, the name and the price line would be left out and the session would
  end as it starts. `.accessibilityElement(children: .contain)` precedes `coachRequestSummary`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.note]` (2026-12-07): the field says
  what it is for in its placeholder (`Request.notePlaceholder`). At the accessibility type sizes a placeholder
  is cut, so the words stand over the field as text hidden from accessibility and the field has no placeholder;
  the field's accessibility label is the same words either way. `ValidationHint(AppBranding.Forms.tooLong(limit:
  AppConfig.Coaches.noteMaxLength))` shows under the field while `viewModel.isNoteTooLong`.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.submitAction]` (2026-12-07): `nil`
  while the note is over its limit, which disables the `AsyncButton`; otherwise `viewModel.submitRequest()`. The
  button stays as it is while the request is out and the view model drops a second tap. The sheet never closes
  itself after a submit: the view model clears the request. Cancel calls `dismiss()` and is disabled while
  `viewModel.isRequesting`; the swipe is locked for the same time and the popup is mounted on the sheet
  (`lilyFormSheet(errorCenter:lockedWhile:)`), so a refusal is drawn over it. The detents are medium and large
  (half is room enough for the summary and the button), and large alone at the accessibility type sizes and,
  since 2026-12-08 (slice Y6b), on a regular width (`typeSize.isAccessibilitySize || layoutMode.isRegular`, the
  window's size class, never the device): the form sheet there is shorter than a phone's screen, and its
  `.medium` cut the line under the button ("... approves each request before it is booked."). A compact width
  draws as before
  [`lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.body`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.body]` (2026-12-07): a guest, and anyone
  not signed in, gets the sign-in prompt in the agenda's place. A signed-in caller gets what
  `viewModel.state` says, one state fading into the next (`.arrivalFade(on: viewModel.state)`, 2026-12-10):
  `.loading` a `LoadingSpace` (a `ProgressView` until 2026-12-10); `.failed` `EmptyStateView.loadFailed` with
  the title and
  body of `ErrorMessageMapper.message(for: .bookingsUnavailable)`, the bookings route's fallback copy whatever
  error the popup named, and no button (the retry is the root's pull to refresh); `.empty` an empty state
  (`Sessions.emptyTitle`, `Sessions.emptyMessage`) whose action (`Sessions.findCoach`) shows Find by setting
  `dependencies.navigation.coachesSegment = .find`; `.content` the agenda. A section draws only while it holds
  a booking, and `.accessibilityElement(children: .contain)` precedes its identifier
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.content`]. The sections are the four lists
  of `viewModel.agenda` (`SessionsAgenda`, [`../Models/EGM.md`](../Models/EGM.md)), in this order: `waiting`,
  `upcoming`, `calledOff` and `past`. "Called off" (2026-12-07, slice Y6a) holds the declined and cancelled
  bookings whose start is still ahead, the nearest first: they will not take place, and a date next week is
  not past, where they stood until then. Its cards are those of any booking that is over (`actions(for:)`): the
  mark of how it stands, here the declined or the cancelled status' name, and no cancel; once the start has
  passed the booking is among the past ones
  [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda`].
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.actions(for:)]` (2026-12-07): what a card
  offers under its lines, judged at `viewModel.moment`. A booking that is over (`Booking.isOver(now:)`) gets a
  `SessionActionRow` with how it stands (`SessionMark(text: booking.standing(now:))`) and, only while
  `booking.canReview`, "Rate": since 2026-12-07 (slice Y5) a `Button` that calls
  `dependencies.reviewPrompt.open(booking)` (before, a `NavigationLink(value: SessionReviewDestination(booking:))`
  to a placeholder page), labelled
  `Sessions.rate` with `DesignTokens.Symbols.starEmpty`, a fitted `lilyGlassButton` in ink under
  `sessionRate(id)`. It pushes nothing and presents nothing itself: the shell's one review sheet comes up for
  that session, asked about by the prompt before or not and asked about from then on (since 2026-12-08), and a
  tap while the sheet is already up is dropped by `ReviewPrompt.open` ([`../State/EGM.md`](../State/EGM.md)). The button goes once the booking held by the store
  is no longer `canReview` (a posted review). A booking whose stored status is `.approved` gets its mark
  (`BookingStatus.displayName`
  with the tick) and, only while `booking.canCancel(now:)`, the cancel titled `Sessions.cancelSession`, so a
  session that has started offers none. Any other, a request still waiting, gets the cancel titled
  `Sessions.cancelRequest` alone.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.cancelButton]` (2026-12-07): an
  `AsyncButton` that calls `viewModel.askToCancel(booking)`, a `lilyTextButton` in the caption font under
  `sessionCancel(id)`. It stays as it is while a cancel is out: the view asks `Booking.canCancel(now:)`, never
  `viewModel.canCancel(_:)`, so nothing on screen follows `viewModel.cancelling`; the view model drops a second
  cancel. The confirmation of a confirmed session's cancel is the app's centred alert over
  `viewModel.confirmation`: titled `Sessions.cancelTitle` with the message `Sessions.cancelMessage`, the
  destructive `Sessions.cancelSession`, which runs `viewModel.cancel(booking)`, and `Sessions.keepSession` in the
  cancel role, which sends nothing. The alert is attached to the agenda, so it exists only while there is
  content [`lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.agenda`]. Since 2026-12-10 the
  agenda also runs `viewModel.preloadCoaches()` when it appears and whenever the agenda changes
  (`.onChange(of: agenda, initial: true)`), which offers the cards' coaches to the fetch-ahead
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionCard.body]` (2026-12-07): the link is the header
  alone, plain-styled, its whole rectangle the hit area, and the actions are its siblings under it, so a tap on
  an action never opens the coach. The link pushes `CoachDestination(booking: booking)` (2026-12-10; `CoachDestination(id:
  booking.coachId)` before): no preview, since a booking holds no coach, but the booking's name and sports of
  the coach as the destination's `intro` ([`../Models/EGM.md`](../Models/EGM.md)), which the page draws its
  header from when the session's cache holds no copy either. It is disabled for a booking whose coach's account
  is gone (`booking.isCoachDeleted`). Since 2026-12-08 (slice Y7) the lines under the coach's name are the shared
  `SessionFacts` with the place (`showsPlace: true`), so the card says what was booked before when and where:
  the offer with its length and price (`booking.offerLine`, [`../Models/EGM.md`](../Models/EGM.md)), which
  tells two sessions with one coach on one day apart; until then the card drew the time and the place alone.
  The time is `SessionTimeFormat().session(from:to:relativeTo: moment)`, in the
  app's language and the device's zone, with "Today", "Tomorrow" and "Yesterday" by name. The initials stand
  beside the lines, and over them at the accessibility type sizes; the actions are inset to stand under the
  lines, not under the initials, and lose the inset at those sizes. Since 2026-12-07 (slice Y6a) the card does
  not pad the actions itself: it hands the inset down as `\.sessionActionsInset` (`actionsInset`: the avatar's
  width, `DesignTokens.Layout.avatarMedium`, and the gap beside it, `DesignTokens.Spacing.md`; 0 at the
  accessibility type sizes), and the row decides whether it can afford it (the next entry)
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.actionsInset`].
  `.accessibilityElement(children: .contain)`
  precedes `sessionRow(id)`, and the link is one combined element under `sessionOpen(id)`, whose label so
  carries the offer too
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionCard.header`,
  `lily/Features/Coaches/Views/SessionCard.swift:SessionCard.lines`].
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionFacts.body]` (2026-12-08, slice Y7; as
  `CoachingSessionFacts` in `CoachingCards.swift` since 2026-12-07, slice Y4): what a booking is about, the
  same on the booker's card and on the coach's two: the offer line, then the day with the hours worded against
  `moment` in the `format` it is handed (every card passes a `SessionTimeFormat()` of its own, the coach's
  cards the one their other lines are worded with), then the place only where the card has room for it:
  `SessionCard` and `CoachingRequestCard` pass
  `showsPlace: true`, `CoachingSessionCard` `false`. The three are `.iconColumn` labels, so their text starts on
  one line whatever the glyph's width, in `.subheadline` and `.secondary`, leading-aligned when they wrap.
- `[lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.body]` (2026-12-07): a `ViewThatFits(in:
  .horizontal)` over three forms since slice Y6a (two until then), the first that fits: the mark at the
  leading edge and the action at the trailing edge on one line, inset by `\.sessionActionsInset` so the row
  stands under the card's lines; the same line at the card's whole width, without the inset, where the two do
  not fit side by side beside the initials (a longer language: "Отменить занятие" dropped under its chip); and
  only then the two under each other, inset again. Without an inset in the environment (0, the default) the
  first two forms are the same line [`lily/Features/Coaches/Views/SessionCard.swift:SessionActionRow.row`].
  `SessionMark` is the word in `.secondary` as a `lilyChip()` at its own width;
  for a confirmed session the tick (`DesignTokens.Symbols.chosen`) before it wears `Color.lilyAccent` and is
  hidden from accessibility: the accent is on the mark, never on the text
  [`lily/Features/Coaches/Views/SessionCard.swift:SessionMark.body`].
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.body]` (2026-12-07, slice Y4): the flow
  owns no chrome of its own. The stack over `model.path`, the discard question behind Cancel, the locks while
  the save is out, the popup and the one aurora are `WizardShell`'s
  ([Create Views](../../Create/Views/EGM.md)); this view maps each path entry to its page and reports every
  change of `model.editor.draft` to `model.noteDraftChanged()`, which is how the flow learns that it is dirty.
  `model.prepare()` runs in the view's task, so the first step is editable while the position is still asked
  for. Since 2026-12-08 (slice Y7) the same task fills the name field from the profile, which is a change of
  the draft the view reports like any other; the model does not count it as the user's
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.page(for:onCancel:)]` (2026-12-07, slice
  Y4): exhaustive over `CoachWizardStep`: the five steps of the walk to their pages, `.offer(id:)` to
  `CoachOfferEditorPage`, `.rule(index:)` to `CoachRuleEditorPage` and `.map` to `WizardMapPage(draft:
  $editor.draft)` (`lily/Features/Create/Views/CreationWizardView.swift:WizardMapPage`). The editors and the map
  are path entries of the flow's own stack, not sheets and not destinations of the Coaches stack. Inside the
  flow nothing is sent by an editor: both pages are built over the flow's editor with `standsInWizard: true`
  (`CoachOfferEditorPage(editor:offerID:standsInWizard:typed:onTyped:)`,
  `CoachRuleEditorPage(editor:index:standsInWizard:typed:onTyped:)`),
  and for someone who is no coach yet `apply` only changes the draft
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the page leaves at once and the list behind it shows
  the edit. What is typed on a pushed editor is the model's to keep (2026-12-08, slice Y6b): a width change
  re-hosts the flow (cover to sheet or back, `wizardPresenter`) and makes the page again, so each editor is
  given `typed: model.typedOffer(on: step)` or `model.typedRule(on: step)` and reports every change through
  `onTyped` to `model.keep(_:on:)`; the model keeps it only while that entry stands on the path
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The steps' own fields need none of this: they are bound to
  `model.editor.draft`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.init(editor:offerID:standsInWizard:typed:onTyped:)]`
  (2026-12-07, slice Y4): the one way a page is built over a `CoachProfileEditor`, in the flow and behind the
  dashboard alike. The offer's page is given `editor.offerDraft(id:)`, `isNew: offerID == nil`, `canDelete:
  editor.draft.canRemoveOffer` (the last offer cannot be deleted) and, as its `refusal`, `editor.refusal`
  worded by `AppBranding.Coaches.Become.message(for:)`; its `save` and `delete` go through `editor.apply` with
  `CoachDraft.put(_:)` and `removeOffer(id:)`. The rule's is given `editor.ruleDraft(at:)` and `isNew: index
  == nil`, and goes through `put(_:at:)` and `removeRule(at:)`
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.init(editor:index:standsInWizard:typed:onTyped:)`].
  A new coach's editor never sets `refusal`, so the flow's pages show none. `typed` and `onTyped` default to
  `nil` and only the flow passes them (2026-12-08, slice Y6b): `typed` is what an earlier instance of the page
  held, which the page's `@State draft` starts from, while `opened`, what Save compares against, stays the
  editor's draft, so a page made again with a change typed on an offer or a rule that is already listed still
  has something to save; the page
  calls `onTyped` on every change of its draft (`.onChange(of: draft)`). The dashboard's editors pass neither
  (`CoachingOfferEditor`, `CoachingRuleEditor`).
- `[lily/Features/Coaches/Views/CoachWizardPages.swift:CoachSportsPage.body]` (2026-12-07, slice Y4): every
  step's title, caption, submit title and submit identifier are the step's (`CoachWizardStep: WizardStep`,
  [`../Models/EGM.md`](../Models/EGM.md)), and Next, the submit on the last step and the hint that names an
  earlier step that still blocks are the scaffold's; a page adds its fields and, last, the first live issue its
  step owns (`wizard.blockingMessage(on:)`, nothing while the step is clean). Every step of this flow ends
  above the bar's button and fades out into it (`fadesIntoBar: true`, all five since 2026-12-07, slice Y6a)
  instead of scrolling on under the button: the honeycomb as on the interests page, and a page with a field so
  that the button, lifted by the keyboard, never stands over the row under the field; no other flow passes the
  option. The bar is the shared chrome's as it stands for every flow: Cancel at the leading edge
  (`lily/Features/Create/Views/WizardStepScaffold.swift:WizardCancelItem`, `.cancellationAction`; slice Y6a had
  moved it to the trailing edge, slice Y6b put it back) and the kind's title (`wizardKindTitle`,
  `AppBranding.Coaches.Find.becomeTitle`) in the principal place, so from the second step on, where Back stands
  beside Cancel, that title is off centre, exactly as in the creation flows. The sports are the interests
  picker's bubbles, a tap going to `CoachDraft.toggle(_:)`, which lets a chosen sport go and takes another only
  while there is room. The about step focuses a field when it appears: since 2026-12-08 (slice Y7) the name
  while the draft has none (`trimmedDisplayName.isEmpty`), else the headline (always the headline until then);
  it drops the focus whenever
  `wizard.path` changes, so a pop-return never re-presents the keyboard over the bar. Since slice Y7 the about
  step's last line is the page's hint only while the name has no issue (`editor.draft.nameIssues.isEmpty`): a
  name issue is said once, by the line right under the name field (`CoachAboutFields`, the next entry), and
  the page's hint then says what the headline or the text still needs. The page has no rule of its own for a
  flow the backend sent back to it for want of a name ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)): the
  path's change drops the focus as on every pop-return, and the emptied field's line asks for the name
  [`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage.body`]. The offers step hands
  `draft.offers` and `draft.canAddOffer` to the list, the hours step `draft.weeklyHours` and `draft.canAddRule`;
  the place step's map row pushes `CoachWizardStep.map` and reads `draft.placeChosen` and whether the draft has
  a coordinate.
- `[lily/Features/Coaches/Views/CoachProfileFields.swift:CoachAboutFields.body]` (2026-12-07, slice Y4): the
  fields the flow's step and the coach profile page share: three since 2026-12-08 (slice Y7), two until then.
  The caller owns the focus, since a wizard step
  scrolls its focused field into view; each field carries its `Field` as its `.id`, the scroll anchor. The
  headline and the text capitalise sentences; the about field is marked optional. The name (slice Y7) is the
  account's display name, typed as on the profile's own page (capitalised by word, the system's name content
  type, no autocorrection) into `draft.displayName`, which never travels with the coach: the editor writes it
  through the profile's rename before it saves ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). One line
  stands right under the field, because the page's own hint, under its last field, is behind the keyboard while
  the name is typed: the first of `draft.nameIssues` worded by `AppBranding.Coaches.Become.message(for:)`
  (`.nameMissing` "Enter your name", `.nameIsPlaceholder` the profile card's nudge
  `AppBranding.DisplayName.defaultSubtitle`, `.nameTooLong` the profile's `DisplayName.tooLong(limit:)`) as a
  `WizardIssueHint`, or, for a name with no issue, where the name shows (`AppBranding.DisplayName.footer`).
  The view judges the draft it is bound to and nothing else: an empty field says so at once, before anything
  was typed. `CoachPlaceFields` picks the place as an event's
  is picked: `PlaceNameField` asks `editor.placeSuggestions(for:)` for `editor.draft.placeSuggestionQuery` and
  fills `suggestions`, which draw in one card right under the field only while there are any; a tapped
  suggestion goes to `editor.draft.apply(_:)` and empties the list. The detail line is marked optional. What
  the pick-on-map row pushes is the caller's, since each stack takes its own values
  [`lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields.body`].
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachEditorGround.body]` (2026-12-07, slice Y4): the
  ground of a page that is pushed on either stack. In the flow (`standsInWizard`) the content stays transparent
  (`containerBackground(Color.clear, for: .navigation)`) over the shell's one aurora; on the Coaches stack it is
  a `ContentScreen` of its own, tinted `Color.lilyAccent`, wearing `.hidesTabBarOnCompact()`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList.body]` (2026-12-07, slice Y4): the rows
  are the offers in their stored order, each pushing `route(offer.id)`; the way to add one pushes `route(nil)`
  and draws only while `canAdd`, the line `Offers.limit` standing in its place otherwise. The list knows no
  stack: the flow's step passes `CoachWizardStep.offer(id:)`, the Offers page `CoachOfferRoute(offerID:)`.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.body]` (2026-12-07, slice Y4): the
  page edits a `CoachOfferDraft` of its own and hands over a finished `CoachOffer`; it knows neither the coach
  nor the store. Save (titled `AppBranding.GroupChats.add` for a new offer, `AppBranding.Events.Edit.save`
  otherwise) is enabled only while `draft.offer != nil`, the draft without an issue, and, for a stored offer,
  only once the draft differs from the one the page opened with (`draft != opened`): a stored offer has nothing
  to save until something changed. It is the app's toolbar text action (`ToolbarSubmitButton`, ink on the
  bar's own capsule; since 2026-12-07, slice Y6a), in this editor, the rule's and the coach profile page alike,
  never a prominent button, which the bar redraws in the accent with a dark label. The slider runs over
  `AppConfig.Coaches.offerMinutesRange` in `offerMinutesStep` and the length it stands on is spelled beside it
  as every card and page words an offer's length (`CoachOffer.lengthText(minutes:)`).
  An empty or zero price is a free offer (`CoachOfferDraft.isFree`); the currency is picked in the field's
  inline menu, bound to `draft.currencyCode`. The hint under the fields is the
  draft's first issue (`Offers.message(for:)`), else the caller's `refusal`. A new offer has no delete. A
  stored one has the delete where the caller lets it go (`canDelete`) and, on a coach's only offer, the line
  `Offers.lastOffer` where the delete would stand
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.deletion`]. A new offer's name is
  focused on appearance.
- `[lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.submit]` (2026-12-07, slice Y4):
  single flight over `isBusy`: a second tap while a save or a delete is out is dropped, and the back button is
  hidden for that time (`navigationBarBackButtonHidden(isBusy)`). The page dismisses itself only when the
  caller's `save` (or `delete`) answers true, so a refused or failed write keeps the page and what was typed
  [`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.remove`]. `CoachRuleEditorPage` keeps
  the same two rules [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.submit`,
  `lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.remove`].
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRulesList.body]` (2026-12-07, slice Y4): one row per
  rule in the list's order, identified by its index (`coachRuleRow(index)`) and pushing `route(index)`; without
  a rule the line `Hours.none` stands over the way to add one. "Add hours" pushes `route(nil)` and draws only
  while `canAdd`, the line `Hours.limit` otherwise. `.accessibilityElement(children: .contain)` precedes
  `coachRules`. The flow's step passes `CoachWizardStep.rule(index:)`, the coach's schedule
  `CoachRuleRoute(index:)`.
- `[lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.body]` (2026-12-07, slice Y4): the
  page edits a `HoursRuleDraft` and hands over a finished `WeeklyHours`. The weekday chips stand in the
  calendar's order, multi-select through `draft.toggle(day:)`. The start's menu offers `HoursRuleDraft.starts`
  and writes through `draft.setStart(_:)`, so a start moved to or past the end takes the end along; the end's
  menu offers `draft.ends`, the half hours after the start. Save is enabled only while `draft.rule != nil` and,
  for a stored rule, only once the draft differs from the one the page opened with (`draft != opened`); the
  hint is the draft's first issue (`Hours.message(for:)`), else the caller's `refusal`; the delete draws for
  every existing rule (`!isNew`)
  [`lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.timesCard`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.requests]` (2026-12-07, slice
  Y4): the requests section always draws. Its title is `Dashboard.requests` without a request and
  `Dashboard.requests(_:)` with the count otherwise. Under it stands what `viewModel.state` says
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.requestCards`], one phase
  fading into the next (`.arrivalFade(on: phase)`, 2026-12-10; `phase` is `viewModel.state` with `.empty`
  read as `.content`, the two drawing the same views here, so the first booking ever and the last one going
  swap nothing [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.phase`]): `.loading` a
  `LoadingSpace` (a `ProgressView` until 2026-12-10); `.failed` `EmptyStateView.loadFailed` with the title of
  `ErrorMessageMapper.message(for:
  .bookingsUnavailable)`, the line `AppBranding.Groups.loadFailedMessage` and the button
  `AppBranding.Groups.tryAgain`, which runs `viewModel.reload()`; `.empty` and `.content` the cards of
  `agenda.requests`, or, when there is none, the quiet card `Dashboard.noRequestsTitle` over
  `Dashboard.noRequestsMessage` (one combined element under `coachingNoRequests`). So a coach with confirmed
  sessions and no request reads "no requests" over the sessions.
  `.accessibilityElement(children: .contain)` precedes `coachingRequests`. Since 2026-12-10 the pane's stack
  wears `.animation(motion.allowsMovement ? .arrival : nil, value: phase)` (`\.motion`,
  [Layout](../../../Core/UI/Layout/EGM.md); a `detailMorph` on `viewModel.state` at first, a spring beside the
  requests' fade): the sessions that arrive with the first answer fade in between the requests and the
  numbers on the requests' clock, and the numbers slide down with the links on it instead of jumping. Where
  movement is off nothing is animated there: the sessions stand at once and what is under them stands lower
  at once, while the requests still fade
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.sessions]` (2026-12-07, slice
  Y4): a section of confirmed sessions draws only while it holds a booking; `.accessibilityElement(children:
  .contain)` precedes its identifier. Declining and cancelling ask first, each in the app's centred alert, not
  a sheet: the decline over `viewModel.declining` (titled `Dashboard.declineTitle`, the destructive
  `Dashboard.decline` running `viewModel.decline(_:)`, `Dashboard.keepRequest` in the cancel role), the cancel
  over `viewModel.cancelling` (titled `AppBranding.Coaches.Sessions.cancelTitle`, the destructive
  `Sessions.cancelSession` running `viewModel.cancel(_:)`, `Sessions.keepSession` in the cancel role); both
  read the message `Dashboard.answerMessage`. The decline's alert is attached to the requests section; the
  cancel's is attached once, to the pane's stack in `body`, whichever of the two sections the session stands
  in [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body`].
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.stats]` (2026-12-07, slice
  Y4): one combined element under `coachingStats` in the caption font: `Dashboard.sessionsThisWeek` of
  `agenda.sessionsThisWeek` and the coach's own rating, side by side with `AppBranding.Events.separatorGlyph`
  between them while they fit and under each other otherwise (`ViewThatFits`). The rating is the shared
  `RatingLine(average:count:)` of `viewModel.rating`, or `AppBranding.Coaches.Find.noReviews` while there is no
  average; since 2026-12-08 (slice Y7) that line is read aloud once, as the rating and then the number of
  reviews (`lily/Core/UI/Components/RatingStars.swift:RatingLine.spokenText`), where the stars and the average
  beside them each said the number. Since 2026-12-10 the count and the glyph beside it are drawn only once
  `viewModel.hasLoaded`: before the first answer (and after a first read that failed) a hidden copy keeps
  their room, neither drawn nor read aloud, so the pane never states "0 sessions this week" of bookings nobody
  read, and the rating, which is the own coach's and known, stands where it will; the count fades in under
  `.animation(.arrival, value: viewModel.hasLoaded)`, under either motion preference
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.awaited`].
  `ValidationHint(Dashboard.paused)` stands under them only while
  `viewModel.isPaused`. The three link
  rows share the `.iconColumn` label style, so their titles start on one line whatever the glyph's width
  [`lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.links`].
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard.body]` (2026-12-07, slice Y4): what a
  request says, top down: who asks and whether the coach has had them before (`booking.clientLine(format:)`),
  the offer, the session's day and hours worded against `moment`, the place, the note only when it is not blank
  (`nonBlankTrimmed`, inside `Dashboard.quoted(_:)`), and `Dashboard.asked(_:)` around `format.ago(booking.
  createdAt, relativeTo: moment)`. `.accessibilityElement(children: .contain)` precedes `coachingRequest(id)`.
  The two answers stand side by side with the chat at the trailing edge, or the chat under them where they do
  not fit (`ViewThatFits`). Approve calls `viewModel.approve(booking)` at the tap; Decline only asks
  (`viewModel.askToDecline(booking)`). The buttons stay as they are while an answer is out: the view asks
  nothing of `viewModel.busy`, the view model drops a second tap. The chat calls `viewModel.openChat(with:)`
  and is disabled for a booker whose account is gone (`booking.isBookerDeleted`)
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingRequestCard.actions`]. The conversation is no item
  push of the pane (2026-12-07, slice Y6a): the view model hands it to its `onConversation`, which the container
  wires to `AppNavigation.pushOnCoaches(ChatDestination(group:))`
  (`lily/App/AppDependencies+Coaches.swift:makeCoachingDashboardViewModel`), so the chat stands on
  `coachesPath`, where a landing on the tab's root sees a page and starts a new stack; pushed as an item it was
  invisible to the path and a landing over it lost the tab bar
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingSessionCard.body]` (2026-12-07, slice Y4): the
  mark is the stored status's name with the tick (`SessionMark(text:isConfirmed: true)`); the cancel (a
  `lilyTextButton` in the caption font titled `Sessions.cancelSession` under `coachingCancel(id)`) draws only
  while `booking.canCancel(now: moment)`, so a session that has begun offers none, and it only asks
  (`viewModel.askToCancel(booking)`). The two share the card's last row, the shared `SessionActionRow`: the
  mark at the card's leading edge and the cancel at its trailing edge, or under each other where they do not
  fit. This card sets no `sessionActionsInset` (`SessionCard` alone does), so the row's inset form and its
  full-width form are one here. `.accessibilityElement(children: .contain)` precedes
  `coachingSession(id)`.
- `[lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader.body]` (2026-12-07, slice Y4): the
  whole header is one plain-style link to the person's profile, one combined element under
  `coachingPerson(id)`, disabled for someone whose account is gone. The name is `booking.shownBookerName` (the
  tombstone's for a deleted account) and the initials are that name's. The initials stand beside the lines,
  and over them at the accessibility type sizes, where a column beside would leave the name no width
  [`lily/Features/Coaches/Views/CoachingCards.swift:CoachingPersonHeader.layout`].
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.body]` (2026-12-07, slice Y4):
  the page reads the rules from the store (`store.coach?.weeklyHours`, none without a coach), never from the
  view model, so a rule saved in its editor shows as soon as the store holds it; "Add hours" is offered while
  the rules have room (`[WeeklyHours].hasRoom`, the rule the draft's `canAddRule` reads,
  [`../Models/EGM.md`](../Models/EGM.md)). The week's head is the lazy stack's section
  header and is pinned (`pinnedViews: [.sectionHeaders]`) at every type size, so it stays in place while the
  rows pass under it and a half hour far down the day still stands under its date. The page mounts no popup of
  its own and has no sheet: its editors are pushed on the Coaches stack.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.weekHead]` (2026-12-07, slice
  Y4): the week between its two arrows over the day columns' head, on one plate of the app's glass
  (`lilyGlass(in:)`). `previousWeek` and `nextWeek` are `nil` where `viewModel.canShowPreviousWeek` or
  `canShowNextWeek` is false, which turns that arrow off. The columns' head draws from the first frame (2026-12-10; only once the week had a grid before, so the plate
  grew and shrank with every week shown): from `viewModel.grid`, else from `WeekGrid(span: viewModel.week)`,
  the week's days without a cell, with `isMarked` answering `viewModel.isChanged(day:)` (false before the
  week answered) and `onReset` running `viewModel.resetDay(_:)` in a `Task`; it wears `.animation(.arrival,
  value: viewModel.state.phase)`, as the booking page's head does, so the marks of changed days come with the
  answer on the clock the hours under them fade in on. A reset is seen at once (2026-12-07, slice Y6a): the view model shows
  the general hours the store knows on the column's changed dates before anything is answered, so the day's
  mark and its menu go with the tap, and the week is read again behind it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `ValidationHint(ScheduleEditor.tooManyStretches)` stands
  under the columns' head, on the plate, only while `viewModel.hitStretchLimit`. The head and the grid follow
  the type size only up to
  `DesignTokens.Layout.slotGridLargestType` (`.dynamicTypeSize(...)` on each): seven columns of half hours are
  a chart, and past that size a column no longer holds a weekday or a time; everything around them follows the
  user's size.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.week]` (2026-12-07, slice Y4):
  `.loading` (and `.empty`, which this page's view model never answers) is a `LoadingSpace` (a `ProgressView`
  until 2026-12-10); the three stand in one place that wears `.arrivalFade(on: viewModel.state.phase)`, so a
  week's hours fade in under the head while a grid edited in place stays the view it was; `.grid` is the
  grid as one container under `coachHoursGrid` (`.accessibilityElement(children: .contain)` first) over the
  footnote `ScheduleEditor.bookingsFootnote`; `.failed` is `EmptyStateView.loadFailed` with the title of
  `ErrorMessageMapper.message(for: .scheduleUnavailable)`, the line `AppBranding.Groups.loadFailedMessage` and
  the button `AppBranding.Groups.tryAgain`, which runs `viewModel.reload()`. The grid is always the seven
  columns (`CoachWeekGridView`): this page has no day-by-day form. The legend over it words three looks:
  `ScheduleEditor.open` (`free`), `ScheduleEditor.booked` and `ScheduleEditor.requested`
  [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.singleDays`].
  Which rows the grid draws (2026-12-07, slice Y6a) is the grid's own rule, given to it by the view model
  (`WeekGrid.EditorRows`, [`../Models/EGM.md`](../Models/EGM.md)): the half hours that hold something (an open
  half hour, a request, a session) with `AppConfig.Coaches.scheduleEditorMargin` minutes (an hour) of closed
  rows around each, so a stretch is lengthened by a tap; for a week that holds nothing, every half hour of
  `AppConfig.Coaches.scheduleEditorRows`, so there is something to open; and the hours the coach asked to see.
  Until then the page drew every half hour of the editor's range in every week. Where the rows skip hours, and,
  within `editorRange`, before the first row and after the last, the grid draws one `CoachGridGap` that names
  the hours left out ("13:30 – 16:00"). On this page the mark is a button, since the page passes `onExpand`:
  read aloud as `AppBranding.Coaches.Hours.showHours(_:)` around those hours, identified by `coachHoursGap(_:)`
  with the first time it skips, at least as tall as a control (`DesignTokens.Layout.controlHeight`) and carrying
  `DesignTokens.Symbols.expandRows` before the hours; a tap calls `viewModel.expand(_:)`, which adds the range
  to `expandedRows`, and the grid is built again with those hours as rows of closed half hours to open
  (`lily/Features/Coaches/Views/CoachGridGap.swift:CoachGridGap`). What was expanded is the view model's, kept
  for every week it shows while the page lives and gone with the page; an empty week shows the whole range
  whatever was expanded.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.cell]` (2026-12-07, slice Y4):
  what stands in a cell of the coach's own grid. `.open` and `.closed` go to `hours`: while
  `viewModel.canToggle(day:row:)` a plain-style `Button` that calls `viewModel.tap(day:row:)`, drawn in the look
  `free` with its time when open and `closed` otherwise, its whole rectangle the hit area; one that can no
  longer change is no button: an open one is drawn in the look `taken`, a closed one as the dot, both hidden
  from accessibility. Since 2026-12-07 (slice Y6a) `canToggle` also answers false while the answer on screen is
  not current (`isCurrent`: its version is the change counter's,
  `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent`):
  a tap is computed from the week on screen, so while a read is owed (a rule was edited, a day is being reset,
  a write failed) no half hour of the week is a button, the open ones stand dim, and the buttons come back with
  the read. `.requested` is a plain-style `Button` that calls the same `tap(day:row:)`, which leads to
  the request ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); `.booked` is no button. Both draw through
  `block`: the look is given `CoachSlotRun(start:from: booking.startsAt, to: booking.endsAt)` and the label is
  the initials of `booking.shownBookerName`, so the booking's first half hour draws the whole block and the
  later ones only take the touch. `.free` and `.taken`, which a schedule answer never holds, draw the closed
  dot, hidden from accessibility [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.
  hours`, `lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.block`].
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.spoken]` (2026-12-07, slice Y4):
  VoiceOver reads a cell as the day and the time joined by `AppBranding.Coaches.Schedule.dayTimeSeparator`,
  then what stands there (`ScheduleEditor.open` or `closed`; the booker's shown name and
  `ScheduleEditor.requested` or `booked`), joined by `AppBranding.Groups.caption`; a closed cell's time is the
  grid's `instant(day:row:)`. Cells are identified by `coachHours(_:day:time:)`: the state (`open`, `closed`,
  `requested`, `booked`), the column (0 is the week's first day) and the digits of the row's `wireText`, so a
  toggled half hour changes its identifier. An open half hour carries its time (`format.cellTime(start)`) at
  every type size the grid follows
  [`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.hours`,
  `lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.identifier`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOffersView.body]` (2026-12-07, slice Y4): the
  list is the stored coach's offers (`store.coach?.offers`, none without a coach), read from the store, so an
  offer saved in its editor shows as soon as the store holds it; "Add offer" is offered while they have room
  (`[CoachOffer].hasRoom`, the rule the draft's `canAddOffer` reads, [`../Models/EGM.md`](../Models/EGM.md)).
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor.body]` (2026-12-07, slice Y4): a
  coach's edit of one offer is saved at once. The editor is made once per page from the stored coach, and the
  page is the shared one over it (`CoachOfferEditorPage(editor:offerID: route.offerID, standsInWizard:
  false)`): for a coach `editor.apply` sends the draft with the edit and answers whether it stands
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so the page leaves only when the save landed, and a
  refused edit's reason stands under the fields. `CoachingRuleEditor` does the same for a rule
  (`CoachRuleEditorPage(editor:index: route.index, standsInWizard: false)`); the week grid behind it then
  reads the hours again, since the save moved the coach-changes counter
  [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingRuleEditor.body`].
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.body]` (2026-12-07, slice Y4):
  the headline, the text, the sports, the place and whether the coach is listed and, since 2026-12-08 (slice
  Y7), the name the coach is listed under are edited in the editor's
  draft and sent together by Save, which calls `editor.save()` and is enabled while `editor.canSave ||
  editor.isSaving`: something changed, nothing is wrong and, once tapped, unchanged while the save is out. The
  back button is hidden while `editor.isSaving`. Since slice Y7 a changed name alone is something to save, the
  editor writes it through the profile's rename before the coach, and the page drops the save's outcome (`_ =
  await editor.save()`): it stays whatever the answer, a failure is the popup's, and a save the backend refuses
  for want of a name leaves a name field that still showed the stale name empty, with its line asking for one,
  which keeps Save off ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The hint under the fields is the first of
  `editor.draft.issues`, the route's own (the first of `editor.issues` until slice Y7): a name issue is said
  once, by the line under the name field, though it keeps Save off all the same, through `editor.canSave`. The
  sports are the interests picker as wrapping chips at every type size (`prefersChips: true`), a tap going to
  `CoachDraft.toggle(_:)`. The map is pushed on the Coaches stack by `isPickingSpot`
  (`navigationDestination(isPresented:)`), not by value, and writes through `editor.draft.pickSpot(_:)`. "View
  my page" draws only while the store holds a coach and pushes `CoachDestination(coach:)`: the page as anyone
  opens it, showing what is stored, not the edits here. `editor.prepare()` runs in the view's task. The page
  stays after a save [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.viewPage`,
  `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.place`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]` (2026-12-07, slice Y5):
  every destination the modifier registers leads to a built screen. The placeholder page that stood behind the
  schedule and the way into coaching until slices Y3 and Y4, and behind "Rate" until this slice, is removed with
  its last destination (`SessionReviewDestination`): the review is a sheet of the shell, not a page of a stack,
  so nothing of it is registered here.
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page]` (2026-12-08, slice
  Y7): a landing builds no page the path does not hold. `AppNavigation.showCoaches(_:)` empties `coachesPath`
  and, when pages were pushed, replaces the stack (`coachesStack`, the entry on `CoachesTab` above); SwiftUI
  then asks the new stack once for the page the old one had on top, with the path already empty. Built, that
  page was a new view with state of its own, so it made its view model and ran its task again for a screen
  that is gone a moment later: the schedule page read the first offer's current week after every request that
  landed on My sessions. So each of the six destinations is built inside a `StackPage`
  (`lily/Core/UI/Layout/StackPage.swift:StackPage`), which builds its page only while
  `StackPageRule.builds(pathHoldsPages:hasStood:)`: the path holds pages (`!navigation.coachesPath.isEmpty`,
  read in the body, so the page follows the path) or this page has appeared before (`hasStood`, set in
  `onAppear`), which keeps a page that is being popped to the root drawn while it leaves. A page asked for with
  an empty path that never stood on this stack draws nothing, and its closure is not called: no view model is
  made, no task runs, no request goes. The rule asks whether the path holds any page, not which: this is the
  one stack these destinations are registered on (`CoachesTab`), and every page it shows by value is an entry
  of `coachesPath`. The group, event and chat destinations the same root registers are not wrapped
  ([`../../Groups/Views/EGM.md`](../../Groups/Views/EGM.md)).
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-07, slice Y5): one sheet
  for the three ways to a review (the prompt, "Rate", "Write a review"); it knows none of them, only its view
  model, which the shell builds per presentation through `dependencies.makeCoachReviewViewModel(for:)`
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView.body`). It is the question first, `question`,
  `starRow` and `notNow`, and the whole form once a star is chosen: `form` draws only while
  `viewModel.isWriting`, under the stars, fading in (`.transition(.opacity)`); where "Post review" and "Not
  now" then stand is `pinsPost`'s rule, below. The sheet closes itself in one case,
  `.onChange(of: viewModel.isDone)` calling `dismiss()`: the review is posted, or the
  session can no longer be reviewed ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). "Not now" calls
  `dismiss()` and a swipe closes it too; "Not now" is disabled and the swipe locked while `viewModel.isPosting`,
  and the popup is mounted on the sheet (`lilyFormSheet(errorCenter:lockedWhile:)`), so a refused post is drawn
  over it. Any drag of the form sends the keyboard away (`.scrollDismissesKeyboard(.immediately)`): until
  2026-12-07 (slice Y6a) that was the one way to reach "Post review", which stood under the keyboard while the
  text was typed, and it still is at the accessibility type sizes, where the button is the form's last row.
  The scroll view bounces only when its content is taller than the sheet
  (`.scrollBounceBehavior(.basedOnSize)`). `.accessibilityElement(children: .contain)` precedes
  `coachReviewSheet`.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.pinsPost]` (2026-12-07, slice Y6a): once
  the form is up (`viewModel.isWriting`) and the type size is no accessibility size, "Post review" and "Not
  now" leave the scrolling column and stand on the sheet's foot, `foot`, under the scroll view, so the keyboard
  lifts the submit into view instead of covering it. While the text field is focused (`isTextFocused`) the
  foot holds the submit alone; "Not now" comes back when the focus leaves. The form's rows fade out above the
  foot instead of running on under its button: under its top fade (the next entry) the scroll view's mask is
  `BottomEdgeFade` (a plain rectangle
  without a foot), and the column carries `DesignTokens.Layout.pinnedBarFadeHeight` under its last row, so
  that row scrolls clear of the fade. The line being typed is kept in view: the field is the form's last row,
  and every change of the focus or of `viewModel.text` while the field is focused (the private `TypingMark`)
  scrolls the column to its bottom edge (`position.scrollTo(edge: .bottom)`). At the accessibility type sizes
  a foot would take the room the form needs, so there is none: "Post review" is the form's last row with "Not
  now" under it in the column, as the whole sheet was built in slice Y5. Before a star is chosen there is no
  foot either: "Not now" is the question's last row, which is what the resting height measures
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.foot`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-08, slice Y7): the form
  fades out under the sheet's grabber instead of running on beneath it. The mask's top is `SheetTopFade`:
  nothing shows in the band the grabber stands in (`DesignTokens.Layout.sheetGrabberRoom`,
  `DesignTokens.Spacing.lg`), and under it the rows fade in over `DesignTokens.Layout.sheetTopFadeHeight`
  (`Spacing.xl`); the rest of the mask is what it was, `BottomEdgeFade` with a foot and a plain rectangle
  without one, so the top fade is there at every type size and before a star is chosen too. The column's top
  padding is the two heights together, so at rest the question begins exactly where the fade ends and nothing
  of it is dimmed; only rows scrolled up past that line fade. The padding is inside the measured column, so
  the resting detent (`restDetent`, below) counts it
  [`lily/Config/DesignTokens+Layout.swift:sheetGrabberRoom`,
  `lily/Config/DesignTokens+Layout.swift:sheetTopFadeHeight`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.restDetent]` (2026-12-07, slice Y5): the
  sheet rests as tall as its question. The detents are `restDetent` and `.large`. `restDetent` is
  `.height(questionHeight)`, which starts at `DesignTokens.Layout.reviewPromptHeight` and is then the column's
  measured height (`onGeometryChange`), taken only while `!viewModel.isWriting` and above zero, so the form's
  height never becomes the resting one; at the accessibility type sizes it is `.large`, where the question
  alone fills the sheet. The selected detent is a binding over `isLarge` that reads `.large` or `restDetent`
  and writes whether the new detent is `.large`, so the detents on offer and the one selected never disagree.
  A tap on a star sets `isLarge`, which grows the sheet to the form; a drag between the detents writes it too,
  and the form stays whichever detent the sheet stands at
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.detent`].
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.starRow]` (2026-12-07, slice Y5): five
  stars over `AppConfig.Coaches.starsRange`. A star is lit while it is not above `viewModel.stars`:
  `DesignTokens.Symbols.star` in `Color.lilyStar`, otherwise `Symbols.starEmpty` in `.secondary`. A tap calls
  `viewModel.rate(star)`, as often as the caller likes, and grows the sheet. Each star is a plain-style button
  with the shared hit area (`tappableLabel()`), read aloud as `Review.stars(star)`, the chosen number carrying
  the selected trait. The five share a row of `DesignTokens.Layout.reviewStarsWidth` (or the sheet's width where
  that is less), a fifth each with no spacing, so the row is never wider than the sheet's column; the stars
  follow the type size only up to `DesignTokens.Layout.reviewStarsLargestType` (`.xxxLarge`), as far as five
  still stand side by side in that width; everything around the row follows the user's size.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.tags]` (2026-12-07, slice Y5): one
  `ChoiceChip` per `ReviewTag.known`, in that order, titled `tag.displayName`, selected while
  `viewModel.isChosen(tag)`; a tap calls `viewModel.toggle(tag)`, and how many may be chosen is the view
  model's rule, not the view's. The chips wrap in a `FlowLayout` without row spacing, since their hit areas
  keep the lines apart, and with `DesignTokens.Spacing.sm` between rows at the accessibility type sizes, where
  the type outgrows them.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.text]` (2026-12-07, slice Y5): the field
  says what it is for in its placeholder (`Review.textPlaceholder`). At the accessibility type sizes a
  placeholder is cut, so the words stand over the field as text hidden from accessibility and the field has no
  placeholder; the field's accessibility label is the same words either way. It capitalises sentences and
  grows within `DesignTokens.Layout.reviewTextLines`. `ValidationHint(AppBranding.Forms.tooLong(limit:
  AppConfig.Coaches.reviewTextMaxLength))` shows under the field while `viewModel.isTextTooLong`.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.postAction]` (2026-12-07, slice Y5):
  `nil` while the text is over its limit, which disables the `AsyncButton`; otherwise `viewModel.post()`. The
  button stays as it is while the post is out and the view model drops a second tap. Nothing can be posted
  before a star is chosen, since the button (`post`) draws only while `viewModel.isWriting`: on the foot while
  `pinsPost`, as the last row of `form` otherwise
  [`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.form`].

## Side Effects

- `[lily/Features/Coaches/Views/CoachesView.swift:CoachesView.body]`: since 2026-12-08 (slice Y7) two tasks:
  `.task(id: listKey) { await loadListIfStale() }`, which calls `coaches.loadIfStaleNearTheUser()` only while
  `AppNavigation.coachesSegment` is `.find`, and `.task(id: callerKey) { await loadCallerIfStale() }`, which
  calls `dependencies.sessionController.restore()` and then `dependencies.myBookings.loadIfStale()` and
  `dependencies.myCoach.loadIfStale()` (one task until then, `.task(id: loadKey) { await loadIfStale() }`,
  which made all four calls on every run, whichever pane showed); pull to refresh calls
  `coaches.load()` on Find, since 2026-12-07 `dependencies.myBookings.reload()` on My sessions and, since slice
  Y4, `coaching.reload()` with `dependencies.myCoach.reload()` on Coaching; the picker
  and the fallback write `AppNavigation.coachesSegment`; the scroll view reads `AppNavigation.coachesLanding`
  and, since 2026-12-07 (slice Y5), calls `AppNavigation.letTabBarMinimize()` each time the user begins to
  scroll it.
  Since slice Y4 `init` builds the Coaching pane's view model (`dependencies.makeCoachingDashboardViewModel()`),
  and the way into coaching builds a `CoachWizardModel` per presentation (`dependencies.makeCoachWizardModel()`,
  whose `init` logs the flow's beginning, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)) and presents the cover
  or the sheet; a guest's tap presents `SignInSheet` and logs `.auth` info "Sign-in asked for to become a coach"
  through `dependencies.logger`; since slice Y6a the tap of a caller who turned out to be a coach builds no
  model and writes `AppNavigation.coachesSegment` (`.coaching`); a real dismissal calls `wizardModel?.noteClosed()`
  [`lily/Features/Coaches/Views/CoachesView.swift:CoachesView.becomeCoach`].
- `[lily/Features/Coaches/Views/CoachesTab.swift:CoachesTab.body]`: an event's detail pushed on this stack is
  built with an `onChange` that calls `dependencies.eventChanges.recordChange()`. Since 2026-12-07 (slice Y5)
  the tab reads `AppNavigation.coachesStack`; a change of it discards the stack with everything built on it
  (the root, its `@State` and the tasks of its screens) and builds a new one.
- `[lily/Features/Coaches/Views/CoachFindView.swift:CoachFindView]`: writes `viewModel.query` through the search
  field; navigation by value: a card pushes `CoachDestination`; the last row pushes nothing and calls
  `onBecomeCoach` (2026-12-07, slice Y4); "Show all coaches" calls `viewModel.showEverything()`.
- `[lily/Features/Coaches/Views/CoachFilterButton.swift:CoachFilterButton.body]`: `viewModel.filterPanelOpened()`
  per tap. `[lily/Features/Coaches/Views/CoachFilterSheet.swift:CoachFilterSheet]`: every control calls
  `viewModel.updateFilter` (which stores the filter, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); Reset calls
  `viewModel.clearFilter()`. The sheet requests nothing itself: a newly picked sport changes the root's
  `ListKey` (`LoadKey` until 2026-12-08, slice Y7), whose task loads.
- `[lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body]`: `.task(id:
  dependencies.coachChanges.version) { await viewModel.load() }`, so every appearance
  and every change to anything of coaches reads the page again (until 2026-12-07, slice Y6a, the task also
  called `viewModel.recordViewed()`; the view model now records the view itself, once per screen, when the
  coach answered, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); Try again calls `viewModel.retry()` in a
  `Task`, and so does the reviews section's "Try again" (slice Y6a; both called `load()` until 2026-12-10, a
  read per tap);
  the chat buttons call `viewModel.message()`, whose `openedConversation` the view pushes; "Book a session"
  pushes `CoachScheduleDestination` by value; `dismiss()` when `isGone`. A guest's tap on either action presents
  `SignInSheet` and logs `.auth` info "Guest asked to book a session on a coach's page; showing sign-in" or
  "Guest asked to message the coach on a coach's page; showing sign-in" through `dependencies.logger`. This and
  the root's line for a guest who asks to coach are the only two log calls in this directory. Since 2026-12-07
  (slice Y5) "Write a review" calls `dependencies.reviewPrompt.open(_:)`, which sets `ReviewPrompt.presented`
  (the shell presents the sheet), logs there and, since 2026-12-08, writes the session into the caller's asked
  list; Report on a review's menu sets `reporting`, and presenting the
  sheet builds a `ReportViewModel` through `dependencies.makeReportViewModel(for:title:)`
  (`lily/App/AppDependencies+Groups.swift`), whose submit is the one report sent from this directory's screens,
  by the Groups feature's sheet and moderation repository.
- `[lily/Features/Coaches/Views/CoachPageSections.swift:CoachPlaceSection.body]`: a tap on the map leaves the app
  for Apple Maps (`EventLocationMap`, `EventLocation.openInMaps()`).
- `[lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.cards]`: "See all reviews" pushes
  `CoachReviewsDestination` by value. `[lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.body]`:
  `viewModel.loadMore()` in a `Task` from the last card's `.onAppear`; `.refreshable` calls `viewModel.refresh()`;
  since 2026-12-07 (slice Y5) `.task(id: dependencies.coachChanges.version) { await viewModel.refreshIfStale()
  }`, which reads the coach and the first page again only when the counter moved, and Report on a card's menu
  sets `reporting`, whose sheet builds a `ReportViewModel` as on the coach's page.
- `[lily/Features/Coaches/Views/CoachScheduleView.swift:CoachScheduleView.body]` (2026-12-07, slice Y3):
  `.task(id: viewModel.loadKey) { await viewModel.load() }`, so the page's appearance, another offer, another
  week and every change to anything of coaches ask for the starts on screen; pull to refresh and Try again call
  `viewModel.reload()`; a free cell calls `viewModel.select(_:)`, the offer menu `viewModel.chooseOffer(id:)`,
  the arrows `viewModel.showPreviousWeek()` and `showNextWeek()`; "Continue" calls `viewModel.beginRequest()`,
  whose `request` presents the sheet; since slice Y6a `dismiss()` when `viewModel.isClosed` (the coach paused
  or is gone), which pops the page off whatever stack it is on.
- `[lily/Features/Coaches/Views/CoachRequestSheet.swift:CoachRequestSheet.body]` (2026-12-07): the field
  writes `viewModel.note`; the submit calls `viewModel.submitRequest()`, the one booking request sent from this
  directory, through the view model and `BookingWriting` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md));
  Cancel calls `dismiss()`, and a dismissal clears `viewModel.request` through the sheet's binding. After a
  request that landed the view model's `onBooked` leaves the page for the tab's root.
- `[lily/Features/Coaches/Views/MySessionsView.swift:MySessionsView.init]` (2026-12-07): builds its view model
  through `dependencies.makeMySessionsViewModel()`. A cancel calls `viewModel.askToCancel(_:)` and the alert's
  destructive button `viewModel.cancel(_:)` in a `Task`, the one booking cancel sent from this directory; "Find
  a coach" writes `AppNavigation.coachesSegment`; navigation by value: a card pushes `CoachDestination`; since
  2026-12-07 (slice Y5) "Rate" pushes nothing and calls `dependencies.reviewPrompt.open(_:)`, which sets
  `ReviewPrompt.presented`, logs there and, since 2026-12-08, writes the session into the caller's asked list; a guest's "Sign in" presents `SignInSheet` from `GuestSignInPrompt`. The
  view loads no booking itself: the bookings are loaded by the root's task (the caller's, since 2026-12-08, slice
  Y7, which runs whichever pane shows) and reloaded by its pull to refresh. Since 2026-12-10 the agenda calls
  `viewModel.preloadCoaches()` when it appears and whenever it changes, which may start a read of a coach per
  card the session holds no coach for ([`../Implementations/EGM.md`](../Implementations/EGM.md)): the one
  request this view causes, not repeated for a coach while the cache holds them, while their read is out or
  after it failed in this session.
- `[lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body]` (2026-12-07, slice Y5): a star
  calls `viewModel.rate(_:)`, a chip `viewModel.toggle(_:)`, the field writes `viewModel.text`; "Post review"
  calls `viewModel.post()`, the one review sent from this directory, through the view model and
  `BookingWriting` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)), which reports a failure to the popup
  mounted on the sheet. "Not now" and a finished view model call `dismiss()`; the dismissal clears
  `ReviewPrompt.presented` through the shell's binding. The sheet measures its own height, since slice Y6a
  scrolls its own column to the line being typed, and writes nothing outside its view model.
- `[lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.body]` (2026-12-07, slice Y4): `.task {
  await model.prepare() }`, which asks the device's position for the new coach's spot through the editor and,
  since 2026-12-08 (slice Y7), first reads the profile when it is not known yet and fills the name field;
  `model.noteDraftChanged()` on every change of the draft; the scaffold's Next calls `model.advance(from:)`, its
  blocked-step hint `model.pop(to:)` and its last button `model.submit()`, the flow's one save (the whole
  draft through the own-coach store, [`../ViewModels/EGM.md`](../ViewModels/EGM.md)); after it the model's
  `onDone` lands the caller on the Coaching pane and the shell dismisses the flow. Since slice Y7 that save is
  up to two writes: a name the profile does not hold is written before the coach, through the profile's
  rename, and the coach only after it landed; a rename that failed is the editor's popup and the flow stays
  where it is; and when
  the backend answers that the account has no name of its own, the model pops the flow to the about step
  (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit`), whose name field the
  editor emptied, under the store's popup. Since 2026-12-07 (slice Y6a)
  that write is a create: the store reads the caller's own coach first and sends the draft only when the
  backend says there is none ([`../State/EGM.md`](../State/EGM.md)); since slice Y7 the rename waits for that
  answer too. Someone who reached the flow as a coach
  (the device had not heard of it when the flow began) is landed on the Coaching pane the same way, over the
  coach they have (the save's `.existing` outcome since 2026-12-08, slice Y7; the editor's `storedCoach`,
  removed then, before), with nothing sent, the account not renamed and no popup, and the model logs it at
  warning (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit`); when that read
  fails nothing is sent either, the save answers `.notStored` and the flow stays open under the store's
  popup. The pages write
  `model.editor.draft` through their bindings; the place field calls `editor.placeSuggestions(for:)` (the
  geocoder) as the name is typed; the offers and hours steps and the place step's map row push
  `CoachWizardStep` values on the flow's path; an editor's Save and Delete call `editor.apply`, which sends
  nothing for someone who is no coach yet, and every change typed on a pushed editor calls `model.keep(_:on:)`
  (2026-12-08, slice Y6b), which writes the model's memory and nothing else.
- `[lily/Features/Coaches/Views/CoachingDashboardView.swift:CoachingDashboardView.body]` (2026-12-07, slice Y4):
  `.task(id: dependencies.coachChanges.version) { await viewModel.loadIfStale() }`, so every appearance of the
  pane and every change to anything of coaches reads the coach's bookings again unless the view model already
  holds them for this caller and version; Try again calls `viewModel.reload()` in a `Task`. Approve calls
  `viewModel.approve(_:)`; Decline and "Cancel session" set the alert's item through `askToDecline(_:)` and
  `askToCancel(_:)`, and the alerts' destructive buttons call `viewModel.decline(_:)` and `viewModel.cancel(_:)`
  in a `Task`: the three booking writes of the coach's side, each through the view model and `BookingWriting`.
  The chat circle, there only in a build with chat (`viewModel.offersChat`), calls `viewModel.openChat(with:)`,
  which starts the direct conversation with the booker and calls the view model's `onConversation`: since
  2026-12-07 (slice Y6a) that appends `ChatDestination(group:)` to `AppNavigation.coachesPath`
  (`pushOnCoaches`); the pane itself pushes nothing for it. Navigation by value: a person's header pushes
  `UserProfileDestination`, the three rows `CoachingDestination`.
- `[lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.body]` (2026-12-07, slice Y4):
  `.task(id: viewModel.loadKey) { await viewModel.load() }`, so the page's appearance, another week and every
  change to anything of coaches (a rule saved in its editor included) ask for the week on screen; pull to
  refresh and Try again call `viewModel.reload()`; the arrows call `viewModel.showPreviousWeek()` and
  `showNextWeek()`. A tap on an open or closed half hour, and on a request, calls `viewModel.tap(day:row:)` in a
  `Task`: the first writes that date's hours through the own-coach store (only while the answer on screen is
  current, since slice Y6a), the second leads to the Coaching pane through the view model's `onOpenRequest`
  ([`../../../App/EGM.md`](../../../App/EGM.md)). "Reset day"
  calls `viewModel.resetDay(_:)` in a `Task`, which resets the column's changed dates through the store and
  reads the week again. A tap on a gap's mark calls `viewModel.expand(_:)` (2026-12-07, slice Y6a), which
  writes the view model's `expandedRows` and sends nothing. The rules' rows push `CoachRuleRoute` by value; the
  page reads `store.coach`.
- `[lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor.init]` (2026-12-07, slice Y4):
  each of the two editors and the coach profile page builds a `CoachProfileEditor` through
  `dependencies.makeCoachProfileEditor()`, once per page. An offer's and a rule's Save and Delete call
  `editor.apply`, which for a coach saves the stored coach with the edit through the own-coach store; the pages
  dismiss themselves when it landed. The coach profile page's `.task` calls `editor.prepare()`, which lets the
  store load the coach if stale and, since 2026-12-08 (slice Y7), first reads the profile when it is not known
  yet and fills the name field; its Save calls `editor.save()`, which since slice Y7 renames the account first
  when the typed name is not the one the profile holds; its name field writes `editor.draft.displayName`; its
  place field calls
  `editor.placeSuggestions(for:)`; its map row sets `isPickingSpot`, which pushes `LocationPickerView`; "View my
  page" pushes `CoachDestination` by value. The Offers page's rows push `CoachOfferRoute` by value and read
  `store.coach` [`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.body`].
- `[lily/Features/Coaches/Views/CoachDestinationsModifier.swift:View.coachDestinations]`: building a destination
  builds its view model through the container (`makeCoachPageViewModel(for:)`,
  `makeCoachReviewsViewModel(for:)`, since 2026-12-07 `makeCoachScheduleViewModel(for:)` and, since slice Y4,
  `makeCoachingScheduleViewModel()`; the editors and the coach profile page build their `CoachProfileEditor`
  themselves, as above). Since 2026-12-08 (slice Y7) a destination is built, and so its view model made and
  its task run, only for an entry `AppNavigation.coachesPath` holds: the modifier reads the path per page
  (`StackPage`), and the page a replaced stack had on top, which the new stack is asked for once, builds
  nothing and so requests nothing
  [`lily/Features/Coaches/Views/CoachDestinationsModifier.swift:CoachDestinations.page`].
- No view in the directory performs a network call, disk access or a timer of its own; all effects go through the
  view models and stores above.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root). The views hold no logic a unit test reaches; the rules
  they draw are pinned in the models' and view models' suites: `CoachFindStateTests` (which state stands under the
  search field, and who is offered which segment; in `lilyTests/Coaches/CoachPriceScaleTests.swift`),
  `CoachFactsTests` (the price line, an offer's price and length, the next free start, the weekdays' order and
  names), `CoachPriceScaleTests` (what the price slider spans), `CoachFilterTests` (the criteria),
  `CoachListFilterTests`, `CoachPageViewModelTests` (both offers per caller) and `CoachReviewsViewModelTests`,
  with `RatingStarFillTests` for the stars and, since 2026-12-08 (slice Y7),
  `RatingStarFillTests.aRatingLineIsReadAloudWithItsNumberOnce` for what a rating line says aloud
  (`lilyTests/UI/RatingStarFillTests.swift`). For booking and My sessions (2026-12-07, slice Y3):
  `CoachScheduleViewModelTests` (which state stands under the week's header, the arrows' limits, the choice, the
  zone line), `CoachScheduleRequestTests` (when the sheet is up and when it goes, the note's limit),
  `MySessionsViewModelTests` (the pane's states, the two ways a booking is cancelled), `SessionsAgendaTests`
  (the sections, four since slice Y6a, how what is over stands, the coach's shown name),
  `SessionTimeFormatTests` (every day,
  time and week the screens word) and `WeekGridTests` (the cells the grid draws).
- The coach's side (2026-12-07, slice Y4), under the same command. One type of this directory is pinned
  directly: `CoachSlotRunTests` in `lilyTests/Coaches/CoachingScheduleViewModelTests.swift`
  (`theFirstHalfHourSpansTheSessionAndTheLaterOnesDrawNothing`,
  `aBlockIsAsTallAsItsCellsAndTheGapsBetweenThem`). The rules the other new views draw are pinned in the models'
  and view models' suites: `CoachWizardModelTests` (the five steps, Next gated by the issues a step owns, the
  step an earlier issue names, what makes the flow dirty, the submit, the abandoned log),
  `CoachProfileEditorTests` (a new draft with the first rule offered, the proposed spot, the place lookups'
  bias, an edit that only changes a new draft, a coach's edit saved at once, refused or failed, the profile
  page's Save), `CoachDraftEditingTests` (when a place counts as chosen, up to three sports, an offer put and
  removed but never the last, a rule put and removed) with `WeeklyHoursNormalizedTests` in the same file,
  `CoachOfferDraftTests` (the name's limits, a price the field cannot read or the backend would refuse, the
  slider's steps, a line for every issue), `HoursRuleDraftTests` (a day and an end after the start, the start
  taking the end along, the menus' times), `CoachHoursFormatTests` (weekdays as runs and lists, hours, a time
  of day, the slider's length, how long ago, an ordinal), `CoachingAgendaTests` (the requests still to answer, this week
  and later, the client line, the offer line, a deleted booker's name), `CoachingDashboardViewModelTests` (the
  sections, the reload on a change, another caller, a failed load, the chat, the rating and the pause),
  `CoachingDashboardAnswerTests` (an approval in place, a decline and a cancel asking first, a second tap
  dropped, a refusal reading the list again), `CoachingScheduleViewModelTests` (this week read once, the weeks'
  limits, what is no toggle, a request leading on, a day reset) and `CoachingScheduleOverrideTests` (a tap
  writing the date's hours, shown at once, two taps in order, a failed write, the stretch limit), all under
  `lilyTests/Coaches/`.
- The review fixes on the coach's side (2026-12-07 and 2026-12-08, slices Y6a and Y6b), under the same command and in the same
  folder; again no type of this directory is pinned directly. `CoachWizardGuardTests`
  (`theFlowOfSomeoneWhoTurnsOutToBeACoachLeadsOnToTheirCoach`,
  `aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile`,
  `aFlowWhoseOwnCoachReadFailsSendsNothing`, `someoneWhoIsNoCoachIsCreated`: what the flow's last button sends
  and where an existing coach lands),
  `CoachWizardModelTests.whatIsTypedOnAPushedEditorOutlivesItsPageAndGoesWithItsEntry`
  (what `typed:` hands an editor made again, and that it goes with its entry), `WeekGridLinesTests`
  (`theCoachsGridDrawsTheHoursThatMatterAndMarksTheRest`, `aGapTheCoachAskedToSeeIsDrawnAsRows`,
  `aWeekThatHoldsNothingShowsEveryRowOfTheEditor`, `theMarginStaysInsideTheDay`: the rows and the gap marks of
  the coach's grid), `CoachingScheduleTruthTests` (`aTapWhileADayIsBeingResetWritesNothing`,
  `theTapAfterAResetEditsTheGeneralHours`,
  `aTapBeforeTheGridReadARuleEditWritesNothingAndTheNextOneEditsTheNewHours`,
  `aTapWhileTheWeekIsBeingReadWritesNothing`,
  `aWriteQueuedBehindOneThatFailedIsNotSentAndTheGridShowsWhatIsStored`,
  `theGridIsBuiltOncePerScheduleHoweverManyCellsAsk`, `aChangeThatArrivedWhileAWriteWasOutIsStillRead`: when a
  half hour of the coach's grid is a button, and what the grid shows after a reset and after a failed write)
  and `CoachesFreshStampTests.theCoachingPaneStillReadsAChangeThatArrivedWhileItsWriteWasOut` (the pane's
  reload after its own write). The pane's chat as a value on the tab's path is
  `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath`, named with the booker's side below. The
  review sheet's foot, its fade and its scroll to the typed line, the toolbar submit's look, the steps' fade
  into the bar and Cancel's place in it are layout alone and have no unit test.
- Reviews (2026-12-07, slice Y5), under the same command. No type of this directory is pinned directly; the
  rules the review views draw are pinned in `lilyTests/Coaches/CoachReviewViewModelTests.swift`
  (`theQuestionNamesTheCoachAndTheSession`, `aStarMakesItTheForm`,
  `upToFourTagsAreChosenAndATextOverItsLimitIsNotPosted`, `aPostedReviewMarksTheSessionAndClosesTheSheet`,
  `aRepeatAfterALostAnswerIsHarmless`, `aSessionThatCanNoLongerBeReviewedClosesTheSheet`,
  `anotherFailureKeepsTheSheet`), in `ReviewPromptTests.rateAndWriteAReviewOpenTheSheetForTheirSession` (what
  "Rate" and "Write a review" call), in
  `CoachPageViewModelTests.thePageOffersAReviewWhileASessionWithTheCoachIsStillToBeReviewed` and
  `CoachPageViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor` (when the page offers "Write a
  review", which cards get a menu), and in `CoachReviewsViewModelTests.aRefreshBringsTheCoachsRatingToo`,
  `CoachReviewsViewModelTests.theListStartsOverOnlyWhenSomethingOfCoachesChanged`,
  `CoachReviewsViewModelTests.aFailedRefreshKeepsTheListAndTriesAgainNextTime` and
  `CoachReviewsViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor` (the reviews list's summary, its
  task and its menus). What the tab and the root read of a landing is pinned in
  `lilyTests/Navigation/AppNavigationTests.swift`: `AppNavigationTests.aLandingOverPushedPagesStartsANewStack`
  (the stack's identity moves only when pages were pushed) and
  `AppNavigationTests.aLandingKeepsTheTabBarWholeUntilTheRootIsScrolled` (what `letTabBarMinimize()` lets go).
- The review fixes on the booker's side (2026-12-07, slice Y6a), under the same command. No type of this
  directory is pinned directly; the rules the changed views draw are pinned where they are decided:
  `CoachWizardGuardTests.theWayIntoCoachingIsOfferedOnlyOnceTheBackendSaidNoCoach` (when Find draws the way
  into coaching), `AppNavigationCoachesTests.aPageOpenedByAPaneStandsOnThePathSoALandingStartsANewStack` and
  `AppNavigationCoachesTests.theCoachingPanesChatIsPushedOnThePath` (the Coaching pane's chat as a value on the
  tab's path; `lilyTests/Navigation/AppNavigationCoachesTests.swift`),
  `CoachPageViewModelTests.reviewsThatFailBesideTheCoachAreReported` (when the reviews section offers "Try
  again" and when it shows the cards after all), `CoachGoneTests.aCoachWhoPausedClosesTheScheduleWithItsRequest`
  and `CoachGoneTests.aCoachWhoIsGoneClosesTheScheduleAndIsNotAskedForAgain` (when the schedule page closes
  itself: with no popup of its own for a coach who paused, with one for a coach who is gone),
  `WeekGridLinesTests.theBookingGridMarksTheHoursItsRowsSkip` and
  `WeekGridLinesTests.startsPastTheHorizonAreNotDrawn` (the lines the booking grid draws),
  `SessionsAgendaTests.aBookingStandsInTheSectionOfItsStatus` (what stands under "Called off" and until when),
  `CoachPriceScaleTests.thereIsNoScaleWithoutAPriceInTheCurrency`,
  `CoachPriceScaleTests.aListAtOnePriceRunsFromNothingUpToIt` and
  `CoachPriceScaleTests.aCapInForceIsAlwaysOnTheScale` (when the filter's price row has a slider and what it
  spans) and `CoachFactsTests.aFreeOfferBesidePricedOnesIsNamedBesideThem` (the card's price chip). The stacked
  cell label, the gap mark's drawing and the session card's three action rows are layout alone and have no
  unit test.
- The fixes after the first end-to-end run (2026-12-08, slice Y7), under the same command. No type of this
  directory is pinned directly; the rules the changed views draw are pinned where they are decided. The name:
  `CoachNameTests` (`lilyTests/Coaches/CoachNameTests.swift`): `theDraftJudgesTheNameByTheProfilesLimits` (the
  three name issues, their step and the three lines under the field),
  `theFieldStartsFromTheChosenNameAndIsRequired` (what the field starts with, and Next off on the about step
  with the name's message), `aNameThatArrivesLaterFillsAnUntouchedFieldAndIsNoEdit` (the field filled by the
  flow's task, a typed name kept, no discard question for a filled one),
  `aCoachsPageSavesAChangedNameThroughTheProfile` (when the coach profile page's Save is on for a name alone),
  `theFlowLeadsBackToTheNameWhenTheBackendAsksForOne` (the flow popped to the about step with the field empty)
  and `aCoachWithoutANameIsToldByThePopupAndAskedOnTheProfilePage` (an offer's editor refused, the profile page
  opened next asking for the name). The pages a landing must not build: `StackPageRuleTests`
  (`lilyTests/UI/StackPageRuleTests.swift`): `aPageIsBuiltForAnEntryThePathHolds`,
  `aPageThatStoodOnThePathStaysWhileItIsPopped` and
  `aPageAskedForWithAnEmptyPathThatNeverStoodThereIsNotBuilt`; what a request that lands costs on the wire,
  with the stores, the writer and the schedule page's view model wired as the app wires them, is
  `CoachRequestCountTests.aRequestThatGoesThroughCostsItsPostAndNoReadAfterIt`
  (`lilyTests/Coaches/CoachRequestCountTests.swift`), which builds no view: that `CoachDestinations` wraps all
  six destinations, and that the root's list task returns off Find, is read in the code and was seen in the
  app's log, not pinned. What a session card says: `CoachingAgendaTests.aCardNamesTheOfferItsLengthAndItsPrice`
  (the offer line `SessionFacts` draws first). What a rating line says aloud:
  `RatingStarFillTests.aRatingLineIsReadAloudWithItsNumberOnce`. The review sheet's top fade is a mask and has
  no unit test.
- The screens are walked on a simulator by the UI class `lilyUITests/LilyCoachesTests` (`./scripts/ci.sh ui`;
  shard 5 of `UI_SHARDS` in `scripts/ci.sh`), against the mock world as a guest unless said otherwise:
  `testTheCoachesTabOpensWithCoachesAndTheWayIntoCoaching` (the nearest coach's card names the coach, the sport,
  the review count and the next free start; since 2026-12-08 (slice Y7) the card's label counts the reviews in
  words ("9 reviews", where it read "(9)") and holds the word "Rating" once; the picker opens on Find and
  offers a guest My sessions too, and
  nobody who is no coach Coaching; an unreviewed coach reads "New"; since slice Y4 the last row asks a guest to
  sign in and opens no flow), `testSearchNarrowsTheListAndOffersTheWayBack`,
  `testTheFilterNarrowsTheListAndResetLiftsIt` (the button's value, the submit's count, a sport chip, Reset),
  `testACoachsPageShowsPricesAndReviews` (the stats row, the hidden tab bar, one row per offer, "Paid on the
  spot", the newest review with its tags, "See all" pushing the reviews list),
  `testAGuestsBookASessionAsksToSignIn` (the sign-in sheet opens and no schedule is pushed) and, signed in,
  `testASignedInCallerReachesTheBookingAndTheCoachsChat` ("Book a session" pushes the schedule page, titled
  "Pick a time"; the chat circle opens the conversation and Back returns to the page).
- Booking and My sessions (2026-12-07, slice Y3) are walked by the UI class `lilyUITests/LilyCoachBookingTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh` since 2026-12-09), against the
  mock world, signed in unless
  said otherwise: `testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` (a coach's one offer named over the
  grid, "Continue" and the arrow back off at first, a free start of the coming week chosen and spelled in the
  bar, the request sheet naming the coach and the place, a note typed, the request landing on the tab's root
  with My sessions selected and the picker in reach, however far Find was scrolled, and, since slice Y5, the
  picker standing where it stood when the tab first opened, under the large title, with the whole tab bar under
  it (the Home tab's button can be hit), the request under "Waiting
  for approval", its card, since 2026-12-08 (slice Y7), saying what was booked (the offer's name in its
  label), "Cancel request" moving it, since slice Y6a, to the ones called off and not to the past ones,
  its date being still ahead), `testATakenStartCannotBeChosen` (a held start
  reads "Taken", a tap on it chooses nothing and leaves "Continue" off, another offer picked from the menu
  stands on the control), `testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` (the three
  sections the mock world fills at first, waiting, upcoming and past; "Cancel session" asking first with "Keep
  session" keeping it; the cancelled session, since slice Y6a, under "Called off" and not among the past
  ones; since slice Y5 "Rate" opening the review sheet and "Not now" closing it; a card opening its coach's
  page) and
  `testAGuestIsAskedToSignInOnMySessions` (a guest is offered the pane and asked to sign in there; signed in,
  the sessions load in place).
- Reviews (2026-12-07, slice Y5) are walked by the UI class `lilyUITests/LilyCoachReviewTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh` since 2026-12-09), against
  the mock world, signed in:
  `testThePromptAsksOnceAndAPostedReviewShowsOnTheCoachsPage` (launched with `-mock-review-prompt`: the shell
  raises the sheet with the question naming the coach and no "Post review" before a star is
  chosen; "Not now" closes it; "Rate" in My sessions opens the same sheet, and the session asked about is not
  asked about again by itself; a star grows the sheet to the form; a tag is chosen and a text typed and, since
  slice Y6a, with the keyboard still up "Post review" can be hit and stands above the keyboard (until then the
  test dragged the form to send the keyboard away); "Post review" closes the sheet and the session offers no
  "Rate"; the
  coach's page then shows the review's words and no "Write a review"),
  `testWriteAReviewOpensTheSheetAndAReviewCanBeReported` ("Write a review" on a coach's page opens the sheet
  for the session with that coach; "Not now" closes it and the button stays; a long press on a review's card
  offers Report, which opens the report sheet titled "Report review") and, as the mock coach (`-mock-coach`),
  `testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest` (a request's inbox card lands on the tab's
  root with Coaching selected and the requests in reach; the chat circle on Piotr's request opens the
  conversation, a chat pushed on the Coaches stack's path, which covers the tab bar; the request's card in it
  leads to the same pane and, since slice Y6a, the walk asserts what the landing leaves: the conversation is
  gone and the tab bar is back whole, its Home tab can be hit and leads to Home).
- The coach's side (2026-12-07, slice Y4) is walked by the UI class `lilyUITests/LilyCoachingTests`
  (`./scripts/ci.sh ui`; shard 5 of `UI_SHARDS` in `scripts/ci.sh`), against the mock world, signed in:
  `testBecomingACoachLandsOnCoaching` ("Coach on iskra" opens the flow; Next is off without a sport and without
  an offer; a sport is picked, a headline typed, an offer added on its pushed page and listed, a place typed
  and picked from the suggestions; the last step offers a first rule and its submit closes the flow on the
  tab's root with Coaching selected, the quiet "no requests" card and the way to the schedule; since
  2026-12-08 (slice Y7) the about step opens with the cursor in the name field (`coach-name`) for an account
  without a name, Next stays off with a headline alone under "Enter your name" and again under the name every
  account starts with, with the profile's nudge as its line, a name of the caller's own lets the flow on, and
  after the flow Find lists the caller's own card under that name) and, as the mock
  coach (`-mock-coach`), `testARequestIsApprovedAndAnotherDeclined` (the section counts two requests; an
  approved one leaves the requests and stands with the confirmed sessions; Decline asks first, "Keep request"
  keeps it and "Decline" removes it, after which nothing waits), `testAHalfHourIsClosedAndTheDayReset` (the
  Schedule row opens the page with general availability on top; in the coming week a tap closes an open half
  hour, the day's date says "Changed day" and its menu's reset brings the open half hour back), since slice Y6a
  `testAGapOnTheGridDrawsItsHoursToOpen` (in the coming week the first hours the grid leaves out are no rows but
  one mark, found by the prefix `coach-hours-gap-` and its time read from the identifier, since the rows stand
  in the device's zone; its label begins "Show"; a tap draws the hours as rows in the mark's place, and a tap
  on the closed half hour at the mark's first time opens it on its date) and
  `testAnOfferIsAdded` (the Offers row lists the coach's offer; one added in the editor returns to the list and
  is listed).
- The regular width (2026-12-08, slice Y6b) is walked on an iPad simulator by three tests of
  `lilyUITests/LilyIPadTests+Coaches.swift`, an extension of `LilyIPadTests` (`./scripts/ci.sh ui-ipad`; the
  class is in no shard), against the mock world:
  `testTheCoachesTabOpensOnAGridAndACoachsPageKeepsAReadableColumn` (as a guest: the root opens on Find; two
  coach cards share a row where the column holds two, a lone card stops at the grid's maximum otherwise; a
  coach's stats row keeps the readable column, centred in the window, with "Book a session" inside the same
  column), `testTheCoachesFilterIsAFormSheetWithItsSubmitUnderTheForm` (as a guest: the filter is a centred
  form sheet; its submit is reached by scrolling the form, stands under the weekday chips, counts the coaches
  and closes the sheet) and `testTheSessionRequestShowsItsApprovalLineOnAFormSheet` (signed in: a free start of
  the coming week is chosen and continued with; the request is a form sheet, not a page, and the line that the
  coach approves each request stands under the button and can be hit).
- No test walks the failed and empty states of Find, the page's retry, a paused coach's bar (the chat as the
  primary), the sliders or the weekday chips of the filter, the paging of the reviews list, the map's hand-over
  to Apple Maps or the forms the rows fall back to at the accessibility type sizes: check them as rendered. The
  slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y2, 2026-12-06): three rounds of
  screenshots on the feature's simulator, at the default and the largest type size and in Russian, the captures
  kept under `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y2/`.
- Of slice Y3 no test walks the schedule's empty and failed states, the week after the last one the horizon
  allows, the line that names the device's zone, a twelve-hour clock, the mark where the rows skip hours, the
  bar's foot under scrolled rows, the note's limit hint, a refused request's popup over the sheet, the failed
  and empty states of My sessions with "Find a coach", a card of a deleted coach, or any of the forms for the
  accessibility type sizes (the day-by-day grid, the stacked bar, the full-height sheet, the stacked card):
  check them as rendered. The slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y3,
  2026-12-07): rounds of screenshots on the feature's simulator, each judged by a separate agent, the captures
  kept under `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y3/`.
- Of slice Y4 no test walks the flow as a form sheet on a regular width, its discard question, the hint that
  names an earlier step that still blocks, the map pushed from the place step, a rule's editor (the weekday
  chips, the two menus, a start that takes the end along), an offer's delete, the limit lines of the two lists,
  a failed or refused save in an editor, the dashboard's loading and failed states, a confirmed session's
  cancel and its alert, the chat circle disabled for a booker who is gone (the circle itself is walked by
  `LilyCoachReviewTests`), a person's header opening their profile, the paused line, a booked or
  a requested block on the coach's grid and the tap on a request, a half hour that can no longer change, the
  stretch-limit hint, the schedule's failed state, the coach profile page (its Save, the switch, the map,
  "View my page"), or any of the forms for the accessibility type sizes (the stacked person header, the
  coach's grid and its week head held at their largest type size while the page around them grows): check them
  as rendered.
  The slice's own rendering pass is recorded in `docs/notes/coaches.md` (slice Y4, 2026-12-07): rounds of
  screenshots on the reserved simulator, each judged by a separate agent, the screens as built kept under
  `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y4/`; the note also lists
  what was not seen rendered because the mock cannot produce it.
- Of slice Y5 no test walks the filter's submit as the form's last row at the accessibility type sizes (on a
  regular width `LilyIPadTests` walks it since slice Y6b), the review sheet at the accessibility
  type sizes (the whole sheet from the start, the words over the field, the chips' rows), the stars held at
  their largest type size, the sheet dragged between its two detents, the text's limit hint, a refused or
  failed post's popup over the sheet, the sheet closing because the session can no longer be reviewed, a
  review card without a menu (a guest, the caller's own review), Report from the reviews list
  (`CoachReviewsView`), that list starting over after a review posted meanwhile, or the tab bar minimising
  again once the landed root is scrolled: check them as rendered. What the sheet shows and why is described in
  `docs/notes/coaches.md` ("Writing a review", 2026-12-07, slice Y5).
- Of slices Y6a and Y6b, on the booker's side, no UI test walks the way into coaching held back while the
  own-coach read is out or failed, a coach's tap on a card drawn too early, the reviews section's "Try again",
  the schedule page closing for a coach who paused or is gone, the filter's price row without a slider ("No
  coach here lists prices in ..."), the gap mark on the booking grid, a cell's hour over its minutes at the
  larger type sizes, or the session card's action row at the card's whole width and stacked: check them as
  rendered. The mock cannot produce the reviews' failure, a coach who is gone under an open schedule or a list
  without a price in the user's currency (its coaches all list euro prices), so those three were pinned by
  unit tests only and seen rendered by nothing. Slice Y6a's captures are kept under
  `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y6/`.
- Of slices Y6a and Y6b, on the coach's side and in the review sheet, no UI test walks the flow's steps ending
  above the bar with the keyboard up, Cancel at the leading edge with the kind's title off centre from the
  second step, a half-typed offer or rule kept across a width change (pinned in the model alone; it takes an
  iPad window resized under the flow), an existing coach's submit landing on Coaching (the way in is offered
  only to someone the backend called no coach, so the mock cannot produce it), the toolbar submit's look in the
  two editors and on the coach profile page, the coach's grid dim and without buttons while a read is owed, the
  marks before the first row and after the last, a week that holds nothing drawn whole, the review sheet's
  "Not now" leaving the foot while the text is typed and coming back, the fade above the foot, the column
  following the typed line, or "Post review" as the form's last row at the accessibility type sizes: check
  them as rendered. Slice Y6a's captures in the folder above show most of them (`01`, `01b` the review form
  and its keyboard; `05` to `08b` the flow and its editors; `10` to `10d`, `21` and `21b` the coach's grid;
  `11` the profile's Save; `12` to `12c` the pane's chat and the landing over it); those of the flow were
  taken while Cancel stood at the trailing edge, where slice Y6a had it.
- Of slice Y7 no UI test walks the name's line for a name over its limit or the line that says where the name
  shows, a name the profile brought after the about step opened, the coach profile page's name field and a
  name saved from it, a flow the backend sent back to the about step or a coach's page asked for the name
  after a refused edit (the mock cannot produce either from the screen, since the draft judges the default
  name itself: only a name set back elsewhere can; both are pinned by unit tests and were seen rendered by
  nothing), a landing over a pushed coach page building nothing (the walk of a request that lands passes
  either way: the page would have been gone a moment later), Find's list left unread while another pane
  shows, the Coaching pane's rating read aloud, a session card's offer line wrapped or at the accessibility
  type sizes, or the review form fading out under the grabber with the keyboard up: check them as rendered.
  What the slice found, the logs that showed the read a landing cost and the captures are recorded in
  `docs/notes/coaches.md` ("After the first end-to-end run", 2026-12-08, slice Y7), the captures kept under
  `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y7/` and `built/final/`.
- The fades and the first frames (2026-12-10) have no unit test in this directory: what they are keyed on is
  pinned where it is decided (`CoachCacheTests` for the page's `state`, `intro` and `title`,
  `MySessionsViewModelTests` and `CoachingDashboardViewModelTests` for the two panes' `ListState`,
  `CoachListViewModelTests` for Find's state). On screen (`./scripts/ci.sh ui`) the walks pass through every
  faded place and none sees a fade, the mock answering at once:
  `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` ends on a
  coach's page opened from a card with its numbers drawn (`coach-stats`). Check as rendered, against a backend
  slow enough to see them: Find, My sessions, the Coaching pane's requests, the page's review cards and both
  week grids fading in where they were awaited, with nothing drawn meanwhile; the Coaching pane's numbers and
  links sliding down for the sessions on the requests' clock (jumping under Reduce Motion), and its week count
  absent, its room kept, until the first answer; a coach's page opened from a card of My
  sessions whole on its first frame, and, opened before the fetch-ahead answered, on its header (the initials,
  the name, the sports, the bar's title) with the headline fading into the line kept for it, nothing under the
  header moving, and the sections and the bar fading in, as soon as the fetch-ahead or the page's own read
  answers, whichever is first; the same opening under Reduce Motion, where a paused chip or a two-line
  headline must stand at once instead of growing; the page's "Try again" giving way to the wait while its
  read is out (the failed states are not rendered: the mock cannot produce them);
  the booking page's day head standing greyed through loading, an empty week and a failed read, its days
  turning on with the starts; the coach's own week head keeping its size from week to week, its marks fading
  in with the hours.
