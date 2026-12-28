# Coaches: Views: a coach's page

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachPageView`, `CoachPageBar`, `CoachPageSections`, `CoachPagePhotoViews`, `CoachPlaceViews`,
`CoachOfferPackRows`.

A coach's page as anyone reads it: the header, three numbers, the photos, About, the prices with each offer's
packs, the place, the reviews, and the pinned bar with the chat and "Book a session". `CoachPageViewModel`
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) decides what is offered; these views draw it. They never offer a
guest a write (a guest is asked to sign in), never present the request's sheet themselves (the tab does), and
never ask for a position of their own. The reviews' section is in [`EGM-Reviews.md`](EGM-Reviews.md).

## Interface

- `lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView`: the page, built for a `CoachDestination` by
  `coachDestinations` with its model and the root's dependencies.
- `lily/Features/Coaches/Views/CoachPageBar.swift:CoachPageBar`: the pinned bar (`viewModel`, `onGuestAsk`).
- `lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero`: the centred top of the page, from a `Coach` or
  from a `CoachIntro`; `reportingPhoto(_:)` makes its circle reportable.
- `lily/Features/Coaches/Views/CoachPageSections.swift:CoachStatsRow`: the rating, the reviews and the sessions
  given.
- `lily/Features/Coaches/Views/CoachPageSections.swift:CoachPricesSection`: one row per offer with its packs
  (`offers`, `packs`, `onPack`); also drawn by the become-a-coach flow's last look.
- `lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachOfferPackRows` and
  `lily/Features/Coaches/Views/CoachOfferPackRows.swift:CoachPriceNote`: an offer's packs under its price, and a
  quiet line of the prices beside its mark.
- `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachCover`,
  `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoStrip`,
  `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:ViewedCoachPhoto`: the cover behind the header, the strip
  of the other photos, and which photo is open full screen.
- `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:coverBarTitle(_:hasCover:)` and
  `lily/Features/Coaches/Views/CoachPagePhotoViews.swift:coachPhotoViewer`: the bar's title over a cover, and the
  full-screen viewer with its report.
- `lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection`,
  `lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceCard`,
  `lily/Features/Coaches/Views/CoachPlaceViews.swift:MeetingPointLine`: where the coach works, in words and on the
  map; the card and the line are reused by the flow's last look and by a session's page.

## Invariants

- The page hides the tab bar on a compact width and pins `CoachPageBar` with `pinnedBottomBar`
  (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.body`).
- The page reads on every appearance and whenever the coach-changes version moves
  (`.task(id: coachChanges.version)` calling `viewModel.load()`).
- The page opens on whatever is known: the whole page from a copy, the header alone from a `CoachIntro`, and
  otherwise a `LoadingSpace` until the read answers; what arrives fades in (`arrivalFade`); a failed read with
  nothing to draw shows the retry (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.screenPhase`).
- A coach found gone (`viewModel.isGone`) takes down a pack request still to send for that coach and dismisses
  the page.
- A coach read anew takes down a pack request the fresh coach no longer offers
  (`RequestSheetHost.takeDown(outdatedBy:)`).
- The area of a coach without a venue is named by a task keyed on `viewModel.areaSpot`.
- The distance shown is the one Find's list holds (`dependencies.lists.coaches.distanceText(for:)`).
- A guest's tap on the chat, on "Book a session" or on a pack's row notes the ask in the model
  (`noteGuestAsk`) and raises the sign-in sheet; nothing else happens
  (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askToSignIn`).
- A signed-in caller's tap on a pack's row logs the ask with ids and raises "Get a pack" on the tab's sheet
  (`dependencies.packSheet.raise`), only while `viewModel.packs` is `.open`
  (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.askForPack`).
- "Write a review" opens the shell's one review sheet through `ReviewPrompt.open`; it is offered only while the
  model names a session to review.
- The report sheet (a review's or a photo's) is the page's own sheet; the page reads again when it goes down.
- The share item stands in the bar before the coach arrives, disabled until then. Anyone's page hands the link
  to the app's share presenter; the caller's own page raises `CoachShareSheet`
  (`lily/Features/Coaches/Views/CoachPageView.swift:CoachPageView.share`).
- The bar draws nothing on the caller's own page. Where no booking is offered the chat takes the primary slot;
  otherwise the chat is a glass circle beside "Book a session"
  (`lily/Features/Coaches/Views/CoachPageBar.swift:CoachPageBar.buttons`).
- "Book a session" is a `NavigationLink(value: CoachScheduleDestination(coach:))` while booking is open; for a
  guest it is a button that hands the ask back to the page.
- The chat opens through `viewModel.message()`; the conversation is pushed on the page's stack.
- The book label is its title while that fits one line and the glyph alone otherwise; VoiceOver gets the title
  either way.
- Before the coach is read the hero keeps the headline's line free, so nothing under the header moves when it
  arrives (`lily/Features/Coaches/Views/CoachPageSections.swift:CoachHero.title`).
- A hold on the hero's circle offers the photo's report only where the page allows it; with a report on offer the
  circle is an accessibility element with that action.
- `CoachStatsRow` stands its numbers side by side while they fit, and one under the other at the largest type
  sizes; no number is shrunk or cut.
- A pack's row is a button with a chevron only where the pack can be asked for (`CoachPageOffer`); otherwise it
  is a plain line; an offer without packs draws no rows.
- The cover is the first photo, spans the page's width and reaches up under the bar; over a cover the bar holds
  no title until the cover has scrolled away (`lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoverBarTitle`).
- The strip draws nothing for a coach with one photo or none.
- A photo's report from the full-screen viewer lowers the cover first and raises the report sheet after it
  (`lily/Features/Coaches/Views/CoachPagePhotoViews.swift:CoachPhotoViewing`).
- A coach without a venue has no map: the place is one line that it is to be agreed, with the area's name over
  it once the device named it (`lily/Features/Coaches/Views/CoachPlaceViews.swift:CoachPlaceSection`).
- Identifiers: `coachPageShare`, `coachActionChat`, `coachActionBook`, `coachStats`, `coachPrices`,
  `coachOffer(_:)`, `coachPagePack(offerID:sessions:)`, `coachPageCover`, `coachPagePhoto(_:)`,
  `coachPageAvatar`, `coachPageAvatarReport`, `coachPageMeetingPoint`, `coachPagePlaceAgreed`.

## Side Effects

- Navigation: pushes `CoachScheduleDestination` and `CoachReviewsDestination` by value; the conversation with the
  coach is pushed by the model; a gone coach's page dismisses itself.
- Sheets: the sign-in sheet, the report sheet, the share sheet and the photos' full-screen cover are the page's
  own; "Get a pack" is raised on the tab's `PackRequestSheetHost`; the review sheet through `ReviewPrompt`.
- Reads: `CoachPageViewModel.load` and `nameArea`.
- Logs: one info line in `.coaches` when a pack is asked for (ids and the pack's size).
- The system's share goes through the app's share presenter.

## Verification

- `lilyTests/Coaches/CoachPageViewModelTests.swift`, `lilyTests/Coaches/CoachPagePacksTests.swift`,
  `lilyTests/Coaches/CoachPageShareTests.swift`, `lilyTests/Coaches/CoachPageAreaTests.swift`,
  `lilyTests/Coaches/CoachGoneTests.swift`: what the page draws and offers.
- `lilyTests/Coaches/PackSheetHostTests.swift`: the pack request taken down for an outdated or gone coach.
- UI: `lilyUITests/LilyCoachesTests.swift` (the page, the bar, the numbers, the prices),
  `lilyUITests/LilyCoachesTests+Packs.swift` and `lilyUITests/LilyCoachSetupTests+Packs.swift` (the packs' rows),
  `lilyUITests/LilyCoachesTests+Link.swift` and `lilyUITests/LilyCoachesTests+Share.swift` (the share),
  `lilyUITests/LilyCoachesTests+Photos.swift` and `lilyUITests/LilyUITestCase+Photos.swift` (the cover, the strip,
  the reports), `lilyUITests/LilyCoachBookingTests+Venue.swift` (the place).
