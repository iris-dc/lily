import SwiftUI

/// Toolbar button that drops a panel of criteria down from itself as a popover (kept a popover on iPhone too, so it
/// reads as a dropdown rather than a sheet). The glyph fills in the accent while `isActive`; the panel closes itself
/// through the `dismiss` it is handed, and ends above the screen's foot (`DropdownPanelRoom`).
struct FilterDropdownButton<Panel: View>: View {
    let title: String
    let isActive: Bool
    let identifier: String
    /// How much of the window's foot the screen's bars take (its bottom safe area: the tab bar's room).
    var footInset: CGFloat = 0
    var onPresentedChange: ((Bool) -> Void)?
    @ViewBuilder let panel: (_ dismiss: @escaping () -> Void) -> Panel
    @State private var isPresented = false
    /// Where the button's top stands in the window: the panel drops from there.
    @State private var sourceTop: CGFloat = 0
    @Environment(\.windowHeight) private var windowHeight

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        Button {
            isPresented = true
        } label: {
            FilterButtonLabel(title: title, activeCount: isActive ? 1 : 0, showsCount: false)
        }
        .accessibilityIdentifier(identifier)
        // The accent is for the eye; VoiceOver needs the state as a value.
        .accessibilityValue(isActive ? Copy.activeValue : Copy.inactiveValue)
        .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { sourceTop = $0 }
        .popover(isPresented: $isPresented, arrowEdge: .top) {
            panel { isPresented = false }
                .frame(maxHeight: DropdownPanelRoom.height(windowHeight: windowHeight,
                                                           footInset: footInset,
                                                           sourceTop: sourceTop))
                .presentedFromToolbar()
                .presentationCompactAdaptation(.popover)
        }
        // One panel session is one interaction, whether it ends with Done or a tap outside.
        .onChange(of: isPresented) { onPresentedChange?(isPresented) }
    }
}

/// The dropdown's panel: a title row with Done over the criteria, at the panel width, on clear glass. The title
/// row is the panel's bar: it stays where Done can be reached, and the criteria scroll under it and dissolve
/// there, never cut in a line. They know they stand on glass (`\.standsOnGlass`). At the accessibility text sizes
/// the row cannot hold both, and Done stands under the title.
struct DropdownPanel<Content: View>: View {
    let title: String
    let onDone: () -> Void
    @ViewBuilder let content: () -> Content
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Events.Filter

    var body: some View {
        ScrollView { criteria }
            .scrollBounceBehavior(.basedOnSize)
            // A bar, so the criteria scrolling under the title dissolve there as rows do under a screen's bar.
            .safeAreaBar(edge: .top, spacing: 0) { heading }
            .frame(width: DesignTokens.Layout.filterPanelWidth)
            .environment(\.standsOnGlass, true)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.filterPanel)
            .presentationBackground(.clear)
            .tint(Color.lilyAccent)
    }

    private var heading: some View {
        headingLayout {
            Text(title)
                .font(LilyTheme.Fonts.cardTitle)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(Copy.done, action: onDone)
                .lilyProminentButton(sizing: .fitted, controlSize: .small)
        }
        .padding([.horizontal, .top], DesignTokens.Spacing.lg)
        .padding(.bottom, DesignTokens.Spacing.sm)
    }

    private var headingLayout: AnyLayout {
        typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .trailing, spacing: DesignTokens.Spacing.sm))
            : AnyLayout(HStackLayout())
    }

    /// The margins are the criteria's own, inside the scrolling, so a chosen bubble's glow has room where a scroll
    /// view's edge would cut it.
    private var criteria: some View {
        content()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, DesignTokens.Spacing.sm)
            .padding([.horizontal, .bottom], DesignTokens.Spacing.lg)
    }
}
