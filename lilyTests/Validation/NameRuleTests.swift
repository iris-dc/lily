import Foundation
import Testing
@testable import lily

/// A typed text as the backend stores it, and a typed name as the backend judges one: trimmed of what shows
/// nothing, never holding what breaks its line, and no name at all when it shows nothing. The rules scalar by
/// scalar are compared with the backend's own in `TextRulesOracleTests`; these are the texts people meet.
struct NameRuleTests {
    private static let zeroWidthSpace = "\u{200B}"
    private static let byteOrderMark = "\u{FEFF}"
    private static let noBreakSpace = "\u{00A0}"
    private static let hangulFiller = "\u{3164}"
    private static let rightToLeftOverride = "\u{202E}"

    @Test func trimmedDropsWhatShowsNothingAtBothEndsAndNothingInside() {
        let padding = Self.zeroWidthSpace + Self.noBreakSpace + "\t" + Self.byteOrderMark + Self.hangulFiller
        #expect((padding + "Marta" + padding).trimmed == "Marta")
        #expect(("Sunset" + Self.zeroWidthSpace + "Park").trimmed == "Sunset" + Self.zeroWidthSpace + "Park")
        #expect((padding + padding).trimmed.isEmpty && padding.nonBlankTrimmed == nil)
        #expect("\u{200E}שלום\u{200F}".trimmed == "שלום", "a direction mark at an end is padding")
    }

    /// A family emoji is four signs held by joiners, and a heart is a sign with a variation selector: both stay
    /// whole wherever they stand, since neither a joiner inside a text nor a selector is padding.
    @Test func trimmedKeepsEmojiWhole() {
        let family = "👨\u{200D}👩\u{200D}👧"
        let heart = "\u{2764}\u{FE0F}"
        #expect((" " + family + " ").trimmed == family)
        #expect((heart + " Padel " + heart).trimmed == heart + " Padel " + heart)
        let scotland = "🏴\u{E0067}\u{E0062}\u{E0073}\u{E0063}\u{E0074}\u{E007F}"
        #expect(scotland.trimmed.unicodeScalars.count == 7, "a flag's tags stay")
    }

    @Test func aTextThatNeedsNoTrimmingIsAnsweredAsItIs() {
        #expect("Kreuzberg Kickers".trimmed == "Kreuzberg Kickers")
        #expect("".trimmed.isEmpty && "é".trimmed == "é")
    }

    @Test(arguments: ["", " ", "\u{200B}\u{200B}", "\u{0301}\u{0301}", "\u{FE0F}", "\u{2800}\u{2800}", "\u{3164}",
                      "\u{E0061}", " \u{034F}\t", "\u{20DD}"])
    func aNameOfNothingToSeeIsNoName(text: String) {
        #expect(text.showsNothing && text.asName.isEmpty && text.nonBlankName == nil)
    }

    @Test(arguments: ["a", "Ω", "🏓", "e\u{0301}", "\u{2764}\u{FE0F}", "•", "1"])
    func aNameThatShowsSomethingIsKept(text: String) {
        #expect(!text.showsNothing && text.asName == text)
    }

    /// None of these can be seen in a field, so none can be asked to be taken out: the name goes without them.
    @Test func whatBreaksANamesLineIsDroppedFromIt() {
        #expect("Team\tA".asName == "TeamA")
        #expect("Line one\nLine two".asName == "Line oneLine two")
        #expect((Self.rightToLeftOverride + "Marta").asName == "Marta")
        #expect("Mar\u{2028}ta\u{2029}".asName == "Marta")
        #expect("\u{2066}Noor\u{2069}".asName == "Noor")
        #expect("Team\tA".breaksItsLine && !"Team A".breaksItsLine)
    }

    /// What stays inside a name: a zero-width space, a joiner, a selector, a direction mark.
    @Test func whatMayStandInsideANameStays() {
        let name = "Sun" + Self.zeroWidthSpace + "set \u{200E}👨\u{200D}👩\u{200D}👧 \u{2764}\u{FE0F}"
        #expect(name.asName == name && !name.breaksItsLine)
    }

    // MARK: The drafts read their names through it

    @Test func aDisplayNameThatShowsNothingIsMissingAndItsLengthIsTheKeptForms() {
        #expect(DisplayNameDraft(text: Self.zeroWidthSpace + "\u{FE0F}").issues == [.nameMissing])
        let limit = AppConfig.DisplayName.length.upperBound
        let draft = DisplayNameDraft(text: Self.byteOrderMark + String(repeating: "a", count: limit) + Self.rightToLeftOverride)
        #expect(draft.issues.isEmpty && draft.trimmedText.codePointCount == limit)
    }

    @Test func aTeamOrAPlayerNamedByNothingToSeeIsTooShort() {
        #expect(TeamNameIssue.issue(in: "\u{0301}\u{0301}\u{0301}") == .tooShort)
        #expect(TeamNameIssue.issue(in: Self.hangulFiller + Self.hangulFiller) == .tooShort)
        #expect(TeamNameIssue.issue(in: "Net\tRunners") == nil)
    }

    @Test func aGamesTitleAndPlaceAreReadAsNames() {
        var draft = EventDraft.fixture()
        draft.title = "\u{2800}\u{2800}\u{2800}"
        #expect(draft.trimmedTitle.isEmpty && draft.issues(now: .now).contains(.titleMissing))
        draft.title = "Thursday\nfive-a-side"
        draft.locationName = Self.rightToLeftOverride + "Test Park"
        #expect(draft.trimmedTitle == "Thursdayfive-a-side" && draft.trimmedLocationName == "Test Park")
    }

    @Test func aTournamentsNameAndAMatchsPlaceAreReadAsNames() {
        var draft = TournamentDraft(startsAt: .now.addingTimeInterval(.day), clientId: "t-1")
        draft.name = Self.hangulFiller + Self.hangulFiller + Self.hangulFiller
        #expect(draft.trimmedName.isEmpty)
        draft.name = "Kickers\tCup"
        #expect(draft.trimmedName == "KickersCup")

        var schedule = MatchScheduleDraft(proposal: MatchSchedule(scheduledAt: .now), stored: nil, now: .now)
        schedule.locationName = "Court 2\u{202E}\n"
        #expect(schedule.trimmedLocationName == "Court 2")
    }

    @Test func aCoachsHeadlineVenueAndOfferNamesAreReadAsNames() {
        var draft = CoachDraft.fixture()
        draft.headline = Self.zeroWidthSpace + Self.zeroWidthSpace
        draft.venueName = "\u{FE0F}\u{FE0F}"
        #expect(draft.trimmedHeadline.isEmpty && draft.trimmedVenueName == nil)
        #expect(draft.issues.contains(.headlineMissing))

        var offer = CoachOfferDraft(currencyCode: "EUR", locale: Locale(identifier: "en_US"), id: "offer-1")
        offer.name = "\u{0301}"
        #expect(offer.trimmedName.isEmpty)
        offer.name = "Intro\tsession"
        #expect(offer.trimmedName == "Introsession")
    }
}
