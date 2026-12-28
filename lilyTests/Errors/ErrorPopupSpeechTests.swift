import Foundation
import Testing
@testable import lily

/// The shared popup and a screen reader: every error is said as it is reported, since nothing moves the
/// reader's focus to the popup, and while a reader runs the popup stays until it is dismissed.
@MainActor
struct ErrorPopupSpeechTests {
    @MainActor
    private final class SpyScreenReader: ScreenReading {
        var isRunning = false
        private(set) var said: [String] = []

        func announce(_ text: String) { said.append(text) }
    }

    private let reader = SpyScreenReader()
    private let center: ErrorCenter

    init() {
        center = ErrorCenter(logger: SpyLogger(), screenReader: reader)
    }

    @Test func aReportIsAnnouncedOnce() {
        center.report(AppError.network)

        let message = ErrorMessageMapper.message(for: .network)
        #expect(reader.said == ["\(message.title). \(message.body)"], "the title, a pause, the body")
        #expect(center.speaksErrors)
    }

    @Test func aDismissedPopupIsNotAnnouncedAgainAndTheNextReportIs() {
        center.report(AppError.network)
        center.dismiss()
        #expect(reader.said.count == 1)

        center.report(AppError.network)
        #expect(reader.said.count == 2, "the same error reported again is said again")
    }

    @Test func aPopupStaysWhileAScreenReaderRuns() throws {
        center.report(AppError.network)
        let presented = try #require(center.current)
        #expect(center.autoDismissDelay(for: presented) == AppConfig.ErrorPopup.autoDismissDelay, "nobody listens: it fades")

        reader.isRunning = true
        #expect(center.autoDismissDelay(for: presented) == nil, "held until it is dismissed")
    }

    @Test func aCentreWithoutAReaderSaysNothingAndFadesAsBefore() throws {
        let plain = ErrorCenter(logger: SpyLogger())
        plain.report(AppError.network)

        #expect(!plain.speaksErrors)
        #expect(plain.autoDismissDelay(for: try #require(plain.current)) == AppConfig.ErrorPopup.autoDismissDelay)
    }

    @Test(arguments: [[String](), [AppConfig.LaunchArguments.holdPopups]])
    func theRootsCentreSpeaksToTheScreenReader(arguments: [String]) {
        #expect(AppDependencies.makeErrorCenter(arguments: arguments, logger: SpyLogger()).speaksErrors)
    }
}
