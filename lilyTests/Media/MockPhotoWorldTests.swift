import Foundation
import Testing
@testable import lily

/// The mock world's photos, by the backend's rules: a person's photo is the account's as it stands when a roster
/// is answered, the caller has none until they set one, and a deleted account carries none.
@MainActor
struct MockPhotoWorldTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let bucket = MockPhotoStore()
    private var me: String { TestFixtures.user.id }

    @Test func theCallerHasNoPhotoUntilTheySetOneAndADeletedAccountNever() {
        let marta = MockGroupFixtures.memberID(for: "Marta")
        bucket.withoutPhoto = [MockChatFixtures.deletedUserID]

        #expect(bucket.avatar(of: me, caller: me) == nil)
        #expect(bucket.avatar(of: marta, caller: me) == MockPhotoStore.fixturePortrait(of: marta))
        #expect(bucket.avatar(of: MockChatFixtures.deletedUserID, caller: me) == nil)

        bucket.setAvatar(.fixture(), of: me)
        #expect(bucket.avatar(of: me, caller: me) == .fixture() && bucket.avatar(of: me, caller: "someone-else") != .fixture())
    }

    /// A roster is answered with each account's photo as it stands now, the caller's own row with theirs.
    @Test func aRosterCarriesThePhotosAsTheyStandWhenItIsAnswered() async throws {
        let groups = MockGroupRepository(identity: identity, logger: logger)
        groups.photos = bucket

        let before = try await groups.members(id: MockGroupFixtures.kickersID)
        let mine = try #require(before.first { $0.userId == me })
        #expect(mine.avatar == nil && before.contains { $0.avatar != nil }, "others wear their drawn portraits")
        #expect(before.filter { $0.userId != me }.allSatisfy { $0.avatar == MockPhotoStore.fixturePortrait(of: $0.userId) })

        bucket.setAvatar(.fixture(), of: me)
        let after = try await groups.members(id: MockGroupFixtures.kickersID)

        #expect(after.first { $0.userId == me }?.avatar == .fixture())
    }

    /// A refusal the screen expects is a warning; a fault is an error.
    @Test func expectedPhotoRefusalsAreToldApartFromFaults() {
        let expected: [PhotoFailure] = [.disabled, .tooLarge, .notAPicture, .gone, .limitReached]
        #expect(PhotoFailure.allCases.filter { PhotoFailure.isExpected(AppError.photo($0)) } == expected)
        #expect(!PhotoFailure.isExpected(AppError.photo(.uploadFailed)) && !PhotoFailure.isExpected(AppError.network))
    }
}
