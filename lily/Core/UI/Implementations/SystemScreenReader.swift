import SwiftUI
import UIKit

/// `ScreenReading` over VoiceOver.
final class SystemScreenReader: ScreenReading {
    var isRunning: Bool { UIAccessibility.isVoiceOverRunning }

    /// High priority: what the reader was saying (the button just pressed, the field again) does not cut it off.
    func announce(_ text: String) {
        var words = AttributedString(text)
        words.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(words).post()
    }
}
