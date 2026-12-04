import SwiftUI

/// The heading of a map panel: the sport mark, the title over one line on who is behind it, and the close button.
struct MapPanelHeader: View {
    let symbolName: String
    let title: String
    let subtitle: String
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: DesignTokens.Spacing.md) {
            AvatarCircle(systemImage: symbolName, size: DesignTokens.Layout.mapPanelMarkSize, tint: .sport)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(title)
                    .font(LilyTheme.Fonts.itemTitle)
                    .foregroundStyle(Color.lilyInk)
                    .lineLimit(DesignTokens.Layout.mapPanelTitleLines)
                    .multilineTextAlignment(.leading)
                    // Without it the title truncates on one line instead of taking its second.
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(action: onClose) {
                Image(systemName: DesignTokens.Symbols.dismiss)
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .frame(width: DesignTokens.Layout.mapPanelCloseSize, height: DesignTokens.Layout.mapPanelCloseSize)
                    .background(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelWash), in: .circle)
                    .frame(minWidth: DesignTokens.Layout.controlHeight,
                           minHeight: DesignTokens.Layout.controlHeight,
                           alignment: .topTrailing)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(AppBranding.Forms.close)
            .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelClose)
        }
    }
}

/// One line of a map panel's facts: a glyph in the accent heading whatever stands beside it, all on one edge.
struct MapPanelFactRow<Content: View>: View {
    let symbolName: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: symbolName)
                .foregroundStyle(Color.lilyAccent)
                // At least the column: a glyph grown past it by a large type size takes its own width.
                .frame(minWidth: DesignTokens.Layout.labelIconColumn)
                .accessibilityHidden(true)
            content()
        }
        .font(LilyTheme.Fonts.caption)
    }
}

/// A fact in words: what it is in ink, and a quieter detail at the trailing edge (how soon, how far). At
/// accessibility type sizes the detail goes under the words and both wrap, so neither is cut.
struct MapPanelFact: View {
    let symbolName: String
    let text: String
    var detail: String?
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        MapPanelFactRow(symbolName: symbolName) {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                    words
                        .fixedSize(horizontal: false, vertical: true)
                    quiet
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                words
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                quiet
                    .fixedSize()
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var words: some View {
        Text(text)
            .foregroundStyle(Color.lilyInk)
    }

    @ViewBuilder private var quiet: some View {
        if let detail {
            Text(detail)
                .foregroundStyle(.secondary)
        }
    }
}

/// A short fact as a chip: ink on a faint ink wash.
struct MapPanelChip: View {
    let text: String

    var body: some View {
        Text(text)
            .font(LilyTheme.Fonts.caption)
            .foregroundStyle(Color.lilyInk)
            .lineLimit(1)
            .padding(.horizontal, DesignTokens.Spacing.sm)
            .padding(.vertical, DesignTokens.Spacing.xs)
            .background(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelWash), in: .capsule)
            .fixedSize()
    }
}

/// The steps between the things standing on one spot of the map: the place, which one is shown, and the way to its
/// neighbours.
struct MapPanelPager: View {
    let place: String
    /// Counted from one.
    let position: Int
    let count: Int
    let onStep: (Int) -> Void

    var body: some View {
        HStack(spacing: DesignTokens.Spacing.xs) {
            Image(systemName: DesignTokens.Symbols.pickedLocation)
                .foregroundStyle(Color.lilyAccent)
                .accessibilityHidden(true)
            Text(place)
                .fontWeight(.semibold)
                .foregroundStyle(Color.lilyInk)
                .lineLimit(1)
            Spacer(minLength: DesignTokens.Spacing.sm)
            step(-1, symbolName: DesignTokens.Symbols.previous, label: AppBranding.Events.previousHere)
                .disabled(position <= 1)
            Text(AppBranding.Events.position(position, of: count))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .fixedSize()
            step(1, symbolName: DesignTokens.Symbols.chevron, label: AppBranding.Events.nextHere)
                .disabled(position >= count)
        }
        .font(LilyTheme.Fonts.caption)
    }

    private func step(_ direction: Int, symbolName: String, label: String) -> some View {
        Button {
            onStep(direction)
        } label: {
            Image(systemName: symbolName)
                .frame(minWidth: DesignTokens.Layout.controlHeight)
        }
        .lilyTextButton(font: LilyTheme.Fonts.caption.weight(.bold))
        .accessibilityLabel(label)
    }
}

/// How full, with a short meter before the words and chips beside them, or under them where one line cannot hold
/// both.
struct MapPanelFillRow<Chips: View>: View {
    /// The meter, or `nil` where there is no limit to fill.
    let meter: CapacityMeter?
    let text: String
    /// Whether `chips` draws anything, and the glyph that heads them on a line of their own.
    let hasChips: Bool
    let chipsSymbolName: String
    @ViewBuilder let chips: () -> Chips

    var body: some View {
        ViewThatFits(in: .horizontal) {
            MapPanelFactRow(symbolName: DesignTokens.Symbols.lookingFor) {
                fill
                Spacer(minLength: DesignTokens.Spacing.sm)
                chips()
            }
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                MapPanelFactRow(symbolName: DesignTokens.Symbols.lookingFor) {
                    fill
                    Spacer(minLength: 0)
                }
                if hasChips {
                    MapPanelFactRow(symbolName: chipsSymbolName) {
                        chips()
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    @ViewBuilder private var fill: some View {
        if let meter {
            meter
                .frame(width: DesignTokens.Layout.mapPanelMeterWidth)
        }
        Text(text)
            .foregroundStyle(Color.lilyInk)
            .lineLimit(1)
            .fixedSize()
            // A join moves the count under the panel's one animation; the digits roll instead of cutting.
            .contentTransition(.numericText())
    }
}

/// The way from a panel to the page of what it shows, at rest and pulled up alike: the page's name on a faint
/// wash, so it reads as something to press, and the chevron.
struct MapPanelPageLink<Value: Hashable>: View {
    let value: Value
    let title: String
    @Environment(\.motion) private var motion

    var body: some View {
        NavigationLink(value: value) {
            HStack(spacing: DesignTokens.Spacing.sm) {
                Text(title)
                    .foregroundStyle(Color.lilyInk)
                    .lineLimit(1)
                Spacer(minLength: DesignTokens.Spacing.sm)
                Image(systemName: DesignTokens.Symbols.chevron)
                    .foregroundStyle(Color.lilyAccent)
            }
            .font(LilyTheme.Fonts.caption.weight(.semibold))
            .padding(.horizontal, DesignTokens.Spacing.lg)
            .frame(minHeight: DesignTokens.Layout.controlHeight)
            .background(Color.lilyInk.opacity(DesignTokens.Opacity.mapPanelWash), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(PressFeedbackButtonStyle(motion: motion))
        .accessibilityIdentifier(AccessibilityIdentifiers.mapPanelPage)
    }
}
