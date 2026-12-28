# Coaches: Models, part 5: the setup drafts and the wizard's steps

Source: `lily/Features/Coaches/Models/` (the files named below). One part of the directory's contract; the head
and the index of the parts are in [`EGM.md`](EGM.md).

What a coach may set about themselves, as the become-a-coach wizard and the profile, offers and hours editors
fill it: the coach's draft with its area, one offer's draft, one rule's draft, and the steps of the wizard. Each
draft's `issues` mirror the backend's limits (`AppConfig.Coaches`), so a draft that passes never earns a 400.
Nothing here asks the network; the save is the store's ([`../State/EGM.md`](../State/EGM.md)).

## Interface

- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft`: everything `PUT /api/me/coach` takes at once, and
  the name the coach is listed under, which is the account's and is saved through the profile.
  - Fields: `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.displayName`, `headline`, `about`,
    `types`, `area`, `venueName`, `storedVenueName`, `suggestedVenueName`, `meetingPoint`, `storedMeetingPoint`,
    `timeZone`, `offers`, `weeklyHours`, `listed`.
  - Built by `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.init(timeZone:)` (a new coach, in the
    device's zone) and `init(coach:)` (the stored coach, for an edit).
  - As stored: `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedDisplayName`, `trimmedHeadline`,
    `coordinate`, `trimmedVenueName`, `trimmedMeetingPoint`, `trimmedOffers`, `matches(_:)`.
  - Rules: `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.Issue`, `issues`, `areaIssues`,
    `venueSpotIssues`, `venueIssues`, `meetingPointIssues`, `nameIssues`.
  - Edits: `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.canAddSport`, `canAddOffer`,
    `canAddRule`, `canRemoveOffer`, `venueNameIsTyped`, `meetingPointIsTyped`, `pickArea(_:)`, `toggle(_:)`,
    `put(_:)`, `removeOffer(id:)`, `put(_:at:)`, `removeRule(at:)`, `hasSameContent(as:)`, `isUserEdit(since:)`.
  - `lily/Features/Coaches/Models/CoachDraft+Preview.swift:CoachDraft.preview(at:)`: the coach this draft would
    make, as a player finds it right after the save.
  - `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)` and `isStored(_:as:)`: the
    one rule of the spot a save stores.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:hasRoom` on a list of offers and on a list of rules,
  and `lily/Features/Coaches/Models/CoachDraft+Editing.swift:normalized` on a list of rules: the same hours said
  with the fewest rules.
- `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft`: where a coach works, as the place picker
  fills it (`PlacePickingDraft`): `locationName`, `coordinate`, `spotPickedOnMap`, `suggestedName`, `stored`,
  `init(stored:hasVenue:)`, `pick(_:)`, `isChosen`, `pinsVenue`.
- `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft`: one offer as its editor fills it: `id`,
  `name`, `minutes`, `priceText`, `currencyCode`, `packs`, `locale`, `init(currencyCode:locale:id:)`,
  `init(offer:currencyCode:locale:)`, `trimmedName`, `amount`, `isFree`, `issues`, `offer`, `sliderMinutes`. Its
  packs are in [`EGM-Packs.md`](EGM-Packs.md).
- `lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft`: one rule of general availability as its
  editor fills it: `days`, `from`, `to`, `init(rule:)`, `starts`, `ends`, `issues`, `rule`, `toggle(day:)`,
  `setStart(_:)`; `lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`.
- `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep`: one entry on the become-a-coach flow's
  navigation path: the steps (`intro`, `sports`, `about`, `offers`, `place`, `hours`, `photos`, `preview`), the
  pages a step pushes over itself (`offer(id:)`, `rule(index:)`, `map`, `photoLibrary`, `photoCamera`) and
  `done`; a `WizardStep`.
  - `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk(photos:)`, `owning(_:)`,
    `wizardTitle`, `wizardCaption`, `wizardSubmitTitle`, `wizardSubmitIdentifier`.
- `lily/Features/Coaches/Models/CoachWizardExit.swift:CoachWizardExit`: how a new coach leaves the end of the
  flow: `coaching` or `schedule`.

## Invariants

### The coach's draft

- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.displayName` is never on the coach route's wire: it
  is the account's display name, saved through the profile's rename.
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.storedVenueName`,
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.suggestedVenueName` and
  `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.storedMeetingPoint` never reach the wire: they say
  whose words a field holds.
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.trimmedMeetingPoint` is `nil` for a blank one and
  for any without a venue: a meeting point goes only with a venue.
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.issues` lists the rules in the order the wizard's
  pages ask: sports, about, offers, the area, the venue's spot, the venue's name, the meeting point, hours; the
  name is judged apart by `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues`.
- The limits live in `AppConfig.Coaches`: `typesRange`, `headlineLength`, `aboutMaxLength`, `offersRange`,
  `offerNameLength`, `locationNameMaxLength`, `meetingPointLimit` (code points) and `maxWeeklyRules`
  (`lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.issues`).
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.areaIssues` is `.coordinateMissing` without a spot
  and `.placeNotChosen` for a spot the coach never chose.
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.venueSpotIssues` is `.venueSpotNotSet` for a venue
  named over a chosen spot that is an area's alone: the pin, the directions and the calendar would lead to the
  middle of an area.
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.nameIssues` is `.nameIsPlaceholder` for exactly
  `AppConfig.DisplayName.backendDefault`, else the profile's own rule (`DisplayNameDraft`).
- `lily/Features/Coaches/Models/CoachDraft.swift:CoachDraft.matches(_:)` is how a save whose answer is lost is
  recognised as landed; the spot is judged by
  `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.isStored(_:as:)`.
- `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.storedSpot(_:)` keeps a venue's spot as it came
  and rounds a spot without a venue to `AppConfig.Coaches.areaDecimals`;
  `lily/Features/Coaches/Models/CoachDraft+Spot.swift:CoachDraft.isStored(_:as:)` accepts, without a venue, any
  spot within that grain, because the device and the backend round a half apart.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.pickArea(_:)`: a tapped suggestion is the
  area; a venue also names the venue unless the coach typed its name in this draft, and a venue it renames loses
  the stored meeting point while a typed one stays; a place that is no venue takes back only a name an earlier
  suggestion gave.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.toggle(_:)` does nothing for a sport past
  the limit; `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.removeOffer(id:)` keeps at least
  one offer.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.put(_:at:)` keeps the rules normalized; how
  many there may be is judged of the result.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:normalized` merges each weekday's intervals and writes
  one rule per distinct interval, by first weekday and start; invalid hours and a weekday outside the week fall
  away.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.hasSameContent(as:)` ignores what never
  reaches the wire, so an edit brought back to the stored coach has nothing to save.
- `lily/Features/Coaches/Models/CoachDraft+Editing.swift:CoachDraft.isUserEdit(since:)` does not count a spot
  the flow only proposed.
- `lily/Features/Coaches/Models/CoachDraft+Preview.swift:CoachDraft.preview(at:)` is `nil` without a spot; it
  carries the id `AppConfig.Coaches.draftPreviewID`, nobody's review, no session, and the next free start its
  general hours give by `SlotCalendar`.

### The area

- `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.isChosen` needs the coach's own choice: a
  spot set on the map, a suggestion that still names the field or whose name is cleared, or the stored spot as
  it came; the device's position is only ever proposed, and other words typed after a suggestion void it.
- `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.pinsVenue` is true for a spot set on the map
  in this draft, a tapped venue's, or one stored with a venue; a town or a district and a spot stored without a
  venue are an area's alone.
- `lily/Features/Coaches/Models/CoachAreaDraft.swift:CoachAreaDraft.locationName` finds the spot and never
  reaches the wire, whose `locationName` is the venue's.

### One offer and one rule

- `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.id` is client-chosen for a new offer and
  kept across edits.
- `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.init(offer:currencyCode:locale:)` keeps a
  priced offer's currency and gives a free one the user's.
- `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.isFree` is an empty price or one at or
  under nothing; `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.issues` names the name's
  rules (`AppConfig.Coaches.offerNameLength`), then a price that cannot be read or is out of range.
- `lily/Features/Coaches/Models/CoachOfferDraft.swift:CoachOfferDraft.offer` is `nil` while the offer or its
  packs break a rule; the stored length is on `AppConfig.Coaches.offerMinutesStep` inside
  `AppConfig.Coaches.offerMinutesRange`.
- A new `lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft` is `AppConfig.Coaches.firstRuleDays`
  at `AppConfig.Coaches.firstRuleHours`, the rule a coach is offered first
  (`lily/Features/Coaches/Models/HoursRuleDraft.swift:WeeklyHours.firstOffered`); the starts and ends on offer
  stand on the grid of `AppConfig.Coaches.slotStepMinutes`, midnight included as an end.
- `lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.setStart(_:)` moves an end at or before the
  new start an hour past it, so the rule stays a stretch of time.
- `lily/Features/Coaches/Models/HoursRuleDraft.swift:HoursRuleDraft.rule` is `nil` while a rule is broken; its
  weekdays are stored Monday first.

### The wizard's steps

- `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk(photos:)` is the walking order; the
  photos step stands before the last look only where photos are taken. The editors, the map, the library, the
  camera and `done` are path elements, not steps of the walk.
- `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.owning(_:)` is an exhaustive switch over
  `CoachDraft.Issue`: a new issue picks its page before it compiles.
- `lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardCaption` of the photos step names
  `AppConfig.Media.coachPhotosMax`.

## Side Effects

- None: no network, disk, log or navigation. The step's copy reads `AppBranding.Coaches.Become` and
  `AccessibilityIdentifiers.coachWizardSubmit`
  (`lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.wizardSubmitIdentifier`).

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `CoachModelTests.swift`,
`CoachDraftEditingTests.swift`, `CoachDraftPlaceTests.swift`, `CoachDraftVenueNameTests.swift`,
`CoachDraftPreviewTests.swift`, `CoachAreaFieldTests.swift`, `CoachVenueSpotTests.swift`,
`CoachStoredSpotTests.swift`, `CoachMeetingPointTests.swift`, `CoachMeetingPointEditingTests.swift`,
`CoachNameTests.swift`, `CoachOfferDraftTests.swift`, `OfferPackDraftTests.swift`, `HoursRuleDraftTests.swift`,
`CoachWizardModelTests.swift`, `CoachWizardPhotosTests.swift`, `CoachCodingTests.swift` (the payload a draft
makes).
