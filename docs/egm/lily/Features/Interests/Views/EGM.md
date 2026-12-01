# Interests Views

Source: `lily/Features/Interests/Views/`

## Overview

Four views over `InterestsViewModel` ([ViewModels](../ViewModels/EGM.md)). `InterestsPicker` is the one picker the
page and the editor share. `InterestsOnboardingScreen` is the page an account sees once: the
question, the picker, Skip in the bar and Continue pinned under the picker; the app root draws it over the shell while
`InterestsPrompt.isDue` ([State](../State/EGM.md)) rather than presenting it. `InterestsSheet` is the editor Profile
opens, over the shared `DraftSheet` (`lily/Core/UI/Components`). `InterestsRow` is the "Interests" card on Profile
that names the chosen sports and opens the editor. Copy is `AppBranding.Interests`, identifiers and tokens the
`+Interests` files of `lily/Config`.

## Interface

- `InterestsPicker(offered: [EventType], isSelected: (EventType) -> Bool, toggle: (EventType) -> Void)`
  `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker]`: every `offered` type at once, each a control
  that calls `toggle(type)`, reads `isSelected(type)` for its selected state and carries
  `AccessibilityIdentifiers.interest(type.wireName)` (`interest-<wireName>`). Its callers depend on these three
  inputs and the identifier alone; how a type is drawn is the picker's own (today Core's `ChoiceChip` at
  `size: .large`, `lily/Core/UI/Components`, wrapping in a `FlowLayout`; the look is still the owner's to choose).
- `InterestsOnboardingScreen(viewModel: InterestsViewModel, prompt: InterestsPrompt)`
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen]`: keeps the model in
  `@State`; a `NavigationStack` over `ContentScreen` holding one `VStack(spacing: 0)`: a `ScrollView` with
  `ScreenTitle(text: AppBranding.Interests.question, subtitle: AppBranding.Interests.caption)` and the picker
  (`readableColumn()`), and under it the pinned Continue, a `DraftSubmitButton` titled `AppBranding.Interests.proceed`
  (`sizing: .flexible`, `controlSize: .large`, identifier `AccessibilityIdentifiers.interestsContinue`) running
  `viewModel.submit()`; Skip in the bar (`.topBarTrailing`), an `AsyncButton` titled `AppBranding.Interests.skip`
  with `lilyToolbarTextButton()` (identifier `interestsSkip`) running `viewModel.skip()`. The content container
  carries `.accessibilityElement(children: .contain)` then `AccessibilityIdentifiers.interestsPage`. The scrolling
  list fades out at its bottom edge, into the button under it (the private `BottomEdgeFade` mask, a gradient
  `DesignTokens.Layout.pinnedBarFadeHeight` tall; the content ends in the same height of padding, so the last row
  scrolls clear of the fade; the mask is given `.ignoresSafeArea(edges: .top)`, so it reaches under the navigation
  bar, where the list scrolls on, and only the bottom edge fades). The column ignores the keyboard's safe area at
  the bottom (`.ignoresSafeArea(.keyboard, edges: .bottom)`): the page can follow the email form's keyboard on its
  way down, and the pinned button must not ride it.
- `InterestsSheet(viewModel: InterestsViewModel, errorCenter: ErrorCenter)`
  `[lily/Features/Interests/Views/InterestsSheet.swift:InterestsSheet]`: a `DraftSheet` titled
  `AppBranding.Interests.title` with Save (`AppBranding.Interests.save`, identifier
  `AccessibilityIdentifiers.profileInterestsSave`) and Cancel (`profileInterestsCancel`) around a `ScrollView`
  (`readableColumn()`): `AppBranding.Interests.footer`, what the choice is for, above the picker.
- `InterestsRow(store: ProfileStore, action: () -> Void)`
  `[lily/Features/Interests/Views/InterestsRow.swift:InterestsRow]`: a `SettingsLinkRow` (`lily/Core/UI/Components`)
  titled `AppBranding.Interests.title` with `DesignTokens.Symbols.interests`, identifier
  `AccessibilityIdentifiers.profileInterests`; the subtitle is `AppBranding.Interests.summary(of:)`, the stored sports
  the picker offers (`AppConfig.Interests.offered`) by name, when `store.interests` holds any of them, else
  `AppBranding.Interests.emptySubtitle` ("Pick the sports you are into"); a stored type the picker does not offer
  has no name of its own and is left out of the line.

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
  session is settled however the page went (a no-op after a close or a sign-out)
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`.
- The picker's list sits above the pinned Continue, never under it: the two are siblings in one `VStack`, so no
  control is drawn or tappable behind the button, and the list is masked only to fade at its own bottom edge
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`.
- Continue is enabled by `viewModel.canContinue || viewModel.isSubmitting`, so it waits for a pick and keeps its look
  through its own request; the sheet's Save by `DraftSheet`'s `canSubmit || isSubmitting`, so it waits for a changed
  choice. The model's `submit()` guards on `canSubmit` itself, whatever either button's state said
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:continueBar]`,
  `[lily/Core/UI/Components/DraftSheet.swift:DraftSheet]`.
- Errors: the page mounts no popup of its own; a failed Continue reaches the root's `.errorPopup`, which draws above
  the page. The sheet's popup, grabber and dismissal lock are `DraftSheet`'s
  (`lilyFormSheet(errorCenter:lockedWhile:)`), as are its `.task { await viewModel.prepare() }` and its closing when
  `isDone` `[lily/Features/Interests/Views/InterestsSheet.swift:InterestsSheet]`.
- The picker is one view with one identifier per type on the page and in the editor alike, so a UI test taps
  `interest-<wireName>` on either `[lily/Features/Interests/Views/InterestsPicker.swift:InterestsPicker]`.
- `InterestsRow` reads the observable store, so the card names a saved choice at once; an empty or absent choice,
  or one of types the picker does not offer alone, shows the nudge `[lily/Features/Interests/Views/InterestsRow.swift:subtitle]`.

## Side Effects

- Through `InterestsViewModel`: the interests write, its log lines and the popup on a failed Continue or Save
  (`submit()`), the profile read and the quiet write of the answer none for an account the backend says never
  answered (`skip()`), the profile read on the sheet's `prepare()`.
- `InterestsPrompt.settle()` from the page when the model is done and when the page disappears
  `[lily/Features/Interests/Views/InterestsOnboardingScreen.swift:InterestsOnboardingScreen.body]`.
- `DraftSubmitButton` and `AsyncButton` spawn one `Task` per tap (`lily/Core/UI/Components`); `InterestsRow` calls
  its `action` on a tap.
- No network, disk, timers or logging of their own; the `#Preview` blocks use `AppDependencies.makeMock()`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Interests/InterestsViewModelTests.swift` and
  `lilyTests/Interests/InterestsPromptTests.swift`, the models behind these views); `./scripts/ci.sh ui`
  (`LilySignInTests.testANewAccountPicksItsInterestsAndFindsThemOnProfile`: with `-mock-interests` the page
  covers the shell after a sign-in and the shell's corner button is out of reach under it, Continue waits for a
  pick, the page closes on the answer and is not raised again in the session, and Profile's card names the picked
  sports; `testSkippingTheInterestsPageLeavesThemToProfile`: Skip closes the page, the card nudges, the editor's
  Save waits for a changed choice and the card then names it). The rendered page, sheet and card are checked
  by screenshot on a simulator per `AGENTS.md`.
