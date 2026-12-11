import Foundation

/// The preloader of a view model built without one (previews, tests): fetches nothing.
final class NoOpCoachPreloader: CoachPreloading {
    func preload(coachesOf bookings: [Booking]) {}
}
