import SwiftUI

/// One row of the transcript: a day chip, a member's bubble, a system note (a session's request, what became of
/// it and what became of a pack of sessions as cards) or one of the caller's unsent messages. A row
/// that arrived (`arrivedAt`) takes its height from nothing (`RowReveal`), fades in and grows from its sender's corner,
/// drawn from a clock (`MessageArrivalCurve`) while the arrival lasts, so the unsent bubble turning into the stored
/// message mid-way cuts nothing short. The timeline and the reveal wrap every row, paused and at full height when
/// nothing arrives, because a row that changed its structure when its arrival ended would rebuild its bubble and reload
/// its pictures. The transcript's body runs on every pin, once a frame while a row arrives, so a row compares as a value
/// (`Equatable`, wrapped in `equatable()` by the transcript): an unchanged row is left as drawn, and what it reads from
/// the view model is observed and re-runs it on its own.
struct ChatRowView: View, Equatable {
    let row: ChatRow
    let viewModel: ChatViewModel
    let dependencies: AppDependencies
    /// The message a tapped quote led to, while its wash shows.
    let highlightedMessageID: String?
    let onTapQuote: (ReplyQuote) -> Void
    let onTapAttachment: (AttachmentSelection) -> Void
    let onOpenFile: (URL) -> Void
    let onReport: (ReportTarget) -> Void
    let onBlock: (MessageRow) -> Void
    let onShowVoters: (ChatMessage) -> Void
    /// When the row arrived; `nil` for a row that was there already.
    let arrivedAt: Date?
    /// When the row after this one arrived and took over its run: the time under this row leaves on that clock.
    let timeRetiresAt: Date?
    /// The rest the row has reached, so body runs again and the timeline pauses; a later clock starts it anew.
    @State private var restedAt: Date?
    @Environment(\.motion) private var motion

    /// The closures are the transcript's and act through its state; the view model and the dependencies are the room's.
    nonisolated static func == (lhs: ChatRowView, rhs: ChatRowView) -> Bool {
        lhs.row == rhs.row && lhs.highlightedMessageID == rhs.highlightedMessageID && lhs.arrivedAt == rhs.arrivedAt
            && lhs.timeRetiresAt == rhs.timeRetiresAt
            && lhs.viewModel === rhs.viewModel && lhs.dependencies === rhs.dependencies
    }

    /// Under Reduce Motion a row is whole from its first frame: the still curve never arrives, so the timeline stays
    /// paused and the reveal is full.
    private var curve: MessageArrivalCurve { motion.allowsMovement ? .standard : .still }

    private var clock: RowClock { RowClock(arrivedAt: arrivedAt, timeRetiresAt: timeRetiresAt, curve: curve) }

    var body: some View {
        let clock = clock
        // A paused timeline's date is its last tick's, a moment short of the end: a row at rest is drawn as it is.
        let isResting = restedAt == clock.restsAt
        TimelineView(.animation(paused: isResting || !clock.isMoving(at: .now))) { context in
            let frame: MessageArrivalCurve.Frame = isResting ? .resting : clock.frame(at: context.date)
            RowReveal(fraction: frame.reveal) {
                content(retiringTime: isResting ? nil : clock.retiringTime(at: context.date))
                    .opacity(frame.opacity)
                    .scaleEffect(frame.scale, anchor: row.arrivalCorner)
            }
        }
        .task(id: clock.restsAt) { await waitForTheRest(clock.restsAt) }
    }

    private func waitForTheRest(_ restsAt: Date?) async {
        guard let restsAt else { return }
        let remaining = restsAt.timeIntervalSinceNow
        if remaining > 0 {
            guard (try? await Task.sleep(for: .seconds(remaining))) != nil else { return }
        }
        restedAt = restsAt
    }

    @ViewBuilder private func content(retiringTime: Double?) -> some View {
        switch row {
        case .day(let day):
            DaySeparator(day: day, now: viewModel.now())
        case .message(let messageRow):
            messageBubble(for: messageRow, retiringTime: retiringTime)
        case .system(let message):
            systemRow(for: message)
        case .pending(let pending, let isLastInRun):
            PendingMessageBubble(message: pending,
                                 viewModel: viewModel,
                                 isLastInRun: isLastInRun,
                                 retiringTime: retiringTime,
                                 onTapQuote: onTapQuote)
        }
    }

    /// A session asked of a coach, and what became of it, are cards that open the session's own page, and what
    /// became of a pack of sessions a card that opens the pane the pack stands on (`PackRowView`, which draws
    /// an update this build cannot name as a line with no tap); every other note is a centred line.
    @ViewBuilder private func systemRow(for message: ChatMessage) -> some View {
        if message.kind.isBookingNote, let booking = message.booking {
            BookingRowView(message: message, booking: booking, viewModel: viewModel, dependencies: dependencies)
        } else if message.kind.isPackNote, let pack = message.pack {
            PackRowView(message: message, pack: pack, viewModel: viewModel, dependencies: dependencies)
        } else {
            SystemMessageRow(message: message,
                             viewModel: viewModel,
                             onTap: pinnedMessageTap(for: message),
                             places: dependencies.places) {
                $0.open(through: dependencies.navigation)
            }
        }
    }

    /// A pin's note leads to the pinned message, as a quote does; any other note keeps its own tap.
    private func pinnedMessageTap(for message: ChatMessage) -> (() -> Void)? {
        guard message.kind == .messagePinned, let quote = message.replyTo else { return nil }
        return { onTapQuote(quote) }
    }

    /// The bubble, with a context menu only when `MessageMenuItems` offers something: an empty menu would still open on
    /// a long press, and a tombstone offers nothing.
    @ViewBuilder private func messageBubble(for messageRow: MessageRow, retiringTime: Double?) -> some View {
        let message = messageRow.message
        let items = MessageMenuItems.items(for: message,
                                           isOwn: messageRow.isOwn,
                                           canReply: viewModel.canReply(to: message),
                                           canDelete: viewModel.canDelete(message),
                                           pinning: viewModel.pinning(of: message),
                                           canRetractVote: viewModel.canRetractVote(in: message))
        let bubble = MessageBubble(row: messageRow,
                                   profile: viewModel.profile(of: messageRow),
                                   loader: viewModel.attachmentLoader,
                                   isQuoteDeleted: message.replyTo.map(viewModel.quoteIsDeleted) ?? false,
                                   retiringTime: retiringTime,
                                   onTapQuote: onTapQuote,
                                   onTapAttachment: onTapAttachment,
                                   onOpenFile: onOpenFile,
                                   onVote: { optionIDs in Task { await viewModel.vote(in: message, for: optionIDs) } },
                                   onShowVoters: { onShowVoters(message) })
            .messageHighlight(highlightedMessageID == message.id)
        if items.hasEnabledItems {
            bubble.contextMenu {
                MessageContextMenu(items: items,
                                   row: messageRow,
                                   viewModel: viewModel,
                                   onReport: { onReport(viewModel.reportTarget(for: message)) },
                                   onBlock: { onBlock(messageRow) })
            }
        } else {
            bubble
        }
    }
}

private extension View {
    /// The accent wash on the message a quote led to; animated in and out.
    func messageHighlight(_ isOn: Bool) -> some View {
        background(Color.lilyAccent.opacity(isOn ? DesignTokens.Opacity.messageHighlight : 0),
                   in: .rect(cornerRadius: DesignTokens.Radius.md))
            .animation(.easeOut(duration: DesignTokens.Duration.normal), value: isOn)
    }
}
