import Foundation

/// Identifiers of the card that says what became of a pack of sessions in a conversation; the UI tests mirror the
/// literal by hand (the test target cannot import the app).
nonisolated extension AccessibilityIdentifiers {
    static func packUpdateCard(_ messageID: String) -> String {
        "pack-update-\(messageID)"
    }
}
