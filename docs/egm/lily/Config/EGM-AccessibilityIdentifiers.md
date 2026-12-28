# Config: `AccessibilityIdentifiers`

Source: `lily/Config/AccessibilityIdentifiers.swift` and `lily/Config/AccessibilityIdentifiers+*.swift` (37 files).
Part of the directory's contract; the index and the rules all parts share are in [EGM.md](EGM.md).

The identifiers the app puts on controls and containers so the UI tests can find them: a `static let` for a control
there is one of, a `static func` for one there is one of per row (a group, a participant, a type, an index). The
views apply them with `.accessibilityIdentifier(...)`; the UI tests cannot import the app, so they mirror the
literals by hand.

An identifier must never be written inline in a view, carry a secret or a person's name (an id is fine), be reused
for two controls a test must tell apart, or be renamed without the same rename in `lilyUITests`.

## Interface

### The root file (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`)

The identifiers of the screens every run walks: the landing and the sign-in sheet's steps, the tabs' lists and
cards, the event detail and its bar, the create and edit forms' fields and their place suggestions
(`createPlaceSuggestion(_:)`), the folded type picker of a draft (`draftType(_:)`, `draftTypeSearch`,
`draftTypeExpand`), Explore's filter (`filterType(_:)`, `filterAttendees(_:)`, `filterTime(_:)`), the map and its
panel (`mapPanelGrabber`, `mapPanelClose`, `mapPanelPage`, `mapPanelPrimary`), the section that says a filter is on
(`activeFilter`, `activeFilterOpen`, `activeFilterReset`), the error popup and `loadingSpace`.

### The `+Area` files

| File | Identifiers of |
|---|---|
| `AccessibilityIdentifiers+Home.swift`, `AccessibilityIdentifiers+Landing.swift`, `AccessibilityIdentifiers+Layout.swift`, `AccessibilityIdentifiers+Localization.swift`, `AccessibilityIdentifiers+Currency.swift` | The segmented Home (`homeSegment`, `homeCreate`); the landing's intro; the regular-width (iPad) layouts; the language and currency choices. |
| `AccessibilityIdentifiers+Create.swift`, `AccessibilityIdentifiers+FoldedTypes.swift` | The creation wizard; the folded type pickers of the group form and the coach's profile page, and Discover's dropdown. |
| `AccessibilityIdentifiers+Groups.swift`, `AccessibilityIdentifiers+GroupChats.swift`, `AccessibilityIdentifiers+Inbox.swift`, `AccessibilityIdentifiers+People.swift`, `AccessibilityIdentifiers+Moderation.swift` | The groups and chat screens (rows by group id, members, the composer, bubbles); group chats and their invite link's sheets; the inbox; a person's profile and the rows that open it; the report sheet. |
| `AccessibilityIdentifiers+Attachments.swift`, `AccessibilityIdentifiers+Polls.swift` | The chat's attachments and viewer; polls and pins. |
| `AccessibilityIdentifiers+Tournaments.swift` | The tournament screens: rows, the detail, entries, the bracket, matches, the match sheet, the organiser's list of the people they removed from the chat. |
| `AccessibilityIdentifiers+Coaches.swift`, `AccessibilityIdentifiers+CoachContact.swift`, `AccessibilityIdentifiers+CoachDoors.swift`, `AccessibilityIdentifiers+CoachPacks.swift`, `AccessibilityIdentifiers+CoachingRecent.swift`, `AccessibilityIdentifiers+CoachingToday.swift`, `AccessibilityIdentifiers+ApproveInvite.swift` | The coaches screens (Find, a coach's page, the schedule's grid with `CoachHoursCell`); the venue, the meeting point and the share sheet; the ways into coaching; packs on the coach's side; the Coaching pane's sections; the invitation's sheet. |
| `AccessibilityIdentifiers+Session.swift`, `AccessibilityIdentifiers+SessionCards.swift`, `AccessibilityIdentifiers+SessionNotes.swift`, `AccessibilityIdentifiers+SessionProposals.swift`, `AccessibilityIdentifiers+NewTime.swift`, `AccessibilityIdentifiers+RequestSent.swift`, `AccessibilityIdentifiers+BookingUpdates.swift`, `AccessibilityIdentifiers+PlayerPacks.swift`, `AccessibilityIdentifiers+PackUpdates.swift` | A session's page and the next session's card; the folding sections of My sessions; notes; a new time; the request-sent page; the update cards in a conversation; packs on the booker's side and a pack's update card. |
| `AccessibilityIdentifiers+Profile.swift`, `AccessibilityIdentifiers+Interests.swift`, `AccessibilityIdentifiers+Feedback.swift`, `AccessibilityIdentifiers+Photos.swift`, `AccessibilityIdentifiers+Premium.swift` | The corner button (`profileCorner`) and the profile sheet, the display name and bio, Settings, the delete flow; the interests; the contact form; the photo pages; the Premium offer, its welcome, the cards and the mark. |

## Invariants

- Every file's extensions are `nonisolated` (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`).
- An identifier is a lower-case, hyphenated literal; a per-row identifier is a prefix followed by the row's id or
  wire name (`lily/Config/AccessibilityIdentifiers.swift:draftType(_:)`).
- The UI test target cannot import the app: a test that reads an identifier mirrors its literal by hand in
  `lilyUITests` (`MockIDs`, `LilyUITestCase+Elements.swift`, `LilyUITestCase+Screens.swift`), as it does the launch
  arguments. A rename here is repeated there, or the test stops finding the control
  (`lily/Config/AccessibilityIdentifiers.swift:AccessibilityIdentifiers`).
- A container that carries an identifier is `.accessibilityElement(children: .contain)` first, or the identifier is
  stamped on every child and overrides theirs; this is the view's to keep.
- An identifier names a control, never what it currently says: it does not change with the language.

## Side Effects

None.

## Verification

- `./scripts/ci.sh unit`: `lilyTests/Config/GroupsConfigTests.swift` (group and inbox identifiers embed their keys),
  `lilyTests/Coaches/RequestSentModelTests.swift`.
- `./scripts/ci.sh ui` and `./scripts/ci.sh ui-ipad`: every UI test finds its controls by these literals; a renamed
  identifier fails the test that mirrors it. `lilyUITests/MockIDs.swift` holds the fixture rows' identifiers,
  `lilyUITests/LilyUITestCase+Elements.swift` and `lilyUITests/LilyUITestCase+Screens.swift` the shared elements'.
- No check compares the two sides: a new identifier a test needs is added to both by hand.
