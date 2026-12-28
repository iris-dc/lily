import Foundation
import Testing
@testable import lily

@MainActor
struct UserDefaultsSessionStoreTests {
    @MainActor private struct Harness {
        let defaults: UserDefaults
        let logger = SpyLogger()
        let store: UserDefaultsSessionStore

        init() {
            defaults = makeTestDefaults()
            store = UserDefaultsSessionStore(defaults: defaults, logger: logger)
        }
    }

    private func makeStore() -> UserDefaultsSessionStore { Harness().store }

    @Test func roundTripsSignedInSession() {
        let store = makeStore()
        store.save(.signedIn(TestFixtures.session))
        #expect(store.load() == .signedIn(TestFixtures.session))
    }

    @Test func roundTripsGuest() {
        let store = makeStore()
        store.save(.guest)
        #expect(store.load() == .guest)
    }

    @Test func roundTripsThePendingSignOutMarker() {
        let store = makeStore()
        store.save(.signingOut)
        #expect(store.load() == .signingOut)
    }

    @Test func clearRemovesValue() {
        let store = makeStore()
        store.save(.guest)
        store.clear()
        #expect(store.load() == nil)
    }

    @Test func emptyStoreReturnsNil() {
        #expect(makeStore().load() == nil)
    }

    @Test func corruptBlobLoadsAsNilAndIsRemoved() {
        let harness = Harness()
        harness.defaults.set(Data("junk".utf8), forKey: AppConfig.Storage.Keys.storedSession)

        #expect(harness.store.load() == nil)

        #expect(harness.defaults.data(forKey: AppConfig.Storage.Keys.storedSession) == nil)
        let warnings = harness.logger.entries.filter { $0.level == .warning && $0.category == .cache }
        #expect(warnings.count == 1)
    }

    /// A session cached before the name moved to the backend profile carries a `displayName` key the decoder ignores,
    /// so an upgrading user stays signed in.
    @Test func aLegacyBlobWithADisplayNameStillLoadsTheSignedInSession() {
        let harness = Harness()
        let legacy = #"{"signedIn":{"_0":{"user":{"id":"u-1","email":"test@example.com","displayName":"Jane"}}}}"#
        harness.defaults.set(Data(legacy.utf8), forKey: AppConfig.Storage.Keys.storedSession)

        #expect(harness.store.load() == .signedIn(TestFixtures.session))
        #expect(harness.logger.entries.allSatisfy { $0.level != .warning })
    }

    @Test func logsCacheHitMissAndInvalidation() {
        let harness = Harness()

        _ = harness.store.load()
        harness.store.save(.guest)
        _ = harness.store.load()
        harness.store.clear()

        let messages = harness.logger.messages(in: .cache)
        #expect(messages.contains { $0.contains("miss") })
        #expect(messages.contains { $0.contains("hit") })
        #expect(messages.contains { $0.contains("invalidated") })
    }

    /// The endings of earlier sessions owed after a reset are kept beside the session: they round-trip, a
    /// sign-out's `clear()` leaves them, and an empty set leaves nothing on the device.
    @Test func theOwedSignOutsOutliveTheSessionUntilTheyAreSettled() {
        let harness = Harness()
        let owed = ["0f3a": Date(timeIntervalSince1970: 1_800_000_000)]
        harness.store.save(.signedIn(TestFixtures.session))

        harness.store.saveOwedSignOuts(owed)
        harness.store.clear()

        #expect(harness.store.load() == nil)
        #expect(harness.store.loadOwedSignOuts() == owed)
        harness.store.saveOwedSignOuts([:])
        #expect(harness.store.loadOwedSignOuts().isEmpty)
        #expect(harness.defaults.object(forKey: AppConfig.Storage.Keys.owedSignOuts) == nil)
    }

    /// The device sweeps owed after a sign-out everywhere are kept the same way, under a key of their own.
    @Test func theOwedDeviceSweepsOutliveTheSessionAndStandApartFromTheOwedSignOuts() {
        let harness = Harness()
        let owed = ["9c1b": Date(timeIntervalSince1970: 1_800_000_000)]
        harness.store.save(.signedIn(TestFixtures.session))

        harness.store.saveOwedDeviceSweeps(owed)
        harness.store.clear()

        #expect(harness.store.loadOwedDeviceSweeps() == owed && harness.store.loadOwedSignOuts().isEmpty)
        harness.store.saveOwedDeviceSweeps([:])
        #expect(harness.store.loadOwedDeviceSweeps().isEmpty)
        #expect(harness.defaults.object(forKey: AppConfig.Storage.Keys.owedDeviceSweeps) == nil)

        harness.defaults.set(Data("not json".utf8), forKey: AppConfig.Storage.Keys.owedDeviceSweeps)
        #expect(harness.store.loadOwedDeviceSweeps().isEmpty)
        #expect(harness.logger.count(in: .cache, at: .warning, mentioning: "owed device sweeps unreadable") == 1)
    }

    @Test func unreadableOwedSignOutsAreDiscarded() {
        let harness = Harness()
        harness.defaults.set(Data("not json".utf8), forKey: AppConfig.Storage.Keys.owedSignOuts)

        #expect(harness.store.loadOwedSignOuts().isEmpty)
        #expect(harness.defaults.object(forKey: AppConfig.Storage.Keys.owedSignOuts) == nil)
        #expect(harness.logger.count(in: .cache, at: .warning, mentioning: "owed sign-outs unreadable") == 1)
    }
}
