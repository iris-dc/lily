import Foundation

extension AppDependencies {
    /// Home's card of the caller's next session, over the bookings store the shell preloads: it opens the
    /// session's page on the Coaches tab and the conversation with the coach on Home's own stack.
    func makeHomeNextSessionViewModel() -> HomeNextSessionViewModel {
        HomeNextSessionViewModel(store: myBookings,
                                 identity: identity,
                                 messaging: makeSessionMessenger(),
                                 places: places,
                                 navigation: navigation,
                                 logger: logger)
    }
}
