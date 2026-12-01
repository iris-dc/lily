import Foundation
import Testing
@testable import lily

/// The mock mirrors Laurel: a profile created with the default name on the first read, a rename trimmed and cut to the
/// cap, a blank falling back to the default, a guest refused.
@MainActor
struct MockProfileRepositoryTests {
    private let identity = FakeIdentityProvider(currentUserID: TestFixtures.user.id)
    private let logger = SpyLogger()
    private let now = Date(timeIntervalSince1970: 1_757_584_800)

    private func makeRepository() -> MockProfileRepository {
        MockProfileRepository(identity: identity, logger: logger, now: { now })
    }

    @Test func theFirstReadCreatesTheProfileWithTheDefaultName() async throws {
        let repository = makeRepository()

        let profile = try await repository.profile()
        let again = try await repository.profile()

        let expected = Profile(userId: TestFixtures.user.id,
                               displayName: AppConfig.DisplayName.backendDefault,
                               createdAt: now,
                               interests: [])
        #expect(profile == expected, "a mock account starts with the answer none, so nothing asks it")
        #expect(again == profile, "the second read answers the same profile")
        #expect(logger.count(in: .auth, at: .debug, mentioning: "Mock profile created", TestFixtures.user.id) == 1)
    }

    @Test func anUpdateTrimsAndCapsAtTheLimitAndKeepsTheName() async throws {
        let repository = makeRepository()
        let limit = AppConfig.DisplayName.length.upperBound
        let long = String(repeating: "🏓", count: limit + 1)

        let updated = try await repository.updateDisplayName("  \(long)  ")
        let read = try await repository.profile()
        let renamed = try await repository.updateDisplayName(" Alex Kim ")

        #expect(updated.displayName == String(repeating: "🏓", count: limit), "cut in code points, never inside one")
        #expect(updated.createdAt == now && updated.userId == TestFixtures.user.id)
        #expect(read == updated)
        #expect(renamed.displayName == "Alex Kim")
    }

    @Test func aBlankUpdateFallsBackToTheDefaultName() async throws {
        let repository = makeRepository()
        _ = try await repository.updateDisplayName("Alex Kim")

        let updated = try await repository.updateDisplayName("   ")

        #expect(updated.displayName == AppConfig.DisplayName.backendDefault)
    }

    /// Laurel's `normalizeBio`: stripped, cut in code points, cleared by a blank; the name is untouched either way.
    @Test func aBioIsTrimmedCappedAndClearedByABlank() async throws {
        let repository = makeRepository()
        _ = try await repository.updateDisplayName("Alex Kim")
        let limit = AppConfig.About.maxLength

        let written = try await repository.updateBio("  \(String(repeating: "🏓", count: limit + 1))  ")
        let read = try await repository.profile()
        let cleared = try await repository.updateBio(" \n ")

        #expect(written.bio == String(repeating: "🏓", count: limit) && written.displayName == "Alex Kim")
        #expect(read == written)
        #expect(cleared.bio == nil && cleared.displayName == "Alex Kim" && cleared.createdAt == now)
    }

    @Test func aGuestIsRefusedWithSessionExpired() async {
        identity.currentUserID = nil
        let repository = makeRepository()

        await #expect(throws: AppError.sessionExpired) { try await repository.profile() }
        await #expect(throws: AppError.sessionExpired) { try await repository.updateDisplayName("Alex") }
        await #expect(throws: AppError.sessionExpired) { try await repository.updateBio("Padel") }
    }

    /// Two mock users (`-mock-user-id` on two simulators) keep their own names.
    @Test func profilesAreKeptPerUser() async throws {
        let repository = makeRepository()
        _ = try await repository.updateDisplayName("Alex Kim")
        identity.currentUserID = "someone-else"

        let other = try await repository.profile()

        #expect(other.userId == "someone-else" && other.displayName == AppConfig.DisplayName.backendDefault)
    }

    /// `-mock-interests`: a new account has never answered what it is into, as on the backend.
    @Test func aMockThatAsksStartsTheProfileWithoutAnAnswer() async throws {
        let repository = MockProfileRepository(identity: identity, logger: logger, asksInterests: true, now: { now })

        let profile = try await repository.profile()

        #expect(profile.interests == nil)
    }

    /// Laurel stores each chosen type once, in its enum's order, and an empty list as the answer none; the name and
    /// the bio never touch them.
    @Test func interestsAreStoredOnceInTheBackendsOrderAndKeptByTheOtherWrites() async throws {
        let repository = MockProfileRepository(identity: identity, logger: logger, asksInterests: true, now: { now })

        let updated = try await repository.updateInterests([.padel, .football, .padel, .unknown("quidditch")])
        #expect(updated.interests == [.football, .padel])

        let renamed = try await repository.updateDisplayName("Alex Kim")
        let described = try await repository.updateBio("Padel on Sundays.")
        #expect(renamed.interests == [.football, .padel] && described.interests == [.football, .padel])

        let cleared = try await repository.updateInterests([])
        #expect(cleared.interests?.isEmpty == true && cleared.displayName == "Alex Kim" && cleared.bio == "Padel on Sundays.")
    }
}
