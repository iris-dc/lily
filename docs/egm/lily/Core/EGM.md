# Core

Source: `lily/Core/`

## Overview

The shared machinery every feature of iskra builds on, nineteen areas (eighteen until 2026-12-22, when Media
joined them) with no source files at this level. Each area
is small and single-purpose: a protocol in `Interfaces/`, concrete types in `Implementations/`, plain `nonisolated`
value types in `Models/`, and the area's own controller or helpers beside them. Nothing here knows a feature; the
concrete types are wired in `lily/App/AppDependencies` ([`../App/EGM.md`](../App/EGM.md)) and the constants they
read live in `lily/Config` ([`../Config/EGM.md`](../Config/EGM.md)). The features that use them are under
`lily/Features` ([`../Features/EGM.md`](../Features/EGM.md)).

The owners that matter across the app are here: `SessionController` (Auth) owns the session state machine and is the
one place that mutates it; `ErrorCenter` (Errors) is the one funnel for user-facing errors and `AppError` the one
typed failure; `BackendErrorCode.appError` (in `APIFailureMapping.swift`) and `APIClient.send(_:failingWith:)`
(in `APIClient+Failing.swift` since 2026-12-22), `LostRace`, `WriteGate` and `CreateFlow` (Networking) are the rules every backend
call follows; `ContentFreshness`, `ChangeTracker` and `StoreLoader` (Changes) decide when a cached answer is reused;
`RealtimeSessionController` (Realtime) is the one realtime connection; `AppNavigation` (Navigation) the one navigation
state, with `PlaceKeeping` the one check around a wait whose answer opens a screen (2026-12-18); `AppLocale`
and `localized(_:)` (Localization) the one way copy is read; `LayoutMode` (UI/Layout) how every adaptive view
decides. The unit suites live under `lilyTests/<Area>` (`./scripts/ci.sh unit`).

## Subdirectories & Boundaries

- Auth: [`./Auth/EGM.md`](./Auth/EGM.md) - the session state machine: `SessionController` owns `SessionState`
  (`signedOut`, `guest`, `signedIn`), starts from the cached choice in `SessionStore`, verifies it against the Cognito
  pool once per process in `restore()`, holds the single in-flight authentication slot, runs the sign-out protocol
  (observers' last word, beside it the caller's preparation since 2026-12-04, `signOut(after:)`, then store and
  state, then the pool) and reports failures through `ErrorCenter`. Since 2026-12-23 it also resets a forgotten
  password (`requestPasswordReset`, `confirmPasswordReset`); a sign-up for an address that has an account
  already is one popup and the form back on sign-in (the claim of such an address, `settleTakenEmail` and
  `confirmExistingAccount`, was removed 2026-12-24). Since 2026-12-24 one request of the email form is on its way
  to the pool at a time, each step waits for its answer under a deadline (a repeat joins the request still
  out, one given up while it waited is never sent), and a sign-out everywhere a reset owes is remembered until
  it is paid at the account's next sign-in or the user's own sign-out, never at a launch. Children:
  Interfaces, Models, Implementations (`CognitoAuthService` over `AmplifyCognitoClient`, the only file importing
  Amplify).
- Changes: [`./Changes/EGM.md`](./Changes/EGM.md) - when a cached backend answer can be reused and when it must be
  fetched again (`ContentFreshness`), the app-wide change counters (`ChangeTracker`), what a list shows for a state
  (`ListState`), the app-lifetime stores' load bookkeeping (`StoreLoader`), and the snapshot layer that keeps a
  list's last answer on the device (`ListSnapshotStore`, `FileListSnapshotStore`). Since 2026-12-07 a store that
  records a change for its own write stamps itself current for that one change only
  (`acknowledge(version:after:)`), so a change it had not read yet is still read. Since 2026-12-12 (Phase 4 of
  the coaches contact plan) a load may be made `quietly` (`loadIfStale(quietly:fetch:apply:)`,
  `reload(quietly:fetch:apply:)`): its failure is logged and kept, and told by the next call that is not quiet,
  unless a load succeeded first; the packs of sessions are read that way for a title's count and beside a
  screen that shows something else. Since 2026-12-18 `AppStays` counts the times the app went to the
  background, told by the root view: a copy read in an earlier stay is older than the app's last return, so
  a screen that writes on a copy holds the stay it read in against the stay it is in.
- Concurrency: [`./Concurrency/EGM.md`](./Concurrency/EGM.md) - seven helpers (six until 2026-12-11, Phase 2)
  giving async code its cancellation and ordering rules: `Deadline`, `HeadStart`, `SingleFlight`, `SlotGate`,
  `DetachedWork`, the injectable `Sleep`, and `MomentaryFlag` (2026-12-11, Phase 2), a flag that comes down by
  itself once its time has passed, behind Copy's "Copied" on the two sheets that hand a link out.
- Currency: [`./Currency/EGM.md`](./Currency/EGM.md) - the currency the user types prices in and judges the price cap
  in (`CurrencyStore`: the Profile choice, else the device region's, else the default); prices on events keep their
  own currency, nothing is converted.
- Errors: [`./Errors/EGM.md`](./Errors/EGM.md) - `AppError`, the one typed failure (137 cases since 2026-12-12,
  when Phase 3 of the coaches contact plan added `proposalExists`, `proposalNotFound` and `bookingNotEnded`;
  146 since Phase 4 of the same day, with nine for session packs: `offerHasPacks`, `packNotFound`,
  `packNotPending`, `packNotActive`, `packExhausted`, `packIDReused`, `tooManyPackRequests`, `packActionFailed`
  and `notYourPack`; 147 since 2026-12-19, with `premium(PremiumFailure)`, one case for Premium's six failures;
  148 since 2026-12-22, with `photo(PhotoFailure)`, one case for a photo's nine (eight until the same day's
  follow-up added `gone`, a reported photo that is no longer shown);
  133 on 2026-12-07; `wrapping(_:)`,
  `isCancellation(_:)`); `ErrorCenter`, the one funnel that shows it; `ErrorMessageMapper`, one exhaustive switch
  routing to per-area `nonisolated extension` files.
- Foundation: [`./Foundation/EGM.md`](./Foundation/EGM.md) - `String.trimmed` and `nonBlankTrimmed`, how every typed
  field is read; since 2026-12-12 (Phase 4) `String.unbroken`, a text with every space a no-break one, for a
  fact that must keep to one line (display only).
- Localization: [`./Localization/EGM.md`](./Localization/EGM.md) - `AppLocale` (the one process-wide locale context
  behind a `Mutex`, readable from `nonisolated` types), `LanguageStore` (loads, applies and publishes the user's
  choice), `localized(_:)` (the one function every string goes through).
- Location: [`./Location/EGM.md`](./Location/EGM.md) - one-shot access to the user's position: the protocol screens
  depend on, framework-free coordinate types, and the CoreLocation, cached and mock services.
- Logging: [`./Logging/EGM.md`](./Logging/EGM.md) - the one log facade (`Logging`, `LogCategory`) and the `os`
  conformer the composition root installs; ids only, never secrets.
- Media: [`./Media/EGM.md`](./Media/EGM.md) - photos, since 2026-12-22 (`docs/notes/photos.md`): a stored photo
  is two public addresses that never change what they serve (`RemotePhoto`), kept on the device by address across
  sessions (`DiskPhotoCache`, `CachedPhotoLoader`) and drawn by `RemotePhotoView` through the loader the root puts
  in the environment; a picked picture is sized, cut and encoded as two JPEG files (`ImagePhotoPreparer`,
  `PhotoSpec`), sent through a ticket and two presigned PUTs (`PhotoSender`, `URLSessionPhotoUploader`) and made
  a stored photo by the feature's own write. Also the pages that take a picture (`PhotoLibraryPage`, `CameraPage`,
  `PhotoCropScreen`), `PhotoViewer`, the mock world's bucket (`MockPhotoStore`) and `ImageFile`, the one decode of
  a picture for a view, which moved here from the chat with `CameraPicker`. Children: Models, Interfaces,
  Implementations, Services, Views.
- Navigation: [`./Navigation/EGM.md`](./Navigation/EGM.md) - since 2026-12-18 with two children,
  [`./Navigation/Interfaces/EGM.md`](./Navigation/Interfaces/EGM.md) (`PlaceKeeping`, `StandingPlace`: who asked
  for a screen and what they were looking at, taken before a wait and held against what stands once it
  answers) and [`./Navigation/Implementations/EGM.md`](./Navigation/Implementations/EGM.md) (`ShellPlaceKeeper`
  over the identity and the shell's generation, tab, stack, pane and profile sheet; `NoPlace`, the fail-closed
  default, which opens nothing and logs it); `AppNavigation+Place.swift` holds what they read of the shell
  (`shownPath`, `showsCoachesRoot`) and `showCoachesRootUnlessShown(_:)`. Since 2026-12-19 `AppNavigation` also
  holds the Premium offer as the shell's one cover (`premiumOffer`, `AppNavigation+Premium.swift`:
  `offerPremium(_:)`, the one way up, which lets the profile sheet go first, `closePremiumOffer(showingProfile:)`,
  `premiumOfferDidDismiss()`), which `lowerShellSheets()` lowers with the shell's sheets and under which a place
  no longer stands (`ShellPlaceKeeper.stand()`).
  `AppNavigation`: the selected tab, the Home and Chats
  paths (and, bound by their roots for the tab bar's fade, Explore's and, since 2026-12-06, the Coaches stack's,
  with the pane the Coaches root shows and, since 2026-12-07, the landing on that root from elsewhere,
  `showCoaches(_:)`, which starts a new stack when pages were pushed and keeps the tab bar whole until the root
  is scrolled; a pane of that root opens a page over itself through `pushOnCoaches(_:)`, and in a build without
  the tab, `shows(_:)`, a landing moves nothing), the conversation the Chats split view shows; whatever shows a
  screen under or beside the shell's own sheets lowers the profile sheet and the review of a session together
  (`lowerShellSheets()`, 2026-12-07); a sign-out resets every
  per-user path, and one asked for
  inside the app first lowers the profile sheet and covers the shell with the landing (`leaveShell()`,
  `isLeavingShell`; 2026-12-04), so the session ends out of sight and nothing reaches the shell meanwhile.
  `InviteLinkRouter`
  (2026-12-02): the group chat invite link the app was opened with, kept behind the sign-in until its join sheet is
  done with it; a link it keeps lowers the shell's sheets. Since 2026-12-11 (Phase 2): `AssociatedLink`, what
  makes a URL one of the app's own links (`https` on the associated host, no port, no credentials; two hosts
  since 2026-12-13: a link is written on `iskra.red` and taken on `iskra.red` and `api.iskra.red`) and how one
  is spelled, shared by the group chat invite link and the link to a coach's page; and the conversation a
  session's page or a coach's page opens is pushed on the Coaches path (`pushOnCoaches(_:)`; in place by an
  item binding until then), so a landing on a page its conversation covers finds a path that moved on and lands
  anew, the page alone over its pane. Since 2026-12-12 (Phase 3): the page where a session's new time is
  picked is one more entry the session's page pushes on that path, and `popCoaches(from:)` takes it off again
  once its proposal went, only while the path is still the one that page stood on top of.
- Networking: [`./Networking/EGM.md`](./Networking/EGM.md) - the seam to Laurel: `APIClient` and
  `URLSessionAPIClient`, `APIRequest`, `APIFailureMapping.swift` (`BackendErrorCode` exhaustive, 401 to `sessionExpired`,
  429 to `rateLimited`; 82 codes since 2026-12-12, with `PROPOSAL_EXISTS`, `PROPOSAL_NOT_FOUND` and
  `BOOKING_NOT_ENDED` of Phase 3; 89 since Phase 4 of the same day, with `OFFER_HAS_PACKS`, `PACK_NOT_FOUND`,
  `PACK_NOT_PENDING`, `PACK_NOT_ACTIVE`, `PACK_EXHAUSTED`, `PACK_ID_REUSED` and `TOO_MANY_PACK_REQUESTS`; 78 on
  2026-12-07; since Phase 4 also `APIClient.sendIfServed(_:failingWith:)`, a read that answers `nil` for a 404
  whose body names no code the app knows and for a 405, `APIError.saysTheRouteIsMissing`: a route an older
  backend does not serve reads as nothing there), `LostRace` and `WriteGate` (one `TRY_AGAIN` repeat; a
  refusal the caller names as expected, `isExpected`, logs at warning and a fault at error, on `WriteGate` and,
  since 2026-12-07, on `CreateFlow`),
  `LostAnswer` (the read-back after a
  lost answer every write shares), `CreateFlow` (a create whose answer was lost is refetched under its client id, a
  reused id is updated), `ProgressDataTask`. Since 2026-12-22: 97 codes, with the five a photo earns;
  `send(_:failingWith:)` and `sendIfServed(_:failingWith:)` in `APIClient+Failing.swift`; `PresignedPut`, the one
  PUT of a file to a presigned target, which chat attachments and photos share, with its `UploadTarget` in Models.
- Preferences: [`./Preferences/EGM.md`](./Preferences/EGM.md) - how a Profile choice (language, currency) survives a
  relaunch: `ChoiceStore`, `StoredChoice`, `UserDefaultsChoiceStore`, one string per choice.
- Push: [`./Push/EGM.md`](./Push/EGM.md) - `PushCoordinator` keeps Laurel's device registry in step with this device,
  asks for the permission after the user committed to a game, opens the event or match behind a tapped reminder
  and, since 2026-12-07, the pane of a booking behind a tapped booking notification (two more kinds a device may
  mute, `booking_update` and `booking_reminder`; in a build without the coaches feature the payload reader makes
  no booking tap and Settings offers no switch for the two) and, since 2026-12-12 (Phase 4), the pane of a pack
  of sessions behind a notification about one (`PushTap.pack`: it goes out under `booking_update` and names a
  `packId` and no `bookingId`; the opener is `PackNoticeOpening`), unregisters before a sign-out; failures are
  logged, never shown. Since 2026-12-25 every session's end also tells the system to deliver nothing more and
  removes what it delivered, and a removal that did not land is owed (`OwedDeviceRemoval`) until that account's
  next session on the phone pays it or its token is registered again.
- Realtime: [`./Realtime/EGM.md`](./Realtime/EGM.md) - `RealtimeSessionController`, the one realtime connection of a
  signed-in foregrounded app: subscribes the user's channel plus the open room and recent groups, applies envelopes
  to the chat room cache and the stores, renews before token expiry, backs off on failures, follows channel epochs and
  recovers over REST what the socket missed; as `RoomEnding` it also ends a room the caller left or deleted on this
  device everywhere at once (2026-12-01). Since 2026-12-12 (Phase 4) someone else's row about a session or a
  pack of sessions (`MessageKind.isCoachingNote`) that arrives for a room that is not open also records a change
  on the coach-changes counter the root hands it (`coachChanges`), so the coaches' lists and the packs read
  again; of a pack request taken back that row was the only word that arrived until 2026-12-13, since when the
  backend files a `pack_cancelled` notice too, and since when a row nobody posted (a request that lapsed,
  `ChatMessage.isUnprompted`) is unread and records the change in the caller's own name as well.
- Statistics: [`./Statistics/EGM.md`](./Statistics/EGM.md) - usage statistics buffered on the device and posted in
  batches (`InteractionRecorder`, `RemoteInteractionRecorder`, `NoOpInteractionRecorder`); ids, types and flags only,
  never a guest.
- System: [`./System/EGM.md`](./System/EGM.md) - the `Pasteboard` seam, the calendar editor seam
  (`CalendarEditing`, `CalendarDraft`; 2026-12-11), `Calendar.nextFullHour(after:)`,
  `FileManager.removeItemIfPresent(at:)`, and `TimeInterval.minute` (2026-12-06), `.hour` and `.day`; since
  2026-12-22 `LRUFiles`, the file work of a cache directory whose least recently used files go first, shared by
  the attachment cache and the photo cache.
- UI: [`./UI/EGM.md`](./UI/EGM.md) - the shared SwiftUI layer: Components (`ContentScreen`, the button, chip and field
  modifiers, cards, rows, `EmptyStateView`, the shared `errorPopup`, `DraftScreen` and `DraftSheet`, and, since
  2026-12-11 (Phase 2), `LinkShareCard` and `QRCodeView`, a link to hand out on a card and as a QR code, and,
  since 2026-12-12 (Phase 3), `ShowMoreControls`, the two buttons under a folded section, over Layout's
  `ListFold`), Layout
  (`LayoutMode`, `UsableWidth`, `FlowArrangement`, `HoneycombArrangement`, grids, `readableColumn`, `lilyFormSheet`,
  tab-bar hiding, and since 2026-12-07 `WindowPresentationProbe` and `restsOnItsEnd(marker:)` over the pure
  `ScrollEnd`, a list that opens on its end and stays there), Effects (the `nonisolated` aurora and grain
  arithmetic, `LaunchAnimations`, `TouchDownGesture`,
  a finger heard as it lands, behind the text buttons' press; 2026-12-04, and `BottomEdgeFade`, the mask a list
  fades into its pinned bar with; 2026-12-07), Theme (`LilyTheme`)
  and Interfaces (`DraftSubmitting` and, since 2026-12-07, `PresentationProbing`: whether something is presented
  over the app's root; since 2026-12-13 `SharePresenting` and `ShareStage`, the system's share sheet put up by
  the app itself) and, since 2026-12-13, Implementations (`SharePresenter` over `WindowShareStage`). The same
  day Components gained a card that is one button with controls of its own (`OpenableCard`), the card buttons
  (`lilyCardButton(_:)`, `lilyCardIconButton()`), the outlined status mark, `FoldHeading`,
  `ActiveFilterSection` (in the place of `FilterLineBar`), the one type picker (`TypeBubblePicker`,
  `FoldedTypePicker`) and `ShareButton`, and Layout `cardsSettle(on:)`. Since 2026-12-22 a person's circle draws
  their photo over the initials (`AvatarCircle(photo:)`, and by place in `AvatarStack` and `PeopleSummaryRow`),
  Components has `ProgressLine` (an upload's share as a line that fills) and `StackedLabelStyle`, and the aurora
  has two layouts (`AuroraLayout`: the landing's, and one glow from the top for content screens, which
  `ContentScreen` draws).
- Validation: [`./Validation/EGM.md`](./Validation/EGM.md) - client-side checks mirroring the backend's refusals:
  `CredentialsValidator`, `String.wireLength` (UTF-16 units like Java's `String.length()`), `String.codePointCount` and
  `prefix(codePoints:)` (the display name's measure), `Collection.first(of:)`, and, since 2026-12-11 (Phase 2),
  `String.matchesWhole(_:)` (a regular expression that must cover the whole text, how a link's token and a
  coach's id are judged), and, since 2026-12-23, `InstantWindow` (the span around now an instant sent for a
  game, a tournament or a match may lie in: the backend's, and the narrower one the forms keep to).
