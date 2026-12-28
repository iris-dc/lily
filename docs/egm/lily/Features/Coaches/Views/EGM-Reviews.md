# Coaches: Views: reviews

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachReviewSheet`, `CoachReviewViews`, `CoachReviewsView`.

Writing a review of a finished session, and reading a coach's reviews on their page and on the pushed list of all
of them. `CoachReviewViewModel` and `CoachReviewsViewModel` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
decide and write; `ReviewPrompt` ([`../State/EGM.md`](../State/EGM.md)) owns the review sheet's one presentation.
These views never present the review sheet themselves (the shell does), never offer a report where the caller
may not report, and never post a review.

## Interface

- `lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet`: the review of a finished session
  (`viewModel`, `errorCenter`), presented once by the shell
  (`lily/Features/Shell/Views/MainTabView.swift:MainTabView`) while `ReviewPrompt.presented` is set.
- `lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection`: the reviews on a coach's page
  (`rating`, `reviews`, `hasLoaded`, `onRetry`, `seeAll`, `onWrite`, `reportAction`).
- `lily/Features/Coaches/Views/CoachReviewViews.swift:CoachRatingSummary`: the average with its stars, the count
  and the distribution.
- `lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard`: one review (`review`, `onReport`).
- `lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView`: every review of a coach, built for a
  `CoachReviewsDestination`.

## Invariants

The review sheet:

- One sheet serves the prompt, "Rate" and "Write a review".
- It is a `lilyFormSheet(errorCenter:lockedWhile:)`: the popup is mounted on it, and the swipe is locked while
  the post is out (`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.body`).
- It rests as tall as its question (the measured height, starting from `DesignTokens.Layout.reviewPromptHeight`)
  and offers that height and `.large`; a tap on a star grows it to the whole form. At the accessibility type
  sizes the resting height is the whole sheet (`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.restDetent`).
- "Post review" stands on the sheet's foot once the form is up, so the keyboard lifts it into view; at the
  accessibility type sizes it is the form's last row (`lily/Features/Coaches/Views/CoachReviewSheet.swift:CoachReviewSheet.pinsPost`).
- "Post review" is off while the text is over its limit; a second tap while the post is out is the model's to
  drop.
- "Not now" and a swipe close the sheet; the sheet dismisses itself when the model is done (`viewModel.isDone`):
  the review is posted or can no longer be.
- The five stars share a row of one width and follow the type size only as far as five still stand side by side.
- Stars are lit in the star colour (`Color.lilyStar`), the one amber the feature draws.

Reading reviews:

- On a coach's page the average draws at once from the coach; the reviews fade in under it when their first page
  answers, with a `LoadingSpace` meanwhile and a retry once the first page failed and nothing is out
  (`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewsSection.arrival`).
- A coach nobody reviewed gets one quiet line instead of the summary.
- "Write a review" is drawn only while `onWrite` is set; "See all reviews" only while `seeAll` is set, and it
  pushes that `CoachReviewsDestination` by value.
- A review's card carries a context menu only when it offers something: `onReport` is `nil` for a review the
  caller may not report (their own, or as a guest), and the card then has no menu
  (`lily/Features/Coaches/Views/CoachReviewViews.swift:CoachReviewCard.body`).
- A review's author reads as the localized "Deleted user" once the account is gone (`Tombstone.displayName`).
- In a card's header the stars go under the author and the day where the row is too wide, and at the largest
  type sizes the day goes under the name: nothing wraps inside a date.
- The list of all reviews hides the tab bar on a compact width, reads again whenever the coach-changes version
  moves (`viewModel.refreshIfStale()`), starts over on pull-to-refresh (`viewModel.refresh()`), and asks for the
  next page as the last card appears, while `canLoadMore`
  (`lily/Features/Coaches/Views/CoachReviewsView.swift:CoachReviewsView.body`).
- The report sheet on the list is the page's own sheet.

Identifiers: `coachReviewSheet`, `coachReviewStar(_:)`, `coachReviewTag(_:)`, `coachReviewPost`,
`coachReviewNotNow`, `coachReviews`, `coachWriteReview`, `coachReviewsSeeAll`, `coachReviewsRetry`,
`coachReview(_:)`, `coachReviewReport`.

## Side Effects

- Writes: the post through `CoachReviewViewModel`; a refusal shows in the sheet's popup.
- Reads: `CoachReviewsViewModel.refreshIfStale`, `refresh` and `loadMore`.
- Sheets: the report sheet (`ReportSheet`) on the list; on a coach's page the report is that page's.
- Navigation: "See all reviews" pushes `CoachReviewsDestination`.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/CoachReviewViewModelTests.swift`: the sheet's model.
- `lilyTests/Coaches/CoachReviewsViewModelTests.swift`: the list of all reviews.
- `lilyTests/Coaches/ReviewPromptTests.swift`, `lilyTests/Coaches/ReviewPromptSessionTests.swift`: the
  presentation and the prompt.
- `lilyTests/Coaches/CoachReviewCodingTests.swift`, `lilyTests/Coaches/MockReviewRulesTests.swift`: what a review
  carries and who may write one.
- UI: `lilyUITests/LilyCoachReviewTests.swift` (the sheet, the prompt, the report), `lilyUITests/LilyCoachesTests.swift`
  (the reviews on a coach's page and the list of all).
