# Profile Models

Source: `lily/Features/Profile/Models/`

## Overview

The backend's `Profile` and the body of a profile update, as `nonisolated` `Codable` values with the backend's key
names, and the two drafts, `DisplayNameDraft` and `AboutDraft`: a text as typed with its validation against
`AppConfig.DisplayName` or `AppConfig.About`, measured in code points as Laurel measures it, so a text that passes here
is stored as typed, never cut. Both drafts conform to `ProfileFieldDraft` ([Interfaces](../Interfaces/EGM.md)).
`ProfileDestinations` holds the profile sheet's own push values, and `LegalDocument` names the two legal documents
read in the app (2026-12-03).

## Interface

- `Profile: Codable, Hashable, Sendable` `[lily/Features/Profile/Models/Profile.swift:Profile]`: `userId`,
  `displayName`, `createdAt: Date`, `bio: String?` (absent until written), `interests: [EventType]?` (the sports the
  user said they are into: absent until the account answered, empty when the answer was none);
  `init(userId:displayName:createdAt:bio: = nil, interests: = nil)`.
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
- `DisplayNameDraft: ProfileFieldDraft` `[lily/Features/Profile/Models/DisplayNameDraft.swift:DisplayNameDraft]`:
  `var text` (`init(text: = "")`), `trimmedText`, `issues: [Issue]`, `isValid`, `hint: String?`; nested
  `Issue: Equatable, Sendable` with `nameMissing`, `nameTooLong`.
- `AboutDraft: ProfileFieldDraft` `[lily/Features/Profile/Models/AboutDraft.swift:AboutDraft]`: the same members;
  nested `Issue` with `tooLong` alone.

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

## Side Effects

- The drafts' `hint`s read copy through `AppBranding` (`localized(_:)`). Nothing else: value types.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/Profile/DisplayNameDraftTests.swift`, `lilyTests/Profile/AboutDraftTests.swift`;
  `RemoteProfileRepositoryTests` pins the request's JSON, the interests alone and the empty list included, and how
  the contract's profile decodes its interests: absent, empty, and with a type this build does not know)
