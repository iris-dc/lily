import Foundation

/// How long the shared error popup stays up by itself, beyond `autoDismissDelay` (in `AppConfig.swift`, which
/// holds a short message): a longer message stays as long as its words take to read, up to a ceiling.
nonisolated extension AppConfig.ErrorPopup {
    /// The words a second a message is given: an unhurried reader's pace, since the popup slides in at the top
    /// while the eyes are on the control that raised it. `autoDismissDelay` holds twelve words at it.
    static let readingWordsPerSecond: Double = 3
    /// The longest a popup stays up by itself, whatever its words.
    static let longestAutoDismissDelay: Duration = .seconds(10)
}
