import SwiftUI

/// The transcript's scrolling: the policy's actions and the debug log a phone's session is read from. A pin scrolls the
/// end marker, a zero-height view after the rows, to the bottom of the visible area, because the scroll view places a
/// view it has laid out exactly: the reported content height carries a lazy stack's estimates of rows it has not
/// measured, and a position bound to the bottom edge rests past the end of those estimates.
extension ChatTranscript {
    /// Judged against the last report the policy saw, not SwiftUI's previous value, which is the last one SwiftUI
    /// computed and may skip changes between two delivered reports. `laidOutRows` is the row count of the body that
    /// made this layout, not the model's: a page the model already holds is not on screen until the next body has run.
    func geometryChanged(to reported: TranscriptScrollPolicy.Snapshot, laidOutRows: Int) {
        var current = reported
        current.isAtBottom = tracker.endIsOnComposer
        let previous = tracker.geometry
        tracker.geometry = current
        keepRoomGivenBack(from: previous, to: current)
        let wasSettled = tracker.policy.hasSettled
        let wasFollowing = tracker.policy.isFollowing
        // A loaded room that holds nothing has its first page too: settling on it binds the position to the end
        // marker out of sight, so the first row to arrive is pinned like any later one instead of bringing the first
        // pin with it, whose landing moved the row for two frames.
        let hasFirstPage = laidOutRows > 0 || (viewModel.rows.isEmpty && viewModel.room.hasHistory)
        tracker.policy.isRowArriving = isRowArriving
        tracker.policy.isScreenArriving = firstPageReveal.isArriving
        let action = tracker.policy.geometryChanged(from: previous,
                                                    to: current,
                                                    hasRows: hasFirstPage,
                                                    canLoadOlder: viewModel.hasOlder && !viewModel.isLoadingOlder,
                                                    oldestID: viewModel.oldestID)
        if !wasSettled, tracker.policy.hasSettled {
            log("settled with \(laidOutRows) rows, \(describe(current))")
        }
        tracker.record(current)
        if tracker.logsThisReport {
            log("report \(action), \(describe(current))")
        } else if action != .none {
            log("\(action) at \(describe(current))")
        }
        if current.bottomInset != previous.bottomInset {
            log("inset \(Int(previous.bottomInset)) to \(Int(current.bottomInset))")
        }
        apply(action)
        if tracker.policy.isFollowing != wasFollowing { logFollowing() }
        // Rows laid out before the page (a pending send, a live line) are not the first page yet.
        firstPageReveal.noteLayout(hasRows: laidOutRows > 0 && !viewModel.isAwaitingHistory) { showFirstPage() }
    }

    /// The first page settled out of sight, pinned by every change while it settled: shown, fading in.
    func historyEnded() {
        guard !viewModel.isAwaitingHistory else { return }
        let hasRows = !viewModel.rows.isEmpty
        firstPageReveal.historyEnded(hasRows: hasRows, loaded: viewModel.holdsHistory) { showFirstPage() }
        // A page that brought nothing changes no layout, so no report follows it: the policy hears of it here.
        if !hasRows { geometryChanged(to: tracker.geometry, laidOutRows: 0) }
    }

    /// Whether a row is growing in right now; under Reduce Motion a row is whole from its first frame.
    var isRowArriving: Bool { motion.allowsMovement && arrivals.isArriving }

    /// The composer gave a sent draft's lines back under a follower while the row grows in. The scroll view cannot
    /// rest past its content's end, so it has dropped the rows by that much: the room is kept as content from the next
    /// layout of this same frame, which the pin answers, and goes as the row comes. A room the fall brought to fit
    /// keeps only what still fits, so the scroll view's own alignment goes on placing its rows.
    private func keepRoomGivenBack(from previous: TranscriptScrollPolicy.Snapshot, to current: TranscriptScrollPolicy.Snapshot) {
        let fall = previous.bottomInset - current.bottomInset
        let lasting = MessageArrivalCurve.standard.settlingDuration
        guard fall > 0, tracker.policy.isFollowing, isRowArriving, let rowArrivedAt = arrivals.latestStart,
              giveBack.claims(fall, lasting: lasting) else { return }
        let room = current.fitsTheScreen ? min(fall, current.visibleHeight - current.contentHeight) : fall
        guard room > 0 else { return }
        let now = Date.now
        slack = slack?.widened(by: room, at: now, underRowArrivedAt: rowArrivedAt)
            ?? ComposerSlack(height: room, since: now, rowArrivedAt: rowArrivedAt, curve: .standard)
        log("keeps \(Int(room)) of \(Int(fall)) pt the composer gave back under the arriving row")
    }

    /// The row is in and nothing is left of the room: the space goes back to none.
    func closeSlack() async {
        guard let slack else { return }
        let remaining = slack.endsAt.timeIntervalSinceNow
        if remaining > 0 {
            guard (try? await Task.sleep(for: .seconds(remaining))) != nil else { return }
        }
        self.slack = nil
    }

    func screenArrived() {
        log(firstPageReveal.isShown ? "arrived" : "arrived, the first page still hidden, \(describe(tracker.geometry))")
        firstPageReveal.arrived()
    }

    func screenDeparted() {
        log("left the window")
        firstPageReveal.departed()
    }

    func showFirstPage() {
        log("revealed with \(viewModel.rows.count) rows, \(describe(tracker.geometry))")
        firstPageReveal.show()
    }

    /// One view from the first frame until the rows show, so it never restarts or blinks between the load and the
    /// settling; it fades out on the rows' curve as they fade in, so no frame between them is blank.
    var spinner: some View {
        FadingPresence(isShown: firstPageReveal.showsSpinner(hasRows: !viewModel.rows.isEmpty,
                                                             isAwaitingHistory: viewModel.isAwaitingHistory),
                       animation: .firstPageFade) {
            ProgressView()
        }
    }

    func scrollPhaseChanged(from old: ScrollPhase, to new: ScrollPhase) {
        let wasFollowing = tracker.policy.isFollowing
        tracker.geometry.isAtBottom = tracker.endIsOnComposer
        tracker.policy.isRowArriving = isRowArriving
        let action = tracker.policy.scrollPhaseChanged(to: TranscriptScrollPolicy.Phase(new), at: tracker.geometry)
        log("scroll \(old) to \(new), \(action), \(describe(tracker.geometry))")
        if tracker.policy.isFollowing != wasFollowing { logFollowing() }
        apply(action)
    }

    private func logFollowing() {
        log(tracker.policy.isFollowing ? "follows the bottom" : "stopped following the bottom")
    }

    func apply(_ action: TranscriptScrollPolicy.Action) {
        switch action {
        case .none:
            break
        case .scrollToBottom:
            position.scrollTo(id: Self.endMarkerID, anchor: .bottom)
        case .animateToBottom:
            // Asked for from the geometry report of the layout that grew the content, where a scroll lands at once; a
            // turn later it is a change of its own and the spring applies. Under Reduce Motion it lands at once and
            // the policy hears it, as for a glide.
            if let slide = Animation.messageArrival(motion) {
                Task {
                    withAnimation(slide) { position.scrollTo(id: Self.endMarkerID, anchor: .bottom) }
                }
            } else {
                tracker.policy.landedAtOnce()
                position.scrollTo(id: Self.endMarkerID, anchor: .bottom)
            }
        case .glideToBottom:
            // Deferred a turn for the same reason; the keyboard's own spring, so the rows travel with the keyboard.
            // Under Reduce Motion there is no ride: the pin lands at once and the policy hears it, or its slide flag
            // would wait for a rest that never comes.
            if let glide = Animation.keyboardGlide(motion) {
                Task {
                    withAnimation(glide) { position.scrollTo(id: Self.endMarkerID, anchor: .bottom) }
                }
            } else {
                tracker.policy.landedAtOnce()
                position.scrollTo(id: Self.endMarkerID, anchor: .bottom)
            }
        case .scrollTo(let y):
            position.scrollTo(y: y)
        case .loadOlder:
            tracker.policy.willLoadOlder(at: tracker.geometry, oldestID: viewModel.oldestID)
            Task { await loadOlderPage() }
        }
    }

    /// Scrolls to the quoted original once the view model has it on hand, then washes it for `messageHighlight`.
    func reveal(_ quote: ReplyQuote) {
        revealing?.cancel()
        revealing = Task {
            guard await viewModel.revealQuoted(id: quote.messageId) else { return }
            // A second tap or the screen's leaving cancelled this one while the lookup ran: nothing to scroll to.
            guard !Task.isCancelled else { return }
            log("scrolls to a quoted message")
            if tracker.policy.leavesTheBottom() { logFollowing() }
            let rowID = viewModel.rows.first { $0.messageID == quote.messageId }?.id ?? quote.messageId
            withAnimation(motion.allowsMovement ? Animation.smooth(duration: DesignTokens.Duration.fast) : nil) {
                position.scrollTo(id: rowID, anchor: .center)
            }
            highlightedMessageID = quote.messageId
            try? await Task.sleep(for: .seconds(DesignTokens.Duration.messageHighlight))
            if highlightedMessageID == quote.messageId { highlightedMessageID = nil }
        }
    }

    /// The motion of the newest row's arrival, once its spring has settled or the next row cut it short.
    func summarizeArrival(of rowID: String?) async {
        guard let rowID, tracker.motions[rowID] != nil else { return }
        let settling = MessageArrivalCurve.standard.settlingDuration
        let settled = (try? await Task.sleep(for: .seconds(settling))) != nil
        guard let motion = tracker.finishWatching(rowID) else { return }
        log("arrival of row \(rowID) \(settled ? "settled" : "cut short by the next row"): \(motion.summary)")
    }

    func describe(_ snapshot: TranscriptScrollPolicy.Snapshot) -> String {
        let place = snapshot.isAtBottom ? "at the bottom" : "away from the bottom"
        let following = tracker.policy.isFollowing ? "following" : "not following"
        return "height \(Int(snapshot.contentHeight)), offset \(Int(snapshot.offsetY)), inset \(Int(snapshot.bottomInset)), "
            + "end \(Int(tracker.endMarkerY)) of \(Int(tracker.composerLine)), \(place), \(following)"
    }

    func log(_ text: String) {
        viewModel.logger.debug(.chat, "Transcript \(text) in group \(viewModel.group.id)")
    }
}

extension TranscriptScrollPolicy.Phase {
    /// The policy's reading of SwiftUI's phase: the finger on the scroll, a rest, or motion that is not the reader's
    /// hand (a fling running out, an animated scroll, a touch that has not moved yet).
    init(_ phase: ScrollPhase) {
        switch phase {
        case .interacting: self = .touched
        case .idle: self = .resting
        default: self = .moving
        }
    }
}
