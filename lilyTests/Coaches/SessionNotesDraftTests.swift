import Foundation
import Testing
@testable import lily

/// The coach's notes as their sheet fills them: what the route would refuse is an issue here first, counted as
/// the backend counts, and what is sent is trimmed.
struct SessionNotesDraftTests {
    private let summaryLimit = AppConfig.Coaches.notesSummaryLimit
    private let homeworkLimit = AppConfig.Coaches.notesHomeworkLimit

    @Test func anEmptyDraftMissesItsSummaryAndABlankOneToo() {
        #expect(SessionNotesDraft().issues == [.summaryMissing] && !SessionNotesDraft().isValid)
        #expect(SessionNotesDraft(summary: " \n ", homework: "Run").issues == [.summaryMissing])
        #expect(SessionNotesDraft(summary: "Serve").isValid && SessionNotesDraft(summary: "S", homework: "   ").isValid)
    }

    /// The limits are the backend's, in code points: an emoji of four UTF-16 units still counts once, and what
    /// is counted is the text as it is sent.
    @Test func theLimitsAreCountedInCodePointsOfTheTrimmedText() {
        let longest = String(repeating: "🎾", count: summaryLimit)
        #expect(longest.wireLength > summaryLimit && SessionNotesDraft(summary: longest).isValid)
        #expect(SessionNotesDraft(summary: longest + "a").issues == [.summaryTooLong])
        #expect(SessionNotesDraft(summary: "  " + longest + "\n").isValid, "the blanks around it are not sent")

        let homework = String(repeating: "h", count: homeworkLimit)
        #expect(SessionNotesDraft(summary: "Serve", homework: homework).isValid)
        #expect(SessionNotesDraft(summary: "Serve", homework: homework + "h").issues == [.homeworkTooLong])
        #expect(SessionNotesDraft(summary: longest + "a", homework: homework + "h").issues == [.summaryTooLong, .homeworkTooLong])
        #expect(SessionNotesDraft(summary: "", homework: homework + "h").issues == [.summaryMissing, .homeworkTooLong])
        #expect(SessionNotesDraft.Issue.allCases.count == 3)
    }

    @Test func whatIsSentIsTrimmedAndABlankHomeworkIsNone() {
        let draft = SessionNotesDraft(summary: "  Serve toss \n", homework: " \t ")
        #expect(draft.trimmedSummary == "Serve toss" && draft.trimmedHomework == nil)
        #expect(SessionNotesDraft(summary: "Serve", homework: " Fifty tosses ").trimmedHomework == "Fifty tosses")
    }

    /// An edit starts from the stored notes, a first write from nothing; a draft knows the notes it would store.
    @Test func anEditStartsFromTheStoredNotes() {
        let written = Date(timeIntervalSince1970: 1_800_000_000)
        let notes = BookingNotes(summary: "Serve toss", homework: "Fifty tosses a day", writtenAt: written)
        let bare = BookingNotes(summary: "Serve toss", writtenAt: written, updatedAt: written + .day)

        #expect(SessionNotesDraft(notes: notes) == SessionNotesDraft(summary: "Serve toss", homework: "Fifty tosses a day"))
        #expect(SessionNotesDraft(notes: bare) == SessionNotesDraft(summary: "Serve toss"))
        #expect(SessionNotesDraft(notes: nil) == SessionNotesDraft() && !SessionNotesDraft(notes: nil).isValid)

        let draft = SessionNotesDraft(notes: notes)
        #expect(draft.describes(notes) && !draft.describes(bare), "the homework is part of what was stored")
        #expect(SessionNotesDraft(summary: " Serve toss ", homework: "  ").describes(bare), "judged as it would be sent")
        #expect(!SessionNotesDraft(summary: "Serve").describes(bare))
    }
}
