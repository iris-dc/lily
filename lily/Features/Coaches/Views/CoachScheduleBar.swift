import SwiftUI

/// The pinned bar of a page of starts: the chosen session, its day over its hours, beside the page's one button,
/// which is off until a start is chosen: "Continue" on the schedule behind "Book a session", and what another
/// page names it. Under the hours stands one quiet line where the page has something to say of the session (that
/// it is taken from a pack). The grid scrolls under the bar, so the bar stands on a dark foot that the rows fade
/// into; bare over the cells, its words and its button could not be read. At the accessibility type sizes the
/// session stands over the button, where the two would squeeze each other side by side.
struct CoachScheduleBar: View {
    /// The chosen session; `nil` while nothing is chosen.
    let start: Date?
    let end: Date?
    let format: SessionTimeFormat
    /// What the button says, and how a test finds the chosen session and the button: the booking page's unless
    /// another page hands in its own.
    var title = AppBranding.Coaches.Schedule.proceed
    var selectionIdentifier = AccessibilityIdentifiers.coachScheduleSelection
    var buttonIdentifier = AccessibilityIdentifiers.coachScheduleContinue
    /// What the page says of the chosen session under its hours; `nil` says nothing.
    var note: String?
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
                if let note {
                    Text(note)
                        .font(LilyTheme.Fonts.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(selectionIdentifier)
        }
    }

    private var proceed: some View {
        Button(title, action: onContinue)
            .lilyProminentButton()
            .disabled(start == nil)
            .accessibilityIdentifier(buttonIdentifier)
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
