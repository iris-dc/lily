# Coaches: Models

Source: `lily/Features/Coaches/Models/`

## Overview

The pure value types of the Coaches feature (2026-12-06): the wire-shaped records Laurel sends (`Coach`, `CoachOffer`,
`CoachRating`, `WeeklyHours`, `HoursInterval`, `CoachSlot`, `CoachSlots`, `ScheduleDay`, `CoachSchedule`, `Booking`,
`CoachReview`), the tolerant kinds (`BookingStatus`, `BookingRole`, `ReviewTag`), the `Encodable` request bodies, the
inputs of the writes (`CoachDraft` with its on-device validation, `BookingRequest`, `ReviewDraft`), the two wire
scalars a coach's local calendar travels in (`ClockTime`, `CalendarDay`), the backend's slot rules as a value
(`SlotCalendar`) and the week a grid draws (`WeekSpan`, `WeekGrid`). Every type is `nonisolated` and `Sendable`; the
records' fields that the backend moves are `private(set)` and change only through copy-returning functions, the
drafts expose plain `var`s for form bindings. Nothing here performs I/O or reads the clock: every rule that depends
on the time takes `now`, and every rule that depends on a zone takes the zone. Limits come from `AppConfig.Coaches`
(`lily/Config/AppConfig+Coaches.swift`), copy from `AppBranding.Coaches`. The wire contract is section 2 of the
coaches plan (`~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-plan.md`). Consumers:
[`../Implementations/EGM.md`](../Implementations/EGM.md), [`../State/EGM.md`](../State/EGM.md).

Slice Y2 (2026-12-06) added the values of the screens, none of which travels to the backend: the root's panes
(`CoachesSegment`), Find's filter (`CoachFilter`) with the form it is kept in between launches
(`PersistedCoachFilter`) and the span of its price slider (`CoachPriceScale`), what Find shows under its search
field (`CoachFindState`), three navigation values (`CoachDestination`, `CoachReviewsDestination`,
`CoachScheduleDestination`), what a coach's page offers for one of its two actions
(`CoachPageOffer`), and the wording of a card and a page (`CoachFacts.swift`: extensions of `CoachOffer` and
`Coach`, and `CoachWeekdays`). They are `nonisolated` and `Sendable` like the rest, and the filter's knobs are
`AppConfig.Coaches.Filter`. `CoachFacts.swift` words through `AppBranding.Coaches.Find`, `AppBranding.Events.free`,
`LilyTheme.DateStyles` and `AppLocale.locale`. Their consumers are [`../ViewModels/EGM.md`](../ViewModels/EGM.md)
and [`../Views/EGM.md`](../Views/EGM.md); `CoachesSegment` is also the type of `AppNavigation.coachesSegment`
([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)).

Slice Y3 of the coaches plan (2026-12-07, booking and My sessions) added the values of the booking screens, none
of which travels to the backend either: the caller's bookings laid out for My sessions (`SessionsAgenda`, with
the extension of `Booking` that says whether a booking is over, how it stands and which name its coach shows
under), what the schedule page shows for an offer and a week (`CoachScheduleState`) and the wording of days,
times and spans of time on the booking screens (`SessionTimeFormat`). The same slice gave the root a second pane
(`CoachesSegment.mySessions`), added a navigation value (`SessionReviewDestination`, removed 2026-12-07 with
slice Y5: the review of a session is a sheet, not a pushed page), a question a grid
answers about one start (`WeekGrid.isFree(_:)`), an identity for a request so it can be a sheet's item
(`BookingRequest: Identifiable`) and an offer's terms on one line (`CoachOffer.termsText`, worded through
`AppBranding.Groups.caption`). `SessionsAgenda.swift` words through `AppBranding.Coaches.Sessions`, the status
names and `Tombstone`; `SessionTimeFormat` words through Foundation's date styles alone and reads no catalog
key.

Slice Y4 of the coaches plan (2026-12-07, the coach's side) added the values of becoming a coach and of the
coach's own screens. `CoachDraft` now keeps its place as every create draft keeps one (`PlacePickingDraft`,
[`../../Events/Models/EGM.md`](../../Events/Models/EGM.md)): a typed name counts only once the spot was chosen,
from a suggestion or on the map, an optional detail line stands under the address, and the name the wire and the
stored coach carry is `composedLocationName`. `CoachDraft+Editing.swift` holds the edits the wizard and the
editors share (a tap on a sport, an offer saved or deleted, a weekly rule saved or deleted, the rules kept as the
fewest that say the same hours); `CoachOfferDraft` and `HoursRuleDraft` are one offer and one rule as their
editor pages fill them, each with its own issues; `CoachWizardStep` is the become-a-coach flow's path element and
its chrome copy (a `WizardStep`, [`../../Create/Interfaces/EGM.md`](../../Create/Interfaces/EGM.md));
`CoachingAgenda` lays the coach's bookings out for the Coaching pane, with an extension of `Booking` that words
the booker and what was asked for; `CoachHoursFormat.swift` extends `SessionTimeFormat` with the wording of a
rule's hours and weekdays and of how long ago something happened; and a length is worded for any number of
minutes as an offer's is (`CoachOffer.lengthText(minutes:)`), which the editor's slider reads. The same slice gave the root its
third pane (`CoachesSegment.coaching`, a coach's alone) and replaced `BecomeCoachDestination` (becoming a coach
is no pushed page any more, [`../Views/EGM.md`](../Views/EGM.md)) with the values of the coach's own pages
(`CoachingDestination`, `CoachOfferRoute`, `CoachRuleRoute`). Of all this only the draft
travels, as `SaveCoachPayload`. An offer's price is read and judged by `Price` (`parseAmount`, `inputText`,
`isAcceptable(amount:)`, whose limits are `AppConfig.Events.Creation`'s); the rule a new coach is offered first
is `AppConfig.Coaches.firstRuleDays` and `firstRuleHours`; the copy is `AppBranding.Coaches.Become`, `Hours` and
`Dashboard` (`lily/Config/AppBranding+Coaching.swift`).

Slice Y5 of the coaches plan (2026-12-07, reviews and notifications) made a request carry the offer's terms as
the person saw them: a `BookingRequest` is built from a `CoachOffer` and keeps its length and its price beside
its id, `BookingRequestPayload` sends both, and two questions say whether an offer is still what was agreed to
(`BookingRequest.agrees(with:)`, `CoachOffer.hasSameTerms(as:)`). The backend refuses a request for an offer the
coach has changed since (`OFFER_CHANGED`, `AppError.offerChanged`,
[`../../../Core/Errors/EGM.md`](../../../Core/Errors/EGM.md)). The same slice removed
`SessionReviewDestination`: "Rate" opens the review sheet over a `ReviewDraft`
([`../Views/EGM.md`](../Views/EGM.md), [`../ViewModels/EGM.md`](../ViewModels/EGM.md)), so no navigation value
names the review any more.

The review-fix pass (2026-12-07, slice Y6a) changed rules of the values that were here and added none that
travels. Both week grids draw their rows by one rule, the hours that hold something and one marked gap for the
hours between them (`WeekGrid.Line`, `WeekGrid.lines(within:)`, `WeekGrid.stepMinutes`); the coach's own grid
adds the rows a tap can open (`WeekGrid.EditorRows`, whose knobs are `AppConfig.Coaches.scheduleEditorRows` and
`scheduleEditorMargin`; the `covering:` argument is gone) and the booking grid leaves out the starts past the
booking horizon (`WeekGrid.init(slots:span:horizon:)`). My sessions has a fourth list, the declined and
cancelled sessions whose time has not come (`SessionsAgenda.calledOff`). A cancel stamps no answer
(`Booking.cancelling(by:)`) and a read never offers a review of a coach whose account is gone
(`Booking.read(by:now:sessionsTogether:)`), both as the backend does. The price slider's scale takes the cap in
force and exists for a list at one price (`CoachPriceScale.init?(coaches:currencyCode:cap:)`), and a free offer
beside priced ones is named beside them on the price line (`Coach.priceLine`).

Slice Y7 (2026-12-08, a coach is listed under a real name) put the name on the draft and gave a save of the
coach an outcome. `CoachDraft.displayName` is the name the coach is listed under: the account's display name,
which the editor fills from the profile and writes through the profile's rename
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)); it never travels with the coach. `CoachDraft.nameIssues`
judges it by the profile's own limits (`DisplayNameDraft` in `lily/Features/Profile/Models/DisplayNameDraft.swift`,
`AppConfig.DisplayName` in `lily/Config/AppConfig+Profile.swift`) and by the backend's rule for a coach, as
three new cases of `CoachDraft.Issue` that `CoachWizardStep.owning(_:)` gives the about page; `issues` stays
the coach route's own. `CoachSaveOutcome`, in a file of its own, is how a save of the caller's coach ended, for
the screens that lead on from it ([`../Interfaces/EGM.md`](../Interfaces/EGM.md),
[`../State/EGM.md`](../State/EGM.md)), and `Coach.saving(_:at:named:)` lets the mock store a coach under the
account's name ([`../Implementations/EGM.md`](../Implementations/EGM.md)). The name's copy is
`AppBranding.Coaches.Become.message(for:)` (`lily/Config/AppBranding+Coaching.swift`), which words the three
cases as the profile's own editor does.

The corrections of 2026-12-10 (a filter that narrows says so) gave Find's filter a count and its words, neither
of which travels: `CoachFilter.activeCount`, what the filter button counts, and `CoachFilterLine`, the filter
in words for the line on the screen. The line words through `AppBranding.Coaches.Filter`, the shared
`AppBranding.Events.listSeparator` and `captionSeparator`, and Core's `RatingNumber`
([`../../../Core/Localization/EGM.md`](../../../Core/Localization/EGM.md)).

## Interface

- `[lily/Features/Coaches/Models/ClockTime.swift:ClockTime]`: `Hashable, Comparable, Codable, Sendable`. `minutes`
  since midnight (`0...1440`); `init(minutes:)`, `init(hour:minute:)`, `init(_:calendar:)`, `init?(wireText:)`;
  `hour`, `minute`, `wireText`; `adding(minutes:)`, `isOn(step:)`; `midnight`, `endOfDay`, `minutesPerHour`,
  `minutesPerDay`. Travels as one `"HH:mm"` string.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay]`: `Hashable, Comparable, Codable, Sendable`. `year`,
  `month`, `day`; `init(year:month:day:)`, `init(_:in:)` (the day an instant falls on in a zone), `init?(wireText:)`;
  `wireText`, `weekday` (ISO, Monday 1); `start(in:)`, `instant(at:in:) -> Date?`, `moment(of:in:) -> Date`,
  `adding(days:)`, `days(until:)`.
  Travels as one `"yyyy-MM-dd"` string. `rangeItems(days:)` (`CalendarDay+QueryItems.swift`) are the `from` and
  `days` query items of the slots and schedule routes.
- `[lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval]`: `{from, to}` with `isValid`, `contains(_:)`;
  on `[HoursInterval]`: `merged`, `isOpen(at:)`, `toggling(_:step:)`.
  `[lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours]`: `{days, from, to}` with `interval`, `isValid`; on
  `[WeeklyHours]`: `hours(onWeekday:)`, `availableDays`.
- `[lily/Features/Coaches/Models/Coach.swift:Coach]`: `Identifiable, Hashable, Codable, Sendable`. `id` (the coach's
  user id), `displayName`, `deleted: Bool?`, `headline`, `about`, `types: [EventType]`, `locationName`, `latitude`,
  `longitude`, `timeZone` (IANA), `offers`, `rating`, `sessionCount`, `listed`, `availableDays`, `nextFreeAt?`,
  `weeklyHours?` (the caller's own coach only), `createdAt`. A memberwise `init` taking `place: EventLocation`.
  Computed `isDeleted`, `coordinate`, `place`, `zone`, `isNew`, `cheapestOffer`, `shortestOffer`; `offer(id:)`,
  `distance(from:)`, `isCoached(by:)`; copy-returning `read(nextFreeAt:includingHours:)`, `replacingUser(_:with:)`,
  `rated(_:)`, `countingSessions(_:)`, `saving(_ draft: CoachDraft, at coordinate: Coordinate, named name:
  String? = nil)` (the mock's transitions; it was `saving(_:at:)` until 2026-12-08, slice Y7)
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`].
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer]`: `id` (a lower-case UUID the coach's device chose),
  `name`, `minutes`, `price: Price?`; `isFree`, `priceAmount`, `hasValidLength`, `static newID()` and, since
  2026-12-07 (slice Y5), `hasSameTerms(as other: CoachOffer) -> Bool`
  [`lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasSameTerms(as:)`].
  `[lily/Features/Coaches/Models/Coach.swift:CoachRating]`: `count`, `average: Double?`, `distribution: [Int]`;
  `init(distribution:)`, `hasReviews`, `adding(stars:)`, `share(of:)`, `static none`.
- `[lily/Features/Coaches/Models/CoachSlots.swift:CoachSlots]`: `timeZone`, `stepMinutes`, `from`, `days`,
  `slots: [CoachSlot]` (`startsAt`, `free`), `firstFree`.
  `[lily/Features/Coaches/Models/CoachSlots.swift:CoachSchedule]`: `timeZone`, `stepMinutes`, `days: [ScheduleDay]`
  (`date`, `hours`, `overridden`), `bookings`; `zone`, `day(_:)`.
- `[lily/Features/Coaches/Models/Booking.swift:Booking]`: `id` (the client-chosen `clientBookingId`), `coachId`,
  `coachName`, `coachDeleted?`, `bookerId`, `bookerName`, `bookerDeleted?`, `offer` (a snapshot), `startsAt`,
  `endsAt`, `status`, `cancelledBy?`, `note?`, `types`, `locationName`, `latitude`, `longitude`, `timeZone`,
  `createdAt`, `answeredAt?`, `reviewed`, `canReview`, `sessionsTogether?`. `init` from a coach's snapshot (a pending
  request). Computed `coordinate`, `place`, `zone`, `isCoachDeleted`, `isBookerDeleted`, `isNewClient`;
  `role(of:)`, `hasStarted(now:)`, `hasEnded(now:)`, `status(now:)`, `canCancel(now:)`, `canAnswer(now:)`,
  `holdsTime(now:)`; copy-returning `approving(at:)`, `declining(at:)`, `cancelling(by role: BookingRole)` (since
  2026-12-07, slice Y6a; it was `cancelling(by:at:)`), `markingReviewed()`,
  `read(by:now:sessionsTogether:)`, `replacingUser(_:with:)`
  [`lily/Features/Coaches/Models/Booking.swift:Booking.cancelling(by:)`].
- `[lily/Features/Coaches/Models/Booking.swift:BookingStatus]`: `WireNamedKind` `pending | approved | declined |
  cancelled | expired | unknown(String)` with `known`, `displayName`.
  `[lily/Features/Coaches/Models/Booking.swift:BookingRole]`: `WireNamedKind` `booker | coach | unknown(String)`
  with `known`, the `role` query of the bookings list, the wire's `cancelledBy` and the side a booking notice is
  addressed to.
- `[lily/Features/Coaches/Models/CoachReview.swift:CoachReview]`: `id`, `coachId`, `authorId`, `authorName`,
  `authorDeleted?`, `stars`, `tags`, `text?`, `offerName`, `createdAt`; `isAuthorDeleted`, `shownTags`,
  `replacingAuthor(_:with:)`. `[lily/Features/Coaches/Models/CoachReview.swift:ReviewTag]`: `WireNamedKind`
  `clearExplanations | punctual | greatDrills | goodValue | friendly | motivating | unknown(String)` (wire names
  `clear_explanations`, `punctual`, `great_drills`, `good_value`, `friendly`, `motivating`) with `known`,
  `displayName`.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft]`: `Hashable, Sendable` and, since 2026-12-07
  (slice Y4), `PlacePickingDraft`. Since 2026-12-08 (slice Y7) `displayName`, then `headline`, `about`, `types`,
  `locationName`, `locationDetail`, `coordinate?`, `spotPickedOnMap`, `suggestedName?`, `timeZone`, `offers`,
  `weeklyHours`, `listed`, every one a `var`; `init(timeZone:)`, `init(coach:)`; `issues: [Issue]` (the coach
  route's sixteen cases) and, since slice Y7, `nameIssues: [Issue]` (the name's three: `nameMissing |
  nameIsPlaceholder | nameTooLong`), so `Issue` is `CaseIterable` over nineteen cases (sixteen until slice Y7);
  `matches(_:)`, `trimmedDisplayName` (slice Y7), `trimmedHeadline`, `trimmedLocationName`, `trimmedOffers`
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.displayName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedDisplayName`]. From `PlacePickingDraft`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`): `placeChosen`, `placeSuggestionQuery`,
  `composedLocationName`, `locationDetailReserve`, `apply(_ suggestion: PlaceSuggestion)`, `pickSpot(_ spot:
  Coordinate?)` and, the draft being `Equatable`, `isUserEdit(since:)`.
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.toggle(_:)]` (2026-12-07, slice Y4): a
  `nonisolated extension CoachDraft`. `canAddSport`, `canAddOffer`, `canAddRule`, `canRemoveOffer`; `mutating
  toggle(_ sport: EventType)`, `mutating put(_ offer: CoachOffer)`, `mutating removeOffer(id: String)`, `mutating
  put(_ rule: WeeklyHours, at index: Int?)`, `mutating removeRule(at index: Int)`; `hasSameContent(as other:
  CoachDraft) -> Bool`. Same file: on `[CoachOffer]`, `hasRoom: Bool`; on `[WeeklyHours]`, `hasRoom: Bool` and
  `normalized: [WeeklyHours]`
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:hasRoom`].
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft]` (2026-12-07, slice Y4): `Hashable,
  Sendable`. `let id: String`, `var name`, `var minutes` (a new one starts at
  `AppConfig.Coaches.defaultOfferMinutes`), `var priceText` (the price as typed), `var currencyCode`, `let locale:
  Locale`; `init(currencyCode:locale:id:)` (`locale` defaults to `AppLocale.locale`, `id` to
  `CoachOffer.newID()`), `init(offer:currencyCode:locale:)`; `trimmedName`, `amount: Decimal?`, `isFree`, `issues:
  [Issue]` (`nameMissing | nameTooLong | priceUnreadable | priceOutOfRange`), `offer: CoachOffer?`, `var
  sliderMinutes: Double` (read and written).
- `[lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft]` (2026-12-07, slice Y4): `Hashable,
  Sendable`. `var days: Set<Int>` (ISO weekdays, Monday 1), `var from: ClockTime`, `var to: ClockTime`;
  `init(days:from:to:)` (the defaults are `AppConfig.Coaches.firstRuleDays` and the two ends of
  `firstRuleHours`), `init(rule: WeeklyHours)`; `static starts: [ClockTime]`, `ends: [ClockTime]`, `issues:
  [Issue]` (`daysMissing | endNotAfterStart`), `rule: WeeklyHours?`, `mutating toggle(day: Int)`, `mutating
  setStart(_ time: ClockTime)`. Same file: `static WeeklyHours.firstOffered: WeeklyHours`
  [`lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]`: `Hashable, Sendable` and, since
  2026-12-07 (slice Y3), `Identifiable` through an extension in the same file (`id: String`). `clientBookingId`
  (chosen once), `coachID`, `offerID`, `startsAt`, `note`; `trimmedNote`, `isNoteTooLong`, `describes(_:)`.
  Since 2026-12-07 (slice Y5): `let minutes: Int` and `let price: Price?` (the offer's length and price as the
  sheet showed them, no price for a free offer); the one `init(coachID: String, offer: CoachOffer, startsAt:
  Date, note: String = "", clientBookingId: String = CoachOffer.newID())`, which takes `offerID`, `minutes` and
  `price` from the offer; `agrees(with offer: CoachOffer) -> Bool`. `clientBookingId`, `coachID`, `offerID`,
  `minutes` and `price` are `let`s, `startsAt` and `note` `var`s
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.init(coachID:offer:startsAt:note:clientBookingId:)`,
  `lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.agrees(with:)`].
  `[lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft]`: `stars`, `tags`, `text`; `trimmedText`,
  `isTextTooLong`, `isValid`, `toggle(_:)`, `describes(_:)`.
- `[lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload]` (`init?(draft:)`), `HoursOverridePayload`,
  `BookingRequestPayload` (`init(request:)`), `ReviewPayload` (`init(draft:)`): the bodies of `PUT /api/me/coach`,
  `PUT /api/me/coach/overrides/{date}`, `POST /api/coaches/{id}/bookings` and `POST /api/bookings/{id}/review`.
  `BookingRequestPayload` is `clientBookingId`, `offerId`, `startsAt`, `note: String?` and, since 2026-12-07
  (slice Y5), `minutes: Int` and `price: Price?`
  [`lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload`].
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar]`: `zone`, `weeklyHours`, `overrides`, `held`,
  `stepMinutes`, `minLead`, `horizon`; `hours(on:)`, `isOverridden(_:)`, `starts(on:minutes:)`,
  `isStart(_:minutes:)`, `isFree(_:minutes:now:)`, `slots(from:days:minutes:now:)`, `nextFree(minutes:now:)`,
  `static halfHours(from:minutes:stepMinutes:)`, `static starts(in:on:zone:minutes:stepMinutes:)`.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan]`: `first`, `zone`; `init(first:zone:)`,
  `init(containing:calendar:)`; `days`, `start`, `end`, `next`, `previous`, `contains(_:)`, `query(in:)`.
  `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid]`: `Hashable, Sendable`. `span`, `days: [Day]`,
  `stepMinutes: Int`, `rows: [ClockTime]`; `init(slots: [CoachSlot], span: WeekSpan, horizon: Date =
  .distantFuture)`, `init(schedule: CoachSchedule, span: WeekSpan, now: Date, editor: EditorRows? = nil)` (both
  since 2026-12-07, slice Y6a: they were `init(slots:span:)` and `init(schedule:span:now:covering:)`, and
  `covering:` is gone) and, since 2026-12-10, `init(span: WeekSpan)`
  [`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(span:)`]; `lines(within range: ClosedRange<ClockTime>? = nil) -> [Line]` (slice Y6a), `cell(day:row:)
  -> Cell`, `hasCells(onDay:)`, `isEmpty`, `isFree(_ start: Date) -> Bool` (2026-12-07, slice Y3),
  `instant(day:row:) -> Date?`. `Cell` is `closed | free | taken | open | requested(Booking) | booked(Booking)`,
  each but `closed` with its `startsAt`; `Cell.booking` is the booking of a `requested` or `booked` cell. `Day` is
  `date: CalendarDay`, `start: Date`, `Identifiable` by its date. Since slice Y6a: `Line` is `row(ClockTime) |
  gap(ClosedRange<ClockTime>)`, `Hashable, Sendable`; `EditorRows` is `whole: ClosedRange<ClockTime>`, `margin:
  Int` (minutes), `expanded: [ClosedRange<ClockTime>]` (a `var`, none by default) with `rows(around occupied:
  Set<ClockTime>, step: Int) -> Set<ClockTime>`, `Hashable, Sendable`
  [`lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.Line`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows`,
  `lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.lines(within:)`]. `CoachSchedule.toggling(_:)` turns a
  tapped instant into the coach's date and its new hours.
- `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment]` (2026-12-06, slice Y2): `Hashable,
  CaseIterable, Sendable`, three cases in the picker's order: `find`, since 2026-12-07 (slice Y3) `mySessions`
  and, since slice Y4 the same day, `coaching`; `static offered(isCoach:) -> [CoachesSegment]`, `title`.
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter]` (2026-12-06): `Hashable, Sendable`. `sport:
  EventType?`, `maxDistanceMeters: Double?`, `maxPrice: Price?`, `minRating: Double?`, `days: Set<Int>` (ISO
  weekdays, Monday 1), every one a `var`; `isActive`, `matches(_:from:)`, `toggle(day:)`, `clear()`,
  `judged(in:) -> CoachFilter` and, since 2026-12-10, `activeCount: Int`.
- `[lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine]` (2026-12-10): `Equatable, Sendable`.
  `init(_ filter: CoachFilter, locale: Locale = AppLocale.locale)`, `let parts: [String]`, `text: String`.
  Find's filter in words, for the line that says it is on (`FilterLineBar`,
  [`../../../Core/UI/Components/EGM.md`](../../../Core/UI/Components/EGM.md)); read through
  `CoachListViewModel.filterLine` (`lily/Features/Coaches/ViewModels/CoachListViewModel+Filter.swift`).
- `[lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter]` (2026-12-06): `Codable,
  Equatable, Sendable`. `sport`, `maxDistanceMeters`, `maxPrice`, `minRating`, `days: [Int]`; `init(_ filter:
  CoachFilter)`, a hand-written `init(from:)`, `filter: CoachFilter`.
- `[lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale]` (2026-12-06): `Equatable, Sendable`.
  `currencyCode`, `range: ClosedRange<Double>`, `step: Double`; `init?(coaches: [Coach], currencyCode: String,
  cap: Price? = nil)` (the `cap` since 2026-12-07, slice Y6a), `position(of: Price?) -> Double`, `cap(at: Double)
  -> Price?`. Same file: `Coach.cheapestPrice(in:) -> Decimal?`.
- `[lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState]` (2026-12-06): `Equatable, Sendable`,
  `loading | failed | empty | nothingMatches | list`; `static
  resolve(isWaiting:loadFailed:hasCoaches:hasVisibleCoaches:isNarrowed:)`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination]` (2026-12-06): `Hashable, Sendable`.
  `id`, `preview: Coach?` and, since 2026-12-10, `intro: CoachIntro?`; `init(id:preview:intro:)` (both default
  to `nil`; `init(id:preview:)` before), `init(coach:)` and, since 2026-12-10, `init(booking:)`. Same file,
  since 2026-12-10: `CoachIntro { displayName: String, deleted: Bool?, types: [EventType] }`, `Hashable,
  Sendable`, with the computed `shownName`
  [`lily/Features/Coaches/Models/CoachDestinations.swift:CoachIntro`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination.init(booking:)`]. Same file:
  `CoachReviewsDestination { coach: Coach, loaded: [CoachReview], nextCursor: String? }` and
  `CoachScheduleDestination { coach: Coach }` (`SessionReviewDestination { booking: Booking }`, added 2026-12-07
  with slice Y3, was removed the same day with slice Y5); since
  slice Y4 the same day, the values of the coach's own pages: the enum `CoachingDestination` (`schedule | offers
  | profile`), `CoachOfferRoute { offerID: String? }` and `CoachRuleRoute { index: Int? }`
  [`lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachOfferRoute`,
  `lily/Features/Coaches/Models/CoachDestinations.swift:CoachRuleRoute`]. All are `Hashable, Sendable`.
- `[lily/Features/Coaches/Models/CoachPageOffer.swift:CoachPageOffer]` (2026-12-06): `Equatable, Sendable`,
  `none | signIn | open`.
- `[lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.priceText]` (2026-12-06): on `CoachOffer`,
  `priceText`, `lengthText`, since 2026-12-07 (slice Y3) `termsText`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.termsText`] and, since slice Y4 the same day,
  `static lengthText(minutes: Int) -> String`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.lengthText(minutes:)`]; on `Coach`, `shownName: String`
  (`Tombstone.displayName` over the stored name and
  `deleted`, what the card, the hero and the page's title read), `priceLine: String?` and
  `nextFreeLine(now:calendar:) -> String`
  (`calendar` defaults to `.current`). Same file: the caseless `CoachWeekdays` with `static ordered(calendar:) ->
  [Int]` and `static shortName(_:locale:) -> String`
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays`].
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda]` (2026-12-07, slice Y3): `Equatable,
  Sendable`. `waiting: [Booking]`, `upcoming: [Booking]`, since 2026-12-07 (slice Y6a) `calledOff: [Booking]`,
  and `past: [Booking]`, each a `let`; `init(bookings: [Booking], now: Date)`; `isEmpty`. Same file, a
  `nonisolated extension Booking`: `isOver(now:) -> Bool`, since slice Y6a `isCalledOffAhead(now:) -> Bool`,
  `standing(now:) -> String` and `shownCoachName: String`
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.calledOff`,
  `lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isCalledOffAhead(now:)`].
- `[lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState]` (2026-12-07): `Equatable,
  Sendable`, `loading | grid(WeekGrid) | empty | failed`. Since 2026-12-10 the nested `Phase` (`Hashable,
  Sendable`, `loading | grid | empty | failed`) and the computed `phase: Phase`
  [`lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState.phase`].
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat]` (2026-12-07): a `Sendable` struct.
  `locale: Locale`, `calendar: Calendar` (it carries the zone the times are shown in); `init(locale: Locale =
  AppLocale.locale, calendar: Calendar = .current)`; `day(_ date: Date) -> String`, `day(_:relativeTo:) ->
  String`, `time(_:) -> String`, `hours(from:to:) -> String`, `session(from:to:relativeTo:) -> String`
  (`relativeTo` defaults to `nil`), `week(_ span: WeekSpan) -> String`, `weekday(_:) -> String`,
  `dayOfMonth(_:) -> String`, `cellTime(_:) -> String`, `rowTime(_ time: ClockTime, on day: CalendarDay) ->
  String`, `zoneName: String`.
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)]` (2026-12-07, slice Y4): a
  `nonisolated extension SessionTimeFormat`, the wording of the coach's screens. `clock(_ time: ClockTime) ->
  String`, `hours(from start: ClockTime, to end: ClockTime) -> String`, `weekdays(_ days: [Int]) -> String`,
  `ago(_ date: Date, relativeTo now:
  Date) -> String`, `ordinal(_ number: Int) -> String`.
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda]` (2026-12-07, slice Y4): `Equatable,
  Sendable`. `requests: [Booking]`, `thisWeek: [Booking]`, `later: [Booking]`, `sessionsThisWeek: Int`, each a
  `let`; `init(bookings: [Booking], now: Date, calendar: Calendar)`; `hasSessions`. Same file, a `nonisolated
  extension Booking`: `shownBookerName: String`, `clientLine(format: SessionTimeFormat = SessionTimeFormat()) ->
  String` and `offerLine: String`
  [`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.clientLine(format:)`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep]` (2026-12-07, slice Y4): `Hashable,
  Sendable` and, through an extension in the same file, `WizardStep`
  (`lily/Features/Create/Interfaces/WizardControlling.swift`). `sports | about | offers | place | hours |
  offer(id: String?) | rule(index: Int?) | map`; `static let walk: [CoachWizardStep]`, `static owning(_ issue:
  CoachDraft.Issue) -> CoachWizardStep`; the protocol's `wizardKindTitle`, `wizardTitle`, `wizardCaption:
  String?`, `wizardSubmitTitle` and `wizardSubmitIdentifier`.
- `[lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome]` (2026-12-08, slice Y7): a
  `nonisolated enum`, `Equatable, Sendable`. `stored(Coach) | nameRequired | existing(Coach) | notStored`;
  `coach: Coach?`. It is what `CoachProfileStore.create(_:after:)` and `save(_:)` and
  `CoachProfileEditor.save()` answer.

## Invariants

- `[lily/Features/Coaches/Models/ClockTime.swift:ClockTime.init(minutes:)]`: clamped into `0...1440`, so arithmetic
  never leaves the day. `init?(wireText:)` reads two digits, a colon, two digits, up to `24:00` (an interval's end),
  and nothing else; a wire value that is not one fails the decode.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.init(wireText:)]`: a date that exists, four-two-two
  digits. `weekday`, `adding(days:)` and `days(until:)` run in a zone without clock changes and so never depend on
  the device.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.instant(at:in:)]`: the instant a local time shows on
  the day in a zone. `nil` for a time a clock change skips (02:30 on the night the clocks go forward); the first
  occurrence of a time that occurs twice (the night they go back); `24:00` is the next day's start. `start(in:)` is
  midnight, or the first instant after it where a clock change skips midnight.
- `[lily/Features/Coaches/Models/CalendarDay.swift:CalendarDay.moment(of:in:)]`: what an end of an hours interval
  stands for, as Laurel reads one (the plan's 2.3, its L1 note): the same instant where the time exists, the
  moment the clocks jump for a time they skip, the first occurrence of one they repeat, the next midnight for
  `24:00`. Never `nil`.
- `[lily/Features/Coaches/Models/HoursInterval.swift:HoursInterval.isValid]`: `from` before `to`, both on the
  half-hour grid (`AppConfig.Coaches.slotStepMinutes`); `to` may be `24:00`, `from` never. `merged` sorts, joins
  touching and overlapping intervals and drops invalid ones.
  `toggling(_:step:)` opens a closed half hour (joining its neighbours) and closes an open one (splitting the
  interval it cuts through).
- `[lily/Features/Coaches/Models/HoursInterval.swift:WeeklyHours.isValid]`: at least one weekday, each in `1...7`
  and named once, and a valid interval.
- `[lily/Features/Coaches/Models/Coach.swift:Coach.init(from:)]`: hand-written only to read a missing `about` as
  empty; every other optional key is read with `decodeIfPresent` and omitted when absent, never `null`. A sport, a
  status, a role or a tag this build does not know still decodes (`WireNamedKind`); a zone name the device does not
  know reads as GMT through `zone`, and the instants still hold.
- `[lily/Features/Coaches/Models/Coach.swift:CoachRating.init(distribution:)]`: `count` is the sum, `average` the
  mean to one decimal with halves up, computed in integers so 4.55 never lands on the wrong side of a binary
  fraction; `nil` while nobody reviewed. `adding(stars:)` ignores stars outside the scale.
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasValidLength]`: within
  `AppConfig.Coaches.offerMinutesRange` on `offerMinutesStep`.
- `[lily/Features/Coaches/Models/Coach.swift:CoachOffer.hasSameTerms(as:)]` (2026-12-07, slice Y5): true only for
  an offer with the same `id`, the same `minutes` and the same `price` (two free offers have equal prices, both
  `nil`; a free one and a priced one do not). The name is no term: a renamed offer has the same terms. It is how
  the schedule page tells an edit that lets the choice stand from one that does not
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/Booking.swift:Booking.status(now:)]`: a `pending` booking whose start passed reads
  `expired`, whatever a list loaded earlier says. `canAnswer(now:)` is pending before the start; `canCancel(now:)`
  pending or approved before the start; `holdsTime(now:)` approved, or a request that can still be answered.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.cancelling(by:)]` (2026-12-07, slice Y6a): the status
  becomes `cancelled` and `cancelledBy` the given side, and nothing else moves. A cancel is no answer, as on the
  backend: `answeredAt` stays absent on a request withdrawn before an answer and keeps the approval's instant on
  a cancelled session. Only `approving(at:)` and `declining(at:)` stamp `answeredAt`.
- `[lily/Features/Coaches/Models/Booking.swift:Booking.read(by:now:sessionsTogether:)]`: the backend's read rules.
  The status is `status(now:)`. `canReview` is true for the booker alone, of an approved session that ended, not
  reviewed, at most `AppConfig.Coaches.reviewWindow` after its end (the window's last instant included) and,
  since 2026-12-07 (slice Y6a), never for a coach whose account is gone (`coachDeleted` true);
  `sessionsTogether` is the coach's alone.
- `[lily/Features/Coaches/Models/CoachReview.swift:CoachReview.init(from:)]`: hand-written only to read missing
  `tags` as none. `shownTags` leaves out a tag this build cannot name.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.issues]`: mirrors the backend's limits: a headline of
  1 to 80 characters, an about of at most 1,000, one to three sports, one to six offers each with a name of 1 to 60
  characters and a valid length, a place with an address and a spot on the map whose name as it travels
  (`composedLocationName`) is at most 120, valid weekly rules, at most fourteen of them (none is allowed: a coach
  who opens single dates only). Lengths are `wireLength` of the trimmed text. The issues come in the order the
  wizard's pages ask: the sports, the two texts, the offers, the place, the hours. `matches(_:)` compares exactly
  what `SaveCoachPayload` would send with what a coach holds, the place name as composed, and is false without a
  spot. Since 2026-12-08 (slice Y7) these are the rules of the coach's route alone: the name is not that route's,
  so `issues` never holds one of the three name cases (a draft with a blank name has no issue here) and
  `matches(_:)` does not compare the name; `nameIssues` judges it.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues]` (2026-12-08, slice Y7): what the name
  the coach is listed under breaks, at most one issue. `.nameIsPlaceholder` when the trimmed name is exactly
  `AppConfig.DisplayName.backendDefault` ("Player"), the name every account starts under: the backend never
  lists a coach under it (`DISPLAY_NAME_REQUIRED`) and judges that name exactly, so the same letters in another
  case are a name. Otherwise the profile's own rule, `DisplayNameDraft(text:).issues`, mapped case by case:
  `.nameMissing` for a blank name, `.nameTooLong` for a trimmed name of more than the upper bound of
  `AppConfig.DisplayName.length` (32), counted in code points as the profile counts them, not by `wireLength`
  as the route's texts are. `displayName` is never on the route's wire: `SaveCoachPayload` has no key for it,
  and the name reaches the backend through the profile's rename ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
  `trimmedDisplayName` is the name without the spaces around it: what the placeholder rule compares and what
  the editor hands to the rename
  [`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedDisplayName`,
  `lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft.issues`,
  `lily/Config/AppConfig+Profile.swift:backendDefault`].
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.placeIssues]` (2026-12-07, slice Y4): the place is
  kept by the rules every create draft shares (`PlacePickingDraft`,
  [`../../Events/Models/EGM.md`](../../Events/Models/EGM.md)). `.placeNameMissing` is a blank address
  (`trimmedLocationName`, the detail line never stands in for it); `.placeNameTooLong` judges the composed name,
  so the detail line counts against the limit. Without a spot the issue is `.coordinateMissing`; with one, a
  non-blank address whose place was not chosen (`placeChosen` false) is `.placeNotChosen`, and never both. A
  place is chosen by a spot set on the map (`pickSpot(_:)`, which also forgets the suggestion) or by a tapped
  suggestion whose name still reads in the field (`apply(_:)`); typed text alone never counts, so a position a
  flow proposed under a typed name does not pass, and rewording a suggestion's name drops the choice. A blank
  address beside an unchosen spot is `.placeNameMissing` alone. `composedLocationName` is the trimmed address,
  then the trimmed detail after a comma when there is one, and empty without an address. `spotPickedOnMap` and
  `suggestedName` never reach the wire.
- `[lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.init(coach:)]` (2026-12-07, slice Y4): the stored
  coach for an edit. `locationName` is the stored name whole (a detail it carries stays part of the address) and
  `locationDetail` starts empty; `spotPickedOnMap` is true and `suggestedName` `nil`, since the stored spot is
  the coach's choice: the draft starts without a place issue and a reworded address keeps the spot.
  `weeklyHours` are the coach's, or none when the coach carries none (only the caller's own coach does).
  `init(timeZone:)` is an empty, listed draft in the given zone, the device's by default, with no spot and
  nothing chosen. Since 2026-12-08 (slice Y7) `displayName` starts empty in both, and `init(coach:)` does not
  take the stored coach's: the name is the profile's to give, and the editor fills it
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.toggle(_:)]` (2026-12-07, slice Y4): the
  edits the wizard and the editors behind the dashboard share, one rule each. A tap on a chosen sport lets it
  go; another sport joins the end while `canAddSport` (fewer than the upper bound of
  `AppConfig.Coaches.typesRange`, three); a tap past the limit does nothing. `put(_ offer:)` replaces the offer
  with the same id in place, so a full list still takes an edit; an offer with a new id joins the end while
  `canAddOffer` and is dropped otherwise. `canAddOffer` and `canAddRule` are the lists' own `hasRoom`: fewer
  offers than the upper bound of `AppConfig.Coaches.offersRange` (six), fewer rules than `maxWeeklyRules`
  (fourteen). The two list forms are what a screen that holds the stored lists, not a draft, asks (the Offers
  page, the coach's schedule), so the limit is written once
  [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:hasRoom`]. `removeOffer(id:)` runs only while `canRemoveOffer`
  (more than the lower bound of `offersRange`, one): a coach keeps at least one offer, and an id the list does
  not hold removes nothing [`lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.put(_:)`,
  `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.removeOffer(id:)`].
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.put(_:at:)]` (2026-12-07, slice Y4): a
  saved rule takes the place of the rule at `index` when the list has that index and joins the end otherwise (a
  `nil` index, or one the list does not have); the list is then replaced by its `normalized` form, so what it
  shows is what a day gets. It does not ask `canAddRule`, on purpose: how many rules there may be is judged of
  the normalized result, by the draft's `issues` (`.tooManyHoursRules`), because a rule that merges into
  another adds none and one that cuts across two can add several; `canAddRule` is for the caller's Add row.
  `removeRule(at:)` removes the rule at an index the list has and nothing otherwise; it does not normalize.
  `normalized` reads, for each ISO weekday of `AppConfig.Coaches.weekdays`, the day's merged hours
  (`hours(onWeekday:)`, which drops invalid intervals), and answers one rule per distinct interval naming every
  weekday that has it, Monday first, the rules ordered by their first weekday, then their start, then their
  end. Hours the backend would refuse and a weekday outside the week say nothing and fall away, so a rule with
  invalid hours, or one that names no real weekday, is gone, and one that names a real weekday beside one that
  is none keeps the real one; a weekday named twice counts once. A normalized list normalizes to itself.
- `[lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.hasSameContent(as:)]` (2026-12-07, slice
  Y4): equal once `spotPickedOnMap` and `suggestedName` are taken from the other draft; every other field counts,
  `locationDetail` and `listed` included and, since 2026-12-08 (slice Y7), `displayName`, untrimmed. It is how an
  edit brought back to the stored coach reads as nothing to save, and how a changed name alone is something to
  save ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.issues]` (2026-12-07, slice Y4): in the
  order the page shows its fields: `.nameMissing` for a blank name, `.nameTooLong` past the upper bound of
  `AppConfig.Coaches.offerNameLength` (60, `wireLength` of the trimmed name), then at most one of the price's:
  `.priceUnreadable` for text that is not blank and not an amount (`Price.parseAmount(_:locale:)` in the draft's
  `locale`), else `.priceOutOfRange` for an amount `Price.isAcceptable(amount:)` refuses. An empty field and a
  zero are no issue: `isFree` is no amount, or one at or under zero. The length is never an issue here.
- `[lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.offer]` (2026-12-07, slice Y4): `nil`
  while any issue stands; otherwise the offer under the draft's `id` with the trimmed name, no price when free
  and the amount in `currencyCode` otherwise, and the length on the backend's step and inside its range (the
  private `clampedMinutes`: rounded to `AppConfig.Coaches.offerMinutesStep`, clamped into
  `offerMinutesRange`), whatever `minutes` holds. `sliderMinutes` reads that same clamped length and writes the
  rounded value into `minutes`. `id` and `locale` are `let`s: a new offer's id is chosen once
  (`CoachOffer.newID()`), an edited offer keeps its own, so a booking's snapshot still names its offer.
  `init(offer:currencyCode:locale:)` takes the currency of the stored price when the offer carries one and the
  given one otherwise, and seeds `priceText` through `Price.inputText(_:locale:)` only for a price that is not
  free, so the text and its amount agree and a free offer starts with an empty field
  [`lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.init(offer:currencyCode:locale:)`].
- `[lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.rule]` (2026-12-07, slice Y4): `issues` are
  `.daysMissing` without a day and `.endNotAfterStart` when `to` is not after `from`. `rule` is the stored form,
  its weekdays ascending, and `nil` while an issue stands or the rule is not `WeeklyHours.isValid` (a time off
  the half-hour grid). `starts` is every step of `AppConfig.Coaches.slotStepMinutes` from midnight to the last
  one before the day's end; `ends` every step after `from`, up to and including `24:00`. `setStart(_:)` sets
  `from` and, when the end is no longer after it, moves `to` an hour past the start, never past the day's end
  (`ClockTime` clamps). `toggle(day:)` picks a day or lets it go. A draft built without arguments is the rule a
  coach is offered first, working days from morning to late afternoon: its `rule` equals
  `WeeklyHours.firstOffered`, both read from `AppConfig.Coaches.firstRuleDays` and `firstRuleHours`
  [`lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.setStart(_:)`,
  `lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest]`: `clientBookingId` is a `let`: editing
  the start or the note never changes it. `describes(_:)` is true for the stored booking of the same coach,
  offer, start and trimmed note. `id` (2026-12-07) is `clientBookingId`, so a request is one sheet's item
  whatever is typed into it: an edited note does not make it another item
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.id`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.agrees(with:)]` (2026-12-07, slice Y5): a
  request is made for one offer and keeps that offer's terms as the person saw them: `offerID`, `minutes` and
  `price` are `let`s set from the offer in `init`, so a request never changes its offer; another offer is another
  request. `agrees(with:)` is true only for an offer with the request's `offerID`, `minutes` and `price` (`nil`
  for a free offer on both sides); the offer's name is no term. `describes(_:)` now reads: the booking's id is
  the request's `clientBookingId`, its coach is the request's, the request `agrees(with:)` the booking's
  snapshot offer, and the start and the trimmed note are equal. That is how a replay is told from a reused id:
  the same id with another length or price is not this request
  [`lily/Features/Coaches/Models/BookingRequest.swift:BookingRequest.describes`].
- `[lily/Features/Coaches/Models/BookingRequest.swift:ReviewDraft.isValid]`: stars `1...5`, at most four tags each
  named once, a text of at most 600 characters. `toggle(_:)` never goes past four.
- `[lily/Features/Coaches/Models/CoachPayloads.swift:SaveCoachPayload]`: trimmed strings; a blank `about`, a blank
  note, no tags and a blank review text are omitted, never sent as `null` or empty. `init?(draft:)` is `nil`
  while the draft has no spot. Since 2026-12-07 (slice Y4) the `locationName` it sends is the draft's
  `composedLocationName`, the address with the detail line after a comma, and the mock stores the same name
  (`Coach.saving(_:at:named:)`), so a coach read back holds what was sent and `CoachDraft.matches(_:)` holds
  [`lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)`]. The body has no key for the coach's
  name (2026-12-08, slice Y7): `CoachDraft.displayName` stays on the device.
- `[lily/Features/Coaches/Models/Coach.swift:Coach.saving(_:at:named:)]` (2026-12-08, slice Y7; it was
  `saving(_:at:)`): the owner's save as the mock applies it. Everything a coach may set is the draft's, trimmed
  as the payload trims it, with `availableDays` read off the draft's weekly hours; the id, `deleted`, the
  rating, the session count and the creation stay; `nextFreeAt` is left to the read. The name is `name` when
  one is given, the account's as it stands at the save, and stays the stored one for `nil`, the default. It
  never reads `draft.displayName`.
- `[lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome]` (2026-12-08, slice Y7): how a save of
  the caller's coach ended. `.stored(Coach)`: the backend holds the coach as it answered. `.nameRequired`: the
  backend wants the account to have a display name of its own first (`DISPLAY_NAME_REQUIRED`); the failure was
  reported. `.existing(Coach)`: a create for a caller who turned out to be a coach already; nothing was sent,
  nothing is reported, and the value is the coach they have (a case of its own within slice Y7: `.notStored`
  covered it at first, and no longer does). `.notStored`: nothing was stored, and whoever found out reported
  why. `coach` is the stored coach of `.stored` and `nil` for the other three, `.existing` included, whose
  coach is read off the case: a caller that only asks whether the save landed reads `coach` as it read the
  earlier `Coach?`. Which case is answered when is the answerer's rule: the store's
  ([`../State/EGM.md`](../State/EGM.md)) and the editor's, which also answers `.notStored` for a draft it did
  not send ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome.coach`,
  `lily/Features/Coaches/Models/CoachSaveOutcome.swift:CoachSaveOutcome.existing`].
- `[lily/Features/Coaches/Models/CoachPayloads.swift:BookingRequestPayload]` (2026-12-07, slice Y5): the body
  carries the offer as the person saw it: `minutes` always, `price` only for an offer that has one (a free offer
  sends no `price` key, never `null`), both copied from the request, beside `clientBookingId`, `offerId`,
  `startsAt` and the trimmed note, which is omitted when blank. The backend compares the two with the offer it
  holds and refuses a request for an offer changed since (`OFFER_CHANGED`); the mock mirrors the check
  ([`../Implementations/EGM.md`](../Implementations/EGM.md)).
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar]`: a date's hours are its override when one exists
  (an empty one closes the day), else the weekly rules of its weekday, merged. A start is free unless it is sooner
  than `minLead` from `now`, later than `horizon` from `now`, or the session overlaps a half hour in `held` (each
  held instant stands for `[instant, instant + step)`, so a session that ends inside a held half hour is refused
  and one that ends as it begins is not). `nextFree` is the first free start within the horizon.
- `[lily/Features/Coaches/Models/SlotCalendar.swift:SlotCalendar.starts(in:on:zone:minutes:stepMinutes:)]`: Laurel's
  rule (the plan's 2.3, its L1 note): the two ends of each merged interval become instants
  (`CalendarDay.moment(of:in:)`) and the starts step `stepMinutes` of real time from the first while the session
  ends by the second. On an ordinary day that is the wall clock's half hours. Berlin, hours 01:00 to 04:00, a
  30-minute session: the night the clocks go forward gives four starts (01:00, 01:30, 03:00, 03:30), the night
  they go back eight (02:00 and 02:30 each twice, an hour apart). A session never spans two intervals.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekSpan.query(in:)]`: the coach's dates from the one the week
  begins on to the one its last instant falls on: seven or eight.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid]`: instants are placed on the day and time of day they show
  in the span's zone (the device's); only instants inside the week are kept; two instants on one cell keep the
  earlier (so of the two passes of a repeated hour the grid offers the first). `rows` are the distinct times of day
  that hold a cell, earliest first, so a zone a quarter hour off gets rows of its own; on the coach's grid the
  editor's rows join them (`EditorRows`, below; until 2026-12-07 a `covering` range added its every step).
  `stepMinutes` (2026-12-07, slice Y6a) is the minutes between two rows that follow each other: the schedule's
  own `stepMinutes` on the coach's grid, `AppConfig.Coaches.slotStepMinutes` when the answer carries none above
  zero and always on the booking grid (the slots answer's `stepMinutes` is not read). On
  the coach's grid the open half hours are `SlotCalendar.starts` of each date's hours for one step, and a booking's
  half hours stand over the open ones,
  `booked` for an approved one and `requested` for a request that still holds time; a booking that holds none
  (`holdsTime(now:)` false) is not drawn. `instant(day:row:)` answers a
  closed cell too, and `nil` for a day outside the week and for a time that day does not have.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(slots:span:horizon:)]` (2026-12-07, slice Y6a): the
  grid someone booking picks a start from draws only the starts at or before `horizon`, a free one as `free` and
  any other as `taken`. A start past it is left out: its cell reads `closed`, and a day that holds only such
  starts has no cells. A start past the booking horizon is held by nobody, it cannot be asked for yet, and drawn
  as taken it made the coach look booked out. The default, `.distantFuture`, draws every start; the schedule page
  passes `now` plus `AppConfig.Coaches.bookingHorizon` ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). Two
  slots at one instant keep the first.
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.init(span:)]` (2026-12-10): a week nothing is known of
  yet: the span's seven days, no cell and so no row (`isEmpty`, `hasCells(onDay:)` false for every day). It is
  what the two schedule pages hand `CoachWeekDayHeader` before the week answered, so the head names the days
  from the first frame ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.EditorRows]` (2026-12-07, slice Y6a): the rows the
  coach's own grid draws beside the ones that hold something, so a closed half hour can be opened by a tap.
  `rows(around:step:)` answers, for a week that holds nothing, every step of `whole` (both ends included), so
  there is something to open. Otherwise it answers the occupied rows, every step up to `margin` minutes before
  and after each of them that stays inside the day (from midnight to the last step before `24:00`), and every
  step of each range in `expanded`; `whole` adds nothing then. `init(schedule:span:now:editor:)` without an
  editor draws only the rows that hold something. The coach's schedule page builds the value from
  `AppConfig.Coaches.scheduleEditorRows` (06:00 to 21:30), `scheduleEditorMargin` (60) and the ranges the coach
  asked to see ([`../ViewModels/EGM.md`](../ViewModels/EGM.md))
  [`lily/Config/AppConfig+Coaches.swift:scheduleEditorMargin`,
  `lily/Config/AppConfig+Coaches.swift:scheduleEditorRows`].
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.lines(within:)]` (2026-12-07, slice Y6a): the one rule
  both grids draw their rows by: the rows in order, and one `gap` wherever two rows that follow each other are
  two steps or more apart (`row.minutes - stepMinutes >= next`, so a gap's range is never built backwards; rows
  less than two steps apart, which a device a quarter hour off the coach's zone can put beside rows on the half
  hours, follow each other; slice Y6b, where the earlier `row.minutes > next` trapped on such rows). A gap's
  range is the first and the last time of day it leaves out, both
  included: the step after the earlier row to the step before the later one (rows at 09:30 and 16:00 give
  `10:00...15:30`). Without a `range` nothing is marked before the first row or after the last (the booking
  grid). With one, the hours it covers outside the rows are gaps too, since on the coach's grid they can be
  opened: from `range.lowerBound` to the step before the first row when that row is later, and from the step
  after the last row to `range.upperBound` when that step is at or before it. A row outside the range is still a
  line (hours open past the editor's range show once they are open). A grid without rows has no lines, with or
  without a range. The rule takes rows that follow each other to be whole steps apart. The rows that hold a
  cell and the margin's are; the rows of `whole` and `expanded` are counted from those ranges' own lower bounds,
  so they are too only while the device's zone and the coach's differ by a multiple of the step (a device a
  quarter hour off the coach's zone is not handled).
- `[lily/Features/Coaches/Models/WeekGrid.swift:WeekGrid.isFree(_:)]` (2026-12-07, slice Y3): true only for an
  instant inside the span whose cell, found by the day and time of day the instant shows in the span's zone, is
  `.free` with that very instant. A taken start, an instant the grid holds no start at, a start of another week
  and the later pass of a repeated hour (its cell keeps the earlier instant) are all false. The cell is compared
  by its instant, not by the time it shows, so the zone the grid is drawn in decides only which week an instant
  falls in. It is how a choice made earlier is judged against a newer answer
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachesSegment.swift:CoachesSegment.offered(isCoach:)]` (2026-12-06): the
  segments in declaration order that the private `isOffered(isCoach:)` passes. Since 2026-12-07 `find` and
  `mySessions` are both offered to everyone, a guest too (My sessions asks a guest to sign in,
  [`../Views/EGM.md`](../Views/EGM.md)); since slice Y4 the same day `coaching` is offered only when `isCoach`.
  The answer is `[.find, .mySessions, .coaching]` for a coach and `[.find, .mySessions]` for anyone else, so a
  pane can stop being offered (the caller is a coach no longer) and the root's fallback to Find
  ([`../Views/EGM.md`](../Views/EGM.md)) has something to replace. `title`
  is `AppBranding.Coaches.findSegment` for `find`, `AppBranding.Coaches.mySessionsSegment` for `mySessions` and
  `AppBranding.Coaches.coachingSegment` for `coaching`. Both switches are exhaustive: a case a later slice adds
  does not compile until it has a title and a rule.
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.matches(_:from:)]` (2026-12-06): all five criteria
  must pass. The sport matches any of the coach's sports. The distance is judged from `origin` to the coach's
  coordinate and is skipped without an `origin`, rather than hiding every coach. The price cap passes a coach
  with at least one offer that is free, or priced in the cap's currency at or under it; nothing is converted, so a
  coach priced only in another currency stays out while a cap is set. The rating floor reads a missing average as
  0, so a coach nobody reviewed stays out under any floor. The days pass when none is chosen or the coach's
  `availableDays` hold one of them. The default filter hides nobody, and `isActive` is "differs from the default".
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.judged(in:)]` (2026-12-06): the filter without its
  price cap when the cap is in another currency than the one given; otherwise the filter itself.
- `[lily/Features/Coaches/Models/CoachFilter.swift:CoachFilter.activeCount]` (2026-12-10): how many of the five
  criteria are set, what the filter button counts: a sport, a radius, a price cap, a rating floor, and the
  days as one however many are chosen. It is 0 at the default alone, so `isActive` is `activeCount > 0`.
- `[lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine.init]` (2026-12-10): one part per
  criterion that is set, in the filter sheet's order, and none at the defaults: the sport's `displayName`; the
  radius as `Measurement.roadText(locale:)`; the price cap as `AppBranding.Coaches.Filter.upTo(_:)` over
  `Price.text(in:)`; the rating floor as `Filter.ratedFrom(_:)` over `RatingNumber.text(_:locale:)`
  ([`../../../Core/Localization/EGM.md`](../../../Core/Localization/EGM.md): the model asks Core for the
  number and reaches into no view); and the chosen days as one part, in the week's order
  (`CoachWeekdays.ordered()`), each by `CoachWeekdays.shortName(_:locale:)`, joined by the shared
  `AppBranding.Events.listSeparator` (", "). `text` joins the parts with `AppBranding.Events.captionSeparator`
  and is one line: the screen truncates what does not fit. The parts are the five criteria `activeCount`
  counts, so the line names as many as the button's count says
  [`lily/Features/Coaches/Models/CoachFilterLine.swift:CoachFilterLine.text`].
- `[lily/Features/Coaches/Models/PersistedCoachFilter.swift:PersistedCoachFilter.filter]` (2026-12-06): every key
  is read with `decodeIfPresent` (missing `days` as none), so `{}` reads as the default filter. On the way back in
  a sport this build does not know (`isUnknown`), a rating that is not one of
  `AppConfig.Coaches.Filter.ratingFloors` and a day outside `AppConfig.Coaches.weekdays` are left out; the
  distance and the price cap are taken as stored. `init(_:)` stores the days ascending, so equal selections
  encode to the same bytes.
- `[lily/Features/Coaches/Models/CoachPriceScale.swift:CoachPriceScale.init(coaches:currencyCode:cap:)]`
  (2026-12-06; the rule below since 2026-12-07, slice Y6a): the amounts are each coach's `cheapestPrice(in:)`,
  the lowest price among their offers that are not free and are in the currency, and the amount of `cap` when it
  is given, is in the currency and is not free: a cap in force is always on the scale, so the slider can show and
  move it whatever the list holds. `nil` only when there is no amount at all: no coach on the list is priced in
  the currency and no cap is set in it (a free offer is no price, a cap in another currency is none). The
  highest end is the dearest amount. The lowest is the cheapest amount when it is under the dearest, and nothing
  (0) otherwise, so a list at one price, or a cap alone, runs from nothing up to it and its slider still moves
  (until slice Y6a fewer than two different amounts gave no scale). The step is the first of
  `AppConfig.Coaches.Filter.priceSteps` that keeps the stops at or under `maxPriceStops` (20), else the largest
  step; the range runs from the lowest rounded down to the step to the highest rounded up to it.
  `position(of:)` is the cap clamped into the range, and the far end for no cap or one in another currency;
  `cap(at:)` is `nil` at or beyond the far end, which stands for any price.
- `[lily/Features/Coaches/Models/CoachFindState.swift:CoachFindState.resolve]` (2026-12-06): in this order:
  `.list` whenever a coach is visible, whatever else is true; `.loading` while waiting; `.failed` only when
  nothing is held for the sport and the load failed; else `.nothingMatches` when the list is narrowed and `.empty`
  when it is not. Coaches the filter hides are content, so a failed reload over them reads `.nothingMatches`, not
  `.failed`.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachDestination]` (2026-12-06): `preview` is the
  opener's copy of the coach for the first frame, `nil` when the opener holds none; it takes part in equality and
  hashing. Since 2026-12-10 an opener without a copy hands over what it does know as `intro`, which takes part
  in both too: `init(booking:)` names the booking's coach (`booking.coachId`) with no preview and a
  `CoachIntro` of the booking's `coachName`, `coachDeleted` and `types`, the coach's as they were at the
  request. `CoachIntro.shownName` is `Tombstone.displayName(displayName, deleted:)`, read when drawn, so it
  follows the app's language. The intro carries what a page's header draws and no more: a booking's place is
  left out, since the page draws the place under sections a booking does not know. `init(id:)` alone (a link
  that knows nothing else) leaves both `nil`. `CoachReviewsDestination.nextCursor` is `nil` when `loaded` is everything.
  `CoachScheduleDestination` names the schedule page, where a session is picked and asked for (built
  2026-12-07, slice Y3). There is no `SessionReviewDestination` any more (removed 2026-12-07, slice Y5): "Rate"
  on a finished session, "Write a review" on a coach's page and the review prompt all open the one review
  sheet with the booking to review, and nothing is pushed ([`../Views/EGM.md`](../Views/EGM.md)). There is no
  `BecomeCoachDestination`
  any more: since slice Y4 the way into coaching is not a pushed page.
- `[lily/Features/Coaches/Models/CoachDestinations.swift:CoachingDestination]` (2026-12-07, slice Y4): the
  coach's own pages behind the Coaching pane's link rows: `schedule` (general availability and the week grid of
  the coach's own hours), `offers` and `profile` (what people read about the coach, and whether they are
  listed). `CoachOfferRoute` names an offer's editor, the offer with `offerID` or a new one for `nil`;
  `CoachRuleRoute` a rule's editor, the rule at `index` or a new one for `nil`. They carry an id and an index,
  never the value: the editor reads the offer or the rule from the draft when it opens
  ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). The map picker of the coach profile page has no value
  here: that page pushes it with `navigationDestination(isPresented:)` ([`../Views/EGM.md`](../Views/EGM.md)).
- `[lily/Features/Coaches/Models/CoachPageOffer.swift:CoachPageOffer]` (2026-12-06): `none` is not offered at
  all, `signIn` is offered to a guest who is asked to sign in first, `open` is offered. Which one a page's chat
  and booking get is `CoachPageViewModel`'s rule ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)).
- `[lily/Features/Coaches/Models/CoachFacts.swift:Coach.priceLine]` (2026-12-06; the rule below since
  2026-12-07, slice Y6a): `nil` without an offer. With no offer that costs anything, the cheapest offer's
  `priceText` ("Free"). Otherwise the priced part is the `priceText` of the cheapest offer that is not free,
  inside `AppBranding.Coaches.Find.from(_:)` when another offer that is not free costs more and alone otherwise
  ("from €30", "€45"); free offers never earn the "from". When the cheapest offer of all is free, the line is
  that offer's `priceText`, `AppBranding.Events.captionSeparator` and the priced part: "Free · from €30", or
  "Free · €45" beside one paid price. It never reads "from Free" (it did until slice Y6a, when the cheapest
  offer was free and any other cost more). `priceText` is the price's `text`, or `AppBranding.Events.free` for
  an offer without a
  price; `lengthText` is the minutes as an abbreviated measurement in `AppLocale.locale`, and since 2026-12-07
  (slice Y4) it is `CoachOffer.lengthText(minutes:)` of the offer's minutes: the static form words a length
  where there is no offer yet (the offer editor's slider), so the slider spells a length exactly as every card
  and page words an offer's, in minutes
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.lengthText(minutes:)`]. `termsText`
  (2026-12-07, slice Y3) is the length, then the price, joined by `AppBranding.Groups.caption`, the separator
  every card's caption uses: what an offer comes to, under its name on the schedule page
  [`lily/Features/Coaches/Models/CoachFacts.swift:CoachOffer.termsText`].
- `[lily/Features/Coaches/Models/CoachFacts.swift:Coach.nextFreeLine(now:calendar:)]` (2026-12-06):
  `Find.noFreeTime` without `nextFreeAt`. A start before the day `AppConfig.Coaches.weekLength` days after the
  start of `now`'s day is worded with `LilyTheme.DateStyles.weekdayTime`, a later one with `dayTime`, both in the
  calendar's zone, inside `Find.nextFree(_:)`.
- `[lily/Features/Coaches/Models/CoachFacts.swift:CoachWeekdays.ordered(calendar:)]` (2026-12-06): the seven ISO
  numbers starting from the calendar's first weekday (Monday first gives 1 to 7, Sunday first 7, 1 to 6).
  `shortName(_:locale:)` reads the Gregorian calendar's short standalone symbols in the locale (default
  `AppLocale.locale`) at index `day % 7`, so ISO 7 is Sunday; an index the symbols do not hold reads as the
  number itself.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:SessionsAgenda.init(bookings:now:)]` (2026-12-07, slice
  Y3): `bookings` is taken in the backend's order, by start. Each booking is judged by how it reads at `now`,
  not by the status a list loaded earlier still holds, and lands in exactly one list. `waiting` holds the
  bookings whose `status(now:)` is `.pending` (a request whose start has not passed); `upcoming` those whose
  stored status is `.approved` and that have not ended, so a session under way is still there. Those that
  `isOver(now:)` are split in two since 2026-12-07 (slice Y6a): `calledOff` holds the ones that
  `isCalledOffAhead(now:)`, declined or cancelled while their start is still ahead, and `past` the rest (the
  finished, the expired, a status this build cannot name, and the declined and cancelled ones whose start has
  come). A session cancelled for next week is thus not under "Past"; once its start passes it is. `waiting`,
  `upcoming` and `calledOff` keep the given order, the nearest start first; `past` is reversed, the latest start
  first. `isEmpty` is all four empty.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isCalledOffAhead(now:)]` (2026-12-07, slice Y6a):
  the stored status is `.declined` or `.cancelled` and `startsAt` is after `now`; at the start itself it is no
  longer ahead. It reads the stored status, not `status(now:)`: neither of the two changes with the clock.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.isOver(now:)]` (2026-12-07): by `status(now:)`.
  `.pending` is never over; `.approved` is over once `hasEnded(now:)`; `.declined`, `.cancelled`, `.expired` and
  `.unknown` are over. A request whose start passed unanswered reads `.expired` and so is over; a status this
  build cannot name is over and is not waited for.
- `[lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.standing(now:)]` (2026-12-07): the mark of a
  booking that is over. `AppBranding.Coaches.Sessions.finished` when `status(now:)` is `.approved`, else that
  status's `displayName` (the raw name for an unknown one). It does not ask whether the session ended: a caller
  asks it only of a booking that `isOver(now:)`. `shownCoachName` is `Tombstone.displayName(coachName, deleted:
  coachDeleted)`, the localized "Deleted user" once the coach's account is gone
  [`lily/Features/Coaches/Models/SessionsAgenda.swift:Booking.shownCoachName`].
- `[lily/Features/Coaches/Models/CoachScheduleState.swift:CoachScheduleState]` (2026-12-07): `loading` until the
  starts answer, `grid` with the week to draw, `empty` when the coach has no hours for the offer in the week,
  `failed` when there is nothing to show and the read failed. Which one holds is `CoachScheduleViewModel.state`'s
  rule ([`../ViewModels/EGM.md`](../ViewModels/EGM.md)). `phase` (2026-12-10) is the case without the grid it
  carries: two grids are one phase, so a screen that keys a fade on it keeps a grid that changes in place (a
  start chosen, a half hour opened) the view it was.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat]` (2026-12-07): every method of this
  file words in `locale` and in the zone of `calendar` (`calendar.timeZone`), through `Date.FormatStyle` and
  `Date.IntervalFormatStyle` built with both, so a session reads the same on the grid, in the request and in My
  sessions. `day(_:)` is the abbreviated weekday, the day and the abbreviated month ("Tue 8 Dec" in British
  English); `time(_:)` the hour and the minute; `weekday(_:)` and `dayOfMonth(_:)` the two halves of a grid
  column's head. `hours(from:to:)` is the time-only interval from the start to the end, and an end before the
  start is read as the start. `session(from:to:relativeTo:)` is the day and the hours joined by
  `AppBranding.Coaches.Schedule.dayTimeSeparator`; the day is
  `day(_:relativeTo:)` when a moment is given and `day(_:)` otherwise. `week(_:)` is the interval from the span's
  start to one second before its end, as days and abbreviated months, so it names the week's first and last day
  and never the day after. `zoneName` is the zone's generic name in the locale, or its identifier when it has
  none.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.day(_:relativeTo:)]` (2026-12-07):
  the distance is counted in the calendar's days, from the start of `now`'s day to the start of the date's day,
  never in the hours between the two moments. A distance of at most one day either way is worded by a
  `RelativeDateTimeFormatter` in the locale and the calendar, with named values and a capital first letter
  ("Today", "Tomorrow", "Yesterday"); any other reads as `day(_:)`.
- `[lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.cellTime(_:)]` (2026-12-07): a start
  inside a grid cell. `time(_:)` unless the locale's hour cycle is one of the two twelve-hour ones. On a
  twelve-hour clock the text is put together here, the hour without a leading zero (12 for the hour 0), a colon
  and the minutes in two digits ("6:00"), and the half of the day is left to the row: asked to leave it out, the
  system's style pads the hour ("06:00"). `rowTime(_:on:)` is the time of day at a row's edge: the instant the
  time shows on the day in the calendar's zone, worded as the hour with the abbreviated half of the day ("6 PM")
  on a twelve-hour clock and a full hour, and as `cellTime` otherwise; a time the day does not have (a clock
  change skips it) reads as its `wireText`
  [`lily/Features/Coaches/Models/SessionTimeFormat.swift:SessionTimeFormat.rowTime(_:on:)`].
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.clock(_:)]` (2026-12-07, slice Y4): a
  rule's times are times of day, not instants. `clock(_:)` words the hour and the minute in the locale's own
  clock on a fixed reference day in GMT, so it reads the same whatever zone the calendar carries; `24:00` reads
  as midnight; a time the reference day could not place reads as its `wireText`. `hours(from:to:)` over two
  `ClockTime`s places both on a fixed reference day in the calendar's zone (`CalendarDay.moment(of:in:)`) and
  words them as a session's hours are, by the `Date` form of `hours(from:to:)`; hours that close at the day's
  end are instead the two `clock(_:)` texts joined by `AppBranding.Coaches.Hours.rangeSeparator`, since across
  midnight the system's interval would name both dates
  [`lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.hours(from:to:)`].
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.weekdays(_:)]` (2026-12-07, slice Y4):
  the days are read ascending, each once, and cut into runs of days in a row. A run of three or more is named
  by its two ends joined by `Hours.rangeSeparator` ("Mon – Fri"); a shorter one is listed day by day; the runs
  are joined by `Hours.listSeparator` ("Mon – Wed, Sat"). The names are `CoachWeekdays.shortName(_:locale:)` in
  the value's locale. The week does not wrap: Sunday (7) and Monday (1) are never one run. No day reads as an
  empty text. Both separators are
  constants, not catalog keys; the range's spaces do not break. A rule has no one-line form: its weekdays and
  its hours are worded apart and a row sets one over the other.
- `[lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ago(_:relativeTo:)]` (2026-12-07,
  slice Y4): `ago(_:relativeTo:)` is a `RelativeDateTimeFormatter` in the locale and the
  calendar with short units and named values ("yesterday", "now" where the language has the word); a date after
  `now` is read as `now`, so it never names something still to come. `ordinal(_:)` is an ordinal ("3rd") only
  where the locale's language is English; in every other language it is the plain number in the locale, for
  phrases worded round a cardinal
  [`lily/Features/Coaches/Models/CoachHoursFormat.swift:SessionTimeFormat.ordinal(_:)`].
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:CoachingAgenda.init(bookings:now:calendar:)]` (2026-12-07,
  slice Y4): `bookings` is taken in the backend's order, by start, and every list keeps it, the nearest start
  first. `requests` are the bookings that `canAnswer(now:)`, pending before their start, in whichever week; a
  request whose start passed, a declined and a withdrawn one are in no list. The confirmed ones are those whose
  stored status is `.approved`; of those that have not ended (`hasEnded(now:)`, so a session under way still
  stands) `thisWeek` holds the ones that start before the end of the week `now` falls in and `later` the rest.
  The week is `WeekSpan(containing: now, calendar:)`, the given calendar's, so where it begins follows the
  calendar's first weekday. `sessionsThisWeek` counts the confirmed bookings that start inside that week, the
  finished ones included and earlier weeks' not, so it is a number of its own, not `thisWeek.count`.
  `hasSessions` is
  `thisWeek` or `later` holding a booking. A booking can stand in `requests` or in one of the two session lists,
  never in both.
- `[lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.clientLine(format:)]` (2026-12-07, slice Y4):
  `AppBranding.Coaches.Dashboard.newClient` while `isNewClient` (no `sessionsTogether`, or fewer than one);
  otherwise `Dashboard.sessionWithYou(_:)` around `format.ordinal(sessionsTogether + 1)`: the earlier sessions
  together, plus this one. `offerLine` is the snapshot offer's name, its `lengthText` and its `priceText` joined
  by `AppBranding.Groups.caption`, with the spaces inside the length and inside the price made non-breaking, so
  a wrapped line breaks between the facts and never between a number and its unit. `shownBookerName` is
  `Tombstone.displayName(bookerName, deleted: bookerDeleted)`, the localized "Deleted user" once the booker's
  account is gone [`lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.offerLine`,
  `lily/Features/Coaches/Models/CoachingAgenda.swift:Booking.shownBookerName`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep]` (2026-12-07, slice Y4): one entry on
  the become-a-coach flow's navigation path. Only `walk` (`sports`, `about`, `offers`, `place`, `hours`, in that
  order) is walked by Next; `offer(id:)`, `rule(index:)` and `map` are pages a step pushes over itself (an
  offer's editor, a rule's editor, the map), cases of this enum because the flow's stack is bound to a path of
  this one type. `owning(_:)` names the step whose page shows an issue, by an exhaustive switch, so a new
  `CoachDraft.Issue` does not compile until it has a page: the two sport issues on `sports`, the headline's and
  the about's and, since 2026-12-08 (slice Y7), the three name issues on `about`, where the name field stands,
  the five offer issues on `offers`, the four place issues (`.placeNotChosen` among
  them) on `place`, the two hours issues on `hours`; it never answers a pushed page
  [`lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.owning(_:)`].
- `[lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardTitle]` (2026-12-07, slice Y4):
  the chrome copy the shared scaffold reads ([`../../Create/Views/EGM.md`](../../Create/Views/EGM.md)).
  `wizardKindTitle` is `AppBranding.Coaches.Find.becomeTitle` on every step. `wizardTitle` is the step's own
  title from `AppBranding.Coaches.Become`; a pushed page answers the title of the step it stands over (`offer`
  as `offers`, `map` as `place`, `rule` as `hours`), for exhaustiveness alone. `wizardCaption` is the step's
  caption and `nil` for the three pushed pages. `wizardSubmitTitle` is `Become.submit` and
  `wizardSubmitIdentifier` `AccessibilityIdentifiers.coachWizardSubmit`.

## Side Effects

- None. `CoachOffer.newID()` and the default `clientBookingId` of `BookingRequest` draw a random UUID; the default
  zone of `CoachDraft.init(timeZone:)` is the device's. The default calendar of `Coach.nextFreeLine(now:calendar:)`
  and `CoachWeekdays.ordered(calendar:)` is the device's (`.current`), and the wording of `CoachFacts.swift` reads
  the app's language (`AppLocale.locale`, `localized`). The defaults of `SessionTimeFormat.init(locale:calendar:)`
  (2026-12-07) are the app's language and the device's calendar, which is where the device's zone and clock
  come in; a value built with both named reads neither. `Booking.standing(now:)` and `shownCoachName` read the
  app's language through `localized`. Since 2026-12-07 (slice Y4): a new `CoachOfferDraft` draws a random UUID
  for its id by default (`CoachOffer.newID()`), and both its inits default the locale the price is typed and
  seeded in to the app's (`AppLocale.locale`); `Booking.clientLine(format:)` defaults to `SessionTimeFormat()`,
  the app's language and the device's calendar; `CoachingAgenda.init(bookings:now:calendar:)` has no default and
  reads neither the clock nor the device's week. The copy of `CoachWizardStep`, `CoachesSegment.title`,
  `Booking.clientLine(format:)`, `offerLine` and `shownBookerName` read the app's language through `localized`
  (and, for the length and the price of `offerLine`, `AppLocale.locale`); the `SessionTimeFormat` extension of
  `CoachHoursFormat.swift` reads the value's own locale and calendar and two separator constants, no catalog
  key. None of the draft's edits (`CoachDraft+Editing.swift`) reads anything but the draft and
  `AppConfig.Coaches`. Since 2026-12-08 (slice Y7) `CoachDraft.nameIssues` reads `AppConfig.DisplayName` and
  the profile's `DisplayNameDraft`, both pure; `CoachSaveOutcome` holds a value and does nothing. Since
  2026-12-10 `CoachFilterLine`'s default `locale` is the app's (`AppLocale.locale`), its words read the app's
  language through `localized`, and the order of its days is the device calendar's
  (`CoachWeekdays.ordered()`); `CoachFilter.activeCount` reads the filter alone.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `CoachTimeValuesTests` (the two scalars, skipped and
  repeated times, an interval's end as a moment), `HoursIntervalTests`, `SlotCalendarTests` (Berlin's two clock
  changes as the plan's L1 note counts them, holds judged by overlap, a date computed in Auckland), `WeekGridTests` (a device in New York and in Kathmandu over a coach in Berlin), `CoachModelTests` (the
  rating's arithmetic, a booking's rules per side, the draft's issues), `CoachCodingTests` (every contract sample of
  `lilyTests/Support/CoachFixtures.swift:ContractSamples`, the payloads' keys and omissions, round trips). Since
  2026-12-07 (slice Y6a) those samples are Laurel's own JSON, copied from its strict-JSON suites (each names the
  constant it is); they were the plan's. `CoachCodingTests.aFractionalPriceReachesTheRequestBodyExactly` pins a
  price of 19.99 from the decoded coach into `BookingRequestPayload`'s body.
- The review fixes (2026-12-07, slice Y6a), under the same command: `WeekGridLinesTests` (the booking grid
  marking the hours its rows skip and nothing before its first row, the coach's grid with an hour of margin and
  the gaps before and after, a gap the coach asked to see drawn as rows, a week that holds nothing showing every
  row of the editor, the margin staying inside the day, `startsPastTheHorizonAreNotDrawn`);
  `WeekGridTests.coveringRowsAndClosedCellsAnswerTheirInstant` (an `EditorRows` grid, a closed cell's instant, a
  day outside the week); `SessionsAgendaTests.aBookingStandsInTheSectionOfItsStatus` (a declined and a cancelled
  session ahead in `calledOff`, the nearest first, and in `past` once their time has passed);
  `CoachPriceScaleTests.thereIsNoScaleWithoutAPriceInTheCurrency`, `aListAtOnePriceRunsFromNothingUpToIt` and
  `aCapInForceIsAlwaysOnTheScale`; `CoachFactsTests.aFreeOfferBesidePricedOnesIsNamedBesideThem`;
  `BookingRefusalTests.theMocksBookingsFollowTheBackendOnACancelAndOnACoachWhoIsGone` (a cancel leaves
  `answeredAt` as it was, a read offers no review of a coach whose account is gone) and
  `CoachModelTests.anAnswerOrACancelMovesTheStatusAndStampsIt` (the status and `cancelledBy` of a cancel);
  `WeekGridLinesTests.rowsLessThanAStepApartAreNoGap` (slice Y6b: rows a quarter hour off each other, with and
  without a range, make no gap and no backwards range).
- The screens' values (2026-12-06, slice Y2), under the same command: `CoachFilterTests` (each criterion, the
  default, `clear`, a cap in another currency), `CoachFilterStoreTests` in the same file for `PersistedCoachFilter`
  (what this build cannot offer is left out, every key missing, equal selections storing the same bytes),
  `CoachPriceScaleTests` (the span, the larger steps of a wide spread, no scale without a price in the
  currency, a list at one price, a cap in force, the far end as any price), `CoachFindStateTests` in
  `lilyTests/Coaches/CoachPriceScaleTests.swift`
  (the order of `resolve`, and `CoachesSegment.offered`) and `CoachFactsTests` (the price line, a free offer
  beside priced ones, an offer's price and length, the next free start, the weekdays' order and names, a deleted
  coach's name). The destinations and `CoachPageOffer` have no
  suite of their own: `CoachPageViewModelTests` and `CoachReviewsViewModelTests` exercise them.
- Find's filter in words and as a count (2026-12-10), under the same command: `CoachFilterLineTests`
  (`lilyTests/Coaches/CoachFilterLineTests.swift`), in a fixed locale (`en_IE`):
  `theDefaultsSayNothingAndCountNothing`, `everyCriterionIsOnePartInTheSheetsOrder` (five parts and a count of
  five: "Tennis", "20 km", a part that begins "up to " and holds the amount, "4.5+ rating", which is
  `RatingNumber`'s text, and "Mon, Wed"), `activeMeansAtLeastOneCounted` (`isActive == (activeCount > 0)` over
  three filters) and `eachCriterionAloneIsCountedOnceAndNamedOnce` (each of the five criteria set alone on
  the defaults: `activeCount` is 1 and the line has one part, so the button's count and the line never part
  over one criterion).
- The booking screens' values (2026-12-07, slice Y3), under the same command: `SessionsAgendaTests` (a booking
  in the section of its status, the called-off ones among them, a request whose start passed and a confirmed
  session until it ends, how what is over stands, a status this build cannot name, a deleted coach's name), `SessionTimeFormatTests` (a session as
  its day and its hours, the calendar's zone, today, tomorrow and yesterday by the calendar's days, a week from
  its first day to its last, a column's weekday and date, a twelve-hour clock's cell and row, the zone's name;
  British and American English, Berlin and New York, whatever the machine is set to),
  `WeekGridTests.aStartIsFreeOnlyWhileTheGridOffersItFree` (`WeekGrid.isFree(_:)` over grids drawn in Berlin, New
  York and Kathmandu: free, taken, no start at all, another week) and
  `CoachFindStateTests.findAndMySessionsAreOfferedToEveryone` in `lilyTests/Coaches/CoachPriceScaleTests.swift`
  (both segments for a coach and for anyone else, and their titles). `CoachScheduleState` has no suite of its
  own: `CoachScheduleViewModelTests` exercises every case; its `phase` and `WeekGrid.init(span:)` (2026-12-10),
  which views alone read, are pinned in `WeekGridTests`: `aStatesPhaseLeavesItsGridOut` (two different grids
  are one phase, every other state its own) and `aWeekNotAnsweredYetNamesItsDaysAndHoldsNoCell` (the span,
  its seven days, no row and no cell on any day). `CoachDestination.init(booking:)` and `CoachIntro.shownName`
  (2026-12-10) are pinned by `CoachCacheTests.aPageWithNothingCachedDrawsWhatItsOpenerKnew` and
  `CoachCacheTests.aBookingOfADeletedCoachIntroducesTheTombstone` (`lilyTests/Coaches/CoachCacheTests.swift`). No unit test reads `CoachOffer.termsText` or
  `BookingRequest.id`: the schedule's offer control and the request sheet
  are walked by `lilyUITests/LilyCoachBookingTests` (`./scripts/ci.sh ui`).
- A request's terms (2026-12-07, slice Y5), under the same command:
  `OfferChangedTests.aRequestCarriesTheOffersTermsAsShown` (`lilyTests/Coaches/OfferChangedTests.swift`: a request
  takes the offer's id, length and price; `agrees(with:)` holds for the same offer and for a renamed one, and
  not for another length, another price, a free offer in place of a priced one or another offer);
  `OfferChangedTests.theBodyIsTheOneTheBackendAccepts` (`BookingRequestPayload` against the two bodies Laurel's
  suite accepts, `ContractSamples.bookingRequestBody` and `freeBookingRequestBody` in
  `lilyTests/Support/CoachNoticeSamples.swift`: the same keys, `minutes` always, `price` only for a priced
  offer); `CoachCodingTests.theBookingReviewAndOverridePayloadsOmitWhatIsNotSet` (the body's keys with and
  without a price and a note); `CoachModelTests.aRequestKeepsItsIdAndSendsItsNoteTrimmed` and
  `CoachModelTests.aRequestRecognisesItsStoredBooking` (`describes(_:)` over the coach, the start and the note);
  `MockRequestCapsTests.anOfferChangedSinceItWasShownIsRefused` (a replay with the same terms describes the
  stored booking, the same id with another price does not). `CoachOffer.hasSameTerms(as:)` has no test of its
  own: `OfferChangedTests.theSchedulePageReadsTheCoachAgainAndClosesTheSheet` and
  `OfferChangedTests.aChangeThatLeavesTheTermsAloneKeepsTheSheet` exercise it through `CoachScheduleViewModel`
  (a longer offer, a renamed one); no unit test hands it a changed price or a free offer. The tests build
  requests through `BookingRequest.fixture` and a test-only `init(coachID:offerID:startsAt:note:clientBookingId:)`
  (an hour, free) in `lilyTests/Support/CoachFixtures.swift`.
- The coach's side (2026-12-07, slice Y4), under the same command: `CoachDraftEditingTests` (a typed name beside
  a proposed spot is no chosen place, a tapped suggestion choosing it until its name is reworded, a spot set on
  the map, a stored coach's place read as chosen, a proposed spot alone being no edit of the user's, the detail
  line joining the name on the wire and counting against its length, up to three sports, an offer replaced by
  its id or joining while there is room, the last offer kept, a rule put in its place with the list kept in
  order, a rule removed by its index, a draft brought back to the stored coach) and, in the same file
  (`lilyTests/Coaches/CoachDraftEditingTests.swift`), `WeeklyHoursNormalizedTests` (the same hours on different
  days joined, overlapping and touching rules merged, a longer day leaving the rule it shared, the order, an
  invalid rule dropped and a second pass changing nothing); `CoachOfferDraftTests` (a new offer, the name's
  limits, a price the field cannot read, one beyond the backend's limits, the stored offer trimmed, free without
  a price and priced in the currency picked beside it, a stored offer seeding its price in the draft's locale, a
  free stored offer taking the user's currency, the slider snapping a length to its steps, a line for every
  issue); `HoursRuleDraftTests` (a new rule as the one offered first, a rule needing a day and an end after its
  start, the weekdays stored Monday first, a start moved past the end moving the end along, the starts and the
  ends on offer, a tap on a day, a line for every issue); `CoachHoursFormatTests` (weekdays as runs and lists, a
  rule's hours reading as a session's do, hours that close at midnight, a time of day on the locale's clock in any zone, the slider's
  length reading as an offer's does (`CoachOffer.lengthText(minutes:)`), "ago" never pointing ahead, an ordinal
  in English alone); `CoachingAgendaTests` (the
  requests still to answer, the confirmed sessions split into this week and later with the week's count, the
  week as the calendar's, a new client and which session this would be, the offer line, a deleted booker's
  name); `CoachFindStateTests.coachingIsOfferedOnlyToACoachAfterMySessions` in
  `lilyTests/Coaches/CoachPriceScaleTests.swift` (the third segment, its place and its title);
  `CoachModelTests.aDraftNamesEveryRuleItBreaks` (the route's sixteen issues and their order; since 2026-12-08,
  slice Y7, `Issue.allCases` counts nineteen, the name's three among them); and
  `CoachWizardModelTests.everyIssueHasAStepOfTheWalkAndAMessage` (`CoachWizardStep.owning(_:)` answers a step
  of `walk` for every issue, the name's included). No unit test reads the chrome copy of `CoachWizardStep`
  (`wizardTitle`,
  `wizardCaption` and the rest), `CoachingDestination`, `CoachOfferRoute` or `CoachRuleRoute`: the flow's pages
  and the coach's own pages are walked by `lilyUITests/LilyCoachingTests` (`./scripts/ci.sh ui`). No unit test
  reads the two `hasRoom` lists directly: `CoachDraftEditingTests` pins the limits through `canAddOffer` and
  `canAddRule`, which read them.
- The name and the outcome (2026-12-08, slice Y7), under the same command:
  `CoachNameTests.theDraftJudgesTheNameByTheProfilesLimits` in `lilyTests/Coaches/CoachNameTests.swift` (a blank
  name is `.nameMissing` for `nameIssues` and nothing for `issues`; thirty-two code points pass and a
  thirty-third is `.nameTooLong`; the default name between spaces is `.nameIsPlaceholder` and the same letters
  in lower case are a name; each of the three is owned by `.about` and has its message; a full draft still
  makes a `SaveCoachPayload`); `CoachModelTests.aDraftStartsFromTheStoredCoachAndKnowsWhenItWasSaved` (a draft
  made from a stored coach starts without a name, and `matches(_:)` holds for a draft under another name than
  the coach's); `CoachModelTests.aDraftNamesEveryRuleItBreaks` (nineteen cases).
  `MockCoachNameTests.theMockRefusesACoachForAnAccountUnderTheDefaultName` reads `Coach.saving(_:at:named:)`
  with a name (the coach is stored and listed under the profile's); the test double
  `FakeMyCoachRepository` (`lilyTests/Support/CoachDoubles.swift`) calls it without one, and no test asserts
  that the stored name then stays. `CoachSaveOutcome` has no suite of its own: its four cases and `coach` are
  read by `MyCoachStoreFreshnessTests` in `lilyTests/Coaches/MyCoachStoreFreshnessTests.swift`
  (`aSaveRefusedForWantOfANameSaysSo`; `aCreateRunsItsPreparationOnlyForSomeoneWhoIsNoCoach`, `.notStored`,
  `.stored` and `.existing` in turn), by `MyCoachStoreTests` (`aSaveRepeatsALostRaceAndReportsARefusal`,
  `savingCreatesTheCoachAndTellsTheSiblings`) and by `CoachWizardGuardTests`
  (`aFlowBegunBeforeTheOwnCoachAnsweredNeverReplacesTheStoredProfile` expects `.existing` with the stored
  coach). That the body has no name key:
  `CoachCodingTests.theSavePayloadCarriesTheContractsKeys`, whose draft has a name and whose body has exactly
  the contract's ten keys. `displayName` counting in `hasSameContent(as:)` is pinned through the editor
  (`CoachNameTests.aCoachsPageSavesAChangedNameThroughTheProfile`). As rendered, on the about page of the flow
  (`./scripts/ci.sh ui`): `LilyCoachingTests.testBecomingACoachLandsOnCoaching` (no way on without a name, nor
  under "Player", each with its message).
