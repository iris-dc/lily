import SwiftUI

/// The ways to the coach's own pages as one wrapping row of chips, centred in the pane's width, each line of
/// them where they wrap: the hours, the offers and the coach profile, each pushed by value on the tab's stack. A
/// last chip is the caller's to give (`share`, the coach's page to pass on): it leads out of the tab, so the
/// row knows no destination for it, and it is spaced and wraps with the three. Without one the row ends after
/// them.
struct CoachingToolChips<Share: View>: View {
    @ViewBuilder var share: () -> Share
    @Environment(\.dynamicTypeSize) private var typeSize

    private typealias Copy = AppBranding.Coaches.Dashboard

    /// The chips' own hit areas keep two lines apart while a chip is lower than one; at the accessibility type
    /// sizes it is not, and the lines keep the gap of a card's stacked controls.
    private var rowSpacing: CGFloat {
        typeSize.isAccessibilitySize ? DesignTokens.Layout.cardControlStackGap : 0
    }

    var body: some View {
        FlowLayout(spacing: DesignTokens.Spacing.sm, rowSpacing: rowSpacing, centersRows: true) {
            chip(Copy.hoursChip,
                 systemImage: DesignTokens.Symbols.game,
                 opens: .schedule,
                 identifier: AccessibilityIdentifiers.coachingSchedule)
            chip(Copy.offersChip,
                 systemImage: DesignTokens.Symbols.coachOffers,
                 opens: .offers,
                 identifier: AccessibilityIdentifiers.coachingOffers)
            chip(Copy.profileChip,
                 systemImage: DesignTokens.Symbols.profile,
                 opens: .profile,
                 identifier: AccessibilityIdentifiers.coachingProfile)
            share()
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
    }

    private func chip(_ title: String,
                      systemImage: String,
                      opens destination: CoachingDestination,
                      identifier: String) -> some View {
        NavigationLink(value: destination) {
            CoachingToolChipLabel(title: title, systemImage: systemImage)
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(identifier)
    }
}

extension CoachingToolChips where Share == EmptyView {
    /// The three alone.
    init() {
        self.init { EmptyView() }
    }
}

/// A tool chip's face: a small glyph and a word in ink on the app's glass, chip-sized, with a full control's hit
/// area around it. The word sets the chip's height, so the chips are one height whatever their glyphs.
struct CoachingToolChipLabel: View {
    let title: String
    let systemImage: String

    var body: some View {
        // The style is explicit: a container may restyle labels, and a chip always shows both.
        Label(title, systemImage: systemImage)
            .labelStyle(.lineHigh)
            .foregroundStyle(Color.lilyInk)
            .lilyChip(LilyTheme.glass.interactive())
            .tappableLabel()
    }
}

#Preview {
    NavigationStack {
        ContentScreen {
            CoachingToolChips()
        }
    }
}
