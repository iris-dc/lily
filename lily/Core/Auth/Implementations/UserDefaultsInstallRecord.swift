import Foundation

/// The install's note in `UserDefaults`, which go with the app when it is removed and come back with a restored
/// device. Read and written only while the device's protected data is available: before the first unlock after a
/// restart the defaults read as empty to a process the system started ahead of the user, and a note judged
/// missing then would end the session of an app that never left.
final class UserDefaultsInstallRecord: InstallRecord {
    private let defaults: UserDefaults
    private let isProtectedDataAvailable: () -> Bool
    private let logger: any Logging
    private let key = AppConfig.Storage.Keys.installHasRun

    init(defaults: UserDefaults, isProtectedDataAvailable: @escaping () -> Bool, logger: any Logging) {
        self.defaults = defaults
        self.isProtectedDataAvailable = isProtectedDataAvailable
        self.logger = logger
    }

    var isFirstRun: Bool {
        guard isProtectedDataAvailable() else {
            logger.info(.auth, "The install's note is not read: the device's protected data is not available yet")
            return false
        }
        return !defaults.bool(forKey: key)
    }

    func noteRun() {
        guard isProtectedDataAvailable(), !defaults.bool(forKey: key) else { return }
        defaults.set(true, forKey: key)
        logger.info(.auth, "First run of this install noted")
    }
}
