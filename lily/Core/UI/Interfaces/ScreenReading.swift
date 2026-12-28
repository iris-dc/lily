import Foundation

/// What the app asks of the screen reader: whether one is reading the screen out, and to say something now.
protocol ScreenReading {
    var isRunning: Bool { get }
    /// Speaks `text` ahead of what is being read; nothing where no assistive technology listens.
    func announce(_ text: String)
}
