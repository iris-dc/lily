import Foundation
import Testing
@testable import lily

/// How long the shared popup stays up by itself: as long as its words need. A short message keeps the delay it
/// always had; a long one, read in the language it is shown in, stays for its words at a reading pace, up to a
/// ceiling; a held popup has no delay at all.
@MainActor
struct ErrorPopupDelayTests {
    private let floor = AppConfig.ErrorPopup.autoDismissDelay
    private let ceiling = AppConfig.ErrorPopup.longestAutoDismissDelay

    private func presented(_ message: ErrorMessage) -> PresentedError {
        PresentedError(id: UUID(), error: .unknown, message: message)
    }

    /// A message of `count` words, the first of them its title.
    private func message(ofWords count: Int) -> ErrorMessage {
        ErrorMessage(title: "Title", body: Array(repeating: "word", count: count - 1).joined(separator: " "))
    }

    /// The popup's message for `error` as `language` shows it.
    private func message(for error: AppError, in language: AppLanguage) -> ErrorMessage {
        let context = AppLocale.Context(language: language, current: { Locale(identifier: "en_US") })
        return AppLocale.$scoped.withValue(context) { ErrorMessageMapper.message(for: error) }
    }

    @Test func aShortMessageKeepsTheConfiguredDelayExactly() {
        let center = ErrorCenter(logger: SpyLogger())
        center.report(AppError.network)
        let offline = center.current

        #expect(offline.flatMap(center.autoDismissDelay(for:)) == floor)
        #expect(floor == .seconds(4), "what every short popup has had")
        let held = Int(4 * AppConfig.ErrorPopup.readingWordsPerSecond)
        #expect(center.autoDismissDelay(for: presented(message(ofWords: held))) == floor, "\(held) words fit it")
        #expect(center.autoDismissDelay(for: presented(message(ofWords: 1))) == floor)
    }

    /// The first word more than the delay holds is the first that lengthens it.
    @Test func aMessageStaysLongerByItsWords() throws {
        let center = ErrorCenter(logger: SpyLogger())
        let held = Int(4 * AppConfig.ErrorPopup.readingWordsPerSecond)

        let longer = try #require(center.autoDismissDelay(for: presented(message(ofWords: held + 1))))
        let longest = try #require(center.autoDismissDelay(for: presented(message(ofWords: held + 9))))

        #expect(longer > floor && longest > longer && longest < ceiling)
        #expect(longest == .seconds(Double(held + 9) / AppConfig.ErrorPopup.readingWordsPerSecond))
    }

    /// The longest popup of the app, a new password that had no answer in time, ends on what to do next: read
    /// off its pictures in Russian and in Spanish, it needs eight seconds to be read to that sentence. Held in
    /// every language: the Polish is the shortest, 24 words, and stands at the eight seconds exactly, so one
    /// word cut from it would bring it under.
    @Test(arguments: AppLanguage.allCases)
    func theResetDeadlineMessageStaysLongEnoughToBeReadToItsEnd(language: AppLanguage) throws {
        let center = ErrorCenter(logger: SpyLogger())
        let message = message(for: .recovery(.resetUnanswered), in: language)

        let delay = try #require(center.autoDismissDelay(for: presented(message)))

        #expect(delay >= .seconds(8) && delay <= ceiling, "\(language.code): \(message.wordCount) words stay \(delay)")
        if language == .polish { #expect(message.wordCount == 24 && delay == .seconds(8)) }
    }

    @Test func theCeilingHoldsWhateverTheWords() {
        let center = ErrorCenter(logger: SpyLogger())

        #expect(center.autoDismissDelay(for: presented(message(ofWords: 200))) == ceiling)
        #expect(ceiling == .seconds(10))
    }

    /// Every message of the app, in every language, stays between the two.
    @Test(arguments: AppLanguage.allCases)
    func everyMessageStaysBetweenTheFloorAndTheCeiling(language: AppLanguage) throws {
        let center = ErrorCenter(logger: SpyLogger())
        for error in AppErrorCases.all {
            let delay = try #require(center.autoDismissDelay(for: presented(message(for: error, in: language))))
            #expect(delay >= floor && delay <= ceiling, "\(language.code), \(error)")
        }
    }

    /// `-hold-popups`: no message, however long, is given a delay.
    @Test func heldPopupsHaveNoDelay() {
        let center = ErrorCenter(logger: SpyLogger(), autoDismissDelay: nil)

        #expect(center.autoDismissDelay(for: presented(message(ofWords: 8))) == nil)
        #expect(center.autoDismissDelay(for: presented(message(ofWords: 200))) == nil)
    }

    /// A delay configured above the ceiling is the floor all the same: the ceiling bounds what words add.
    @Test func aLongerConfiguredDelayIsKept() {
        let center = ErrorCenter(logger: SpyLogger(), autoDismissDelay: .seconds(30))

        #expect(center.autoDismissDelay(for: presented(message(ofWords: 200))) == .seconds(30))
    }

    /// Words are what a reader reads: a mark standing alone between spaces, as French sets its question mark, is none.
    @Test func aMarkStandingAloneIsNoWord() {
        #expect(ErrorMessage(title: "Pas de code\u{00A0}?", body: "Vérifiez l’adresse — puis réessayez.").wordCount == 7)
        #expect(ErrorMessage(title: "", body: "").wordCount == 0)
    }
}
