import Foundation

nonisolated extension AppConfig.Coaches {
    /// The longest meeting point a coach may set, counted in code points as the backend counts it.
    static let meetingPointLimit = 120
    /// The longest usual invitation, and the longest message an approval carries, in code points.
    static let invitationLimit = 600
}

nonisolated extension AppConfig {
    /// A coach's share link, `https://<AssociatedLinks.host>/coach/<coachId>`. It names a page anyone may read
    /// and carries no secret, so the id may be logged.
    enum CoachLinks {
        /// What stands before the coach's id, which is the path's one remaining segment.
        static let pathPrefix = "/coach/"
        /// What an account's id is made of. A link whose last segment holds anything else is no coach link, so
        /// a link can put nothing but an id into a request path or a log line.
        static let coachIDPattern = "^[A-Za-z0-9_-]{1,128}$"
    }

    /// A QR code drawn on the device.
    enum QRCodes {
        /// CoreImage's error correction level: a quarter of the code may be lost, which a code read off a
        /// screen or a printed sheet at an angle needs more than density.
        static let correctionLevel = "Q"
        /// Pixels per module of the image the code is drawn into, before the view scales it without smoothing.
        static let pixelsPerModule = 8
    }
}
