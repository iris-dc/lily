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
`SessionObserver`.

## Interface

- `@Observable final class ProfileStore: SessionObserver` `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`:
  `init(repository: any ProfileRepository, identity: any IdentityProvider, snapshots: any ListSnapshotStore, logger: any Logging)`;
  `private(set) var profile: Profile?`, `displayName: String?`, `bio: String?`, `interests: [EventType]?`,
  `isLoaded: Bool`, `isDefaultName: Bool`, `isLoading: Bool`;
  `loadIfNeeded() async`, `rename(to:) async throws -> Profile`, `updateBio(to:) async throws -> Profile`,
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
- `isDefaultName` is `profile?.displayName == AppConfig.DisplayName.backendDefault`; `sessionDidEnd` clears the profile
  and the user it was loaded for `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`.

## Side Effects

- Network through `ProfileRepository`: `profile()` on a load and on the read-back after an unknown outcome,
  `updateDisplayName(_:)` on a rename, `updateBio(_:)` on a bio write, `updateInterests(_:)` on an interests write.
- `ListSnapshotStore.load` at init and at a load for a user whose profile is not shown, `save` with every kept profile;
  the sweep on sign-out is the store's own (`sessionDidEnd` clears memory only).
- Logging, ids only, never the text or the choice: `.auth` info for a loaded profile, an updated name ("Display name
  updated for user"), an updated bio ("Bio updated for user"), updated interests ("Interests updated for user") and a
  write that landed despite a failure ("Rename landed despite", "Bio update landed despite", "Interests update landed
  despite"); `.auth` warning for a failed load and a read-back that failed; `.auth` debug for a cancelled
  load and a write that did not land; `.cache` debug for a reused profile, a dropped answer (two lines: `isStillCaller`'s
  "Profile answer for a previous caller dropped" and "Profile answer superseded by a write; dropped") and the clear on
  sign-out `[lily/Features/Profile/State/ProfileStore.swift:ProfileStore]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/ProfileStoreTests.swift`, `lilyTests/Profile/ProfileStoreBioTests.swift`,
  `lilyTests/Profile/ProfileStoreInterestsTests.swift`)
