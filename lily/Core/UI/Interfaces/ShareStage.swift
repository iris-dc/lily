import Foundation

/// What the system's share sheet goes up on: the app's windows, or a test's stage.
protocol ShareStage {
    /// Puts the sheet with `link` up over whatever the app shows, once every presentation still on its way in or
    /// out has ended, and tells `done` once, at the end, whether the system has it up.
    func present(_ link: URL, from anchor: ShareAnchor, done: @escaping (Bool) -> Void)
}
