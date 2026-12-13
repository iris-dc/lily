import Foundation
@testable import lily

/// Records where a notice about a pack of sessions was asked to lead, and answers the pane a tap would land on
/// by the one rule the opener has, for a caller who is a coach unless a test says otherwise.
@MainActor
final class SpyPackNoticeOpener: PackNoticeOpening {
    struct Opened: Equatable {
        let role: BookingRole
        let packID: String
        let source: String
        /// A notice, unless a test says the opening was no news.
        var tellingTheLists = true
    }

    private(set) var opened: [Opened] = []
    /// Whether the caller is a coach as the opener's store would hold it.
    var callerIsCoach = true

    func pane(for role: BookingRole) -> CoachesSegment {
        role.noticePane(callerIsCoach: callerIsCoach)
    }

    func open(for role: BookingRole, packID: String, from source: String, tellingTheLists: Bool) async {
        opened.append(Opened(role: role, packID: packID, source: source, tellingTheLists: tellingTheLists))
    }
}
