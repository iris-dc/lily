import Foundation
import Testing
@testable import lily

/// A group's delete answers a root that names nobody (`ownerName: ""`, the key kept): it decodes, the mock answers
/// the same, and the detail that is closing keeps the name it showed instead of "Organised by" nobody.
@MainActor
struct DeletedGroupOwnerNameTests {
    private let harness = GroupHarness()

    @Test func aDeletedGroupWithoutAnOwnerNameDecodes() throws {
        let json = """
        {"id": "g", "name": "Crew", "visibility": "private", "ownerName": "", "memberCount": 3, "maxMembers": 50,
         "channelEpoch": 4, "membersCanCreateEvents": false, "membersCanInvite": false,
         "createdAt": "2026-11-01T10:00:00Z", "deletedAt": "2026-12-26T09:00:00Z"}
        """

        let group = try APIJSONCoding.makeDecoder().decode(SportGroup.self, from: Data(json.utf8))

        #expect(group.isDeleted && group.ownerName.isEmpty)
    }

    @Test func theClosingDetailKeepsTheNameItShowed() async {
        let group = SportGroup.fixture(id: "g", role: .owner)
        harness.store.add(group)
        let viewModel = harness.makeGroupDetailViewModel(group)
        #expect(!group.ownerName.isEmpty)

        await viewModel.delete()

        #expect(viewModel.isGone && viewModel.group.isDeleted && viewModel.group.ownerName == group.ownerName)
        #expect(harness.store.groups.isEmpty)
    }

    /// Only an empty name is filled in: a group that names its owner is taken as answered.
    @Test func aNamedAnswerReplacesTheNameShown() {
        let shown = SportGroup.fixture(id: "g", role: .member)
        let deleted = shown.markingDeleted(at: Date(timeIntervalSince1970: 1_800_000_000))

        #expect(deleted.ownerName.isEmpty && deleted.keepingOwnerName(of: shown).ownerName == shown.ownerName)
        #expect(shown.keepingOwnerName(of: deleted) == shown)
    }

    @Test func theMocksDeleteNamesNobody() async throws {
        let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
        let groups = MockGroupRepository(identity: identity, logger: SpyLogger())

        let deleted = try await groups.delete(id: MockGroupFixtures.padelID)

        #expect(deleted.isDeleted && deleted.ownerName.isEmpty)
    }
}
