import Foundation
import Testing
@testable import lily

/// The unit run's one demand on the device it runs on: the hosted process reads its copy in the language the system
/// picks for the app, and the copy suites compare against English text. `ci.sh` names the language for the run; a run
/// started another way on a simulator in another language fails here, by name, beside the copy suites it also fails.
struct UnitRunLanguageTests {
    @Test func theHostReadsItsCopyInEnglish() {
        let preferred = Bundle.main.preferredLocalizations.joined(separator: ", ")
        #expect(AppLanguage.systemChoice() == .english,
                """
                the unit tests compare against English copy and this host prefers [\(preferred)]: run them through \
                ./scripts/ci.sh unit (it passes -testLanguage en) or on a simulator whose language is English
                """)
    }
}
