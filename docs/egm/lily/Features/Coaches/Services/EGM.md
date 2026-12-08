# Coaches: Services

Source: `lily/Features/Coaches/Services/`

## Overview

One service (2026-12-07, slice Y5): `BookingNoticeOpener`, the `BookingNoticeOpening`
([`../Interfaces/EGM.md`](../Interfaces/EGM.md)) every notice about a booking is opened through, whichever way it
arrived. Three callers hold the protocol: the inbox's booking cards (`InboxViewModel.openBooking(for:)`), a tapped
notification (`PushCoordinator.openPendingTap`, `PushTap.booking`) and the request card in a conversation
(`ChatRowView.systemRow(for:)`). It holds no state of its own: it marks everything of coaches that follows the
coach-changes counter stale (the lists, the pages and the caller's bookings; since 2026-12-08, slice Y7, not the
caller's own coach, which no booking changes), settles for a coach's notice whether the caller is a coach,
decides the pane from the side the notice was written for and lands the shell there. One instance lives for the
app in
`CoachDependencies.bookingNotices` (`lily/App/AppDependencies+Coaches.swift`). Since 2026-12-07 (slice Y6a) it is
also where a build without the Coaches tab stops every notice: all three ways end here, so none can select a tab
that is not there.

## Interface

- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener]`: `final class
  BookingNoticeOpener: BookingNoticeOpening`. `init(coach: any CoachProfileStore, changes: ChangeTracker,
  navigation: AppNavigation, logger: any Logging)`; `open(for role: BookingRole, bookingID: String, from source:
  String) async`. `changes` is the coach-changes counter the feature's lists, pages and bookings store reload on
  (the own-coach store does not listen to it since 2026-12-08, slice Y7: [`../State/EGM.md`](../State/EGM.md));
  `source` only names what asked, for the log (`notice <item id>`, `a notification`, `a conversation`).

## Invariants

- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]` (2026-12-07, slice Y6a):
  the one refusal comes first. When the shell does not draw the Coaches tab (`AppNavigation.shows(.coaches)` is
  false: `AppConfig.FeatureFlags` switched coaches off in the build) the call returns with one warning line and
  does nothing else: the counter is not bumped, the caller's coach is not loaded, no tab is selected and no sheet
  is lowered.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: with the tab shown, the
  change counter is bumped first, once per call and for either role, so the pane landed on (and every other
  coaches screen) reads again; the opener fetches no booking itself, and `bookingID` is used for the log alone.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: the pane is
  `CoachesSegment.mySessions` unless the role is `.coach` and the caller is a coach. For `.coach` the caller's own
  coach is settled first, awaited, because the Coaching pane is offered only once that coach is known. Since
  2026-12-08 (slice Y7) how depends on what the store holds. A coach it holds (`isCoach`) is read only when
  stale (`CoachProfileStore.loadIfStale()`), never asked for anew: the notice's own bump is no reason any more,
  so a coach's notice usually costs no read of the coach. Anything else is asked for again
  (`CoachProfileStore.reload()`), an answer of "no coach" included: the notice contradicts it (the caller became
  a coach on another device), and the store would otherwise hold it for its freshness window. (Until slice Y7
  it was `loadIfStale()` either way, and the bump before it had made the store stale, so every coach's notice
  cost a read.) `isCoach` then decides. A booker's notice loads nothing. A notice written for a coach whose
  caller is still none after that `reload()` (the profile went, another account) lands on My sessions with a
  warning, and so does a role this build does not know (`BookingRole.unknown`), without the load and without
  the warning.
- `[lily/Features/Coaches/Services/BookingNoticeOpener.swift:BookingNoticeOpener.open]`: the landing is
  `AppNavigation.showCoaches(_:)` and nothing else: it lowers the shell's sheets (the profile sheet and, since
  slice Y6a, the review sheet: `AppNavigation.lowerShellSheets()`), selects the Coaches tab, pops what was pushed
  there and shows the pane from its top
  ([`../../../Core/Navigation/EGM.md`](../../../Core/Navigation/EGM.md)). With the tab shown the call always
  lands, and nothing reaches the popup from here in either case (a failed coach load is reported by the store).

## Side Effects

- None of the following in a build without the Coaches tab: there the call only writes its warning line.
- `ChangeTracker.recordChange()` on the coach-changes counter, once per call.
- Network, only for a coach's notice and only through the injected store: `CoachProfileStore.loadIfStale()`
  while the store holds a coach (a request only when that coach is stale), `CoachProfileStore.reload()`
  otherwise (one request for a signed-in caller).
- Navigation: `AppNavigation.showCoaches(_:)` (`selectedTab`, `coachesPath`, `coachesSegment`, `coachesLanding`,
  `coachesStack` when pages were pushed, `keepsTabBarWhole`, `isProfilePresented`, and through
  `lowersReviewSheet` the review sheet).
- Log lines, category `.coaches`, ids only: at info `Booking <id> opened from <source> on <segment>`; at warning
  `Booking <id> was announced to a coach, but the caller is none` and (2026-12-07, slice Y6a) `Booking <id> not
  opened from <source>: coaches are switched off in this build`.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root): `BookingNoticeOpenerTests` in
  `lilyTests/Coaches/BookingNoticeTests.swift` (`aBookersNoticeLandsOnMySessionsAndMarksTheListsStale`,
  `aCoachsNoticeLandsOnCoachingOnceTheCoachIsKnown`, `someoneWhoIsNoCoachLandsOnMySessions` and, since
  2026-12-08 (slice Y7), `aCoachsNoticeAsksAgainWhenTheStoreKnowsOfNoCoach`: one `reload()` and no
  `loadIfStale()` turn an answer of "no coach" into the Coaching pane; the second now pins one `loadIfStale()`
  and no `reload()` for a coach the store holds, the third one `reload()` for the coach's notice and none for
  the unknown role). The suite runs over `SpyCoachProfileStore`; that the notice's bump costs a real
  `MyCoachStore` no read is pinned by the store's own suites ([`../State/EGM.md`](../State/EGM.md)). Through the
  composition root `AppDependenciesCoachNoticeTests.theInboxNoticesOpenTheirPanes` and
  `aConversationCarriesTheRequestAndANotificationOpensItsPane`; the callers' sides in
  `BookingNoticeTests.aTapOpensThePaneOfTheSideItWasWrittenFor` and `lilyTests/Push/BookingPushTests.swift`.
- The build without the tab (2026-12-07, slice Y6a): `CoachesFlagTests.aNoticeOpensNothingAndAsksNothing` in
  `lilyTests/Coaches/CoachesFlagTests.swift`, over an `AppNavigation(tabs:)` that leaves Coaches out (the tab
  stays where it was, the counter at 0, no coach load, one warning mentioning `Booking b1 not opened` and
  `switched off`). Not rendered: the flag is a compile-time constant, on in every configuration.
