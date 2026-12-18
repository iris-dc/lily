import Foundation
import Testing
@testable import lily

/// The person's name in what a coach wrote by hand: which lines it marks as written for them, and so left out
/// of the usual text, and which it leaves the coach's own. The rule itself is `WrittenNameTests`'.
@MainActor
struct ApproveInvitationNameTests {
    /// A language that speaks to a person in a form of their name: the greeting reworded so, with Return
    /// pressed after it, is still the line for this person, by the name alone and with the day's line under it.
    @Test func aNameWithItsEndingStillMarksTheLineAsThePersons() {
        let polish = ApproveInvitation(greeting: "Cześć Piotr, widzimy się: sobota, 12 grudnia, 10:00, Park TC.",
                                       name: "Piotr",
                                       when: ["sobota, 12 grudnia", "10:00"],
                                       usualText: nil)
        let ukrainian = ApproveInvitation(greeting: "Вітаю, Іван! Чекаю на вас: субота, 12 грудня, 10:00.",
                                          name: "Іван",
                                          when: ["субота, 12 грудня", "10:00"],
                                          usualText: nil)
        let written = [(polish, "Cześć Piotrze,", "widzimy się: sobota, 12 grudnia, 10:00, Park TC.", "Weź wodę."),
                       (ukrainian, "Вітаю, Іване!", "Чекаю на вас: субота, 12 грудня, 10:00.", "Візьміть воду.")]

        for (opening, toThePerson, whenAndWhere, own) in written {
            var invitation = opening
            invitation.text = "\(toThePerson)\n\(whenAndWhere)\n\(own)"
            #expect(invitation.usualPart == own && invitation.offersSavingUsual, "\(toThePerson)")
            invitation.text = "\(toThePerson)\n\(own)"
            #expect(invitation.usualPart == own, "the name with its ending marks the line by itself: \(toThePerson)")
            invitation.text = toThePerson
            #expect(invitation.usualPart == nil && !invitation.offersSavingUsual)
        }
    }

    /// One letter of a name marks no line: an initial is no name to search for, and a name with an apostrophe
    /// is one name, not its first letter. A line of the coach's own that holds that letter as a word stays in
    /// what is kept.
    @Test func aLetterOfTheNameAloneMarksNoLine() {
        var initial = ApproveInvitation(greeting: "Cześć W., widzimy się: sobota, 12 grudnia, 10:00.",
                                        name: "W.",
                                        when: ["sobota, 12 grudnia", "10:00"],
                                        usualText: nil)
        initial.text = "Spotykamy się w hali.\nWeź wodę."
        #expect(initial.usualPart == initial.text && initial.offersSavingUsual, "\"w\" is a word, not the person")

        var apostrophe = ApproveInvitation(greeting: "Вітаю, В'ячеслав! Чекаю на вас: субота, 12 грудня, 10:00.",
                                           name: "В'ячеслав",
                                           when: ["субота, 12 грудня", "10:00"],
                                           usualText: nil)
        apostrophe.text = "Вітаю, В'ячеславе!\nЧекаю в суботу о 10:00.\nЗустрічаємось в холі, корт 3.\nВізьміть воду."
        #expect(apostrophe.usualPart == "Зустрічаємось в холі, корт 3.\nВізьміть воду.", "the line about where they meet stays")
    }
}
