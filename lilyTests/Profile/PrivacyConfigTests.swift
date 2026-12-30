import Foundation
import Testing
@testable import lily

/// The in-app privacy policy's copy: the sections mirror the served page's shape, and every key resolves in all seven
/// languages (a missing catalog entry would silently show English). The page's date line and self-referencing footer
/// stay on the page alone. Like the other copy suites, it reads the keys through
/// `AppBranding` on the English test host.
struct PrivacyConfigTests {
    private typealias Privacy = AppBranding.Privacy

    @Test func theSectionsMirrorTheServedPage() {
        let sections = Privacy.sections
        #expect(sections.count == 7)
        #expect(sections.flatMap(\.paragraphs).count == 20)
        #expect(sections.flatMap(\.paragraphs).compactMap(\.lead).count == 11, "the storage section's bold leads")
        let texts = Self.copyTexts
        #expect(Set(texts).count == texts.count, "every key reads its own text")
        for text in texts {
            #expect(!text.isEmpty)
        }
    }

    /// English is the key itself; every other language's compiled table must carry every key. Membership, not a
    /// lookup: a lookup cannot tell a legitimately identical value ("Feedback." stays "Feedback." in Portuguese)
    /// from a missing entry falling back to English.
    @Test func everyKeyResolvesInEveryLanguage() throws {
        let keys = Self.copyTexts
        for language in AppLanguage.allCases where language != .english {
            let folder = try #require(Bundle.main.path(forResource: language.code, ofType: "lproj"),
                                      "\(language.code) folder")
            let path = (folder as NSString).appendingPathComponent("Localizable.strings")
            let table = try #require(NSDictionary(contentsOfFile: path) as? [String: String],
                                     "\(language.code) table")
            for key in keys {
                #expect(table[key]?.isEmpty == false, "\(language.code) lacks \(key.prefix(60))")
            }
        }
    }

    /// What the app sends beyond the obvious is said where a reader looks for it: the place lookups and their
    /// area, what a device's registration carries, the load balancer's request log, coaching and Premium, and
    /// what an account's deletion does to the last two.
    @Test func thePolicyNamesWhatTheAppSends() throws {
        let storage = Privacy.storage.paragraphs
        let leads = storage.compactMap(\.lead)
        #expect(leads.contains("Coaching.") && leads.contains("Premium."))
        let devices = try #require(storage.first(where: { $0.lead == "Your devices." })).body
        #expect(devices.contains("development or a production build") && devices.contains("switched off"))
        #expect(devices.contains("90 days"))
        let logs = try #require(storage.first(where: { $0.lead == "Technical logs." })).body
        #expect(logs.contains("load balancer") && logs.contains("30 days") && logs.contains("search"))
        #expect(logs.contains("your device's push token when the app unregisters it"), "as the served page says")
        let sharing = try #require(Privacy.sharing.paragraphs.first).body
        #expect(sharing.contains("around your position") && sharing.contains("sent as coordinates"))
        let premium = try #require(storage.first(where: { $0.lead == "Premium." })).body
        #expect(premium.contains("gives Apple your account identifier") && premium.contains("payment details"))
        let last = try #require(Privacy.deletion.paragraphs.last).body
        #expect(Privacy.deletion.paragraphs.count == 4)
        #expect(last.contains("does not cancel the subscription") && last.contains("coach page is deleted"))
    }

    /// Who reads a chat is said in the served page's words: a moderator, for one of three reasons, each read on
    /// the audit log, and no moderator removes a message.
    @Test func thePolicySaysWhenAModeratorReadsAChat() throws {
        let moderation = try #require(Privacy.storage.paragraphs.first(where: { $0.lead == "Moderation." })).body
        #expect(moderation.contains("""
            A chat message cannot be reported, so no report holds a copy of one. A moderator can read the \
            messages and files of a chat when that is needed to keep the service safe, to help with a problem \
            you ask us about, or to meet a legal duty. Each such read is recorded in the audit log with the \
            moderator and the reason. No moderator removes a chat message.
            """))
        #expect(moderation.contains("never message text"), "the audit log still holds no message's words")
    }

    /// Every key the screen shows, in English (the keys themselves): each section's texts.
    private static var copyTexts: [String] {
        Privacy.sections.flatMap { section in
            [section.title] + section.paragraphs.flatMap { [$0.lead, $0.body].compactMap { $0 } }
        }
    }
}
