import Foundation

/// Client-side checks before credentials leave the device. The email rule mirrors what Laurel's `@Email` refuses
/// (whitespace, a second `@`, a local part over `AppConfig.Auth.emailLocalPartMaxLength` UTF-16 units, a domain
/// without a dot inside), so an address that passes here is never a 400 at the contact form. The password rule is
/// the pool's own, so a password that passes here is not one it refuses unseen; Cognito remains the authority for
/// sign-in.
nonisolated enum CredentialsValidator {
    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmed
        guard trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return false }
        guard let at = trimmed.firstIndex(of: "@"), at != trimmed.startIndex, trimmed.lastIndex(of: "@") == at else {
            return false
        }
        guard String(trimmed[..<at]).wireLength <= AppConfig.Auth.emailLocalPartMaxLength else { return false }
        let domain = trimmed[trimmed.index(after: at)...]
        guard let dot = domain.firstIndex(of: "."), dot != domain.startIndex else { return false }
        return dot < domain.index(before: domain.endIndex)
    }

    /// What the pool refuses in a password whatever its policy says, beside the policy's length (rose's `auth.ts`:
    /// eight characters, no character classes).
    enum PasswordFault: Equatable, Sendable {
        case tooShort
        /// White space at either end, as the pool reads it (`AppConfig.Auth.passwordEdgeWhitespace`): it takes
        /// spaces inside a password only.
        case edgeWhitespace
        /// Over `AppConfig.Auth.maximumPasswordLength` UTF-16 units.
        case tooLong
    }

    /// The first thing wrong with `password`, `nil` for one the pool takes. Nothing typed yet is too short only.
    static func passwordFault(in password: String) -> PasswordFault? {
        let ends = [password.unicodeScalars.first, password.unicodeScalars.last].compactMap(\.self)
        if ends.contains(where: AppConfig.Auth.passwordEdgeWhitespace.contains) { return .edgeWhitespace }
        if password.wireLength > AppConfig.Auth.maximumPasswordLength { return .tooLong }
        return password.count < AppConfig.Auth.minimumPasswordLength ? .tooShort : nil
    }

    static func isValidPassword(_ password: String) -> Bool {
        passwordFault(in: password) == nil
    }
}
