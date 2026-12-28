# Coaches: Views: the schedule editor and the coach's editors

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachingScheduleView`, `CoachHoursViews`, `CoachingEditorViews`, `CoachOfferViews`, `CoachProfileFields`.

The coach's own pages behind the Coaching pane's chips (`CoachingDestination`): the schedule with the general
hours and the week of single days, the offers, the coach profile, and the editors of one offer and one rule.
The fields and lists here are shared with the become-a-coach flow ([`EGM-Wizard.md`](EGM-Wizard.md)). The models
decide and write (`CoachingScheduleViewModel`, `CoachProfileEditor` over `CoachDraft`:
[`../ViewModels/EGM.md`](../ViewModels/EGM.md)); every write of the coach goes through `CoachProfileStore`
([`../State/EGM.md`](../State/EGM.md)). These views never write a repository, never leave a page while its write
is out, and never restyle the shared wizard chrome. The grid's cells and header are in
[`EGM-Booking.md`](EGM-Booking.md); an offer's packs editor is in [`EGM-Packs.md`](EGM-Packs.md).

## Interface

- `lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView`: the coach's schedule page
  (`viewModel`, `store`).
- `lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRulesList`: general availability as rows, generic over
  what a row pushes (`rules`, `canAdd`, `route`).
- `lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage`: one rule's editor; its convenience
  `init(editor:...)` builds it over a `CoachProfileEditor` for the rule at an index or a new one.
- `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOffersView`: the Offers page behind the pane.
- `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingOfferEditor` and
  `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingRuleEditor`: an offer's and a rule's editor for a
  coach, built for `CoachOfferRoute` and `CoachRuleRoute`.
- `lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView`: the coach profile page.
- `lily/Features/Coaches/Views/CoachOfferViews.swift:CoachEditorGround`: the ground of a page pushed on the
  flow's stack or on the Coaches stack (`standsInWizard`).
- `lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOffersList`: a coach's offers as rows, generic over
  what a row pushes (`offers`, `canAdd`, `route`).
- `lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage`: one offer's editor; its convenience
  `init(editor:...)` builds it over a `CoachProfileEditor`.
- `lily/Features/Coaches/Views/CoachProfileFields.swift:CoachFieldsEdge`: where a coach's fields stand
  (`flowStep`, `detailPage`), which sets the leading edge of the words outside them.
- `lily/Features/Coaches/Views/CoachProfileFields.swift:CoachAboutFields`,
  `lily/Features/Coaches/Views/CoachProfileFields.swift:CoachPlaceFields`,
  `lily/Features/Coaches/Views/CoachProfileFields.swift:CoachVenueFields`,
  `lily/Features/Coaches/Views/CoachProfileFields.swift:CoachFieldFootnote`: the name, headline and text; the
  area's search and its map row; the venue and its meeting point; the line under a field.

## Invariants

The schedule page:

- The page hides the tab bar on a compact width, reads through `.task(id: viewModel.loadKey)` and reloads on
  pull-to-refresh (`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.body`).
- The general rules are drawn from the store's coach (`store.coach?.weeklyHours`); a rule saved or deleted in its
  editor is stored at once.
- The week's header names the days from the first frame and stays in place while the rows scroll; the hours fade
  in under it when the week answers (`arrivalFade(on: viewModel.state.phase)`), with a `LoadingSpace` meanwhile;
  a failed week offers a retry under the schedule route's fallback copy (`AppError.scheduleUnavailable`).
- An arrow is off where there is no such week (`previousWeek` and `nextWeek` answer `nil`).
- In a cell: an open or closed half hour that can still change is a button that toggles it; a request and a half
  hour a proposed time holds are buttons that lead to their booking (`viewModel.tap(day:row:)`); a confirmed
  session and anything of the past only show (`lily/Features/Coaches/Views/CoachingScheduleView.swift:CoachingScheduleView.cell`).
- A closed half hour that can no longer change is left out of the accessibility tree.
- A date with hours of its own carries a dot, and its date's menu resets it (`viewModel.resetDay(_:)`).
- A gap in the rows expands on a tap (`viewModel.expand(_:)`), within `AppConfig.Coaches.scheduleEditorRows`.
- A booking of several half hours is drawn as one block with the client's initials from its first cell.
- Each cell carries an identifier of its kind, day and time (`AccessibilityIdentifiers.CoachHoursCell`); the grid
  carries `coachHoursGrid`.

The lists and the editors:

- `CoachRulesList` and `CoachOffersList` push what the caller's `route` answers: the flow's stack and the Coaches
  stack each take their own values; `route(nil)` asks for a new one's editor. Where nothing can be added the
  list says why.
- An editor page leaves only once its save or delete stands; a second tap while a write is out is dropped, and
  the back button is hidden while it is out
  (`lily/Features/Coaches/Views/CoachOfferViews.swift:CoachOfferEditorPage.submit`,
  `lily/Features/Coaches/Views/CoachHoursViews.swift:CoachRuleEditorPage.submit`).
- A stored offer or rule has nothing to save until something changed from the draft the page opened with.
- For someone who is no coach yet a save or delete changes the editor's draft; for a coach it is stored at once
  (the `init(editor:...)` of both pages).
- An editor page tells its host what it holds whenever it changes (`onTyped`), so a page made again starts from
  what the earlier one held.
- A refusal of the last save is shown under the fields (`refusal`).
- A new offer's name takes the focus as the page appears.
- An offer's length is a slider over `AppConfig.Coaches.offerMinutesRange` in steps of `offerMinutesStep`, with
  the length spelled beside it; an empty or zero price is free.
- A coach's only offer has no delete and says why; an offer with a pack that breaks a rule has no Save.
- `CoachEditorGround` is transparent on the flow's stack and a `ContentScreen` with the tab bar hidden on the
  Coaches stack.
- `CoachingOfferEditor` and `CoachingRuleEditor` make one `CoachProfileEditor` per page from the stored coach.

The coach profile page:

- The page makes one `CoachProfileEditor`, prepares it in a task and saves its fields together on the bar's Save
  (`editor.save()`); the back button is hidden while the save is out
  (`lily/Features/Coaches/Views/CoachingEditorViews.swift:CoachingProfileView.body`).
- The photos' row is drawn only where the backend takes photos (`dependencies.offersPhotos`) and pushes
  `CoachingDestination.photos`; the photos are written apart from this page's Save.
- "View my page" pushes the stored coach's `CoachDestination`: it shows what is stored, not the edits.
- The map for the area is a pushed page (`navigationDestination(isPresented:)`), not a sheet.
- The page's one hint names the first broken rule that has no line of its own; the name, the venue and the
  meeting point carry their own lines right under their fields (`CoachFieldFootnote`).
- `CoachAboutFields` and `CoachVenueFields` take the caller's focus binding; `CoachPlaceFields` asks the editor
  to name the chosen area once per chosen spot (`.task(id: editor.areaToName)`).
- A meeting point is offered only once a venue is named; both may stay empty.

Identifiers: `coachHoursGrid`, `coachRules`, `coachRuleAdd`, `coachRuleSave`, `coachRuleDelete`,
`coachRuleDay(_:)`, `coachOfferAdd`, `coachOfferSave`, `coachOfferDelete`, `coachOfferName`, `coachOfferLength`,
`coachOfferLengthValue`, `coachProfileSave`, `coachProfileListed`, `coachName`, `coachHeadline`, `coachAbout`.

## Side Effects

- Reads: `CoachingScheduleViewModel.load` and `reload`; `CoachProfileEditor.prepare` and `nameArea`.
- Writes: a date's hours through the schedule's model; an offer, a rule and the profile through
  `CoachProfileEditor`, which saves through `CoachProfileStore`; a refusal shows in the shared popup and, for an
  offer or a rule, under the fields.
- Navigation: rows push `CoachOfferRoute`, `CoachRuleRoute`, `CoachingDestination.photos` and `CoachDestination`
  by value; an editor page dismisses itself once its write stands.
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/CoachingScheduleViewModelTests.swift`, `lilyTests/Coaches/CoachingScheduleEditsTests.swift`,
  `lilyTests/Coaches/CoachingScheduleOverrideTests.swift`, `lilyTests/Coaches/CoachingScheduleProposalTests.swift`,
  `lilyTests/Coaches/CoachingScheduleTruthTests.swift`, `lilyTests/Coaches/PendingScheduleEditsTests.swift`: the
  schedule page's model.
- `lilyTests/Coaches/CoachProfileEditorTests.swift`, `lilyTests/Coaches/CoachProfileEditorPackTests.swift`,
  `lilyTests/Coaches/CoachDraftEditingTests.swift`, `lilyTests/Coaches/CoachOfferDraftTests.swift`,
  `lilyTests/Coaches/HoursRuleDraftTests.swift`, `lilyTests/Coaches/CoachNameTests.swift`,
  `lilyTests/Coaches/CoachDraftPlaceTests.swift`: the drafts and the editor.
- `lilyTests/Coaches/CoachAreaFieldTests.swift`: the area's field and the fields' edge.
- UI: `lilyUITests/LilyCoachingTests.swift` (the schedule, the offers, the rules, the profile),
  `lilyUITests/LilyCoachSetupTests+Venue.swift`, `lilyUITests/LilyCoachSetupTests+Sports.swift`,
  `lilyUITests/LilyCoachSetupTests+Share.swift` (the profile page and "View my page").
