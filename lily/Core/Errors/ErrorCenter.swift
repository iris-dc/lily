import Foundation
import Observation

/// An error currently shown in the shared popup. `id` changes per report so identical errors re-animate.
struct PresentedError: Identifiable, Equatable {
    let id: UUID
    let error: AppError
    let message: ErrorMessage
}

/// Single funnel for user-facing errors. The shared `ErrorPopup` observes `current`; a screen reader is told
/// each one as it is reported, since nothing on the screen moves its focus to the popup.
@Observable
final class ErrorCenter {
    private(set) var current: PresentedError?
    /// Popup mounts currently on screen, in presentation order. Only the last one draws, so an error raised while a
    /// sheet is up shows once above the sheet instead of twice (again, dimmed, on the root behind it).
    private(set) var presenters: [UUID] = []
    /// The least a popup stays before it dismisses itself; `nil` keeps it up until the user dismisses it
    /// (`-hold-popups`). How long one message stays is `autoDismissDelay(for:)`.
    let autoDismissDelay: Duration?
    private let logger: any Logging
    private let screenReader: (any ScreenReading)?

    /// Whether each error is told to a screen reader, as the root's centre does.
    var speaksErrors: Bool { screenReader != nil }

    init(logger: any Logging,
         autoDismissDelay: Duration? = AppConfig.ErrorPopup.autoDismissDelay,
         screenReader: (any ScreenReading)? = nil) {
        self.logger = logger
        self.autoDismissDelay = autoDismissDelay
        self.screenReader = screenReader
    }

    /// Every presented error leaves an info line under `.ui`: the fault itself is logged where it happened, at its own
    /// level, so this line records only what the user was shown.
    func report(_ error: AppError) {
        logger.info(.ui, "Presenting error: \(error)")
        let message = ErrorMessageMapper.message(for: error)
        current = PresentedError(id: UUID(), error: error, message: message)
        screenReader?.announce(message.spoken)
    }

    func report(_ error: any Error) {
        report(AppError.wrapping(error))
    }

    /// How long `presented` stays up before it dismisses itself, `nil` while popups are held: the configured
    /// delay, which a short message fits, and for a longer one the time its words take at a reading pace, up to
    /// a ceiling. The words are those shown, in the language they are shown in. While a screen reader runs a
    /// popup is held too: it was said, and stays to be found and read again until it is dismissed.
    func autoDismissDelay(for presented: PresentedError) -> Duration? {
        guard let autoDismissDelay, screenReader?.isRunning != true else { return nil }
        let reading = Duration.seconds(Double(presented.message.wordCount) / AppConfig.ErrorPopup.readingWordsPerSecond)
        return max(autoDismissDelay, min(reading, AppConfig.ErrorPopup.longestAutoDismissDelay))
    }

    func dismiss(_ id: PresentedError.ID? = nil) {
        guard id == nil || current?.id == id else { return }
        current = nil
    }

    /// A popup mount came on screen (root view or sheet root); it becomes the one that draws.
    func beginPresenting(_ presenter: UUID) {
        endPresenting(presenter)
        presenters.append(presenter)
    }

    func endPresenting(_ presenter: UUID) {
        presenters.removeAll { $0 == presenter }
    }

    func isTopPresenter(_ presenter: UUID) -> Bool {
        presenters.last == presenter
    }
}
