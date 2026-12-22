# Features

Source: `lily/Features/`

## Overview

The fifteen user-facing features of iskra (sixteen since 2026-12-19, with Premium), one folder each, every folder split by layer
(`Models`, `Interfaces`, `Implementations`, `ViewModels`, `Views`, and where needed `State` and `Services`;
Coaches, whose data layer came first on 2026-12-06, has had its first screens since slice Y2 of the same day:
the tab, Find and a coach's page; since slice Y3 of 2026-12-07, booking: the schedule page, the request and
My sessions; since slice Y4 of the same day, the coach's side: becoming a coach in the creation wizard's
chrome, the Coaching pane, the coach's schedule, offers and profile; and, since slice Y5 of the same day,
reviews and notifications: the review sheet and its prompt, a review's report, and a booking's notices in the
inbox, as a notification and as a card in the conversation; it has had a `Services` folder since).
This folder holds no source files of its own. Within a feature, data flows Views -> ViewModels -> Interfaces ->
Implementations -> Laurel, with Models shared by every layer; callers depend on the protocols in `Interfaces`, and
the concrete `Remote*` and `Mock*` types are wired only in `lily/App/AppDependencies` (contract:
[`../App/EGM.md`](../App/EGM.md)). The shared machinery the features build on (networking, auth, realtime, changes
and freshness, UI components) lives in `lily/Core` ([`../Core/EGM.md`](../Core/EGM.md)); copy, limits, tokens and
identifiers in `lily/Config` ([`../Config/EGM.md`](../Config/EGM.md)).

Three features keep named switches in `AppConfig.FeatureFlags` (plain `true` in every configuration since the AppSync
transport landed): Groups, Chat (with
conversations and the inbox) and Tournaments; a fourth, `coaches` (2026-12-06, `true`), gates the
Coaches tab and was read inside this folder by Shell alone (`AppTab.shown`, `MainTabView`, `ShellSync`); since
2026-12-07 `NotificationKind.offered` in `lily/Core/Push` reads it too, so Settings offers the two booking
switches only with the feature on, and since the review-fix pass of the same day it is the default of a
parameter in Inbox (`InboxItem.isVisible`: a booking notice is hidden), in Chat (`ChatTimeline.Input.showsBookings`:
a conversation draws no request card) and in `lily/Core/Push` (`PushPayload.tap(from:coaches:)`: a booking
notification opens nothing), while the Coaches feature's `BookingNoticeOpener` asks `AppNavigation.shows(.coaches)`
and opens nothing in a build without the tab. Since 2026-12-12 (Phase 4 of the coaches round) the same three
defaults cover a pack of sessions: its four inbox notices are hidden, its `pack_update` row is not drawn and a
notification about one opens nothing. The flags are read by the
callers that show or route to a gated
feature (Shell, Events, Create (`CreationWizardPolicy.Flags.current`), the Landing intro slides, `ShellCommands`
and `AppNavigation` outside this folder); inside the
gated features themselves they are read by Groups (`GroupDetailSection`, `GroupDetailViewModel`, `GroupDetailView`
and its `+Content` extension — the pinned bar's create-tournament circle since 2026-11-29, `GroupDetailMenu`
before — for the chat and tournaments flags), by `TournamentDetailViewModel` (the chat flag) and, since
2026-12-06, by `CoachPageViewModel` (the chat flag: without chat a coach's page offers no conversation) and
(2026-12-07) `CoachingDashboardViewModel.offersChat` (the same flag: no chat circle on a request's card). Every
feature runs without a backend behind its mocks, and every feature has a unit-test folder of the same name under
`lilyTests/`; `./scripts/ci.sh unit` runs them all.

Since 2026-12-22 people and coaches have photos (`docs/notes/photos.md`; the shared machinery is
[`../Core/Media/EGM.md`](../Core/Media/EGM.md)). Every payload that names a person carries their photo as an
optional `avatar` (`Profile`, `UserProfile`, `EventParticipant`, `GroupMember`, `Counterpart`, `Coach`), which the
backend resolves from the account when it answers, and every circle that stands for a person draws it over the
initials: the corner button (Shell), rosters and the Chats list (Groups), a game's people (Events), a person's
profile and rows (People), a bubble's sender, taken from the room's roster (Chat), and a coach (Coaches). Profile
sets and removes the caller's photo on a page of its own; Coaches manage up to ten photos of a coach and show them
on the coach's page, where one can be reported (`ReportTarget.coachPhoto`, Groups' models); since the same day's
follow-up a person's profile photo can be reported as well, from the bar of their profile (People) and from the
circle of a coach's page (Coaches), named by the person (`ReportTarget.avatar(of:)`). Whether any of it is
offered is the backend's word (`Account.photosEnabled`, read through Groups' `MeStore`); the mocks share one
bucket in memory with drawn stand-ins, so a mock run shows photos and initials side by side.

## Subdirectories & Boundaries

- Landing: [`./Landing/EGM.md`](./Landing/EGM.md) - the first screen for a signed-out visitor: a vertical paging intro
  of framed miniature screens over the aurora, with "Explore events" (guest) and "Sign in" pinned under every slide.
- SignIn: [`./SignIn/EGM.md`](./SignIn/EGM.md) - the sign-in sheet, its options page (which a guest's profile sheet
  pushes on its own stack instead of presenting the sheet, 2026-12-03) and the email + password form; every credential
  call goes through `SessionController` (`lily/Core/Auth`), validation through `CredentialsValidator`.
- Shell: [`./Shell/EGM.md`](./Shell/EGM.md) - the `TabView` of Home, Explore, Coaches (flag-gated, 2026-12-06) and
  Chats (flag-gated) with the profile
  as a sheet behind the corner control on every tab root (the Profile tab removed 2026-11-07), the Home
  root and overview, and the two app-lifetime services behind them: `ShellLists` (owns the Home and Explore list view
  models and, since 2026-12-06, Find's coaches) and `ShellSync` (the ordered per-user sync chain, which since
  2026-12-06 also loads the caller's bookings and own coach). Since 2026-12-07 `MainTabView` presents the shell's
  second sheet, the review of a finished session, bound to `ReviewPrompt.presented`. Since 2026-12-18 a third
  service, `HomeLoads`, runs Home's reads in a task of their own, once per occasion. The screens
  inside the tabs belong to other features.
- Events: [`./Events/EGM.md`](./Events/EGM.md) - finding sport events near the user, joining and leaving them, creating
  and editing one's own, over `/api/events`; `EventListViewModel` owns a list and its freshness, `EventDetailViewModel`
  the join and leave rules.
- Create: [`./Create/EGM.md`](./Create/EGM.md) - the paged creation wizard, the one create flow for events,
  groups and tournaments (slice 3 of the creation-wizard plan, 2026-11-11): `CreationKind` and the seed, the
  flags-by-context opening matrix (`CreationWizardPolicy`, pure, no auth input), the per-kind step lists with their
  exhaustive issue partitions and Next gating (`CreationSteps`); the page-facing protocol (`Interfaces/`), the
  wizard shell model (`CreationWizardModel`, `State/`) and the chrome with the per-kind one-idea glass pages
  (`Views/`, `Views/Event|Group|Tournament/`). Every create entry — Explore's "+", the ⌘ shortcuts, a group
  screen's buttons and Home's per-segment create button (2026-11-14) — walks it; the single-page forms stay for edit.
  Since 2026-12-07 the chrome is every paged flow's: the seam is
  `WizardControlling<Step>` over a `WizardStep` (`CreationWizardControlling` names it for the creation flow),
  and `WizardShell`, `WizardStepScaffold`, `WizardPlaceMapRow`, `WizardMapPage` and `wizardPresenter` are
  generic over the flow (its step, the value its map row pushes, its draft, its view), with the Coaches
  feature's become-a-coach flow as the second one in it.
- Groups: [`./Groups/EGM.md`](./Groups/EGM.md) - communities a user founds, discovers, joins and runs, plus the
  other things the backend keeps as groups of another kind: direct conversations (`direct`), tournament rooms
  (`tournament`), event rooms (`event`) and group chats (`group_chat`, 2026-12-01); `MyGroupsStore` is the one source
  of the caller's groups; every screen reports failures to the shared
  `ErrorCenter` (the `GroupErrorReporter` seam went with the terms gate, 2026-11-08). The report flow that lives
  here also takes a coach's review since 2026-12-07 (`ReportTarget.review`, id `<coachId>/<reviewId>`).
- GroupChats: [`./GroupChats/EGM.md`](./GroupChats/EGM.md) - group chats (2026-12-01): private, named rooms of 3 to
  50 people started from the Chats tab's compose button, the people added directly from the caller's invite
  candidates; a chat is a group of kind `group_chat`, so this folder holds only what a chat has of its own —
  `GroupChatRepository` (create, candidates, add, rename and, since 2026-12-02, the invite link's read, reset,
  preview and join over `/api/group-chats`; the link is written on `iskra.red` and opened on that host and on
  `api.iskra.red` since 2026-12-13), the compose, add-people, rename and invite link sheets, the join sheet
  a link opens from the root and the info screen — while the room itself is Chat's and leaving, removing and deleting stay on
  `GroupRepository`; no feature flag of its own.
- Chat: [`./Chat/EGM.md`](./Chat/EGM.md) - the Chats tab and one open room: transcript, composer, replies, polls, pins,
  attachments and the full-screen viewer; the room cache (`ChatHistoryCache`) is the truth the realtime controller and
  `ChatViewModel` both write; a chat coming back on screen reads what its info screen did to the room from Mine
  (`resumeFromMine`, 2026-12-01). Since 2026-12-07 a session asked of a coach shows in the conversation between
  the two as a card (a system row of kind `booking_requested` with its `BookingRef`) that opens the Coaches pane
  of the reader's side (since 2026-12-11 the session's own page over that pane). Since 2026-12-11 (Phase 2 of
  the coaches round) what became of the session is a card too (a row of kind `booking_update`: approved,
  declined, cancelled), a tap on either card records no change of the coaches' lists, and a screen that is not
  the room's chat sends into a room by the chat's rules through `RoomMessageSending`. Since 2026-12-12 (Phase 3)
  a new time proposed, accepted, declined or taken back and the coach's notes are cards as well (five more
  events of `booking_update`); a row about a new time does not say which side posted it, so the side a tap
  opens the session for is settled by `BookingSideReader`: the row, the booking's other rows, then what the
  app holds of the caller's bookings and coach. Since 2026-12-12 (Phase 4) what becomes of a pack of sessions
  is a card too (a row of the new kind `pack_update` with its `PackRef` and a `PackEvent`: requested, approved,
  declined, cancelled, closed); the whole card opens the pane of the reader's side through `PackNoticeOpening`,
  My sessions for the person who asked and Coaching for the coach.
- Inbox: [`./Inbox/EGM.md`](./Inbox/EGM.md) - the iskra conversation pinned on the Chats tab with group and tournament
  invites and game and match reminders, from `/api/me/inbox` into `InboxStore`, the one source, cleared on sign-out.
  Since 2026-12-07 it also holds a booking's notices (requested, approved, declined, cancelled, reminder), cards
  that answer nothing and open the Coaches pane of the side they were written for (since 2026-12-11 the
  session's own page over that pane). Since 2026-12-12 (Phase 3) four more: a new time proposed, accepted and
  declined, and the coach's notes; a card now opens on the caller's own side of the booking, read off the
  notice's two parties, since a new time is proposed and answered by either side. Since 2026-12-12 (Phase 4)
  four more, about a pack of sessions (`pack_requested` to the coach, `pack_approved` and `pack_declined` to
  the person who asked, `pack_closed` to the other side; `PackNoticePayload`), which open the pane of the
  reader's side through `PackNoticeOpening`, a protocol this feature declares and the Coaches feature's
  `BookingNoticeOpener` meets.
- People: [`./People/EGM.md`](./People/EGM.md) - every person named in the app opens a profile with a Message button,
  their bio, and the groups, games and tournaments in common; Message opens a direct conversation, a two-member group of
  kind `direct` derived once per pair.
- Tournaments: [`./Tournaments/EGM.md`](./Tournaments/EGM.md) - organiser-run single-elimination or round-robin
  competitions with entries and teams, a room of their own, brackets or standings, player-reported results and
  organiser-run disputes, walkovers and scheduling; the repositories send exactly once, the `TRY_AGAIN` repeat lives in
  the view models' `WriteGate` and `CreateFlow`; a detail's first frame comes from the session's in-memory detail
  cache, which a preloader fills ahead for the caller's own open team tournaments (2026-11-29; a hint, the screen
  still loads).
- Coaches: [`./Coaches/EGM.md`](./Coaches/EGM.md) - coaches, bookings and reviews (2026-12-06). The data layer:
  three repositories over `/api/coaches`, `/api/me/coach`, `/api/me/bookings` and `/api/bookings`
  with one mock world behind them, the slot rules and the week grid as pure values, `MyBookingsStore` and
  `MyCoachStore` as the one source of the caller's bookings and of their own coach, and `BookingWriter`, where
  every booking write runs its `CreateFlow`, `WriteGate` and `LostAnswer`. The first screens (slice Y2, the same
  day): the Coaches tab with Find (the backend's ranked list, a search and a filter judged on the device but for
  the filter's sport, the one criterion the backend applies; the filter kept between launches), a coach's page
  (prices, place, the newest reviews, the chat and "Book a session" in the pinned bar) and the list of all of a
  coach's reviews. Booking (slice Y3, 2026-12-07): the
  schedule page behind "Book a session" (the offer, the week as a grid of the offer's starts in the device's
  zone, the request sheet) and My sessions, the root's second pane (the caller's bookings as an agenda, with the
  cancel of a request and of a confirmed session); a request that went through lands on My sessions
  (`AppNavigation.showCoaches(_:)`). The coach's side (slice Y4, 2026-12-07): becoming a coach, a paged flow
  in the creation wizard's chrome opened from the card under Find's list (`CoachWizardView` over `WizardShell`,
  `CoachWizardModel`, one `CoachDraft` behind it in `CoachProfileEditor`; a guest gets the sign-in sheet), which
  lands the new coach on Coaching, the root's third pane, offered to a coach alone (the requests with Approve
  and Decline, the confirmed sessions with their cancel, the chat with whoever asked; `CoachingDashboardViewModel`
  over `CoachingAgenda`), and behind it the coach's schedule (weekly rules, and single dates on a week grid of
  half hours; `CoachingScheduleViewModel`), offers and profile, each edit saved through `MyCoachStore`. The
  screens write a booking request, its answers and a cancel, all through `BookingWriter`, and the caller's
  coach and a date's hours through `MyCoachStore`. Reviews and notifications (slice Y5, 2026-12-07): the review
  of a finished session is one sheet (`CoachReviewSheet`, `CoachReviewViewModel`, the write through
  `BookingWriter`), presented once by Shell's `MainTabView` and reached through `ReviewPrompt` from "Rate" in My
  sessions, from "Write a review" on a coach's page and from the prompt the shell raises by itself (once per
  session and user on the device, never over another presentation; "never twice in a launch" until the
  review-fix pass of 2026-12-07, since when the sessions that were waiting beside the one asked about wait for
  the next launch or sign-in and a session that ends later is asked about in the same launch); a review is
  reported through Groups' report flow (`ReportTarget.review`); and every notice about a booking (Inbox's
  cards, a tapped notification in `lily/Core/Push`, Chat's request card) opens through `BookingNoticeOpening`,
  whose one implementation, `BookingNoticeOpener` in the feature's `Services`, lands a coach's notice on Coaching
  and a booker's on My sessions. A request now carries the offer's terms as shown and is refused when the coach
  changed them (`.offerChanged`). The review-fix pass (2026-12-07): the Coaching pane's chat is pushed on the
  Coaches tab's path (`AppNavigation.pushOnCoaches(_:)`), where a landing finds it; My sessions sets the sessions
  called off before their time in a section of their own, between the upcoming and the past ones; both week
  grids draw one mark for the hours their rows skip (`CoachGridGap`), which on the coach's own grid is a button
  that draws them as rows; the review sheet goes down with the profile sheet for a screen shown under it
  (`ReviewPrompt.lower()`); and in a build without the tab a notice opens nothing and nothing is raised. The
  second round (2026-12-11). Phase 1, the app alone: a session has a page of its own, which every session card
  and every notice opens over the pane of the reader's side, and the ways into coaching are a card on Find and
  a row on Profile. Phase 2, with the backend: a request that went through says so on its sheet, with "Say
  hello" to the coach; Approve raises an invitation that goes with the approval, and the coach can keep a
  usual text for it; a coach has a meeting point, which a booking keeps as it stood at the request; and a
  coach's page has a link (`CoachShareLink`), handed out as text and as a QR code drawn on the device and
  opened by `CoachLinkRouter` on the Coaches tab, for a guest too. Phase 3 (2026-12-12), with the backend: a
  session can be moved and has notes. Either side of a confirmed session, and the coach of a request, proposes
  another start from the session's page, picked on a page of the starts the booking itself could move to; the
  other side accepts or declines on that page, and the proposer may take it back. What waits for the caller's
  answer stands under "To answer" on My sessions and on Coaching and counts in the panes' titles, read off
  lists that are held already. The coach of a finished session writes notes and homework that both sides
  read on its page, and reaches finished sessions under "Recent sessions" on the Coaching pane. Phase 4
  (2026-12-12), with the backend: session packs, several sessions of one offer agreed at one price; the app
  takes no payment and a pack never expires. A coach lists up to three packs on an offer, in the offer's editor
  and in the become-a-coach flow (`OfferPack`, `OfferPackDraft`, `CoachOfferPacksSection`). A player asks for
  one from the coach's page (`PackRequestSheet`, which turns into `PackRequestSentPage`), the coach answers the
  request under "To answer" on the Coaching pane, whose "Packs" section lists the running ones with Close, and
  the player finds theirs under "My packs" on My sessions and books from one, with a switch to pay for that
  session by itself. A fourth repository, `PackRepository` over `/api/me/packs` and `/api/coaches/{id}/packs`,
  has the mock world behind it as the other three; `MyPacksStore` is the one source of the caller's packs on
  both sides, read quietly where it only feeds a count or stands beside another screen, and `PackWriter` the
  one place a pack is written from, while a session from a pack is an ordinary booking that names it
  (`BookingRequest.packID`) and moves the pack's count in the store as it is written. A card, a notice and a
  notification about a pack land on the pane of the reader's side, behind `PackNoticeOpening`.
- Profile: [`./Profile/EGM.md`](./Profile/EGM.md) - the profile sheet (presented from the shell's corner button since
  2026-11-07) and the caller's backend profile: the name other players see (chosen on a card and the page it pushes;
  the backend's "Player" until the user picks one) and the "About you" bio (a card and page of its own) with a link
  into `SettingsScreen` (language, currency, the contact card, the legal links and Sign out; 2026-11-07), or the guest
  prompt with the language, currency and contact rows inline; `ProfileStore` is the one source of that profile over
  `ProfileRepository` (`GET` and `PUT /api/profile`); the profile also holds the caller's interests, shown and edited
  on a card of the Interests feature. Everything the sheet opens is a page pushed on its stack, never a second sheet
  (2026-12-03, one layer of sheets; the editors, the contact form, the delete flow and the guest's sign-in were sheets
  over it before). One way leads out of the sheet since 2026-12-13: Activity lists the caller's finished coach
  sessions (`SessionHistoryReading`), and such a row lowers the sheet for the session's page on the Coaches tab.
- Interests: [`./Interests/EGM.md`](./Interests/EGM.md) - the sports a user says they are into (2026-12-01): asked
  once, of an account that registers on this device (2026-12-02; an account that existed and signs in is never
  asked), on a page the root draws over the shell, its tabs emptied under it (`InterestsPrompt` decides
  when: a new account whose profile has no `interests`, and only while the shell is not in use — after a
  registration on the landing, which it holds while the profile is read, on the backend's answer, or on the first
  frame of a later launch, on the device's word: a pending flag the registration left with the session's snapshots
  and no answer in the profile snapshot; a guest who registers inside the shell is never interrupted and is asked on
  the next launch; closing the page is final; `ShellSync` waits for a landing registration's
  check before anything loads, and holds Explore's preload and the notification permission offer until the page
  goes),
  said or changed from the "Interests" card on Profile and the page it pushes;
  one picker serves both. No data layer of its own: the choice is read and written through Profile's `ProfileStore`
  (`PUT /api/profile` with the interests alone), and a saved change makes the events, groups and tournaments lists
  reload, since Laurel orders them by it.
- Feedback: [`./Feedback/EGM.md`](./Feedback/EGM.md) - the contact form (reached from Settings when signed in, from
  the guest profile root otherwise): a question, feedback or bug report posted once to `POST /api/feedback`.
- Premium: [`./Premium/EGM.md`](./Premium/EGM.md) - the subscription (2026-12-19): bought through the App Store
  (StoreKit 2) under the caller's account token, claimed with Laurel (`POST /api/me/premium/apple`), who is
  Premium read from Laurel (`GET /api/me/premium`), once a session at the end of the shell's sync and again once
  the record on file ran out with no purchase owed. Later the same day it got its screens, with nothing locked
  behind it: the offer (`PaywallScreen` over `PaywallViewModel`: a story of three pages, the plans at the store's
  own prices, the welcome with the member's number), raised once over the shell for an account that registered on
  this device, after the interests page (`PremiumWelcome`, drawn by the root), and as the shell's one cover from
  Profile's card, from Home's card (`PremiumMoments`: an ended subscription once, thanks at the 10th, 25th, 50th
  and 100th joined game) and from another member's chip; the founding member's mark, a ring and a chip on the
  caller's profile and on another person's (`UserProfile.premium`); "Manage subscription", which raises the
  store's own page; and a note on the delete-account page. Since the owner's rework of 2026-12-20 the offer is
  the plans, with one page of what Premium adds ahead of them (`PaywallAdvantagesView` over
  `PremiumAdvantage.all`) only where the app approached the caller or they asked what the mark is
  (`PremiumOffer.explainsPremium`: the welcome offer, a milestone, another member's mark); Profile's card and
  Home's ended-subscription card open on the plans; the story of three pages is gone, and the mark's word is
  "Premium", nothing saying "Founding member" any more. Behind `AppConfig.FeatureFlags.premium`, off in Release.
  Other features hold three of its protocols: Shell `PremiumSettling` and `WelcomeOffering`
  (`ShellSync.Premium`), Events `GameJoinNoting` (`EventDetailViewModel`); Profile, People and Shell mount its
  views.
- Moderation: removed 2026-11-08 (owner decision: the app never prompts to accept terms) — the folder held only
  the terms gate (`TermsSheet`, `TermsViewModel`); reporting and blocking live in Groups, the sign-up agreement
  footnote in SignIn, the legal reading screens in Profile.

Since 2026-12-18 (the fix wave before `staging` was merged into `main`) a feature that navigates after an
`await` asks the shell's place check first (`PlaceKeeping`, [`../Core/Navigation/Interfaces/EGM.md`](../Core/Navigation/Interfaces/EGM.md)):
a landing or something kept asks whether the caller is still in the session they asked in (`EventOpener`,
`TournamentOpener`, `BookingNoticeOpener`, the inbox's accepted invite and the group behind a notice,
`ConversationStarter`, `RoomChatOpener`), and a push over the page the caller stands on also asks whether they
still look at it (the coach's page, a session's page, My sessions, the packs, the Coaching pane, Home's next
session, a chat's tapped system row). An answer that fails the check opens nothing and keeps nothing, so no
page waits on a tab, and no room in Mine, for the next person to sign in. The list view models of Events and
Tournaments drop a failure that lands after its caller signed out, as they dropped the answer.
