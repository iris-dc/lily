import Foundation

/// What the sheet a coach approves a request on takes from the composition root.
extension AppDependencies {
    /// The invitation's sheet for one request: it starts from the usual text the own-coach store holds and saves
    /// a new one there; `approval` is the write of the screen that raised it.
    func makeApproveInviteViewModel(for booking: Booking,
                                    approval: @escaping (String?) async -> Bool) -> ApproveInviteViewModel {
        ApproveInviteViewModel(booking: booking, store: myCoach, logger: logger, approval: approval)
    }
}
