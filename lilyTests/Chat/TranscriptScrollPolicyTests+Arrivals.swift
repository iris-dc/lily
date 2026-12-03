import Foundation
import Testing
@testable import lily

/// A row growing in on its arrival clock: no ride starts when the bottom falls away under it, a rising bottom is
/// ridden as ever, and a rest on its way in is never read as the reader leaving. Rows that fit the screen leave the
/// reader nowhere else to be.
extension TranscriptScrollPolicyTests {
    /// A room 720 pt of which show: one whose rows fit by default, at the bottom as the alignment keeps it.
    private func room(contentHeight: CGFloat = 300,
                      offsetY: CGFloat = -420,
                      isAtBottom: Bool = true,
                      visibleHeight: CGFloat = 720) -> Snapshot {
        Snapshot(offsetY: offsetY,
                 contentHeight: contentHeight,
                 bottomInset: 80,
                 visibleHeight: visibleHeight,
                 isAtBottom: isAtBottom,
                 isNearTop: false)
    }

    /// The composer gives a line back as the sent row arrives: the bottom falls with nothing else moving, which would
    /// start a ride whose spring every later frame of the row re-aimed. The row is pinned instead, and no ride is
    /// left to rest.
    @Test func aBottomThatFallsWhileARowArrivesStartsNoRide() {
        var policy = settled()
        policy.isRowArriving = true
        let shorterComposer = snapshot(bottomInset: 60)
        #expect(policy.geometryChanged(from: snapshot(), to: shorterComposer, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        let growing = snapshot(contentHeight: 2_020, bottomInset: 60)
        #expect(policy.geometryChanged(from: shorterComposer, to: growing, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)

        policy.isRowArriving = false
        let keyboardUp = snapshot(contentHeight: 2_020, bottomInset: 380)
        #expect(policy.geometryChanged(from: growing, to: keyboardUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom, "with the row in, chrome rides again")
    }

    /// The keyboard leaving reports the taller visible area a report before the smaller inset: either is the bottom
    /// falling, and neither starts a ride under an arriving row.
    @Test func aVisibleAreaThatGrowsWhileARowArrivesStartsNoRideEither() {
        var policy = TranscriptScrollPolicy()
        let keyboardUp = room(contentHeight: 2_000, offsetY: 1_580, visibleHeight: 420)
        _ = policy.geometryChanged(from: .empty, to: keyboardUp, hasRows: true, canLoadOlder: false, oldestID: oldest)
        policy.isRowArriving = true
        let taller = room(contentHeight: 2_000, offsetY: 1_280)
        #expect(policy.geometryChanged(from: keyboardUp, to: taller, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom)
        let growing = room(contentHeight: 2_020, offsetY: 1_280)
        #expect(policy.geometryChanged(from: taller, to: growing, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom, "no ride was begun for the row's growth to re-aim")
    }

    /// A row that arrives while the keyboard is still rising leaves the ride alone, since the end is not on the
    /// composer yet: its growth re-aims the ride. Pinned, the rows would be ahead of the keyboard.
    @Test func aRideStillOnItsWayIsNotEndedByARow() {
        var policy = settled()
        let keyboardUp = snapshot(bottomInset: 380, isAtBottom: false)
        #expect(policy.geometryChanged(from: snapshot(), to: keyboardUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
        policy.rowArrived(bubble(isOwn: false), at: keyboardUp)
        policy.isRowArriving = true
        let growing = snapshot(contentHeight: 2_020, bottomInset: 380, isAtBottom: false)
        #expect(policy.geometryChanged(from: keyboardUp, to: growing, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
    }

    /// A tapped quote takes the reader away with a scroll that reports no touch. Following ends when it is asked
    /// for, so a row still growing in neither pins it back frame by frame nor counts its rest as the bottom.
    @Test func anAskedForScrollEndsFollowingEvenWhileARowArrives() {
        var policy = settled()
        policy.isRowArriving = true
        let followed = policy.leavesTheBottom()
        #expect(followed, "the reader followed")
        let pinned = snapshot(offsetY: 1_200)
        let growing = snapshot(offsetY: 900, contentHeight: 2_020, isAtBottom: false)
        #expect(policy.geometryChanged(from: pinned, to: growing, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
        #expect(policy.scrollPhaseChanged(to: .resting, at: growing) == .none)
        #expect(!policy.isFollowing)
    }

    /// A quote tapped while the slide that fetches the reader for their own row still runs takes the slide over, as
    /// a touch does: the rest is where the reader asked to be, never the bottom.
    @Test func anAskedForScrollTakesOverTheSlideThatFetchesTheReader() {
        var policy = reading()
        policy.rowArrived(bubble(isOwn: true), at: snapshot())
        let before = snapshot(offsetY: 300, isAtBottom: false)
        let grown = snapshot(offsetY: 300, contentHeight: 2_010, isAtBottom: false)
        #expect(policy.geometryChanged(from: before, to: grown, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .animateToBottom)
        let followed = policy.leavesTheBottom()
        #expect(!followed, "the reader did not follow yet: nothing to log, the slide still ends")
        let revealed = snapshot(offsetY: 700, contentHeight: 2_010, isAtBottom: false)
        #expect(policy.scrollPhaseChanged(to: .resting, at: revealed) == .none)
        #expect(!policy.isFollowing)
    }

    /// Under Reduce Motion the slide that fetches a reader of older messages for their own row lands at once, with
    /// no rest to follow it: told so, the policy follows again and pins the rows that come after.
    @Test func aSlideThatLandsAtOnceFollowsAgain() {
        var policy = reading()
        let away = snapshot(offsetY: 500, isAtBottom: false)
        policy.rowArrived(bubble(isOwn: true), at: away)
        let grown = snapshot(offsetY: 500, contentHeight: 2_060, isAtBottom: false)
        #expect(policy.geometryChanged(from: away, to: grown, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .animateToBottom)
        policy.landedAtOnce()
        #expect(policy.isFollowing)
        let landed = snapshot(offsetY: 1_260, contentHeight: 2_060)
        let next = snapshot(offsetY: 1_260, contentHeight: 2_100)
        #expect(policy.geometryChanged(from: landed, to: next, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
    }

    /// The keyboard coming up while a row arrives is a ride like any other: the rows travel with it, and the row's
    /// growth re-aims the ride rather than jumping ahead of the keyboard.
    @Test func aBottomThatRisesWhileARowArrivesIsRidden() {
        var policy = settled()
        policy.isRowArriving = true
        let keyboardUp = snapshot(bottomInset: 380)
        #expect(policy.geometryChanged(from: snapshot(), to: keyboardUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
        let growing = snapshot(contentHeight: 2_020, bottomInset: 380)
        #expect(policy.geometryChanged(from: keyboardUp, to: growing, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
        #expect(policy.isFollowing)
    }

    /// A ride's rest reported between a growing row's frame and its pin finds the end off the composer: the reader
    /// did not leave, and the pin they are owed is answered. The same rest with no row arriving ends following.
    @Test func aRestAwayFromTheBottomWhileARowArrivesKeepsFollowing() {
        var policy = settled()
        policy.isRowArriving = true
        let between = snapshot(contentHeight: 2_020, isAtBottom: false)
        #expect(policy.scrollPhaseChanged(to: .resting, at: between) == .scrollToBottom)
        #expect(policy.isFollowing)

        policy.isRowArriving = false
        #expect(policy.scrollPhaseChanged(to: .resting, at: between) == .none)
        #expect(!policy.isFollowing)
    }

    /// A drag in a room that fits the screen takes the position from the end marker and may rest a point off the
    /// composer. There is nowhere else to be: the rest follows and binds the position again.
    @Test func aRestInARoomThatFitsFollowsAndBindsThePositionAgain() {
        var policy = TranscriptScrollPolicy()
        _ = policy.geometryChanged(from: .empty, to: room(), hasRows: true, canLoadOlder: false, oldestID: oldest)
        policy.scrollPhaseChanged(to: .touched, at: room())
        #expect(!policy.isFollowing)

        let bounced = room(offsetY: -418, isAtBottom: false)
        #expect(policy.scrollPhaseChanged(to: .resting, at: bounced) == .scrollToBottom)
        #expect(policy.isFollowing)
    }

    /// A reader of older messages whose room comes to fit the screen (a message deleted, the keyboard gone) has
    /// nothing above to read and no rest to say so: they follow again from that report, and only from that one.
    @Test func aRoomThatComesToFitIsFollowedAgain() {
        var policy = TranscriptScrollPolicy()
        let tall = room(contentHeight: 760, offsetY: 0, isAtBottom: false)
        _ = policy.geometryChanged(from: .empty, to: tall, hasRows: true, canLoadOlder: false, oldestID: oldest)
        policy.scrollPhaseChanged(to: .touched, at: tall)
        policy.scrollPhaseChanged(to: .resting, at: tall)
        #expect(!policy.isFollowing)

        let fits = room(contentHeight: 700, offsetY: -20)
        #expect(policy.geometryChanged(from: tall, to: fits, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .scrollToBottom)
        #expect(policy.isFollowing)

        policy.scrollPhaseChanged(to: .touched, at: fits)
        let dragged = room(contentHeight: 700, offsetY: -30)
        #expect(policy.geometryChanged(from: fits, to: dragged, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none, "a drag in a room that fits is not fought")
    }
}
