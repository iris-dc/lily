import SwiftUI

/// The section that says a filter is on: a small glass card with the filter's glyph in the accent beside its
/// heading, the criteria in words under it, on two lines at most, and at the trailing edge Reset, the way back to
/// the defaults, a button of its own, in the look of a card's quiet action. At the accessibility text sizes one row cannot hold the words beside Reset,
/// so the words stand over it, whole. The words open the filter, as the toolbar's button does. In a column the
/// card takes the width it is given; over a map, where nothing is under it but the map, only the width it needs
/// (`floats`). Its margins, and whether it shows, are the caller's. Reset takes the section away first, where it
/// stands, and lifts the filter once it has gone: whatever the reset then moves on the screen moves over an empty
/// place, and nothing passes over the section's words. For that moment the faded section keeps its place's taps,
/// and the filter's form coming up calls the reset off (`ActiveFilterLeave`): nothing is lifted under the form.
/// The same the other way: a section that comes to a screen which stood without one (`arrivesLast`) shows once
/// what stood in its place has gone or moved away.
struct ActiveFilterSection: View {
    let text: String
    let onOpen: () -> Void
    let onReset: () -> Void
    let floats: Bool
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.filterFormIsUp) private var formIsUp
    /// Reset's moment: asked for, the section fades out, and the filter is lifted when it has.
    @State private var leave = ActiveFilterLeave()
    /// The section waits for its place to clear. Taken once, when the section is made: the caller's word
    /// changes as soon as the screen is measured with the section on it.
    @State private var awaitsItsPlace: Bool

    init(text: String,
         onOpen: @escaping () -> Void,
         onReset: @escaping () -> Void,
         floats: Bool = false,
         arrivesLast: Bool = false) {
        self.text = text
        self.onOpen = onOpen
        self.onReset = onReset
        self.floats = floats
        _awaitsItsPlace = State(initialValue: arrivesLast)
    }

    private typealias Copy = AppBranding.Events.Filter
    private typealias Metrics = DesignTokens.Layout

    /// Whether the words stand over Reset.
    private var stacks: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        layout {
            Button(action: onOpen) { words }
                .buttonStyle(.plain)
                .accessibilityLabel(AppBranding.Groups.caption([Copy.sectionHeading, text]))
                .accessibilityHint(Copy.opensFilters)
                .accessibilityIdentifier(AccessibilityIdentifiers.activeFilterOpen)
            reset
        }
        // As tall as its words: Reset's room fills the card's height and never stretches it.
        .fixedSize(horizontal: false, vertical: true)
        .lilyGlass(in: .rect(cornerRadius: DesignTokens.Radius.card))
        .opacity(leave.isLeaving || awaitsItsPlace ? 0 : 1)
        .overlay { if leave.isLeaving { placeKeeper } }
        .onAppear(perform: arrive)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.activeFilter)
        // Criteria named anew while the section was on its way out, or the filter's form come up over it: it is
        // back, and what Reset asked for is off.
        .onChange(of: text) { callOff() }
        .onChange(of: formIsUp) { if formIsUp { callOff() } }
    }

    /// Faded, the section still stands on its place until the reset takes it away: a tap there is the section's
    /// and asks for nothing, never one for the map or the list under it.
    private var placeKeeper: some View {
        Color.clear
            .contentShape(.rect)
            .onTapGesture {}
            .accessibilityHidden(true)
    }

    private var fade: Animation { .easeOut(duration: DesignTokens.Duration.activeFilterFade) }

    /// The screen takes `arrival` to clear the place, by a fade or by making room; the section fades in after it.
    private func arrive() {
        guard awaitsItsPlace else { return }
        withAnimation(fade.delay(DesignTokens.Duration.arrival)) { awaitsItsPlace = false }
    }

    /// A fade where it stands, under either motion preference, then the caller's reset unless it was called off
    /// meanwhile; a second tap meanwhile asks for nothing more.
    private func leaveThenReset() {
        var asked = leave
        guard asked.ask() else { return }
        withAnimation(fade) {
            leave = asked
        } completion: {
            if leave.lifts { onReset() }
        }
    }

    private func callOff() {
        guard leave.isLeaving else { return }
        withAnimation(fade) { leave.callOff() }
    }

    private var layout: AnyLayout {
        stacks ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
    }

    /// The heading over the criteria. The card's padding is inside the button, so its rim opens the filter too.
    private var words: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: stacks ? .firstTextBaseline : .center, spacing: DesignTokens.Spacing.xs) {
                Image(systemName: DesignTokens.Symbols.filterActive)
                    .foregroundStyle(Color.lilyAccent)
                Text(Copy.sectionHeading)
                    .foregroundStyle(.secondary)
                    .lineLimit(stacks ? nil : 1)
            }
            Text(Copy.wrapping(text))
                .foregroundStyle(Color.lilyInk)
                .lineLimit(stacks ? nil : Metrics.activeFilterLines)
                .multilineTextAlignment(.leading)
        }
        .font(LilyTheme.Fonts.caption)
        .padding(.leading, Metrics.activeFilterSidePadding)
        .padding(.trailing, stacks ? Metrics.activeFilterSidePadding : 0)
        .padding(.vertical, Metrics.activeFilterVerticalPadding)
        .frame(maxWidth: floats ? nil : .infinity, alignment: .leading)
        .contentShape(.rect)
    }

    /// The capsule keeps its label whole, the words give way first. The room around the capsule, up to the card's
    /// edges and to where the words end, is Reset's as well: a finger that lands beside the button never opens
    /// the filter instead. Under the words that room is the line the capsule stands on. The room is a layer
    /// behind the button and not the button's own container, which assistive technology would take for the
    /// button: it finds Reset where the capsule is drawn.
    private var reset: some View {
        Button(Copy.reset, action: leaveThenReset)
            .lilyCardButton(.quiet)
            .accessibilityIdentifier(AccessibilityIdentifiers.activeFilterReset)
            .padding(.leading, stacks ? Metrics.activeFilterSidePadding : Metrics.activeFilterResetGap)
            .padding(.trailing, Metrics.activeFilterSidePadding)
            .padding(.bottom, stacks ? Metrics.activeFilterVerticalPadding : 0)
            .frame(minHeight: Metrics.controlHeight, maxHeight: stacks ? nil : .infinity)
            .frame(maxWidth: stacks && !floats ? .infinity : nil, alignment: .leading)
            .background {
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture(perform: leaveThenReset)
                    .accessibilityHidden(true)
            }
            .layoutPriority(1)
    }
}

/// Reset's moment on the section that says a filter is on. Asked for, the section leaves where it stands and the
/// filter is lifted once it has gone; called off before that (the filter's form came up, or the criteria were
/// named anew), the section is back and nothing is lifted. A pure rule so tests pin it.
nonisolated struct ActiveFilterLeave: Equatable {
    /// The section is on its way out or gone: it draws nothing and keeps its place's taps.
    private(set) var isLeaving = false
    private var isCalledOff = false

    /// Whether the end of the section's fade lifts the filter. A section that left the screen meanwhile was not
    /// called off: the reset belongs to the tap.
    var lifts: Bool { !isCalledOff }

    /// Reset was tapped. `false` while the section is already on its way: a second tap asks for nothing more.
    mutating func ask() -> Bool {
        guard !isLeaving else { return false }
        isLeaving = true
        isCalledOff = false
        return true
    }

    /// The section is wanted back before it has gone. Nothing to call off while it stands.
    mutating func callOff() {
        guard isLeaving else { return }
        isLeaving = false
        isCalledOff = true
    }
}

extension EnvironmentValues {
    /// Whether the form of the filter a section speaks for is up over the screen; the screen that presents the
    /// form says so.
    @Entry var filterFormIsUp = false
}

#if DEBUG
#Preview {
    ContentScreen {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xl) {
            ActiveFilterSection(text: "Football · 25 km", onOpen: {}, onReset: {})
            ActiveFilterSection(text: "Football, Tennis +2 · 25 km · 10+ joined · Morning, Evening · Open spots only",
                                onOpen: {},
                                onReset: {})
            ActiveFilterSection(text: "Football · 25 km", onOpen: {}, onReset: {}, floats: true)
            ActiveFilterSection(text: "Football, Tennis +2 · 25 km · 10+ joined", onOpen: {}, onReset: {})
                .dynamicTypeSize(.accessibility3)
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
    }
}
#endif
