import Foundation
import Testing
@testable import lily

/// The invitation's text: the generated line, what the field opens on, what is sent, and what would be kept as
/// the coach's usual text, which is never the line written for the person.
@MainActor
struct ApproveInvitationTests {
    private static let greeting = "Hi Piotr, see you on Saturday at 10:00."
    private static let usual = "We meet at the clubhouse door. Bring water."

    /// The invitation for Piotr on Saturday at 10:00, over what the coach has stored.
    private func makeInvitation(usual: String? = nil) -> ApproveInvitation {
        ApproveInvitation(greeting: Self.greeting, name: "Piotr", when: ["Saturday", "10:00"], usualText: usual)
    }

    private func format(in zone: TimeZone = CoachTime.berlin) -> SessionTimeFormat {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return SessionTimeFormat(locale: Locale(identifier: "en_GB"), calendar: calendar)
    }

    /// A request Piotr Nowak, or whoever is named, made of the caller's coach.
    private func request(at start: Date, by name: String = "Piotr Nowak") -> Booking {
        Booking.fixture(coach: .fixture(id: TestFixtures.user.id),
                        bookerId: "u-piotr",
                        bookerName: name,
                        startsAt: start)
    }

    @Test func theFieldOpensOnTheGeneratedLineThenTheUsualText() {
        let invitation = makeInvitation(usual: "  \(Self.usual)\n")

        #expect(invitation.text == "\(Self.greeting)\n\(Self.usual)" && invitation.usualText == Self.usual)
        #expect(invitation.message == invitation.text && invitation.canSend)
        #expect(invitation.usualPart == Self.usual)
        #expect(!invitation.offersSavingUsual && !invitation.removesUsual, "it is what is stored already")
    }

    @Test(arguments: [nil, "", "  \n "] as [String?])
    func withoutAUsualTextTheFieldHoldsTheGeneratedLineAlone(none: String?) {
        let invitation = makeInvitation(usual: none)

        #expect(invitation.text == Self.greeting && invitation.usualText == nil && invitation.canSend)
        #expect(invitation.usualPart == nil && !invitation.offersSavingUsual && !invitation.removesUsual)
    }

    @Test func whatFollowsTheGeneratedLineIsTheUsualPart() {
        var invitation = makeInvitation()
        invitation.text += "\n  Court 3 is ours.  "

        #expect(invitation.usualPart == "Court 3 is ours." && invitation.offersSavingUsual && !invitation.removesUsual)
        #expect(invitation.message == "\(Self.greeting)\n  Court 3 is ours.", "sent as written, trimmed at its ends")

        invitation.text = "  \(Self.greeting)  "
        #expect(invitation.usualPart == nil, "blanks around the generated line are no text of the coach's")
    }

    /// The generated line reworded is still the line for this person: with their name in it, or with a
    /// nickname in its place and the day or the time left. It is never part of what would be kept, and
    /// touching it alone offers nothing.
    @Test(arguments: ["Hello Piotr! See you soon.",
                      "Hi Dr. Nowak, see you on Saturday at 10:00.",
                      "Hi Kasiu, see you on Saturday.",
                      "Kasiu, 10:00 at the club!",
                      "hi piotr, see you at the club"])
    func aRewordedLineForThePersonIsNeverKept(line: String) {
        var invitation = makeInvitation(usual: Self.usual)

        invitation.text = "\(line)\n\(Self.usual)"
        #expect(invitation.usualPart == Self.usual && !invitation.offersSavingUsual, "the coach's own words did not change")
        invitation.text = "\(line)\n\(Self.usual)\nCourt 3 is ours."
        #expect(invitation.usualPart == "\(Self.usual)\nCourt 3 is ours." && invitation.offersSavingUsual)

        var first = makeInvitation()
        first.text = line
        #expect(first.usualPart == nil && !first.offersSavingUsual, "without a second line there is nothing to keep")
        first.text = "\(line)\n\nCourt 3 is ours."
        #expect(first.usualPart == "Court 3 is ours." && first.offersSavingUsual)
    }

    /// A short first name stands inside ordinary words: a line of the coach's own that holds such a word names
    /// nobody and is kept, in a text of one line too. The name as a word of its own still marks the line as
    /// the person's, in whatever letter case.
    @Test(arguments: [("Tim Nowak", "Please be on time and bring water."),
                      ("Al Green", "We play with a soft ball, also indoors.")])
    func aNameInsideAnotherWordNamesNobody(booker: String, line: String) throws {
        let saturday = request(at: CoachTime.instant("2026-12-12", "10:00"), by: booker)
        var invitation = ApproveInvitation(booking: saturday, usualText: nil, format: format())
        let name = try #require(invitation.name)

        invitation.text = "\(line)\nWe meet at the clubhouse door."
        #expect(invitation.usualPart == invitation.text && invitation.offersSavingUsual, "\(name)")
        invitation.text = line
        #expect(invitation.usualPart == line && invitation.offersSavingUsual, "one line of the coach's own is one to keep")

        invitation.text = "\(name), be on time!\nWe meet at the clubhouse door."
        #expect(invitation.usualPart == "We meet at the clubhouse door.")
        invitation.text = "Be on time, \(name.lowercased())\nWe meet at the clubhouse door."
        #expect(invitation.usualPart == "We meet at the clubhouse door.")
    }

    /// Return pressed inside the generated line leaves it the line for this person, over two lines: every line
    /// down to the first that says neither whom nor when is left out, a blank one between them too.
    @Test func theGeneratedLineBrokenInTwoIsNeverKept() {
        var invitation = makeInvitation()

        invitation.text = "Hi Piotr,\nsee you on Saturday at 10:00.\nBring water.\nSaturday mornings are cold."
        #expect(invitation.usualPart == "Bring water.\nSaturday mornings are cold." && invitation.offersSavingUsual)
        invitation.text = "Hi Piotr,\n\nsee you on Saturday at 10:00."
        #expect(invitation.usualPart == nil && !invitation.offersSavingUsual, "nothing of the coach's own was written")
    }

    /// The generated line under a line of the coach's own, or after their words on one line, is cut out where
    /// it stands; what the coach wrote around it is theirs.
    @Test func theGeneratedLineIsLeftOutWhereverItStands() {
        var invitation = makeInvitation()

        invitation.text = "Looking forward to it!\n\(Self.greeting)\nBring water."
        #expect(invitation.usualPart == "Looking forward to it!\nBring water." && invitation.offersSavingUsual)
        invitation.text = "Looking forward to it! \(Self.greeting)"
        #expect(invitation.usualPart == "Looking forward to it!")
    }

    /// A first line written afresh says neither whom nor when; while the stored usual text still ends the
    /// message, whatever stands before it was written for this person all the same.
    @Test(arguments: ["Hi Kasiu!\n", "Hi Kasiu! ", "Hello Piotr! "])
    func whatStandsBeforeTheStoredUsualTextIsNotKept(before: String) {
        var invitation = makeInvitation(usual: Self.usual)
        invitation.text = before + Self.usual

        #expect(invitation.usualPart == Self.usual && !invitation.offersSavingUsual && !invitation.removesUsual)
    }

    /// A text that does not start with the generated line, does not end with the stored one and does not say
    /// whom or when in its first line is the coach's own from its first word: the whole of it would be kept.
    @Test func onlyATextOfTheCoachsOwnIsKeptWhole() {
        var invitation = makeInvitation(usual: Self.usual)

        invitation.text = "Looking forward to it!\nBring water and flat shoes."
        #expect(invitation.usualPart == "Looking forward to it!\nBring water and flat shoes." && invitation.offersSavingUsual)

        invitation.text = Self.usual
        #expect(invitation.usualPart == Self.usual)
        #expect(!invitation.offersSavingUsual, "the stored text again, without the line")
    }

    /// A stored usual text the coach left nothing of can be removed, and the switch says so. Without a stored
    /// one there is nothing to remove and nothing to keep.
    @Test(arguments: ["Hi Piotr, see you on Saturday at 10:00.", "See you, Piotr!", " \n "])
    func aStoredUsualTextTheCoachLeftNothingOfIsOfferedForRemoval(text: String) {
        var stored = makeInvitation(usual: Self.usual)
        stored.text = text
        #expect(stored.usualPart == nil && stored.offersSavingUsual && stored.removesUsual)

        var none = makeInvitation()
        none.text = text
        #expect(none.usualPart == nil && !none.offersSavingUsual && !none.removesUsual)
    }

    @Test func aBlankFieldSendsNothing() {
        var invitation = makeInvitation(usual: Self.usual)
        invitation.text = " \n "

        #expect(invitation.message == nil && !invitation.canSend && !invitation.isTooLong)
    }

    /// The message is judged as it is sent, trimmed, in code points, as the backend counts it.
    @Test func theLimitIsTheBackends() {
        let limit = AppConfig.Coaches.invitationLimit
        var invitation = makeInvitation()

        invitation.text = String(repeating: "a", count: limit) + "   "
        #expect(invitation.canSend && !invitation.isTooLong)
        invitation.text = String(repeating: "a", count: limit + 1)
        #expect(invitation.isTooLong && !invitation.canSend)

        invitation.text = String(repeating: "🎾", count: limit)
        #expect(invitation.canSend && !invitation.isTooLong, "an emoji counts one, as it does for the backend")
        invitation.text = String(repeating: "🎾", count: limit + 1)
        #expect(invitation.isTooLong && !invitation.canSend)
    }

    /// A usual text is one to keep only while the next invitation would open within the limit with it: the
    /// generated line, the line break and the text.
    @Test func aUsualTextIsOfferedOnlyWhileTheNextInvitationFitsWithIt() {
        let room = AppConfig.Coaches.invitationLimit - Self.greeting.count - 1
        var invitation = makeInvitation()

        invitation.text = Self.greeting + "\n" + String(repeating: "🎾", count: room)
        #expect(invitation.canSend && invitation.offersSavingUsual, "the limit exactly")
        invitation.text += "🎾"
        #expect(invitation.isTooLong && !invitation.offersSavingUsual)

        invitation.text = String(repeating: "a", count: room + 1)
        #expect(invitation.canSend, "by itself it can be sent")
        #expect(!invitation.offersSavingUsual, "kept, it would open the next invitation over the limit")
        invitation.text = String(repeating: "a", count: room)
        #expect(invitation.offersSavingUsual)
    }

    @Test func theGeneratedLineNamesThePersonTheDayTheTimeAndThePlace() {
        let saturday = request(at: CoachTime.instant("2026-12-12", "10:00"))
        let invitation = ApproveInvitation(booking: saturday, usualText: Self.usual, format: format())
        let line = invitation.greeting

        #expect(line.hasPrefix("Hi Piotr, see you on ") && line.hasSuffix(" at 10:00 at Tennis Club Tiergarten."))
        #expect(line.contains("Saturday") && line.contains("12") && line.contains("December"), "\(line)")
        #expect(!line.contains("Nowak"), "by the first name alone")
        #expect(invitation.text == "\(line)\n\(Self.usual)")
    }

    /// The line for a request is known by the person's first name and by the day and the time as it words
    /// them, each alone: a nickname in the name's place leaves it the line for this person.
    @Test func theGeneratedLineIsKnownByWhomAndWhenItSays() {
        let saturday = request(at: CoachTime.instant("2026-12-12", "10:00"))
        var invitation = ApproveInvitation(booking: saturday, usualText: nil, format: format())
        let line = invitation.greeting
        let reworded = [line.replacingOccurrences(of: "Hi Piotr", with: "Dear Dr. Nowak"),
                        "Hello Piotr!",
                        "Kasiu, see you on \(format().spelledDay(saturday.startsAt)).",
                        "Kasiu, see you at 10:00!"]

        for first in reworded {
            invitation.text = "\(first)\nCourt 3 is ours."
            #expect(invitation.usualPart == "Court 3 is ours.", "\(first)")
        }
        invitation.text = "Kasiu, see you at Tennis Club Tiergarten!\nCourt 3 is ours."
        #expect(invitation.usualPart == invitation.text, "the place alone is the coach's own to write about")
    }

    /// Half past midnight on Saturday in Berlin is Friday evening in New York: the line follows the clock it is
    /// given, which the sheet sets to the coach's.
    @Test func theDayAndTheTimeAreTheGivenClocks() {
        let booking = request(at: CoachTime.instant("2026-12-12", "00:30"))

        let berlin = ApproveInvitation(booking: booking, usualText: nil, format: format()).greeting
        let newYork = ApproveInvitation(booking: booking, usualText: nil, format: format(in: CoachTime.newYork)).greeting

        #expect(berlin.contains("Saturday") && berlin.contains("00:30"), "\(berlin)")
        #expect(newYork.contains("Friday") && newYork.contains("18:30"), "\(newYork)")
    }

    @Test func aPersonIsGreetedByTheFirstWordOfTheirName() {
        func firstName(_ name: String) -> String { Booking.fixture(bookerName: name).bookerFirstName }

        #expect(firstName("Piotr") == "Piotr" && firstName("Piotr Nowak") == "Piotr")
        #expect(firstName("  Ana  María Ruiz") == "Ana" && firstName("").isEmpty)
    }

    /// A weekday alone would not say which week: a request may be two months ahead.
    @Test func aSpelledDayCarriesItsDate() {
        let day = format().spelledDay(CoachTime.instant("2027-01-30", "10:00"))
        #expect(day.contains("Saturday") && day.contains("30") && day.contains("January"), "\(day)")
    }
}
