import Foundation

nonisolated extension AppConfig {
    /// Usage statistics a signed-in user's taps produce (`POST /api/interactions`); guests send nothing.
    enum Statistics {
        /// Buffered interactions are sent as soon as this many have gathered.
        static let batchSize = 10
        /// A smaller batch is sent this long after its first interaction.
        static let flushDelay: Duration = .seconds(30)
        /// The most interactions one flush posts, Laurel's `statistics.max-batch-size`: a longer body is a
        /// `400 VALIDATION_FAILED` for the whole batch. A flush starts at `batchSize`, so the buffer passes this only
        /// when interactions are recorded faster than a flush gets its turn; the oldest beyond it are dropped. A
        /// failed post is dropped too, never buffered again.
        static let maxBuffered = 50
        /// A sign-out flushes what is buffered while the Bearer still goes out, and waits for it this long at most: a
        /// stalled network must not hold the sign-out (`API.requestTimeout` is 15 s).
        static let signOutFlushTimeout: Duration = .seconds(3)
        /// The most type names a `filter_applied` carries, the backend's `FilterSummaryDto.MAX_TYPES`: a longer list is
        /// a `400 VALIDATION_FAILED` for the whole batch, which the recorder drops without retry, so `EventType.known`
        /// must stay within it.
        static let maxFilterTypes = 48
    }
}
