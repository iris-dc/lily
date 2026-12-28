import SwiftUI

/// The coach's week in one line on the Coaching pane: under the caption "Your week", how many confirmed sessions
/// it holds, how many new clients among them, and the coach's rating after a lit star; a coach who paused is told
/// so under it. The card and its caption stand from the first frame; the line is drawn only once the bookings
/// answered, since a count drawn from no bookings would read as a fact, and keeps its room until then.
struct CoachingWeekCard: View {
    let line: CoachingWeekLine
    let hasLoaded: Bool
    /// Off the list by the coach's own switch.
    let isPaused: Bool

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text(Copy.yourWeek)
                    .font(LilyTheme.Fonts.caption)
                    .foregroundStyle(.secondary)
                text
                    .font(LilyTheme.Fonts.itemTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(hasLoaded ? 1 : 0)
                    .accessibilityHidden(!hasLoaded)
                    .accessibilityLabel(line.spokenText)
                    .accessibilityIdentifier(AccessibilityIdentifiers.coachingWeekLine)
                    // Nothing moves for the line, so it fades in under either motion preference.
                    .animation(.arrival, value: hasLoaded)
                if isPaused {
                    ValidationHint(Copy.paused)
                        .font(LilyTheme.Fonts.caption)
                }
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
        .readableColumn()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingStats)
    }

    /// The counted parts, then the star before the average; the space between the two does not break, so the
    /// star never ends a line alone. One wrapping text (interpolation, since `Text + Text` is deprecated).
    private var text: Text {
        let counts = Text(AppBranding.Groups.caption(line.counts))
        guard let rating = line.ratingText else { return counts }
        return Text("\(counts)\(AppBranding.Events.captionSeparator)\(star)\u{00A0}\(rating)")
    }

    /// The lit star in the colour only stars wear, as text, so it sits on the line's baseline.
    private var star: Text {
        Text(Image(systemName: DesignTokens.Symbols.star)).foregroundStyle(Color.lilyStar)
    }
}

#if DEBUG
#Preview {
    let now = Date.now
    let agenda = CoachingAgenda(bookings: [], now: now, calendar: .current)
    ContentScreen {
        VStack(spacing: DesignTokens.Spacing.lg) {
            CoachingWeekCard(line: CoachingWeekLine(agenda: agenda, rating: CoachRating(distribution: [0, 0, 0, 1, 9])),
                             hasLoaded: true,
                             isPaused: false)
            CoachingWeekCard(line: CoachingWeekLine(agenda: agenda, rating: .none), hasLoaded: true, isPaused: true)
        }
    }
}
#endif
