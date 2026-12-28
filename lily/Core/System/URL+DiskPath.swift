import Foundation

nonisolated extension URL {
    /// The path as the file system holds it, which is what `FileManager`'s path calls take. `path()` answers it
    /// percent-encoded, so a folder with a space or a letter outside ASCII would be asked about under another name.
    var diskPath: String { path(percentEncoded: false) }
}
