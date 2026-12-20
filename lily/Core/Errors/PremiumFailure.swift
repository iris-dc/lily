import Foundation

/// What can go wrong with Premium (`AppError.premium`); copy in `ErrorMessageMapper+Premium.swift`.
nonisolated enum PremiumFailure: Equatable, Sendable, CaseIterable {
    /// Nothing to read or to sell: the backend's state or the store's plans failed, or `PREMIUM_UNAVAILABLE`.
    case unavailable
    /// The store refused the purchase; nothing was charged.
    case purchaseFailed
    /// The purchase is paid and the backend has not taken it yet; it is claimed again by itself.
    case activationFailed
    /// The backend could not verify the purchase as the App Store's, ours and still standing (`PURCHASE_INVALID`).
    case notVerified
    /// The purchase was made for another account (`PURCHASE_NOT_YOURS`).
    case notYours
    /// "Restore purchases" found nothing the store account holds for this account.
    case nothingToRestore
}
