# Build, tests, CI and the simulator

> ci.sh internals, shards, the test gate, simulator and XCUITest lessons, screenshot and recording recipes, the CI runner's flakes and what fixed them. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

`-skipPackagePluginValidation` is needed by every `xcodebuild` call (the README's build command and `ci.sh`) because Amplify pulls in `smithy-swift`, whose build plug-in `xcodebuild` otherwise refuses to validate without an interactive approval; Xcode asks once in the IDE.

The `ui` and `ui-ipad` stages pick a simulator for you (lazily: `lint`, `archive-products` and `restore-products` never call `simctl`, so they run on a Mac whose runtimes are unavailable, and the `Xcode:` and `Destination:` lines print once, by the first stage that runs `xcodebuild`; `XCODEBUILD_DESTINATION` overrides the pick), and both test stages pass `-parallel-testing-enabled NO`: simulator clones intermittently failed to launch the UI test runner, and for the unit tests a clone made the suite take minutes on a loaded CI runner where it otherwise finishes in seconds; a hand-typed `xcodebuild ... test` would run without that flag. A test stage passes only when its log shows a passed test: it fails with "no tests were executed" when none shows and with "every test was skipped" when the last `Executed N tests, with M tests skipped` line has N == M (`LilyIPadTests` alone on an iPhone), because `xcodebuild` exits 0 and prints a passing suite when `-only-testing` matches nothing; `ci.sh lint` self-checks that gate over five fixture logs (six, marked 2026-12-26: `xctest`, `swift-testing`, `skipped`, `summary-only`, `empty` and `retried`, `check_executed_tests_gate`).

Tests use Swift Testing and fakes for every interface (`lilyTests/Support/TestDoubles.swift`, with fixtures in `TestFixtures.swift` (`SportEvent.fixture`, `EventDraft.fixture`), the scriptable `FakeEventRepository.swift` beside them (it can hold requests open and turns a created draft into a hosted, joined event) and the API client fakes and contract samples in `NetworkingDoubles.swift`; `makeEventListViewModel(...)` builds a list view model over fakes and `settle(until:)` / `settle(untilAsync:)` yield until a condition holds, bounded). Every fake that can park a request does so through the shared `HoldsRequests` protocol over `RequestHold` (`Support/RequestHold.swift`: `holdsRequests`, `releaseRequests()`), calls are recorded as `Recorded<Value>`, and `SpyLogger` (`Support/SpyLogger.swift`) is asserted by count plus fragments (`count(in:at:)`, `hasLine(in:at:mentioning:)`, `lines(...).mentioning(...)` (removed 2026-11-02; the harness form is `logs(level).mentioning(...)`)), never by whole sentences; `ScriptedAttempt` counts how many tries a repeat cost; `EventDetailHarness`, `CreateEventHarness`, `GroupHarness`, `RealtimeHarness`, `TournamentHarness` and `PushHarness` build the view models over the fakes (one `TermsCountingReporter` served them all, removed 2026-11-08 with the terms gate: the harnesses report into one shared `ErrorCenter`); `LocationDoubles` holds the location fakes, `TestFixtureFiles` is the one bundle lookup for `lilyTests/Fixtures`, `makeSignedInMockDependencies(extraArguments:)` builds a signed-in mock composition root, `TestDefaults` removes its `UserDefaults` suite and `StubBackend` its handler when the test ends, and `AppErrorCases` lists every `AppError` case (a new case fails to compile until listed). `SendFailingWithTests` proves `send(_:failingWith:)` once and `BackendErrorCodeTests.everyCodeMapsToItsCase` holds the one code-to-case table, so a repository suite pins only its route-specific codes; `ReleaseAfterCancelTests` pins that the chat view model, the realtime controller, the Discover view model and the session controller are released after cancel or sign-out.
UI tests in `lilyUITests/` (`LilySmokeTests` for landing, Explore, map, filters, joining and creating; `LilySignInTests` for the sign-in sheet, the email form and the interests page a new account sees (2026-12-01); `LilyGroupsTests` for Home, the groups on Explore, direct invites and the chat; `LilyChatTests` for the Chats tab, the inbox, deleting a conversation, replying and attaching a photo or a file; `LilyPeopleTests` for participants, profiles and the public roster; `LilyEventEditTests` for the host's Edit and the map picker's settle rule; `LilyRosterTests` for the roster's actions, leaving a group from its detail and the guest's Tournaments segment; `LilyDiscoverTests` for the places and distances on Discover and creating a group; `LilyLanguageTests` for the Language row on Profile; `LilyProfileTests` for the contact form, the Currency row, the display name editor (2026-10-31) and signing out back to the landing; `LilyTournamentTests` (+ Helpers) for the tournaments; `LilyStateTests` for the states no happy path reaches (a full game's disabled Join and "Full" bar, a game past the number it needs, a failed Explore load with its popup and the recovery by pull-to-refresh, the landing at an accessibility type size reaching every button); `LilyIPadTests` for the regular-width layouts; all extend `LilyUITestCase`, which launches the app and holds the primitives (`selectTab`, `assertBecomesEnabled`, the one positive `isEnabled` check, `scrollUntilHittable(_:_:direction:maxSwipes:)` (the message since 2026-11-02), `dragUpUntilExists`, `pullToRefresh`, `openSignInSheet`), with the screen-reaching helpers in `LilyUITestCase+Screens.swift` (`openInbox`, `chatsRow`, `openRoom`, `openFromHome`, `card(containing:)`, `showDiscover` (2026-11-02)), the element primitives in `LilyUITestCase+Elements.swift` (`text(of:)`, `tapAfterScrolling`, `waitUntil`, `confirm`, `confirmAlert`) and the fixture row ids in `MockIDs` (both 2026-11-02), and the chat ones in `LilyChatTests+Attachments.swift`; a new chat test goes in an `@objc` extension file such as `LilyChatTests+Rows.swift`, the class being at its size limit (2026-12-26, review finding LT2-02: the `@objc` is not what finds it; the section of that date below)) launch the real app with the `-reset-session`, `-mock-location`, `-mock-auth`, `-mock-events` and `-app-language en` arguments (the last so copy assertions never depend on the Mac's language list) (see `AppConfig.LaunchArguments`; `-start-as-guest` skips the landing; `-mock-auth` swaps Cognito for the mock so no run needs the pool, `-mock-auth-confirm` makes the mock's sign-up ask for the code `123456` and `-mock-auth-fail` makes every auth call fail, both implying `-mock-auth`; `-mock-events` serves the fixture events in memory so no backend needs to run, and `-mock-events-fail` with it makes the first events load fail with "You're offline" (reads by id, joins and creates untouched), so the failed state can be walked; `-api-base-url <url>` points the app at another Laurel, see [Backend](auth-and-backend.md#backend); `-mock-user-id <sub>` makes every mock sign-in yield that user (display name derived from it as from an email), so two simulators can act as two people; `-realtime-endpoint <url>` points the realtime connection at another endpoint; `-app-language <code>` shows the app in one of its seven languages for the run, see [Languages](localization.md#languages); the four take the next argument as their value; `-mock-terms-pending`, which with `-mock-events` made the mock account owe the terms for the run, was removed 2026-11-08 with the terms gate — agreement is by use, see [Groups](groups.md#groups)). The arguments are honoured in debug builds only (`AppConfig.LaunchArguments.isHonored`); a release build ignores them. The tests query controls by the identifiers in `Config/AccessibilityIdentifiers.swift` and mirror those literals, as they mirror the launch arguments, because the test target cannot import the app module. They swipe the landing's intro through its four slides (`intro-pager`; the page on screen is read from the hittability of the headlines' second lines "near you.", "in one tap.", "or start one.", "or set one up.", since the miniatures are hidden from accessibility) with both buttons still hittable on the last, and walk the landing → Explore and landing → sign-in sheet → mock Apple → Explore paths, plus selecting a pin on the Events map, which asserts the preview card stays clear of the floating tab bar (since 2026-12-04 the selected pin's pull-up panel, found as `app.otherElements["map-selected-card"]`; its walks are in `LilySmokeTests+Map`, see `events.md`) (the states no happy path reaches assert their frames against the tab bar too, since an `exists` check does not see an element under it). In map mode the map is always shown, whatever the list would say: `MapFraming.initialRegion` (unit tested) opens it on the user's position at the filter's diameter padded by 1.3 (the default 10 km radius without one), so a pin at the radius stays clear of the edge, `.userLocation(fallback: .automatic)` while the position is unknown, and the camera moves to the user once when the position arrives unless they already panned. Another drops the filter panel down, picks Football, checks that list and map shrink to that one game, and resets the filters. Four more cover the sign-in sheet: with `-mock-auth-fail` a failed sign-in must show the error popup *above* the sheet, signing in from the guest Profile tab must close the sheet, with `-mock-auth-confirm` a sign-up from the email form must lead to the "Check your email" step, where typing `123456` and tapping Confirm signs the new user in, and the sign-up mode must carry the agreement footnote (`auth-agreement`, naming Terms of use and Privacy policy as tappable links; Terms of use opens the in-app terms as a sheet, closed through `legal-close`; superseded 2026-12-03: as a page pushed inside the sign-in sheet, left by the bar's back button, the form keeping what was typed). The terms-sheet walk ("Before you join in", `terms-accept`, "I agree" closing it) was removed 2026-11-08 with the terms gate: the app never prompts to accept terms, agreement is by use through that footnote. One more signs in, opens "Doubles, all levels", taps Join, checks the control turns into Leave with "2 of 4 joined", finds the game under Home without a manual refresh, opens it from there, taps Leave, checks Join is back with "1 of 4 joined", and finds the card gone from Home on the way back. Two more cover creating a game: a guest tapping the floating "+" must get the sign-in sheet, not the form; and a signed-in user opens the form, types "Thursday five-a-side" and "Test Park" (the spot comes from the mock location, so the map step is skipped), taps Create, sees the sheet close, finds the game under Home and its detail saying "You host this game" ("You host this event" since the 2026-10-18 rename). That create test types into text fields, which needs the simulator's software keyboard, so `ci.sh` switches Simulator.app's "Connect Hardware Keyboard" off (`defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false`) before the UI stage; a hand-typed `xcodebuild ... test` needs the same. The groups tests walk Home and its guest prompt, the carousel's "See all" into Discover and its search ("Berlin" finds Berlin Basketball), joining a public group from Discover and finding it on Home, a game created from a group's detail (opened from the carousel) showing up in its Events segment and in the Explore list behind it with the group badge, the form's Group row (preset from a group, "No group" from Explore), inviting Marta into Sunday Padel Crew from its detail (the sheet's search narrows the list to her and her button reads "Invited" afterwards), opening Kreuzberg Kickers from the Chats tab, typing "See you at seven" and finding it as a bubble (asserted by its text, because a bubble's identifier is the client id chosen for that send) with the composer empty again, and the unread fixture room carrying a dot on its Chats row until the room has been opened. The chat tests cover the Chats tab (the pinned inbox row previewing "Noor invited you to Climbing Buddies" above the rooms), replying (a long press on Marta's "Anyone up for a game this week?" offers Reply, `chat-reply-preview` shows "Replying to Marta" and the line above the field, and the sent bubble carries a `message-quote-*` element whose label holds the original's text), attaching a photo (launched with `-mock-attachment-picker`: `chat-attach`, then "Photo library" adds the bundled photo without a picker, the strip above the field shows its tile with an X, Send opens once the mock upload is done, the sent bubble is a `message-attachment-image-*` element and a tap on it opens `attachment-viewer`, closed through `attachment-viewer-close`; a second walk sends five pictures, taps the "+N" tile, which opens the fifth, and pages through all five reading `attachment-viewer-position`), attaching a file (the same flag: "File" adds the bundled `training-plan.pdf`, the strip shows its chip by name, the sent bubble carries a `message-attachment-file-*` card and a tap opens QuickLook, whose bar is `navigationBars["training-plan"]` and whose Done is the X under `QLOverlayDoneButtonAccessibilityIdentifier`), the inbox (Accept opens the Climbing Buddies chat, leaves the card saying "You joined" and puts the group on Home; Decline leaves "Declined" and no Accept; the reminder card opens the game's detail) deleting the conversation with Marta from the room's "more" menu (`chat-more`, then `chat-clear`, then the confirmation's "Delete chat"): the chat closes, her row is gone from the Chats root and Kreuzberg Kickers still opens; and clearing a group room from its Chats row's context menu, which keeps the row, clears its dot and empties the room. The "2" badge on the Chats tab (one unread room plus the unseen inbox) is checked by screenshot, not by a test: the iOS 26 tab bar exposes neither a value nor a child for a SwiftUI `.badge`, so XCUITest cannot see it (a VoiceOver gap worth revisiting) (corrected 2026-11-02, deep-review finding L006: the Chats tab's badge is read through the tab's accessibility value `AppBranding.Chats.unreadChats(n)`, set beside `.badge` in `MainTabView` since 2026-09-29 because a SwiftUI `.badge` itself is not in the accessibility tree (2026-11-12: the `.badge` is gone — the count is drawn into the glyph image by `TabBadgeRenderer` — and the accessibility value stays the seam); `LilyChatTests.testChatsTabShowsInboxRowAndRooms` (2026-09-29) expects "3 unread chats" (Kickers, the conversation with Marta, the unseen inbox; the count since 2026-10-14) and "2 unread chats" after opening a room, through `expectBadge(of:toRead:)`). The people tests sign in, open "Sunset 5-a-side" from Explore, find "Who's in" with Marta's host row (chip "Host"), tap it and land on her profile (title "Marta", a "Message" button, Kreuzberg Kickers under "Groups in common"); open Berlin Basketball from the Explore carousel (one swipe aligns its tile), find the Members segment although the caller is not in the group, see Dev and Marta but no "You" row, and open Dev's profile from his row; tap "Message" on Jonas's profile (reached from "Who's in") and land in a chat titled "Jonas" on the Chats stack, whose root then lists the conversation as a row captioned "Direct message"; and open the fixture conversation with Marta from the Chats tab (her lines show, the info button leads to her profile, which offers no "Message" there: the chat is one Back away) and check that Home lists Kreuzberg Kickers but not her. The tournament tests create a tournament from Explore's "+" and find it on Home, name a team on the Kickers Cup, start it from its menu and read the bracket (seed 1's bye, the one first-round match, the rounds' titles), confirm Jonas's report and report a score in Tuesday Table Tennis (the standings row by `standing-<entryId>`, "Reported" on the match's row), open the table-tennis room from Chats and the tournament from its info button, find the Kickers Cup under Kreuzberg Kickers' Tournaments segment, schedule the started cup's first-round match from the match sheet ("Schedule match", the venue prefilled, Save; the row reads "Scheduled" with the place) accept Noor's invite into the Padel Open from the inbox (the card names "Padel · Round robin · Individuals"; the detail opens on Home with Leave showing, since registration is open; back in the inbox the card says "You joined"), leave a tournament from its detail (its room leaves the Chats tab at once) open the match reminder from the inbox (the match sheet comes up over the detail; a swipe down closes it and leaves the detail on its Matches segment), and read Discover tournaments from "See all" (the Kickers Cup alone: the in-progress Table Tennis and the private Padel Open are not listed). The roster tests leave Kreuzberg Kickers from its detail (the group leaves Home and Chats without a refresh and the public detail stays, with Join group), promote Ines to admin and remove Luca from Sunday Padel Crew as its owner ("6 members" becomes "5 members"), press a plain member's row on Dev and land on his profile (no menu lifts), see Events | Tournaments as a guest on Kickers with the Kickers Cup under Tournaments, and report a group from its menu (a reason, Send, thanks). The UI tests never pass `-mock-chat-replies` (see [Groups](groups.md#groups)) or `-realtime-endpoint`.

UI tests in `lilyUITests/` (`LilySmokeTests` for landing, Explore, map, filters, joining and creating; `LilySignInTests` for the sign-in sheet, the email form and the interests page a new account sees (2026-12-01); `LilyGroupsTests` for Home, the groups on Explore, direct invites and the chat; `LilyChatTests` for the Chats tab, the inbox, deleting a conversation, replying and attaching a photo or a file; `LilyPeopleTests` for participants, profiles and the public roster; `LilyEventEditTests` for the host's Edit and the map picker's settle rule; `LilyRosterTests` for the roster's actions, leaving a group from its detail and the guest's Tournaments segment; `LilyDiscoverTests` for the places and distances on Discover and creating a group; `LilyLanguageTests` for the Language row on Profile; `LilyProfileTests` for the contact form, the Currency row, the display name editor (2026-10-31) and signing out back to the landing; `LilyTournamentTests` (+ Helpers) for the tournaments; `LilyStateTests` for the states no happy path reaches (a full game's disabled Join and "Full" bar, a game past the number it needs, a failed Explore load with its popup and the recovery by pull-to-refresh, the landing at an accessibility type size reaching every button); `LilyIPadTests` for the regular-width layouts; all extend `LilyUITestCase`, which launches the app and holds the primitives (`selectTab`, `assertBecomesEnabled`, the one positive `isEnabled` check, `scrollUntilHittable(_:_:direction:maxSwipes:)` (the message since 2026-11-02), `dragUpUntilExists`, `pullToRefresh`, `openSignInSheet`), with the screen-reaching helpers in `LilyUITestCase+Screens.swift` (`openInbox`, `chatsRow`, `openRoom`, `openFromHome`, `card(containing:)`, `showDiscover` (2026-11-02)), the element primitives in `LilyUITestCase+Elements.swift` (`text(of:)`, `tapAfterScrolling`, `waitUntil`, `confirm`, `confirmAlert`) and the fixture row ids in `MockIDs` (both 2026-11-02), and the chat ones in `LilyChatTests+Attachments.swift`; a new chat test goes in an `@objc` extension file such as `LilyChatTests+Rows.swift`, the class being at its size limit) launch the real app with the `-reset-session`, `-mock-location`, `-mock-auth`, `-mock-events` and `-app-language en` arguments (the last so copy assertions never depend on the Mac's language list; `-freeze-aurora` is the sixth since 2026-10-16, marked 2026-12-26: `LilyUITestCase.launchArguments`) (see `AppConfig.LaunchArguments`; `-start-as-guest` skips the landing; `-mock-auth` swaps Cognito for the mock so no run needs the pool, `-mock-auth-confirm` makes the mock's sign-up ask for the code `123456` and `-mock-auth-fail` makes every auth call fail, both implying `-mock-auth`; `-mock-events` serves the fixture events in memory so no backend needs to run, and `-mock-events-fail` with it makes the first events load fail with "You're offline" (reads by id, joins and creates untouched), so the failed state can be walked; `-api-base-url <url>` points the app at another Laurel, see [Backend](auth-and-backend.md#backend); `-mock-user-id <sub>` makes every mock sign-in yield that user (display name derived from it as from an email), so two simulators can act as two people; `-realtime-endpoint <url>` points the realtime connection at another endpoint; `-app-language <code>` shows the app in one of its seven languages for the run, see [Languages](localization.md#languages); the four take the next argument as their value (six, marked 2026-12-26: `-open-url <url>` and `-mock-premium <scene>` do too; the whole list is in `AGENTS.md`); `-mock-terms-pending`, which with `-mock-events` made the mock account owe the terms for the run, was removed 2026-11-08 with the terms gate — agreement is by use, see [Groups](groups.md#groups)). The arguments are honoured in debug builds only (`AppConfig.LaunchArguments.isHonored`); a release build ignores them. The tests query controls by the identifiers in `Config/AccessibilityIdentifiers.swift` and mirror those literals, as they mirror the launch arguments, because the test target cannot import the app module. They swipe the landing's intro through its four slides (`intro-pager`; the page on screen is read from the hittability of the headlines' second lines "near you.", "in one tap.", "or start one.", "or set one up.", since the miniatures are hidden from accessibility) with both buttons still hittable on the last, and walk the landing → Explore and landing → sign-in sheet → mock Apple → Explore paths, plus selecting a pin on the Events map, which asserts the preview card stays clear of the floating tab bar (since 2026-12-04 the selected pin's pull-up panel, found as `app.otherElements["map-selected-card"]`; its walks are in `LilySmokeTests+Map`, see `events.md`) (the states no happy path reaches assert their frames against the tab bar too, since an `exists` check does not see an element under it). In map mode the map is always shown, whatever the list would say: `MapFraming.initialRegion` (unit tested) opens it on the user's position at the filter's diameter padded by 1.3 (the default 10 km radius without one), so a pin at the radius stays clear of the edge, `.userLocation(fallback: .automatic)` while the position is unknown, and the camera moves to the user once when the position arrives unless they already panned. Another drops the filter panel down (superseded 2026-11-05: the filter is a full-screen form sheet, which the test opens), picks Football, checks that list and map shrink to that one game, and resets the filters. Four more cover the sign-in sheet: with `-mock-auth-fail` a failed sign-in must show the error popup *above* the sheet, signing in from the guest Profile tab (superseded 2026-11-07: there is no Profile tab, the profile is a sheet behind the corner button, and a guest signs in from the prompts) must close the sheet, with `-mock-auth-confirm` a sign-up from the email form must lead to the "Check your email" step, where typing `123456` and tapping Confirm signs the new user in, and the sign-up mode must carry the agreement footnote (`auth-agreement`, naming Terms of use and Privacy policy as tappable links; Terms of use opens the in-app terms as a sheet, closed through `legal-close`; superseded 2026-12-03: as a page pushed inside the sign-in sheet, left by the bar's back button, the form keeping what was typed). The terms-sheet walk ("Before you join in", `terms-accept`, "I agree" closing it) was removed 2026-11-08 with the terms gate: the app never prompts to accept terms, agreement is by use through that footnote. One more signs in, opens "Doubles, all levels", taps Join, checks the control turns into Leave with "2 of 4 joined", finds the game under Home without a manual refresh, opens it from there, taps Leave, checks Join is back with "1 of 4 joined", and finds the card gone from Home on the way back. Two more cover creating a game: a guest tapping the floating "+" must get the sign-in sheet, not the form; and a signed-in user opens the form, types "Thursday five-a-side" and "Test Park" (the spot comes from the mock location, so the map step is skipped), taps Create, sees the sheet close, finds the game under Home and its detail saying "You host this game" ("You host this event" since the 2026-10-18 rename). That create test types into text fields, which needs the simulator's software keyboard, so `ci.sh` switches Simulator.app's "Connect Hardware Keyboard" off (`defaults write com.apple.iphonesimulator ConnectHardwareKeyboard -bool false`) before the UI stage; a hand-typed `xcodebuild ... test` needs the same. The groups tests walk Home and its guest prompt, the carousel's "See all" into Discover and its search ("Berlin" finds Berlin Basketball), joining a public group from Discover and finding it on Home, a game created from a group's detail (opened from the carousel) showing up in its Events segment and in the Explore list behind it with the group badge, the form's Group row (preset from a group, "No group" from Explore), inviting Marta into Sunday Padel Crew from its detail (the sheet's search narrows the list to her and her button reads "Invited" afterwards), opening Kreuzberg Kickers from the Chats tab, typing "See you at seven" and finding it as a bubble (asserted by its text, because a bubble's identifier is the client id chosen for that send) with the composer empty again, and the unread fixture room carrying a dot on its Chats row until the room has been opened. The chat tests cover the Chats tab (the pinned inbox row previewing "Noor invited you to Climbing Buddies" above the rooms), replying (a long press on Marta's "Anyone up for a game this week?" offers Reply, `chat-reply-preview` shows "Replying to Marta" and the line above the field, and the sent bubble carries a `message-quote-*` element whose label holds the original's text), attaching a photo (launched with `-mock-attachment-picker`: `chat-attach`, then "Photo library" adds the bundled photo without a picker, the strip above the field shows its tile with an X, Send opens once the mock upload is done, the sent bubble is a `message-attachment-image-*` element and a tap on it opens `attachment-viewer`, closed through `attachment-viewer-close`; a second walk sends five pictures, taps the "+N" tile, which opens the fifth, and pages through all five reading `attachment-viewer-position`), attaching a file (the same flag: "File" adds the bundled `training-plan.pdf`, the strip shows its chip by name, the sent bubble carries a `message-attachment-file-*` card and a tap opens QuickLook, whose bar is `navigationBars["training-plan"]` and whose Done is the X under `QLOverlayDoneButtonAccessibilityIdentifier`), the inbox (Accept opens the Climbing Buddies chat, leaves the card saying "You joined" and puts the group on Home; Decline leaves "Declined" and no Accept; the reminder card opens the game's detail) deleting the conversation with Marta from the room's "more" menu (`chat-more`, then `chat-clear`, then the confirmation's "Delete chat"): the chat closes, her row is gone from the Chats root and Kreuzberg Kickers still opens; and clearing a group room from its Chats row's context menu, which keeps the row, clears its dot and empties the room. The "2" badge on the Chats tab (one unread room plus the unseen inbox) is checked by screenshot, not by a test: the iOS 26 tab bar exposes neither a value nor a child for a SwiftUI `.badge`, so XCUITest cannot see it (a VoiceOver gap worth revisiting) (corrected 2026-11-02, deep-review finding L006: the Chats tab's badge is read through the tab's accessibility value `AppBranding.Chats.unreadChats(n)`, set beside `.badge` in `MainTabView` since 2026-09-29 because a SwiftUI `.badge` itself is not in the accessibility tree (2026-11-12: the `.badge` is gone — the count is drawn into the glyph image by `TabBadgeRenderer` — and the accessibility value stays the seam); `LilyChatTests.testChatsTabShowsInboxRowAndRooms` (2026-09-29) expects "3 unread chats" (Kickers, the conversation with Marta, the unseen inbox; the count since 2026-10-14) and "2 unread chats" after opening a room, through `expectBadge(of:toRead:)`). The people tests sign in, open "Sunset 5-a-side" from Explore, find "Who's in" with Marta's host row (chip "Host"), tap it and land on her profile (title "Marta", a "Message" button, Kreuzberg Kickers under "Groups in common"); open Berlin Basketball from the Explore carousel (one swipe aligns its tile), find the Members segment although the caller is not in the group, see Dev and Marta but no "You" row, and open Dev's profile from his row; tap "Message" on Jonas's profile (reached from "Who's in") and land in a chat titled "Jonas" on the Chats stack, whose root then lists the conversation as a row captioned "Direct message"; and open the fixture conversation with Marta from the Chats tab (her lines show, the info button leads to her profile, which offers no "Message" there: the chat is one Back away) and check that Home lists Kreuzberg Kickers but not her. The tournament tests create a tournament from Explore's "+" and find it on Home, name a team on the Kickers Cup, start it from its menu and read the bracket (seed 1's bye, the one first-round match, the rounds' titles), confirm Jonas's report and report a score in Tuesday Table Tennis (the standings row by `standing-<entryId>`, "Reported" on the match's row), open the table-tennis room from Chats and the tournament from its info button, find the Kickers Cup under Kreuzberg Kickers' Tournaments segment, schedule the started cup's first-round match from the match sheet ("Schedule match", the venue prefilled, Save; the row reads "Scheduled" with the place) accept Noor's invite into the Padel Open from the inbox (the card names "Padel · Round robin · Individuals"; the detail opens on Home with Leave showing, since registration is open; back in the inbox the card says "You joined"), leave a tournament from its detail (its room leaves the Chats tab at once) open the match reminder from the inbox (the match sheet comes up over the detail; a swipe down closes it and leaves the detail on its Matches segment), and read Discover tournaments from "See all" (the Kickers Cup alone: the in-progress Table Tennis and the private Padel Open are not listed). The roster tests leave Kreuzberg Kickers from its detail (the group leaves Home and Chats without a refresh and the public detail stays, with Join group), promote Ines to admin and remove Luca from Sunday Padel Crew as its owner ("6 members" becomes "5 members"), press a plain member's row on Dev and land on his profile (no menu lifts), see Events | Tournaments as a guest on Kickers with the Kickers Cup under Tournaments, and report a group from its menu (a reason, Send, thanks). The UI tests never pass `-mock-chat-replies` (see [Groups](groups.md#groups)) or `-realtime-endpoint`.

The UI classes are grouped into shards of similar running time in `UI_SHARDS` in `scripts/ci.sh`; `ci.sh lint` fails when a test class under `lilyUITests/` (any class deriving from `LilyUITestCase` or `XCTestCase`, whatever its name) is in no shard (or in two), when `LilyIPadTests` is in one (it would only skip itself on an iPhone) or the workflow's `shard:` matrix does not list every shard, so a new test class has to be placed before CI goes green.

Linting uses [SwiftLint](https://github.com/realm/SwiftLint) (`brew install swiftlint`) with the rules in `.swiftlint.yml`; CI runs it in strict mode, so every warning fails the build, and pins the release (0.65.1, downloaded from GitHub's `portable_swiftlint.zip` and verified against `SWIFTLINT_SHA256`; both values sit in the workflow's top-level `env:` and change together), because a release's newly default-on rule would otherwise turn the gate red with no code change; `ci.sh lint` prints `SwiftLint <version>` and fails on a mismatch only when `SWIFTLINT_VERSION` is exported, so a developer Mac lints with whatever brew installed. Lint also runs `python3 -I scripts/test_l10n_check.py` (the catalog checker's own unittest suite) before `scripts/l10n-check.py`, the shard check and the test-gate self-check.

GitHub Actions (`.github/workflows/ci.yml`) runs on every push and pull request to `main` on `macos-26` runners in two stages. The `build-and-unit` job selects the newest Xcode 26 (and hands it to the UI jobs as the job output `developer_dir`, which they take as `DEVELOPER_DIR`, failing loudly when that Xcode is not on their runner instead of picking another), installs the pinned SwiftLint release into `$HOME/.swiftlint` ahead of the image's brew copy, runs `scripts/ci.sh build-and-unit` (lint with the string-catalog and shard checks, one build for testing, the unit tests without rebuilding), builds the Release configuration for the simulator platform (`ci.sh release-build`, unsigned, so a `#if DEBUG`-only symbol used from release code fails here; since 2026-12-30 in a job of its own, `release-build`, beside this one: the entry of that date at the end) and archives the simulator products and the `.xctestrun` as a tar (`ci.sh archive-products`; a tar because `upload-artifact` stores every file as 644 and the apps would not launch). Then a matrix of `ui-tests` jobs, one per shard (`1` to `4` on the iPhone, each about 18 minutes of tests on the runner (2026-12-09: `1` to `5`, each about 18 minutes of tests on a Mac; the section of that date below; ten since the fix steps of December 2026, marked 2026-12-26: `UI_SHARDS` in `scripts/ci.sh` and the workflow's `shard: [1, ..., 10, ipad]`), `ipad` for `LilyIPadTests` on an iPad; both simulators are arm64, so one build serves all; the UI jobs may run 60 minutes, since a constrained runner once took a 34-minute shard past 45), restores the archive (`ci.sh restore-products`) and runs `scripts/ci.sh ui-shard <shard>` through `xcodebuild test-without-building -xctestrun`, which needs neither the project nor a package resolution. Every UI stage first warms the simulator up (`warm_up_simulator`: boot, install the built app, launch it once with the mock arguments, terminate) and runs one throwaway XCUITest session (`warm_up_test_session`: the family's landing test, verdict printed and ignored), because on a cold runner the first XCTest launch of a shard timed out at 60 s and the iPad's first accessibility queries did the same, both before any assertion; the device is resolved once as a UDID (the newest runtime's), so the warm-up and xcodebuild share it (resolved twice by name they once booted two iPads on a runner with two runtimes). A shard retries a failing test once (`-retry-tests-on-failure -test-iterations 2`) and names every test that passed only on the retry, so a cold runner's launch timeout does not fail the run and a flake still shows in the log; local `ui` and `ui-ipad` runs never retry. Run as one job the suite had outgrown the 45-minute job limit; each job keeps that limit (superseded, marked 2026-12-26: the build job keeps 45 minutes, the UI jobs have 60, as the sentence on the shards above says; `timeout-minutes` in `ci.yml`), and the result bundles of every job are uploaded as artifacts (`test-results-build`, `test-results-ui-<shard>`). The runner needs Xcode 26.5 or newer, the same minimum as the README's "Run it" section. The workflow declares `permissions: contents: read`. Every `uses:` in the workflow is pinned to a commit SHA, with the release tag it was resolved from in a trailing comment; Dependabot (`.github/dependabot.yml`, `github-actions`, weekly) proposes the bumps as one grouped pull request, so a week's updates cost one CI run.

To run on the mock auth service, launch with `-mock-auth`; add `-mock-auth-fail` to make every auth call fail and see the error popup, or `-mock-auth-confirm` to walk the confirmation step with the code `123456` (previews can use `AppDependencies.makeMock(authBehavior: .fail(.network))` or `.requireConfirmation(code:)`) (parameter removed 2026-11-02: build `makeDefault(arguments: [.mockAuth, .mockEvents, .mockAuthFail], defaults:)` instead, as `makeMockDependencies(extraArguments:)` does). Without any of them the app talks to the real pool.

## Rules moved from `AGENTS.md` (2026-12-26)

`AGENTS.md` had grown to 355 lines against its own "under about 300" (review finding LDOC-03). What follows left it on 2026-12-26 and is in force as before: each item reads as it stood there, and `AGENTS.md` points here. A rule changed later is changed here, with its date.

- **`xcodebuild` by hand.** Unit and UI tests run with `-parallel-testing-enabled NO`. The command line needs `-skipPackagePluginValidation` (Amplify pulls in `smithy-swift`, whose plug-in xcodebuild refuses to validate non-interactively).
- **The software keyboard.** UI tests type into fields, so the simulator's software keyboard must be on; `ci.sh` switches Simulator.app's "Connect Hardware Keyboard" off before the UI stage.
- **`xcode-select`.** If `xcrun` cannot find `simctl`, `xcode-select` points at the Command Line Tools: ask the user to run `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.
- **The GitHub runner** is two to three times slower than a Mac.
- **CI's own stages.** `./scripts/ci.sh build-and-unit` is CI's first job: lint, build for testing, unit (the workflow then runs archive-products; release-build is a job of its own since 2026-12-30). `./scripts/ci.sh ui-shard 2` is one CI UI shard (1..10 or ipad) from archived products, no rebuild. `./scripts/ci.sh release-archive <n>` is the Release archive for a device, build number n (a workflow's run number, or `git rev-list --count HEAD`).
- **Isolation warnings need a whole compile.** After a build `grep "/lily/.*: warning:" build/results/build.log` prints nothing. Only a whole compile proves it (an incremental batch can print none where the whole one warns): remove the app target's intermediates first, or read the Release build's log (the entry of 2026-12-24 below).
- **What `lily/` may hold, plist keys and entitlements.** `find lily -type f ! -name '*.swift' ! -name '*.xcstrings' ! -name 'PrivacyInfo.xcprivacy' | grep -v Assets.xcassets` must print nothing (`ci.sh lint` checks it, hidden files excepted); the privacy manifest must ship at the bundle root. Info.plist is generated: plist keys are `INFOPLIST_KEY_*` build settings, and a key Xcode has no such setting for goes in `lily-Info.plist` at the repository root, which the generated one merges. Entitlements live at the repository root (`lily.entitlements` for Release, `lily.debug.entitlements` for Debug).
- **Swift Testing's compile-time traps.** `#require(items.first(where: \.flag))` does not compile (write the closure), a `try` inside `#expect(...)` or to the right of `&&` must be hoisted, `Attachment` collides with Swift Testing's type (write `lily.Attachment`), and `NavigationPath.count` needs `import SwiftUI`.
- **The test support types** (`lilyTests/Support`), as `AGENTS.md` named them: `FakeAPIClient`, `StubBackend`, `GroupHarness`, `RealtimeHarness`, `TournamentHarness`, `PushHarness`, `SpyLogger`, `HeldSleep`, `DateClock`, `RequestHold`, `CoachesRootHost`, `WindowStand`, `Picture`.
- **`-open-url <url>`** is a link the app is opened with, as a universal link would be: a group chat invite link, `https://iskra.red/join#<token>`, or a coach's share link, `https://iskra.red/coach/<id>`; links on `api.iskra.red` are opened too. The whole list of launch arguments stays in `AGENTS.md`.
- **The one `defaults write` that is allowed.** App state is never seeded with `simctl spawn <udid> defaults write` (the rule stays in `AGENTS.md`). A device preference the run itself changed (the keyboard language) may be reset that way: `defaults write com.apple.keyboard.preferences KeyboardLastUsed -string "en_US@sw=QWERTY;hw=Automatic"`, then shut down and boot.
- **UI tests.** `waitForExistence`, never `exists` right after an action; type through `enter(_:into:)`; long-press menus through `openContextMenu(on:until:)`; a `Form` row below the fold is not in the accessibility tree (`scrollUntilHittable`, `dragUpUntilExists`); a destructive confirmation is a centered alert (`app.alerts.firstMatch`, the `confirm(_:)` helper); menu items are found by identifier; the iPad's tabs are plain buttons (`openTab(titled:)` handles both); map annotations are queried from `app`, not `app.maps`; a `Toggle` in a `Form` is one element whose `tap()` lands on the label; `typeText` bypasses autocorrect and inline predictions, so a test that needs them taps `app.keys[...]`; a mid-page control is brought to the middle by its frame (`dragToMiddle`), one the keyboard covers is tapped through `tapOverTheKeyboard(_:)`; the scroll helpers ask hittability only of an element on screen; a pane of the Coaches root is found by `coachPane(_:)` / `showCoachPane(_:)`, never by its label, which carries a count.
- **Screenshots from a test.** A throwaway `@objc` test writes `XCUIScreen.main.screenshot().pngRepresentation` to the directory in `TEST_RUNNER_SHOT_DIR`, set as a prefix of the command (`TEST_RUNNER_SHOT_DIR=/tmp/x xcodebuild test ...`; written after the action it becomes a build setting and never reaches the runner), with a hardcoded fallback directory in the test; delete the test before the gate. `XCUIScreen` blanks `SecureField`s; `simctl io screenshot` does not.
- **Dynamic Type and language variants.** `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` and `-app-language <code>` as extra launch arguments.

## Dated notes

- **Build and test with `./scripts/ci.sh [lint|build|unit|ui|ui-ipad|all]`.** SwiftLint runs in strict mode from `.swiftlint.yml`; fix violations rather than disabling rules. It picks a simulator, writes logs and `.xcresult` bundles to `build/results/`, and `all` runs locally what GitHub Actions runs across jobs (lint, one build for testing, both test bundles without rebuilding, then the iPad class on an iPad). Since 2026-10-09 CI is two stages (`.github/workflows/ci.yml`): `ci.sh build-and-unit` on one runner (lint, build-for-testing, unit; then `archive-products` tars `build/DerivedData/Build/Products/{Debug-iphonesimulator,*.xctestrun}` into `build/products.tgz`, 84 MB, because `upload-artifact` drops executable bits) and a matrix of `ci.sh ui-shard <1|2|3|ipad>` jobs that `restore-products` and run `xcodebuild test-without-building -xctestrun` (no `-scheme`, no package resolution). The one 45-minute job had been outgrown: the UI suite alone takes 22 minutes on a developer Mac (Tournament 337 s, Chat 221, Groups 211, Smoke 187, EventEdit 129, People 91, SignIn 68, Discover 44, Profile 32, Language 25) and longer on a runner. **A new UI test class must be added to `UI_SHARDS` in `ci.sh`**, grouped by running time; `ci.sh lint` (`check_ui_shards`) fails when any test class under `lilyUITests/` (deriving from `LilyUITestCase` or `XCTestCase`, whatever its name; `class LilyXxxTests: LilyUITestCase` until 2026-10-14) is in no shard or in two, when `LilyIPadTests` is in a shard, or a shard names a class that does not exist, and when the workflow's `shard:` matrix does not list every entry of `UI_SHARDS` (a fourth shard needs a `4` there), so neither can be forgotten. `ui-shard N` runs `UI_SHARDS[N-1]` from the products on disk and needs a prior `build-and-unit` (or `all`); the `.xctestrun` holds `__TESTROOT__`-relative paths, so the archive restores anywhere. The first sharded run (2026-10-09) took 20 minutes for shard 2 and failed two tests that pass on a Mac: a `press(forDuration:)` on the room's first row turned into a scroll on the runner (the test now swipes the row into a hittable position first and presses up to three times until "Reply" exists), and a `Form` footer hint was asserted with `exists` right after typing (now `waitForExistence`). **The GitHub runner is two to three times slower than a Mac: never assert with `exists` right after an action, and give a long-press menu a retry.** A full disk breaks the gate in confusing ways (a unit-test host crash loop with `Fatal error: Index out of range` and `tee: No space left on device`); UI `.xcresult` bundles in `/tmp` reach 250 MB each, so delete them after judging. A test stage passes only when its log shows a `Test Case '...' passed` / `Test case '...' passed` line or Swift Testing's `Test run with N tests in M suites passed` summary (`require_executed_tests`; the `Executed N tests` with N > 0 alternative went 2026-10-14); otherwise it reads the last `Executed N tests, with M tests skipped` line and fails with "every test was skipped" when N == M (`LilyIPadTests` alone on an iPhone, a class-level XCTSkip) and "no tests were executed" else, because `xcodebuild` exits 0 when `-only-testing` matches nothing; `check_executed_tests_gate` self-checks the pattern in lint over five fixture logs. Both test stages run with `-parallel-testing-enabled NO` (2026-09-23 for unit): with clones the unit suite took minutes on a loaded CI runner and one timing-based test failed; without them the same 380 tests finish in under ten seconds and the log switches to the Swift Testing format above. If `xcrun` cannot find `simctl`, `xcode-select` has fallen back to the Command Line Tools; ask the user to run `sudo xcode-select -s /Applications/Xcode.app/Contents/Developer`.
- **Never touch CoreSimulatorService with `launchctl` or `pkill`.** It broke the simulator for the whole login session once and required a reboot. If runtimes show as unavailable, ask the user to reboot.
- **Never seed app state with `simctl spawn <udid> defaults write`.** The value lands outside the app container: the app can read it but not clear it, and test clones inherit it. Use the launch arguments in `AppConfig.LaunchArguments` instead (`-reset-session`, `-start-as-guest`, `-mock-location`, `-mock-auth`, `-mock-auth-confirm`, `-mock-auth-fail`, `-mock-events`, `-mock-events-fail` (2026-10-14), `-hold-popups` and `-freeze-aurora` (2026-10-15), `-app-language <code>`). UI tests already pass them. They are honoured in debug builds only (`AppConfig.LaunchArguments.isHonored`; `AppDependencies.makeDefault` reads `CommandLine.arguments` only when it is true), like the local identity header, so a release build cannot be started as a guest or on mock data from the outside.
- **UI tests run with `-parallel-testing-enabled NO`.** Simulator clones intermittently failed to launch the test runner.
- **A UI run can flip the simulator's keyboard language** (2026-10-02: two typing tests failed, the hierarchy dump showed a Russian keyboard, the email field still typed fine because its keyboard type is Latin while the password field got one character). A `typeText` into a field grazes the keyboard switcher, and iOS persists the choice in the simulator's `com.apple.keyboard.preferences` as `KeyboardLastUsed`, so every later test that types into a default-keyboard field fails until it is reset. Diagnose with `xcrun simctl spawn <udid> defaults read com.apple.keyboard.preferences KeyboardLastUsed`; fix with `defaults write ... KeyboardLastUsed -string "en_US@sw=QWERTY;hw=Automatic"` and `KeyboardsCurrentAndNext -array` of the same value, then `xcrun simctl shutdown <udid>` and `boot` (a device preference the run itself changed, not app state, so the rule above does not apply). Driving the switch from a test does not work: the secure and email keyboards show no globe, and on this simulator keyboard elements report frames one screen height too low, so taps on them miss.
- **The UI test classes are `LilySmokeTests`, `LilySignInTests`, `LilyGroupsTests`, `LilyChatTests`, `LilyPeopleTests`, `LilyEventEditTests`, `LilyLanguageTests`, `LilyTournamentTests`, `LilyDiscoverTests`, `LilyProfileTests`, (since 2026-10-11) `LilyRosterTests`, (since 2026-10-14) `LilyStateTests` and the iPad-only `LilyIPadTests` in the `lilyUITests` target**, all extending `LilyUITestCase` (`lilyUITests/LilyUITestCase.swift`: the launch with `-reset-session -mock-location -mock-auth -mock-events`, `relaunch(appending:)` and every helper), so one test is `-only-testing:lilyUITests/LilySmokeTests/<name>` or `.../LilySignInTests/<name>`. When the identifier matches nothing, `xcodebuild` still exits 0 and prints a passing suite, so confirm a `Test Case '...' passed` line for your test actually appears before trusting a green run. Map annotations are not descendants of the map element in the accessibility tree: query them from `app`, not from `app.maps`.
- **No `.pbxproj` edits are needed for new files.** The project uses synchronized folder groups; anything under `lily/`, `lilyTests/`, `lilyUITests/` joins its target automatically. Info.plist is generated, so plist keys go in as `INFOPLIST_KEY_*` build settings (the location usage text is one). A key with no such setting (`CADisableMinimumFrameDurationOnPhone`, added 2026-10-24: an `INFOPLIST_KEY_` form of it builds but never reaches the plist) goes in `lily-Info.plist` at the repository root, set as `INFOPLIST_FILE` in the app target's three configurations; `GENERATE_INFOPLIST_FILE` merges it with the generated keys (checked with `plutil -p` on the built app's Info.plist: the display name, the usage texts and the new key all there).
- **Keep `lily/` to Swift sources, `Assets.xcassets` and the two string catalogs (`Localizable.xcstrings`, `InfoPlist.xcstrings`).** (Since 2026-11-01 also `PrivacyInfo.xcprivacy`; see the privacy manifest entry of 2026-11-01 below.) The flip side of synchronized groups: every other file in there joins the app target and is copied into the app bundle. Stray copies of `README.md`, a CI workflow and `.claude/settings.local.json` once shipped inside `lily.app`; a stray `.git` copy in the same folder made Xcode write 171 lines of `.git/...` membership exceptions into the project file to keep those out. `.gitignore` does not protect you, because Xcode reads the filesystem and not the index. Check with `find lily -type f ! -name '*.swift' ! -name '*.xcstrings' | grep -v Assets.xcassets`, which should print nothing (since 2026-11-01 the check is `ci.sh lint`'s `check_app_folder`, with the manifest and hidden files excepted).
- **The only git repository is the project root.** `lily/` is the app source folder, not a repo. A leftover `.git` copy inside it made `git status` report every tracked file as deleted and the source folders as untracked, which looks like catastrophic loss and is not. Run git from the root or with `-C`, and if a status shows mass deletions, check `git rev-parse --show-toplevel` before believing it.
- **Concurrency:** the app target compiles with default `@MainActor` isolation and approachable concurrency; the test targets do not. Mark test suites `@MainActor`, and mark plain data types `nonisolated` so they stay `Sendable` and usable from tests.
- **To see what a screen actually looks like**, add a temporary XCUITest that writes `XCUIScreen.main.screenshot().pngRepresentation` to a directory passed in as `TEST_RUNNER_<VAR>=...` (the simulator can write host paths); it must be an environment variable of the xcodebuild process, `TEST_RUNNER_SHOT_DIR=/tmp/x xcodebuild test ...` (the prefix is stripped, the test reads `SHOT_DIR`). Written after the action as `TEST_RUNNER_SHOT_DIR=/tmp/x` it becomes a build setting (the log lists it under "Build settings from command line") and never reaches the runner, which cost a session an hour on 2026-09-11; keep a hardcoded fallback directory in the test so a misrouted variable still yields screenshots. Or drive the app by hand and use `xcrun simctl io <udid> screenshot`. Note that `XCUIScreen` screenshots blank out `SecureField` contents, which looks like a rendering bug; `simctl` shows them. Crop with `sips -c H W --cropOffset Y X` (no Python PIL on this Mac). Delete the throwaway test afterwards.
- **Nested test harness types need their own `@MainActor`.** A struct nested inside a `@MainActor` test suite does not inherit the isolation; annotate it or the compiler rejects calls into main-actor app types.
- **`XCUIElement.tap()` resolves its target through the accessibility tree (2026-10-08).** `LilyChatTests/testReplyingQuotesTheOriginalInTheBubble` had failed since 2026-10-05 with "Failed to get matching snapshot" on `chat-composer`: a long press on the room's first message leaves the transcript scrolled up, the reply focuses the field and the keyboard rises, a system row now lies under the glass composer, and `tap()` on the composer handed the touch to that row, which pushed its event (a real finger at the same point reaches the field). `LilyUITestCase.enter(_:into:)` therefore types without tapping when the field already has keyboard focus (the private `hasKeyboardFocus` attribute, the "Keyboard Focused" the hierarchy dump prints). A coordinate touch instead of `tap()` was tried first and broke seven form tests: a field under the keyboard needs `tap()`, which brings it into view.
- **CI run of 2026-10-15 on `fbced4d`: seven UI failures on the GitHub runner, none on a Mac, and what they taught.** (1) The first test of a shard failed with "Timed out while launching application via Xcode" (the language test, 73 s) and the iPad's first test with "Timed out while evaluating UI query" (233 s): a cold runner's first launch and first accessibility snapshot. `ci.sh` now runs **`warm_up_simulator`** before every UI stage and shard: boot, `bootstatus -b`, install the built app and launch it once with the mock arguments, terminate (best effort, every step may fail). (2) Two popup tests (`testSignInFailureShowsThePopupAboveTheSheet`, `testAFailedExploreLoadShowsThePopupAndRecoversOnRefresh`) looked for "You're offline" after the popup had faded: it auto-dismisses after 4 s, and a slow `tap()` idle-wait plus `descendants(.any)` predicate queries can take longer. **`-hold-popups`** (`AppConfig.LaunchArguments.holdPopups`, debug-only like the rest) keeps every popup until dismissed: `ErrorCenter(autoDismissDelay:)` carries the delay (`nil` = hold) and `ErrorPopupModifier` reads it, `AppDependencies.makeErrorCenter(arguments:logger:)` (`App/AppDependencies+Errors.swift`) builds it from the flag with an info line under `.ui`; the state test now dismisses the popup with `popup.swipeUp()` (the popup's drag gesture) instead of waiting for the fade, `AppDependenciesPopupTests` (removed by 2026-10-16) pins the flag. (3) `enter(_:into:)` failed with "Neither element nor any descendant has keyboard focus" (the create-game test): the tap had returned before the focus arrived; it now waits for the private `hasKeyboardFocus` through an `XCTNSPredicateExpectation` and taps once more when the first tap scrolled instead of focusing. (4) A long press on the Chats row found no row ("No matches found for … group-row-mock-group-kickers"): the first press had opened the menu, the 3 s wait for `chat-clear` ran out, and the second press looked for the row under the open menu. **`LilyUITestCase.openContextMenu(on:until:)`** is the one long-press loop now (three presses, 8 s wait each; the roster's private `openMenu` and the reply test's own loop are gone), used by the chat row, reply and roster tests. (5) `labelled(name).exists` right after the group detail's button appeared: `waitForExistence`, the standing rule. Lesson for the next failure of this kind: read the runner log's `t = …` lines around the failure before touching the test, and prefer a deterministic knob (a launch argument, a wait on the state) to a longer sleep. **Follow-up from the push's run (the same evening):** the iPad shard ran three times slower *with* the warm-up (a sheet test 203 s, the inbox test 275 s) and its first launch still timed out ("Timed out while requesting launch progress"): the warm-up resolved the device by name and took simctl's first match, the oldest runtime's device, while `xcodebuild -destination name=` took the newest, so two iPads were booted and starved each other. `pick_device` now answers a **UDID** (the newest runtime's device of that name, simctl lists runtimes oldest first), `DESTINATION`/`IPAD_DESTINATION` are `platform=iOS Simulator,id=<udid>`, `device_name` and `destination_udid` are the lookups, and the warm-up and xcodebuild share the one device. And because a cold runner's launch or query timeout is nothing a test can guard against, `run_prebuilt_tests` (the CI shard path alone, never a local `ui` run) passes `-retry-tests-on-failure -test-iterations $CI_TEST_ITERATIONS` (2) and `report_retried_tests` prints "passed only on a retry: <tests>" so a flake never passes unseen (`check_executed_tests_gate` self-checks it in lint). The same run's shards 2 and 3 hit the 45-minute job limit ("The job has exceeded the maximum execution time"; GitHub noted capacity constraints on the arm64 runners): they carried 28 and 34 minutes of tests on the runner (Chat 751 s, Tournament 732, EventEdit 718, Smoke 409, Groups 409, Roster 289, SignIn 200, Profile 182, People 156, Discover 150, State 143, Language 73 in the first run, before any slowdown) plus about eight minutes of setup, so **`UI_SHARDS` is four shards of about 18 minutes each** (Chat + Profile + Discover; Tournament + SignIn + State; EventEdit + Roster + Language; Smoke + Groups + People) (five shards since 2026-12-09, the section of that date below), the workflow's matrix lists `4`, and the UI jobs' `timeout-minutes` is 60. A new class goes into the shard with the least runner time, and a class that grows past about ten minutes on the runner is a reason to split it or add a shard. **The run after that (2026-10-16) had the iPad shard three to seven times slower than a Mac even on one device, with a 672-second launch and snapshot timeouts the retry could not save**; measured on a Mac, the simulator's compositor (`backboardd`) sits at 0 % without the app and at 39 % of a core on any screen of it, the aurora's 30 fps mesh and grain redraw, which a runner rendering in software (no GPU) pays many times over. **`-freeze-aurora`** (`AppConfig.LaunchArguments.freezeAurora`, `AppDependencies.freezesAurora` read in `AppDependencies+Knobs.swift` next to the popup hold, the root's `.environment(\.auroraFrozen, …)`, `AuroraBackground` pausing its timeline as under Reduce Motion) is in every UI test launch (`LilyUITestCase.launchArguments`) and in the warm-up; screenshot captures that want the live aurora leave it out. `AppDependencies.makeMock` moved to `App/AppDependencies+Mock.swift` for the type-body limit. With the aurora frozen the iPhone shard's tests ran at about twice a Mac's times and one test failed twice: the viewer paging test (`testOverflowTileOpensTheFifthPictureAndTheViewerPagesThroughAll`, "the first stays"), whose flick swipes a slow simulator reads late, into the page scroll the last one started, and loses. `viewerShows(_:swiping:)` now swipes at `.slow` velocity, settles two seconds instead of one, repeats a swipe once when the caption did not follow, and on a failure records the caption the viewer stopped on with a screenshot (`attachment-viewer-page` in the xcresult), so the next failure names the page.
- **Capturing motion (2026-10-17).** record with `xcrun simctl io <udid> recordVideo --codec h264 --force out.mp4 &` before `xcodebuild test-without-building`, `kill -INT` it after, then `ffmpeg -vf "fps=30,crop=W:H:X:Y,scale=200:-1"` and `tile=10x3` contact sheets, which Read renders; a 10 fps full-screen sheet finds the moment, a 30 fps crop judges the motion.
- **Capturing motion, two traps (2026-10-18).** `xcodebuild test-without-building` without `-parallel-testing-enabled NO` runs the test on "Clone 1 of <device>" and shuts the device down, so a `recordVideo` of the device is a 0.07 s file and the test still reports passed; pass the flag as `ci.sh` does. Cutting a sheet with `-ss` before `-i` landed half a second away from the moment `ffprobe -f lavfi movie=...` had measured; `-vf "trim=start=S:end=E,setpts=PTS-STARTPTS,fps=30,..."` on the same input agrees with the measurement. A per-frame luminance series of the strip in question (`crop`, `signalstats`, `YAVG`, printed at 10 fps) finds the moment and tells a one-frame pop from a ramp before any sheet is cut.
- **Capturing motion, more traps (2026-10-18, the transcript slide).** Killing a `simctl io recordVideo` with anything but `kill -INT` leaves the device's host recording "already in progress": every later recording fails at once; `xcrun simctl shutdown <udid>` and `boot` clears it. Each scratch `-derivedDataPath` of a build-for-testing is about 6 GB; four of them filled the disk, after which `test-without-building` failed to install the app and recordings came out 80 KB long, while the test still reported passed. The moment of a send is found from the send button, not the text: `crop=130:80:1060:ih-1080` under `signalstats` drops by more than 10 when it dims (`/tmp/lily-tabbar/find_sends.py`), where the whole composer strip barely moves. Variants that differ in one modifier are built in parallel scratch copies and recorded one after another on the one device; a view-state marker drawn in the frame (a coloured bar while a flag is set) tells what body saw at render time when the state is reset within the same frame.
- **`ci.sh build` leaves the UI test bundle as it was (2026-10-18).** It runs `xcodebuild build`, and the scheme's build action does not compile `lilyUITests`, so a changed or added UI test class is not in `build/DerivedData` until a `test` run or a `build-for-testing`; three capture runs executed a stale throwaway test before the bundle's timestamp gave it away. For a one-off capture, `xcodebuild build-for-testing` into a scratch copy is the sure way.
- **Screenshots in the parent session blow the context (2026-10-19).** Three October sessions ended in `API Error: 400
  Input is too long` with `/compact` failing the same way. Each was a 60+ MB transcript with 114 to 178 PNGs read
  through `Read` in the parent (about 670 KB of base64 and 1,600 tokens each, 30 MB per session); once the window
  overflowed, the compaction request was over it too, so every retry died at the same tool result. The instruction
  files are not the cause: `AGENTS.md`, the rules and the memory index together are about 48 KB. Fixes: a subagent
  judges screenshots and reports text; a parent that must look reads a `sips -Z 800` copy; a `PreToolUse` hook
  (`~/.claude/hooks/deny-large-image-read.sh`) refuses images over 1000 px; `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE=70`
  compacts with headroom. Only `/clear` or a new session recovers a session whose compaction already fails.
- **Cutting frames from a `simctl io recordVideo` file (2026-10-19).** Seeking misplaces frames in these recordings: `ffmpeg -ss T -i rec.mp4` and the `movie=rec.mp4:seek_point=T` filter both returned frames from the wrong moment (a send appeared not to have happened yet, a per-frame metric came out flat), while decoding from the start was right every time: `ffmpeg -i rec.mp4 -vf "fps=30,trim=start=T0:end=T1,crop=...,scale=200:-1,tile=8x3"` for a contact sheet, the same chain under `ffprobe -f lavfi -i "movie=rec.mp4,fps=60,trim=...,signalstats"` for numbers. A recording's own timing is trustworthy: tiles and metrics agree once both decode from the start. A local Laurel answers a send before the app draws its next frame, so a phone's round trip is reproduced by a `Task.sleep` injected into the repository in a scratch copy only. In zsh, `set -- $spec` does not split words; loop over explicit arguments.
- **CI run of 2026-10-20 on `6b9e2ab`: the iPad shard's first test failed twice, and what it was not.** `LilyIPadTests.testChatsSplitShowsListAndRoomTogether` (alphabetically the class's first test, and the only iPad test that opens a room) failed with "Timed out while evaluating UI query" after 236 s, its retry with "Failed to terminate iris.lily" after 133 s (the first attempt's app was still unkillable), and the seven tests after it passed in 8 to 75 s; the run before, on the 19th, had passed. The commit had just put a `TimelineView` on every transcript row (the clock-drawn arrival), so the suspicion was an animation that never stops. Ruled out: on the Mac the test passes in 28 s with idle waits under a second, and with the room open on the iPad simulator for 30 s `top` shows `lily` at 0.0 % and `backboardd` at 0.1 %. It is the cold runner's first XCUITest session, the 2026-10-15 failure ("the iPad's first test with Timed out while evaluating UI query, 233 s") again: `warm_up_simulator` launches the app but no accessibility snapshot is taken until the first test, and the retry runs while the simulator is still choking on the hung first attempt. `run_prebuilt_tests` now runs **`warm_up_test_session`** after the simulator warm-up: one `xcodebuild test-without-building` of the family's landing test alone (`WARM_UP_TEST_IPHONE`, `WARM_UP_TEST_IPAD`), its verdict printed as `warm-up:` and ignored, its log at `build/results/<label>-warm-up.log`, the test bounded by `WARM_UP_TEST_SECONDS` (`-test-timeouts-enabled`) and the app terminated afterwards so a hung warm-up never greets the real run, so the cold session is nobody's test; `check_warm_up_tests` in lint fails on a renamed warm-up method. CI shards only; a local `ci.sh ui` is unchanged. The run's job log and `.xcresult` artifact need a GitHub token to download (the public API answers 403 and 401), which this Mac has no `gh` for; the diagnosis is from the pasted log and the public runs list. Checked with `./scripts/ci.sh ui-shard ipad` on the Mac: warm-up 5 s, then the seven tests in 120 s with no retry. On the way, one more reboot symptom: after a morning of capture runs on the same iPad simulator, `testExploreShowsTwoCardsSideBySideAndTheMapPane` failed twice with "the window never turned to landscape" (`XCUIDevice.shared.orientation` was set, the window kept its portrait frame), alone as well as in the shard; `xcrun simctl shutdown` and `boot` of that device and it passed.
- **A local `ci.sh all` on 2026-10-21 failed one UI test, `LilyTournamentTests.testMatchReminderInTheInboxOpensTheMatchSheet`, "the swipe closed the sheet".** The match sheet's swipe-down did not register once (the bar was still there 5 s later) and the test passed alone right after, 25 s. The same transcript build had every chat and iPad test green, so not the change under test; the sheet has no Done by design, so the test now repeats the swipe once when the bar is still up, as `viewerShows(_:swiping:)` repeats its flick.
- **A simulator recording's timestamps can jump backwards (2026-10-22).** `simctl io recordVideo` wrote `/tmp/lily-phone/eight.mp4` with one frame at 61.5 s followed by one at 59.2 s; the decode order (what `ffprobe -f lavfi -i "movie=…,signalstats"` prints) is the true order of the frames, and every timestamp after the jump is short by the gap. Read motion bursts in file order, and when matching them to a log, calibrate the offset on known events on both sides of the jump (the chat's open, a keyboard, a send) rather than on the file's `creation_time`, which is whole seconds and drifted eight seconds over a 90-second run.
- **`LilyTournamentTests.testMatchReminderInTheInboxOpensTheMatchSheet` failed once more in a local `ci.sh all` (2026-10-23), "the swipe closed the sheet", and passed alone right after.** The swipe repeated once (2026-10-21) still misses on some runs; the change under test that day touched only the chat transcript and the attachment viewer.
- **`PushCoordinatorSignOutTests.concurrentSyncsRegisterOnce` failed once in a local `ci.sh all` (2026-10-23): the token was asked for twice (`tokenRequestCount` 2, expected 1).** It passed 30 iterations alone (`-test-iterations 30 -run-tests-until-failure`) and three whole `lilyTests` runs right after; the change under test touched only the attachment viewer. The cause is not known yet; the test's two concurrent `sync()` calls are where to look. (Explained 2026-12-26, review finding LT1-07: the test's own race; the section of that date below.)
- **`LilyIPadTests.testExploreShowsTwoCardsSideBySideAndTheMapPane` failed twice in a row on the local iPad (2026-10-23), "the window never turned to landscape", and passed alone and in the whole `ci.sh ui-ipad` stage after `xcrun simctl shutdown` and `boot` of that device.** The device had run every iPad stage of the day without a reboot; a rotation that never lands is the device's state, not the test's.
- **A deleted UI test kept running until the simulator was rebooted (2026-10-23).** After a scratch test file was deleted and the products rebuilt, the built and the installed `lilyUITests` binaries no longer held its name (`grep -a` on both), yet `-only-testing:` for it ran it in full twice; after `xcrun simctl shutdown` and `boot` it matched nothing ("Executed 0 tests"). The device served an older runner than the one installed. Reboot the device after deleting a UI test, and before a gate whose results must be the current code's.

- **A Staging configuration for a release-like run on the phone (2026-10-24, on the user's "my app is a bit glitchy when I build it on my phone from Xcode; can I build an optimised release version?").** A Debug run from Xcode is unoptimised (`-Onone`) and runs under the debugger, which also streams the app's debug logs to the console (the transcript logs every layout report in a room's first two seconds); Release would not do either, but it compiles groups, chat and tournaments out (`AppConfig.FeatureFlags`) and signs with `lily.entitlements`, whose push entitlement a personal team cannot sign. `Staging` is a copy of Release at every level (project and the three targets: `-O`, whole module, no `DEBUG`, so no launch arguments, no `X-Local-User-Id`, the production API) with two differences on the app target: `SWIFT_ACTIVE_COMPILATION_CONDITIONS = STAGING`, which turns the three flags on, and `lily.debug.entitlements` (none), so it installs like Debug and push registration simply fails. Schemes are not in git (`lily.xcodeproj/xcshareddata/` is ignored: the local "lily" scheme passes `-api-base-url`, and a tracked scheme could stop the autocreated "lily" CI builds with), so the scheme is made once per Mac: Product → Scheme → Manage Schemes, select "lily", the gear → Duplicate, name it "lily Staging"; Edit Scheme → Run → Info: Build Configuration Staging, "Debug executable" off (a Debug run under the debugger also streamed the app's debug logs); Profile: Staging; tests, analyze and archive stay Debug, Debug and Release. Launch arguments are ignored outside Debug, so the duplicated `-api-base-url` changes nothing. Checked: `xcodebuild build -scheme "lily Staging" -configuration Staging -destination generic/platform=iOS` builds with `-O` and `-DSTAGING`, no warning of ours. The phone check is the user's. (2026-11-01) Staging registers for push as `sandbox`: `AppConfig.Build.configuration` is `.staging` under `STAGING` and `PushEnvironment.forBuild` answers production for `.release` alone, since every build run from Xcode is development-signed; `-showBuildSettings -configuration Staging` shows `SWIFT_ACTIVE_COMPILATION_CONDITIONS = STAGING` and the Staging simulator build compiles clean (`xcodebuild build -scheme lily -configuration Staging`, no scheme of its own needed).

- **Judging motion from a recording: find the frames first (2026-10-26).** A `simctl` recording starts some seconds before the test's first action and the offset differs run to run, so a frame range computed from the test's `t = …s` lines missed the motion twice (the judge got the room opening instead of the vote). Resample to 60 fps (`ffmpeg -vf fps=60`), list the changing frames with `select='gt(scene\,0.0003)',showinfo` on a downscaled copy (small changes such as a 36 pt pill filling need a threshold that low), cut the frames around that burst by index, and have the judge confirm the first frames show the motion before measuring. XCUITest's `tap()` on an element follows the tap with an accessibility query that can hold the app's main thread for over a second mid-animation; a tap on a `coordinate` with no query after it leaves the animation alone.
- **A tap right after a push landed on the moving row and was lost (2026-10-29).** `LilySignInTests.testEmailSignUpConfirmsWithTheCodeAndLandsInApp` failed twice in the suite after `testANewAccountAcceptsTheTermsBeforeItsFirstWrite` and passed alone: `openEmailForm()` returned as soon as `auth-email` existed, XCTest's idle wait did not cover the `NavigationStack` push still sliding the form in (the recording's frames show the form half way at the tap), and the tap on the mode toggle left the button drawn pressed with its action never run, after which "App event loop idle notification not received" and every query timed out. The helper now waits with `waitUntilHittableAndStill` on the field before returning. A `log stream` for the simulator's `os.Logger` lines is `xcrun simctl spawn <udid> log stream --level debug --predicate ...`; the host's `log stream` sees nothing of the simulator, and in this shell `log` is a function, so spell it `/usr/bin/log` when the host's is meant.
- **The same iPad rotation failure again (2026-10-30), and the same cure.** `testExploreShowsTwoCardsSideBySideAndTheMapPane` failed "the window never turned to landscape" in two `ci.sh all` runs of the day and once alone; after `xcrun simctl shutdown` and `boot` of the iPad all seven `LilyIPadTests` passed in one run. The device had stayed booted through the day's runs. When this test alone fails this way, reboot the iPad before suspecting the change.

- **The sign-up password field raises iOS's "Use Strong Password?" sheet on a device that never answered it (2026-11-01, the integration gate of the three must-fix patches on a fresh simulator).** `LilySignInTests.testEmailSignUpConfirmsWithTheCodeAndLandsInApp` failed twice on the fresh `iskra-w1-gate` iPhone (iOS 26.5, the runtime of the user's iPhone 17 Pro, where it had passed in every run since 2026-10-15): the hierarchy captured at the failure shows the `.newPassword` field with one character landed, "Sign up" disabled and, from another process, the sheet "Use Strong Password?" with "Fill Strong Password" and a Close (`xmark`); iOS puts it up at the first keystroke over its strong-password suggestion and the rest of the typing went into the sheet. `enter(_:into:)` now closes it when it rises over a secure field (a 1 s look, the system `xmark`; our own close buttons carry their own identifiers) and replaces the field's text whole (`replaceText`); the class then passed 10/10 (the sign-up test at 37 s against 31 s). Reading the evidence: the app's own lines come from `xcrun simctl spawn <udid> log show --info --debug --start '<time>' --end '<time>' --predicate 'process == "lily" AND subsystem == "iris.lily"'` (plain `log show` keeps error lines only); the hierarchy and the screenshot at a failure come out of the `.xcresult` with `xcrun xcresulttool export attachments --path <xcresult> --output-path <dir>` (a `manifest.json` names them per test).
- **Follow-up from the pre-commit review (2026-11-01, recorded, not fixed).** `LilyUITestCase`'s sheet-closing helper taps `app.buttons["xmark"].firstMatch`; with the error popup up at the same time it could hit the popup's dismiss instead of the sheet's close. It fails loudly on the next assertion and never loops, so it stays as is until a run shows it.
- **Privacy manifest (2026-11-01, deep-review finding L545).** `lily/PrivacyInfo.xcprivacy` ships at the bundle root through the synchronized group and declares the two required-reason categories the app calls: UserDefaults (CA92.1: `UserDefaultsSessionStore`, `UserDefaultsChoiceStore`, `UserDefaultsEventFilterStore` and `PushCoordinator`'s last registration, all the app's own defaults) and file timestamps (C617.1: `DiskAttachmentCache`'s modification dates under Caches/Attachments, the app's own files); tracking false, no domains, collected data types empty (App Store Connect's App Privacy answers are the submission step, not the manifest's). Decided for `lily/` over the repository root because the three Resources phases are `files = ()` by design and a root file would need the project's first hand-made file reference; Xcode's own template puts the manifest in the target folder too. The folder rule in `AGENTS.md` gained the one exception and `ci.sh lint` now enforces it (`check_app_folder`: the find with hidden files excepted, then `plutil -lint`). Evidence: `ls build/DerivedData/Build/Products/Debug-iphonesimulator/lily.app/PrivacyInfo.xcprivacy` after `ci.sh build` (at the root, beside the SDKs' own `*.bundle/PrivacyInfo.xcprivacy`), `PrivacyManifestTests` read it from `Bundle.main` in the hosted test run. Supersedes the root placement the production plan of 2026-10-20 had chosen (the plan paragraph was amended the same day). A first upload may still name an SDK API the SDKs' manifests lack; the fix then is one more category here.
- **Versions (2026-11-01, deep-review finding L564).** The pbxproj keeps `MARKETING_VERSION = 1.0` and `CURRENT_PROJECT_VERSION = 1`: `1.0 (1)` in `X-App-Version` means a build from Xcode (Debug, Staging or a Release run). `./scripts/ci.sh release-archive <build-number>` archives Release for a generic iOS device with `CURRENT_PROJECT_VERSION` passed on the command line (a workflow passes its run number, a Mac `git rev-list --count HEAD`), refuses a missing or non-integer number with exit 2, and fails unless the archive's Info.plist carries it; it is the one xcodebuild run without `CODE_SIGNING_ALLOWED=NO` (`-allowProvisioningUpdates`, which may ask for keychain access the first time). `run_logged` now wraps a shared `xcodebuild_logged` (log, console filter, tail on failure) so the archive stage repeats none of it. A release bumps the marketing version with `xcrun agvtool new-marketing-version <x.y>` (all nine blocks) in its commit. No release workflow yet: CI holds no signing certificate or profile until the Apple Developer account exists; its shape is one job calling `./scripts/ci.sh release-archive ${{ github.run_number }}` then `xcodebuild -exportArchive` with the certificate and profile from secrets, and its first run proves itself by the stage's own CFBundleVersion check. Verified here: `-showBuildSettings -configuration Release CURRENT_PROJECT_VERSION=42` answers 42 with `MARKETING_VERSION = 1.0`; a Release simulator build with `CURRENT_PROJECT_VERSION=42` carries `CFBundleVersion 42` in its Info.plist; the two refusals exit 2. The archive itself cannot be signed on this Mac (a personal team cannot sign `lily.entitlements`' push capability for a device), so the first real archive is the user's step once the account exists.
- **A `recordVideo` that outlives its session blocks every later recording (2026-11-02, the Reduce Motion recording of the a11y wave).** `xcrun simctl io <udid> recordVideo` started from a session that died kept the device's host recorder busy overnight: its temp file (`.sb-*` beside the output) grew to 4.7 GB and every new `recordVideo` on that device answered "Host recording is already in progress". `xcrun simctl shutdown <udid>` and `boot` of that one device ended it (CoreSimulatorService untouched), the partial output was no evidence of anything and was deleted. A capture script ends its recorder itself: start it in the background, keep its pid, `kill -INT` it in an `EXIT` trap and `wait`, so a killed session cannot leave the recorder running.
- **A UI test whose every query times out after a tap is the app's main thread hanging in the simulator's keyboard bring-up, not the test (2026-11-02, the wave-2 full gate).** `LilySignInTests.testEmailSignUpConfirmsWithTheCodeAndLandsInApp` failed once at line 45 with "Failed to get matching snapshots: Timed out while evaluating UI query" after tapping `auth-mode-toggle`: the runner waited the full 60 s for the app to idle ("App event loop idle notification not received"), then every snapshot timed out at 30 s. The same test had passed an hour earlier in the integration run and in the item's own gate. Evidence (`xcrun xcresulttool export attachments ... --test-id "LilySignInTests/testEmailSignUpConfirmsWithTheCodeAndLandsInApp()"`, frames cut from the runner's screen recording with ffmpeg): from 13.5 s to the kill at 170 s every frame is the same half-drawn crossfade ("Welcome back" over "Create your account", the sheet already large, no keyboard) while the status bar clock advanced, so SpringBoard was alive and only the app was frozen; no "Use Strong Password?" sheet. The simulator's log (`xcrun simctl spawn <udid> log show --start ... --predicate 'process == "lily"'`) shows the main thread's last line at 12:45:46.640 inside UIKit's keyboard placement for the email field the mode switch focuses (`UIPeripheralHost endPlacementForInputViewSet`, keyboard "[uninitialized]", right after `kbd` and `InputUI` accepted the process's XPC connections), then XCTest's "Unable to perform work on main run loop, process main thread busy for 30.0s" on every snapshot: a hang inside the simulator's keyboard stack with no app frame in the path. `LilyTextButtonStyle` and the form's new styles are not involved (the toggle's tap was synthesised and the mode changed; the freeze came with the keyboard). An iPad Pro simulator was booted but idle alongside the whole run, which adds load. Verdict: a flake; `LilySignInTests` alone on the gate iPhone passed twice afterwards, 10 of 10 each (`reviews/2026-11-01-wave2/signin-hang/reruns.txt (the two reruns' Executed lines; the hang's simulator log, frames and manifest beside it)`, `fix-signin-2.log`). If it recurs, the recording and `log show` filtered on the app's process are the two things to pull first; shut the idle simulators down before a gate.
- **Test-support and UI-helper simplification (2026-11-02, wave 4 of the 2026-10-31 review, group L-tests).** Support: `ContractSamples.jsonObject(of:)` / `jsonObject(of:as:)` is the one encode-to-JSON-object helper (five private copies and eight inline pairs gone); `RealtimeHarness.openChat(for:room:appear:)` builds the connected room thirteen Chat suites used to assemble by hand; `drain(yields:)` beside `settle` is the one yield loop (`RealtimeHarness.yield()` forwards to it); `EventDetailHarness(event:userID:)` serves the participants, capacity and edit suites; `GroupHarness.makeDiscoverGroupsViewModel(sleep:snapshots:)`; `EventDraft.fillRequired(coordinate:)` holds the valid-draft literals once; `TestFixtures.offTheHour` and the `LoadsGroups` protocol replace the copies in `CreateEventHarness` and `TournamentHarness`; `GroupSummary.fixture` is a constant; `FakeAuthService` parks every call on its `RequestHold` (its `delay` is gone, so every fake in Support parks the same way, and the three cancel tests settle until the request is held before cancelling); the tournament inbox JSON is `ContractSamples` (`tournamentSentInvite`, `tournamentInboxItemEnvelope`); removed as never read: `FakeChatRepository.uploadTickets`, `FakePollRoutes.pinned`, `RealtimeHarness.tokens`, `SpyLogger.lines`, `PushHarness.logged` (the push suites use `logs(level).mentioning(...).count`). UI: `LilyUITestCase+Elements.swift` holds `text(of:)`, `tapAfterScrolling(_:_:direction:)`, `waitUntil(_:holds:_:timeout:)`, `confirm(_:)` and `confirmAlert(_:)`; `showDiscover()` moved to `+Screens`; `MockIDs` mirrors the twenty fixture row ids once; the `openChatsTab()` call before `openRoom` is gone (`chatsRow` opens the tab; the helper stays for `openInbox`, `chatsRow` and the tests that only switch tabs). Unit tests: `SportEventTests.distanceIsNilWithoutOrigin`, `DateStylesTests.theDefaultStyleFollowsTheAppLocale` and `TournamentDetailPermissionsTests.permissionsAreNoneBeforeTheLoadAndFollowTheLoadedDetail` were removed (its `.none` pin lives in `TournamentDetailPreviewTests.anIdAloneStartsWithTheSpinner`, the `startNeeds` branches in `TournamentPermissionsTests.startIsOfferedToTheOrganiserInRegistrationAndEnabledAtTheMinimum`; `TournamentDetailMatchesTests.startIsTheOrganisersWhileRegistrationIsOpenAndNeedsTheMinimum` lost that branch too and is `startIsTheOrganisersWhileRegistrationIsOpen`), and `lateDuplicateSignOutCannotUndoGuestChoiceMadeMeanwhile` became `SessionControllerTests.aSecondSignOutWhileOneIsInFlightIsTurnedAway`. Lint: `.swiftlint.yml` lost the inert `excluded` paths and the eight two-letter identifier exclusions `min_length: 2` could never flag; `l10n-check.py` no longer skips `Localized.swift` (the skip matched nothing); the shard timings live in the 2026-10-15 CI-run bullet above, not in `ci.sh`.
- **Signing per Mac, tried and reverted (2026-11-03, on the user's "when I open the project on another Mac, project.pbxproj changes").** The pbxproj is the project (targets, configurations, the synchronized groups) and stays in git. Its one per-Mac setting looked like `DEVELOPMENT_TEAM`, so for one staging commit it was read through a root `Signing.xcconfig` including a git-ignored `Signing.local.xcconfig`; on the other Mac the build then stopped at "Signing for lily requires a development team", which says that Mac had resolved the team from the pbxproj before, so the team is not what changes there. Reverted the same day: `DEVELOPMENT_TEAM` is back in the three app configurations, the xcconfig is gone. What the other Mac rewrites is still to be read from its `git diff lily.xcodeproj/project.pbxproj` (candidates: `LastUpgradeCheck` and `LastSwiftUpdateCheck` from a different Xcode, `objectVersion`, the package references). `Package.resolved` (`project.xcworkspace/xcshareddata/swiftpm`) stays in git too, it pins the package versions; a diff in it on another Mac is Xcode resolving newer versions within the ranges.
- **Finding frames in a recording by index, not by time (2026-11-03).** `select='between(t, …)'` after `fps=60`, `-ss`, and the `showinfo` times of a `simctl` recording disagreed by seconds (the recording's frame rate varies, and the fps filter retimes). What worked: `fps=60,scale=160:-1,format=gray,tblend=all_mode=difference,signalstats,metadata=print:key=lavfi.signalstats.YAVG` lists every frame's change, frames above a threshold grouped into bursts, one frame per burst tiled by `eq(n, …)` to name them, then the burst's frames tiled by `between(n, a, b)` in the same `fps=60` chain, cropped to the band that moves. A scratch UI test's `sleep` between actions keeps the bursts apart. numpy is not on this Mac; ffmpeg's filters do the arithmetic.
- **Tapping a stacked map pin in a UI test (2026-11-06).** At the map's opening zoom the mock's Berlin spots sit about
  14 to 20 pt apart, so a pin's hit area overlaps its neighbours' and a tap on one stacked pin lands on the pin drawn
  above it. A test that must select a particular stack pinches in on the map and pans the spot clear first, then taps
  (found by the 2026-11-06 design round's scratch flow over a seven-event stack).
- **Production holds a realistic Gdańsk dataset (2026-11-07, on the user's "clean up test groups, chats, events and
  create real-looking ones").** The Berlin groups, events, chats and tournaments the earlier seed scripts made, and the
  test events typed on the phone, were deleted from production (1,312 DynamoDB rows and 30 chat objects in S3; a
  read-only scan afterwards found none left). Nine groups, 48 upcoming events (some full, some with only the host), chats
  with photos, polls and pins, four direct conversations and two tournaments replaced them, all around Gdańsk. The seed
  scripts live outside every repository (`~/lily-seed/gdansk`, with a README). They create everything through the API,
  then rewrite only timestamps in DynamoDB (messages, joins, accepted invites, the tournaments and their rooms) so the
  history spans weeks; ids, and so the order, never change. The owner's test accounts now carry real-looking names. To see the data on the simulator, run the Debug
  build with `-api-base-url https://api.iskra.red` and the device at Gdańsk (`xcrun simctl location <udid> set
  54.3520,18.6466`); at the default location Explore is empty because of the distance filter. A scratch UI flow that
  signs in to the real pool reads the account file inside the test, never in a command line, and signs in only when
  the landing shows: `-reset-session` clears the cached choice, but `restore()` finds the pool's session in the keychain
  and signs the user back in. The events age out as they start, the last in early December.
- **The keyboard-reset recipe can lose to the host's input-source sync (2026-11-10, the wizard round-2 captures).**
  `defaults write com.apple.keyboard.preferences KeyboardLastUsed -string "en_US@sw=QWERTY;hw=Automatic"` plus a
  shutdown-and-boot came back as `pl_PL` on this Mac: the boot re-syncs the device's `AppleKeyboards` and
  `AppleLanguages` (global domain) from the host, re-adding the host's Polish input and flipping the active mode, so
  the captures typed under a PL badge with Polish spell-check dots on English words. Writing en-only arrays to the
  global domain did not hold over a boot either. What worked: the throwaway capture test switches the live input
  mode itself — with the keyboard up, long-press the globe (`app.buttons["Next keyboard"].press(forDuration: 1.0)`)
  and tap the "English (US)" row; the switch holds for the rest of the capture session, across app launches. Verify
  the result from the still, not the prefs: crop the spacebar badge (`crop=1206:620:0:ih-620`) and read EN, no
  squiggles.
- **The Release simulator build joins the gate (2026-11-13, production plan phase 3).** `./scripts/ci.sh release-build` builds the Release configuration unsigned for `generic/platform=iOS Simulator` through `run_logged` (the log at `build/results/release-build.log`, the same console greps, `CODE_SIGNING_ALLOWED=NO`; the generic destination needs no simulator runtime), so a `#if DEBUG`-only symbol reached from release code fails the gate instead of the next device archive — the feature flags are plain `true` in every configuration since this day, so Release compiles the whole app, groups, chat and tournaments included. It runs inside `all` (after unit, before the UI hours, so a release-only compile failure surfaces early) and as its own step in CI's first job (`.github/workflows/ci.yml`, after `build-and-unit`; a job of its own since 2026-12-30). First run on this Mac: clean, zero `/lily/` warnings.

**2026-11-13, verifying against production on a simulator.** Two lessons from the realtime device verification:
`CODE_SIGNING_ALLOWED=NO` breaks real Cognito sign-in (Amplify's KeychainStore fails with `-34018` and the app shows
the auth-failed popup) — a run against the real backend must build signed (drop that flag; the local ad-hoc signing
is enough). And `-reset-session` does not clear the Amplify keychain session: a signed build can restore the previous
account and skip the landing; reset it per run with `xcrun simctl keychain <udid> reset` (which signs every stored
account out of that simulator).
- 2026-11-23 (the asks are guarded by `isOnScreenAndHittable` since 2026-12-03, below) — `dragUpUntilHittable`
  judges hittability only once the keyboard is down (its upper-half drags
  dismiss it; a `Form` dismisses on the scroll): asking hittability of a row the keyboard covers — directly or
  through a predicate expectation — can "fail to determine hittability (activation point invalid)", which XCTest
  records as a test failure instead of answering false. Both shapes were caught in the same round, the direct read
  on the SE and the predicate on the Pro, before the keyboard gate landed.
- 2026-11-24 — **xcodebuild stops seeing every simulator while `simctl` still lists them booted.** `ci.sh build`
  failed with "Unable to find a device matching the provided destination specifier" four times in a row; the
  destinations list held only the placeholders, and a generic-destination build failed in `actool` with "Unable to
  discover any Simulator runtimes" from `SimServiceContext`. A device shutdown and boot, quitting Simulator.app and
  `xcodebuild -runFirstLaunch` did not help; a Mac reboot did. Diagnose with
  `xcodebuild -showdestinations -project lily.xcodeproj -scheme lily | grep 26.` (no lines = this state).
- 2026-11-25 — **A ⌘-shortcut typed while a push or pop settles is dropped.** With detail screens hiding the tab bar,
  walks that switch tabs from a detail use the shell's ⌘1–⌘3; `typeKey` right after a transition did nothing
  (the failure's hierarchy still showed the detail), so `selectTabByShortcut(_:until:)` repeats it up to three times
  until the target shows.
- **`LilyGroupsTests.testOpenChatSendShowsOwnBubble` failed once in a local `ci.sh all` (2026-11-28), "the sent message shows as a bubble", and passed alone right after (25 s).** The change under test touched no chat code (the People-card fold and the spinner flag); the shape matches the 2026-10-21/23 one-off send/typing flakes. Nothing changed in the test.

- **The keyboard bring-up hang recurred on another sign-in test, and a new card moved a picker below the fold
  (2026-11-29, the team-management round's first full gate).** `LilySignInTests.testTheSheetGrowsOnceForTheKeyboardAndStaysThroughTheFocusChanges`
  failed at its focus wait after tapping `auth-email`: the runner waited the full 60 s for the app to idle ("App event
  loop idle notification not received"). The simulator's log (`log show` filtered on the app's process) shows UIKit's
  `UIPeripheralHost endPlacementForInputViewSet` repeating at the tap and `KeyboardArbiter` reporting "XPC connection
  interrupted" five seconds later: the 2026-11-02 hang's signature, in the simulator's keyboard stack, in a screen the
  round did not touch. The class passed alone afterwards, 11 of 11, with the idle iPad simulator shut down first. The
  same gate's `testOrganizerSchedulesAMatchAndTheMatchShowsTheTime` failure was real: the Your team card pushed the
  tournament's segment picker below the fold and `pickSection` only ever swiped down to find it; it now reads the
  picker's frame and drags up in short steps when the picker stands below (`dragUpUntilHittable`), swipes down when it
  stands above (superseded 2026-12-03, below: `dragToMiddle` either way). Lesson: a section added above a control a helper scrolls to changes which way the helper must look.

- **`LilyGroupsTests.testOpenChatSendShowsOwnBubble` failed a second time inside a suite run (2026-11-29, the third
  round's five-class pass), the same line ("the sent message shows as a bubble"), and passed 4 of 4 alone right after
  (`-test-iterations 4`, 25 s each).** Again no chat code in the change under test. Two suite-only failures in two
  days make it worth a look the next time chat is touched: pull the runner's recording for the failing run before
  rerunning (`xcresulttool export attachments`), to see whether the tap on Send landed at all.

## 2026-11-30: a recording's clock is not the wall clock

`xcrun simctl io <udid> recordVideo` writes no frames while the screen is still, and the film closes the gap: a map
that stood for five seconds took 0.3 s of film, which read as "the map flips back to the list" until the app's log
showed the selection held. Cut a film by what its frames show, never by wall-clock offsets from a test's timestamps,
and settle a "did the state change" question from a log line, not from frame counts.

The same day's gate: `LilyGroupsTests.testOpenChatSendShowsOwnBubble` failed once in the suite (the sent bubble never
showed; 118 other UI tests green) and passed three times of three alone, the chat-send flake again; the iPad stage,
which `ci.sh all` did not reach after the failure, was run on its own and passed.

## 2026-12-01: a mid-page target needs a measured drag (the helper left with its one test the same day, and came back 2026-12-03 judged by the frame alone)

`dragUpUntilHittable` flicks about 410 pt per drag and asks hittability through a one-second predicate wait (a
loop of guarded reads since 2026-12-03, below). For a
row at the end of a page that is fine (the content stops at its end); for a button with a screenful below it (the
team card's "Make captain") the first flick landed it mid-screen, the ask timed out while the scroll settled, and
the next flick carried it under the navigation bar: "element never dragged into a hittable position", three times
of three and in the gate. `dragToMiddle(_:)` (`LilyUITestCase+Elements`) reads the element's frame and drags it
to the middle slowly with a hold, so nothing coasts; three of three after. The gate's other 118 UI tests were
green on the same tree; the iPad stage, which `ci.sh all` did not reach, was run on its own.

## 2026-12-01: the chat-send flake was a dropped keystroke

`LilyGroupsTests.testOpenChatSendShowsOwnBubble` failed again in a gate (three of the last five), always green
alone. The result bundle's failure-time hierarchy (`xcrun xcresulttool export attachments --path
build/results/ui-tests.xcresult --output-path <dir> --test-id "LilyGroupsTests/testOpenChatSendShowsOwnBubble()"`,
the "App UI hierarchy" text) showed the sent bubble reading "Se you at seven": the keyboard, still sliding in,
dropped the second keystroke, and the bubble is looked up by its exact text. The product was right; the typing
was not. `enterMessage(_:)` (`LilyUITestCase+Screens`) types into the composer, reads the field back and replaces
the text when it differs (2026-12-05: up to twice, and then asserts what the composer holds; the section of that
date below); the three tests that send a message and look for its bubble use it. Read the hierarchy
attachment before calling a UI failure a flake.

## 2026-12-03: the first CI run of the detail redesign failed shard 2 in three tournament tests

Run 46832806828
(`main` at `cd60fd4`): `testCaptainRemovesATeammateFromAStandingTeam`,
`testConfirmingAndReportingResultsUpdateTheStandingsAndTheMatches` and
`testOrganizerSchedulesAMatchAndTheMatchShowsTheTime` failed on both attempts with "Failed to determine hittability
of "tournament-add-player" Button (or "tournament-section" SegmentedControl): Activation point invalid and no
suggested hit points based on element frame"; two more failed once and passed on the retry (a late swipe, a slow
inbox row). **What is known:** the three are exactly the tests that bring a mid-page control of the tournament
detail into reach, through `pickSection` or `dragUpUntilHittable`, and the failure names that control; all three
can enter through `dragUpUntilHittable`'s predicate wait, and `testOwnTeamCardAddsAndRemovesAHandAddedPlayer`, in
the same shard and after the same button through a direct `isHittable` read, is not among the failures. The runner
has the same Xcode (26.6, 17F113) and the same newest simulator runtime (iOS 26.5) as this Mac, where the three
pass, also with the CPU saturated by twenty busy loops, so the failure was not reproduced here and the job's logs and
result bundle need a token this Mac does not have. **What is not known:** which ask failed and where the control
stood. Below the fold alone does not explain it (`LilySmokeTests` reads `isHittable` of slides below the fold on
the runner in every run); a control resting under the navigation bar or the pinned bottom bar after a flick, as in
the 2026-12-01 note above, or a predicate evaluation the runner answers late, are the two readings left.
**What changed, so that these tests no longer ask:** `dragToMiddle(_:)` is back (`LilyUITestCase+Hittability`), judged by
the element's frame alone this time: slow drags with a hold bring the control within 15% of the screen's middle (the helper fails beyond 35%, where
the bars are) and XCTest is never asked whether it can be hit; `pickSection` and both team-card tests use it. For the helpers that do
ask (`scrollUntilHittable`, `dragUpUntilHittable`, `waitUntilHittableAndStill`), every ask goes through
`isOnScreenAndHittable(_:)`, which answers false without asking unless the element exists, its frame is not empty
and its middle is inside the app's frame and outside the keyboard's, and `isHittableSoon` is a loop of those reads
every 0.1 s instead of an `XCTNSPredicateExpectation` over `hittable`. The helpers moved to their own file, the
base class being at its file-length limit. Only the next CI run on `main` can confirm the fix: read its shard 2,
and if it fails again fetch the result bundle (`xcrun xcresulttool export attachments`, the "App UI hierarchy"
text) for the control's frame against the bars before changing anything else.

## 2026-12-05: a tap at a fraction of the transcript depends on the clock, and a retype of wrapped text on the line

Two lessons from the gate of round 6 (the pinned bottom bar; `shell-and-navigation.md` and `chat.md`, same date).

**A tap by fraction.** `LilyChatTests.testTappingTheTranscriptDismissesTheKeyboard` taps the list at a normalized
offset (0.5, 0.2) to send the keyboard down. What stands at that point is the room's content, which differs with
the clock: on the gate's full run the tap landed on the event row and opened the event, where earlier the same
day it had landed beside it and passed, over a regression that left the newest rows under the keyboard
(`chat.md`). A tap by fraction says nothing of where the rows are: assert the row's place instead
(`assertTheNewestMessageIsAboveTheComposer`, the newest line's foot at or above the composer's top).

**A retype of text that wraps.** `LilyChatTests.testAnInviteLinkInAMessageOpensTheJoinSheet` failed twice on the
same gate. The app's log showed the product right, the row arriving pinned and the room following: a keystroke
of the long link had been dropped, as in the 2026-12-01 section above. That happens with the old mount too (the
link was retyped in 1 of 5 runs there and 2 of 5 here, and all ten passed). (2026-12-06, the next section: five
runs a side were too few. The test kept failing; over sixteen typings the key was lost far more often with the
new mount, and the mount was changed. The retype's correction stands.) The fault was the retype.
`replaceText(in:with:)` (`LilyUITestCase`) tapped the field's middle to put the cursor at the end of its text,
and the middle of a composer that holds two lines is the gap between them, so the deletes ran from the wrong
place; and `enterMessage(_:)` retyped once without reading the result, which could leave garbage. Now
`replaceText` taps a text view on its last line (dy 0.9; a text field keeps the middle), and `enterMessage(_:)`
(`LilyUITestCase+Screens`) replaces up to twice and asserts that the composer holds the message as typed. Scratch
proof: four replacements of wrapped text all put the cursor right; one of them dropped a keystroke again, which
the verify-and-retry loop caught (`log-final-tree-cancelled-back-swipe-and-wrapped-retype.txt`,
`~/.claude/projects/<project>/reviews/2026-12-05-corrections/`). `replaceText` is also the helper of
`LilyEventEditTests`, `LilyGroupChatTests` and `LilyProfileTests`, so the round's UI run is nine classes, the
eight named in `shell-and-navigation.md` and `LilyProfileTests`, re-run on the final tree before the commit.

## 2026-12-06: counting lost keystrokes, and what `safeAreaPadding` around a growing bar costs

`LilyChatTests.testAnInviteLinkInAMessageOpensTheJoinSheet` kept failing on the gate after its retype was
corrected (the section above).

**The recipe that found why.** Type one long text N times in a scratch test and count the typings whose field
does not read back as typed (here the 49-character invite link, 16 times; it takes the composer onto its second
line). Run the variants A/B back to back, the old tree among them, and repeat a variant, since the counts move
from run to run. Hold the Mac awake: this Mac sleeps after a minute idle, so the runs are wrapped in
`caffeinate -i -s`. Distrust any run under load: at a load of 20 to 50 even the old mount lost keys in 11 to 14
of 16 typings, at random places.

**The finding.** The key lost was the one typed at the moment the composer takes its second line. With the
window's room added by `safeAreaPadding` outside the composer's `safeAreaInset` (`standsOnTheWindow()` as it
stood on 2026-12-05) a key was lost in 9, 9, 9 and 6 of 16 typings, against 1, 1 and 2 of 16 on the old mount. By
variants: `safeAreaInset(bar).safeAreaPadding(.bottom, 0)` alone 9 of 16; `ignoresSafeArea(.container, [])`
alone 2 of 16; reading the three environment values alone 0 of 16; the final form, the room as a clear
`safeAreaInset`, 1, 2 and 1 of 16. So with a `safeAreaPadding` around a bar whose height changes, UI-test typing
lost the key typed as the bar grew, and with a clear `safeAreaInset` of the same height it did not. This is a
finding about synthesized typing: whether a person typing would lose a key was not established (a hand is far
slower than `typeText`). The table is `log-keystrokes-lost-at-the-composers-line-wrap.txt` under
`~/.claude/projects/<project>/reviews/2026-12-05-corrections/`; the modifier's side is in
`shell-and-navigation.md`, the 2026-12-06 paragraph of its 2026-12-05 entry. The nine iPhone UI classes and the
iPad class are run on the final tree before the commit.

## 2026-12-08: the coaches classes placed in shards by measured seconds, and what the close-out's runs taught

**The shards.** The coaches feature added four UI classes; its slices had put one in each shard by class count,
with no timings. The close-out measured every class on this Mac (the reserved iPhone 17 Pro class simulator,
iOS 26.5, `-parallel-testing-enabled NO`, one run each, seconds of test time summed from the `Test Case ...
passed (N seconds)` lines): the coaches classes and nine others from the review-fix gate's logs
(`build/results/y6a-gate-ui-{a,b,c}.log`), the five that gate did not run from a run of their own
(`y6b-measure-rest.log`). The close-out's own gate ran fourteen of them again on the final tree
(`y6b-gate-ui.log`, 128 tests in 4,653 s): every class within 5 s of the table, the coaches classes at 236, 181,
160 and 143 s.

| Class | Tests | Seconds |
|---|---|---|
| `LilyChatTests` | 25 | 882 |
| `LilyTournamentTests` | 15 | 612 |
| `LilySmokeTests` | 18 | 535 |
| `LilyEventEditTests` | 9 | 458 |
| `LilySignInTests` | 19 | 418 |
| `LilyGroupsTests` | 12 | 390 |
| `LilyGroupChatTests` | 8 | 330 |
| `LilyProfileTests` | 8 | 317 |
| `LilyCoachingTests` | 5 | 235 |
| `LilySettingsTests` | 9 | 213 |
| `LilyCoachesTests` | 6 | 178 |
| `LilyRosterTests` | 6 | 173 |
| `LilyCoachBookingTests` | 4 | 156 |
| `LilyCoachReviewTests` | 3 | 143 |
| `LilyPeopleTests` | 4 | 122 |
| `LilyStateTests` | 3 | 79 |
| `LilyDiscoverTests` | 2 | 75 |
| `LilyLanguageTests` | 1 | 31 |

Without the coaches classes the four shards stood at 1,274, 1,109, 992 and 1,260 s. By class count they had
become 1,417, 1,344, 1,170 and 1,416 s (247 s between the lightest and the heaviest). Placed by the seconds:
shard 1 keeps Chat, Profile and Discover, 1,274 s; shard 2 takes `LilyCoachingTests`, 1,344 s; shard 3, the
lightest, takes `LilyCoachesTests` and `LilyCoachBookingTests`, 1,326 s; shard 4 takes `LilyCoachReviewTests`,
1,403 s: 129 s between the lightest and the heaviest, the mean 1,337 s. No placement of the four does better
than 129 s. These are a Mac's seconds; `ci.sh`'s comment still gives the runner's figure from before the
feature ("about 18 minutes of tests each"), and each shard is now 0 to 334 Mac seconds longer, against a job
limit of 60 minutes: read the next CI run's shard times before trusting it. (Superseded 2026-12-09, the next
section: five shards.) The iPad class gained three walks
(`LilyIPadTests+Coaches.swift`, 27, 28 and 33 s): 10 tests in 216 s before, 13 in 300 s now.

**A device that ran another build's test runner executes none of a class added since.** The first run of a
throwaway capture class printed `Executed 0 tests` and `** TEST EXECUTE SUCCEEDED **` (xcodebuild exits 0); the
class was in the built bundle, the same run on the other simulator found its class. After `xcrun simctl
shutdown` and `boot` of the device the same command ran the tests. So the rule "restart the device after
deleting a UI test" holds for adding one too, and `ci.sh`'s `require_executed_tests` is what keeps such a run
from passing as green.

**Two simulators run from one build.** After one `xcodebuild build-for-testing`, two `xcodebuild
test-without-building` runs on the same `-derivedDataPath`, one on the iPhone and one on the iPad, each with its
own `-resultBundlePath`, ran side by side without disturbing each other (the capture runs of the close-out). A
build while a test run is out was not tried.

**A pixel proof against another branch without touching the checkout.** To prove that a shared screen draws as
on `staging`: `git archive --format=tar --output=<tar> staging`, unpack it under `/tmp`, copy the same throwaway
capture class into its `lilyUITests/`, `xcodebuild build-for-testing` there with its own `-derivedDataPath` and
`-clonedSourcePackagesDirPath` pointing at the worktree's `build/DerivedData/SourcePackages` (no second clone of
the packages; about eight minutes on this Mac), run the class from both builds on the same simulator with the
status bar pinned (`xcrun simctl status_bar <udid> override --time 9:41 ...`, restarting the device between the
two runners), and compare the PNGs pair by pair (`PIL.ImageChops.difference`; `/tmp/coaches/y6b/compare.py`).
With `-freeze-aurora` the app draws the same pixels twice: of the creation flows' fourteen pages nine were
identical to the last bit and five differed by at most 3 of 255 on under 0.4 % of their pixels, in one band
each (the bottom bar's capsule, the discard alert: system glass). The record of what was compared is in
`coaches.md`, the close-out.

## 2026-12-09: five iPhone shards, and a coach walk that named a clock time

Both from the review before `staging` is merged into `main`
(`~/.claude/projects/<project>/reviews/2026-12-09-coaches-merge/review.md`, findings 2 and 1): two reasons
the first CI run on `main` would fail that a Mac cannot show.

**The shards.** The review put a job's time beside the 2026-12-08 table: the shard's Mac seconds at the runner's
ratio, plus about eight minutes of setup (the 2026-10-15 figure, from before the warm-up test session). The four
shards of 1,274 to 1,403 s were jobs of 50.5 to 54.8 minutes at twice a Mac's time and of 61.1 to 66.5 at two and
a half times, against the 60-minute limit, and no arrangement over four shards goes below their mean, 1,337 s. So
`UI_SHARDS` is five shards and the workflow's matrix lists `5`. (Superseded 2026-12-18, see that section:
nine shards.) Six classes moved: `LilyPeopleTests` from shard 4
to shard 1, and `LilyProfileTests` and the four coaches classes to the new shard 5.

| Shard | Classes | Mac s | Job at 2x | Job at 2.5x |
|---|---|---|---|---|
| 1 | Chat, Discover, People | 1,079 | 44.0 min | 53.0 min |
| 2 | Tournament, SignIn, State | 1,109 | 45.0 min | 54.2 min |
| 3 | EventEdit, Roster, Language, GroupChat | 992 | 41.1 min | 49.3 min |
| 4 | Smoke, Groups, Settings | 1,138 | 45.9 min | 55.4 min |
| 5 | Profile, Coaching, Coaches, CoachBooking, CoachReview | 1,029 | 42.3 min | 50.9 min |
| ipad | `LilyIPadTests` (13 tests) | 300 | 18.0 min | 20.5 min |

The Mac seconds are the 2026-12-08 table's, summed per shard: 5,347 s over the five (89 minutes of tests, about
what a local `ci.sh ui` takes), the mean 1,069 s, 146 s between the lightest and the heaviest. The job times are
estimates. **No run on the runner has measured them yet:** the last run on `main` these notes record (2026-12-03,
`cd60fd4`) predates `LilyGroupChatTests`, the corrections' new walks and the coaches classes, and the ratio is
the notes' own range (about 2.8 in the first sharded run of 2026-10-15, about twice a Mac once the aurora was
frozen on 2026-10-16). The heaviest shard reaches the limit at 2.74 times a Mac. At the full three times shards
1, 2 and 4 would be jobs of 62 to 65 minutes: a sixth shard or a longer `timeout-minutes` covers that, and this
change does neither. Read the per-job times of the first run on `main` and rebalance from them.

The rule kept, for the next class: every shard near the mean and none above about 1,150 Mac seconds; a new class
joins the lightest shard (3 today). The comments in `ci.sh` and the workflow gave "about 18 minutes of tests" as
the runner's figure, which it was in October; 18 minutes is a Mac's time for a shard now (the mean is 17.8), and
the comments say so. Checked with `./scripts/ci.sh lint` (the shard and the matrix checks pass).

**The walk.** `LilyCoachingTests.testAGapOnTheGridDrawsItsHoursToOpen` looked for the mark `coach-hours-gap-1400`,
the cells `coach-hours-closed-1-1400` and `coach-hours-open-1-1400`, and "14:00" in the mark's label. The mock
coach's hours are Berlin's, the grid draws its rows in the device's zone and the label follows the device's
region; `-app-language en` pins the language alone. By the review's reading, on a simulator in UTC the mark is
`coach-hours-gap-1300`, and in a twelve-hour region the label reads "2:00 – 4:00 PM": either fails the test twice,
and so its shard. The walk now takes the first mark by the prefix `coach-hours-gap-`, holds it by the identifier
it read (once its hours are drawn, the first mark is another one), reads the time from that identifier, finds the
closed cell at that time by prefix and suffix in whichever column, and checks no more of the label than its
"Show". By the code, a device in Berlin's zone finds the mark before the morning rows first (from 06:00, where
`scheduleEditorRows` begins), not the afternoon's the walk used before; the walk holds for any mark. **Unrun:**
no simulator was available on this Mac that day. The UI target type-checks with the compiler alone
(`swiftc -typecheck` over `lilyUITests/*.swift` against the simulator SDK, which needs no runtime; a planted
misspelling fails it), and the walk's first run is the gate's. The rule: a UI test names no time of day, weekday
or date that it did not read from the screen.

## 2026-12-10: a lint rule against spinners, a mock world with a shared venue, and what XCUITest sees

- **`no_spinner`.** `.swiftlint.yml` has its first custom rule: `ProgressView` as an identifier in the app's
  sources (`lily/App|Config|Core|Features`) is an error, so `ci.sh lint` keeps the owner's "no loading icon
  anywhere" (probed on a scratch file: it fires on `ProgressView()` and not on the word in a comment).
- **`-mock-shared-venue`** (`AppConfig.LaunchArguments.mockSharedVenue`, with `-mock-events`): two more games on
  the spot of "Sunrise yoga", so one pin stands for three and the pages of its panel can be walked
  (`MockEventFixtures+SharedVenue.swift`; `LilySmokeTests.testAStackedPinPagesThroughItsEvents`). The default mock
  world still has no stacked pin, so no other test moved.
- **XCUITest lists what VoiceOver does not hear.** On the 26.5 simulator `app.debugDescription`, `exists` and
  the queries all return SwiftUI elements under `accessibilityHidden(true)`: three probes (the modifier on a
  page, `accessibilityElement(children: .ignore)` with it, the modifier inside the panel under its glass) left
  every element of the hidden pages in the tree, and so is the pager's hidden pin glyph. A UI test therefore
  cannot assert "hidden from VoiceOver" by existence; the pages test tells the shown page by where its words
  stand (`isOnScreen`: the element's middle inside the app's frame), never by `isHittable` of something that may
  be off the screen.
- **Two Reset buttons.** With the filter's line on the screen under the filter sheet, `app.buttons["Reset"]`
  matches the line's and the sheet's; the tests ask the sheet's bar (`app.navigationBars["Filters"].buttons["Reset"]`).
- `TournamentDetailPreviewTests.anIdAloneStartsWithTheSpinner` is `anIdAloneStartsWithTheNameAlone` since this
  date (the 2026-11-02 entry names the old one).
- **A stale runner again, this time without a deleted test.** After a rebuild, `test-without-building` on a
  simulator that had run the previous bundle ran the OLD test code: the failures carried the old lines' messages
  ("Failed to determine hittability" from an assertion the source no longer had) while the bundle in
  `Build/Products` held the new strings (`strings ... | grep`). `simctl uninstall <udid> iris.lilyUITests.xctrunner`
  (and `iris.lily`), then shutdown and boot, fixed it. Tell-tale: a failure whose message does not match the
  line it names.
- **Two `xcodebuild test-without-building` runs started in the same second must not share a log file**: both
  truncate and write it, and the greps read garbage. A local wrapper names its log by time and device.
- **The iPad's stacked-pin case runs in landscape** (`LilyIPadTests+Map.swift`): in portrait on the 13-inch the
  map pane (45 % of 1032 pt) is barely wider than the panel's column (436 pt), so there is no map beside it to tap.
- **Films are judged by numbers first.** `simctl io recordVideo` stores a frame only when the screen changed, so
  frames are not evenly spaced; `ffmpeg -vf signalstats,metadata=print:key=lavfi.signalstats.YAVG` gives the
  brightness per stored frame with its time, which finds a transition (and would show a black frame) without
  reading an image. Contact sheets for a judging agent: `scale=150:-1,tile=6x3` with `-fps_mode passthrough`
  (900 x 978, under the 1000 px hook).
- **The round's gate (staging rules: lint, build, unit, the UI tests of what changed).** `ci.sh lint` OK, no
  `/lily/` warning in the build, 3,939 unit tests. UI on two iPhone simulators and one iPad at once: sixteen
  classes (143 tests) before the second review's small fixes, 142 passed; after them `LilySmokeTests`,
  `LilyPeopleTests`, the four coach classes, `LilyTournamentTests`, the poll, link and hosted-in tests and
  `LilyIPadTests` again, all passed but one. The one, both times: `LilyChatTests.testAWebAddressInAMessageIsALink`
  with a doubled first keystroke ("PPitch map ...") that `enterMessage`'s two retypes did not cure; alone on the
  same simulator it passes, and no composer code changed in the round. Three `xcodebuild test` sessions at once
  is where the keyboard starts to stutter; two had not shown it.

## 2026-12-11: the coaches round's first phase: the gate so far, strings merged by one step, new walks in no new class

The first phase of the coaches round (`coaches.md`, same date) was written by three agents at once on disjoint
files, then fixed by three more after two reviews; none of the six built or ran anything. What follows is the
gate as far as it had come when this was written, and what the way of working taught. Nothing is committed.

- **The gate so far (staging rules: lint, build, unit, the UI tests of what changed; not the final gate).** The
  three slices, put together, built at the first attempt. Unit tests: 4,044 passed before the review's fixes and
  4,096 after them (3,939 on 2026-12-10). UI tests before the fixes: the four coach classes 24 of 24
  (`LilyCoachesTests` 8, `LilyCoachBookingTests` 6, `LilyCoachingTests` 7, `LilyCoachReviewTests` 3, as the tree
  declares them), and `LilyProfileTests`, `LilySmokeTests` and `LilySettingsTests` together 43 of 43 (9, 25 and
  9). The UI runs after the fixes were still going when this was written, so no UI result stands yet for the
  tree as it is (they finished the same evening: the four coach classes 24 of 24, `LilyProfileTests`,
  `LilySmokeTests`, `LilySettingsTests` and `LilyPeopleTests` 47 of 47, `LilyIPadTests` 14 of 14 on an iPad;
  then the screenshot helper and its calls were taken out, `ci.sh lint` passed and the unit suite ran again
  on that tree, 4,096 tests). The round's hand-over (`~/.claude/projects/<project>/groups-plan/coaches-contact-STATE.md`)
  adds that lint and the l10n check were clean on the integrated slices and that the tree builds with no warning
  under `/lily/` after the fixes, and lists what is still owed before a commit: the UI results after the fixes,
  the iPad class (`LilyIPadTests` was not run in this round), `ci.sh lint` on the final tree, and the throwaway
  capture calls taken out (below).
- **Strings as a JSON file per agent, merged by one step.** The catalog is one hand-maintained JSON file that a
  round trip must reproduce byte for byte, and `scripts/l10n-check.py` refuses both a literal with no key and a
  key no literal uses; three agents editing it at once would have written over each other, and each would have
  seen the others' half-added keys as failures. So no agent touched `lily/Localizable.xcstrings`: each wrote its
  new keys with their six translations (plural forms included) to a JSON file of its own, in one agreed shape
  (`~/.claude/projects/<project>/reviews/2026-12-11-coaches/l10n/slice-a.json`, `slice-b.json`,
  `slice-c.json`, and the fixers' `fix-y.json` and `fix-z.json`; the shape is in `BRIEF.md` beside them), and one
  merge step put them into the catalog (`tools/l10n_add.py` under
  `~/.claude/projects/<project>/reviews/2026-12-10-corrections/`). An agent that removed the last use of
  an `AppBranding` member deleted the member and listed its key under "keys to remove", which the same step took
  out. That kept three agents out of each other's way: 48 keys in, 10 out, the check clean and the round trip
  intact (`localization.md`, same date).
- **The same for constants and factories.** Each agent put its copy, identifiers and tokens into new
  `nonisolated extension` files of its own (`AppBranding+CoachDoors`, `+Session`, `+CoachingToday`, and the
  three `AccessibilityIdentifiers+…`, three `DesignTokens+…` and two `AppConfig+…` files beside them) and its
  factories into a new `AppDependencies+<Area>.swift`, never into a file another agent might have open. The cost
  is eleven small files in `lily/Config` and three in `lily/App` beside the coaches files that were there.
- **New walks joined existing classes, so no shard moved.** A new UI test class needs a shard (`UI_SHARDS`, the
  workflow's matrix), so the round's eight new walks are extensions of classes that have one:
  `LilyCoachBookingTests+Session.swift` (two), `LilyCoachingTests+Pane.swift` (two),
  `LilyProfileTests+Coaching.swift` (one), `LilySmokeTests+NextSession.swift` (one), and two in
  `LilyCoachesTests.swift`. `LilyCoachingTests+Becoming.swift` holds the pages the lengthened becoming walk steps
  through (the class's own file is at its length limit), and `LilyUITestCase+CoachDoors.swift` the identifiers
  and helpers the coach walks and the profile walk share. Shard 5 (`LilyProfileTests` and the four
  coach classes) therefore holds seven walks more than the 1,029 s measured on 2026-12-09 covered, and shard 4
  one more; neither was timed again in this round.
- **Captures were taken from inside the real walks this time.** Instead of the throwaway class of the recipe
  (which `ci.sh lint` refuses as a class in no shard), the walks call `scratchShot(_:)` at the frames worth a
  look: the helper is `lilyUITests/ScratchShotHelper.swift`, every call is marked `// SCRATCH-SHOT` (ten calls
  in six files), and the pictures land in `~/.claude/projects/<project>/reviews/2026-12-11-coaches/shots/`.
  It saves a second walk to the same screens; it also means the tree under test carries throwaway code until the
  helper and the marked lines are deleted, which is owed before the gate (`grep -rn SCRATCH-SHOT lilyUITests`
  must print nothing). Each call sleeps 0.9 s before it writes, so a walk runs that much longer per call.

## 2026-12-11: the coaches round's second phase: three shared steps in the UI walks, eleven walks in no new class

The second phase (`coaches.md`, same date, "Phase 2") was written by four agents at once on disjoint files over
the first phase's uncommitted tree, by the first phase's way of working: none of them built or ran anything,
each wrote its strings to a JSON file of its own (`l10n/p2-d.json`, `p2-e.json`, `p2-f.json`, `p2-g.json` and
the fixers' `p2-fix-x.json` and `p2-fix-y2.json` under
`~/.claude/projects/<project>/reviews/2026-12-11-coaches/`), merged by the one step, and its constants
and factories to new `+Area` files. Nothing is committed. The gate's numbers are not in this note:
`~/.claude/projects/<project>/groups-plan/coaches-contact-STATE.md`.

- **A UI test that books or approves now passes a shared step.** Two things every such walk meets changed under
  it, so each became a helper on `LilyUITestCase`, and a test that sends a request or taps Approve calls it.
  - `passRequestSent(with:sayingHello:)` (`lilyUITests/LilyUITestCase+RequestSent.swift`, with `RequestSentIDs`):
    a request that goes through no longer closes its sheet, the sheet turns into "Request sent". The helper
    waits for the title and the line that the coach approves each request, for the form's submit to be gone,
    for the session's card naming the coach and its status "Waiting for approval", runs `sayingHello` on the
    page for a walk that writes to the coach first, then taps Done and waits for it to go. Only after it is the
    caller on My sessions. `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn` passes
    it, and the two walks of "Say hello" hand it their closure.
  - `approveOnTheInvitation(sendingTheMessage:)` (`LilyUITestCase+ApproveInvite.swift`, with `ApproveInviteIDs`):
    Approve, on a card of the Coaching pane or on a session's page, no longer approves; it raises the
    invitation's sheet. The helper waits for the bar "Approve and invite", taps "Approve and send" (the default,
    with the text the sheet opened on) or "Approve without a message", scrolling to it first, and waits for the
    sheet to close. `LilyCoachingTests.testARequestIsApprovedAndAnotherDeclined` passes it. `invitationField`
    beside it finds the invitation's field, which a growing field exposes as a text view.
  - `assertTheConversationShowsAConfirmedSessionsCard(offer:place:)` (`LilyUITestCase+BookingCards.swift`, with
    `BookingCardIDs`) is what the player's and the coach's walk to a confirmed session's card share: the
    composer is there, the card says "Session confirmed", the offer and the place, Directions and "Add to
    calendar" are elements of their own whose frames lie inside the card's and which can be tapped by
    themselves; it answers the card at rest. The card and its controls are found as the first button whose
    identifier begins with `booking-update-`, `booking-directions-` or `booking-calendar-`, because the
    identifiers end in the message's id, which the mock mints per run. `tapTheSurface(of:)` taps the card a
    quarter down from its top, above the controls that stand along its lower edge.
- **Eleven walks, each an extension of a class that has a shard.** `LilyCoachBookingTests+RequestSent.swift`
  (two), `+MeetingPoint.swift` (one) and `+ChatCards.swift` (one); `LilyCoachingTests+ApproveInvite.swift`
  (three), `+ChatCards.swift` (one) and `+Share.swift` (two); `LilyCoachesTests+Link.swift` (one, with
  `CoachContactIDs`). `scripts/ci.sh` did not change. All eleven are in shard 5's classes, on top of the first
  phase's seven; the shard was not timed again. `LilyCoachBookingTests.openSchedule(of:named:)` and
  `chooseAFreeStartOfTheComingWeek(continuingWith:)` lost `private` so the extensions can call them.
- **What the walks lean on.** A first message that does not go is made by the mock chat's own rule: a message
  that starts with `AppConfig.Chat.mockFailingPrefix` (`!fail`) is never stored and fails like a lost
  connection; that walk launches with `-hold-popups`, because the popup fades after four seconds, which on the
  runner was before the test had looked. A UI test cannot tap a universal link, and the Debug build is signed
  without the associated domain anyway, so the coach link's walk launches with `-start-as-guest -open-url
  <link>`, which hands the link over as the system would.
- **The throwaway walks came and went.** This phase's captures were taken by tests of their own, not from inside
  the real walks: two files of scratch tests, extensions of `LilyCoachBookingTests` and `LilyCoachingTests`,
  over the screenshot helper of the first phase, all marked `// SCRATCH-SHOT`. Being extensions of classes with
  a shard, `ci.sh lint` would not have refused them, and they would have run with shard 5. They were in the
  tree while the phase was built and are out of it as this is written: `grep -rn SCRATCH-SHOT lilyUITests`
  prints nothing.

## 2026-12-12: the coaches round's third phase: one way to find a Coaches pane, eleven walks in no new class

The third phase of the coaches round (a session's new time and its notes; the feature's record is `coaches.md`,
same date, "Phase 3"). Nothing is committed by this entry, and the phase's numbers are not in it: `coaches.md`
keeps the line for them.

- **A Coaches pane is found by its name, never by one label.** The picker's titles carry counts since this
  phase ("My sessions · 1" for a new time a coach proposed, "Coaching · 3" for requests and new times of
  clients), and a count arrives with the lists and goes with each answer, so `segment.buttons["My sessions"]`
  finds the pane only some of the time. `lilyUITests/LilyUITestCase+CoachPanes.swift` is how every class finds
  one: `CoachPane` (`find`, `mySessions`, `coaching`, each by the name its title begins with, and
  `title(counting:)`), `coachPanes` (the picker), `coachPane(_:)` (the segment whose label is the name or
  begins with the name and " · "), `showCoachPane(_:)` (waits for the picker and the pane, then taps),
  `assertCoachPaneIsShown(_:_:)` (waits until it is selected) and `assertCoachPane(_:counts:_:)` (waits until
  the title counts exactly that many; none is the name alone). The lookups of the four coach classes and
  their extension files, of `LilyIPadTests+Coaches.swift`, `LilyProfileTests+Coaching.swift` and
  `LilySmokeTests+NextSession.swift` went over to it, and the classes' own `coachingSegment` helpers of the
  first phase went. A new walk never writes a pane's label.
- **A test that counts "To answer" counts proposals.** The heading's number on the Coaching pane and the
  number in the pane's title are the requests and the new times clients proposed.
  `LilyCoachingTests.testThePaneReadsTopDownAndARequestOpensItsSession` now expects "3" (Piotr's and Sara's
  requests and the new time Felix proposed) and asserts the title through `assertCoachPane(.coaching, counts:
  3, …)`. A fixture that adds a proposal the mock coach must answer moves both numbers, and one that adds a
  proposal by a coach of the mock caller moves "My sessions · 1".
- **The mock world has more confirmed sessions, and two walks changed with it.** The caller has a second
  confirmed session (Marta, the Saturday of Aylin's, at 12:00), so in
  `LilyCoachBookingTests.testMySessionsShowsItsSectionsAndAConfirmedSessionAsksBeforeCancelling` the next
  session's card no longer goes when Aylin's session is cancelled: Marta's takes it. The mock coach has a
  second confirmed session too (Felix's, more than a week ahead whatever the weekday), which the week's line
  never counts.
- **Eleven walks, each an extension of a class that has a shard.** `LilyCoachBookingTests+NewTime.swift`
  (three, with `NewTimeIDs`), `+NewTimeTold.swift` (two, with `NewTimeToldIDs`), `+Notes.swift` (one, with
  `SessionNotesIDs`) and `+ToAnswer.swift` (one, with `SessionProposalIDs`); `LilyCoachingTests+NewTime.swift`
  (one), `+Notes.swift` (two) and `+Recent.swift` (one, with `CoachingRecentIDs`). `scripts/ci.sh` did not
  change. All eleven are in shard 5's classes, on top of the eighteen of the first two phases; the shard was
  not timed again.
- **A walk that names a grid cell computes it.** The week grid's cells are identified by their column in the
  week the device's calendar draws and by their time of day on the device's clock, and the mock world's
  sessions are relative to today on the coaches' clock in Berlin (the lesson of 2026-12-09).
  `MockNextSession` (in `LilyCoachBookingTests+NewTime.swift`) works out the caller's next session, nine on the
  first Saturday after today in Berlin, and the identifier of the cell of any instant, free or taken, so
  `testTheNextSessionIsMovedByHalfAnHourOverItsOwnTime` taps the cell half an hour after the session's own on
  any weekday and in any zone the simulator sits in.
- **What no walk covers.** A refused save of the notes (the unit suites refuse one through a double), the
  popup over the New time picker, "Show more" and "Show less" under
  "Recent sessions" (the mock coach has two finished sessions, fewer than a batch of three), the cards of an
  accepted, a declined and a withdrawn time and of the notes in a conversation, the notes' notice in the
  inbox, and the calendar editor, as before.
- **Throwaway walks are in the tree as this is written.** Three files with `Scratch` in their name
  (`lilyUITests/LilyCoachBookingTests+Scratch.swift`, `LilyCoachingTests+Scratch.swift`,
  `ScratchShotHelper.swift`) hold this phase's capture tests. Being extensions of classes with a shard,
  `ci.sh lint` does not refuse them, and they would run with shard 5: they go before the gate. (Gone by the
  evening of 2026-12-12: no file with `Scratch` in its name is left in `lilyUITests/`.)

## 2026-12-12: the coaches round's fourth phase: ten walks in no new class, and a simulator service only a reboot brought back

The fourth phase of the coaches round (session packs; the feature's record is `coaches.md`, same date, "Phase
4"). Nothing is committed by this entry, and the phase's numbers are not in it: `coaches.md` keeps the line for
them, still empty, for the reason the last bullet gives.

- **Ten walks, each an extension of a class that has a shard** (eleven since 2026-12-13, with
  `testAPackRequestsCardOpensTheConversationWithWhoeverAsks` in `LilyCoachingTests+Packs.swift`; the entry
  of that date). `LilyCoachesTests+Packs.swift` (one, with
  `PlayerPackIDs`): `testAPlayerAsksForAPackOfTenAndItWaitsUnderMyPacks`. `LilyCoachBookingTests+Packs.swift`
  (two): `testMyPacksShowsTheApprovedPackAndASessionBookedFromItSaysSo` and
  `testARequestForAPackIsWithdrawnAfterTheQuestion`. `LilyCoachBookingTests+PackCards.swift` (two, with
  `PackToldIDs` and the shared step that scrolls a pack's card of the conversation on screen into reach):
  `testAPackConfirmedStandsInTheConversationAndItsCardLandsOnMySessions` and
  `testTheInboxTellsOfAPackConfirmedAndItsNoticeLandsOnMySessions`. `LilyCoachingTests+Packs.swift` (three, with
  `CoachingPackIDs`): `testTheCoachApprovesAPackRequestAndTheCountFollows`,
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion` and
  `testTheCoachAddsAPackToAnOfferAndSeesItOnTheirPage`. `LilyCoachingTests+PackCards.swift` (two):
  `testThePacksCardInAClientsConversationLandsOnTheCoachingPane` and
  `testTheInboxTellsOfAPackRequestAndItsNoticeLandsOnTheCoachingPane`. No new class, so `scripts/ci.sh` and its
  `UI_SHARDS` did not change: all ten are in shard 5's classes (`LilyCoachingTests`, `LilyCoachesTests`,
  `LilyCoachBookingTests`), on top of the twenty-nine of the first three phases, and the shard was not timed
  again. Two shared steps changed for them: `chooseAFreeStartOfTheComingWeek(continuingWith:checking:)` hands
  the bar's chosen session to a test with something to say of it before Continue is tapped, and
  `LilyCoachesTests.openMartasPage()` is no longer private.
- **A test that counts "To answer" counts pack requests.** The heading's number on the Coaching pane and the
  number in the pane's title are the requests, the pack requests and the new times clients proposed. The mock
  coach's world has one pack request (Piotr's, `CoachingPackIDs.piotrRequest`), so every expectation moved by
  one: `testThePaneReadsTopDownAndARequestOpensItsSession` expects "4" and `assertCoachPane(.coaching, counts:
  4, …)`, the approve walks of `LilyCoachingTests.swift` and `LilyCoachingTests+ApproveInvite.swift` count down
  from four and end one higher than before, and the row of Felix's new time is asserted under the pack's
  request, which stands under both session requests. The count is read with `waitUntil(count, holds: "label ==
  %@", "4")`, not at once: the packs arrive by a read of their own beside the bookings'. A fixture that adds a
  pack request the mock coach must answer moves both numbers; closing a pack moves neither
  (`testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion` ends on `counts: 4`).
- **An identifier on a `Label` or a `ValidationHint` needs `.accessibilityElement(children: .combine)` first.**
  Both are a mark beside a text: an identifier put on the view lands on the icon and on the text, so a query
  by identifier matches more than one element and a test cannot count on the one it gets carrying the words.
  Combined first, the identifier is on one element whose label is the words. The phase's lines do so (the
  offer editor's pack line and its note in `CoachOfferPacksSection`, the request's "From your pack" line, the
  standing on `PackRequestSentPage`, the lines of a card under "My packs"). Where a test still has to find
  such a line by its words whichever element carries them, it asks for
  the identifier with a label that is not empty (`packLine(_:)` in `LilyCoachingTests+Packs.swift`). This is the
  sibling of the rule for containers in `AGENTS.md` (`.accessibilityElement(children: .contain)` before an
  identifier that must not be stamped on the children).
- **A line built with unbreakable spaces is matched with `\u{00A0}`.** A fact that must keep to one line (a count
  with its noun, a length, a price) is drawn through `String.unbroken` (`lily/Core/Foundation/String+Unbroken.swift`),
  which makes every space of it a no-break space, and that is what the accessibility label carries. A
  predicate with an ordinary space does not match it: `testTheCoachApprovesAPackRequestAndTheCountFollows` looks
  for `"5\u{00A0}sessions"` on the request's card (changed 2026-12-13: that card's terms read "5 sessions
  for" with ordinary spaces and only the price unbroken, so the walk looks for the words as typed; the walks'
  no-break match is now `PlayerPackIDs.sessionLine`, "From your pack of 5", which keeps to one line since that
  date). The dots between the facts keep ordinary spaces, and a line
  that is not built through `unbroken` (the offer's row on the Offers page, "5 sessions") is matched as typed.
- **What no walk covers.** The player's Close on a pack under "My packs" (the walk asserts the control and its
  label, "Close pack", and does not tap it; the coach's Close is walked, with its question, by
  `testAClientsPackStandsUnderPacksAndIsClosedAfterTheQuestion`); a spent pack on either side; the approval
  sheet's line for a session taken from a pack; the switch "Pay for this one instead" flipped (its presence is
  asserted); a decline of a pack request carried through (Decline's question is asked and the request kept);
  the cards of a pack requested, declined, withdrawn and closed in a conversation (the walks tap the
  approval's card, on each side) and the notices of a decline and a close in the inbox (the mock inbox has
  neither, `inbox-people-and-push.md`, same date); a refused pack write and its popup.
- **`xcodebuild` lost the simulator service system-wide, and only a reboot brought it back (the lesson of
  2026-12-12; the reboot did bring it back, 2026-12-13, see the entry of that date; it happened again on
  2026-12-16, with `simctl` lost too, see that date).** In the evening `xcodebuild` lost the simulator service, system-wide: launchd logged XPC bundles
  as `tainted with reason "missing root"`, while `simctl` kept working. Only a reboot brought it back, and the
  standing rule held meanwhile: CoreSimulatorService is never touched with `launchctl` or `pkill` (`AGENTS.md`).
  What still works in that state is a build with no device:
  `xcodebuild build-for-testing -destination 'generic/platform=iOS Simulator' -IDEBuildingContinueBuildingAfterErrors=YES`
  still compiles all three targets (only the asset catalog step fails), so the Swift of the app, the unit tests
  and the UI tests is known to compile, and `ci.sh lint` needs no simulator. The consequence for this phase:
  after the review fixes of that evening the tree compiles for all three targets and lints, and nothing could
  be run on a simulator, so the unit and UI numbers of Phase 4 are owed after a reboot (`coaches.md`, "Phase
  4", kept "Verification: (numbers to be filled in)" until the gate ran on 2026-12-13, after the reboot). A single device whose `simctl launch` hangs is the
  other, older case (`xcrun simctl shutdown <udid>` and `boot`).

## 2026-12-13: packs after the screenshots: a capture is not taken where a walk only asserts existence, and what a compile check promises

The follow-up of the fourth phase (`coaches.md`, same date, "Phase 4, the look after the screenshots").
Nothing is committed by this entry, and the gate's numbers are not in it but for the one named below: the
Verification line of `coaches.md`'s Phase 4 section keeps them.

- **The reboot did bring the simulator service back.** After it `xcodebuild` reached the simulator again and
  the gate ran. The rule of `AGENTS.md` stands as it is (never `launchctl` or `pkill` on
  CoreSimulatorService): for that state, ask the user for a reboot.
- **What the compile check with a generic destination promises, and no more.** The fix wave of the evening of
  2026-12-12 was written with no simulator to run on and checked only by `xcodebuild build-for-testing
  -destination 'generic/platform=iOS Simulator'`. The first full unit run after it passed whole: 4,886
  tests. That is what the check had promised, that the Swift of the three targets compiles, and no more: it
  says nothing of a test's result or of a screen, so a wave checked that way still owes its unit run, its UI
  walks and its look at the screens, and is recorded as owing them until they ran.
- **Twenty captures from inside the real walks, judged by a separate agent.** The pack screens were captured
  the way of 2026-12-11 (throwaway `scratchShot` calls in the walks, removed again: `grep -rn "scratchShot"
  lilyUITests` prints nothing) into
  `~/.claude/projects/<project>/reviews/2026-12-11-coaches/shots/p4/` (`small/` the downscaled
  copies), and read by an agent of their own that reports text, as `CLAUDE.md` has it.
- **A capture taken where the walk asserts existence can miss its subject.** Eight of the twenty frames had
  their subject under the tab bar: the capture was put right after the walk's `waitForExistence`, and an
  element exists for XCTest while it stands under the floating tab bar or below the fold (a plain stack
  reports the frames of what is not on screen). That is the capture point, not the app. Bring the subject to
  the middle first, by its frame (`dragToMiddle(_:)`, `lilyUITests/LilyUITestCase+Hittability.swift`), and
  then capture; a walk that needs the element only to exist does not need the drag, the picture does.
- **Tell the judge what each frame should show.** A judge handed the pictures with the subject of each frame
  named reports a missing subject as missing, instead of passing a frame that merely looks sound: that is
  how the eight were found. Without the list a frame that looks sound passes: `c03-packs-section` shows the
  top of the Coaching pane and no "Packs" section, which stood below the fold when it was taken.
- **An eleventh pack walk, in no new class.** `LilyCoachingTests.testAPackRequestsCardOpensTheConversationWithWhoeverAsks`
  (`lilyUITests/LilyCoachingTests+Packs.swift`, with `CoachingPackIDs.chatPrefix`): the chat circle of a pack
  request's card stands after Decline and in its row, opens the conversation over the pane, and Back leaves
  the request waiting. `scripts/ci.sh` and its `UI_SHARDS` did not change, and the shard was not timed again.
  The walks' words follow the pass: a pack's terms are looked for as "5 sessions for", its saving as "save
  10%", and the player's chat-card walk asserts that the card holds no "pack of".
- **Not recorded here.** The result of the UI walks on the tree after the polish pass (they were running when
  this was written), and a second set of captures: the twenty pictures are of the tree before the pass.
  (Superseded 2026-12-13, same day: a second round of 21 captures of the tree after the pass is in
  `shots/p4/after/`; `coaches.md`, the follow-up at the end of that section.)
- **A combined element's frame is the union of what is read, not of what is drawn (2026-12-13, after the
  second round of captures).** The check on the My packs card's last row compared where "Book a session"
  starts with the frame of the card's combined lines (`PlayerPackIDs.linesPrefix`), which begins at the
  initials' letters (39.3 pt) and not at the circle's edge (32 pt, the card's content edge, where the button
  stands and should stand): the card was right and the check was wrong, and it now asserts that the button
  starts no further right than those lines (`assertMyPacksShowsTheApprovedPack`,
  `lilyUITests/LilyCoachBookingTests+Packs.swift`). A decorative shape, such as the circle behind a person's
  initials, is not in a combined accessibility element's frame, so an edge is measured against an element
  that has that edge, or asserted as an inequality.

## 2026-12-13 (corrections after the coaches round on a phone): new walk helpers, a hosted window suite, and three lessons from the walks

The owner's thirteen corrections (`design-and-ui.md`, `coaches.md`, same date) came with nineteen new UI test
files and no new UI test class: every walk is an `@objc` test in an extension file of an existing class, so
`UI_SHARDS` in `scripts/ci.sh` and the workflow's matrix are unchanged. Nothing is committed by this entry.
Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **New extension files of `LilyUITestCase`** (the base file is at its length limit):
  `LilyUITestCase+SessionFolds.swift`: `SessionFoldIDs` and `openSessionsFold(_:)`. "Called off" and "Past" on
  My sessions stand folded, and a folded section draws no card, so a walk that looks for a card there opens
  the section first. The heading is a button whose accessibility value says "Collapsed" or "Expanded"; the
  helper scrolls to it, taps only while it reads "Collapsed" and waits for "Expanded".
  `LilyUITestCase+SystemShare.swift`: `SystemShareMarks`, `systemShare`, `assertTheSystemShareIsUp(_:)` and
  `closeTheSystemShare(tappingAt:)` (below).
  `LilyUITestCase+Filter.swift`: `chooseSport(_:)`, the walk into Explore's filter form that picks one sport's
  bubble and closes the form, shared by the filter walks (it was private to `LilySmokeTests+Filter`).
- **`waitUntilStill(_:timeout:and:)` and `holdsSoon(timeout:_:)` (`LilyUITestCase+Hittability`).**
  `waitUntilStill` answers whether an element's frame is the same a quarter of a second on, wherever it
  stands (on screen or below the fold), with an optional condition that must hold by then;
  `waitUntilHittableAndStill` is now that with the hittability condition and the assertion, and
  `waitUntilTheWeekStands(_:)` is that for a cell of a week that slides in under an arrow's tap. `holdsSoon`
  asks a closure every tenth of a second, for what a predicate cannot read of an element, its frame for one:
  `passRequestSent` uses it to assert that the "Request sent" sheet has grown past half the window
  (`RequestSentIDs.page`; a phone only, a regular width's form sheet has one height).
- **Lesson: a card control's tap room reaches 44 pt around its capsule, so a test that taps "the card" aims
  clear of every control.** A card's button takes a tap room of at least 44 x 44 pt centred on its capsule
  (`CardButtonStyle`, by design: a capsule on a card is lower than a finger). A walk that tapped the card's
  bottom padding to prove "the padding opens the session" pressed the button above it instead and failed. The
  walks now tap the card's top trailing corner, 8 pt in from each edge
  (`card.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0)).withOffset(CGVector(dx: -8, dy: 8))`), which
  is the card's padding and clear of its lines and of every button's room; where the tap room itself is the
  subject, the walk taps just over a capsule on purpose
  (`LilyCoachingTests.testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn`,
  `LilyCoachBookingTests.testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`).
- **Lesson: four chips can fill a line, so "centred" is asserted by symmetry, not by an inset.** The first
  walk for the Coaching pane's centred tool chips asserted that the first chip stood further in than the
  screen margin (`> 17`); on this simulator the four chips fill the line and stand at both margins, which is
  centred too. `LilyCoachingTests.testTheToolChipsStandCentred` groups the chips' frames by line and asserts,
  per line, that the room before the first equals the room after the last within 2 pt. It scrolls the row to
  the middle and waits for it to stand still first: the share chip arrives with the own coach.
- **Lesson: the system's share sheet is recognised by several marks, none of them public.** The sheet's
  elements carry no public identifier, and the one a first walk leaned on (`ActivityListView`) is a private
  name another runtime may not carry. `systemShare` matches any of: the identifiers `ActivityListView` and
  `UIActivityContentView`, or a cell labelled "Copy" or "Add to Reading List" (what the system offers for a
  link whatever is installed; in the sheet each is a cell, which no control of the app's that says the same
  is). The sheet has no Close on every runtime, so `closeTheSystemShare` taps outside it: above the sheet on a
  phone, and at a point the caller names where the sheet is a popover (`LilyIPadTests+Share` taps a bottom
  leading corner clear of both popovers). What these walks cannot show: on the simulator (iOS 26.5) the
  system's `ShareLink` raised the sheet on the first tap too, so they pass with the old control put back; they
  pin that the app's presenter raises the sheet, over a page and over a sheet, on a phone and on an iPad.
- **A hosted suite on a real `UIWindow`: `WindowShareStageTests`.** The unit tests run inside the app
  (hosted), so a suite can stand a window of its own in the host app's scene. `ShareStageStand`
  (`lilyTests/Support/ShareDoubles.swift`) is that window with a root controller, and makes a
  `WindowShareStage` whose sheets are plain controllers (the stage takes `makeSheet` and `frontWindow` for
  this), keeping the sheets asked for and the answers given. The transitions are UIKit's own and run in real
  time, so the suite is `.serialized` and waits on the wall clock: `settleOnScreen(until:)` polls a condition
  every 20 ms for up to ten seconds and fails at the call site, since no number of yields ends a transition.
  Two traps it steps round: the app holds UIKit's animations off until its first frame is out
  (`LaunchAnimations`), and a presentation asked for before that is not on its way, it is there at once, so
  each test waits for `UIView.areAnimationsEnabled` and never switches it; and each test closes its window in
  a `defer` (`stand.close()`), or the next suite's key window is this one. Where there is no scene the stand
  falls back to a bare 390 x 844 window. It is the first suite that presents on screen; a suite that needs a
  real presentation can reuse the stand.
- **Other new support files** (`lilyTests/Support`): `ActivityDoubles`, `CoachVenueSamples`,
  `HeldCoachRepository`, `ShareDoubles` (`FakeShareStage`, `ShareStageStand`, `settleOnScreen`),
  `UntoldChangeSamples`, `WithdrawnRequestSamples`.

## 2026-12-14 (after the judges looked at the captures): what a walk measures of a card's control, a drag that starts clear of text, and a toolbar's image scale

The fix waves after the judges' reports (`VISUAL-FIX-BRIEF.md` in the round's folder) added two UI test files
and eleven unit suites; no UI test class was added, so `UI_SHARDS` is unchanged. Nothing is committed by this
entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **Lesson: a control's accessibility frame is its tap room, not what is drawn.** A card's button is one
  element in the whole of its 44 pt room (`CardButtonStyle`), while its capsule is 32 pt high. A walk that
  compares two capsules' heights, their gap or their distance from the card's edge by `element.frame` measures
  the rooms, not what is drawn. `LilyUITestCase+CardControls.swift` reads the drawn
  control from the label element inside it: `drawnFrame(ofCardControl:)` (renamed `drawnFrame(ofRoomedControl:)` 2026-12-24) (the child whose label is the
  control's, which has the capsule's or the circle's frame) and `tapJustOver(cardControl:by:)` (a tap a given
  distance over the drawn capsule, at its middle: beside the capsule and inside its room). The card walks
  (`LilyCoachingTests+Cards`, `LilyCoachBookingTests+Cards`) measure gaps, one height and the circle's edge
  through the first and press "beside a capsule" through the second.
- **Lesson: a measured drag starts clear of text inputs.** `dragToMiddle` pressed at the screen's middle and
  dragged slowly; on a page of fields the press could rest on a text field, and a rested press on a text field
  is the field's, which UIKit does not hand back to the scroll view: the page never moved, where a finger's
  flick scrolls. The drag now starts at the screen's middle or at the nearest height over or under it where no
  text input stands (`dragStart()`: the frames of every text field, secure field, search field and text view,
  each grown by 12 pt for the field's glass round its text).
- **Lesson: a sheet or popover opened from a toolbar button inherits the toolbar's image scale.** A bar draws
  its glyphs a size up and hands that scale to whatever is presented from inside it, so the same view came out
  with glyphs 27 % larger in a filter form raised from the bar than on a page (the judges measured the sport
  bubbles and the search's magnifier). It is invisible to an identifier-based walk and to a unit test of the
  view alone; a capture of the same component on two screens side by side shows it. The app's answer is
  `presentedFromToolbar()` on what a bar's button presents, and a glyph that must have one size sets its own
  (`design-and-ui.md`, same date). A capture of a component is taken where it is presented from, not only
  where it is easiest to reach.
- **Layout pinned without a simulator walk.** `CardControlLayoutTests` measures real controls through
  `UIHostingController.sizeThatFits` (a capsule is 32 pt, the circle is a square of a capsule's height, at
  `.accessibility5` a mark has a row of its own); `HeldFootLayoutTests` (and, since 2026-12-15, `CardsSettleTests`,
  which runs the whole modifier; see that date) draws a page and records each proposal
  the list under the held column is measured with; `TypeBubbleNameFitTests` measures every sport's name in each
  of the seven languages against the smallest bubble a phone draws. They run with the unit tests, hosted.
- **New walk and helper files.** `lilyUITests/LilySmokeTests+TypeChips.swift`
  (`testTheSportChipsAreOneHeightAtTheLargestTextSize`; it first asserts that the largest text size was
  applied, or the walk proves nothing) and `lilyUITests/LilyUITestCase+CardControls.swift`. Walks that changed
  with the fixes: `LilySmokeTests.testTheFilterLineSaysWhatIsOnAndResets` (the section over the map starts
  16 pt in, and its words open the form there), `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport`
  (the panel `filter-panel` ends above the tab bar), the card walks above.

## 2026-12-15 (the last wave of that round): a film merges frames, a settle run by a hosted test, and what the mock world cannot walk

The round's last fix wave (`LAST-FIX-BRIEF.md` in
`~/.claude/projects/<project>/reviews/2026-12-13-corrections/`) was filmed into `shots/films3/`, each
film with a README of its frames. What it taught about filming and testing is here; what changed in the app is
in `design-and-ui.md`, `events.md`, `profile-and-feedback.md` and `coaches.md`, same date. Nothing is committed
by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **Lesson: a `simctl` film taken under load and under a test's input merges frames; judge a settle by the
  app's own offsets logged beside the film.** `simctl io recordVideo` stores a frame only when the screen
  changed, and it can store fewer than the display drew: several display frames' travel arrive as one stored
  frame, and a smooth settle reads as a landing "in jumps". The week pager's drags were the case: the
  film landed in jumps on two of four drags (stored frames 110 to 112 ms apart) while the scroll view's own
  offsets through the same settles, logged by the app, came 13 to 21 ms apart. The same gesture on the
  landing's intro pager, another scroll view, showed the same in the film. The Mac's load alone did not say
  which settles jumped (takes at a one-minute load of 7.9 and of 176 both jumped on two of four drags), nor
  did a first arrival at a week; what it went with was input the test synthesizes (a film of slides the app started
  itself stored every frame; the same build driven by XCTest a minute later had holes of 113 to 172 ms where
  XCTest's log says "Wait for iris.lily to idle"). So: before a jump in a film is called the app's, log the
  moving view's offsets with their times from inside the app for the same take (a probe, removed after) and
  compare; a step that is in the film and not in the offsets is the recorder's. The takes and their numbers
  are in `shots/films3/T6-weeks-README.txt` and `shots/films3/_experiments-weeks/`. What a hand on a phone
  sees after a lift only a phone can show: to be confirmed there.
- **The same lesson from the other side: a stalled display.** Three films of Discover's type panel, taken
  before the simulator was rebooted, showed a late step of 3 to 4 pt after the panel had opened; a probe in
  the app logged nothing of the app's landing late, and neither opening filmed after the reboot had the step.
  It was the opening spring's own settle, cut by a display that stopped updating in the middle of it, with
  the rest of the travel arriving in one frame (`shots/films3/discover-panel/README.txt`). No app change
  followed. A step seen in one film is filmed again after a reboot before anything is changed for it.
- **A settle run by a hosted test.** `lilyTests/UI/CardsSettleTests.swift` puts a scroll view with
  `cardsSettle(on:over:)` on its column into a `UIWindow` of the test host, changes the list, and records
  every height the column stood at and every reach of the page (`onGeometryChange`): at the page's end at
  least two heights and two reaches lie between the old end and the new (the page glides), mid-page the first
  height is exactly what the page needs, and under `\.motion` reduced there are two heights and two reaches
  (one step). It waits on the screen's clock, three seconds at most per condition, in steps of 10 ms. Until
  now the modifier had no test: deleting its trigger or reading another rectangle failed nothing. It runs
  with the unit tests and needs the hosted app, as `WindowShareStageTests` and `HeldFootLayoutTests` do.
- **What the mock world cannot walk is filmed from a copy of the tree, and said so.** No UI walk taps "Show
  less" on My sessions or on Coaching's "Recent sessions": the mock world holds two sessions per list, fewer
  than a batch (five and three), so the tree never shows "Show more". The films `show-less-past` and
  `show-less-recent` were made from a copy of the tree in which the two batches are 1 and nothing else
  differs; their READMEs say so in the first line. The rule those films show is pinned by `CardsSettleTests`
  and `FootHoldTests`, not by a walk. The Reduce Motion variants (`*-reduce-motion`) were filmed with the
  device's own setting switched on in the Settings app by a walk and read back, then switched off again and
  read back, as their READMEs say.
- **New walks.** `LilyCoachBookingTests.testAClosedFoldLeavesThePageAtItsNewEnd`
  (`lilyUITests/LilyCoachBookingTests+Cards.swift`): the page swiped until its last element moves no further,
  the fold opened and closed where it stands, then opened, dragged on and closed; each time the closed
  heading rests where it stood when the page was first at its end, to a point (`waitUntilStill` before each
  frame is read). `lilyUITests/LilyEventEditTests+TypeSearch.swift` (new file, an extension of
  `LilyEventEditTests`, so it joins that class's shard): `testTheWizardsTypeSearchKeepsTheChosenTypeInSight`
  and the helper `assertTheUnfoldedListsSearchKeepsTheChoiceAsItStands`, which
  `testEditTypePickerSearchesTheFullListAndExpands` calls. `LilyProfileTests.testACoachsActivityAlsoListsTheSessionsTheyGave`
  now reads the page a given lesson's row opens. New unit suites of the wave: `ActiveFilterLeaveTests`,
  `CardsSettleTests`, `MySessionsCancelQuestionTests`, `SessionPageCancelQuestionTests`,
  `CoreLocationGeocoderRequestTests` (`folder-layout.md`, same date).

- **The gate of the corrections of 2026-12-13 to 15 (the owner's thirteen points after the coaches round), run
  2026-12-15 on the final tree, nothing committed yet.** `./scripts/ci.sh lint` OK; build for testing with no
  warning of the app's own; **5,242 unit tests in 724 suites**; `./scripts/ci.sh release-build` OK. UI, from the
  products of that build, on three phone simulators and the iPad at once: shard 5 (profile, coaching, coaches,
  booking, review) 89/89; shard 4 (smoke, groups, settings) 50/50; shard 1 (chat, discover, people) 32/32;
  shard 2 (tournaments, sign-in, state) 36/37 and shard 3 (event edit, roster, language, group chat) 25/26, each
  one `Timed out while synthesizing event` on a tap of a text field (the simulator's keyboard bring-up, the
  2026-11-02 entry): `LilyTournamentTests` 15/15 and `LilyRosterTests` 4/4 alone right after; `LilyIPadTests`
  13/15 ("the window never turned to landscape": the device, used for unit tests just before, did not rotate),
  15/15 after `simctl shutdown` and `boot` of that device. Laurel on its final tree: `./gradlew cleanTest build`
  3,365 tests; rose: `npm run build`, `npm test` 439 tests in 34 suites, 23 snapshots. Looked at: three captures
  (`shots/`, `shots/final/`, the waves' `stills2`, `films2`, `films3`) judged by separate agents
  (`judge-report-{1,2,3}.md`, `judge2-report-{1,2,3}.md` with their "Last wave" sections), all under
  `~/.claude/projects/<project>/reviews/2026-12-13-corrections/`. Simulator only (iOS 26.5): nothing of
  this round has been seen on a phone, and the share button's lost tap never showed on a simulator at all.
- **Lessons of that gate (2026-12-15).** Four simulators running UI tests while agents build raise the load
  average past 30: a typed letter is dropped (`"…RunnersLnk"`), a tap on a text field stalls in the keyboard's
  bring-up, a film merges frames. Each such failure passed alone; none repeated in the same test. An expired
  credential and a network drop each ended every running agent at once: all were resumed by message with "look
  at the tree first", and none had left a scratch file or a recorder behind. Agents that share one working tree
  need their own derived data and simulator each, and the rule "a compile error in a file that is not yours is
  another agent's edit in flight" held up; a mutation run (a guard removed for four minutes to prove a test
  fails) showed up as 20 failures in another agent's whole-target run, so such runs belong in a copy of the tree.

## 2026-12-16 (the improvements round): the simulator service lost again, a whole-class run that picks up scratch tests, and the round's suites and walks

The round after the committed corrections (`2571a60`): the session folds that grow open and the request's
sheet that leaves over My sessions (`design-and-ui.md`, `shell-and-navigation.md` and `coaches.md`, that
round's entries). Its folder is `~/.claude/projects/<project>/reviews/2026-12-15-improvements/`.
Nothing is committed by this entry. Verification: the round's gate of 2026-12-16, recorded in `build-test-and-simulator.md`

- **CoreSimulatorService was lost again (2026-12-16, 03:53).** `xcodebuild` and, this time, `simctl` too lost
  the simulator service, with launchd's "missing root" as on 2026-12-12, after about 70 hours of uptime with
  four simulators booted and many builds. Only a reboot helps, and the standing rule holds meanwhile: the
  service is never touched with `launchctl` or `pkill` (`AGENTS.md`). What still works is the compile check
  with no device, `xcodebuild build-for-testing -destination 'generic/platform=iOS Simulator'` (the recipe
  of 2026-12-12 above), and `ci.sh lint`. Nothing can be run, filmed or captured until the reboot, so the
  round's numbers after that moment are owed.
- **Lesson: a whole-class UI run from a shared tree picks up another agent's scratch tests.** A scratch walk
  left in `lilyUITests/` is built into the runner of everyone who builds that tree, and a run of a whole
  class ran another agent's scratch tests with its own. While scratch files are in the tree,
  run by explicit test names (`-only-testing:lilyUITests/<Class>/<test>`, one per test), and confirm the
  `Test Case '...' passed` lines as ever. The films of this round were made the other way round: from a copy
  of the committed tree with the round's files laid over it, the film walk living in the copy alone (each
  README says so in its first lines).
- **Lesson: a scratch test that switches Reduce Motion in Settings leaves it on.** The setting is the
  device's, not the app's, and outlives the run: the next run on that simulator starts with it on. A walk
  that switches it on switches it off again and reads it back,
  as the Reduce Motion films' walks do, and a simulator handed on after such a walk is checked first.
- **Lesson: a walk that asserts only where a flow ends passes with the change removed.** The walks through
  "Request sent" asserted that Done ends on My sessions, which the committed build did too, by cutting
  there. `passRequestSent` and `passPackRequestSent` now assert what only a landing under the sheet gives
  (`assertMySessionsStandsUnderTheSheet(leaving:)`, `lilyUITests/LilyUITestCase+RequestSent.swift`): before
  Done is tapped the Coaches root stands behind the sheet with My sessions showing and the page the request
  was made on is gone from the stack, while Done still exists; after it the request's card is hittable with
  no scroll.
- **Hosted suites of the round** (they draw in a `UIWindow` of the test host and run with the unit tests).
  `FoldedSessionsSectionTests` (`lilyTests/Coaches`) records every height a folding section stood at, in
  hundredths of a point, and pins that a fold changes the section's room in one step and that two quick
  changes leave it folded; `SessionsLandingRevealTests` records where a section's top stood in the scroll
  view's room and each "shown"; `RequestSheetPresenterTests` counts the body runs of the view a sheet hangs
  from (`Recorded<Void>.record()`, new in `lilyTests/Support/Recorded.swift`) while a host raises and lowers
  it. `FrameAfterTests` (`lilyTests/UI`) waits on the screen's clock for a frame, two seconds at most.
- **Suites that need no screen.** `RequestSheetHostTests` (nine), `PackSheetHostTests` (eleven) and
  `RequestSheetYieldTests` (six) drive the hosts with a held sleep for the sheet's growth and a held frame,
  through `CoachScheduleHarness` and `PlayerPackDoubles`; `SentRequestTests` (two);
  `AppNavigationRequestSheetTests` (`lilyTests/Navigation`, five). Changed with the round:
  `AppDependenciesRequestSentTests`, `AppDependenciesPlayerPackTests`, `CoachScheduleLandingTests`,
  `CoachScheduleRequestTests`, `CoachSchedulePackTests`, `CoachRequestCountTests`, `OfferChangedTests`,
  `PackRequestViewModelTests`, `PackRequestRepeatTests`, `MySessionsFoldTests`
  (`theColumnIsToldWhichFoldedCardsAreDrawn`) and `ListFoldTests` (`twoTapsInARowEndWhereTwoTapsAlwaysEnd`).
- **Walks.** No new walk file and no new class, so no shard changed. `lilyUITests/LilyUITestCase+RequestSent.swift`
  and `LilyCoachesTests+Packs.swift` changed as above. Not walked: a second tap on a moving heading
  (XCUITest waits for the motion before a tap of its own; the hosted test pins what two changes 100 ms
  apart leave), a Done or a swipe inside the 0.7 s after the answer (filmed, `films/request-sent-done-early`;
  pinned by the hosts' suites), and a notice tapped while a request's sheet stands (pinned through the root
  by `AppDependenciesRequestSentTests` and `AppDependenciesPlayerPackTests`).

- **The gate of the improvements of 2026-12-15/16 (the session folds that grow open; the request's sheet leaving
  over My sessions), run 2026-12-16 after the reboot, on the final tree, nothing committed yet.**
  `./scripts/ci.sh lint` OK; build for testing with no warning of the app's own; **5,290 unit tests in 733
  suites**; `./scripts/ci.sh release-build` OK. UI from that build: profile, coaching, coaches, booking, review
  88/89, the one failure a pinned rule this round changed on purpose (below), then `LilyCoachBookingTests` 30/30;
  smoke, groups, settings, chat 75/75; `LilyIPadTests` 15/15. Films and their judging:
  `~/.claude/projects/<project>/reviews/2026-12-15-improvements/` (`films/`, `judge-folds.md`,
  `judge-request-sheet.md`, `review-request-sheet.md`). Simulator only.
- **A pinned landing rule re-pinned (2026-12-16).** `LilyCoachBookingTests.testARequestedSessionWaitsForApprovalAndCanBeWithdrawn`
  asserted since the first coaches commit that a request sent lands on the root "as it stood when the tab first
  opened" (the picker at its resting top). A landing made for a request now shows that request (the page scrolled
  to its section under the sheet), so on the mock world, where "To answer" and "My packs" stand above "Waiting for
  approval", the picker leaves the screen. `assertTheRootRestsOnMySessions` now asserts what the rule was for:
  My sessions showing, the request's section in the page's visible room or the page at its own top when all
  fits, never where Find was left, and the tab bar whole. The fixer's own runs had covered only the two "sent"
  walks before the simulator service was lost: a whole-class run on the final tree is what found it.

## 2026-12-18 (the fix wave before `staging` was merged into `main`): nine phone shards, two coach classes split, and what the wave's tests taught

The max review of everything `main` lacked found fifteen things to fix before the merge; this entry is the
build and test side of that wave. Its folder is
`~/.claude/projects/<project>/reviews/2026-12-16-max-review/` (`MERGE-FIX-BRIEF.md`, `STATE.md`, the
two second-look reviews, `gate/`). Nothing is committed by this entry. Verification:
the merge gate of 2026-12-18.

- **Why the shards were regrouped.** The merge gate on `5db53a9` timed every UI class on a Mac: shard 5
  (profile and the four coach classes) held 89 walks and took 68 minutes, with `LilyCoachingTests` alone at
  29.4 and `LilyCoachBookingTests` at 21.9. A shard is meant to carry about 18 Mac minutes; the runner is two
  to three times slower and its job ends at 60 minutes, so that shard would have been cancelled on CI. Per
  class, Mac minutes of that gate: Coaching 29.4, CoachBooking 21.9, Chat 14.9, Smoke 13.1, Tournament 10.8,
  EventEdit 8.5, SignIn 7.1, Coaches 7.1, Groups 6.9, Profile 6.8, iPad 6.6, GroupChat 5.8, Settings 3.6,
  Roster 2.9, CoachReview 2.9, People 2.0, Discover 1.7, State 1.2, Language 0.5.
- **Two classes split, because a shard is whole classes.** `LilyCoachSetupTests` took from `LilyCoachingTests`
  what a coach sets up (becoming a coach, hours, offers and packs, sports, venue, share; the files
  `+Becoming`, `+Packs`, `+Share`, `+Sports`, `+SystemShare`, `+Venue` moved with it), and `LilyCoachingTests`
  keeps the Coaching pane's requests and sessions. `LilyCoachSessionsTests` took from `LilyCoachBookingTests`
  the player's sessions (My sessions, a session's own page, the cards a session leaves; `+Cards`,
  `+ChatCards`, `+MeetingPoint`, `+NewTime`, `+NewTimeTold`, `+Notes`, `+Session`, `+ToAnswer`), and
  `LilyCoachBookingTests` keeps booking one. What both halves of a pair need moved to the base:
  `LilyUITestCase+MySessions.swift` (new: `openMySessions()`, `session(with:in:)`, `calledOffSession(with:)`)
  and `LilyUITestCase+CoachPanes.swift`. The four classes hold 16, 15, 16 and 14 walks (Coaching, Setup,
  Sessions, Booking); on a Mac the two new ones took 15.8 minutes (Setup) and 10.4 (Sessions). The rule, now
  in `scripts/ci.sh`'s comment: a class that outgrows about 16 Mac minutes is split in two.
- **Nine phone shards.** `UI_SHARDS`: 1 `LilyChatTests LilyPeopleTests`; 2 `LilyTournamentTests
  LilyGroupChatTests`; 3 `LilyEventEditTests LilySignInTests LilyLanguageTests`; 4 `LilySmokeTests
  LilySettingsTests`; 5 `LilyGroupsTests LilyProfileTests LilyCoachReviewTests`; 6 `LilyCoachSetupTests`;
  7 `LilyCoachingTests LilyDiscoverTests`; 8 `LilyCoachSessionsTests LilyCoachesTests`; 9
  `LilyCoachBookingTests LilyRosterTests LilyStateTests`. By the minutes above each carries between about 15
  and 17.5 (the remainders of the two split classes by subtraction, not measured on their own). The
  workflow's matrix is `shard: [1, 2, 3, 4, 5, 6, 7, 8, 9, ipad]`, `ui-shard` takes `1..9`, and `ci.sh lint`
  (`check_ui_shards`) still holds every class to exactly one shard and the matrix to every shard. The
  workflow's comment now says what happens otherwise: a shard that outgrows the job's limit is cancelled, so
  the array is regrouped, or a class split, before one does. `scripts/EGM.md` and `AGENTS.md`'s `ui-shard`
  line say nine. The nine shards have not run on the GitHub runner yet.
- **Lesson: SwiftUI runs no `onChange` for a page under a pushed page.** A session's page listened to the
  scene's phase to learn that the app had been away. With a chat pushed over it (Message, leave the app, come
  back, Back) its `onChange` never ran, so the page came back believing its copy fresh. Unit tests that
  called the model's method themselves could not see this. What settled it was a hosted test on a real
  window with a page pushed over the page (`SessionPageReturnHostedTests`), and the fix moved the count to
  the root view (`AppStays`, `countsStays`), where the phase is read for the app's whole life. A wiring in a
  view is pinned by a hosted test or by nothing.
- **A host for the Coaches root.** `lilyTests/Support/CoachesRootHost.swift` puts the mock coach's Coaches
  root on a phone-sized window in the stack the tab builds for it (`coachDestinations`, the stack keyed on
  `coachesStack`, `countsStays`), with a scene phase the test sets (`move(through:)`): a window a test puts up
  is in no scene of the app's own. It takes the root's pane models out of the first root built, by `Mirror`
  (`_coaching`, `_coachingPacks`; a renamed property fails loudly at `#require`). Its limits: the stack is
  rebuilt by hand, so a change to `CoachesTab`'s wiring is not followed by itself; a landing that replaces
  the stack leaves the host's models off screen; and `comes(within:)` waits on the wall clock, three seconds
  for each condition that must not come. Suites over it: `SessionPageReturnHostedTests`,
  `CoachesRootReturnHostedTests`, `CoachingPaneQuestionsHostedTests`.
- **The root's stay counting is pinned on the root itself.** The hosts above move the stays themselves or
  wear `countsStays` on a stack of their own, so none of them would notice the line gone from
  `AppRootView`, the one line every screen that holds a copy against a stay depends on.
  `AppRootStaysHostedTests` (`lilyTests/App`) puts the whole `AppRootView` on a window, on the mock world
  (`makeMockDependencies`, the aurora frozen), under a scene phase the test overrides
  (`.environment(\.scenePhase, …)` over `CoachesRootHost.Phase`) and moves it one step at a time:
  `.inactive` to `.active` counts nothing, `.inactive` to `.background` counts one stay, the return and a
  flicker after it nothing, the next background a second. It fails with the root's `.countsStays` line
  removed.
- **A language for one test's task.** `AppLocale.scoped` is a `@TaskLocal` context read before the
  process's, so a test reads the app's own copy functions in Polish or Russian while the suites beside it
  read English (`PackPluralCatalogTests`, `SessionAwaitedCatalogTests`). It replaces a look-up in a bundle of
  the test's own with keys the test spelled, which pinned the catalog and not the key the app builds
  (`localization.md`, same date).
- **Tests that passed for the wrong reason, re-pinned.** A carousel's tile "filtered out" that only stood
  beyond the lazy row's edge (`LilySmokeTests+Filter.swift` now swipes the carousel to its end, before and
  after). The two approve buttons of the invitation, whose actions could be swapped with every test green:
  `LilyCoachingTests+ApproveInvite.swift` now opens the conversation and reads that "Approve and send" left
  the coach's words there and "Approve without a message" left none. A catalog test that spelled its own
  keys (above).
- **Held answers, and a place that moves.** The suites of the navigation fix hold a request
  (`holdsRequests`, `holdsFetches`), end the session or move the shell, then release and compare the shell
  before and after (`AwaitedAnswerCallerTests`, `CoachesAwaitedPlaceTests`, `SystemRowTapPlaceTests`). They
  build the app's own keeper through `ShellPlaceKeeper.init(over:identity:logger:)`
  (`lilyTests/Support/PlaceDoubles.swift`), never a fake: the rule under test is the keeper's.
- **New suites and walks.** Unit: `ShellPlaceKeeperTests`, `AwaitedAnswerCallerTests` (`lilyTests/Navigation`),
  `AppDependenciesOpenedLinkTests`, `PushTapAtLaunchTests`, `HomeLoadsTests`, `SystemRowTapPlaceTests`,
  `RoomMessageSenderReadMarkerTests`, `SessionAwaitedCatalogTests`, and the coaches' suites listed in
  `coaches.md` and `folder-layout.md`, same date. UI: `LilySmokeTests.testThePanelKeepsItsGameWhenTheFilterIsLifted`
  (`lilyUITests/LilySmokeTests+MapPagesFilter.swift`). Each behaviour change came with a test that fails
  without it, run with the change removed in a copy of the tree under `/tmp`, never by breaking the shared
  tree.
- **The gate while docs are written.** The gate's script (`gate/gate.sh` in the round's folder) stamps its
  first and last line with a fingerprint of everything but the docs, so notes and contracts can be written
  while it runs and the commit is the gated tree only if the fingerprint still matches. It reads the shards
  from `scripts/ci.sh`.
- **Lesson: nothing else builds while UI shards run (2026-12-18).** The merge gate's first run that day
  passed lint, the build, the unit tests and the release build, and was stopped in its UI stage: three
  other builds ran beside it. The Mac's load average passed 300 and every UI lane failed on accessibility
  timeouts (`kAXErrorServerNotFound`, "Timed out while evaluating UI query"); a hosted unit test timed out
  under the same load (those wait on the wall clock). None of it said anything about the tree. The rule:
  a gate's UI stage runs alone, on its own simulators, and whatever else needs a build waits for it or goes
  first. A lane full of accessibility timeouts is read as load before it is read as a failure.
- **Lesson: a gate's script and results live in the reviews folder (2026-12-18).** `/tmp` is emptied by a
  reboot, and a reboot is what a broken simulator service asks for: a gate kept there loses its script, its
  logs and its summary in the middle of a round. This round's are in `gate/` of its folder under
  `~/.claude/projects/<project>/reviews/` (`gate.sh`, the stage logs, `summary.txt`). A throwaway
  copy of the tree for proving that a test fails without its fix may still stand under `/tmp`: losing it
  costs a copy.
- **The merge gate's numbers (2026-12-18, run alone, 18:04 to 19:06).** Lint OK; the test build with no app
  warning; 5,445 unit tests in 760 suites; the release build; the nine phone shards on three simulators, in
  Mac minutes and tests: 1 16 (29), 2 16 (24), 3 16 (30), 4 18 (38), 5 17 (27), 6 15 (15), 7 16 (19), 8 17
  (30), 9 16 (23), 235 walks in all; the iPad's 15 in 7 minutes. The minutes are with three lanes side by
  side, so a shard alone is shorter; none has run on the GitHub runner yet.

## 2026-12-23: the unit tests' host stands empty (review finding LT2-13), and the simulator service lost a fourth time

**What was wrong.** `lilyTests` is hosted: the tests run inside `lily.app` (`TEST_HOST`), and nothing in the app
knew it was a host. `LilyApp` built the real composition root, `AppRootView` restored the session and ran
`ShellSync`, all beside the suites in the same process. The local scheme hands the Run action's arguments to the
Test action (Xcode's default, `shouldUseLaunchSchemeArgsEnv`), and on this Mac those are `-api-base-url
https://api.iskra.red`, so every `ci.sh unit`, `build-and-unit` and `all` here talked to production: the unit logs
of 2026-12-20 and 2026-12-22 show, before the first suite, `[network] API base URL overridden:
https://api.iskra.red`, the cached mock session dropped by the real pool, `DELETE /api/me/devices/<token> failed
with status 401` and three lists read (on the 20th `Discover loaded 7 groups`, `Loaded 2 tournaments`, `Loaded 21
events`). The override line is in 21 logs of unit runs under `build/results/`, the oldest of 2026-11-19. On CI
the autocreated scheme has no argument, so the host there presumably called `http://localhost:8080` and failed
quietly (no runner log was read).

**What the host does now.** In a process XCTest loaded a test bundle into, `LilyApp` builds no `AppDependencies`
and its one window shows a clear view. The mark is `XCTestConfigurationFilePath` in the environment
(`AppConfig.TestHost.isHosting()`, `lily/Config/AppConfig+TestHost.swift`), which XCTest sets in the host of a
unit-test bundle and nowhere else: the app a UI test launches is given what the `.xctestrun` lists under
`UITargetAppEnvironmentVariables` (the build paths, `XCODE_SCHEME_NAME`, `XCODE_TEST_PLAN_NAME`) and what the
test passes itself, and the mark is not among them, so it builds its root as before. It is judged in every configuration: outside a test run nothing sets the variable (changed 2026-12-24: in debug builds alone; a release build has no such branch, see the entry of that date at the end). What stays as
it was for the hosted suites: the scene is still a `WindowGroup`, so `UIApplication.shared.connectedScenes` holds
the `UIWindowScene` they stand their windows in (`ShareStageStand`, `CoachesRootHost`, `AppRootStaysHostedTests`,
`CardsSettleTests` and the others), and UIKit's animations, frozen by the delegate at launch, come back after the
placeholder's first frame as they did after the root's. What is gone from the host: the session restore, every
load, Amplify, the aurora's 30 fps redraw under the suites, and the host's own `AppLocale.set` (the process-wide
locale stays at the system's until a suite builds a root, which sets it as before). The local scheme is untouched
and may keep its argument: an empty host reads no argument.

**The test.** `lilyTests/App/LilyAppHostTests`: `theTestHostBuildsNoCompositionRoot` reads the mark from the
process's own environment and asserts that a `LilyApp` made there holds no root (it fails if the property goes
back to an unconditional `makeDefault()`); `aProcessHostsTheTestsOnlyUnderXCTestsMark` pins the rule both ways on
given environments. The other direction on the real app, a process without the mark building its root, is every
UI test's launch.

**What to grep after a unit run.** `grep -c "API base URL overridden" build/results/unit-tests.log` must print 0,
and no `[network]`, `[auth] Cached session` or `Loaded N events` line may stand before the first suite. Lines of
those categories later in the log are the suites' own roots over mocks (`makeMockDependencies` logs through
`OSLogLogger`).

**Not run when written (run the same day after the reboot: the last paragraph of this section).** The simulator service was lost again before the first run (2026-12-23 08:58, the Mac up 2 days
17 hours): `xcrun simctl list` answers "CoreSimulatorService connection became invalid" inside and outside the
command sandbox, launchd logs a libxpc assertion and then `failed lookup: name =
com.apple.CoreSimulator.CoreSimulatorService ... error = 3`, with XPC bundles `tainted with reason "missing
root"`, the state of 2026-12-12, 12-16 and 12-20. The service's process is still listed and simulator processes
still run; no new connection reaches it. Only a reboot clears it; the service was not touched. Checked without a
simulator: `./scripts/ci.sh lint` passes, and `xcodebuild build-for-testing -destination 'generic/platform=iOS
Simulator' -IDEBuildingContinueBuildingAfterErrors=YES` compiled the three targets (the recipe of 2026-12-12;
its one error is the asset catalog's "No available simulator runtimes", its warnings the three `init(frame:)`
deprecations in `lilyTests` that every test build prints, none under `lily/lily/`). So the change compiles and
lints; the unit run, the grep above and one UI launch (the landing test, to see the app a UI test starts still
builds its root) are owed after the reboot (all three done 2026-12-23, below).

**A unit test that imports a package the test target does not link (2026-12-23, the password reset's step; review
findings LG1-07 and LT1-02).** `lilyTests/Auth/AmplifyErrorMappingTests.swift` is the first test file that says
`import Amplify` and `import AWSCognitoAuthPlugin`. `lilyTests` has no package product of its own
(`packageProductDependencies` is empty for it in the project file) and needs none: the packages' `.swiftmodule`s
stand in the build products folder beside the app, so the import compiles, and the bundle is linked against the
app it is hosted in (`lily.debug.dylib` in a Debug build), which carries Amplify's symbols because the app links
the packages statically and exports them. Checked with the simulator service still down, by the compile check
with no device (the recipe of 2026-12-12): the test bundle links for arm64 and x86_64; `nm -u` on the linked
bundle leaves `Amplify.AuthError`'s and `AWSCognitoAuthError`'s metadata and `AuthCodeDeliveryDetails.init` to
its host, and `nm -gU` on `lily.debug.dylib` shows each of them exported
(`~/.claude/projects/<project>/reviews/2026-12-22-deep-review/fix/y2-proofs/
compile-check-errors-and-warnings.txt`). What that does not show is the bundle loading them at run time, and
whether CI's archived products behave the same: the first unit run after the reboot, and the next CI run, do
(the unit run did, 2026-12-23: `AmplifyErrorMappingTests` loaded and passed in the hosted run; CI's is still to come).
If either refuses, the fallback is in LT1-02's entry: read Amplify's errors into a neutral value in
`AmplifyCognitoClient.swift` and test the table over that. The step's other checks were the same two as Y1's:
`./scripts/ci.sh lint` passes, and the compile check's one error is the asset catalog's, with no warning under
`lily/lily/` and none from a file of the step; its 81 new test functions are **not run** (run and green
2026-12-23 after the reboot, below).

**Eight more sign-in walks, unrun when written (27 of 27 green after the reboot, below), and two walks that no longer read "half" from the sign-in form (2026-12-23, the
password reset's screens; the why in `auth-and-backend.md`, same date).** `LilySignInTests` holds 27 tests where
it held 19: five in `LilySignInTests+Reset.swift`, three in `LilySignInTests+ExistingAccount.swift` (deleted
2026-12-24 with the claim path; `LilySignInTests+TakenAddress.swift` holds two), every one
`@objc` as a test in an extension must be. (Wrong, corrected 2026-12-26: a test in an extension is found without it; the section of that date below.) The class stays in its shard (`LilyEventEditTests LilySignInTests
LilyLanguageTests`); the eight launch the app once or twice each and wait on a mock that answers in 0.9 s per
call, so the shard's time grows and is owed a measurement on a Mac and on the runner before the next merge to
`main`. Two of the older walks changed with the form: the sign-in step carries a second text action and by
arithmetic no longer fits the half sheet in English, so `testTheEmailFormKeepsTheTitleWhereTheSheetHadIt`
compares the titles by their distance from the bar's button, and `testTheSignUpFormRestsWhereAllOfItShows` reads
the half sheet's row from the options' Close before the push. One more leans on a margin that shrank:
`testTheSheetGrowsOnceForTheKeyboardAndStaysThroughTheFocusChanges` asks the title to rise more than 250 pt
from rest to the large detent; by the detents measured on the iPhone 17 Pro on 2026-12-05 (778 pt whole, 435.67
half) that rise was 342 pt and should be 281 pt now. Lessons kept for
whoever writes the next walk on this form: a popup is found by its title through `labelled(_:)` and, held by
`-hold-popups`, is replaced by the next refusal, so two refusals in a row need no dismissal; the popup covers
the sheet's bar while it is held, so a walk that needs Back after a refusal does not hold it; the code's
boxes answer to `replaceText(in:with:)` (their value is the digits). Checked without a simulator, as the two
entries above: `./scripts/ci.sh lint` passes and the compile check with no device compiled and linked the three
targets, its one error the asset catalog's. **Not one of the walks has run**, the two changed ones included
(all 27 ran and passed 2026-12-23 after the reboot, the next paragraph).

**The runs after the reboot (2026-12-23, 11:39 to 13:10, the tree of the three entries above, nothing committed).**
The owner rebooted the Mac and the four simulators came back (`p2-a`, `p2-b`, `p2-c`, `p2-ipad`, iOS 26.5).
Everything ran on `p2-a` through `XCODEBUILD_DESTINATION="platform=iOS Simulator,id=<udid>"` (`ci.sh` looks for a
device whose name starts with "iPhone", and this Mac's are named `p2-*`), in the foreground under `caffeinate
-dims`, while another agent's Gradle builds kept the load between 4 and 20 (each UI run waited for a one-minute
load of 6 or less).
`./scripts/ci.sh lint`: OK. `./scripts/ci.sh unit`: **5,778 tests in 800 suites passed** (204.5 s, with the load
near 100 as it ran), the number the three steps expected, at the first run with nothing changed. No warning
under `lily/lily/`; the three under `lilyTests` are the `init(frame:)` deprecations of `ShareDoubles.swift` and
`TabBarFadeTests.swift` that the gate of 2026-12-22 printed too.
The host stands empty (LT2-13): `grep -c "API base URL overridden" build/results/unit-tests.log` prints 0; before
the first suite (`Test run started`, line 27,377 of the log) there is no `[network]`, `[auth]`, `[groups]`,
`[events]` or `[tournaments]` line, and the host app wrote two lines in all, both the system's (`[General] Failed
to send CA Event for app launch measurements`); in the whole log no `failed with status 401` and no
`localhost:8080`, and the 77 lines that name `api.iskra.red` are arguments of the link-parsing suites.
`theTestHostBuildsNoCompositionRoot` passed, so XCTest does set `XCTestConfigurationFilePath` in the host under
Xcode 26.6, and `AmplifyErrorMappingTests` loaded Amplify's symbols from the host at run time.
The other direction: `LilySmokeTests.testPrimaryActionReachesExploreFeed` passed (10.9 s), so the app a UI test
launches builds its root.
`LilySignInTests`: **27 of 27 passed** in 636.9 s at the first run, the eight new walks and the two changed ones
among them, nothing changed for it; and the three other walks that drive the same form passed
(`LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet`,
`LilyPremiumTests.testSubscribingOnTheWelcomeOfferEndsWithItsWelcome` and
`testARegistrationIsFollowedByTheWelcomeOfferOnce`). The class took 418 s for its 19 tests on 2026-12-08 and 7.1 minutes in the
gate of 2026-12-18; at 10.6 minutes its shard (`LilyEventEditTests LilySignInTests LilyLanguageTests`, 16 Mac
minutes on 2026-12-18) stands near 19.5, over the 18 the rule names: **owed before the next merge to `main`**,
a regrouping from a gate that times every class. (Regrouped 2026-12-24, the section of that date: the class
at 11.7 minutes, shard 3 `LilySignInTests LilyGroupChatTests`; a gate that times every class is still owed.)
Logs under `build/results/`: `y3v-lint.log`, `y3v-unit.log` and `y3v-unit-tests.log` (the whole unit log),
`y3v-ui-smoke.log`, `y3v-ui-signin-1.log`, `y3v-ui-other-forms.log`, `y3v-shots-<variant>.log`, `y3v-film-*.log`,
`y3v-ui-after-delete.log`.

**Lessons of those runs (2026-12-23).**
- **A foreground command is moved to the background after three minutes by the agent's shell**, whatever
  timeout it was given, and goes on running; a second command started meanwhile would be a second `xcodebuild`
  on the device. Wait for it (`pgrep -f` on its script in a short loop) before anything else that builds.
- **The accessibility tree answers where a sheet will stand, not where it is.** A walk that read the title's row
  every 230 ms through the push of the email form got the end value at the first read
  (`fix/y3-shots/film/push-samples.txt` under `~/.claude/projects/<project>/reviews/2026-12-22-deep-review/`):
  frames read through XCUITest give a move's distance and say nothing of how it was travelled. The sampling
  walks of `LilySignInTests` (`sampleTitleRows`) catch a sheet that rests somewhere else for a while, not a step.
- **A sheet's travel is read from the film by a column of pixels.** `fix/y3v-proofs/sheet-top.py` in that folder
  takes a 6 px column 19 to 21 pt in from the left edge of every stored frame of a move (`ffmpeg select=between(n,
  a, b), crop, format=gray` to raw bytes, no numpy needed) and finds the first row from the top where twelve
  pixels in a row are brighter than the dimmed screen behind the sheet: the sheet's top edge to a third of a
  point, a line per change. It is what showed the step in the sign-in sheet (`auth-and-backend.md`, same date):
  consecutive stored frames 6 to 7 ms apart with the edge 59 pt apart, which no strip of frames a tenth of a
  second apart can tell from a fast glide.
- **`fps=10` on a `simctl` recording lost the film's last third.** The recording's clock jumped backwards once
  (the note of 2026-10-22), and the `fps` filter then dropped every frame after the jump: the strip ended on
  the home screen while the walk had fifteen more seconds. Cut by stored frame: `select='eq(n\,a)+eq(n\,b)'`
  with `-fps_mode passthrough`, the frames chosen a tenth of a second apart from a list of each stored frame's
  time made monotone across the jump (`fix/y3v-proofs/film-frames.py`, `cut-film.py`).
- **A capture walk that measures as it shoots.** The throwaway walk wrote the frames of the form's elements and
  the keyboard beside each shot (`measurements.txt` per variant). It is how "Back to sign in" was found at the
  keyboard's edge without anyone reading a picture. The keyboard element's frame leaves its Passwords bar out:
  the bar is drawn about 42 pt above the frame's top, so an element can be "above the keyboard" by its frame
  and behind the bar on the screen (the sign-in step's "New here? Create an account", `auth-and-backend.md`).
- The throwaway walk was deleted, `ci.sh lint` passed again, `p2-a` was shut down and booted, and a run naming
  the three deleted tests beside two real ones executed the two alone; the built UI bundle no longer holds
  their names (`strings ... | grep -c testShootTheResetSteps` prints 0).

**The runs of the reset's rework (2026-12-23, 16:40 to 18:15, the tree of the entries above plus the owner's
decision on "Forgot password?" and the `EVENT_LIMIT` refusal; nothing committed).** What changed is in
`auth-and-backend.md` ("The owner's decision") and `events.md`, same date.
`./scripts/ci.sh lint`: OK (after one failure: `ErrorMessageMapper.message(for:)` stood at 41 lines with the
new case; it is at the limit of 40 now). `./scripts/ci.sh unit` on `p2-a`: **5,789 tests in 802 suites passed**
(203.8 s), no warning under `lily/`; the first run failed one test, the count of the backend's codes
(`BackendErrorCodeTests`, 97 to 98), and the last one followed the only later change, the width
`PasswordRuleRowTests` lays the rule's line out in (327 pt, the column of a phone 375 pt wide).
UI on `p2-a`, each run one `xcodebuild test` started by a script that waits for a load of 6 or less: the whole
`LilySignInTests`, **28 of 28 passed** in 649.9 s (the eight walks of the reset, the new
`testForgotPasswordStandsOnTheRulesLineAndATapUnderItsWordsIsItsOwn`, and
`testTheEmailFormKeepsTheTitleWhereTheSheetHadIt` and `testTheSignUpFormRestsWhereAllOfItShows` as they are at
`0e042bd`); eleven walks of the other ways through the email form and through creating an event, **11 of 11
passed** in 596.3 s (`LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet`, the two
`LilyPremiumTests` walks named above, `LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`,
`LilyEventEditTests.testHostEditsTheirGameFromTheDetail`,
`testCreatingAGameThatNeedsAtLeastSoManyCountsTowardsTheNumber` and
`testCreatingAGameForAnyNumberShowsTheCountAlone`,
`LilyGroupsTests.testGroupEventCreatedFromGroupShowsBadgeOnExplore` and
`testCreatingAnEventInsideAGroupSkipsTheGroupStep`, and the two walks of a card's tap room,
`LilyCoachingTests.testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn` and
`LilyCoachSessionsTests.testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`, because
the room is a shared view now). No walk reaches `EVENT_LIMIT`: the mock world has no account with thirty
games ahead; the refusal is pinned by unit tests. The capture walk ran in the five variants (the largest
size twice, the lesson below), the film walk and the sampling walk once each; the file was deleted, lint passed again, `p2-a` was shut down and booted, and a run naming the three deleted
tests beside four real ones executed the four. At 10.8 minutes `LilySignInTests` leaves its shard where the
paragraph above put it: over 18 minutes, the regrouping still owed before the next merge to `main`.
Logs under `build/results/`: `y3f-lint-1.log`, `y3f-lint-final.log`, `y3f-unit-1.log` to `y3f-unit-3.log`,
`y3f-ui-signin-1.log`, `y3f-ui-signin-class.log`, `y3f-ui-others.log`, `y3f-shots-<variant>.log`,
`y3f-film-push-and-reset.log`, `y3f-shots-film.log`, `y3f-ui-after-delete.log`.

**Lessons of those runs (2026-12-23).**
- **A tap on an element the keyboard covers types a key.** At the largest type size the reset step's submit
  stood under the keyboard; XCUITest tapped its frame's middle, the keyboard took the tap, and the walk went on
  without the popup it was there to shoot (the shot was the previous one again). A walk that taps a control on
  a page with the keyboard up first drags the page until the control stands over the keyboard's frame, with
  room for the bar over the keys (the capture walk's `tapOverTheKeyboard`, 50 pt).
- **A button with a tap room reports the room.** `XCUIElement.frame` of a control drawn by `ControlTapRoom`
  (a card's capsule, the text action on the password's rule line) is the 44 pt room, not the words or the
  capsule; the drawn label is read with `drawnFrame(ofCardControl:)` (renamed `drawnFrame(ofRoomedControl:)` 2026-12-24). A walk that proves the room taps a
  coordinate inside the room and outside the label (10 pt under the words) and waits for the action's effect.
- **"Moves nothing" is a number from the film.** The accessibility frames were equal before and after the push
  in the first capture too, with a 59 pt step between them; what shows a sheet that stands still is the row of
  its top edge in every stored frame (`sheet-top.py`, the lesson above): 424.3 pt throughout, 3.3 pt off it at
  most while a control is held. That lift is the system's (it is in both films, on the Email button and on the
  back button alike), so a threshold for "no step" has to sit over it.
- **The resting half sheet is drawn at 0.96, not laid out narrower.** Frames read at rest are 0.96 of the
  layout's (a 354 pt column reads 340 pt wide, a 15.6 pt line 15.0 pt). A hosted layout test of something in
  that sheet takes the window's width less the column's padding, not the drawn width.

**The runs of the backend's window, the failed bubble's second upload and the `EVENT_LIMIT` sentence (2026-12-23,
18:40 to 19:45, on the tree of the entries above; nothing committed).** What changed is in `events.md`,
`tournaments.md` and `chat.md`, same date. All on `p2-a`, one `xcodebuild` at a time, each UI run started by the
script that waits for a one-minute load of 6 or less (it waited once).
`./scripts/ci.sh lint`: OK on the final tree (the first run named ten lines in the new test files, nine over 130
columns and one tuple of three). `./scripts/ci.sh unit`: **5,853 tests in 809 suites passed** (203.0 s), 64 more
than the run before; no warning under `lily/lily/`, and under `lilyTests` the `init(frame:)` deprecation of
`TabBarFadeTests.swift` that every test build prints. The first run failed one older test and none of the new
ones: `MockTournamentReplayTests.aRepeatedCreateWithOtherDetailsIsIdReused` made its draft against the real
clock for a mock whose clock stands in January 2027, sixteen days on, and the mock now refuses a start more than
a day back as the backend does; the draft is made against the mock's clock.
UI: the event create and edit walks, **13 of 13 passed** in 704.1 s (the ten of `LilyEventEditTests`,
`LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`,
`LilyGroupsTests.testGroupEventCreatedFromGroupShowsBadgeOnExplore` and
`testCreatingAnEventInsideAGroupSkipsTheGroupStep`); the tournament walks over the bounded pickers, **4 of 4
passed** in 214.7 s (`LilyTournamentTests.testCreatingATournamentFromExploreShowsItOnHome`,
`testOrganizerSchedulesAMatchAndTheMatchShowsTheTime`, `testOrganizerStartsAndTheBracketShows`,
`testJoiningATeamTournamentCreatesATeam`); the whole `LilyChatTests`, **25 of 25 passed** in 872.5 s. One line
of app code changed after those (a match's time is no longer held to the picker's beginning, only to its end),
and the match schedule walk passed again on the final tree (64.8 s). No walk was added: none picks a date two
years ahead and none reaches a failed bubble.
Logs under `build/results/`: `y3g-lint-1.log` to `y3g-lint-3.log`, `y3g-unit-1.log`, `y3g-unit-2.log` with
`y3g-unit-2-tests.log` (the whole log of the final run), `y3g-ui-events.log`, `y3g-ui-tournaments.log`,
`y3g-ui-chat.log`, `y3g-ui-match-schedule-final.log`, and the mutation check's `y3g-unit-mutated.log`.

**Lessons of those runs (2026-12-23).**
- **A test that indexes what a failure leaves short takes the whole run down.** A mutation check (seven rules
  taken out at once, one unit run, the files put back from copies; `fix/y3g-proofs/mutate.py` and
  `mutation-check.txt` under the review's folder) showed every rule noticed by its tests, and showed two of the
  new chat tests crashing the host with "Index out of range" (`uploads[1]`, `sentDrafts[2]`) where they should
  have failed: Swift Testing restarts the process and the totals come out partial (4,882 tests instead of
  5,853). A test reads the last element, a `Set`, or `#require`s the count before it indexes.
- **A fixture made against the real clock meets a mock whose clock is fixed.** `TournamentDraft.fixture()` and
  `EventDraft.fixture()` default to `.now`; a mock built with `now: { fixed }` judges their dates against its
  own clock now that the mocks hold instants to the backend's window. Pass the suite's clock to the fixture.
- **A wait in the agent's shell is cut at three minutes too**, like a run: a loop that waits for a run to end
  sleeps under 170 seconds a call.

**The runs after the second judge (2026-12-23 19:47 to 21:25 and, after a network outage, 2026-12-24 from 08:49;
the tree of the entries above with the popup's shrink taken back and the rule's line made to give way; nothing
committed).** What changed is in `auth-and-backend.md` and `design-and-ui.md`, same dates. The captures, on
`p2-a`, each one `xcodebuild test` or `test-without-building` started by a script that waits for a load of 6 or
less (`fix/y3h-proofs/run-ui.sh` in the review folder): the popup at two sizes in two states (four runs); the
rule row in seven languages at six sizes, before and after the change (two runs of 42 launches, 851 and 870 s);
fifteen films of the push; the sign-up step and the date hints in two languages each. After the outage the tree
was compiled and `PasswordRuleRowTests` run before anything else. The capture walk and a throwaway table test
were deleted, lint passed, `p2-a` was shut down and booted.
`./scripts/ci.sh lint`: OK after one failure (`multiline_parameters` on the new layout's method).
`./scripts/ci.sh unit` on `p2-a`, after the lint and the device's reboot: **5,856 tests in 809 suites passed**
(205.5 s), three more than Y3g's 5,853 (`PasswordRuleRowTests` has seven tests where it had four); no warning
under `lily/`. The whole `LilySignInTests` on the final tree: **27 of 28 at the first run** (803.0 s);
`testTheProvidersKeepTheirPlacesAfterTheKeyboardAndTheWayBack` failed on "Failed to get matching snapshots:
Timed out while evaluating UI query" after the app had not come to idle for 60 s following a tap on the email
field. Rerun at low load it passed, and again in a run of three, and twelve times of twelve repeated
(`-test-iterations 12 -run-tests-until-failure`, 173.6 s): fourteen passes, the stall not seen again. The
84 launches of the row's walk tap the same field with the same form and none stalled. Held to be the runner's
(the kind of failure the rule above reruns once), but it is the first such stall of this class in this round.
No other class was run: the popup is `0e042bd`'s again, so no screen but the email form changed.
Logs under `build/results/`: `y3h-lint-1.log`, `y3h-lint-2.log`, `y3h-unit-1.log`, `y3h-ui-signin-class.log`,
`y3h-ui-signin-rerun.log`, `y3h-ui-signin-rerun-2.log`, `y3h-ui-signin-repeat.log`, `y3h-popup-*.log`,
`y3h-row-measure.log`, `y3h-row-measure-2.log`, `y3h-film-*.log`, `y3h-sign-up-*.log`, `y3h-dates-*.log`,
`y3h-row-unit-*.log`, `y3h-row-table*.log`, `y3h-resume-compile.log`.

**Lessons of those runs (2026-12-24).**
- **An `HStack` short of room takes it from its most flexible child, and a text button is very flexible.** The
  rule's line was meant to give way beside the action; the stack wrapped the action to two lines instead,
  before the rule had given a point (a hosted layout test caught it: 38 pt where 18 were expected). The control
  that must keep its width says so (`fixedSize()`); `layoutPriority` would have done as well.
- **A hosted `sizeThatFits` that proposes no height measures a `frame(minHeight: 0)` at nothing.** The first
  tests of the rule's row asked the hosting controller for its compressed height; under that proposal the line
  button reported a height of 0, so "the rule, a gap, the action" was 12 pt short on both sides of the
  comparison and passed. Propose room (a height of 10,000) and compare with what a plain text measures.
- **`ViewThatFits` can measure "fits if one part gives way".** It compares ideal sizes, and a
  `minimumScaleFactor` changes none; a one-child `Layout` that reports a share of its child's width as its
  ideal width does (`GivingWay`), and the stack then hands the child whatever is left between that and its
  whole width.
- **A resting sheet's frames are 0.96 of its layout, the film's rows too.** Where the sheet rests 26.7 pt
  taller than half, the bar's button and the sheet's edge in the film stand 25.6 pt higher. A reckoning from
  frames to the sheet's own rule divides by the scale first (the email field's width at rest over its width in
  the whole sheet).
- **A film read by a column of pixels needs to know where there is no sheet.** On the landing the column is
  bright from the first row looked at, which read as a sheet standing at 60 pt; that row is "no edge". A
  whole sheet stands at 66.7 pt.
- **A system date picker is walked by its identifiers.** The compact picker is a button "Date and Time Picker"
  holding the date and the time; a tap on its first button opens the calendar, whose arrows are
  `DatePicker.NextMonth` and `DatePicker.PreviousMonth` (disabled at the range's ends) and whose days are
  buttons of about 43 by 46 pt, disabled outside the range. `datePickers.element(boundBy:)` did not give the
  calendar's buttons; the days were found among the app's buttons by size and place.
- **Swift written through an unquoted here-document loses its `$0`.** The shell put its own name there; the
  walk's file is written with a quoted delimiter, or by the editor.

## 2026-12-24: the reviews of the password reset (step Y4f1): a deadline in the tests, a rule read off a picture, the shards regrouped

What changed is in `auth-and-backend.md`, same date. What the tests and the runs taught:

- **A test that lets a held deadline pass must wait until the timer is waiting.** `SessionHarness` gives its
  controller a `HeldSleep` for the step's deadline (`harness.deadline`) and a `DateClock` for the pause between
  mails (`harness.clock`), so no test waits 20 s and none meets a real timer. The attempt reaches the fake
  pool a turn before the deadline's timer has parked on the held sleep; a test that saw the call out and
  released the sleep at once released nothing, the timer parked afterwards for good, and the test awaited an
  answer that never came. One unit run hung on it for thirteen minutes
  (`SessionControllerDeadlineTests.theNextAttemptWaitsForTheGivenUpOneToEnd`, a run that had passed minutes
  before) and was killed. `SessionHarness.passTheDeadline()` now settles until a sleeper is held and then
  releases it; the suites' own `started(_:_:)` waits for both. Forty repeats of the deadline, form, owed
  sign-out and mock suites after it: 3,440 tests, no hang, no issue. The rule: an unbounded `await` in a test
  needs everything it depends on observably in place first; `settle(until:)` is bounded, a task's value is not.
- **A fake that must answer a cancelled call says so in one place.** `FakeAuthService.signIn` and `signUp`
  went through `hold.waitOrThrow()`, which always throws for a cancelled caller, so a sign-in that lands after
  it was given up could not be played; they go through the fake's own `held()` now, which honours
  `answersCancelledCalls` like the code steps.
- **Read a text off a picture when the question is whether it is whole.** A hosted `sizeThatFits` gives a
  row's height, and a line cut with an ellipsis is as high as a whole one. `PasswordRuleRowInkTests` draws the
  row with `ImageRenderer` at two pixels a point, with a clear box of the action's size in the action's
  place, scans the alpha for the first and the last inked column, and compares that extent with the rule's
  own words drawn alone at each size it may be set at. Two things it taught: (1) decide "one line or two"
  from the same picture as the ink; a hosting controller and the renderer may choose differently at an exact
  fit (English at XXL in a 272 pt column: 120.33 + 12 + 139.67 = 272.0), and mixing them reported a full-size
  rule on "one line"; (2) `Font.system(size:)` does not follow the type size, so a caption stepped down in
  whole points is set with it and the full size is read from `UIFont.preferredFont(forTextStyle:
  .footnote, compatibleWith:)` for the reader's category. The table the test stands on is
  `fix/y3-shots-4/rule-row-hosted-table.txt` in the review folder.
- **`ViewThatFits` takes a `ForEach` as that many candidates.** The rule's sizes are a `ForEach` between the
  full-size line and the stack; each is tried in order (the table shows 11 to 18 pt chosen by what fits).
- **A row that is one text has no width of its own.** Rebuilt without its `HStack`, the rule row with no
  action was a bare `Text`, and the fields' column centred it: the sign-up and the reset steps showed a
  centred rule. No test saw it (heights again); the capture's first shot did. The row fills its width with
  the rule leading, and the ink test asserts where the ink begins.
- **SwiftLint, where this step met it.** `ErrorMessageMapper.message(for:)` stands at the 40-line body limit:
  a new `AppError` case has to fit an arm's existing lines (the auth arm's fits two lines of 122 and 130
  characters) or the function is split. `AppConfig.swift` stands at the 300-line file limit: the step's
  constants are in `AppConfig+AuthSteps.swift`. A three-member tuple is refused (`large_tuple`): the last
  mail asked for is a struct. A suite's nested harness counts toward the suite's 200 lines: it moved to an
  extension of the suite.
- **The mock's stalled code.** `AppConfig.Auth.mockStalledCode` ("999999") on either code step is never
  answered, so a walk can meet the deadline without a launch argument:
  `testACodeStepNeverAnsweredIsReleasedAtItsDeadlineWithAPopup` takes 52 s, 20 of them the deadline itself.
  (Since the third look of the same day, below: the call is answered after 120 s as a lost connection and its
  caller's cancellation does not end it, as a call Amplify has sent.)
- **`tapOverTheKeyboard(_:)` is the base's** (`LilyUITestCase+Hittability.swift`): a control at the
  keyboard's edge is dragged clear of it first; the two "Back to sign in" taps that aimed at the edge use it.
- **The shards, regrouped (review C 9).** `LilySignInTests` holds 28 walks and took 699.8 s (11.7 Mac
  minutes) alone on `p2-a`, and 688.8 s in the final run; with `LilyEventEditTests` (8.5) and `LilyLanguageTests` (0.5) its shard stood at
  about 20.7, over the 18 the rule names. `UI_SHARDS`, nine shards as before, so the workflow's matrix is
  unchanged: 1 `LilyChatTests LilyPeopleTests` (16.9); 2 `LilyTournamentTests LilyGroupsTests` (17.7); 3
  `LilySignInTests LilyGroupChatTests` (17.5); 4 `LilySmokeTests LilySettingsTests` (16.7); 5
  `LilyEventEditTests LilyProfileTests LilyLanguageTests LilyStateTests` (17.0); 6 `LilyCoachSetupTests
  LilyPremiumTests` (about 15); 7 `LilyCoachingTests LilyDiscoverTests` (about 16); 8 `LilyCoachSessionsTests
  LilyCoachesTests` (17.5); 9 `LilyCoachBookingTests LilyRosterTests LilyCoachReviewTests` (about 17.7). The
  minutes are the gate's of 2026-12-18 per class, `LilySignInTests` measured today; shards 6, 7 and 9 by the
  gate's shard figures, their classes not timed alone since. Review C proposed `LilySignInTests
  LilyGroupsTests` for shard 3, which at today's 11.7 would be 18.6; the swap of `LilyGroupsTests` and
  `LilyGroupChatTests` keeps every shard under 18. The sum is about 152 minutes, a mean of 16.9: the next
  growth needs a tenth shard, and **a gate that times every class is still owed** (`LilyProfileTests` and
  `LilyPremiumTests` have grown since 2026-12-18). `ci.sh lint` holds every class to one shard. (Shard 6 was
  not "about 15": `LilyCoachSetupTests` alone was 15.8 at 15 walks and holds 17, and `LilyPremiumTests` was
  3.6 when timed later the same day. Ten shards since the third look, below.)
- **The runs (2026-12-24, 11:28 to 13:03, all on `p2-a`, each alone, under `caffeinate`).** Lint OK
  (`build/results/y4f1-lint-final.log`, and again after the notes, `y4f1-lint-last.log`). Unit, the first
  whole run: 5,891 tests, 6 issues, all the step's own (a mock test's password a character short; two pins of
  log lines the step had reworded; the ink test's two findings above; the zoomed-phone test's expectation for
  Portuguese, which its shorter action had made wrong). The second hung (above) and was killed. The third,
  `./scripts/ci.sh unit`: 5,893 tests in 813 suites. **The last, on the final tree: 5,894 tests in 813 suites
  passed** in 205.3 s (`y4f1-ci-unit-final.log`), with no warning under `lily/lily/`. UI: `LilySignInTests`
  28 of 28 in 699.8 s at the first run (`y4f1-ui-signin-1.log`); on the final tree, after the capture walk
  was deleted and the device rebooted, **28 of 28 in 688.8 s (11.5 minutes), and the three other walks
  through the email form passed** (`LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet`,
  `LilyPremiumTests.testSubscribingOnTheWelcomeOfferEndsWithItsWelcome` and
  `testARegistrationIsFollowedByTheWelcomeOfferOnce`): 31 of 31 in 810.0 s (`y4f1-ui-final.log`). No stall
  of `testTheProvidersKeepTheirPlacesAfterTheKeyboardAndTheWayBack` in either run. The capture: the
  throwaway walk four times, 90 to 104 s each (`y4f1-shots-<variant>.log`), into `fix/y3-shots-4/` in the
  review folder with its `INDEX.md`; the walk is deleted, and the device was shut down and booted after it
  and again after the last run. Not run: any other UI class, `release-build`, the iPad.

## 2026-12-24: the runs behind the reviews of the date limits, the row-by-row lists, the test host and the chat bubble (step Y4f2)

What changed is in `tournaments.md`, `events.md`, `chat.md` and `auth-and-backend.md`, same date. One simulator
(`p2-a`, iOS 26.5), every run in the foreground under `caffeinate`, the load checked before each UI run
(another agent ran Gradle: the first UI run waited three minutes for the load to fall from 20 to under 6).

- **The test host is a debug build's.** `AppConfig.TestHost` is inside `#if DEBUG`, and outside it the name is
  declared unavailable, so the pin is a compile: `./scripts/ci.sh release-build` succeeded
  (`build/results/y4f2-release-build.log`). A release build that named the test host, or a `TestHost` declared
  for every configuration, would fail there.
- **The video test on the simulator.** With `session.metadataItemFilter = .forSharing()` removed from
  `VideoPreparer.export`, `VideoPreparerTests.theExportLeavesWhereAndOnWhatTheClipWasShotBehind` fails on the
  simulator's AVFoundation as it did on the Mac's: the export keeps `location` (the one key of the four an
  unfiltered MP4 carries; make, model and software never reach it), 8 of the suite's 9 pass
  (`build/results/y4f2-video-mutated.log`; the lines are kept in `fix/y4f2-proofs/video-without-filter.txt`
  under the review folder). The file was put back byte for byte and the suite is green in the full run.
- **Lint.** `./scripts/ci.sh lint`: the first run refused eight things in new test files (four long lines, a
  tuple of three, a blank line, a helper of 49 lines, two files past their length); the second was clean, and
  so was the last, on the final tree (`y4f2-lint-3.log`).
- **Unit.** `./scripts/ci.sh unit` on the final tree: **5,964 tests in 821 suites passed** in 205.3 s
  (`y4f2-unit-1.log`), no warning under `lily/lily/`, the one older deprecation in
  `lilyTests/UI/TabBarFadeTests.swift`. Before it, the changed suites alone from a `build-for-testing`
  (`xcodebuild test-without-building -only-testing:lilyTests/<Suite>` per suite, a second each): the first
  such run failed three new cases of `LossyRowsTests`, whose `StubBackend` was a temporary released before its
  request (`NSURLErrorDomain -1002`): a stub backend must be held in a local for the length of the request.
- **UI**, each by its `Test Case ... passed` lines: the event create and edit walks, 13 of 13 in 705.5 s
  (`LilyEventEditTests` whole, `LilySmokeTests.testCreatingAGameOpensItsDetailAndShowsItOnHome`,
  `LilyGroupsTests.testGroupEventCreatedFromGroupShowsBadgeOnExplore` and
  `testCreatingAnEventInsideAGroupSkipsTheGroupStep`; `y4f2-ui-events.log`); the tournament walks, 4 of 4 in
  215.5 s (create, join a team tournament, schedule a match, start; `y4f2-ui-tournaments.log`);
  `LilyChatTests`, 25 of 25 in 870.2 s (`y4f2-ui-chat.log`), its attachment walks now writing into
  `tmp/UnsentAttachments`. No rerun was needed. The result bundles were removed and the device shut down and
  booted after the last run.
- **Not run:** any other UI class, the iPad, `ci.sh all`. **Not drawn:** the hint under a match's time, the
  bubble under its upload rings with Stop in its menu, the two hints of a bubble no repeat can send, and the
  popups "Still sending" and "That's the limit for now": no fixture of the mock world reaches any of them
  (drawn and judged later on 2026-12-24, `fix/y4-shots/JUDGE.md` under the review folder).

## 2026-12-24, the evening: the third look at the sign-in round (step Y4f3a): ten shards, a harness over the real service, the runs

The why of the code is in `auth-and-backend.md`, same date ("The third look at the sign-in round").

- **Ten phone shards (review 3, item 11).** Shard 6 of the morning's regrouping, `LilyCoachSetupTests
  LilyPremiumTests`, was called "about 15" minutes and was not: the notes' own figure for `LilyCoachSetupTests`
  alone is 15.8 at 15 walks, it holds 17, and `LilyPremiumTests`, never timed, is 3.6. `UI_SHARDS` holds ten
  entries now and the workflow's matrix is `shard: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, ipad]`. Mac minutes per
  shard, each class alone on one simulator; **T** is today's (the staging gate of 15:22 to 18:00 on this Mac,
  `LilySignInTests` again in this step's run), **G** the merge gate's of 2026-12-18, **S** a figure by
  subtraction from that gate (a class before its split less the half that was timed alone):

  | Shard | Classes | Minutes |
  |---|---|---|
  | 1 | `LilyChatTests` 14.7 T, `LilyStateTests` 1.2 G | 15.9 |
  | 2 | `LilyTournamentTests` 10.6 T, `LilyGroupChatTests` 5.8 T | 16.4 |
  | 3 | `LilySignInTests` 11.6 T, `LilyPremiumTests` 3.6 T | 15.2 |
  | 4 | `LilySmokeTests` 13.8 T, `LilyPeopleTests` 2.0 G | 15.8 |
  | 5 | `LilyEventEditTests` 8.4 T, `LilyProfileTests` 7.9 T | 16.3 |
  | 6 | `LilyCoachSetupTests` 15.8 G (at 15 walks; 17 today) | 15.8, about 17.9 by the walk |
  | 7 | `LilyCoachingTests` 13.6 S, `LilyDiscoverTests` 1.7 G, `LilyLanguageTests` 0.5 G | 15.8 |
  | 8 | `LilyCoachSessionsTests` 10.4 G, `LilyRosterTests` 2.9 G, `LilyCoachReviewTests` 2.9 G | 16.2 |
  | 9 | `LilyCoachBookingTests` 11.5 S, `LilySettingsTests` 3.5 T | 15.0 |
  | 10 | `LilyCoachesTests` 7.1 G, `LilyGroupsTests` 6.9 G | 14.0 |

  The sum is about 156 minutes, a mean of 15.6; the heaviest shard whose classes were all timed today is 16.4,
  against the 18 the rule names, so each has room for a few walks. `LilyIPadTests` (6.4 T) is in no shard.
  **Owed:** a timing of the six coach classes and of the small ones (State, People, Discover, Language,
  Roster, CoachReview, Groups: all G), none run since 2026-12-18; and `LilyCoachSetupTests`, which by its own
  rule (a class that outgrows about 16 minutes is split in two) is due a split if its 17 walks take what the
  count suggests. `ci.sh lint` holds every class to one shard and the matrix to every shard.
- **`PoolSessionHarness`** (`lilyTests/Support/AuthDoubles.swift`): `SessionController` over the real
  `CognitoAuthService`, a `FakeCognitoClient` and one `InMemorySessionStore`, with the deadline on a
  `HeldSleep`. It is for what a fake service hides: the service writes the store the controller reads (the
  sign-out's order, the undo of a late sign-in), and "never sent" is what the pool's client saw.
  `FakeCognitoClient` conforms to `HoldsRequests` now: a held call is recorded when it arrives and answers
  whatever became of its caller, as Amplify's calls do. `SessionHarness` and it share `SessionStand`
  (`passTheDeadline()`, `theRequestsEnd()`, which waits out the request still on its way and those behind it).
- **A test seen red is worth its run.** The four fixes of this step were taken out by hand for one run of
  their suites (39 issues in 109 tests, each fix's tests among them and no other session test), then edited
  back and compared byte for byte with copies taken before (`cmp`). One edit per fix, in the place the fix
  is, shows that a test fails for the reason it names; a `/tmp` copy of the tree would have cost a full build.
- **A new ink test was wrong before the row was.** `theLinesOfARefusedPasswordAreDrawnWholeToo` first assumed
  a stacked rule is one line; the line about spaces is wider than the 272 pt column at XXXL in six languages
  and wraps, whole. The test now compares the stacked row with the rule drawn alone in that column.
- **The mock's stalled code** (`999999`) stays out for 120 s whatever its caller does and then fails as a lost
  connection, where it ended with its caller's cancellation: a debug run shows what a stalled pool does to the
  next tap. The walk that meets the deadline still takes 52 s.
- **The runs (2026-12-24, 18:51 to 19:24, all on `p2-a`, each alone, under `caffeinate`).** Lint OK
  (`build/results/y4f3a-lint-final.log`, after the last change). `./scripts/ci.sh unit`: 6,002 tests in 823
  suites passed in 209.5 s (`y4f3a-unit-2-tests.log`), no warning under `lily/lily/` (the log's one line under
  `/lily/` is the test target's, `init(frame:)` deprecated in `lilyTests/UI/TabBarFadeTests.swift`). A first
  run had 6,000 tests and 12 issues, all in the new ink test above (`y4f3a-unit-1-tests.log`). The run
  without the fixes: `y4f3a-red-without-the-fixes.log`. UI, by its `Test Case ... passed` lines, 31 of 31 in
  817.6 s (`y4f3a-ui.log`): `LilySignInTests` 28 of 28 in 696.7 s (11.6 minutes),
  `LilyProfileTests.testAGuestSignsInOnPagesPushedOnTheProfileSheet`,
  `LilyPremiumTests.testSubscribingOnTheWelcomeOfferEndsWithItsWelcome` and
  `testARegistrationIsFollowedByTheWelcomeOfferOnce`; no rerun was needed. The result bundles were removed
  and the device shut down and booted after the run.
- **Not run:** any other UI class, the iPad, `ci.sh all`, the regrouped shards as shards. **Not seen on a
  simulator by eye:** the deadline's popup with its new words (the walk reads its title), and the sign-in row
  in Spanish with a space typed at the password's end (pinned by the ink test, not pictured).

## 2026-12-24, the late evening: the last polish of the date limits and the chat bubble (step Y4f3b): tests that read what UIKit holds, the runs

The why of the code is in `chat.md`, `tournaments.md`, `events.md` and `auth-and-backend.md`, same date.

- **What a hosted test can read of a SwiftUI form.** A view stood in a window of the host app's scene
  (`WindowStand`, `lilyTests/Support`) is laid out as the app lays it out, and UIKit holds part of it. A
  `DatePicker` is a `UIDatePicker` whose compact labels are `UILabel`s (the date as "19 Jan 2030" in `en_GB`,
  the time beside it), with the range it was given as `minimumDate` and `maximumDate`; a `Form` is a
  `UICollectionView` whose rows, headers and footers are its subviews; a `ScrollView` is a `UIScrollView` with
  its content's size. A SwiftUI `Text` is none of these: it is no label, and in the unit tests' host the hosting
  view answers no accessibility elements (a walk of `accessibilityElements` under it finds nothing). So text is
  read as ink or as room. `Picture` (same folder) reads a picture's pixels, from `ImageRenderer` for a view
  standing alone or from `drawHierarchy` for a view in the window: how wide the ink is, where each line of it
  ends, what colour stands at a point, where two pictures differ. `EventDateHintTests` compares the ink of the
  form's footer with the ink of the sentence in the footer's font; `ProgressRingInkTests` samples 72 points
  round the ring; `PendingBubbleHintInkTests` reads where the bubble and each line of its hint end.
  What did not work: a diff of two pictures of a page with a glass card (the card is drawn differently once its
  content changed, so the diff holds the card, not the hint alone; the wizard's page is read by the height of
  its scroll content instead); a row of the transcript drawn without `\.transcriptWidth` (each word of the hint
  on a line of its own); `#require` inside `#require` (a recursive macro: hoist the inner one); and a key path
  in `#expect(items.allSatisfy(\.flag))`, which fails to compile as the one in `#require` does (write the
  closure).
- **A folder of its own for each mock root.** Suites that build `AppDependencies.makeMock()` and sign out swept
  `tmp/UnsentAttachments` under each other; a mock world now writes into and sweeps
  `tmp/MockUnsentAttachments-<uuid>` (`chat.md`).
- **The mutation check.** Each fix was taken out again in one build (`fix/y4f3b-proofs/mutate.py` under the
  review folder: the widened ranges, the far-date hint in both game forms, the look before a repeat, the
  header's parse, the retiring, the mock's two rules, the mock world's folder, the ring's arc, the back hint)
  and nine suites run: 59 tests, 68 issues, every fix noticed by a named test; the files were put back byte for
  byte (`mutation-check.txt`). Left out on purpose: with the stop taken out of the outbox, or the hook out of
  `removeGroupLocally`, a held wait is never released, and such a run hangs instead of failing.
- **The runs, on `staging` at `0e042bd` with the tree as it stands (nothing committed), one simulator (`p2-a`),
  under `caffeinate`, never two at once.** `./scripts/ci.sh lint` OK (`y4f3b-lint-4.log`).
  `./scripts/ci.sh unit`: 6,039 tests in 830 suites passed in 210.7 s, no warning under `lily/lily/`
  (`unit-tests.log`). One UI run of 42 tests, 0 failures, 1,803.3 s, started at a one-minute load of 3.96
  (`y4f3b-ui.log`): the tournament walks, 4 of 4 in 215.4 s; the event walks, 13 of 13 (`LilyEventEditTests`
  10 in 498.3 s, the smoke create in 100.5 s, the two group walks in 103.3 s); `LilyChatTests`, 25 of 25 in
  885.9 s. No rerun was needed. After the UI run one doc comment was reflowed in `URLSessionAPIClient.swift`
  and `PendingBubbleHintInkTests` with its reader in `Picture` was added (test files alone); lint and the unit
  suite were run again on that tree, the UI classes were not. The result bundles were removed and the device
  shut down and booted.
- **Not run:** `release-build`, any other UI class, the iPad, `ci.sh all`. **Not looked at:** nothing of this
  step was seen on a simulator screen; the rows' labels, the hints and the ring are read by tests instead. The
  screen's watch of `landedBubbleIDs` (`ChatView`) is under no test.

## 2026-12-24, the night: a warning only a whole compile prints (step Y4f3b, after the final gate's compile)

- **What the gate found.** Its whole Debug compile and its Release compile, both without a device, printed
  `lily/Features/Chat/ViewModels/ChatViewModel+Send.swift:79:56: warning: converting non-Sendable function value
  to 'nonisolated(nonsending) @Sendable (Duration) async throws -> Void' may introduce data races`, at the
  `sleep:` handed to `LostRace.attemptTwice` inside the closure the outbox runs. The step that wrote the line
  had compiled that file twice, each time in an incremental batch of a few files, and neither log held the
  warning: "no warning under `lily/lily/`" was true of its logs and not of the tree.
- **Which shapes earn it, measured.** Eight shapes of the same call in one whole-module compile (Release, arm64,
  a throwaway file, deleted): a closure of one expression handed to the generic `ChatOutbox.run(for:_:)` in which
  the view model's `Sleep` property is read and passed on warns, as `sleep` and as `self.sleep`, with a capture
  list and without. The same call does not warn in a closure of several statements, in a closure bound to a
  local constant or handed to `Task`, with the sleep bound to a local constant before the closure, or in a
  method body. The property is declared `Sleep`, which is `@Sendable`: nothing that is not `Sendable` is handed
  over, and the compiler's own account of why it reads the value otherwise in that one shape was not looked for.
- **The fix.** The send and its one repeat are a method, `ChatViewModel.sendRepeatingOnce(_:from:)`, where the
  sleep is handed to `LostRace` in a method body, as `PremiumStore.claim` and `CreateFlow.attemptTwice` hand
  theirs; the closure the outbox runs calls the method. No annotation was added. The same shape is nowhere
  else: the other `outbox.run` hands closure literals on (`uploadAgainAndSend`), the tests hand `LostRace` and
  the harness closure literals, and every `Deadline.within(..., sleep: sleep) { ... }` names its sleep outside
  the closure.
- **The rule that follows.** "No warning" is claimed from a whole compile alone: remove the app target's
  intermediates (`build/DerivedData/Build/Intermediates.noindex/lily.build/Debug-iphonesimulator/lily.build`)
  before the build whose log is grepped, or read the Release build's log, which is whole-module and so always
  whole (`AGENTS.md` says so now).
- **The checks, with the simulator service lost (nothing was touched; the owner's restart clears it).**
  `./scripts/ci.sh lint` OK (`y4f3c-lint.log`). The compile with no device (`xcodebuild build-for-testing
  -destination 'generic/platform=iOS Simulator' -IDEBuildingContinueBuildingAfterErrors=YES`), the app's
  intermediates removed first: the app 1,540 files and the unit tests 900 files for each of arm64 and x86_64
  (`y4f3c-compile-check.log`), then the UI tests 113 files for each after that target's intermediates were
  removed too (`y4f3c-compile-check-ui.log`); the one error is the asset catalog's "No available simulator
  runtimes". `grep "/lily/.*: warning:"` over the first log prints the unit test target's three known
  `init(frame:)` deprecations and nothing else (`lilyTests/Support/ShareDoubles.swift:54`,
  `lilyTests/UI/TabBarFadeTests.swift:11` and `:69`, committed files older than this chain; two of them build a
  window where no scene is given, and no test can be run to change them now), nothing under `lily/lily/`; over
  the second log it prints nothing. `./scripts/ci.sh release-build`: BUILD SUCCEEDED in 213 s, the app compiled
  for arm64 and x86_64, and the same grep over `release-build.log` prints nothing.
- **Owed after the restart**, since the code's fingerprint changed: `./scripts/ci.sh unit`, `LilyChatTests`
  (the send's path changed shape, not behaviour), and whatever else the gate's list names.

## 2026-12-25: the final look's fixes (step Y5): the runs

The why is in `auth-and-backend.md`, `design-and-ui.md` and `localization.md`, same date.

- **Seen red, one mutation a run.** The owed sign-out of a lost reset has three halves, and each was taken out
  alone for one run of `SessionControllerLostResetTests` (`build/results/y5-red-a.log`, `-b`, `-c`): the debt
  noted after the pool's call, as it was (red: the three lost answers, the debt-before-the-call test, and the
  older-debt test at its own precondition); nothing taken back (red: the five refusals, and the older debt by
  its date); the debt struck outright on a refusal (red: the older debt alone). The file was edited back and
  compared equal (`cmp`) to a copy taken before.
- **A test helper that built a message of one word crashed the first run** (`Array(repeating:count:)` with
  minus one: "Can't construct Array with count < 0"). A crash ends the process, and the log then shows a
  passing "Test run with 217 tests in 28 suites" beside `** TEST FAILED **`: the count that passed is of the
  suites that ran before the crash, so the verdict line is the one to read.
- **The runs (2026-12-25, 10:35 to 10:51, on `p2-a`, each alone, under `caffeinate`).** `./scripts/ci.sh lint`
  OK, after the last change (`build/results/y5-lint.log`). Unit, by suite (`-only-testing:lilyTests/<Suite>`,
  42 of them: the 28 of `lilyTests/Auth`, `MatchScheduleDraftTests`, the three catalog suites,
  `RoundedWaitTests`, the two sign-in view models', `ErrorPopupDelayTests`, `ErrorCenterTests`,
  `ErrorMessageMapperTests`, `AppErrorCasesTests`, `RateLimitCopyTests`, `BackendErrorCodeTests`,
  `AppDependenciesKnobsTests`): **391 tests in 42 suites passed** (`y5-unit.log`), no warning under
  `lily/lily/`. A run before the popup's change: 341 tests in 35 suites. Result bundles removed.
- **Not run:** the whole unit stage, any UI class, `ci.sh all`: the gate follows on the final tree. **No walk
  waits for a popup to fade by itself**: every walk that reads one launches with `-hold-popups`
  (`LilySignInTests`, `LilyStateTests`, `LilyCoachBookingTests`, `LilyGroupChatTests`), and
  `LilySettingsTests` asserts one's absence within two seconds; three of their comments say a popup "fades
  after four seconds on its own", which is still true of the eight words they read.

## 2026-12-25, the afternoon: part 2's first step in the fix worktree (step Y1): a wait under test, the runs

The why of the code is in `auth-and-backend.md`, same date (two entries: the token of a signed-in request, and
the sign-in slot).

- **The fix worktree builds on its own.** `~/lily/.claude/worktrees/review-fixes` (branch
  `review-fixes`) has no scheme file and had no `build/`: Xcode makes the `lily` scheme itself, and the first
  `build-for-testing` resolved the packages and compiled the three targets in about six minutes
  (`build/results/p2y1-bft-1.log`). Without a local scheme there is no `-api-base-url` for a test host to
  inherit. The simulators are still named `p2-*`, so every stage ran on `p2-a` through
  `XCODEBUILD_DESTINATION="platform=iOS Simulator,id=<udid>"`, as since 2026-12-23.
- **A test of "the caller returns at once" must fail, not hang, when the caller waits again.** The slot's fix
  is that a cancelled caller no longer waits for its request or its deadline; a test that simply awaits that
  caller never ends once the fix is gone, and a hung run names nothing. The new tests look at the slot first
  and then let the old path out (the held deadline is released, or the pool answers) before they await the
  caller: with the wait made deaf again the run failed in 0.2 s with seven issues. One adapted test was first
  written the hanging way (`await reset.value` before the pool was released) and was reordered before any
  mutation ran.
- **A cancelled `HeldSleep` is gone a turn later, not at once.** It wakes a cancelled sleeper from a task of its
  own, so `deadline.held.isEmpty` asserted right after the caller returned held in the suite alone and failed
  once in the whole unit run (one issue in 6,085 tests). Settle on it (`settle(until:)`) or drain first.
- **Two releases with no `await` between are one turn.** `deadline.release()` followed by
  `client.releaseRequests()` puts the deadline's timer and the pool's answer on the main actor in that order
  before the caller runs again: that is the "answer in the deadline's own turn" the review described, made on
  purpose.
- **Seen red, the fixes taken out group by group** (`build/p2y1-mutation/mutate.py`, copied with the lists of
  failing tests to `fix/p2-y1-proofs/` in the review folder; every file put back and compared byte for byte):
  the request sent bare, no renewal of a refused token, a limit as proof and a refusal striking every debt: 39
  issues in 52 tests (`p2y1-red-a.log`); the wait deaf to its caller: 7 in 108 (`-b.log`); a step switch and an
  edit that drop nothing: 11 in 68 (`-c.log`); a same-turn answer released, a pool without a session
  unreported, a second refusal unreported, renewals unshared, the repeat made for anyone: 21 in 47 (`-d.log`).
  Each failing test is one the mutation names; no other test of the suites failed.
- **The runs (2026-12-25, 15:40 to 16:10, on `p2-a`, each alone, under `caffeinate`).** `./scripts/ci.sh lint`:
  OK, after the last change (`build/results/p2y1-lint-final.log`). `./scripts/ci.sh build` with the app's
  intermediates removed first, so the whole app compiled (1,606 `SwiftCompile` lines of the target in
  `build/results/build.log`): BUILD SUCCEEDED, and `grep "/lily/.*: warning:"` over the log prints nothing.
  `./scripts/ci.sh unit`: **6,085 tests in 837 suites passed** in 210.4 s (`unit-tests.log`), no warning under
  `lily/lily/` and no `API base URL overridden` line from the host; the run before it had the one issue above.
  UI, by its `Test Case ... passed` lines: `LilySignInTests` **28 of 28** in 691.3 s (11.5 minutes;
  `p2y1-ui-signin.log`), one `xcodebuild test -only-testing:lilyUITests/LilySignInTests` with the software
  keyboard on and a one-minute load of 2.9 at its start; no rerun was needed. The result bundle was removed and
  the device shut down and booted after the run.
- **Not run:** `release-build`, any other UI class, the iPad, `ci.sh all`. **Not seen on a simulator by eye:**
  no layout changed. **Only the real pool and a phone settle:** a pool that cannot be asked for a moment (the
  request held back, "You're offline"), an account deleted on another device (the second 401 ending the
  session), a device clock set back (one refresh an hour).

## 2026-12-25, the evening: part 2's second step in the fix worktree (step Y2): one test run at a time on the Mac, a probe over a real socket, the runs

The why of the code is in `inbox-people-and-push.md`, `auth-and-backend.md` and `chat.md`, same date.

- **Two worktrees, one Mac: a lock around every test run.** A second implementer builds and tests in
  `.claude/worktrees/review-fixes-2` on `p2-b` while this one keeps `p2-a`, so only one `xcodebuild test` session
  may run at a time: `until mkdir /tmp/lily-test.lock 2>/dev/null; do sleep 20; done` before a run and
  `rmdir /tmp/lily-test.lock` the moment it ends, passed or failed; lint and a plain build take no lock. The
  step's helper (`build/p2y2/locked.sh`, copied to the review folder's `fix/p2-y2-proofs/`) takes the lock,
  runs its command and gives the lock back from an `EXIT` trap, and notes in a file of its own that it holds
  it, so a run that was cut can be told from the other worktree's. `xcodebuild test` builds first, which would
  hold the lock through a compile: the runs here were `build-for-testing` without the lock, then
  `test-without-building` (or `ci.sh unit`, whose build is then a no-op) under it.
- **A long foreground command is moved to the background by the agent's shell after three minutes and goes on
  running**; its end is announced. The lock is therefore released by the script itself, never by a later
  command, and nothing else is started on the device until the announcement has come.
- **What a `URLProtocol` stub cannot show: what the URL loading system keeps.** Whether a default session
  stores an answer that carries only `ETag` and `Last-Modified` is decided below a stub, so the probe served
  real HTTP: an `NWListener` bound to the loopback address inside a hosted unit test, one canned answer, a
  default-configuration session over a `URLCache` in a folder of its own. After the download
  `cachedResponse(for:)` answered the entry and the folder held `Cache.db` and a body file under
  `fsCachedData/`; after `removeAllCachedResponses()` the body file was gone and the database stayed. The test
  was deleted after the run (kept as text in `fix/p2-y2-proofs/`).
- **`URLCache.removeAllCachedResponses()` returns before the entry is gone**: a test settles on
  `cachedResponse(for:) == nil` (`settle(until:)`), it does not assert it in the same turn. A URL cache with
  zero capacities in a test that only needs one to hand over costs nothing.
- **In zsh an unquoted `$ONLY` holding several `-only-testing:` arguments is one word**, and xcodebuild reads it
  as an unknown build action; the step's `run-suites.sh` is a bash script with an array.
- **Seen red, the fixes taken out group by group** (`build/p2y2/mutate.py` and `red.sh`; every file put back
  and the tree's `git diff --stat` compared equal before and after): the push rules in six runs
  (`p2y2-red-a.log` to `-e.log` and `-i.log`: 15, 29, 8, 6, 2 and 1 issues), the fresh install in two (`-f.log`
  20 issues, `-g.log` 5) and the caches with the install's note written early in one (`-h.log`, 14). The
  fifth push run was written after the fourth showed a hole: a removal sent for an account after its
  registration's await went out as whoever was signed in by then.
- **The runs (2026-12-25, 17:20 to 18:12, on `p2-a`, each test run alone under the lock and `caffeinate`).**
  `./scripts/ci.sh lint`: OK, after the last change (`build/results/p2y2-lint-final.log`). `./scripts/ci.sh
  build` with the app's intermediates removed first (1,610 `SwiftCompile` lines in `build.log`): BUILD
  SUCCEEDED, `grep "/lily/.*: warning:"` prints nothing. `./scripts/ci.sh unit`: **6,122 tests in 841 suites
  passed** in 224.6 s (`unit-tests.log`; 6,085 in 837 before the step, thirty-seven tests and four suites
  new), no warning under `lily/lily/`, no `API base URL overridden`. UI, by their `Test Case ... passed`
  lines, one `test-without-building` a class with the software keyboard on: `LilySettingsTests` **9 of 9** in
  207.0 s; `LilyChatTests` **25 of 25** in 889.3 s (the other worktree compiled meanwhile: one-minute load
  between 15 and 20, against about five minutes alone); `LilySmokeTests` **29 of 29** in 820.7 s. No rerun was needed.
  One comment was reworded after the unit run (`DiskAttachmentCache.swift`); the three targets were built
  again before the UI classes, and the six suites of the step ran once more on that build (51 tests,
  `p2y2-green-final.log`). The result bundles were removed and the device shut down and booted after the runs.
- **Not run:** `release-build`, any other UI class, the iPad, `ci.sh all`. **Not seen on a simulator by eye:**
  no screen changed. **Only a phone and the real pool settle:** that `unregisterForRemoteNotifications()`
  stops delivery at once and offline; an uninstall and install over a real pool session.

## 2026-12-25, the night: part 2's third step in the fix worktree (step Y3): a lock that is never seen free, a walk that finds a dead end, the runs

The why of the code is in `coaches.md`, `chat.md`, `events.md`, `groups.md` and `inbox-people-and-push.md`, same date.

- **A lock that is given back and taken again in one shell is never free for a waiter that tries every twenty
  seconds.** The other worktree ran its UI classes chained (`run A; run B; ...`, each taking the lock itself):
  between two of them `/tmp/lily-test.lock` was absent for milliseconds, and this step's queued run waited from
  19:29 to 20:18 while the lock changed hands four times on the other side (19:39, 19:54, 20:05, 20:16). A
  shorter poll would have got a turn; it was tried, the permission system refused the run, and the helper went
  back to the prescribed wait (`build/p2y3/locked.sh`). What a chained runner owes the other side is a pause
  longer than the other's poll between two runs (`sleep 25` after `rmdir`), or one hold for the whole chain,
  said in advance. This step's own last runs (`build/p2y3/final.sh`) did no better: they took the lock per run
  and took it again at once, eight runs from 20:54 to 21:56, and the other side got in once (40 s, at 21:10)
  and before the first (300 s before `ci.sh unit`). The next runner's script needs that pause.
- **The task's notification shows the last command's exit code.** A run piped into `tail` reads "exit code 0"
  when the script itself ended 75 (`LOCK BUSY`): the summary file says which, and the log of a run that never
  started is empty.
- **A static text is not one element once it is quoted.** After a reply, `app.staticTexts["Who brings the
  bibs"]` matches the bubble and the quote of it, and a query that must resolve to one element fails with
  "Multiple matching elements found" inside `scrollUntilHittable`; the walk takes the first in the
  transcript's order (`matching(...).firstMatch`).
- **A chat opened by an inbox accept sits two pages deep, and both hide the tab bar**: a walk that goes on to
  another tab pops to the Chats root first (`LilyRosterTests.testLeavingAPrivateGroup...`), `selectTab` finds no
  bar otherwise.
- **What the walk found that no unit test had asked.** Leaving a private group from its detail left the detail
  up; with the leave now moving the events tracker, the detail's list of the group's games reloads at once and
  the backend refuses it with `GROUP_NOT_FOUND`. The mock listed those games for anybody, so nothing showed it
  until the walk waited for Home. The detail now closes and the mock refuses like the backend (`groups.md`).
- **What the pictures found.** The pending invite's caption on one line beside "Withdraw" was cut before the
  date in English and in Russian ("Invited by You · Until Jan…"): the row takes a line per fact now
  (`ConversationRow(captions:)`). The pictures were taken by a throwaway class (`LilyShotWalkTests`, two tests,
  the language set by the test's own launch arguments, the labels it taps kept in a small table per language),
  written by `XCUIScreen.main.screenshot()` to `TEST_RUNNER_SHOT_DIR`, put side by side and downscaled with
  ffmpeg (`hstack`, 828 x 900) before anyone read them; the class was deleted before the gate and the device
  shut down and booted. Kept under the review's folder, `fix/p2-y3-shots/`.
- **Seen red in one run** (`build/p2y3/mutate.py`, sixteen edits that take fifteen rules out, one build, the
  step's sixteen suites): 61 issues in 32 tests, every rule answered by at least one test of its own
  (`fix/p2-y3-proofs/red-issues.txt`); the files were put back from copies and `git diff --stat` and
  `git status` compared equal before and after.
- **The runs (2026-12-25, 20:42 to 21:57, on `p2-a`, each test run alone under the lock and `caffeinate`).**
  `./scripts/ci.sh lint`: OK (`build/results/p2y3-lint-final.log`). `./scripts/ci.sh build` with the app's
  intermediates removed first (1,621 `SwiftCompile` lines in `build.log`): BUILD SUCCEEDED,
  `grep "/lily/.*: warning:"` prints nothing. `./scripts/ci.sh unit`: **6,195 tests in 852 suites passed** in
  237.3 s (`unit-tests.log`; 6,122 in 841 before the step, seventy-three tests and eleven suites new), no
  warning under `lily/lily/`, no `API base URL overridden`. UI, by their `Test Case ... passed` lines, one
  `test-without-building` a class with the software keyboard on: `LilyPeopleTests` **5 of 5** in 156.8 s,
  `LilyRosterTests` **7 of 7** in 223.4 s, `LilyCoachReviewTests` **3 of 3** in 172.7 s, `LilyGroupsTests`
  **14 of 14** in 458.8 s, `LilyEventEditTests` **10 of 10** in 499.9 s, `LilyChatTests` **26 of 26** in
  915.0 s, `LilySmokeTests` **29 of 29** in 818.1 s (`build/results/p2y3-ui-<class>.log`). No rerun was needed.
  Before them, on the way: the four new walks alone (two failed on the walks' own steps, above, and passed
  after), the step's suites alone (342 tests in 38 suites), the red run. The result bundles were removed and
  the device shut down and booted after the runs.
- **Not run:** `release-build`, any other UI class, the iPad, `ci.sh all`. **Not seen on a simulator:** the
  pin's note over a deleted message (the mock room offers a member no Pin), the "Expired" card after a refused
  accept, a game going away under an open detail, the removed person's side (one actor in the mock; unit tests
  through the composition root stand for the last three). **Only the real backend settles:** the two new routes
  and the refusals as Laurel's fix worktree answers them (read from its code, never called).

## 2026-12-25, the evening: part 6's events, tournaments and coaches in the second fix worktree (step Y6a): two tracks on one Mac, the runs

The why of the code is in `events.md`, `groups.md`, `tournaments.md` and `coaches.md`, same date.

- **Two fix worktrees, one test session at a time.** A second worktree
  (`~/lily/.claude/worktrees/review-fixes-2`, branch `review-fixes-2`, device `p2-b`) ran beside the
  first. Only one `xcodebuild test` may run on the Mac, so every test run took `/tmp/lily-test.lock` (`mkdir`
  until it succeeds, `rmdir` when the run ends) and nothing else did: lint and plain builds ran beside the
  other track's tests. To keep working while waiting for the lock, a run was queued as
  `xcodebuild test-without-building` over the products of the last `build-for-testing`: the sources may then
  be edited while it waits, but no build may start until it has run.
- **A hung test holds the lock for everyone.** One of this step's own changes made an older test wait for a
  read it holds itself (`coaches.md`); the run sat on the lock for seven minutes until it was ended by hand.
  Every run of the step after that had a limit (a background `sleep` that ends `xcodebuild`), ten minutes for
  unit suites and twenty-five for a UI class.
- **zsh does not split `$suites`.** A list of `-only-testing:` names built in a variable went to `xcodebuild` as
  one argument, matched nothing, and the run "succeeded" with `Executed 0 tests`; `${=suites}` splits. The
  rule of this file held: no pass is believed without its `Test run with N tests` line.
- **A Swift Testing function is named with its parentheses.** `-only-testing:lilyTests/Suite/test` runs nothing;
  `lilyTests/Suite` or `lilyTests/Suite/test()` does.
- **"Application failed preflight checks".** After a run was ended by a signal, the next
  `test-without-building` failed to launch the host on that device ("Busy"); `xcrun simctl shutdown` and `boot`
  of that one device cleared it.
- **Reading what a view computes: one `NSLog`, read back with `log show`.** `print` does not reach the
  simulator's log; `NSLog("MARK ...")` in the view and
  `xcrun simctl spawn <udid> log show --start '<time>' --predicate 'process == "lily" AND eventMessage CONTAINS "MARK"'`
  gave the map picker's settles under two UI walks (`events.md`). The line was removed and the file compared
  equal to its copy.
- **Seen red.** Every fix taken out at once (`fix/p6-y6a-proofs/mutate.py` in the review folder), the thirteen
  suites that guard them: 35 tests failed, 84 issues in 105 tests (`red-all.txt`), each named for its fix. The
  coach's editor needed a mutation of its own to be what it was (paint at the tap, nothing joined on landing):
  5 of the 6 tests of `CoachingScheduleEditsTests` failed (`mutate-la2.py`, `red-la2.txt`). The wizard's map
  walk passed with `confirmsOnDone` forced off, which is how the arrival's own choice was found.
- **The runs (2026-12-25, 19:04 to 20:18, on `p2-b`, each alone under the lock, under `caffeinate`).**
  `./scripts/ci.sh lint`: OK (`build/results/y6a-lint.log`), after two fixes it asked for (a view model past
  300 lines, split; the smoke class one line past 200). `./scripts/ci.sh build` with the app's intermediates
  removed first: BUILD SUCCEEDED, 1,612 `SwiftCompile` lines of the app, and `grep "/lily/.*: warning:"` over
  `build.log` prints nothing. `./scripts/ci.sh unit`: **6,130 tests in 845 suites passed** in 225.1 s
  (6,085 in 837 before this step); the log holds the test target's three older `init(frame:)` deprecations and
  no `API base URL overridden`. UI by class, each `test-without-building` from one `build-for-testing` of the
  final tree, by their `Test Case ... passed` lines, no rerun: `LilyEventEditTests` **10 of 10** (507 s),
  `LilyDiscoverTests` **3 of 3** (104 s), `LilyTournamentTests` **15 of 15** (637 s), `LilyCoachingTests`
  **16 of 16** (839 s), `LilyCoachBookingTests` **14 of 14** (689 s), `LilyCoachSessionsTests` **16 of 16**
  (602 s), and the one smoke walk whose helper changed,
  `LilySmokeTests/testCreatingAGameOpensItsDetailAndShowsItOnHome` (103 s).
- **Not run:** `release-build`, `LilyCoachSetupTests` (the coach flow's map page is under no walk), the rest of
  `LilySmokeTests`, the iPad, `ci.sh all`. **Seen by eye:** three hosted pictures, downscaled
  (`fix/p6-y6a-shots/`): Discover's two "Keep looking" states and a guest's tournament detail. **Only a phone
  settles:** what the map picker's arrival does in the wizards on iOS 27, and the decimal pad's key on a device
  whose region and app language disagree.

## 2026-12-26: part 6's realtime and chat in the fix worktree (step Y4): a build that drops the test bundle, a link that resolves under the page, the runs

- **`ci.sh build` takes the embedded test bundle with it.** A `test-without-building` right after the plain
  build ended in "Failed to create a bundle instance ... lilyTests.xctest": the app-alone build rewrites the
  products without `PlugIns/lilyTests.xctest`. A `build-for-testing` follows every plain build before a
  test run from products.
- **Where a dead link shows.** A walk that taps a value link inside a chat pushed with
  `navigationDestination(item:)` fails with the chat still on top; the failure's hierarchy in the `.xcresult`
  shows the chat's back button carrying the title of the page the link asked for: the link resolved on the
  stack's path, under the item-pushed chat. Both walks were red before the fix
  (`fix/p6-y4-proofs/walks-before-the-fix.txt` in the review folder) and green after (`chat.md`, 2026-12-26).
- **Waiting from an agent's shell.** A foreground command is moved to the background after about three
  minutes, a `sleep` included, and two waits sent in one message run at once: the long runs went into one
  script that writes a summary file (`build/p6y4/final.sh`), read with waits of under three minutes, one a
  message.
- **Two tracks, one lock.** Every run took `/tmp/lily-test.lock` itself and gave it back at its end, with a
  thirty-second pause before the next, which is when the other track's waiting run got in: four of the nine
  runs waited (300 s, 280 s, 401 s, 380 s), none near the ninety minutes.
- **Seen red.** Every fix taken out at once (`fix/p6-y4-proofs/mutate.py`, 15 edits), the twelve suites that
  guard them: 39 of 98 tests failed, 94 issues (`red-tests.txt`, `red-issues.txt`), each named for its fix;
  the files went back from copies and `git status` and `git diff` hashed equal before and after.
- **The merged tree first (2026-12-26, before any change).** Lint OK, `ci.sh build` succeeded with no warning
  from the app, `ci.sh unit`: **6,240 tests in 860 suites passed** in 225.8 s (the two tracks had 6,195 and
  6,130 before the merge): the merge broke nothing.
- **The runs (2026-12-26, 08:50 to 10:33, on `p2-a`, each alone under the lock, under `caffeinate`).**
  `./scripts/ci.sh lint`: OK (`build/results/y4-lint-final.log`). `./scripts/ci.sh build` with the app's
  intermediates removed first: BUILD SUCCEEDED, 1,637 `SwiftCompile` lines of the app, and
  `grep "/lily/.*: warning:"` over `build.log` prints nothing. `./scripts/ci.sh unit`: **6,298 tests in 867
  suites passed** in 228.6 s (58 tests and 7 suites more than the merged tree). UI by class, each
  `test-without-building` from one `build-for-testing` of the final tree, by their `Test Case ... passed`
  lines, no failure and no rerun: `LilyChatTests` **26 of 26** (925 s), `LilyGroupChatTests` **9 of 9**
  (356 s), `LilyGroupsTests` **16 of 16** (530 s), `LilyTournamentTests` **15 of 15** (638 s),
  `LilySmokeTests` **29 of 29** (815 s), `LilyPeopleTests` **6 of 6** (181 s), `LilyRosterTests` **7 of 7**
  (225 s), and the event's in-place chat walk,
  `LilyEventEditTests/testActionRowOpensTheEventChatInPlaceAndTheInviteSheet` (29 s).
- **Not run:** `release-build`, the iPad (the split view's detail stack takes the same `pushesByValue`), the
  coaches' classes (a coach's own chats went onto the tab's path by value already; what changed there is a
  chat opened from a profile, event, group or tournament pushed inside that tab), `ci.sh all`. **Only a phone settles:** that a link inside a chat opened in place lands on iOS 27 as it does
  on the simulator's 26.5.

## 2026-12-25/26: the second fix track's second step (step Y6b): a merged tree proven first, an oracle from the backend's own library, what a hosted test can read, the runs

The why of the code is in `events.md`, `profile-and-feedback.md`, `premium.md`, `chat.md`, `photos.md` and
`design-and-ui.md`, same date.

- **A merge is proven before anything is built on it.** The worktree's head was a merge nobody had compiled.
  Lint, the whole compile, a `build-for-testing` of the three targets and the whole unit target from those
  products came first: 6,167 tests in 849 suites, which is the two tracks' 6,130 and 6,122 less their common
  6,085. Nothing was broken.
- **The lock starves a 20-second poll.** The other track queued its UI classes back to back: it gave the lock
  back and took it again within the second, and a waiter that looks every 20 seconds lost every time (47
  minutes behind runs of 4 to 15 minutes each). The step's waiter looks every 3 seconds since; the mutual
  exclusion is `mkdir`'s and does not depend on the interval. Nobody held it 90 minutes.
- **A queued `test-without-building` and a build do not mix.** A run waiting for the lock tests the products
  that are on disk when it gets it. While one waited, sources were edited but nothing was built; when the wait
  grew long the waiter was ended (it holds nothing until `mkdir` succeeds), everything was built once, and one
  run of every new suite was queued. Never edit a shell script a waiting process is executing: bash reads it as
  it goes.
- **An oracle beats a remembered rule.** The contact form's email check had to be the backend's. The library is
  on this Mac (Hibernate Validator 9.1.3 in Laurel's Gradle cache), so a twenty-line Java program outside every
  repository called its `AbstractEmailValidator` on ninety addresses; the Swift tests are that table
  (`fix/p6-y6b-proofs/email-oracle.txt` and `Oracle.java` in the review folder). It needs the validator's jar,
  `jakarta.validation-api` and `jboss-logging` on the class path, no network and no credentials.
- **What a hosted test can and cannot read.** `WindowStand.texts(under:)` reads `UILabel`s: a SwiftUI `Text` is
  not one, so a page of SwiftUI words is not found that way (a first camera test was written so and never
  ran). What is read instead: UIKit's own views (`UIScrollView` behind a SwiftUI `ScrollView`: its bounds and
  content size told the popup's two layouts apart), and the logic moved out of the view (`CameraGate`). A
  `ViewThatFits` makes views for the child it chose only: the popup that fits holds no `UIScrollView`.
- **"Unchanged" is two PNG files with one hash.** To show that a short popup draws as before, the test kept a
  copy of the former layout, drew both over the same black screen and wrote both: `shasum` printed the same
  hash for each pair. A pixel comparison in the same test (`Picture.difference`) reported a box, taken a moment
  apart while the glass settled; the files written after it were equal. Compare what was written.
- **A URL remembers its file's size.** `url.resourceValues(forKeys: [.fileSizeKey])` answered the size of the
  file that stood at that URL the first time it was asked, after the file had been replaced: the video
  preparer judged a second export by the first one's weight. `FileManager.attributesOfItem(atPath:)` asks the
  file system. The step's own test found it.
- **The fixture clip turns presets upside down.** Two seconds of 320x180 weigh 24 kB at the 1280x720 preset and
  44 kB at low quality, and the system's estimate for it is megabytes: a test of "the next preset is smaller"
  measures which of its two presets weighs more instead of assuming it.
- **Pictures.** One throwaway walk, launched four times (English and Russian, the default size and
  `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL`, always `-hold-popups`), with
  `TEST_RUNNER_SHOT_DIR`, `TEST_RUNNER_SHOT_LANGUAGE` and `TEST_RUNNER_SHOT_TYPE_SIZE` as a prefix of the
  command; entry buttons found by what their labels contain, the rest by identifier. Three at a time side by
  side at 330 px (`ffmpeg ... hstack`) stay under the 1000 px a read is allowed and keep AX XXXL text readable;
  default-size text needs the top of the screen cropped first. The walk and the hosted pictures' test are kept
  as text in `fix/p6-y6b-shots/`; both were deleted from the tree and the device shut down and booted.
- **Seen red.** Every fix taken out at once (`fix/p6-y6b-proofs/mutate.py`: 23 mutations in 17 files, the files
  put back and the tree's diff compared by its hash): 39 tests failed, 115 issues in 192 tests (`red-all.txt`).
- **The runs (2026-12-26, 01:38 to 02:57, on `p2-b`, each test run alone under the lock, under `caffeinate`;
  lint and the whole compile once more at 08:08 on the same sources).** `./scripts/ci.sh lint`: OK
  (`build/results/y6b-lint.log`). `./scripts/ci.sh build` with the app's intermediates removed first: BUILD
  SUCCEEDED, 1,628 `SwiftCompile` lines, and `grep "/lily/.*: warning:"` over `build.log` prints nothing.
  `./scripts/ci.sh unit`: **6,225 tests in 856 suites passed** in 222.3 s (6,167 in 849 on the merged tree);
  the run before it had one test red, which pinned an overlong address that the email rule now calls invalid
  first (adapted). UI by class, each a `test-without-building` from one `build-for-testing` of the final tree,
  by their `Test Case ... passed` lines, no rerun: `LilySettingsTests` **9 of 9** (215 s), `LilyProfileTests`
  **13 of 13** (480 s), `LilyPremiumTests` **6 of 6** (215 s), `LilyEventEditTests` **11 of 11** (558 s, with the
  new map walk), `LilyStateTests` **3 of 3** (68 s), `LilyChatTests` **25 of 25** (880 s), `LilySignInTests`
  **28 of 28** (695 s; the email rule guards its forms). Earlier, on the tree after the map's fix, the smoke
  walk `testCreatingAGameOpensItsDetailAndShowsItOnHome` (the picker is unchanged since).
- **Not run:** `release-build`, the rest of `LilySmokeTests`, the coach classes (their camera page is behind a
  camera no simulator has), the iPad, `ci.sh all`. **Only a phone settles:** the refused camera's page and the
  system's question before it, a three-minute clip's export, VoiceOver's reading of a popup, the map's
  location button in the picker, a subscription changed on the store's own page.

## 2026-12-26: the app's half of the backend's changes (step Y8): a merged tree proven first, the service lost mid-step, a begun game for a walk

- **The merged tree first.** `review-fixes` at 5245e833 was a merge of the two fix tracks nobody had compiled.
  Before any change: `ci.sh lint` OK, `ci.sh build` succeeded with no warning under `lily/`, the three targets
  built for testing, and `ci.sh unit` passed **6,356 tests in 874 suites** (228.8 s): track 1's 6,298 plus the
  58 of track 2's step. The merge broke nothing.
- **The simulator service was lost at 11:13 to 11:23**, during the step's first test runs, the Mac up for days:
  `xcodebuild` reaches no device ("CoreSimulatorService connection became invalid", only the placeholder
  destinations), launchd logs `failed lookup: name = com.apple.CoreSimulator.CoreSimulatorService ... error = 3`
  and XPC bundles `tainted with reason "missing root"`, while `simctl` still lists the device booted: the state
  of 2026-11-24, 12-12, 12-16, 12-20 and 12-23. Only a reboot clears it; the service was not touched, and the
  Mac's test lock was not held while waiting. From there every change was proven by `ci.sh lint` and by the
  recipe of 2026-12-12 (`xcodebuild build-for-testing -destination 'generic/platform=iOS Simulator'
  -IDEBuildingContinueBuildingAfterErrors=YES ARCHS=arm64`, whose one error is the asset catalog's "No
  available simulator runtimes"); a step's own check is that the object of every new file was written
  (`find build/DerivedData/Build/Intermediates.noindex -name '<File>.o' -newer <a file changed last>`), since
  the build ends in that error either way.
- **What ran before the loss:** one whole unit run on the first item's first code: 6,356 tests, 14 issues, every
  one an older test naming the refusal or the copy the item changed; adapted since.
- **Owed after the reboot, on the tree as it stands:** `ci.sh build` and the warning grep, `ci.sh unit` (the
  step adds about a hundred tests to the 6,356), the UI classes `LilyChatTests`, `LilyGroupChatTests`,
  `LilyGroupsTests`, `LilyTournamentTests`, `LilyEventEditTests`, `LilyProfileTests`, `LilySmokeTests` and
  `LilyRosterTests` (its leave sentence changed), and the screenshots, English and Russian, of the three things
  drawn differently: the leave alert's sentence, the match sheet's correction, the edit form's fixed start.
- **`-mock-begun-game`** (`AppConfig.LaunchArguments.mockBegunGame`, with `-mock-events`): the game of
  `-mock-hosted-game` ("Thursday futsal", hosted by the caller) began an hour before the launch, so the edit of
  a game that began can be walked. The mock's clock is the launch's instant: no mock game begins by itself.
  `MockHostedGame(arguments:)` reads both flags; the begun one wins.
- **Two things a test of a paged list needs.** A fake that answers pages by cursor
  (`FakeEventRepository.pagesByCursor`, `requestedCursors`) and otherwise answers its one `result` as the one
  page, so the older tests of both owners ask as they did; and a mock whose page size a test can lower
  (`MockEventRepository(pageSize:)`), because the mock world never holds fifty of anything.

- **Step Y7 (2026-12-26): the runs, a launchd out of file descriptors, and a menu item over glass buttons.**
  - **xcodebuild lost the simulator service at 11:13 and did not get it back.** Every `xcodebuild` started
    after that logged `CoreSimulatorService connection became invalid` and `Unable to find a device matching
    the provided destination specifier`, in both fix worktrees, while `xcrun simctl list` still answered and
    the service's process (running since the day before) was alive. The unified log names the cause:
    `launchd` itself logs `assertion failed: ... libxpc.dylib ...: 0x18` (24, too many open files) while it
    sets up each new `xcodebuild`'s domain, then `failed lookup: name = com.apple.CoreSimulator.CoreSimulatorService,
    requestor = xcodebuild[...], error = 3: No such process`. None before 11:13, a dozen a minute after
    (`/usr/bin/log show --predicate 'process == "launchd" AND eventMessage CONTAINS "assertion failed"'`; in
    zsh `log` is a builtin, call `/usr/bin/log`). The Mac had been up 26 hours with two tracks starting
    `xcodebuild` hundreds of times. Nothing was done to the service (never `launchctl`, never `pkill`): **a
    reboot is the fix, and it is the owner's.** No build completes meanwhile, the generic one included:
    `ci.sh release-build` fails at `Assets.xcassets` ("No available simulator runtimes for platform
    iphonesimulator": the asset catalog compiler asks the service for a runtime). `ci.sh lint` runs.
  - **A context menu's item over glass buttons.** `XCUIElement.tap()` and a tap by coordinate at the middle of
    a menu item were both lost when a glass capsule of the content lay under that point; a tap beside it
    landed. A walk that must tap such an item retries (`LilyPeopleTests+Moderation.swift`, `choose(_:until:)`);
    the question for the product is open in `inbox-people-and-push.md`. `openContextMenu(on:until:)` then an
    immediate `tap()` is fine where the menu covers plain rows.
  - **What ran before that, on device `p2-b`, every test run under the Mac's lock.** The merged tree
    (`7225c227`) as it stood: lint, a whole `ci.sh build` (1,638 `SwiftCompile` lines, no app warning), 6,298
    unit tests in 867 suites. With the step's changes: the whole unit target once, **6,398 tests in 880
    suites, one issue** (the tournament mock answered "team is full" before the organiser's removal; fixed)
    and then the four suites around it, 27 tests, green; `LilyPeopleTests`' two new walks (the profile's once,
    the invite card's twice); `ci.sh lint` on the final tree. **Not run, for want of the service:** the whole
    build of the final tree (the no-warning claim rests on incremental batches, which do not prove it), the
    whole unit target after the last refactors (`MockModerationRepository.report` split in three, two cases of
    `AppError` on one line), and the seven UI classes of the step.
  - **A scratch helper that ended a run at its limit used `pkill -f "derivedDataPath build/DerivedData"`**,
    which matches the other worktree's `xcodebuild` too (it never fired); `build/y7/limited.sh` now ends its
    own process tree only. A helper that kills by pattern must name the worktree.

## 2026-12-26: the review's test gaps (part 8): one launch a test, a pinned language, an explained flake, twelve walks nobody ran

Written and compiled, not run: by the owner's word of this date a step proves only that the tree compiles and
lints, and the one full test flow runs before the merge to `main`. What follows is for whoever reads that run.

- **One launch a test (LT2-04).** `LilyUITestCase.setUpWithError` no longer launches. `app` is a computed
  property over a private `XCUIApplication` and launches on its first read; `relaunch(appending:)`,
  `relaunch(appendingArguments:)` and the new `relaunch(withArguments:)` terminate only an app that was launched.
  A test that starts with a relaunch (123 of 284 by a script over the test bodies: `relaunchAsGuest()`,
  `-mock-coach`, `-mock-attachment-picker`, `-mock-premium …`, `-hold-popups`) starts the app once, in its own
  scene; every other test starts it with the default arguments as before, at its first line that reads `app`. A
  new walk never writes `app.terminate()` / `app.launch()` itself: it calls `relaunch(withArguments:)`, as the
  three walks that did now do. What a red run of this change looks like: a first `waitForExistence(timeout: 5)`
  right after a relaunch, since that wait now follows a cold launch.
- **The unit run names its language (LT1-01).** `run_unit_tests` passes `-testLanguage en` (`UNIT_TEST_LANGUAGE`);
  the region stays the simulator's, as in the UI tests. `UnitRunLanguageTests.theHostReadsItsCopyInEnglish` fails
  by name where the host still prefers another language (a run started from Xcode on such a simulator). Unproven
  until the full run: that `-testLanguage` reaches the hosted Swift Testing process.
- **The 2026-10-23 flake is the test's own race (LT1-07).** `concurrentSyncsRegisterOnce` started both syncs as
  `async let` and released the hold once one registration was recorded, which the first sync alone satisfies;
  `PushCoordinator.settle(for:registering:)` joins a registration only while one is in flight, so a second sync
  arriving after the release asked for a token of its own (`tokenRequestCount` 2). The test now starts the
  second sync only once the first one's PUT is held, drains, then releases.
- **No unbounded waits (LT1-09, review4-core #4).** The four `while … { await Task.yield() }` loops are
  `settle(until:)`; `ChatViewModelHeldSendTests` carries `.timeLimit(.minutes(1))`. A hang is a named failure.
- **Three assertions that could not fail (LT2-14).** `waitForDistance(to:on:)` (`LilyUITestCase+Distance.swift`)
  matches `<place> · <number> <km|m|mi|ft|yd>` on a tile's label: " m" alone is in "12 members". The iPad's
  split-view walk waits for the window to turn before and after its checks. These three read the screen for
  the first time in the full run.
- **A test in an extension needs no `@objc` (LT2-02).** `XCTestCase` is `@objcMembers`, which covers a subclass's
  extensions; 38 extension walks have always run without the attribute. The sentence saying otherwise stands in
  43 comments still (removed from all 52 that held it by then, 2026-12-26, the follow-up below; the attributes
  stay); this step's six extension files carry neither it nor the attribute.
- **Twelve new walks** (the list, with each one's fixture, is in the fix log `fix/part8-lily.md` of the review's
  folder): the new class `LilyChatBubbleTests` (a line reported (that walk removed 2026-12-27 with the report of a message), its sender blocked, an own line deleted, a failed
  line sent again and deleted, the page before the newest read by scrolling) in shard 10; a video sent and its
  player opened (`LilyChatTests+Video`: the mock picker's "Camera" hands over the bundled clip, so a video needs
  no camera); a disputed result (`LilyTournamentTests+Dispute`); a group renamed and deleted by its owner
  (`LilyRosterTests+Manage`); a restore that finds nothing (`LilyPremiumTests+Restore`); the coach's cancel of a
  confirmed session (`LilyCoachingTests+Cancel`); the system's library page without the stand-in pick
  (`LilyProfileTests+Library`). `sendTheReport(titled:)` and `assertTheBlockIsAsked(about:)` are shared now
  (`LilyUITestCase+Moderation.swift`). What the mock world cannot walk: a retry that lands (a "!fail" line never
  goes through; the second popup is the proof a send went out), a picture picked inside the system's library.
- **Shards.** Estimated on the table of 2026-12-24 with about half a minute a walk and 3.5 s saved for each test
  that used to launch twice: 1 about 16.0, 2 about 16.9, 3 about 14.5, 5 about 16.8, 7 about 15.3, 8 about 17.5,
  10 about 16.5 Mac minutes. Owed with the full run: the per-class times, and with them whether shard 8 keeps
  `LilyRosterTests`.
- **`ci.sh` and the catalog check.** `ui_test_classes` reads subfolders and follows a class that derives from
  a test class (LT2-06); `check_app_folder` names the data sets the catalog may hold (LT2-15); a shard runs the
  newest `.xctestrun` (LT2-17); on GitHub a test that passed only on its retry is an annotation and a line of the
  step summary (LT2-18). `l10n-check.py` reports an empty value, a shipped language's value not marked
  `translated`, and a usage text that differs from the catalog's English (LT2-10, LT2-11): it found the location
  text saying "games" in the project and "events" in the catalog, and the project now says "events".
- **Unit suites added:** `MockTournamentManualMemberTests` (8), `AppDependenciesRealWiringTests` (4),
  `UnitRunLanguageTests` (1), `PickReadingTests` (4), `PhotoPagePathTests` (3), and single cases in four suites
  (a refused photo ticket on the profile and for a coach, the event invite's realtime envelope, the root's
  removed-room wiring).

- **The mock world and Release (2026-12-26, XE-07, in part).**
  - **What is behind `#if DEBUG` now:** the composition root's mock wiring (`Repositories.mock`,
    `GroupRepositories.mock`, `CoachRepositories.mock`, `PremiumWiring.mock`, `PhotoWiring.mock`, the mock
    branches of `makeAuthService`, `makeLocationService` and `makeRepositories`, `MockCoachOptions`,
    `MockPremiumScene`) and the mocks no Release-compiled code names: `MockAuthService` with `MockAuthBehavior`,
    `MockLocationService`, `MockPushRegistrar`, `MockDeviceRepository`, `MockFeedbackRepository`,
    `MockProfileRepository`, `MockUserRepository`, `MockUserFixtures`, `MockPremiumRepository`,
    `MockPremiumPurchaser`, `MockPremiumTransaction`. A Release build holds no path that builds the mock world.
  - **`AppDependencies.makeMock()` stays in every configuration and traps in Release.** `#Preview` bodies are
    compiled in Release too, and 94 of the 184 previews call it; wrapping them means editing every feature's
    views. (Superseded 2026-12-26, the follow-up below: the previews are behind `#if DEBUG`, and `makeMock`
    with them; nothing traps.)
  - **`AppDependencies.init` takes `premium:` and `photos:` from its caller.** Their in-memory defaults were
    the one place the initialiser itself named the mock world; four test roots pass them now.
  - **Left:** the 62 mock files of chat, events, groups, group chats, tournaments, coaches and realtime, and
    the shared ones they name (`MockPhotoStore`, `MockPhotoArt`, `MockInbox...`, `MockUsers`,
    `MockGeocodingService`, which four view models default to); the landing's `IntroFixtures`, which draws the
    miniatures from the events, chat, groups and tournaments fixtures in Release on purpose; the three
    `MockAttachment...` data sets in `Assets.xcassets` (about 340 KB; an asset catalog has no per-configuration
    membership: they would move to a debug-only catalog); the previews. With those wrapped, `makeMock()` can go
    behind `#if DEBUG` too. (Done 2026-12-26 but for the three data sets: the follow-up below.)
  - **Proof:** `xcodebuild build -configuration Release -destination 'generic/platform=iOS Simulator'` of the
    app compiles (`build/results/step-release.log`), beside the Debug `build-for-testing` of the three targets.
- **Nothing watches the Swift packages (2026-12-26, XE-14, recorded, not built).** (Superseded the same day: the owner chose the monthly job, see "A monthly job watches the Swift packages" at the end of this file.) Dependabot covers
  `github-actions` alone and its `swift` ecosystem needs a `Package.swift` the project does not have; the 30
  resolved packages (Amplify 2.61.0, aws-sdk-swift 1.7.60, aws-crt-swift, swift-nio-ssl) are as pinned on
  2026-09-22. Two ways: a monthly CI job that resolves the packages on a scratch copy without `Package.resolved`
  and fails on a diff, or a named person who reads Amplify's and aws-crt-swift's releases each month. The
  owner's to choose; a job is unproven until it has run on a runner.
- **Two suites that no longer wait on a clock (2026-12-26, LH-12, LG2-08).** `LaunchAnimationsTests` is
  serialised and hands `freeze` its own scheduler, so the fallback's test passes on the fallback's block alone;
  `DeadlineTests` (new) holds its sleeps (`HeldSleep`).

- **The follow-up after the merge (2026-12-26, part 11; lint and two compiles, nothing run).**
  - **The rest of the mock world is out of Release (XE-07).** Every `Mock*.swift` under `lily/` is now behind
    `#if DEBUG`: 62 files whole (the mock repositories of chat, events, groups, group chats, tournaments,
    coaches and realtime, and the shared ones they name: `MockPhotoStore`, `MockPhotoArt`, the inbox mocks,
    `MockCoachingNotices`, `MockGeocodingService`), `MockUsers` with the rest of its file, and all 184 previews
    (one `#if DEBUG` round each `#Preview`). `AppDependencies.makeMock` went behind it with them, so nothing
    traps in Release any more. What stays in every configuration is what the landing's miniatures are drawn
    from (`IntroFixtures`, on purpose): the mock feed's templates and `MockEventFixtures.make(now:count:)`,
    the six group templates with `MockGroupFixtures.ref(for:)` and `memberID(for:)`, the Kickers Cup
    (`MockTournamentFixtures.kickersCup`, its teams, `Result`, `entryID`) and `MockChatFixtures.senders`; the
    rest of those four files is behind `#if DEBUG` inside the type. `nm` on the Release binary: 132 lines
    name a mock (it was 4,330), all of `MockGroupFixtures`, `MockEventFixtures` and `MockTournamentFixtures`
    but two of `Coordinate.aroundMockCenter`; no repository, store, uploader or transport.
  - **No initialiser defaults to a mock (LG2-01's "better still").** The geocoder was the last:
    `AppDependencies.init` and five view models (`CreateEventViewModel`, `EditEventViewModel`,
    `CreateGroupViewModel`, `CreateTournamentViewModel`, `CoachPageViewModel`) take theirs from the caller, so a
    forgotten argument is a compile error; `makeGeocoder` answers the mock in debug builds alone. 23 test
    constructions name `MockGeocodingService()` themselves.
  - **`ci.sh lint` holds it** (`check_mock_world_is_debug_only`): a `Mock*.swift` with no `#if DEBUG`, or a
    `#Preview` outside one, fails the lint. The Release build (`ci.sh release-build`) catches a preview or a
    default argument that names a mock; only the lint catches a new mock file nobody names.
  - **Left: the three `MockAttachment...` data sets** (about 340 KB) still ship. An asset catalog has no
    per-configuration membership; a debug-only catalog needs a build setting in the project file and a second
    catalog under `lily/` (which `check_app_folder` refuses), and the asset catalog does not compile on this
    Mac at all (no simulator runtime), so the move could not be proven here.
  - **The previews' root in tests leaves nothing behind (LT1-13).** `AppDependencies.makeMock(defaults:)`; the
    31 test call sites go through `makePreviewDependencies()` (Support), which hands it `makeTestDefaults()`.
  - **Whole-sentence log assertions: the debt as it stands (LT1-14).** The rule (`AGENTS.md`, Logging) is count
    plus fragment. 58 assertions in 34 suites still compare a whole line
    (`grep -rnE '(messages\(in:[^)]*\)|[lL]ogs\([^)]*\))(\.contains\("| == \[")' lilyTests`). They were not
    reworded (each needs a run to settle its count), and no exception was written into the rule: before a log
    line is reworded, grep `lilyTests` for its words, which finds a whole sentence as well as a fragment.
  - **`@objc` on an extension's test (LT2-02).** The false sentence is out of all 52 comments that held it; the
    110 attributes stay (redundant, harmless).
  - **Comments (LDOC-09, the rest).** Dates, "(round 5)" and "the owner's third design round" are out of the
    comments of the app and of both test targets; what is left under the finding's two greps is fixture clocks.
  - **Three isolation warnings of the test target** (`@Test(arguments:)` over a main-actor static) are gone:
    the fixtures are `nonisolated`. The three `init(frame:)` deprecations stand.
  - **The contracts' citations.** The docs step's check (`fix/part9-tools/cites.py` of the review's folder)
    was run on the merged tree: see the fix log `part11-lily-followup.md` for the count before and after.

- **The build answers the export-compliance question itself (2026-12-26, LT2-09; the owner's answer A12: standard
  encryption only).** `INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO` in the app target's three configurations
  (Debug, Release, Staging): Xcode has a build setting for this key (`CoreBuildSystem.xcspec` of Xcode 26.6 lists
  it), so it is a setting and not a line of `lily-Info.plist`. Without it App Store Connect holds every upload in
  "Missing Compliance" until the question is answered by hand. What the declaration rests on: the app speaks TLS
  through URLSession and Amplify, keeps its session in the Keychain and only hashes with CryptoKit (SHA-256, and
  MD5 for a purchase's account token); it holds no cipher of its own. A package or a feature that adds one (end-to-end encrypted chat, say) makes the answer
  wrong and needs the owner again. `ExportComplianceTests` reads the key from the hosted app's plist (the Debug
  build); `ci.sh lint` (`check_export_compliance`) fails unless as many configurations set it as carry the app's
  bundle id. Written and compiled, the test not run.

- **A monthly job watches the Swift packages (2026-12-26, XE-14; the owner's answer A23). Tried once on this Mac,
  never on a runner.** `.github/workflows/package-updates.yml` runs `scripts/package-updates.py` at 05:17 UTC on
  the 3rd of each month, and by hand (`workflow_dispatch`). It supersedes the entry of this date above ("recorded,
  not built").
  - **What it does.** It reads `Package.resolved` (thirty pins) and asks each package's repository for its tags
    with `git ls-remote --tags --refs`: no token, no GitHub API (so no API rate limit), nothing but git and
    Python's standard library on an `ubuntu-24.04` runner. A release is a tag that is exactly `1.2.3` or `v1.2.3`.
  - **Pre-releases never fail it:** a tag with anything after the three numbers (`2.0.0-beta.1`, `-rc1`,
    `+build`) or any other name (`nightly`, `1.2`) is not a release and is not compared, as the resolver would
    not take it either.
  - **When it fails.** A package is behind when a newer release of the MAJOR version it is pinned at exists:
    that is what an update in Xcode can take. Also on a pin that is no release (a branch, a pre-release), a
    repository whose tags cannot be listed, and a `HELD` entry that names a package the project no longer has.
  - **What it says without failing,** because no update of this project changes it: a newer major version (a
    migration), and a package that another package pins to one exact version. Those are `HELD` in the script
    with their holder: `aws-sdk-swift` and `sqlite.swift` (amplify-swift's manifest says `exact:`), `smithy-swift`
    (aws-sdk-swift's does) and, since 2026-12-27, `swift-toolchain-sqlite` (SQLite.swift's does; the entry of
    that date). aws-sdk-swift publishes almost daily, so without this the job would be red every
    month with nothing to do. A held package moves when its holder does, and the holders are watched.
  - **What a maintainer does when it fails.** (1) Read the step's log: one line a package. (2) In Xcode, File >
    Packages > Update to Latest Package Versions (or delete `Package.resolved` and run `xcodebuild
    -resolvePackageDependencies -project lily.xcodeproj -scheme lily -skipPackagePluginValidation`). (3) Read
    the release notes of what moved, Amplify's and aws-crt-swift's first: they hold the tokens and speak TLS.
    (4) `./scripts/ci.sh all`, since the packages are the sign-in path. (5) Commit `Package.resolved` alone and
    run the workflow by hand: green. (6) A package still behind after the update is held by a parent's manifest
    (read the parent's `Package.swift` in `build/DerivedData/SourcePackages/checkouts/`): add it to `HELD` with
    its holder in the same commit. An entry in `HELD` is a statement about someone else's manifest; when Amplify
    stops pinning exactly, remove it, or the package goes unwatched.
  - **Safety.** `permissions: contents: read`, no secret, the checkout pinned by commit and with
    `persist-credentials: false`. git is asked from outside any repository with no system or user configuration
    and no credential helper, only `https://` locations, behind `--`, 60 s a repository. Nothing a repository
    answers is printed except numbers parsed from its tags; git's own complaint is printed as printable ASCII
    on one line, cut at 200, with no two colons together (a workflow command).
  - **GitHub's own rules that bite.** A scheduled workflow runs from the default branch only, so this starts
    when `review-fixes` reaches `main`. Its failure is mailed to whoever last changed the `cron` line. In a
    public repository GitHub switches schedules off after 60 days without a commit.
  - **The first run will fail.** The one run on this Mac (2026-12-26, 18 s) found 21 of the 30 behind, the pins
    being those of 2026-09-22: amplify-swift 2.61.0 (2.65.0 is out), aws-crt-swift 0.64.1 (0.64.6), swift-nio-ssl
    2.37.5 (2.39.1), swift-nio 2.103.0 (2.106.1), swift-certificates 1.20.0 (1.23.1), swift-asn1 1.7.3 (1.8.1)
    and fifteen more; three held (aws-sdk-swift 1.7.60 against 1.8.55, smithy-swift, SQLite.swift) and one new
    major (swift-crypto 5.4.0 against 4.5.2). The update itself is not part of this change: it moves the sign-in
    path and needs the full test flow.
  - `scripts/test_package_updates.py` (20 cases over fixtures, no network) runs in `ci.sh lint` and as the
    workflow's first step.

## 2026-12-26, the night: no tracked file names a login in a path (review finding LT2-16, the owner's answer A13)

- **Why.** A path under the home folder holds the login name of whoever wrote it, and a tracked file carries it
  into every clone. The history was rewritten once to keep the owner's identity out of it (2026-09-28); the
  notes and the guide then put a personal identifier back, in two shapes: a folder under `/Users` (the sibling
  checkouts, a worktree, one evidence folder), and the folder Claude Code names after a checkout's path, the
  path with every `/` written as `-`, which every pointer to the plans and the review reports went through.
- **What changed.** One pass over the tracked text files (`git grep -I --untracked`, so a new file counts too):
  171 lines in 33 files held such a path before (8 lines, 9 paths, of the first shape in 5 files; 164 lines, 165
  paths, of the second in 33), none after. The files: `AGENTS.md` (3 lines), `CLAUDE.md` (1), 17 notes, 11 files
  of `docs/notes/egm-history/` (substituted only: their heads and everything else are as they were), and 3
  contracts (`docs/egm/lily/Features/Inbox/Views`, `Features/SignIn/Views`, `Core/UI/Effects`). `README.md`,
  `scripts/`, the workflows and every Swift file held none, so no code, test or string literal was touched.
- **The neutral forms.** The home folder is `~`. The sibling checkouts are `../laurel` and `../rose`, as seen
  from the main checkout. Claude Code's folder for the main checkout is `<project>`, as in
  `~/.claude/projects/<project>/reviews/`; `CLAUDE.md` says what it stands for. All 165 uses of the
  placeholder stand inside a code span, so no renderer takes it for a tag.
- **The check** (`ci.sh lint`, `check_no_home_paths`, after the export-compliance check). It fails on a folder
  under `/Users` followed by a name, and on the dashed shape, in any tracked text file and in a new file that
  is not ignored; binary files are skipped (`-I`). Nothing is allowed to stay: there was nothing that had to.
  A placeholder (`/Users/<name>`) is not a name and passes. A failure prints `file:line` for the first twenty
  such lines and their count, never the line, which would put the name into a run's log. The check first holds
  its pattern to three lines it builds itself (two that must match, one that must not), so `ci.sh` holds no
  such path either. Outside a git work tree it says that it has nothing tracked to read and passes.
- **Proof** (this date, by hand, the check's function run alone): the tree passes; with a scratch note holding
  both shapes on one line and the first on another, exit 1 naming the two lines; the scratch file removed, it
  passes again; in a copy with no `.git` it says so and passes. A CI log pasted into a note will trip the check
  when it holds a runner's home path: write the path from the checkout's root instead.

## 2026-12-27: three lint checks refuse what they exist to refuse, and the watcher holds one more package (final review, Y-COACH-03, Y-COACH-02)

- **The mock check read one line.** `check_mock_world_is_debug_only` passed any `Mock*.swift` that held an
  `#if DEBUG` line anywhere, so a new mock with one helper fenced and its class outside went green and shipped in
  Release (the Release build fails only where release code names a fenced symbol). It now asks that the file
  stands whole inside one `#if DEBUG` (`is_fenced_whole`, an awk pass: the first line that is no blank, comment
  or import opens it, its `#endif` is the last line, no `#else` of its own). 75 of the 82 mock files do. The
  other seven are the landing's fixtures and are named: `MOCK_FILES_IN_EVERY_BUILD` (the one every build holds
  whole) and the new `MOCK_FILES_PARTLY_FENCED` (six, held to the old rule: an `#if DEBUG` line). A name on
  either list that no file carries fails, so a deleted fixture does not leave an excuse for the next file of
  that name. A new mock file belongs on neither list.
- **The data-set check read the catalog's top level.** `check_app_folder` globbed `Assets.xcassets/*.dataset`;
  a data set in a folder of the catalog shipped unnamed. It now reads `find ... -name '*.dataset'`.
- **The home-path check read a failing git as a clean tree.** `git grep ... | cut ... || true` took every
  failure for "no match". The status is kept: 0 a match, 1 none, anything else fails the lint. A tree whose
  `.git` git cannot read fails too; only a tree with no `.git` at all (an export) passes with "no tracked files
  to read", as before.
- **Proof, each by a mutation that was undone** (this date, `./scripts/ci.sh lint` whole, the build lock held
  while a scratch file stood under `lily/`): (a) `lily/Features/Coaches/Implementations/MockScratchRepository.swift`
  with a fenced helper and an unfenced class: exit 1, `... a mock file stands whole inside one #if DEBUG, from
  its first line of code to its last`; (b) `lily/Assets.xcassets/Scratch/Clip.dataset`: exit 1, `the asset
  catalog ships every data set it holds; ... is not one of: ...`; (c) git made to fail by its own settings for
  the one run, never by a changed repository: `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=grep.threads
  GIT_CONFIG_VALUE_0=-1` (grep dies, the rest of git works): exit 1, `git grep failed (exit 128): ...`; and
  `GIT_DIR=<a path that is no repository>`: exit 1, `git cannot read this work tree: ...`; a scratch note with
  a `/Users/<name>` path still fails as before. All scratch files removed; the tree passes (`==> lint OK`).
- **The watcher (Y-COACH-02).** SQLite.swift's manifest pins `swift-toolchain-sqlite` exactly (1.0.4; its
  repository is at 1.0.9), and amplify-swift holds SQLite.swift, so no update of this project moves it: the
  first monthly run would have failed on it and every run after. `HELD` now names it with its holder
  `sqlite.swift`; `test_package_updates.py` pins the entry, its note line and that the list names only
  packages the project resolves (22 tests). `aws-crt-swift` behind 0.64.6 is a true BEHIND and stays one.

## 2026-12-27: three walks of the full run and the lost tap on Block, each with its cause (final review's fix wave, the chat and network slice)

The full run before the merge (301 walks) failed six; three were this slice's, and one defect was known before
it. Each was traced to its cause before anything changed; the evidence is the run's own result bundles
(`xcrun xcresulttool export attachments --path <bundle> --output-path <dir> --test-id "<Class>/<test>()"`: this
Xcode attaches a screen recording per test and no hierarchy text, so frames were cut with `ffmpeg -ss <t>
... -vf scale=-2:800` and looked at small) and scratch walks on `p2-b`, deleted afterwards.

- **`LilyChatTests.testAnInviteLinkInAMessageOpensTheJoinSheet`: the app.** The composer held
  `...#MockMorningRunnersLnk` after three typings, the same letter lost each time. The field
  (`GrowingTextView.updateUIView`) wrote the binding's text over its own whenever the two differed. Inside an
  update a binding answers the text it was made with, not what its owner holds at that moment; an update that
  ran after the field had reported the next keystroke carried the older text and undid the keystroke. It
  happens where a second update follows the first closely: the keystroke that takes the composer onto its
  second line. One `NSLog` in the branch showed it on the first scratch run: `take view=29 binding=28` at the
  typing that came back as `...MockMrningRunnersLink` (the binding one letter behind the field, the field
  overwritten). This is the lost key of the 2026-12-05 and 2026-12-06 sections: more layout passes around a
  growing bar meant more late updates, and under load every update is late, which is why the full run, four
  simulators at once, lost the key three typings in three. The field now takes inside an update only a text
  its owner set (one it never reported and the last update did not see); a text that may be its own older
  report is left until the update is over, when the binding answers what the owner holds
  (`GrowingTextView.Coordinator.settle(_:on:)`; `GrowingTextViewTests`, three new). After the fix the same
  late update was seen and left alone (`settle view=29 seen=28 held=29`), 16 typings of the link lost none,
  and the walk passed. A person typing fast on a slow phone could have lost a letter the same way; nobody
  reported it.
- **`LilyChatBubbleTests.testALineThatDidNotGoIsSentAgainByATapAndDeletedFromItsMenu`: the walk.** It looked for
  the failed bubble's words among the static texts. A bubble that can be sent again carries the button trait
  (a tap on its words acts), so XCUITest lists the words as a `Button` and only the hint under them as a
  `StaticText` (the hierarchy, dumped by a scratch walk; the recording shows the words on screen from the
  first frame). The walk finds the bubble among the buttons and waits for it.
- **`LilyChatBubbleTests.testBlockingALinesSenderHidesTheirLines`: the walk.** It took "Famous last words." for
  Ayşe's line; `MockChatFixtures` gives it to Jonas (the tenth line, `senders[10 % 3]`) and "Weather looks fine
  for once." to Marta, so the question read "Block Jonas?" (the recording's last frames). The walk names the
  senders the fixtures name. Both walks were among the twelve written on 2026-12-26 and never run.
- **The first tap on Block in an invite card's menu: the system's hit-testing of glass under a menu.** The menu
  of the inbox's last card stands over the card above, whose Accept and Decline lie under the menu's second
  item. A scratch walk tapped the item's middle once: over the system's glass capsules (`.glassProminent`,
  `.glass`) the tap did nothing and left the menu open, and the second landed; over plain capsules
  (`lilyCardButton`) of the same place and size the first tap raised the question. Nothing of the app's sits
  between the menu and the touch, so the card's buttons changed, not the walk: `inbox-people-and-push.md`,
  this date. The walk taps Block once, at its middle, and would fail on glass again.
- **The runs (on `p2-b`, each under the lock).** The scratch walks, then `LilyChatTests/
  testAnInviteLinkInAMessageOpensTheJoinSheet`, `LilyChatBubbleTests` (all five), `LilyPeopleTests/
  testAnInvitesSenderIsReportedAndBlockedFromItsCard` and `testAPersonIsReportedAndBlockedFromTheirProfile`;
  the passing lines are in `final-review/fix-lily-b.md` of the review folder. A recipe worth keeping: a
  temporary launch argument that switches the old behaviour back on lets one build answer "before" and
  "after" (here the field's rule and the card's buttons), where two builds would cost ten minutes.
- **What the typing runs do and do not show (same date, for the invite link's walk above).** The scratch run
  that found the cause typed the link twelve times on the old rule and twelve on a first, wrong fix (take the
  binding's text only when it differs from what the field last reported or took). The old rule lost none of
  twelve there; the wrong fix lost one, and its log line is the one quoted above, the field already holding
  and having reported the 29th letter when an update brought the 28-letter text. So the loss was not
  reproduced on the old code in these runs: the cause rests on that line and on the three late updates the
  final rule was then seen to leave alone in sixteen typings. All of it on one simulator alone. The full run
  failed with four at once, and no run under that load was made on the fix.

## 2026-12-27: the other three walks of the full run, each with its cause, and a readout that hid the fault it looked for (final review's fix wave, the games and coaches slice)

- **`LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport`: the app.** "The panel ends above the tab
  bar" (830 > 791). The button of Discover's type filter read where it stands (`sourceTop`, a `@State`) only
  inside its popover's content closure, and since the clean-up of 2026-12-26 nothing in its `body` read any of
  its state; the closure then sees the value the body's last run left, which was the button still sliding in
  with the pushed screen's bar. The fix and the numbers are in `design-and-ui.md`, this date. The walk passed
  once on the faulty code, as the first walk of a run; what was different in that launch was not measured.
- **A readout that changes what it reads.** Two takes put the panel's three inputs into the filter button's
  accessibility value, so a walk could print them: eleven openings, in the order that failed, every one right.
  The value was read in `body`, so the body now depended on `sourceTop` and ran again each time the button
  moved, which is the fix. The third take changed no dependency: a line appended to a file under `/tmp` (a
  simulator's app writes to the Mac's own disk) from inside the popover's closure, where the values were
  already read, from the `onGeometryChange` action, which only writes, and from the body with a stored
  property alone. It showed the fault on every opening (five of five). So: a probe in a SwiftUI view goes where
  the value is already read, or writes without reading; a new read in `body` is a change of behaviour. A walk
  that passes with the probe and fails without it has said the same thing.
- **`LilyTournamentTests.testOrganizerCorrectsARecordedResult`: the helper.** `replaceText(in:with:)` put the
  cursor at 95 % of the field's width. A match's score field is 88 points wide inside a capsule that pads its
  text by 16 (`lilyField()`), so the tap fell 4 points from the edge, on padding that focuses nothing, and the
  typing failed for want of the keyboard (`LilyUITestCase.swift:219`). Every time: the walk was written on
  2026-12-26 and had never run. The helper now taps a fixed 24 points inside the trailing edge, waits for the
  keyboard focus as `enter(_:into:)` does and repeats the tap once (`fieldEdgeInset`, `waitForKeyboardFocus`).
  Ten other walks that replace a field's text were run on it and passed.
- **`LilyEventEditTests.testAGameThatBeganKeepsItsStartAndTakesANewTitle`: the walk, twice over.** It asked that
  the fixed start's label begin with "Starts"; the row carries the picker's own title, "When"
  (`AppBranding.Events.Create.startsAt`). Written on 2026-12-26, never run. And it opened the begun game from
  Home, where the mock listed it and Laurel does not: the mock's `upcoming` and `joined` now leave a begun game
  out (`events.md`, this date), and the walk finds it where its host does, in Profile's Activity.
- **The runs (on `p2-a`, each under the lock).** The three walks twice each, the first two after
  `LilyCoachingTests/testTheCoachWritesTheNotesOfAFinishedSessionAndEditsThem` and
  `LilyDiscoverTests/testCreatingAPublicGroupNeedsAPlaceThatTheDetailShows`, the orders the panel's walk failed
  in; the passing lines are in `final-review/fix-lily-a.md` of the review folder.

### 2026-12-30: the Release build is a CI job of its own

- **What failed.** The push of `306ca1dd` to `main` ended "The job has exceeded the maximum execution time of
  45m0s" in the first job, at the step "Release build"; no test failed and no UI shard started. The push of
  `b9fc6d93` on 2026-12-18 had ended the same way unnoticed. Step times from the public jobs list: "Lint, build for
  testing, unit tests" 29.6 and 30.1 minutes in the two cancelled runs (24.0 in the green run of 2026-12-03 on
  `9479555d`), "Release build" cancelled after 15.5 and 15.0 minutes (13.1 when green). The job had grown past its
  limit with the code: about 6,200 unit tests then, about 7,000 now.
- **The change.** `release-build` is a job beside `build-and-unit` (`.github/workflows/ci.yml`): it checks out,
  selects the Xcode, runs `./scripts/ci.sh release-build` and uploads its log (`test-results-release`). Nothing
  waits for it: the UI shards still need `build-and-unit` alone, so a release-only compile failure fails the run
  without holding the shards back. Both jobs select the Xcode through one composite action
  (`.github/actions/select-xcode`), which reports the developer directory the UI jobs take. `build-and-unit` may
  now run 60 minutes, as the UI jobs may, for a constrained runner; it needs about 31.
- **Not proven here.** A workflow cannot be run on this Mac: both files parse (`ruby -ryaml`), `./scripts/ci.sh
  lint` passes with its matrix check, and the first push shows the rest.
