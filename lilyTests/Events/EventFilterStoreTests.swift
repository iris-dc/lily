import Foundation
import Testing
@testable import lily

/// Explore's filter between launches: what is kept, what is not, and what a stored value that no longer reads does.
@MainActor
struct EventFilterStoreTests {
    private let defaults = makeTestDefaults()
    private let logger = SpyLogger()

    private static let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var store: UserDefaultsEventFilterStore {
        UserDefaultsEventFilterStore(defaults: defaults, logger: logger, now: { Self.now })
    }

    private static func makeFilter() -> EventFilter {
        var filter = EventFilter()
        filter.toggle(.tennis)
        filter.toggle(.football)
        filter.maxDistanceMeters = 25_000
        filter.minAttendees = 5
        filter.toggle(TimeOfDay.evening)
        filter.skillLevel = .intermediate
        filter.openSpotsOnly = true
        return filter
    }

    @Test func nothingStoredReadsAsNoneAndLogsTheMiss() {
        #expect(store.load() == nil)
        #expect(logger.count(in: .cache, at: .debug) == 1)
        #expect(logger.hasLine(in: .cache, at: .debug, mentioning: "defaults"))
    }

    /// A filter kept by a build from before the parts of the day: no `timesOfDay` key, a `maxPrice` the
    /// rework dropped. It reads with none chosen instead of being discarded, so the kept choices survive the update.
    @Test func aFilterFromBeforeTheTimesOfDayKeyStillReads() throws {
        let legacy = """
        {"types":["padel"],"maxDistanceMeters":10000,"skillLevel":"beginner","openSpotsOnly":true,"maxPrice":12}
        """
        defaults.set(Data(legacy.utf8), forKey: AppConfig.Storage.Keys.eventFilter)

        let loaded = try #require(store.load())

        var expected = EventFilter()
        expected.toggle(.padel)
        expected.maxDistanceMeters = 10_000
        expected.skillLevel = .beginner
        expected.openSpotsOnly = true
        #expect(loaded == expected, "the kept types, radius, level and open-spots choice survive")
        #expect(loaded.timesOfDay.isEmpty)
    }

    /// Every criterion comes back, the days included while their last one has not passed. The save and the hit are
    /// logged with whether the filter narrows anything, never with its criteria.
    @Test func aSavedFilterComesBackWithItsDays() throws {
        var filter = Self.makeFilter()
        filter.dateWindow = .days(from: Self.now, to: Self.now.addingTimeInterval(3 * 86_400))

        store.save(filter)

        #expect(store.load() == filter)
        #expect(UserDefaultsEventFilterStore(defaults: defaults, logger: logger, now: { Self.now }).load() == filter,
                "it is in the defaults")
        #expect(logger.hasLine(in: .cache, at: .debug, mentioning: "stored", "active: true"))
        #expect(logger.count(in: .cache, at: .info) == 2, "both loads are logged")
        #expect(logger.count(in: .cache, at: .info, mentioning: "restored", "active: true") == 2)
        #expect(!logger.messages(in: .cache).contains { $0.contains("tennis") || $0.contains("25") })
    }

    /// Days that have all passed would hide every game, so they are left behind; the rest of the filter comes back.
    @Test func daysThatHavePassedAreNotRestored() {
        var filter = Self.makeFilter()
        filter.dateWindow = .days(from: Self.now, to: Self.now.addingTimeInterval(86_400))
        store.save(filter)

        let afterwards = UserDefaultsEventFilterStore(defaults: defaults,
                                                      logger: logger,
                                                      now: { Self.now.addingTimeInterval(5 * 86_400) })

        var expected = filter
        expected.dateWindow = nil
        #expect(afterwards.load() == expected)
    }

    /// The last of the chosen days still counts on that day itself.
    @Test func daysComeBackOnTheirLastDay() throws {
        var filter = EventFilter()
        let window = DateWindow.days(from: Self.now, to: Self.now.addingTimeInterval(86_400))
        filter.dateWindow = window
        store.save(filter)

        let onTheLastDay = UserDefaultsEventFilterStore(defaults: defaults, logger: logger, now: { window.end })
        let dayAfter = UserDefaultsEventFilterStore(defaults: defaults,
                                                    logger: logger,
                                                    now: { window.end.addingTimeInterval(1) })

        #expect(onTheLastDay.load()?.dateWindow == window)
        #expect(try #require(dayAfter.load()).dateWindow == nil)
    }

    /// "Anywhere" is a choice away from the default radius and must survive as one: `nil` stored is `nil` back.
    @Test func anywhereAndTheDefaultsRoundTrip() {
        store.save(.everything)
        #expect(store.load() == .everything)

        store.save(EventFilter())
        #expect(store.load() == EventFilter())
    }

    @Test func clearForgetsTheFilter() {
        store.save(Self.makeFilter())
        store.clear()
        #expect(store.load() == nil && defaults.data(forKey: AppConfig.Storage.Keys.eventFilter) == nil)
        #expect(logger.count(in: .cache, at: .info) == 1)
        #expect(logger.hasLine(in: .cache, at: .info, mentioning: "cleared"))
    }

    /// A filter kept by a newer build may name a type or a level this one does not know; the panel could neither show
    /// nor clear such a criterion, so it is left out and the rest of the filter comes back, without a warning.
    @Test func aStoredTypeOrLevelThisBuildDoesNotKnowIsLeftOut() throws {
        let stored = #"{"types":["quidditch","tennis"],"skillLevel":"pro","#
            + #""timesOfDay":["nightish","morning"],"openSpotsOnly":true}"#
        defaults.set(Data(stored.utf8), forKey: AppConfig.Storage.Keys.eventFilter)

        let filter = try #require(store.load())
        #expect(filter.types == [.tennis])
        #expect(filter.timesOfDay == [.morning], "a part of the day from a newer build is left out the same way")
        #expect(filter.skillLevel == nil && filter.openSpotsOnly)
        #expect(logger.messages(in: .cache, at: .warning).isEmpty)
    }

    /// A value a later build cannot read (a hand-edited plist, a stray shape) is a warning and the defaults, never a crash.
    @Test func anUnreadableValueReadsAsNoneWithAWarning() {
        defaults.set(Data("not json".utf8), forKey: AppConfig.Storage.Keys.eventFilter)

        #expect(store.load() == nil)
        #expect(logger.messages(in: .cache, at: .warning).count == 1)
    }

    /// The stored shape: sorted types, the key names the backend-independent model uses, no `null`s.
    @Test func thePersistedShapeSortsTypesAndOmitsAbsentCriteria() throws {
        let persisted = PersistedEventFilter(Self.makeFilter())
        #expect(persisted.types == [.football, .tennis])
        #expect(persisted.filter(now: Self.now) == Self.makeFilter())

        let json = try #require(try JSONSerialization.jsonObject(with: JSONEncoder().encode(PersistedEventFilter(.everything)))
                                as? [String: Any])
        #expect(Set(json.keys) == ["types", "timesOfDay", "openSpotsOnly"], "no days chosen, no keys for them")
    }
}
