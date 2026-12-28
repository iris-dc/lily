import Foundation

nonisolated extension String {
    /// The text as one path component: itself when it is made of what an id is made of (`AppConfig.PlainName`),
    /// else its digest. A name read off the wire can then never leave the directory it is appended to, and every
    /// id the backend mints names its file as before.
    var asFileName: String {
        let scalars = unicodeScalars
        let isPlain = !scalars.isEmpty && scalars.count <= AppConfig.PlainName.maxLength
            && scalars.allSatisfy(AppConfig.PlainName.characters.contains)
        return isPlain ? self : sha256Hex
    }
}
