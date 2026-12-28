# Coaches: ViewModels, part 5: the coach's own side: the schedule editor, the profile editor, photos and the become-a-coach wizard

Source: `lily/Features/Coaches/ViewModels/` (the files named below). One part of the directory's contract; the
head and the index of the parts are in [`EGM.md`](EGM.md).

What a coach sets about themselves: the week grid of their own hours with its per-date edits, the one draft
behind the profile, offers and hours editors, the photos while they are managed, and the become-a-coach flow
that fills a new draft and sends it at its end. The writes are the own-coach store's (`CoachProfileStore`,
`CoachPhotoWriting`), which reports its failures; these models decide what may be sent and when.

## Interface

- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel`: the coach's own
  schedule page: one week of the device's calendar as a grid of half hours, open or closed, with the requested,
  booked and proposed ones over them.
  - State:
    `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.calendar`,
    `week`, `hitStretchLimit`, `expandedRows`, `loadKey`, `state`, `grid`, `canShowPreviousWeek`,
    `canShowNextWeek`, `gridBuilds`.
  - Actions:
    `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.showNextWeek()`,
    `showPreviousWeek()`, `load()`, `reload()`, `expand(_:)`, `canToggle(day:row:)`, `tap(day:row:)`,
    `resetDay(_:)`.
  - Cells and edits:
    `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent`,
    `isChanged(day:)`, `changedDates(inColumn:)`,
    `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Edits.swift:CoachingScheduleViewModel.shownSchedule`.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor`: the caller's coach profile as
  a draft, the one model behind every screen that edits it.
  - `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.init(store:names:services:errorCenter:logger:timeZone:)`
    with its `Services` (the location service, the geocoder, the user's currency).
  - State: `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.draft`, `isSaving`,
    `refusal`, `filledName`, `isNew`, `issues`, `hasChanges`, `canSave`.
  - Actions: `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.prepare()`,
    `placeSuggestions(for:)`, `offerDraft(id:)`, `ruleDraft(at:)`, `apply(_:)`, `save()`, `fill(_:)`.
  - The area's name:
    `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaToName`, `areaName`,
    `areaSearchQuery`, `nameArea()`, `settleAreaSearch()`.
- `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel`: a coach's photos while they are
  managed: the stored ones in their order and the pictures on their way in; a `SessionObserver`.
  - State: `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.pending`, `isWriting`,
    `defersAdding`, `stored`, `limit`, `count`, `placesLeft`, `isUploading`, `holdsOrder`, `standInPick`,
    `offersCamera`.
  - Actions: `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.add(_:)`,
    `pick(from:open:)`, `reportFailedPick()`, `retry(_:)`, `discard(_:)`, `abandon()`, `sessionDidEnd()`,
    `makePendingCover(_:)`, `makeCover(_:)`, `move(_:before:)`, `step(_:by:)`, `remove(_:)`, `addReady()`.
  - The queue: `lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.drain()`,
    `send(_:)`, `settle(_:after:)`.
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel`: the become-a-coach flow's state
  behind the shared wizard chrome; a `WizardControlling`.
  - State: `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.editor`, `notifications`,
    `photos`, `isAddingPhotos`, `path`, `isDirty`, `isDone`, `isLeaving`, `storedCoach`, `steps`,
    `isSubmitting`, `canSubmit`, `offersNotifications`, `notificationsNeedSystemSettings`, `shareLink`.
  - Actions: `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.prepare()`,
    `noteDraftChanged()`, `preview(at:)`, `typedOffer(on:)`, `typedRule(on:)`, `keep(_:on:)`, `advance(from:)`,
    `pop(to:)`, `allowsNext(from:)`, `blockingMessage(on:)`, `blockedEarlierStep(before:)`, `submit()`,
    `finish(_:)`, `noteClosed()`.

## Invariants

### The schedule editor

- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel` reads
  `MyCoachRepository.schedule` a week at a time, in the coach's zone, keeps the answer per week with the
  coach-changes version it is good for, and makes it stale on any change to coaches; nothing polls.
- The grid takes a toggle only while the week's answer is current
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.isCurrent`):
  read at the counter's version, or brought to it by this screen's own write alone; a tap on a week that is owed
  a read asks for the read, waits for nothing and changes nothing.
- Reads and writes go out one after another in the order they are asked, each in a task of its own, so a view's
  task that is cancelled changes no order
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.enqueue(_:)`).
- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canToggle(day:row:)`
  is an open or closed half hour that has not begun, on a date within `AppConfig.Coaches.bookingHorizon`; a
  requested, booked or proposed half hour is no toggle.
- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.tap(day:row:)` on
  a cell where something waits (a request, a proposed time) leads to that booking on the Coaching pane
  (`onOpenRequest`); otherwise it computes the date's new hours and writes them as that date's override through
  `CoachProfileStore.setHours`, the grid showing them at once.
- A tap that would leave a date with more than `AppConfig.Coaches.maxOverrideIntervals` stretches is not sent
  and sets
  `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.hitStretchLimit`.
- What a tap or a reset changed is drawn over the week's answer until its write has an outcome
  (`PendingScheduleEdits`): a landed write joins the answer; one that failed leaves the grid, calls off the
  writes waiting behind it and reads the week again; an edit whose base hours a read replaced is called off and
  logged at warning
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Edits.swift:CoachingScheduleViewModel.write(_:in:_:)`).
- A landed write makes the kept answer good for the version it moved the counter to only when nothing else moved
  the counter meanwhile.
- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.resetDay(_:)`
  returns the column's changed dates (today or later) to the general hours through
  `CoachProfileStore.resetHours`, draws the general hours the store knows meanwhile, and reads the week again
  before it is a base for an edit.
- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel+Cells.swift:CoachingScheduleViewModel.changedDates(inColumn:)`
  may answer two of the coach's dates for one column where the device and the coach do not share a clock.
- `lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.grid` is built
  once per schedule and minute, not once per cell
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.gridBuilds` is
  pinned by a test); its editor rows are `AppConfig.Coaches.scheduleEditorRows` with a margin of
  `AppConfig.Coaches.scheduleEditorMargin` and the ranges the coach expanded.
- The weeks on offer never go before the one that holds today nor begin past the horizon
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.canShowNextWeek`).
- A failed read is reported and offers a retry only where the week has no answer
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.state`).

### The profile editor

- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor` starts from the stored coach,
  or, for someone who is no coach yet, from an empty draft in the device's zone with the first rule of general
  availability offered (`WeeklyHours.firstOffered`).
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.issues` are the name's issues
  first, then the draft's;
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.canSave` needs none, a change
  against the stored coach, and no save out.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.prepare()` fills the name field
  from the profile unless the user typed one; proposes the device's position as a new coach's spot and keeps a
  spot already chosen; and brings a coach's untouched draft up to the backend's answer, so an edit never starts
  from the last launch's snapshot.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.apply(_:)` is one edit of the
  offers or the rules: for someone who is no coach yet it changes the draft and nothing is sent; a coach's edit
  is saved at once and the editor's draft follows only once it landed; an edit that would break a rule is
  refused and named in `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.refusal`.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save()` sends the whole draft: a
  new coach's is a create (`CoachProfileStore.create(_:after:)`), with the name written between the store's
  check and the save; an existing coach's writes a new or never-chosen name through the profile's rename first,
  and sends nothing else when that rename failed, which is reported here.
- A save answered `.nameRequired` tells the profile the name is unset and empties a field that still showed it,
  so the page asks again
  (`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.save()`).
- The stored coach becomes the draft after every save that lands;
  `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.fill(_:)` is a change that is
  none of the coach's (the area's name in its search field): a draft that read as the stored coach still does.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.nameArea()` asks the
  device's geocoder what the chosen spot's surroundings are called, once per spot, and never sends the name; an
  answer for a spot the draft left meanwhile is dropped; a failure leaves the row without a name and is logged
  at warning.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.areaSearchQuery` is the
  words typed in the field, never the area's own name;
  `lily/Features/Coaches/ViewModels/CoachProfileEditor+Area.swift:CoachProfileEditor.settleAreaSearch()` puts
  the area's name back once the search is over, unless the words still look for another spot.
- `lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.placeSuggestions(for:)` is
  biased to the draft's spot, else the user's position.

### Photos

- `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.add(_:)` takes as many pictures as
  there are places left under `AppConfig.Media.coachPhotosMax`, in the order picked; one upload runs at a time,
  so they land in that order
  (`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.drain()`).
- A picture is prepared once and uploaded once: another try after a failed add sends the add again under the
  same upload id, never the picture twice, unless the refusal spent the upload
  (`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.settle(_:after:)`).
- `lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.settle(_:after:)`:
  `.photo(.limitReached)` and `.photo(.disabled)` drop the tile and every picture still queued, untold;
  `.photo(.notAPicture)` drops the tile alone; `.network`, `.photo(.updateFailed)`, `.photo(.uploadFailed)`,
  `.rateLimited`, `.tryAgain` and `.tryAgainLater` keep the upload for another try; anything else forgets the
  upload, so another try uploads anew.
- An upload's failure is reported once (expected photo failures logged at warning, faults at error); a cancelled
  one is told to nobody and leaves its tile offering another try; a tile given up while its picture went up adds
  nothing and tells nobody
  (`lily/Features/Coaches/ViewModels/CoachPhotosModel+Queue.swift:CoachPhotosModel.send(_:)`).
- With `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.defersAdding` (the
  become-a-coach flow, where there is no coach yet) uploads wait as ready tiles;
  `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.addReady()` adds them in order once
  the coach is stored, quietly, and reports `.photo(.notAllAdded)` once when any did not land.
- `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.move(_:before:)` moves the tiles at
  once and puts them back if the write fails; no order is written while one is out or a picture is uploading
  (`lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.holdsOrder`);
  `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.remove(_:)` runs one write at a
  time.
- `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.abandon()` gives up everything on
  its way and its files: the flow is left, or the session ends
  (`lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.sessionDidEnd()`).
- `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.pick(from:open:)` takes the stand-in
  picture in the library's place in a run without system pickers.

### The wizard

- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.steps` are
  `CoachWizardStep.walk(photos:)`; the photos step exists only where a photos model is given.
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.advance(from:)` pushes the next step
  only from the page on top, so a double tap never skips a step, and only when the step owns none of the live
  issues (`CoachWizardStep.owning`); the photos step also waits for its uploads
  (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.allowsNext(from:)`).
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteDraftChanged()` latches
  `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.isDirty` at the first change the
  user made: a spot the flow proposed and a name the profile filled in are none.
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.canSubmit` is false while a save is
  out, while the draft has an issue, once the flow is done, and while a picture is still going up.
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit()` sends the draft once
  through the editor: stored, the flow adds its photos, stands on `done` and calls `onDone`; `.nameRequired`
  pops back to the about page; `.existing` gives up the photos, closes the flow at once and leads on to the
  coach the caller has; `.notStored` stays for another try.
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.finish(_:)` leaves only from the
  end, once, onto what the exit names (`onCoaching`, `onSchedule`).
- `lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.noteClosed()` logs "abandoned" once
  for a flow that made no coach and gives up its photos.
- What is typed on an offer or rule editor is kept only while that entry stands on the path
  (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.keep(_:on:)`), so a re-hosted flow
  starts its pages from it.
- Logs under `.coaches` name issues by their case names only: "Coach wizard begun", "refused Next", "submitted",
  "closed: the caller is a coach already", "abandoned", "left for"
  (`lily/Features/Coaches/ViewModels/CoachWizardModel.swift:CoachWizardModel.submit()`).

## Side Effects

- Network, through protocols: `MyCoachRepository.schedule`
  (`lily/Features/Coaches/ViewModels/CoachingScheduleViewModel.swift:CoachingScheduleViewModel.load()`);
  `CoachProfileStore.setHours`, `resetHours`, `create`, `save` and `loadIfStale`; the profile's rename
  (`DisplayNaming`); `CoachPhotoWriting.requestPhotoUpload`, `addPhoto`, `orderPhotos` and `removePhoto`; the
  photo sender's upload.
- Device: the location service
  (`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift:CoachProfileEditor.prepare()`), the geocoder's
  suggestions and locality names, the photo preparer's temporary files, which are discarded with their tile.
- Popup: the schedule's failed read, a failed rename, a failed pick or upload, the photos that could not all be
  added; the store reports its own writes.
- Navigation: the schedule's `onOpenRequest`; the wizard's `onDone`, `onCoaching` and `onSchedule`.
- Tasks: the schedule chains one unstructured task per read or write;
  `lily/Features/Coaches/ViewModels/CoachPhotosModel.swift:CoachPhotosModel.pick(from:open:)` starts one for the
  stand-in picture.

## Verification

Run `./scripts/ci.sh unit`. Suites under `lilyTests/Coaches/`: `CoachingScheduleViewModelTests.swift`,
`CoachingScheduleEditsTests.swift`, `CoachingScheduleOverrideTests.swift`,
`CoachingScheduleProposalTests.swift`, `CoachingScheduleTruthTests.swift`, `PendingScheduleEditsTests.swift`,
`CoachProfileEditorTests.swift`, `CoachProfileEditorPackTests.swift`, `CoachAreaFieldTests.swift`,
`CoachMeetingPointEditingTests.swift`, `CoachVenueSpotTests.swift`, `CoachNameTests.swift`,
`CoachPhotosModelTests.swift`, `CoachPhotosModelTests+Failures.swift`, `CoachPhotoWritesTests.swift`,
`CoachWizardModelTests.swift`, `CoachWizardGuardTests.swift`, `CoachWizardEndTests.swift`,
`CoachWizardExitTests.swift`, `CoachWizardPhotosTests.swift`. UI: `lilyUITests/LilyCoachSetupTests.swift` with
its `+Becoming`, `+Packs`, `+Photos`, `+Share`, `+Sports`, `+SystemShare` and `+Venue` files,
`LilyProfileTests+Coaching.swift`.
