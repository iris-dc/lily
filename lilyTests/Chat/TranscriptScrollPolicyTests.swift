import Foundation
import SwiftUI
import Testing
@testable import lily

@MainActor
struct TranscriptScrollPolicyTests {
    typealias Snapshot = TranscriptScrollPolicy.Snapshot

    /// The oldest row before and after an older page is prepended.
    let oldest = "m10"
    let older = "m1"

    func snapshot(offsetY: CGFloat = 0,
                  contentHeight: CGFloat = 2_000,
                  bottomInset: CGFloat = 80,
                  isAtBottom: Bool = true,
                  isNearTop: Bool = false) -> Snapshot {
        Snapshot(offsetY: offsetY,
                 contentHeight: contentHeight,
                 bottomInset: bottomInset,
                 visibleHeight: 800 - bottomInset,
                 isAtBottom: isAtBottom,
                 isNearTop: isNearTop)
    }

    /// The first page in place pins the bottom exactly once; a report without rows or without content is not the first page.
    @Test func pinsTheBottomOnceWhenTheFirstPageHasLaidOut() {
        var policy = TranscriptScrollPolicy()
        let slotOnly = snapshot(contentHeight: 28)
        #expect(policy.geometryChanged(from: .empty, to: slotOnly, hasRows: false, canLoadOlder: true, oldestID: nil) == .none)
        let noContent = snapshot(contentHeight: 0)
        #expect(policy.geometryChanged(from: .empty, to: noContent, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
        #expect(policy.geometryChanged(from: .empty, to: snapshot(), hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        #expect(policy.hasSettled)
        let nudged = snapshot(offsetY: 1)
        #expect(policy.geometryChanged(from: snapshot(), to: nudged, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
    }

    /// The initial layout lands near the top of a lazy stack; the older page must wait for the first settle.
    @Test func neverLoadsOlderBeforeTheFirstSettle() {
        var policy = TranscriptScrollPolicy()
        let nearTop = snapshot(isAtBottom: false, isNearTop: true)
        #expect(policy.geometryChanged(from: .empty, to: nearTop, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
    }

    @Test func loadsOlderNearTheTopOnlyWhenAPageIsAvailable() {
        var policy = settled()
        let nearTop = snapshot(offsetY: 10, isAtBottom: false, isNearTop: true)
        #expect(policy.geometryChanged(from: snapshot(), to: nearTop, hasRows: true, canLoadOlder: false, oldestID: oldest)
                == .none)
        #expect(policy.geometryChanged(from: snapshot(), to: nearTop, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .loadOlder)
    }

    /// The keyboard or a growing composer changes the bottom inset; a reader following the bottom rides to it on the
    /// keyboard's spring, both ways, and a reader of older messages is left alone.
    @Test func followsAnInsetChangeOnlyWhileFollowing() {
        var policy = settled()
        let before = snapshot(bottomInset: 80)
        let keyboardUp = snapshot(bottomInset: 380)
        #expect(policy.geometryChanged(from: before, to: keyboardUp, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
        var reader = reading()
        let readingBefore = snapshot(offsetY: 500, isAtBottom: false)
        let readingAfter = snapshot(offsetY: 500, bottomInset: 380, isAtBottom: false)
        #expect(reader.geometryChanged(from: readingBefore, to: readingAfter, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
        // A shrinking inset (the keyboard going, the composer back to one line) moves the bottom too: the glide takes
        // the rows there with the keyboard, so nothing else settles it.
        #expect(policy.geometryChanged(from: keyboardUp, to: before, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
    }

    /// A block hiding rows, or a tombstone shorter than its bubble, shrinks the content.
    @Test func followsAContentShrinkOnlyWhileFollowing() {
        var policy = settled()
        let shrunk = snapshot(contentHeight: 1_700)
        #expect(policy.geometryChanged(from: snapshot(), to: shrunk, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
        var reader = reading()
        let readingBefore = snapshot(offsetY: 500, isAtBottom: false)
        let readingAfter = snapshot(offsetY: 500, contentHeight: 1_700, isAtBottom: false)
        #expect(reader.geometryChanged(from: readingBefore, to: readingAfter, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .none)
    }

    /// Only the caller's own row fetches a reader who scrolled away, once its growth is laid out, and they follow the
    /// bottom once the slide rests there; another member's row or a note leaves them reading. An own row arriving for
    /// a reader who follows is pinned like any growth.
    @Test func ownRowsBringAReaderWhoScrolledAwayBack() {
        let readingBefore = snapshot(offsetY: 500, isAtBottom: false)
        let readingAfter = snapshot(offsetY: 500, contentHeight: 2_300, isAtBottom: false)
        let later = snapshot(offsetY: 500, contentHeight: 2_600, isAtBottom: false)
        let unsent = ChatRow.pending(PendingMessage(draft: MessageDraft(clientMessageID: "c-1"), sentAt: .now))
        let note = ChatRow.system(.fixture(id: "s1", kind: .eventCreated))
        let cases: [(ChatRow?, Bool)] = [(unsent, true), (bubble(isOwn: true), true), (bubble(isOwn: false), false),
                                         (note, false), (.day(Date()), false), (nil, false)]
        for (row, follows) in cases {
            var policy = reading()
            policy.rowArrived(row, at: snapshot())
            let action = policy.geometryChanged(from: readingBefore,
                                                to: readingAfter,
                                                hasRows: true,
                                                canLoadOlder: true,
                                                oldestID: oldest)
            #expect(action == (follows ? .animateToBottom : .none), "\(row?.id ?? "nil")")
            #expect(policy.geometryChanged(from: readingAfter, to: later, hasRows: true, canLoadOlder: true, oldestID: oldest)
                    == .none, "no pin cuts the slide short")
            policy.scrollPhaseChanged(to: .resting, at: snapshot(contentHeight: 2_600, isAtBottom: follows))
            #expect(policy.isFollowing == follows, "fetched back, the reader follows once the slide rests")
        }
        var following = settled()
        following.rowArrived(bubble(isOwn: true), at: snapshot())
        let grown = snapshot(contentHeight: 2_300)
        #expect(following.geometryChanged(from: snapshot(), to: grown, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .scrollToBottom)
    }

    /// Within `olderPageTriggerDistance` of the top, the top inset included, is near it.
    @Test func thresholdsMapGeometryToTheFlags() {
        var geometry = ScrollGeometry(contentOffset: CGPoint(x: 0, y: 1_180),
                                      contentSize: CGSize(width: 390, height: 2_000),
                                      contentInsets: EdgeInsets(top: 50, leading: 0, bottom: 80, trailing: 0),
                                      containerSize: CGSize(width: 390, height: 800))
        let reading = Snapshot(geometry)
        #expect(!reading.isNearTop)
        #expect(reading.offsetY == 1_180 && reading.contentHeight == 2_000 && reading.bottomInset == 80)
        #expect(reading.visibleHeight == 800)
        #expect(!reading.isAtBottom, "the end marker says where the bottom is, never the reported height")
        geometry.contentOffset.y = -50
        #expect(Snapshot(geometry).isNearTop, "the top inset exactly")
        geometry.contentOffset.y = 151
        #expect(!Snapshot(geometry).isNearTop, "201 pt past the top")
    }

    func bubble(isOwn: Bool) -> ChatRow {
        .message(MessageRow(message: .fixture(id: "m1", senderUserID: isOwn ? "me" : "u-2"),
                            isOwn: isOwn,
                            senderName: isOwn ? "You" : "Marta",
                            isFirstInRun: true,
                            isLastInRun: true))
    }

    /// A pushed room's bars settle while the push runs, and UIKit places the scroll view as their insets arrive: the
    /// offset falls with nothing else changed. That is no scroll up, so the room still follows when it is on and the
    /// keyboard carries its rows up; the same fall once the screen is on ends following.
    @Test func anOffsetThatFallsWhileTheScreenArrivesIsNoScrollUp() {
        var policy = settled()
        policy.isScreenArriving = true
        let overshot = snapshot(offsetY: 1_217)
        let placed = snapshot(offsetY: 1_200)
        _ = policy.geometryChanged(from: placed, to: overshot, hasRows: true, canLoadOlder: true, oldestID: oldest)
        #expect(policy.geometryChanged(from: overshot, to: placed, hasRows: true, canLoadOlder: true, oldestID: oldest) == .none)
        #expect(policy.isFollowing, "the bars settling are not the reader leaving the bottom")

        policy.isScreenArriving = false
        let keyboard = snapshot(offsetY: 1_200, bottomInset: 380)
        #expect(policy.geometryChanged(from: placed, to: keyboard, hasRows: true, canLoadOlder: true, oldestID: oldest)
                == .glideToBottom)
    }

    @Test func theSameFallOnceTheScreenIsOnEndsFollowing() {
        var policy = settled()
        let overshot = snapshot(offsetY: 1_217)
        let placed = snapshot(offsetY: 1_200)
        _ = policy.geometryChanged(from: placed, to: overshot, hasRows: true, canLoadOlder: true, oldestID: oldest)
        _ = policy.geometryChanged(from: overshot, to: placed, hasRows: true, canLoadOlder: true, oldestID: oldest)
        #expect(!policy.isFollowing)
    }

    func settled() -> TranscriptScrollPolicy {
        var policy = TranscriptScrollPolicy()
        _ = policy.geometryChanged(from: .empty, to: snapshot(), hasRows: true, canLoadOlder: true, oldestID: oldest)
        return policy
    }

    /// A settled policy whose reader scrolled up and let go there: they read older messages.
    func reading() -> TranscriptScrollPolicy {
        var policy = settled()
        policy.scrollPhaseChanged(to: .touched, at: snapshot())
        policy.scrollPhaseChanged(to: .resting, at: snapshot(offsetY: 500, isAtBottom: false))
        return policy
    }
}
