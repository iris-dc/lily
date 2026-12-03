import SwiftUI

/// A message's words with the web addresses in them made tappable: every `http` and `https` address the system's
/// detector finds becomes an underlined link run, and the rest stays the text as typed (no markdown is read). A link
/// is made only where the host it opens is spelled out in the words: an address whose host the system rewrites (a
/// name in another script, which opens as `xn--…`) stays plain text, so a link never leads anywhere the bubble does
/// not show. Other schemes (mail, phone, an app's own) stay plain too. A transcript redraws its rows often, so each
/// text is read once and kept, until the session ends (`forget()`, with the room cache).
nonisolated final class MessageLinks: @unchecked Sendable {
    /// The one the bubbles read; a test makes its own.
    static let shared = MessageLinks()

    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
    /// `NSCache` is safe to use from any thread, which is what makes the class sendable.
    private let cache = NSCache<NSString, Entry>()

    private final class Entry {
        let text: AttributedString
        init(_ text: AttributedString) { self.text = text }
    }

    init(limit: Int = AppConfig.Chat.linkedTextCacheSize) {
        cache.countLimit = limit
    }

    /// `text` with its links marked.
    func attributed(_ text: String) -> AttributedString {
        let key = text as NSString
        if let entry = cache.object(forKey: key) { return entry.text }
        let marked = Self.mark(text)
        cache.setObject(Entry(marked), forKey: key)
        return marked
    }

    /// Whether `text` is kept, so the next read costs nothing.
    func holds(_ text: String) -> Bool {
        cache.object(forKey: text as NSString) != nil
    }

    /// Drops every text kept: the words of one account's chats do not outlive its session.
    func forget() {
        cache.removeAllObjects()
    }

    private static func mark(_ text: String) -> AttributedString {
        var marked = AttributedString(text)
        for match in matches(in: text) {
            guard let range = Range(match.range, in: marked) else { continue }
            marked[range].link = match.url
            marked[range].underlineStyle = Text.LineStyle.single
        }
        return marked
    }

    private static func matches(in text: String) -> [(range: Range<String.Index>, url: URL)] {
        guard let detector, !text.isEmpty else { return [] }
        let whole = NSRange(text.startIndex..., in: text)
        return detector.matches(in: text, range: whole).compactMap { match in
            guard let url = match.url, let range = Range(match.range, in: text),
                  opensWhatItShows(url, shown: text[range]) else { return nil }
            return (range, url)
        }
    }

    /// A web address whose host, as the system will open it, stands in the words themselves.
    private static func opensWhatItShows(_ url: URL, shown: Substring) -> Bool {
        guard let scheme = url.scheme?.lowercased(), AppConfig.Chat.linkSchemes.contains(scheme),
              let host = url.host()?.lowercased(), !host.isEmpty else { return false }
        let words = shown.lowercased()
        let prefix = "\(scheme)://"
        return (words.hasPrefix(prefix) ? words.dropFirst(prefix.count) : Substring(words)).hasPrefix(host)
    }
}
