import Foundation
import Testing
@testable import lily

@MainActor
struct MockAuthServiceTests {
    private func makeService(_ behavior: MockAuthBehavior = .succeed) -> (MockAuthService, InMemorySessionStore) {
        let store = InMemorySessionStore()
        return (MockAuthService(behavior: behavior, delay: .zero, store: store), store)
    }

    @Test(arguments: [AuthProvider.apple, .google, .email(TestFixtures.credentials)])
    func signInReturnsDeterministicUserAndPersists(provider: AuthProvider) async throws {
        let (service, store) = makeService()

        let session = try await service.signIn(with: provider)

        #expect(session.user == MockUsers.user(for: provider))
        #expect(store.stored == .signedIn(session))
    }

    @Test func emailUserKeepsTheEmailAndNoName() {
        let user = MockUsers.user(for: .email(TestFixtures.credentials))
        #expect(user == AuthUser(id: user.id, email: TestFixtures.credentials.email))
    }

    @Test func restoreReturnsPersistedSession() async throws {
        let (service, store) = makeService()
        store.stored = .signedIn(TestFixtures.session)

        #expect(try await service.restoreSession() == TestFixtures.session)
    }

    @Test func restoreIgnoresGuestChoice() async throws {
        let (service, store) = makeService()
        store.stored = .guest

        #expect(try await service.restoreSession() == nil)
    }

    @Test func failureBehaviorThrowsConfiguredError() async {
        let (service, _) = makeService(.fail(.network))

        await #expect(throws: AppError.network) {
            try await service.signIn(with: .apple)
        }
    }

    @Test func signUpRejectsWeakCredentials() async {
        let (service, _) = makeService()

        await #expect(throws: AppError.invalidCredentials) {
            try await service.signUp(email: "bad", password: "short")
        }
    }

    @Test func signUpSucceedsOutrightByDefault() async throws {
        let (service, _) = makeService()
        #expect(try await service.signUp(email: "a@b.co", password: "long-enough") == .signedUp)
    }

    @Test func requireConfirmationBehaviorAcceptsOnlyItsCode() async throws {
        let (service, store) = makeService(.requireConfirmation(code: "424242"))

        #expect(try await service.signUp(email: "a@b.co", password: "long-enough") == .confirmationRequired)
        await #expect(throws: AppError.invalidConfirmationCode) {
            try await service.confirmSignUp(email: "a@b.co", code: "123456")
        }
        try await service.resendConfirmationCode(email: "a@b.co")
        try await service.confirmSignUp(email: "a@b.co", code: "424242")
        #expect(store.stored == nil, "confirming is not signing in")
    }

    @Test func requireConfirmationBehaviorStillSignsProvidersIn() async throws {
        let (service, store) = makeService(.requireConfirmation(code: "424242"))

        let session = try await service.signIn(with: .apple)

        #expect(store.stored == .signedIn(session))
    }

    @Test func failureBehaviorFailsConfirmationToo() async {
        let (service, _) = makeService(.fail(.network))
        await #expect(throws: AppError.network) { try await service.confirmSignUp(email: "a@b.co", code: "123456") }
        await #expect(throws: AppError.network) { try await service.resendConfirmationCode(email: "a@b.co") }
    }

    @Test func signOutClearsStore() async throws {
        let (service, store) = makeService()
        store.stored = .signedIn(TestFixtures.session)

        try await service.signOut(.userSignedOut(account: nil))

        #expect(store.stored == nil)
    }

    /// The session shows the landing before it asks the service, so a guest can enter while the sign-out is
    /// out: that choice is what the next launch reads, as with the real service.
    @Test func aGuestChoiceMadeWhileTheMockSignsOutIsKept() async throws {
        let store = InMemorySessionStore()
        store.stored = .signedIn(TestFixtures.session)
        let service = MockAuthService(delay: .milliseconds(1), store: store, sleep: { @MainActor _ in store.stored = .guest })

        try await service.signOut(.userSignedOut(account: nil))

        #expect(store.stored == .guest)
    }

    /// A sign-out that failed leaves its marker, which reads as signed out and goes at the next launch's check.
    @Test func aFailedSignOutLeavesAMarkerTheNextRestoreClears() async throws {
        let (service, store) = makeService(.fail(.network))
        store.stored = .signedIn(TestFixtures.session)

        await #expect(throws: AppError.network) { try await service.signOut(.userSignedOut(account: nil)) }
        #expect(store.stored == .signingOut)

        #expect(try await service.restoreSession() == nil)
        #expect(store.stored == nil)
    }
}

@MainActor
struct MockUsersTests {
    @Test func emailUserIDNeverEmbedsTheEmail() {
        let user = MockUsers.user(for: .email(TestFixtures.credentials))
        #expect(!user.id.localizedCaseInsensitiveContains(TestFixtures.credentials.email))
        #expect(!user.id.localizedCaseInsensitiveContains("jane"))
    }

    @Test func aChosenIDIsTheUsersIdAndMailbox() {
        let user = MockUsers.user(withID: "jane.doe")
        #expect(user == AuthUser(id: "jane.doe", email: "jane.doe@example.com"))
    }

    @Test func emailUserIDIsStableAndCaseInsensitive() {
        let lower = MockUsers.user(for: .email(EmailCredentials(email: "a@b.co", password: "p")))
        let upper = MockUsers.user(for: .email(EmailCredentials(email: "A@B.CO", password: "q")))
        let other = MockUsers.user(for: .email(EmailCredentials(email: "c@b.co", password: "p")))
        #expect(lower.id == upper.id)
        #expect(lower.id != other.id)
    }
}
