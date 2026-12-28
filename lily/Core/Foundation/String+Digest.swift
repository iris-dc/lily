import CryptoKit
import Foundation

nonisolated extension String {
    /// The SHA-256 of the text's UTF-8 bytes in lower-case hex: a name that stands for the text where the text
    /// itself must not be written (a mark kept on the device, a file's name). A pseudonym, not a secret: whoever
    /// knows the text can check it against the digest.
    var sha256Hex: String {
        SHA256.hash(data: Data(utf8)).hexString
    }
}
