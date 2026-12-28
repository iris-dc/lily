import SwiftUI

/// "Recent sessions", the Coaching pane's last section: the confirmed sessions that are over, the latest first, a
/// few at first and a batch more for every "Show more". Each row names who came, what for and on which day,
/// carries the mark of the coach's notes once they are written, or says quietly that they can be, and leads to
/// the session's own page, where the notes are read and written. No section while no session is over.
struct CoachingRecentSection: View {
    let rows: [CoachingRecentRow]
    /// The moment the days are worded against ("Yesterday").
    let moment: Date
    /// The pane's wording of days, on the coach's own clock.
    let format: SessionTimeFormat
    @State private var fold = ListFold(batch: AppConfig.Coaches.recentSessionsBatch)

    var body: some View {
        if !rows.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                SectionTitle(text: AppBranding.Coaches.Dashboard.recentSessions)
                ForEach(fold.visible(of: rows)) { row in
                    CoachingRecentRowView(row: row, moment: moment, format: format)
                        .padding(.horizontal, DesignTokens.Layout.screenMargin)
                        .transition(.opacity)
                }
                ShowMoreControls(hasMore: fold.hasMore(of: rows.count),
                                 canShowLess: fold.canShowLess,
                                 moreIdentifier: AccessibilityIdentifiers.coachingRecentMore,
                                 lessIdentifier: AccessibilityIdentifiers.coachingRecentLess,
                                 onMore: { fold.showMore() },
                                 onLess: { fold.showLess() })
            }
            .readableColumn()
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.coachingRecent)
        }
    }
}

/// One finished session under "Recent sessions": the initials of who came beside their name, what the session
/// was and its day, and what there is to say of its notes. The whole row leads to the session's page.
struct CoachingRecentRowView: View {
    let row: CoachingRecentRow
    let moment: Date
    let format: SessionTimeFormat

    var body: some View {
        SessionLinkCard(destination: SessionDestination(booking: row.booking, role: .coach),
                        name: row.booking.shownBookerName,
                        identifier: AccessibilityIdentifiers.coachingRecentRow(row.id)) {
            lines
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(row.booking.shownBookerName)
                .font(LilyTheme.Fonts.itemTitle)
            Text(row.facts(format, relativeTo: moment))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            notes
        }
        .multilineTextAlignment(.leading)
    }

    /// The mark of the notes once they are written; while they are not and may be, the quiet word that they can
    /// be, which the page behind the row offers.
    @ViewBuilder private var notes: some View {
        if row.hasNotes {
            SessionNotesMark(bookingID: row.id)
        } else if row.invitesNotes {
            Label(AppBranding.Coaches.Notes.write, systemImage: DesignTokens.Symbols.sessionNotes)
                .font(LilyTheme.Fonts.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: true)
    let finished = [MockCoachFixtures.piotrFinishedSessionID].compactMap { bookings[$0] }
    NavigationStack {
        ContentScreen {
            CoachingRecentSection(rows: finished.map { CoachingRecentRow(booking: $0, now: .now) },
                                  moment: .now,
                                  format: SessionTimeFormat())
        }
    }
}
#endif
