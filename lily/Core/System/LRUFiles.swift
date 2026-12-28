import Foundation

/// The file work of a cache directory whose least recently used files go first: "used" is a file's modification
/// date, bumped on every hit (the file system's access date is not kept reliably). Free of any actor, so a cache
/// runs it on a detached task.
nonisolated enum LRUFiles {
    struct Eviction: Sendable {
        let removed: Int
        let removedBytes: Int
        let failed: Int
    }

    /// `data` at `url`, in place of whatever was there, the directory made on the way.
    static func write(_ data: Data, to url: URL, usedAt: Date) throws {
        try prepareSlot(at: url)
        try data.write(to: url, options: .atomic)
        touch(url, usedAt: usedAt)
    }

    /// A copy of `source` at `url`, in place of whatever was there, the directory made on the way.
    static func copy(_ source: URL, to url: URL, usedAt: Date) throws {
        try prepareSlot(at: url)
        try FileManager.default.copyItem(at: source, to: url)
        touch(url, usedAt: usedAt)
    }

    /// The file's "last used" is its modification date; a date the file system will not take is no reason to fail a
    /// hit or a store.
    static func touch(_ url: URL, usedAt: Date) {
        try? FileManager.default.setAttributes([.modificationDate: usedAt], ofItemAtPath: url.diskPath)
    }

    /// Oldest first, until the rest fits.
    static func evict(in directory: URL, limitBytes: Int) -> Eviction {
        evict(cachedFiles(in: directory), limitBytes: limitBytes)
    }

    /// The sweep over a listing. A file that will not go counts as failed and keeps its bytes in the total, so one
    /// stuck file neither stops the sweep nor passes for gone; a file already gone (a concurrent sweep, or the system
    /// purging Caches) comes off the total and counts as neither.
    static func evict(_ listing: [Entry], limitBytes: Int) -> Eviction {
        var entries = listing
        var total = entries.reduce(0) { $0 + $1.size }
        var removed = 0
        var removedBytes = 0
        var failed = 0
        while total > limitBytes, !entries.isEmpty {
            let oldest = entries.removeFirst()
            do {
                try FileManager.default.removeItem(at: oldest.url)
                total -= oldest.size
                removed += 1
                removedBytes += oldest.size
            } catch {
                if FileManager.default.fileExists(atPath: oldest.url.diskPath) {
                    failed += 1
                } else {
                    total -= oldest.size
                }
            }
        }
        return Eviction(removed: removed, removedBytes: removedBytes, failed: failed)
    }

    struct Entry {
        let url: URL
        let size: Int
        let usedAt: Date
    }

    /// Every cached file, least recently used first.
    static func cachedFiles(in directory: URL) -> [Entry] {
        let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey]
        let urls = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys)) ?? []
        return urls.compactMap { url in
            guard let values = try? url.resourceValues(forKeys: Set(keys)) else { return nil }
            return Entry(url: url, size: values.fileSize ?? 0, usedAt: values.contentModificationDate ?? .distantPast)
        }
        .sorted { $0.usedAt < $1.usedAt }
    }

    private static func prepareSlot(at url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.removeItemIfPresent(at: url)
    }
}
