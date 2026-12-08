import Foundation

/// Find's filter in `UserDefaults`, under `AppConfig.Storage.Keys.coachFilter`, as `PersistedCoachFilter` JSON. A
/// stored value that no longer decodes reads as none, so the defaults apply. Hit, miss, save and clear are logged
/// under `.cache`; the criteria themselves never are.
final class UserDefaultsCoachFilterStore: CoachFilterStore {
    private let defaults: UserDefaults
    private let logger: any Logging
    private let key = AppConfig.Storage.Keys.coachFilter

    init(defaults: UserDefaults = .standard, logger: any Logging) {
        self.defaults = defaults
        self.logger = logger
    }

    func load() -> CoachFilter? {
        guard let data = defaults.data(forKey: key) else {
            logger.debug(.cache, "No stored coach filter; using the defaults")
            return nil
        }
        do {
            let filter = try JSONDecoder().decode(PersistedCoachFilter.self, from: data).filter
            logger.info(.cache, "Coach filter restored; active: \(filter.isActive)")
            return filter
        } catch {
            logger.warning(.cache, "Stored coach filter could not be read; using the defaults: \(error)")
            return nil
        }
    }

    func save(_ filter: CoachFilter) {
        do {
            defaults.set(try JSONEncoder().encode(PersistedCoachFilter(filter)), forKey: key)
            logger.debug(.cache, "Coach filter stored; active: \(filter.isActive)")
        } catch {
            logger.warning(.cache, "Coach filter could not be stored: \(error)")
        }
    }

    func clear() {
        defaults.removeObject(forKey: key)
        logger.info(.cache, "Stored coach filter cleared")
    }
}
