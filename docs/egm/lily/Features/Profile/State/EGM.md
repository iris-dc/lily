# Profile State

Source: `lily/Features/Profile/State/`

## Overview

`ProfileStore`, the one source of the caller's backend profile (`GET /api/profile`): the name other players see, the
bio and the interests, loaded once per signed-in session (when Profile opens, or by the interests prompt, which
reads only for an account that registered on this device, 2026-12-02: the check a registration on the landing
starts, and the read `InterestsPrompt.refresh()` starts beside the shell's sync while a first-frame interests page
is up and the profile is not loaded; an account that existed costs no read there), replaced by the answer of a
rename, a bio write or an interests write and
cleared with the session. The
last profile shown is kept in the `ListSnapshotStore` and is the first frame of the next launch, a hint the load still
runs over. A failed load is logged, never shown, since the header draws a placeholder and the editors work without the
read. The store is built by the composition root (`lily/App/AppDependencies.swift`) and registered as a
`SessionObserver`. It is also the app's `DisplayNaming` ([Interfaces](../Interfaces/EGM.md)): the coach screens
fill their name field from `chosenName`, write the name through `rename(to:)`, and tell the store through
`noteNameIsUnset()` when the backend answered that the account is still under its default name; a rename that
landed is announced through `onRenamed`, which the composition root points at the caller's own coach, and only
while the caller who renamed is still the caller.

## Interface

- `@Observable final class ProfileStore: SessionObserver, DisplayNaming`
  `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`:
  `init(repository: any ProfileRepository, identity: any IdentityProvider, snapshots: any ListSnapshotStore, logger: any Logging)`;
  `private(set) var profile: Profile?`, `displayName: String?`, `bio: String?`, `interests: [EventType]?`,
  `isLoaded: Bool`, `isDefaultName: Bool`, `chosenName: String?` (the name the caller chose; `nil` while it is the
  backend's default, or while the profile is unknown), `isLoading: Bool`;
  `@ObservationIgnored var onRenamed: (@MainActor () -> Void)?` (told once a rename landed for the caller who
  asked for it; `nil` until someone sets it);
  `loadIfNeeded() async`, `@discardableResult rename(to:) async throws -> Profile`, `noteNameIsUnset()`,
  `updateBio(to:) async throws -> Profile`,
  `updateInterests(to:) async throws -> Profile`, `sessionDidEnd()`; private `Write` (a write's log words),
  `write(_:landed:send:)`, `settled(_:despite:landed:)`, `keep(_:for:)`, `interestsWrites` (a `SlotGate(limit: 1)`,
  `lily/Core/Concurrency`).

## Invariants

- `init` starts from the snapshot of the current user, if any (`ListSnapshotKey(list: AppConfig.Lists.profileSnapshot,
  userID:)`), with `loadedUserID` nil, so the snapshot shows but never counts as loaded
  `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore.init]`.
- `loadIfNeeded` clears the store for a guest, reuses a profile loaded for the current user (one debug line), otherwise
  reads the user's snapshot when nothing shows yet and runs one load per user id through `SingleFlight`, so concurrent
  callers join one request `[lily/Features/Profile/State/ProfileStore.swift:loadIfNeeded]`.
- A load's answer and a write's both go through `keep(_:for:)`: the profile, `loadedUserID` and the snapshot
  `[lily/Features/Profile/State/ProfileStore.swift:keep]`.
- A load's answer is kept only while the same user is the caller (`IdentityProvider.isStillCaller`) and only if no
  write landed meanwhile: the write is the newer state, so the read's answer is dropped with a debug line
  `[lily/Features/Profile/State/ProfileStore.swift:performLoad]`.
- `rename(to:)`, `updateBio(to:)` and `updateInterests(to:)` are the three writes, all through
  `write(_:landed:send:)`: `AppError.sessionExpired`
  for a guest; the answer replaces the profile when the caller is still the same and is returned either way. A failure
  that leaves the outcome unknown (`.network`, or the route's fallback, `.profileUpdateFailed`, `.aboutUpdateFailed` or
  `.interestsUpdateFailed`, what a 5xx without a code maps to) is settled by reading the profile back, since Laurel
  commits before it answers: a read the write's `landed` closure accepts (the trimmed name; the bio as
  `text.nonBlankTrimmed`, so a clear reads back as no bio; the interests as the same set, whatever order the backend
  keeps them in, so the answer none lands as an empty answer and never as an absent one) is the
  answer and nothing is thrown; a refusal is never read back; a read that fails or shows another
  value rethrows the failure `[lily/Features/Profile/State/ProfileStore.swift:rename]`,
  `[lily/Features/Profile/State/ProfileStore.swift:updateBio]`,
  `[lily/Features/Profile/State/ProfileStore.swift:updateInterests]`,
  `[lily/Features/Profile/State/ProfileStore.swift:write]`, `[lily/Features/Profile/State/ProfileStore.swift:settled]`.
- `rename(to:)` calls `onRenamed` once the write has answered, whether by the backend's answer or by a lost
  answer read back as landed, and before it returns the profile; a rename that throws calls nothing. It calls
  it only while the caller is still the one who renamed (`identity.currentUserID` as it was read before the
  write): an answer that arrives for someone who signed out meanwhile tells nobody, since nothing of another
  caller's is stale, and is still returned. The store
  does not know who listens: what shows the caller under their name elsewhere (their coach) is stale from then
  on, and the composition root sets the closure to `MyCoachStore.markStale()`
  (`lily/App/AppDependencies+Coaches.swift:wireBookingNotices`). Its result is discardable, for a caller that
  wants the write and reads the name off the store `[lily/Features/Profile/State/ProfileStore.swift:rename]`,
  `[lily/Features/Profile/State/ProfileStore.swift:onRenamed]`.
- `noteNameIsUnset()` is for a name this device held while the backend holds the default again (the name was
  set back elsewhere). It does nothing for a guest, with no profile held, or while the name held is the default
  already; otherwise the profile becomes the same profile under `AppConfig.DisplayName.backendDefault` (user id,
  creation date, bio and interests kept) and is saved as the user's snapshot, so every screen that reads the
  name agrees. There is no read and no write to the backend, and `loadedUserID` is left as it was: a snapshot
  stays a snapshot, a loaded profile stays loaded
  `[lily/Features/Profile/State/ProfileStore.swift:noteNameIsUnset]`.
- Interests writes are serialised: `updateInterests(to:)` takes the one slot of `interestsWrites` before it sends and
  releases it when the write, its read-back included, is over, so one interests write is on the wire at a time, in
  the order they were asked for, and the last choice is the stored one (a Skip still out cannot land after the pick
  that followed it). A waiter cancelled before its turn throws `CancellationError` and sends nothing. The name and
  bio writes do not queue `[lily/Features/Profile/State/ProfileStore.swift:updateInterests]`,
  `[lily/Core/Concurrency/SlotGate.swift:SlotGate]`.
- `interests` is `profile?.interests`: `nil` until the account answered or while the profile is unknown, empty for
  the answer none. `isLoaded` is true only while the profile held is the backend's answer for the signed-in user
  (`loadedUserID` set and equal to `identity.currentUserID`, by a load or a write), never for the device's snapshot;
  the interests page raised after a registration on the landing is decided on it, the one on a later launch's
  first frame on the snapshot, beside the prompt's own pending flag; an account that existed is never asked,
  whatever either says (2026-12-02; `InterestsPrompt`, `lily/Features/Interests/State`)
  `[lily/Features/Profile/State/ProfileStore.swift:interests]`, `[lily/Features/Profile/State/ProfileStore.swift:isLoaded]`.
- `isDefaultName` is `profile?.displayName == AppConfig.DisplayName.backendDefault`; `chosenName` is `nil` while
  `isDefaultName` holds and `displayName` otherwise, so it is `nil` with no profile held as well and never
  answers the default; `sessionDidEnd` clears the profile
  and the user it was loaded for `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`,
  `[lily/Features/Profile/State/ProfileStore.swift:chosenName]`.

## Side Effects

- Network through `ProfileRepository`: `profile()` on a load and on the read-back after an unknown outcome,
  `updateDisplayName(_:)` on a rename, `updateBio(_:)` on a bio write, `updateInterests(_:)` on an interests write.
- `ListSnapshotStore.load` at init and at a load for a user whose profile is not shown, `save` with every kept profile
  and with the profile `noteNameIsUnset()` put under the default name;
  the sweep on sign-out is the store's own (`sessionDidEnd` clears memory only).
- `onRenamed`, when set, is called on the main actor after every rename that landed while the caller who asked
  for it is still signed in `[lily/Features/Profile/State/ProfileStore.swift:rename]`.
- Logging, ids only, never the text or the choice: `.auth` info for a loaded profile, an updated name ("Display name
  updated for user"), an updated bio ("Bio updated for user"), updated interests ("Interests updated for user") and a
  write that landed despite a failure ("Rename landed despite", "Bio update landed despite", "Interests update landed
  despite") and a name found unset ("Display name found unset for user", from `noteNameIsUnset()` when it changed
  the profile); `.auth` warning for a failed load and a read-back that failed; `.auth` debug for a cancelled
  load and a write that did not land; `.cache` debug for a reused profile, a dropped answer (two lines: `isStillCaller`'s
  "Profile answer for a previous caller dropped" and "Profile answer superseded by a write; dropped") and the clear on
  sign-out `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/ProfileStoreTests.swift`, `lilyTests/Profile/ProfileStoreBioTests.swift`,
  `lilyTests/Profile/ProfileStoreInterestsTests.swift`, `lilyTests/Profile/ProfileNameTests.swift`)
- The naming seam on the store itself, over `FakeProfileRepository`: `ProfileNameTests`
  (`lilyTests/Profile/ProfileNameTests.swift`): `theChosenNameIsNoneWhileUnknownOrTheDefault` (`chosenName` is
  `nil` before any answer and under the default name, and the name after a rename);
  `aRenameThatLandedTellsItsListenerOnceAndNobodyForAPreviousCaller` (`onRenamed` called once by a rename that
  landed, not by one that throws, and not when the answer arrives after the caller signed out);
  `aNameFoundUnsetPutsTheDefaultBackWithoutARead` (`noteNameIsUnset()` puts the default back with the bio kept
  and `isLoaded` still true, asks the repository nothing, saves the snapshot under the default, writes one
  info line with the user id and never the name, and does nothing more when called again);
  `aSnapshotFoundUnsetIsStillNotLoaded` (a corrected snapshot is still not loaded, so the load runs; a guest's
  store stays empty).
- The same seam as the composition root wires it, over
  the mock repositories (`lilyTests/Coaches/CoachNameTests.swift`, suite `MockCoachNameTests`):
  `theFlowNamesTheAccountAndListsTheCoachUnderIt` (`chosenName` is `nil` under the default name, and the name
  typed in the flow becomes the profile's through `rename(to:)`), `theMockCallerWhoIsACoachHasAName`
  (`chosenName` answers a name the account has), `aNameTheBackendNoLongerHoldsIsAskedForAgain`
  (`noteNameIsUnset()`: the store held a name the repository had set back, and reads the default after the
  refused save) and `aRenameOnProfileReachesTheOwnCoachStore` (`onRenamed` is wired and called once by a
  rename). No test holds that a rename settled by reading the profile back calls `onRenamed`.
