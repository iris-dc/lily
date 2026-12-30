# Core: UI Components, screens and surfaces

Source: `lily/Core/UI/Components/` (23 of its files). Part of the directory's contract; the index and the rules all
parts share are in [EGM.md](EGM.md).

What a screen stands on and what stands over it: the content scaffold and the aurora, glass and its cards, the one
error popup, the states of a load (room, empty, failed), the page and sheet of every create and edit flow, the card
a link is handed out on with its QR code, and the map's pull-up panel with its parts.

This part must never draw a second aurora behind transparent screens, write `glassEffect` outside `lilyGlass`,
draw a spinner where content is awaited, show an error anywhere but the popup, or leave a way out of a draft page
while its write is out.

## Interface

### The scaffold and the aurora

- `lily/Core/UI/Components/ContentScreen.swift:ContentScreen`: the scaffold of every content screen: the aurora at
  content strength with the screen's content on top.
- `lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`: the ember mesh under live film grain
  (`intensity`, `layout`); the landing draws it itself.
- `lily/Core/UI/Components/AuroraBackground.swift:auroraFrozen`: the environment value that freezes every aurora
  on its first frame; the root sets it from the launch argument.
- `lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`: the grain over the aurora, by the aurora's
  clock (`time`).

### Glass

- `lily/Core/UI/Components/GlassModifiers.swift:lilyGlass(_:in:)`: puts a view on a glass surface in a shape: the
  app's plain glass unless another `LilyTheme.GlassSurface` is named.
- `lily/Core/UI/Components/GlassModifiers.swift:glassUnderlay(_:in:)`: the dark layer under a glass surface the
  system draws itself (a glass button's capsule).
- `lily/Core/UI/Components/GlassModifiers.swift:standsOnGlass`: whether what is drawn stands on glass already.
- `lily/Core/UI/Components/GlassCard.swift:GlassCard`: the surface of every card.
- `lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRow`: a glass card that leads somewhere: one
  init runs an action, the other pushes a value; `lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRowLabel`
  is the icon, title and optional line the settings rows share.
- `lily/Core/UI/Components/SettingsLinkRow.swift:SettingsLinkRow`: a settings link as one glass card, over
  `GlassNavigationRow`.
- `lily/Core/UI/Components/SportFill.swift:sportFill(in:)`: the sport marks' maroon-to-accent fill behind a view;
  `lily/Core/UI/Components/SportFill.swift:SportFill` is the fill as a view of its own and
  `lily/Core/UI/Components/SportFill.swift:sportGradient` its gradient.
- `lily/Core/UI/Components/SportFill.swift:sportSelection(isSelected:in:)`: the surface of a sport's mark that can
  be chosen (a type bubble, a map pin).

### Errors and the states of a load

- `lily/Core/UI/Components/ErrorPopup.swift:errorPopup(_:)`: mounts the popup; goes on the root and on the root of
  every sheet that can report an error.
- `lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`: the popup as drawn (`presented`, `onDismiss`).
- `lily/Core/UI/Components/LoadingSpace.swift:LoadingSpace`: what stands where content has not arrived: nothing
  to see, read by VoiceOver.
- `lily/Core/UI/Components/EmptyStateView.swift:EmptyStateView`: a glyph, a title, a message and an optional call
  to action; `lily/Core/UI/Components/EmptyStateView.swift:loadFailed(title:message:actionTitle:action:)` is the
  failed load.
- `lily/Core/UI/Components/ListSegment.swift:ListSegment`: a detail's list segment by its `ListState`: room, the
  cards, or the empty or failed state the caller worded.
- `lily/Core/UI/Components/LoadPhaseRoom.swift:LoadPhaseRoom`: what stands where a thing reached by a reference
  is not drawn, by its `LoadPhase`.
- `lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`: a screen reached by a reference alone: the name
  titles it at once, the detail fades in.
- `lily/Core/UI/Components/FadingPresence.swift:FadingPresence`: content that fades in and out in a place kept
  for it.
- `lily/Core/UI/Components/ProgressLine.swift:ProgressLine`: how far something has come, as a line that fills
  (`progress`, `label`).

### Draft pages

- `lily/Core/UI/Components/DraftScreen.swift:DraftScreen`: the page every create and edit flow shares: the
  feature's form under the submit button in the bar. It takes a `DraftSubmitting` model, `title`, `submitTitle`,
  `cancelIdentifier` (Cancel is drawn only with one), `submitIdentifier`, `prepares` and `form`.
- `lily/Core/UI/Components/DraftSheet.swift:DraftSheet`: `DraftScreen` at the root of a sheet's own stack, with
  Cancel, the form sheet's sizing and the popup mounted.

### Links and codes

- `lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`: a link to hand out: the link on a card, Share as
  the call to action and Copy as its quiet sibling, one above the other at every size (`request`, `note`,
  `labels`, `identifiers`, `isCopied`, `onCopy`); `lily/Core/UI/Components/LinkShareCard.swift:LinkShareLabels`
  and `lily/Core/UI/Components/LinkShareCard.swift:LinkShareIdentifiers` are the sheet's words and names.
- `lily/Core/UI/Components/QRCodeView.swift:QRCodeImage.make(encoding:)`: a QR code made on the device.
- `lily/Core/UI/Components/QRCodeView.swift:QRCodeView`: the code on a light tile of its own (`image`, `label`).

### The map's panel

- `lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`: a glass panel on a map's bottom edge with two
  heights; it takes `isExpanded`, `hasDetails`, `onDismiss`, `axisLock`, `summary`, `details` and `actions`.
- `lily/Core/UI/Components/PullUpPanel.swift:pullUpPanelTap(isExpanded:isEnabled:)`: makes a tap on part of the
  panel's words pull it up or fold it.
- `lily/Core/UI/Components/MapPanelParts.swift:MapPanelHeader`, `lily/Core/UI/Components/MapPanelParts.swift:MapPanelFactRow`,
  `lily/Core/UI/Components/MapPanelParts.swift:MapPanelFact`, `lily/Core/UI/Components/MapPanelParts.swift:MapPanelChip`,
  `lily/Core/UI/Components/MapPanelParts.swift:MapPanelPager`, `lily/Core/UI/Components/MapPanelParts.swift:MapPanelFillRow`,
  `lily/Core/UI/Components/MapPanelParts.swift:MapPanelPageLink`: the heading, the fact lines, the pager between
  things on one spot, the how-full row and the way to the page.
- `lily/Core/UI/Components/MapPanelActions.swift:MapPanelStartFact`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelDescription`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelNotice`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelFoot`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelSideActions`,
  `lily/Core/UI/Components/MapPanelActions.swift:MapPanelMorphKey`: the start as a fact, the description, the line
  in place of a control, the foot with the main control and the side actions, and the key a join or leave moves.

## Invariants

### The scaffold and the aurora

- `ContentScreen` lays the aurora out at the window's height (`\.windowHeight`) from the top of the screen, never
  at the container's, so a sheet under the keyboard does not redraw it
  (`lily/Core/UI/Components/ContentScreen.swift:ContentScreen`).
- The aurora, the grain and the fade-in follow the wall clock (`AuroraGeometry`, `FilmGrain`, `AuroraReveal`), so
  every instance shows the same frame (`lily/Core/UI/Components/AuroraBackground.swift:AuroraBackground`).
- The aurora is frozen on its first frame while movement is not allowed (`\.motion`) or `\.auroraFrozen` is set
  (`lily/Core/UI/Components/AuroraBackground.swift:frozen`).
- The grain tiles are built once; each frame shows the next one, at `DesignTokens.Aurora.grainFrameRate`
  (`lily/Core/UI/Components/FilmGrainOverlay.swift:FilmGrainOverlay`).

### Glass

- `lilyGlass(_:in:)` is the one place `glassEffect` is written, and it always lays the underlay behind the glass
  (`lily/Core/UI/Components/GlassModifiers.swift:lilyGlass(_:in:)`).
- A card's whole rectangle is its hit shape, with `DesignTokens.Layout.cardInset` of padding and
  `DesignTokens.Radius.card` corners (`lily/Core/UI/Components/GlassCard.swift:GlassCard`).
- A navigation row wears `.plain`, so the label is not tinted and the whole card is the tap target
  (`lily/Core/UI/Components/GlassNavigationRow.swift:GlassNavigationRow`).
- The sport fill is a plain fill, not glass: it is a mark the accent may colour
  (`lily/Core/UI/Components/SportFill.swift:SportFill`).
- A selectable sport mark is the app's glass (not the interactive one) with the sport fill faded over it while
  chosen; on a glass surface it draws a dark well with a light rim itself
  (`lily/Core/UI/Components/SportFill.swift:SportSelection`).

### The popup

- Only the mount that appeared last draws: a mount registers with `ErrorCenter.beginPresenting` on appear, leaves
  with `endPresenting` on disappear, and draws only while `isTopPresenter` is true and an error is current
  (`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`).
- The popup dismisses itself after `ErrorCenter.autoDismissDelay(for:)`, in a task keyed by the error's id; with no
  delay it stays until dismissed (`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupModifier`).
- The whole message can be read at every text size: where the words do not fit the room, they scroll inside the
  popup under the mark and the close button (`AccessibilityIdentifiers.errorPopupScroll`)
  (`lily/Core/UI/Components/ErrorPopup.swift:ErrorPopupView`).

### The states of a load

- `LoadingSpace` is a clear square of `DesignTokens.Layout.loadingSpaceSize`, one accessibility element labelled
  `AppBranding.loading`, with the identifier `AccessibilityIdentifiers.loadingSpace`
  (`lily/Core/UI/Components/LoadingSpace.swift:LoadingSpace`).
- An empty state's call to action is a prominent capsule that hugs its title, drawn only with both a title and
  an action (`lily/Core/UI/Components/EmptyStateView.swift:EmptyStateView`).
- A list segment fades on its `ListState`, never on its content
  (`lily/Core/UI/Components/ListSegment.swift:ListSegment`).
- `LoadPhaseRoom` draws `LoadingSpace` for `.waiting` and `.arrived`, and the caller's states for `.gone` and
  `.failed` (`lily/Core/UI/Components/LoadPhaseRoom.swift:LoadPhaseRoom`).
- `LoaderScreen` builds the detail only once the phase is `.arrived`; the waiting screen stands over it and
  leaves by fading as one layer; the screen hides the tab bar on a compact width
  (`lily/Core/UI/Components/LoaderScreen.swift:LoaderScreen`).
- `ProgressLine` holds its share between nothing and the whole line and reads it to VoiceOver as a percentage
  (`lily/Core/UI/Components/ProgressLine.swift:ProgressLine`).

### Draft pages

- While the write is out there is no way out: Cancel is disabled, the back button is hidden and the swipe is
  refused (`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`).
- The page leaves when the model's `isDone` turns true (`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`).
- The draft is prepared once per flow: a pushed `DraftScreen` runs `prepare()` itself; inside a `DraftSheet` the
  sheet runs it and the page does not (`prepares: false`) (`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`).
- Cancel and the submit stand in the semantic toolbar placements; Cancel is a toolbar text action
  (`lily/Core/UI/Components/DraftScreen.swift:DraftScreen`).
- A draft sheet mounts `.errorPopup` itself and takes the form sheet's sizing
  (`lily/Core/UI/Components/DraftSheet.swift:DraftSheet`).

### Links and codes

- Share on the link card is a `ShareButton`; Copy says "Copied" in place while `isCopied` is true, so a copy
  raises no popup (`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`).
- Neither label of the link card takes a second line or breaks inside a word: each is a
  `DetailBarPrimaryLabel`, the glyph with the word while both fit the capsule, the word alone, then the glyph
  alone where the capsule cannot hold the word (Russian at the largest type size on a 402 pt phone); both
  buttons carry their word as the accessibility label in every form
  (`lily/Core/UI/Components/LinkShareCard.swift:LinkShareCard`).
- A QR code is made by CoreImage on the device, at `AppConfig.QRCodes.correctionLevel` and
  `AppConfig.QRCodes.pixelsPerModule`; `nil` when the generator cannot hold the text
  (`lily/Core/UI/Components/QRCodeView.swift:QRCodeImage.make(encoding:)`).
- The code stands on a white tile, at most `DesignTokens.Layout.qrCodeSide` wide, square, scaled without smoothing
  (`lily/Core/UI/Components/QRCodeView.swift:QRCodeView`).

### The map's panel

- The panel is up only while `isExpanded` is set and it has details
  (`lily/Core/UI/Components/PullUpPanel.swift:isUp`).
- A drag is read through `PullUpPanelDrag`; with an `axisLock` the panel reads only a drag that set off up or
  down (`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`).
- The panel moves on a snappy animation only while movement is allowed
  (`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`).
- Where the map is too short for the panel, everything above the actions scrolls, and only the grabber and the
  actions take the drag (`lily/Core/UI/Components/PullUpPanel.swift:PullUpPanel`).
- The panel's parts carry `AccessibilityIdentifiers.mapPanelGrabber`, `mapPanelClose`, `mapPanelPage`,
  `mapPanelPrimary`, `mapPanelDirections` and `mapPanelInvite`
  (`lily/Core/UI/Components/MapPanelActions.swift:MapPanelSideActions`).
- The panel's main control changes hands as a whole when what it offers changes, keyed by `action`
  (`lily/Core/UI/Components/MapPanelActions.swift:MapPanelFoot`).

## Side Effects

- `ErrorPopupModifier` calls `ErrorCenter.beginPresenting`, `endPresenting` and `dismiss`, and holds one sleeping
  task per presented error.
- `DraftScreen` and `DraftSheet` call the model's `prepare()` and `submit()` and dismiss the page.
- `QRCodeImage.make(encoding:)` runs CoreImage's generator; nothing is asked of the network.
- `MapPanelSideActions` hands a place to Maps through the caller's `EventLocation`.
- No network, disk or log.

## Verification

- `./scripts/ci.sh unit`: `lilyTests/UI/ErrorPopupLayoutTests.swift` (the popup's two layouts),
  `lilyTests/Errors/ErrorHandlingTests.swift` (which mount draws), `lilyTests/UI/AuroraGeometryTests.swift`,
  `lilyTests/UI/AuroraRevealTests.swift` and `lilyTests/UI/FilmGrainTests.swift` (the clocks the aurora follows),
  `lilyTests/UI/PullUpPanelDragTests.swift`, `lilyTests/Coaches/CoachShareViewModelTests.swift` (the QR code of a
  share link), `lilyTests/UI/LinkShareCardLabelTests.swift` (the link card's labels at the largest type size),
  `lilyTests/Changes/ListStateTests.swift` (the state a segment fades on).
- `./scripts/ci.sh ui`: `lilyUITests/LilyStateTests.swift` (the popup after a failed load),
  `lilyUITests/LilySmokeTests+Map.swift` and `lilyUITests/LilySmokeTests+MapPages.swift` (the panel and its pages),
  `lilyUITests/LilyCoachSetupTests+Share.swift` (the link card and the code), `lilyUITests/LilyEventEditTests.swift`
  (a draft sheet).
- The aurora, glass and the popup's motion are checked as rendered; every UI launch passes `-freeze-aurora`.
