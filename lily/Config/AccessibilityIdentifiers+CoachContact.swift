import Foundation

/// Identifiers of a coach's venue and meeting point and of the ways a coach's page is passed on; a UI test that
/// reads one mirrors the literal by hand.
nonisolated extension AccessibilityIdentifiers {
    /// The venue: its field on the coach's own screens, and the line that stands for it where there is none,
    /// on a coach's page (and on the flow's last look, which draws the same card) and on a session's page.
    static let coachVenueName = "coach-venue-name"
    static let coachPagePlaceAgreed = "coach-page-place-agreed"
    static let sessionPagePlaceToAgree = "session-page-place-to-agree"
    /// The meeting point: its field on the coach's own screens, its line under the venue on a coach's page
    /// (and on the flow's last look), and its line on a session's page.
    static let coachMeetingPoint = "coach-meeting-point"
    static let coachPageMeetingPoint = "coach-page-meeting-point"
    static let sessionPageMeetingPoint = "session-page-meeting-point"
    /// The place as the flow's last look draws it.
    static let coachPreviewPlace = "coach-preview-place"

    /// The ways to pass a coach's page on: the Coaching pane's chip, the row at the flow's end and the action in
    /// a coach page's bar.
    static let coachingShare = "coaching-share"
    static let coachDoneShare = "coach-done-share"
    static let coachPageShare = "coach-page-share"

    /// The share sheet: the QR code, the link in full, the system's share, Copy and Done.
    static let coachShareCode = "coach-share-code"
    static let coachShareLink = "coach-share-link"
    static let coachShareSend = "coach-share-send"
    static let coachShareCopy = "coach-share-copy"
    static let coachShareDone = "coach-share-done"
}
