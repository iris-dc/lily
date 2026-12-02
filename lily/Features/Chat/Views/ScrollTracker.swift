import SwiftUI

/// The scroll state every geometry report mutates, held by reference so a tick never re-runs body (a value in `@State`
/// would), and the motion of the rows arriving, for the log.
@MainActor final class ScrollTracker {
    var policy = TranscriptScrollPolicy()
    var geometry = TranscriptScrollPolicy.Snapshot.empty
    /// The top of the end marker and of the composer, in the scroll view's frame: the content's end is on the composer
    /// when the marker is no lower than the composer's top.
    var endMarkerY: CGFloat = 0
    var composerLine: CGFloat = 0

    /// Whether the content's end is on screen above the composer, within `atBottomThreshold`.
    var endIsOnComposer: Bool {
        endMarkerY <= composerLine + DesignTokens.Layout.atBottomThreshold
    }

    /// Whether the content's end rests where a pin leaves it, within `atBottomThreshold`: the marker is read from the
    /// top of the visible area, so its resting place is that area's height. Stricter than `endIsOnComposer`, which
    /// also counts an end still under the composer: a ride that has this far to go is not over.
    var endHasLanded: Bool {
        endMarkerY <= geometry.visibleHeight + DesignTokens.Layout.atBottomThreshold
    }
    /// The arrivals being watched, by row id; at most the newest and one it cut short.
    private(set) var motions: [String: ArrivalMotion] = [:]
    /// The newest row watched, so a later run of body does not watch it again once its summary is out.
    private var watchedRowID: String?
    /// Every report until then is logged: the transcript's first moments on screen, when estimates and insets settle.
    private var logsEveryReportUntil = Date.distantPast

    func logsEveryReport(for window: TimeInterval) {
        logsEveryReportUntil = .now + window
    }

    /// Whether this report goes to the log in full: a row is arriving, or the transcript has only just appeared.
    var logsThisReport: Bool {
        !motions.isEmpty || Date.now < logsEveryReportUntil
    }

    /// Starts watching the newest row's arrival from the geometry the transcript last reported. Called from body, which
    /// is the first to know a row arrived (the geometry report of its first layout may come before any `onChange`);
    /// repeated runs change nothing and answer false; true means the row is new to the watch.
    func watch(_ rowID: String) -> Bool {
        guard rowID != watchedRowID else { return false }
        watchedRowID = rowID
        motions[rowID] = ArrivalMotion(rowID: rowID, offset: geometry.offsetY, contentHeight: geometry.contentHeight)
        return true
    }

    func record(_ snapshot: TranscriptScrollPolicy.Snapshot) {
        let now = Date.now
        for id in motions.keys {
            motions[id]?.record(offset: snapshot.offsetY, contentHeight: snapshot.contentHeight, at: now)
        }
    }

    func finishWatching(_ rowID: String) -> ArrivalMotion? {
        motions.removeValue(forKey: rowID)
    }
}
