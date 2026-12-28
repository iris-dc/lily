# Profile Models

Source: `lily/Features/Profile/Models/`

## Overview

The backend's `Profile` and the body of a profile update, as `nonisolated` `Codable` values with the backend's key
names, and the two drafts, `DisplayNameDraft` and `AboutDraft`: a text as typed with its validation against
`AppConfig.DisplayName` or `AppConfig.About`, measured in code points as Laurel measures it, so a text that passes here
is stored as typed, never cut. Both drafts conform to `ProfileFieldDraft` ([Interfaces](../Interfaces/EGM.md)).
`ProfileDestinations` holds the profile sheet's own push values, and `LegalDocument` names the two legal documents
read in the app (2026-12-03).

Since 2026-12-13 the folder also holds `ActivitySession`, one finished coach session as Activity lists it: a
booking of the coaches feature (`lily/Features/Coaches/Models/Booking.swift`) and the side of it the caller was
on, with the row's two lines and the rule of which bookings are history. Since 2026-12-27 it holds
`ChoiceListPlacement`, the side of a settings card its list of choices opens to and the whole rows it shows.

## Interface

- `Profile: Codable, Hashable, Sendable` `[lily/Features/Profile/Models/Profile.swift:Profile]`: `userId`,
  `displayName`, `createdAt: Date`, `bio: String?` (absent until written), `interests: [EventType]?` (the sports the
  user said they are into: absent until the account answered, empty when the answer was none);
  `init(userId:displayName:createdAt:bio: = nil, interests: = nil)`. Since 2026-12-22 also
  `avatar: RemotePhoto?` (the user's photo, absent until they set one; `lily/Core/Media/Models`), last in the
  type and in the `init` (`avatar: = nil`), and `func withAvatar(_ avatar: RemotePhoto?) -> Profile`, the same
  profile under another photo or none.
- `ProfileUpdateRequest: Codable, Hashable, Sendable` `[lily/Features/Profile/Models/Profile.swift:ProfileUpdateRequest]`:
  `displayName: String?`, `bio: String?`, `interests: [EventType]?`; `init(displayName:)`, `init(bio:)` and
  `init(interests:)` (replaces the interests as a whole; an empty list is the answer "none"), one field each; the
  body of `PUT /api/profile`.
- `SettingsDestination: Hashable` and `ActivityDestination: Hashable`
  `[lily/Features/Profile/Models/ProfileDestinations.swift:SettingsDestination]` (2026-11-26): empty value types the
  profile sheet appends to its `NavigationPath` — a value link never resolves inside a screen pushed through
  `navigationDestination(isPresented:)`, so the sheet pushes by value like the tab stacks.
- `ProfileEditor: Hashable, Sendable` `[lily/Features/Profile/Models/ProfileDestinations.swift:ProfileEditor]`
  (2026-12-03): `name`, `about`, `interests` — an editor of the caller's own profile, pushed from its card on the
  profile root (`DisplayNameScreen`, `AboutScreen`, `InterestsScreen`).
- `SignInDestination: Hashable` `[lily/Features/Profile/Models/ProfileDestinations.swift:SignInDestination]`
  (2026-12-03): an empty value, the sign-in options a guest's profile pushes (`SignInOptionsScreen`).
- `LegalDocument: String, Identifiable, Hashable, Sendable`
  `[lily/Features/Profile/Models/LegalDocument.swift:LegalDocument]` (2026-12-03; `LegalSheet.Document` before):
  `terms`, `privacy`; `id` is the raw value; `init?(agreementURL: URL)` maps the sign-up footnote's link tokens
  back to a document.
- `nonisolated enum ProfilePhotoStep: Hashable, Sendable { case page, library, camera, crop }` (2026-12-22)
  `[lily/Features/Profile/Models/ProfileDestinations.swift:ProfilePhotoStep]`: the pages of the caller's photo the
  profile sheet appends to its `NavigationPath`: the photo's own page, and the library, the camera and the framing
  page it opens.
- `DisplayNameDraft: ProfileFieldDraft` `[lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft]`:
  `var text` (`init(text: = "")`), `trimmedText`, `issues: [Issue]`, `isValid`, `hint: String?`; nested
  `Issue: Equatable, Sendable` with `nameMissing`, `nameTooLong`.
- `AboutDraft: ProfileFieldDraft` `[lily/Features/Profile/Models/AboutDraft.swift:AboutDraft]`: the same members;
  nested `Issue` with `tooLong` alone.
- `nonisolated struct ActivitySession: Identifiable, Equatable, Sendable` (2026-12-13)
  [`lily/Features/Profile/Models/ActivitySession.swift:ActivitySession`]: `let booking: Booking`; `let role: BookingRole`
  (`.booker` for a session the caller took, `.coach` for one they gave); `var id: String` (the booking's);
  `var title: String`; `func caption(on calendar: Calendar = .current) -> String`; `static func
  history(taken: [Booking], given: [Booking], now: Date) -> [ActivitySession]`.
- `nonisolated struct ChoiceListPlacement: Equatable` (2026-12-27)
  [`lily/Features/Profile/Models/ChoiceListPlacement.swift:ChoiceListPlacement`]: `let opensUpward: Bool`, `let
  rows: Int`; `static func resolve(choices: Int, rowHeight: CGFloat, card: CGRect?, windowHeight: CGFloat?,
  footInset: CGFloat) -> ChoiceListPlacement`: where a settings card's list of choices opens and how many whole
  rows it shows.

## Invariants

- `Profile` and `ProfileUpdateRequest` are `nonisolated`, `Sendable`, `let`-only, with synthesized `Codable`; the
  request's absent fields are left out of the JSON (synthesized `encodeIfPresent`), never sent as `null`, so the backend
  changes one thing; an empty `interests` list is sent as `[]`, not left out `[lily/Features/Profile/Models/Profile.swift:Profile]`,
  `[lily/Features/Profile/Models/Profile.swift:ProfileUpdateRequest]`.
- `Profile.interests` absent and `Profile.interests` empty are two answers: an account that never answered and one
  that answered none. The interests page is raised only over an absent answer, and only for an account that
  registered on this device (2026-12-02); an account that existed keeps an absent answer until it says on Profile's
  card (`InterestsPrompt`, `lily/Features/Interests/State`). The elements are `EventType`, a tolerant wire kind, so a
  type this build does not
  know decodes as `.unknown` and the profile still reads `[lily/Features/Profile/Models/Profile.swift:Profile]`.
- `LegalDocument(agreementURL:)` answers `.terms` for `AppConfig.Legal.termsLink`, `.privacy` for
  `AppConfig.Legal.privacyLink` and `nil` for any other URL, which the footnote then leaves to the system
  `[lily/Features/Profile/Models/LegalDocument.swift:LegalDocument.init(agreementURL:)]`. The four push values and
  `LegalDocument` are `nonisolated`; one `ProfileEditor` case per editor, so a new editor is a new case and a new
  branch of `ProfileView`'s destination `[lily/Features/Profile/Models/ProfileDestinations.swift:ProfileEditor]`.
- The drafts and their nested `Issue`s are `nonisolated` as well
  `[lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft]`, `[lily/Features/Profile/Models/AboutDraft.swift:AboutDraft]`.
- `DisplayNameDraft.issues` is `[.nameMissing]` for a blank trimmed text, `[.nameTooLong]` when
  `trimmedText.codePointCount` is over `AppConfig.DisplayName.length.upperBound` (32), else empty;
  `isValid == issues.isEmpty`; `hint` is `AppBranding.DisplayName.tooLong(limit:)` for `.nameTooLong` only, a missing
  name keeping Save disabled without a line `[lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft.issues]`,
  `[lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft.hint]`.
- `AboutDraft.issues` is `[.tooLong]` when `trimmedText.codePointCount` is over `AppConfig.About.maxLength` (300), else
  empty: a blank is valid, since it clears the bio; `hint` is `AppBranding.About.tooLong(limit:)` for `.tooLong`
  `[lily/Features/Profile/Models/AboutDraft.swift:AboutDraft.issues]`, `[lily/Features/Profile/Models/AboutDraft.swift:AboutDraft.hint]`.
- `ActivitySession.history(taken:given:now:)` (2026-12-13) keeps a booking only when its status is `.approved`
  and it `hasEnded(now:)`: a request that was declined, cancelled or left unanswered took no place and is no
  history. `taken` become `.booker` rows and `given` `.coach` rows, sorted by start, the latest first, two of
  one instant by id, so the order is total [`lily/Features/Profile/Models/ActivitySession.swift:ActivitySession.history(taken:given:now:)`].
- `title` (2026-12-13) is the offer's name and the other side's name ("Private lesson · Marta Nowak"), the
  name every row of that person shows, a deleted account's tombstone included. `caption(on:)` is who that
  person was to the caller (`AppBranding.Activity.yourCoach` or `yourClient`, which says the side), the day in
  `LilyTheme.DateStyles.date` on `calendar`'s time zone (the device's, as the session's own page reads its
  times, so a session near midnight is on one day in the row and on the page it opens) and the venue's name;
  a session without a venue leaves the place out [`lily/Features/Profile/Models/ActivitySession.swift:ActivitySession.title`,
  `ActivitySession.caption(on:)`].
- `Profile.avatar` (2026-12-22) is decoded by the synthesised conformance: an absent key is `nil`, and a `nil` is
  left out when the profile is encoded (the snapshot), never `null`. `withAvatar(_:)` changes nothing else. The
  photo is not a field of `ProfileUpdateRequest`: it has routes of its own, so `PUT /api/profile` never touches it
  `[lily/Features/Profile/Models/Profile.swift:Profile.avatar]`, `[lily/Features/Profile/Models/Profile.swift:Profile.withAvatar(_:)]`.

- **2026-12-26.** `DisplayNameDraft` reads the typed name through `String.asName`: a name that shows nothing is
  missing, and the length judged is the kept form's [`lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft`].
- **2026-12-27.** `ChoiceListPlacement.resolve` wants `min(choices, DesignTokens.Layout.dropdownRows)` rows. The
  room over the card is `card.minY - dropdownHeadReserve`, the room under it `windowHeight - footInset -
  dropdownFootReserve - card.maxY`, each counted in whole rows of `rowHeight`. Upward with every wanted row when
  they fit over the card; else downward when the room under holds at least as many rows as the room over, else
  upward, with the rows that fit there and never fewer than one. With no card or window measured (or a row height
  of zero) it is upward with the wanted rows
  [`lily/Features/Profile/Models/ChoiceListPlacement.swift:ChoiceListPlacement.resolve`].

## Side Effects

- The drafts' `hint`s read copy through `AppBranding` (`localized(_:)`). Nothing else: value types.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/DisplayNameDraftTests.swift`, `lilyTests/Profile/AboutDraftTests.swift`;
  `RemoteProfileRepositoryTests` pins the request's JSON, the interests alone and the empty list included, and how
  the contract's profile decodes its interests: absent, empty, and with a type this build does not know)
- `lilyTests/Profile/ActivitySessionTests.swift` (suite `ActivitySessionTests`, 2026-12-13):
  `onlyConfirmedSessionsThatEndedAreHistoryLatestFirst`, `sessionsOfOneInstantAreOrderedByTheirIDs`,
  `aRowNamesTheOfferAndTheOtherSideAndSaysWhichSideTheCallerWasOn`, `theDayIsReadOnTheDevicesClockNotTheCoachs`,
  `aDeletedCoachReadsAsTheTombstone`, `aSessionWithoutAVenueLeavesItOutOfTheCaption`.
- The photo (2026-12-22): `lilyTests/Media/PhotoWireTests` (`aPersonCarriesTheirPhotoWhereverTheyAreAnswered`,
  `aPersonWithoutAPhotoHasNone`: a `Profile` with an `avatar` and without one) and
  `lilyTests/Profile/ProfilePhotoTests` (`aRenameKeepsThePhoto`, through the mock). `ProfilePhotoStep` is a
  navigation value with no test of its own; `lilyUITests/LilyProfileTests+Photo.swift` walks its pages.

- **2026-12-26**: `lilyTests/Validation/NameRuleTests.swift`
  (`aDisplayNameThatShowsNothingIsMissingAndItsLengthIsTheKeptForms`).

- **2026-12-26 (review finding LF-07).** `struct PhotoPagePath` [`lily/Features/Profile/Models/PhotoPagePath.swift:PhotoPagePath`]:
  `pageDepth` (the stack's count when a page was last opened from the photo's page, `0` at first),
  `mutating pageOpens(at:)`, `takesPicture(at:)` (true only while the stack is deeper than `pageDepth`: the
  library or the camera still stands over the photo's page) and `pagesOver(at:)` (the stack's count less
  `pageDepth`, never below zero). A value with no side effect; `ProfilePhotoPages` holds it as view state.
  Verification: `lilyTests/Profile/PhotoPagePathTests` (`aPictureIsFramedWhileTheLibraryStillStandsOverThePhotosPage`,
  `whatStandsOverThePhotosPageIsTakenOffDownToIt`, `theDepthFollowsTheLastPageOpened`); written and not run on
  this date.
- **2026-12-27**: `lilyTests/Profile/ChoiceListPlacementTests.swift` (the figures are Settings' on an iPhone 17
  Pro): `aCardAtTheTopOfItsPageOpensDownwardWithEveryRowItShows`, `aCardWithRoomOverItOpensUpward`,
  `aShortListAsksOnlyForItsOwnRows`, `whereNeitherSideHoldsTheListItShowsTheWholeRowsOfTheRoomierSide`,
  `aCardWithNoRoomAtAllStillShowsARow`, `beforeAnythingIsMeasuredTheListOpensUpward`.
