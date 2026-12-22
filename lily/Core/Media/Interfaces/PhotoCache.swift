import Foundation

/// The bytes of photos the device has shown, keyed by address: a photo's address never changes what it serves, so
/// a hit is good for as long as the file stays. Photos are public, so the cache outlives a session.
protocol PhotoCache: AnyObject {
    /// The cached file, or `nil`; a hit counts as a use, so the least recently used files are the ones evicted.
    func fileURL(for address: URL) -> URL?
    /// Keeps downloaded bytes and answers where they are.
    @discardableResult
    func store(_ data: Data, for address: URL) async throws -> URL
    /// Drops what is kept for an address: a file that would not decode.
    func remove(_ address: URL)
    /// Copies a file on the device in (a photo just uploaded) and answers where the copy is.
    @discardableResult
    func store(copying fileURL: URL, for address: URL) async throws -> URL
}
