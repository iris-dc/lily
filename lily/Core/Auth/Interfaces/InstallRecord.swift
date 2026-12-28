import Foundation

/// Whether this install of the app has run before, kept where removing the app takes it away (the app's own
/// defaults), unlike the keychain, where the pool's session outlives the app. It tells a fresh install, which
/// must start signed out whatever the keychain holds, from an update or a restored device, which keep theirs.
protocol InstallRecord {
    /// True when the device can be read and holds no note of an earlier run of this install. False whenever
    /// that cannot be told: a device not unlocked since it started reads as empty, and an empty answer then
    /// says nothing about the install.
    var isFirstRun: Bool { get }
    /// Notes that this install has run. Nothing is written while the device cannot be read.
    func noteRun()
}
