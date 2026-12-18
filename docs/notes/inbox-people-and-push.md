# Chats tab, inbox, people, direct conversations and push

> The Chats tab and inbox, direct invites, profiles and direct conversations, push notifications and the pending Apple Developer account steps. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- People: every person named in the app opens a profile (their initials, their name, a "Message" button whose chat opens on the same stack, and the groups you have in common, each row opening the group); the event detail lists who is in under "Who's in" (the host first, with a "Host" chip; your own row says "You"), its "Hosted by" line links to the host, a public group's Members segment is readable by any signed-in user, and a sender's name or avatar in a chat opens them. "Message" opens a direct conversation, which is a two-member private group named after the person, listed on the Chats tab as a person row ("Direct message") and never among your groups on Home; see [People](#people).
- Push notifications for game reminders are built end to end (app, backend, infrastructure) and verified on the simulator, but **cannot deliver until the Apple Developer Program account exists**; see [Pending: Apple Developer account](#pending-apple-developer-account) for the exact steps that remain.

### Pending: Apple Developer account

Everything for push reminders is in place except Apple's side (2026-10-02). Until then Laurel logs `APNs key not configured; pushes are logged only` at start and writes the reminder to the inbox alone, and a debug build on the simulator logs `Device registration failed: refused("no valid “aps-environment” entitlement string found for application")` when it is not signed with a team. Once the account exists (USD 99/year), in this order:

1. **Apple.** Enrol at developer.apple.com. Certificates, Identifiers & Profiles: register the App ID `iris.lily` with the **Push Notifications** capability; Keys, "+", enable **Apple Push Notifications service (APNs)**, download the `.p8` (shown once) and note its **Key ID** (10 characters) and the account's **Team ID** (Membership page).
2. **rose** (`/Users/makshr/rose`, README first-time setup step 10): put the three values into the secret named by the `RosePushStack` output `ApnsSecretArn`, then restart the service so the task reads them:
   ```
   aws secretsmanager put-secret-value --secret-id <ApnsSecretArn> --secret-string \
     "$(jq -n --arg t <TEAM_ID> --arg k <KEY_ID> --rawfile p AuthKey_<KEY_ID>.p8 '{teamId:$t,keyId:$k,privateKey:$p}')"
   aws ecs update-service --cluster lily-cluster --service laurel --force-new-deployment
   ```
   Laurel then logs `APNs push enabled for topic iris.lily` at start. Repeat the first command after any deploy that changed the secret *resource* (it writes the blank placeholder back).
3. **Lily.** In Xcode, Signing & Capabilities of the `lily` target: set the team. The Push Notifications capability is `lily.entitlements` (repository root, `aps-environment` `development`; Xcode switches it to `production` for an App Store or TestFlight build), which only the Release configuration signs with; the Debug configuration signs with `lily.debug.entitlements`, which carries no capability, so a personal (free) Apple ID team can run a debug build on an iPhone (personal teams cannot provision Push Notifications, and Xcode answers "Cannot create a iOS App Development provisioning profile" and then "No profiles for 'iris.lily' were found"). A debug build never receives a push for that reason; it logs the refused registration and carries on. To test push on a device with a paid team, add `aps-environment` `development` to `lily.debug.entitlements`. Nothing else changes in the project (amended 2026-11-01: the Staging build now reports the sandbox, see the dated note below).
4. **Try it.** Debug build on a real iPhone (a simulator gets a token only on Apple silicon with a signed build; `xcrun simctl push` still works for the banner itself), sign in, join a game that starts in one to two hours (the prompt comes up on entering the app), lock the phone, wait for the sweep. Laurel's log shows `Push reminder-<eventId> to user <sub>: 1 of 1 devices`.
5. Optional follow-ups once this works: pushes for invites and chat messages (one `PushNotifier.notify` call each in Laurel), badge counts, Sign in with Apple on the same account.
6. (added 2026-11-01) **App Store Connect's App Privacy answers** at submission (email, display name, coarse position, user content, device token, usage statistics): a product statement made in the questionnaire, not in the bundle; the privacy manifest in the bundle covers the required-reason APIs and leaves `NSPrivacyCollectedDataTypes` empty (`docs/notes/build-test-and-simulator.md`, 2026-11-01).
7. (added 2026-12-02) **Associated Domains, for group chat invite links** (`groups.md`, 2026-12-02). On the App ID
   `iris.lily`, enable the **Associated Domains** capability beside Push Notifications. `lily.entitlements` already
   carries `com.apple.developer.associated-domains` = `applinks:api.iskra.red`, and only Release signs with it, so a
   universal link (`https://api.iskra.red/join#<token>`) opens the app only in a build signed with the paid team,
   once Laurel serves `/.well-known/apple-app-site-association` with the team's app id (`65T5BZMSP2.iris.lily`).
   Until then, and always in a Debug or Staging phone build (signed with `lily.debug.entitlements`, which carries
   no capability so a personal team can install it), the link opens in Safari on Laurel's static page; joining is
   walked there with the launch argument `-open-url <url>` in a debug build. To try universal links on a device
   with the paid team, add the same key to `lily.debug.entitlements` locally, as for `aps-environment` in step 3.

### Chats and inbox

The Chats tab (debug builds, behind `AppConfig.FeatureFlags.chat`; bar order Home, Explore, Chats, Profile; since 2026-12-06 Home, Explore, Coaches, Chats, `shell-and-navigation.md`) lists every conversation: the **inbox** pinned first, then the caller's rooms, group rooms and direct conversations together, most recently active first (`SportGroup.mineOrder`, the backend's `MINE_ORDER`: by the last message, a silent room by its creation, ties by name; a room the device adds itself, a joined group or a new conversation, is inserted where a reload would place it), each with an unread dot (a conversation is a person row: the other person's initials in the accent, their name, "Direct message") and a context menu on long press whose one item clears the chat for the caller ("Clear chat" for a group, "Delete chat" for a conversation; see [Groups](groups.md#groups)); a guest sees the sign-in prompt instead, and nothing is requested for them. The tab's badge counts the rooms with unread messages plus one while the inbox holds something unseen (`unreadCenter.count + (inbox.hasUnread ? 1 : 0)`; drawn into the tab's glyph image since 2026-11-12, `TabBadgeRenderer`, because the system `.badge` is immovable on the iOS 26 bar — see `design-and-ui.md`); Home rows carry no dots, because they open the group's detail, not the room.

- **The inbox** is one conversation titled with the app's name ("iskra") whose rows are system cards: an **invite** ("**Noor** invited you to **Climbing Buddies**", the group's visibility, Accept / Decline while it is pending and not expired, afterwards "You joined", "Declined" or "Expired") and an **event reminder** ("Event reminder" since 2026-10-18, before "Game reminder"; the event's title, its place, when it starts as the day, the clock time and the distance ("Today, 6:30 PM · in 58 minutes"), "Hosted in <group>" for a grouped event; the whole card opens the event's detail), and since 2026-10-04 a **tournament invite** and a **match reminder** ("Match reminder"), described in `tournaments.md` (corrected 2026-11-02, deep-review finding L013: four card kinds, `InboxItemKind` plus `unknown`) (since 2026-12-07 also five **booking notices** of the coaches feature, cards that answer nothing and open a pane of the Coaches tab, hidden in a build without that feature; the dated note of 2026-12-07 below). Accepting is `POST /api/me/inbox/{id}/accept`, which answers the item and the group with the caller's membership; the group goes into Mine at once and its chat opens; a repeat on an accepted invite answers the same shape. Declining is `POST .../decline`. Opening the inbox marks it read (`PUT /api/me/inbox/read` with the newest item's id; the backend keeps the marker monotonic), and so does an item that lands while it is open. Verdicts on an invite (`INVITE_NOT_PENDING`, `INVITE_EXPIRED`) reach the popup and reload the inbox, so the card shows what the backend has.
- **Where it comes from.** `GET /api/me/inbox?limit=50[&before=<id>]` pages by ULID (ids sort as time, so an ascending page's last item is the newest); `InboxStore` (`Features/Inbox/State`, app-lifetime, a `SessionObserver` cleared on sign-out) is the one source for the Chats row's caption, the badge and the inbox screen, loaded on the shell sync (launch, foreground, sign-in) and on the Chats tab with the one staleness rule of every cached list (`AppConfig.Lists`: fresh for 60 s, no retry for 10 s after a failure; `StoreLoader` runs it, one request at a time per user, dropping an answer for a previous caller), with "Load earlier" fetching the page before the oldest item (a page whose anchor moved meanwhile is dropped and asked again). A live `inbox_item` on `users/<sub>` (the AppSync transport since 2026-11-13, delivering once the backend's realtime stack is deployed) goes through `InboxStore.apply`. A kind this build does not know decodes and stays hidden (no card, no dot, no badge), so a newer backend cannot break the page (holds for `kind` and, since 2026-11-01, for the invite statuses and the tournament invite's format; a new `GroupVisibility` would still fail the page, see below); the reminder captions ("Today, 12:00 · in 1 hour") are judged from the view model's clock, not the wall clock.
- **Reminders** are written by the backend one hour before a game starts, one per participant (host included), into the inbox, and since 2026-10-02 also **pushed** to the user's registered devices through APNs, so a reminder reaches a phone whose app is closed. A game created less than an hour ahead gets none.
- **Push notifications** (`Core/Push`). A signed-in user entering the app (launch with a restored session, or a sign-in) is asked for the notification permission once, as the shell appears (`PushCoordinator.offerReminders()` from the root view's sync; the system prompt, no pre-screen), and again after the first successful join or create should that ask not have happened (`PushOptIn.offerReminders()` from `EventDetailViewModel` and `CreateEventViewModel`); the system remembers the answer, so no later call shows anything. Guests are never asked: reminders need an account. While the permission is granted, every shell sync of a signed-in user (launch, foreground, sign-in; `ShellSync`, last in its order) runs `PushCoordinator.sync()` (concurrent syncs join one registration): `registerForRemoteNotifications` through `SystemPushRegistrar` (answered by `LilyAppDelegate` through `PushEventRelay`, with a 10 s timeout), then `PUT /api/me/devices` `{token, platform: "ios", environment: "sandbox" | "production" (by build configuration), appVersion}` when the token or the user changed or the last registration (kept in `UserDefaults`) is a day old. A sign-out awaits a registration still in flight (never cancelling it: a cancelled PUT may have landed) and then sends `DELETE /api/me/devices/{token}` for every token the device may hold (the one known before and the one that registration stored, two when it rotated) **before** the session flips (`SessionObserver.sessionWillEnd()`, awaited by `SessionController.signOut()`), so the Bearer still goes out; the whole waits `AppConfig.Push.unregisterTimeout` (3 s) at most (`Deadline.within`), since the row expires on the backend and another account registering the token takes it away. The backend's payload carries `kind: "event_reminder"` and `eventId`, or `kind: "match_reminder"` with `tournamentId`, `matchId` and `inboxItemId`; a tap (`LilyAppDelegate`, `userNotificationCenter(_:didReceive:)`) becomes a `PushTap` (`.event` or `.match`, ids only) and opens the game through `EventOpener` (the inbox's reminder card uses the same) or the tournament with the match's sheet up through `TournamentOpener`, on the Chats stack, or Home while chat is off; a tap that launches the app waits for the session restore (`PushCoordinator.pendingTap`) (since 2026-12-18 every tap joins the launch's session check before it opens anything, see the entry of that date) (since 2026-12-07 also `kind: "booking_update"` and `"booking_reminder"` with `bookingId` and `recipientRole`, a `PushTap.booking` that lands on a pane of the Coaches tab and asks for nothing in a build without it; the dated note of 2026-12-07 below). A reminder that arrives while the app is open shows as a banner too. Failures (no entitlement on a simulator, no network, a refused registration) are logged under `push`, never shown, and the device token never reaches a log line (the route is logged as `/api/me/devices/<token>`). `lily.entitlements` at the repository root carries `aps-environment` (`CODE_SIGN_ENTITLEMENTS` in both configurations); pushes need an Apple Developer Program team on the target and the APNs key in rose's secret (its README, first-time setup step 10). `-mock-events` swaps in `MockPushRegistrar` (grants without a prompt, a fixed token) and `MockDeviceRepository`, so the UI tests never meet the alert.
- **Mocks.** `-mock-events` serves four inbox items (since 2026-12-07 nine: the five fixtures it had by then and, older than all of them, four booking notices, a fifth under `-mock-coach`; the dated note of 2026-12-07 below), oldest first (Noor's invite into her private Padel Open tournament, a reminder for "Sunset 5-a-side" starting an hour after launch, a match reminder for the caller's scheduled table-tennis match against Dev, then Noor's invite into the private Climbing Buddies, which nothing else reaches; see [Tournaments](tournaments.md#tournaments) for the two tournament kinds), remembers the read marker and the answers for the run, and computes invite candidates from the fixture rosters and game hosts: for Sunday Padel Crew they are Aiko, Ayşe, Dev, Jonas, Marta, Noor and Sam (its own members and its banned Priya are out), and inviting one of them marks the row "Invited" for the run.

### People

Every person the app names can be opened (2026-09-29): roster rows, event participant rows, the host line on an event and a sender's name or avatar in a chat push `UserProfileDestination(userId, displayName, context)`, which every stack root registers through `.groupDestinations` (`context` is `.fromChat` when a conversation's info button or the other person's bubbles push it, and that profile then offers no "Message" back into the room it came from); the caller's own rows say "You" and are not links, and guests are never offered one (names are members-level information, like a roster).

- **Profiles.** `GET /api/users/{userId}` answers `UserProfile {userId, displayName, bio?, sharedGroups: [GroupSummary {id, name, visibility, type?, memberCount}], sharedEvents: [EventSummary {id, title, type, startsAt, locationName}], sharedTournaments: [TournamentSummary {id, name, type, status, startsAt}]}` (the bio and the two history lists since 2026-11-04): the person's current display name, what they wrote about themselves, the live groups both are in sorted by name, the games both joined (past or upcoming) and the tournaments whose room both are in (deleted and cancelled dropped), each history latest start first and capped at Laurel's `profile.max-shared-history` (20; `AppConfig.People.maxSharedHistory`); the caller's own id answers their own. The screen shows the bio under the name and three sections, "Groups in common", "Games together" (plain rows: a summary is not the event, a past game has no detail) and "Tournaments together" (rows opening the tournament through `TournamentDestination(id:name:)`), each with a "none yet" line; the history arrays default to empty for a backend that does not send them (`UserProfile.init(from:)`). `UserProfileView` shows the initials, the name (also the inline title), a prominent "Message" button for anyone but the caller (not on the profile a conversation's info button opens, though: that chat is one Back away and the button would only push it again) and "Groups in common" as rows that open the group's detail (through the `EventGroupRef` destination, since a summary is not the whole group); "No groups in common yet" when there are none, a retry when the load failed (the popup says why: "Couldn't load this profile"); the reload the screen runs on the way back from a pushed group keeps the profile on screen. `UserRepository` (`Features/People/Interfaces`) is the seam, `RemoteUserRepository` and `MockUserRepository` (profiles from the fixture rosters: a person is whoever any roster names, the groups in common are the caller's groups whose roster names them) the implementations, `UserProfileViewModel` the screen's flow.
- **Direct conversations.** A conversation with a person **is a group of kind `direct`**: `SportGroup.kind` (`GroupKind`, `group` or `direct`; a payload without the field, older fixtures and samples included, reads as `group`, and a value this build does not know is kept as `unknown(name)`: such a room stays on Chats, is no community and offers chat and the roster only, no group actions) and `counterpart {userId, displayName}` (the other person, as the caller sees them) are the only additions, and the other fields are fixed by the backend: `name` = the person's display name (so every screen that shows the name shows the person), private, two of two members, `channelEpoch` 1 forever, both permissions off, `member` on both sides. Everything chat already does (history, sending, read markers, unread, realtime rooms, blocks, deleting your own messages) therefore applies unchanged, and the room is a `ChatView` titled with the person, without a member count, whose info button opens their profile instead of a group detail. "Message" lives on a profile (`POST /api/conversations {userId}`; idempotent, one id per pair, so a repeat answers the same room and `TRY_AGAIN` is repeated once): the conversation goes into Mine at once and its chat opens on the Chats tab. What a conversation cannot do, on the device (`GroupAccess.conversation`: chat and the two-person roster only) and on the backend (`403 FORBIDDEN`): be edited, deleted as a group, left, invited into, given roles, or host a game; "Delete chat" (the room's menu, or a long press on its Chats row) is the per-side way out: the conversation leaves the caller's Chats tab and returns, without the old messages, when either side writes again. **Chats versus Home:** `MyGroupsStore.groups` holds everything and feeds the Chats tab (a conversation is a person row captioned "Direct message", the accent avatar of every single person), the unread set and the realtime rooms; `MyGroupsStore.communities` (kind `group`) is what "your groups" means on Home, in the event form's Group picker and in the invite sheet, so a conversation is never a row there, never a group in common on a profile and never a place to host a game. A conversation the other side starts arrives on `users/<sub>` as a `membership_changed(joined)` for a room Mine has never seen, which only reloads Mine. Refusals with copy of their own: `USER_NOT_FOUND`, `CONVERSATION_LIMIT` ("You have too many conversations", the cap `AppConfig.People.maxConversations` = 200), the terms gate, the rate limit; anything else is "Couldn't start the conversation". The mock ships one conversation, with Marta (`mock-dm-mock-user-marta`: six lines, her last three unread, so the Chats tab shows a person row with a dot from the start), and creates `mock-dm-<userId>` for anyone else, so the room, Mine and the Chats tab treat it like any group.
- **Who's in.** `GET /api/events/{eventId}/participants` answers `{items: [EventParticipant {userId, displayName, joinedAt, isHost}]}`, the host first, then by join time, never paged, for signed-in callers who may read the event; the detail lists them under its facts (`EventDetailViewModel.participants`, loaded on appear and again after a join, a leave or the refetch that follows a refusal), each row a link to the person's profile with a "Host" chip on the host's, the caller's own saying "You". The host line under the title links to the host's profile when the host's id is known and the caller is signed in and not the host. The mock lists the fixture's host, then `participantCount - 1` deterministic roster names, then the caller as "You" when they joined.
- **Roster.** A public group's Members segment is open to every signed-in user (see [Groups](groups.md#groups)); every roster row but the caller's own opens the person's profile. Only a row the caller may act on carries a context menu.
- **Statistics.** No client kind is recorded for a profile view: Laurel's `InteractionKind` has no `PROFILE_VIEWED` and refuses kinds it does not mark client-reportable, and `Interaction` has no column for the target user, so the plan's "skip it if it needs a column" applies.

## Dated notes

- **Chats tab, inbox and direct invites (2026-09-29, inbox plan slices L1 and L2; invite codes and links are gone).** `AppTab { home, explore, chat, profile }`; `MainTabView` adds the Chats tab under `FeatureFlags.chat` with `.badge(unreadCenter.count + (inbox.hasUnread ? 1 : 0))` and the accessibility value `AppBranding.Chats.unreadChats(_:)`; Home carries no badge any more. `AppNavigation.chatPath` is the Chats stack (`openInChat(_:)`, `popChatToRoot()`): `open(chat:)` pushes `ChatDestination` there and selects the Chats tab (with `chat` off it falls back to `open(group:)`), `open(group:)` pushes the detail on the Home stack, `sessionDidEnd` clears both paths. **Home rows open the detail and carry no unread dots** (`GroupRowList.unread` is optional and Home passes none: a dot on a row that opens the detail, not the room, would mislead); Chats rows open the room and carry them. `ChatTab` -> `ChatsView` (`Features/Chat/Views`): `HomeContent` decides guest prompt (`GuestSignInPrompt`, extracted from Home and shared) or conversations; `InboxRow` pinned first (`inbox-row`, caption `InboxStore.newestVisible?.caption ?? AppBranding.Inbox.emptyCaption`, dot from `inbox.hasUnread`), then `GroupRowList(groups: myGroups.groups, unread:)`; `.task(id: LoadKey(userID, groupChanges.version))` runs `myGroups.loadIfStale()` and `inbox.loadIfStale()` for a user only; it registers `.groupDestinations`, `InboxDestination -> InboxView` and the stack's one `SportEvent` destination (a chat's system row and the inbox's reminder push there through `navigation.openInChat`). `ConversationRow` (avatar + title + caption + `UnreadDot`) is shared by `GroupRow` and `InboxRow`, and `AvatarRowDivider` (a divider starting at the text column of a row led by a medium avatar) by `GroupRowList`, `ChatsView` and `InvitePeopleSheet`. **Inbox** (`Features/Inbox/{Models,Interfaces,Implementations,State,ViewModels,Views}`, `LogCategory.inbox`): `InboxItem {id (a server ULID: string order is time order, the newest is last), kind: InboxItemKind (.groupInvite / .eventReminder / .unknown(name), hidden), createdAt, invite: InvitePayload?, reminder: ReminderPayload?}`, `InboxPage {items ascending, hasMore, nextBefore?, lastReadId?}`; `InboxRepository` (`page(before:limit:)`, `markRead(itemID:)`, `accept(itemID:) -> InviteAcceptance {item, group}`, `decline(itemID:)`), remote at `AppConfig.API.Paths.inbox` / `inboxRead` / `inboxAccept(id:)` / `inboxDecline(id:)` with fallbacks `.inboxUnavailable` (reads) and `.inviteActionFailed` (answers); the backend keeps items as `n#<ulid>` rows plus one `p#invite#<groupId>` pending pointer per group in the user's partition, so a page never meets a pointer and a second invite into the same group replays the pending one. `InboxStore` (@Observable, `SessionObserver`, `ContentFreshness` + `SingleFlight` like `MyGroupsStore`, answers for a previous caller dropped) is **the one source** for the row's caption, the badge and the screen: `items`, `hasOlder`, `lastReadID`, `hasUnread` (newest id > marker), `loadIfStale/reload/loadOlder`, `apply(_:)` for live items, `replace(_:)` for answers, `markRead()` (PUTs once per newer newest id; a refused PUT is a warning). `InboxViewModel` (`makeInboxViewModel()`): `accept` through `LostRace.attemptTwice`, then `store.replace`, `myGroups.add(group)`, `navigation.open(chat:)` (since 2026-12-18 none of the three for a caller whose session ended inside the wait, see the entry of that date); `decline`; `openEvent(for:)` fetches the game and pushes it; a verdict (`.inviteNotPending`, `.inviteExpired`) reloads the store after the popup; every failure through `GroupErrorReporter` (the shared `ErrorCenter` since 2026-11-08, the terms gate's removal); logs `Invite <id> accepted into group <gid>` / `Invite <id> declined`. `InboxItemRow`: cards on `Color.lilySurface` in `Radius.bubble`, never glass; the invite card bolds the names through an `AttributedString` (a `Text + Text` chain earned deprecation warnings) and offers Accept (`inbox-accept-<id>`) / Decline (`inbox-decline-<id>`) while `isOpen(now:)` (2026-11-02: the card reads `statusCaption(now:) == nil`, which `isOpen(now:)` now decides for a pending invite), else the status caption; the reminder card is one `.plain` button `inbox-item-<id>` whose time line is `ReminderPayload.startsAtCaption(now:)` (the day as `ChatDayLabel` names it, the `.shortened` clock time, then the distance: "Today, 6:30 PM · in 1 hour"; the relative phrase alone said nothing about the clock, and the user asked for event, place and time; the time style takes the locale and zone of the calendar it is given, so a test can pin the clock time; the test pins "12:00" over a UTC en_GB calendar, because the simulator's own locale differs from a test's and `.shortened` puts a narrow no-break space (U+202F) before AM/PM, so "12:00 PM" typed into a literal never matches; both cost a gate run on 2026-09-29). `RealtimeEnvelope.inboxItem(InboxItem)` (`inbox_item`, on `users/<sub>`) reaches `InboxStore.apply` through `RealtimeSessionController(inbox:)`; `AppRootView.syncAccountAndRealtime` (now `ShellSync.run`, 2026-10-14) loads the inbox after Mine while active. **Direct invites** (L2): `InviteRepository` = `candidates(groupID:) -> [InviteCandidate]` (`GET Paths.groupInvitees(id:)`, `{items}` decoded as `Page<InviteCandidate>`) and `invite(groupID:userID:) -> SentInvite` (`POST Paths.groupInvites(id:)` with `SendInvitePayload {userId}`); both fall back to `.inviteUnavailable` ("Couldn't send the invite"), and `ALREADY_MEMBER` / `CANNOT_INVITE` / `USER_NOT_FOUND` have copy of their own. `InviteCandidate {userId, displayName, via: .group/.event, viaName, isInvited}` with `caption` ("In Kreuzberg Kickers" / "Played Sunset 5-a-side" from `AppBranding.Groups.Invite.viaGroup/viaEvent`) and `markingInvited()`; `SentInvite.id` is the invitee's inbox item id. `InvitePeopleViewModel` (`makeInvitePeopleViewModel(for:)`): `load()` on appear, `query` narrows `visible` with `localizedStandardContains`, `content` (`loading / failed / nobody / noMatches / people`) drives the sheet, `invite(_:)` keeps a per-row `sendingUserIDs` set (a second tap is dropped), repeats one `TRY_AGAIN`, flips `isInvited` in place and logs `Invite sent to <userId> for group <id>`. `InvitePeopleSheet` (from the detail's Invite button and `GroupDetailMenu`): a `NavigationStack` with an inline title, Done, its own `.errorPopup`, a `lilyField()` search `TextField` (`invite-search`; `.searchable` cannot carry an accessibility identifier) shown once there is someone to search, `InviteCandidateRow`s (`invite-candidate-<userId>`, button `invite-send-<userId>` reading Invite -> Invited, disabled with a spinner while in flight) and `EmptyStateView`s for nobody, no match and a failed load. `MockInviteRepository` takes the candidates from the group mock's live rosters (`MockGroupRepository.roster(of:)`) of the caller's other groups (banned rows skipped) plus the hosts of the mock games under `MockGroupFixtures.memberID(for:)`, minus the target's roster and the caller, sorted by name (Sunday Padel Crew: Aiko, Ayşe, Dev, Jonas, Marta, Noor, Sam); sent invites are remembered per group for the run; refusals mirror the backend (`.alreadyMember`, `.cannotInvite`, `.userNotFound`, `.notAMember`, `.groupNotFound`, guests `.sessionExpired`). `lilyGlassButton` gained `controlSize:` (default `.large`) so a capsule inside a row shrinks through the shared modifier, never through a frame. **Removed:** codes and links (`InviteCode`, `InviteOptions`, `InvitePreview`, `Invite`, `InviteViewModel`, `JoinWithCodeViewModel`, `InvitePreviewViewModel` and their sheets), `DeepLinkCenter` with `AppRootView.onOpenURL`, the `-open-invite` launch argument, Home's "Join with code", `Interaction.inviteShared`, `AppError.inviteInvalid/.inviteLimitReached`; the older notes above that name them are history, per this file's convention. The value-taking launch arguments are `-api-base-url`, `-mock-user-id`, `-realtime-endpoint` and, since 2026-10-03, `-app-language`. UI tests: `LilyChatTests` (`testChatsTabShowsInboxRowAndRooms`, `testAcceptingAnInviteFromTheInboxOpensTheGroupChat`, `testDecliningAnInviteMarksItDeclined`, `testReminderInTheInboxOpensTheGame`) and `LilyGroupsTests/testInvitingAPersonFromTheGroupMarksThemInvited`; `LilyUITestCase.openChatsTab()` (with `openHomeTab()` over one private `openTab(titled:)`); the inbox is titled "iskra", so `app.navigationBars["iskra"]` is how a test knows it is open; the inbox and every chat hide the tab bar, so pop to the Chats root before switching tabs; a button whose label flips (Invite -> Invited) is awaited as `app.buttons.matching(identifier:).matching(NSPredicate(format: "label == %@", ...)).firstMatch`. Rendering and accessibility lessons from the screenshot pass (2026-09-29): **an `.accessibilityIdentifier` on a bare stack is stamped on every element inside it and overrides theirs**: the invite row's button answered `invite-candidate-<id>` instead of `invite-send-<id>` (seen in the failure's UI hierarchy dump, exported with `xcrun xcresulttool export attachments`), so a container that needs an identifier gets `.accessibilityElement(children: .contain)` first (`InviteCandidateRow`, the inbox's invite card); the `.large` Accept/Decline capsules L1 put inside the inbox card read as a screen's call to action and dwarfed its text, so both are `controlSize: .regular` now, the size the invite sheet's Invite buttons showed to fit a 40pt-avatar row; the sheet itself (search capsule, rows, dimmed "Invited"), the Chats tab (badge "2" = the unread Kickers room + the unseen inbox, dots on both rows) and the inbox (day chip, reminder and invite cards above the home indicator, no tab bar) needed no other change; the review's re-capture (2026-09-29) confirmed the `.regular` capsules and the time row ("Today, 18:42 · in 1 hour" under the place, both glyph rows aligned); large Dynamic Type on the card is still uncaptured, because at AX5 the landing's "Sign in" button lies at y≈1111 with no scroll view to bring it up, so an XCUITest (and a user at that size) cannot sign in from the landing: a landing accessibility gap for a fix of its own, outside the inbox work. The card's texts wrap without a `lineLimit`.
- **People (2026-09-29, slice L4 of the people plan; L5 adds direct conversations).** `Features/People/{Models,Interfaces,Implementations,ViewModels,Views}`: `UserProfile {userId, displayName, sharedGroups: [GroupSummary]}`, `GroupSummary {id, name, visibility, type?, memberCount}` (`ref` -> `EventGroupRef(isDeleted: false)`, `caption` through `AppBranding.Groups.groupCaption(memberCount:type:suffix:)`, the one formatter `SportGroup.caption(suffix:)` uses too), `UserProfileDestination(userId, displayName)` (Hashable; registered in `.groupDestinations`, so every stack pushes it; the name shows until the profile answers), `StartConversationPayload {userId}`, `UserRepository` (`profile(userID:)`, `startConversation(with:)`), `RemoteUserRepository` (`Paths.user(id:)` = `/api/users/<id>` failing with `.profileUnavailable`, `Paths.conversations` = `/api/conversations` failing with `.conversationFailed`; `CONVERSATION_LIMIT` -> `.conversationLimit`, `BackendErrorCode.peopleError`; copy in `ErrorMessageMapper+People.swift`, the cap `AppConfig.People.maxConversations` = 200), `MockUserRepository` (over the shared `MockGroupRepository`: a person is whoever any roster names (`displayName(ofUser:)`, in `MockGroupRepository+Direct.swift`, whose stored properties went internal for it), groups in common are Mine minus direct conversations whose roster names them, sorted by name; the own id answers the caller's groups; `startConversation` -> `MockGroupRepository.startDirect(with:name:)`, a private two-member group `MockGroupFixtures.directConversationID(for:)` = `mock-dm-<userId>` named after the person, the caller `.member`, both permissions off, the same group on a repeat; `MockGroupFixtures.isDirectConversation(_:)` is the L4 stand-in for `kind`), `UserProfileViewModel` (`load()`, which keeps a loaded profile on screen while the view's task re-runs it on the way back from a pushed group and when that reload fails, as the event detail keeps its participants (review, 2026-09-29); `state` loading/loaded/failed, `displayName`, `isSelf`, `canMessage` = signed in, not self and not reached from the conversation itself (`UserProfileDestination.context: GroupDetailContext`, `.fromChat` from a chat's info button through `Counterpart.profile(context:)`: that chat is one Back away and "Message" would only push it again, the `showsOpenChat` rule; found in review 2026-09-29), `message()` = `LostRace.attemptTwice` -> `myGroups.add` -> `navigation.open(chat:)`; errors via `GroupErrorReporter` (the shared `ErrorCenter` since 2026-11-08); logs `Profile <userId> opened` once and `Conversation <groupId> started with <userId>`, ids only), `UserProfileView` (`ContentScreen`; `AvatarCircle` + `ScreenTitle`, inline nav title = the name; "Message" `lilyProminentButton` with `Symbols.chat`, identifier `profile-message`, hidden for self and guests; `SectionTitle` "Groups in common" over `SharedGroupRow`s (`GroupRowContent`, the row `GroupRow` now draws through, pushing `group.ref`; container identifier `profile-shared-groups` (removed 2026-11-02)), "No groups in common yet", a compact failed state with Try again), `PersonRow<Badge>` (avatar + `AppBranding.People.name(_:isSelf:)` + badge; a `.plain` `NavigationLink` to the profile unless `isSelf`; `MemberRow` and `ParticipantRow` are built on it and set their identifiers on it). **Event participants:** `EventParticipant {userId, displayName, joinedAt, isHost}` (`Features/Events/Models`), `EventRepository.participants(eventId:)` (remote `GET Paths.participants(eventId:)` decoding `Page<EventParticipant>` `{items}`, fallback `.eventsUnavailable`; mock: the host first (`event.hostUserId ?? MockGroupFixtures.memberID(for: hostName)`, so a game the caller created lists them as host once), then `participantCount - 1` names from `MockEventFixtures.participantNames(for:count:)` (`MockEventFixtures+Participants.swift`, rotated by the id's scalar sum so neighbouring fixtures differ and every launch agrees), then the caller as "You" when `participates`; fixtures keep `hostUserId: nil`, so in the mock the host line never links and the "Who's in" host row is the way to a profile). `EventDetailViewModel.participants`/`isLoadingParticipants`/`showsParticipants` (= signed in) / `hostProfile` (host id known, caller signed in, not the host) / `isSelf(_:)`; `loadParticipants()` runs from the view's `.task`, after a successful join or leave and after the refetch that follows a refusal, and a failure reaches the popup (`.eventsUnavailable`) while the last list stays. `EventDetailView`: `titleBlock` (a `ScreenTitle` without subtitle plus `ScreenSubtitle`, new in `ScreenTitle.swift`, as a `NavigationLink` with a `Symbols.chevron` when `hostProfile` is set, identifier `event-host` (removed 2026-11-02)) and `participantsSection` ("Who's in" in `LilyTheme.Fonts.cardTitle`, rows on the screen, not in a card, so the glass avatars never nest in glass). **Roster rule:** `GroupAccess.canSeeMembers(in: group)` (a function now, like `canCreateEvents(in:)`, because `.full` does not carry the visibility) = `isMember || (self != .guest && group.isPublic)`; `GroupAccess.isMember` is new; `GroupDetailView` shows the picker and builds `MembersViewModel` under it; `MembersViewModel.actions(for:)` answers `[]` unless `access.isMember`, `showsBans` stays `canEdit`; `MockGroupRepository.members(id:)` answers a public roster to any signed-in caller without a "You" row and `.sessionExpired` to a guest (the backend's 401). `MessageBubble`: another sender's avatar and name are `.plain` `NavigationLink`s to their profile (`profileLink` over the `profile` destination `ChatTranscript` takes from `ChatViewModel.profile(of:)`; the avatar's is `accessibilityHidden`, the name's speaks for both); the bubble, its text and its context menu are unchanged, so `LilyGroupsTests/testOpenChatSendShowsOwnBubble` still asserts the text. **Statistics:** no `profile_viewed`: Laurel's `InteractionKind` has no `PROFILE_VIEWED` and refuses kinds it does not mark client-reportable, and `Interaction` has no column for a target user, so the plan's "skip it if it needs a column" applied. **Tab icons (from the L3 experiment, 2026-09-29):** V2 at light weight: `Symbols.home/explore/chat/profile` = `house`, `binoculars`, `message`, `person` (`chat` also serves the group detail's "Open chat", the profile's "Message" and the empty chat), `DesignTokens.TabBar.symbolWeight = .light` (`DesignTokens+Shell.swift`, `import UIKit`) (superseded 2026-12-03: `.bold`, and `Symbols.explore` is `magnifyingglass`; `design-and-ui.md`). Mechanism, measured on the unselected house glyph: `Tab(_:systemImage:)` draws symbols at the bar's own heavy weight (heavier than a `.bold` `UIImage`) and renders most of them (`message`, `person`, `binoculars`, `person.crop.circle`, `bubble.left.and.bubble.right`, `safari`) as `.fill` in **both** states, only `house` toggling; `.environment(\.symbolVariants, .none)` on the `TabView` is ignored, on the label's `Image(systemName:)` it is honoured (outline in both states) but the weight becomes the bar's medium; `.fontWeight(.light)` on the label image is ignored; `UIImageView.appearance(whenContainedInInstancesOf: [UITabBar.self]).preferredSymbolConfiguration` is ignored. **What works** is `MainTabView.tabLabel`: `Label { Text(title) } icon: { Image(uiImage: UIImage(systemName:withConfiguration: UIImage.SymbolConfiguration(weight:)) ?? UIImage()).renderingMode(.template) }` inside `Tab(value:content:label:)`: the weight is honoured, a `UIImage` symbol is never auto-filled, the glyph keeps the bar's point size, badge, tint and capsule render as before, and XCUITest still finds tabs by title (`openHomeTab()`/`openChatsTab()`). Never add the experiment's `-tab-icons` arguments. Tests: `lilyTests/People/*` (`UserProfileViewModelTests` over `GroupHarness` + `FakeUserRepository` (`lilyTests/Support/PeopleDoubles.swift`), `RemoteUserRepositoryTests` over `ContractSamples.userProfile/.ownProfileWithoutGroups/.conversation` (the L5 `kind`/`counterpart` keys already on the wire, ignored) in `PeopleFixtures.swift`, `MockUserRepositoryTests`), `EventDetailParticipantsTests` (the main detail suite is at its file limit), `AppDependenciesPeopleTests`, the participants cases in `RemoteEventRepositoryTests` (`ContractSamples.eventParticipants`) and `MockEventRepositoryParticipationTests`, the roster cases in `GroupAccessTests`, `MembersViewModelTests` and `MockGroupRepositoryTests`, the new cases in `ErrorHandlingTests`. UI: **`LilyPeopleTests`** (`testEventDetailListsParticipantsAndOpensAProfile`, `testPublicGroupRosterIsVisibleToNonMembers`; its own class because `LilyGroupsTests` sits at the type-body limit; the Explore carousel's second column peeks in at the right edge, so a tile there needs one `swipeLeft()` on `app.scrollViews["group-carousel"]` before it is hittable). **Container identifiers stamp their rows:** `.accessibilityIdentifier` on a `VStack` that is not itself an accessibility element is applied to every child element and wins over the rows' own, so `MembersList`'s rows all answered `members-list` and no `member-row-<id>` existed (seen in an `app.debugDescription` dump, 2026-09-29); `.accessibilityElement(children: .contain)` before the identifier makes the container its own `Other` element and lets the rows keep theirs (`MembersList`, the profile's shared-group rows) (the profile's container removed with its identifier 2026-11-02; `MembersList` keeps it). A `PersonRow` sets its identifier on the link itself for the same reason.
- **Direct conversations (2026-09-29, slice L5 of the people plan; completes it).** A conversation **is a `SportGroup` of kind `direct`**: `SportGroup.kind: GroupKind` (`group` | `direct` | `unknown(String)` since 2026-10-04, `Features/Groups/Models/GroupKind.swift`) and `counterpart: Counterpart?` (`{userId, displayName}`, `profile` -> `UserProfileDestination`), plus `isDirect`; `SportGroup` now declares `CodingKeys` and a hand-written `init(from:)` whose one difference from the synthesized one is `decodeIfPresent(GroupKind.self, forKey: .kind) ?? .group`, so every fixture and sample without `kind` keeps decoding while the synthesized encoder still writes it (`ContractSamples.group` ends with `"kind":"group"` like Laurel's `GroupResponse`; `minimalGroup` has none; `ContractSamples.conversation` carries `"kind":"direct"` + `counterpart`). The backend fixes the rest of a conversation (name = the person, private, 2/2, epoch 1, both permissions off, `member` both sides), so `group.name` is the person everywhere. **`communities` vs `groups`:** `MyGroupsStore.communities` = `groups.filter(\.isCommunity)` (`kind == .group`; `!isDirect` until 2026-10-04, when unknown kinds arrived) is what "your groups" means (Home's rows through `GroupListViewModel(.mine)`, which projects `communities` and judges `isInitialLoad` on them; `eligibleForEvents`; `CreateEventViewModel.belongsToGroups`; the invite mock's candidate rosters keep `isCommunity` only), `groups` (everything) feeds `ChatsView`, `UnreadCenter.apply` and `RealtimeSessionController.syncRooms`; `MyGroupsStore.add` places a conversation by activity like any group. `GroupAccess.conversation` is the case for a direct group the caller is in (`init` checks `group.isDirect && group.isMember` before the role): `isMember`/`canChat`/`canSeeMembers(in:)` true, `canLeave` is `role.map { $0 != .owner } ?? false` (nil role, so false), edit/delete/roles/invite/create/remove/ban false; `GroupActionRow` handles it with `.member` (it is never shown: `GroupDestinations.detail(for:context:)` renders `UserProfileView` for a direct group, so neither a `SportGroup` nor a `GroupInfoDestination` push can open a detail for one). Rows: `SportGroup.caption(suffix:)` answers "Direct message[ · Active today]" (`AppBranding.People.directMessage`) for a conversation, and `GroupRow` draws it through `GroupRowContent(name: counterpart.displayName, visibility: nil, ..., isPerson: true)` (accent avatar as on `PersonRow` and the profile, no glyph; `visibility` is optional now, `SharedGroupRow` unchanged). `ChatView`: `.navigationSubtitle(ifPresent: viewModel.subtitle)` (a private `@ViewBuilder` extension; `ChatViewModel+Conversation.swift` answers `nil` for a conversation, else the member count; the same file's `profile(of:)` frames a sender's profile for `MessageBubble`, `.fromChat` for the conversation's counterpart, so neither the info button nor her bubbles offer a "Message" back into the room; review, 2026-09-29) and `infoButton` pushes `counterpart.profile(context: .fromChat)` (label `AppBranding.profileTitle`; that profile hides "Message", see the L4 note) or `GroupInfoDestination`, identifier `chat-title` either way; `ChatViewModel+Live` needed nothing (`member_left`/`group_deleted` cannot happen in a conversation, `SystemMessageRow` never appears there). Realtime: a `membership_changed(joined)` for a group Mine has never seen (the other side started the conversation) only records a change and notes the epoch; no read, no warning, and the room is subscribed once the reload lists it (`RealtimeConversationRoutingTests`). **Mock:** `MockGroupFixtures.martaConversationID` = `mock-dm-mock-user-marta` (`conversationCounterpart`; `ownerName` Marta, started 14 days ago, `lastMessageAt` = `MockChatFixtures.conversationLastMessageAge` (2 h) ago, `hasUnread: true`, roster = Marta), built by `martaConversation(now:)` and appended after the six templates, so Mine is Kickers, Marta, Runners, Padel and the Chats badge starts at 3 (two unread rooms + the inbox); `MockChatFixtures.conversationLines` are its six rows (Marta's last three unread, no system row, ending 2 h before launch; `rowCount(for:)` and `messages(...)` branch on the id); `MockGroupRepository.startDirect(with:name:)` builds the conversation through `MockGroupFixtures.conversation(with:startedBy:at:membership:lastMessageId:lastMessageAt:)`, the one place the mock spells out a direct group's fixed shape (the Marta fixture comes from it too; review, 2026-09-29), and replays the fixture for Marta, so `MockUserRepositoryTests` creates with Jonas and replays with Marta; `MockGroupFixtures.isDirectConversation(_:)` is gone (`kind` replaced it), `directConversationID(for:)` stays; `AppConfig.Groups.mockGroupCount` (6) counts communities (removed 2026-11-02). Tests: `GroupModelsTests` (missing `kind` -> `.group`, the conversation's `kind`/`counterpart`, an encode/decode round trip), `GroupAccessTests` (`.conversation` cases), `MyGroupsStoreTests.communitiesLeaveTheConversationsToGroups`, `GroupListViewModelTests.mineLeavesTheConversationsOut`, `SportGroupCaptionTests.aConversationReadsDirectMessage`, `ChatViewModelConversationTests`, `RealtimeConversationRoutingTests`, `MockGroupRepositoryTests.theMartaConversationIsAFixtureThatStartDirectReplays`, `MockChatRepositoryTests.theConversationWithMartaHasItsOwnLines`, `MockInviteRepositoryTests.aConversationIsNoSharedGroup`, `MembersViewModelTests.aConversationsRosterOffersNoActions`; `conversationFixture(id:name:counterpartID:lastMessageAt:)` in `PeopleFixtures.swift` is the direct fixture. UI: `LilyPeopleTests/testProfileMessageButtonOpensAConversation` (Jonas, the first non-host of "Sunset 5-a-side" and nobody's conversation yet: Who's in -> profile -> Message -> a chat with `chat-composer` titled "Jonas" on the Chats stack -> back -> `group-row-mock-dm-mock-user-jonas` captioned "Direct message") and `testChatsTabListsTheConversationWithMarta` (`group-row-mock-dm-mock-user-marta` -> chat "Marta" with her lines -> `chat-title` -> her profile ("Groups in common", no `profile-message`) -> back twice -> Home lists Kickers, not her). A `#require(collection.first(where: \.isDirect))` does not compile ("call can throw, but it is not marked with 'try'", the macro's expansion of the key-path function); write the closure `first { $0.isDirect }`. Screenshots (2026-09-29, `/tmp/lily-people-impl/l5-shots`): the Chats tab with the Marta row (accent "M", "Direct message · Active today", dot, badge 3), the conversation, her profile from the info button, Home without her, and the event form's Group menu without her all rendered as intended; the one fix from the pass was in the fixture: at the rooms' shared nine-minute spacing every line of hers fell outside `AppConfig.Chat.groupingWindow` and carried its own name and avatar, so the conversation's lines are two minutes apart (`secondsBetweenConversationLines`) and her last three draw as one run.
- **Push notifications (2026-10-02; plan `~/.claude/projects/-Users-makshr-lily/groups-plan/push-plan.md`, the contract with Laurel and rose).** `Core/Push/{Models,Interfaces,Implementations}` + `PushCoordinator`, `App/LilyAppDelegate` (`@UIApplicationDelegateAdaptor` in `LilyApp`; `UNUserNotificationCenterDelegate` methods are `nonisolated` and hand only the `eventId` string to the main actor, because `UNNotificationResponse` and its `userInfo` are not `Sendable`), `App/AppDependencies+Push.swift` (`PushDependencies`: registrar, device repository, `EventOpener`, coordinator) and `+Events.swift` (the event view-model factories moved there: `AppDependencies.swift` had hit the 300-line and 200-line limits). Rules: **`SessionObserver.sessionWillEnd() async`** (default empty) runs before the state flips, awaited by `SessionController.signOut()`, so the coordinator's `DELETE /api/me/devices/{token}` still carries the Bearer (`identity.currentUserID` is nil by `sessionDidEnd`), capped at `AppConfig.Push.unregisterTimeout` (3 s) through `Deadline.within` (`Core/Concurrency/Deadline.swift`: two unstructured tasks, the first outcome wins and the loser is cancelled but not awaited, because a request that ignores cancellation (`RequestHold.wait()` in tests, a stalled socket) must not hold a sign-out, which a task group waiting for it would), so a stalled network never holds a sign-out; the permission is asked **when a signed-in user enters the app** (`AppRootView.syncAccountAndRealtime` (now `ShellSync.run`, 2026-10-14) calls `offerReminders()` before `sync()` for an active, signed-in run; the user asked for this on 2026-10-02 after the first cut asked only after a join) and again **after a successful join or create** as the fallback (`PushOptIn`, `EventDetailViewModel.update` when `wantsToParticipate`, `CreateEventViewModel.accept`, which became async); both are no-ops once the system has an answer, guests are never asked, and never under `-mock-events`, where `MockPushRegistrar` grants without a prompt (so every UI test's join stays alert-free) unless `-system-push` is added; a registration is repeated only for a new token, another user or after `AppConfig.Push.reregisterInterval` (24 h; `LastDeviceRegistration` in `UserDefaults`); `PushEventRelay` bridges the delegate (created before the composition root) and the coordinator: a tap before the handler is set waits in the relay's `pendingTap`, a tap before the session restored waits in the coordinator until `AppRootView`'s restore task calls `openPendingTap()` (since 2026-12-18 `handleTap` itself waits for the session check and then opens, see the entry of that date); `EventOpener` (`Features/Events/Services`) is the one fetch-and-push for the inbox card and a tap (`openInChat`, or `openInHome` without the chat flag). The entitlements file is `lily.entitlements` **at the repository root**, not under `lily/` (a synchronized group would copy it into the bundle), as `CODE_SIGN_ENTITLEMENTS` of the **Release** configuration only (a `.pbxproj` edit); since 2026-10-17 the Debug configuration signs with `lily.debug.entitlements`, an empty dictionary, because a personal (free) Apple ID team cannot provision Push Notifications and the user's device build failed with "Personal development teams … do not support the Push Notifications capability" followed by "No profiles for 'iris.lily' were found" (a debug build therefore never registers for push, which `PushCoordinator` logs and survives; testing push on a device needs a paid team and `aps-environment` added to the debug file); CI's `CODE_SIGNING_ALLOWED=NO` never exercises it, so a plain `xcodebuild build` for the simulator was run once to prove it signs (`lily.app.xcent` in the intermediates); an unsigned build logs `Device registration failed: refused("no valid “aps-environment” entitlement string found for application")` under `push` and carries on, which is the expected line in a `ci.sh` run and in a `-system-push` session on an unsigned build. Verified on the simulator 2026-10-02 with a throwaway UI test (`-system-push`, join, the system prompt's Allow, then `xcrun simctl push <udid> iris.lily payload.json` from the shell while the test waited up to 120 s for a springboard element whose label contains the body text, tapped it and found the detail): the prompt appears right after the join (the control is released before it, so it never spins behind the alert), the banner shows over Explore with the app in the foreground, the tap lands on the game's detail on the Chats stack. A class-level `-only-testing:lilyUITests/<Class>` once executed zero tests for a freshly added class while the method-level identifier ran it; check `Executed N tests` before trusting a green run. Tests: `PushCoordinatorTests` over `PushHarness` (`lilyTests/Support/PushDoubles.swift`: `FakePushRegistrar`, `FakeDeviceRepository`, a `DateClock` (`DateBox` until 2026-10-14); the harness builds the coordinator in `init` because the relay's tap handler must exist before a test taps), `PushEventRelayTests`, `PushModelsTests`, `DeviceRepositoryTests`, `EventOpenerTests`, `AppDependenciesPushTests`, the will-end case in `SessionObserverTests`; `NavigationPath.count` in a test needs `import SwiftUI` (member import visibility). Nothing here is reachable end to end until the user has an Apple Developer Program team and the APNs key in rose's secret.
- **A refused token is not asked for again this launch (2026-10-20).** The debug build on the user's phone logged `Device registration failed: refused("no valid aps-environment entitlement string found for application")` on the launch and again on the next foreground: `lily.debug.entitlements` is an empty dict (the Debug configuration's `CODE_SIGN_ENTITLEMENTS`), so `registerForRemoteNotifications` is refused every time and every shell sync asked again. `PushCoordinator` now remembers a `PushRegistrationError.refused` for the process (`tokenRefused`): the first refusal is the one warning, later syncs log at debug, the next launch asks again (a refusal for a lost APNs connection is also sticky until then; the system does not call back by itself once it can, and a reminder registered a launch late is the accepted cost). The refusal itself goes away when the App ID has Push Notifications enabled and `aps-environment` joins the debug entitlements; until the Apple Developer steps are done, leave it. Test: `PushCoordinatorTests.aRefusedTokenIsNotAskedForAgainThisLaunch`.
- **The Chats list moves a room up as soon as a line lands in it (2026-10-23, on the user's "chats should be sorted by the last message, the latest on top").** Laurel's Mine is ordered by last message already (`MINE_ORDER`), but the app never moved a room between loads, so a send or a live line left the room where it was until the next reload. `MyGroupsStore.noteMessage` (the `RoomActivityRecorder` interface) puts a room whose new line is later than its `lastMessageAt` where `SportGroup.mineOrder` puts it, at the top for the newest; it is fed by the room cache whenever a room is stored with a new last message (a send, a live line, a catch-up: `InMemoryChatHistoryCache(activity:)`) and by the realtime controller for every live line, cached room or not. A load that left before a line was noted keeps the later last message (`SportGroup.keepingLaterLastMessage`), so the answer does not put the room back down. The mock's group repository moves its last message on every posted line, as the backend's bookkeeping does, and a mock room's rows end at its group's `lastMessageAt` (its creation for a silent one): they ended nine minutes before the room was first opened, so opening Runners or Padel put it on top. Ties fall to the name, then the id, as in Laurel. A room that moves past `AppConfig.Realtime.maxRoomSubscriptions` changes which rooms are subscribed between loads, as a reload would. Tests: `MyGroupsStoreTests.aLaterMessageMovesItsRoomToTheTop`, `aLoadKeepsALaterMessageNotedWhileItWasOut`, `ChatHistoryCacheActivityTests`, `RealtimeRoomActivityTests`, `MockGroupRepositoryTests.aPostedLineMovesTheRoomsLastMessage`, `LilyChatTests.testSendingInARoomMovesItToTheTopOfChats`.
- **An invite answer whose outcome is unknown is read back (2026-11-01, deep-review finding L081).** A `.network` or `.inviteActionFailed` on Accept or Decline reloads the inbox before the popup (`InboxViewModel` through `LostAnswer`, the store's `reload()` as the read-back so the store stays the one source); a card the backend already shows answered as asked reports nothing and, for an accept, reloads Mine and, when the card is a tournament invite, bumps `tournamentChanges` as a direct accept does (the page names no group or tournament, so nothing opens, as in the "accepted into nothing" branch); a card still pending shows the popup; the verdict reload (`inviteNotPending`, `inviteExpired`) now runs through the same read-back (`isWorthAnotherLook`), before the popup instead of after. A failed reload reports `.inboxUnavailable` through the store and the write's error replaces it (one popup, since `ErrorCenter.report` replaces `current` within the turn; two "Presenting error" lines). Supersedes the test comment "an unknown outcome is shown and nothing is refetched" (`aLostConnectionIsShownWithoutAReload`, bd5cd5a). Tests: `InboxViewModelTests.aLostAnswerIsReadBackAndAPendingCardReachesThePopup`, `aLostAnswerWhoseReadBackShowsTheInviteAcceptedReloadsMineAndReportsNothing`, `aFiveHundredOnADeclineIsReadBack`, `aLostAnswerWhoseReadBackFailsReachesThePopup`, `InboxViewModelTournamentTests.aLostAnswerWhoseReadBackShowsTheInviteAcceptedBumpsTheListsAndReloadsMine`.
- **The inbox's caller guards are pinned (2026-11-01, deep-review finding L080).** `InboxStoreConcurrencyTests.aReadMarkerForAPreviousCallerIsDropped` (a marker answered after a sign-out leaves `lastReadID` nil, so the next user keeps their dot and badge) and `anEarlierPageForAPreviousCallerIsDropped` (the "Inbox page" line) cover `InboxStore.markRead` and `loadOlder`; no code changed.
- **Staging reports the sandbox (2026-11-01, deep-review finding L031).** `PushEnvironment.current` was `#if DEBUG`, so the Staging build (no `DEBUG`, development-signed with `lily.debug.entitlements`) would have registered a sandbox token as `production`, and Laurel would have posted to api.push.apple.com, got `BadDeviceToken` and forgotten the device, silently, once `aps-environment` is added to the debug entitlements. Now `PushEnvironment.forBuild(AppConfig.Build.configuration)`: Debug and Staging sandbox, Release production; `AppConfig.Build` (`Config/AppConfig+Build.swift`) is the one place that names the kind of build (`#if DEBUG` / `#elseif STAGING` / `#else`). Laurel is unchanged (`ApnsPushSender` picks the host from the value). A Release run from Xcode on a device still says production; Staging is the run for that. Tests: `PushModelsTests.aBuildRunFromXcodeRegistersWithTheSandbox`, `anArchivedReleaseRegistersWithProduction`, `theCurrentEnvironmentIsTheSandboxInADebugBuild` (now also pins `AppConfig.Build.configuration == .debug`).
- **Invite statuses are tolerant, visibility stays strict (2026-11-01, deep-review finding L458).** `InviteStatus` conforms to `WireNamedKind` (`pending`, `accepted`, `declined`, `unknown(String)`); an invite whose status this build does not know decodes with the rest of the page and shows its card with neither buttons (`isOpen` false) nor caption (`statusCaption` nil) (2026-11-02: the card itself decides by `statusCaption == nil`, so an invite with an unknown status still shows Accept and Decline; the view does not read `isOpen`. Owner's call whether the card should.); the tournament invite's format is tolerant through `TournamentFormat` (see tournaments.md) and its details line shows the raw name ("Football · swiss · Teams of 5"). `GroupVisibility` stays a strict two-value enum on purpose: it is a binary access rule (`isPublic`, `isListed`, `isLinkable`, the two pickers) and an unknown value would have to be guessed as one side; Laurel's PUBLIC/PRIVATE has no planned growth, so a new visibility would still fail the page, and that is the strict wire enum AGENTS.md names (`MemberRole`, `InviteCandidateSource` and `MembershipChange.Kind` are strict too, outside this finding). `MockInboxRepository` refuses an answer to an unknown status with `inviteNotPending`, as Laurel refuses a non-pending invite. Tests `InboxItemCodingTests.anInviteWithAnUnseenStatusDecodesWithoutButtonsAndKeepsThePage` and `TournamentInboxContractTests.anInviteOfAnUnseenFormatDecodesAndNamesTheFormatAsItCame`.
- **The inbox reference names the four cards (2026-11-02, deep-review finding L013).** The Reference bullet quoted the reminder card as "Game reminder" and named two card kinds; the copy has been "Event reminder" since the 2026-10-18 rename (`AppBranding.Inbox.reminderTitle`) and the tournament invite and match reminder cards (`AppBranding.Inbox.matchReminderTitle`, `InboxItemKind.tournamentInvite`, `.matchReminder`) have existed since 2026-10-04. Corrected in place with a dated marker; `tournaments.md` keeps their description.
- **2026-11-02 (wave 4 of the 2026-10-31 review).** `PushCoordinator` no longer stores the relay or an `unregisterTimeout` (it reads `AppConfig.Push.unregisterTimeout` at the deadline); `PushEventRelay.isWaiting` and `MockDeviceRepository`'s `now` seam are gone (tests settle on the held sleep). The identifiers `feedback-kind`, `inbox-load-earlier`, `profile-shared-groups`, `event-host` and `tournament-organizer` had no UI-test reader and are gone (`OwnerTitleBlock` takes no identifier; the profile's shared-group rows lost the `.accessibilityElement(children: .contain)` that existed for the identifier); `AccessibilityIdentifiers` headers now say a UI test that reads one mirrors the literal.
- **Simplify pass (2026-11-02, wave 4 of the 2026-10-31 review: L229, L230, L231, L232).** `InviteAnswer.isOpen(now:)` is now the one home of "pending and before its deadline": `statusCaption(now:)` answers `nil` through it and `MockInboxRepository.accept` refuses an expired invite through it (before, both re-spelled `expiresAt > now`; the 2026-09-29 sentence "offers Accept / Decline while `isOpen(now:)`" was true only in substance, the card reads `statusCaption == nil`). `InboxStore.isLoading` (test-only since the 2026-10-14 `StoreLoader` refactor) and the Bool `InboxViewModel.loadOlder` answered (never read; the store's stays, asserted by `InboxStoreTests`) are gone; `InboxViewModelTests.aNeverLoadedInboxShowsTheSpinnerFirst` (since 2026-12-10 `InboxListStateTests.aNeverLoadedInboxWaitsFirst`) pins the first frame through the fake's empty `pageRequests`. The day chip's row id is `ChatDayLabel.rowID(for:)`, shared with the chat (`InboxItemCodingTests.theTimelineHidesUnknownKindsAndChipsEachDay`, `ChatTimelineTests.rowIdsAreStable`). Correctness follow-up recorded above at the 2026-11-01 entry: an invite with an unknown status shows Accept and Decline because the card decides by `statusCaption == nil`.
- **Bio and shared history on a profile (2026-11-04, on the user's "add history of common events/tournaments when
  opening another user's profile from the chat window or from the group/tournament; add the user's description there
  too").** `UserProfile` gains `bio?`, `sharedEvents: [EventSummary]` and `sharedTournaments: [TournamentSummary]`
  (`Features/People/Models`; the summaries caption through `AppBranding.Groups.caption` with the day in the new
  `LilyTheme.DateStyles.date`, "Football · 2 Oct 2026 · Tempelhofer Feld" and "Football · Completed · 4 Oct 2026";
  `TournamentSummary.destination` is `TournamentDestination(id:name:)` without a preview, so the detail fetches it).
  `UserProfileView` shows one spinner (removed 2026-12-10, see below: nothing is drawn there and the rest fades in) under the header until the profile answers, then the bio (`profile-bio`) and the
  three sections through one generic `section(_:orElse:_:row:)`; `SharedEventRow` (one combined accessibility element,
  `shared-event-row-<id>`) and `SharedTournamentRow` (`tournament-row-<id>`, a `NavigationLink`) live in
  `SharedHistoryRows.swift` and draw `GroupRowContent` with the sport or the trophy in the mark. The mock
  (`MockUserRepository`) now takes the event, tournament and profile mocks (`GroupRepositories.mock(identity:logger:events:profiles:...)`,
  built in `Repositories.mock`): the games together are the caller's joined games whose participants name the person,
  the tournaments together the tournament mock's rooms both are in with cancelled ones dropped, bios from
  `MockUserFixtures` (Marta's line is Laurel's contract sample's); `ContractSamples.userProfile` is byte for byte
  Laurel's `UserControllerIt` JSON (`sub-2`/Noor now, not `seed-marta`). Tests: `RemoteUserRepositoryTests`
  (`theContractProfileDecodes`, `theHistoryRowsCaptionAndLinkFromTheSummaries`), `AppDependenciesPeopleTests` (Marta's
  bio, Sunset 5-a-side together, the table tennis together, latest first; the caller's own profile), `DateStylesTests`;
  UI: `LilyPeopleTests.testEventDetailListsParticipantsAndOpensAProfile` reads the bio, the game row and opens the
  tournament. Laurel: `DynamoUserProfileService` reads both users' live member rows once (`MemberReader.liveRowsOf`) and
  intersects group and tournament ids from the same rows, `EventService.sharedEvents` intersects the participant rows;
  its note is in `laurel/docs/notes/chat-and-groups.md` under the same date, the contract in `groups-plan/people-plan.md`
  §7. Verified 2026-11-05 (lint, 2,599 unit tests, `LilyPeopleTests` and `LilyProfileTests` on the iPhone simulator;
  screenshots under `reviews/2026-11-05-about-and-history/`, see `profile-and-feedback.md` the same day for the one
  finding). Owed: a native read of the six translations, and Laurel's deploy before the app on a phone shows any of it
  (until then the history arrays decode as empty and the bio as none).
- **Back from a chat opened on a profile returns to the profile (2026-11-05, on the user's "when I open user's profile
  from the tournament/group view and then open chat with the user and after that return back then it moves me to all
  chat windows instead of the previous page").** `UserProfileViewModel.message()` used `navigation.open(chat:)`, which
  switches to the Chats tab and pushes there, so Back landed on the Chats list. Now the view model sets
  `openedConversation` and `UserProfileView` (which gained `dependencies`) pushes the `ChatView` through
  `navigationDestination(item:)` on the stack the profile is on; the conversation still lands in Mine first, so the
  Chats tab lists it. `canMessage` also requires `AppConfig.FeatureFlags.chat` now: with chat off the old fallback
  pushed the direct group, which rendered the same profile again. The view model no longer takes `AppNavigation`.
  Tests: `UserProfileViewModelTests.messageAddsTheConversationToMineAndOpensItsChatInPlace` (and the chatPath
  assertions replaced across the suite), `AppDependenciesPeopleTests`;
  UI: `LilyPeopleTests.testProfileMessageButtonOpensAConversation` now checks Back lands on the profile and finds the
  conversation on the Chats tab after. Screenshots 09/10 under `reviews/2026-11-05-about-and-history/`.

- **The account-deletion notices (2026-11-08).** The two `InboxItemKind`s the deletion backend writes (the
  account-deletion contract §8, `groups-plan/account-deletion-plan.md`) render as inbox cards: `event_cancelled`
  (payload `eventCancelled {eventId, title, startsAt}` — a plain card with the warning mark
  (`Symbols.eventCancelled`), the bolded "%@ was cancelled" sentence and the shared time caption; the event is gone,
  delete-plus-notify, so the card opens nothing) and `group_ownership_transferred` (payload
  `groupOwnershipTransferred {groupId, groupName}` — an `InboxOpenCard` with the owner's crown whose tap opens the
  group on Home through `InboxViewModel.openGroup(for:)`: Mine is reloaded once when the group is not yet held, since
  the caller owns it now; a group Mine never learns reaches the popup as `groupNotFound`). Neither notice is
  answerable: `inviteAnswer` stays `nil` and the mock refuses accept/decline with `inviteNotPending`, like the
  backend. The wire JSON is pinned as the contract samples it (`ContractSamples.inboxEventCancelled` /
  `inboxOwnershipTransferred` in `lilyTests/Support/InboxFixtures.swift`) and tested in `DeletionNoticeTests`; the
  cards bold the one name through `NoticeSentence` over `SentenceEmphasis`, the helper `InviteSentence` now shares.
  Mock fixtures 5 and 6 (`MockInboxFixtures.deletionNotices`: the cancelled "Friday 5-a-side", Sunday Padel Crew
  handed to the caller) join the inbox only under `-mock-deleted-user`, so the default runs' badge, row caption and
  card walks are untouched; `LilyChatTests.testTheDeletionNoticesShowAsInboxCards` walks both cards and the group
  open. Three new catalog keys ("%@ was cancelled", "%@ is now yours", "Open group") in the seven languages; a native
  read is owed with the other recent keys.

- **The profile's pushed chat frees the tab bar itself (2026-11-15).** The 2026-11-05 in-place chat push rides
  `navigationDestination(item:)`, which never moves the bound path, so on a stack whose root registers hides by path
  depth (`TabBarHiding`: Home, Chats) the chat's `hidesTabBarOnCompact()` was never pruned and the bar stayed hidden
  after Back. The pushed `ChatView` now carries `.environment(\.tabBarHiding, nil)`, falling back to the per-screen
  visibility that leaves with the screen — the same cure the group detail's chat push shipped with the same day (the
  lesson's write-up: groups.md, 2026-11-15). Found by the group fix's first UI run; the profile walk never caught it
  because `LilyPeopleTests` reaches profiles from Explore, whose stack registers no hides.
- 2026-11-15 — **Event invites in the inbox** (the event-chats slice): `InboxItemKind.eventInvite` ("event_invite")
  with the tolerant `EventInvitePayload` (event id, title, type, start, place, inviter, status), drawn by
  `EventInviteCard` (the calendar mark, "Noor invited you to …", type · start beneath). Accept answers
  `{item, event}`: the detail opens from the answer's event on Home's stack, `eventChanges` bumps the event lists,
  and Mine reloads when the fresh event says the caller participates (the room rode the acceptance transaction);
  decline mirrors the tournament's, and a decided card's refusal re-syncs through the usual read-back. The mock inbox
  gains the event invite as its newest item (the repository now sorts its fixtures by id, so the builder order stops
  mattering); `LilyChatTests`' inbox-preview pin moved with it on purpose, and `MockInboxRepositoryTests`' paging pins
  were rewritten around the new first page.

- **Notification management in Settings (2026-11-26, on the user's "add an ability to manage notifications in the
  settings").** Settings gains a "Notifications" link row (`settings-notifications`, `Symbols.notifications =
  "bell.badge"`) pushing `NotificationsScreen`: the system permission's state first — not-determined offers "Enable
  notifications" through the existing opt-in; denied explains and opens the system settings
  (`UIApplication.openSettingsURLString`); the status is re-read whenever the app returns active — then, once granted,
  one switch per push kind (`NotificationKind`: `event_reminder`, `match_reminder`, `event_cancelled`) and a footnote
  that invites and messages stay in the app's inbox (the footnote removed the same day, owner's call). A mute is **per device**, like the permission it refines:
  `NotificationPreferences` keeps the muted kinds in `UserDefaults` (`push.mutedKinds`, unknown kinds dropped on read)
  and every device registration now carries them (`DeviceRegistrationPayload.mutedKinds`, sorted;
  `LastDeviceRegistration` compares them, so a flip makes the stored registration stale and the flip's
  `PushSyncing.sync()` — the coordinator — re-registers at once). Laurel stores them on the device row (`mutedKinds`
  string set, request-validated as kind names, at most 8) and `DefaultPushNotifier` filters the user's devices by the
  template's new `kind()` before rendering: the push is skipped per muted device, the inbox item is written as ever
  (the mute silences the banner, never the record). Tests: `NotificationPreferencesTests`,
  `NotificationsViewModelTests`, `PushCoordinatorTests.aChangedMuteRepeatsTheRegistrationWithIt`, the payload coding in
  `PushModelsTests`/`DeviceRepositoryTests`; Laurel `DeviceControllerIt.register_carriesTheMutedKinds`,
  `DeviceItemMapperTest` round trip, `DefaultPushNotifierTest` mute skips; UI
  `LilySettingsTests.testNotificationSwitchesFlipInSettings` (the mock grants on entering the app, so the switches
  show; the test flips a switch and back, since the mutes persist in the simulator's defaults). The seven new catalog
  keys owe a native read like the rest.
- 2026-12-01 — **The Chats tab starts group chats.** A compose button on the Chats root opens the new-chat sheet;
  the chat it creates is a group of kind `group_chat`, listed among the rooms as "Group chat · N members". The
  record is in `groups.md` under the same date.
- 2026-12-05 — **The inbox's cards stand in their place from the first frame of its push** (round 6, found in
  that round's review). The list is anchored at its end (`defaultScrollAnchor(.bottom)`), so an inbox shorter
  than the screen is aligned to the list's end and its cards stand on the bottom safe area. For the first moment
  of a push that area still holds the room of the fading tab bar: the cards stood higher for the first frames
  and settled down once the bar was hidden, as the details' pinned bars did. `InboxView` now wears
  `standsOnTheWindow()` on its list (`Core/UI/Layout/PinnedBottomBar.swift`), after the placeholder overlay,
  which stands with the list. On a compact width the list stands on the window's own bottom inset from the first
  frame; in the split view's detail nothing changes. The cause, the modifier and its rules are in
  `shell-and-navigation.md` under the same date.
  Filmed on the iPhone 17 Pro simulator (iOS 26.5), under
  `~/.claude/projects/-Users-makshr-lily/reviews/2026-12-05-corrections/`. An inbox of two cards (a scratch cut
  of the mock, reverted): `sim-before-short-inbox-drops-frames.png`, without the modifier, the cards stand higher
  for the first frames and settle down; `sim-after-short-inbox-in-place-frames.png`, with it, they stand in place
  from the first frame. The mock's five-card inbox, at open and scrolled to its end, is identical with and
  without the modifier (`sim-final-tree-long-inbox-open-and-end.png`, `sim-before-long-inbox-open-and-end.png`),
  its last card clear of the home indicator. The push and the pop on the tree as it stands:
  `sim-final-tree-inbox-push-frames.png`, `sim-final-tree-inbox-pop-frames.png`. The rules are pinned by
  `WindowFootTests`. (2026-12-06: the modifier adds the window's room as a clear bottom inset in place of
  `safeAreaPadding`, for the chat composer's sake, `shell-and-navigation.md`; the short inbox's "after" sheet and
  the push were filmed again on that form under the same names, the pop and the long-inbox pair remain from the
  padding form, the same layout at rest.) The phone (iOS 27) is not checked.
  **Open, an observation and not a fix:** on the iOS 26.5 simulator an inbox taller than the screen opens at its
  oldest card, the top, not at its newest, despite `defaultScrollAnchor(.bottom)`. It is the same with and
  without this round's change (the two long-inbox sheets above), so it is older than the round. Not fixed here;
  the owner's call. (Answered 2026-12-07, the last entry of that date below: the default anchor places the end
  once, against a layout made before the bars' insets arrive, and a lazy stack then places the viewport by
  heights it guesses; the inbox is a plain stack now and follows its end, `restsOnItsEnd(marker:)`.)
- 2026-12-07 — **Booking notices: five inbox cards, two pushes, two switches (coaches, slice Y5).** The backend
  tells both sides of a coach's booking. The app's part, with the contract in the coaches plan's section 2 and
  Laurel's samples in `/tmp/coaches/contract-samples-laurel.json` (copied into `lilyTests/Support/CoachNoticeSamples.swift`):
  - **Inbox.** `InboxItemKind` gained `booking_requested` (to the coach), `booking_approved` and `booking_declined`
    (to the person who booked), `booking_cancelled` (to the other side) and `booking_reminder` (to both, an hour
    before a confirmed session); the item carries `booking` (`BookingNoticePayload`: both sides' ids and names, the
    offer's name and length, the start, the place, `recipientRole`, and `cancelledBy` on a cancellation). An item
    of one of these kinds without its payload is hidden, as every kind without its payload is; a kind this build
    cannot name stays hidden as before; and in a build without the coaches feature all five are hidden
    (`InboxItem.isVisible(coaches:)`, which `isVisible` asks with `AppConfig.FeatureFlags.coaches`; slice Y6a), so
    they are neither drawn, nor captioned on the Chats row, nor counted by the badge: the pane a card leads to is
    not there. The card (`BookingNoticeCard` over the shared `InboxOpenCard`, the stopwatch
    of the Coaches tab for its mark; `figure.2` since 2026-12-11, the tab's new glyph) reads: what happened as the caption ("Session request", "Session confirmed",
    "Request declined", "Session cancelled", "Session reminder"), who and what in one line with the person and the
    offer in bold ("**Piotr** asks for **Lesson**", "**Running form check** with **Aylin Demir** is confirmed",
    "**Jonas Weber** can't take **Goalkeeper session**", "**Tomasz Nowak** cancels **Padel lesson**", "**Private
    lesson** with **Marta Kowalska**"), the session's day and hours as My sessions words them, and the place. The
    sentences are present tense and name the offer first where a verb would otherwise take the coach's gender
    ("... is confirmed"); the person a cancellation names is whoever cancelled (`cancelledBy`). Unread is the
    inbox's read marker, as for every item. The Chats row's caption is the same sentence (`InboxItem+Caption`).
  - **Where a card leads.** `InboxViewModel.openBooking(for:)` hands the notice's `recipientRole` to
    `BookingNoticeOpening` (`coaches.md`, "Booking notices"): Coaching for a coach's notice, My sessions for a
    booker's, the reminder by the same rule (superseded 2026-12-11, see below: the session's own page, the one
    page over that pane). Nothing is fetched for the card; the pane reads its list again.
    A live item of a booking kind bumps the coaches' change counter (`InboxStore.onLiveItem`, wired in
    `AppDependencies.wireBookingNotices()`), so a pane already on screen follows.
  - **Push.** Two payload kinds, `booking_update` (requested, approved, declined, cancelled) and
    `booking_reminder`, each with `bookingId` and `recipientRole` beside `aps` (`AppConfig.Push.Payload`).
    `PushPayload` parses them into `PushTap.booking(id:role:)`; a payload missing either value is no tap, and a
    role this build cannot name lands on My sessions. `PushCoordinator` opens the tap through the same
    `BookingNoticeOpening`, set after the coordinator is built (`bookingNotices`), behind the session check every
    tap waits for. In a build without the coaches feature a booking payload is no tap at all
    (`PushPayload.tap(from:coaches:)`, the flag by default; slice Y6a), and the opener itself opens nothing there
    and logs one warning, so no way to a notice can select a tab that is not drawn (`shell-and-navigation.md`,
    same date).
  - **Settings.** Notifications gained "Coaching updates" ("When a session is requested, confirmed, declined or
    cancelled") and "Session reminders" ("An hour before a session with a coach or a client"):
    `NotificationKind.bookingUpdate` and `.bookingReminder`, stored and sent as the existing mutes are (the kind's
    wire name in `mutedKinds`). The screen lists `NotificationKind.offered` (all five kinds today: the three it
    had and these two), which leaves the two out of a build without the coaches feature
    (`NotificationKind.isAboutBookings`).
  - **Mock.** The mock inbox reads the coaches world (`MockInboxFixtures+Bookings`): a reminder, a decline and a
    cancellation as snapshots, the approval of the caller's stored session with Aylin, and, only under
    `-mock-coach`, the notice of Piotr's stored request. They are the oldest five items (ids `01J8MOCKNA...`), so
    the cards other walks find without scrolling keep their places. The mock does not light the unread dot for
    them, hide a blocked person's notices, or write a notice when a booking moves in the run.
  - **Tests.** `BookingNoticeTests` (the five samples decode and encode back, the sentences, who a cancellation
    names, `BookingNoticeOpenerTests`: the panes, the stale mark, a coach's notice to someone who is none),
    `BookingPushTests` (the five payloads, a payload missing its ids, the tap opening its pane, the two switches as
    mutes), `AppDependenciesCoachNoticeTests` (the mock inbox's notices open their panes, a live notice makes the
    lists stale), `AppDependenciesInboxTests` (nine items in a plain mock run), and for the build without the
    feature `CoachesFlagTests.theInboxHidesEveryBookingNotice` and `aBookingNotificationAsksForNothing` (slice
    Y6a; pinned by these alone, since the flag is a compile constant and no such screen was rendered); UI
    `LilyCoachReviewTests.testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest` and the two
    switches in `LilySettingsTests.testNotificationSwitchesFlipInSettings`.
  - **Rendered** on the reserved simulator (iPhone 17 Pro class, iOS 26.5): the five cards in English and
    Russian, at the default and the largest accessibility size, the Coaching pane after the request card's tap,
    and the five switches; captures in
    `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y5/`.
  - **Observed in this slice, and fixed by the next entry:** at the largest accessibility size the inbox opened
    on an empty stretch, and its cards showed at the first scroll
    (`built/y5/evidence/inbox-opens-blank-at-the-largest-size.png`). Every card is taller than the screen there,
    and the list was a lazy stack anchored at its end. A plain stack in its place opened on cards at that size,
    but at the default size it stopped about 95 pt short of the list's end
    (`evidence/inbox-as-a-plain-stack-default-size-short-of-its-end.png`), so this slice left the list as it
    was. At the default size the ten-card inbox of this run (`-mock-coach`) opened at its newest card every
    time, which the observation of 2026-12-05 above did not see. Whether the mock inbox of before this slice
    (five cards) opened blank at that size was not checked.
  - **Open:** at the largest size the cards' text column is narrow, the chevron keeping about a fifth of the
    card, so words are hyphenated; that is the shared `InboxOpenCard`.
- 2026-12-07 — **The inbox is a plain stack that rests on its end, and Accept and Decline stack when they do not
  fit (coaches, slice Y6a, the review's fixes; answers the observation of 2026-12-05 above and the one of the
  entry before this).** A shared screen, changed for every card kind.
  - **What it is now.** `InboxView`'s cards stand in a plain `VStack` inside the scroll view, no longer a lazy
    one, followed by a zero-height view with the id `inbox-end`, outside the cards' stack so the scroll view
    always knows where it is. The list wears `restsOnItsEnd(marker:)` (`lily/Core/UI/Layout/RestsOnItsEnd.swift`):
    `defaultScrollAnchor(.bottom)`, a `ScrollPosition` that starts on the bottom edge, and after every change of
    the content's height, of the visible height or of the bars' insets the list is scrolled back to the marker,
    as long as it still follows its end. Whether it follows is the pure rule `ScrollEnd` (same file): `isAtEnd`
    (within `DesignTokens.Layout.atBottomThreshold`, 24 pt, the chat's threshold), `isResized(since:)` and
    `follows(after:followed:)`: a change of size decides nothing, since it is what the list is brought back
    after, and a scroll decides by where it leaves the list. So a reader who scrolled up to earlier cards is
    left there, a scroll back to the end resumes the following, and the system's scroll to the top ends it.
    `standsOnTheWindow()` and the placeholder overlay are as on 2026-12-05.
  - **Why, measured on the reserved simulator (iOS 26.5) in four attempts.** (1) An end marker inside the lazy
    stack, scrolled to when the cards arrive: right with nine and ten cards, at the top with the eleven of
    `-mock-deleted-user`, which failed the gate's `LilyChatTests.testTheDeletionNoticesShowAsInboxCards`
    (`evidence/inbox-first-fix-opened-at-the-top-ui-hierarchy.txt`: the scroll bar at 0 %, the last three cards
    not built); a lazy stack knows the marker only once it has built it. (2) The chat transcript's structure,
    the marker after the lazy stack: right at the default size, blank again at the largest
    (`evidence/inbox-second-attempt-lazy-stack-blank-at-the-largest-size.png`); the empty stretch is the lazy
    stack's, which places the viewport by heights it guesses. (3) A plain stack bound to the marker once: never
    blank, but 116 pt short of its end at every size
    (`evidence/inbox-third-attempt-plain-stack-short-of-its-end.png`; the "about 95 pt" of the entry above).
    From the device's log: the scroll view is laid out first without the bars' insets and anchored at its end
    correctly (offset 1099.3 for 724 pt); when the insets arrive (116 above, 34 below) the offset becomes 867.3
    where 983.3 keeps the end, the top inset taken off twice. Neither the default anchor nor a position bound to
    the marker corrects that. A lazy stack hid it, because its height changes right after and the anchor is
    applied again. (4) The same, following its end: kept. Found on the way: `onScrollGeometryChange` reports
    only the first of two changes of one observed value within an update, and the insets come right behind the
    visible height, so one observer of all the sizes never heard of the insets; the modifier has one observer a
    size.
  - **What it costs.** The inbox's cards are no longer lazy: a page is at most 50 cards
    (`AppConfig.Inbox.pageSize`) of text and glyphs, no images, no work on a card's appearance.
  - **Accept and Decline.** `InboxInviteActions` draws the two capsules side by side while both words fit on one
    line there and under each other otherwise (`ViewThatFits(in: .horizontal)`): squeezed into one row at the
    largest type size each word broke into three lines.
  - **Tests.** `ScrollEndTests` (`lilyTests/UI`, six): `theBarsSettlingAfterAPushDoNotEndTheFollowing` (the push
    as measured: the visible height first, the insets behind it, 116 pt short and still to be brought back),
    `cardsArrivingDoNotEndTheFollowing`, `aScrollAwayFromTheEndEndsTheFollowingAndOneBackToItResumesIt`,
    `aReaderOfEarlierCardsIsLeftWhereTheyAre`, `withinTheThresholdTheListCountsAsOnItsEnd`,
    `theGeometryIsReadAgainstTheVisiblePart`. UI: `LilyChatTests.testTheInboxOpensOnItsNewestCard`
    (`lilyUITests/LilyChatTests+Inbox.swift`): the longest mock inbox (`-mock-deleted-user`) at the default size,
    then the plain mock inbox at the largest (that leg's relaunch drops the argument); the newest card's Decline rests within 100 pt of the screen's foot and can be hit.
    The modifier itself has no unit test. The lesson that let the first fix through every earlier capture and
    inbox walk: a card off screen "exists" all the same, so a test of where a list rests asks for a frame,
    never for existence.
  - **Rendered**, in `~/.claude/projects/-Users-makshr-lily/groups-plan/coaches-design-2026-12-06/built/y6/`:
    six captures at rest, none blank and none short of its end (`24`, `24b`, `24c` at the default size, `20`,
    `23`, `23f` at the largest); the reader's scroll is not undone (`20b`, `20c`, `23b` to `23e`, which also show
    the stacked Accept and Decline). The three failed attempts are under `evidence/` there.
  - **Not checked in this slice:** "Load earlier" (the mock never has a second page); a card landing while the
    inbox is open (pinned by `ScrollEndTests` only); the inbox in the iPad's split view (left to the close-out's
    iPad pass); a tap on the status bar; the phone (iOS 27), since the order in which the insets arrive was
    measured on the 26.5 simulator.
- 2026-12-10 — **No spinner on Chats, in the inbox or on a person's page** (the owner's report 7: "when I open a
  user's page I see a loading icon first", and no loading icon anywhere; the rule, `LoadingSpace`,
  `arrivalFade(on:)` and `LoadPhase` are in `design-and-ui.md`, same date).
  - **A person's page.** `UserProfileView` draws the mark, the name, the navigation title and the Message bar
    from what the opener knew, on the first frame, and they stay outside the fade: the bar hangs on
    `pinnedBottomBar` and `canMessage` reads nothing of the load. Under the header stands a `LoadingSpace`
    where the spinner was; the bio and the three shared sections, or the note with Try again, fade in there on
    `UserProfileViewModel.phase` (`LoadPhase`: the state without its profile). A reload on the way back from a
    pushed group is no new phase, so nothing fades and the rows keep their identity; a retry from the failed
    state waits afresh. Tests: `UserProfileViewModelTests.thePhaseFollowsTheStateWithoutTheProfile` (the phase
    read while the reload's request is held), `aReloadKeepsTheLoadedProfile`,
    `aRetryAfterAFailedProfileLoadWaitsThenShowsTheProfile` (renamed from `…ShowsTheSpinnerThenTheProfile`).
  - **The Chats list.** What stands under the inbox row follows `ConversationList.roomsState(of:)`, a
    `ListState` over Mine (`isInitialLoad`, emptiness judged on rooms of every kind, `loadFailed`), and fades
    from one state to the next. Before, the list asked `isLoading`, so a spinner also stood over an empty
    answer on every reload and over a failed first load on its retry; now only the first load with nothing
    kept is a wait, and the empty lines or the failed line stay through a reload. One state shows an empty
    state where it used to wait, known and left: someone whose last run kept an empty answer and who was
    added to a chat since reads "No chats yet" for the length of Mine's load, then the rooms fade in (Home's
    rule, `MyGroupsStore.isInitialLoad`; `ShellSync` asks Mine right after launch). Tests:
    `ConversationListStateTests` (six: the first load awaited, a conversation alone is content, a failed
    first load, a reload over an empty answer, the rooms and the empty answer kept from the last run).
  - **The inbox.** `InboxViewModel.listState` is the same `ListState` (`isInitialLoad`, emptiness judged on
    the rows, so items of kinds this build cannot draw count for nothing, `loadFailed`). `InboxView` reads it
    once a body, since every read builds the timeline again. The cards the store holds are drawn at once; a
    first page still out leaves the screen bare, and what it brings fades in: the cards inside the scroll
    view, which with its end marker stays outside the fade and so keeps resting on its end (2026-12-07), the
    empty or the failed state in the overlay on the same key. Tests: `InboxListStateTests`
    (`aNeverLoadedInboxWaitsFirst` and `aFailingFirstLoadShowsTheFailureNotTheWait`, moved from
    `InboxViewModelTests` under their "Spinner" names, `theListStateFollowsTheCardsOnScreen`,
    `anInboxOfNothingThisBuildCanDrawIsEmpty`).
  - **What stays:** the system's pull-to-refresh mark on both lists; "Load earlier" and a card's Open are
    disabled while their request is out, nothing moving.
  - **Not seen:** none of the three is among the round's captures
    (`~/.claude/projects/-Users-makshr-lily/reviews/2026-12-10-corrections/shots/`); the review read the code
    (`review/r3-chat.md` and `r5-groups.md` there). `LilyChatTests.testTheInboxOpensOnItsNewestCard` opens on
    cards the Chats tab already loaded, so the inbox's first page arriving while it is open, resting on its
    end as it fades in, is pinned by no test. How glass rows look under an opacity transition (the profile's
    sections) is for a film.
- 2026-12-11 — **A booking's notice opens its session, and the conversation starter drops a second start**
  (the first phase of the coaches round; the screens and the owner's words are in `coaches.md`, the navigation in
  `shell-and-navigation.md`, same date). Nothing is committed by this entry.
  - **Where a notice leads now.** A session has a page of its own (`SessionPageView`, pushed as
    `SessionDestination`), and all three ways to a booking's notice end on it: an inbox card
    (`InboxViewModel.openBooking(for:)`), a tapped notification (`PushCoordinator`, `PushTap.booking(id:role:)`)
    and the request card in the conversation of the two (`BookingRequestCard`). They still go through the one
    opener, `BookingNoticeOpening.open(for:bookingID:from:)`; what changed is its last step:
    `AppNavigation.showCoaches(_:pushing:)` shows the pane of the side the notice was written for (Coaching for
    a coach's, My sessions for a booker's, My sessions for a coach's notice when the caller turns out to be no
    coach) from its root with the session's page as the one page over it. Before, the notice landed on the pane
    and the reader looked for the session there. Back from the page leads to that pane. The page takes the id
    and the side the notice named and nothing else, so a coach's session opened this way waits for its own read
    (`GET /api/bookings/{id}`); a booker's draws at once from the bookings store when the store holds it. As
    before nothing is fetched by the card itself, the opener bumps the coaches' change counter first, and a
    build without the Coaches tab opens nothing. A notice about the session that already stands alone over its
    pane shows it and pushes nothing, so a second tap on the chat's card no longer lands twice.
  - **What the cards say to VoiceOver.** Both the inbox card's open label and the chat card's chevron read "Open
    session" (`AppBranding.Coaches.SessionPage.open`), whichever side the notice is for; the two labels that
    named a pane, "Open Coaching" and "Open My sessions", left `AppBranding.Coaches.Notice` and the catalog. The
    cards draw as they did, except for their mark: the Coaches tab's glyph, now `figure.2`.
  - **The owner's sentence about the chat card.** "Looks good, let's add it, but remove the 'Open' button from
    the session in the DMs, make the session clickable itself" is about the cards the mock-ups put into a
    conversation for an approval, a decline and a cancel, with Directions, Calendar and Open on them. Those
    cards are the round's second phase (they need Laurel to write a new message kind). What this phase has of
    the sentence: the one card a conversation already carries, the request, was a tap on its whole surface
    already and now leads to the session.
  - **The starter's guard.** `ConversationStarter.start(with:)` drops a start asked for while another is out,
    whoever it is for: it sends nothing, answers `nil`, shows no popup and logs one debug line; a start that
    failed or was cancelled frees it for the next tap. The reason is the screens: each opens the chat the
    starter answers, so a second tap must not open one more over it, and a session's card and page joined the
    profile's "Message" and a coach's chat circle as callers. With the guard in the one place,
    `UserProfileViewModel` and `CoachPageViewModel` lost their own `isStartingConversation` flags. A starter is
    one screen's own, never shared (every `makeConversationStarter()` makes one), since two screens sharing one
    would drop each other's starts. The session screens ask through `SessionMessaging` (`SessionMessenger`),
    which adds the two reasons a booking gives for offering no conversation: chat pulled from the build, and an
    account that is gone.
  - **Tests.** `BookingNoticeTests.aBookersNoticeOpensTheSessionOverMySessionsAndMarksTheListsStale`,
    `aCoachsNoticeOpensTheSessionOverCoachingOnceTheCoachIsKnown`,
    `theStackThatTakesAnothersPlaceBuildsTheSessionAndNotTheOldTopPage`,
    `aNoticeAboutTheSessionThatStandsShowsItAndPushesNothing`;
    `AppDependenciesSessionPageTests.aCoachsNoticeOpensTheRequestsPageWhereItIsAnswered`;
    `ConversationStarterTests.aStartAskedForWhileAnotherIsOutIsDropped`, `aStartThatDidNotAnswerFreesTheStarter`;
    `UserProfileViewModelTests.aSecondTapWhileOneRunsIsDropped` (now held at the repository, not at a flag);
    `SessionMessengerTests` (four). `CoachPageViewModelTests.aSecondTapWhileTheConversationStartsIsDropped` left
    with the page's flag. UI:
    `LilyCoachReviewTests.testARequestsNoticeOpensItsSessionOverCoachingAndItsConversationShowsTheRequest`
    (renamed from `testARequestsNoticeOpensCoachingAndItsConversationShowsTheRequest`).
  - **Not seen.** A push tap (no APNs on a simulator), as on 2026-12-07; the wait of a coach's session opened
    from a notice on a slow network is pinned by `SessionPageViewModelTests.aPageOpenedByItsIdAloneWaitsForItsRead`
    alone.
- 2026-12-11 — **The opener is told whether a notice is news: `BookingNoticeOpening.open(for:bookingID:from:tellingTheLists:)`**
  (the second phase of the coaches round; `coaches.md` and `chat.md`, same date). Nothing is committed by this
  entry.
  - **The parameter.** The protocol's one requirement gained `tellingTheLists: Bool`: whether the booking moved,
    so the coaches' lists are to read again. The three-argument call stays, as an extension that passes `true`,
    so an inbox card (`InboxViewModel.openBooking(for:)`) and a tapped notification (`PushCoordinator`) are
    written as before and still record one change of the coaches' lists per notice: each says that a booking
    moved.
  - **Who passes `false`.** A booking's card in a conversation (`BookingRowView`, which draws the request's card
    and, since this phase, the cards of an approval, a decline and a cancellation). A card that stands in a
    conversation is no news of its booking: it may be weeks old, and it is tapped as often as the reader likes.
    Until now each tap bumped the coaches' change counter, and every coaches screen behind it read again. The
    row that arrives live still marks the lists stale once, by itself (`SystemRowLinks`), and the session's page
    reads its booking as it opens, so nothing is shown stale for it.
  - **What else the opener does is as it was**: the refusal in a build without the Coaches tab comes first, a
    coach's notice settles the caller's own coach before the landing, and the landing is
    `showCoaches(_:pushing:)` with the session's page. A session's page now pushes its conversation on the
    tab's path, so a card tapped in the conversation opened from that page lands on the session anew, where it
    moved nothing before (`shell-and-navigation.md`, same date). The side a card is opened for is no longer
    whose row it is alone: `ChatMessage.bookingSide(of:)` reads it from who posted the row and what happened (`chat.md`).
  - **Tests.** `BookingNoticeOpenerTests.aConversationsCardOpensTheSessionAndMarksNothingStale` (the session's
    page over the pane, the counter where it was); the inbox's and the push's sides are pinned as before
    (`BookingNoticeTests`, `lilyTests/Push/BookingPushTests.swift`). The doubles followed the signature
    (`SpyBookingNoticeOpener` in `lilyTests/Support/CoachScreenDoubles.swift`). UI: the two walks of a confirmed
    session's card (`chat.md`, same date).
- 2026-12-12 — **Four more booking notices: a new time proposed, accepted and declined, and the coach's notes**
  (the third phase of the coaches round; `coaches.md` and `chat.md`, same date). Nothing is committed by this
  entry.
  - **The kinds.** `InboxItemKind` has `booking_time_proposed` (to the side that answers),
    `booking_time_accepted` and `booking_time_declined` (to the side that proposed) and `booking_notes` (to the
    person who booked, once, on the first write), nine booking kinds in all; a name this build does not know
    still decodes. A withdrawal has no inbox kind: it tells nobody there (superseded 2026-12-13, see below:
    `booking_time_withdrawn` tells the side that was asked). An edit of the notes and their
    removal tell nobody either (the wire: `coaches-contact-plan.md`, 3.1, 3.2 and 3.4).
  - **The payload** is the bookings' own (`BookingNoticePayload`) plus the optional `proposedStartsAt`, on the
    three notices about a new time alone. `startsAt` is the session's start as what happened left it: the new
    one once a proposed time was accepted.
  - **What a card says** (`BookingNoticePayload+SessionChanges.swift`). The caption is the conversation's
    card's: a notice of what a `booking_update` row also tells takes its caption from `BookingEvent.title`
    through `InboxItemKind.bookingEvent` ("New time proposed", "New time confirmed", "New time declined",
    "Session notes"; the approval's, the decline's and the cancellation's captions go the same way since this
    phase, the request's and the reminder's stay the notices' own). The sentence names the other side of the
    session, the coach on the notes' notice: "Marta Kowalska proposes a new time for Private lesson", "Piotr
    accepts the new time for Lesson", "Lesson with Piotr keeps its time", "Marta Kowalska leaves notes on
    Private lesson"; none carries a word of the notes, and each is worded so that no verb takes the person's
    gender. The person and the offer are set in bold by the helper the conversation's cards use
    (`BookingCardSentence`). The clock line (`sessionLine(for:now:format:)`) is about the proposed start on a
    proposal and on an acceptance where the notice names it, the session's own on every other; a proposal that
    names its time sets it over "Instead of" the time it would replace, both days spelled by their date
    (`replacedTimeLine(for:format:)`). The Chats row's caption reads the same sentence (`InboxItem+Caption`).
  - **Routing.** A card opens the session's own page over the pane of the caller's side of the booking, and
    the side is read off the notice's two parties (`BookingNoticePayload.side(of:)`: the caller's id against
    `coachId` and `bookerId`), never off its kind, since a new time is proposed and answered by either side.
    Where neither party is the caller's (a mock's notice names the caller by a marker, a guest has no id) it is
    the side the notice was written for, `recipientRole`, which was the rule for every kind until now.
    `InboxViewModel` takes the identity for it (`AppDependencies.makeInboxViewModel`). The tap still tells the
    coaches' lists (`tellingTheLists` at its default), as every inbox notice does.
  - **Push needs no new kind.** The three notices about a new time and the notes go out under
    `booking_update` with copy of their own on Laurel's side, so the app's payload routing is untouched
    (`PushPayload.tap(from:coaches:)`: a tap opens the session by the payload's `recipientRole`, as before), and
    `NotificationKind` changed in its doc comment alone. The caption of the switch that mutes them in Settings,
    "Coaching updates", now names them: "Session requests and answers, cancellations, new times and notes" (it
    was "When a session is requested, confirmed, declined or cancelled").
  - **Mock.** `MockInboxFixtures+Bookings` adds, for bookings the mock world holds as the run starts, Marta's
    notes on the session of six days ago and the new time she proposes for the later Saturday session and,
    under `-mock-coach`, the new time Felix proposes. The inbox is filled once: a notice stays when the notes
    are taken down or the proposal is answered later in the run, and no fixture tells of an accepted or a
    declined time. The three are stamped as old as the approval's notice, not at the hour the world says, so
    the cards the inbox opens on stay where they were.
  - **Tests.** `BookingSessionChangeNoticeTests` (eight: `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame`,
    `eachNoticeSaysWhatWasProposedAndWhomItIsFor`, `theCardSaysWhoAndWhat`,
    `aNoticeIsNamedByTheEventItsRowTells`, `eachNoticeShowsTheTimeItIsAbout`,
    `aTapOpensTheSessionOnTheReadersOwnSide`, `aKindThisBuildCannotNameIsStillTolerated`,
    `theirPushesRouteAsEveryBookingUpdate`), `BookingSessionChangeNoticeTimeTests`
    (`aProposalsNoticeNamesBothItsDaysByTheDate`, `aNewTimeAcceptedIsReadOffTheSessionThatMoved`,
    `theSwitchThatMutesThemNamesThem`), and through the composition root
    `AppDependenciesCoachNoticeTests.theNoticesOfANewTimeAndOfTheNotesOpenTheirSessions`. UI:
    `LilyCoachBookingTests.testTheInboxTellsOfANewTimeAndItsNoticeOpensTheSession`
    (`lilyUITests/LilyCoachBookingTests+NewTimeTold.swift`). No UI test taps the notes' notice or the coach's
    notice of Felix's proposal, and a push tap is unseen as before (no APNs on a simulator).
- 2026-12-12 — **Four notices about a pack of sessions, and a push that names a pack and no booking** (the
  fourth phase of the coaches round, session packs; the feature's record is `coaches.md`, "Phase 4", and the
  conversation's rows are in `chat.md`, both same date; the wire is `coaches-contact-plan.md`, 4.2 and 4.4).
  Nothing is committed by this entry.
  - **The kinds.** `InboxItemKind` has `pack_requested` (to the coach), `pack_approved` and `pack_declined` (to
    the person who asked) and `pack_closed` (to the side that did not close), twenty known kinds in all; a
    name this build does not know still decodes and goes back out under its name. A request taken back before
    the coach answered has a row in the conversation and no inbox kind: it tells nobody here (superseded
    2026-12-13, see below: `pack_cancelled` tells the coach). A pack the
    backend closes by itself once every session of it is behind tells nobody anywhere.
  - **The payload.** An item of the four kinds carries `pack`, a `PackNoticePayload` (`InboxItem.pack`), beside
    the `booking` the nine booking kinds carry. Only the three ids are counted on: `packId`, `coachId`,
    `bookerId`. Everything else is optional and draws what it has: `coachName`, `bookerName`, `offerName`,
    `sessions` (the pack's size), `price` (the whole pack's), `recipientRole` (the side the notice was written
    for; a side a newer backend names is kept as it came) and, on a close alone, `closedBy`. What is absent is
    left off again when the item is encoded. A pack's notice is judged by its pack: one of the four kinds
    without `pack`, or with a booking in its place, draws nothing, counts nothing and has no caption, and so
    does any of them in a build without the coaches feature (`InboxItem.isVisible(coaches:)`).
  - **What a card says** (`PackNoticeCard`, `InboxItemRow+Packs.swift`, on the shared `InboxOpenCard` with the
    coaches' glyph). The caption is the conversation's card's, read through `InboxItemKind.packEvent` off
    `PackEvent.title`: "Pack requested", "Pack confirmed", "Pack declined", "Pack closed". The sentence is the
    line that card has for the side that did not act, which is the side a notice goes to
    (`PackRef.updateSentence(isOwn: false, …)`): "Piotr asks for a pack of Lesson", "Marta Kowalska confirms
    the pack of Private lesson", "… declines the pack of …", "… closes the pack of …" (superseded 2026-12-13,
    see below: the notice's own four sentences, "Piotr asks for the Lesson pack"). It names the person who
    asked on a request, the coach on an answer and whoever closed on a close (`closedBy`; where the notice
    does not say, the other side, since a close is told to the side that did not close), with the person and
    the offer in bold by the helper the booking cards use (`BookingCardSentence`). Under it the pack's size and
    price in one line beside the price glyph ("5 sessions · €210", `termsLine`) (changed 2026-12-13, see
    below: "5 sessions for €210" beside the pack's glyph). A notice that names no person
    or no offer keeps the caption and that line. The Chats row's caption (`InboxItem+Caption`) is the same
    sentence, and the caption's words alone ("Pack confirmed") where there is no sentence.
  - **Routing: the pane, not the pack.** A pack has no page of its own. The card's tap is
    `InboxViewModel.openPack(for:)` (one at a time, as the other cards), which asks `PackNoticeOpening`
    (`AppDependencies.packNotices`) to open for the reader's side. The side is `PackNoticePayload.side(of:)`:
    the one the notice was written for, where the backend names a side this build knows; else the coach's
    exactly when the caller's id is the pack's `coachId`, and the booker's for everyone else. (A booking's
    notice reads the caller's id against its two parties first and `recipientRole` second; a pack's goes the
    other way round.) The opener is the bookings' own object: `BookingNoticeOpener` meets both protocols, and
    `packNotices` hands out `coaches.bookingNotices`. It records one change of the coaches' lists, which the
    packs' store is judged against too, settles whether the caller is a coach for a notice to the coach's
    side (a coach the store holds is read only when stale, an answer of "no coach" is asked for again), and
    lands on the root of the pane with `AppNavigation.showCoaches(_:)`: Coaching for the coach's side while
    the caller is a coach, My sessions for everyone else (`BookingRole.noticePane(callerIsCoach:)`, one rule
    for a booking's notice and a pack's), whatever was pushed on the tab giving way. Someone a notice calls a
    coach who is none lands on My sessions, with a warning in the log. The card's chevron says the same for
    VoiceOver in words ("Open my coaching", "Open my sessions": `InboxViewModel.openLabel(for:)`), as the
    opener would land the tap at that moment. In a build without the Coaches tab nothing opens.
  - **Not "at the pack": the owner's open call.** The plan's 4.3 has a card open the pane "at the pack". The
    app lands on the pane and goes no further: the pack's id is logged and otherwise unused, nothing scrolls
    to a pack or marks one. A pack that ended (declined, withdrawn, closed) is listed on neither pane, so a
    `pack_declined` or a `pack_closed` notice lands on a pane that does not show its pack. Whether an ended
    pack should stand somewhere, and a notice lead to it, is the owner's to decide (the contract's 4.4).
  - **A live notice** makes everything of coaches stale, the packs with it: `InboxStore.onLiveItem` records a
    change for an item that carries a booking or a pack (`AppDependencies.wireBookingNotices()`).
  - **Push: `booking_update`, with `packId` and no `bookingId`.** No new `NotificationKind`: what becomes of a
    pack goes out under the bookings' kind, with copy of its own on Laurel's side, as `{kind, packId, coachId,
    recipientRole}`. `PushPayload.tap(from:coaches:)` reads the side first and nothing opens without it; then
    a `bookingId` makes the tap the booking's, as before, and only a payload without one that names a `packId`
    (`AppConfig.Push.Payload.packID`, `AppConfig+PackNotices.swift`) is `PushTap.pack(id:role:)`. One that
    names both is the booking's; one that names neither, or an empty id, opens nothing; `coachId` and the
    alert are not read; nothing opens in a build without coaches. `PushCoordinator` hands the tap to
    `packNotices` (set beside `bookingNotices` in `wireBookingNotices()`) from "a notification", as news; a
    tap before the session was restored waits like a reminder's. An older app finds no `bookingId` under a
    kind it knows, takes no tap from it, and so opens and does nothing more.
  - **The switch in Settings.** A pack's push is muted by the switch that mutes a session's updates
    (`NotificationKind.bookingUpdate`, "Coaching updates"). Its caption was reworded to name packs, in the
    seven languages: "Session and pack requests and their answers, cancellations, new times and notes" (it was
    "Session requests and answers, cancellations, new times and notes"). **Known gap:** the title was left as
    it is, and its six translations still speak of sessions only (ru "Изменения занятий", es "Novedades de
    sesiones", fr "Actualités des séances", uk "Зміни занять", pl "Zmiany treningów", pt "Novidades das
    sessões"); they go with the native read the phase's strings owe (`localization.md`, same date).
  - **Known gap: where the protocol lives.** `PackNoticeOpening` is under `Features/Inbox/Interfaces` while
    its one implementer, `BookingNoticeOpener`, is under `Features/Coaches/Services`, and the booking's
    protocol it also meets, `BookingNoticeOpening`, is under `Features/Coaches/Interfaces`. The protocol also
    carries the conversation card's tap (`openCard(of:readBy:)`, which records no change: a card that stands
    in a conversation is no news; `chat.md`).
  - **Mock.** `MockInboxFixtures.bookingNotices(coaches:bookings:packs:now:)` now takes the packs of the mock
    coaches world and adds, after the bookings' notices, Marta's approval of the caller's pack of five
    (`packApprovedID`, written for the person who asked) and, under `-mock-coach`, Piotr's request
    (`packRequestedID`, written for the coach), each only when the world holds that pack as the run starts
    (`MockCoachFixtures.callerActivePackID`, `piotrPackRequestID`). Both are stamped as old as the approval's
    notice, so the cards the inbox opens on stay where they were; a player's mock inbox holds twelve items
    now. The inbox is filled once, so nothing a run does to a pack adds a notice. **Known gap:** the mock
    inbox has no `pack_declined` and no `pack_closed` notice; a decline, a withdrawal and a close can be
    brought up only as rows of the conversation (decline Piotr's request under `-mock-coach`, withdraw the
    request that waits with Aylin, close the pack with Marta).
  - **Tests.** `PackNoticeTests` (nine: `everyKindDecodesLaurelsItemAndGoesBackOutAsItCame`,
    `aNoticeIsReadWithAndWithoutTheSideItWasWrittenFor`, `theCardSaysWhoAndWhat`,
    `aNoticeThatNamesNobodyReadsAsItsCaption`, `aNoticeIsNamedByTheEventItsRowTells`,
    `aKindThisBuildCannotNameIsStillTolerated`, `aTapLandsOnThePaneOfTheReadersSide`,
    `theCardSaysWhereItsTapLandsAsTheOpenerWouldLandIt`, `aLiveNoticeIsUnreadAndIsHandedOn`),
    `PackNoticeOpenerTests` (seven, among them `aPlayersNoticeLandsOnMySessionsAtTheRootAndMarksTheListsStale`,
    `aCoachsNoticeLandsOnCoachingAtTheRoot`, `whatACardSaysOfItsTapIsWhereTheTapLands`,
    `theCardsTapIsNoNewsOfItsPack`, `withoutTheCoachesTabANoticeOpensNothing`), `PackPushTests` (five:
    `laurelsPayloadsRouteByTheRecipientsRole`, `theTapIsReadFromLaurelsKindPackAndSide`,
    `aPayloadMissingItsSideOrItsSubjectOpensNothing`, `aTappedPackNotificationOpensItsPane`,
    `aTapBeforeTheSessionIsRestoredWaitsForIt`), `BookingNoticeTests.thePaneOfANoticeIsOneRule`, and through
    the composition root `AppDependenciesPackNoticeTests` (five, among them
    `theMockInboxTellsOfThePacksAndTheirNoticesLandOnTheirPanes`, `aLivePackNoticeMarksTheCoachesListsStale`,
    `theMockInboxReadsItsPacksOffTheWorld`) with `AppDependenciesInboxTests` counting twelve. UI:
    `LilyCoachBookingTests.testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`
    (`lilyUITests/LilyCoachBookingTests+PackCards.swift`) and
    `LilyCoachingTests.testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`
    (`lilyUITests/LilyCoachingTests+PackCards.swift`). Pinned by no test: that the switch's caption names
    packs (`theSwitchThatMutesThemNamesThem` asks for the older words alone). A push tap is unseen as before
    (no APNs on a simulator). After the review's fixes of the evening of 2026-12-12 nothing could be run on a
    simulator (`build-test-and-simulator.md`, same date): the tree compiles for all three targets and lints,
    and the unit and UI numbers are owed with the phase's (`coaches.md`, "Verification").
- 2026-12-13 — **A pack's notice says its own sentence, and the terms as every screen says them** (the look
  after the screenshots; `coaches.md`, same date, "Phase 4, the look after the screenshots"). Nothing is
  committed by this entry.
  - **The sentence.** The conversation's card no longer says who did what (`chat.md`, same date), so the
    notice's sentence is no longer that card's line. `PackNoticePayload.sentence(for:person:offer:)` words it
    itself, by `InboxItemKind.packEvent` over `AppBranding.Coaches.PackUpdate`, with the offer's name before
    the word "pack", as a session's notice names its offer: "Piotr asks for the Lesson pack", "Marta Kowalska
    confirms the Private lesson pack", "… declines the … pack", "… closes the … pack" (it was "… asks for a
    pack of Lesson", which read as a count of the offer's name). Whom it names is unchanged, and so is the
    bold on the person and the offer. The Chats row's caption is the same sentence.
  - **The terms.** `PackNoticePayload.termsLine` is `OfferPack.termsLine(sessions:price:)`, "5 sessions for
    €210", beside the pack's glyph (`DesignTokens.Symbols.playerPack`), the one rendering of a pack's terms on
    every screen; with one of the two named it says that one, with neither nothing.
  - **Strings.** Four sentences are new and owe a native read (`localization.md`, same date).
  - **Tests.** `PackNoticeTests.theCardSaysWhoAndWhat` pins the four sentences word for word, that each
    begins with whoever acted and holds no "pack of", the caption and the terms; the two inbox walks
    (`LilyCoachBookingTests.testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`,
    `LilyCoachingTests.testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`) look for "5
    sessions for". The notice as it is now was not captured again when this was written: the pictures the
    judge read are of the tree before the change.
- 2026-12-13 — **Four notices of what used to tell nobody: a request that lapsed, a request taken back, a new
  time taken back, a pack request taken back** (the corrections after the owner tried the coaches round on a
  phone; the feature's record is `coaches.md` and the conversation's rows are in `chat.md`, both same date).
  The owner's point 8 asked that every change of a session's standing tell both sides and chose "close the
  gaps only": notices existed, four changes had none. Nothing is committed by this entry.
  - **The kinds.** `InboxItemKind` has `booking_expired` (a request reached its start unanswered; to both
    sides, since neither acted), `booking_withdrawn` (the person who asked took a request back while it still
    waited; to the coach, and no session was called off: a confirmed session that is cancelled keeps
    `booking_cancelled`), `booking_time_withdrawn` (the proposer took a new time back; to the side that was
    asked) and `pack_cancelled` (the person who asked took a pack request back; to the coach). Twelve booking
    kinds and five pack kinds, twenty-four known kinds in all; a name this build does not know still decodes
    and goes back out under its name. An older app ignores the four as kinds it cannot name. The sentences of
    2026-12-12 above that a withdrawal and a pack request taken back tell nobody here carry a marker.
  - **The payloads** are the ones the kinds' families have. The three booking kinds carry `booking`
    (`BookingNoticePayload`): `booking_time_withdrawn` names `proposedStartsAt`, the fourth notice that does,
    and its `startsAt` is the time the session keeps; `booking_withdrawn` names `cancelledBy`, read where it is
    there and not counted on. `pack_cancelled` carries `pack` (`PackNoticePayload`). With this round
    `BookingNoticePayload.locationName` is optional (`venueName`): a notice about a session whose coach named
    no venue carries no place and its card draws none (`coaches.md`, point 7). A build of `6674ffa` or older
    requires the key, which is part of the roll-out gate recorded there.
  - **What a card says.** The caption is the conversation's card's, through `InboxItemKind.bookingEvent`
    (`expired`, `withdrawn`, `timeWithdrawn`) and `packEvent` (`cancelled`): "Request expired", "Request
    withdrawn", "New time withdrawn", and "Request withdrawn" on the pack's notice too. The sentence
    (`BookingNoticePayload.changeSentence(for:person:offer:)`): a lapse blames nobody and says what became of
    the request to the side that reads it, by `recipientRole`, "Piotr's request for Lesson was not answered in
    time" to its coach and "Your request to Marta Kowalska for Private lesson was not answered in time" to
    everyone else; a request taken back, "Piotr withdraws the request for Lesson"; a new time taken back, the
    sentence a declined one has, "Lesson with Piotr keeps its time". The person named is the other side of the
    session on a lapse and on a new time taken back, and the person who asked on a withdrawal
    (`personName(for:)`). The pack's is "Piotr withdraws the request for the Lesson pack"
    (`PackNoticePayload.sentence(for:person:offer:)`, naming the person who asked). The clock line of a lapse,
    a withdrawal and a new time taken back shows the session's own start (`shownStart(for:)`). The Chats row's
    caption reads the same sentences (`InboxItem+Caption`).
  - **Routing** is the families' own and asks nothing new. A booking's notice opens the session's page over
    the pane of the reader's side (`InboxViewModel.openBooking(for:)`, the side read off the notice's two
    parties and then `recipientRole`), a pack's lands on the pane the request stood on
    (`openPack(for:)`: Coaching for the coach), and each is news: the tap records a coaches change
    (`tellingTheLists` at its default). A notice that arrives live is unread and is handed on
    (`InboxStore.onLiveItem`), so the coaches' lists read again: a request that lapsed is one the pane still
    shows as waiting. In a build without the coaches feature the four draw nothing, count nothing and have no
    caption (`InboxItem.isVisible(coaches:)`).
  - **Push needs no new kind.** The four go out under `booking_update`, with copy of their own on Laurel's
    side, as `{kind, bookingId, recipientRole}` or, for the pack, `{kind, packId, coachId, recipientRole}`;
    `PushPayload.tap(from:coaches:)` is untouched and `NotificationKind` changed in its doc comment alone.
    The one switch in Settings, "Coaching updates", mutes them; its caption was left as it is ("Session and
    pack requests and their answers, cancellations, new times and notes").
  - **Mock.** `MockInboxRepository` is handed the coaches world (`coaching:`) and, on each read of a page,
    files what that world has earned the caller since and this inbox has not filed yet
    (`MockCoachingNotices.earned(at:)`, by the world's own clock): a lapse (a notice to each side, at the
    start), a request the other person took back (`Booking.isWithdrawnRequest`), a proposed time its proposer
    took back (read off the world's ended proposals) and a pack request taken back. Each is filed once under a
    key of its own, in the order things happened, never stamped earlier than the item before it, under an id
    past every fixture's (`MockInboxFixtures.filedItemID`); a notice written for the other person is theirs
    and is left out. What the mock cannot show: a notice filed that way is not sent, so it does not arrive
    live and the inbox shows it from its next read; what the caller does is told to the other side, whose
    inbox no run shows, so the caller's own withdrawal of a request, of a pack request or of a new time files
    nothing in their inbox; the world runs no timer and no fixture's request reaches its start during a run,
    so a lapse's notice is drawn by no run without a clock moved by hand. A run starts with nothing to file.
  - **Tests.** `UntoldChangeNoticeTests` (`eachKindDecodesLaurelsItemAndGoesBackOutAsItCame`,
    `eachKindIsReadWithoutItsOptionalKeys`, `aLapseIsWordedForEachSideAndBlamesNobody`,
    `aTimeTakenBackSaysTheSessionKeepsItsTime`, `aPackRequestTakenBackNamesWhoTookItBack`,
    `eachKindIsNamedByTheEventItsRowTells`, `aKindThisBuildCannotNameIsStillTolerated`),
    `UntoldChangeNoticeOpeningTests` (`aTapLeadsToTheSessionOrThePaneOnTheReadersSide`,
    `theirPushesRouteAsEveryCoachingUpdate`, `aLiveNoticeIsUnreadAndIsHandedOn`), `BookingWithdrawnNoticeTests`
    (`theKindDecodesLaurelsItemAndGoesBackOutAsItCame`, `theNoticeIsReadWithoutTheSide`,
    `theCoachReadsAWithdrawalAndNoCancellation`, `theKindIsNamedByTheEventItsRowTells`,
    `aTapOpensTheSessionForTheCoachAndThePushRoutesAsEveryCoachingUpdate`,
    `aKindThisBuildCannotNameIsStillTolerated`), `MockCoachingNoticesTests`
    (`aRunStartsWithNothingToFile`,
    `aRequestThatReachesItsStartUnansweredIsToldToBothSidesAndFiledOnceForTheCaller`,
    `aLapseBetweenTwoOtherPeopleIsNotTheCallers`, `whatTheCallerTookBackIsTheOtherPersonsToRead`,
    `whatTheOtherPersonTookBackIsFiledForTheCallerOnce`, `aTimeTakenBackIsToldToTheSideThatWasAsked`),
    `CoachVenueCodingTests.aNoticeAndARowWithoutAVenueDecodeAndSayNoPlace` and
    `SessionVenueTests.aNoticeNamesTheVenueOnlyWhereThereIsOne`; re-pinned with the round: `PackNoticeTests`,
    `BookingNoticeTests`, `BookingSessionChangeNoticeTests`. No UI test draws one of the four cards (the mock
    files none in a walk's course), and a push tap is unseen as before (no APNs on a simulator).
  - **Left.** The inbox cards' Accept and Decline are not of the cards' button family the Coaches tab got
    this round (`coaches.md`, open calls). On Laurel's side, per its fix brief: a new time that lapses on a
    confirmed session tells nobody, requests stored before the deploy lapse silently, and a lapse claimed by
    a task that dies before its deliveries is told by nobody. The new sentences owe their native read.
  - **Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`**
- 2026-12-14 — **After the judges looked: the notices stand as they were, and a tap that is no news lands
  first** (the follow-up of the corrections round; `coaches.md`, the follow-up of the same date). Nothing
  under `Features/Inbox` changed in the fix waves: the four kinds of 2026-12-13 (`booking_expired`,
  `booking_withdrawn`, `booking_time_withdrawn`, `pack_cancelled`), their payloads, sentences and routing
  are as the entry above has them.
  - **The opener.** `BookingNoticeOpener.land` no longer awaits the read of the caller's coach before every
    landing on the coach's side. An inbox notice and a tapped notification are news (`tellingTheLists` at
    its default): they record the coaches change and settle the coach first, as before, so someone a notice
    calls a coach who is none still lands on My sessions with the warning. What is no news (a conversation's
    card, an Activity row) on a caller the store holds as a coach lands on the store's word and reads the
    store after. (Since 2026-12-15 that read is quiet and a row hands its booking to the page, see the
    entry of that date.) `BookingNoticeOpenerReadTests` (`whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter`,
    `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst`).
  - **Left.** The inbox cards' Accept and Decline are still the regular prominent and glass capsules
    (`InboxCardParts.swift`), where every card of
    the Coaches tab and the conversation's session card now carry the cards' plain-fill controls
    (`design-and-ui.md`, same date); whether they join that family is the owner's open call.
  - **Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`**
- 2026-12-15 — **The last wave: the notices stand, the opener gained a way for rows, and a notice may change
  what an open question asks** (`coaches.md`, the second follow-up of the same date). Nothing under
  `Features/Inbox` changed in the last fix wave (`LAST-FIX-BRIEF.md`); the kinds, payloads, sentences and
  routing are as the entry of 2026-12-13 has them.
  - **The opener.** `BookingNoticeOpening` gained `openRow(of:as:from:)`: a row that drew a booking (Activity's)
    hands it to the session's page as its first frame, since the caller's bookings store holds only what they
    booked and a session they gave has no other copy; a row is no news. The read of the caller's coach
    behind a landing that is no news is quiet now (`coach.loadIfStale(quietly: true)`). A notice and a tapped
    notification are unchanged: news, the coaches change recorded, the coach settled first.
    `BookingNoticeOpenerReadTests` (`aRowsBookingTravelsWithTheSessionsPage`,
    `whatIsNoNewsLandsBeforeTheCoachIsReadAndNewsAfter`, `aRowOfSomeoneTheStoreKnowsNoCoachOfIsAskedAboutFirst`).
  - **A notice behind an open question.** A live notice makes the coaches' lists read again
    (`InboxStore.onLiveItem`), so a booking can change while "Cancel this request?" stands open. The caller's
    yes now sends only while the booking still stands as it stood when asked (`Booking.standsAs(_:)`:
    status and start); otherwise the question is put again in the words of what the booking now is, or
    dropped (`MySessionsCancelQuestionTests`, `SessionPageCancelQuestionTests`). (Superseded 2026-12-18,
    `coaches.md`, same date: put again only where its words change, a request that became a session; a
    session that only moved in time drops the question and the caller is told to look again.) Not seen on a simulator: no
    mock route approves a request behind a question.
  - **Known and left.** A notice tapped while the request's sheet stands on "Pick a time" was not filmed;
    it is one of the open points listed once in `coaches.md`, same date.
  - **Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`**
- 2026-12-18 — **An answer is for whoever asked: the inbox, the two openers, the conversation starter, and a
  tapped notification at a cold launch** (the fixes before `staging` was merged into `main`; `coaches.md`, same
  date). A review of everything `main` lacked found, in Coaches, screens that waited for the backend and then
  navigated for whoever was signed in by then; the same shape stood here, older than the branch. The one check
  is `PlaceKeeping` (`shell-and-navigation.md`, same date): the place is taken before the wait, a landing asks
  that the caller is still the one who asked, in the session they asked in (`isStillCaller(at:orDrop:)`), a push
  also that they still look at what they asked from.
  - **An accepted invite.** `InboxViewModel.accept(_:)` awaited the backend and then replaced the card, put the
    group into Mine and opened its chat. After a sign-out inside the wait, a private group stood in the next
    person's Mine (and in their snapshot on the device), Chats was selected and the chat pushed for whoever came
    in. The acceptance is now the caller's who tapped: answered after their session it changes no card, puts no
    room into Mine and opens nothing; the tournament's and the event's branches ask again after their own
    further waits (Mine's reload, the room's fetch, `syncRoom(forEvent:while:)`). `AwaitedAnswerCallerTests`
    (`anAcceptanceAnsweredAfterTheCallersSessionKeepsAndOpensNothing`,
    `aTournamentsAcceptanceOpensNothingOnceTheCallerLeftDuringMinesReload`,
    `anEventsAcceptancePlacesNoRoomAndOpensNothingOnceTheCallerLeftDuringTheRoomsFetch`).
  - **A notice's group.** `openGroup(for:)` reloads Mine when the group is not yet held and then opens it or
    reports that Mine does not hold it. Neither the group nor that popup is for anyone but the caller who tapped
    (`theGroupBehindANoticeIsNotOpenedNorMissedForTheNextCaller`). The notices that lead somewhere without an
    answer (`openBooking`, `openGroup`, `openPack`, `pane(for:)`, `openLabel(for:)`) moved to
    `InboxViewModel+Notices.swift`; the main file was at the type-body limit.
  - **The reminder's game and the match's tournament.** `EventOpener.open(eventID:from:)` and
    `TournamentOpener.open(tournamentID:matchID:from:)` fetch and then push through `openFromNotification`, from
    the inbox's reminder card and from a tapped notification. Both take the place before the fetch: an answer
    after the caller's session opens nothing, and a failure after it reports nothing, where the popup would meet
    the next person (`aGameFetchedForAReminderOpensOnlyForTheCallerWhoTapped`,
    `aGameThatIsGoneIsNotReportedToTheNextCaller`,
    `aTournamentFetchedForAReminderOpensOnlyForTheCallerWhoTapped`). The notice of a booking goes by the same
    check after its read of the caller's coach (`BookingNoticeOpener`, `coaches.md`, same date).
  - **The conversation starter keeps nothing for the next person.** `ConversationStarter.start(with:)` put the
    conversation into Mine before it answered, so the Chats tab lists it by the time its chat opens. A
    conversation answered after the caller's session went into the next person's Mine and snapshot: the other
    person's name and the last line. It is now neither kept nor answered (`nil`) unless the caller is still the
    one who asked; the screens that open the chat ask for their own place besides (`coaches.md`, same date).
    `AwaitedAnswerCallerTests.aConversationAnsweredAfterTheCallersSessionIsNotKept`; `ConversationStarterTests`
    and `UserProfileViewModelTests` build the starter with a keeper. `RoomChatOpener` has the same rule
    (`chat.md`, same date).
  - **A tapped notification at a cold launch.** A tap can open the app, and the first frame then stands on the
    cached session, which the launch's check against the pool may yet end or replace.
    `PushCoordinator.handleTap` opened at once whenever a user was remembered: the screen was read for a session
    about to end and could land after the shell was reset, or be left under the tab a restored session starts
    on. Every tap now waits for that check (`confirmSession`, which is `sessionController.restore()`) and is
    then opened once, for whoever is signed in, or kept where nobody is; a session the check ended takes the tap
    with it. With the check already answered nothing is waited for. A link the app is opened with joins the same
    check (`AppDependencies.openLink(_:)`; `auth-and-backend.md`, same date). `PushTapAtLaunchTests`
    (`aTapAtLaunchOpensNothingForASessionTheCheckEnds`, `aTapAtLaunchOpensAfterARestoredSessionTookItsStartTab`,
    `aTapAtLaunchOpensOnceForAVerifiedSession`, `aTapAfterTheCheckOpensAtOnceAndWaitsWhereNobodyIsSignedIn`).
  - **A notice behind a question.** What a live notice may change behind an open question is now one rule for
    every word on a booking, and a copy from before the app was last in the background is read before the word
    is written (`BookingWordGating`; `coaches.md`, same date).
  - **Known and left.** The create flows lead on to the new game or tournament with no caller check; under a
    modal flow only an expired session can end the session inside that wait, and it is not in this merge. The
    pages a profile or a detail page opens from its own item (`openedConversation`, `openedRoom`) go with their
    page; what an item set on a page that is covered by then does was not tried. The check itself has no bound
    of its own: a tap or a link waits as long as the pool's answer does, as every load that joins it. Two links
    handed over before the check answers are routed in the order their tasks wake, which is not theirs by
    contract (unconfirmed; no test hands over two). The check covers the answered path alone for an acceptance
    and for a conversation's start: a failure that comes after the caller's session still reaches the popup. The
    two openers hold theirs back.
  - **Verification: the merge gate of 2026-12-18.**
