import Foundation

/// What the chat transcript's scroll position does after each geometry report, each scroll phase and each appended row;
/// pure, so the rules can be checked without a view. Following the bottom is a state, not a reading of the geometry: it
/// starts with the first page's pin, any scroll that comes to rest away from the bottom ends it (the reader's, a tapped
/// quote's, VoiceOver's), so does a scroll the scroll view makes on its own from its first frame (UIKit's scroll to the
/// top on a tap of the status bar, which SwiftUI reports no phase for), and any rest at the bottom resumes it. While
/// the reader follows, every change of the content's height pins the bottom (a row growing in on the arrival clock, a
/// lazy stack correcting its estimates, a picture loading), so the newest row stays on the composer frame by frame and
/// the rows above glide up with a row growing in; a change of the bottom inset or of the visible height alone (the
/// keyboard, the composer growing a line, a window resized) rides to the bottom on the keyboard's own spring instead
/// (`glideToBottom`), so the rows travel with the chrome rather than jumping under it. A report taken mid-layout, between a
/// safe-area change and the inset that follows it, may read as away from the bottom; it changes nothing, since only a
/// rest moves the state. A reader of older messages is left where they are, an older page keeps what was on screen
/// where it was, and the page before is requested only once the reader has scrolled near the top after the first
/// settle. The caller's own row, sent while they read older messages, slides them back down; the slide's rest resumes
/// following and pins, wherever the growing row left it.
nonisolated struct TranscriptScrollPolicy: Equatable, Sendable {
    /// An older page on its way: the geometry the page is prepended to and the oldest message held when it was asked for.
    struct PendingRestore: Equatable, Sendable {
        var geometry: Snapshot
        let oldestID: String?
    }

    /// The scroll's phase as the rules need it: the reader's finger on it, at rest, or anything else (a fling running
    /// out, an animated scroll).
    enum Phase: Equatable, Sendable {
        case touched
        case resting
        case moving
    }

    enum Action: Equatable, Sendable {
        case none
        /// Pin the bottom at once.
        case scrollToBottom
        /// Slide to the bottom with the arrival's animation: the caller's own row fetches a reader of older messages.
        case animateToBottom
        /// Ride to the bottom on the keyboard's spring: the bottom inset or the visible height moved while the
        /// content stayed (the keyboard, the composer growing a line), so the rows travel with the chrome instead of
        /// jumping under it.
        case glideToBottom
        case scrollTo(y: CGFloat)
        case loadOlder
    }

    /// Whether a row is growing in on its arrival clock, as the transcript knows when it hands a report or a phase
    /// over. An offset that falls meanwhile is the layout's own (the alignment giving way to the first pins as the
    /// rows outgrow the screen, a lazy stack's estimate corrected), never a scroll up: read as one, it ended following
    /// in the middle of the row's way in and left it short of the composer. No ride starts when the bottom falls away
    /// under the row, and a rest reported between one of its frames and the pin is not the reader leaving.
    var isRowArriving = false
    /// Whether the screen is not on yet (the push or the pop back that brings it on still runs, or another screen
    /// covers it), as the transcript knows when it hands a report over. The bars settle then and UIKit places the
    /// scroll view as their insets arrive: an offset that falls meanwhile is never a scroll up. Read as one, it
    /// ended following before the room was on, and the keyboard rose over the newest rows instead of carrying them.
    var isScreenArriving = false
    private(set) var hasSettled = false
    /// Whether the reader follows the bottom.
    private(set) var isFollowing = false
    /// The caller's own row arrived while they read older messages: the growth that lays it out is followed.
    private var followsNextGrowth = false
    /// A slide (the own row fetching a reader of older messages) or a glide (the inset ride) is under way: its rest
    /// is the bottom, wherever the motion left it.
    private var isSliding = false
    /// The older page being prepended; cleared when the taller content has been laid out or the page brought nothing.
    private(set) var pendingRestore: PendingRestore?
    /// A restore asked for and not yet seen to move the offset: until it has, a report near the top is the old place,
    /// not the reader's, and asks for no page.
    private var isRestoreLanding = false
    /// The last action was a pin: the report after it, when only the offset moved, shows the pin landing, whose offset
    /// is ours, lower when the content had shrunk (the previous bubble's time line going with an append), never a scroll
    /// of the reader's or UIKit's.
    private var lastActionWasPin = false

    /// Called before an older page is requested, with the geometry the reader currently sees and the oldest message held.
    mutating func willLoadOlder(at snapshot: Snapshot, oldestID: String?) {
        pendingRestore = PendingRestore(geometry: snapshot, oldestID: oldestID)
    }

    /// Called when the requested page brought nothing to lay out (a failure or an empty page).
    mutating func didNotLoadOlder() {
        pendingRestore = nil
    }

    /// A row arrived at the end, with the geometry as it stands. For a reader who follows, it ends a ride that has
    /// brought the end onto the composer: the keyboard's spring trails on for seconds after the keyboard has landed,
    /// with no rest reported, and a row re-aimed on it crept in instead of being pinned frame by frame. A ride still
    /// on its way (the keyboard rising) goes on, or the row's pins would put the rows ahead of the keyboard. The
    /// caller's own brings a reader of older messages back to the bottom once it is laid out; another member's or a
    /// system row never does, so reading older messages is never interrupted.
    mutating func rowArrived(_ row: ChatRow?, at snapshot: Snapshot) {
        guard hasSettled else { return }
        guard !isFollowing else {
            if snapshot.isAtBottom { isSliding = false }
            return
        }
        guard let row, row.isOwn else { return }
        followsNextGrowth = true
    }

    /// The reader asked to be taken elsewhere (a tapped quote, a pin): following ends before the scroll starts, since
    /// a scroll the transcript makes reports no touch, and one begun while a row arrives would be pinned back; a
    /// slide fetching the reader ends too, or the scroll's rest would be read as the slide's. Answers whether the
    /// reader followed.
    @discardableResult
    mutating func leavesTheBottom() -> Bool {
        let followed = isFollowing
        isFollowing = false
        isSliding = false
        followsNextGrowth = false
        return followed
    }

    /// The reader's touch suspends following and takes over a slide; a rest decides. Answers the pin a slide's rest
    /// needs: the row kept growing after the slide was aimed.
    @discardableResult
    mutating func scrollPhaseChanged(to phase: Phase, at snapshot: Snapshot) -> Action {
        let action = judgePhase(phase, at: snapshot)
        lastActionWasPin = action == .scrollToBottom
        return action
    }

    /// The transcript is back on screen: a reader who follows is pinned before the first report, since the bottom may
    /// have moved while the screen was covered.
    mutating func reappeared() -> Action {
        guard isFollowing else { return .none }
        lastActionWasPin = true
        return .scrollToBottom
    }

    /// The transcript applied a glide or a slide as an instant pin (Reduce Motion animates nothing): there is no
    /// motion to rest, so the flag goes now, the reader follows as after the rest, and the landing report is exempt
    /// like any pin's.
    mutating func landedAtOnce() {
        isSliding = false
        follow()
        lastActionWasPin = true
    }

    mutating func geometryChanged(from previous: Snapshot,
                                  to current: Snapshot,
                                  hasRows: Bool,
                                  canLoadOlder: Bool,
                                  oldestID: String?) -> Action {
        let action = judge(from: previous, to: current, hasRows: hasRows, canLoadOlder: canLoadOlder, oldestID: oldestID)
        lastActionWasPin = action == .scrollToBottom
        return action
    }

    private mutating func judgePhase(_ phase: Phase, at snapshot: Snapshot) -> Action {
        switch phase {
        case .touched:
            isFollowing = false
            isSliding = false
            followsNextGrowth = false
            isRestoreLanding = false
        case .resting:
            return rested(at: snapshot)
        case .moving:
            break
        }
        return .none
    }

    /// A rest decides. A slide's or a ride's rest is the bottom, wherever the motion left it. Rows that fit the screen
    /// leave nowhere else to rest, and the pin binds the position to the end marker again, which the reader's drag
    /// took from it. A rest away from the bottom ends following, unless a row growing in put it there.
    private mutating func rested(at snapshot: Snapshot) -> Action {
        if isSliding {
            isSliding = false
            follow()
            return .scrollToBottom
        }
        guard hasSettled else {
            isFollowing = false
            return .none
        }
        if snapshot.fitsTheScreen || (isFollowing && isRowArriving) {
            follow()
            return .scrollToBottom
        }
        if snapshot.isAtBottom {
            follow()
        } else {
            isFollowing = false
        }
        return .none
    }

    private mutating func judge(from previous: Snapshot,
                                to current: Snapshot,
                                hasRows: Bool,
                                canLoadOlder: Bool,
                                oldestID: String?) -> Action {
        // A reader who follows does not care where older rows land: the bottom is pinned as ever.
        if isFollowing { pendingRestore = nil }
        if let restore = pendingRestore {
            followsNextGrowth = false
            return restoring(restore, at: current, oldestID: oldestID)
        }
        guard hasSettled else {
            guard hasRows, current.contentHeight > 0 else { return .none }
            hasSettled = true
            follow()
            return .scrollToBottom
        }
        if let action = fetchingTheReader(from: previous, to: current) { return action }
        if wasScrolledUp(from: previous, to: current) { isFollowing = false }
        if isFollowing, current.movesTheBottom(from: previous) {
            return bottomMoved(from: previous, to: current)
        }
        if isRestoreLanding {
            guard current.offsetY != previous.offsetY else { return .none }
            isRestoreLanding = false
        }
        if current.isNearTop, canLoadOlder {
            return .loadOlder
        }
        return .none
    }

    /// What brings a reader of older messages back to the bottom without a rest. Rows that came to fit the screen (a
    /// message deleted, the keyboard gone) leave nothing above to read: they follow again, on the report that brings
    /// it only, so a drag in a room that fits is never fought. Their own row, once laid out, slides them down.
    private mutating func fetchingTheReader(from previous: Snapshot, to current: Snapshot) -> Action? {
        guard !isFollowing else { return nil }
        if current.fitsTheScreen, !previous.fitsTheScreen {
            isSliding = false
            follow()
            return .scrollToBottom
        }
        guard followsNextGrowth, current.contentHeight > previous.contentHeight else { return nil }
        followsNextGrowth = false
        isSliding = true
        return .animateToBottom
    }

    /// Whether a scroll the scroll view made on its own took a follower up. It ends following from its first frame, so
    /// no pin fights the scroll; the state has no rest to wait for. The report after a pin of ours is its landing when
    /// it moved only the offset or ended on the bottom (a row still growing in as it lands); a pin that moved nothing
    /// sends no report, so the next one may be a scroll whose first frame measures rows and has already left the
    /// bottom. A glide's own frames lower the offset on the keyboard's way down; only the reader's touch or rest ends
    /// it. Rows that fit the screen cannot be scrolled: an offset that falls there is the alignment settling after a
    /// pin (the first rows of an empty room), and reading it as a scroll left the room unfollowed.
    private func wasScrolledUp(from previous: Snapshot, to current: Snapshot) -> Bool {
        let isPinLanding = lastActionWasPin
            && (current.contentHeight == previous.contentHeight || current.isAtBottom)
        return isFollowing && !isPinLanding && !isSliding && !isRowArriving && !isScreenArriving
            && !current.fitsTheScreen && current.wasScrolledUp(from: previous)
    }

    private mutating func follow() {
        isFollowing = true
        followsNextGrowth = false
    }

    /// Rows taller than the screen: content motion is pinned at once, frame by frame; chrome motion alone (the bottom
    /// inset, the visible height) rides to the bottom on the keyboard's spring, and its rest is the bottom like a
    /// slide's. While the ride runs, content motion re-aims it instead of pinning: in a deep lazy room the keyboard's
    /// resize makes the stack re-estimate unmeasured rows over the next frames, and a pin there cut the ride to a
    /// jump.
    private mutating func bottomMoved(from previous: Snapshot, to current: Snapshot) -> Action {
        // Rows that fit the screen are kept on the composer by the scroll view's own bottom alignment, once the first
        // pin has bound the position to the end marker. A pin for every frame of a row growing in fought that
        // alignment (the rows zigzagged by 7 pt), and a ride there has nowhere to go and no rest to end it.
        guard !current.fitsTheScreen else { return .none }
        if isSliding { return .glideToBottom }
        guard current.contentHeight == previous.contentHeight else { return .scrollToBottom }
        // The bottom falling away under a row that grows in (the composer giving the sent draft's lines back, the
        // keyboard leaving): the scroll view has dropped the rows already, and a ride begun there was re-aimed by
        // every frame of the row, which sat at the composer's edge until the ride ended.
        if isRowArriving, current.bottomFell(from: previous) { return .scrollToBottom }
        isSliding = true
        return .glideToBottom
    }

    /// While an older page is pending: growth with the same oldest message is below the reader and becomes the new
    /// baseline; a moved oldest message at the old height is the page held but not laid out yet; the taller layout
    /// after it is the prepend, compensated against the reader's latest offset. The compensation lands a layout later:
    /// a report before it (a lazy stack correcting the page's estimates) still reads the old offset, near the top.
    private mutating func restoring(_ restore: PendingRestore, at current: Snapshot, oldestID: String?) -> Action {
        guard oldestID != restore.oldestID else {
            pendingRestore?.geometry.contentHeight = current.contentHeight
            pendingRestore?.geometry.offsetY = current.offsetY
            return .none
        }
        guard current.contentHeight != restore.geometry.contentHeight else {
            pendingRestore?.geometry.offsetY = current.offsetY
            return .none
        }
        pendingRestore = nil
        isRestoreLanding = true
        return .scrollTo(y: restore.geometry.offsetY + (current.contentHeight - restore.geometry.contentHeight))
    }
}
