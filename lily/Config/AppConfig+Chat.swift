import Foundation

nonisolated extension AppConfig {
    /// Chat: message limits, paging and the in-memory room cache.
    ///
    /// Resume budget: a naive foreground would fetch every room, `Groups.maxMemberships` (50) requests against a
    /// per-user burst of 40; the resume protocol subscribes first and catches up only the rooms whose epoch or newest
    /// message moved, `maxConcurrentCatchUps` at a time, and stays under five requests.
    enum Chat {
        static let messageMaxLength = 2000
        /// The addresses a message's text links: the web alone, so a tap never dials or mails.
        static let linkSchemes: Set<String> = ["http", "https"]
        /// How many messages' linked text is kept (`MessageLinks`): a few screens of a busy room.
        static let linkedTextCacheSize = 500
        /// The composer shows the remaining count from here.
        static let counterThreshold = 1800
        static let historyPageSize = 50
        static let catchUpPageSize = 200
        static let maxCatchUpPages = 3
        /// A read of a room runs once, and once more when the room's subscription was confirmed while it ran.
        static let maxCatchUpPasses = 2
        static let maxConcurrentCatchUps = 3
        /// How many rooms the Chats list warms with their first page when it appears — the first of Mine's order
        /// that hold no cached history — so a room opens on its rows instead of waiting for them; a warmed or opened
        /// room costs nothing on later appearances. Kept at the resume budget's scale above.
        static let preloadedRoomCount = 5
        /// A room whose warm-up failed is not asked again before this has passed: one request per room per interval
        /// against a dead backend, not one per tab visit.
        static let preloadRetryInterval: TimeInterval = 60
        /// Newest messages kept per room in memory.
        static let roomCacheLimit = 300
        /// One sender's messages within this window are drawn as one run.
        static let groupingWindow: TimeInterval = 300
        /// Geometry reports this close to the first of a frame are one frame's layout passes (`ArrivalMotion`): the
        /// screen shows only the last, and a 120 Hz frame lasts 8 ms.
        static let transcriptFrameWindow: TimeInterval = 0.004
        /// How long after the transcript appears every geometry report is logged at debug: the open, when the lazy stack
        /// corrects its estimates and the composer's inset arrives.
        static let transcriptOpeningLogWindow: TimeInterval = 2
        /// How long a tapped picture waits for its full version before the viewer opens on the thumbnail: a picture on
        /// the device decodes well within it, so the viewer opens sharp; a download past it lands in the open viewer.
        static let viewerPreloadWait: Duration = .milliseconds(500)
        /// How long a tapped picture waits for the keyboard to finish going down, so the viewer opens from where the
        /// tile ends up rather than from a tile still moving.
        static let viewerKeyboardWait: Duration = .milliseconds(400)
        /// A room opened without its history shows its first page once its push has ended and its layout has gone this
        /// long without a change (`FirstPageReveal`), or after `firstPageRevealLimit` whatever either does.
        static let firstPageRevealQuiet: Duration = .milliseconds(120)
        static let firstPageRevealLimit: Duration = .milliseconds(700)
        static let readMarkFlushInterval: TimeInterval = 60
        static let mockEchoDelay: Duration = .milliseconds(200)
        static let mockAutoReplyDelay: Duration = .seconds(1.5)
        /// How long the composer stays closed after a 429 that named no `Retry-After`.
        static let rateLimitCooldownFallback: TimeInterval = 10
        /// Rows of the mock chat: this many text messages per joined group, plus one system row.
        static let mockMessagesPerRoom = 12
        /// Rows per mock room under `-mock-chat-replies`: deep enough to page and to scroll for dropped frames.
        static let mockLongRoomMessages = 300
        /// How many deleted messages a mock catch-up page names before it says it left some out; the backend's
        /// `chat.deleted-ids-per-page`.
        static let mockDeletedIDsPerPage = 200
        /// A mock send whose text starts with this fails with a lost connection, so the failed bubble can be tried by hand.
        static let mockFailingPrefix = "!fail"
        /// How often the composer's cooldown caption counts down.
        static let cooldownTick: Duration = .seconds(1)
        /// A reply quotes this much of the original's text (UTF-16 units, cut at a character); Laurel's
        /// `chat.reply-excerpt-length` says the same, so the preview matches what the backend stores.
        static let replyExcerptLength = 120
        /// How many older pages a tap on a quote may load to bring the original on screen.
        static let maxReplyLookupPages = 3
    }
}

nonisolated extension AppConfig.API.Paths {
    static func messages(id: String) -> String {
        "\(group(id: id))/messages"
    }

    static func message(id: String, messageID: String) -> String {
        "\(messages(id: id))/\(messageID)"
    }

    static func read(id: String) -> String {
        "\(group(id: id))/read"
    }
}

nonisolated extension AppConfig.API.Query {
    static let before = "before"
    static let after = "after"
}

nonisolated extension AppConfig.API.Headers {
    static let retryAfter = "Retry-After"
}

nonisolated extension AppConfig.LaunchArguments {
    /// Makes the mock chat answer every sent message after `Chat.mockAutoReplyDelay`; never passed by the UI tests.
    static let mockChatReplies = "-mock-chat-replies"
}
