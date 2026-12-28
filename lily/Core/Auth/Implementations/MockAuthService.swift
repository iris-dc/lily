import CryptoKit
import Foundation

#if DEBUG
nonisolated enum MockAuthBehavior: Equatable, Sendable {
    case succeed
    case fail(AppError)
    /// Sign-up answers `.confirmationRequired` and only this code confirms, like a pool that emails a code.
    case requireConfirmation(code: String)
}

/// Stand-in for Cognito. Simulates latency and persists a fake session the way Amplify keeps tokens. It keeps the
/// pool's rules for a sign-up that waits for its code, for a password reset, for an address that has an account
/// (`AppConfig.Auth.mockTakenEmail`) and for one whose account is switched off (`mockDisabledEmail`), in memory
/// for the process, so they can be walked without a pool.
final class MockAuthService: AuthService {
    private let behavior: MockAuthBehavior
    private let delay: Duration
    private let store: any SessionStore
    /// `-mock-user-id`: every sign-in yields this user, so two simulators can act as two people.
    private let userIDOverride: String?
    private let sleep: Sleep
    /// The passwords the mock holds, by address: of a sign-up that was asked for a code, and those a reset set.
    /// An address with one is signed in by no other; any password signs in an address without.
    private var passwords: [String: String] = [:]
    /// The addresses signed up here whose code was never entered.
    private var awaitingConfirmation: Set<String> = []
    /// The addresses a reset's code is out for. The code is spent when it sets a password, as the pool's is.
    private var resetCodesOut: Set<String> = []

    init(behavior: MockAuthBehavior = .succeed,
         delay: Duration = AppConfig.Auth.mockSignInDelay,
         store: any SessionStore,
         userIDOverride: String? = nil,
         sleep: @escaping Sleep = systemSleep) {
        self.behavior = behavior
        self.delay = delay
        self.store = store
        self.userIDOverride = userIDOverride
        self.sleep = sleep
    }

    /// A sign-out that failed left its marker: the mock has no session to end, so the marker goes here.
    func restoreSession() async throws -> AuthSession? {
        switch store.load() {
        case .signedIn(let session): return session
        case .signingOut:
            store.clear()
            return nil
        case .guest, nil: return nil
        }
    }

    /// The right password of an account that never entered its code is told so, a wrong one is only wrong; an
    /// account switched off is refused before its password is looked at.
    func signIn(with provider: AuthProvider) async throws -> AuthSession {
        try await simulateNetwork()
        if case .email(let credentials) = provider {
            if isSwitchedOff(credentials.email) { throw AppError.recovery(.accountDisabled) }
            guard accepts(credentials) else { throw AppError.invalidCredentials }
            if awaitingConfirmation.contains(Self.key(credentials.email)) { throw AppError.emailNotConfirmed }
        }
        let session = AuthSession(user: userIDOverride.map(MockUsers.user(withID:)) ?? MockUsers.user(for: provider))
        store.save(.signedIn(session))
        return session
    }

    /// An address that has an account is refused as taken, confirmed or not, as the pool refuses it.
    func signUp(email: String, password: String) async throws -> SignUpOutcome {
        try await simulateNetwork()
        guard CredentialsValidator.isValidEmail(email), CredentialsValidator.isValidPassword(password) else {
            throw AppError.invalidCredentials
        }
        let address = Self.key(email)
        if isTaken(email) || passwords[address] != nil { throw AppError.emailTaken }
        guard case .requireConfirmation = behavior else { return .signedUp }
        passwords[address] = password
        awaitingConfirmation.insert(address)
        return .confirmationRequired
    }

    func confirmSignUp(email: String, code: String) async throws {
        try await simulateNetwork()
        try await stallIfAsked(by: code)
        if isConfirmed(email) { throw AppError.recovery(.alreadyConfirmed) }
        if case .requireConfirmation(let expected) = behavior, code != expected {
            throw AppError.invalidConfirmationCode
        }
        awaitingConfirmation.remove(Self.key(email))
    }

    func resendConfirmationCode(email: String) async throws {
        try await simulateNetwork()
        if isConfirmed(email) { throw AppError.recovery(.alreadyConfirmed) }
    }

    /// Any address is answered as sent, like the pool: it tells nobody which addresses have an account. A code
    /// goes out only to a confirmed one, and an account switched off is refused as that.
    func resetPassword(email: String) async throws {
        try await simulateNetwork()
        if isSwitchedOff(email) { throw AppError.recovery(.accountDisabled) }
        let address = Self.key(email)
        if !awaitingConfirmation.contains(address) { resetCodesOut.insert(address) }
    }

    /// The pool's answers in its order: a code past its time, one that does not match, and the right code with no
    /// reset out for the address (never asked for, or spent), which it also calls expired. A refused password
    /// spends nothing.
    func confirmResetPassword(email: String, code: String, newPassword: String) async throws {
        try await simulateNetwork()
        try await stallIfAsked(by: code)
        let address = Self.key(email)
        if code == AppConfig.Auth.mockExpiredCode { throw AppError.recovery(.codeExpired) }
        guard code == mailedCode else { throw AppError.invalidConfirmationCode }
        guard resetCodesOut.contains(address) else { throw AppError.recovery(.codeExpired) }
        guard CredentialsValidator.isValidPassword(newPassword) else { throw AppError.recovery(.passwordNotAccepted) }
        resetCodesOut.remove(address)
        passwords[address] = newPassword
    }

    /// As the real service: a marker first, removed only while it still stands, so a guest choice or a sign-in
    /// made while the sign-out is out is what the next launch reads.
    func signOut(_ ending: SessionEnding) async throws {
        store.save(.signingOut)
        try await simulateNetwork()
        if store.load() == .signingOut { store.clear() }
    }

    private func simulateNetwork() async throws {
        if delay > .zero { try await sleep(delay) }
        if case .fail(let error) = behavior { throw error }
    }

    /// `AppConfig.Auth.mockStalledCode` is a pool behind a stalled connection, as Amplify leaves one: the call
    /// hears no cancellation and ends by itself after `AppConfig.Auth.mockStall`, as a lost connection.
    private func stallIfAsked(by code: String) async throws {
        guard code == AppConfig.Auth.mockStalledCode else { return }
        let sleep = sleep
        await Task { try? await sleep(AppConfig.Auth.mockStall) }.value
        throw AppError.network
    }

    /// The one code the mock's mail carries, for a confirmation and a reset alike.
    private var mailedCode: String {
        if case .requireConfirmation(let code) = behavior { return code }
        return AppConfig.Auth.mockConfirmationCode
    }

    private func accepts(_ credentials: EmailCredentials) -> Bool {
        passwords[Self.key(credentials.email)].map { $0 == credentials.password } ?? true
    }

    /// An account whose address needs no code any more: the taken one, and one the mock holds a password for
    /// that is not waiting for its code.
    private func isConfirmed(_ email: String) -> Bool {
        let address = Self.key(email)
        return isTaken(email) || (passwords[address] != nil && !awaitingConfirmation.contains(address))
    }

    /// An account switched off still holds its address.
    private func isTaken(_ email: String) -> Bool {
        Self.key(email) == AppConfig.Auth.mockTakenEmail || isSwitchedOff(email)
    }

    private func isSwitchedOff(_ email: String) -> Bool {
        Self.key(email) == AppConfig.Auth.mockDisabledEmail
    }

    /// The pool reads an address whatever its case.
    private static func key(_ email: String) -> String {
        email.trimmed.lowercased()
    }
}

/// Deterministic fake identities so previews and tests are stable.
nonisolated enum MockUsers {
    static func user(for provider: AuthProvider) -> AuthUser {
        switch provider {
        case .apple:
            AuthUser(id: "mock-apple", email: email(for: "apple"))
        case .google:
            AuthUser(id: "mock-google", email: email(for: "google"))
        case .email(let credentials):
            AuthUser(id: "mock-email-\(opaqueID(for: credentials.email))", email: credentials.email)
        }
    }

    /// The user a chosen id stands for: the id as the mailbox.
    static func user(withID id: String) -> AuthUser {
        AuthUser(id: id, email: email(for: id))
    }

    private static func email(for localPart: String) -> String {
        "\(localPart)@\(AppConfig.Auth.mockEmailDomain)"
    }

    /// User ids end up in log lines, so they must never embed the email itself.
    private static func opaqueID(for email: String) -> String {
        let digest = SHA256.hash(data: Data(email.lowercased().utf8))
        return digest.prefix(AppConfig.Auth.mockUserIDDigestBytes).hexString
    }
}
#endif
