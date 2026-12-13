import Foundation

extension AppDependencies {
    /// Where a notice about a pack of sessions leads: the pane the pack stands on for its reader. The one opener
    /// that settles the pane for a booking's notice settles it for a pack's.
    var packNotices: any PackNoticeOpening { coaches.bookingNotices }
}
