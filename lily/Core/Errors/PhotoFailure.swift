import Foundation

/// What can go wrong with a profile photo or a coach's photo (`AppError.photo`); copy in
/// `ErrorMessageMapper+Photos.swift`.
nonisolated enum PhotoFailure: Equatable, Sendable, CaseIterable {
    /// The backend runs without a place for photos (`PHOTOS_DISABLED`); `GET /api/me` says so too and the ways in hide.
    case disabled
    /// Over its cap after the device prepared it, or the backend measured it so (`PHOTO_TOO_LARGE`).
    case tooLarge
    /// Not a picture the device can read, or not one the backend takes (`PHOTO_NOT_ALLOWED`).
    case notAPicture
    /// The upload the write names is not in the bucket (`PHOTO_NOT_FOUND`): it expired, or never arrived.
    case notFound
    /// The photo a report names is no longer shown (`PHOTO_NOT_FOUND` answered to a report).
    case gone
    /// The coach holds as many photos as one may (`PHOTO_LIMIT_REACHED`).
    case limitReached
    /// The ticket or the upload itself failed for a reason without a code of its own; trying again asks for a new ticket.
    case uploadFailed
    /// Removing a photo, or changing the order, failed for a reason without a code of its own.
    case updateFailed
    /// The coach is stored and some of the photos picked in the become-a-coach flow could not be added to it.
    case notAllAdded
}

nonisolated extension PhotoFailure {
    /// A refusal the screen expects (a picture over its cap, one that is no picture, photos switched off, no
    /// place left, a reported photo taken down meanwhile, the day's uploads used up), which logs at warning;
    /// anything else is a fault.
    static func isExpected(_ error: any Error) -> Bool {
        if (error as? AppError)?.isRateLimit == true { return true }
        guard case AppError.photo(let failure) = error else { return false }
        return [.tooLarge, .notAPicture, .disabled, .limitReached, .gone].contains(failure)
    }
}
