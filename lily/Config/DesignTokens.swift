import SwiftUI

/// Visual constants. Views reference these instead of literal numbers and symbol names.
nonisolated enum DesignTokens {
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 16
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let md: CGFloat = 16
        static let card: CGFloat = 22
    }

    enum Duration {
        static let fast: TimeInterval = 0.2
        static let normal: TimeInterval = 0.35
        static let slow: TimeInterval = 0.6
        /// The cross-fade between the landing and the shell (`AppRootView`); `AppNavigation.leaveShell()` waits it out.
        static let landingFade: TimeInterval = slow
        /// The tab bar's fade out before a detail hides it, and in after it is shown again.
        static let tabBarFade: TimeInterval = 0.15
        /// The fade of the map's panel as it leaves: shorter than the rise of the one taking its place.
        static let mapPanelLeave: TimeInterval = 0.1
        /// The fade of content into the space it was awaited in (`arrivalFade(on:)`).
        static let arrival: TimeInterval = 0.25
    }

    enum Layout {
        /// Horizontal inset of screen content, equal to the leading margin of a large navigation title on iPhone,
        /// so text laid directly on a screen lines up with its title.
        static let screenMargin: CGFloat = Spacing.lg
        /// Horizontal margin of the detail screens (event, group, tournament). The bracket negates it to scroll edge to
        /// edge, so both must read this one token.
        static let detailMargin: CGFloat = Spacing.xl
        /// Minimum height of a glass text field: the height of a `.large` system button, so a field and the submit
        /// button under it read as one set. Buttons themselves take their size from `controlSize`, not from here.
        static let fieldHeight: CGFloat = 50
        static let controlHeight: CGFloat = 44
        /// The room `LoadingSpace` keeps where content is awaited.
        static let loadingSpaceSize: CGFloat = 20
        /// How far a finger may travel and still be tapping, for the recognizers that judge it themselves
        /// (`MapTapRecognizer`, `TouchDownRecognizer`).
        static let tapSlop: CGFloat = 10
        /// A one-time code's boxes (`CodeBoxesField`): each at least this tall, the accent rim of the box the next
        /// digit lands in this wide, and a digit shrinking no further than this at the largest type sizes.
        static let codeBoxHeight: CGFloat = 56
        static let codeBoxCursorWidth: CGFloat = 1.5
        static let codeDigitMinimumScale: CGFloat = 0.6
        static let swipeDismissDistance: CGFloat = 20
        static let chipVerticalPadding: CGFloat = 6
        static let largeChipHorizontalPadding: CGFloat = 14
        static let largeChipVerticalPadding: CGFloat = 10
        /// Width reserved for the glyph of stacked fact rows at the default type size (scaled with Dynamic Type by the
        /// label style), so their text shares one edge whatever the glyph width.
        static let labelIconColumn: CGFloat = 24
        static let providerIconSize: CGFloat = 22
        static let avatarSize: CGFloat = 72
        /// The one how-full bar (`EntriesBar`): an event's capacity and a tournament's entries.
        static let capacityBarHeight: CGFloat = 6
        /// The event detail's how-full panel (`CapacityPanel`): tall enough to carry the count inside its fill.
        static let capacityPanelHeight: CGFloat = 36
        static let popupMaxWidth: CGFloat = 520
        /// Width of Discover's type-filter dropdown panels.
        static let filterPanelWidth: CGFloat = 340
        /// Width of a typed price field: the filter sheet's cap and the form's price.
        static let priceFieldWidth: CGFloat = 96
        static let mapPinSize: CGFloat = 40
        /// What a pin takes a tap on besides itself (`MapTap`), as measured of MapKit's own selection: this far
        /// around it, and the title under it, reckoned at this much a character plus this, no wider than MapKit
        /// wraps a title at; one line tall, or two for a title longer than the wrap length.
        static let mapPinTapMargin: CGFloat = 20
        /// How far around MapKit's "Legal" link and logo a touch is left to MapKit (`MapTapGesture.isOnMapFurniture`).
        static let mapFurnitureMargin: CGFloat = 10
        static let mapPinTitleCharacterWidth: CGFloat = 6
        static let mapPinTitlePadding: CGFloat = 16
        static let mapPinTitleMaxWidth: CGFloat = 170
        static let mapPinTitleHeight: CGFloat = 34
        static let mapPinTitleTwoLineHeight: CGFloat = 44
        static let mapPinTitleWrapLength = 24
        /// How far a stacked pin's count badge pokes out of the pin's circle.
        static let mapPinBadgeInset: CGFloat = 6
        /// Growth of a map pin when selected.
        static let mapPinSelectedScale: CGFloat = 1.15
        /// How far a held card or bubble shrinks (`PressFeedbackButtonStyle`).
        static let pressedCardScale: CGFloat = 0.97
        /// The event detail's map: enough to place the spot in its neighbourhood without crowding the facts.
        static let detailMapHeight: CGFloat = 200
        /// The map opens this much wider than the filter's diameter, so a pin at the radius sits inside the edge and
        /// clear of the floating controls.
        static let mapRegionPadding: Double = 1.3
        /// The floating "+" grows a tenth over the extra-large control: the 52 pt glass circle draws and hit-tests
        /// at about 57 pt, a size between the fixed control sizes.
        static let floatingButtonScale: CGFloat = 1.1
        /// The "+"'s layout distance from the trailing edge: `Spacing.lg` plus the design's 23 pt leftward nudge,
        /// plus the ~3 pt the scale grows the control beyond its layout box on each side.
        static let floatingButtonTrailingPadding: CGFloat = 42
        /// The "+"'s layout distance from the bottom safe area: the ~3 pt the scale grows the circle past its
        /// layout box, and air over the tab bar, whose capsule starts right under that line. The anchor is the
        /// bottom safe area, never a bar height.
        static let floatingButtonBottomPadding: CGFloat = 3 + Spacing.md
        /// Bottom clearance of the event list: the scaled "+" control and its bottom padding, so the last card
        /// scrolls clear of it.
        static let floatingButtonClearance: CGFloat = 68 + floatingButtonBottomPadding
        /// Crosshair pin drawn over the centre of the location picker's map.
        static let locationPickerPinSize: CGFloat = 44
        /// How far a growing text field (the create form's description) stretches before it scrolls inside.
        static let multilineFieldLines = 1...5
        /// The "About you" field: room for a few sentences before it scrolls.
        static let aboutFieldLines = 3...8
        /// A settings card's subtitle (the bio on the "About you" card) is cut after this many lines.
        static let settingsSubtitleLines = 2
    }

    enum Opacity {
        static let glassTint: Double = 0.22
        /// The black laid under every plain glass surface (`LilyTheme.glass`), so the glass has a darker ground to
        /// float over and reads as dark glass rather than as grey frost. One value for all of them, which is what
        /// keeps the cards the same darkness.
        static let glassUnderlay: Double = 0.35
        /// Track behind the capacity bar's fill. Faint on purpose: `.quaternary` read as a full grey bar, so an empty event
        /// looked full and a full event's muted fill looked empty.
        static let capacityTrack: Double = 0.12
        /// How strongly the secondary color tints its glass badges.
        static let secondaryGlassTint: Double = 0.28
    }

    /// The ember mesh behind every screen (`landingIntensity` on the landing, `contentIntensity` elsewhere): a 4x4
    /// `MeshGradient` whose points drift and whose red carries a slow travelling brightness ripple, under live film grain.
    /// Plainly in motion: the red is seen to travel and swell within a glance, behind the headline, never over it.
    enum Aurora {
        /// Mesh strength on the landing screen, calmer than full strength.
        static let landingIntensity: Double = 0.85
        /// Mesh strength behind content screens (lists, details, profile, sign-in), where text and cards sit on top.
        static let contentIntensity: Double = 1
        /// Redraw cadence; 30 fps is plenty for a slow drift and halves GPU work.
        static let frameInterval: TimeInterval = 1.0 / 30
        /// Bicubic color smoothing: the glows melt into the dark like a blurred light, no visible cell edges.
        static let smoothsColors = true
        /// The background fades in from nothing once per launch (`AuroraReveal`), so the glow arrives rather than pops;
        /// every screen after that continues the same fade.
        static let revealDuration: TimeInterval = 3.5
        /// Drift periods in seconds: short enough that the glows are seen to travel within a glance, and pairwise
        /// incommensurate, so the combined motion never visibly repeats.
        static let driftPeriods: [TimeInterval] = [4, 5, 7, 9]
        /// Period of the core glow breathing.
        static let glowPeriod: TimeInterval = 5
        /// How far (in unit-square terms) an interior mesh point wanders on each axis. Two neighbours start a third
        /// apart, so anything from a sixth up would let them cross and fold the mesh.
        static let driftAmplitude: Float = 0.16
        /// How far an edge point slides along its edge, under the same bound.
        static let edgeDriftAmplitude: Float = 0.14
        /// Weights of the sines summed per axis, largest first; they add up to one so the drift amplitude is exact.
        static let driftWeights: [Float] = [0.5, 0.3, 0.2]
        /// Peak-to-center swing of the core opacity while it breathes.
        static let glowSwing: Double = 0.2
        /// Period of the brightness wave that travels down the main diagonal of the mesh, so the red visibly flows.
        static let ripplePeriod: TimeInterval = 6
        /// Peak-to-center swing of a cell's opacity as the main ripple passes over it.
        static let rippleSwing: Double = 0.35
        /// Period of a second, slower wave across the other diagonal that breaks the regular beat of the first.
        static let rippleCrossPeriod: TimeInterval = 11
        /// Peak-to-center swing of the cross wave, well under the main one so it only modulates the flow.
        static let rippleCrossSwing: Double = 0.15
        /// Phase lag per diagonal step (row + column) between neighbouring cells, in radians: about one wave on screen.
        static let rippleSpacing: Double = 0.9
        /// Core (hot `lilyAuroraCore`) opacity before the glow swing is applied.
        static let coreOpacity: Double = 0.55
        /// Opacity of the mass right beside the core of the glow content stands under.
        static let massFull: Double = 0.8
        /// How much of the ripple and the breath the glow behind content takes: text stands on it, so it stays
        /// near the brightness it was judged at, where the landing's swells freely.
        static let contentSwing: Double = 0.4
        /// Opacity of the densest part of the maroon mass.
        static let massDense: Double = 0.55
        /// Opacity where the mass thins out towards the middle of the screen.
        static let massMid: Double = 0.38
        /// Opacity of the outer fringe of the mass, just before it fades into the surface.
        static let massThin: Double = 0.18
        /// Side length in noise pixels of each tiled film-grain texture.
        static let grainTileSize = 128
        /// Device pixels per noise pixel: 2 makes the grain coarse enough to read as film rather than dither.
        static let grainPixelSize: CGFloat = 2
        /// Pre-generated grain tiles cycled while animating; random noise at this count never reads as a loop.
        static let grainFrameCount = 12
        /// How often the grain changes tile: a slow shimmer rather than a boil, well under the mesh's own redraw rate.
        static let grainFrameRate: Double = 12
        /// Film grain strength; the noise adds light (`plusLighter`) onto the near-black surface, a whisper, not dirt.
        static let grainOpacity: Double = 0.05
        /// Seed of the deterministic grain noise, so every launch and every test sees the same texture.
        static let grainSeed: UInt64 = 0x4C69_6C79
    }

    enum Typography {
        static let headlineSize: CGFloat = 44
        static let headlineTracking: CGFloat = -1.8
        static let headlineLineSpacing: CGFloat = -4
        static let titleTracking: CGFloat = -0.5
    }

    /// SF Symbol names, so icons stay consistent across screens.
    enum Symbols {
        static let location = "mappin.and.ellipse"
        static let distance = "location"
        static let list = "list.bullet"
        static let filter = "line.3.horizontal.decrease.circle"
        static let filterActive = "line.3.horizontal.decrease.circle.fill"
        static let map = "map"
        static let time = "clock"
        static let price = "banknote"
        static let level = "chart.bar"
        static let lookingFor = "person.2"
        static let error = "exclamationmark.circle.fill"
        static let dismiss = "xmark"
        static let back = "chevron.backward"
        /// The compact type pickers' fold toggle: offer more, offer less.
        static let chevronDown = "chevron.down"
        static let chevronUp = "chevron.up"
        static let apple = "apple.logo"
        static let email = "envelope.fill"
        /// The eye in a password field: show what was typed, hide it again.
        static let passwordShow = "eye"
        static let passwordHide = "eye.slash"
        static let home = "house"
        static let explore = "magnifyingglass"
        /// A game, on system rows in a chat.
        static let game = "calendar"
        static let addEvent = "calendar.badge.plus"
        /// The floating create button on Explore.
        static let create = "plus"
        static let pickedLocation = "mappin"
        static let profile = "person"
        /// The "About you" card and its editor.
        static let about = "text.quote"
    }
}
