import Foundation
import Testing
@testable import lily

/// A first name found in a line written by hand: whole in any letter case, or capitalised with the short ending
/// a language gives a name it speaks to; never inside an ordinary word.
@MainActor
struct WrittenNameTests {
    private func stands(_ name: String, in line: String) -> Bool {
        WrittenName(name)?.stands(in: line) ?? false
    }

    /// The name as a word of its own is the name in any letter case, whatever stands against it but a letter
    /// or a digit.
    @Test(arguments: [("Piotr", "Cześć Piotr, widzimy się w sobotę."), ("Piotr", "do zobaczenia, piotr"),
                      ("Tim", "TIM! See you."), ("Іван", "Вітаю, Іван!"), ("Тим", "Привет, тим.")])
    func theNameWholeIsTheNameInAnyCase(name: String, line: String) {
        #expect(stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// Polish, Ukrainian and Russian speak to and of a person in a form of their name; English adds a pet
    /// ending. Capitalised, on the name's stem and at most three letters longer than it, the word is the name.
    @Test(arguments: [("Piotr", "Cześć Piotrze,"), ("Marta", "Marto, do zobaczenia!"), ("Łukasz", "Łukaszu, weź wodę."),
                      ("Kasia", "Do soboty, Kasiu!"),
                      ("Іван", "Вітаю, Іване!"), ("Олена", "Олено, чекаю на вас."), ("Андрій", "Андрію, до суботи!"),
                      ("Тим", "Тиму удобно в 10:00?"), ("Иван", "Жду Ивана в субботу."), ("Марта", "Марте привет!"),
                      ("Пётр", "Петру напомню про воду."),
                      ("Tim", "Timmy, see you on Saturday."), ("Anna", "Annie, bring water."),
                      ("Tim", "Bring Tim's racket.")])
    func theNameWithAShortEndingIsTheName(name: String, line: String) {
        #expect(stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// An ordinary word that holds the name's letters names nobody: inside a word, in small letters at a
    /// word's start, or with more than three letters after the stem.
    @Test(arguments: [("Tim", "Please be on time and bring water."), ("Tim", "The timetable is attached."),
                      ("Tim", "Timetables are on the door."), ("Al", "We play with a soft ball, also indoors."),
                      ("Anna", "Bring a banana."),
                      ("Ala", "Spotykamy się w sali numer 3."), ("Ala", "Bez balastu, proszę."),
                      ("Piotr", "Proszę o punktualność."),
                      ("Іра", "Зустрінемося біля тіра."), ("Іван", "іване, до суботи"),
                      ("Тим", "Возьмите с собой оптимизм."), ("Оля", "Жду вас у поля.")])
    func anOrdinaryWordWithTheNamesLettersNamesNobody(name: String, line: String) {
        #expect(!stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// A capitalised ordinary word that opens a sentence and begins with a short name's letters reads as the
    /// name: the rule cannot tell "Time to go" from "Timmy" by its letters. That is the cheaper mistake. Such a
    /// line is left out of the usual text only where it leads a text that no longer opens with the generated
    /// line, and the coach sees the next invitation before it is sent; the other mistake keeps one person's
    /// name in what greets the next.
    @Test(arguments: [("Tim", "Time to warm up at the door."), ("Al", "Also bring water."), ("Тим", "Тимьян не нужен.")])
    func aCapitalisedWordOnAShortNamesLettersReadsAsTheName(name: String, line: String) {
        #expect(stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// A name of several parts goes by its first.
    @Test func aNameGoesByItsFirstPart() {
        #expect(stands("Anna-Maria", in: "Anno, do soboty!") && stands("Jean Luc", in: "Bonjour Jean,"))
        #expect(!stands("Anna-Maria", in: "Maria, see you") && !stands("Jean Luc", in: "Luc, à samedi"))
        #expect(WrittenName("Tim") == WrittenName("tim"))
    }

    /// An apostrophe inside a name is part of it, typed as the keyboard's straight mark, the typographic one or
    /// Ukrainian's modifier letter: the name is found whole and in the form that speaks to the person.
    @Test(arguments: [("В'ячеслав", "Вітаю, В'ячеславе!"), ("В'ячеслав", "Вітаю, В\u{2019}ячеславе!"),
                      ("В\u{2019}ячеслав", "Чекаю на вас, В\u{02BC}ячеслав."), ("В\u{02BC}ячеслав", "в'ячеслав, до суботи"),
                      ("D'Arcy", "Hello D\u{2019}Arcy, see you."), ("O\u{2019}Brien", "O'Brien, bring water.")])
    func aNameWithAnApostropheIsOneName(name: String, line: String) {
        #expect(stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// Its first letter alone is nobody, and neither is a word that only holds the letters around an
    /// apostrophe: "в" is a word of Ukrainian, "d" stands in "I'd", and "don't" is not Don.
    @Test(arguments: [("В'ячеслав", "Зустрічаємось в холі, корт 3."), ("В'ячеслав", "Вас чекає корт 3."),
                      ("В'ячеслав", "Візьміть воду."), ("D'Arcy", "I'd bring water, d'accord?"),
                      ("D'Arcy", "Do bring water."), ("O'Brien", "Come at 10 o'clock."),
                      ("Don", "We don't play in the rain.")])
    func theLettersAroundAnApostropheNameNobody(name: String, line: String) {
        #expect(!stands(name, in: line), "\(name) in \"\(line)\"")
    }

    /// A first part of one letter is an initial, not a name to search lines for: half the small words of a
    /// language are one letter. Such a name marks no line, so what the coach wrote is kept as written.
    @Test(arguments: ["W. Nowak", "I. Kowalska", "A. K.", "J", "В. Бондар", "Z"])
    func anInitialIsNoNameToSearchFor(name: String) {
        #expect(WrittenName(name) == nil)
        let lines = ["Spotykamy się w hali.", "Ja i trener czekamy.", "A może o 10:00?", "I will be there.",
                     "Зустрічаємось в холі.", "Wy też, z rakietą.", "W sobotę", "Just come."]
        for line in lines {
            #expect(!stands(name, in: line), "\(name) in \"\(line)\"")
        }
    }

    /// A name with nothing in it is no name, and marks no line.
    @Test(arguments: ["", " ", " \n\t ", " … ", "'", "-"])
    func anEmptyOrBlankNameIsNoName(name: String) {
        #expect(WrittenName(name) == nil && !stands(name, in: "Hello, see you on Saturday."))
    }

    /// The stem is the name without its last letter, a name of three letters or fewer whole, and an ending
    /// adds three letters at most.
    @Test func theEndingIsHeldToThreeLettersAfterTheStem() {
        #expect(AppConfig.Coaches.nameStemsWholeUpTo == 3 && AppConfig.Coaches.nameEndingLimit == 3)
        #expect(stands("Piotr", in: "Piotrze") && stands("Piotr", in: "Piota"), "four letters of stem, up to three more")
        #expect(!stands("Piotr", in: "Piotrowi"), "four letters after the stem")
        #expect(stands("Ala", in: "Alami?") && !stands("Ala", in: "Alu,"), "a short name is its own stem")
    }

    /// A word is a run of letters and digits, with an apostrophe that stands between two letters; one at a
    /// word's edge, or between digits, ends it.
    @Test func aTextsWordsAreItsRunsOfLettersAndDigits() {
        #expect("Anna-Maria's 2 rackets: être là, Іване!".words == ["Anna", "Maria's", "2", "rackets", "être", "là", "Іване"])
        #expect("'tis the players' 5'10, В'ячеслав O\u{2019}Brien".words
                == ["tis", "the", "players", "5", "10", "В'ячеслав", "O\u{2019}Brien"])
        #expect("".words.isEmpty && " … — ' ".words.isEmpty)
        #expect(Character("'").isApostrophe && Character("\u{2019}").isApostrophe && Character("\u{02BC}").isApostrophe)
        #expect(!Character("`").isApostrophe && !Character("\"").isApostrophe)
    }
}
