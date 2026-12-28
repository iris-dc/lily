# GroupChats Models

Source: `lily/Features/GroupChats/Models/`

## Overview

The values a group chat's writes are made of: `GroupChatDraft` (what the compose sheet fills in: a client-chosen id,
the name and the picked people, with the on-device rules that say whether it may be sent) and the three request
bodies `CreateGroupChatPayload`, `AddGroupChatMembersPayload` and `RenameGroupChatPayload`. The chat itself is a
`SportGroup` of kind `group_chat` and the people offered are `InviteCandidate`s, both in
[Groups Models](../../Groups/Models/EGM.md). All four types are `nonisolated`, `Equatable` and `Sendable`; the
bodies keep the backend's key names. Invite links (2026-12-02) add `GroupChatInviteLink` (a link the app was opened
with, parsed to its token), `GroupChatInvitePreview` (what a link leads to), the token body
`GroupChatInviteTokenPayload` and the link answer `GroupChatInviteLinkAnswer`. Since 2026-12-11 (Phase 2) the
link shares two rules with the link to a coach's page (`lily/Features/Coaches/Models/CoachShareLink.swift`):
what makes a URL one of the app's own and how one is spelled (`AssociatedLink`,
[Navigation](../../../Core/Navigation/EGM.md)) and the whole-text match its token is judged by
(`String.matchesWhole(_:)`, [Validation](../../../Core/Validation/EGM.md)); the path, the fragment and the
token's pattern stay its own.

## Interface

- `GroupChatDraft: Equatable, Sendable` `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft]`:
  `let clientId: String`, `var name`, `var memberIDs: [String]` (the picked people in the order they were picked,
  never the caller); `init(clientId: = UUID().uuidString.lowercased(), name: = "", memberIDs: = [])`; `trimmedName`
  (`name.trimmed`), `issues: [Issue]`, `isValid`, `static func nameIssues(of name: String) -> [Issue]`.
- `GroupChatDraft.Issue: CaseIterable, Hashable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.Issue]`: `nameTooShort`, `nameTooLong`,
  `tooFewPeople`, `tooManyPeople`; its copy is `AppBranding.GroupChats.hint(for:)`
  `[lily/Config/AppBranding+GroupChats.swift:AppBranding.GroupChats.hint(for:)]`.
- `CreateGroupChatPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload]`: `clientChatId`, `name`,
  `memberIds`; `init(draft: GroupChatDraft)`; the body of `POST /api/group-chats`.
- `AddGroupChatMembersPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:AddGroupChatMembersPayload]`: `userIds`; the body of
  `POST /api/group-chats/{id}/members`.
- `RenameGroupChatPayload: Encodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:RenameGroupChatPayload]`: `name`; the body of
  `PUT /api/group-chats/{id}`.
- `GroupChatInviteLink: Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible`
  `[lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink]` (2026-12-02): `let token: String`;
  `init?(url: URL)`; `static func url(carrying token: String) -> URL?` (the link as the backend spells one; on
  `AppConfig.AssociatedLinks.host`, the site's, since 2026-12-13, when `static func handedOut(_ url: URL) -> URL`
  joined it);
  `static func isToken(_ text: String) -> Bool`; `description` and `debugDescription` without the token.
- `GroupChatInvitePreview: Decodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatInvitePreview.swift:GroupChatInvitePreview]` (2026-12-02): `chatId`,
  `name`, `memberCount`, `maxMembers`, `isMember`; computed `isFull`, `isClosedToCaller`, `caption`.
- `GroupChatInviteTokenPayload: Encodable, Equatable, Sendable, CustomStringConvertible`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:GroupChatInviteTokenPayload]`: `token`; the body of
  `POST /api/group-chats/invite-links/preview` and `/join`.
- `GroupChatInviteLinkAnswer: Decodable, Equatable, Sendable`
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:GroupChatInviteLinkAnswer]`: `url: URL`; the answer of
  `POST /api/group-chats/{id}/invite-link` and of its `/reset`.
- **2026-12-13.** `static func handedOut(_ url: URL) -> URL`
  [`lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.handedOut(_:)`]: `url` as the app hands it out,
  the same token on `AppConfig.AssociatedLinks.host` whichever accepted host the backend spelled it on.

## Invariants

- `clientId` is chosen once per draft, lower-case, and travels as `clientChatId` with every attempt: the backend
  uses it as the chat's id, so a create repeated after a lost answer finds its chat instead of making a second one
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.clientId]`,
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload.init(draft:)]`.
- `nameIssues(of:)` measures the trimmed name in UTF-16 units (`wireLength`) against `AppConfig.Groups.nameLength`
  (3...60): `[.nameTooShort]` below it, `[.nameTooLong]` above it, `[]` inside; never both. A rename judges only
  these `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.nameIssues(of:)]`,
  `[lily/Config/AppConfig+Groups.swift:AppConfig.Groups.nameLength]`.
- `issues` is the name's issue first, then `.tooFewPeople` when fewer than
  `AppConfig.GroupChats.pickedRange.lowerBound` (2) people are picked and `.tooManyPeople` when more than its
  `upperBound` (49); `isValid` is `issues.isEmpty`. Duplicate ids and the caller's own id are not judged here, and
  the reserved names and the link rule stay the backend's
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.issues]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.GroupChats.pickedRange]`.
- `CreateGroupChatPayload.init(draft:)` sends `draft.trimmedName` and `draft.memberIDs` in their picked order
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload.init(draft:)]`.
- Every type is `nonisolated`; the three bodies are encode-only and `let`-only
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:CreateGroupChatPayload]`.
- A URL is an invite link only as `https://<AppConfig.AssociatedLinks.host>/join#<token>`: the scheme and the host
  compared without case (`https`, `api.iskra.red`; since 2026-12-13 either host of
  `AppConfig.AssociatedLinks.acceptedHosts`, `iskra.red` or `api.iskra.red`), the host as written (`encodedHost`, so `api%2Eiskra.red` is
  refused), no port, user or password, the path exactly `AppConfig.InviteLinks.path` as written
  (`percentEncodedPath`, so `/%6Aoin`, `/Join` and `/join/` are refused), and the fragment as written
  (`percentEncodedFragment`) a token; anything else is `nil`. A query is let through and never read: the
  association file's `/join` matches whatever query follows, so a link something decorated on its way
  (`/join?utm=x#<token>`) still reaches the app and is a link, while a token carried in the query alone is none.
  Since 2026-12-11 (Phase 2) the scheme, the host, the port and the credentials are judged by
  `AssociatedLink.parts(of:)`, the rule every link of the app's shares, over `AppConfig.AssociatedLinks.scheme`
  and `host`; until then the initializer compared them itself, with `AppConfig.InviteLinks.scheme` and `host`,
  which are gone. The path and the fragment are still judged here, and `AppConfig.InviteLinks` keeps `path`,
  `tokenPattern` and `redacted`
  `[lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.init(url:)]`,
  `[lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.parts(of:)]`,
  `[lily/Config/AppConfig+AssociatedLinks.swift:AppConfig.AssociatedLinks]`,
  `[lily/Config/AppConfig+GroupChats.swift:AppConfig.InviteLinks]`.
- `url(carrying:)` spells the link of a token as the backend does, `https://api.iskra.red/join#<token>`
  (`https://iskra.red/join#<token>` since 2026-12-13, which the backend does not yet spell: see `handedOut`
  under that date at the end of this section): since
  2026-12-11 (Phase 2) it is `AssociatedLink.url(path: AppConfig.InviteLinks.path, fragment: token)`, the same
  link as before from the shared speller. It does not judge what it is given; the link it spells from a token
  (`isToken`), `init(url:)` reads back
  `[lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.url(carrying:)]`,
  `[lily/Core/Navigation/AssociatedLink.swift:AssociatedLink.url(path:fragment:)]`.
- `isToken(_:)` is true only when the whole text matches `AppConfig.InviteLinks.tokenPattern`
  (`^[A-Za-z0-9_-]{22}$`): the matched range must be the whole string, so a trailing line break does not pass.
  Since 2026-12-11 (Phase 2) that comparison is `String.matchesWhole(_:)`'s
  `[lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.isToken(_:)]`,
  `[lily/Core/Validation/String+WholeMatch.swift:String.matchesWhole(_:)]`.
- The token is a secret: `GroupChatInviteLink` and `GroupChatInviteTokenPayload` print
  `AppConfig.InviteLinks.redacted` in its place (`"\(link)"`, `String(describing:)`, `String(reflecting:)`); the
  encoded body alone carries it `[lily/Features/GroupChats/Models/GroupChatInviteLink.swift:description]`,
  `[lily/Features/GroupChats/Models/GroupChatPayloads.swift:GroupChatInviteTokenPayload.description]`.
- `GroupChatInvitePreview.isFull` is `memberCount >= maxMembers`; `isClosedToCaller` is `isFull && !isMember` (a
  member opens a full chat all the same); `caption` is "Group chat · N members", the Chats row's
  `[lily/Features/GroupChats/Models/GroupChatInvitePreview.swift:GroupChatInvitePreview.isClosedToCaller]`.
- **2026-12-13, one token is one link.** A link is taken on any host of
  `AppConfig.AssociatedLinks.acceptedHosts` (`AssociatedLink.parts(of:)`), with the same path and fragment
  rules, and only the token is kept: two links that carry one token are equal and hash alike whichever host
  each came on, so the router keeps the join sheet that stands when the same link arrives on the other host
  [`lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.init(url:)`].
- **2026-12-13, `handedOut`.** `GroupChatInviteLink(url: url).flatMap { Self.url(carrying: $0.token) } ?? url`:
  an invite link on either accepted host becomes the link of the same token on the site's host; a URL that is
  no invite link is returned as it came, never dropped or rewritten. The backend still answers invite links
  on `api.iskra.red` this round, and what the app shows, copies and shares is the `iskra.red` spelling, so a
  link that does not open the app lands on the site's page. A link already on the site's host is handed out
  unchanged. The token never leaves the URL: nothing here logs or prints it
  [`lily/Features/GroupChats/Models/GroupChatInviteLink.swift:GroupChatInviteLink.handedOut(_:)`].

## Side Effects

- None beyond `GroupChatDraft.init` generating a `UUID()` when no id is given
  `[lily/Features/GroupChats/Models/GroupChatDraft.swift:GroupChatDraft.init]`: value types.

## Verification

- Run: `./scripts/ci.sh unit` (`lilyTests/GroupChats/GroupChatModelsTests.swift`:
  `aDraftNeedsANameAndTwoToFortyNinePeople`, `aNewDraftCarriesALowerCaseClientId`,
  `theCreatePayloadCarriesTheIdTheTrimmedNameAndThePeople` and `everyDraftIssueHasAHint` pin the draft and the create
  body; the same suite pins the kind, the caption and `GroupAccess.groupChat`, which live in Groups Models).
- Invite links: `lilyTests/GroupChats/GroupChatInviteLinkTests.swift` (`theOneShapeIsALinkAndItsFragmentIsTheToken`,
  `aQueryIsLetThroughAndNeverRead`, `anythingElseIsNoLink` over 31 rejected URLs, three percent-encoded hosts among
  them, `aTokenIsTwentyTwoBase64URLCharactersAndNothingMore`,
  `aLinkAndItsBodyPrintWithoutTheToken`, `thePreviewAndTheLinkDecodeLaurelsSamples`, and
  `theHostIsTheProductionAPIs`, which since 2026-12-11 (Phase 2) reads the host from
  `AppConfig.AssociatedLinks` and the path from `AppConfig.InviteLinks`). The shared halves have suites of
  their own: `lilyTests/Navigation/AssociatedLinkTests.swift` and `lilyTests/Validation/WholeMatchTests.swift`.
- **2026-12-13.** `lilyTests/GroupChats/GroupChatInviteLinkTests.swift`:
  `theOneShapeIsALinkAndItsFragmentIsTheToken(host:)` and `aQueryIsLetThroughAndNeverRead(host:)` over both
  hosts, `theAppSpellsALinkOnTheSitesHostAndOneTokenIsOneLink`,
  `theLinksAreWrittenOnTheSiteAndTheAPIsHostIsStillOpened` (was `theHostIsTheProductionAPIs`) and
  `thePreviewAndTheLinkDecodeLaurelsSamples`, which hands out Laurel's sample (`ContractSamples.groupChatInviteLink`,
  byte for byte on the API's host) on the site's host and the moved sample (`groupChatInviteLinkOnTheSite`) as
  it came. `lilyTests/Navigation/LinkHostsRoutingTests.swift` for the router on both hosts.
