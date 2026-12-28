# Interests Views

Source: `lily/Features/Interests/Views/`

## Overview

Five views over `InterestsViewModel` ([ViewModels](../ViewModels/EGM.md)). `InterestsPicker` is the one picker the
page and the editor share, a honeycomb of `InterestBubble`s (2026-12-02, the owner's choice of four rendered designs)
with wrapping chips in its place at the accessibility text sizes and, since 2026-12-07, wherever a caller asks for
them (`prefersChips`). (Superseded 2026-12-13: the bubble is Core's `TypeBubble`, the picker a thin caller of
Core's `TypeBubblePicker`, `InterestBubble.swift` is deleted and `prefersChips` is gone; four views are left
here. See that date at the end of each section.) Since 2026-12-07 the picker has two callers outside this
feature, both in Coaches
([Coaches Views](../../Coaches/Views/EGM.md)): the first step of the become-a-coach flow (`CoachSportsPage`, the
honeycomb) and the coach's profile editor (`lily/Features/Coaches/Views/CoachingEditorViews.swift`, the chips;
one caller since 2026-12-13, when the profile editor took Core's `FoldedTypePicker`),
each over a coach's draft instead of `InterestsViewModel`. `InterestsOnboardingScreen` is the page an account
that registers on this device sees once (2026-12-02; an account that existed is never shown it): the question, the
picker, Skip in the bar and Continue pinned under the picker; the app root draws it over the shell while
`InterestsPrompt.isDue` ([State](../State/EGM.md)) rather than presenting it. `InterestsScreen` is the editor Profile
pushes inside its sheet, over the shared `DraftScreen` (`lily/Core/UI/Components`; until 2026-12-03 it was
`InterestsSheet`, a sheet over `DraftSheet` presented above the profile sheet). `InterestsRow` is the "Interests" card
on Profile that names the chosen sports and opens the editor. Copy is `AppBranding.Interests`, identifiers and tokens
the `+Interests` files of `lily/Config`.

## Interface

- `InterestsPicker(offered: [EventType], isSelected: (EventType) -> Bool, toggle: (EventType) -> Void,
  prefersChips: Bool = false)` (`prefersChips` since 2026-12-07, removed 2026-12-13)
  `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker]`: every `offered` type at once, each a control
  that calls `toggle(type)`, reads `isSelected(type)` for its selected state and carries
  `AccessibilityIdentifiers.interest(type.wireName)` (`interest-<wireName>`). Its callers depend on these three
  inputs and the identifier alone; how a type is drawn is the picker's own: an `InterestBubble` per type in Core's
  `HoneycombLayout` (`targetDiameter` the `@ScaledMetric(relativeTo: .caption2)` of
  `DesignTokens.Layout.interestBubbleDiameter`, `minimumColumns: interestBubbleMinimumColumns`), or, while
  `dynamicTypeSize.isAccessibilitySize` or where the caller set `prefersChips`, Core's `ChoiceChip` wrapping in a
  `FlowLayout` (`lily/Core/UI/Components`), at `size: .large` for the text size's sake and at `size: .regular`
  where the caller asked for chips.
- `InterestBubble(type: EventType, isSelected: Bool, action: () -> Void)`
  `[lily/Features/Interests/Views/InterestBubble.swift:InterestBubble]` (deleted 2026-12-13, when the
  view moved to `lily/Core/UI/Components/TypeBubble.swift` as `TypeBubble` with tokens named `typeBubble…`; it
  had stood since 2026-12-02, and what follows describes it as it stood and holds for `TypeBubble`): one sport as a plain `Button`
  filling the square its layout proposes: the type's `symbolName` glyph (`interestBubbleGlyphSize`, scaled with
  `.caption2`, hidden from accessibility) over its `displayName` (`.caption2`, medium), on the app's plain glass
  (`lilyGlass(in: .circle)`) in a circle, in
  Core's `PressFeedbackButtonStyle`, with the `.isSelected` trait when chosen. It sets no identifier; the picker
  does.
- `InterestsOnboardingScreen(viewModel: InterestsViewModel, prompt: InterestsPrompt)`
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen]`: keeps the model in
  `@State`; a `NavigationStack` over `ContentScreen` holding one `VStack(spacing: 0)`: a `ScrollView` with
  `ScreenTitle(text: AppBranding.Interests.question, subtitle: AppBranding.Interests.caption)` and the picker
  (`readableColumn()`), and under it the pinned Continue, a `DraftSubmitButton` titled `AppBranding.Interests.proceed`
  (`sizing: .flexible`, `controlSize: .large`, identifier `AccessibilityIdentifiers.interestsContinue`) running
  `viewModel.submit()`; Skip in the bar (`.topBarTrailing`), an `AsyncButton` titled `AppBranding.Interests.skip`
  with `lilyToolbarTextButton()` (identifier `interestsSkip`) running `viewModel.skip()`. The content container
  carries `.accessibilityElement(children: .contain)` then `AccessibilityIdentifiers.interestsPage`. The scrolling
  list fades out at its bottom edge, into the button under it (Core's `BottomEdgeFade` mask,
  [Effects](../../../Core/UI/Effects/EGM.md), private to this file until 2026-12-07; a gradient
  `DesignTokens.Layout.pinnedBarFadeHeight` tall; the content ends in the same height of padding, so the last row
  scrolls clear of the fade; the mask is given `.ignoresSafeArea(edges: .top)`, so it reaches under the navigation
  bar, where the list scrolls on, and only the bottom edge fades). The column ignores the keyboard's safe area at
  the bottom (`.ignoresSafeArea(.keyboard, edges: .bottom)`): the page can follow the email form's keyboard on its
  way down, and the pinned button must not ride it.
- `InterestsScreen(viewModel: InterestsViewModel)`
  `[lily/Features/Interests/Views/InterestsScreen.swift:InterestsScreen]` (`InterestsSheet(viewModel:errorCenter:)`
  until 2026-12-03): a `DraftScreen` titled
  `AppBranding.Interests.title` with Save (`AppBranding.Interests.save`, identifier
  `AccessibilityIdentifiers.profileInterestsSave`) in the bar and no Cancel (`profileInterestsCancel` removed; the
  bar's back button is the way out) around a `ScrollView`
  (`readableColumn()`): `AppBranding.Interests.footer`, what the choice is for, above the picker. `ProfileView`
  pushes it for `ProfileEditor.interests`.
- `InterestsRow(store: ProfileStore, action: () -> Void)`
  `[lily/Features/Interests/Views/InterestsRow.swift:InterestsRow]`: a `SettingsLinkRow` (`lily/Core/UI/Components`)
  titled `AppBranding.Interests.title` with `DesignTokens.Symbols.interests`, identifier
  `AccessibilityIdentifiers.profileInterests`; the subtitle is `AppBranding.Interests.summary(of:)`, the stored sports
  the picker offers (`AppConfig.Interests.offered`) by name, when `store.interests` holds any of them, else
  `AppBranding.Interests.emptySubtitle` ("Pick the sports you are into"); a stored type the picker does not offer
  has no name of its own and is left out of the line.
- **2026-12-13.** `InterestsPicker(offered: [EventType], isSelected: (EventType) -> Bool, toggle: (EventType) ->
  Void)` [`lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker`]: one picker for the interests page, Profile's interests
  editor and the coach flow's sports step, any number of types chosen. Its body is `TypeBubblePicker(types:
  offered, isSelected:, onSelect:, identifier:)` at the default page size, with no "any" entry and no search
  (`docs/egm/lily/Core/UI/Components/EGM.md`). The bubble, the honeycomb and the chips at the accessibility
  sizes are Core's now; this folder holds `InterestsPicker`, `InterestsOnboardingScreen`, `InterestsSheet` with
  `InterestsScreen`, and `InterestsRow`.

## Invariants

- The page is drawn, not presented: `AppRootView` puts it in its `ZStack` over the shell while the prompt is due and
  empties the shell's tabs meanwhile (`MainTabView.showsContent`), since a cover on the root would compete with whatever sheet the
  sign-in was started from and UIKit drops the second presentation. The screen itself presents nothing
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen]`,
  `[lily/App/AppRootView.swift:AppRootView.showsInterests]`.
- The page's own way out is the prompt: `.onChange(of: viewModel.isDone)` calls `prompt.settle()` once the model
  is done (a Continue that saved, or a Skip at once, before its read and write answer), which takes the page away;
  it has no Cancel and no swipe. The root also takes it away without its doing when the profile gets an answer
  elsewhere or the session ends (`InterestsPrompt.isDue`), and `.onDisappear` calls `prompt.settle()` too, so the
  page is settled however it went (a no-op after a close or a sign-out). A settled page is final (2026-12-02): the
  prompt drops the device's note that the account is still to be asked, so no later launch raises the page again,
  whatever became of a Skip's write
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`,
  `[lily/Features/Interests/State/InterestsPrompt.swift:settle]`.
- The picker's list sits above the pinned Continue, never under it: the two are siblings in one `VStack`, so no
  control is drawn or tappable behind the button, and the list is masked only to fade at its own bottom edge
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`.
- Continue is enabled by `viewModel.canContinue || viewModel.isSubmitting`, so it waits for a pick and keeps its look
  through its own request; the editor's Save by `DraftScreen`'s `canSubmit || isSubmitting`, so it waits for a changed
  choice. The model's `submit()` guards on `canSubmit` itself, whatever either button's state said
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:continueBar]`,
  `[lily/Core/UI/Components/DraftScreen.swift:DraftScreen]`.
- Errors: the page mounts no popup of its own; a failed Continue reaches the root's `.errorPopup`, which draws above
  the page. The editor mounts none either (2026-12-03): pushed inside the profile sheet, a failed Save draws in
  that sheet's popup. Its lock while the save is out (no back button, no swipe on the sheet around it), its
  `.task { await viewModel.prepare() }` and its pop when `isDone` are `DraftScreen`'s
  `[lily/Features/Interests/Views/InterestsScreen.swift:InterestsScreen]`.
- The picker is one view with one identifier per type on the page and in the editor alike (and, since 2026-12-07,
  in the two coach screens that draw it), so a UI test taps
  `interest-<wireName>` on any of them; the bubbles and the chips carry the same identifiers, so the text size and
  `prefersChips` change
  the drawing only `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker.body]`.
- The bubbles grow with the text size (the target diameter and the glyph are scaled metrics), and the honeycomb keeps
  at least `interestBubbleMinimumColumns` (3; `typeBubbleMinimumColumns` since 2026-12-13, the rule now
  `TypeBubblePicker`'s) columns, so the largest plain size draws three wide bubbles on an
  iPhone; from the first accessibility size a name no longer fits a circle and the chips take over
  `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker.body]`.
- (Removed 2026-12-13: the coach's profile page, its one caller, draws Core's `FoldedTypePicker` instead.)
  `prefersChips` (2026-12-07) is for a page of fields, where the honeycomb would take the screen: the chips are
  drawn at every text size, a size smaller than the ones the accessibility sizes get. It defaults to `false`, and
  neither the page nor the editor of this feature sets it, so both draw as before
  `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker.prefersChips]` (gone 2026-12-13).
- (The three items that follow were written of `InterestBubble.swift`, deleted 2026-12-13, and cite where the
  same rules stand now, `lily/Core/UI/Components/TypeBubble.swift:TypeBubble`, with tokens named `typeBubble…`
  where the text says `interestBubble…`; they are contracted in `docs/egm/lily/Core/UI/Components/EGM.md`.)
- A chosen bubble: Core's `SportFill(shape: .circle)` at full opacity over the glass, the label white
  (`LilyTheme.selectionLabelColor`), and the bubble grown to `interestBubbleSelectedScale` (1.04, inside the gap to
  its neighbours) only while `\.motion` allows movement; the change animates as
  `.snappy(duration: DesignTokens.Duration.fast)`. The fill is content over one glass surface rather than a second
  branch, so choosing never swaps the view
  `[lily/Core/UI/Components/TypeBubble.swift:TypeBubble.body]`,
  `[lily/Core/UI/Components/TypeBubble.swift:TypeBubble.scale]`.
- The glass is the app's plain one, `lilyGlass(in: .circle)` (the system's `.regular` over the dark underlay of
  `LilyTheme.glass` since 2026-12-04; tinted black on 2026-12-03, the bare `.regular` before), never
  `.interactive()`: the interactive glass swelled a pressed circle to about 1.19 of
  its size, into its neighbours, and redrew the fill's glow in steps while it settled (the first recording,
  2026-12-02). The press is `PressFeedbackButtonStyle(motion:)` instead: dimmed, and slightly shrunk while movement
  is allowed, exactly while held `[lily/Core/UI/Components/TypeBubble.swift:TypeBubble.body]`.
- A name of one word keeps one line and shrinks (down to `interestBubbleLabelMinimumScale`, 0.7); a second line
  would break it with a hyphen ("Skateboard-ing"). A name with a space may take two lines
  `[lily/Core/UI/Components/TypeBubble.swift:TypeBubble.nameLines]`. The label is inset
  `interestBubbleLabelInset` (6) from the rim at the circle's widest; the hit shape and the pointer's hover shape
  are the circle `[lily/Core/UI/Components/TypeBubble.swift:TypeBubble.body]`.
- `InterestsRow` reads the observable store, so the card names a saved choice at once; an empty or absent choice,
  or one of types the picker does not offer alone, shows the nudge `[lily/Features/Interests/Views/InterestsRow.swift:subtitle]`.
- **2026-12-13.** The picker adapts its caller's three inputs to the shared picker's optional-typed
  closures: `isChosen(nil)` is false and `select(nil)` does nothing, since no "any" entry is offered and `nil`
  never arrives; the identifier is still `AccessibilityIdentifiers.interest(type.wireName)`
  (`interest-<wireName>`), on a bubble as on a chip. The caller owns the choice and with it any limit on how
  many. What a chosen bubble looks like, how the bubbles grow with the text and when chips take their place
  are `TypeBubblePicker`'s rules, the same for every type picker in the app
  [`lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker.body`, `InterestsPicker.isChosen(_:)`, `InterestsPicker.select(_:)`].

## Side Effects

- Through `InterestsViewModel`: the interests write, its log lines and the popup on a failed Continue or Save
  (`submit()`), the profile read and the quiet write of the answer none for an account the backend says never
  answered (`skip()`), the profile read on the editor's `prepare()`.
- `InterestsPrompt.settle()` from the page when the model is done and when the page disappears
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`.
- `DraftSubmitButton` and `AsyncButton` spawn one `Task` per tap (`lily/Core/UI/Components`); `InterestsRow` calls
  its `action` on a tap.
- No network, disk, timers or logging of their own; the `#Preview` blocks use `AppDependencies.makeMock()`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Interests/InterestsViewModelTests.swift` and
  `lilyTests/Interests/InterestsPromptTests.swift`, the models behind these views); `./scripts/ci.sh ui`
  (`LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile`: with `-mock-interests` the page
  covers the shell after a registration through the email form and the shell's corner button is out of reach under
  it, Continue waits for a pick, the page closes on the answer and is not raised again in the session, and Profile's
  card names the picked sports; `testSkippingTheInterestsPageLeavesThemToProfile`: Skip closes the page, the card
  nudges, the editor's Save waits for a changed choice and the card then names it;
  `testAnAccountThatExistedIsNotAskedItsInterests`, 2026-12-02: a sign-in under `-mock-interests` lands in the
  shell with no page, and the card nudges). The honeycomb's arithmetic is
  `lilyTests/UI/HoneycombArrangementTests.swift` (Core's); that the card pushes the editor as a page of the profile
  sheet is `LilyProfileTests.testProfileCardsPushTheirPagesOnTheSheet` (2026-12-03). The rendered page, editor and
  card are checked by
  screenshot on a simulator per `AGENTS.md`, the bubbles' tap by a recording
  (`docs/notes/profile-and-feedback.md`, 2026-12-02).
- **2026-12-13.** The interests walks are unchanged (the identifiers are). The shared picker is pinned in
  `lilyTests/UI/TypeSelectionTests.swift` and `TypeBubbleSizeTests.swift`
  (`aPageOfBubblesIsFourAcrossAPhone`); the coach's profile page, which drew this picker as chips, is walked by
  `LilyCoachingTests.testTheCoachProfileFoldsTheSportsAndKeepsTheChoiceInSight`.
