# Profile Implementations

Source: `lily/Features/Profile/Implementations/`

## Overview

The two `ProfileRepository` types: `RemoteProfileRepository` reads and writes the caller's profile on Laurel;
`MockProfileRepository` mirrors Laurel's profile rules in memory, so previews, UI tests and `-mock-events` runs see what
a new account sees without a backend: the default name, no bio, a name, bio or interests stored as Laurel stores
them. A mock account starts with the answer "none" about its interests, so a UI test or demo that registers is not
stopped by the interests page; under `asksInterests` (`-mock-interests`) it has never answered, as on the backend,
so registering raises the page (2026-12-02: signing in to an account that existed raises it under neither).
A mock built with a `startingName` starts its accounts under that name in place of the default: the mock caller
who is a coach already (`-mock-coach`) has a name of their own, as every coach on the backend does.

Since 2026-12-13 the folder also holds `SessionHistoryReader`, the `SessionHistoryReading` of the app
([Interfaces](../Interfaces/EGM.md)): Activity's finished coach sessions over what the coaches feature already
keeps. It reads the bookings store and the own-coach store (`lily/Features/Coaches/Interfaces`), the bookings
repository for the sessions a coach gave, and leads a row to its session's page through the opener a notice
about the booking uses.

## Interface

- `final class RemoteProfileRepository: ProfileRepository`
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:RemoteProfileRepository]`:
  `init(client: any APIClient)`; `profile()`, `updateDisplayName(_:)`, `updateBio(_:)`, `updateInterests(_:)`,
  and since 2026-12-22 `requestAvatarUpload(_:)`, `setAvatar(uploadID:)`, `removeAvatar()`.
- `final class MockProfileRepository: ProfileRepository`
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:MockProfileRepository]`:
  `init(identity: any IdentityProvider, logger: any Logging, asksInterests: Bool = false,
  startingName: String = AppConfig.DisplayName.backendDefault, now: @escaping () -> Date = { .now })`;
  `profile()`, `updateDisplayName(_:)`, `updateBio(_:)`, `updateInterests(_:)`; private `store(_:)`, `normalized(_:)`,
  `normalizedBio(_:)`, `normalizedInterests(_:)`. Since 2026-12-22 the `init` takes
  `photos: MockPhotoStore = MockPhotoStore()` after `startingName:` (the mock world's bucket; the composition
  root hands in the one every mock shares), and the mock has the three photo methods too.
- `@Observable final class SessionHistoryReader: SessionHistoryReading` (2026-12-13)
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader`]: `init(bookings: any BookingsStore,
  coach: any CoachProfileStore, repository: any BookingRepository, opener: any BookingNoticeOpening, logger: any
  Logging)`; `sessions(now:)`, `load()`, `open(_:)`. Made by
  `lily/App/AppDependencies+Profile.swift:AppDependencies.makeSessionHistoryReader()`.

## Invariants

- The remote read falls back to `AppError.profileUnavailable`, the name write to `AppError.profileUpdateFailed`, the
  bio write to `AppError.aboutUpdateFailed`, the interests write to `AppError.interestsUpdateFailed`; all four decode
  a `Profile` and answer it
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:profile]`,
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:updateDisplayName]`,
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:updateBio]`,
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:updateInterests]`.
- The mock keeps one profile per user id: the first read creates it under the mock's `startingName`
  (`AppConfig.DisplayName.backendDefault` unless `init` was given another; the composition root gives
  `MockCoachOptions.callerName`, a name of their own for a mock caller who is a coach and the default for anyone
  else, `lily/App/AppDependencies+Repositories.swift:mock`) and
  with `interests` empty (the answer none), or absent (never answered) when the mock was built with `asksInterests`; a
  rename is stored as Laurel's `normalize` stores it (trimmed, the backend's default for a blank whatever the
  `startingName`, the first
  `AppConfig.DisplayName.length.upperBound` code points); the reserved names and the link rule are not mirrored
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:profile]`,
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:normalized]`; a bio is stored as Laurel's
  `normalizeBio` stores it (trimmed, nothing for a blank, the first `AppConfig.About.maxLength` code points), the name
  untouched, and a rename keeps the bio `[lily/Features/Profile/Implementations/MockProfileRepository.swift:updateBio]`,
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:normalizedBio]`; interests are stored as
  Laurel's `interestsValue` stores them (each chosen type once, in the enum's order, which `EventType.known`
  repeats; a type the enum does not have, which Laurel refuses and the app never offers, is left out), an empty list
  stored as the answer none, the name and the bio untouched, and a rename or a bio write keeps the interests
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:updateInterests]`,
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:normalizedInterests]`.
- All four mock routes throw `AppError.sessionExpired` for a guest
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:caller]`.
- Both classes are main-actor isolated by the target's default.
- **2026-12-13, where the sessions come from.** The sessions the caller took are the bookings store's, the
  one source of them, read as they stand: `sessions(now:)` is `ActivitySession.history(taken:
  bookings.bookings, given: given, now:)`, so that list is never asked for a second time and a booking that
  changes elsewhere shows here as it stands. The sessions the caller gave have no store; they are read with
  each `load()` (`repository.bookings(as: .coach)`) and kept in `given`, and only for a caller the own-coach
  store says is a coach. The own-coach store is asked only while it has no answer of this session: a history
  is no reason to read the caller's coach again [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.sessions(now:)`,
  `SessionHistoryReader.readGiven()`, `SessionHistoryReader.readOwnCoachIfUnanswered()`].
- **2026-12-13, quiet reads, one teller.** (Since 2026-12-15 "told once" holds for the stores' later reads
  too: the failure the reader throws is taken from the store that kept it; see that date below.) Both stores
  are read quietly (`loadIfStale(quietly: true)`,
  `reload(quietly: true)`), so a failure raises no popup of the store's and is told once, by the screen. The
  two reads run together and both are awaited before either failure is thrown, so what one brought is kept
  when the other failed [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.load()`].
- **2026-12-13, unread is not empty.** After the bookings' read, `bookings.loadFailed && !bookings.hasLoaded`
  is answered `AppError.bookingsUnavailable`; a failed read beside bookings that answered before is not this
  screen's news and answers nothing. For the sessions given: a caller who is no coach gave none, but when
  the own-coach read failed and never answered the reader throws `bookingsUnavailable` rather than take
  "could not be read" for "no coach". A list left unread by a failed read is asked for again by the next
  `load()` whatever the store's wait after a failure says (`reload(quietly: true)` in place of
  `loadIfStale`): the screen's retry must not answer from the failure it is retrying
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.unreadTaken()`, `SessionHistoryReader.readGiven()`].
- **2026-12-13, a coach the backend does not know.** `AppError.coachNotFound` from the read of the sessions
  given means nothing was given: the reader answers none and asks the own-coach store to `reload()`, which
  settles the disagreement. Any other failure of that read is thrown
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.readGiven()`].
- **2026-12-13, a row's way.** (Since 2026-12-14 the opener lands before it reads the caller's coach for a
  row; see that date below. Superseded 2026-12-15 in the call: `open(_:)` is `opener.openRow(of:as:from:)`,
  which hands the row's booking on; see that date below.) `open(_:)` is `opener.open(for: session.role, bookingID: session.id, from:
  "Activity", tellingTheLists: false)`: the way a notice about the booking takes (the profile sheet lowered,
  the Coaches tab on the pane of the caller's side, the session's page over it), and without news for the
  coaches' lists, a row being no news about its booking [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.open(_:)`].
- **2026-12-14, a row lands at the tap.** (Since 2026-12-15 the read of the coach behind the landing is
  quiet.) Nothing in this folder changed; the opener behind `open(_:)` did
  (`lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.land`). A row is no news
  (`tellingTheLists: false`) and was drawn from what the stores hold: for a session the caller gave, with a
  coach in the own-coach store, the pane is known, so the opener lands first (the profile sheet lowers at the
  tap, never after a round trip) and reads the coach behind the landing, when stale. It awaited that read
  before landing until then, which is where a row's tap waited. A row of someone the store knows no coach of
  is still asked about first [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.open(_:)`].
- **2026-12-15, a failure thrown is taken from the store that kept it.** The stores keep the failure of a
  quiet read for their next call that is not quiet (`StoreLoader`, `docs/egm/lily/Core/Changes/EGM.md`). The
  reader throws its own error for the screen to tell, so the kept one would be told a second time by the
  next loud read of the store (Home, the Coaches root, the shell's sync). Where it throws, the reader now
  calls `takeUntoldFailure()` on the store whose read failed: the bookings store's when the caller's bookings
  are unread; the own-coach store's when whether the caller is a coach cannot be told; and the own-coach
  store's too when the read of the sessions given fails behind it and the failure is thrown (a failed read
  of the own coach behind it is the same news). Nothing is taken where nothing is thrown (`coachNotFound`
  is answered with an empty list), nor for a load the screen left (a cancellation is thrown and takes
  nothing). The stores still say their last read failed
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.unreadTaken()`, `SessionHistoryReader.readGiven()`].
- **2026-12-15, a row hands its booking on.** `open(_:)` is `opener.openRow(of: session.booking, as:
  session.role, from: "Activity")`. The caller's bookings store holds only what they booked, so a session
  they gave has no other copy for the page's first frame: the booking travels with the destination
  (`SessionDestination(booking:role:)`) and the page opens on what the row showed, for a session taken and
  for one given alike. A row is still no news about its booking (the coaches' lists are left as they are),
  and the way is the one a notice takes: the profile sheet lowered, the Coaches tab on the pane of the
  caller's side, the session's page over it. The opener reads the caller's coach behind that landing only
  when stale, and quietly: the page that just opened tells its own failed read
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.open(_:)`,
  `lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.openRow(of:as:from:)`,
  `BookingNoticeOpener.land`].
- The photo's routes (2026-12-22). Remote: the ticket is `POST AppConfig.API.Paths.profileAvatarUploads` with the
  `PhotoUploadRequest` as its body, falling back to `.photo(.uploadFailed)`; setting is `PUT
  AppConfig.API.Paths.profileAvatar` with `PhotoUploadRef { uploadId }`, falling back to `.photo(.uploadFailed)`;
  removing is `DELETE` on the same path with no body, falling back to `.photo(.updateFailed)`. A code the backend
  names is its own failure on any of the three (`PHOTOS_DISABLED`, `PHOTO_TOO_LARGE`, `PHOTO_NOT_ALLOWED`,
  `PHOTO_NOT_FOUND`)
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:requestAvatarUpload]`,
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:setAvatar]`,
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:removeAvatar]`.
- The mock keeps Laurel's rules for the photo (2026-12-22). A ticket needs a caller (`.sessionExpired` without
  one) and is refused with `.photo(.tooLarge)` for a size over `AppConfig.Media.avatarMaxBytes` or a small copy
  over `avatarThumbnailMaxBytes`. `setAvatar(uploadID:)` answers the profile as stored when the photo held is the
  one that upload became; otherwise it publishes the upload from the bucket (`.photo(.notFound)` when nothing was
  uploaded under the id), removes the bytes of the photo it replaces, tells the bucket whose photo it is
  (`MockPhotoStore.setAvatar(_:of:)`, so the other mocks' rows of the caller wear it) and stores the profile with
  it. `removeAvatar()` on a profile without a photo answers it unchanged; otherwise the bytes go, the bucket
  forgets the account's photo and the profile is stored without one. A rename, a bio write and an interests write
  keep the photo
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:requestAvatarUpload]`,
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:setAvatar]`,
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:removeAvatar]`.

## Side Effects

- `GET /api/profile` decoding `Profile`, and `PUT /api/profile` with body `ProfileUpdateRequest { displayName }`,
  `{ bio }` or `{ interests }` (one field per request) decoding `Profile`
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:RemoteProfileRepository]`,
  `[lily/Config/AppConfig.swift:AppConfig.API.Paths.profile]`.
- Mock: debug logs under `.auth`, "Mock profile created for user <id>" and "Mock profile updated for user <id>" (ids
  only, never the text or the choice; one line per write of any field) `[lily/Features/Profile/Implementations/MockProfileRepository.swift:MockProfileRepository]`.
- The photo (2026-12-22): `POST /api/profile/avatar/uploads`, `PUT /api/profile/avatar` and `DELETE
  /api/profile/avatar`, with no logging of the repository's own. The mock writes the mock world's bucket and logs
  its one "Mock profile updated for user <id>" line per photo write through `store(_:)`; a ticket logs nothing.
- `SessionHistoryReader` (2026-12-13). Network: `GET /api/me/bookings?role=coach` with each `load()` for a
  coach; the caller's own bookings and own coach only through their stores, by the stores' rules or, after a
  failed read that left a list unread, at once. Navigation through the opener in `open(_:)`. Logs, all
  `.coaches`: info `Activity loaded <n> bookings of the caller as a coach`; warning `Activity has no bookings
  of the caller to show: their read failed and none ever loaded`, `Activity cannot tell whether the caller is
  a coach: the read of their coach failed`, `Activity found no coach behind the caller; reading the own coach
  again`; debug `Activity asks for the caller's bookings again: …` and `Activity asks for the caller's coach
  again: the last read failed`. Ids and counts only
  [`lily/Features/Profile/Implementations/SessionHistoryReader.swift:SessionHistoryReader.unreadTaken()`, `SessionHistoryReader.readGiven()`].

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/RemoteProfileRepositoryTests.swift`,
  `lilyTests/Profile/MockProfileRepositoryTests.swift`). `startingName` has no test in those suites: the default
  is pinned by `MockProfileRepositoryTests.theFirstReadCreatesTheProfileWithTheDefaultName`, and a mock started
  under a name through the composition root by `MockCoachNameTests.theMockCallerWhoIsACoachHasAName`
  (`lilyTests/Coaches/CoachNameTests.swift`).
- **2026-12-13.** `lilyTests/Profile/SessionHistoryReaderTests.swift` (suite `SessionHistoryReaderTests`):
  `theSessionsTakenAreTheStoresAndCostNoRequestOfTheirOwn`, `aCoachAlsoSeesTheSessionsTheyGave`,
  `aCoachTheBackendDoesNotKnowGaveNothingAndTheStoreIsReadAgain`,
  `aFailedReadOfTheSessionsGivenIsThrownAndKeepsWhatWasRead`,
  `aLoadAfterAFailedReadOfTheCallersBookingsAsksAgain`, `theOwnCoachIsReadQuietlyAndAskedAgainAfterAFailedRead`,
  `aRowOpensItsSessionOnTheCallersSideWithoutNewsForTheLists` (renamed 2026-12-15, see that date below). `lilyTests/Profile/SessionHistoryUnreadTests.swift`
  (over the real stores): `bookingsThatNeverLoadedAndFailToAreThrownAsUnread`,
  `aFailedReadBesideBookingsThatAnsweredBeforeIsNotThisScreensNews`,
  `aCoachTheStoreCouldNotReadIsThrownAsUnreadNotTakenForNoCoach`, `noCoachAsTheBackendsAnswerIsAnEmptyHistory`,
  `aCoachKnownFromTheLastRunIsStillReadWhenTheirCoachCouldNotBe`. `lilyTests/Profile/ActivitySessionsRetryTests.swift`:
  `tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`,
  `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain`. `lilyTests/App/AppDependenciesActivityTests.swift`
  for the reader as the root wires it, over the mock world.
- **2026-12-14.** `lilyTests/Coaches/BookingNoticeOpenerReadTests.swift`:
  `whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter`, `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst`.
  What is left of the wait on the simulator, about a second, is the landing drawing the Coaches root and the
  session's page with the process's first `MKMapView`; not changed (`docs/notes/profile-and-feedback.md`, same
  date).
- **2026-12-15.** `SessionHistoryReaderTests` (eight): new `aFailureThrownIsTakenFromTheStoreThatKeptIt`
  (nothing taken where nothing is thrown; the own coach's taken when the sessions given cannot be read
  behind it; nothing spent for a cancellation); `aLoadAfterAFailedReadOfTheCallersBookingsAsksAgain` and
  `theOwnCoachIsReadQuietlyAndAskedAgainAfterAFailedRead` now also count the takes; the row's test is
  `aRowOpensItsSessionOnTheCallersSideWithItsBookingAndWithoutNewsForTheLists` (the booking travels as the
  opener's preview, for both sides). `ActivitySessionsRetryTests`, over the real stores: after Activity's
  popup a loud `loadIfStale` of the bookings store, and of the own-coach store, raises no second one
  (`tryAgainAsksForTheCallersBookingsInsideTheWaitAfterAFailure`,
  `aFailedReadOfTheOwnCoachRaisesOnePopupAndTheRetryAsksAgain`). `AppDependenciesActivityTests`, as the root
  wires it: `aTakenSessionsRowShowsItsPageOverMySessionsAndLowersTheProfileSheet` and
  `aGivenSessionsRowShowsItsPageOverCoachingWithTheRowsBooking` (no store holds a session the caller gave, and
  the page's view model starts on the row's booking). On a simulator:
  `LilyProfileTests.testACoachsActivityAlsoListsTheSessionsTheyGave` now reads the page of a lesson given whole
  (its status "Finished", its offer). Left open: what remains of the wait between a row's tap and the page
  (`docs/notes/profile-and-feedback.md`, 2026-12-14 and 2026-12-15).
- The photo (2026-12-22), `lilyTests/Profile/ProfilePhotoTests.swift`: `theTicketIsAskedWithTheTwoSizes` and
  `settingAndRemovingUseTheAvatarRoute` (the remote's methods, paths and bodies), `aTicketDecodesAsTheContractShowsIt`,
  `theMockKeepsTheBackendsRules` (a size over the cap refused at the ticket, an upload that never arrived not
  found, a repeat answering the profile as stored, the replaced photo's bytes gone, a removal twice),
  `aRenameKeepsThePhoto` and `aGuestIsRefused`. The remote's two fallbacks are pinned through the store
  (`aRefusalIsNotReadBack` and the lost-answer test, [State](../State/EGM.md)).

- **2026-12-26, the low bucket (T3).** `MockProfileRepository` is built into debug builds alone (`#if DEBUG`), like the launch arguments that ask for the mock world.
