import SwiftUI

/// "Today" on the Coaching pane: the coach's confirmed sessions of the day as a line of hours, or one quiet line
/// on a day without any. The heading stands from the first frame; what is under it fades in once the bookings
/// answered, since an empty day drawn from no bookings would read as a fact.
struct CoachingTodaySection: View {
    let rows: [CoachingTodayRow]
    /// The pane's wording of times, on the coach's own clock.
    let format: SessionTimeFormat
    let hasLoaded: Bool

    private typealias Copy = AppBranding.Coaches.Dashboard

    var body: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
            SectionTitle(text: Copy.today)
            content
                .arrivalFade(on: hasLoaded)
        }
        .readableColumn()
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityIdentifiers.coachingToday)
    }

    @ViewBuilder private var content: some View {
        if !hasLoaded {
            // The quiet line's room, so a day without a session arrives without a jump.
            noSessions.hidden()
        } else if rows.isEmpty {
            noSessions
        } else {
            CoachingTodayLine(rows: rows, format: format)
                .padding(.horizontal, DesignTokens.Layout.screenMargin)
        }
    }

    private var noSessions: some View {
        CoachingQuietLine(text: Copy.noSessionsToday, identifier: AccessibilityIdentifiers.coachingNoSessionsToday)
    }
}

/// The day's sessions in order of their start, each a mark on a rule, the start in bold, then who comes, what for
/// and where, and under them a new time while one stands for the session; one that is over is dimmed and carries
/// the mark of its notes once they are written. A row opens the session's page. The hours between are not drawn.
struct CoachingTodayLine: View {
    let rows: [CoachingTodayRow]
    let format: SessionTimeFormat
    @ScaledMetric(relativeTo: .caption2) private var markColumn = DesignTokens.Layout.todayMarkColumn

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                NavigationLink(value: SessionDestination(booking: row.booking, role: .coach)) {
                    label(row, start: format.time(row.booking.startsAt))
                }
                .buttonStyle(.plain)
                .lilyHoverable()
                .accessibilityValue(Text(row.standing ?? ""), isEnabled: row.hasEnded)
                .accessibilityIdentifier(AccessibilityIdentifiers.coachingTodayRow(row.id))
            }
        }
        .background(alignment: .leading) {
            Rectangle()
                .fill(Color.lilyInk.opacity(DesignTokens.Opacity.todayRule))
                .frame(width: DesignTokens.Layout.todayRuleWidth)
                .padding(.leading, (markColumn - DesignTokens.Layout.todayRuleWidth) / 2)
        }
    }

    /// The accent stays on the mark; the words are ink. The whole row is the tap target, a full control high.
    private func label(_ row: CoachingTodayRow, start: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: DesignTokens.Spacing.md) {
            Image(systemName: DesignTokens.Symbols.todayMark)
                .font(.caption2)
                .foregroundStyle(Color.lilyAccent)
                .frame(width: markColumn)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text("\(Text(start).fontWeight(.bold))\(AppBranding.Events.captionSeparator)\(row.facts)")
                    .font(.subheadline)
                    .foregroundStyle(Color.lilyInk)
                if let proposal = row.proposal {
                    SessionProposalLabel(text: proposal.cardLine(format))
                }
            }
            .multilineTextAlignment(.leading)
            if row.hasNotes {
                Spacer(minLength: DesignTokens.Spacing.sm)
                Image(systemName: DesignTokens.Symbols.sessionNotes)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
        }
        .opacity(row.hasEnded ? DesignTokens.Opacity.endedSession : 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .tappableLabel()
    }
}

/// One quiet line where a section of the Coaching pane has nothing to show.
struct CoachingQuietLine: View {
    let text: String
    let identifier: String

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .accessibilityIdentifier(identifier)
    }
}
