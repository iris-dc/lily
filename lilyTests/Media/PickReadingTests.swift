import Foundation
import Testing
@testable import lily

/// The library page's read of what was picked: the order, the count of picks that gave no bytes, and the
/// answer of a read whose page went away. A pick here is a word and its bytes are the word's.
@MainActor
struct PickReadingTests {
    private func bytes(_ word: String) -> Data { Data(word.utf8) }

    @Test func picturesComeInTheOrderTheyWerePicked() async {
        let read = await PickReading.read(["first", "second", "third"]) { bytes($0) }

        #expect(read == PickReading.Outcome(pictures: [bytes("first"), bytes("second"), bytes("third")], unread: 0))
    }

    @Test func aPickThatGaveNoBytesIsCountedBesideTheOnesThatDid() async {
        let read = await PickReading.read(["first", "in the cloud", "third"]) { $0 == "in the cloud" ? nil : bytes($0) }

        #expect(read == PickReading.Outcome(pictures: [bytes("first"), bytes("third")], unread: 1))
    }

    /// No picture at all is still an answer: the page reports the failed pick from it.
    @Test func picksThatAllGaveNothingAnswerNoPictureAndCountEveryOne() async {
        let read = await PickReading.read(["a", "b"]) { _ in nil }
        let nothingPicked = await PickReading.read([String]()) { bytes($0) }

        #expect(read == PickReading.Outcome(pictures: [], unread: 2))
        #expect(nothingPicked == PickReading.Outcome(pictures: [], unread: 0))
    }

    /// The page went away while a pick was being read: nothing is handed to a stack that has moved on.
    @Test func aReadWhosePageWentAwayAnswersNothing() async {
        let hold = RequestHold()
        hold.isEnabled = true
        let reading = Task {
            await PickReading.read(["first", "second"]) { word in
                await hold.wait()
                return bytes(word)
            }
        }
        await settle(until: { hold.isHolding })

        reading.cancel()
        hold.release()
        let read = await reading.value

        #expect(read == nil)
    }
}
