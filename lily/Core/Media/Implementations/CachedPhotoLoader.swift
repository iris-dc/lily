import UIKit

/// The photo loader: decoded pictures in memory (dropped under pressure, within a budget of bytes), bytes on disk
/// (`PhotoCache`), one decode per address and side and one download per address, however many rows ask and at
/// however many sides. A failure is quiet: the view keeps the initials, a warning names the photo by its file
/// name, never by its address.
final class CachedPhotoLoader: PhotoLoading {
    private let cache: any PhotoCache
    private let fetcher: any PhotoFetching
    private let logger: any Logging
    private let memory = NSCache<NSString, UIImage>()
    /// The decodes in flight, by address and side: a second asker joins the first.
    private var loads: [String: Task<UIImage?, Never>] = [:]
    /// The files on their way to the disk, by address: a download, or the copy of a photo just uploaded. Whoever
    /// needs the file meanwhile waits for it and never downloads beside it.
    private var arrivals: [URL: Task<URL, any Error>] = [:]

    init(cache: any PhotoCache, fetcher: any PhotoFetching, logger: any Logging) {
        self.cache = cache
        self.fetcher = fetcher
        self.logger = logger
        memory.countLimit = AppConfig.Media.memoryCacheCount
        memory.totalCostLimit = AppConfig.Media.memoryCacheBytes
    }

    func memoryImage(for address: URL, side: Int) -> UIImage? {
        memory.object(forKey: key(address, side) as NSString)
    }

    func image(for address: URL, side: Int) async -> UIImage? {
        if let image = memoryImage(for: address, side: side) { return image }
        let key = key(address, side)
        if let load = loads[key] { return await load.value }
        let load = Task { [self] in
            defer { loads[key] = nil }
            return await decoded(address, side: side, key: key)
        }
        loads[key] = load
        return await load.value
    }

    /// Both copies are announced before the first wait, the small one first since it is what lists draw: a view
    /// that asks for the new address at once waits for the copy and downloads nothing.
    func keep(_ uploaded: PreparedPhoto, as photo: RemotePhoto) async {
        let copies = [(uploaded.thumbnailURL, photo.thumbUrl), (uploaded.fileURL, photo.url)].map { source, address in
            arrive(at: address) { [cache] in try await cache.store(copying: source, for: address) }
        }
        for copy in copies {
            do {
                _ = try await copy.value
            } catch {
                let name = photo.url.lastPathComponent
                logger.warning(.cache, "Photo \(name) not kept after upload: \(error.localizedDescription)")
            }
        }
    }

    private func decoded(_ address: URL, side: Int, key: String) async -> UIImage? {
        do {
            let image = try await picture(at: address, side: side)
            memory.setObject(image, forKey: key as NSString, cost: image.cgImage.map { $0.bytesPerRow * $0.height } ?? 0)
            return image
        } catch {
            logger.warning(.cache, "Photo \(address.lastPathComponent) unavailable: \(error.localizedDescription)")
            return nil
        }
    }

    /// The picture from its file. A file that will not decode (swept away under the reader, or a body that was
    /// no picture) is dropped and the photo fetched once more.
    private func picture(at address: URL, side: Int) async throws -> UIImage {
        let kept = try await file(for: address)
        do {
            return try await ImageFile.load(kept, maxDimension: side)
        } catch {
            logger.debug(.cache, "Photo cache file unreadable; fetching again")
            cache.remove(address)
            return try await ImageFile.load(try await file(for: address), maxDimension: side)
        }
    }

    private func file(for address: URL) async throws -> URL {
        if let arrival = arrivals[address] { return try await arrival.value }
        if let file = cache.fileURL(for: address) {
            logger.debug(.cache, "Photo cache hit")
            return file
        }
        logger.debug(.cache, "Photo cache miss")
        return try await arrive(at: address) { [cache, fetcher] in
            try await cache.store(try await fetcher.bytes(at: address), for: address)
        }.value
    }

    /// Registers a file's arrival under its address until it is there, or has failed.
    private func arrive(at address: URL, _ work: @escaping () async throws -> URL) -> Task<URL, any Error> {
        let arrival = Task { [self] in
            defer { arrivals[address] = nil }
            return try await work()
        }
        arrivals[address] = arrival
        return arrival
    }

    private func key(_ address: URL, _ side: Int) -> String {
        "\(side) \(address.absoluteString)"
    }
}
