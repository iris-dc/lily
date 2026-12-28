import Foundation
import Testing
@testable import lily

/// What a leave does to the detail it was asked on. A private group is not there for somebody outside it (every
/// read from its detail would be refused), so its detail closes; a public one stays up and offers Join again.
@MainActor
struct GroupDetailPrivateLeaveTests {
    private let harness = GroupHarness()

    @Test func leavingAPrivateGroupClosesItsDetail() async {
        let group = SportGroup.fixture(id: "g", visibility: .private, role: .member)
        harness.repository.result = .success([group])
        harness.store.add(group)
        let viewModel = harness.makeGroupDetailViewModel(group)

        await viewModel.leave()

        #expect(viewModel.isGone && !viewModel.group.isMember)
        #expect(harness.store.groups.isEmpty && harness.presentedError == nil)
        #expect(harness.logs(.info).mentioning("Left", "group g").count == 1)
    }

    @Test func leavingAPublicGroupKeepsItsDetail() async {
        let group = SportGroup.fixture(id: "p", role: .member)
        harness.repository.result = .success([group])
        harness.store.add(group)
        let viewModel = harness.makeGroupDetailViewModel(group)

        await viewModel.leave()

        #expect(!viewModel.isGone && !viewModel.group.isMember && harness.store.groups.isEmpty)
    }

    /// A private conversation or room is left through its own screens; a leave answered for one closes nothing here.
    @Test func onlyACommunityClosesOnALeave() async {
        let room = SportGroup.eventRoomFixture(id: "e", role: .member)
        harness.repository.result = .success([room])
        harness.store.add(room)
        let viewModel = harness.makeGroupDetailViewModel(room)

        await viewModel.leave()

        #expect(!viewModel.isGone)
    }
}
