import Foundation

/// The text a coach sends with an approval, as the sheet's field holds it: one generated first line, which
/// greets the person by their first name and names the day, the time and the venue, where the session has one,
/// then the coach's usual text when one is stored. What is sent is the field's text, trimmed. What would be kept as the usual text never
/// holds the line for this person: it is what follows the generated line while the text starts with it; the
/// stored usual text while the text still ends with it, whatever stands before; and what follows the first line
/// while that line still says whom or when as the generated one did. Only a text with none of that is the
/// coach's own from its first word, and kept whole.
nonisolated struct ApproveInvitation: Equatable, Sendable {
    /// The generated first line.
    let greeting: String
    /// What the generated line says of this person and this session alone: their first name, the day and the
    /// time. A first line that still holds one of them was written for them, however it was reworded.
    let particulars: [String]
    /// The usual text the coach has stored; `nil` without one.
    let usualText: String?
    /// What the field holds.
    var text: String

    init(greeting: String, particulars: [String], usualText: String?) {
        let usual = usualText.nonBlankTrimmed
        self.greeting = greeting
        self.particulars = particulars.compactMap(\.nonBlankTrimmed)
        self.usualText = usual
        text = Self.opening(greeting, then: usual)
    }

    /// The message as it is sent; `nil` when nothing but whitespace is left.
    var message: String? { text.nonBlankTrimmed }
    /// Judged in code points, as the backend counts the message.
    var isTooLong: Bool { !Self.fits(message) }
    /// "Approve and send" needs something to send that the backend takes.
    var canSend: Bool { message != nil && !isTooLong }

    /// What the coach wrote beyond the line for this person; `nil` when that is nothing.
    var usualPart: String? {
        let written = text.trimmed
        if let generated = written.range(of: greeting, options: .anchored) {
            return String(written[generated.upperBound...]).nonBlankTrimmed
        }
        if let usualText, written.hasSuffix(usualText) { return usualText }
        let lines = written.split(maxSplits: 1, omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        guard let first = lines.first, saysWhomOrWhen(first) else { return written.nonBlankTrimmed }
        return lines.dropFirst().first.map(String.init).nonBlankTrimmed
    }

    /// Whether the switch is worth offering: the usual part is not what is stored, and with it kept the next
    /// invitation would still open within the limit, this greeting standing for the next one's. A stored text
    /// the coach left nothing of is offered for removal.
    var offersSavingUsual: Bool {
        guard usualPart != usualText else { return false }
        return usualPart.map { Self.fits(Self.opening(greeting, then: $0)) } ?? true
    }

    /// The switch would remove the stored usual text, where it otherwise keeps a new one.
    var removesUsual: Bool { usualText != nil && usualPart == nil }

    /// Whether a line is still the one written for this person, however reworded: a nickname in place of the
    /// name leaves the day and the time.
    private func saysWhomOrWhen(_ line: Substring) -> Bool {
        particulars.contains { line.range(of: $0, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// What a sheet opens on: the generated line, then the usual text on a line of its own.
    private static func opening(_ greeting: String, then usual: String?) -> String {
        [greeting, usual].compactMap { $0 }.joined(separator: AppBranding.Coaches.ApproveInvite.lineBreak)
    }

    private static func fits(_ text: String?) -> Bool {
        (text?.codePointCount ?? 0) <= AppConfig.Coaches.invitationLimit
    }
}

nonisolated extension ApproveInvitation {
    /// The invitation the sheet opens with for `booking`: the greeting as `format` words the day and the time
    /// (the app's language, the coach's clock), then `usualText`.
    init(booking: Booking, usualText: String?, format: SessionTimeFormat) {
        typealias Copy = AppBranding.Coaches.ApproveInvite
        let name = booking.bookerFirstName
        let day = format.spelledDay(booking.startsAt)
        let time = format.time(booking.startsAt)
        self.init(greeting: Copy.greeting(name: name, day: day, time: time, place: booking.venueName),
                  particulars: [name, day, time],
                  usualText: usualText)
    }
}

nonisolated extension Booking {
    /// How an invitation greets the person who booked: by the first word of their name, since an account has one
    /// display name and no first name of its own.
    var bookerFirstName: String {
        shownBookerName.split(whereSeparator: \.isWhitespace).first.map(String.init) ?? shownBookerName
    }
}

nonisolated extension SessionTimeFormat {
    /// "Saturday 12 December": a day as a line written to a person names it. A request may be weeks ahead, so the
    /// weekday never stands without its date.
    func spelledDay(_ date: Date) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
        return date.formatted(style.weekday(.wide).day().month(.wide))
    }
}
