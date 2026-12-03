# Feedback Views

Source: `lily/Features/Feedback/Views/`

## Overview

Two views. `FeedbackRow` is the tappable card that opens the form (on Settings when signed in, inline on a guest's
profile root since 2026-11-07): a `SettingsLinkRow` (`lily/Core/UI/Components`) given its copy and symbol, deferring
everything to an injected closure. `FeedbackScreen` is the contact form, a page pushed from Settings on the profile
sheet's stack (2026-12-03, one layer of sheets; `FeedbackSheet`, a sheet of its own with a `NavigationStack`, Cancel
and its own popup mount, before): a segmented `FeedbackKind` picker, a multi-line message field, a reply-email field
with validation hints and the environment summary in its footers, Send in the bar, which becomes Done once the message
was sent, and no way out while sending (no back button, no swipe on the sheet around it). It drives
`FeedbackViewModel` ([ViewModels](../ViewModels/EGM.md)) through Core's `DraftSubmitButton` rather than the generic
`DraftScreen`.

## Interface

- `FeedbackRow` (`lily/Features/Feedback/Views/FeedbackRow.swift`): `let action: () -> Void`; a
  `SettingsLinkRow(title: AppBranding.Feedback.rowTitle, subtitle: rowSubtitle, systemImage: DesignTokens.Symbols.feedback,
  identifier: AccessibilityIdentifiers.profileFeedback, action:)`, the shared glass card with icon, title, subtitle and
  chevron (`lily/Core/UI/Components/SettingsLinkRow.swift`).
- `FeedbackScreen` (`lily/Features/Feedback/Views/FeedbackScreen.swift`): `init(viewModel: FeedbackViewModel)` (the
  `errorCenter` parameter left 2026-12-03: the profile sheet the page is pushed in mounts the popup); keeps the
  view model in `@State` (`State(initialValue:)`), reads
  `@Environment(\.dismiss)`. Private `form`, `hint(for: FeedbackField) -> ValidationHint?`, `toolbar` (Done
  is `lilyToolbarTextButton()`; there is no Cancel, the bar's back button is the way out). Identifiers:
  `feedbackMessage`, `feedbackEmail`, `feedbackSubmit`, `feedbackDone`
  (`lily/Config/AccessibilityIdentifiers+Feedback.swift`); the kind picker carries none, its segments are found by label.

## Invariants

- `FeedbackScreen.body` switches on `viewModel.isSubmitted`: `true` shows an `EmptyStateView` with
  `DesignTokens.Symbols.feedbackSent`, `Copy.thanks` and `Copy.thanksMessage`; `false` shows the form.
- A pushed page, not a sheet (2026-12-03): no `NavigationStack`, detents or `lilyFormSheet` of its own; inline title
  `Copy.title`, `.tint(Color.lilyAccent)`, and while the message is on its way no way out —
  `.navigationBarBackButtonHidden(viewModel.isSubmitting)` and `.interactiveDismissDisabled(viewModel.isSubmitting)`,
  which locks the swipe of the profile sheet around it.
- The page mounts no popup: a failed send draws in the `.errorPopup` of the profile sheet it is pushed in, the
  topmost mount (`lily/Features/Profile/Views/ProfileView.swift:ProfileView`).
- Toolbar: when `isSubmitted`, one confirmation `Button(Copy.done)` → `dismiss()`, which pops back to Settings;
  otherwise one
  confirmation `DraftSubmitButton(title: Copy.send, isEnabled: viewModel.canSubmit || viewModel.isSubmitting)`
  running `await viewModel.submit()`; Send is disabled while the draft is invalid and keeps its look — title and
  enabled state — through its own request: `canSubmit` goes false while sending, hence the `|| isSubmitting`, and
  the view model ignores a second tap; no spinner since 2026-11-29 (the shared button lost `isSubmitting` and the
  `ProgressView` it drew while sending). The Cancel item, which dimmed meanwhile, left 2026-12-03.
- Form fields: a segmented `Picker` over `FeedbackKind.allCases` bound to `$viewModel.draft.kind`; a vertical-axis
  `TextField` with the kind's `messagePlaceholder`, sentence capitalisation and
  `.lineLimit(DesignTokens.Layout.feedbackMessageLines)`, footer `hint(for: .message)`; an email `TextField`
  (`.emailAddress` keyboard and content type, no capitalisation, no autocorrection) whose footer is
  `hint(for: .replyEmail)` or `Copy.replyEmailFooter`, followed by `Copy.attachedDetails(viewModel.environment.summary)`.
- `hint(for:)` maps `viewModel.draft.hint(for:)` to a `ValidationHint` (`lily/Core/UI/Components`: the words in
  `Color.secondary`, the plain colour rather than the hierarchical style, the accent on the glyph) and is `nil` when the draft has no hint for the field (so `.messageMissing`
  shows nothing); the email footer branches on it with `if let`, since a `ValidationHint` and a `Text` cannot share `??`.
- `FeedbackRow` is stateless; the guest-to-sign-in gating its doc comment mentions lives in the caller.

## Side Effects

- `dismiss()` from Done after a successful send (`FeedbackScreen.toolbar`): the page pops.
- `DraftSubmitButton` spawns `Task { await action() }` (`lily/Core/UI/Components/DraftSubmitButton.swift`), which runs
  `viewModel.submit()` and so the repository send, the `.feedback` log lines and `ErrorCenter.report` on failure.
- `.interactiveDismissDisabled(viewModel.isSubmitting)` reaches the sheet the page is pushed in; the page installs
  no `ErrorPopupModifier` of its own.
- `FeedbackRow` invokes its `action` on tap; nothing else. No haptics, network, logging or process reads in this
  directory.

## Verification

- Run: `./scripts/ci.sh unit` from the repository root (`lilyTests/Feedback`); the page itself is exercised by
  `./scripts/ci.sh ui` (`LilyProfileTests.testSendingFeedbackFromProfileThanksTheUser`: a guest is sent to sign in
  first, the contact row on Settings pushes "Contact us", Send waits for a message, and Done returns to Settings;
  since 2026-12-03 `testProfileCardsPushTheirPagesOnTheSheet` also pins the page as a push that takes Settings'
  place on the stack and returns to it on Back).
