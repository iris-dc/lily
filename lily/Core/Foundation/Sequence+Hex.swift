import Foundation

nonisolated extension Sequence where Element == UInt8 {
    /// The bytes in lower-case hex, two digits each: a digest, a device token.
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}
