import Foundation

/// Fetches ahead the coaches a list of bookings opens, into `CoachCache`. Returns at once: the requests run on
/// their own and a failure is nobody's popup, since nothing was asked for.
protocol CoachPreloading: AnyObject {
    /// `bookings` in the order their cards stand: the first ones' coaches are asked for first.
    func preload(coachesOf bookings: [Booking])
}
