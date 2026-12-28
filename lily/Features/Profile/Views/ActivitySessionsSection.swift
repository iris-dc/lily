import SwiftUI

/// "Past sessions" on Activity: the caller's finished coach sessions on both sides, the latest first, in the rows
/// the games and the tournaments beside them use and folded like them. No section while there is nothing to show:
/// most people never book a coach, and a build without coaches has no sessions at all.
struct ActivitySessionsSection: View {
    let viewModel: ActivityViewModel

    var body: some View {
        if !viewModel.sessions.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.md) {
                // Drawn only with rows, so the section's line for "none" is never read.
                RowsSection(title: AppBranding.Activity.pastSessionsTitle,
                            emptyNote: "",
                            items: viewModel.visibleSessions) { session in
                    ActivitySessionRow(session: session) { Task { await viewModel.open(session) } }
                }
                ShowMoreControls(hasMore: viewModel.hasMoreSessions,
                                 canShowLess: viewModel.canShowLessSessions,
                                 moreIdentifier: AccessibilityIdentifiers.activityMoreSessions,
                                 lessIdentifier: AccessibilityIdentifiers.activityLessSessions,
                                 onMore: viewModel.showMoreSessions,
                                 onLess: viewModel.showLessSessions)
            }
            // `.contain` first, or the identifier stamps every row and overrides theirs.
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(AccessibilityIdentifiers.activitySessions)
        }
    }
}

/// One finished coach session on Activity, drawn as the game and tournament rows are: the coaches' mark, what the
/// session was and with whom, then who that person was to the caller, the day and the place. A button, not a
/// link: the session's page stands on the Coaches tab's stack, not on the profile sheet's.
struct ActivitySessionRow: View {
    let session: ActivitySession
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            GroupRowContent(name: session.title,
                            visibility: nil,
                            caption: session.caption(),
                            hasUnread: false,
                            avatarSymbol: DesignTokens.Symbols.coaches)
        }
        .buttonStyle(.plain)
        .lilyHoverable()
        .accessibilityIdentifier(AccessibilityIdentifiers.activitySessionRow(session.id))
    }
}

#if DEBUG
#Preview {
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: true)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: true)
    let taken = [MockCoachFixtures.callerFinishedBookingID].compactMap { bookings[$0] }
    let given = [MockCoachFixtures.piotrFinishedSessionID].compactMap { bookings[$0] }
    ContentScreen {
        VStack(spacing: 0) {
            ForEach(ActivitySession.history(taken: taken, given: given, now: .now)) { session in
                ActivitySessionRow(session: session) {}
            }
        }
        .padding(.horizontal, DesignTokens.Layout.screenMargin)
    }
}
#endif
