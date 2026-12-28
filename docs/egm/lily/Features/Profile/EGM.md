# Profile

Source: `lily/Features/Profile/`

## Overview

The profile sheet (presented from the shell's corner button since 2026-11-07, the relocation contract; a tab before)
and the caller's backend profile. The sheet shows the signed-in user (the name other players see and the
bio under it, each with the card that edits it on a page pushed inside the sheet (2026-12-03; a sheet over the
sheet before), the "Interests" card naming the sports the user is into
(2026-12-01), and the account's email) with a link row into Settings (the language
and currency dropdown cards, the contact card, the privacy policy read in place (2026-11-08, owner correction), the
terms link, Sign out and Delete account), or the guest prompt with
Sign in and the language, currency and contact rows inline (a guest has no Settings screen; 2026-11-07). The display name and the bio are what the
backend shows to others and the user writes them here: every profile starts as the backend's default name ("Player",
`AppConfig.DisplayName.backendDefault`) with no bio and no answer about interests until a write through
`PUT /api/profile` (the name, the bio or the interests, one field per request); nothing is derived from the email,
since identity stays with Cognito. Since 2026-12-08 the name is also written from outside the sheet: the
become-a-coach flow and the coach profile page list the caller under it and write it through the store's one
rename, behind `DisplayNaming`. The interests are not shown to others: the backend orders the caller's events,
groups and tournaments by them. The profile holds them and `ProfileStore` reads and writes them; the page that asks
an account that registers on this device for them once (2026-12-02; an account that existed says on the card), the
picker, the editor and the card are the Interests feature's
([`../Interests/EGM.md`](../Interests/EGM.md)). No source files live at this
level; the six subdirectories below hold them.

## Subdirectories & Boundaries

- Interfaces: [./Interfaces/EGM.md](./Interfaces/EGM.md) - `ProfileRepository` with `profile()` (`GET /api/profile`),
  `updateDisplayName(_:)`, `updateBio(_:)` and `updateInterests(_:)` (`PUT /api/profile`, one field each);
  `ProfileFieldDraft`, what the two text editors' drafts share; `DisplayNaming` (2026-12-08), the caller's
  display name as a screen outside Profile needs it (`chosenName`, `loadIfNeeded()`, `rename(to:)`,
  `noteNameIsUnset()`), for the coach screens; `SessionHistoryReading` (2026-12-13), the caller's finished
  coach sessions as Activity needs them (`sessions(now:)`, `load()`, `open(_:)`). Since 2026-12-22
  `ProfileRepository` also has the caller's photo: `requestAvatarUpload(_:)`, `setAvatar(uploadID:)` and
  `removeAvatar()` (`/api/profile/avatar` and its `/uploads`).
- Models: [./Models/EGM.md](./Models/EGM.md) - `Profile` (`userId`, `displayName`, `createdAt`, `bio?`, `interests?`:
  absent until the account answered, empty for the answer none), `ProfileUpdateRequest` (`displayName?`, `bio?` or
  `interests?`, the absent ones left out), `DisplayNameDraft` and `AboutDraft` (the
  typed text and its issues against `AppConfig.DisplayName` / `AppConfig.About`), the profile sheet's push values
  (`SettingsDestination`, `ActivityDestination`, `ProfileEditor`, `SignInDestination`) and `LegalDocument` (terms
  or privacy, mapped back from the sign-up footnote's link tokens; 2026-12-03); `ActivitySession` (2026-12-13),
  one finished coach session and the side the caller was on, with the rule of which bookings are history. Since
  2026-12-22 `Profile` carries `avatar: RemotePhoto?` (`withAvatar(_:)`), and `ProfilePhotoStep` names the four
  pages of the caller's photo.
- Implementations: [./Implementations/EGM.md](./Implementations/EGM.md) - `RemoteProfileRepository` (the four calls)
  and `MockProfileRepository` (Laurel's rules in memory: the default name on the first read, or the
  `startingName` the mock was built with (2026-12-08, for the mock caller who is a coach already), a rename
  trimmed and cut, a
  bio trimmed and cut and cleared by a blank, interests stored each once in the backend's order; a mock account starts
  with the answer none, or unanswered under `asksInterests`, `-mock-interests`); `SessionHistoryReader`
  (2026-12-13), Activity's finished coach sessions over the coaches' stores: the sessions taken read off the
  bookings store, the ones given read with each load, a list that never answered thrown as unread, a row led
  to its session's page the way a notice is. Since 2026-12-15 a failure it throws is taken from the store
  that kept it, so no later read of that store tells it again, and a row hands its booking on, so the page
  of a session the caller gave opens whole. Since 2026-12-22 both repositories have the photo's three calls; the
  mock keeps the photo in the mock world's bucket (`MockPhotoStore`) by Laurel's rules.
- State: [./State/EGM.md](./State/EGM.md) - `ProfileStore`, the one source of the caller's profile: loaded once per
  signed-in session (when Profile opens, or by the interests prompt for an account that registered on this device:
  after a registration on the landing, or beside the shell's sync under a first-frame interests page),
  replaced by a rename, a bio write or an interests write (one interests write at a time, in the order asked),
  cleared with the session; `isLoaded` tells the backend's answer from the device's snapshot. Since 2026-12-08
  it is the app's `DisplayNaming`: `chosenName` (never the backend's default), `noteNameIsUnset()` (the profile
  and its snapshot go back to the default name when the backend said the account is still under it, without a
  read) and `onRenamed`, called after a rename landed while the caller who renamed is still the caller, which
  the composition root points at the caller's own coach. Since 2026-12-22 `ProfileStore+Photo.swift` holds the
  photo: `avatar`, the ticket, and `setPhoto(uploadID:)` and `removePhoto()`, settled like every write of the
  profile (a lost answer recognised by the upload's id in the photo's address), with `onPhotoChanged`, called
  after a photo set or removed landed for the caller who asked, which the composition root points at the
  caller's own coach as it does `onRenamed`.
- ViewModels: [./ViewModels/EGM.md](./ViewModels/EGM.md) - `ProfileFieldViewModel<Draft>`, the editors' shared
  `DraftSubmitting` model over the store, as `DisplayNameViewModel` and `AboutViewModel`; `ActivityViewModel`,
  the caller's history, which since 2026-12-13 reads the finished coach sessions beside the games and the
  tournaments (one wait, one retry) and folds its three sections with `ListFold`. Since 2026-12-22
  `ProfilePhotoModel`, the caller's photo on its page: the pick, the framed upload with its share, and the
  removal. Two more that this list left out until 2026-12-26: `NotificationsViewModel` (2026-11-26), Settings'
  Notifications screen: the system permission's state and one switch per push kind, the mutes kept on this
  device and sent with the device's registration, so a flip registers again; and `DeleteAccountViewModel`
  (2026-11-07), the delete flow's summary, confirm, locked wait and acknowledgment.
- Views: [./Views/EGM.md](./Views/EGM.md) - `ProfileView` (the profile's name or the guest prompt, Sign in, a guest's
  feedback gated behind an account), `SettingsScreen` (pushed from the signed-in root: language, currency, the Notifications row,
  which pushes `NotificationsScreen` (2026-11-26; added to this list 2026-12-26: the permission's state with
  the way to the system's settings, and one switch per kind of notification the build offers), contact,
  the privacy policy and the terms of use each pushed in place (owner correction and decision 2026-11-08), Sign out,
  which lowers the profile sheet and fades the landing in over the shell while the session says its last word
  (2026-12-04), and Delete account),
  `LegalScreen` (the shared reading rendering), `PrivacyPolicyScreen` and `TermsScreen` (the
  policy and the terms read in place over `AppBranding.Privacy` / `AppBranding.Terms`, 2026-11-08),
  `LegalDocumentScreen` (either of the two by its `LegalDocument`, what the sign-up footnote pushes inside the
  sign-in sheet; 2026-12-03, replacing `LegalSheet`), `DeleteAccountScreen` (the
  delete flow: summary, destructive confirm, locked wait, one-time acknowledgment), `DisplayNameRow` and
  `DisplayNameScreen`, `AboutRow` and `AboutScreen`, `LanguageRow` and
  `CurrencyRow` over the shared `SettingsChoiceRow` popover card. `ProfileView` also shows `InterestsRow` and
  pushes `InterestsScreen`, both from `lily/Features/Interests/Views`. Since 2026-12-03 the editors, the delete
  flow and the guest's sign-in are pages pushed on the profile sheet's stack (`…Sheet` types presented over it
  before): a sheet never presents another sheet. Since 2026-12-13 `ActivityScreen` draws a third section,
  `ActivitySessionsSection` ("Past sessions", only while there are any), whose rows leave the sheet for the
  session's page on the Coaches tab. Since 2026-12-19, in a build with Premium, `ProfileView` shows Premium's
  card under the header (the offer for a caller who is no member, the store's page for a member), a member's
  ring and chip, and sets `\.memberMarkOpensOffer` for its stack; `DeleteAccountScreen` takes
  `onManageSubscription` and tells a member that Apple keeps billing the subscription
  ([`../Premium/EGM.md`](../Premium/EGM.md)). Since 2026-12-22 the header's circle is `ProfilePhotoButton`, the
  caller's photo over their initials and, where the backend takes photos, the way to `ProfilePhotoScreen`, the
  photo's own page, with the library, the camera and the framing page pushed over it on the sheet's stack
  (`profilePhotoPages(model:path:)`; the shared pages are [`../../Core/Media/Views/EGM.md`](../../Core/Media/Views/EGM.md)).
