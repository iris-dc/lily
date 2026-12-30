import Foundation

/// Turns a room's messages into rows: blocked senders and rows of a kind this build does not know hidden, system
/// notes centred, day dividers between days, one sender's messages within `groupingWindow` drawn as a run, the
/// caller's unsent messages at the end, a run of their own that continues the caller's, one on a new day behind its
/// day divider. Pure, so the rules are tested without a view.
nonisolated enum ChatTimeline {
    struct Input: Equatable {
        var messages: [ChatMessage]
        var pending: [PendingMessage] = []
        var blockedUserIDs: Set<String> = []
        /// The roster, for live names.
        var members: [GroupMember] = []
        var currentUserID: String?
        var groupingWindow: TimeInterval = AppConfig.Chat.groupingWindow
        var calendar = Calendar.autoupdatingCurrent
        /// Whether the build carries the coaches feature: without it a session's rows and a pack's are kinds it
        /// does not know.
        var showsBookings = AppConfig.FeatureFlags.coaches
    }

    /// One room's rows, kept until their inputs change: the transcript's body runs once a frame while a row arrives
    /// (every pin writes its scroll position), and rebuilding an unchanged timeline each time was the chat's one
    /// avoidable per-frame cost (over a hundred builds across one open, send and keyboard pass, a handful with
    /// the memo).
    struct Memo {
        private var input: Input?
        private var cached: [ChatRow] = []
        /// How many times the rows were actually built, pinned by the memo's tests.
        private(set) var builds = 0

        mutating func rows(for input: Input) -> [ChatRow] {
            if input == self.input { return cached }
            self.input = input
            cached = ChatTimeline.rows(input)
            builds += 1
            return cached
        }
    }

    static func rows(_ input: Input) -> [ChatRow] {
        let visible = input.messages.filter { isShown($0, input) }
        // A catch-up may hold the stored message before the send's answer confirms the bubble: one row, not two.
        // The caller's own alone: a client id is its sender's, and another member's row may carry the same one.
        let landed = Set(visible.filter { $0.isSent(by: input.currentUserID) }.compactMap(\.clientMessageId))
        let unsent = input.pending.filter { !landed.contains($0.clientMessageID) }
        let names = Dictionary(input.members.map { ($0.userId, $0.displayName) }, uniquingKeysWith: { first, _ in first })
        let photos = Dictionary(input.members.compactMap { member in member.avatar.map { (member.userId, $0) } },
                                uniquingKeysWith: { first, _ in first })
        var rows: [ChatRow] = []
        var previous: ChatMessage?
        for (index, message) in visible.enumerated() {
            if startsDay(after: previous?.sentAt, message.sentAt, input) {
                rows.append(.day(input.calendar.startOfDay(for: message.sentAt)))
            }
            if message.isSystem {
                rows.append(.system(message))
            } else {
                let next = visible.indices.contains(index + 1) ? visible[index + 1] : nil
                let runsOn = next.map { continuesRun(from: message, to: $0, input) }
                    ?? continuesRun(from: message, into: unsent.first, input)
                rows.append(.message(MessageRow(message: message,
                                                isOwn: message.isSent(by: input.currentUserID),
                                                senderName: names[message.senderUserId] ?? message.senderName,
                                                senderPhoto: photos[message.senderUserId],
                                                isFirstInRun: !continuesRun(from: previous, to: message, input),
                                                isLastInRun: !runsOn)))
            }
            previous = message
        }
        rows += unsentRows(unsent, after: previous?.sentAt, input)
        return rows
    }

    /// The unsent messages after the stored ones, one on a new day behind its day divider: the divider arrives with the
    /// bubble, and the stored message replacing it brings the same rows, so the confirmation adds nothing above them.
    private static func unsentRows(_ unsent: [PendingMessage], after lastSentAt: Date?, _ input: Input) -> [ChatRow] {
        var rows: [ChatRow] = []
        var previous = lastSentAt
        for (index, pending) in unsent.enumerated() {
            if startsLaterDay(after: previous, pending.sentAt, input) {
                rows.append(.day(input.calendar.startOfDay(for: pending.sentAt)))
            }
            let next = unsent.indices.contains(index + 1) ? unsent[index + 1] : nil
            rows.append(.pending(pending, isLastInRun: !continuesRun(from: pending, into: next, input)))
            // Never back in time: a send stamped earlier than the row before it leaves the last day opened in place,
            // so a later send cannot open that day a second time.
            previous = max(previous ?? pending.sentAt, pending.sentAt)
        }
        return rows
    }

    /// A blocked sender's rows are hidden, and so is a row of a kind this build does not know, a session's request
    /// or update and a pack's update in a build without coaches (a card that leads to a tab that is not there)
    /// and one that lost its booking or its pack (deleted: a card about nothing): nothing is better than a wrong
    /// line, and the day dividers and runs are judged over what is shown.
    private static func isShown(_ message: ChatMessage, _ input: Input) -> Bool {
        guard !input.blockedUserIDs.contains(message.senderUserId), !message.kind.isUnknown else { return false }
        guard message.kind.isCoachingNote else { return true }
        return input.showsBookings && carriesItsSubject(message)
    }

    /// Whether a row of the coaches feature still says what it is about: a session's row its booking, a pack's
    /// its pack.
    private static func carriesItsSubject(_ message: ChatMessage) -> Bool {
        message.kind.isPackNote ? message.pack != nil : message.booking != nil
    }

    /// The caller's newest message runs on into their first unsent one as it will once that is stored, so the
    /// confirmation moves its time to the new bubble without changing any row's height; a failed one shows its hint
    /// instead of a time, so the message before it keeps its own.
    private static func continuesRun(from message: ChatMessage, into unsent: PendingMessage?, _ input: Input) -> Bool {
        guard let unsent, !unsent.hasFailed, !message.isSystem, message.isSent(by: input.currentUserID) else { return false }
        return unsent.sentAt.timeIntervalSince(message.sentAt) < input.groupingWindow
            && input.calendar.isDate(message.sentAt, inSameDayAs: unsent.sentAt)
    }

    /// Two unsent messages one after the other form a run as they will once stored, so only the last shows the time;
    /// a failed one shows its hint instead, and neither gives its time up nor takes one over.
    private static func continuesRun(from unsent: PendingMessage, into next: PendingMessage?, _ input: Input) -> Bool {
        guard let next, !unsent.hasFailed, !next.hasFailed else { return false }
        return next.sentAt.timeIntervalSince(unsent.sentAt) < input.groupingWindow
            && input.calendar.isDate(unsent.sentAt, inSameDayAs: next.sentAt)
    }

    /// The first message shown, or the first of a new day, starts a day row.
    private static func startsDay(after previous: Date?, _ sentAt: Date, _ input: Input) -> Bool {
        guard let previous else { return true }
        return !input.calendar.isDate(previous, inSameDayAs: sentAt)
    }

    /// An unsent message is stamped by the device's clock, which may run behind the server's: one on an earlier day than
    /// the message before it stays under that day, so no divider repeats a day already shown or goes back in time.
    private static func startsLaterDay(after previous: Date?, _ sentAt: Date, _ input: Input) -> Bool {
        guard let previous else { return true }
        return input.calendar.startOfDay(for: sentAt) > input.calendar.startOfDay(for: previous)
    }

    /// Two consecutive text messages of one sender, close in time and on the same day, form one run.
    private static func continuesRun(from earlier: ChatMessage?, to later: ChatMessage?, _ input: Input) -> Bool {
        guard let earlier, let later, !earlier.isSystem, !later.isSystem else { return false }
        return earlier.senderUserId == later.senderUserId
            && later.sentAt.timeIntervalSince(earlier.sentAt) < input.groupingWindow
            && input.calendar.isDate(earlier.sentAt, inSameDayAs: later.sentAt)
    }
}
