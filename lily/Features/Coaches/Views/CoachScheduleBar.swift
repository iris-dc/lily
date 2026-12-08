import SwiftUI

/// The schedule page's pinned bar: the chosen session, its day over its hours, beside "Continue", which is off until
/// a start is chosen. The grid scrolls under the bar, so the bar stands on a dark foot that the rows fade into;
/// bare over the cells, its words and its button could not be read. At the accessibility type sizes the session
/// stands over the button, where the two would squeeze each other side by side.
struct CoachScheduleBar: View {
    /// The chosen session; `nil` while nothing is chosen.
    let start: Date?
    let end: Date?
    let format: SessionTimeFormat
    let onContinue: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        bar
            .background {
                foot
                    .padding(.top, -DesignTokens.Layout.slotBarFade)
                    .ignoresSafeArea(edges: .bottom)
            }
    }

    @ViewBuilder private var bar: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.sm) {
                selection
                proceed
            }
            .padding(.horizontal, DesignTokens.Layout.detailMargin)
            .padding(.vertical, DesignTokens.Spacing.md)
            .readableColumn()
        } else {
            DetailActionBar {
                selection
                    .fixedSize()
            } primary: {
                proceed
            }
        }
    }

    @ViewBuilder private var selection: some View {
        if let start, let end {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(format.day(start))
                    .font(LilyTheme.Fonts.itemTitle)
                Text(format.hours(from: start, to: end))
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachScheduleSelection)
        }
    }

    private var proceed: some View {
        Button(AppBranding.Coaches.Schedule.proceed, action: onContinue)
            .lilyProminentButton()
            .disabled(start == nil)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachScheduleContinue)
    }

    /// Clear where the rows arrive, black from the bar's own edge down to the screen's: the black every screen's
    /// aurora ends in, and whole, because a bright cell shows through anything less.
    private var foot: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                .frame(height: DesignTokens.Layout.slotBarFade)
            Color.black
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

#Preview {
    ContentScreen {
        Color.clear
            .pinnedBottomBar {
                CoachScheduleBar(start: .now, end: .now.addingTimeInterval(.hour), format: SessionTimeFormat()) {}
            }
    }
}
