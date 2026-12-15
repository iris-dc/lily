import Foundation
import Testing
@testable import lily

/// How tall the sheet of a session request stands: what it holds moves the height chosen, never the heights on
/// offer, so its turn into "Request sent" is a change the system animates; one drag down ends "Request sent",
/// and none lowers the choice of a pack.
struct RequestSheetHeightTests {
    /// The heights on offer do not know what the sheet holds: they are the same before the request went
    /// through and after, and the height chosen after is one of them.
    @Test func aRequestThatWentThroughMovesTheChosenHeightAmongTheSameOnesOnOffer() {
        var height = RequestSheetHeight(offersPackChoice: false)
        let offered = height.offered(halfHoldsTheForm: true)
        #expect(offered == [.half, .whole] && height.stand(halfHoldsTheForm: true) == .half)

        height.holds(packChoice: false, sent: false)
        #expect(height.stand(halfHoldsTheForm: true) == .half, "the form alone rests at half")
        height.holds(packChoice: false, sent: true)
        #expect(height.stand(halfHoldsTheForm: true) == .whole && height.offered(halfHoldsTheForm: true) == offered)
    }

    /// The choice of a pack is a card more than half has room for: a sheet that opens with it opens whole and
    /// offers no lower height, one that comes to offer it grows among the heights it had, and a pack that ended
    /// while the sheet was up does not lower it again.
    @Test func theChoiceOfAPackRaisesTheSheetAndItsEndDoesNotLowerIt() {
        let opened = RequestSheetHeight(offersPackChoice: true)
        #expect(opened.stand(halfHoldsTheForm: true) == .whole && opened.offered(halfHoldsTheForm: true) == [.whole])

        var height = RequestSheetHeight(offersPackChoice: false)
        height.holds(packChoice: true, sent: false)
        #expect(height.isWhole && height.offered(halfHoldsTheForm: true) == [.half, .whole])
        height.holds(packChoice: false, sent: false)
        #expect(height.isWhole)
    }

    /// The user's drag of the form is theirs and ends nothing: up raises the sheet, down lowers it. Where half
    /// cannot hold the form there is one height on offer, and the sheet stands at it whatever was dragged.
    @Test func theUsersDragMovesTheSheetAndWhereHalfIsTooShortItStandsWhole() {
        var height = RequestSheetHeight(offersPackChoice: false)
        let raised = height.dragged(to: .whole, sent: false)
        #expect(!raised && height.isWhole)
        let lowered = height.dragged(to: .half, sent: false)
        #expect(!lowered && !height.isWhole && height.stand(halfHoldsTheForm: true) == .half)

        #expect(height.offered(halfHoldsTheForm: false) == [.whole])
        #expect(height.stand(halfHoldsTheForm: false) == .whole && RequestSheetHeight.rest(halfHoldsTheForm: false) == .whole)
    }

    /// "Request sent" stands whole, and one drag that leaves it lower is the close, as Done is; pulled up, it
    /// stays.
    @Test func aDragThatLeavesTheSentPageBelowWholeEndsIt() {
        var height = RequestSheetHeight(offersPackChoice: false)
        height.holds(packChoice: false, sent: true)
        let pulled = height.dragged(to: .whole, sent: true)
        #expect(!pulled && height.stand(halfHoldsTheForm: true) == .whole)

        let ended = height.dragged(to: .half, sent: true)
        #expect(ended, "one swipe down, not a rest at half and a second")

        var grown = RequestSheetHeight(offersPackChoice: false)
        grown.holds(packChoice: true, sent: false)
        grown.holds(packChoice: true, sent: true)
        let endedToo = grown.dragged(to: .half, sent: true)
        #expect(endedToo, "the sent page of a request that had the choice of a pack closes the same way")
    }

    /// While a first message is on its way the close is not taken, so a drag down on "Request sent" is not
    /// followed either: the page stays whole with no lower height to rest at. Once the message is out the
    /// page is closed by Done, or by a swipe, which the system then takes whole.
    @Test func theSentPageNeverRestsAtHalfWhileItsCloseIsHeld() {
        var height = RequestSheetHeight(offersPackChoice: false)
        height.holds(packChoice: false, sent: true)

        let ended = height.dragged(to: .half, sent: true, held: true)

        #expect(!ended && height.isWhole && height.stand(halfHoldsTheForm: true) == .whole)
        #expect(height.offered(halfHoldsTheForm: true) == [.whole], "the system is told so, and stands the sheet whole again")
        let again = height.dragged(to: .half, sent: true, held: true)
        #expect(!again && height.stand(halfHoldsTheForm: true) == .whole)
    }

    /// A sheet that came to offer the choice of a pack is not lowered to half, where its card has no room: the
    /// drag is not followed, and half is off offer from then on. Once the pack is gone the form fits again,
    /// and a sheet that still offers half can be lowered to it.
    @Test func aSheetThatHoldsTheChoiceOfAPackIsNotLoweredToHalf() {
        var height = RequestSheetHeight(offersPackChoice: false)
        height.holds(packChoice: true, sent: false)
        let ended = height.dragged(to: .half, sent: false)
        #expect(!ended && height.stand(halfHoldsTheForm: true) == .whole)
        #expect(height.offered(halfHoldsTheForm: true) == [.whole], "the system is told so")

        var ending = RequestSheetHeight(offersPackChoice: false)
        ending.holds(packChoice: true, sent: false)
        ending.holds(packChoice: false, sent: false)
        let lowered = ending.dragged(to: .half, sent: false)
        #expect(!lowered && ending.stand(halfHoldsTheForm: true) == .half)
        #expect(ending.offered(halfHoldsTheForm: true) == [.half, .whole])
    }
}
