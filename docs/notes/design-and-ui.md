# Design language, components and the aurora

> The design language as decided with the user, buttons, chips, the aurora and grain, iOS 26 layering, the intro pager and its slides, the app icon. Moved out of `README.md` and `CLAUDE.md` on 2026-10-17 and kept as written. The reference part describes the feature as the README did; the dated notes record decisions, lessons and the evidence behind them, newest last, so an older sentence can be superseded by a later one or by a marker such as "(removed 2026-10-14)". Read this file before touching the area; the rules that apply everywhere are in `AGENTS.md`.

## Reference (from the README)

- Landing screen: a swipeable intro of four full-page slides, each a plain statement of what the app does (the sports events to find near you, joining one in a tap, groups, tournaments; the groups and tournaments slides show only while their feature flags are on), each a framed miniature of a real screen drawn with the app's own components (the Explore feed over live upcoming events, an event's detail down to a Join with a ring pulsing out of it (`TapPulseCurve`: every frame read off a clock, so growth and fade never drift apart), a group room with its composer, a tournament's bracket with both semi-finals in), vertical page bars at the right edge, and the two ways in ("Explore events" and "Sign in") pinned under every slide, so one tap enters the app from any of them. Sign-in (Apple / Google / Email) is optional and lives in a half-height sheet; the email form (pushed inside it, no grabber over its back button, no field focused on its own so nothing moves until the user taps one) signs in, signs up, and takes the 6-digit confirmation code Cognito emails (with "Resend code" and "Back to sign in"); a confirmed account whose sign-in then fails goes back to the sign-in step with its email and password kept, since the pool refuses a second confirmation.

### App icon

The icon is generated, not drawn by hand: `swift scripts/make-app-icon.swift /tmp/icon` renders a lowercase "i" whose stem
is a drawn rounded rectangle (90 % of SF Pro Rounded Heavy's "ı" width, corners at 42 % of it) and whose dot is a ball
with red seams, the letter of the name and the ball for the sport, shaded cream to rose at 85 % on a warm graphite field
with the accent glowing out of the letter, at 1024 pt in the light, dark and tinted appearances iOS asks for
(`final-any/dark/tinted.png`), plus the same icon as two layers for Icon Composer and a strip of the three at home-screen
sizes (`preview-strip.png`). The typeface is read from the Mac at render time; only the PNGs ship. It was chosen on
2026-10-09 from a grid of typefaces and colourways, after two spark icons were rejected, and recut on 2026-10-18 (the
second-cut bullet below). The shipped files live in
`lily/Assets.xcassets/AppIcon.appiconset` as `AppIcon.png`, `AppIcon-Dark.png` and `AppIcon-Tinted.png`; they are opaque,
as the App Store requires. Judge a change on a simulator's home screen (`xcrun simctl install`, then a screenshot), not in
the asset catalog.

- **Branding lives in `Config/AppBranding.swift`:** app name, tab titles, the two landing buttons (the slides' copy is `AppBranding.Intro` in `AppBranding+Intro.swift`), empty states, sign-in and profile copy, button titles. `AppBranding.Events` holds the capacity copy ("Full", "N spots left" on compact cards, "N of M joined" under the capacity bar; for a game that allows extra players "N more needed" / "N joined" and "N joined · M needed", for one without a limit "N joined", in `AppBranding+Capacity.swift`) and `SportEvent.availabilityText` / `capacityText` are the only formatters, so the map's preview card and the capacity bar cannot disagree. Change copy there and every screen follows; UI tests match on the same literals.
- **Colors** are asset catalog colorsets with light and dark variants, exposed via generated symbols (`Color.lilyAccent`, `Color.lilySecondary`, `Color.lilySurface`, ...). Rust-leaning red `#B72734` is the accent, maroon `#5E0C26` the deep tone behind it, and the aurora core keeps the original raspberry `#B31B3F` in its own colorset (`LilyAuroraCore`) so the accent can be retuned without moving the background; amber (`lilySecondary`) is used sparingly for event-type chips, the hero badge and the "nearly full" capacity state.
- **Buttons are native iOS 26 controls.** `lilyProminentButton(sizing:)` (accent `.glassProminent`) and `lilyGlassButton(sizing:)` (plain `.glass`; superseded 2026-12-03: the smoked `.glass(LilyTheme.glass.interactive())`) (2026-12-04: the plain `.glass` again, over a dark `glassUnderlay(in:)`) in `Core/UI/Components/ButtonModifiers.swift` set the capsule shape, `.controlSize(.large)`, `.buttonSizing(.flexible)` (full width) or `.fitted` (hugging) and the button font; nothing puts a frame on a capsule button's label, so every capsule has the system's 50pt height and padding and grows with Dynamic Type. Text fields use `DesignTokens.Layout.fieldHeight` (50pt) to match the button under them, and text-only (`.borderless`) buttons get a 44pt tappable area through `tappableLabel()` (superseded 2026-11-01: `lilyTextButton(font:color:)`, ink, the hit area built in). The `.glass` style colours its label from the tint, so ink labels (landing "Sign in", provider buttons) pass `labelColor: .lilyInk`; "Sign out" keeps the red on purpose (the glass button moved into Settings as a `lilyTextButton` text action 2026-11-07). Provider buttons centre glyph and title like the system Sign in with Apple button, and the spinner takes the glyph's place while loading (superseded 2026-11-29, the third round below: no button draws a spinner, a running sign-in is said by the button's accessibility value; a `ProgressView` anywhere fails `ci.sh lint` since 2026-12-10). The landing shows two stacked full-width capsules (prominent "Explore events", glass "Sign in") inside one `GlassEffectContainer`, pinned under the intro pager so every slide offers them.
- **Typography:** SF Pro only, with tight tracking on the wordmark (removed 2026-10-17) and headline (sizes and tracking in `DesignTokens.Typography`).
- **Aurora background** is a 4x4 `MeshGradient` in a 30 fps `TimelineView`, in the spirit of the Raycast home page: a near-black surface with soft luminous red glows and a whisper of grain. Two maroon masses, upper-left behind the headline and lower-right behind the button, are joined by a thin diagonal with a darker valley on either side (`AuroraPalette.roles`), drawn with bicubic smoothing so no cell edge shows. Corners are pinned, edge points slide along their edge, interior points wander on paths that sum three sines drawn from four incommensurate periods (19, 23, 29, 37 s) with golden-angle phase offsets. The red visibly flows because a brightness ripple travels down the main diagonal every 29 s and a weaker one crosses the other diagonal every 41 s (`AuroraGeometry.cellIntensities`), while the raspberry core, kept on the top edge so its peak never swallows the red headline line, breathes every 23 s (superseded 2026-12-03: the drift periods are 7, 9, 11 and 13 s, the ripples pass every 11 s and 17 s, the core breathes every 9 s) (those superseded 2026-12-04: 4, 5, 7 and 9 s, 6 s and 11 s, 5 s). The whole background fades in from nothing over 3.5 s (ease-in-out) once per launch, on the wall clock (`AuroraReveal`): every instance reads the same curve, so a tab, a push or a sheet that appears mid-fade continues it instead of restarting from black. Numbers live in `DesignTokens.Aurora`; the math lives in `Core/UI/Effects` (`AuroraGeometry`, `AuroraPalette`, `AuroraReveal`, `FilmGrain`) and is unit tested; `LilyTheme` maps roles to asset colors and the view only draws. Every screen adds live film grain: 12 seeded 128 px noise tiles with a squared distribution (sparse bright speckle, blacks stay black), generated once, drawn at 2 device pixels per noise pixel without interpolation and cycled at 12 fps (a slow shimmer, not a boil), blended `plusLighter` at 5%. Content screens draw the mesh at `contentIntensity` (0.55) (superseded 2026-12-22, the entry of that date below: `contentIntensity` is 1 and a content screen draws its own layout, `AuroraBackground(layout: .content)`, not the landing's two masses joined by a diagonal), the landing at 0.85, the launch screen at full strength (the launch screen removed 2026-10-17). Reduce Motion freezes the first frame and shows it at once. The app is forced to dark mode via the `INFOPLIST_KEY_UIUserInterfaceStyle` build setting; colorsets keep their light variants for when the light theme returns. Phases are reduced modulo their period in `Double` before becoming `Float`: `timeIntervalSinceReferenceDate` cast to `Float` only resolves steps of several radians, and the old mesh stood still for a minute at a time.
- **Liquid Glass layering.** Two rules that iOS 26 enforces and that are easy to get wrong. A toolbar item already draws its own glass capsule, so the segmented list/map `Picker` sets `.sharedBackgroundVisibility(.hidden)` on its `ToolbarItem` to avoid a doubled background. The tab bar floats above content, so `EventsMapView` lets only the `Map` ignore the bottom safe area and keeps the selected-event card as a `ZStack` sibling inside the safe area; a UI test asserts the card stays above the tab bar.
- **Provider glyphs:** Apple and Email are SF Symbols in the ink color (the envelope filled so it weighs the same as the Apple mark); Google uses its official multicolor "G" as a vector asset (`GoogleLogo`). Apple and Google tap through to the popup's "Coming soon" until the pool has identity providers; the Apple button must meet Apple's Sign in with Apple guidelines (or use `SignInWithAppleButton`) once it signs in for real.

## Rules moved from `AGENTS.md` (2026-12-26)

`AGENTS.md` had grown to 355 lines against its own "under about 300" (review finding LDOC-03). What follows left it on 2026-12-26 and is in force as before: each item reads as it stood there, and `AGENTS.md` points here. A rule changed later is changed here, with its date.

- **Two hierarchies, one animation.** A `withAnimation` on an observable value that a cover and its presenter both draw runs once per hierarchy, each on its own clock, a frame apart; a positioned `Image` under `mask` or `clipped()` may be drawn whole regardless of the clip. The viewer writes its values per frame (`ViewerMoveDriver`) and draws each half in a `Canvas` sized to its window; see `docs/notes/chat.md` (2026-10-28).
- **The aurora's clock.** The aurora, the grain and the fade-in follow the wall clock (`AuroraGeometry`, `FilmGrain`, `AuroraReveal`); phases are reduced modulo their period in `Double` before becoming `Float`.
- **Filters.** Explore's events filter is a full-screen form sheet like the create forms; Discover's type filters stay dropdown panels; filter criteria are never a chip row on a screen. A filter that narrows says so: its button turns accent and counts the criteria (`FilterButtonLabel`), and the screen names them in a small section with Reset (`ActiveFilterSection`). Explore's filter is the screen's: its sports and radius narrow the groups and tournaments too, in the carousels and on the map.
- **iOS 26 layering.** A toolbar item draws its own glass capsule, so a segmented `Picker` in one needs `.sharedBackgroundVisibility(.hidden)`; the tab bar floats, so only a full-bleed `Map` ignores the bottom safe area, with overlays as siblings in a `ZStack`.
- **A screen that hides the tab bar.** A screen with `hidesTabBarOnCompact()` pins its bar with `pinnedBottomBar(_:)`, never `safeAreaInset(edge: .bottom)`, and content that stands on the bottom safe area takes `standsOnTheWindow()`: the tab bar keeps its room while it fades.
- **A `DatePicker` with a range.** A `DatePicker` draws a selection outside its range as the nearer end and never writes that back: give it the range widened to the time the draft holds (`holding(_:)`), and let the form's hint say what is wrong with it.
- **The wizard's chrome.** The paged wizard's chrome (`WizardShell`, `WizardStepScaffold`) is shared by the creation flows and the coach flow and was settled by eye: a flow never restyles it; what one flow needs is an option the others do not pass.
- **One layer of sheets, by example.** What a screen inside a sheet opens is a page pushed on that sheet's stack: the profile's editors, Settings' contact form and delete flow, the sign-in sheet's legal pages (the rule itself stays in `AGENTS.md`).
- **Rows on the iPad.** Rows never size themselves with `containerRelativeFrame` (the iPad sidebar is a safe-area inset); measure usable width (`UsableWidth`). The why is in `ipad.md` (2026-10-08).

## Dated notes

- **Asset symbols are generated:** colorsets are `Color.lilyAccent`, `Color.lilySecondary`, `Color.lilySurface`, `Color.lilyInk`, ... and images `Image(.googleLogo)`. Add a colorset, get the symbol. They are compiled into the app module, so they are `@MainActor`-isolated: reference them only from views and other main-actor types, never from a `nonisolated` enum or struct.
- **Design language, decided with the user:** SF Pro only with tight tracking (a serif wordmark was tried and rejected), red accent `#B72734` (`LilyAccent` and `AccentColor`; coral `#FF6363` became dark raspberry `#B31B3F` on 2026-09-09, then was nudged "a tiny bit rustier" to `#B72734` the same day; a brighter `#E8285F` was rejected as too pink) over maroon `#5E0C26` (`LilyAccentDeep`); the aurora core is frozen at the raspberry `#B31B3F` in `LilyAuroraCore` so the background stays put when the accent moves, with amber as a sparingly used secondary, Liquid Glass surfaces, dark only for now (the light theme was removed on 2026-09-09 via `INFOPLIST_KEY_UIUserInterfaceStyle = Dark`; colorsets keep their light variants), native iOS 26 large buttons (50pt; see the Buttons note below). The landing sells the product and enters the app as a guest in one tap; sign-in is optional and lives in a sheet, reached from a full-width glass "Sign in" button centred under the primary one (2026-09-11, replacing the "Already have an account? Sign in" text link at the user's request; a caption-plus-compact-pill and a text-only button were built and judged and lost). `EventTypeChip` and the preview card's icon sit as glass on glass cards on purpose: Apple advises against nesting Liquid Glass, but the render is clean and was approved by eye; revisit only if it ever looks muddy (the preview card removed 2026-12-04: the map's selected pin pulls up a panel, whose chips are plain ink washes). Removed on 2026-09-09 at the user's request: the Search tab (with the client-side filtering behind it; "I don't need it"), the Explore subtitle "Games near you this week.", and the wordmark on the landing (it stays on the launch screen; both removed 2026-10-17). Added on 2026-09-11 at the user's request: a sport filter chip row on Explore (chips, not the text search that was removed); the user then redirected (same day): the filter must be a **menu of criteria**, not a chip row on the page, so the chip row was removed and a toolbar `Menu` replaced it; the same day the user asked for a **dropdown** with a price *input* and *dates*, which a `Menu` cannot host, so `EventFilterButton` now drops `EventFilterPanel` (removed by 2026-11-05) down as a popover (kept a popover on iPhone): event-type chips inside the panel are fine, a chip row on the page is not. Also from that request: "Sport" became "Event type" everywhere (`EventType` with an `other` case, `EventTypeChip`), the default distance is 10 km, the price cap is typed in, and a date range can be set. The reference point for distance is the user's position for now; a chosen place is the intended next step and `EventFilter.maxDistanceMeters` is already judged against an arbitrary origin. Events gained optional details on 2026-09-11 at the user's request: description, "who they are looking for exactly" (free text), skill level and price; all optional, `nil` by default, with `Price` and `SkillLevel` models. The capacity bar's track went faint (same day, user request): `.quaternary` had read as a full grey bar, so an empty game looked full. The label under it now counts joined players the way the bar fills ("N of M joined") instead of "N of M spots left". On Profile the guest section sits directly on the screen at `DesignTokens.Layout.screenMargin` so its heading lines up with the large title; a card there had put the text 24pt further right.
- **iOS 26 layering, both learned from real bugs:** every toolbar item draws its own glass capsule, so a segmented `Picker` inside one needs `.sharedBackgroundVisibility(.hidden)` on the `ToolbarItem`, otherwise it renders two backgrounds and two outlines. The tab bar floats above content, so a full-bleed map must let only the `Map` ignore the bottom safe area, with overlays kept as siblings in a `ZStack`; `.ignoresSafeArea(edges: .bottom)` on the container pins bottom overlays to the screen edge, under the tab bar.
- **Animating with `TimelineView` dates:** `context.date.timeIntervalSinceReferenceDate` is about 8e8 s. A phase like `Float(time / period * 2π)` lands near 1e8-3e8, where one `Float` step is 8-32 rad, so `sin` of it is constant for a minute and then jumps; the aurora shipped static because of this and nobody noticed for days. Reduce modulo the period in `Double` first (`time.truncatingRemainder(dividingBy: period)`), then convert. `AuroraGeometry.angle(at:period:)` does this; reuse it. Byte-identical `simctl` screenshots taken seconds apart are the quick test.
- **Buttons:** every glass or prominent capsule goes through `lilyProminentButton(sizing:)` / `lilyGlassButton(sizing:labelColor:)`, and nothing puts a `frame` on such a label: the old `frame(minHeight: 48)` on the label rendered ~62pt capsules, because the style adds its own padding. Text-only buttons are `.borderless` and get their 44pt hit area from `tappableLabel()` (superseded 2026-11-01: `lilyTextButton(font:color:)`, a `ButtonStyle` in ink with the hit area built in; see the entry of that date); tappable cards, pins and the popup's dismiss stay `.plain`. Chips share `lilyChip(_:)` for their metrics (`EventTypeChip` badge, the price chip on cards); `EventMapPin` takes its selected look from `LilyTheme.selectionGlass`/`selectionLabelColor` (accent glass + white label when on, plain glass + ink when off) and is a 40pt circle whose selection the `Map` owns. Filter criteria live in the dropdown `EventFilterPanel` (removed by 2026-11-05); `ChoiceChip` is for multiple choice inside such panels, never for a chip row on a screen (rejected by the user 2026-09-11). `.glass` colours its label from the tint, so a glass button that should read as ink (landing "Sign in", provider buttons) passes `labelColor: .lilyInk` and "Sign out" keeps the accent (moved into Settings as a `lilyTextButton` text action 2026-11-07). `ContentUnavailableView` actions use `.fitted` or they squash into a blob.
- **Every content screen starts with `ContentScreen { ... }`** (aurora at content strength under the content); the landing and launch screens draw `AuroraBackground` themselves at their own intensity (the launch screen removed 2026-10-17). Every instance shows the same frame because mesh, grain **and the fade-in** follow the wall clock: `AuroraReveal.opacity(at:)` eases from 0 to 1 over `revealDuration` from a process-wide `start`, so a tab, push or sheet that appears mid-fade continues it (until 2026-09-28 each instance faded in from black on its own `onAppear`, and every tab switch restarted the background). Do not put the aurora once behind the `TabView` with transparent screens instead: a pushed screen with no opaque background lets the outgoing one show through during the slide. `AppRootView` crossfades on every root switch (`rootScreen`: launch, landing, shell), so launch -> landing is as soft as landing -> shell now that the background underneath is continuous. Under Reduce Motion the frozen frame is shown at once: the paused timeline cannot drive the fade.
- **Sheets need their own popup mount.** `.errorPopup` on the root view renders under any presented sheet, so a sheet that can report errors (the sign-in sheet) mounts `.errorPopup(errorCenter)` itself and takes the `ErrorCenter` explicitly (2026-11-02: through `lilyFormSheet(errorCenter:lockedWhile:)` for the five writing sheets); `ErrorCenter` tracks the mounts and only the topmost one draws, so the error is not shown twice.
- **Intro pager on the landing (2026-10-04, reworked 2026-10-05 on the user's corrections: page bars at the right edge, not under the slides, and real screens instead of chips and rows).** `Features/Landing`: `IntroSlide` (`Models`; `discover`, `join`, `create` in swipe order, `first`, `headline`/`message` through `AppBranding.Intro` in `AppBranding+Intro.swift`), `IntroContent` (`events` for the Explore miniature and `joinEvent`, the first with a spot free, for the detail; `LandingViewModel.introContent` builds it from the live preview once loaded (the live preview removed 2026-11-03; always `sampleEvents`), else from `sampleEvents` = `IntroFixtures.events(now:)`, the mock feed's first three, so the miniatures look the same for everyone like a screenshot; `IntroFixtures` also names the chat room's group, member count and sender), `IntroPager` (a vertical `ScrollView` with `.scrollTargetBehavior(.paging)`, `.scrollPosition(id:)` bound to the view's `visibleSlide`, each slide `.frame(height:)` **measured by a `GeometryReader`**, not `containerRelativeFrame`, because paging snaps by the scroll view's frame while `containerRelativeFrame` subtracts the safe area and the pages drift; a `.scrollTransition(.interactive)` fades a leaving slide to `Opacity.introSlideLeaving` and shrinks it to `Layout.introSlideLeavingScale` (no shrink under Reduce Motion; the closure runs off the main actor, so `reduceMotion` is copied into a local before it); at accessibility type sizes (`dynamicTypeSize.isAccessibilitySize`) there is no page height and no paging, a plain scroll of natural heights, so nothing is clipped and the buttons stay reachable, which closes the AX5 landing gap the inbox note records), `IntroSlideView` (the miniature above, the caption below: `LandingHeadline(lines:subtitle:)` draws two lines with the last in the accent, then `SwipeHint`, a `Label` with `Symbols.swipeUp` bouncing through `.symbolEffect(.bounce.up, options: .repeat(.periodic(delay:)), isActive:)` on the first slide until the first swipe; every slide reserves the hint's row at `Layout.introHintRowHeight`, scaled with the footnote, so the captions sit at one height; slides are `.accessibilityElement(children: .contain)` before `intro-slide-<id>`, the pager `intro-pager`), **`IntroScreenFrame`** (a 300pt-wide phone-shaped frame: `Color.lilySurface` at `Opacity.introScreenFill`, a `Radius.screen` corner, a thin ink stroke, the content top-aligned at `Layout.introScreenTypeSize` (`.xSmall`, a fixed size whatever the user's, as a screenshot would be), cropped, `allowsHitTesting(false)` and `accessibilityHidden(true)` so the caption speaks for it; `fadesBottom` masks the last `introScreenFadeFraction` of its height to clear, on for the Explore list that goes on below and off for the detail and the room whose last control is the point; `alignment` is `.bottom` for the detail and the room, so a short phone or a tall caption (French ran to four headline lines) crops their top and never the Join or the composer; the frame takes what the page leaves (`.frame(maxHeight: .infinity)` plus `layoutPriority(-1)` on the slide) and at accessibility sizes `introScreenAccessibilityHeight`; **`minHeight: 0` on a flexible frame is what makes it crop**: without it the frame grew to its content, the page overflowed and the caption slid under the buttons, seen 2026-10-05), **`IntroScreens`** (`IntroExploreScreen`: a `ScreenTitle` over real `EventCard`s; `IntroDetailScreen`: `EventTypeChip`, `ScreenTitle`, `EventFactsCard` (extracted from `EventDetailView` for the two of them) and a `Join` `lilyProminentButton` with `TapPulse`, a white ring growing to `introPulseScale` and fading every `Duration.introPulsePeriod` through `repeatForever`, started and stopped by `onScrollVisibilityChange(threshold: introPulseVisibilityThreshold)` because the pager's `VStack` holds every slide and an `onAppear` would have run it off screen from launch, nothing under Reduce Motion; `IntroChatScreen`: the room's header (`AvatarCircle` + `AppBranding.Groups.members`), Marta's question and the caller's answer in `bubbleFill`, the `eventCreated` system line, her follow-up, a `Spacer` and a static composer (`lilyMultilineField` + `lilyIconButton`) pinned at the bottom as in a room; the lines are `AppBranding.Intro.Chat`, localized) and `IntroPageIndicator` (**vertical** bars in a `VStack` at the pager's trailing edge through `.overlay(alignment: .trailing)`, the current one long and accent, hidden from VoiceOver; a row of bars under the slides read as "swipe sideways", the user's first correction). `LandingViewModel` gained `slides`, `sampleEvents`, `introContent`, `currentSlide`, `showsSwipeHint` and `slideShown(_:)` (ignores `nil`, which the pager reports mid-swipe, and the same slide; logs `Intro slide <id> shown` at debug under `.ui`), and `init` takes `now:` for the samples (removed 2026-11-02: nothing passed it; the samples are dated from launch, and the `LandingView` use-site comment on the page bars was cut the same day, the token's doc keeping the why). `GlassGlyph` (removed by 2026-11-06) (`Core/UI/Components`) is the amber mark the map's preview card drew inline, drawn through `AvatarCircle`, which took `glyphFont`/`glyphColor` for it (`LilyTheme.Fonts.glyph`) (removed 2026-11-06 with `Fonts.glyph`: the card draws `AvatarCircle` with the `.sport` tint). Copy decisions: the headline pairs are "Real games near you. / Play tonight.", "Pick a sport. / Join in one tap.", "Start your own. / Bring your people."; the ru/uk/pl second lines were shortened ("Вступай в игру.", "Вступай у гру.", "Dołącz w sekundę.") after screenshots showed them wrapping to a third line, and the French pair became "Un sport au choix. / Un geste suffit." after a four-line headline; the ru/uk landing keeps the informal register the old headline had. `AppBranding.headline`/`subheadline` and the keys "Find your people." and the old subheadline are gone, as are the first cut's "Host a game" / "Groups with chat" rows, its sport-chip grid, and `EventPreviewDeck` (removed by 2026-10-05) with its five tokens (the map's selected card is an `EventPreviewCard` (removed by 2026-12-04), which stays). Tests: `IntroSlideTests` (order, two lines + message per slide, the hint glyph, `IntroContent` picking a game with a spot free, the chat lines), the content and slide cases in `LandingViewModelTests`; UI: `LilySmokeTests/testLandingIntroSwipesThroughThreeSlidesAndKeepsTheWaysIn` (every slide is in the accessibility tree from the start, since the pager is a plain `VStack`, so the test reads the page on screen from `isHittable`: after one `app.scrollViews["intro-pager"].swipeUp()` the second headline is hittable and the first and third are not; the headline lines are found as `staticTexts` although `LandingHeadline` combines its children; the miniatures are hidden, so nothing inside them can be asserted). Screenshots (2026-10-05, en/ru): judged; the fixes were the frame's `minHeight`, the fade kept off the Join and the composer, and a third chat line so the room fills its frame.
- **App icon (2026-10-08).** `lily/Assets.xcassets/AppIcon.appiconset` holds `AppIcon.png`, `AppIcon-Dark.png` and `AppIcon-Tinted.png` (1024 pt, **opaque**: the App Store refuses an icon with an alpha channel), all rendered by `scripts/make-app-icon.swift` with CoreGraphics (`swift scripts/make-app-icon.swift /tmp/icon`), so the icon is code, not a Sketch file. **Since 2026-10-09 it is a letter**: a lowercase "i" in SF Pro Rounded Black (`roundedSystemFont`, the system font descriptor `withDesign(.rounded)`; the dotless "ı" glyph outline through `CTFontCreatePathForGlyph`, fitted to `Letter.stemHeight` 500 centred at (512, 350)) in cream `0xFFF4EE`, its dot a ball (`drawBall`: a disc with two seam curves, radius `0.72 × stem width` within 118...160, `gap` 56 above the stem) with seams in the accent red, both under a soft black shadow, on a field of ink black with a maroon drift from the top left (`fieldMaroon` → `fieldMid` → ink); the dark appearance drifts less, the tinted one is white with grey seams on black (the stem, the colours and the field changed on 2026-10-18, see the second-cut bullet). The user picked it on 2026-10-09 from a grid of nine typefaces (SF Rounded, SF Display, SF Mono, Avenir Next, Futura, Rockwell, Charter, Georgia) by four colourways on that field, rendered in a scratch script, after rejecting two spark icons (a flat spark of 2026-10-08 that read as a card-suit diamond, and a glowing burst); a pin whose head is a ball and a serif italic "i" were the runners-up. The typeface comes from the Mac at render time, so the script needs macOS with the system fonts; only the PNGs ship. The script also writes `final-layer-background/spark/glint.png` for Icon Composer, should a layered Liquid Glass icon ever be wanted (the catalog PNG gets the system's glass frame on iOS 26 but no parallax layers). Judge any change on the home screen, not in the catalog: `xcrun simctl install <udid> build/.../lily.app`, terminate the app, `xcrun simctl io <udid> screenshot`.
- **Intro rework (2026-10-15, on the user's request: say plainly what the app is about, no slogans, more slides, groups and tournaments on slides of their own, as simple as possible).** `IntroSlide` is `events`, `join`, `groups`, `tournaments` (was `discover`, `join`, `create`), and **`IntroSlide.shown(groups:tournaments:)`** (defaults `AppConfig.FeatureFlags`: the groups slide needs `groups && chat`, since its miniature is a room and its message speaks of the chat) is what `LandingViewModel.slides` holds, so a release build with the flags off shows the first two slides only and never promises a screen it has no way to; the copy in `AppBranding+Intro.swift` is one plain sentence per headline, split over the two lines ("Find sports events" / "near you.", "Join an event" / "in one tap.", "Join a group" / "or start one.", "Enter a tournament" / "or set one up."; every translation keeps each line at or under about 20 characters, the SE-and-wrapping lesson of the first cut), and one factual message each (the messages removed 2026-10-17, see the interface-bugs bullet below); the primary button is **"Explore events"** (`landingPrimaryAction`; "Find a game near you" until then, the literal in four UI test files). The old third slide's room became the groups slide's miniature (`IntroChatScreen`, unchanged); the tournaments slide draws `IntroTournamentScreen`: `EventTypeChip` + `TournamentStatusChip` + `ScreenTitle` + the real `BracketView` (two chips, not the detail's three, and no segment picker: the frame is bottom-aligned and crops at the top, and the format chip's second row and the picker's 48 pt took the chips over its edge on the iPhone 17 Pro) over `IntroContent.tournament`, which is **always the fixture** `IntroFixtures.tournament(now:)` (a live tournament may be in any state): `MockTournamentFixtures.kickersCup(now:organizerUserID:organizerName:)` (internal now, the organiser parameters because the mock's caller would read "Organised by You") with Marta as organiser, `starting(at:)` and both semi-finals `recording` + `settling`, so the finalists stand in the final that peeks in at the frame's edge. For that the match views were decoupled from the view model: `MatchCell`, `MatchButton`, `BracketView`, `MatchList`, `StandingsTable` and `TournamentResultsSegment` take the `TournamentDetail` alone (`TournamentDetail.entry(_:)`, `entryName(_:)`, `isMine(_:)` are the lookups; the view model keeps only `entryName` for the match sheet), `TournamentDetailView` keeps its private section picker. `IntroContent(events:tournament:)`; `LandingViewModel.sampleTournament`. Two lessons from the seven-language screenshot pass: a four-line message (ru, uk, pt) shortens the frame by a line, and a frame shorter than its screen **compresses a wrapped `Text` to one line with an ellipsis** before it crops anything (Marta's question in the room folded to "Кто за игру в четверг вечеро…"), so the room's bubbles and system row carry `fixedSize(horizontal: false, vertical: true)`; and a bottom-aligned screen taller than its frame (the detail's chip under a four-line message, the SE's title) is now faded out over `introScreenTopFadeLength` (40 pt) at the top instead of cut through its glyphs (`IntroScreenFrame` measures content and frame with `onGeometryChange` and fades only when the content overflows). Tests: `IntroSlideTests` (the flag matrix, the under-way cup), the slide cases in `LandingViewModelTests`; UI: `LilySmokeTests/testLandingIntroSwipesThroughTheSlidesAndKeepsTheWaysIn` (three swipes, the second headline lines as the page markers), the landing literals in `LilyStateTests`, `LilyProfileTests`, `LilyIPadTests`.
- **Interface bugs of 2026-10-17 (the user's report: grain too busy, the slide messages, the Join ring's rhythm, the email form's opening).** The film grain changes tile at `grainFrameRate` 12 a second (24 until then) at `grainOpacity` 0.05 (0.08): a slow shimmer, not a boil. The intro slides lost their message line: `IntroSlide.message`, `AppBranding.Intro.message(for:)` and the four catalog keys are gone, `LandingHeadline(lines:)` draws the two headline lines alone, and the stacked miniature is capped at `Layout.introScreenMaxAspect` (1.3) times its width (a detail down to its Join fits snugly; without the cap the height the message had went into an empty band above the detail and above the bracket, seen on the screenshots), the page's leftover splitting above the frame and under the caption. `IntroSlide.keepsBottom` (join, groups) is the one alignment rule: those miniatures keep their bottom (the Join, the composer) and crop at the top, the events list and the bracket keep their top and fade out below like a screen that goes on; the tournaments slide was bottom-aligned until then, which left the band above its chips. `IntroDetailScreen` pins its Join at the frame's bottom with a `Spacer` like the room's composer, because a live event without a price or a level is shorter than the fixture and the band came back above its chip (review, same day). **The Join ring is read off a clock** (`TapPulseCurve`, `Features/Landing/Models`, pure and tested: `phase(elapsed:)`, `frame(atPhase:)` with `Frame.resting`; `TapPulseCurve.intro` on the tokens `introPulsePeriod` 2 s a cycle, `introPulseActiveFraction` 0.65 on screen, `introPulseFadeInFraction` 0.12 of that fading in, `introPulseScale` 1.8, `Opacity.introPulse` 0.7 at the end of the fade-in) through a `TimelineView(.animation)` at the aurora's `frameInterval`, started by `onScrollVisibilityChange` and paused off screen, nothing under Reduce Motion or `-freeze-aurora`. Why: a 30 fps recording of the old `repeatForever` ring (`xcrun simctl io recordVideo` while a throwaway UI test swiped to the slide, frames cut out with ffmpeg) showed its scale stalling at about 1.2 while its opacity faded over the whole 1.8 s and snapped back to full, so the ring read as a flash that never grew; an implicit animation inside a `scrollTransition` is not trusted for a loop any more, and a clock-driven frame cannot drift. **The email form no longer focuses its email field on appearance** (`EmailSignInView`; the confirm step and the mode toggle still move the focus, those follow a tap): iOS defers the keyboard until the push transition ends, so the form landed in the half sheet, paused for about half a second, and was then lifted with the keyboard, which the user saw as a stutter; now the push is the only motion, and the user's tap on a field brings the keyboard and the sheet's growth together, the system's one animation. Tried and rejected on the recording: growing the sheet to `.large` together with the push (`presentationDetents(_:selection:)` and a detents set of `[.large]` alike) leaves the pushed form's hosting view at the half-sheet size until the next layout event, so the sheet's lower half showed flat system grey for most of a second until the keyboard arrived; `presentationSizing(.form)` was not the cause. The sheet keeps `[.medium, .large]` and `presentationDragIndicator` is `.hidden` while the form is up, because the grabber sat 6 pt above the glass back button in the sheet's corner (a 16 pt bar inset on iOS 26; nothing else moves the system back button). Capturing motion: record with `xcrun simctl io <udid> recordVideo --codec h264 --force out.mp4 &` before `xcodebuild test-without-building`, `kill -INT` it after, then `ffmpeg -vf "fps=30,crop=W:H:X:Y,scale=200:-1"` and `tile=10x3` contact sheets, which Read renders; a 10 fps full-screen sheet finds the moment, a 30 fps crop judges the motion. Tests: `TapPulseCurveTests` (wrap, both ends invisible, growth with fade, the token as the true peak, rest, the intro tokens and that they grow, show and rest), `IntroSlideTests.theJoinAndTheRoomKeepTheirBottom`; no UI test sees the ring, since every UI launch passes `-freeze-aurora`.
- **No launch screen of our own (2026-10-17).** `LaunchView` (removed by 2026-10-17) (the aurora at full strength under the wordmark) went with the cached-first session restore (see `auth-and-backend.md`): the first frame is the landing or the shell, and the system's generated launch screen (black in dark mode, `INFOPLIST_KEY_UILaunchScreen_Generation`) covers the process start. The wordmark is nowhere now; `AuroraBackground()` at full strength has no caller outside two previews, the landing draws it at `landingIntensity`. The aurora still fades in over `revealDuration` (3.5 s) from the first frame, which is the other half of the "dark screen" the user saw; left as designed for now.
- **Motion in the transcript (2026-10-18).** A message arriving in a chat fades and scales in from its sender's bottom corner while the rows above slide up to make room, both on one spring (`DesignTokens.MessageArrival`: `Duration.normal` with a 0.25 bounce, from 0.8 scale); nothing else in a room animates on its own. The how, and the dead ends, are in `chat.md`. (Since 2026-10-19 the row's fade and growth are drawn from a clock rather than by a transition, the same look, so they also play against a real backend.)
- **App icon, second cut (2026-10-18, decided by the user over four sheets of variants).** The letter is slimmer and a shade less round: the stem is a drawn rounded rectangle at 90 % of SF Pro Rounded Heavy's "ı" width with corners at 42 % of that width (the type's own is 50 %), the ball's radius 0.64 of the stem width (was 0.72), the gap unchanged, and the whole letter is centred on the canvas from the foot of the stem to the top of the ball (the first cut sat the stem at a fixed height and read low). Stem and ball shade from cream `FFF7F2` at the ball to rose `F2B8BE` at the foot and are drawn at 85 % opacity, so the glow warms them. The field is warm graphite, `2A2224` at the top to `161112` at the foot (`221B1D` to `100C0D` for the dark appearance), and the accent glows out of the letter's own shape into it: a tight glow (Gaussian 70 px at 85 %) over a wide halo (220 px at 70 %), both `B72734`, each a CoreImage Gaussian blur of the letter's path in `scripts/make-app-icon.swift`; the seat shadow is a touch tighter (offset 14, blur 40 at 55 %; was 18, 50 at 50 %). Tinted stays a white letter with grey seams on black, opaque and without the glow. Rejected on the way: the plain black field (lost its edge on dark wallpapers; the user asked for a softer grey), SF Pro without the rounded design (hard ends at 40 px), the stem at 82 % with the ball at 0.58 (too thin at 40 px), a red letter with cream seams, the glow behind the ball alone, flat charcoal `1C1C1E` (merges with a dark home screen), cool and lighter graphite. Evidence: `/tmp/lily-icon/out/options*.png` (the four sheets), `/tmp/lily-icon/final/preview-strip.png` and the simulator's home screen after an install.
- **An unsent message is drawn exactly as a stored one (2026-10-22, the user's "remove the loading icon").** No dim and no spinner while it is on its way; only a failed send marks itself, with the glyph and the hint. The measurement behind it (the dim's jump to full strength at the confirmation read as a pop) is in `chat.md`, same date.

- **Polls as pills (2026-10-26, on the user's "the UI of polls feels outdated").** An option of a poll is a 36 pt pill under the bubble's radius (14 against 18), a ring at its leading edge, the share's number at its trailing edge once the caller voted, and the share as the pill's own background filling from the leading edge: the accent at 0.4 over the surface bubble's ink track, the deep maroon at 0.6 over a white track on the caller's accent bubble (a white fill left white text unreadable). Every state keeps the pill's shape, so a vote changes no height; the measurements are in `chat.md`, same date.
- **The sign-in sheet's bar, centred buttons and the landing under it (2026-10-28, on the user's "too much free space at the bottom of the sign-in menu, centre the buttons; after Continue with Email the fields and headers teleport a few pixels down a second later, and the Welcome back header sits much lower than on the previous screen; after focusing a field and swiping the sheet off, the landing is stuck between Join an event and Join a group").** Three causes. (1) The sheet's `VStack` ended in a `Spacer`, so at the medium detent the three provider buttons sat under the title with an empty band below; a `Spacer` on each side now centres them in the room under the title (`SignInSheet`). (2) The email form was the only screen with a navigation bar (the system back button), so its title sat a bar's height lower than the sheet's, and the bar's inset settled late: measured on 60 fps frames, the form's title landed at 503 pt and dropped to 519 pt about half a second after the push. Both screens now have the bar: the sheet's first screen carries a Close button at the top right (`sign-in-close`, `AppBranding.Forms.close`, which the viewer's Close shares), the form the system back button, and the grabber stays over both (it was hidden over the form); the titles' text rows measure 519 to 535 pt on both screens and do not move after the push. A back button of our own in the grabber's row with the bar hidden was tried first and dropped: the sheet's title starts 24 pt below the sheet's top, so any 44 pt button above it overlaps the title. (3) The sheet's keyboard is the window's: it shrank the landing's `IntroPager` (a `GeometryReader` page height) under the sheet, the paging scroll kept its offset, and once the sheet was swiped away with the keyboard up the pages were back at their height with the offset mid-page; `LandingView` now `ignoresSafeArea(.keyboard)`. Screenshots from a scratch UI test (the sheet, the form at once, 300 ms and 2 s after the push, with the keyboard, the landing before and after) measured by rows. Two more, the same evening, on the user's "when I enter the password field the sheet scales to full screen and Welcome back goes up then slightly back down; back from that screen the buttons are too low and teleport to their place": with detents medium and large, the focus grew the sheet to large while the keyboard pushed it, and the title's rows on 60 fps frames went from 519 pt up to 71 and back down to 161 before resting; the sheet now has the medium detent alone, so the keyboard slides it up at its own height (519 to 177, monotonic). And a medium sheet the keyboard pushes up is extended down to the screen's bottom behind it, so the providers, centred in the content's height, were laid out for that taller sheet on the way back and jumped from about 811 pt to 635 when the keyboard went; `SignInSheet` measures the content's height in a `GeometryReader`, keeps the smallest it sees (`restHeight`, the keyboard-down height, measured first) and centres the buttons in that height whatever the sheet's, and on the way back the three labels now slide with the sheet from 466 to 633 pt with no step. `LilySignInTests` pin Close, the title's place after the push, the providers' places after the keyboard and the way back, and the landing's slide after the keyboard. **Decided by the user (2026-10-29): the half sheet moves with the keyboard, and stays so.** Moving the focus between the email and password fields makes the sheet dip about 18 pt and ease back: the keyboard's Passwords assistant bar hides and shows again on each responder change, and a medium sheet pushed up by the keyboard follows the keyboard's frame; neither the fields' keyboard types nor their content types change it. A large detent for the form (the sheet growing with the push, so the keyboard never moved it) removed the dip on the simulator and was reverted the same day: the user wanted the sheet's scaling out and down as the keyboard changes between the fields, and saw glitches at the bottom of the screen with the full sheet while signing in. Do not retry it. The mechanism, from the keyboard notifications logged in the form on 2026-10-29: the keyboard is 308 pt tall for its keys and 335 with the Passwords bar; on every change of focus UIKit posts a zero-duration frame change to 308 (the bar off), a no-op, and about 100 ms later a zero-duration change back to 335 (the bar on); the sheet starts toward the shorter keyboard with its own curve and reverses, 18 to 33 pt in. The bar is on both fields whatever the email field declares (no content type, an empty one and `.URL` were tried: the login-form heuristics put it on any text field beside a secure field), so no field setting makes the switch a one-way move. What would remove the dip changes the design: the full sheet (rejected), one field per screen so the focus never moves between fields, or a sheet of our own with a debounced keyboard offset. Offered the three, the user chose to keep both fields and accept the dip (2026-10-29). **Superseded the same day: the user asked for the dip to go with the half sheet and both fields kept, and it did.** The keyboard notifications logged in the form showed the rule: the Passwords bar goes on a text field that takes the focus while a secure field is in the hierarchy, and once there it flickers on every change of focus; a text field that takes the focus with no secure field around gets a keyboard without the bar (308 pt against 335), and the bar does not come back to it later. So the form keeps the secure field in the hierarchy only while it has the focus (`EmailSignInView.passwordRow`): a plain field drawn like it (the placeholder, or a bullet per character typed, `DesignTokens.Typography.secureFieldBullet`) stands in while it is out, with a clear button over it (`auth-password`, the identifier the UI tests tap through `passwordField()`) that mounts the secure field and focuses it. The way back needs two turns. Removing the secure field and focusing the email field in one SwiftUI update still put the bar on the email keyboard: the field took the focus before the removal reached UIKit (the dip stayed, 179 to 198 pt and back on 60 fps frames). Removing it one turn before the focus left the keyboard without a first responder for that turn and it started to go: the sheet dropped from 179 to 435 pt and came back. So the stand-in takes the focus in the same update that removes the secure field (`Field.passwordStandIn`, a tap on the email field is taken by a clear overlay while the secure field is up), and the email field takes it on the next turn (`focusEmail`, from the secure field only: with no field focused there is nothing to go first, and the email field takes the focus at once); the mode toggle goes the same way. Measured on 60 fps frames of the simulator with a live aurora: the first focus on the email field takes the title from 519 to 224 pt (308 keyboard), the password field to 179 (335), back to the email field 224, the password again 179, and after typing back to 224, every move monotonic with no reversal over 1 pt; the keyboard log shows 308 for the email field each time and 308 then 335 within 25 ms for the password field. The stand-in and the secure field render alike (the placeholder rows and the bullet rows compared on frames). `LilySignInTests.testTheTitleMovesOnceWhenTheFocusChangesField` samples the title's top edge every 50 ms through each move and requires one direction. Not reproduced: the user's "the background blinks when I open the sign-in page and get back"; on the simulator's frames every region (aurora, both landing buttons, the title area) changes monotonically at the open and the close, and the landing's headline sits 2 pt lower while the sheet is up and slides back over 0.4 s after it (the system's scaling of the presenter behind a sheet). **On the phone the dip stayed (the user, 2026-10-29, the same evening), and the simulator cannot show why: the device puts a bar on the email field's keyboard too.** With `textContentType(.emailAddress)` a phone offers the Me card's addresses in the bar, and a phone that saved the app's credentials offers them on a field it takes for the username; the simulator has neither, so there the email keyboard was 308 pt and the fix held. The email field now declares no content type (`keyboardType(.emailAddress)` keeps the @ key): no address suggestions, so no bar of its own, and Password AutoFill still finds it as the username field by position while the secure field is up. To be confirmed on the phone: the keyboard over the email field must show no bar. **The back arrow with the keyboard up (the user: "on the bottom of the background there are glitches, yellow and red noise appears again, like re-rendered").** Reproduced on the simulator's frames: the system back button pops with the field still focused, UIKit then takes the keyboard away with a zero-duration frame change (logged), and either the sheet snapped to its resting place while the keyboard was still drawn over its bottom (from the email field) or the keyboard vanished in one frame over the sheet's extended bottom (from the password field); the dark aurora of the sheet's bottom appearing at once is the noise the user saw. The form now has a back button of its own in the bar (`auth-back`, `AppBranding.Forms.back`, `DesignTokens.Symbols.back`; the system one hidden), which drops the focus first and pops on the next turn: the keyboard slides down over 0.38 s with the sheet following (the title 224 to 520 pt and 179 to 520 over 0.35 to 0.4 s on 60 fps frames, the bottom's colour changing gradually), the providers sliding in alongside. The cost is the interactive swipe back on the form, which SwiftUI turns off with the system back button; the sheet's swipe down stays. No UI test pins the motion: `tap()` returns only once the app is idle again, after the move, and queries from another thread wait for it too (one sample in 1.5 s), so the 60 fps frames of the recording are the evidence; `testTheProvidersKeepTheirPlacesAfterTheKeyboardAndTheWayBack` goes through the new button. (The 2026-10-28 line on a back button of our own refers to one in the grabber's row with the bar hidden; this one sits in the bar where the system's did.) **The hand-over from the password field to the email field, third form (the user, 2026-10-29, late: "when I switch from password to email the keyboard is hidden for several ms and the section goes down and then back up; email to password looks fine").** The second form removed the secure field and mounted and focused the stand-in in one update; on the phone UIKit began the keyboard's dismissal on the removal before the stand-in took over, and the sheet followed for a few frames (not visible on the simulator). Now nothing is removed while it holds the focus: `focusEmail` mounts the stand-in beside the secure field and moves the focus to it (`PasswordRow.handOver`, a plain change of responder between two mounted fields), `finishHandOver` on that focus change removes the secure field and, a turn later, moves the focus to the email field. Keyboard log on the simulator for the move: 335 restated, 308, 308, never off screen; the title 179 to 224 pt monotonic on 60 fps frames; email to password unchanged (308 then 335 within 15 ms). To be confirmed on the phone. Also asked: the password manager's suggestion shows over the password field but not over the email field. That is the design now: the suggestion bar over the email field is what made the sheet dip (the bar is dropped and restored on every change of focus, and the half sheet follows the keyboard's height); the password field keeps the bar, and a credential picked there fills both fields. **The sheet's background redrawn with every move of the keyboard (the user, 2026-10-29, late: "background is still re-rendered on the account creation menu, especially when NordPass opens").** `ContentScreen` laid the aurora out at its container's size, and a sheet's container is extended to the screen's bottom while the keyboard pushes the sheet up (450 pt at rest, about 760 pushed), so the mesh stretched to that height and back on every keyboard move, and a password manager's own sheet, which takes the keyboard down and brings it back, did it twice more; on frames of the simulator a patch of the sheet's background changed colour visibly between rest and pushed. The aurora is now laid out at the window's height from the top of the screen (`\.windowHeight`, measured at the root beside `\.windowWidth`, less the container's top safe inset, which the aurora grows into itself): on a full screen that is the same frame as before (the landing and Explore screenshots with the aurora frozen are identical pixel for pixel below the status bar), in a sheet the mesh keeps one size and the sheet's extension shows more of it (a sheet-relative patch reads 35,12,20 at rest and 38,11,20 pushed, the live aurora's drift). The sheet's background therefore shows the top of the full-height mesh rather than the mesh squeezed to the sheet: a little less of the lower glow, judged alike by eye on the sheet and the form. **The user asked for the password manager's suggestion over the email field as well (2026-10-29, late).** Not possible without the dip: the suggestion is the keyboard's bar, UIKit drops and rebuilds that bar at every change of first responder (the bar for a secure field exists only once the credential provider has answered), and the half sheet follows the keyboard's height; a bar on both fields is the state the dip was measured in. The remaining ways round were rejected before: the sheet at a height the keyboard does not push (the large detent), or one field per screen (and a field focused as its screen appears changes the responder all the same). **Superseded (the user, 2026-10-29, late: "I need the NordPass email. Find the way. Leaving as is not an option").** With the suggestion bar on both fields the sheet has to be where the keyboard cannot push it, so the form now grows the sheet to the large detent itself, before the keyboard: a tap on a field while the sheet is half is taken by a clear overlay (`firstTapGrowsTheSheet`), `EmailSignInView.focus` sets the sheet's detent (a binding from `SignInSheet`, which has `[.medium, .large]` with the selection) to large in `withAnimation` and gives the field the focus on the next turn, so the keyboard arrives with the sheet already bound for its top and UIKit has nothing to push (the first two-detent attempt of 2026-10-29 let the keyboard push the half sheet and grew the detent after, and the title overshot to 71 pt; waiting for the growth's animation to complete before the focus worked too but put the keyboard 0.77 s after the tap). The email field declares `.username` again, the secure field `.password` or `.newPassword`, both fields stay in the hierarchy, and the stand-in, the hand-over and the bullet token are gone. Measured on 60 fps frames: after the tap the title goes 519 to 171 pt in 0.55 s with no overshoot while the keyboard rises alongside from 0.3 s after the tap, both at rest 0.65 s after it; the Passwords bar shows over both fields; the focus moving to the password field and back leaves the title at 171.3 pt in every frame; Back takes the title 171 to 520 with the keyboard sliding down alongside and the providers in their places. The sheet keeps the large detent while a field is focused and returns to medium when the focus goes (`onChange(of: focusedField)`, the one owner of the detent's way back; Back drops the focus before it pops, so the pop needs no handler of its own); a focus that arrives with the sheet still half (VoiceOver activates a field itself) grows it late there too. Review before the merge (2026-10-29): `ContentScreen` lost a stray `.top` alignment that had moved small centred content (a group's loading spinner) to the top; the sheet's duplicate detent reset on the pop went; the sign-up test pins the sheet staying large through the code step. The gate's accessibility walk then failed on the sheet at AX5: the providers' column is a scroll view now, and on `main` the fixed column had been squeezed into the half sheet (the title out of view above it, the labels cut to "Continue…", screenshot of a `main` worktree at AX5), which is what had let the third button count as hittable; now the labels wrap, the three buttons outgrow even the full sheet, the sheet rests large at the accessibility sizes (`restDetent` from `\.dynamicTypeSize`) and the walk scrolls to each provider. The "scaling" between the fields the user liked cannot exist with a bar on both fields (both keyboards are the same height); the growth on the first tap and the shrink on Back remain. The sheet's own aurora no longer stretches with its height (above), which is what the bottom of the screen showed on the earlier full-height attempt. `testTheSheetGrowsOnceForTheKeyboardAndStaysThroughTheFocusChanges` pins the growth and the stillness through both focus moves. The 2026-10-29 "Do not retry it" on the large detent is withdrawn by this requirement. (2026-12-03: the title, the providers and `restHeight` named here as `SignInSheet`'s live in `SignInOptionsScreen`, the password is a `PasswordField` and the half sheet scrolls its content; `auth-and-backend.md`, that date.) (2026-12-05: the sheet no longer rests at `.medium` whatever the form: where the half sheet would cut the form's column, the sign-up form with its agreement, it rests at a height fitted to the column, so its detents are `[restDetent, .large]`; `auth-and-backend.md`, that date.)
- **Small accent text retired (2026-11-01, deep-review findings L546, L550-L556, L569, L570, L572, L573).** Measured on a scratch iPhone 17 Pro (iOS 26) with the UI tests' launch arguments, sampling each element's frame in a `simctl` screenshot (median backdrop against the rendered text; the design reviewer's `contrast.py` for the before figures, a brightest-pixels sampler for the after): the accent `#B72734` read between 2.09:1 (the map card's distance over the dark map) and 3.15:1 ("Disputed" on the surface) under every small text that carried it, all under AA's 4.5:1, and the glass capsule of a toolbar item lifts its backdrop to about `#3E1926`, which made Cancel 2.47:1. **The rule now** (also in `AGENTS.md`): the accent never colours text below the headline size over the aurora, on glass or on the surface; such text is drawn in ink or `.secondary` and the accent goes on a mark beside it (glyph, stripe, chevron, fill). Four shared pieces carry it, no site chooses a colour of its own: text-only buttons through `lilyTextButton(font:color:minHeight:)` (`LilyTextButtonStyle` in `ButtonModifiers.swift`: ink, `.secondary` while disabled through `@Environment(\.isEnabled)`, `Opacity.pressedTextButton` 0.6 while pressed (2026-12-04, round 4: while a finger is on it, heard as it lands through `TouchDownGesture`, since inside a scroll view the pressed state comes about 150 ms late; the section of that round below), `tappableLabel(minHeight:)` applied by the style so no site adds one; "See all", the filter's Reset, the sign-in form's "Resend code" and mode toggle, the terms' three `Link`s and Sign out, a poll's Vote / View votes in `BubbleInk.primary`), toolbar text actions through `lilyToolbarTextButton()` (`.tint(Color.lilyInk)`: the bar colours the label from the tint and still dims a disabled one; a `.borderless` or custom style collapses the item to the "Ca…" circle `DraftSheet` records; Cancel, Done, Send and the event detail's Edit), validation hints through `ValidationHint` (accent `Symbols.error` glyph hidden from accessibility, the words in `Color.secondary`, the fixed colour: the hierarchical `.secondary` inside a form footer, itself already secondary, stepped down to tertiary and measured 2.64:1 on the first cut; the feedback and display-name footers, the match sheet's draws hint), linked lines through `ChevronLink` (secondary label plus a `.caption2` chevron, the cue the host link already had; `OwnerTitleBlock` (removed by 2026-11-27) adopted it unchanged in render, `HostedInLine` lost its accent). Plain captions moved to the standard styles: the pinned bar's title, the reply preview's "Replying to" and `QuoteBlock`'s sender name in the primary ink so the three Telegram-like headers keep matching (the stripe and the quote bars stay accent), the map card's distance and the "Disputed" caption in `.secondary`, "Winner: <name>" as a `Label` with ink text and the trophy in the accent, the caller's own deleted message in `BubbleInk.secondary` with `Opacity.secondaryOnAccent` raised from 0.75 to 0.82 (white at 0.75 over the accent is 4.12:1, 0.82 is 4.66:1; the poll captions on the caller's bubble rise with it). **Kept on purpose:** the accent itself, the prominent capsule, the headline's accent line, the Profile "Sign out" glass button (the user's decision above; it reads at about 3:1 and is a decision to raise, not a fix; the button moved into Settings as an ink `lilyTextButton` text action 2026-11-07), the eleven redundant per-sheet `.tint(Color.lilyAccent)` and `LilyApp`'s (the `AccentColor` colorset already sets it; a no-op cleanup). **After, measured the same way** (before in brackets): Explore "See all" groups 17.45:1, tournaments 16.93:1 [3.08, 2.99]; sign-in email form mode toggle 16.95:1 [2.97]; event detail "Hosted in Kreuzberg Kickers" 6.45:1 with the chevron [2.92]; map selected card distance 5.94:1 [2.09]; Sunday Padel Crew pinned bar title 15.74:1 [2.79], reply preview title 16.12:1 [2.85]; Marta's poll footer "View votes" 17.61:1 (the `.tint(ink.accent)` it declared had never rendered under `bubbleFill`'s foreground style; the change makes the ink explicit); the caller's own deleted message `#F2D8DA` on `#B72734` 4.66:1 [3.1 computed]; Matches list "Disputed" 6.31:1, on the match sheet 7.29:1 [3.15]; the create sheet's and the feedback sheet's toolbar Cancel 13.65:1 in the capsule [2.47]; the Terms sheet's Sign out 16.97:1, its links 16.51:1; the feedback sheet's bad-email hint 6.54:1 (`#99959D` on `#170B10`, the `Color.secondary` words; the accent glyph is 3.8 % of the hint's frame at 3.07:1; the same figures from the reviewer's fresh capture of 2026-11-02, `reviews/2026-11-01-wave2/a11y-review/feedback-hint.png` through `sample.py` beside it) [3.03]. Not reachable in the mock (no completed tournament, no draws-forbidden tournament with a reportable match), so by arithmetic: "Winner" ink `#F5F1F0` on the surface 17.6:1 [3.15], the draws hint's words `Color.secondary` about 6.2:1 as the feedback hint's. Screenshots and frames under `reviews/2026-11-01-wave2/a11y-impl/` (`<screen>.png` + `.json`), sampler `measure.py` beside them; the review's own captures under `a11y-review/`. The score fields of the match sheet also carry `.accessibilityLabel(<entry name>)` (finding L557, `tournaments.md`). Risks the reviewer named and the user should judge by eye before the merge: the chat bars' red titles are white now, toolbar Cancel/Done/Send/Edit are ink in their capsules, and the caller's deleted message and poll captions are a shade brighter.
- **Reduce Motion is one preference (2026-11-01, deep-review finding L548).** `MotionPreference` (`Core/UI/Layout/MotionPreference.swift`: `full`, `reduced`, `resolve(reduceMotion:)`, `allowsMovement`) is resolved once from `accessibilityReduceMotion` by `motionProvider()` on the root (outermost in `AppRootView`, outside the terms sheet's modifier (that sheet removed 2026-11-08; the rule holds for every presentation), since a presentation reads the environment above it) and read as `\.motion`; no view reads the system value itself (`grep accessibilityReduceMotion lily` finds only the provider). The four readers that existed (the aurora, the intro pager's leaving scale, the swipe hint's bounce, the Join ring) switched to it with the same behaviour; the three sites that never read it now do: the attachment viewer's hero move becomes the documented fade (`ViewerMotion.movesPicture(hasPicture:hasTile:motion:)` is false under `.reduced`, so `stage()` sets no moving picture, the pager crossfades over black on the one `ViewerMoveDriver` clock and a drag only follows the finger before it settles or closes on the same ramp; the two-hierarchies rule is untouched), a transcript row arrives whole (`MessageArrivalCurve.still`, duration 0, `.resting` at every instant and a `settlingDuration` of 0 before any `Spring` is built, so `ChatRowView`'s timeline stays paused), a discarded row only fades (2026-11-02: cut, not faded; the transition does not animate under a nil animation) (`MessageRemovalTransition(for:motion:)`, `leavingScale(motion:)` 1) and the scroll springs are instant (`Animation.messageArrival(_:)` is `nil`, the quote reveal's `.smooth` too). Tests: `MotionPreferenceTests`, `MessageArrivalCurveTests.theStillCurveRestsFromTheFirstFrameAndSettlesAtOnce`, `MessageArrivalTests`, `ViewerMotionTests.aReducedMotionViewerFadesInsteadOfMoving`. Recording with the device preference on (`xcrun simctl spawn <udid> defaults write com.apple.Accessibility ReduceMotionEnabled -bool true`, reset to false after): `reviews/2026-11-01-wave2/a11y-review/motion-on-small.mp4` (a downscaled copy under `~/.claude/projects/<project>/`; 2026-11-02, `ReduceMotionEnabled` 1 during the run and 0 after; 30 fps contact sheets `rm-open-small.png`, `rm-close-small.png`, `rm-send-small.png` beside it; per-frame counts from its `frames.py` over the cut frames `frames/open` and `frames/send`, not kept, re-run for this note) shows the viewer fading in place: the picture's green bounding box is page-wide (302 of 302 px at quarter scale) in the first frame it is visible and only its pixel count rises, 19,256 to 58,576 over five frames, with two black frames between the tile and the page and no growing rectangle; the close is the symmetric crossfade; on the send, the own-bubble red pixel count steps 5,856 to 7,786 between two consecutive frames and the transcript shifts up one row in that same frame, so the row arrives whole. The first motion-on recording of 2026-11-01 never finalised (its `recordVideo` outlived the session that started it and held the device's host recorder until a shutdown and boot) and was deleted; see `build-test-and-simulator.md` (2026-11-02). Left for later: the smaller motion sites (the popup's slide, the tab bar's ease, the map card's spring, the sign-in detent, the viewer page's zoom settle, the poll's spring) read `\.motion` once someone needs them to; the opacity-only fades stay.
- **The events filter is a full-screen form sheet (2026-11-05, on the user's "make filter in the Explore page full
  screen - the same with the event creation section").** `EventFilterButton` presents `EventFilterSheet` through
  `.sheet` + `lilyFormSheet()`: a `NavigationStack` over a `Form` titled "Filters", Done in the bar, Reset leading while
  anything is active; the criteria and their bindings are the old panel's, applying at once. The dropdown-panel rule now
  covers Discover's type filters alone (`TypeFilterButton` over `FilterDropdownButton`); AGENTS.md says so. Screenshots
  under `reviews/2026-11-05-about-and-history/` (07, 08).
- **Menu pickers draw their value in `.secondary` (2026-11-02, wave 3 of the 2026-10-31 review; the a11y follow-up recorded in `events.md` 2026-11-02).** A menu-style `Picker` colours its value and chevron from the tint, and every form sheet is under `.tint(Color.lilyAccent)`, so the Group row of the event and tournament forms read "No group" in the accent at body size: 2.23:1 over the row surface (`#B72734` on the row's `#2C2C2C`, computed on the same surface the fix was measured on). `lilyMenuPicker()` (`Core/UI/Components/PickerModifiers.swift`: `.pickerStyle(.menu).tint(.secondary)`) is the one recipe, applied at the four menu pickers of the app: `EventDraftForm.groupRow`, the Level row of `EventDraftForm.detailsSection` (`SkillLevelPicker`, a default-styled `Picker` that a `Form` draws as a menu; the pre-commit review found it still in the accent after the first three were fixed), `TournamentDraftForm+Schedule.groupRow` and `EventFilterPanel.levelRow` (which used `.pickerStyle(.menu)` inline). Measured on frozen-aurora screenshots of the worktree's iPhone simulator (the UI tests' launch arguments, signed in with the mock Apple button; pixel sampler: the region's most common colour as the surface, the two per cent of pixels farthest from it in luminance as the glyphs): the event form's "No group" value `#9F9FA5` on `#2C2C2C`, 5.30:1 (from 2.23:1), its row title "Group" `#FFFFFF`, 13.97:1, unchanged; the tournament form's Group row the same, 5.30:1 and 13.97:1; the open menu's items unchanged (`#F6F6F6` on `#202020`, 15.08:1, the checkmark on "No group"); the filter panel's Level row: its value "Any level" was primary already (`#FFEFF6` on the panel's `#28141C`, 15.68:1; outside a `Form` the menu style draws its value in the primary colour, so the tint reaches the chevron alone there), the chevron now `.secondary` (`#9E969F`, 6.06:1), the title "Level" 15.99:1. Accessibility identifiers and values are unchanged (`LilyGroupsTests` still reads "No group" and "Kreuzberg Kickers" from the row). The 2026-11-01 rule stands: the accent stays on fills, marks, stripes, glyphs and the prominent capsule, never on small text; the per-sheet `.tint(Color.lilyAccent)` modifiers stay, kept on purpose in the 2026-11-01 entry. The pre-commit review found the fourth menu picker still in the accent, the event form's Level row (`SkillLevelPicker` in `EventDraftForm.detailsSection`, a default-styled `Picker` that a `Form` draws as a menu, so it took the sheet's tint like the Group row); it gets `lilyMenuPicker()` too and was checked as rendered on the iPhone 17 Pro simulator with the UI tests' launch arguments, signed in with the mock Apple button, the create sheet open (the owner's `reviews/2026-11-02-wave3/create-event-small.png`, the sheet's top with the Group row, and `create-event-level-small.png`, scrolled to Details; both `simctl io screenshot`, downscaled; the same sampler over the full-size shots): the Level row's value "Any level" `#A59F9F` on the row's `#2E2C2C`, 5.33:1, its chevrons the same and no red-dominant pixel in either frame; the Group row's "No group" the same `#A59F9F`, 5.33:1; both row titles `#FFFFFF`, 13.88:1; the price placeholder "Free" `#979696`, 4.71:1, for comparison.
- **2026-11-02 (wave 4 of the 2026-10-31 review).** `LilyTheme.Fonts.itemTitle` (body, semibold) is the name line of every avatar-led row and tile and the inbox and entries cards; `CaptionedTitle` (Core/UI/Components) is the title-over-caption-lines block `ConversationRow` and `TileContent` share; `EntriesBar(event:)` replaced `CapacityBar`; `DesignTokens.Layout.capacityBarHeight` is the one height token (`entriesBarHeight` is gone); `lilyGlassIconButton()` has no size parameter until a second size exists; `avatarInitials(size:)` lives in `LilyTheme.swift` (`LilyTheme+Groups.swift` is gone). Before/after screenshots of Chats, Explore, Home, a conversation, an event detail and a profile, the invite sheet, the inbox, both tournament details, the attach menu and the viewer, taken by one throwaway XCUITest from the HEAD tree's build and this tree's on the same simulator, were compared pixel by pixel with the status bar and the home indicator cropped: Explore, Home and the invite sheet had no differing pixel; every other pair differed only in the minute digits of launch-relative captions (an event's start, a reminder's "in 1 hour" line, message times) and in a few dozen pixels by at most eight levels under glass and avatars (the viewer: one column of eight pixels); no row, tile, bar or button moved (the pairs under the owner's `reviews/2026-11-02-wave4/L-core/`, `before/`, `after/` and the cropped PNGs).
- **Sheet chrome and the failed-load state live once (2026-11-02, wave 4 of the 2026-10-31 review: L249, L251).** Sheets that write use `lilyFormSheet(errorCenter:lockedWhile:)` (`Core/UI/Layout/FormSheet.swift`): form sizing, the grabber, the dismissal lock while busy and the popup mount in one place, in the order the five sheets had them (DraftSheet, ReportSheet, FeedbackSheet, TeamNameSheet, MatchSheet; the five copies of the "a sheet is drawn above the root" comment are gone, `ErrorPopup.swift` states the why). SignInSheet and TermsSheet (the latter removed 2026-11-08) keep the plain `lilyFormSheet()` with their own dismissal rules and their own `.errorPopup`, as do `InvitePeopleSheet` (per-row sends, nothing to lock) and `PollVotersSheet` (grabber, no lock); `PollComposerSheet` writes nothing itself (the chat sends the draft it hands back) and mounts none; `DisplayNameSheet` is a `DraftSheet` and inherits the overload (superseded 2026-12-03: the display name's editor and the contact form are pages pushed inside the profile sheet, `DisplayNameScreen` and `FeedbackScreen`, and `DraftSheet` wraps `DraftScreen` under the plain `lilyFormSheet()` with its own `.errorPopup`, the page holding the lock). `EmptyStateView.loadFailed(title:message:actionTitle:action:)` fixes the error glyph for the ten failed-load states (Home, Explore's events, Discover and group tournaments, group events, the inbox, a chat's history, the invite sheet, the group loader, the tournament detail). Rendering checked on the simulator by the independent reviewer, by eye against the expected chrome rather than pixel for pixel against the base: the match sheet (grabber, the two score fields, Report result) and the detail after its swipe-down, the team-name sheet (grabber, Cancel, Create team), the feedback sheet (grabber, Cancel, Send) and Explore's "Couldn't load events" with its glyph under `-mock-events-fail`; the shots are under the owner's `reviews/2026-11-02-wave4/L-tourn/shots/` (downscaled copies in `shots-small/`).
- **The landing's Explore miniature no longer switches to live events (2026-11-03, on the user's "when I open the app for the first time signed out, the image with Explore on the first page blinks, the images switch briskly").** `LandingViewModel.loadPreview()` fetched the anonymous upcoming feed and `introContent` swapped the fixture cards for the first three live events when it answered, a second or so after the first frame; under `-mock-events` the live answer is the fixtures themselves, which is why no simulator run showed it. The landing is seen by a first-time user and after a sign-out, when nothing of the user's is known and the lists' snapshots are swept, so a live preview had nothing to start from and could only ever arrive late. The preview is removed: the miniatures draw `IntroFixtures` for the landing's lifetime, the landing makes no request, `AppConfig.Events.landingPreviewCount` is `introSampleEventCount`, and `LandingViewModelTests.theIntroContentIsTheFixtures` pins it. Supersedes the "live preview once loaded" sentence of the 2026-10-04 entry above.
- **Map card beside the "+", pressed only while held, and the detail's map (2026-11-05, user requests).** The map's
  selected card sits bottom leading with the floating button's footprint kept free on its right; its press feedback is
  a custom `MapCardButtonStyle` (removed by 2026-12-02) (`DesignTokens.Opacity.pressedCard`, 0.7) because a `.plain` NavigationLink kept its
  dim after the pop; the event detail shows `EventLocationMap` (200 pt, picker-scale region, non-interactive, the
  selected-pin look) between the facts card and "Looking for". Screenshots 11 to 14 in
  `reviews/2026-11-05-about-and-history/`. (The selected card superseded 2026-12-04 by the pull-up panel, see the
  section of that date; the press style is Core's `PressFeedbackButtonStyle` and the detail's map stands.)
- **Stacked pin badge, suggestion rows, the Open in Maps chip (2026-11-06).** A stacked pin wears its count on a small
  accent circle poking out top-trailing (`mapPinBadgeInset`); the create form's place suggestions are rows in ink with
  the accent on the location glyph (the accent never colours text this size); the detail map's affordance is a regular
  chip "Open in Maps" at its bottom trailing corner. Screenshots 15 to 17 in `reviews/2026-11-05-about-and-history/`.
- **The map's selected cards: symmetric gaps, honest press, one motion (2026-11-06, the user's five corrections).**
  The floating "+" glass circle is 52 pt drawn 22 pt from the screen edge inside its 64 pt extra-large control, so
  `floatingButtonFootprint` is 74 (measured on the iPhone 17 Pro simulator): the card's gap to the circle equals its
  16 pt gap to the left edge. A held card dims and shrinks to `pressedCardScale` 0.97, animated `easeOut(fast)` both
  ways, so a tap visibly lets go instead of looking stuck through the push. Selecting and deselecting a pin share one
  `.snappy(fast)` animation; the cards carry `.zIndex(1)`, without which they slid out behind the opaque map and read
  as a cut (30 fps frames), and a pin's own tap selects at once instead of MapKit's half-second double-tap wait. Under
  Reduce Motion the cards cut in place and the press keeps only its dim. The event list keeps its own bottom clearance
  token (`floatingButtonClearance`, 80) now that the footprint stops at the circle's edge. A spot with many events
  shows at most `mapCardListMaxHeight` (352, about five cards; changed 2026-11-06: 400, see below) and scrolls the
  rest, starting at the top for every pin. Screenshots 18-23 under `reviews/2026-11-06-map-fixes/`. (2026-12-04:
  the cards, `floatingButtonFootprint` and the list's cap went with the pull-up panel; the one motion, the
  `.zIndex(1)` and the pin's own tap stand.) (2026-12-04, later: the pin's own tap is gone; the map's one tap
  recognizer selects the pin as the finger lifts, `events.md`, same date.)
- **Sport marks in the app's red, a livelier map card, a list that says it scrolls (2026-11-06, on the user's "the
  event button from the map menu is very boring", "make it more clear that it's a scrollable list" and "I don't really
  like orange color of the sport icons, it doesn't go with red of my app").** (The map card, the panel of many and
  the "+N more" pill superseded 2026-12-04 by the pull-up panel, see the section of that date; the sport marks
  stand.) A design round built three variants in
  worktrees ("Ticket", "Bold mark", "Carousel", over the baseline), captured each on the simulator and had three judges
  rank them by separate lenses; the spec, the per-variant notes and small shots are in
  `reviews/2026-11-06-map-fixes/design-round/`. Merged: from "Bold mark" the sport mark, a white glyph on a plain
  maroon-to-accent fill (`LilyTheme.sportGradient`, `LilyAccentDeep` to `LilyAccent`) with a hairline rim and a soft
  accent glow (`sportFill(in:)`, `AvatarCircle.Tint.sport`), not glass, since a fill is a mark the accent may colour; it
  replaces amber on `EventTypeChip` (a 16 pt mark, the name in ink, glass tinted maroon), the map card, `TournamentTile`
  and the profile's "Games together" rows, and `GlassGlyph` is gone. Amber stays for what it already meant: initials
  and group marks, the nearly-full capacity fill, the aurora's ember (the ember removed 2026-12-03). From "Carousel" the card's layout (title over
  group or place, distance and price trailing in ink, the start in an ink capsule with the accent clock, a short
  capacity meter by the spots); its horizontal paging list was not taken, the vertical list stayed, from "Bold mark",
  with the "Ticket" variant's place-and-count header. A single event is its card alone on its own glass; several sit
  in one glass panel (`Radius.card`) whose header row holds the accent pin glyph, the place in ink semibold and "N
  events here" in `.secondary`, the cards inside drawn `EventPreviewCard(surface: .inset)`, an ink wash
  (`mapPanelCardWash` 0.07) rather than glass on glass. An edge dissolves the cut card to clear into the panel only
  while cards wait beyond it, read off the scroll geometry (`MapCardListEdges` (removed by 2026-12-04)), so it holds at accessibility sizes
  where one card is taller than the list; both fades and the pill animate together on the edges (snappy, nil under
  Reduce Motion). The "+N more" pill, in the panel only and only while whole cards are left, counts the cards after
  the last one at least half in view (`mapCardVisibleShare` 0.5) (superseded 2026-11-06: any part in view,
  `mapCardVisibleShare` 0.01, so a card taller than the list still counts; see events.md) and is a `lilyProminentButton(sizing: .fitted, controlSize: .regular)`: white on the
  accent prominent glass, which reads (the accent never colours small text), with a full-size target. A review
  workflow found the first cut's fades see-through (map pins and labels showed through the cut card and between a
  separate glass header chip and the cards), the top fade popping in one frame and no fade or pill at accessibility
  sizes; the one panel, the shared animation and the geometry-driven edges fixed them. The cap rose 352 to 400 so
  about three and a half of the taller cards show and the cut one reads as "more". Inside the panel a long title
  first truncated, then broke after its first word: beside a `Spacer` a title that may wrap was offered half the free
  width, and in this layout `Text` truncates instead of wrapping until it may take its ideal height; the title column
  now fills the row and takes `fixedSize(horizontal: false, vertical: true)`, wrapping to `mapCardTitleLines` (2), as
  the profile's bio subtitle needed on 2026-11-04. Shots of the merged result: 24 to 29 under
  `reviews/2026-11-06-map-fixes/`; the round's variants, spec and notes under `design-round/` there.
- **Pre-merge review (2026-11-06).** The pre-merge review changed the map list pill to count a card while any part
  of it shows (`mapCardVisibleShare` 0.01), so at accessibility sizes a card taller than the list no longer makes the
  pill count from the top; details in `events.md` (2026-11-06, staging review fixes to the map list). (The pill
  removed 2026-12-04 with the card list.)
- **Corner profile control, first cut (2026-11-07, before its design round).** `ProfileCornerButton` hides the iOS 26
  toolbar item's own glass capsule (`.sharedBackgroundVisibility(.hidden)`, the segmented picker's existing pattern)
  and draws the familiar `AvatarCircle` at `Layout.profileCornerSize` (36): the signed-in caller's initials, the
  person glyph for guests or before the first load names the caller — one glass surface, no glass on glass. The
  contract pins behavior and placement only; size, surface and tint are owed to a rendered design round before the
  relocation slice merges (settled 2026-11-08, below), and the Release two-tab bar needs the owner's screenshot sign-off.
- **Corner profile control, the design round (2026-11-08).** The rendered round the relocation contract owed: three
  treatments of `ProfileCornerButton` built from the same slice-4 working state in worktrees — the baseline (the
  36 pt `AvatarCircle` over the hidden toolbar capsule), the initials or glyph plain inside the item's own glass
  capsule, and a 30 pt circle centred in the 44 pt hit area — each captured on the iPhone 17 Pro simulator on Home
  and Explore, signed in (initials) and as a guest (person glyph), and judged by brand fit, glance legibility and
  consistency with the existing toolbar items. The baseline won all three: the accent coin is the app's identity
  mark and holds its weight beside the trailing capsules; the plain-capsule variant dissolved identity into a
  generic button and paired an ink initial with an accent guest glyph; the 30 pt coin read undersized beside the
  large title, and its explicit 44 pt frame duplicates the bar item's standard tap target. No code change — the
  first cut stands as rendered; the owed-clause comments were resolved. Spec, per-variant notes, the decision and
  the shots: `reviews/2026-11-07-profile-lifecycle-brainstorm/slice4-shots/design-round/`.
- **Owner corrections (2026-11-08): the settings account actions and the corner circle's alignment.** (1) On the
  Settings screen, Sign out and Delete account sat a full `xl` apart on top of their 44 pt hit areas — about 53 pt of
  blank between the labels, which read as unrelated actions. They now stack flush
  (`DesignTokens.Spacing.accountActions`, 0): the hit areas' slack alone holds the labels about 28 pt apart, so the
  pair reads as one account-actions group while the list's `xl` spacing above keeps it clearly off the legal rows.
  (2) `ProfileCornerButton`'s 36 pt circle sat 26 pt from the leading edge — 10 pt right of the large titles' 16 pt
  margin, which the owner read as misaligned (vertical centring was already right: circle and trailing items both
  centre near 84 pt). Measured against the design round's visible-capsule variant, the hidden toolbar capsule keeps
  a 10 pt content inset on the iPhone's and the iPad's bars alike (the system's own capsule sits at 16 pt and 10 pt);
  the button backs out by `Layout.profileCornerCapsuleInset` (10), landing the circle flush with the iPhone titles'
  margin and on the system capsule's own edge on the iPad. A plain `buttonStyle` without the correction left a 4 pt
  residue on the iPhone and was rejected, as was the visible capsule (glass on glass, the design round's loser).
  Both corrections supersede the relocation contract's pins where they conflict (recorded there the same day);
  before/after shots: `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections1-shots/`.
- **Owner correction (2026-11-08): the privacy policy reads in the app, styled as reading content.** By analogy with
  the delete confirmation (an inline-titled screen read in place), `PrivacyPolicyScreen` renders the policy under an
  inline "Privacy policy" title on `ContentScreen`: the date line in `.subheadline` `.secondary`, each section as a
  `LilyTheme.Fonts.cardTitle` heading in ink over `.subheadline` ink paragraphs whose semibold lead runs into the body
  (the served page's `<strong>` leads), and a `.footnote` `.secondary` footer naming the canonical address; the column
  is `readableColumn()`, and nothing is accented (the accent never colours body text). Supersedes the relocation
  contract's browser-link pin for the privacy row; the terms row keeps the browser on purpose. Shots under
  `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections1-shots/`.
- **Owner correction (2026-11-08): the delete confirmation's consequences read as marked rows.** The pre-deletion
  summary's plain sentences became one list of glyph rows: each consequence carries its domain's mark in the accent
  (`person.2` the group transfer, `person.2.slash` the deleted groups, `calendar` the cancelled games, `trophy` the
  withdrawn entries, `trophy.fill` the organizer's cancelled tournaments, `bubble.left` the always-true messages
  sentence; `DesignTokens+Profile.swift`) beside ink text in one `IconColumnLabelStyle` column — the accent-on-mark
  rule, never on the words; the approximate and irreversible notes stay `.subheadline` `.secondary` under the list.
  Two variants were rendered on the iPhone 17 Pro simulator with the mock counts and judged against the flow's
  gravity (destructive, serious, readable): the bare glyph-row list won; the inset glass-card variant wrapped three
  rows of five inside the card's padding and its glass surface read as a tappable card, softening a destructive
  advisory into furniture. The copy logic is untouched (zero-count rows dropped, the messages sentence unconditional
  — the relocation contract's pinned rule; the supersession recorded there the same day). Shots (both variants, final
  en, accessibility XXXL, ru): `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections1-shots/delete-summary/`.
- **Follow-up (2026-11-08): the iPad form sheet's fold no longer cuts Delete account mid-glyph.** With the account
  actions flush, the profile sheet's fixed-height iPad form sheet folded ~6 pt into the red label at rest
  (`corrections1-shots/stage4-ipad/settings-top.png`); the fold now lands on blank hit-area slack:
  `DesignTokens.Spacing.accountActionsFoldClearance` (16) pads the group's top on regular layouts only
  (`\.layoutMode`, never the device), dropping the label wholly below the fold — fully hidden until a scroll, the
  state the pre-correction 24 pt spacing produced — while Sign out keeps ~12 pt of clearance. Compact layouts take
  no padding and stay pixel-identical. A taller sheet was rejected: the iPad form sheet's size is the system's, and
  page sizing would trade the settled floating card for a full page sheet.
- **Owner decision (2026-11-08): the terms are reading content, and the legal screens carry sections alone.** The
  terms of use read in place exactly like the privacy policy (one shared `LegalScreen`: inline title, cardTitle
  headings over `.subheadline` ink paragraphs, `readableColumn()`, nothing accented); nothing about them prompts —
  no version stamp, no accept button (agreement is by use; the gate's removal and what it supersedes are recorded in
  the relocation contract, same date). The privacy screen lost its `.secondary` date line and `.footnote` footer:
  the owner removed both from the reading screen; the served pages keep theirs. Shots (terms in en and ru, privacy in en; top and
  scrolled): `reviews/2026-11-07-profile-lifecycle-brainstorm/corrections2-shots/`.
- **`GlassNavigationRow` is the glass chevron row (2026-11-10, creation-wizard slice 1).** Extracted from
  `SettingsLinkRow` (now a thin wrapper over its action shape) into `Core/UI/Components`: the caller's label in a
  whole-card `GlassCard`, a trailing `.subheadline` `.secondary` chevron as the cue, `.plain` in both its shapes (an
  action `Button`, or `NavigationLink(value:)` for the wizard's pushes) because a default-styled `NavigationLink`
  tints its label with the accent; rendering unchanged on the Profile and Settings rows.
- **The creation wizard's pages are glass, its chrome one scaffold (2026-11-10, creation-wizard slice 2).** The
  owner picked the custom glass substrate over form pages in the side-by-side prototype round (variant B; reference
  shots copied to `groups-plan/creation-wizard-prototypes/small/` beside the plan): capsule fields (`lilyField` /
  `lilyMultilineField`, the sign-in look), section contents in `GlassCard`s, the geocoder's suggestion rows in one
  card directly under the place field, the pick-on-map row as a `GlassNavigationRow`, menu pickers behind an outer
  label (outside a `Form` they draw none of their own). `WizardStepScaffold` pins the chrome: the step title as a
  large navigation title with the "Step n of m" counter under it in caption `.secondary` (the counter is the step
  indicator), Cancel in the toolbar, and a bottom safe-area bar on `.bar` background carrying exactly one primary
  button — Next as the full-width prominent capsule, or the final step's submit through `DraftSubmitButton` grown to
  `.flexible`/`.large` — so the keyboard never overlaps bare content; the final-gate hint names the earlier step
  whose stale issue blocks and pops back on tap. The kind page is glass choice cards, one per offered kind (superseded 2026-11-11, the third round below). The
  scaffold's scroll reader brings the focused capsule into view, animated only when `\.motion` allows movement. The
  bar's exact look over the keyboard and a possible counter glyph stay open for the rendered design round, per the
  plan's one open question.
- **Wizard design-judge round applied (2026-11-10, creation-wizard slice 2).** Three findings against the round-1
  wizard captures: (1) the discard confirmation's visible "Keep editing" action (`AppBranding.Create.keepEditing`) —
  iOS 26 draws a `confirmationDialog` as a centered dialog with no automatic Cancel, and it also swallows an explicit
  `.cancel`-role button (a round-2 render proved it: the `.cancel`-role action was in the tree and the dialog still
  showed the destructive Discard alone), so the keep action is a plain-role button that does nothing but close. (2) The step scaffold's bottom bar takes a `Color.lilySurface` underlay beneath
  `.background(.bar)`: the aurora's brightest patch bled through the bare material as a saturated red spot beside the
  Next capsule (round-1 `basics-typed.png`); the underlay keeps the bar opaque and the material finish while damping
  the bleed — the owner compares the two renders and may call the bare material acceptable instead. (3) The
  pick-on-map row's value is human copy — "Spot set" (`Events.Create.spotSet`, new catalog key in all seven
  languages) or "Not set" — in the wizard's `EventPlacePage` and the shared `PlacePickerRow` alike; raw coordinates
  (`coordinateText`) left every row and remain only the wire's fallback place name (`PlaceResolver`) and the picker
  screen's own concern. Round-2 shots for the owner's comparison: `/tmp/slice2-shots/round2/` beside round 1 in
  `/tmp/slice2-shots/`.
- **The event wizard walks one idea per page, with motion (2026-11-10, second design round).** The owner superseded
  slice 2's three-step grouping (recorded in the step table of `groups-plan/creation-wizard-plan.md`): the event
  flow is now Name (keyboard up on entry) / Type / When / Hosting group / Place / Players / Details, the create
  button on Details. Type is a single choice as glass cards in the kind page's look (`WizardChoiceCard`: the accent
  `chosen` check marks the current choice — accent on the mark, never the words) and picking auto-advances with the
  stack's own push; re-entering shows the choice and the same card advances again. The hosting-group page exists
  exactly when the groups flag is on and the seed locked nothing (`CreationSteps.eventSteps(opening:)`,
  deterministic per attempt; the page shows a placeholder until the groups read lands, `hasLoadedGroups`; the
  placeholder was removed 2026-12-10, the flag now gates the "no eligible groups" footnote alone)
  (superseded in part the same day: the skip-on-none bullet below). Motion,
  all through `\.motion`: the "Step n of m" counter became an animated progress mark (`WizardProgressBar`, a 4 pt
  capsule track whose accent fill grows from the previous step's share on entry — the `IntroPageIndicator` pattern;
  the counter string stays as its accessibility label), and each page's caption and fields ease in with a short
  slide-up and fade (`wizardEntrance()`, 12 pt over `Duration.fast`; reduced motion keeps the fade and a settled
  fill). Steps whose purpose needs extra knowledge carry one `.subheadline` `.secondary` caption under the title
  (owner addition): Hosting group, Place (the either-half-is-enough line, moved up from the hint slot; reworded 2026-11-12, round 5, to the pick-a-suggestion rule), Players and
  Details, in all seven languages; Name, Type and When carry none (superseded 2026-11-11, the third round below). Pinned behaviours unchanged: opaque bottom bar,
  scroll-to-focus, the final-gate hint popping back, submit lock, one-way kind, the dirty rule. Rendered judging of
  the captions' tone and the motion is the follow-up design-judge round.
- **Wizard caption round applied (2026-11-10, after the one-idea-per-page round).** Two caption findings against the
  round-1 captures: (1) the Hosting-group caption parsed two ways — "No group keeps it open to everyone" read
  garden-path as "none does", the opposite — so it now says "A group event lives on that group's page; without one
  it's open to everyone.", no option name mid-sentence; (2) Players and Details trimmed to the one-line read Place
  set the bar for at compact width ("A cap closes the event when full; a number needed lets more join.", "Price,
  what to expect, who you're looking for — all optional."), all three re-translated in the seven languages with the
  catalog byte-stable. Two nits stay owner calls, recorded so the next round judges them on purpose: the Type page
  keeps its always-enabled Next beside the auto-advancing cards (the scaffold's one-bar-per-step chrome), and the
  Name page keeps the always-on issue hint (the plan's pinned mechanism). Round-2 captures (an English keyboard — the AGENTS.md defaults reset
  did not survive the host's boot resync, the capture test switched the live input mode through the globe
  menu; the Type page tapping Basketball so the auto-advance is rendered motion, not a claim):
  `/tmp/s21-shots/round2/`.
- **The hosting-group page also skips on none (2026-11-10, review after the caption round).** The plan's pin —
  skipped when locked, groups off, or none — had lost its third branch: a caller with no group to host in walked a
  dead page whose only content was the read-only "No group" row (and, in no group at all, no explanation either —
  the line keyed on `belongsToGroups`). The fact now rides the opening
  (`CreationWizardPolicy.Opening.hasEligibleGroups`, read once from `MyGroupsStore.eligibleForEvents` in
  `makeCreationWizardModel`, the store the shell loads at sign-in), so `CreationSteps.eventSteps(opening:)` drops
  the step and the walk stays deterministic per attempt, never following the async groups reload; the page's
  explanation line now keys on the same loaded-and-empty read as its read-only row, the belt for a groups change
  mid-attempt. Pinned in `CreationStepsTests`, `CreationWizardPolicyTests` and `CreationWizardModelTests`.
- **Creation wizard, third design round (2026-11-11, owner corrections after trying the flow).** (1) The kind page
  is gone and the "+" menu is back (the plan's Alternative C, adopted after feel: the in-wizard kind transition was
  not smooth); the menu's items open the wizard already seeded, so the first page is always the kind's Name step.
  (2) Every step now carries one plain caption, the Name steps too; the captions were rewritten with no jargon
  ("cap" went) and no semicolons — two sentences instead. (3) The step bar behind Next is transparent: the primary
  capsule sits directly over the content and the aurora, superseding the 2026-11-10 opaque-bar pin (the owner read
  the opaque bar as a dark grey slab). (4) The type step is lighter: a glass search capsule over a two-column grid
  of compact type cards (`WizardTypePicker`, cards 44 pt tall on `Radius.md` glass), replacing the full-width choice
  cards the 34-type list outgrew; auto-advance on tap stays. (5) The When step gained the optional finish time (an
  add affordance, then a picker floored at the start with a clear button; the edit form composes the same control).
  Both follow-ups landed the same day (2026-11-11): the UI suites walk the menu-seeded wizard in this round, and
  the rendered pass is the round-3 captures in `groups-plan/creation-wizard-shots/round3/`.

- **Wizard performance pass: one aurora for the whole flow (2026-11-11, the third design round's item 9, after the
  owner's "feels laggy" report).** Every pushed step page drew its own `ContentScreen`, so a push composited two
  full live auroras (mesh plus grain, each a 30 fps `TimelineView`) with glass over both. The aurora now lives once
  in the wizard shell (`CreationWizardView` wraps the `NavigationStack` in `ContentScreen`) and the step scaffold
  draws transparent content — which needs `.containerBackground(Color.clear, for: .navigation)` on the page: the
  navigation hosting paints an opaque page background that otherwise hides the shell's aurora entirely (proven on
  film: the first hoist attempt rendered the pages on plain black). Steady state is pixel-equivalent (one aurora at
  content strength, stills compared by eye); mid-push the outgoing and incoming pages now share the one background.
  Proof, recorded walks on the booted iPhone 17 Pro simulator with the aurora live (no `-freeze-aurora`), frames cut
  at fps=30 scale=300 and hashed — a repeated consecutive frame while anything animates is a dropped frame: before,
  the cover-open window ran 26/30 distinct frames with one 4-frame stall and the Name-to-Type push 25/30 with three
  stalls (two more windows at 19/30 and 25/30 with stalls up to 6 frames); after, the whole wizard walk shows zero
  repeated frames — two unbroken all-distinct runs of 434 and 1008 frames (14 s and 34 s) cover every push, every
  window 30/30. `WizardEntrance` and `WizardProgressBar` were checked by reading: both animate animatable modifier
  values (opacity, offset, frame width) off one `withAnimation`, so no body re-evaluates per frame; no page row
  needed `Equatable` once the double aurora was gone. The old per-page `ContentScreen` sentence in the wizard
  contracts is superseded by this entry.

- **The map push was the one case the aurora hoist missed (2026-11-11, the round-3 review).** The wizard's three
  map destinations pushed `LocationPickerView`, which drew its own `ContentScreen`, so exactly that push still
  composited two live auroras. The picker now takes `drawsBackground` (default true, so the edit forms'
  `PlacePickerRow` push keeps today's look) and the wizard passes false plus the step pages'
  `.containerBackground(Color.clear, for: .navigation)`, so the shell's single aurora shows through the map page
  too; still: `groups-plan/creation-wizard-shots/round3/map-page.png`. The same review inked the finish-time add
  affordance (`EventFinishTimeControl` through `lilyTextButton`, the accent on the plus mark alone — body-size
  accent text reads at about 3:1 over the aurora): `round3/when-finish.png`.

- **The fourth design round's by-eye corrections (2026-11-11, from the phone).** The floating "+" grows a tenth
  and nudges down-left: `lilyFloatingActionButton()` scales the extra-large glass circle by
  `DesignTokens.Layout.floatingButtonScale` (1.1 — the 52 pt circle reads about 57 pt, drawn and hit-tested
  together) and Explore places it with `floatingButtonTrailingPadding` 24 / `floatingButtonBottomPadding` 14
  (visible gaps about 21 pt trailing and 11 pt bottom — about 5 pt left and 5 pt down from the old `Spacing.lg`
  corner), with `floatingButtonFootprint` 85 and `floatingButtonClearance` 82 recomputed to match; evidence
  `groups-plan/creation-wizard-shots/round4/plus-before.png` against `plus-after.png`. The wizard's discard dialog
  paints its plain action from the tint it inherits, so "Keep editing" read as red as Discard: `CreationWizardView`
  mounts the dialog under an outer `.tint(Color.lilyInk)` (the inner accent tint still wins inside the wizard);
  `round4/discard-dialog.png` shows Discard red and Keep editing white. The Hosting group row answers across its
  full width: `HostingGroupRow`'s choice branch became a `Menu` whose label is the whole `LabeledContent` row
  (title ink, value and `menuChevron` mark secondary), visually unchanged (`round4/group-row.png`; the menu open
  from a title-side tap in `round4/group-row-menu.png`); the wizard group pages dropped their outer label, and the
  edit forms inherit the full-width row.
- **The wizard's Place tail no longer composites under the Next capsule (2026-11-12, round-5 fix pass).** With the
  keyboard up the keyboard's safe area swallows the bottom bar's inset, so the Place step's map row sat under the
  transparent disabled capsule, two texts mashed. Two-part cure, the bar staying transparent: every step's scroll
  content pads its bottom by `DesignTokens.Layout.wizardBarClearance` (76, the capsule plus the bar's padding), and
  the place pages' `scrollTarget` becomes the detail line (`PlaceDetailField.revealMark`) while suggestions are
  shown, so the scaffold centers the cluster's middle — the typed field stays visible above, the map row and hint
  sit clear below (the reveal removed 2026-11-12, sixth round: the owner read the scroll as a jump to the bottom;
  the clearance stays). Centering the map row itself was tried and scrolled the typed field off screen. Evidence: the
  re-shot `place-typed-unchosen` / `place-suggestions` stills in `groups-plan/creation-wizard-shots/round5/`.
- **The sixth round's phone corrections (2026-11-12).** The floating "+" steps further down-left:
  `floatingButtonTrailingPadding` 24 → 30 and `floatingButtonBottomPadding` 14 → 8 (visible gaps now about 27 pt
  trailing and 5 pt bottom), with `floatingButtonFootprint` 91 and `floatingButtonClearance` 76 recomputed the
  round-4 way; evidence `groups-plan/creation-wizard-shots/round6/plus-button.png` (the 6 pt step superseded the same
  day: the owner could not see it on the phone, see the bullet below). The ask to pull the Chats tab's
  unread badge toward its glyph found no supported seam: SwiftUI's `.badge` has no position, and the iOS 26 floating
  bar ignores `UITabBarAppearance.badgePositionAdjustment` on `standardAppearance` and `scrollEdgeAppearance` alike —
  probed at −20 pt with zero movement (`round6/badge.png` against `badge-probe-20.png` and `badge-probe2-20.png`) —
  so the badge stays where the system draws it, already touching the glyph's top-right corner (superseded 2026-11-12, the same day: the owner reaffirmed the ask, so the count is now drawn into the glyph image itself, see the badge bullet below); a hand-rolled badge
  in the `Tab` label is no route either, since the bar honours only the label's title and `UIImage` (the
  symbol-weight lesson above). And the place pages stay at the top while
  suggestions show: the round-5 reveal of the detail line scrolled the whole cluster the moment suggestions
  appeared, which the owner read as the view jumping to the bottom, so the reveal is gone — the pages scroll only
  to the focused field like every other step, `PlaceDetailField` loses `revealMark`, and the map row is scrolled
  clear of the transparent capsule by hand in the room `wizardBarClearance` keeps; `round6/place-top.png` shows the
  typed name and its suggestions still at the top with the keyboard up.

- **The sixth round's nudge made clearly visible (2026-11-12, the same day).** The owner could not see the 6 pt
  step on the phone — measured on the capture rig, round 4 → round 6 moved the "+" capsule's center exactly
  (−18, +18) px at 3x — so the "+" takes a full stride down-left instead: `floatingButtonTrailingPadding` 30 → 42
  and `floatingButtonBottomPadding` 8 → 0 (the owner's nudges used up all of `Spacing.lg`; the scaled circle's visible
  edge now grazes the bottom safe-area line, dipping ~3 pt below it, still a measured ~19 pt clear of the floating
  tab bar's glass capsule and ~19 pt left of the map's selected card; the dip removed 2026-11-12, the same
  day — on a home-button phone it grazed the bar's capsule, so the bottom padding became the dip, see the
  badge-and-clamp bullet below), with `floatingButtonFootprint` 103 and
  `floatingButtonClearance` 68 recomputed the round-4 way (`floatingButtonFootprint` removed 2026-12-04 with the
  map's selected card: on a phone the pull-up panel takes the map's width and the "+" leaves while it is up;
  superseded 2026-12-05: the "+" rides above the panel, see the section of that date). The
  capsule's center moved a further (−36, +24) px at 3x — 12 pt left, 8 pt down; 18 pt left and 14 pt down from round 4 in total. Evidence
  `groups-plan/creation-wizard-shots/round6/plus-button-v2.png` (the Explore list) and `round6/plus-map-v2.png`
  (map mode with a selected pin's card: no collision with the bar and the card's gap kept).
- **The Chats badge becomes ours, and the "+" clears the bar on the smallest phone (2026-11-12, after the sixth
  round).** The owner reaffirmed the badge ask over the recorded negative finding: the system badge is indeed
  immovable on the iOS 26 floating bar, so the count is now drawn into the Chats tab's `UIImage` itself
  (`TabBadgeRenderer` in `Features/Shell/Services`, metrics in `DesignTokens.TabBar`) — a `LilyAccent` capsule,
  20 pt tall like the system's measured 19.7 pt, the count in white 13 pt SF Rounded, capped at "99+", its centre
  `badgeCenterOffset` (−1, +9) from the glyph's top-right corner where the system drew it at about (+13, +3) (the
  y superseded 2026-11-13, the seventh round: 9 → 6, see the round-7 bullet below). On
  the capture rig the capsule's centre moved (−35.5, +13.5) px at 3x — 11.8 pt left, 4.5 pt down — and now plainly
  intersects the bubble (`round6/badge-v2.png` against `round6/badge.png`). The composite draws `.alwaysOriginal`
  (the bar neither tints nor resizes a bitmap), so the glyph is built at the bar's own symbol size
  (`badgeGlyphPointSize` 23, matched against the template neighbours: ink 64 px tall at 3x with the same left
  edge) and its colour follows the selection in `MainTabView`; at zero the plain template label returns. The
  `.badge` modifier is gone; the tab's accessibility value (`AppBranding.Chats.unreadChats`) stays the VoiceOver
  and test seam (`LilyChatTests.expectBadge`). And the floating "+" is now guaranteed clear of the bar on every
  phone: its anchor was always the bottom safe area (never a bar height), but on a home-button phone (iPhone SE
  3rd generation, the smallest iOS 26 iPhone) the bar capsule's top sits essentially on the safe-area line and the
  scaled circle's ~3 pt dip grazed it, so `floatingButtonBottomPadding` becomes the dip itself (0 → 3, with
  `floatingButtonClearance` 68 → 71 recomputed): the visible edge sits on the safe-area line, the capsule stays
  below that line on every device, and the big phones lift the same 3 pt and change nothing else. Evidence:
  `round6/plus-small-phone.png` (the SE's Explore, a clear seam between the circle and the bar) and the "+" in
  `round6/badge-v2.png` (the 17 Pro after the lift).
- **The seventh round's two corrections (2026-11-13).** The Chats badge sits a touch higher: `badgeCenterOffset`
  (−1, +9) → (−1, +6), the capsule's centre 3 pt up with the left overlap kept, so the count rides the bubble's
  top-right arc rather than hanging off it (the y superseded the same day by the chat-corrections round: 6 → 4, see
  the bullet below); evidence `groups-plan/creation-wizard-shots/round7/badge-v3.png` against
  `round6/badge-v2.png`. And the Optional marker has exactly one placement — below the control, wizard and edit
  forms alike. The owner read the event Details step as unstandardized ("Price per person" held the marker inside
  its card while "What to expect" wore it below the capsule), so: the price card's marker moved below the card
  (`EventDetailsPage`), the beside-the-field markers moved below the field (the finish-time add row in
  `EventFinishTimeControl`, the detail rows in `PlaceFields` and `EventDraftForm+Place`, the description row in
  `GroupDraftForm`), and the edit forms' leavable fields wear the marker now too, superseding the round-3
  exceptions: the event edit form's details section (description, looking-for, price in `EventDetailsFields`), the
  tournament edit form's description, and a private group's place name in the group edit form
  (`PlaceFields.nameMarked`, rendered exactly while the visibility makes the place optional, like the wizard's
  page). Still unmarked on purpose: always-chosen choices (player limit, draws, deadline, visibility), the level
  picker (its "Any level" value already says it) and a set finish time (its clear button says it); the
  "Details (optional)" section header and the "Optional for a private group." footer keep their catalog keys, and
  the feedback and report forms (not wizards, not the three edit forms) are untouched. Evidence
  `round7/details-step.png` (uniform markers under price, what-to-expect and looking-for), `round7/when-step.png`
  (the add row's marker below it) and `round7/edit-event-details.png` (the edit form's details section marked the
  same way).
- **The badge a touch higher still (2026-11-13, the owner's chat-corrections round).** `badgeCenterOffset`
  (−1, +6) → (−1, +4): the capsule's centre 2 pt further up, its bottom kissing the bubble's top-right arc instead of
  riding into it, the left overlap kept. Evidence `groups-plan/chat-fixes-2026-11-13/new-badge-crop.png` against
  `old-badge-crop.png` (round 7's `badge-v3` at the same 1:1 crop of the Chats tab). (The offset superseded
  2026-11-17: the minimized bar's circle forced the capsule inward, see the badge-fits-the-circle bullet below;
  that pull was reverted 2026-11-19 and (−1, +4) stands again, the badge hiding while the bar is minimized.)
- **The segmented Home, variant C (2026-11-14).** The owner chose the segmented Home from three rendered prototypes
  (evidence under `~/.claude/projects/<project>/groups-plan/home-redesign-2026-11-14/`: variant-a,
  variant-b, variant-c, downscaled copies in small/): a segmented Events | Tournaments | Groups picker directly
  under the large title, a full-width glass create button under it, one of the caller's lists at a time, and a
  `.footnote` `.secondary` count line over the list — quiet enough not to read as a heading. The create button sets
  the precedent for a glass button carrying an accent mark: the label reads as ink
  (`lilyGlassButton(labelColor: .lilyInk)`) and the accent sits on the plus glyph alone, per the rule that the
  accent never colours text below headline size; the by-eye render check of the productionized screen (the accent
  glyph under glass, the segment switch, mid-refresh states) rides this round's simulator gate. The segment switch
  moves with `.snappy(Duration.fast)` only while `\.motion` allows movement.
- **The grabber on every swipe-closable sheet (2026-11-15, the owner's consistency round).** The stated rule
  (`FormSheet.swift`: the grabber is the hint that a swipe closes it) held only where a sheet hand-rolled
  `.presentationDragIndicator(.visible)` or used the `lockedWhile:` overload; the Profile sheet, Explore's event
  filter sheet and the legal pages closed on a swipe with no hint. Now the grabber lives in the base
  `lilyFormSheet()` — one source, inherited by the `errorCenter:lockedWhile:` overload and every base call site
  (the filter sheet, the sign-in sheet, the creation wizard's regular-width sheets, the poll composer and voters,
  the invite sheet, whose three hand-rolled lines are deleted) — and the two sheets that are no form sheet add the
  modifier themselves: the Profile sheet (`MainTabView`; not wrapped in `lilyFormSheet`, per the ipad note) and
  `LegalSheet` (deleted 2026-12-03: the documents are pages of the sign-in sheet). One deliberate opt-out (the round's review pass): the creation wizard's sheet hides the grabber
  (`presentationDragIndicator(.hidden)` after `lilyFormSheet()` in the shared presenter and in the group detail's
  own mount) because its dirty-draft lock (`interactiveDismissDisabled` while `isDirty || isSubmitting`) is not
  transient — a grabber over a swipe that will not close would lie; a transient `lockedWhile:` lock keeps the base
  grabber (`MatchSheet`, every writing sheet). Evidence
  (profile, filter, legal, and the event edit sheet unchanged) under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-15/item6-grabbers/`.
- **The badge fits the minimized bar's circle (2026-11-17, owner bug report; superseded 2026-11-19: the owner judged
  the moved badge "looks off — move it back", so the offset is reverted to (−1, +4) and the badge instead hides while
  the bar is minimized, see the 2026-11-19 bullet below).** A scroll under
  `.tabBarMinimizeBehavior(.onScrollDown)` collapses the floating bar to one 48 pt circle of the selected tab's
  glyph (measured on the SE simulator — the 17 Pro's Chats list fits one screen and never minimizes; the
  accessibility pill reads "Collapsed"), and the circle draws our composite exactly as the expanded bar does:
  unscaled, untinted, centred. The capsule's centre sat 16.4 pt from the canvas centre, so a single digit reached
  26.4 pt out and poked past the 24 pt rim; a two-digit count reached 29 pt and "99+" 33 pt, because the capsule
  grew symmetrically around its centre. No supported seam offers a per-state image (the bar honours one `UIImage`;
  nothing re-keys the minimized state), so one geometry serves both states and the expanded bar could not stay
  pixel-identical. The least-bad single geometry: `badgeCenterOffset` (−1, +4) → (−5, +5) — the pull biased to x
  because the owner tuned y twice (9 → 6 → 4) and never x — puts the capsule 22.6 pt out, 1.4 pt inside the rim,
  and the capsule's right edge is now pinned at the single digit's, a wider count growing leftward over the glyph
  like the system badge, so every count shares that extent and one canvas. In the expanded bar the capsule sits
  4 pt further onto the bubble and 1 pt lower. Evidence under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-17/item2-badge/` (before/after of both
  states at 1:1 crops, the mock 48 pt circle renders of 3, 23 and 99+); the bound is named in `DesignTokens.TabBar`
  (`minimizedCircleRadius` 24, `minimizedCircleClearance` 1) and the fit is pinned by
  `TabBadgeRendererTests.everyCountStaysInsideTheMinimizedBarsCircle` (farthest drawn pixel ≤ radius − clearance,
  23 pt from the centre).

- **Home's picker-to-create gap (2026-11-17).** The owner reported misclicks between the segmented picker and the
  full-width create button (16 pt apart at the stack's lg spacing). Three prototyped variants — A: the button keeps its
  place and label with the gap grown to 40 pt (`.padding(.top, Spacing.xl)`); B: a compact "+ Create" on the count
  line; C: Explore's floating "+" bottom-trailing — were captured and judged (evidence and per-variant patches in
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-17/item3-spacing/`). **The owner chose A**:
  the labelled button stays, the dead band between the two tap zones roughly doubles, the first card moves ~24 pt
  down. B and C stay available as patches if misclicks persist.

- **The badge hides while the bar is minimized (2026-11-19, owner correction; superseded the same day — the owner judged the count-swap "works terrible", see the fading-overlay bullet below).** The owner judged the 2026-11-17
  inward pull "looks off — move it back": `badgeCenterOffset` is back at the tuned (−1, +4) and the renderer's
  symmetric canvas growth is restored (both byte-exact to the pre-2026-11-17 revision; the circle-fit scan and the
  `minimizedCircleRadius`/`minimizedCircleClearance` tokens are deleted), so the capsule again pokes past the
  minimized circle's rim — and instead of squeezing it in, the Chats label now hands the bar the plain glyph while
  the bar is minimized. No supported seam says "minimized" (`tabBarMinimizeBehavior` has no readable state or
  callback; the iOS 26 accessory traits apply only inside a bottom accessory), but SwiftUI's `TabView` turned out
  to be UIKit-backed — `UIKitAdaptableTabView` hosts a real `UITabBar` holding one pane per state (the 274 pt
  platter and the 48 pt circle on the SE), swapped by `isHidden` — so `TabBarMinimizeReporter` (removed by 2026-11-19)
  (`Features/Shell/Views`) finds the bar from the window (public class check only; the bar joins the window a few
  frames after the reporter's view, so a failed find retries on short deferrals — `AppConfig.Shell.tabBarFindRetryDelay`
  0.1 s, at most `tabBarFindAttempts` 20 — never steady-state polling) and observes the panes' layers by KVO
  (`CALayer` is KVO-compliant where `UIView` is not), re-attaching only when the pane set itself changed, compared
  by identity: the bar's layer churns on every state swap, and tearing every observation down per churn would
  re-create them for nothing. The rule was `TabBarCollapse.isMinimized` (deleted 2026-11-19 with the fading overlay below; `TabBarCollapse.phase` was the rule until the ride bullet below deleted the detector whole): minimized iff the widest visible pane
  (above `DesignTokens.TabBar.paneVisibleAlpha`) is laid out and under half the bar's width — mid-swap both panes
  show and the bar reads as expanded, and a pane before its first layout reports zero width and is no signal, so a
  pre-layout read can never latch the badge hidden (a wrong latch would stand until the next KVO event); the badge
  errs on showing either way. `MainTabView` then passes a zero count, the plain template label, and the circle draws the bare glyph;
  measured on the SE: the label swaps 2 ms after the collapse settles, and the count returns the moment the expand
  starts. Fragility, stated plainly: the two-pane shape and its `isHidden` swap are observed behaviour (iOS 26.5
  simulator), not API; if a future iOS changes the hierarchy the signal is lost and nothing notices — the badge
  simply stays visible in both states and the old overflow, the capsule poking past the minimized circle's rim,
  returns silently: the 2026-11-17 circle-fit pixel scan is deleted with the inward pull, so no test fails then.
  That is the accepted residual risk of the owner's choice (the tuned placement plus the hide), never a stuck-hidden
  badge. The 17 Pro's Chats list never crosses
  the minimize threshold and the iPad's top bar never minimizes, so both always keep the badge. Evidence
  (before/after of both states at 1:1 crops, the 17 Pro expanded shot pixel-identical to the 2026-11-17 baseline,
  frame logs and timings) under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-19/item2-badge-opacity/`; pinned by
  `TabBarCollapseTests` (removed by 2026-11-19) (the width rule, every testable branch of the detector: the wide platter, the small circle,
  mid-swap, the exact midpoint, no pane, a zero bar and the zero-width pre-layout pane) and the restored
  `TabBadgeRendererTests` (the geometry).

- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The unread capsule floats over the bar and fades with its collapse (2026-11-19, owner verdict on the hide
  above: "works terrible"; superseded the same day — the bar-anchored capsule stayed put while the platter animated
  away, see the ride bullet below).** Swapping the composited glyph between the counted and the plain image on a binary
  minimized state could only ever cut: the count dropped in one frame instead of fading, the capsule jumped on the
  swap (the bar lays a 25.5 pt template image out half a point from a 44 pt composite), and mid-expand the
  still-small circle drew the composite cut at its rim — all three inherent to the mechanism, so the mechanism
  changed, not the tuning. The Chats label now hands the bar the plain template glyph while `TabBarBadgeOverlay` (removed by 2026-11-22)
  (`Features/Shell/Views`) floats the capsule as its own `UIImageView` riding the `UITabBar` itself — a bar subview
  above both state panes, so the bar's own hiding and removal carry it and no pane's clip can ever cut it —
  rendered alone by `TabBadgeRenderer.capsule` (one `drawCapsule` shared with the composite, so it is the
  composite's to the pixel) and anchored by `TabBadgePlacement.capsuleCenter`: the owner-tuned `badgeCenterOffset`
  (−1, +4) from the top-right of the drawn glyph's box around the glyph view's centre, which the bar keeps in one
  place whichever image the label hands it, so the composite-to-overlay handoff at startup moves nothing. Finding
  the Chats glyph (SE dump, iOS 26.5): the expanded platter is the bar's widest pane and holds **two parallel item
  trees** (`SelectedContentView` and `ContentView`, three `_UITabButton`s each at identical frames), so the item
  views are deduplicated into x-columns and trusted only when exactly one column per tab shows, Chats the column at
  its tab index (`TabBadgePlacement.chatsColumn`; labels exist but are localized, the index is not); the glyph is
  the button's one `UIImageView`. Visibility is a real fade, not a swap: the panes' layers are KVO-observed as
  before, but the rule is now three-phase (`TabBarCollapse.phase`) — the minimized circle joins the platter on
  screen the moment a morph starts, about 0.7 s before the leaving pane hides (measured pane log: collapse
  12:21:53.87 circle unhides beside the 274 pt platter, 12:21:54.61 platter hides), so "both endpoints visible" is
  the morphing phase and the capsule fades toward the opposite of the last settled state
  (`TabBarCollapse.fadesOut`): out over the collapse, in from the first frame of the expand, an abandoned morph
  correcting itself at the next settle. The endpoints are told on absolute bounds (review fix, same day): the
  48 pt circle and the ~100 pt tab-switch transient pane are absolute sizes on every device while only the
  platter scales with the bar, so the circle is a visible pane at most `AppConfig.Shell.tabBarCircleMaxWidth`
  72 pt — between the measured 48 and 100 with margin both ways — and the platter at least
  `tabBarPlatterMinimumFraction` (half the bar); the first cut's width-relative quarter-bar circle test crossed
  the transient on 400 pt-class bars (the 17 Pro's 402, the Pro Max's 440) and read every tab switch as a morph,
  flickering the capsule 0.45 s per switch, so the rule is pinned at bar widths 375/402/440 and a pane that is
  neither endpoint errs expanded. An attach that lands mid-morph seeds the settled phase as minimized
  (`TabBarCollapse.settle`), so the capsule errs visible and the next settle corrects it — the hard-seeded
  expanded faded it invisible through a morph it attached into. The fade is
  `DesignTokens.TabBar.badgeFadeDuration` 0.45 s ease-in-out (`badgeFadeOptions`), tuned on film against the bar's
  ~0.7 s morph: the first cut faded only after the settle (the capsule hung alone over the list for ~0.8 s —
  `item2-badge-fade/first-cut-collapse-strip-capsule-lingers.png`), the landed cut ramps over the morph in both
  directions with the capsule's anchor not moving a pixel (`collapse-fade-strip-se.png`,
  `expand-fade-strip-se.png`, full video `film-fade-se.mp4`, all under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-19/item2-badge-fade/`). At rest the
  expanded bar reads identical to the owner-tuned baseline: the 17 Pro and SE 1:1 crops match by eye
  (`expanded-17pro-baseline-vs-overlay-vs-diffx4.png`, `expanded-se-baseline-vs-overlay-vs-diffx4.png`); the
  amplified diff shows only a thin sub-pixel halo — the bar lays the template glyph about half a point higher than
  it laid the composite, and the capsule rides the glyph, so the pair moved together while the offset relative to
  the glyph is exactly the tuned (−1, +4). Fail-safe, direction deliberately flipped from the hide: whenever the
  hierarchy is missing or not the expected shape (no `UITabBar` — the iPad's top bar, which never minimizes;
  regular widths never even mount the overlay and keep the composite as before — the find budget spent,
  untrustworthy item columns, a re-created item losing the glyph), `onHosting` reports false and `MainTabView`
  composites the count into the glyph as before, so an unread count is never lost — and never blanks on the way:
  the stand-down is sequenced so the capsule stays up until the composite's body pass has had a turn (a handoff
  may double-draw for a frame in either direction, never show nothing; the first cut's synchronous removal
  blanked the count for at least a frame), a hierarchy churn replenishes the find budget so a late churn can
  never strand the fallback, and a search that spends the budget logs one warning through the `Logging` facade
  (`.ui`) instead of going silent; the recorded costs are the old
  capsule-past-the-rim overflow returning silently, and a signal lost after hosting leaving the capsule showing at
  its last anchor. Fragility as before: only the `UITabBar` class is public; the pane shapes, the two item trees
  and the morph's pane choreography are observed behaviour (iOS 26.5 simulator), not API. Pinned by
  `TabBarCollapseTests` (removed by 2026-11-19) (the phase rule at bar widths 375/402/440, the fade direction and the settle seeding),
  `TabBadgePlacementTests` (removed by 2026-11-22) (the anchor and the trust rule) and `TabBadgeRendererTests` (the untouched composite
  geometry plus the capsule-only render: cache identity, the cap, nothing at zero); the fade itself is UIKit
  runtime behaviour, proven on the film above. The 17 Pro's Chats list never crosses the minimize threshold, so
  only a compact phone that collapses the bar ever fades the capsule.

- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The unread capsule rides inside the platter pane (2026-11-19, owner verdict on the fading overlay above: during
  the collapse the capsule stayed put while the panel animated away, "looks very off").** The bar-anchored capsule
  could never move with the morph: the collapse is a presentation-level animation of the expanded platter pane itself
  (`_UITabBarPlatterView` — the pane slides and scales into the 48 pt circle while crossfading, its model geometry
  never changing, so no KVO fires and nothing outside the pane inherits the motion), and the 0.45 s hand-tuned fade
  ran on its own clock beside it. The mechanism changed again, not the tuning: `TabBarBadgeOverlay` (removed by 2026-11-22) now adds the
  capsule as a direct subview of the platter itself — above both parallel item trees, positioned by converting the
  Chats glyph's centre into platter coordinates (`TabBadgePlacement.capsuleCenter`, the tuned (−1, +4) unchanged) —
  so the platter's own morph carries and fades it with zero timing code of ours: motion and visibility are the
  panel's own by construction, and the minimized circle pane never contains it, so the bare circle stays bare.
  Filmed on the SE: the capsule travels on the shrinking pill's top-right corner and fades with the pane's content
  while the incoming circle keeps the bare glyph (the morph crossfades the two panes), the expand forms the platter
  with the "3" aboard from its first frames, and the rest states match the owner baseline. What the fade knobs
  drove is gone: `TabBarCollapse` (phase, settle, fadesOut), `badgeFadeDuration`, `badgeFadeOptions`,
  `paneVisibleAlpha` and `tabBarCircleMaxWidth` are deleted — their one caller was the hand-run fade, and with the
  ride there is nothing left to time (`TabBarCollapseTests` (removed by 2026-11-19) went with them) — while `tabBarPlatterMinimumFraction`
  stays as the platter trust rule: only a pane spanning at least half the bar hosts the capsule
  (`TabBadgePlacement.isPlatter`, rules in their own file and suite), so the ~100 pt tab-switch transient and a
  pre-layout zero-width pane can never be mistaken for the platter (the review's catch: the widest-subview pick
  could trust the transient mid-swap). Two new traps, filmed: the selection lens
  (`_UILiquidLensView`, a platter sibling UIKit re-adds over the selected item) magnified and bloomed the crisp "3"
  into a red glow whenever Chats was the selected tab — the capsule renders above it by
  `DesignTokens.TabBar.badgeZPosition` (subview re-ordering loses to UIKit's re-adds, a layer z-position does not
  and churns no sublayers); and a re-created item now dies with the capsule aboard (it lives inside the pane's
  tree), which no observed layer announces, so the capsule reports its own eviction (`didMoveToWindow` nil-window →
  a deferred re-attach with the budget replenished; a teardown or stand-down removes it on purpose, `isHosting`
  already false, and must not re-attach). Everything else stands: the find budget and its churn replenish, the
  stood-down warning, the x-column trust rule, the sequenced never-blank handoffs, the composite fallback on
  regular widths and lost hierarchies, the VoiceOver value seam. Fragility as before, plus the lens: the pane
  shapes, the item trees, the lens and the morph's choreography are observed behaviour (iOS 26.5 simulator), not
  API; the platter clips (clips=1), but the morph scales the clip with the pane, so the riding capsule is never
  cut mid-morph — pinned on film — and a rest layout whose clip would cut it stands the capsule down to the
  composite instead (the fit re-judged on every reposition, on model geometry the morph never moves). The
  pre-commit review (high) confirmed six findings — the stale-glyph strand when the bar leaves the window (the
  no-bar path now clears the host and hands back), the per-tab-switch re-attach churn (re-attach only when the
  platter left the bar or the host died), the missing clip safeguard, the stand-down's bare queue hops (the
  capsule leaves in the committing transaction's completion), the renderer's stale header, the transient-trusting
  platter pick — all folded in. Evidence under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-19/item2-badge-ride/` (collapse and
  expand films and strips, the 1:1 morph frames, the 17 Pro six-switch red-pixel trace, the rest crops against the
  owner baseline, the lens-bloom iteration).
  (Superseded 2026-11-20 — the in-item bullet below: the device's lens copies only the item's own subtree, so a
  platter-sibling capsule sat dimmed beneath it; the capsules moved inside the Chats items, one per item tree.)

- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The switch cover: the badge no longer blinks through a tab switch (2026-11-20, owner regression report on the
  ride; superseded the same day — the owner rebuilt the phone and both symptoms persisted there, the device
  mounting its selection glass outside the bar's subviews, see the twin bullet below).** Two symptoms on the committed ride (b1d982d): (A) selecting Chats from any tab blinked the badge, and
  (B) on the owner's phone the badge read ~90% for about a second after an expand. Probed first, not assumed: the
  temporary overlay probe (every host flip, resolve failure, fit trip and churn cause logged; deleted after) shows
  the b1d982d trust gates never fire — no transient stand-downs, no fit trips, the capsule's presentation opacity
  1.00 throughout — so the blink was not our handoff. The film shows the cause: a tab switch mounts a transient
  bar-level pane (`_UIPortalView`/`_UIReparentingView`, crossfading 0.18 → 1.0 over ~0.5 s) hosting the flying
  selection glass ABOVE the platter, where no platter child's z-position competes, and the glass renders the
  capsule dimmed/desaturated for its frames — 1–2 frame dips to ~10% of the badge's red count at every select
  (`item2-badge-ride-fix2/`). The fix mirrors, never moves: `updateCover` (the overlay's
  `TabBarBadgeOverlay+Resolve.swift` half, split under the file length limit) shows a bar-level twin of the capsule
  at `badgeZPosition`, pixel-identical at the capsule's own spot, exactly while a transient pane is up AND the
  minimized circle pane is hidden — so a pure switch is covered above the glass and a morph (circle visible) never
  sees a bar-anchored ghost; the twin leaves with the transient's churn, the circle unhiding, a stand-down or the
  teardown, and an unresolved circle errs off (a brief blink over a ghost); the show rule is the pure
  `TabBadgePlacement.shouldCover`, pinned in its suite. Panes are told apart by runtime class identity against the
  platter's own class (no private names): the circle is the narrowest same-class pane, a transient counts only
  while visible but regardless of width — the select portal measures zero width exactly during its glass crossfade,
  and a laid-out requirement re-opened 1–2-frame dips on both devices (filmed in fix3-verify, repaired same day) —
  and the circle's hidden-flag observation re-syncs on every pane churn so a circle created after the attach still
  clears a mounted cover (the cover review's hardening, same day). Re-filmed: the select-walk red trace has zero
  dips (min 1,108 vs the regression's min 119 across four dip episodes), the cover engages only around switches
  (probe log), and the collapse ride, bare circle and 2-frame expand ramp are unchanged. Symptom B did not
  reproduce on the simulator: the expand reaches full badge brightness within 3 frames (mean-brightness trace flat
  after), the lingering circle pane's content is invisible ~2 frames after the expand, no code path writes the
  capsule's or cover's alpha (grep), and no host flip or fit trip fires — the remaining suspect is the device's
  own glass-settle tail on the platter's content, which the badge follows because riding the pane's own animation
  is the owner's stated requirement; if the badge must snap ahead of the panel's tail, that is an owner decision
  against the lockstep rule, not a defect of the ride. Evidence (films, probe logs, traces, zooms, notes) under
  `~/.claude/projects/<project>/groups-plan/corrections-2026-11-19/item2-badge-ride-fix2/`.

- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The badge twin follows the pane states (2026-11-20, owner re-test on the phone: both symptoms unchanged — the
  simulator diverges from the device).** The transient-detection cover fixed the blink only where the flying glass
  is a bar subview; on the owner's phone both symptoms persisted, so the selection glass there mounts outside the
  bar's subviews (beyond any z-position of ours) and the expand plateau is the platter content's own glass-settle
  tail dimming the riding capsule — both invisible to the simulator, whose glass is simplified. The foundation
  changed from transient detection to a pane-state rule that exists on any hierarchy
  (`TabBadgePlacement.twinShows` over `Pane`, unit-pinned): the badge is drawn by exactly one of two twins — the
  bar-level twin at the capsule's converted spot wherever the platter shows settled (circle hidden or absent: rest
  and every tab switch) or is arriving (both panes visible with the platter unhid last: the badge reads full from
  the expand's first frame, the owner's explicit ask, accepted over riding in), and the riding capsule only while
  the circle unhid last (a collapse, the one morph the badge must move and fade with); an unknown direction at
  attach errs to the ride. While the twin draws, the capsule hides — stacked identical copies would double the
  antialiased edges and break the rest-crop baseline — and the swap lands in one runloop turn at the same
  converted spot, so it is pixel-invisible. Both state panes' hidden flags are KVO-observed (the platter's at
  resolve, the circle's re-synced per churn), and which pane unhid last while the other was visible is the rule's
  one piece of memory. Transient detection (`foreignPane`, `shouldCover`) is deleted. Whether bar level outranks
  the device's selection glass for the blink cannot be answered on the simulator: debug builds record every pane
  flip, churn and a 2 s tail of the bar's real shape (subview classes, frames, hidden flags, presentation alphas,
  twin and capsule visibility) into a ring-buffered `Documents/badge-pane-diagnostics.log`
  (`BadgePaneDiagnostics` (removed by 2026-11-22), compiled out of Release and Staging; ids and class names only), pulled with
  `xcrun devicectl device copy from --device <name-or-udid> --domain-type appDataContainer --domain-identifier
  iris.lily --source Documents/badge-pane-diagnostics.log --destination .` — sim film verdicts and the recipe in
  `item2-badge-ride-fix2/fix5-twin/`. The max review hardened the twin the same day: real
  pane transitions only (`[.old, .new]`, same-value writes ignored), any pane hiding clears the morph memory, a
  changed circle identity clears it too, and the expand memory expires on
  `AppConfig.Shell.twinExpandMemoryGrace` (1 s; the expand settles in ~0.7 s, so the grace fires only on a
  reversed or abandoned morph — filmed with the new reversal walks); the rule is the three-valued
  `TabBadgePlacement.badgeDrawer` (stood down, the carriers are left to the sequenced hand-back — flipping them
  early showed a shaved capsule for a frame); the fit stand-down keeps the glyph behind a `capsuleUnfit` flag
  (nil'ing it looped our own churn through fresh attaches), with the accepted residual that an unfit capsule
  stands the whole overlay down although the twin could carry an unclipped rest; a collapse settling with no
  circle resolved warns once per attach (the device signal that the class-equality pick failed); and the
  diagnostics walk the window above the bar — one level plus anything overlapping the bar — since the glass
  question is unanswerable from the bar's subviews.
  (Superseded later the same day — next bullet: the device recording shows a bar that never flips its panes'
  hidden flags, so this rule never fires there.)
- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The badge saga closes: ride only (2026-11-20, the owner's device recording and restated spec).** A phone screen
  recording of the real bar answered what no simulator film could: the device never flips its panes' hidden flags —
  the pill slides left and fades into a LEFT-side minimized circle as one continuous animation, no pane swap — so
  the pane-state rule above is structurally silent there (the twin never fired; the recorded "2" stood bar-anchored
  and static while the pill moved under it). The owner also restated the spec exactly: the badge must behave
  exactly like the bar's other icons — same scale, position and motion in every bar animation — with one difference
  only, its opacity fading out as the menu shrinks and back in as it expands. That is the riding capsule by
  construction and nothing else: a subview of the platter pane inherits every slide, scale, fade and glass pass the
  icons get, on any hierarchy, with zero timing or state code of ours. The twin and all pane-state machinery are
  deleted (`twinShows`, `badgeDrawer`, `Pane`, the hidden-flag observations, the morph memory and
  `AppConfig.Shell.twinExpandMemoryGrace`); the ride keeps every hardening it earned — platter parenting at
  `badgeZPosition`, the `isPlatter` and x-column trust rules, the find budget with its churn replenish and
  stood-down warning, the capsule's eviction self-report, the `capsuleUnfit` fit guard re-hosting on refit, the
  sequenced never-blank handoffs, the composite fallback, the VoiceOver seam — and `BadgePaneDiagnostics` (removed by 2026-11-22) stays
  the debug-only device microscope (`note(_:bar:capsule:)`). In spec by the owner's rule, not defects: the flying
  selection glass dims the badge during a select exactly as it dims the icons (filmed: through the glass flight the badge never
  drops below 83% of its rest red; at the lens landing its red desaturates for one or two frames while its own
  luminance holds above rest — a white veil, not a darkening — in the very frames the lens brightens the Chats
  glyph itself by a quarter to a half), and the expand's glass settle reads on the badge as on the glyph. Films and the proportionality traces in
  `item2-badge-ride-fix2/fix7-ride-final/`.
  (Superseded the same day — next bullet: a second device recording showed the dim is no passing glass moment on
  the phone: with Chats selected the badge sat beneath the lens for as long as the selection lasted.)
- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The badge joins the item: the lens copies it with the glyph (2026-11-20, the second device recording).** On
  the phone, with Chats selected, the unread capsule sat dimmed beneath the selection glass with the glyph's edges
  crisp over it, persisting after a collapse or expand and pulsing as the reported blink. The recording plus a
  hierarchy probe (archived as `item2-badge-ride-fix2/fix8-initem/probe.log`) explain it: the lens
  (`_UILiquidLensView`, framed to the selected item inside the expanded platter) draws a magnified COPY of the
  selected item's own subtree through a `_UIPortalView` above its glass — the icons look right because their
  copies replace them; a platter-sibling capsule is never in the copy, so it stays in the dimmed backdrop, and no
  layer z-position can beat a portal that simply does not sample it. The capsule therefore lives INSIDE the Chats
  item, directly above its glyph image view, at the owner-tuned offset in the item's own coordinates — and one
  capsule per parallel item tree: the platter draws two full trees at identical frames (`SelectedContentView` and
  `ContentView`, both fully opaque in every settled state, a `DestOutView` punching the backdrop out under the
  lens), which tree the lens samples or a transition fades is not observable, and the glyphs themselves are drawn
  once per tree — so two pixel-identical capsules (`BadgeHost` (removed by 2026-11-22)) are exactly-like-the-icons by construction,
  whatever a tree does: lens copy, selection crossfade, the platter's collapse morph. `badgeZPosition` is deleted
  with the platter-sibling mount; the minimized circle pane is its own platter and never hosts (the bare circle
  stays bare); all the ride hardening stays, the fit guard now converting each capsule's frame into the platter —
  the ancestor that clips. On the simulator, whose lens is simplified, the
  Chats-selected rest crop stays byte-equal to the owner baseline (grain-level diff, YMAX 19) and the
  unselected-item rest matches the previous build at grain; on the device the lens copy now includes the badge,
  magnified and brightened with the glyph — the point of the move, the owner's to confirm on the phone. On film
  the fix7 lens-landing desaturation is gone: the badge's red never leaves 79% of rest on the SE (one two-frame
  window, badge luminance 132% of rest, the glyph's own red at 117% in the same frames — the lens brightens both
  together) and never leaves 81% on the 17 Pro, against 12–14% floors before the move. Films and traces in
  `item2-badge-ride-fix2/fix8-initem/`.
- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The expand rebuilds the selected item; eviction re-resolves in place behind a hand-off grace (2026-11-22,
  the owner's third recording).** With Chats selected, a collapse+expand left the badge at partial opacity over
  the white glyph for up to about a second after the pill settled (the owner's frames: the glass and glyphs at
  rest ~10 frames before the badge's red climbed 13 -> 59). The device mechanism is NOT yet proven: the max
  review showed the success-path hand-off was never delivered at the previous head (the delivery guard dropped
  the `false` once the same-turn `host(true)` re-flipped), so the suspect is the FAILURE branch — the device
  rebuilds the selected item non-atomically on the expand, the eviction delivery's re-resolve meets half-built
  trees (zero-width controls, missing glyphs, a single tree) and fails, and the hand-off's
  plain -> composite -> plain label swaps, each crossfaded by the bar, ride the rebuilding item's own fade as the
  dim badge. The fix keeps the in-place re-resolve (a success never flips the host) and puts the failure behind a
  bounded grace: any churn of a hosted hierarchy arms `AppConfig.Shell.tabBarHandoffGraceSeconds` (0.3 s — a
  deadline, because the rebuild's own churns re-attach faster than the retry timer and burned a counted grace in
  a millisecond on film) in `churnedAttach` — an eviction, a glyph death, a dead-host pane or item churn: the before film
  showed the failing re-resolve arriving via the churn observation while the eviction delivery was dropped behind
  its hand-off, so arming only in the deliveries would have missed the real route — each failed re-resolve logs
  `grace-retry` and keeps the label plain (armed once per episode — the first after film showed a restore churn re-arming it, which under a churn storm over unresolvable trees would keep the count off screen indefinitely) — the badge simply
  absent inside an item that is itself mid-rebuild, strictly better than the filmed dim crossfade — and only a
  spent grace hands off (`handed off after grace`). Ordinary stand-downs (no bar, cold start) hand off at once,
  and a fresh mount whose first fit judgment trips unmounts those capsules synchronously before the hand-off —
  never a shaved commit (the review's regression catch on the in-place path). The probe's capsule census exposed a second silent route on the way: the
  select re-stacks the platter's item trees one level below the observed pane layers about a second after it
  settles, leaving the capsules windowed in a stale, undrawn subtree (mounted, visible-state, right position — and
  not drawn), with every observed layer quiet; bar-level churns do fire around that swap, so every churn now also
  verifies the resolved glyphs are still the drawn trees' glyphs by identity (`hostsAreStale`, the "stale hosts"
  token) AND still drawable — windowed with nothing hidden up to the pane (`isDrawable`; the layer census proved
  the stale tree stays windowed and layer-rooted with clean own-flags while an ancestor below the pane hides
  it) — and re-resolves under the same grace. Sim proof via a temp probe (a
  delayed rebuild kept unresolvable through the grace, a straddling re-resolve fit trip, a churn storm outlasting
  the grace, and the census; deleted
  after): before the grace the delayed rebuild filmed the composite flicker; after it the badge is briefly absent
  and remounts with no label swap, and the fit trip commits no shaved frame. The sim's own expand still never
  rebuilds the selected item, so the device verdict is the owner's rebuild with the pulled
  `badge-pane-diagnostics.log` — `remounted in place`, `grace-retry`, `handed off after grace`, `host(...)` flips
  and `resolved N item glyphs` bursts all count as evidence. Films, logs and traces in
  `item2-badge-ride-fix2/fix11-grace/`.
- (Superseded 2026-11-22: the overlay reverted to the composite-only label — the revert bullet at the end.)
  **The grace diff reviewed: adoption joins the condemnation standard, the budget wedge and the fresh-mount bail
  closed (2026-11-22, the second max-review round).** Nine findings on the fix11 diff, all in. (1) Resolve and
  condemnation judged different things: a re-resolve could adopt the very tree `isDrawable` condemns a frame
  later — the fix11 films' glyphDied -> churn -> adopt spin. `chatsGlyphs` now filters controls and glyphs
  failing `isDrawable` (the alpha floor named `AppConfig.Shell.tabBarDrawableAlphaMinimum`), so a stale hidden
  tree beside the live ones is ignored and an only-stale shape FAILS onto the grace: the probe's whole fake tree
  in an ancestor-hidden container resolved 0 glyphs — never adopted — rode three grace-retries and remounted on
  the restore with zero host flips. (2) The grace relied on a future retry for its hand-off, but a drained find
  budget schedules none — a wedge of hosting-true/hosts-empty/no-timer; `scheduleRetry`'s spent path now
  delivers the hand-off when the grace is armed ("handed off after grace" at +0.105 s on the probe, the census
  tick inside the window reading hosting false / hosts 0 / budget 0), the stood-down warning kept for the
  unarmed lost-bar case. (3) `freshMount` was consumed at reposition entry, so a liveness bail burned the
  never-shaved guarantee and could strand capsules at their zero origin; it is consumed only by a completed
  fit-judgment pass now, and the bail books a reposition — the probe's fabricated bail recentred to the proper
  item spot with the flag consumed by the completed pass and no glyph-death churn. (4) Pre-existing: every pane
  churn re-judges the platter pick (`platterIsStale`, the "stale platter" token) — a stored platter outgrown by
  or hidden beside another qualifying pane re-resolves, a pane-level replacement all glyph rules were blind to;
  a plain minimize (platter hidden, no other qualifying pane) never trips it. The grace and staleness decisions
  are pure pinned rules now (`TabBadgePlacement.handoffStep` / `armedGraceDeadline` / `hostsAreStale`, the
  grace-outlasts-retry-delay relation pinned), the churn half lives in `TabBarBadgeOverlay+Churn.swift` under
  the file-length limit, and the never-blank claims carry the two deliberate carve-outs (a grace retry, a fresh
  mount's fit trip). The matrix on the fixed tree is unchanged: selects SE min 787 with one 1-frame lens bloom
  (71% of rest), 17 Pro zero dips (min 2260 of rest 2604); collapse/expand two-frame ramps with no plateau or
  late pop; the four rests' bar strips pixel-identical to the fix11 baselines (YMAX 0, badge counts
  1168/1144/0/1168; the full-frame diff is the mock fixtures' relative-date text above the bar). Films, logs
  and traces in `item2-badge-ride-fix2/fix12-review/`.
- **The badge saga reverts: composite only (2026-11-22, the owner's verdict after a simulator repro).** The owner
  reproduced the artifact on the simulator — the chat icon's borders visible at the unread badge when the bottom
  menu expands with Chats selected — and ordered the in-bar overlay reverted. Our capture confirms it at 1:1
  (`item2-badge-ride-fix2/fix13-revert/repro/`): after an expand the capsule sits visibly shifted right of the
  owner-tuned spot, the glyph's top-right arc fully exposed where the baseline has the capsule covering it
  (side-by-side.png, the owner baseline against the post-expand tiles), persisting for seconds until the next
  collapse, on both a normal and a slow expand in one run — while the fix12 rest-after-expand shot on the same
  code was byte-flat, so the misregistration is intermittent across runs; the red-count traces were blind to it
  because the shifted capsule's red mass stays inside the badge box. Deleted: `TabBarBadgeOverlay` (+Resolve,
  +Churn), `TabBadgePlacement`, `BadgePaneDiagnostics` (removed by 2026-11-22), `AppConfig.Shell`, their suites, the renderer's
  standalone capsule render and `overlayCarriesBadge`; `MainTabView` always composites the count into the glyph
  (`TabBadgeRenderer`, the owner-tuned `badgeCenterOffset`), and the tab's VoiceOver unread value stays the one
  seam. The accepted trade RETURNS: the minimized circle draws the tab's `UIImage` unscaled, so the count shows
  cut at the circle's rim while Chats is selected (filmed for the owner in `fix13-revert/`). The saga bullets
  above (2026-11-19 through 2026-11-22) are superseded by this revert.
- **The minimized circle goes bare: the count fades with the menu (2026-11-22, the owner-approved follow-up to
  the revert).** `TabBarBareCircle`, a lean UIKit seam mounted like the old overlay was: it finds the bar, then
  the minimized circle pane (its own one-item platter holding one `UIImageView` that UIKit mirrors the tab's
  image into), and whenever that mirror holds one of OUR composites (`TabBadgeRenderer.isComposite` — identity
  by instance or backing `CGImage`, pinned) swaps it for the plain template Chats glyph the count-zero label
  uses. KVO on the mirror's `image` re-applies after UIKit resets it (the identity rule makes a loop impossible
  and keeps every other tab's glyph untouched — Home's circle filmed intact); a pane churn re-finds a re-created
  circle with the bounded budget (`AppConfig.Shell` returned, with `tabBarCircleMaxWidth = 64`: only a
  circle-narrow pane is ever a candidate, judged on model bounds the morph never moves); `MainTabView` keeps the
  composite label unconditionally. Two filmed findings shaped it: the circle SCALES template symbols to its own
  bounds — Home's native house draws just as large, so the plain replacement stays template and reads exactly
  like the other tabs' circles (a point-sized configuration changed nothing, and a drawn-bitmap detour was
  reverted once Home's circle proved large-is-native) — and draws BITMAPS unscaled, which is why the composite
  was cut at the rim. On film (`item2-badge-ride-fix2/fix14-bare-circle/`): the count fades out with the pill's
  own fade and the circle is plain from its first drawn frame in all four rapid cycles — the only composite
  pixels in any formation frame belong to the fading pill itself, so the one-frame flash risk never commits; the
  expand returns the full composite riding the pill's fade-in, with no rim-cut frame; the expanded rests are
  byte-flat to the fix13 baselines (bar-strip YMAX 0); selects and the lens are untouched (SE min 763 of rest
  1131, 17 Pro 2222 of 2612). The capture walks gained a wait on the tab's unread value — the mock count arrives
  with the rooms preload and twice outran a three-second sleep straight into the swipes.
- **The circle guard reviewed: the ferried count is the re-arm's channel (2026-11-23, the second max-review
  round on the seam).** Nine findings folded in: churns re-run the full search with a fresh budget; churn and
  adoption share the condemnation standard (the pure pinned `isDrawable` walk up to, excluding, the pane, with
  the named alpha floor); the adopted circle pane's own sublayers are observed (an image view rebuilt inside a
  persisting pane re-finds the mirror); the swap runs synchronously inside the mirror's KVO callout; a spent
  search with no bar warns once through the facade; a stale retry no-ops once bound. The filmed discovery: at a
  shell swap a fresh guard adopted the OUTGOING bar — still in the window during the crossfade — and went
  permanently silent when it left, because SwiftUI SKIPS `updateUIView` on a representable whose stored value is
  unchanged (`renderer` and `logger` never change), so the promised count-change updates never landed.
  `TabBarBareCircle` now carries `count` purely as the value-change driver, and a healthy update re-judges the
  mirror. A probe stream also showed UIKit re-stamping the composite into the mirror repeatedly DURING minimized
  rest, each stamp answered by a synchronous swap in the same callout — the films stay plain through those exact
  windows, which is the restamp-while-minimized proof; a dedicated count-change-while-minimized walk was
  attempted three ways and abandoned honestly (a mock reply races the departing room's read flusher and lands
  read; the 0 -> 3 preload beats any walk to the Chats tab, warm or cold). The sign-out walk asserts the second
  session's count and films both sessions' circles plain. Films, probe streams and the failed-driver evidence in
  `item2-badge-ride-fix2/fix15-guard/`.
- 2026-11-23 — The merge review found the guard's healthy-update branch calling the bare swap, which no-ops on a
  mirror that silently died (hidden ancestor, rebuilt image view): the recovery channel was dead code exactly
  where the KVO braces had failed. `rearmIfDetached`'s healthy branch now runs the full re-validation
  (`revalidate()`: the condemnation standard, then swap or a fresh search). Re-filmed on the final tree per the
  re-film rule: the collapse/expand triple stays plain through minimized rest with the count returning on expand,
  films under `item2-badge-ride-fix2/fix16-merge-review/`.
- **Detail screens redesigned meetup-like (2026-11-27; the owner called the old event/group/tournament pages "messy, not intuitive" and picked the "Grouped sections" mockup of the three offered).** The three details share one structure: a centered `DetailHeader` (the sport's 72 pt mark, the title, one caption line — the event's start and "Until …", the group's visibility and size, the tournament's format and status), titled glass-card sections ("Details", "People", "About"), the event's map, and a pinned transparent bottom bar (`DetailActionBar` in a `safeAreaInset(edge: .bottom)`, the wizard bar's recipe; superseded 2026-12-05: mounted with `pinnedBottomBar`, so the bar does not drop a moment into the push, see `shell-and-navigation.md` under that date) carrying chat and invite as `lilyGlassIconButton` circles and the one primary control — Join, Leave, Open chat, Create team, or a `DetailBarNotice` glass chip where there is nothing to do. Inline rosters are gone per the owner's spec: the People card (`PeopleSummaryRow` rows with an `AvatarStack` of the first three initials over a thin dark rim) says who hosts and how many are going, and each row pushes the full list (`EventPeopleView` split Hosting/Going, `GroupMembersView` with the roster's menus and its own remove/ban dialog, `TournamentPeopleView` with the entries and Join team). The group picker is Events | Tournaments, the tournament picker Bracket/Standings | Matches. Deleted: `OwnerTitleBlock`, `GroupHeader`, `GroupActionRow`, `EventActionRow` (removed by 2026-11-27), `TournamentHeader` (removed by 2026-11-27), `TournamentActionRow` (removed by 2026-11-27), `TournamentParticipationControl` (removed by 2026-11-27); `TournamentMenu` lost its chat and invite items (the bar carries them under the same identifiers). Checked by screenshot on the iPhone 17 Pro simulator (the throwaway `LilyShotTests`, deleted after the pass).
- **People card folded to one row, spinners off one-tap actions, the bar everywhere (2026-11-28, the owner's follow-up on the redesign).** The card's Hosting and Going rows did the same thing (both pushed the full list), so they are one `PeopleSummaryRow`: "Hosted by Marta" (or "Organised by …") over the count line ("5 going", "34 members", "4 of 8 teams"), the first three circles beside it, one push. The tournament's full list gained an "Organised by" section on top (the organiser is no entry, and the card's separate profile link went with the second row); an event's host already led its list. One-tap actions (Join, Leave, Join team, the full notices, the profile's Message) no longer show the busy spinner — `BusyLabel`/`BusyButton` (both removed 2026-11-29, the third round below: `AsyncButton`) grew `showsSpinner`, the press still disables the control against a second tap; the form sheets' submits keep theirs, where a wait is real work. And the pinned `DetailActionBar` is now the rule for every screen with a primary action: the profile's Message moved into it from the content column.
- **The avatar stack's rim and the busy dimming removed (2026-11-28, the owner's follow-up).** The dark rim between the People card's overlapping circles read as a black outline: gone, the glass surfaces part themselves. And a pressed one-tap action (Message, Join) blinked red → dim → red because the button disabled itself for the request's in-flight window: a spinnerless `BusyButton` now keeps its look while busy (the view model already ignores the second tap), and the tournament bar's Create team and Leave dropped their `disabled(isBusy)` for the same reason; buttons that show a spinner (the form submits) still dim.
- **The event's capacity as a sliding panel, and the hosting group as its own card (2026-11-28, the owner's second follow-up).** The facts card's thin `EntriesBar` read as text: the event detail (and the intro miniature) now draws `CapacityPanel` — a tall capsule whose accent fill slides to the occupied share with the count riding on it, amber nearly full, muted full, still under Reduce Motion; cards and the tournament facts keep the thin meter, and a game without a limit keeps its plain caption. And "Hosted in <group>" left the facts card for `HostedInCard` right under it: the group's mark, "Group" (or "Members only") over the name in ink, the chevron, pushing the group when public and live — the quiet line read as one more fact; the tournament detail keeps `HostedInLine`.
- **The pinned bar morphs (2026-11-29, the owner's ask).** A landed write no longer swaps the bar's buttons in one
  frame: `detailBarMorph(on:)` (in `DetailActionBar.swift`) keys one implicit spring (`Duration.normal`, only while
  `motion.allowsMovement`) on the caller's standing — the event's participation and permissions, the group's access,
  the tournament's participation — so Join cross-fades into Leave in place and the layout slides as the chat and
  invite circles arrive wearing `detailBarIconTransition()` (scale through transparency). Filmed on the simulator.

## 2026-11-29 (second round): centered confirmations, and the whole detail morphs

- Every destructive confirmation is a centered `.alert` now (the owner: the leave question's sheet style read wrong
  and sat badly). One mechanism app-wide: tournament detail and people, group detail and members, chat block, account
  deletion, wizard discard; each alert carries an explicit Cancel, and the wizard keeps its ink tint so Keep editing
  does not read as red as Discard. UI tests confirm through `app.alerts` (one `confirm(_:)` helper; `confirmAlert`
  folded into it).
- `detailBarMorph(on:)` grew into `detailMorph(on:)` and now also wraps the three details' scroll content, keyed on
  what the cards draw (event + participants; group + roster names; the tournament detail): a landed join animates the
  People row's circle arriving, the capacity panel and any rewrapping text on one spring instead of snapping.
- Why "Hosted by …" wrapped to two lines after a join (owner's question, iPhone 15 Pro Max): the join adds the
  caller's circle to the People row's `AvatarStack`, which takes about 19 pt from the title's width, and a long host
  name no longer fits one line. The wrap is legitimate (the name is not truncated); the morph animates the reflow so
  it reads as growth, not a glitch.

## 2026-11-29 (third round): no spinner on any button, and one home per action

- **No button draws a loading icon** (the owner, after still seeing one on the invite sheet's Invite). `BusyButton`
  and `BusyLabel` are gone: `AsyncButton` runs an async action and keeps its look; `DraftSubmitButton` keeps its title
  through the request (its `isSubmitting` parameter is gone); the invite row, the sign-in providers, the email submit
  and the inbox's Accept / Decline lost theirs. A control keeps its look through its own request (a submit whose
  `canSubmit` goes false in flight is passed `canSubmit || isSubmitting`): every view model behind them already
  ignores a second tap, and the screen changes when the answer lands. What else is unavailable meanwhile still dims
  (a sheet's Cancel, the other sign-in providers, the match sheet's Schedule link). Spinners remain where content
  loads (lists, a detail's segments), never on a control.
- **Bottom bar and top menu, the same split on events, groups and tournaments.** The pinned bar holds what you do
  there, each its own button: chat, invite, create a game, create a tournament (a group), and the one main action
  (join, leave, open chat). The toolbar's "…" menu manages the thing itself: Start, Edit, Report, then the destructive
  item last (Leave group, Delete, Cancel tournament). No action lives in both: the group's menu lost Invite and Create
  tournament (the latter is now the bar's trophy circle beside the calendar one), and the event's lone Edit text button
  became the same "…" menu (`EventMenu`). `GroupDetailViewModel.showsMenu` now follows the menu's own items.

## 2026-11-30: the wizard says what it creates, one state line over the bar, cross-fading segments, See all on content

The owner's seventh round on the detail redesign. Checked on the iPhone 17 Pro simulator by screenshot and film
(throwaway `LilyShotTests`, deleted before the gate); logic in `lilyTests`, the captain walk in `lilyUITests`.

- **The wizard names its kind.** The first step's title is "Event name" / "Group name" / "Tournament name"
  (`AppBranding.Create`), and every step carries the kind ("New event", "New group", "New tournament",
  `CreationStep.wizardKindTitle`) as a quiet principal item in the bar's centre, so no step leaves the user guessing
  what they are making. UI tests look the first step up by its new title.
- **The wizard's bar no longer moves on submit.** The flow used to hide Back while a submit was out
  (`navigationBarBackButtonHidden`), so the chevron vanished and Cancel jumped into its place. The lock is now
  `allowsHitTesting(!model.isSubmitting)` on the wizard's `NavigationStack`: Back, Cancel and the fields keep their
  place and look, and take no touches. Proved by forcing the lock on the second step in a throwaway build: the back
  button, the edge swipe and Cancel all did nothing; the submit's film shows the bar unchanged until the wizard closes.
  The lock is a touch lock: the keyboard of a focused field and an accessibility escape are not stopped, and need
  not be, since the close is still refused (`requestClose`, `interactiveDismissDisabled`) and the answer lands on
  whichever step is up (not tried with VoiceOver on a device).
- **One state line, centred over the bar's buttons** (`DetailActionBar(notice:)`; superseded 2026-12-01: the line
  moved to the header and the bar lost its `notice`). "You host this event", "You're in",
  "Registration closed" / "You organise this tournament" and a group's "Invite only" used to stand in the primary
  slot, centred between the icon circles and the trailing edge, so the line sat off the screen's centre and the chat
  was a lone circle beside it. The line now spans the bar above the buttons, and where the caller has nothing to join
  or leave (`Participation.offersAction`, `TournamentParticipation.offersAction` false) and may chat, the chat is the
  primary button "Open chat" under the circle's identifier; the circle is not drawn then, so the action is never in
  two places. Where the chat is not offered either (a detail opened from its chat), the invite takes the slot the
  same way, so no bar ends on a lone circle under the line (`DetailBarPrimary`: action, else chat, else invite;
  the review's find). The same bar draws for a coming and a past game: the difference the owner saw was host
  against participant, not past against active.
- **Segmented panes cross-fade** (`segmentFade(on:)`, `Core/UI/Layout/SegmentFade.swift`): Home's
  Events | Tournaments | Groups, a group's Events | Tournaments, a tournament's Standings or Bracket | Matches and
  Explore's list | map. The leaving pane fades out as the chosen one fades in, in place, `Duration.normal`, under
  either motion preference (nothing moves; `Duration.fast` since 2026-12-01). Trap, filmed: `content.id(selection).animation(..., value: selection)`
  does nothing, because an identity change is carried out by the container that holds the view; the modifier brings
  its own `VStack` and animates that. The value pickers inside forms (player limit, draws, deadline, feedback kind)
  switch no pane and are left alone.
- **"See all" opens on content.** Discover's two screens built a fresh view model on the push and spun until its
  first answer: a spinner on the dark aurora, then the list popping in, read as a black blink. Each now starts from
  what Explore's carousel shows (`TournamentListViewModel.start(from:)`, `DiscoverGroupsViewModel.start(from:)`:
  the list and the position, a first-frame hint like a snapshot, the load still made), so the push slides in filled,
  distances included, and a later state change cross-fades. The spinner remains only for a screen opened with
  nothing to start from.
- **From the review of the branch** (same day, beyond this round's diff): a roster pushed from a group's detail is
  re-identified when an access change rebuilds the detail's `MembersViewModel` (it kept the old role's menus);
  the tournament detail's "opens on its cached detail" line is logged on the first load, not from `init` (a
  destination closure builds a model per re-render); the filter slider's kilometre factor is
  `AppConfig.Events.metersPerKilometer`. Left for the owner: the push-mute flip during a registration in flight
  (`PushCoordinator.register`), and a kept "Anywhere" or 2 km radius that the 5...150 km slider cannot show.

## 2026-12-01: the state line moves to the header, a quicker cross-fade

The owner's eighth round, a day after the seventh. Checked on the iPhone 17 Pro simulator by screenshot and film.

- **What the caller is here reads in the header, not over the bar.** Centred above the buttons (2026-11-30) the line
  still read "very off" to the owner: a pill floating over whatever scrolled under the transparent bar. It is now
  `DetailHeader(status:)`: a quiet chip under the title and caption ("You host this event"; a tournament's "You're
  in", "Registration closed", "You organise this tournament"; a group's "Invite only"). `DetailActionBar` lost its
  `notice` and `DetailBarNotice` is gone: the bar holds buttons alone, and a detail with nothing to do mounts none
  (the event's and the tournament's bars mount on `DetailBarPrimary != .none`, which replaced
  `showsActionRow || participation != .hidden`; an invite-only group mounts none).
- **The segment cross-fade runs at `Duration.fast`** (0.2 s, was `Duration.normal`): the owner found the first cut
  slow on Home's Events | Tournaments | Groups. One constant in `SegmentFade`, so every segmented pane follows.
- A recording note for the day: the Mac's CoreSimulatorService dropped its connections after six days up (every
  `simctl` and `xcodebuild` call, the asset catalog step of a device build included, failed with "connection
  became invalid"); opening Simulator.app and a device shutdown/boot did not bring it back, the owner's reboot did.
- **From the review** (same day): the group's bar follows `GroupDetailViewModel.showsActionBar` (a member reaching
  the detail from its chat with nothing to invite or create mounted an empty strip); each bar's mount and unmount
  sit inside its own `detailMorph`, so the bar fades when it comes or goes instead of popping; the tournament's
  chip is `TournamentCallerStanding` (the organiser whatever the state, a player from the day they entered, "Registration
  closed" for an outsider, nothing but the organiser's once it is over: the bar's old rule had read "You're in"
  over a cancelled tournament); the chip centres a wrapped line.

## 2026-12-03: bold tab glyphs, smoked glass, a red-only aurora that moves, medium button labels, one layer of sheets

The owner's corrections of the day that change the look. The chat's links are in `chat.md`, the sign-in form's
fields in `auth-and-backend.md`, the profile's pushed pages in `profile-and-feedback.md`. Looked at on the iPhone
17 Pro simulator by screenshot, taken by a throwaway UI test deleted before the gate and kept under
`~/.claude/projects/<project>/reviews/2026-12-03-corrections/`: `shots2/` (`explore`, `home`, `chats`,
`event-detail`, `chat-link`, `profile`, `page-name`, `page-interests`, `page-delete`, `guest-signin-pushed`,
`signup-terms`, `confirm-empty`, `confirm-typed`; the password field and the code boxes as they ended in
`shots3/`), the screen before the change in `before-home-guest.png`, and the aurora's motion in `aurora/`.

- **Tab bar glyphs are bold, and Explore's is a magnifier** (the owner: "icons less detailed, more bold").
  `DesignTokens.TabBar.symbolWeight` is `.bold` (was `.light`) and `DesignTokens.Symbols.explore` is
  `magnifyingglass` (was `binoculars`): a house, a magnifier and a bubble, plain outline shapes that each read as
  one stroke. The route is unchanged: `MainTabView.tabLabel(for:symbol:)`, `TabBadgeRenderer` and
  `TabBarBareCircle` build a `UIImage` with a symbol configuration at that weight, the one the iOS 26 bar honours.
  Explore's empty list draws `Symbols.explore` too and follows.
  `TabBadgeRendererTests.theCanvasPadsTheGlyphSymmetrically` compares the canvas's two paddings within 0.001 pt
  now: the bold glyph's size leaves the two sums a rounding error apart, far below a pixel. Supersedes the light
  outline glyphs of 2026-09-29 (`inbox-people-and-push.md`, `shell-and-navigation.md`).
- **One plain glass, smoked dark** (the owner: "glass darker, like dark glass"). (Superseded 2026-12-04, below: the
  black tint and `darkGlassTint` are gone; the glass is the system's own over a dark underlay.) `LilyTheme.glass` is
  `.regular`
  tinted black at `DesignTokens.Opacity.darkGlassTint` (0.45), so cards, fields, chips and glass buttons read as
  smoked glass over the aurora rather than as grey frost. No call site names a plain glass of its own any more.
  Every `.glassEffect(.regular, in:)` passes `LilyTheme.glass` (superseded 2026-12-04: each is `.lilyGlass(in:)`)
  (`GlassCard`, `glassTile`, `lilyField` and
  `lilyMultilineField`, the chat's `PinnedBar` and `ReplyPreviewBar`, the wizard's type cards, the map's selected
  cards, the location picker's pin, `InterestBubble` (removed by 2026-12-15) (`TypeBubble` since 2026-12-13), the new code boxes).
  `lilyChip(_:)` takes it as its
  default (2026-12-04: as a `LilyTheme.GlassSurface`, a `Glass` until then), so the twelve plain chips write
  `lilyChip()` (`DetailHeader`'s status chip, `VisibilityChip`,
  `GroupBadge`, the chat's `DaySeparator`, the event card's price chip, the detail map's "Open in Maps" chip, the
  host, role and captain chips of the rosters, the two seed chips, `TournamentStatusChip`) and only a chip that
  carries a colour or a selection passes a glass (`EventTypeChip`, `ChoiceChip`).
  `LilyTheme.selectionGlass(isSelected: false)` returns it (map pins, `ChoiceChip`), and `lilyGlassButton` and
  `lilyGlassIconButton` are `.buttonStyle(.glass(LilyTheme.glass.interactive()))` (superseded 2026-12-04: the stock
  `.buttonStyle(.glass)` over `glassUnderlay(in:)`), the smoked glass made
  interactive, as a button's glass is. Unchanged: glass that carries a colour tints itself (`ErrorPopup`'s accent,
  `AvatarCircle`'s accent and amber, `EventTypeChip`'s maroon), the prominent accent capsule, and the system's own
  bars. The rule is in `AGENTS.md`: no `.glassEffect(.regular` and no `.buttonStyle(.glass)` at a call site
  (superseded 2026-12-04: dark by what is under the glass, never by a tint; no `.glassEffect(.regular` at a call site;
  and the tab bar is no longer left as it is, it floats over the same underlay (until 2026-12-10)).
- **The aurora: red alone, and seen to move** (the owner: "white spot in the bottom-left corner, colours move
  faster"). The amber `.ember` role is gone from `AuroraRole` and `AuroraPalette.roles`: the bottom-left cell is
  `.surface` like the top-right one, so the red is the only light on the screen (the faint amber over near-black
  was the spot the owner saw as white), and `DesignTokens.Aurora.emberOpacity` went with it. The motion is two to
  three times faster: `driftPeriods` [7, 9, 11, 13] s (were [19, 23, 29, 37]), `glowPeriod` 9 (23), `ripplePeriod`
  11 (29), `rippleCrossPeriod` 17 (41) (superseded 2026-12-04, below: [4, 5, 7, 9], 5, 6 and 11, with larger
  amplitudes and swings), short enough that the glows are seen to move within a glance; amplitudes,
  swings and the reveal are unchanged, and the drift periods stay pairwise incommensurate. Amber stays a sparing
  secondary on marks (initials and group marks, the nearly-full capacity fill), never in the aurora. Test:
  `AuroraGeometryTests.bottomLeftCornerIsSurface` (`paletteHasOneRolePerMeshPoint` lost its ember count). The
  motion is on film: a 10 s recording of the landing (one frame a second in `aurora/sheet.png` of the evidence
  folder) shows the glow moving from second to second. The screenshots show the corner alone, since every UI
  launch passes `-freeze-aurora`. Supersedes the periods in the reference above and "the aurora's ember" of
  2026-11-06.
- **Button labels are medium** (the owner: "button fonts too bold, e.g. Invite"). `LilyTheme.Fonts.button` is
  `.body` at `.medium` (was `.semibold`): a label inside a capsule already has the capsule's weight around it. It
  is the font of `lilyProminentButton` and `lilyGlassButton` and the default of `lilyTextButton`, so every capsule
  and text action follows; `Fonts.itemTitle` and `Fonts.cardTitle` stay semibold. The map list's "+N more" pill
  (`EventMapCardList`) follows too: its label is `LilyTheme.Fonts.caption` as it is, no longer raised to semibold
  (the pill removed 2026-12-04 with the card list).
- **One layer of sheets** (the owner: "some submenus are separate pages, some swipeable pages: unify, one layer of
  swipeable pages"). A sheet never presents another sheet; what a screen inside a sheet opens is a page pushed on
  that sheet's stack, with the bar's back button as the way out (the rule is in `AGENTS.md`). Converted, each
  renamed from `…Sheet` to `…Screen` and without its `errorCenter` parameter, since the sheet it is pushed in
  mounts the popup: `DisplayNameScreen`, `AboutScreen` and `InterestsScreen` (pushed by `ProfileView` as
  `ProfileEditor` values), `FeedbackScreen` and `DeleteAccountScreen` (pushed by `SettingsScreen` through
  `navigationDestination(isPresented:)`). The guest's Sign in pushes `SignInDestination`, the new
  `SignInOptionsScreen`, which `SignInSheet` shows as its first screen everywhere else; and the sign-up footnote's
  legal documents are pushed over the email form as `LegalDocumentScreen` (`LegalSheet` is deleted). The shared
  piece is `DraftScreen` (`Core/UI/Components`): the draft page with the submit in the bar and an optional Cancel,
  which hides the back button and locks the sheet's swipe (`interactiveDismissDisabled`) while its write is out
  and pops on `isDone`. `DraftSheet` is that page at the root of a `NavigationStack` with Cancel, `lilyFormSheet()`
  and its own `errorPopup`, unchanged for its callers (the event, group and tournament edit sheets, the group
  chat sheets). A pushed page prepares its draft itself; `DraftSheet` holds the model too and prepares it once
  for its whole stack (`prepares: false` to the page), so a page pushed over the form and popped again (the map)
  never prepares twice. Removed identifiers: `profile-name-cancel`, `profile-about-cancel`, `profile-interests-cancel`,
  `delete-account-cancel`, `legal-close`. Details per area: `profile-and-feedback.md` and `auth-and-backend.md`,
  same date. **Known remainder, not changed:** a detail screen pushed inside the profile sheet (Activity → an
  event, a group, a tournament) still presents its own sheets. UI:
  `LilyProfileTests.testProfileCardsPushTheirPagesOnTheSheet` (the three cards, then Settings' contact and delete
  pages: each takes the previous bar's place, which a sheet would leave up, and Back returns),
  `testAGuestSignsInOnPagesPushedOnTheProfileSheet`,
  `LilySignInTests.testSignUpShowsTheAgreementFootnoteWithWorkingLinks`, and the delete walk's
  `assertTheDeletePageHasNoWayOut(but:)` in `LilySettingsTests` (at the acknowledgment: no bar button, and an edge
  swipe and a drag on the sheet leave the page up).

## 2026-12-04: glass dark by what is under it, the tab bar over the same black, a livelier aurora

The owner's second round, reported from the phone (iOS 27; the simulator here is iOS 26.5). The tab bar's fade on a
push is in `shell-and-navigation.md`, the sign-in sheet in `auth-and-backend.md`, same date. Looked at on the
simulator by screenshot, kept under `~/.claude/projects/<project>/reviews/2026-12-04-corrections/`: `shots4/`
(`explore`, `home`, `event-detail`, `chats`, `profile`, `providers`, all with the new glass).

- **Glass is the system's own, over a dark underlay** (the owner: "make glass cards a bit less dark and more
  transparent; the bottom menu should be the same darkness/transparency", and of the 2026-12-03 tint: "it looks like a
  workaround for the glass colour: when I reopen the app I see the old bright glass for a moment; if it is a
  workaround, revert it"). The black tint is gone (`.regular.tint(Color.black.opacity(0.45))`, token `darkGlassTint`).
  `LilyTheme.glass` is now a `LilyTheme.GlassSurface` (`material: Glass`, `underlay: Double`, `interactive()`): the
  system's `.regular` glass, untinted, over an underlay of `DesignTokens.Opacity.glassUnderlay` (0.35). The underlay
  is a plain black fill behind the glass, in the glass's shape, so the material draws exactly as the system's does
  over a darker ground. Why not a tint: a tint is the material's own and is drawn when the system draws the material,
  which is how an app back at the front could show its glass untinted for a moment; glass that takes its darkness from
  what it floats over is the same material at every moment. The two view modifiers are in
  `Core/UI/Components/GlassModifiers.swift`: `lilyGlass(_:in:)` (`glassEffect(surface.material, in:)` and the
  underlay; the plain glass unless another surface is named) and `glassUnderlay(_:in:)` (the fill alone, under a glass
  the system draws itself). Every former `.glassEffect(LilyTheme.glass, in:)` is `.lilyGlass(in:)`: `GlassCard`,
  `glassTile`, `lilyField` and `lilyMultilineField`, `PinnedBar`, `ReplyPreviewBar`, the wizard's type cards,
  `EventPreviewCard`'s glass surface, the map's selected card (both replaced later the same day by `PullUpPanel`,
  which is `lilyGlass(in:)` too), the location picker's pin, `InterestBubble` (removed by 2026-12-15) (`TypeBubble` since 2026-12-13;
  the wizard's type cards went the same day) and the code boxes. `lilyChip(_:)`
  and `lilyLargeChip(_:)` take a `GlassSurface` (`lilyChip()` is still the plain one).
  Glass that carries a colour is `LilyTheme.tintedGlass(_:)`, tinted and with no underlay to dull it: `ErrorPopup` and
  `AvatarCircle` (through `lilyGlass(LilyTheme.tintedGlass(...), in:)`), `EventTypeChip`, and the selected half of
  `LilyTheme.selectionGlass(isSelected:)`, which now answers a `GlassSurface` (map pins, `ChoiceChip`).
  `lilyGlassButton` and `lilyGlassIconButton` are back to the stock `.buttonStyle(.glass)`, with `.glassUnderlay(in:
  .capsule)` and `.glassUnderlay(in: .circle)` behind the shape the system draws. The one value `glassUnderlay` is
  under the cards and under the tab bar, which is what keeps them the same darkness. The rule in `AGENTS.md` now
  reads: dark by what is under the glass, never by a tint; no `.glassEffect(.regular` at a call site. **Not verified
  on the phone:** the reopen flash could not be reproduced on the iOS 26.5 simulator (a frame-by-frame brightness
  series of a card across a background and foreground showed no bright frame), so whether it is gone on iOS 27 is the
  owner's to see. Supersedes "One plain glass, smoked dark" of 2026-12-03 above.
- **The tab bar floats over the same black.** (Removed 2026-12-10, see the entry of that date.) `TabBarUnderlay` (`Core/UI/Layout/TabBarFade.swift`) is a band across
  the bottom safe area, the bar's own room, of black at `Opacity.glassUnderlay`. It starts at the safe area's edge and
  comes in over `DesignTokens.TabBar.underlayFade` (10 pt) below it, so nothing that stands on that edge (the create
  button, the map's card, a pull-up panel since later the same day) is under it; it takes no touch and is hidden
  from accessibility. `AnimatesTabBar` mounts it
  on the Home, Explore and Chats stacks on compact widths, and it fades with the bar (`shell-and-navigation.md`, same
  date). A band and not a capsule: the bar is the system's, and its place and its minimised shape are not ours to
  know. The three tab roots are among the screenshots (`shots4/explore`, `home`, `chats`).
- **The aurora moves more** (the owner: "make the background move even more"). In `DesignTokens.Aurora`:
  `driftPeriods` [4, 5, 7, 9] s (were [7, 9, 11, 13]), `glowPeriod` 5 (9), `ripplePeriod` 6 (11), `rippleCrossPeriod`
  11 (17), `driftAmplitude` 0.16 (0.15), `edgeDriftAmplitude` 0.14 (0.08), `rippleSwing` 0.35 (0.25),
  `rippleCrossSwing` 0.15 (0.12). Two bounds hold the numbers. Neighbouring mesh points start a third apart, so an
  amplitude from a sixth up would let them cross and fold the mesh: 0.16 is just under it
  (`AuroraGeometryTests.interiorPointsKeepTheirOrder`, `pointsStayInsideUnitSquare`). And `glowSwing` stays 0.2, so
  the core's crest, `coreOpacity` 0.55 × (1 + 0.35 + 0.15) × (1 + 0.2) = 0.99, does not clip
  (`cellIntensitiesCoverEveryCellAndStayWithinTheirSwing` reads the swings from the tokens). The drift periods stay
  pairwise incommensurate. No recording of this round's motion is on file; UI launches pass `-freeze-aurora`, so the
  screenshots show one frame. Supersedes the periods of 2026-12-03 above.

## 2026-12-04 (later): the map's selected pin pulls up a panel

The owner was shown four designs for the card of the map's selected pin, each rendered, beside the card of that
morning: A, a richer card; B, a carousel; C, a pull-up panel; D, a callout on the pin. The screenshots are under
`~/.claude/projects/<project>/reviews/2026-12-04-corrections/map-card-options/` (`0-current`,
`a-rich`, `b-carousel`, `b-carousel-swiped`, `c-panel`, `c-panel-open`, `d-callout` and the two sheets
`options-1-today-A-B`, `options-2-C-D`). The owner chose C, the pull-up panel, with Join or Leave, Directions and
Invite on it, and asked for tournaments on the map too; tournaments are the next step and not in this change
(done later the same day: the last point below). The
mechanics, the rules, the tests and the open points are in `events.md`, same date; this section is the look.

- **The panel.** One sheet of the app's glass (`lilyGlass`, corners `mapPanelRadius` 28, close to the tab bar's) on
  the map's bottom edge, inside the safe area: across the screen on a phone, 8 pt from its sides, and a column of at
  most 420 pt at the bottom leading corner on a regular width. On top a grabber (36 by 5 pt, ink at 0.3). The
  heading is the sport's mark (44 pt, the maroon-to-accent fill), the title in `Fonts.itemTitle` and ink on up to
  two lines over one `.secondary` line on who is behind it ("Hosted by …", or the group and the host), and a close
  button, a 30 pt circle of ink wash with a `.secondary` cross inside a 44 pt target. Under it three facts at caption
  size, each led by a glyph in the accent with the words in ink and a quieter detail trailing: the start with how
  soon, the place with how far, the spots with a short `CapacityMeter` and the price and the level as chips. The
  chips and the close button are plain ink washes (0.1), never glass: glass on the panel's glass reads muddy. The
  accent is on glyphs only, as the small-accent-text rule asks.
- **The actions** stand at the panel's foot at both heights: the main control (a prominent Join, a glass Leave, the
  disabled "Event is full", or the line "You host this event" in `.secondary`), then the glass icon circles for
  Directions and, for someone who may invite, Invite. (2026-12-04, round 4: above them, at both heights, the
  capsule that opens the event's page; see the section of that round below.)
- **Pulled up** (by the grabber, a tap on the words or a drag up), the panel shows between the facts and the
  actions a hairline rule, the description (up to four lines), "Looking for" with the host's wish (up to two) and a
  row to the event's own page: the host's small avatar, "Hosted by …", "Event page" in `.secondary` and a chevron
  in the accent. (The row removed 2026-12-04, round 4: the way to the page is a capsule in the panel's foot, at
  rest too, and a panel with neither a description nor "Looking for" has nothing to pull up; below.)
- **Several events on one spot** are one panel with a pager over the heading: the accent pin glyph, the place in
  ink semibold, and chevrons either side of "2 of 3". The 2026-11-06 round had turned a carousel down for the
  vertical list; this pager steps by buttons, not by a swipe, and the owner has not seen it yet.
- **Around it.** On a phone the floating "+" fades away while the panel is up, since the panel stands where it
  floats, and comes back with the panel gone (2026-12-04, round 4: it fades where it stands and is no longer
  taken out of the tree, after the owner saw it blink on the way back; `events.md`) (superseded 2026-12-05, round
  5: the "+" does not leave, it rides above the panel; the section of that date below); on a regular width the
  panel is a column at the leading edge, the two never meet and the "+" stays. The panel rises from the bottom edge
  with a fade and leaves by a 0.1 s fade
  where it stands; pulling up and folding are `.snappy(Duration.normal)`; the panel's moves cut under Reduce
  Motion. At accessibility type sizes the detail of a fact goes under its words, and where the map is too short
  for the panel its words scroll above the actions.
- **Seen on the simulator, not on the phone.** Screenshots from the iPhone 17 Pro and the iPad Pro 13-inch (iOS
  26.5) under `reviews/2026-12-04-corrections/map-panel/` (the file names are in `events.md`). No film of the drag
  was taken, and the phone runs iOS 27. The choices the owner has not seen yet (a tap pulls the panel up instead
  of opening the event, a guest's Join, the pager, the "+" leaving, the date with its year) are listed in
  `events.md`. (2026-12-05: the owner has since seen the "+" leaving and chose to have it ride above the panel.)
- **Tournaments (2026-12-04, later).** A tournament stands on the map as the same glass pin carrying the trophy
  where a game's carries its sport, growing and turning red when selected like any pin. Its page of the panel is
  built from the same parts: the sport's mark, the name over "Organised by …", the start, the place, and the
  entries behind the short meter with the format and "Teams of 5" as chips (on a row of their own under a trophy
  glyph when one line cannot hold both); the main control is a prominent "Join tournament" or "Join with your
  team", or the line "You're in" in `.secondary`; pulled up, the description, "Registration closes" and the row
  "Tournament page" (the row removed 2026-12-04, round 4: "Tournament page" is the capsule in the panel's foot,
  at rest too; below). Screenshots: `tournament-badminton-open.png` and
  `tournaments-badminton-joined-kickers-sevens.png` under `reviews/2026-12-04-corrections/map-panel/`; the rules
  are in `tournaments.md` and `events.md`, same date.

## 2026-12-04 (round 4): a text button dims as the finger lands, and the map panel gets a foot

The owner's fourth round of the day: "Resend code" changes colour too slowly when pressed; and, for the map, a
button to the event's page while an event is selected and a smoother switch between Join and Leave. The map's
mechanics, the round's two other map fixes (the selected pin on top, the "+" that blinked), the tests and the open
points are in `events.md`, the sign-out in `shell-and-navigation.md`, same date; this section is the press and the
look. Evidence: `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`, from the simulator
(iOS 26.5).

- **A text button dims as the finger lands** (the owner, on the sign-up code step: "Resend code" changes colour too
  slowly when pressed). Measured with timestamps logged from the app: inside the sign-in sheet's `ScrollView`,
  `ButtonStyle`'s `configuration.isPressed` arrived 151 to 152 ms after touch-down, because the scroll view first
  rules out a scroll; and for a quick tap (about 50 to 80 ms) it turned on and off in the same instant, so nothing
  was drawn at all (`resend-press-before.log`). The fix hears the finger itself. `TouchDownGesture`
  (`Core/UI/Effects/TouchDownGesture.swift`) is a `UIGestureRecognizerRepresentable` over `TouchDownRecognizer`, a
  recognizer that never recognises: it reports `true` in `touchesBegan` and `false` when the touch ends, is
  cancelled or travels past `DesignTokens.Layout.tapSlop` (a scroll), and then fails. With `cancelsTouchesInView =
  false` and a coordinator that lets it run beside every other recognizer it takes no touch from anything.
  `LilyTextButtonStyle` now builds a `LilyTextButtonLabel`, a private view that keeps `isTouched` in `@State` and
  wears the gesture: the label is at `Opacity.pressedTextButton` while the button is enabled and
  `configuration.isPressed || isTouched`, at once on the way down and back over `DesignTokens.Duration.fast`
  (ease-out), so a tap that is over in a few frames is still seen. After: the dim lands 1 ms after touch-down
  whatever the length of the press (`resend-press-after.log`). It applies to every `lilyTextButton`, not to the
  code step alone. Two fixes from the review of the round, both in `LilyTextButtonLabel`. The release fade
  animates the dimming alone (`.animation(…) { $0.opacity(…) }`), never what the tap changes in the label: keyed
  on the whole label, the password eye's glyph swap rode the 0.2 s ease. And `.onChange(of:
  configuration.isPressed)` clears `isTouched` when the button gives a press up (a context menu rising under the
  finger, as on a poll's footer action inside a chat row), so the lifted preview is not left dimmed. Known and
  accepted: a scroll that starts on a text button dims it for the first 10 pt of travel and fades back. Two
  facts worth keeping: a `UIGestureRecognizerRepresentable` is not a `Gesture`, so it cannot
  be attached with `simultaneousGesture`, and its simultaneity goes through the coordinator's
  `gestureRecognizer(_:shouldRecognizeSimultaneouslyWith:)`; and without that delegate method the button's own
  pressed state arrived only at release. `DesignTokens.Layout.mapTapSlop` was renamed `tapSlop` (10 pt), the one
  value for the two recognizers that judge a tap themselves (`MapTapRecognizer`, `TouchDownRecognizer`). Neither
  the recognizer nor the timing has a test; the two logs stand for it. Simulator only.
- **The way to the page is a capsule in the panel's foot** (the owner asked for a button that opens the full event
  page while an event is selected). At rest and pulled up alike the foot is two rows: the page's name ("Event
  page", "Tournament page") in semibold caption ink on a capsule of ink wash (0.1, the wash of the panel's chips
  and close button) with the accent chevron at its trailing end, at least 44 pt tall, pressed like a card
  (`PressFeedbackButtonStyle`); under it the main control with the Directions and Invite circles. The row that
  carried the link inside the pulled-up details (the host's small avatar, "Hosted by …", "Event page" in
  `.secondary`) is gone: the header already names the host. `panel-rest.png`, `panel-up.png`. A recorded
  exception to the button rules: `MapPanelPageLink` is a row on a wash, not one of the capsule buttons that go
  through `lilyProminentButton` / `lilyGlassButton`. It is sized by `frame(minHeight:)`, like `tappableLabel`, and
  capsule-shaped only to sit with the buttons under it; "nothing puts a `frame` on a capsule label" is about
  those buttons.
- **A panel with nothing to pull up has one height.** A game with neither a description nor "Looking for", or a
  tournament with neither a description nor a registration close, shows the grabber as a mark only and answers
  neither a tap on its words nor a drag up; a drag down sends it away. `panel-bare.png`.
- **Join turns into Leave through a blur** (the owner asked for a smoother switch). The main control is replaced
  as a whole under `.blurReplace`, the one leaving blurring out as the next blurs in; the Invite circle scales in
  through transparency, as on a detail's bar; the count's digits roll. All of it runs on the detail screens' one
  spring (`detailMorph`, `.spring(Duration.normal)`) and is still under Reduce Motion. A plain cross-fade was tried
  first: the new capsule is narrower than the old, and for two frames the two labels read side by side as
  "LeaveJoin". A guest's Join and a member's are one control, and both the control's identity and the morph's key
  read the action as drawn (`EventPanelAction.drawn`, `TournamentPanelAction.drawn`), so a guest who signs in from
  the panel keeps the same Join: nothing is swapped and nothing animates.
  `join-morph-frames.png`, `leave-morph-frames.png`, `joined.png`.
- **Seen on the simulator, not on the phone** (iOS 27). The "+" in particular: it now fades where it stands, after
  the owner saw it blink on the phone, which the simulator did not show (`events.md`). Open, for the look: the
  selected pin can lie under the panel, one row taller now, and the camera does not move to clear it; and the
  invisible "+" stays reachable by VoiceOver and Voice Control while the panel is up (a `Menu` cannot be hidden
  from the tree), where what an activation does was not tried. (Superseded 2026-12-05, round 5: the phone's
  recording showed the fade steady and the corner blinking, the "+" now rides above the panel, and the invisible
  "+" is left only where there is no room above the panel; the next section.)

## 2026-12-05 (round 5): the "+" rides above the map's panel

The owner's fifth round: the "+" on the Explore map still blinked on the phone (iOS 27) after round 4's fade in
place, and the sign-up form's agreement stood cut at the half sheet's edge. The sheet is in `auth-and-backend.md`,
the map's mechanics, tests and open points in `events.md`, same date; this section is the look. Evidence:
`~/.claude/projects/<project>/reviews/2026-12-05-corrections/`.

- **The "+" rides above the panel; it no longer leaves the corner.** The phone's recording, cut frame by frame,
  showed the "+"'s own fade steady at every return (`phone-plus-patch-redness-luma-per-frame.txt`). The blink is
  the corner changing hands: the panel's red Join capsule and its round glass Directions button fade out there in
  two frames, the corner is empty for about one, and a round red "+" fades in over five or six frames
  (`phone-plus-return-frames-30fps.png`, `phone-plus-return-corner-frames.png`). No smoother way of leaving and
  coming back to that corner cures it. Shown three options (the panel above the "+", the "+" above the panel, the
  "+" back later with a pop), the owner chose the second. On a phone with the map alone the "+" now stands above
  the panel's top edge, at its usual distance from the trailing edge: 12 pt (`floatingButtonPanelGap`) from the
  edge to the button's layout box, about 9 pt of air as drawn, since the scaled circle overhangs its box by
  about 3 pt. It rises with the panel and keeps above it as it is pulled up; it comes down beside a panel that
  folds, and 0.1 s (`Duration.mapPanelLeave`) after one that has gone, since that one fades where it stands. A
  page opened from the panel, or another tab, leaves it where it is, and it is there on the way back with no
  second rise. Under Reduce Motion it cuts to its place.
  Where the room above a pulled-up panel cannot hold it under the map's location button (64 pt kept at the top,
  `floatingButtonTopClearance`) it fades away, taking no touch until it is back in sight, and fades back once
  there is room and the panel is out of the way. On a regular width nothing changes.
  Seen on the simulator: `sim-plus-rides-above-panel.png`, `sim-plus-rise-frames.png`, `sim-plus-fall-frames.png`,
  `sim-plus-follows-pull-up-frames.png` and `sim-plus-stays-on-return-from-tab-frames.png`;
  the phone check is owed. Open, for the look: the lifted "+" can stand over a pin near the panel's top right
  corner, and the selected pin can still lie under the panel. Supersedes "the "+" fades away while the panel is
  up" of 2026-12-04 and its round-4 form above.

## 2026-12-07: what the coaches feature adds to the shared look: rating stars, a fourth tab, the editors' toolbar submit, the wizard's chrome

The coaches feature (slices Y1 to Y6 of the coaches plan, 2026-12-06 and 2026-12-07) has its own record in
`coaches.md`: the screens, the decisions and the three rendering rounds of each slice. This section is only what
it adds to, or leaves as it was in, the look every screen shares. The captures of the built screens are under
`~/.claude/projects/<project>/groups-plan/coaches-design-2026-12-06/built/` (`y2` to `y6`, one folder a
slice, the iPhone 17 Pro class simulator on iOS 26.5).

- **Rating stars are one component, lit in a colour of their own.** `lily/Core/UI/Components/RatingStars.swift`
  holds the three pieces: `RatingStarFill`, the pure rule (a rating out of five rounded to the nearest half, each
  star full, half or empty: `star.fill`, `star.leadinghalf.filled`, `star`; `RatingStarFillTests`); `RatingStars`,
  five glyphs at a font the caller picks, read aloud as the number ("Rating 4.9") and not as five glyphs; and
  `RatingLine`, the stars with the average in ink and the count of reviews in `.secondary`, the numbers moving
  under the stars where one line is too narrow (the largest type sizes). A lit or half-lit star is drawn in
  `Color.lilyStar`, the new colour set `lily/Assets.xcassets/LilyStar.colorset`, `#F2B33D` in both its
  appearances; an unlit one is `.secondary`. Nothing else wears that colour: beside the component its only users
  are the single lit star before the average on a coach's page (`CoachStatsRow`) and the stars one taps in the
  review sheet (`CoachReviewSheet`) (since 2026-12-11 also the star before the average on the Coaching pane's
  week card, `CoachingWeekCard`; marked 2026-12-26), and no text, surface, glass tint or aurora role takes it.
  How this sits with "amber as a sparing secondary": the rule's amber is `lilySecondary` (`#F2B84B` in the dark
  appearance), kept since 2026-12-03 to marks (initials and group marks, the nearly-full capacity fill) and out
  of the aurora. The stars follow the same reading, a colour on a mark and never on words, but they are a second
  amber beside it, a little deeper, in a colour set of their own, and one more use on the rule's short list. On
  the coaches screens themselves the stars are the only amber: every avatar there is `AvatarCircle` in its
  default accent tint, which is also how the feature's visual review read the captures. The two ambers have not
  been put side by side on one screen, and no record says the owner compared them.
- **A fourth tab, Coaches, between Explore and Chats.** The bar reads Home, Explore, Coaches, Chats
  (`AppTab`, the tab behind `AppConfig.FeatureFlags.coaches`). Its glyph is `DesignTokens.Symbols.coaches`,
  `stopwatch` (superseded 2026-12-11, see below: `figure.2`), drawn by the same `MainTabView.tabLabel(for:symbol:)` as the house and the magnifier: a `UIImage`
  with a symbol configuration at `DesignTokens.TabBar.symbolWeight` (`.bold`), so it is an outline of the same
  weight as its neighbours and is never filled by the bar (the rule of 2026-12-03 above). Only the Chats tab
  still has a label of its own, for the count drawn into its glyph. The same stopwatch (superseded 2026-12-11,
  see below: the same two figures) is the mark of a booking
  notice in the inbox and of a session request in a conversation (`AvatarCircle(systemImage:)` on
  `BookingNoticeCard` and `BookingRequestCard`). On a regular width the tab is one more button in the iPad's top
  bar. The mechanics of the tab are in `shell-and-navigation.md`, 2026-12-06.
- **The coach's editors submit from the bar as a toolbar text action.** `ToolbarSubmitButton`
  (`lily/Core/UI/Components/ToolbarSubmitButton.swift`) is a draft's Add or Save in a navigation bar, worn
  through `lilyToolbarTextButton()`: the bar draws the capsule and the label takes the ink. A prominent button
  in that place is redrawn by the bar in the accent with a dark label, unlike every other prominent button of
  the app, which is what the visual review found on the editors as first built ("red toolbar Add / Save with a
  black label"; `06`, `06b`, `08b` and `11` in `built/y6/` show them after the change). Its three users are the
  offer editor and the hours-rule editor
  (`CoachOfferEditorPage`, `CoachRuleEditorPage`: "Add" for a new one, "Save" for a stored one) and the coach's
  profile page (`CoachingProfileView`). `DraftScreen`'s own submit, in the draft sheets and the profile's pushed
  editors, is still `DraftSubmitButton` in the prominent style; this feature neither changed nor re-captured it.
- **The creation wizard's chrome is every paged flow's, and looks as it did.** The become-a-coach flow (five
  steps; seven since 2026-12-11, and an end page of its own, see below) wears the chrome the event, group and tournament flows wear: what the flow makes as the bar's
  principal item ("Coach on iskra", as "New group" there), the step's large title over the progress mark, a
  caption, Cancel, and the one primary button in a transparent bottom bar. For that the chrome became generic
  over the step (`WizardShell`, `WizardControlling<Step>`,
  `WizardStep`, `WizardStepScaffold<Step, Content>`, `wizardPresenter`, `WizardMapPage`,
  `WizardPlaceMapRow<MapStep>`, `PlaceMapRowLabel`, all under `lily/Features/Create`); nothing in how a creation
  flow is drawn changed. Cancel stands at the leading edge (`WizardCancelItem`,
  `ToolbarItem(placement: .cancellationAction)`), exactly as on `staging`: from the second step on the bar
  reads Back, Cancel, then the kind's title, off centre, as the creation flows always did. Slice Y6a had moved
  Cancel to the trailing edge to centre that title, for every flow; the close-out (Y6b, 2026-12-08) put it back,
  so the step captures of `built/y6/` (the coach flow's `05` to `05d`, `07`, `07b` and `08`, the event
  flow's `40` to `40e`) show a Cancel at the trailing edge that the tree no longer has (checked on `05d`). One
  option is new on the scaffold, `fadesIntoBar`: a page
  that passes it ends above the bottom bar and fades out into it (`BottomEdgeFade`, moved from the interests
  page to `lily/Core/UI/Effects`) instead of scrolling on under the transparent capsule. Only the coach flow's
  five steps pass it, so their "Next" does not float over the fields with the keyboard up; the creation flows
  keep the default and still do (`40e`), which is as they were before the feature.
- **Nothing spins (2026-12-10, the owner: "I want to get rid of the loading icon entirely in my app, it
  shouldn't be used anywhere"; asked what should stand in its place, the owner chose "nothing, content fades
  in" over skeleton shapes).** Every `ProgressView` is gone (43 places), and a SwiftLint custom rule,
  `no_spinner` in `.swiftlint.yml`, refuses a new one in the app's sources. The rule for a screen: draw at once
  what is already known (the opener's copy, a snapshot, a cache, a name carried in the destination); where
  content is still awaited stands `LoadingSpace` (`Core/UI/Components`: nothing to see, a spinner's footprint so
  the caller's frame and padding lay out as before, "Loading" to VoiceOver, identifier `loading-space`); what
  arrives fades in through `arrivalFade(on:)` (`Core/UI/Layout`, `Duration.arrival` 0.25 s, the curve named
  once as `Animation.arrival`). The fade is `InPlaceFade`, the modifier `segmentFade(on:)` always was: it wraps
  the subtree in a stack and gives it an identity per key, so the key is the load's phase and never the content
  (`LoadPhase` in `Core/Changes` for a thing read once: waiting, arrived, gone, failed; `ListState` for a list),
  and nothing that must outlive the swap (a loading task, a sheet, a destination, a focused field) sits inside
  it. A screen reached by a reference alone is `LoaderScreen`: the name on the bar at once, the detail mounted
  whole under a waiting screen that fades away, because two opaque `ContentScreen`s fading across each other
  dim the aurora they share. "Loading more" rows under a list are gone outright. What still moves while
  something is awaited, left for the owner to judge: the system's pull-to-refresh mark, which shows only under
  the finger's own pull, and the three progress rings on attachments (an upload on a strip tile, a file's and a
  video's download), which draw a share, not a spin. Area notes of the same date: `events.md`, `chat.md`,
  `inbox-people-and-push.md`, `groups.md`, `tournaments.md`, `coaches.md`, `profile-and-feedback.md`.
- **The tab bar floats over nothing of ours (2026-12-10, the owner: "a strange dark line at the bottom beyond the
  bottom menu, particularly visible when the bottom menu is collapsed").** The line was `TabBarUnderlay` (removed by 2026-12-11), the
  black band laid across the bar's room on 2026-12-04 so the bar's glass read as dark as the cards': a band
  because the bar's shape is the system's, which is exactly why it stayed full-width when the bar minimised to
  its circle. The band, its mount in `AnimatesTabBar` and `DesignTokens.TabBar.underlayFade` are removed; the
  bar is the system's glass over whatever scrolls under it (`shots/10-tabbar-collapsed.png`,
  `11-tabbar-whole.png` under `reviews/2026-12-10-corrections/`). This supersedes "The tab bar floats over the
  same black" above; the cards keep their underlay.
- **A filter that narrows says so (2026-12-10).** `FilterButtonLabel` (the toolbar glyph filled in the accent
  with the count of criteria in ink beside it; Discover's one-criterion dropdowns take the accent alone) and
  `FilterLineBar` (the glyph, the criteria in words on one line, Reset; plain at a page's margin, on a glass
  capsule over a map; superseded 2026-12-13 by `ActiveFilterSection`, a small glass section, see that date).
  The owner chose "badge + summary line" over either alone. The line is words, not chips:
  "filter criteria are never a chip row on a screen" stands. Details in `events.md`, same date.

## 2026-12-11: Reset is a button beside the filter's words, and the "+" stands clear of the tab bar

- **Reset stands out (the owner: "make filter Reset stand out a bit, now it blends with the filter text,
  especially on the map view").** (`FilterLineBar` was replaced by `ActiveFilterSection` on 2026-12-13; Reset
  is still this capsule.) In `FilterLineBar` Reset was a text button in the caption font and in ink, the
  same ink as the criteria beside it; over the map both stood in one glass capsule and read as one phrase
  ("Football Reset"). It is now the app's secondary capsule (`lilyGlassButton(sizing: .fitted, controlSize:
  .regular, labelColor: .lilyInk)`, the look of every in-row action). At a page's margin it ends the line;
  over the map the words keep their glass capsule and the button stands beside it as a capsule of its own, the
  two as tall as each other. No accent: the accent stays on the glyph that says the filter is on. Seen on the
  simulator (`shots3/02-list-reset.png`, `03-map-reset.png` under `reviews/2026-12-10-corrections/`).
- **The "+" rests higher (the owner: "the plus button overlaps with the bottom menu, make it a bit higher").**
  `floatingButtonBottomPadding` 3 -> 15 (the 3 pt the scale overhangs plus `Spacing.md`), with
  `floatingButtonClearance` now derived from it (68 + the padding = 83). The 2026-10 entries above put the
  circle's edge on the bottom safe-area line with "about 19 pt clear of the floating tab bar"; since the tab bar
  became the system's own that line is the top of the bar's capsule, so on the 26.5 simulator the circle
  touched the bar (about 3 pt of air) and on the owner's phone (iOS 27) it overlapped. It now shows about
  15 pt of air on the simulator (`shots3/01-plus-default.png`). Above the map's panel nothing changes: the gap
  over the panel is `floatingButtonPanelGap`, and `FloatingButtonLift.lift` is clamped at zero now that the
  rest is higher than that gap. Tests: `LilySmokeTests.testThePlusStandsClearOfTheTabBar`,
  `FloatingButtonLiftTests.aPanelUnderTheRestingButton`. Not checked on the phone.

## 2026-12-11 (coaches, round 2, phase 1): two figures on the tab, a card set apart by a rim, a flow that ends on a page

What the first phase of the coaches round adds to the shared look. The screens, the owner's words and the tests
are in `coaches.md`, same date; the mock-ups the owner chose from are
`~/.claude/projects/<project>/groups-plan/coaches-ideas-2026-12-11/coaches-ideas.html` and the captures
`~/.claude/projects/<project>/reviews/2026-12-11-coaches/shots/`. Nothing is committed by this entry.

- **The Coaches tab's glyph is two figures (the owner: "Let's do coach and player").**
  `DesignTokens.Symbols.coaches` is `figure.2`; it was `stopwatch`, which the mock-ups' first page says "says
  'timer', not 'coach'". It is drawn as before, by `MainTabView.tabLabel(for:symbol:)` at the bar's bold symbol
  weight, so it is an outline of its neighbours' weight. The mock-ups offered seven marks and picked a whistle,
  which the system does not have and which would have been a custom symbol in the asset catalog; of the two
  figures they note that it "is close to the Groups glyph" (`person.3`). The owner took the two figures. The one
  token is also the mark of the ways into coaching (Find's card and quiet row, the Profile row, the flow's end),
  of the inbox's booking cards and of a conversation's request card, so all of them changed with it
  (`a1-find-card.png`, `a4-end.png`, `p1-profile.png` among the captures).
- **A card set apart: the next session wears an accent hairline.** `NextSessionCard` (My sessions and Home) is
  the app's glass card with one line more: a rounded rectangle stroked in the accent at 55 %
  (`DesignTokens.Opacity.nextSessionRim`), one point wide (`DesignTokens.Layout.nextSessionRim`), laid over the
  card and taking no touches. It is the first card in the app that says "this one first" by its edge; the cards
  beside it stay borderless, dark by what is under them. The accent rule holds: the rim is a mark, the words in
  the card are ink and `.secondary`, the day stands in the caption ("Your next session · Tomorrow"), and the one
  filled thing is the Message button, prominent, beside a glass Directions (`b1-my-sessions.png`,
  `h1-home.png`). Whether the rim reads over the aurora on a phone was not checked.
- **The door card is set apart by where it stands and by its mark, not by a rim.** `CoachDoorCard` is a plain
  glass card, first on Find: the coaches mark at the title size in the accent beside "Coach on iskra" in the
  card-title font and one `.secondary` line, then a prominent "Start in 2 minutes" and a glass "Not now", side by
  side while they fit and under each other otherwise (`ViewThatFits`). (Its words and its layout were replaced
  2026-12-20 on the owner's word: "Are you a coach?", two sentences and "Become a coach", everything centred, the
  app's first centred card; `CardButtonsRow(alignment: .center)`. Every other card keeps the leading row, and
  whether they follow is the owner's call. `docs/notes/coaches.md`, last section.) Once put away it is the quiet glass row
  under the list that Find had before (`GlassNavigationRow`). The card's coming and going moves the search field
  and the list on the arrival curve, under `\.motion`.
- **The first paged flow that ends on a page.** The creation flows close onto what they made, and the coach
  flow closed onto the Coaching pane; the mock-ups: "An end that says it worked ... Today the flow just closes."
  `CoachWizardEndPage` is that end: the coaches mark at 54 pt (`DesignTokens.Layout.coachDoneGlyph`) in the
  accent over a centred title, "You are a coach on iskra", and its line (`DetailTitle`); glass rows for what a new
  coach does next, their glyphs in one column; and the one prominent button, "Open my coaching", where every
  step's bar has its button (the same margins, as a bottom inset). It has no Back and no Cancel, and stands over
  the shell's one aurora like every page of the flow. It is not the shared scaffold restyled: like the pushed
  editors and the map it is a path entry that draws its own screen, so the rule "a flow never restyles the
  chrome" stands (`a4-end.png`). The only other place that confirms on its own ground is the contact form,
  which swaps its fields for "Thanks for writing" on the same page; this is the first flow that pushes a page to
  say so.
- **The flow's two other new pages wear the shared chrome unchanged.** The intro (four glass cards, each a mark
  in the accent in one glyph column beside a title and a line) and the last look (Find's own card and a coach
  page's own prices section, drawn from the draft; choice chips as the ways back) are steps on
  `WizardStepScaffold` and pass `fadesIntoBar`, as the five steps between them do, so seven steps pass it now
  (`a2-intro.png`, `a3-preview.png`).
- **Marks, not coloured words, on the two new lists of moments.** "Where it stands" on a session's page draws a
  filled circle in the accent before a step that has happened and an empty one in `.secondary` before a step
  still to come (`DesignTokens.Symbols.stepDone`, `stepAhead`); the words are ink for the first and `.secondary`
  for the second. "Today" on the Coaching pane draws each session as a small filled circle in the accent on a
  two-point rule at 14 % ink, the start in bold ink, the rest in ink; a session that is over is the same row at
  half strength (`DesignTokens.Opacity.endedSession`). The marks are glyphs, so they sit on the text's baseline
  and grow with the type. The pane's three tool chips are the app's interactive glass chip with a glyph and a
  word in ink (`CoachingToolChipLabel`), a full control high (`b2-session-page.png`, `c1-coaching-pane.png`; the
  line of today's hours with a session on it was not rendered: the mock world has none today).
- **A count in a segment's title.** The Coaches root's picker reads "Coaching · 2" while requests wait. A
  segmented `Picker` takes text alone, so the number rides after the dot every caption uses and is no badge; the
  mock-ups drew a small count beside the segment's name. The owner was told.

## 2026-12-13 (corrections after the coaches round on a phone): card buttons, the outlined mark, the filter's section, type bubbles everywhere, the app's own share

The owner tried the coaches round on a phone and sent thirteen corrections; this entry holds what they change
in the shared look. The screens themselves are in `coaches.md`, `events.md`, `groups.md` and
`profile-and-feedback.md`, same date; the round's briefs, review reports and state are in
`~/.claude/projects/<project>/reviews/2026-12-13-corrections/`. Nothing is committed by this entry.
Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **One family of buttons on a card: `lilyCardButton(_:)` and `lilyCardIconButton()`.** The owner: "so many
  different types of buttons … 'Cancel request' is without a background, then font of the 'Rate' button is tooo
  big, also small message button it kinda off … Fix it and standarize buttons". A labelled action on a card is
  the app's fitted capsule at the regular control size with its label in `LilyTheme.Fonts.cardButton`
  (subheadline, medium: a size under a screen's own buttons); `.primary` is the accent capsule, at most one on
  a card, `.quiet` (the default) the glass capsule with an ink label, the ones that cancel or decline included.
  A glyph-only action (the way to a conversation, `CardChatButton`) is `lilyCardIconButton()`: a glass circle
  as tall as the capsules beside it, because its glyph stands on a line of their text. Both are
  `CardButtonStyle`, a primitive style that dresses the button in the existing capsule styles and adds a tap
  room (superseded 2026-12-14: the quiet capsule and the circle are a plain fill with a rim, never glass, and
  the style draws its own face; see that date): a clear rectangle of at least 44 x 44 pt behind the capsule, centred on it, which presses the button
  and takes no room in the layout, so a capsule lower than a finger is still hit by one and two capsules stand
  flush with what is beside them. What keeps two apart is the row's own gap: `CardButtonsRow` lays the buttons
  side by side while they fit (`DesignTokens.Layout.cardControlGap`, 8 pt) and under each other otherwise
  (`cardControlStackGap`, 12 pt, at every type size); `CardActionsRow` ends a card's last row with the chat
  circle at the card's content edge. The family stands on My sessions, the next session's card, the Coaching
  pane's request and pack cards, the door card, the session page's proposal card and notes, and the
  conversation's session card (Directions, Calendar). Pinned by `CardControlTokensTests`
  (`twoControlsOfACardAreKeptApartBothWays`, `aGapIsNarrowerThanATapRoom`,
  `theControlsStandWhereTheCardsContentDoes`) and the walks
  `LilyCoachingTests.testTheGapBetweenTwoAnswersIsTheCardsAndATapBesideOneIsItsOwn` and
  `LilyCoachBookingTests.testPastStandsFoldedAndACardsActionsAreOneFamily`. Still the owner's to judge by eye:
  the capsules' size against the card's lines, the 12 pt between two stacked capsules, and whether "standardize"
  reaches the buttons left as they were: the inbox cards' Accept and Decline (`InboxCardParts`), the coach's
  editors (`CoachOfferPacksSection`, `CoachOfferViews`, `CoachHoursViews`), and the small accent "Accept" that
  is now the one accent button on a session's page with a new time to answer.
- **A card that opens something and carries controls is one mechanism: `OpenableCard`.** The owner: "when any
  place of the session section is clicked - open full session". The card is one real `Button` whose label is the
  card; the controls are not in that label: the card keeps their room as the last of its content
  (`CardControlsRoom`, the controls drawn hidden and hidden from assistive technology) and the real controls are
  laid over that room at the card's bottom leading corner, `inset` from its edges
  (`DesignTokens.Layout.cardInset`, which `GlassCard` now pads by too). So a tap on a control is never the
  card's, a tap anywhere else opens (the padding and the room between two controls included), and VoiceOver
  finds the card and each control apart. The card answers the finger: `PressFeedbackButtonStyle`'s look became
  the view modifier `pressFeedback(isPressed:motion:)`, the card's button reports its press through a private
  style and the modifier is applied to the card and its controls together, so they dim and shrink as one
  surface. A tap gesture on the card would open it as well but gives no sign of the finger, and the owner
  corrected press feedback on cards twice (2026-11-05, 2026-11-06), so the card is a button. Two callers:
  `SessionOpenCard` (My sessions, the Coaching pane, the next session's card) and the conversation's
  `BookingCardSurface`. Walks: `LilyCoachingTests.testACardIsOneTapToItsSessionAndThePageLeadsOnToThePerson`,
  `LilyCoachBookingTests.testACardOpensItsSessionAwayFromItsLinesAndATapBesideACapsuleIsTheCapsules`. Not judged
  yet: how the press reads on the phone.
- **A status is an outlined mark, not a chip: `lilyOutlinedMark()`.** The owner: "'Finished' sessions mark also
  looks like a disabled button, maybe use to outline". The mark is the caption font inside a hairline
  (`DesignTokens.Layout.markRim`, 1 pt, ink at 28 %, `DesignTokens.Opacity.markRim`) with no fill and no glass,
  3 pt over and under its words (`markVerticalPadding`), so it is lower than any card button and nothing about
  it asks to be pressed. One line stands in a capsule; words too long for the width go on to a second line and
  the outline becomes a rounded rectangle whose corners keep one line's rounding (`markLineRadius`, 14 pt at the
  default size, scaled with the footnote), so nothing runs past the card: a mark held to one line is wider than
  a narrow card at the accessibility sizes ("Waiting for Marta" on a proposal's card). `SessionMark` draws a
  `SessionStanding` with it: a glyph and the word, both `.secondary`, the accent on the tick of a confirmed
  session alone (`DesignTokens.Symbols.markWaiting`, `markFinished`, `markCalledOff`, and `chosen` for
  confirmed). The filled `lilyChip` stays what it was for everything that is not a booking's or a pack's
  standing. `CardControlTokensTests.oneLineOfAMarkIsACapsuleAndTwoAreNot` pins the radius rule; the look itself
  is a screenshot's to show.
- **Cards leave and arrive on one curve: `cardsSettle(on:)`.** The owner: "some animation of session
  desappearance when I cancel the session". On a column of cards the modifier animates a change of which cards
  stand where (`.easeInOut`, `DesignTokens.Duration.cardsSettle`, 0.3 s): the card that leaves fades while the
  ones under it close the gap. Its value is the cards' identities, so a card whose words change moves nothing,
  and under Reduce Motion (`\.motion`) the column stands as it will at once. My sessions and the Coaching pane
  wear it. It must be filmed; no test sees motion.
- **A section that folds to its heading: `FoldHeading` over `ListFold(startsClosed:)`.** The owner: "hide
  'Called off' And 'Past' sessions by default with an ability to open and show them". The heading is the
  section title's font, the name, " · 6" in `.secondary` and a chevron that points the way a tap goes; the
  whole line is the button and says "Expanded" or "Collapsed" as its accessibility value (`AppBranding.Fold`).
  It takes the room of its words alone, as `SectionTitle` does, with the 44 pt button laid over that room, so
  a folded heading stands as far from its neighbours as any section title. Rows land and leave in one frame
  (`withoutAnimation`), as under `ShowMoreControls` (superseded 2026-12-15, the improvements round, for the
  session folds of My sessions, by the owner's words: they grow open and are drawn in; see that round's
  entry at the end of this file). `ListFold` gained `startsClosed`, `isOpen` and `toggle()`
  (`ListFoldTests.aSectionThatStartsClosedShowsNothingUntilItIsOpened`,
  `aSectionThatNeverClosesIsOpenFromTheStart`). Open call for the owner: a pane whose only sessions are over
  is one folded heading on an otherwise empty screen, and a finished session's "Rate" is behind "Past".
- **The Coaching pane's tool chips are centred** (the owner: "allign by center options like Hours, Offers,
  Profile, Share"): `CoachingToolChips` is a `FlowLayout` with `centersRows`, each line of chips centred where
  they wrap, inside the readable column. The walk asserts symmetry (`build-test-and-simulator.md`, same date).
- **A filter that is on is a small section, not a line: `ActiveFilterSection` (supersedes `FilterLineBar`,
  deleted).** The owner: "I don't quite like the design of the filter and Reset button on the Explore page.
  This line that shows saved filters. How about making it as a small section with stylish button?". A small
  glass card (the card radius, a card's side padding, less above and under): the filled filter glyph in the
  accent beside the heading "Filtered by" in `.secondary`, the criteria in ink under it on two lines at most
  (`activeFilterLines`), and at the trailing edge Reset, the app's fitted glass capsule with an ink label (the
  cards' quiet capsule since 2026-12-14). The
  accent is on the glyph alone; the words are caption-sized ink. The words are a button that opens the filter's
  form, as the toolbar's button does; the room around Reset's capsule up to the card's edges and to where the
  words end is Reset's, so a finger that lands beside the capsule never opens the form instead. The dot between
  two criteria stays with the one before it (`AppBranding.Events.Filter.wrapping`), so a wrapped line never
  starts with a dot. At the accessibility text sizes one row cannot hold the words beside Reset: the words
  stand over it, whole, with no line limit. In a column the card takes the width it is given, up to the
  readable width; over the map (`floats`) only the width it needs, up to the map panel's. Explore's list and
  map and Find wear it (`events.md` and `coaches.md`, same date). The rule "filter criteria are never a chip
  row on a screen" stands: the section is words. The owner's to judge: the card's size over the first
  carousel, and the capsule against the card.
- **One look for a sport that is picked: the type bubble (`TypeBubblePicker`, `TypeBubble`).** The owner:
  "change the sports icons all around the app … in the filtering menu there is still on design of the Event
  types we need to make it the same with the event type design wich we have while selecting what user likes
  during the registration". The interests page's bubble (`InterestBubble`, deleted) is now `TypeBubble` in
  `Core/UI/Components`: a glass circle with the glyph over the name, the sport fill faded in when chosen
  (`sportSelection(isSelected:in:)`, not the interactive glass, which swells a pressed circle into its
  neighbours), grown by 4 % when chosen unless motion is reduced. `TypeBubblePicker` is the one picker: a
  honeycomb of bubbles, optionally led by an "any" bubble (the asterisk) and headed by a search; at the
  accessibility sizes, where a name no longer fits a circle, the same choices are wrapping chips
  (`EventTypeChips`, with a gap between lines) under the same identifiers. Two sizes (`TypePickerSize`):
  `.page`, aiming at 80 pt, for a screen that is all choices, its short row centred; `.form`, aiming at 66 pt
  so a form's row still holds four across on a phone (held to four across on a phone wherever the form stands
  since 2026-12-14), its short row at the leading edge so no bubble moves when
  a folded list unfolds (`HoneycombArrangement.ShortRow`). `TypeSelection` (`.one`, `.oneOrAny`, `.many`) is the
  pure rule of what draws chosen. `FoldedTypePicker` is the picker among other fields: the head of the offered
  list (three, `collapsedTypeChipCount`) plus whatever is chosen, a search, and beside the search the toggle
  "See all" / "Show less", which keeps its place and goes quiet while a search already shows every match.
  Where each stands: the interests page, Profile's interests editor and the coach flow's sports step
  (`InterestsPicker`, page size); the three creation flows' type steps (`WizardTypePicker`, page size, which
  now fade into the bar like every honeycomb page); Explore's and Find's filter forms, the event's edit form,
  the group's form and the coach's profile page (folded, form size); Discover's type panel (`TypeFilterPanel`,
  form size, every type at once in a panel that scrolls and opens with the chosen type in sight). A sport that
  is shown, not picked, keeps the filled sport mark: `EventTypeChip` now draws it through `AvatarCircle` with
  the sport tint, and a map pin (`EventMapPin`) is sized as that mark and takes the sport fill when selected,
  as a chosen bubble does. The wizard's two-column type cards are gone with their tokens. Pinned by
  `TypeBubbleSizeTests`, `TypeSelectionTests`, `HoneycombArrangementTests` (`aRowThatStandsAloneIsCentredExactly`,
  `aLeadingShortRowStandsWhereAFullOneStarts`, `unfoldingALeadingListMovesNoCircle`),
  `EventTypeChipSubsetTests.aNarrowerOfferFoldsItsOwnList` and the walks
  `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport` and
  `LilyCoachingTests.testTheCoachProfileFoldsTheSportsAndKeepsTheChoiceInSight`. The owner's to judge: long
  one-word sport names at the form's size in ru, uk and pl, the height of Discover's panel on an iPad, and the
  bubbles where a compact flow of chips stood (the filter forms, the edit form).
- **A link is shared through `ShareButton`, never the system's `ShareLink`.** The owner: "the share button
  sometimes opens with only second attemp". The control they meant, asked: the share in the bar of another
  coach's page. There the bar's item was a SwiftUI `ShareLink` inside a toolbar whose content was replaced when
  the coach arrived (the item existed only once the page had a link); a `ShareLink` keeps its presentation in
  the view's own state, so a tap on an item that is being replaced presents nothing. The cause was found by
  reading; the simulator (iOS 26.5) raises the sheet on the first tap either way, the phone runs iOS 27. The
  rule now: a share control is a plain button that asks the app's presenter (`\.sharePresenter`, a
  `SharePresenting` handed down once from the root), which puts `UIActivityViewController` up itself from the
  top of what the window presents, so nothing hangs on a view's state or identity. `ShareButton(request:)` is
  that button (the caller applies the style and the identifier); a bar item, which is no view of the screen's,
  calls the presenter itself and marks its place with `barShareAnchor(_:)`. A `ShareRequest` is the link and
  the name the log gives it (ids only: an invite link is a secret, and the request prints as its subject).
  `LinkShareCard` takes a request; the coach page's bar item is one plain button in every state, off while the
  coach is awaited (`CoachPageShare`). Where the environment holds no presenter (a preview) `ShareButton` falls
  back to `ShareLink`. One `ShareLink` is left on purpose and is the owner's call: the picture viewer's
  (`AttachmentViewerSheet`), which shares a picture, not a link, and swaps a hidden link for the real one when
  the picture loads. The mechanism, its log lines and its tests are in `shell-and-navigation.md`, same date; the
  fix cannot be proven on the simulator and waits for the phone.

## 2026-12-14 (after three judges looked at the round's stills and films): card controls are no glass, a page that never drops, one bubble everywhere

Three judges looked at 183 stills and 19 films of the 2026-12-13 screens and four fix waves followed; this entry
holds what they changed in the shared look and supersedes the sentences marked above. The decisions are in
`VISUAL-FIX-BRIEF.md` (Cards C1 to C7, Filters F1 to F9), the judges' reports in `judge-report-{1,2,3}.md`, the
captures under `shots/`, all in `~/.claude/projects/<project>/reviews/2026-12-13-corrections/`. Nothing
is committed by this entry. Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **A card's controls are a plain fill with a rim, never glass.** Glass inside a glass card loses its rim, so
  "Close pack", "Withdraw" and "Decline" read as bare words on the pack cards and the proposal card while the
  session cards' controls, laid over the card, kept theirs (judge 1, defect 3; the owner's "'Cancel request' is
  without a background"). `CardButtonStyle` now draws its own face: `.quiet` and the icon circle are black at
  10 % under the words (`DesignTokens.Opacity.cardControlFill`) inside a 1 pt hairline of ink at 14 %
  (`cardControlRim`), with an ink label; `.primary` is the flat accent with a white label and no rim. The
  outline is `LineCapsule`, the shape the status mark uses too: a capsule round one line, a rectangle with one
  line's rounding round more, so a label that wraps keeps its corners. Every capsule of one line is one height,
  32 pt at the default type size (a line of the subheadline plus 7 pt over and under,
  `cardControlVerticalPadding`), with a glyph or without: `LineHighLabelStyle` gives a glyph its width and no
  height. The circle is a line of the capsules' words made as wide as it is tall, so it is exactly a capsule's
  height and is laid out as the circle it draws: the system's glyph button was padded to 44.3 pt, which drew
  the chat circle 6 pt short of the card's content edge. A disabled control stands at half strength. The 44 pt
  tap room behind the control is unchanged and still takes no room in the layout (since 2026-12-15 the
  circle's room also reaches the control beside it). A quiet control and a status
  mark cannot be confused: the control has a fill and stands taller, the mark is an outline alone. The filter
  section's Reset is the same quiet capsule. Pinned by `CardControlLayoutTests`
  (`aCapsulesTapRoomTakesNoRoomInTheLayout`, `everyCapsuleIsOneHeightWithAGlyphOrWithout`,
  `theCircleIsLaidOutAsTheCircleItDraws`), `LineCapsuleTests` and `CardControlTokensTests`
  (`oneLineOfAControlIsACapsuleAndTwoAreNot`, `aQuietControlIsNoMark`). The owner's to judge: the fill and rim
  against the card's glass, on the phone.
- **Where a status mark stands.** It starts at the card's content edge on every card, as "Confirmed" does. At
  the accessibility sizes a mark takes a row of its own above the controls and the chat circle joins the
  controls' stack as its last (`CardActionsRow`), so no mark breaks inside a word. "Waiting for <name>" on the
  proposal card is the outlined mark with the hourglass too. The mark's padding grows with the type
  (`markPadding`, `markVerticalPadding`, scaled with the footnote), so it keeps the same air inside its outline.
  The four tool chips of the Coaching pane are one height whatever their glyphs
  (`CardControlLayoutTests.theToolChipsAreOneHeight`, `atTheLargestSizeAMarkHasARowOfItsOwn`,
  `atTheLargestSizeTheCircleJoinsTheStack`, `atTheDefaultSizeTheMarkAndTheActionShareALine`).
- **A column that grows shorter never lets its page drop: `FootHold` under `cardsSettle(on:)`.** (Superseded
  2026-12-15 in two points: where nothing moved, a section folded or Reduce Motion, the page was held and
  rested on empty room, and now the hold is released along the settle or, under Reduce Motion, never taken;
  and `afterCardsSettle` is `withCardsSettle`, which fades in before the cards stand. See that date.) When a pane
  shortens while the page stands at its end, the scroll view re-clamps its offset in one frame, whatever
  animates the cards: the films showed the list jump 84 pt as a cancelled session's card left and drop 330 pt
  as a fold closed. `cardsSettle(on:)` now lays its column out through `HeldFootLayout`: the column keeps the
  height that keeps the page where it is, gives it up along the settle's curve where its cards move (the page
  follows the cards instead of running ahead of them), and where nothing moves (a section folded, Reduce
  Motion) keeps the page where it is and gives the height up only as the page is scrolled back. Opening a fold
  scrolls its first card into view with the heading still in sight; a section that arrives because a session
  was just called off takes its room at once and fades in after the cards have settled
  (`AnyTransition.afterCardsSettle`), so nothing of it shows through the card still passing. The films and
  their step sizes are `shots/films2/{card-leaves,fold,fold-scrolled}/README.txt`; the cost on the landing after
  "Request sent" was profiled (`shots/films2/landing-layout-profile/README.txt`: the 0.39 s under
  `HeldFootLayout.sizeThatFits` is the list's own first layout, measured under the layout).
  `FootHoldTests` (six) and `HeldFootLayoutTests` (two, on a drawn page: the list is measured as the page alone
  would measure it).
- **`OpenableCard` stays the one mechanism** for a card that opens something and carries controls, and
  withdrawing a request asks first on its card and on its page (`SessionCancelQuestion`). Nothing of either
  changed after the judges looked.
- **The filter's section after the judges.** (Since 2026-12-15 the fading section keeps its place's taps, the
  filter's form coming up calls the reset off, and a section that comes to a screen which stood without one
  arrives last; see that date.) Reset is the cards' quiet capsule (`lilyCardButton(.quiet)`),
  where it was a glass capsule that lost its rim on the section's glass. The room round it is a hidden layer
  behind the button, not the button's container, so VoiceOver finds Reset where the capsule is drawn. Reset
  first fades the section where it stands (0.15 s, `DesignTokens.Duration.activeFilterFade`, under either motion
  preference) and lifts the filter only then, so the header and the list close over an empty place and nothing
  passes over the section's words; a second tap meanwhile asks for nothing. Over the map the section starts at
  the screen's 16 pt margin, like the controls around it (8 pt before).
- **One bubble wherever it stands.** A sheet or a popover opened from a toolbar button inherits the toolbar's
  larger image scale, so a bubble's glyph and the search field's magnifier were drawn 27 % larger in the filter
  forms and in Discover's panel than on the interests page. `TypeBubble` and `TypeSearchField` now set their own
  scale, and what a toolbar button presents wears `presentedFromToolbar()`, which resets it for everything
  inside (Explore's and Find's filter forms, every dropdown panel). On a glass panel glass of its own is lost,
  faint and late: `DropdownPanel` says so (`\.standsOnGlass`) and a bubble or a chip there draws a dark well
  with a light rim itself (`sportSelection`), the look a form's bubble has, from the first frame. Discover's
  panel ends a gap above the tab bar (`DropdownPanelRoom`) and its Done stands under the title at the
  accessibility sizes. A form's bubbles are four across on a phone everywhere, the coach's profile page
  included (`typeBubbleFormColumns`; a regular width holds what fits), and a name is never cut at the default
  text size: the label may shrink to 0.6 (`typeBubbleLabelMinimumScale`, 0.7 before), which fits every sport's
  name in the seven languages in the smallest bubble a phone draws (`TypeBubbleNameFitTests`). A chosen sport
  stays in sight while a search is typed (since 2026-12-15 by one rule for every picker, the wizard's type
  step included, and in an unfolded list the choice as it stands; see that date): it follows the matches, and a search no name contains shows the
  choice alone under the line that says so (`EventTypeChipSubsetTests.aSearchKeepsWhatIsChosenInSightAfterTheMatches`,
  `aSearchNoNameContainsShowsTheChoiceAloneAndSaysSo`). At the accessibility sizes the chips of one flow are
  one height whatever glyph each carries, and "Any type" / "Any sport" carries the asterisk
  (`LilySmokeTests.testTheSportChipsAreOneHeightAtTheLargestTextSize`). A page-sized picker's short last row
  stands in the middle exactly; where that puts its circles straight under those of the row above (an odd
  number of free places) the row stands a full step lower, so they keep their gap
  (`HoneycombArrangementTests.aShortLastRowWithAnEvenNumberOfFreePlacesIsCentredOnTheHoneycomb`,
  `aShortLastRowWithAnOddNumberOfFreePlacesIsCentredAFullStepLower`); a form's short row stays at the leading
  edge. `TypeBubbleSizeTests` (`aFormOnAPageOfFieldsIsFourAcrossAPhone`, `onlyAFormOnAPhoneIsHeldToFour`),
  `DropdownPanelRoomTests`.
- **Known, left for the owner.** (Still open on 2026-12-15; the wave's open points are listed once in
  `coaches.md`, that date.) A session opened from a conversation's card appears with no push and the tab
  bar shows until `hidesTabBarOnCompact` fades it: `AppNavigation.showCoaches(_:pushing:)` swaps in a new
  stack. Older than this round.

## 2026-12-15 (the last wave of that round): a page never rests on empty room, a reset the form calls off, one search rule

After the entry above a full UI gate ran on that tree, the screens were captured a last time (`shots/final/`),
three second-look reviews and the judges' second look followed (`review2-lily-cards-filters.md`,
`judge2-report-{1,2,3}.md`), and one last fix wave (`LAST-FIX-BRIEF.md`: Cards K1 to K7, Filters L1 to L6). This
entry holds what that wave changed in the shared look and supersedes the sentences marked above; the coaches'
side of it, and the list of what is known and left, are in `coaches.md`, same date. All of it is in
`~/.claude/projects/<project>/reviews/2026-12-13-corrections/`. Nothing is committed by this entry.
Verification: the round's gate of 2026-12-15, recorded in `build-test-and-simulator.md`

- **At rest a page never stands on empty room.** The rule of 2026-12-14 kept a shortened column's height
  wherever its cards did not animate, so that a tapped heading stayed under the finger; the final capture
  showed the cost ("closing removes the cards in one frame and leaves their room empty"). That rule is
  superseded. Whatever shortens a column at its page's end (a card that leaves, a fold that closes, "Show
  less"), `cardsSettle(on:over:)` keeps what the page needs for that one layout and gives it up along the
  settle (0.3 s), so the page glides to its new end; the modifier watches the height of what the column holds,
  not the cards' identity, so any shortening starts the release. Under Reduce Motion nothing is kept: the
  column is as tall as what it holds in one step and the page cuts to its new end, a cut and never a blank
  foot. The column keeps no more than the page needs: the rule takes off what the page keeps under the column
  (`over:`, the token `DesignTokens.Layout.paneFoot`, which the Coaches page's bottom padding reads too), so
  that room is never kept twice. A second change within the settle does not end the release early
  (`FootReleases`). `FootHoldTests` (eight), the hosted `CardsSettleTests` (four, they run the modifier on a
  drawn page: `aShorterListAtThePagesEndLetsThePageGlideToItsNewEnd`,
  `midPageTheColumnKeepsWhatThePageNeedsAndNoMore`, `aSecondChangeWithinTheSettleStillEndsAtTheList`,
  `whereNothingMayMoveThePageCutsToItsNewEnd`), `HeldFootLayoutTests`; UI
  `LilyCoachBookingTests.testAClosedFoldLeavesThePageAtItsNewEnd`. No UI walk taps "Show less": the mock world
  holds two sessions per list, under a batch, and its films were made from a copy of the tree with batches of
  one. The films' step sizes are in `shots/films3/{fold-close,fold-close-scrolled,show-less-past,
  show-less-recent,card-leaves,card-leaves-reduce-motion}/README.txt`. The owner's to judge on a phone: the
  glide of a closing fold against the heading that no longer stays under the finger.
- **Smaller facts of the cards.** A fold's heading moves as one piece when a list settles (`.geometryGroup()`
  in `FoldHeading`): its words and its chevron travelled each on the clock of its own place. A section that
  arrives because a session was just called off takes its room at once, waits 0.2 s while the cards are still
  close and fades in over the last 0.1 s of their way, whole when they stand (`AnyTransition.withCardsSettle`,
  `Duration.cardsSettleArrivalDelay` and `cardsSettleArrival`;
  `CardControlTokensTests.anArrivingSectionIsWholeWhenTheCardsStand`); `afterCardsSettle` began its fade only
  once they stood, so its room stood empty after they had come to rest. `LineCapsule`'s tolerance for one line is the
  token `lineCapsuleSlack` (`LineCapsuleTests.aCapsuleRunsPastOneLineByItsSlackAndNoMore`). The chat circle's
  tap room reaches the capsule beside it, a gap away, so no strip that would open the card is left between
  two controls. At the largest type size a mark that stands over its action is as wide as its own words
  (`CardControlLayoutTests.atTheLargestSizeAStackedMarkHugsItsWords`).
- **Reset's moment on the filter's section.** The 0.15 s in which the section fades before the filter is
  lifted was a window: a tap on the faded section fell through to the map or the list under it, and a filter
  form opened in it was reset under the person. Now the faded section keeps its place's taps (a clear layer,
  hidden from VoiceOver, that asks for nothing), and the form coming up calls the reset off: the section is
  back and nothing is lifted (`ActiveFilterLeave`, a pure rule; `\.filterFormIsUp`, which Explore's list and
  map and Find a coach each set from the flag that presents their form). The same the other way: a section
  that comes to a screen which stood without one ("Show all events" on a filtered-out screen) shows once what
  stood in its place has faded, where the old header's words showed through "Filtered by" and "Reset" for the
  length of the fade (`arrivesLast:`, `ExploreListTop.stoodWithoutFilterSection`). `ActiveFilterLeaveTests`
  (four), `ExploreListTopTests.aSectionArrivesInTheOpenOnlyWhereTheScreenStoodWithoutOne`; films
  `shots/films3/filter-section` and `filter-section-arrives`. Not pinned by a test: the wiring of the flag on
  a drawn screen and the taps the faded section takes.
- **One rule for a choice under a search.** Two gaps were left after 2026-12-14: in a list unfolded by "See
  all", a sport chosen since the unfold dropped out of sight while a search was typed (the search read the
  choice the list unfolded on), and the wizard's type step filtered by itself and hid its choice behind a
  search. Both now read `EventTypeChipSubset`: `selected(matching:chosen:pinned:)` answers a query with the
  choice as it stands, and `whole(matching:selected:among:anyTitle:)` gives a page of choices the folded
  list's search. The "any" entry leads the list while anything answers the query, its own title included, so
  a search for "any" finds it. `EventTypeChipSubsetTests` (`aSearchInAnUnfoldedListReadsTheChoiceAsItStands`,
  `aListDrawnWholeIsSearchedByTheSameRule`, `theAnyEntryStandsWhileAnythingAnswersTheQuery`); UI
  `LilyEventEditTests.testEditTypePickerSearchesTheFullListAndExpands` and
  `testTheWizardsTypeSearchKeepsTheChosenTypeInSight`.
- **The dropdown panel's title row is its bar.** `DropdownPanel` hands its heading to the scroll view as a
  `safeAreaBar`: the criteria scrolling under the title dissolve there as rows do under a screen's bar, where
  they were cut in a line. The late 4 pt step some films showed after the panel opened was the opening
  spring's own settle on a display that had stopped updating (in three films before a simulator reboot, in
  none after): no app change answers it (`shots/films3/discover-panel/README.txt`).

## 2026-12-15/16 (improvements after the owner tried the committed build on the phone): the session folds grow open and are drawn in, the request sheet leaves by its own slide

The corrections round above was committed on 2026-12-15 (`2571a60`). The owner tried it on the phone and
wrote: "1) Let's add animation to the 'Called off' and 'Past' sessions so that it expands/shrinks with
animation too 2) When I book a session and press 'Done' it teleports me to the 'My sessions' window instead
of smoothly hiding the panel." Asked where they should be after Done, they chose My sessions, uncovered by
the panel leaving. This entry holds what that changed in the shared look; the coaches' side is in
`coaches.md` and the navigation's in `shell-and-navigation.md`, same round. The round's folder is
`~/.claude/projects/<project>/reviews/2026-12-15-improvements/` (`STATE.md` with the owner's words
and the decisions, `judge-folds.md`, `judge-request-sheet.md`, `review-request-sheet.md`,
`films/*/README.txt`). Nothing is committed by this entry. Verification: the round's gate of 2026-12-16, recorded in `build-test-and-simulator.md`

- **The session folds grow open and are drawn in (2026-12-15).** This supersedes the one-frame fold for the
  folds of My sessions ("Called off", "Past", and their "Show more" and "Show less"), and for them only, by
  the owner's words. The list under a heading is a clipped room that stays in place while the section is
  folded, as nothing (`FoldedSessionsSection`, clipped with `DesignTokens.Layout.foldClipRoom` of room under
  it for what a card draws just outside itself). Opening uncovers the cards from the heading down as they
  fade in; closing draws them in; "Show more" and "Show less" travel on the edge that covers the cards, as
  one piece of geometry, so their words change on that edge and never over a card. There is one clock, the
  settle's (`cardsSettle`, 0.3 s): the cards a section draws join the value the pane's column settles on
  (`MySessionsViewModel.foldedCards(in:)`), so a fold is a change the column moves as it moves a card that
  leaves, and the page glides by the kept height the column gives up along the same settle (2026-12-15
  above). The section itself takes its new room in one step of layout; the motion is in what is drawn. The
  heading's tap is a plain change with no animation of its own: an explicit `withAnimation` there made the
  scroll view drop the `scrollTo` that brings an opened section's first card into view.
- **The chevron turns with its section.** `FoldHeading` takes `turn`, the animation its caller changes the
  section on, or none. A button animates its own label on a system curve of about 0.47 s as the finger
  lifts, which turned the chevron late against the section and turned it at all under Reduce Motion (the
  judge's defects 1 and 3). The chevron is now two glyphs that turn half round into each other on `turn`,
  and it flips in one frame where there is none.
- **The page starts when the cards do.** A scroll counts its time from when it is asked, and cards start
  moving in the frame after the one that builds them, so an opening section's page led it by about five
  frames (the judge's defect 2: "the page lifts, then the card is dealt under it"). The page's scroll is now
  asked in the next drawn frame (`FrameAfter`, `lily/Core/UI/Layout/FrameAfter.swift`), inside the settle's
  animation.
- **Reduce Motion: one frame.** The section, the page and the chevron change in the frame of the tap; nothing
  travels, fades or turns after it (`films/fold-open-reduce-motion`, `fold-close-reduce-motion`).
- **A second tap.** Two taps on a heading, the second before the first has run out, leave the section as two
  taps always do: folded again, as tall as its heading
  (`FoldedSessionsSectionTests.aSecondTapBeforeTheFirstHasRunOutLeavesTheSectionFolded`,
  `ListFoldTests.twoTapsInARowEndWhereTwoTapsAlwaysEnd`). The film `fold-double-tap` shows something else and
  says why: XCUITest's double tap lands twice on one point, the heading has left that point by 164 pt when
  the second lands, and the section rests open. To try on the phone: that a slower second tap, which lands
  where the first card now stands, opens no session's page.
- **Tests and films.** Hosted, on a drawn page: `FoldedSessionsSectionTests`
  (`aFoldedSectionIsItsHeadingAndAnOpenedOneTakesItsRoomInOneStep`,
  `showMoreAndShowLessGiveTheSectionItsRoomInOneStep`, and the second tap above); `FrameAfterTests` (three);
  `MySessionsFoldTests.theColumnIsToldWhichFoldedCardsAreDrawn`; the settle's own suites are as they were
  (`CardsSettleTests`, `FootHoldTests`, `HeldFootLayoutTests`). Films, each with a README of its frames, made
  from a copy of the committed tree with the round's files laid over it: `films/fold-open`, `fold-close`,
  `fold-open-scrolled`, `fold-close-scrolled`, `fold-open-long`, `fold-close-long`, `show-more`, `show-less`,
  `fold-double-tap` and the two Reduce Motion films. Their READMEs give a largest step of about 16 pt for
  the page and for what travels on the edge (15.7 and 16.6 pt), and for the long close a travel of 563.7 pt
  with the chevron in step with the page (largest step 54.2 pt): all travel takes the settle's 0.3 s
  whatever the room's height.
- **Left as they are.** Coaching's "Recent sessions", Activity's "Show more" and "Show less", and the sport
  picker's fold still change in one frame, and `ShowMoreControls` still runs its closures with animations
  off for every caller. What the code shows each would take, none of it tried: "Recent sessions" stands in a
  column that already settles (`CoachingDashboardView`), so it would take its shown rows in that column's
  value, a clipped room and the settle asked by name, as the session folds have; Activity's sections stand
  in a column with no settle at all, so they would take that first; the sport picker's fold is a `Form` row
  whose identity changes with the fold so that the `Form` replaces the cell without sliding it (`typeFold`),
  which is another mechanism and not a column of cards. Open, for the owner: whether any of them should
  follow.
- **The request sheet leaves by its own slide over My sessions (2026-12-15/16).** The sheet of a session
  request, and "Get a pack", are presented from the Coaches tab, above its stack, where they hung from the
  page the request was made on: nothing done to the stack under them takes them down. The order: once
  "Request sent" stands whole, 0.7 s after the answer (`DesignTokens.Duration.requestSheetGrowth`; the
  sheet's growth is time-based, and a shorter wait would show the landing's work in it), the app leads the
  caller on to My sessions under the sheet, in one frame. Done and the swipe down are then the sheet's
  leaving and nothing else: the system's own slide uncovers My sessions, already standing, with the
  request's card in view (the page was put there without animation, under the sheet, once; an ordinary
  visit scrolls nowhere). Done tapped sooner leads on first and takes the sheet down a frame later; a swipe
  sooner leads on once the sheet has gone. The sheet's slide is the system's, so Reduce Motion does not cut
  it. On a regular width the form sheet does not cover the page, which changes behind it in one frame,
  dimmed. Who leads on, what yields and what is left alone are in `shell-and-navigation.md` and
  `coaches.md`, same round.
- **Measured on the simulator (a debug build), from Done's tap.** The sheet's first movement at +0.17 to
  +0.20 s and My sessions standing at +0.50 to +0.54 s, where the committed build cut to it at +1.53 s after
  bare "Pick a time"; after a swipe the sheet gone at +0.39 s and My sessions standing at +0.69 s; a Done
  tapped early (0.48 s after the answer) +0.87 s and +1.25 s, with no black frame. The frames are in
  `films/request-sent-done`, `request-sent-swipe`, `request-sent-done-early`, `pack-sent-done`,
  `pack-sent-swipe`, `request-sent-growth`, the two iPad films and the Reduce Motion film.
- **Known, for the phone; the owner's to judge by eye.** A Done tapped while the landing's work runs (about
  0.6 s on the simulator) waits for it. After a swipe the sheet's top stands 0.15 to 0.39 s at the foot of
  the screen before it is gone (the system ends the drag in one turn of the main thread before its
  finishing animation; the app's share of that turn, the tab's body running again, was removed). On a
  regular width the page behind the form sheet changes in one frame, dimmed, while "Request sent" is read.
  VoiceOver and the keyboard shortcuts under the sheet were not checked. From the folds' judge: how deep
  the fade goes on a close (the last third is mostly a fade), and one duration for every height.
- **Content screens stand under one glow from the top (2026-12-22, the owner: "make my background gradient more
  like the one from PDF", of the photo ideas deck).** The deck's phone screens are a radial maroon glow from the
  top, a little left of the middle (`radial-gradient(120% 62% at 30% 0%, #74102f, #3b0c1c 42%, #0c0b0e 80%)`), with
  the lower half near black. `ContentScreen` now draws the mesh with `AuroraLayout.content`
  (`AuroraPalette.contentRoles`: the core on the top edge in the second column, the mass full beside it, mid
  below, plain surface from the middle down) at `contentIntensity` 1, where it drew the landing's two masses joined
  across the screen at 0.55. A first cut at 0.9 with a dense second row was judged "the same family, duller and
  longer" than the deck's (peak `#551526` against `#72102e`, the base reached at two thirds of the height against
  a half), so the second row was thinned and the strength raised. Content takes `contentSwing` (0.4) of the ripple
  and the breath: text stands on this glow, the first cut was judged on a frozen frame only, and at a crest the
  mass beside the core would have clipped and secondary text over the core dropped under 3:1. The landing and the intro keep `AuroraLayout.landing`:
  the reading was mine, and theirs was settled by eye before. The motion, the grain and the reveal are the same
  mesh's. Nothing glows behind the tab bar or a pinned bar any more. Judged on the iPhone simulator, Home before
  and after (`07-home-corner` of the photo walks): the diagonal band is gone and the top third is maroon as in the
  deck. Pinned by `AuroraGeometryTests.theContentLayoutGlowsFromTheTopOnly`.
- **The corner button is a plain button, so the bar lays it out the same whatever its circle holds (2026-12-22).**
  With a photo in the label the system's bar button stood 10 pt further in on every tab: measured by XCUITest,
  the button's frame was 48 pt wide with initials or the glyph and 68 pt with a picture in the label, the circle
  centred in it; a static `Image(uiImage:)` did the same as the loading view, so it is what the label holds, not
  when it arrives. With `.buttonStyle(.plain)` the item is the bar's custom view in every state (the same frame
  before and after a photo). A plain button is as large as its label, so the circle stands in a 44 pt frame for the
  finger, and `profileCornerCapsuleInset` was measured again for it: the bar moves a custom view by about half of
  what its label gives back (13 stood the button at 9.3 pt, 10.5 at 10.7 pt), and 8 stands it at 12 pt, the circle
  at 16 pt on every tab, with and without a photo; on the iPad the circle is at 10 pt, the system capsule's edge
  (XCUITest frames, iPhone and iPad simulators).
- **A photo's circle has a light hairline rim (2026-12-22).** A photo covers the glass and its edge, and two
  photos of one colour fused in the people stack (the screenshot judge's finding); `AvatarCircle` draws
  `Opacity.photoRim` white at a hairline over a photo, the way glass's own edge parts initials circles. Not a
  dark rim: that read as a black outline when it was tried on initials.

## 2026-12-23: a text action on a line of text, the shared tap room, a popup whose words shrink (the last taken back the same day)

From the password reset's rework (`auth-and-backend.md`, same date, "The owner's decision"; the judge's read of
the first capture is `fix/y3-shots/JUDGE.md` under
`~/.claude/projects/<project>/reviews/2026-12-22-deep-review/`). Nothing is committed by this entry.

- **A text action that stands on a line of text: `lilyLineTextButton(font:color:roomOffset:)`.** The owner put
  "Forgot password?" on the password's rule line and asked that it add no height. `lilyTextButton` gives its
  label a 44 pt frame, which is what made a row of it; the line button's label is as high as its words, at the
  size of the line it stands on, in ink, and its 44 pt of tap room is behind the words, outside the layout.
  `roomOffset` moves the room down where the line stands nearer what is over it than what is under it (the
  sign-in step: 6 pt, `signInRuleActionRoomOffset`). Use it where an action shares a line with text; a text
  action on a row of its own stays `lilyTextButton`.
- **One tap room: `ControlTapRoom`.** The clear 44 x 44 pt shape that presses a control drawn smaller than a
  finger was `CardButtonStyle`'s own (2026-12-13); it is one view now, behind a card's capsules and circles and
  behind the line button. XCUITest reports such a button's frame as its room and lists the room though it is
  hidden from assistive technology: a walk reads the drawn label through `drawnFrame(ofCardControl:)` (renamed `drawnFrame(ofRoomedControl:)` 2026-12-24).
- **The error popup's words shrink before any is cut (taken back 2026-12-23, the same day; the next bullet)**
  (`ErrorPopup`, `DesignTokens.Layout.popupTextMinimumScale`, 0.6). At the largest type size the popups of the reset lost their advice (the judge's S7: "That code didn't
  match" with half its body, "Email already in use" with none of "Sign in, or reset your password"). The title
  and body share the scale factor; at the default size nothing changes. Seen whole at AX XXXL in
  `fix/y3-shots-2/ax-xxxl/small-05-reset-refused-code.png` and `small-09-taken-address.png` (two popups, on the
  iPhone simulator; no other popup was looked at at that size).
- **The shared popup is as it was; why its words are cut at the largest type sizes, for the owner (2026-12-23).**
  The second judge read the shrunk popups: every word shows, but the title and the body are drawn at two sizes
  (the body at about 0.6) in a column half the popup wide, and the two popups of one flow look like two
  components. The change was in the component every screen shows, which was settled by eye, so it is out again:
  `ErrorPopup.swift` and `DesignTokens.swift` are as at `0e042bd`. The cause, read from the view and seen in
  the pictures: (1) the popup is an overlay on its presenter's content and is laid out in the room that content
  has, which on a sheet with the keyboard up is the 470 pt or so between the sheet's top and the keyboard;
  (2) its words stand in a column between a glyph that grows with the type size (`.title3`) and the 44 pt close
  button, about 200 pt of a 370 pt popup at the largest size; (3) nothing in it scrolls. So at AX XXXL over a
  keyboard a body of a dozen words needs more lines than there is room for and ends in an ellipsis; with the
  whole screen for room (Explore's "You're offline", no keyboard) the same popup wraps whole at that size, one
  or two words to a line. Older than the reset: the sign-up's own code step, a screen and an error of
  `0e042bd`, is cut the same way. What would cure it is a design call on a settled component: the words under
  the glyph and the close button at the accessibility sizes (the whole width; still short at AX XXXL over a
  keyboard for the longer messages, by arithmetic), words that scroll inside the popup, or a largest size for
  the popup's type. Pictures, before and after the take-back, at the default size and at AX XXXL, on the
  sign-in sheet and on Explore: `fix/y3-shots-3/popup/` and `popup-before-take-back/` in the review folder.
- **A text action whose label wraps keeps its lines centred** (`EmailSignInView.textButton`): "New here? Create
  an account" takes two lines at the largest size and read as a left-set paragraph under a centred button.
- **A caption gives way before the line it shares with a control takes a second line (2026-12-23, the
  password's rule beside "Forgot password?"; `PasswordRuleRow`).** Measured after the second judge's read: with
  the two side by side or stacked and nothing between, Spanish and Portuguese stacked one type size above the
  default, where the sheet rests by the form's height, so the second line made the sheet rest 30 pt taller
  for the sign-in step (56.6 pt over half against 26.7), which is how far it steps at the push, and put "New
  here? Create an account" behind the keyboard's bar where it showed before (`auth-and-backend.md`, same date, has the table). Now the rule is drawn smaller first, to no
  less than 0.7 of its size (`signInRuleMinimumScale`; the coach's grid lets a time shrink as far,
  `slotLabelMinimumScale`), on the same baseline and in a line of the same height, with at least `Spacing.md`
  to the action; the action is the control and is never shrunk or wrapped for it. The action takes its own
  line only past that, and at the accessibility sizes, where the sheet is whole and nothing is shrunk for a
  reader who chose them. How it is built: a `ViewThatFits` over the line and the stack, the rule inside a small
  layout (`GivingWay`) whose ideal width is that fraction of the line's, so the measurement itself says whether
  the rule's giving way is enough; the action carries `fixedSize()`, because an `HStack` short of room takes
  it from its most flexible child, and a text button is more flexible than the layout (it wrapped to two lines
  before the rule had given anything). Seen on the simulator in Spanish at XXL (`fix/y3-shots-3/row/` in the
  review folder): a smaller grey caption beside the white action, one baseline. Not judged yet (when written;
  judged 2026-12-24, met with remarks: the smallest rule pictured, Spanish at XXL, is drawn as large as the
  same rule at the default size and reads; `fix/y3-shots-3/JUDGE.md`).
  **2026-12-24 (review C 2, 3 and 10): the caption steps down, in whole points, to a floor in points, and is
  never cut.** The layout above let the text system shrink the caption by a ratio (`minimumScaleFactor`), and
  two things followed that no test could see: at the ratio's floor a line set smaller is a little wider than
  the ratio of its width (the system font is tracked looser at small sizes), so a caption granted between 0.70
  and about 0.74 of its width could end in an ellipsis; and on a 320 pt screen (Display Zoom) the ratio alone
  set the caption at about 9 pt at the default size. Now the row is a `ViewThatFits` over the line with the
  caption at its own size, the same line at each whole point below it down to `max(0.7 of the size, 11 pt)`
  (11 pt is the smallest size any text style is set at), and the stack; in each line the caption is as wide as
  its words (`fixedSize()`), so a candidate that does not fit is passed over, never squeezed. `GivingWay` is
  gone. What a reader sees is unchanged where the old layout was sound: the caption a point or a few smaller
  beside a full-size action, on its baseline, the line as high as before. The rule for the next such row: step
  the font, do not scale the text; give the floor in points as well as in a ratio; and prove the text whole by
  reading it off a picture (`PasswordRuleRowInkTests`), since a height cannot tell a cut line from a whole one.
  At the accessibility sizes nothing steps down, so the action takes its own line as soon as the whole caption
  does not fit beside it (on an iPad's column it may still fit at AX1 and AX2).
- **The reset step's word on a missing code stays under its actions (2026-12-24, review C 13: tried the other
  way, measured, left).** The line ("No code? Check the address...") is the column's footnote and the step opens
  with the number pad over it. Review C asked whether it should stand under the subtitle, since it is the only
  word for someone whose code will never come. Built that way and shot at the default size on the 402 x 874 pt
  simulator, its three lines put the fields 60 pt lower and both text actions under the pad: "Resend code" at
  566 to 610 pt and "Back to sign in" at 610 to 654 against a pad from 583, where they stand over it now (the
  resend at 506 to 550, the way back at 551 to 595 with its words clear of the pad). A page that opens with
  neither way on in sight, to show a line most readers never need, is the worse trade: the line stays where it
  was, reached by scrolling and read by VoiceOver, and the sign-up's popup now tells the same reader that an
  unfinished sign-up frees its address within a day. The other placement's picture and numbers are in
  `fix/y4f1-proofs/c13-moved-up-default/` in the review folder, for the owner's eye. The same shot showed a slip
  of the day's own: a rule row with no action had lost its width and stood centred; it fills its width with the
  rule leading again, and a hosted test reads that off a picture.
- **A wait is shown on the control it holds (2026-12-24, review B 9).** "Resend code" is disabled for 30 s
  after a mail was asked for and its label counts the wait ("Resend code in 27s"), drawn again each second
  from the view's own task, as the chat's composer and the coach's hello count their cooldowns
  (`cooldownSeconds`, `AppBranding.Chat.slowDown(seconds:)`); nothing spins and no second line is added.
- **A step that takes long says so and stays (2026-12-24, the evening; the third look at the sign-in round,
  `auth-and-backend.md`, same date).** The popup of a step past its 20 s deadline reads "Taking longer than
  usual" over "There's no answer yet. Wait a moment and try again, or go back." It read "That took too long.
  Check your connection and try again.", which named an end and a cause the app does not know: the request is
  still on its way, the pool may answer yet, and the same tap again waits for that answer instead of sending
  a second request. On the reset step the body adds "If it went through, sign in with your new password."
  Nothing spins while the request is out with nobody waiting: the form is free, and the answer that comes signs
  in or shows its own popup.
- **The rule's longer lines beside "Forgot password?" (2026-12-24, the evening; review 3, item 13).** While a
  typed password has a space at an end or is over 256 characters, the rule's line says so ("No spaces at the
  start or end", "At most 256 characters") in place of the length's, and both are longer.
  `PasswordRuleRowInkTests` now reads them off pictures of the row too, in seven languages, four type sizes
  and six widths. Drawn whole everywhere. At the default size the row stays one line on every phone from
  375 pt up in six languages. In Spanish it does not: the line about spaces puts the action under the rule on
  phones up to 402 pt wide, the line about the longest password on a 375 pt one, so a space typed at an end of
  the password there makes the sign-in row two lines until it is removed. On the 320 pt screen at the largest
  size short of the accessibility ones the line about spaces is wider than the column in every language but
  English and takes two lines of its own above the action, at its full size. Not seen on a simulator: a row
  that changes height while typing is the rule row's own layout, pinned by its tests, not a new screen.
- **A popup stays up as long as its words need (2026-12-25; the judge of the reset-deadline popup's pictures,
  `fix/y4-popups/JUDGE.md` in the review folder, remark 1: NOT MET on reading time alone).** Every popup faded
  after 4 s whatever it said. The message of a new password that had no answer in time is the longest of the
  app: 26 words in Russian, 29 in Spanish as pictured (32 since its last sentence was reworded), 27 in English,
  where the next longest has 22 and the median is 11. The judge's count: at 250 words a minute it takes 6.2 s,
  7.0 s and 6.5 s to read, at 200 words a minute 7.8 s, 8.7 s and 8.1 s, and with a second to notice a card
  that slides in at the top while the eyes are on the button, 8 to 10 s; in 4 s a reader gets through 13 to 17
  words and never begins the last sentence, "sign in with your new password", which is the one that says what
  to do. So the delay is the message's own: `ErrorCenter.autoDismissDelay(for:)` answers the 4 s as the floor,
  the message's words (title and body, as localized) at three words a second beyond that, and 10 s as the
  ceiling (`AppConfig.ErrorPopup.readingWordsPerSecond`, `longestAutoDismissDelay`). A message of up to twelve
  words keeps exactly 4 s, so the median popup is as it was; the reset-deadline message stays 8.7 s in Russian,
  9.0 s in English, 8.0 s in Polish (its shortest, 24 words) and the ceiling's 10 s in Spanish, French and
  Portuguese; the plain deadline message stays 5.3 to 7 s. The pace is three words a second and not the 3.5
  first proposed: at 3.5 the Russian message would stay 7.4 s and the Polish 6.9 s, under the judge's eight.
  It is a rule of the popup, not of this message: the twelve other messages over sixteen words gain by it too.
  `-hold-popups` still means no timer at all. The card's drawing is untouched: `ErrorPopup.swift` changed in the
  one line that asks for the delay, and the cut at the largest text size the judge also names (remark 2) is
  the older defect, scheduled elsewhere. Evidence: `lilyTests/Errors/ErrorPopupDelayTests.swift`; not timed on
  a simulator.

## 2026-12-25: the shared popup can be read whole at every size, and is said to a screen reader (review findings LG1-06, LH-03, and the cut text carried since 2026-12-23)

- **Why a message was cut.** The popup is an overlay laid out in the room its presenter's content has. Its two
  texts had no way to be taller than that room and nothing scrolled, so a message that needed more lines ended
  in an ellipsis: at AX XXXL over the sign-in sheet with the keyboard up, the room is about a third of the
  screen and "Email already in use" lost its advice. At the accessibility sizes the words also stood in a
  column between the mark and the close button, about half the popup wide: a word or two to a line.
- **The layout now.** `ErrorPopupView` is a `ViewThatFits(in: .vertical)` of two cards. The first is the popup as
  it was, its words fixed at their own height: it is chosen whenever the room holds it, which is every message
  at the default size on a phone. The second holds the words in a `ScrollView` and takes the room there is; the
  mark and the close button do not scroll. Nothing is scaled and nothing truncated: text stays at its size
  (the shrink of 2026-12-23, taken back the same day, is not what this is). At an accessibility type size the
  mark and the close button stand in a row above the words, which take the card's width, in both cards. The
  swipe up that dismisses is on the whole card where nothing scrolls, and on the row of the mark and the button
  where the words do, so a swipe on the words scrolls them.
- **A short message at the default size is unchanged, pixel for pixel.** A hosted test drew the popup as it was
  before this change and as it is now over the same black screen (390 by 844, the default size), for "You're
  offline" (8 words) and for the longest message the app has in English (31 words): the two PNG files of each
  pair are byte-identical (`shasum`; `fix/p6-y6b-shots/hosted-popup-former-*.png` and `-now-*.png` in the review
  folder).
- **Said to a screen reader, and held while one runs.** `ErrorCenter.report` announces each message once
  ("<title>. <body>", high priority so the button's own re-read does not cut it) through `ScreenReading`
  (`SystemScreenReader` over VoiceOver, given by `AppDependencies.makeErrorCenter`); focus is not moved, so the
  person stays on the control they pressed. `autoDismissDelay(for:)` answers `nil` while the reader runs: the
  popup stays until it is dismissed, to be found and read again. Where the words scroll, the card's
  accessibility children are separate (the two texts, the scroll, Dismiss); where they do not they are
  combined, as before. Not heard: no run with VoiceOver on a device was made.
- **Seen on the simulator** (iPhone, iOS 26.5, `-hold-popups`; full-size pictures in `fix/p6-y6b-shots/`, contact
  sheets under `sheets/`): at the default size in English and Russian, "You're offline" over Explore and "Email
  already in use" over the sign-in sheet with the keyboard up, both whole and as before; at AX XXXL the short
  message whole over Explore with two or three words to a line, and the long one over the sheet filling the
  room above the keyboard, its end ("...and you can sign up again." / "...зарегистрироваться снова.") reached by
  one swipe on the words. At that size a long word breaks inside itself ("используетс-я"), as any text does.
- **Tests.** `ErrorPopupLayoutTests` (hosted: a message its room holds has no scroll view; one it cannot hold
  scrolls inside the room; the words' width at an accessibility size; a cramped room at an ordinary size),
  `ErrorPopupSpeechTests` (one announcement a report, none for a dismissal, held while a reader runs, the
  root's centre speaks).
- **The app's seal, and Report and Block on a card and a profile (2026-12-26, step Y7).** The inbox row's title is
  followed by `checkmark.seal.fill` (`DesignTokens.Symbols.appsOwn`) in the accent: a mark beside ink, the one
  thing on a Chats row no person or room can choose. An invite's card takes a context menu (Report person,
  destructive Block) and lifts in the bubble radius (`contentShape(.contextMenuPreview, ...)`); the profile's
  bar menu gained the same two items. No new chrome: the report sheet and the centered alert are the existing
  ones. Looked at once on `p2-b` in English and Russian (`fix/p3-y7-shots/`); judged properly with the rest at
  the end of the plan.

- **The low bucket of the 2026-12-22 review in Core/UI (2026-12-26; nothing seen on a simulator, tests written, not run).**
  - **The aurora after a clock set back (LH-04).** The fade-in was judged against the wall clock on every frame,
    so a date before the launch moment drew the aurora at zero until the clock passed it again. A date more than
    the reveal's length before the launch moment now reads as shown.
  - **A revealed password (XE-09).** With the eye open the password is drawn as text, which the app switcher's
    picture would hold: it is hidden again when the scene is no longer active. To look at: sign-in sheet, eye
    open, swipe up to the switcher.
  - **The selected row (LH-05)** in the iPad's Chats split view carries the `.isSelected` trait.
  - **The composer's focus (LH-06).** A focus asked for and withdrawn in one turn no longer brings the keyboard
    up: the deferred turn looks at what is wanted then.
  - **A how-full bar (LH-10)** holds its share between nothing and the whole bar (`CapacityFill.share`); the
    meter handed a negative width to `frame` for a negative count on the wire.
  - **Nothing drawn changed** by the rest: `FilterDropdownButton.onPresentedChange`, the `minimumColumns:`
    overload of the honeycomb and `WindowShareStage.keyWindow()` are gone, `ScreenSubtitle` is private.
    (Not so for the first, found 2026-12-27: Discover's type panel ran under the tab bar without it; the entry
    of that date on the panel, below.)
  - **Left:** the two submit buttons built on `AsyncButton` (LH-10: `disabled` would move inside the style
    modifier, to be looked at), tests for the four UIKit-side rules (LH-13), AppBranding's pairs of constants
    over one key (LH-09) (done 2026-12-26 after the merge: `localization.md`).

- **The contract of `lily/Core/UI/Layout` rewritten in the present tense (2026-12-26).**
  `docs/egm/lily/Core/UI/Layout/EGM.md` says what the directory's 36 files do today (layout mode and motion, the
  tab bar's fade, the window's foot, fades and settles, grids and arrangements, panels and drags), with no
  dates. Its append-only history, as it stood on this date, is `docs/notes/egm-history/Core-UI-Layout.md`
  (superseded entries in it are not marked reliably). Why: the owner's decision on the review's finding
  LDOC-13: a contract must fit one read (under 50 KB), so it is rewritten when its directory changes, never
  appended to, and the dated history lives in the notes.

- **The contract of `lily/Core/UI/Components` rewritten in the present tense, in parts (2026-12-26).** The
  directory holds 89 files, more than one contract under 50 KB can say, so `docs/egm/lily/Core/UI/Components/EGM.md`
  is the head (what the directory is for, the rules every part keeps, the index) and four parts stand beside it,
  each with its own Interface, Invariants, Side Effects and Verification: `EGM-Controls.md` (buttons, a card's
  controls, chips, fields, marks), `EGM-Pickers.md` (the type picker and what a filter shows of itself),
  `EGM-Surfaces.md` (the scaffold, glass, the popup, the states of a load, draft pages, the map's panel) and
  `EGM-Content.md` (avatars, rows, the detail's header and bar, tiles, the how-full bars, stars, folds). Its
  append-only history, as it stood on this date, is `docs/notes/egm-history/Core-UI-Components.md` (superseded
  entries in it are not marked reliably). Why: the owner's decision on the review's finding LDOC-13, as in the
  entry above. The citation checker (`cites.py` of the review's tools) reads `EGM.md` files only; the parts
  were checked by pointing it at them by name.

- **The inbox's Accept and Decline are the cards' buttons (2026-12-27).** `InboxInviteActions` moved from the
  system's glass capsules to `lilyCardButton(.primary)` and `lilyCardButton()` in a `CardButtonsRow`, like every
  other card's actions. The reason is not the look: a glass capsule under another card's lifted menu takes the
  first tap meant for the menu's item above it (`inbox-people-and-push.md`, this date). It also answers, for the
  inbox, the open question of 2026-12-13 above (whether "standardize" reaches these buttons); the buttons of the
  coach's editors are as they were. Still the owner's to judge by eye.

- **Discover's type panel ran under the tab bar again; its room is now read in the button's body
  (2026-12-27).** The full run before the merge failed `LilyDiscoverTests.testDiscoversTypePanelOpensOnTheChosenSport`
  ("the panel ends above the tab bar": 830 > 791). The cause was the app's, and one day old: the clean-up of
  2026-12-26 above took `onPresentedChange` out of `FilterDropdownButton`, and with it the `onChange(of:
  isPresented)` that was the only place the button's `body` read its own state. `sourceTop` (where the button
  stands, written by `onGeometryChange`) was read only inside the popover's content closure. SwiftUI runs that
  closure outside the body, and a `@State` read there is the value the body's last run left, not the one written
  since: the body last ran while the pushed screen's bar was still sliding in, so the panel was handed a top of
  -16 where the button stands at 66, was allowed 82 points more than the room there is, and stood as tall as
  the system lets a popover stand, 39 points under the tab bar's top. A readout written from inside that
  closure (so that it changed no dependency) showed it on every opening: `set t=-16`, `body f=83`,
  `set t=-34`, `set t=62.4`, `set t=66`, then `popover w=874 f=83 t=-16`, the panel at 72 to 830. Until the
  clean-up the tap itself re-ran the body (it read `isPresented`), which is why the panel had been right since
  2026-12-14. `FilterDropdownButton.body` now works the room out
  itself (`DropdownPanelRoom.height`) and hands the popover a value, so the body runs again whenever the button
  moves. The rule for every presentation: what a `popover` or `sheet` closure needs of the presenter's `@State`
  is read in the body and passed in, unless something else in the body already reads it. Two earlier readouts
  had put the three numbers into the button's accessibility value, which made the body read them and hid the
  fault (eleven openings, all right): `build-test-and-simulator.md`, this date. Seen and left, in another
  slice's folder: `SettingsChoiceRow` reads `cardWidth` the same way, inside its popover alone; not measured.
  Proof: the walk in the order that failed, twice (the report `fix-lily-a.md` of the review folder).

- **The invite sheet and its reset alert at the largest type size (2026-12-30, on the owner's order after the
  check of 2026-12-29: the alert's sentence cut at rest in English and Russian, the Russian title broken as
  «приглашен / ие?», Share and Copy broken as «Поделит / ься» and «Скопиро / вать»).** Three things, seen on a
  402 pt phone at AX XXXL in the mock world.
  - **The alert is the system's and scrolls what it has no room for, with no sign of it; so the words are
    short.** The sentence is "Every link to this chat stops working." in the seven languages, and five
    translations of the title lost "invite" (`localization.md`, this date). The alert's text column is 306 pt
    wide, the title is set at 53 pt semibold and the sentence at 49 pt; its window is 433 pt high when each
    button's label takes one line and 371 pt when the red one takes two («Сбросить / ссылку»). What stands at
    rest now: the title on two lines and the sentence whole in en (three lines), ru (four), pl (four) and pt
    (five); in fr and uk the title on two lines and four of the sentence's five lines ("… cesseront de",
    «… перестануть»: plainly cut, the last word a drag away); in es the title on three lines, hyphenated by the
    system ("¿Restable- / cer el / enlace?"), and three of four lines ("… chat dejarán"). No title breaks
    without a hyphen, and no button label breaks at all.
  - **Share and Copy were already one above the other at every size** (`LinkShareCard`'s `VStack`), so stacking
    was not the fix. What a word lacks at that size is the capsule's own room: of the card's 354 pt the system's
    capsule gives its label about 286 (what fits brackets it: «Поділитися», 284 pt at the button's 53 pt medium,
    and "Skopiowano", 285, stand whole; «Поделиться», 295, does not; the old label's glyph and «Поделит», 262
    together, had no room for the next letter). So the two labels are the bar's `DetailBarPrimaryLabel`: the
    glyph with the word while both fit, then the word alone, then the glyph alone, never a second line; both
    buttons carry their word as the accessibility label. At AX XXXL on the 402 pt phone: en, es, fr and pt keep
    the glyph with the word on both buttons; pl has "Udostępnij" and "Skopiowano" alone and Copy with its glyph;
    uk has both words alone and the check mark for "Copied"; **ru has the two glyphs alone**, since neither
    «Поделиться» nor «Скопировать» (321 pt) fits the capsule at any layout, and the check mark for "Copied".
    At the ordinary size nothing moved: the sheets in English and Russian are the pictures of 2026-12-29 pixel
    for pixel below the status bar, but for the link's own characters. The iPad's form sheet was looked at
    once: one line of link, both capsules with glyph and word in the readable column.
  - **Left, for the owner.** (1) Whether a glyph alone is right for Russian at that size. The words can stand
    whole there only outside the system's capsule (a text action, as "Reset link" is, has the column's 354 pt),
    in a smaller font, or under a cap on the type size; none of these was the order. (2) Copy's capsule is
    lower while it shows the check mark alone (ru 89 pt to 73, uk 93 to 73, for the two seconds), and what
    stands under it steps up with it; the same step is 4 pt at the ordinary size (54 pt to 50), where the
    label is the one it was. Both labels standing in the capsule with one drawn would end it at every size.
  - **Evidence.** `LinkShareCardLabelTests` (the card with the Russian words is no higher than with the English
    ones at AX XXXL, also while Copy reads "Copied", and as high at the ordinary sizes; the label's three forms
    by the room it is given), which fails on the card as it was (two issues);
    `LilyGroupChatTests/testTheOwnerResetsTheInviteLinkAndAMemberOnlySharesIt` reads the short sentence. The
    pictures, by language and size, with the walk's log of every frame:
    `~/.claude/projects/<project>/groups-plan/admin-read/shots-fix/`, the report `fix-largest-type.md` beside it.
