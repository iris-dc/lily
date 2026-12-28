import Foundation
import Testing
@testable import lily

/// Removing the app is how people leave it, and the keychain keeps the pool's session through that. A fresh
/// install is told by what removing the app takes away: its defaults hold neither the note of an earlier run
/// nor a stored session choice. An update keeps both, a restored device brings both back, and neither is ever
/// signed out for it.
@MainActor
struct FreshInstallTests {
    private typealias Harness = CognitoAuthServiceTests.Harness

    /// The pool's session of whoever used the last install, and nothing of this install on the device.
    private func freshInstallOverAKeptSession() -> Harness {
        let harness = Harness()
        harness.install.hasRun = false
        harness.client.signedIn = true
        return harness
    }

    @Test func aFreshInstallOverAKeptSessionStartsSignedOutAndEndsThatSession() async throws {
        let harness = freshInstallOverAKeptSession()

        #expect(try await harness.service.restoreSession() == nil)

        #expect(harness.client.signOutCount == 1 && !harness.client.signedIn)
        #expect(harness.store.stored == nil && harness.install.hasRun)
        #expect(harness.logger.messages(in: .auth, at: .info).mentioning("earlier install").count == 1)
    }

    /// The update that brings the note finds none, and the user of the version before it stays signed in.
    @Test func anUpdateOverASignedInAppKeepsItsSession() async throws {
        let harness = Harness()
        harness.install.hasRun = false
        harness.client.signedIn = true
        harness.store.stored = .signedIn(TestFixtures.session)

        #expect(try await harness.service.restoreSession() == TestFixtures.session)

        #expect(harness.client.signOutCount == 0 && harness.client.signedIn)
        #expect(harness.store.stored == .signedIn(TestFixtures.session) && harness.install.hasRun)
    }

    /// A restored device brings the defaults back, the note and the stored session with them.
    @Test func aRestoredDeviceKeepsItsSession() async throws {
        let harness = Harness()
        harness.client.signedIn = true
        harness.store.stored = .signedIn(TestFixtures.session)

        #expect(try await harness.service.restoreSession() == TestFixtures.session)

        #expect(harness.client.signOutCount == 0)
    }

    /// An install that ran before and holds no choice beside a pool session had a sign-in cut short: that one
    /// is still completed, as it was.
    @Test func anInstallThatRanBeforeStillCompletesASignInCutShort() async throws {
        let harness = Harness()
        harness.client.signedIn = true

        let restored = try await harness.service.restoreSession()

        #expect(restored?.user.id == harness.client.user.sub && harness.client.signOutCount == 0)
        #expect(harness.store.stored == restored.map(StoredSession.signedIn))
    }

    /// The pool cannot be told now (no connection at the first launch): the session stays marked for its end,
    /// nobody is signed in, and the next launch, which is no first run any more, finishes it.
    @Test func aKeptSessionThePoolCouldNotEndIsEndedByTheNextLaunch() async throws {
        let harness = freshInstallOverAKeptSession()
        harness.client.signOutError = .network

        #expect(try await harness.service.restoreSession() == nil)
        #expect(harness.store.stored == .signingOut && harness.client.signedIn && harness.install.hasRun)

        harness.client.signOutError = nil
        #expect(try await harness.service.restoreSession() == nil)
        #expect(harness.store.stored == nil && !harness.client.signedIn && harness.client.signOutCount == 2)
    }

    /// A launch cut short before the pool answered has settled nothing, so the next one judges again.
    @Test func aFirstRunThePoolCouldNotAnswerIsStillAFirstRun() async throws {
        let harness = freshInstallOverAKeptSession()
        harness.client.isSignedInError = .network

        await #expect(throws: AppError.network) { try await harness.service.restoreSession() }
        #expect(!harness.install.hasRun && harness.store.stored == nil)

        harness.client.isSignedInError = nil
        #expect(try await harness.service.restoreSession() == nil)
        #expect(harness.client.signOutCount == 1 && harness.install.hasRun)
    }

    /// A device not unlocked since it started reads as empty: nothing is judged from that, and nothing noted.
    @Test func aDeviceThatCannotBeReadIsNeverTakenForAFreshInstall() async throws {
        let harness = freshInstallOverAKeptSession()
        harness.install.canBeRead = false

        let restored = try await harness.service.restoreSession()

        #expect(restored != nil && harness.client.signOutCount == 0 && !harness.install.hasRun)
    }

    @Test func aFreshInstallWithNothingInTheKeychainNotesItsRun() async throws {
        let harness = Harness()
        harness.install.hasRun = false

        #expect(try await harness.service.restoreSession() == nil)

        #expect(harness.install.hasRun && harness.store.stored == nil && harness.client.signOutCount == 0)
    }

    /// A sign-in made on the landing while the pool was first asked is this install's own session.
    @Test func aSignInMadeWhileThePoolIsAskedStands() async throws {
        let harness = freshInstallOverAKeptSession()
        harness.client.onIsSignedIn = { harness.store.save(.signedIn(TestFixtures.session)) }

        #expect(try await harness.service.restoreSession() == TestFixtures.session)

        #expect(harness.client.signOutCount == 0 && harness.store.stored == .signedIn(TestFixtures.session))
    }

    /// Through the session controller: the landing stays, and no observer is told of a restored session.
    @Test func aFreshInstallShowsTheLandingAndRestoresNobody() async {
        let harness = PoolSessionHarness()
        harness.install.hasRun = false
        harness.client.signedIn = true
        let observer = SpySessionObserver()
        harness.controller.addObserver(observer)

        await harness.controller.restore()

        #expect(harness.controller.state == .signedOut && observer.restoreCount == 0)
        #expect(harness.client.signOutCount == 1 && harness.store.stored == nil)
        #expect(harness.logger.messages(in: .auth, at: .info).mentioning("Session restored").isEmpty)
    }

    // MARK: The note itself

    @Test func theNoteIsWrittenOnceAndReadByTheNextLaunch() {
        let defaults = makeTestDefaults()
        let logger = SpyLogger()
        let first = UserDefaultsInstallRecord(defaults: defaults, isProtectedDataAvailable: { true }, logger: logger)
        #expect(first.isFirstRun)

        first.noteRun()
        first.noteRun()

        #expect(!first.isFirstRun)
        #expect(!UserDefaultsInstallRecord(defaults: defaults, isProtectedDataAvailable: { true }, logger: logger).isFirstRun)
        #expect(defaults.bool(forKey: AppConfig.Storage.Keys.installHasRun))
        #expect(logger.messages(in: .auth, at: .info).mentioning("First run").count == 1)
    }

    @Test func nothingIsReadOrWrittenWhileTheDeviceIsLocked() {
        let defaults = makeTestDefaults()
        var isAvailable = false
        let record = UserDefaultsInstallRecord(defaults: defaults,
                                               isProtectedDataAvailable: { isAvailable },
                                               logger: SpyLogger())

        #expect(!record.isFirstRun)
        record.noteRun()
        #expect(defaults.object(forKey: AppConfig.Storage.Keys.installHasRun) == nil)

        isAvailable = true
        #expect(record.isFirstRun)
    }

    /// The root hands the pool's service the note of the defaults it was built over.
    @Test func theRootReadsTheNoteFromItsOwnDefaults() throws {
        let defaults = makeTestDefaults()
        let logger = SpyLogger()
        let language = AppDependencies.makeLanguageStore(arguments: [],
                                                         startsFresh: false,
                                                         defaults: defaults,
                                                         logger: logger) { _ in }
        func service() throws -> CognitoAuthService {
            let wiring = AppDependencies.makeAuthService(arguments: [],
                                                         store: InMemorySessionStore(),
                                                         language: language,
                                                         defaults: defaults,
                                                         logger: logger)
            return try #require(wiring.service as? CognitoAuthService)
        }

        let first = try service()
        #expect(first.install.isFirstRun)
        first.install.noteRun()

        let second = try service()
        #expect(!second.install.isFirstRun)
        #expect(defaults.bool(forKey: AppConfig.Storage.Keys.installHasRun))
    }
}
