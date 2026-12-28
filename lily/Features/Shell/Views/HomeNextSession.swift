import SwiftUI

/// The caller's next session on Home, above the segment's list on every segment: the card My sessions opens
/// with. Home draws it only while there is such a session at the minute its timeline is at, and no view at all
/// without one, so Home's spacing stays as it is. Its body opens the session's page on the Coaches tab; its
/// Message, where the coach can be written to, opens the conversation on Home's stack.
struct HomeNextSession: View {
    let booking: Booking
    /// The minute Home's timeline is at: what the card's day is worded against.
    let moment: Date
    let viewModel: HomeNextSessionViewModel

    var body: some View {
        NextSessionCard(booking: booking,
                        moment: moment,
                        onOpen: { viewModel.open(booking) },
                        onMessage: message)
            .padding(.horizontal, DesignTokens.Layout.screenMargin)
            .readableColumn()
            // A card that arrives after the first frame fades in while Home makes room for it.
            .transition(.opacity)
    }

    /// What the card's Message does; `nil` where no conversation is offered.
    private var message: (() -> Void)? {
        guard viewModel.offersMessage(for: booking) else { return nil }
        return { Task { await viewModel.message(booking) } }
    }
}

#if DEBUG
#Preview {
    let dependencies = AppDependencies.makeMock()
    let coaches = MockCoachFixtures.coaches(now: .now, callerIsCoach: false)
    let bookings = MockCoachFixtures.bookings(coaches: coaches, now: .now, callerIsCoach: false)
    ContentScreen {
        if let booking = bookings[MockCoachFixtures.callerUpcomingBookingID] {
            HomeNextSession(booking: booking, moment: .now, viewModel: dependencies.makeHomeNextSessionViewModel())
        }
    }
}
#endif
