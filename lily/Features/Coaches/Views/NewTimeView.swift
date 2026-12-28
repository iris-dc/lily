import SwiftUI

/// The page where another start is picked for a session, pushed over the session's own page: what is being
/// moved and the time it has now, then the starts the booking could move to on the week grid the booking flow
/// has (`CoachStartsPicker`), from the week the session stands in. The pinned bar spells the chosen start and
/// proposes it; the view model leaves the page by the tab's path once the proposal landed, or once the booking
/// can take no new time any more. The view model decides what is on screen; this draws it and keeps it loaded:
/// on its first appearance, for another week, after every change to anything of coaches, and each time the app
/// is on the page again.
struct NewTimeView: View {
    @State private var viewModel: NewTimeViewModel

    private typealias Copy = AppBranding.Coaches.NewTime

    init(viewModel: NewTimeViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var format: SessionTimeFormat { SessionTimeFormat(calendar: viewModel.calendar) }

    var body: some View {
        ContentScreen {
            CoachStartsPicker(model: viewModel) { session }
                .readableColumn()
        }
        .navigationTitle(Copy.title)
        .navigationBarTitleDisplayMode(.inline)
        .hidesTabBarOnCompact()
        .pinnedBottomBar {
            CoachScheduleBar(start: viewModel.selectedStart,
                             end: viewModel.selectedEnd,
                             format: format,
                             title: Copy.propose,
                             selectionIdentifier: AccessibilityIdentifiers.newTimeSelection,
                             buttonIdentifier: AccessibilityIdentifiers.newTimePropose) {
                // The bar's button stays as it is while the proposal is out; the view model drops a second tap.
                Task { await viewModel.propose() }
            }
        }
        // Another week, every change to anything of coaches and the scene active again ask for the starts on
        // screen; the view model reads what is not good any more. The reads are the view model's: a move
        // cancels none of them, and the page leaving the screen ends them.
        .taskWhileActive(for: viewModel.loadKey) { await viewModel.load() }
        .onDisappear { viewModel.endReads() }
    }

    /// What is being moved, with whom, and the time it has now: the grid shows that start as taken, since it is
    /// no new time, and the half hours around it as free, since the session's own hold does not stand in its way.
    private var session: some View {
        let booking = viewModel.booking
        let other = booking.counterpart(for: viewModel.role).name
        return VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
            Text(AppBranding.Coaches.Notice.session(offer: booking.offer.name, with: other))
                .font(LilyTheme.Fonts.itemTitle)
                .foregroundStyle(Color.lilyInk)
            Text(Copy.current(format.session(from: booking.startsAt, to: booking.endsAt)))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(AccessibilityIdentifiers.newTimeCurrent)
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: false)
    if let session = bookings[MockCoachFixtures.callerUpcomingBookingID] {
        NavigationStack {
            NewTimeView(viewModel: dependencies.makeNewTimeViewModel(for: NewTimeDestination(booking: session, role: .booker)))
        }
    }
}
#endif
