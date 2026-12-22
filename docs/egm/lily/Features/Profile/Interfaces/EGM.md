# Profile Interfaces

Source: `lily/Features/Profile/Interfaces/`

## Overview

The profile boundary towards the backend, what the two text editors' drafts share, and the caller's display name
as a screen outside Profile needs it. Identity stays with Cognito, so
`ProfileRepository` carries only what the backend keeps about the caller: the display name and bio it shows to others
and the sports they said they are into (the interests, which order their lists), read and written.
`ProfileFieldDraft` is the shape `ProfileFieldViewModel` ([ViewModels](../ViewModels/EGM.md)) needs of a draft.
`DisplayNaming` is the name's seam for the become-a-coach flow and the coach profile page, which list the caller
under it: what to fill the name field with, and the profile's one write of the name, so the profile, its snapshot
and whatever reads the name agree. The
implementations are in [Implementations](../Implementations/EGM.md), the wire types and drafts in
[Models](../Models/EGM.md), the one caller of the repository in [State](../State/EGM.md), which is also the one
conformer of `DisplayNaming`; its one consumer is `CoachProfileEditor`
(`lily/Features/Coaches/ViewModels/CoachProfileEditor.swift`).

Since 2026-12-13 the folder also holds `SessionHistoryReading`: the caller's finished coach sessions as the
Activity screen needs them (the owner's "We should also see past coach sessions in the Activity menu of the
user profile"; `docs/notes/profile-and-feedback.md`, same date). Its conformer is `SessionHistoryReader`
([Implementations](../Implementations/EGM.md)), its one consumer `ActivityViewModel`
([ViewModels](../ViewModels/EGM.md)), its row type `ActivitySession` ([Models](../Models/EGM.md)).

## Interface

- `protocol ProfileRepository` `[lily/Features/Profile/Interfaces/ProfileRepository.swift:ProfileRepository]`
  (main-actor isolated by the target's default): `func profile() async throws -> Profile` (`GET /api/profile`),
  `func updateDisplayName(_ name: String) async throws -> Profile` (`PUT /api/profile`, answering the name as the
  backend stored it: trimmed, cut to its cap), `func updateBio(_ bio: String) async throws -> Profile`
  (`PUT /api/profile` with the bio alone; a blank clears it; the answer carries it stripped and cut to its cap) and
  `func updateInterests(_ interests: [EventType]) async throws -> Profile` (`PUT /api/profile` with the interests
  alone, replacing the stored ones; an empty list is the answer "none"; the answer carries them as stored, each once
  in the backend's order). Since 2026-12-22 also the caller's photo:
  `func requestAvatarUpload(_ request: PhotoUploadRequest) async throws -> PhotoUploadTicket`
  (`POST /api/profile/avatar/uploads`: where to PUT a profile photo and its small copy),
  `func setAvatar(uploadID: String) async throws -> Profile` (`PUT /api/profile/avatar`: the uploaded photo
  becomes the caller's and the answer carries it) and `func removeAvatar() async throws -> Profile`
  (`DELETE /api/profile/avatar`; the answer carries no photo).
- `nonisolated protocol ProfileFieldDraft: Equatable, Sendable`
  `[lily/Features/Profile/Interfaces/ProfileFieldDraft.swift:ProfileFieldDraft]`: `associatedtype Issue: Equatable`,
  `init(text:)`, `var text: String { get set }`, `trimmedText` (what goes out), `issues: [Issue]`, `isValid`,
  `hint: String?`.
- `protocol DisplayNaming: AnyObject` `[lily/Features/Profile/Interfaces/DisplayNaming.swift:DisplayNaming]`
  (main-actor isolated by the target's default): `var chosenName: String? { get }` (the name the caller chose;
  `nil` while it is still the backend's default, or while the profile is unknown), `func loadIfNeeded() async`
  (loads the profile for the signed-in user unless it is loaded already),
  `@discardableResult func rename(to name: String) async throws -> Profile` (the one write of the name; throws
  what the backend refused, or a lost answer that could not be settled) and `func noteNameIsUnset()` (the backend
  answered that the account is still under its default name, `DISPLAY_NAME_REQUIRED`, so a name held here was
  stale: the profile says so too from now on, without a read).
- `protocol SessionHistoryReading: AnyObject, Observable` (2026-12-13)
  [`lily/Features/Profile/Interfaces/SessionHistoryReading.swift:SessionHistoryReading`], main-actor isolated:
  - `func sessions(now: Date) -> [ActivitySession]`: the confirmed sessions that have ended by `now` on both
    sides, the latest start first, as far back as the bookings list reaches
    (`AppConfig.Coaches.bookingsLookback`).
  - `func load() async throws`: reads what is stale behind the history.
  - `func open(_ session: ActivitySession) async`: shows the session's own page on the Coaches tab, over the
    pane of the side the caller was on.

## Invariants

- The backend creates the profile with its default name on first contact, so a read never finds nothing
  `[lily/Features/Profile/Interfaces/ProfileRepository.swift:ProfileRepository]`.
- The photo's writes are idempotent (2026-12-22): `setAvatar(uploadID:)` repeated with the same upload answers
  the profile as stored, and `removeAvatar()` repeated answers no photo again. The ticket is asked with the two
  sizes the device is about to upload, so the backend refuses a size before a byte moves; a ticket is not a
  photo, and nothing shows until `setAvatar` names the upload
  `[lily/Features/Profile/Interfaces/ProfileRepository.swift:ProfileRepository.setAvatar(uploadID:)]`,
  `[lily/Features/Profile/Interfaces/ProfileRepository.swift:ProfileRepository.removeAvatar()]`.
- `DisplayNaming` hands out no write of the name but the profile's own: a consumer fills its field from
  `chosenName`, which never answers the backend's default (`AppConfig.DisplayName.backendDefault`), and writes
  through `rename(to:)`; `noteNameIsUnset()` is not a write to the backend, only what the backend said about the
  name carried back to the profile
  `[lily/Features/Profile/Interfaces/DisplayNaming.swift:DisplayNaming]`.
- No guards beyond the declarations: the repository's four `async throws` requirements, a value protocol and the
  four requirements of `DisplayNaming`.
- `SessionHistoryReading` (2026-12-13). `sessions(now:)` is a read of what is held, no request: observable,
  so a section redraws when a list behind it changes. `load()` throws only what the screen must tell and
  nobody else will: a failed read of the sessions a coach gave, and `AppError.bookingsUnavailable` when a list
  has never answered for the caller (their bookings, or whether they are a coach), which is unread and no
  empty history. A failure of the caller's bookings beside a list that answered before is not thrown: it is
  told where the bookings are shown. The load after a thrown failure is the screen's retry and asks for the
  unread list again at once [`lily/Features/Profile/Interfaces/SessionHistoryReading.swift:SessionHistoryReading.load()`].

## Side Effects

- None: protocol declarations only.

## Verification

- Run: `./scripts/ci.sh unit`. `DisplayNaming`'s consumer is driven through a fake of it
  (`lilyTests/Support/CoachEditorDoubles.swift`) in `lilyTests/Coaches/CoachNameTests.swift` (`CoachNameTests`);
  the conformer's side is in [State](../State/EGM.md).
- `SessionHistoryReading` (2026-12-13) is pinned through its conformer
  (`lilyTests/Profile/SessionHistoryReaderTests.swift`, `SessionHistoryUnreadTests.swift`,
  `ActivitySessionsRetryTests.swift`) and scripted for the view model's suite by `FakeSessionHistory`
  (`lilyTests/Support/ActivityDoubles.swift`).
- The photo's three requirements (2026-12-22) are pinned through both conformers in
  `lilyTests/Profile/ProfilePhotoTests.swift` and scripted for the store's and the model's suites by
  `FakeProfileRepository` (`lilyTests/Support/ProfileDoubles.swift`: `ticketResult`, `ticketRequests`,
  `avatarUploadIDs`, `avatarRemovals`).
