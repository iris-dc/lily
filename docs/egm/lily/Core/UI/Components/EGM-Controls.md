# Core: UI Components, controls

Source: `lily/Core/UI/Components/` (29 of its files). Part of the directory's contract; the index and the rules all
parts share are in [EGM.md](EGM.md).

The looks of everything a finger presses or types into: the button modifiers, a card's controls, chips, fields, the
label styles, and the small marks and hints that stand beside a control. A screen never styles a button, a chip or a
field itself: it picks one of these.

This part must never put a `frame` on a capsule button's label, draw a spinner in a button, colour a text-only label
in the accent, or give a card's control a glass surface.

## Interface

### Buttons (`lily/Core/UI/Components/ButtonModifiers.swift`)

Each is a modifier on a `Button`; the rule for using it follows the name.

- `lily/Core/UI/Components/ButtonModifiers.swift:lilyProminentButton(sizing:controlSize:)`: the one call to action
  of a screen or a bar: an accent prominent-glass capsule. `.flexible` fills the width, `.fitted` hugs the label;
  `controlSize: nil` keeps the surroundings' size (a toolbar).
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyGlassButton(sizing:controlSize:labelColor:)`: a secondary
  action: the system's glass capsule over the dark underlay. The label takes the accent from the tint, or
  `labelColor` where it reads as ink.
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyIconButton(controlSize:)`: a glyph in an accent prominent
  circle (Send).
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyGlassIconButton(controlSize:)`: a glyph in a plain glass
  circle with an ink label (attach, Close, Share).
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyFloatingActionButton()`: the floating "+": the icon button
  at the extra-large size, scaled by `DesignTokens.Layout.floatingButtonScale`.
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyTextButton(font:color:minHeight:)`: a text-only action ("See
  all", Reset, "Resend code"): ink, the 44 pt hit area built in.
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyLineTextButton(font:color:roomOffset:)`: a text action that
  stands in a line of words: as high as its words, the tap room behind them.
- `lily/Core/UI/Components/ButtonModifiers.swift:lilyToolbarTextButton()`: a plain text action in a toolbar
  (Cancel, Done, Send, Edit): the bar draws the capsule, the ink goes in through the tint.
- `lily/Core/UI/Components/ButtonModifiers.swift:LilyTextButtonStyle`,
  `lily/Core/UI/Components/ButtonModifiers.swift:LineTextButtonStyle`: the styles behind the two text buttons.

### A card's controls

- `lily/Core/UI/Components/CardButtonStyle.swift:lilyCardButton(_:)`: a labelled action on a card;
  `lily/Core/UI/Components/CardButtonStyle.swift:CardButtonEmphasis` is `.primary` (the accent capsule, at most
  one on a card) or `.quiet` (a rimmed shade with an ink label).
- `lily/Core/UI/Components/CardButtonStyle.swift:lilyCardIconButton()`: a card's action that is a glyph alone, a
  quiet circle as tall as the capsules beside it.
- `lily/Core/UI/Components/CardButtonStyle.swift:CardButtonStyle`: the primitive style behind both
  (`Look.primary`, `.quiet`, `.icon`).
- `lily/Core/UI/Components/CardButtonStyle.swift:cardControlLine`: the height of a line of a card control's words
  at a `DynamicTypeSize`.
- `lily/Core/UI/Components/CardButtonStyle.swift:LineHighLabelStyle` (`.lineHigh`): a label as high as its words,
  with a glyph or without.
- `lily/Core/UI/Components/CardButtonsRow.swift:CardButtonsRow`: the buttons of a card that share a line: side by
  side while they fit, stacked otherwise (`alignment` says how the stacked ones line up).
- `lily/Core/UI/Components/ControlTapRoom.swift:ControlTapRoom`: a full control's tap room laid behind a control
  drawn smaller than a finger.
- `lily/Core/UI/Components/OpenableCard.swift:OpenableCard`: a card that opens wherever it is tapped and carries
  controls of its own; `lily/Core/UI/Components/OpenableCard.swift:CardControlsRoom` is the room the card keeps
  for them.
- `lily/Core/UI/Components/PressFeedbackButtonStyle.swift:PressFeedbackButtonStyle` and
  `lily/Core/UI/Components/PressFeedbackButtonStyle.swift:pressFeedback(isPressed:motion:)`: the press feedback of
  a surface that draws itself (a card, a bubble).

### Buttons with a job

- `lily/Core/UI/Components/AsyncButton.swift:AsyncButton`: a button whose action is asynchronous; disabled without
  one. `init(_:write:onSuccess:)` runs `onSuccess` when the write answers true. The caller applies the style.
- `lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`: a draft flow's submit, prominent; the
  defaults are the toolbar look, the wizard's bar passes `.flexible` and `.large`.
- `lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`: a draft's submit in a navigation bar
  (Add, Save) as a toolbar text action.
- `lily/Core/UI/Components/ProviderButton.swift:ProviderButton`: the full-width glass sign-in button of one
  provider; `lily/Core/UI/Components/ProviderButton.swift:ProviderGlyph` is its icon.
- `lily/Core/UI/Components/ShareButton.swift:ShareButton`: hands a `ShareRequest` to the system's share through
  the app's presenter; `lily/Core/UI/Components/ShareButton.swift:sharePresenter` is the environment value the
  root hands down.
- `lily/Core/UI/Components/ShareAnchorMark.swift:shareAnchor(_:)`,
  `lily/Core/UI/Components/ShareAnchorMark.swift:barShareAnchor(_:)`: mark where a share is asked for, so the
  system's sheet has a place to point at.

### Chips

- `lily/Core/UI/Components/ChipModifiers.swift:lilyChip(_:)`: a caption-sized capsule of the app's glass or of a
  tinted one; `lily/Core/UI/Components/ChipModifiers.swift:lilyLargeChip(_:)` is the chip a size up.
- `lily/Core/UI/Components/ChipModifiers.swift:lilyChipMetrics()`,
  `lily/Core/UI/Components/ChipModifiers.swift:lilyLargeChipMetrics()`: a chip's words and the room round them, for
  a chip that draws another surface than glass.
- `lily/Core/UI/Components/ChipModifiers.swift:tappableLabel(minHeight:)`: a finger-sized hit area without a
  change of look.
- `lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip`: a toggle chip for multiple choice in forms and panels
  (`Size.regular`, `.large`).
- `lily/Core/UI/Components/EventTypeChip.swift:EventTypeChip`: the badge naming an event's type on cards and
  details.
- `lily/Core/UI/Components/VisibilityChip.swift:VisibilityChip`: the chip naming a group's visibility.

### Fields

- `lily/Core/UI/Components/FieldModifiers.swift:lilyField()`: the glass capsule round a text field;
  `lily/Core/UI/Components/FieldModifiers.swift:lilyMultilineField()` the rounded rectangle round one that grows.
- `lily/Core/UI/Components/PickerModifiers.swift:lilyMenuPicker()`: a menu picker in a form.
- `lily/Core/UI/Components/PasswordField.swift:PasswordField`: a password field with an eye that shows and hides
  what is typed; `lily/Core/UI/Components/PasswordField.swift:PasswordFieldIdentifiers` names its parts.
- `lily/Core/UI/Components/CodeBoxesField.swift:CodeBoxesField`: a one-time code as a row of boxes over one text
  field; `lily/Core/UI/Components/CodeBoxesField.swift:CodeDigits.sanitized(_:length:)` is what a paste leaves.
- `lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView`: a text field that grows with its text up to
  `maxLines`, over a UIKit text view (`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView`);
  `lily/Core/UI/Components/GrowingTextView.swift:Metrics` is its height rule.

### Label styles, marks and hints

- `lily/Core/UI/Components/LabelStyles.swift:IconColumnLabelStyle` (`.iconColumn`): the glyph in a fixed-width
  column; `lily/Core/UI/Components/LabelStyles.swift:TitleThenIconLabelStyle` (`.titleThenIcon`);
  `lily/Core/UI/Components/LabelStyles.swift:StackedLabelStyle` (`.stacked`).
- `lily/Core/UI/Components/LineCapsule.swift:LineCapsule`: the outline of something that holds words: a capsule
  round one line, a rounded rectangle round more.
- `lily/Core/UI/Components/OutlinedMark.swift:lilyOutlinedMark()`: a status as a mark, words in a hairline
  outline.
- `lily/Core/UI/Components/ValidationHint.swift:ValidationHint`: a field's issue under it.
- `lily/Core/UI/Components/OptionalMarker.swift:OptionalMarker`: the tag on an optional field.
- `lily/Core/UI/Components/CaptionedControl.swift:CaptionedControl`: a caption over a control that draws no label
  of its own.
- `lily/Core/UI/Components/ChevronLink.swift:ChevronLink`: a line of text that leads somewhere, pushing a value.
- `lily/Core/UI/Components/UnreadDot.swift:UnreadDot`: the accent dot of a row with unread messages.

## Invariants

### Buttons

- The prominent and the glass button set the capsule shape, the control size, the sizing and the button font in
  one place; a `nil` control size leaves the inherited one alone
  (`lily/Core/UI/Components/ButtonModifiers.swift:lilyButtonMetrics(sizing:controlSize:)`).
- The glass button and the glass icon button lay `glassUnderlay` under the system's capsule or circle
  (`lily/Core/UI/Components/ButtonModifiers.swift:lilyGlassButton(sizing:controlSize:labelColor:)`).
- A text button's label is `color` while enabled and `.secondary` while disabled; it dims at once while a finger
  is on it and comes back over `DesignTokens.Duration.fast`
  (`lily/Core/UI/Components/ButtonModifiers.swift:LilyTextButtonLabel`).
- A text button's hit area is at least `DesignTokens.Layout.controlHeight` high
  (`lily/Core/UI/Components/ChipModifiers.swift:tappableLabel(minHeight:)`).
- A line text button is as high as its words under any proposal, with a `ControlTapRoom` behind it moved by
  `roomOffset` (`lily/Core/UI/Components/ButtonModifiers.swift:LineTextButtonBody`).
- A toolbar text action is only a tint: a `.borderless` or custom style there collapses the item
  (`lily/Core/UI/Components/ButtonModifiers.swift:lilyToolbarTextButton()`).
- A submit in a navigation bar is a toolbar text action, never a prominent button
  (`lily/Core/UI/Components/ToolbarSubmitButton.swift:ToolbarSubmitButton`).
- `AsyncButton` keeps its look while its request runs and is disabled only without an action; the view model
  ignores a second tap (`lily/Core/UI/Components/AsyncButton.swift:AsyncButton`).
- `DraftSubmitButton` is disabled only by `isEnabled`; a caller whose "can submit" goes false in flight passes
  `canSubmit || isSubmitting` (`lily/Core/UI/Components/DraftSubmitButton.swift:DraftSubmitButton`).
- The provider button's label and glyph are ink; while loading it is disabled and says so through its
  accessibility value (`lily/Core/UI/Components/ProviderButton.swift:ProviderButton`).
- `ShareButton` keeps no presentation of its own: its tap calls `SharePresenting.share(_:from:)` with its anchor;
  where no presenter is handed down (a preview) it is SwiftUI's own link
  (`lily/Core/UI/Components/ShareButton.swift:ShareButton`).

### A card's controls

- A card's control is drawn (a fill, a rim), never glass: `.primary` is the accent, `.quiet` and `.icon` a black
  shade at `DesignTokens.Opacity.cardControlFill` inside a rim at `cardControlRim`; a disabled one is drawn at
  `cardControlDisabled` (`lily/Core/UI/Components/CardButtonStyle.swift:CardControlFace`).
- A card's control is laid out as it is drawn; its tap room is a `ControlTapRoom` behind it, and what keeps two
  controls apart is the row's gap (`DesignTokens.Layout.cardControlGap`, `cardControlStackGap`)
  (`lily/Core/UI/Components/CardButtonStyle.swift:CardButtonBody`).
- A card control's outline is a `LineCapsule` of one line's height in `LilyTheme.Fonts.cardButton`, so every
  action on every card is one height (`lily/Core/UI/Components/CardButtonStyle.swift:cardControlLine`).
- The tap room is at least `DesignTokens.Layout.controlHeight` square, takes a tap only while enabled, and is
  hidden from assistive technology (`lily/Core/UI/Components/ControlTapRoom.swift:ControlTapRoom`).
- An openable card is one real button; its controls stand over the room it keeps for them, outside the button,
  so a tap on a control is never the card's (`lily/Core/UI/Components/OpenableCard.swift:OpenableCard`).
- A pressed surface is drawn at `DesignTokens.Opacity.pressedCard` and, only while movement is allowed, scaled to
  `DesignTokens.Layout.pressedCardScale`
  (`lily/Core/UI/Components/PressFeedbackButtonStyle.swift:pressFeedback(isPressed:motion:)`).

### Chips and fields

- A chip is the caption font with `DesignTokens.Layout.chipVerticalPadding`, on glass in a capsule
  (`lily/Core/UI/Components/ChipModifiers.swift:lilyChip(_:)`).
- A choice chip draws the selection's interactive glass; on a glass surface (`\.standsOnGlass`) it draws the
  sport selection's own surface instead (`lily/Core/UI/Components/ChoiceChip.swift:ChoiceChip`).
- The type badge is ink words beside the sport mark, on glass tinted maroon
  (`lily/Core/UI/Components/EventTypeChip.swift:EventTypeChip`).
- A field has a minimum height of `DesignTokens.Layout.fieldHeight`, never a fixed one
  (`lily/Core/UI/Components/FieldModifiers.swift:LilyFieldStyle`).
- A menu picker in a form is tinted `.secondary` (`lily/Core/UI/Components/PickerModifiers.swift:lilyMenuPicker()`).
- One secure field does all of a password's editing, shown or hidden, and the eye never takes the focus; a
  password that shows is hidden again when the scene is no longer active
  (`lily/Core/UI/Components/PasswordField.swift:PasswordField`).
- A code keeps ASCII digits alone, no more than its length
  (`lily/Core/UI/Components/CodeBoxesField.swift:CodeDigits.sanitized(_:length:)`).
- The code's one text field draws nothing and holds the focus binding; its caret is held at the end
  (`lily/Core/UI/Components/CodeBoxesField.swift:CodeBoxesField`).
- The growing field is at least one line high and at most `maxLines`, then it scrolls
  (`lily/Core/UI/Components/GrowingTextView.swift:Metrics`).
- A binding change replaces the growing field's text, marked or not; a hardware Return is asked of `onReturn`
  through key commands, the software keyboard's Return inserts a newline
  (`lily/Core/UI/Components/GrowingTextView.swift:PlaceholderTextView`).
- The growing field takes the binding's text inside an update only when its owner set it: a text the field
  never reported and the last update did not see (a restored draft, a sent draft's emptying). Inside an update
  a binding answers the text it was made with, which can be older than a keystroke the field has reported
  since, so a text that may be the field's own (the binding has not moved since the last update, or it is one
  the field reported on its way to what it holds) is left until the update is over, when the binding answers
  what its owner holds, and is taken then only if the field still differs. Taking the older text inside the
  update undoes the keystroke
  (`lily/Core/UI/Components/GrowingTextView.swift:GrowingTextView.Coordinator.settle(_:on:)`).

### Marks and hints

- A shape holds one line while its height is at most twice the line radius plus
  `DesignTokens.Layout.lineCapsuleSlack`; round one line the corner radius is half the height, round more it is
  the line radius (`lily/Core/UI/Components/LineCapsule.swift:LineCapsule.cornerRadius(height:lineRadius:)`).
- A validation hint's words are `Color.secondary` and its glyph the accent; the glyph is hidden from assistive
  technology (`lily/Core/UI/Components/ValidationHint.swift:ValidationHint`).
- The optional marker is one localized word in the caption font and secondary ink
  (`lily/Core/UI/Components/OptionalMarker.swift:OptionalMarker`).
- A chevron link is `.secondary` with a small chevron as its cue and pushes its value on the stack it is in
  (`lily/Core/UI/Components/ChevronLink.swift:ChevronLink`).

## Side Effects

- `AsyncButton`, `DraftSubmitButton` and `ToolbarSubmitButton` start one `Task` per tap for the caller's action.
- `ShareButton` calls the app's `SharePresenting`; `ShareAnchorMark` puts an empty UIKit view in the tree for the
  system's sheet to point at.
- `GrowingTextView` and `PasswordField` take and give up first responder; `PasswordField` writes `isRevealed`
  when the scene leaves the foreground.
- No network, disk, navigation (beyond `ChevronLink`'s value link) or log.

## Verification

- `./scripts/ci.sh unit`, under `lilyTests/UI/`: `CardControlTokensTests.swift` and `CardControlLayoutTests.swift`
  (a card's controls), `LineCapsuleTests.swift`, `CodeBoxesFieldTests.swift` (`CodeDigits`),
  `GrowingTextViewTests.swift` and `PlaceholderTextViewTests.swift`, `SharePresenterTests.swift` and
  `WindowShareStageTests.swift` (what `ShareButton` asks).
- No unit test covers the button, chip and field modifiers: they are looks, checked as rendered.
- `./scripts/ci.sh ui`: `lilyUITests/LilySignInTests+Fields.swift` (the password's eye, the code boxes),
  `lilyUITests/LilyChatTests+Composer.swift` (the growing field), `lilyUITests/LilyCoachSessionsTests+Cards.swift`
  and `lilyUITests/LilyUITestCase+CardControls.swift` (a card's controls and its opening part),
  `lilyUITests/LilyCoachSetupTests+SystemShare.swift` (the system's share sheet).
