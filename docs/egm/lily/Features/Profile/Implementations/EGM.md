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

## Interface

- `final class RemoteProfileRepository: ProfileRepository`
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:RemoteProfileRepository]`:
  `init(client: any APIClient)`; `profile()`, `updateDisplayName(_:)`, `updateBio(_:)`, `updateInterests(_:)`.
- `final class MockProfileRepository: ProfileRepository`
  `[lily/Features/Profile/Implementations/MockProfileRepository.swift:MockProfileRepository]`:
  `init(identity: any IdentityProvider, logger: any Logging, asksInterests: Bool = false,
  startingName: String = AppConfig.DisplayName.backendDefault, now: @escaping () -> Date = { .now })`;
  `profile()`, `updateDisplayName(_:)`, `updateBio(_:)`, `updateInterests(_:)`; private `store(_:)`, `normalized(_:)`,
  `normalizedBio(_:)`, `normalizedInterests(_:)`.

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
  `AppConfig.DisplayName.length.upperBound` code points); no word filter, since no mock has one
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

## Side Effects

- `GET /api/profile` decoding `Profile`, and `PUT /api/profile` with body `ProfileUpdateRequest { displayName }`,
  `{ bio }` or `{ interests }` (one field per request) decoding `Profile`
  `[lily/Features/Profile/Implementations/RemoteProfileRepository.swift:RemoteProfileRepository]`,
  `[lily/Config/AppConfig.swift:AppConfig.API.Paths.profile]`.
- Mock: debug logs under `.auth`, "Mock profile created for user <id>" and "Mock profile updated for user <id>" (ids
  only, never the text or the choice; one line per write of any field) `[lily/Features/Profile/Implementations/MockProfileRepository.swift:MockProfileRepository]`.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/RemoteProfileRepositoryTests.swift`,
  `lilyTests/Profile/MockProfileRepositoryTests.swift`). `startingName` has no test in those suites: the default
  is pinned by `MockProfileRepositoryTests.theFirstReadCreatesTheProfileWithTheDefaultName`, and a mock started
  under a name through the composition root by `MockCoachNameTests.theMockCallerWhoIsACoachHasAName`
  (`lilyTests/Coaches/CoachNameTests.swift`).
