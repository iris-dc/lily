# Effects

Source: `lily/Core/UI/Effects/`

## Overview

The arithmetic behind the aurora and the launch: pure, `nonisolated`, UI-free types a unit test drives with a time
value, the 4x4 mesh geometry (`AuroraGeometry`), the role layout and opacities of its cells (`AuroraRole`,
`AuroraPalette`), the process-wide fade-in curve (`AuroraReveal`) and the deterministic grain tiles (`FilmGrain`), plus
one main-actor UIKit switch, `LaunchAnimations`, which keeps UIKit's animations off from process start until the
shell's first frame has committed so the iOS 26 tab bar places its selection pill instead of sliding it, and, since
2026-12-04, one UIKit gesture, `TouchDownGesture` over `TouchDownRecognizer`, which tells a view that a finger has
landed on it at once, where a button inside a scroll view learns it late (the press of every `lilyTextButton`),
and, since 2026-12-07, one SwiftUI mask, `BottomEdgeFade`, which lets a scrolling list fade out into the bar pinned
under it (moved here from the interests page when a wizard step came to need it too), and, since 2026-12-08, a
second in the same file, `SheetTopFade`, which keeps a form that scrolls in a sheet out of the band the sheet's
grabber stands in and fades its rows out under that band. The
views that draw the aurora and the grain (`AuroraBackground`, `FilmGrainOverlay`, `ContentScreen`) and the text
button's label that wears the gesture are in [Components](../Components/EGM.md); the
colors they map to are in [Theme](../Theme/EGM.md); every period, amplitude, opacity and seed is a
`DesignTokens.Aurora` constant in `lily/Config`.

Since 2026-12-22 the mesh has two layouts of its light (`AuroraLayout`): the landing's two masses joined across
the screen, unchanged and the default, and one glow from the top that content stands under, which every
`ContentScreen` draws. The geometry of the points is the same for both; the role of each cell differs, and with
it which cell breathes, and the glow behind content takes only a part of the ripple and of the breath, since text
stands on it.

## Interface

- `nonisolated enum AuroraGeometry` [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry`]:
  - `static let gridSize = 4`.
  - `static func points(at time: TimeInterval) -> [SIMD2<Float>]`: the 16 row-major mesh points inside the unit square;
    corners pinned, edge points slide along their edge, interior points drift on Lissajous sums
    (`DesignTokens.Aurora.driftPeriods`, `driftWeights`, `driftAmplitude`, `edgeDriftAmplitude`).
  - `static func cellIntensities(at time: TimeInterval) -> [Double]`: 16 row-major opacity multipliers, a main-diagonal
    ripple plus a weaker cross ripple (`ripplePeriod`, `rippleCrossPeriod`, `rippleSwing`, `rippleCrossSwing`,
    `rippleSpacing`); `.core` cells are also multiplied by `coreGlow(at:)`. Since 2026-12-22
    `static func cellIntensities(at time: TimeInterval, layout: AuroraLayout = .landing) -> [Double]`: the core is
    the one of that layout's roles, and for `.content` the ripple and the breath are damped by
    `DesignTokens.Aurora.contentSwing`.
  - `static func coreGlow(at time: TimeInterval) -> Double`: `1 + DesignTokens.Aurora.glowSwing * sin(phase)` over
    `glowPeriod`.
  - `static func angle(at time: TimeInterval, period: TimeInterval) -> Float`: the reduced phase, narrowed to `Float`.
- `nonisolated enum AuroraRole: Equatable` [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraRole`]: `.surface`,
  `.mass(MassDensity)`, `.core`; nested `enum MassDensity { case dense, mid, thin }` (since 2026-12-22
  `{ case full, dense, mid, thin }`: `full` is the mass right beside the core of the content layout). (`.ember`,
  the single faint amber cell, was removed 2026-12-03: the owner saw it as a white spot in the bottom-left corner.)
- `nonisolated enum AuroraLayout { case landing, content }` (2026-12-22)
  [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraLayout`]: where the mesh's light sits.
- `nonisolated enum AuroraPalette` [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraPalette`]:
  `static let roles: [AuroraRole]`, the 16-entry row-major layout (row 0 `[.mass(.dense), .core, .mass(.mid),
  .surface]`, row 1 `[.mass(.dense), .mass(.dense), .mass(.thin), .surface]`, row 2 `[.surface, .mass(.thin),
  .mass(.mid), .mass(.dense)]`, row 3 `[.surface, .surface, .mass(.dense), .mass(.dense)]`; the bottom-left cell
  was `.ember` until 2026-12-03);
  `static func massOpacity(_ density: AuroraRole.MassDensity) -> Double` maps to `DesignTokens.Aurora.massDense`,
  `massMid`, `massThin` (and, since 2026-12-22, `.full` to `massFull`). Since 2026-12-22 also
  `static let contentRoles: [AuroraRole]`, the 16-entry layout behind content, and
  `static func roles(for layout: AuroraLayout) -> [AuroraRole]`, `roles` for `.landing` and `contentRoles` for
  `.content` [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraPalette.contentRoles`, `AuroraPalette.roles(for:)`].
- `nonisolated enum AuroraReveal` [`lily/Core/UI/Effects/AuroraReveal.swift:AuroraReveal`]: `static let start = Date()`;
  `static func opacity(at date: Date, start: Date = Self.start, duration: TimeInterval = DesignTokens.Aurora.revealDuration) -> Double`,
  0 at `start`, eased to 1 over `duration`, 1 from then on.
- `nonisolated enum FilmGrain` [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain`]:
  `static func pixels(size: Int, seed: UInt64) -> [UInt8]` (`size * size` row-major gray bytes from a seeded
  xorshift64); `static func makeImage(size: Int, seed: UInt64) -> CGImage?` (8-bit device gray, no alpha,
  `shouldInterpolate: false`); `static func frameIndex(at time: TimeInterval, frameCount: Int, frameRate: Double) -> Int`
  (which of `frameCount` tiles shows at `time`, switching `frameRate` times a second).
- `enum LaunchAnimations` [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations`], main-actor isolated
  (imports UIKit): `static func freeze(resumingAfter fallback: TimeInterval = AppConfig.Launch.animationsResumeFallback)`,
  called from `LilyAppDelegate`'s launch callback; `static func resumeAfterFirstFrame()`, called from
  `AppRootView`'s `.onAppear`.
- `struct TouchDownGesture: UIGestureRecognizerRepresentable`
  [`lily/Core/UI/Effects/TouchDownGesture.swift:TouchDownGesture`] (2026-12-04), main-actor isolated:
  `let onChange: (Bool) -> Void`, called with `true` when a finger lands on the view the gesture is on and with
  `false` when it lifts, is taken away or travels (a scroll); `makeCoordinator(converter:)`,
  `makeUIGestureRecognizer(context:) -> TouchDownRecognizer`, `updateUIGestureRecognizer(_:context:)`, and the
  nested `final class Coordinator: NSObject, UIGestureRecognizerDelegate`. Its recognizer is
  `final class TouchDownRecognizer: UIGestureRecognizer`
  [`lily/Core/UI/Effects/TouchDownGesture.swift:TouchDownRecognizer`], with `var onChange: ((Bool) -> Void)?` and
  the four touch callbacks and `reset()` overridden.
- `struct BottomEdgeFade: View` [`lily/Core/UI/Effects/BottomEdgeFade.swift:BottomEdgeFade`] (2026-12-07; private
  to `InterestsOnboardingScreen.swift` before), main-actor isolated, no inputs: a view meant as the argument of
  `.mask`. Callers: the interests page ([Interests Views](../../../Features/Interests/Views/EGM.md)),
  `WizardStepScaffold` for a step that fades into its bar (`fadesIntoBar`, which the five steps of the
  become-a-coach flow pass; [Create Views](../../../Features/Create/Views/EGM.md)) and the review sheet while its
  Post button is pinned under the form (`CoachReviewSheet`, `lily/Features/Coaches/Views`). Since 2026-12-13
  also the three type steps of the creation flows, which pass `fadesIntoBar` now, and the page of a coach's
  starts ("Pick a time" and "New time"), whose weeks end in the fade above the pinned bar where the bar stood
  on a black foot (`lily/Features/Coaches/Views/CoachStartsPicker.swift:CoachStartsPicker`).
- `struct SheetTopFade: View` [`lily/Core/UI/Effects/BottomEdgeFade.swift:SheetTopFade`] (2026-12-08), main-actor
  isolated, no inputs: the top of a mask for a form that scrolls in a sheet, a view of a fixed height that the
  caller stacks over whatever masks the rest. One caller, the review sheet (`CoachReviewSheet`,
  [Coaches Views](../../../Features/Coaches/Views/EGM.md)), with `BottomEdgeFade` or a plain `Rectangle` under
  it.

## Invariants

- Phases are reduced modulo their period in `Double` before any `Float`:
  `time.truncatingRemainder(dividingBy: period) / period * 2 * .pi`
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.reducedPhase`]. A `Float` phase built from
  `timeIntervalSinceReferenceDate` (about 8e8 s) would step by 8 to 32 rad and make `sin` snap.
- Mesh points: corners have zero amplitude, points on a vertical edge move only in y and on a horizontal edge only in x
  (`edgeDriftAmplitude`), interior points on both axes (`driftAmplitude`), decided by
  `column == 0 || column == lastIndex` and `row == 0 || row == lastIndex`
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.driftAmplitude`]. Each point's phase is offset by
  `Float(index) * goldenAngle` with `goldenAngle = .pi * (3 - sqrt(5))`
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.goldenAngle`]; drift angles are indexed
  `angles[(primary + rank) % angles.count]` [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.wave`]. That the
  `driftWeights` sum to one and bound the amplitude is a property of `DesignTokens`, not checked here.
- `points(at:)` and `cellIntensities(at:)` always return exactly `gridSize * gridSize` = 16 elements, row-major
  (`row = index / gridSize`, `column = index % gridSize`); the breath factor applies only where
  `AuroraPalette.roles[index] == .core`, so `roles` must hold 16 entries
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.cellIntensities(at:)`,
  `lily/Core/UI/Effects/AuroraPalette.swift:AuroraPalette.roles`]. Since 2026-12-22 the roles are those of the
  layout asked for (`AuroraPalette.roles(for: layout)`), so both layouts must hold 16 entries
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.cellIntensities(at:layout:)`].
- The content layout (2026-12-22): one maroon glow from the top, hottest left of the middle and gone by the
  screen's middle. `contentRoles` holds exactly one `.core`, on the top edge in the second column, with the
  fullest mass on either side of it; the lower half of the grid is `.surface`, so nothing glows behind the bars
  at the bottom of a screen. `massOpacity(.full)` is above `massOpacity(.dense)`. `roles(for: .landing)` is
  `roles`, so the landing is as it was. How strong the content glow is and which cells of the upper half carry
  which mass (`DesignTokens.Aurora.contentIntensity`, `massFull`, the upper rows of `contentRoles`) are tuned by
  eye and are the tokens' and the palette's to say
  [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraPalette.contentRoles`, `AuroraPalette.roles(for:)`,
  `AuroraPalette.massOpacity(_:)`].
- The content glow stays near the brightness it was judged at (2026-12-22): for `.content` the two ripples' sum
  and the core's breath are each multiplied by `DesignTokens.Aurora.contentSwing` before they are applied, where
  the landing's swell freely (a factor of one). No content cell therefore leaves the band the damped ripple and
  breath allow, and the mass beside the core never reaches full opacity at the ripple's crest
  [`lily/Core/UI/Effects/AuroraGeometry.swift:AuroraGeometry.cellIntensities(at:layout:)`].
- Only the red lights the screen (2026-12-03): every cell is the surface, the maroon mass or the core; `roles`
  holds exactly one `.core`, and the top-right and bottom-left corners are `.surface`
  [`lily/Core/UI/Effects/AuroraPalette.swift:AuroraPalette.roles`]. The periods, amplitudes and swings the
  geometry reads are `DesignTokens.Aurora`'s (since 2026-12-04, the owner's "make the background move even
  more": `driftPeriods` [4, 5, 7, 9] s, `glowPeriod` 5, `ripplePeriod` 6, `rippleCrossPeriod` 11, `driftAmplitude`
  0.16, `edgeDriftAmplitude` 0.14, `rippleSwing` 0.35, `rippleCrossSwing` 0.15; [7, 9, 11, 13], 9, 11 and 17 with
  the older amplitudes and swings on 2026-12-03; see the Config contract): the red is seen to travel and swell
  within a glance. Nothing here assumes a value, but two bounds hold the numbers: neighbouring mesh points start
  a third apart, so an amplitude from a sixth up would let them cross and fold the mesh
  (`interiorPointsKeepTheirOrder`), and `glowSwing` stays 0.2 so the core's crest, `coreOpacity` 0.55 × 1.5 × 1.2
  = 0.99, does not clip.
- `AuroraReveal.opacity`: `guard duration > 0 else { return 1 }`; progress is
  `min(max(date.timeIntervalSince(start) / duration, 0), 1)`, eased by smoothstep `p * p * (3 - 2 * p)` (zero slope at
  both ends) [`lily/Core/UI/Effects/AuroraReveal.swift:AuroraReveal.opacity(at:start:duration:)`]. `start` is a lazy
  static evaluated once per process on first access, so every aurora on screen continues the same fade instead of
  restarting from black [`lily/Core/UI/Effects/AuroraReveal.swift:AuroraReveal.start`].
- `FilmGrain.pixels`: a zero seed is remapped to 1 (xorshift cannot leave a zero state); each byte is
  `UInt8(truncatingIfNeeded: state >> 24)` then `uniform * uniform / 255`, so most pixels stay dark; the same seed always
  gives the same tile [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain.pixels(size:seed:)`].
- `FilmGrain.frameIndex`: `time` is reduced by `truncatingRemainder(dividingBy: Double(frameCount) / frameRate)`, a
  negative remainder is wrapped by adding the loop, and the index is clamped to `frameCount - 1`; there is no guard for
  `frameRate == 0` or `frameCount == 0` [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain.frameIndex(at:frameCount:frameRate:)`].
  `makeImage` returns `nil` only when `CGDataProvider` or the failable `CGImage` initializer refuses the buffer
  [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain.makeImage(size:seed:)`].
- `LaunchAnimations.freeze` always schedules a fallback `resume()` after `fallback` seconds, so animations cannot stay
  off if the root never appears (an app without UIKit animations would be a worse fault than the sliding pill); there is
  no counter or re-entrancy guard, whichever of the fallback and `resumeAfterFirstFrame()` fires first turns them on
  [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations.freeze(resumingAfter:)`]. `resumeAfterFirstFrame()`
  defers by exactly one main-queue turn so the frame being built commits first
  [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations.resumeAfterFirstFrame()`]. SwiftUI's own animations
  are untouched.
- `TouchDownGesture` (2026-12-04) only listens: its recognizer never recognises, so it takes no touch from
  anything. `TouchDownRecognizer` reports `onChange(true)` in `touchesBegan`, for the first touch alone (`guard
  start == nil`), remembering where it landed in the window's space; it reports `onChange(false)` and sets
  `.failed` when the touch ends, is cancelled, or is further than `DesignTokens.Layout.tapSlop` (10 pt) from where
  it landed (a scroll, not a press). `reset()` reports the lift too, for a touch the system took away without
  saying so, and a lift is reported only while a landing stands (`guard start != nil`), so each `true` is answered
  by one `false`
  [`lily/Core/UI/Effects/TouchDownGesture.swift:TouchDownRecognizer.touchesBegan`,
  `TouchDownRecognizer.touchesMoved`, `TouchDownRecognizer.reset`, `TouchDownRecognizer.lift`]. The gesture makes
  the recognizer with `cancelsTouchesInView = false` and its coordinator as delegate, which answers `true` to
  `gestureRecognizer(_:shouldRecognizeSimultaneouslyWith:)` for every other recognizer; without that delegate
  method a button under it learned of its own press only at release. `updateUIGestureRecognizer` hands the
  recognizer the latest `onChange`
  [`lily/Core/UI/Effects/TouchDownGesture.swift:TouchDownGesture.makeUIGestureRecognizer(context:)`,
  `TouchDownGesture.Coordinator`]. A `UIGestureRecognizerRepresentable` is not a `Gesture`: it is attached with
  `.gesture(_:)`, never `simultaneousGesture`, and its simultaneity is the coordinator's. Why it exists: inside a
  scroll view a `ButtonStyle`'s `isPressed` turns true about 150 ms after the finger lands (151 to 152 ms measured
  in the sign-in sheet), since the scroll view first rules out a scroll, and for a quick tap on and off in the
  same instant; a recognizer hears the touch at once (`docs/notes/design-and-ui.md`, 2026-12-04 round 4).
- `BottomEdgeFade` (2026-12-07) is opaque over the whole of what it masks except a strip at the bottom,
  `DesignTokens.Layout.pinnedBarFadeHeight` tall, where it runs from opaque to clear: the masked list is drawn in
  full down to that strip and fades out inside it, instead of being cut in a line where the bar begins. It fades
  the bottom edge alone; a caller whose list scrolls on under the navigation bar gives the mask
  `.ignoresSafeArea(edges: .top)` so the top stays whole (the interests page and the wizard's scaffold do; the
  review sheet has no bar over its list and stands the mask under `SheetTopFade`), and every caller ends its
  content in the
  same height of padding so the last row can be scrolled clear of the fade
  [`lily/Core/UI/Effects/BottomEdgeFade.swift:BottomEdgeFade.body`].
- `SheetTopFade` (2026-12-08) is a `VStack(spacing: 0)` of a clear band `DesignTokens.Layout.sheetGrabberRoom`
  (16 pt) tall over a gradient from clear to opaque `DesignTokens.Layout.sheetTopFadeHeight` (24 pt) tall, so it
  is 40 pt tall whatever it masks: nothing shows in the band the sheet's grabber stands in, and a row scrolled
  up fades out under it instead of running on beneath the grabber. It masks the top alone; the caller puts it
  first in a `VStack(spacing: 0)` over the mask of the rest, and pads its form's top by the same two tokens, so
  at rest the form begins where the fade ends and nothing of it is dimmed
  [`lily/Core/UI/Effects/BottomEdgeFade.swift:SheetTopFade.body`].
- Isolation: `AuroraGeometry`, `AuroraRole`, `AuroraPalette`, `AuroraReveal` and `FilmGrain` are `nonisolated` and free
  of asset symbols, so they are `Sendable` and testable off the main actor; `LaunchAnimations`, `TouchDownGesture`,
  `TouchDownRecognizer`, `BottomEdgeFade` and `SheetTopFade` are main-actor isolated.

## Side Effects

- UIKit global state: `UIView.setAnimationsEnabled(false)` in `freeze`, `UIView.setAnimationsEnabled(true)` in the
  private `resume()` [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations.freeze(resumingAfter:)`,
  `lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations.resume`].
- Main-queue hops: `DispatchQueue.main.asyncAfter(deadline: .now() + fallback)` in `freeze`; `DispatchQueue.main.async`
  in `resumeAfterFirstFrame()` [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations`].
- UIKit gesture: `TouchDownGesture` puts a `TouchDownRecognizer` on the view it is attached to and calls the
  caller's `onChange` from the recognizer's touch callbacks and `reset()`; the recognizer writes only its own
  `state` (`.failed`) and the point the finger landed on
  [`lily/Core/UI/Effects/TouchDownGesture.swift:TouchDownRecognizer`].
- Wall clock: `AuroraReveal.start` captures `Date()` once per process
  [`lily/Core/UI/Effects/AuroraReveal.swift:AuroraReveal.start`]; the time the geometry and grain functions take is
  passed in by the caller (`AuroraBackground`'s `TimelineView` date).
- Randomness: `FilmGrain` uses a seeded xorshift64 (`x ^= x << 13; x ^= x >> 7; x ^= x << 17`), fully deterministic;
  no `SystemRandomNumberGenerator` [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain.nextState`].
- Allocation: `FilmGrain.makeImage` allocates a `Data` buffer, a `CGDataProvider` and a `CGImage` on each call; nothing
  here caches (`FilmGrainOverlay` in Components builds its tiles once as a static)
  [`lily/Core/UI/Effects/FilmGrain.swift:FilmGrain.makeImage(size:seed:)`].
- No logging, no I/O, no network.

## Verification

- Run: `./scripts/ci.sh unit` (from the repository root; the suites are `lilyTests/UI/AuroraGeometryTests.swift`,
  `AuroraRevealTests.swift`, `FilmGrainTests.swift` and `LaunchAnimationsTests.swift`;
  `AuroraGeometryTests.paletteHasOneRolePerMeshPoint` pins the 16 roles and the one core,
  `bottomLeftCornerIsSurface` the corner the ember left, 2026-12-03). The rendered aurora, grain and
  the launch pill are checked by screenshot and recording on a simulator per `AGENTS.md` (evidence in
  `docs/notes/design-and-ui.md` and `docs/notes/shell-and-navigation.md`; the 2026-12-03 periods by a 10 s
  recording of the landing, the glow moving from second to second; no recording of the 2026-12-04 numbers is on
  file).
- `TouchDownGesture` (2026-12-04) has no unit test. What it gives a `lilyTextButton` was measured with timestamps
  logged from the app on the simulator, the sign-in sheet's "Resend code": before, `isPressed` 151 to 152 ms after
  touch-down and never drawn for a quick tap; after, the dim 1 ms after touch-down at every press length
  (`resend-press-before.log`, `resend-press-after.log` under
  `~/.claude/projects/<project>/reviews/2026-12-04-corrections/round4/`; `docs/notes/design-and-ui.md`).
- `BottomEdgeFade` (2026-12-07) has no unit test: a mask is checked as rendered, on the interests page, on the
  steps of the become-a-coach flow and on the review sheet once it is written in, by screenshot on a simulator
  per `AGENTS.md`. `SheetTopFade` (2026-12-08) has none either: it is checked as rendered on the review sheet,
  at rest and with the form scrolled under the grabber, the same way.
- The content layout (2026-12-22): `AuroraGeometryTests.theContentLayoutGlowsFromTheTopOnly` pins the 16 roles
  with one core in the top row's second cell, the lower half plain surface, `.full` above `.dense`,
  `roles(for: .landing)` being `roles`, and 16 intensities for the content layout;
  `theContentGlowStaysNearTheBrightnessItWasJudgedAt` samples the content layout's intensities over time and
  holds every cell within the band the damped ripple and breath allow, and the mass beside the core under full
  opacity at the crest. How the background reads behind content is checked as rendered, by screenshot on a
  simulator per `AGENTS.md`.

- **2026-12-26, the low bucket (T3).** `AuroraReveal.opacity(at:start:duration:)` answers 1 for a date more than `duration`
  before `start` (a wall clock set back after the launch); within `duration` before it the answer is still 0
  [`lily/Core/UI/Effects/AuroraReveal.swift:AuroraReveal.opacity(at:start:duration:)`]. `LaunchAnimations.freeze(resumingAfter:later:)`
  takes what runs its fallback (`Later`; `nil`, the default, is the main queue)
  [`lily/Core/UI/Effects/LaunchAnimations.swift:LaunchAnimations.freeze(resumingAfter:later:)`]. Tests (unrun):
  `AuroraRevealTests.staysShownWhenTheClockIsSetBackPastTheLaunch`; `LaunchAnimationsTests` is serialised and its
  fallback test runs the held block itself.
