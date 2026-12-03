import Foundation
import Testing
@testable import lily

struct MessageLinksTests {
    private let reader = MessageLinks()

    private func links(in text: String) -> [URL] {
        reader.attributed(text).runs.compactMap(\.link)
    }

    private func linkedText(in text: String) -> [String] {
        let marked = reader.attributed(text)
        return marked.runs.filter { $0.link != nil }.map { String(marked[$0.range].characters) }
    }

    @Test func aWebAddressBecomesALinkAndTheWordsStayAsTyped() {
        let text = "Pitch map: https://example.com/pitch?id=7 see you there"
        #expect(String(reader.attributed(text).characters) == text)
        #expect(links(in: text) == [URL(string: "https://example.com/pitch?id=7")])
        #expect(linkedText(in: text) == ["https://example.com/pitch?id=7"])
    }

    @Test func everyAddressInAMessageLinks() {
        let text = "http://a.example and https://b.example/x"
        #expect(links(in: text) == [URL(string: "http://a.example"), URL(string: "https://b.example/x")])
    }

    @Test func aBareDomainLinksToTheWeb() {
        #expect(links(in: "book at www.example.com today").map(\.scheme) == ["http"])
    }

    /// A chat opens the web alone: a tap never dials, mails or hands the address to another app.
    @Test(arguments: ["write to someone@example.com", "call tel:+491234567", "open myapp://settings", "sms:+491234567"])
    func otherSchemesStayPlainText(text: String) {
        #expect(links(in: text).isEmpty)
        #expect(String(reader.attributed(text).characters) == text)
    }

    /// Markdown is never read, so a link always shows the address it leads to.
    @Test func markdownIsNotRead() {
        let text = "[free tickets](https://evil.example)"
        #expect(String(reader.attributed(text).characters) == text)
        #expect(linkedText(in: text) == ["https://evil.example"])
    }

    @Test func plainWordsCarryNoLink() {
        #expect(links(in: "See you at 18:30, bring a ball.").isEmpty)
        #expect(links(in: "").isEmpty)
    }

    @Test func theAppsInviteLinkKeepsItsToken() throws {
        let url = try #require(GroupChatInviteLink.url(carrying: "abcdefghijklmnopqrstuv"))
        let found = try #require(links(in: "Join us: \(url.absoluteString)").first)
        #expect(GroupChatInviteLink(url: found)?.token == "abcdefghijklmnopqrstuv")
    }

    /// A name in another script opens as `xn--…`, which the words do not show: no link, so a look-alike of a known
    /// name is never one tap away.
    @Test(arguments: ["https://\u{0430}pple.com/login", "see \u{0430}pple.com now"])
    func anAddressThatOpensElsewhereThanItReadsStaysPlainText(text: String) {
        #expect(links(in: text).isEmpty)
        #expect(String(reader.attributed(text).characters) == text)
    }

    /// The host must be where a host stands, not somewhere down the path.
    @Test func aHostSpelledInThePathDoesNotMakeALink() {
        #expect(links(in: "https://\u{0430}pple.com/xn--pple-43d.com").isEmpty)
    }

    @Test func theSchemeAndHostMayBeTypedInCapitals() {
        #expect(links(in: "HTTPS://Example.COM/a").count == 1)
    }

    @Test func wordsAroundAnEmojiKeepTheirLinkInPlace() {
        #expect(linkedText(in: "👨‍👩‍👧 مرحبا https://example.com/x 🎾") == ["https://example.com/x"])
    }

    @Test func aTextIsKeptOnceReadAndForgottenWithTheSession() {
        let text = "kept https://example.com/kept"
        #expect(!reader.holds(text))
        let first = reader.attributed(text)
        #expect(reader.holds(text))
        #expect(reader.attributed(text) == first)
        reader.forget()
        #expect(!reader.holds(text))
    }

    @Test func noMoreTextsAreKeptThanTheLimit() {
        let small = MessageLinks(limit: 1)
        _ = small.attributed("one")
        _ = small.attributed("two")
        #expect(!(small.holds("one") && small.holds("two")))
    }
}
