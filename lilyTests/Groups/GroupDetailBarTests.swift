import Foundation
import Testing
@testable import lily

/// The group detail's pinned bar mounts while it has a button to hold.
@MainActor
struct GroupDetailBarTests {
    private let harness = GroupHarness()

    /// Never for an invite-only group, nor for a member reaching the detail from its chat who may neither invite
    /// nor create.
    @Test func theBarMountsOnlyWithAButtonToHold() {
        #expect(harness.makeGroupDetailViewModel(.fixture(id: "g")).showsActionBar, "an outsider may ask to join")
        #expect(harness.makeGroupDetailViewModel(.fixture(id: "g", role: .member)).showsActionBar)
        #expect(!harness.makeGroupDetailViewModel(.fixture(id: "g", visibility: .private)).showsActionBar,
                "invite only: the header says so")
        let locked = SportGroup.fixture(id: "g", membersCanCreateEvents: false, membersCanInvite: false, role: .member)
        #expect(harness.makeGroupDetailViewModel(locked).showsActionBar, "the chat alone is a button")
        #expect(!harness.makeGroupDetailViewModel(locked, context: .fromChat).showsActionBar,
                "no chat from the chat and nothing else to offer")
        let open = SportGroup.fixture(id: "g", role: .member)
        #expect(harness.makeGroupDetailViewModel(open, context: .fromChat).showsActionBar, "a member who may invite")
    }
}
