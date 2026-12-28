import Foundation
import Testing
@testable import lily

/// Which reports name a room. The backend keeps a room on a report of a person or of a profile photo only where
/// both people are in it, and ignores one on a review or a coach's photo, so the app sends none for the four.
struct ReportTargetRoomTests {
    @Test func onlyAGroupAndATournamentNameARoom() {
        #expect(ReportPayload(target: .group(id: "g1"), reason: .spam).groupId == "g1")
        #expect(ReportPayload(target: .tournament(id: "t1"), reason: .spam).groupId == "t1")
    }

    /// A review's target is pinned beside the coach's page (`CoachPageViewModelTests`).
    @Test func aPersonAndAPhotoNameNone() throws {
        let roomless: [ReportTarget] = [.user("u-2"), .avatar(of: "u-2")]
        for target in roomless {
            let payload = ReportPayload(target: target, reason: .harassment)
            #expect(payload.groupId == nil, "\(target.kind)")
            let body = String(bytes: try APIJSONCoding.makeEncoder().encode(payload), encoding: .utf8) ?? ""
            #expect(!body.isEmpty && !body.contains("groupId"), "omitted, never null")
        }
        #expect(ReportTarget.coachPhoto(.fixture("p1"), of: "c1").groupID == nil)
    }
}
