# Groups Models

Source: `lily/Features/Groups/Models/`

## Overview

Twenty-eight files of `nonisolated` value types, no logic that reaches outside the process. Three families: the wire
types decoded from Laurel's group, member, account, invite and moderation answers (`SportGroup`, `GroupMember`,
`GroupMembership`, `MembershipChange`, `Account`, `DeletionPlan`, `SentInvite`, `InviteCandidate`,
`ReportReceipt`, `BlockedUsers`, `UnbanReceipt`) and the request bodies that mirror the backend's DTOs key for key
(`CreateGroupPayload`, `UpdateGroupPayload`, `RoleChangePayload`, `SendInvitePayload`,
`ReportPayload`); the on-device rules the screens and their tests share (`GroupDraft` validation, `GroupAccess`,
`GroupDetailSection`, and since 2026-12-01 `CandidateListContent`, the states of a people sheet's list); and small
values for navigation and dialogs (`GroupScope`, `GroupConfirmation`,
`GroupDetailContext`, `GroupInfoDestination`, `DiscoverGroupsDestination`, `InviteTarget`, `ReportTarget`,
`RoomSubscription`, `EventGroupRef`, `Counterpart`). The repositories that move these over the wire are in
[Implementations](../Implementations/EGM.md); the protocols are in [Interfaces](../Interfaces/EGM.md).

## Interface

- `SportGroup: Identifiable, Hashable, Codable, Sendable` (the backend's `Group`; named so it does not shadow SwiftUI's
  `Group`): `id`, `name`, `description?`, `visibility: GroupVisibility`, `type: EventType?`, `ownerName`,
  `memberCount`, `maxMembers`, `channelEpoch`, `membersCanCreateEvents`, `membersCanInvite`, `lastMessageId?`,
  `lastMessageAt?`, `createdAt`, `deletedAt?`, `membership: GroupMembership?`, `kind: GroupKind`,
  `counterpart: Counterpart?`, `location: EventLocation?`. Computed: `isFull`, `isDirect`, `isTournamentRoom`, `isEventRoom` (2026-11-15),
  `isGroupChat` (2026-12-01: `kind == .groupChat`, a chat its creator named and put people into, whose detail is the
  chat's info screen), `isCommunity`, `isDeleted`, `isPublic`, `isMember`, `role: MemberRole?`, `hasUnread`,
  `lastActivityAt`,
  `ref: EventGroupRef`; `static mineOrder(_:_:)`, `isActive(on:calendar:)`, `distance(from:)`; copy builders
  `updatingMembership(_:memberCount:channelEpoch:)`, `dropping(_:)`, `keepingMembership(of:)`, `renamed(to:)` (the
  same room under another name, a group chat's rename; 2026-12-01), `updating(with:)`,
  `markingDeleted(at:)`, `noting(_:) -> SportGroup?`, `keepingLaterLastMessage(of:)`
  [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup`].
- `SportGroup` captions: `caption(suffix:)`, `placeCaption(distance:) -> String?`, `avatarSymbol: String?` (the
  trophy for a tournament room, the calendar for an event room, whose caption leads "Event · N players"; 2026-11-15;
  the bubbles, `DesignTokens.Symbols.groupChat`, for a group chat, whose caption reads "Group chat · N members";
  2026-12-01)
  [`lily/Features/Groups/Models/SportGroup+Caption.swift`:`SportGroup.caption`].
- `GroupKind: WireNamedKind` with `group`, `direct`, `tournament`, `event` (2026-11-15), `groupChat` (`group_chat`,
  2026-12-01), `unknown(String)`; `known`, `wireName`;
  `init(wireName:)` and `isUnknown` are `WireNamedKind`'s defaults [`lily/Features/Groups/Models/GroupKind.swift`:`GroupKind`].
- `GroupVisibility: String` (`public`, `private`; `displayName`, `symbolName`)
  [`lily/Features/Groups/Models/GroupVisibility.swift`:`GroupVisibility`]; `GroupScope` (`mine`,
  `discover(query: String?, type: EventType?)`; `wireName`, `searchPrefix: String?`)
  [`lily/Features/Groups/Models/GroupScope.swift`:`GroupScope`]; `MemberRole: String` (`owner`, `admin`, `member`,
  `banned`; `isAdmin`, `displayName`; strict on purpose, like `GroupVisibility`: a permission ladder on both sides
  that the app also writes, and Laurel refuses an unknown name, so a new rung is a wire-version change) and
  `RoleChangePayload { role }` [`lily/Features/Groups/Models/MemberRole.swift`:`MemberRole`].
- Roster and membership: `GroupMember { userId, displayName, role, joinedAt }` (since 2026-12-22 also
  `var avatar: RemotePhoto?`, their photo, absent for someone without one) with `id == userId` and
  `withRole(_:)`, `UnbanReceipt { unbanned }` [`lily/Features/Groups/Models/GroupMember.swift`:`GroupMember`];
  `GroupMembership { role, joinedAt, lastReadMessageId?, hasUnread }`
  [`lily/Features/Groups/Models/GroupMembership.swift`:`GroupMembership`]; `MembershipChange { groupId, change: Kind,
  role?, channelEpoch }` with `Kind: WireNamedKind` = `joined`, `left`, `removed`, `roleChanged` (`role_changed`),
  `unknown(String)` (`known`, `wireName`) and `endsMembership`
  [`lily/Features/Groups/Models/MembershipChange.swift`:`MembershipChange`]; `RoomSubscription { groupID, epoch }`
  with `init(group:)` [`lily/Features/Groups/Models/RoomSubscription.swift`:`RoomSubscription`].
- `GroupDraft: Equatable, Sendable, PlacePickingDraft`: `clientId` (let), `name`, `description`, `visibility`
  (default `.public`), `type`, `membersCanCreateEvents`, `membersCanInvite`, `locationName`, `locationDetail`
  (2026-11-12), `coordinate: Coordinate?`, and the shared place bookkeeping `spotPickedOnMap`/`suggestedName` with
  `placeSuggestionQuery`, `apply(_:)`, `pickSpot(_:)`, `placeChosen` and `composedLocationName` through `PlacePickingDraft`
  (`lily/Features/Events/Models/PlacePickingDraft.swift`; slice 3 of the creation-wizard plan, 2026-11-11);
  `init(clientId:)`, `init(editing: SportGroup)` (starts spot-picked: an edited name alone must not move the group);
  `enum Issue: CaseIterable` (`nameTooShort`, `nameTooLong`, `descriptionTooLong`,
  `locationNameMissing`, `locationNameTooLong`, `coordinateMissing`, `placeNotChosen` — round 5, 2026-11-12);
  `trimmedName`, `trimmedLocationName`,
  `trimmedDescription: String?`, `issues: [Issue]`, `isValid`, `location: EventLocation?`,
  `makeGroup(ownerName:now:) -> SportGroup` [`lily/Features/Groups/Models/GroupDraft.swift`:`GroupDraft`].
- Request bodies: `CreateGroupPayload(draft:)` { `clientGroupId`, `name`, `description?`, `visibility`, `type?`,
  `membersCanCreateEvents`, `membersCanInvite`, `location: CreateEventPayload.Location?` }
  [`lily/Features/Groups/Models/CreateGroupPayload.swift`:`CreateGroupPayload`]; `UpdateGroupPayload(draft:)` (the same
  set without `clientGroupId` and `visibility`) [`lily/Features/Groups/Models/UpdateGroupPayload.swift`:`UpdateGroupPayload`];
  `SendInvitePayload { userId }` [`lily/Features/Groups/Models/SentInvite.swift`:`SendInvitePayload`];
  `ReportPayload(target:reason:comment:)` { `targetType`, `targetId`, `groupId?`, `reason`, `comment?` }
  [`lily/Features/Groups/Models/Report.swift`:`ReportPayload`].
- `Account` (the answer of `GET /api/me`): `userId`, `isOperator`, `termsVersion`, `acceptedTermsVersion?`,
  `realtimeEndpoint: URL?`, `attachmentsEnabled`, and since 2026-12-22 `photosEnabled` (whether the backend takes
  profile photos and coach photos; `init(... attachmentsEnabled: Bool = false, photosEnabled: Bool = false)`); the
  two terms fields stay decoded and ignored (2026-11-08:
  agreement is by use, stamped by the backend at creation) [`lily/Features/Groups/Models/Account.swift`:`Account`].
- `DeletionPlan` (the answer of `GET /api/me/deletion-plan`, the account-deletion contract §2): exactly five advisory
  `Int` counts — `groupsTransferring`, `groupsDeleted`, `eventsCancelled`, `entriesWithdrawn`, `tournamentsCancelled` —
  for the delete flow's summary copy; the execute path re-derives everything, so the preview may be stale. Same file:
  `DeletionSettle.isLanded(_: AppError) -> Bool`, the flow's inverted success check — true exactly for
  `.sessionExpired` (any 401; lily maps the status before reading a body) and `.userNotFound`, which mean the deletion
  landed [`lily/Features/Groups/Models/DeletionPlan.swift`:`DeletionPlan`].
- `GroupAccess: Equatable, Sendable`: `guest`, `canJoin`, `inviteOnly`, `member(MemberRole)`, `full`, `conversation`,
  `room`, `groupChat(MemberRole)` (2026-12-01: a member of a group chat); `init(group:userID:)`; `isMember`,
  `canChat`, `canLeave`, `canEdit`, `canDelete`, `canChangeRoles`, `canAddPeople` (2026-12-01),
  `canSeeMembers(in:)`, `canReport(in:)`, `canCreateEvents(in:)`, `canInvite(in:)`, `canRemove(_:)`, `canBan(_:)`,
  `canCreatePolls(in:)`, `canPin(in:)` [`lily/Features/Groups/Models/GroupAccess.swift`:`GroupAccess`].
- Detail and dialogs: `GroupDetailSection` (`events`, `tournaments` — `members` left 2026-11-27, the roster pushed
  from the People card onto `GroupMembersView`; `static available(for:in:tournamentsEnabled:)`,
  `title`) [`lily/Features/Groups/Models/GroupDetailSection.swift`:`GroupDetailSection`]; `GroupConfirmation`
  (`leave`, `delete`, `remove(GroupMember)`, `ban(GroupMember)`; `id`, `title(groupName:)`, `buttonTitle`)
  [`lily/Features/Groups/Models/GroupConfirmation.swift`:`GroupConfirmation`]; `GroupDetailContext` (`standalone`,
  `fromChat`) [`lily/Features/Groups/Models/GroupDetailContext.swift`:`GroupDetailContext`]; `GroupInfoDestination
  { group }` [`lily/Features/Groups/Models/GroupInfoDestination.swift`:`GroupInfoDestination`]; the payload-less
  `DiscoverGroupsDestination` [`lily/Features/Groups/Models/DiscoverGroupsDestination.swift`:`DiscoverGroupsDestination`].
- Invites: `InviteCandidate { userId, displayName, via: InviteCandidateSource, viaName, isInvited }` with `id == userId`,
  `caption` ("In <group>", "Played <game>", "Played in <tournament>", the name alone for an unknown source),
  `markingInvited()`; `InviteCandidateSource: WireNamedKind` (`group`, `event`, `tournament`: a player the
  tournament's organiser took out, offered to the organiser alone; `unknown(String)`; `known`,
  `wireName`) [`lily/Features/Groups/Models/InviteCandidate.swift`:`InviteCandidate`]; `SentInvite { id, groupId?, tournamentId?, eventId? (2026-11-15),
  inviteeUserId, inviteeName, status: InviteStatus, createdAt, expiresAt }`
  [`lily/Features/Groups/Models/SentInvite.swift`:`SentInvite`]; `InviteTarget` (`group(id:)`, `tournament(id:)`, `event(id:)` (2026-11-15);
  `id`, `logName`, `logCategory`) [`lily/Features/Groups/Models/InviteTarget.swift`:`InviteTarget`].
- People sheets (shared by the invite sheet and a group chat's picker): `CandidateListContent: Equatable,
  Sendable` (`loading`, `failed`, `nobody`, `noMatches`, `people`, and `closed(ErrorMessage)`, the target's own
  word that it takes no invites from the caller; `init(hasLoaded:loadFailed:isEmpty:hasMatches:)`; `phase:
  LoadPhase`, [Changes](../../../Core/Changes/EGM.md)) and `[InviteCandidate].matching(_ query: String) ->
  [InviteCandidate]` [`lily/Features/Groups/Models/CandidateList.swift`:`CandidateListContent`,
  `CandidateListContent.phase`].
- Moderation: `ReportReason: String` (`spam`, `harassment`, `inappropriate`, `other`; `displayName`); `ReportTarget
  { kind: Kind, id, groupID? }` with `Kind` = `group`, `tournament`, `review` (a coach's review), `user` (a
  person), `coachPhoto` (raw value `coach_photo`) and `avatar` (a person's profile photo), `logCategory` and the
  factories `group(id:)`, `tournament(id:)`, `review(_: CoachReview)`, `user(_ userID: String)`,
  `coachPhoto(_: CoachPhoto, of coachID: String)` and `avatar(of userID: String)`. A chat message is no target:
  `Kind` has no case for one and no screen reports one; `groupID` stays
  optional for the wire's optional `groupId`; `ReportReceipt { id, createdAt }`;
  `BlockedUsers { blockedUserIds }` [`lily/Features/Groups/Models/Report.swift`:`ReportTarget`]
  [`lily/Features/Groups/Models/Report.swift`:`ReportTarget.review`, `ReportTarget.avatar(of:)`].
- Cross-feature values: `EventGroupRef { id, name, visibility, isDeleted }` with `isLinkable`, `isPrivate`
  [`lily/Features/Groups/Models/EventGroupRef.swift`:`EventGroupRef`]; `Counterpart { userId, displayName }` (since 2026-12-22 also `var avatar: RemotePhoto?`) with
  `profile(context:) -> UserProfileDestination` [`lily/Features/Groups/Models/Counterpart.swift`:`Counterpart`].
- Since 2026-12-25: `PendingInvite` (`id`, `groupId`, `inviteeUserId`, `inviteeName`, `inviterUserId`, `inviterName?`,
  `createdAt`, `expiresAt`; `captions(formattingDatesWith:)`)
  [`lily/Features/Groups/Models/PendingInvite.swift:PendingInvite`]; `GroupAccess.canManageInvites`
  [`lily/Features/Groups/Models/GroupAccess.swift:GroupAccess.canManageInvites`];
  `GroupConfirmation.message(in:)` [`lily/Features/Groups/Models/GroupConfirmation.swift:GroupConfirmation.message`].

- **2026-12-25** (review findings LF-01, XB-01, LF-02, XA-01, XB-02). `DeletionClaim` (`nonisolated enum: Equatable,
  Sendable`, cases `claimed`, `alreadyDeleted`; `lily/Features/Groups/Models/DeletionPlan.swift:DeletionClaim`): what
  the backend said to `DELETE /api/me`. `DeletionSettle.leavesClaimUnknown(_: AppError) -> Bool`
  (`DeletionPlan.swift:DeletionSettle.leavesClaimUnknown`). `DeletionPlan.bookingsCancelled: Int` (a `var`
  with the default 0, so the memberwise initialiser takes it last and optionally) and a hand-written
  `init(from:)` (`DeletionPlan.swift:DeletionPlan.init(from:)`). This supersedes "exactly five advisory counts".
- **2026-12-26.** `[lily/Features/Groups/Models/SportGroup.swift:SportGroup.ownerName]` is `private(set) var`;
  `[lily/Features/Groups/Models/SportGroup.swift:SportGroup.keepingOwnerName]`: `func keepingOwnerName(of shown:
  SportGroup) -> SportGroup`.

- **2026-12-26** (step Y7, the second track; LD-03). `ReportTarget.Kind.user` and `ReportTarget.user(_ userID:)`: a
  person, named by their id alone, the backend's `USER` target, which the backend takes from a reporter who
  shares a room or a game with the person and answers `USER_NOT_FOUND` to anybody else
  [`lily/Features/Groups/Models/Report.swift:ReportTarget.user(_:)`].

- **2026-12-26, later (part 11, track t2; LD-07).** `GroupScope.typeName: String?`, the type a typed Discover
  scope names, for the statistics line [`lily/Features/Groups/Models/GroupScope.swift:GroupScope.typeName`].

## Invariants

- Every type is `nonisolated` and `Sendable`; answer types are `Codable` (`UnbanReceipt` is `Decodable`) and request
  bodies `Encodable`, all under the backend's key names, and absent
  optionals are omitted, never `null`: a blank description, a missing type and a group without a place stay out of
  `CreateGroupPayload`, a blank comment out of `ReportPayload` (`comment.nonBlankTrimmed`)
  [`lily/Features/Groups/Models/CreateGroupPayload.swift`:`CreateGroupPayload`].
- `SportGroup.init(from:)` is hand-written key for key only so a missing `kind` reads as `.group`; `Account.init(from:)`
  only so a missing `attachmentsEnabled` reads as `false` [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup.init(from:)`]
  [`lily/Features/Groups/Models/Account.swift`:`Account.init(from:)`]. Since 2026-12-22 a missing `photosEnabled`
  reads as `false` the same way: the field arrived with photos, and an older backend has no bucket to take them.
- `GroupKind` travels as one string (`"group"`, `"direct"`, `"tournament"`, `"event"`, `"group_chat"`); any other name is kept in `unknown`, so a
  newer backend's kind still decodes; the single-value `Codable` comes from `WireNamedKind`
  [`lily/Features/Groups/Models/GroupKind.swift`:`GroupKind.known`]
  [`lily/Core/Networking/Models/WireNamedKind.swift`:`WireNamedKind`].
- `SportGroup.role` is `nil` for a `banned` membership, so a banned marker never counts as `isMember`;
  `isCommunity` is `kind == .group`, so a group chat, like a conversation and a room, is never a community (Home,
  the event and tournament group pickers, a profile's groups in common); `lastActivityAt` is `lastMessageAt ?? createdAt`; `mineOrder` is most recent
  activity first, ties by name then id (the contract with the backend's `MINE_ORDER`)
  [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup.mineOrder`].
- `noting(_:)` answers `nil` unless the message is later than `lastMessageAt`, so an older or repeated message changes
  nothing; `keepingLaterLastMessage(of:)` keeps the held copy's last message when it is later than the fresh one;
  `dropping(_:)` is one member fewer and `channelEpoch + 1`; `keepingMembership(of:)` keeps the stored copy's
  membership because a room-wide `group_updated` broadcast carries none
  [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup.noting`].
- Memberwise defaults: `maxMembers = AppConfig.Groups.maxMembers` (500), `channelEpoch = 1`, both `membersCan*` true,
  `kind = .group` [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup.init`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.Groups.maxMembers`].
- `GroupDraft.issues`, in form order, against `AppConfig.Groups` in UTF-16 units (`wireLength`): name within
  `3...60`, description at most 500, a place name required only when `visibility == .public`, the composed name
  (address plus detail) at most `locationNameMaxLength` (= `AppConfig.Events.Creation.locationNameMaxLength`); a
  named place must really be chosen — `placeNotChosen` when neither a tapped suggestion still names the field nor a
  spot was set (round 5, 2026-11-12) — and `coordinateMissing` when a chosen place still has no spot; `isValid` is
  `issues.isEmpty`; `location` is `nil` unless both name and coordinate are set, and carries `composedLocationName` [`lily/Features/Groups/Models/GroupDraft.swift`:`GroupDraft.issues`]
  [`lily/Config/AppConfig+Groups.swift`:`AppConfig.Groups.nameLength`].
- `GroupDraft.clientId` is chosen once per draft (a lower-cased `UUID`) and becomes the group's id: `makeGroup` uses it
  and `CreateGroupPayload.clientGroupId` sends it, so a repeated create finds its group; `init(editing:)` reuses the
  group's id [`lily/Features/Groups/Models/GroupDraft.swift`:`GroupDraft.clientId`].
- `makeGroup(ownerName:now:)` answers `memberCount: 1` with an `owner` membership joined at `now`
  [`lily/Features/Groups/Models/GroupDraft.swift`:`GroupDraft.makeGroup`].
- `UpdateGroupPayload` leaves `visibility` out (immutable once created) and a missing `location` clears the group's
  place, since the body is the whole editable state [`lily/Features/Groups/Models/UpdateGroupPayload.swift`:`UpdateGroupPayload`]
  [`lily/Features/Groups/Models/GroupVisibility.swift`:`GroupVisibility`].
- `GroupAccess.init(group:userID:)` decides in order: no `userID` is `guest`; a direct group the caller is in is
  `conversation`; a tournament room, an event room (2026-11-15) or an unknown kind the caller is in is `room`; a
  group chat the caller holds a role in is `groupChat(role)` (2026-12-01); a role is `member(role)`; then
  `full`, then `canJoin` for a public group, else `inviteOnly`
  [`lily/Features/Groups/Models/GroupAccess.swift`:`GroupAccess.init`].
- `GroupAccess` rules: `canLeave` only for a member who is not the owner; `canEdit` for `isAdmin` roles; `canDelete`
  and `canChangeRoles` for the owner; `canSeeMembers` for members and for any signed-in caller of a public group;
  `canReport` is `canSeeMembers` minus the owner; `canCreateEvents`/`canInvite` for admins always and members when the
  group's flag allows; `canRemove`/`canBan`: owner on member and admin, admin on member, nobody on the owner;
  `canCreatePolls` for members of a non-direct, known kind; `canPin` for either side of a conversation or an admin of a
  known kind [`lily/Features/Groups/Models/GroupAccess.swift`:`GroupAccess.canRemove`].
- `GroupAccess.groupChat(role)` (2026-12-01) keeps the owner and member rungs with a chat's own powers: `isMember`
  and `canChat` are true; the role rules above read its role, so the owner has `canEdit` (the rename), `canDelete`
  and `canRemove` on a member, a member has `canLeave`, and the owner cannot leave; `canAddPeople` is true for every
  member of a group chat and false for every other case; `canChangeRoles`, `canCreateEvents(in:)`, `canInvite(in:)`
  and `canBan(_:)` answer false for it whatever the role and the group's flags (no admins, no hosted games, no
  invites, no bans); `canSeeMembers`, `canReport` (a member, never the owner), `canCreatePolls` and `canPin` (the
  owner) follow the shared rules [`lily/Features/Groups/Models/GroupAccess.swift`:`GroupAccess.canAddPeople`,
  `GroupAccess.canBan`].
- `SportGroup.caption(suffix:)` for a group chat is `AppBranding.GroupChats.kind` then
  `AppBranding.Groups.members(memberCount)` ("Group chat · 6 members"), the suffix after them; the private
  `roomCaptionLead` answers the leading parts of every room that is no community (a conversation, a tournament's
  room, an event's room, a group chat) and `nil` for a group
  [`lily/Features/Groups/Models/SportGroup+Caption.swift`:`SportGroup.caption`].
- `CandidateListContent.init(hasLoaded:loadFailed:isEmpty:hasMatches:)`: before the first answer `.failed` after a
  failure, else `.loading`; then `.nobody` without candidates, `.people` when the typed name matches someone, else
  `.noMatches`. `matching(_:)` trims the query's whitespace, answers every candidate for a blank one and otherwise
  those whose `displayName` `localizedStandardContains` it (case and diacritics aside)
  [`lily/Features/Groups/Models/CandidateList.swift`:`CandidateListContent.init`].
- `CandidateListContent.phase` is the load without what it answered: `.loading` is `.waiting`, `.failed` is
  `.failed`, `.closed` is `.gone`, and `.nobody`, `.noMatches` and `.people` are all `.arrived`, so the sheet's
  fade never runs on a typed name. The initialiser never answers `.closed`: the sheet that was refused builds it
  with the refusal's words (`CandidateListContentTests`)
  [`lily/Features/Groups/Models/CandidateList.swift`:`CandidateListContent.phase`].
- `GroupDetailSection.available`: `events` always, `tournaments` while `tournamentsEnabled` (default
  `AppConfig.FeatureFlags.tournaments`) and the group is public or the caller is in it; who may see the roster stays
  `access.canSeeMembers(in:)`, read by the detail's `showsRoster` rather than by a segment (2026-11-27)
  [`lily/Features/Groups/Models/GroupDetailSection.swift`:`GroupDetailSection.available`].
- `GroupScope.wireName` is `"mine"` or `"public"`; `searchPrefix` trims and is `nil` for `.mine` and for a blank
  query, which is a browse [`lily/Features/Groups/Models/GroupScope.swift`:`GroupScope.searchPrefix`].
- `MemberRole.isAdmin` is `owner || admin` [`lily/Features/Groups/Models/MemberRole.swift`:`MemberRole.isAdmin`];
  `MembershipChange.Kind.roleChanged` is the wire string `"role_changed"`, and `endsMembership` is `left || removed`
  (a ban arrives as `removed`; a kind this build does not know decodes as `unknown(name)` and ends nothing)
  [`lily/Features/Groups/Models/MembershipChange.swift`:`MembershipChange.endsMembership`]. `InviteCandidate.caption` is
  "In <viaName>" for `group`, "Played <viaName>" for `event` and the `viaName` alone for an unknown source
  [`lily/Features/Groups/Models/InviteCandidate.swift`:`InviteCandidate.caption`]. `MemberRole` and `GroupVisibility`
  decode strictly: an unknown value fails the payload, by design.
- `ReportTarget.group`/`.tournament` carry their own id as `groupID`; `.review`, `.coachPhoto`, `.avatar` and
  `.user` carry none;
  `logCategory` is `.tournaments` for a tournament, `.coaches` for a review and a coach's photo, and `.groups` for
  a group, a person and a profile photo (an exhaustive switch over `Kind`); `InviteTarget.logCategory` follows its own target the
  same way (`.groups`, `.tournaments`, `.events`)
  [`lily/Features/Groups/Models/Report.swift`:`ReportTarget.logCategory`]
  [`lily/Features/Groups/Models/InviteTarget.swift`:`InviteTarget.logCategory`].
- `ReportTarget.review(_:)` (2026-12-07) names a coach's review as the backend does: kind `.review`, id
  `<coachId>/<reviewId>` (the review's `coachId`, a slash, its `id`) and no room (`groupID` `nil`): anyone who can
  read the coach may report the review. The id doubles as the report sheet's item identity like every target's.
  Its `ReportPayload` encodes `targetType` `"review"` and that `targetId`, and omits `groupId`
  [`lily/Features/Groups/Models/Report.swift`:`ReportTarget.review`]
  [`lily/Features/Groups/Models/Report.swift`:`ReportPayload`].
- `ReportTarget.coachPhoto(_:of:)` (2026-12-22) names one of a coach's photos as the backend does: kind
  `.coachPhoto`, id `<coachId>/<photoId>` and no room (`groupID` `nil`): like a review, anyone who can read the
  coach may report it. Its `ReportPayload` encodes `targetType` `"coach_photo"` and that `targetId`, and omits
  `groupId`; `logCategory` is `.coaches`, as for a review
  [`lily/Features/Groups/Models/Report.swift`:`ReportTarget.coachPhoto`, `ReportTarget.logCategory`].
- `ReportTarget.avatar(of:)` (2026-12-22, the follow-up) names a person's profile photo by the person, not by the
  photo: kind `.avatar`, id the person's user id and no room (`groupID` `nil`); the backend looks at the photo the
  person shows now. It needs no shared group or game: any signed-in caller can already read a profile and its
  photo, so whoever is shown the photo may report it. Its `ReportPayload` encodes `targetType` `"avatar"` and the
  user id as `targetId`, and omits `groupId`; `logCategory` is `.groups`, as for a message and a group. This is
  still no report of a user: Laurel's `USER` stays unused
  [`lily/Features/Groups/Models/Report.swift`:`ReportTarget.avatar(of:)`, `ReportTarget.logCategory`].
- A person's photo on the wire (2026-12-22): `GroupMember.avatar` and `Counterpart.avatar` are optional and
  decoded by the synthesised conformance, so an absent key is `nil` and a `nil` is left out when encoded, never
  `null`. `GroupMember.withRole(_:)` keeps the photo. The backend resolves the photo from the account when it
  answers, so a new photo needs no fan-out
  [`lily/Features/Groups/Models/GroupMember.swift`:`GroupMember.avatar`, `GroupMember.withRole`;
  `lily/Features/Groups/Models/Counterpart.swift`:`Counterpart.avatar`].
- `EventGroupRef.isLinkable` is public and not deleted [`lily/Features/Groups/Models/EventGroupRef.swift`:`EventGroupRef.isLinkable`];
  `GroupConfirmation.id` is the value itself [`lily/Features/Groups/Models/GroupConfirmation.swift`:`GroupConfirmation.id`];
  `InviteCandidate.isInvited` is `private(set)` and only `markingInvited()` sets it
  [`lily/Features/Groups/Models/InviteCandidate.swift`:`InviteCandidate.markingInvited`].
- 2026-12-25: `canManageInvites` is true for a member whose role is admin or owner, false for everyone else.
  `GroupConfirmation.message(in:)` is `AppBranding.Groups.leavePrivateMessage` for `.leave` of a private
  community and `nil` otherwise. `PendingInvite.captions` is a line for the sender and a line for the last day, the last day alone
  once the sender's name is absent.

- **2026-12-25.** `DeletionPlan` decodes six counts; a missing `bookingsCancelled` is 0, a missing one of the five
  older keys fails the decode (`DeletionPlan.swift:DeletionPlan.init(from:)`).
- **2026-12-25.** `DeletionSettle.leavesClaimUnknown` is true exactly for `.network` and `.accountDeletionFailed`.
  `DeletionSettle.isLanded` is unchanged and is asked only once the job is claimed: on the poll's read and on the
  preview's load, never of the delete request's own failure.
- **2026-12-26.** `markingDeleted(at:)` blanks the owner's name, as Laurel's delete answers `ownerName: ""`;
  `keepingOwnerName(of:)` answers the group with the name `shown` held when its own is empty. `GroupConfirmation`'s
  leave of a group names its tournaments beside its events.
- **2026-12-26 (part 11).** `Account.termsVersion` is `Int?`, read with `decodeIfPresent`: a `GET /api/me` without the
  terms fields decodes [`lily/Features/Groups/Models/Account.swift:Account`]. `DeletionPlan.packsClosed`
  (`decodeIfPresent ?? 0`) is the seventh advisory count: packs of sessions, asked for or sold, that the
  deletion takes back, declines or closes [`lily/Features/Groups/Models/DeletionPlan.swift:DeletionPlan`].

## Side Effects

- No network, disk, logging or shared state: every function is a pure value transform.
- `GroupDraft.init(clientId:)` generates a `UUID()` when none is given
  [`lily/Features/Groups/Models/GroupDraft.swift`:`GroupDraft.init`]; `SportGroup.isActive(on:calendar:)` reads
  `Calendar.current` by default [`lily/Features/Groups/Models/SportGroup.swift`:`SportGroup.isActive`].
- Localised copy is read through `AppBranding` in `SportGroup.caption`/`placeCaption`, `GroupVisibility.displayName`,
  `MemberRole.displayName`, `ReportReason.displayName`, `GroupDetailSection.title`, `GroupConfirmation.title`/
  `buttonTitle` and `InviteCandidate.caption`; symbols through `DesignTokens.Symbols` in `GroupVisibility.symbolName`
  and `SportGroup.avatarSymbol` [`lily/Features/Groups/Models/SportGroup+Caption.swift`:`SportGroup.caption`].
- `Counterpart.profile(context:)` builds a `UserProfileDestination` navigation value
  [`lily/Features/Groups/Models/Counterpart.swift`:`Counterpart.profile`].

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the matching suites live under `lilyTests/Groups`, for
  example `GroupModelsTests`, `GroupDraftTests`, `GroupAccessTests`, `GroupPayloadTests`, `GroupScopeTests`,
  `GroupDetailSectionTests`, `GroupConfirmationTests`, `AccountCodingTests`, `DeletionPlanTests` (with
  `DeletionSettleTests`), `SportGroupCaptionTests`). The group chat kind, caption and access rules are pinned by
  `lilyTests/GroupChats/GroupChatModelsTests` (`theKindTravelsAsGroupChatAndRoundTrips`,
  `theCaptionNamesTheKindAndTheSizeAndTheMarkIsTheBubbles`, `aChatKeepsTheOwnerAndMemberRungsWithItsOwnPowers`,
  `anOutsiderOfAChatGetsNoneOfIt`); the candidate list's states and search by `InvitePeopleViewModelTests` and
  `lilyTests/GroupChats/PeoplePickerTests`.
- A review's report target (2026-12-07): `lilyTests/Coaches/CoachesConfigTests.swift`,
  `CoachesConfigTests.aReviewsReportNamesTheCoachAndTheReview` (the payload's keys are `targetType`, `targetId`,
  `reason` and `comment`, no `groupId`; `targetType` is `review`, `targetId` `<coachId>/<reviewId>`; `logCategory`
  is `.coaches` for a review and `.groups` for a group) and `lilyTests/Coaches/CoachPageViewModelTests.swift`,
  `CoachPageViewModelTests.aReviewIsReportedByAnyoneSignedInButItsAuthor` (the target's value). The other
  targets' categories stay pinned by `ReportViewModelTests.theLogCategoryFollowsTheTarget`.
- Photos (2026-12-22), `lilyTests/Media/PhotoWireTests`: `aPersonCarriesTheirPhotoWhereverTheyAreAnswered` (a
  `GroupMember` and a `Counterpart` decode their `avatar`, and a change of role keeps it),
  `aPersonWithoutAPhotoHasNone` (an absent key is `nil`, and an absent photo is left out when encoded),
  `theAccountSaysWhetherPhotosAreTaken` (`photosEnabled` read, and off for a backend that does not say) and
  `aPhotosReportNamesTheCoachAndThePhoto` (the target's kind, id and missing room).
- A profile photo's report target (2026-12-22, the follow-up): `lilyTests/Media/PhotoReportTests.swift`,
  `PhotoReportTests.theReportNamesThePersonAndNoRoom` (`targetType` is `avatar`, `targetId` the user id, no
  `groupId`, and `logCategory` is `.groups`).
- 2026-12-25: `PendingInvitesTests` (the contract's shape, the caption, `canManageInvites`), `GroupConfirmationTests`.


- **2026-12-25.** `DeletionPlanTests` (`anAnswerWithoutTheCoachingCountDecodesAsNone`,
  `anAnswerWithoutAnOlderCountDoesNotDecode`), `DeleteAccountRequestTests
  .onlyALostConnectionAndTheRoutesFallbackLeaveTheClaimUnknown`.
- **2026-12-26** (compiled, not run). `DeletedGroupOwnerNameTests` (4); `GroupConfirmationTests`.
- **2026-12-26**: `lilyTests/Groups/MockMeAndModerationRepositoryTests.swift` (`aPersonIsReportedByAnyoneButThemselves`).
- 2026-12-26 (part 11): `AccountCodingTests.anAccountWithoutTheTermsFieldsDecodes`, `DeletionPlanTests.anAnswerWithoutThePacksCountDecodesAsNone`.

### The follow-up after the merge, 2026-12-26 (part 11)

- `Account.init(from:)` reads `isOperator` with `decodeIfPresent`, `false` when the answer names none
  [`lily/Features/Groups/Models/Account.swift:Account.isOperator`]. Tests (unrun):
  `AccountCodingTests.anAccountWithoutTheIgnoredFieldsDecodes`.
