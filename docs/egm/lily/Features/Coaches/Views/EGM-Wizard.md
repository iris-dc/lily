# Coaches: Views: the become-a-coach flow

Source: `lily/Features/Coaches/Views/` (part of the directory's contract; the index is [`EGM.md`](EGM.md)).

Files: `CoachWizardView`, `CoachWizardIntroPage`, `CoachWizardPages`, `CoachWizardPhotoPages`,
`CoachWizardPreviewPage`, `CoachWizardEndPage`.

The paged flow a user becomes a coach in, over the creation flows' shared chrome
(`lily/Features/Create/Views/WizardShell.swift:WizardShell`). `CoachWizardModel`
([`../ViewModels/EGM.md`](../ViewModels/EGM.md)) holds the path, the draft's editor and the flow's state;
`CoachDoor` ([`../State/EGM.md`](../State/EGM.md)) makes the model and the tab presents the flow
([`EGM-Root.md`](EGM-Root.md)). These views map each path entry to its page. They never restyle the shared
chrome, never present a sheet (the flow is itself one, and what a step opens is a page pushed on its stack), and
never send anything before the last look's button. The fields, lists and editors a step draws are in
[`EGM-Editors.md`](EGM-Editors.md); the photos' grid is in [`EGM-Photos.md`](EGM-Photos.md).

## Interface

- `lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView`: the flow (`model`, `errorCenter`), built by
  `CoachesTab` for the door's wizard model.
- `lily/Features/Coaches/Views/CoachWizardIntroPage.swift:CoachIntroPage`: the first step: what coaching comes to.
- `lily/Features/Coaches/Views/CoachWizardPages.swift:CoachSportsPage`,
  `lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage`,
  `lily/Features/Coaches/Views/CoachWizardPages.swift:CoachOffersPage`,
  `lily/Features/Coaches/Views/CoachWizardPages.swift:CoachPlacePage`,
  `lily/Features/Coaches/Views/CoachWizardPages.swift:CoachHoursPage`: the steps that ask something.
- `lily/Features/Coaches/Views/CoachWizardPhotoPages.swift:CoachPhotosStepPage` and
  `lily/Features/Coaches/Views/CoachWizardPhotoPages.swift:CoachWizardPhotoSource`: the photos step, and the
  library or the camera pushed over it.
- `lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage`: the last look, whose button sends
  the draft.
- `lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage`: the end, once the coach is stored.

Every step page takes the model (`wizard`) and the shell's `onCancel`.

## Invariants

- The walk is `CoachWizardStep.walk(photos:)`: intro, sports, about, offers, place, hours, the photos step only
  where photos are taken, then the last look (`lily/Features/Coaches/Models/CoachWizardStep.swift:CoachWizardStep.walk`).
- `WizardShell` owns the stack, the discard question, the locks while the save is out, the popup and the one
  aurora; the flow hands it the model's path, first step, `isSubmitting`, `isDirty` and `isLeaving`
  (`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.body`).
- The flow prepares its model in a task and tells it of every change to the editor's draft
  (`model.noteDraftChanged()`).
- Each path entry maps to one page: a step of the walk in the shared chrome; `.offer`, `.rule` and `.map` to a
  pushed page; `.photoLibrary` and `.photoCamera` to the photo source; `.done` to the end
  (`lily/Features/Coaches/Views/CoachWizardView.swift:CoachWizardView.page`).
- Over the draft of someone who is no coach yet a pushed editor sends nothing: the edit joins the draft and the
  page leaves. What is typed on a pushed editor is kept by the model (`keep(_:on:)`, `typedOffer(on:)`,
  `typedRule(on:)`), so a page made again by a width change starts from it.
- The pushed editors stand transparent over the shell's aurora (`standsInWizard: true`).
- The intro asks nothing: Next is always on.
- The sports step takes up to three; a tap past the third does nothing.
- Every step ends above the bar's button and fades out into it.
- On the about step the cursor starts in the name field while there is no name, else in the headline; a step
  with fields drops its focus when the path changes
  (`lily/Features/Coaches/Views/CoachWizardPages.swift:CoachAboutPage`).
- The photos step draws the grid without the free places; nothing is owed there, and Next leads on with none.
- The last look draws the coach the draft would make with the views that draw a stored one (Find's card, a
  coach page's prices and place in words), then the general hours in words, and chips that pop back to the step
  each part is set on (`lily/Features/Coaches/Views/CoachWizardPreviewPage.swift:CoachPreviewPage`).
- The end has no Back and no Cancel; the sheet may be swiped away there. Its button and its schedule row leave
  through the model (`wizard.finish(.coaching)`, `wizard.finish(.schedule)`)
  (`lily/Features/Coaches/Views/CoachWizardEndPage.swift:CoachWizardEndPage`).
- "Share your coach page" on the end is the system's share alone (`ShareButton`): the flow is a sheet, and a
  sheet presents no other.
- The notifications row stands only while the permission is not granted; it asks the system's prompt, or opens
  the system settings once the prompt was declined; the permission is read again as the page appears and each
  time the scene is active.

Identifiers: `coachWizardIntro`, `coachPreviewCard`, `coachPreviewPlace`, `coachPreviewHours`,
`coachPreviewEditProfile`, `coachPreviewEditOffers`, `coachPreviewEditHours`, `coachWizardDone`,
`coachDoneShare`, `coachDoneBlockDays`, `coachDoneOpen`.

## Side Effects

- The model: every step reads and edits `CoachWizardModel` and its `CoachProfileEditor`; the last look's button
  submits through the model, which creates the coach through `CoachProfileStore`; a refusal shows in the shell's
  popup.
- Navigation: steps push `CoachWizardStep` values on the flow's own path; the end leaves to the Coaching pane or
  the coach's schedule through the model.
- The system: the share sheet, the notification prompt and the settings URL (`openURL`).
- No network, disk or log of its own.

## Verification

- `lilyTests/Coaches/CoachWizardModelTests.swift`, `lilyTests/Coaches/CoachWizardGuardTests.swift`,
  `lilyTests/Coaches/CoachWizardEndTests.swift`, `lilyTests/Coaches/CoachWizardExitTests.swift`,
  `lilyTests/Coaches/CoachWizardPhotosTests.swift`: the flow's model.
- `lilyTests/Coaches/CoachDraftPreviewTests.swift`: the coach the last look draws.
- `lilyTests/Coaches/CoachDoorTests.swift`: the door that opens the flow.
- UI: `lilyUITests/LilyCoachSetupTests.swift` with `+Becoming`, `+Sports`, `+Venue`, `+Photos` and `+Packs`,
  `lilyUITests/LilyUITestCase+CoachDoors.swift`.
