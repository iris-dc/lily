# Coaches: ViewModels, part 1: Find, a coach's page, reviews, the share sheet and the panes' counts

Source: `lily/Features/Coaches/ViewModels/` (the files named below). One part of the directory's contract; the
head and the index of the parts are in [`EGM.md`](EGM.md).

The view models of the screens anyone reads: Find's list with its search and filter, a coach's page, the list of
every review, the review form, the share sheet, and the numbers in the titles of the Coaches root's panes. Each
is `@Observable` on the main actor, takes its collaborators as protocols, and reports a failure once to
`ErrorCenter`.

## Interface

- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel`: drives Find: the listed
  coaches around the user as the backend ranks them, narrowed on the device by the search field and the filter;
  owned by `ShellLists` for the app's lifetime.
  - State: `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.coaches`, `filter`,
    `query`, `isLoading`, `userLocation`, `contentSport`, `freshness`, `stalenessReason`.
  - Loads: `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale()`,
    `load()`, `loadIfStaleNearTheUser()`, `loadUserLocation()`, `replace(_:)`, `clear()`, `distanceText(for:)`.
  - The filter and what the screen shows:
    `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.updateFilter(_:)`,
    `lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches`,
    `isInitialLoad`, `loadFailed`, `awaitsAnswerForSport`, `state`, `priceScale`, `priceCurrencyCode`,
    `clearFilter()`, `filterLine`, `showEverything()`, `filterPanelOpened()`.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel`: a coach's page: the coach as
  the opener holds them, else as the session's cache does, then as the backend answers, with the newest reviews
  beside; decides what the pinned bar offers and opens the direct conversation.
  - State: `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.destination`,
    `coachID`, `coach`, `isGone`, `loadFailed`, `title`, `intro`, `state`, `isOwnPage`.
  - What the page offers:
    `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.shareLink`, `share`, `chat`,
    `booking`, `packs`, `sessionToReview`, `canReport(_:)`, `canReportPhotos`, `avatarReportTarget`.
  - Reviews: `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviews`,
    `hasLoadedReviews`, `reviewsFailed`, `shownReviews`, `reviewsDestination`.
  - Actions: `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load()`, `retry()`,
    `message()`, `noteGuestAsk(_:)`.
  - The area: `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.area`,
    `lily/Features/Coaches/ViewModels/CoachPageViewModel+Area.swift:CoachPageViewModel.areaSpot`, `areaLine`,
    `nameArea()`.
- `lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea`: roughly where a coach without a venue
  works, in words, as the reader's device names the spot: `name(for:)`, `load(for:)`.
- `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel`: every review of a coach,
  newest first, a page at a time: `coach`, `reviews`, `isLoadingMore`, `canLoadMore`, `canReport(_:)`,
  `refreshIfStale()`, `loadMore()`, `fillIfEmpty()`, `refresh()`.
- `lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel`: the review of one finished
  session: `booking`, `draft`, `isPosting`, `isDone`, `title`, `sessionLine`, `stars`, `isWriting`,
  `isTextTooLong`, `canPost`, `text`, `rate(_:)`, `isChosen(_:)`, `toggle(_:)`, `post()`.
- `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel`: the share sheet of a coach's
  page; `Identifiable`, one model per presentation: `init(coach:pasteboard:logger:sleep:drawing:)`, `coachID`,
  `name`, `headline`, `link`, `code`, `justCopied`, `shareRequest`, `copy()`.
- `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts`: what waits for the caller's answer
  on each pane of the Coaches root: `waiting(on:at:)`, `title(of:at:)`.

## Invariants

### Find

- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel` starts from the snapshot kept
  for the caller under `AppConfig.Lists.coachesSnapshot` only when it is asked for the sport the stored filter
  names; the snapshot is a first-frame hint, and `freshness` still says the list never loaded.
- The filter starts as the stored one, judged in the user's currency, and changes only through
  `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.updateFilter(_:)`, which keeps
  it in `CoachFilterStore` and drops a price cap in another currency.
- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStale()` loads once per
  `AppConfig.Lists.staleAfter`, or sooner when anything of coaches changed (`ChangeTracker`), the caller
  changed, the position is not the one the content is loaded for, or the filter names another sport; a failed
  load waits `AppConfig.Lists.retryAfterFailure` unless the filter by then names another sport than the one that
  failed.
- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load()` joins a run in flight;
  the run is the list's own task, so a caller cancelled meanwhile takes no request down with it.
- A run asks again at once when what landed while a request is out (a sport, a sign-in, a position) makes its
  answer stale; a failed request earns another only when the filter names another sport than the one that failed
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.runLoads(_:)`).
- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.loadIfStaleNearTheUser()` gives
  the position `AppConfig.Location.firstFixWait` at most before the list is asked for.
- The sport is the one criterion sent to the backend; the search text and every other criterion are judged on
  the device and never sent
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.query`).
- An answer for a signed-in caller that lands after they signed out is dropped; every list answer goes into
  `CoachCache` and into the snapshot under the caller it belongs to
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad(near:sport:)`).
- A list answer keeps, for a coach whose page is read within `AppConfig.Coaches.nextFreeHintLifetime`, the next
  free start that page read (`PageReadStarts`).
- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.replace(_:)` takes a coach as
  their page just read them: replaced in place, removed when they paused, and never added when the list does not
  hold them.
- `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.clear()` disowns a load still
  out (its generation no longer matches), empties the list and the search, and keeps the filter: it is the
  device's, not the account's.
- `lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.visibleCoaches` keeps the
  backend's order; the search answers by the name, the headline and the sports' names, by the app's one search
  rule (`matchesSearch`).
- `lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.state` waits while
  nothing is known yet, and while the held coaches are asked for another sport than the filter names; a failed
  load ends the wait; the rest is `CoachFindState.resolve`.
- `lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift:CoachListViewModel.filterPanelOpened()`
  drops a cap kept from before the user changed their currency.
- Logs: "Loaded N coaches" at info and "Loading coaches failed" at error under `.coaches`, the stale-check lines
  at debug under `.cache`; never the search text or the criteria
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.performLoad(near:sport:)`).

### A coach's page

- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.coach` is the page's own read,
  else the opener's copy, else the cache's, which the fetch-ahead may fill while the page is open; what the page
  shows stays while a read runs and when it fails.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load()` reads the coach and the
  first page of reviews side by side on every appearance; one popup at most: the reviews' failure is reported
  only when the coach answered.
- A read that answers stores the coach in the cache, hands it to the list behind the page (`onChange`) and
  records one `coach_viewed` per screen instance, never for the coach's own page
  (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.apply(_:)`).
- `.coachNotFound` sets `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.isGone`,
  removes the coach from the cache, records a change so the lists read again, and is reported; the page closes
  on what it draws and asks no more.
- Any other failure keeps what is on screen as the page's own copy, so the cache's eviction or the session's
  sweep takes nothing off the screen;
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.loadFailed` is true only with
  nothing to show.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.retry()` does nothing while a
  read is out.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.share` is one value from the
  opener's copy to the backend's answer: `.sheet` on the caller's own page, `.link` on anyone else's, `.awaited`
  until a coach is on screen, and `.none` once the first read failed with nobody on screen or the coach is gone.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.chat` is `.none` without the
  chat feature (`AppConfig.FeatureFlags.chat`), without a coach and on the caller's own page;
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.booking` is `.none` for a coach
  who takes no bookings and on the caller's own page; a guest gets `.signIn`;
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.packs` follows the booking.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message()` opens the
  conversation only while the page still stands for the caller who asked (`PlaceKeeping`): one that answers
  after the page is left, or after the session, opens nothing.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReportPhotos` is anyone
  signed in but the coach;
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.canReport(_:)` anyone signed in
  but the review's author.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.shownReviews` are the first
  `AppConfig.Coaches.pageReviewCount`;
  `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.reviewsDestination` is `nil`
  while the page shows every review, and a first page that names a next one has more behind it whatever the
  count says.
- `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.noteGuestAsk(_:)` logs what a
  guest asked for under `.auth` ("Guest asked to"), in the words of `CoachGuestAsk`.
- `lily/Features/Coaches/ViewModels/CoachPageArea.swift:CoachPageArea.load(for:)` asks the device's geocoder
  once per page and spot, never for a coach with a venue or a name already known, and not again after a failure,
  which is quiet; a cancelled ask counts as not asked; a name found is kept with the cached coach.

### Reviews, the review form and the share sheet

- `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel` starts from the reviews
  the page handed over, so its first request is the page after them.
- `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore()` sends one
  request at a time, never repeats a review two pages both carry, and goes on while a page added nothing and
  names a next one, for `AppConfig.Coaches.reviewPagesPerAsk` pages at most.
- `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refresh()` reads the coach
  and the first page together and replaces both; a page still out when a refresh starts is dropped;
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.refreshIfStale()` starts
  over only when anything of coaches changed after the list is read.
- `lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.post()` goes through
  `BookingWriting.review`, which reports a failure itself; a second tap while it is out is dropped; the sheet is
  done once the review is posted, or once the store's copy of the booking says it can no longer be reviewed; a
  store that holds no copy says nothing, and what is typed stays.
- `lily/Features/Coaches/ViewModels/CoachReviewViewModel.swift:CoachReviewViewModel.rate(_:)` takes stars within
  `AppConfig.Coaches.starsRange`; nothing changes while a post is out.
- `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.init(coach:pasteboard:logger:sleep:drawing:)`
  is `nil` for a coach whose id no link carries; a QR code that cannot be drawn leaves the link alone and logs a
  warning; nothing here asks the network.
- `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.copy()` puts the link on the
  pasteboard and raises
  `lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.justCopied` for
  `AppConfig.AssociatedLinks.copiedDuration`.

### The panes' counts

- `lily/Features/Coaches/ViewModels/CoachPaneCounts.swift:CoachPaneCounts.waiting(on:at:)` asks the backend
  nothing and reports nothing: My sessions counts the bookings whose proposed time the caller must answer,
  Coaching the dashboard's waiting bookings plus the pack requests to answer, Find nothing; each is judged at
  the moment the root names, so a title and the heading under it turn together.

## Side Effects

- Network, through `CoachRepository`: the list
  (`lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel.load()`), a coach and its
  reviews (`lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.load()`,
  `lily/Features/Coaches/ViewModels/CoachReviewsViewModel.swift:CoachReviewsViewModel.loadMore()`); through
  `BookingWriting`: the review; through `ConversationStarting`: the direct conversation.
- Disk: the list's snapshot (`ListSnapshotStore`) and the filter (`CoachFilterStore`), both written by
  `lily/Features/Coaches/ViewModels/CoachListViewModel.swift:CoachListViewModel`.
- Other state: `CoachCache.store` and `remove`, `ChangeTracker.recordChange` for a coach who is gone, the
  interaction recorder's `coach_viewed`, the device's location service and geocoder, the pasteboard
  (`lily/Features/Coaches/ViewModels/CoachShareViewModel.swift:CoachShareViewModel.copy()`).
- Popup: one report per failed load to `ErrorCenter`; the area's failure and a guest's ask report nothing.
- Navigation: `lily/Features/Coaches/ViewModels/CoachPageViewModel.swift:CoachPageViewModel.message()` hands the
  conversation to `onConversation`, which pushes it over the page.

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `CoachListViewModelTests.swift`,
`CoachListFilterTests.swift`, `CoachListSportChangeTests.swift`, `CoachesFreshStampTests.swift`,
`PageReadStartsTests.swift`, `CoachPageViewModelTests.swift`, `CoachPageAreaTests.swift`,
`CoachPagePacksTests.swift`, `CoachPageShareTests.swift`, `CoachGoneTests.swift`, `CoachCacheTests.swift`,
`CoachReviewsViewModelTests.swift`, `CoachReviewViewModelTests.swift`, `CoachShareViewModelTests.swift`,
`CoachPaneCountsTests.swift`, `CoachesSegmentTitleTests.swift`. UI: `lilyUITests/LilyCoachesTests.swift` with
its `+ActiveFilter`, `+Link`, `+Packs`, `+Photos` and `+Share` files, `LilyCoachReviewTests.swift`.
