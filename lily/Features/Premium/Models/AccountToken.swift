import CryptoKit
import Foundation

/// The token a purchase is made under, so the App Store's signed transaction names the account it was bought for
/// and the backend hands Premium to nobody else. The backend derives the same: the user id itself when it is a
/// UUID, as every Cognito `sub` is, else the name-based UUID of its UTF-8 bytes (version 3, no namespace, Java's
/// `UUID.nameUUIDFromBytes`).
nonisolated enum AccountToken {
    static func token(for userID: String) -> UUID {
        if let uuid = UUID(uuidString: userID) { return uuid }
        var bytes = Array(Insecure.MD5.hash(data: Data(userID.utf8)))
        bytes[versionIndex] = bytes[versionIndex] & versionMask | versionThree
        bytes[variantIndex] = bytes[variantIndex] & variantMask | variantRFC
        return UUID(uuid: (bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
                           bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]))
    }

    private static let versionIndex = 6
    private static let versionMask: UInt8 = 0x0f
    private static let versionThree: UInt8 = 0x30
    private static let variantIndex = 8
    private static let variantMask: UInt8 = 0x3f
    private static let variantRFC: UInt8 = 0x80
}
