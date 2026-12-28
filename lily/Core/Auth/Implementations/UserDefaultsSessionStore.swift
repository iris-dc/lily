import Foundation

final class UserDefaultsSessionStore: SessionStore {
    private let defaults: UserDefaults
    private let logger: any Logging
    private let key = AppConfig.Storage.Keys.storedSession
    private let owedKey = AppConfig.Storage.Keys.owedSignOuts
    private let sweepsKey = AppConfig.Storage.Keys.owedDeviceSweeps
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init(defaults: UserDefaults = .standard, logger: any Logging) {
        self.defaults = defaults
        self.logger = logger
    }

    func load() -> StoredSession? {
        guard let data = defaults.data(forKey: key) else {
            logger.debug(.cache, "Session cache miss")
            return nil
        }
        do {
            let session = try decoder.decode(StoredSession.self, from: data)
            logger.debug(.cache, "Session cache hit")
            return session
        } catch {
            logger.warning(.cache, "Stored session unreadable, discarding: \(error)")
            defaults.removeObject(forKey: key)
            return nil
        }
    }

    func save(_ session: StoredSession) {
        do {
            let data = try encoder.encode(session)
            defaults.set(data, forKey: key)
        } catch {
            logger.error(.cache, "Storing session failed: \(error)")
        }
    }

    func clear() {
        defaults.removeObject(forKey: key)
        logger.debug(.cache, "Session cache invalidated")
    }

    func loadOwedSignOuts() -> [String: Date] {
        loadDates(forKey: owedKey, named: "owed sign-outs")
    }

    func saveOwedSignOuts(_ owed: [String: Date]) {
        saveDates(owed, forKey: owedKey, named: "owed sign-outs")
    }

    func loadOwedDeviceSweeps() -> [String: Date] {
        loadDates(forKey: sweepsKey, named: "owed device sweeps")
    }

    func saveOwedDeviceSweeps(_ owed: [String: Date]) {
        saveDates(owed, forKey: sweepsKey, named: "owed device sweeps")
    }

    private func loadDates(forKey key: String, named what: String) -> [String: Date] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        do {
            return try decoder.decode([String: Date].self, from: data)
        } catch {
            logger.warning(.cache, "Stored \(what) unreadable, discarding: \(error)")
            defaults.removeObject(forKey: key)
            return [:]
        }
    }

    private func saveDates(_ dates: [String: Date], forKey key: String, named what: String) {
        guard !dates.isEmpty else {
            defaults.removeObject(forKey: key)
            return
        }
        do {
            defaults.set(try encoder.encode(dates), forKey: key)
        } catch {
            logger.error(.cache, "Storing \(what) failed: \(error)")
        }
    }
}
