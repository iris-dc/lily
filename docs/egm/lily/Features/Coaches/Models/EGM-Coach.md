# Coaches: Models, part 1: the coach, offers, the filter, reviews, photos, routes and wire payloads

Source: `lily/Features/Coaches/Models/` (the files named below). One part of the directory's contract; the head
and the index of the parts are in [`EGM.md`](EGM.md).

Plain values: the coach and its offers as the backend sends them, how the cards and the page word them, Find's
filter and its scales, a review, a coach's photos, the values the Coaches screens are pushed by, and every
request body of the coaches' routes. Nothing here asks the network, reads the disk or holds a reference to a
store; all types are `nonisolated` and `Sendable` except `PendingCoachPhoto`, which carries a `UIImage`.

## Interface

### The coach and its offers

- `lily/Features/Coaches/Models/Coach.swift:Coach`: the backend's `Coach`, decoded directly: a user who offers
  sessions, found by a spot, with a venue's name only when they work at one.
  - Wire fields: `lily/Features/Coaches/Models/Coach.swift:Coach.id`, `displayName`, `headline`, `about`,
    `types`, `locationName`, `latitude`, `longitude`, `meetingPoint`, `timeZone`, `offers`, `rating`,
    `sessionCount`, `listed`, `availableDays`, `nextFreeAt`, `weeklyHours`, `invitationText`, `createdAt`,
    `avatar`, `photos`.
  - Derived: `lily/Features/Coaches/Models/Coach.swift:Coach.coordinate`, `zone`, `isNew`, `shortestOffer`,
    `offer(id:)`, `distance(from:)`.
  - Copies the mock stores and answers:
    `lily/Features/Coaches/Models/Coach.swift:Coach.read(nextFreeAt:includingHours:)`, `replacingUser(_:with:)`,
    `rated(_:)`, `countingSessions(_:)`, `settingInvitationText(_:)`, `saving(_:at:named:)`,
    `holding(_:avatar:)`.
- `lily/Features/Coaches/Models/Coach.swift:CoachOffer`: one kind of session a coach sells: a name, a length, a
  price paid on the spot and the packs it lists.
  - `lily/Features/Coaches/Models/Coach.swift:CoachOffer.id`, `name`, `minutes`, `price`, `packs`, `isFree`,
    `hasValidLength`, `hasSameTerms(as:)`, `newID()`.
- `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venueName`, `venue`, `placeLine`, `areaSpot`,
  `shownDistance(from:)`: the venue read off the flat place, and the distance as a card says it.
- `lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.priceText`, `lengthText`, `termsText`,
  `lily/Features/Coaches/Models/CoachFacts.swift:Coach.priceLine`, `nextFreeLine(now:calendar:)`: a coach and an
  offer as the cards and the page word them.
- `lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays`: the week's days as ISO numbers for the filter's
  chips: `ordered(calendar:)`, `shortName(_:locale:)`.
- `lily/Features/Coaches/Models/CoachRating.swift:CoachRating`: a coach's reviews in numbers: `count`,
  `average`, `distribution`, `none`, `hasReviews`, `adding(stars:)`, `removing(stars:)`, `share(of:)`.
- `lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome`: how a save of the caller's coach
  ended: `.stored`, `.nameRequired`, `.existing`, `.notStored`, and `coach`.
- `lily/Features/Coaches/Models/NamedArea.swift:NamedArea`: a spot and what the device's geocoder calls its
  surroundings.

### The page, its share and its routes

- `lily/Features/Coaches/Models/CoachPageOffer.swift:CoachPageOffer`: what a coach's page offers the caller for
  the chat and for the booking: `.none`, `.signIn`, `.open`;
  `lily/Features/Coaches/Models/CoachPageOffer.swift:CoachGuestAsk` names what a guest asked for, in the log's
  words; `lily/Features/Coaches/Models/CoachPageOffer.swift:Coach.takesBookings`.
- `lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare`: what the share in the page's bar does:
  `.awaited`, `.none`, `.link`, `.sheet`, with `isOffered` and `isReady`;
  `lily/Features/Coaches/Models/CoachPageShare.swift:ShareRequest.coachPage(_:coachID:)`.
- `lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink`: the link to a coach's page:
  `init(coachID:)`, `init(url:)`, `url`, `isCoachID(_:)`.
- `lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination`: a coach's page pushed by value: the
  id, with the opener's copy (`init(coach:)`) or what a booking knows of the coach (`init(booking:)`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachIntro`).
- `lily/Features/Coaches/Models/CoachDestinations.swift:CoachReviewsDestination`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachScheduleDestination`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachPhotoStep`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachOfferRoute`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachRuleRoute`: the other pages of the feature, pushed
  by value.
- `lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment`: the Coaches root's panes (`.find`,
  `.mySessions`, `.coaching`): `offered(isCoach:)`, `title`, `title(waiting:)`.
- `lily/Features/Coaches/Models/CoachesSheet.swift:CoachesSheet`: what the Coaches tab presents over itself
  (`.wizard`, `.signIn`); `WizardPresentable`.
- `lily/Features/Coaches/Models/CoachDoorPlacement.swift:CoachDoorPlacement`: how Find offers the way into
  coaching: `.hidden`, `.card`, `.row`.
- `lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileRow`: the profile's row into coaching
  (`.become`, `.coaching`) with its title and subtitle;
  `lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow` picks it.
- `lily/Features/Coaches/Models/CoachIntroStatement.swift:CoachIntroStatement`: the four statements the
  become-a-coach flow opens with, each a symbol, a title and a message.
- `lily/Features/Coaches/Models/HelloLine.swift:HelloLine`: a ready line of "Say hello" (`first-session`,
  `what-to-bring`, `where-to-meet`) and `text`;
  `lily/Features/Coaches/Models/HelloLine.swift:String.calledName`: the name a person is called by in a line to
  them.
- `lily/Features/Coaches/Models/WrittenName.swift:WrittenName`: a person's first name as someone writes it by
  hand in a line to them: `init(_:)`, `stands(in:)`.

### Find's filter

- `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter`: which coaches Find shows out of the ones it
  loaded: `sport`, `maxDistanceMeters`, `maxPrice`, `minRating`, `days`, `isActive`, `activeCount`,
  `matches(_:from:)`, `toggle(day:)`, `clear()`, `judged(in:)`.
- `lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter`: the filter as it is kept
  between launches, as JSON: `init(_:)`, `filter`.
- `lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine`: the filter in words for the section that
  says it is on: `parts`, `text`.
- `lily/Features/Coaches/Models/CoachFilterScales.swift:CoachDistanceScale` and
  `lily/Features/Coaches/Models/CoachFilterScales.swift:CoachRatingStops`: the distance slider (kilometres over
  metres) and the rating slider (stops over floors), each with the mapping both ways.
- `lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale`: what the price slider spans:
  `init(coaches:currencyCode:cap:)`, `position(of:)`, `cap(at:)`;
  `lily/Features/Coaches/Models/CoachPriceScale.swift:Coach.cheapestPrice(in:)`.
- `lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState`: what Find shows under its search field
  (`.loading`, `.failed`, `.empty`, `.nothingMatches`, `.list`), by
  `resolve(isWaiting:loadFailed:hasCoaches:hasVisibleCoaches:isNarrowed:)`.
- `lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm`: whether Find's filter form is up:
  `isPresented`, `paneChanged(to:)`.

### Reviews and photos

- `lily/Features/Coaches/Models/CoachReview.swift:CoachReview`: the backend's `Review`: stars, tags, an optional
  text, the author's name at the time of the review, the offer's name, `mine`; `isMine`, `canBeReported(by:)`,
  `shownTags`, `read(signedIn:)`.
- `lily/Features/Coaches/Models/CoachReview.swift:ReviewTag`: a quick tag on a review, a `WireNamedKind` with
  `unknown(String)`; `known`, `wireName`, `displayName`.
- `lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto`: one of a coach's photos: the photo, its small copy
  and its pixel size; `photo`, `aspect`, `longestSide(filling:)`.
- `lily/Features/Coaches/Models/PendingCoachPhoto.swift:PendingCoachPhoto`: a picture on its way to the coach's
  photos, as its tile draws it: `.uploading(share)`, `.failed`, `.ready`, and `State.queued`.
- `lily/Features/Coaches/Models/PhotoLift.swift:PhotoLift`: a photo while a finger carries its tile:
  `target(at:among:frames:)`.

### Wire payloads (request bodies)

- `lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload`: `PUT /api/me/coach`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:HoursOverridePayload`: `PUT /api/me/coach/overrides/{date}`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`: `POST
  /api/coaches/{coachId}/bookings`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:PackRequestPayload`: `POST /api/coaches/{coachId}/packs`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:ProposeTimePayload`: `POST /api/bookings/{id}/proposal`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:ProposalAnswerPayload`: `POST
  /api/bookings/{id}/proposal/accept` and `.../decline`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:SessionNotesPayload`: `PUT /api/bookings/{id}/notes`.
- `lily/Features/Coaches/Models/CoachPayloads.swift:ReviewPayload`: `POST /api/bookings/{id}/review`.
- `lily/Features/Coaches/Models/CoachInvitationPayloads.swift:ApproveBookingPayload`: `POST
  /api/bookings/{id}/approve`.
- `lily/Features/Coaches/Models/CoachInvitationPayloads.swift:CoachInvitationPayload`: `PUT
  /api/me/coach/invitation`.
- `lily/Features/Coaches/Models/CoachPhoto.swift:AddCoachPhotoPayload`: `POST /api/me/coach/photos`;
  `lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhotoOrderPayload`: `PUT /api/me/coach/photos`.

## Invariants

### The coach and its offers

- `lily/Features/Coaches/Models/Coach.swift:Coach` keeps the backend's key names and optionality; its
  hand-written `init(from:)` reads a missing `about` as empty and missing `photos` as none, so a coach who wrote
  nothing never fails the list.
- The place travels flat: the spot (`latitude`, `longitude`) is always there, `locationName` only for a coach
  who works at a venue, and `meetingPoint` never without a venue
  (`lily/Features/Coaches/Models/Coach.swift:Coach.meetingPoint`).
- `lily/Features/Coaches/Models/Coach.swift:Coach.weeklyHours` and
  `lily/Features/Coaches/Models/Coach.swift:Coach.invitationText` are on the caller's own coach alone;
  `lily/Features/Coaches/Models/Coach.swift:Coach.read(nextFreeAt:includingHours:)` drops the hours for any
  other reader.
- `lily/Features/Coaches/Models/Coach.swift:Coach.zone` reads a zone name the device does not know as GMT; the
  instants still hold.
- `lily/Features/Coaches/Models/Coach.swift:Coach.countingSessions(_:)` never goes below none.
- `lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)` takes everything a coach may set from the
  draft (a blank venue is none, a meeting point is kept only with a venue, the spot as `CoachDraft.storedSpot`
  keeps it) and keeps the rating, the count, the creation, the photos, the avatar and the usual invitation; the
  name is the account's when one is given.
- `lily/Features/Coaches/Models/Coach.swift:CoachOffer.id` is a lower-case UUID the coach's device chose and is
  kept across edits, so a booking's snapshot names the offer
  (`lily/Features/Coaches/Models/Coach.swift:CoachOffer.newID()`).
- An offer without packs carries no `packs` key: an empty list reads and writes as none, so an offer equals
  itself as it is sent (`lily/Features/Coaches/Models/Coach.swift:CoachOffer.packs`).
- `lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasValidLength` is within
  `AppConfig.Coaches.offerMinutesRange` on `AppConfig.Coaches.offerMinutesStep`.
- `lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasSameTerms(as:)` compares the id, the length and the
  price; the name is not part of what a request agreed to.
- `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venueName` reads a blank name as none;
  `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.venue` is `nil` for a coach without one, whose spot is
  the centre of an area and no place to send anybody to.
- `lily/Features/Coaches/Models/Coach+Venue.swift:Coach.shownDistance(from:)` is as measured to a venue, and to
  an area in whole steps of `AppConfig.Coaches.areaDistanceStepMeters`, never less than one; `nil` while the
  user's position is unknown.
- `lily/Features/Coaches/Models/CoachFacts.swift:Coach.priceLine` compares amounts within one currency only: a
  coach who lists offers in two is given the lowest of each, in the offers' order; a free offer beside priced
  ones is named beside them; "from" appears only when a dearer offer exists in that currency.
- `lily/Features/Coaches/Models/CoachFacts.swift:Coach.nextFreeLine(now:calendar:)` names a start inside the
  coming week (`AppConfig.Coaches.weekLength` days) by weekday and time, a later one with its date, in the
  calendar's zone; "No free times" without one.
- `lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays.ordered(calendar:)` starts from the calendar's
  first weekday and counts ISO days, Monday 1.
- `lily/Features/Coaches/Models/CoachRating.swift:CoachRating.init(distribution:)` computes the mean to one
  decimal, halves up, in integer tenths, as the backend does; `average` is absent while nobody reviewed.
- `lily/Features/Coaches/Models/CoachRating.swift:CoachRating.adding(stars:)` and
  `lily/Features/Coaches/Models/CoachRating.swift:CoachRating.removing(stars:)` change nothing for stars outside
  the scale (`AppConfig.Coaches.starsRange`) or where none gave them.
- `lily/Features/Coaches/Models/NamedArea.swift:NamedArea` keeps a name with the spot it is asked about, so it
  is never read for another one.

### The page, its share and its routes

- `lily/Features/Coaches/Models/CoachPageOffer.swift:Coach.takesBookings` is `listed`: a paused coach refuses a
  session and a pack alike.
- `lily/Features/Coaches/Models/CoachPageShare.swift:CoachPageShare.isReady` is false for `.awaited` and
  `.none`; `.awaited` keeps the bar's item in place while the page's read may still bring a coach.
- `lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.init(url:)` accepts one shape only: a link
  of the app's (`AssociatedLink`) whose path is `AppConfig.CoachLinks.pathPrefix` and one segment that matches
  `AppConfig.CoachLinks.coachIDPattern`; the path is read as written, so a percent-encoded spelling is refused;
  a query and a fragment are let through and never read.
- `lily/Features/Coaches/Models/CoachShareLink.swift:CoachShareLink.url` is `nil` for an id no link can carry,
  so the app never hands out a link it would not open; the id is no secret and may be logged.
- `lily/Features/Coaches/Models/CoachDestinations.swift:CoachIntro.shownName` is the localized "Deleted user"
  once the account behind the coach is gone (`Tombstone.displayName`).
- `lily/Features/Coaches/Models/CoachDestinations.swift:CoachReviewsDestination` hands over the reviews the page
  already loaded and the cursor of what comes after them, so the list opens on content.
- `lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.offered(isCoach:)` offers Find and My
  sessions to anyone and Coaching to a coach, in declaration order.
- `lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.title(waiting:)` appends the count only when
  at least one thing waits for the caller's answer.
- `lily/Features/Coaches/Models/CoachProfileRow.swift:CoachProfileStore.profileRow` is `.coaching` for a coach,
  `.become` for a caller the backend answered is none, and `nil` while that read is out or failed.
- `lily/Features/Coaches/Models/HelloLine.swift:HelloLine` is named in identifiers and log lines by its raw
  value, never by its words.
- `lily/Features/Coaches/Models/HelloLine.swift:String.calledName` is the first word of a display name; a first
  word that ends in a period is no name to call someone by, so the whole name stands.
- `lily/Features/Coaches/Models/WrittenName.swift:WrittenName.init(_:)` is `nil` for a name with no letter or
  digit and for a first part of one letter; the stem is the name without its last letter, or the whole name at
  `AppConfig.Coaches.nameStemsWholeUpTo` letters or fewer.
- `lily/Features/Coaches/Models/WrittenName.swift:WrittenName.stands(in:)` matches a word that is the name whole
  in any case, or one that begins with a capital, begins with the stem and goes on for at most
  `AppConfig.Coaches.nameEndingLimit` letters; case and diacritics fold and every apostrophe reads as one mark.

### Find's filter

- `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter` at its defaults hides nobody; the sport is also
  what the list is asked for, and every other criterion is judged on the device.
- `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.matches(_:from:)` skips the distance criterion
  without an origin, rather than hiding every coach.
- A price cap passes a free offer always and a priced one only in the cap's currency at or under it; nothing is
  converted, so a coach priced in another currency stays out while a cap is set
  (`lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.maxPrice`).
- `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.minRating` keeps out a coach nobody reviewed;
  `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.days` passes a coach with general hours on any
  chosen day.
- `lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.judged(in:)` drops a price cap set in another
  currency than the user's.
- `lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter` decodes with every key missing;
  `lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter.filter` leaves out a sport this
  build does not know, a rating that is none of `AppConfig.Coaches.Filter.ratingFloors` and a day outside
  `AppConfig.Coaches.weekdays`; the days are stored ascending.
- `lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine.parts` has one part per criterion that is
  set, in the sheet's order, and none at the defaults.
- `lily/Features/Coaches/Models/CoachFilterScales.swift:CoachDistanceScale` spans
  `AppConfig.Coaches.Filter.distanceRangeKilometers`; its far end stands for "any distance" and lifts the
  criterion.
- `lily/Features/Coaches/Models/CoachFilterScales.swift:CoachRatingStops` counts "any rating" as the first stop
  and one stop per floor; a floor the scale does not hold reads as the first stop.
- `lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale.init(coaches:currencyCode:cap:)` spans the
  cheapest to the dearest lowest price on the list in one currency, with a cap in force always on the scale; a
  list at one price runs from nothing up to it; the step is the first of `AppConfig.Coaches.Filter.priceSteps`
  that keeps the stops at `AppConfig.Coaches.Filter.maxPriceStops` or fewer; `nil` when there is nothing to
  span.
- `lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale.cap(at:)` is none at the far end, and
  `lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale.position(of:)` stands at the far end for
  no cap and for one in another currency.
- `lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState.resolve(isWaiting:loadFailed:hasCoaches:hasVisibleCoaches:isNarrowed:)`
  decides in this order: visible coaches are the list; waiting is loading; a failed load shows only while
  nothing is listed; else `.nothingMatches` when the search or the filter narrows, `.empty` when not.
- `lily/Features/Coaches/Models/FindFilterForm.swift:FindFilterForm.paneChanged(to:)` takes the form down for
  any pane but Find, so a form left up never presents itself again unasked.

### Reviews and photos

- `lily/Features/Coaches/Models/CoachReview.swift:CoachReview` carries nobody's user id; `mine` is present and
  true on the signed-in caller's own review and absent otherwise; missing `tags` read as none.
- `lily/Features/Coaches/Models/CoachReview.swift:CoachReview.canBeReported(by:)` is true for anyone signed in
  but the author.
- `lily/Features/Coaches/Models/CoachReview.swift:CoachReview.shownTags` leaves out a tag this build cannot
  name; `lily/Features/Coaches/Models/CoachReview.swift:ReviewTag` keeps such a tag by name so the page still
  decodes.
- `lily/Features/Coaches/Models/CoachReview.swift:CoachReview.read(signedIn:)` drops the mock's mark for a
  guest, as the backend names no review a guest's.
- `lily/Features/Coaches/Models/CoachPhoto.swift:CoachPhoto.aspect` is a square for a photo whose size is not
  known; a coach holds at most `AppConfig.Media.coachPhotosMax` photos and the first is the cover.
- `lily/Features/Coaches/Models/PendingCoachPhoto.swift:PendingCoachPhoto.State.queued` is `.uploading(0)`: an
  upload under way never reads so.
- `lily/Features/Coaches/Models/PhotoLift.swift:PhotoLift.target(at:among:frames:)` answers a photo other than
  the lifted one, and only one of the photos shown.

### Wire payloads

- Optionals are omitted, never sent as `null` or empty: a blank `about`, venue and meeting point
  (`lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload`), a blank note
  (`lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`), no homework
  (`lily/Features/Coaches/Models/CoachPayloads.swift:SessionNotesPayload`), no tags and no text
  (`lily/Features/Coaches/Models/CoachPayloads.swift:ReviewPayload`), a blank invitation
  (`lily/Features/Coaches/Models/CoachInvitationPayloads.swift:CoachInvitationPayload`).
- `lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload.init(draft:)` is `nil` while the draft has
  no spot; the spot is always sent, and a save without a venue leaves the coach with none and with no meeting
  point; the draft's `displayName` is not sent.
- `lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload` sends `clientBookingId` as the
  booking's id, the offer's `minutes` and `price` as the person saw them (no `price` for a free offer), and
  `packId` only for a session taken from a pack.
- `lily/Features/Coaches/Models/CoachPayloads.swift:PackRequestPayload` sends `clientPackId` as the pack's id,
  with `sessions`, `price` and `minutes` as the person saw them.
- `lily/Features/Coaches/Models/CoachPayloads.swift:ProposalAnswerPayload.init(proposalID:)` and
  `lily/Features/Coaches/Models/CoachInvitationPayloads.swift:ApproveBookingPayload.init(message:)` are `nil`
  for an answer that names no proposal and for a blank message: such a request has no body at all.

## Side Effects

- None: no network, disk, log or navigation. The wording members read `AppBranding`, `AppLocale` and
  `LilyTheme.DateStyles`; the scales read `AppConfig.Coaches.Filter`
  (`lily/Features/Coaches/Models/CoachFacts.swift:Coach.nextFreeLine(now:calendar:)`).

## Verification

Run `./scripts/ci.sh unit`. Suites, under `lilyTests/Coaches/` unless a folder is named:

- The coach and offers: `CoachCodingTests.swift`, `CoachModelTests.swift`, `CoachFactsTests.swift`,
  `CoachVenueCodingTests.swift`, `CoachVenueSpotTests.swift`, `CoachStoredSpotTests.swift`,
  `CoachMeetingPointTests.swift`, `CoachNameTests.swift`, `OfferPackTests.swift` (`hasSameTerms`).
- The page and its routes: `CoachShareLinkTests.swift`, `CoachPageShareTests.swift`,
  `CoachesSegmentTitleTests.swift`, `CoachPaneCountsTests.swift`, `CoachDoorHintsTests.swift` (`profileRow`),
  `RequestSentModelTests.swift` (`HelloLine`, `calledName`), `WrittenNameTests.swift`,
  `lilyTests/Chat/MessageLinkOpenerTests.swift`.
- The filter: `CoachFilterTests.swift`, `CoachFilterLineTests.swift`, `CoachFilterScalesTests.swift`,
  `CoachPriceScaleTests.swift`, `CoachListFilterTests.swift`, `FindFilterFormTests.swift`.
- Reviews and photos: `CoachReviewCodingTests.swift`, `MockReviewRulesTests.swift`,
  `CoachPhotosModelTests.swift`, `CoachPhotoWritesTests.swift`.
- Payloads: `RemoteCoachRepositoryTests.swift`, `RemoteCoachVenueTests.swift`, `PackCodingTests.swift`,
  `PackRoutesTests.swift`, `SessionChangeRequestTests.swift`, `BookingSessionChangeCodingTests.swift`,
  `ApproveInviteRequestTests.swift`, `OfferChangedTests.swift`.
