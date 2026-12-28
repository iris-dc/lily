import Foundation

/// Client-side checks before credentials leave the device. The email rule is the one Laurel's `@Email` (Hibernate
/// Validator) applies, read scalar by scalar as its patterns read code points, so an address that passes here is
/// not a 400 at the contact form: a local part of dot-separated atoms, at most
/// `AppConfig.Auth.emailLocalPartMaxLength` UTF-16 units; a domain of dot-separated labels, none empty, none
/// starting or ending in a hyphen, none over `emailLabelMaxLength`. Three things the backend takes are refused
/// here on purpose, as what nobody types for an address they can be reached at: white space, a quoted local part
/// and a domain without a dot or in brackets. What only the backend's IDNA tables decide of a label outside
/// ASCII (whether it encodes into `emailLabelMaxLength` characters, a code point they do not know) stays its
/// own. The password rule is the pool's own, so a password that passes here is not one it refuses unseen;
/// Cognito remains the authority for sign-in.
nonisolated enum CredentialsValidator {
    static func isValidEmail(_ email: String) -> Bool {
        let trimmed = email.trimmed
        guard trimmed.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return false }
        let parts = Array(trimmed.unicodeScalars).split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        return isLocalPart(parts[0]) && isDomain(parts[1])
    }

    /// Atoms between single dots, none empty: no dot first, last or doubled.
    private static func isLocalPart(_ scalars: ArraySlice<Unicode.Scalar>) -> Bool {
        guard wireLength(of: scalars) <= AppConfig.Auth.emailLocalPartMaxLength else { return false }
        return scalars.split(separator: ".", omittingEmptySubsequences: false).allSatisfy { atom in
            !atom.isEmpty && atom.allSatisfy { $0 == "-" || isAtomScalar($0) }
        }
    }

    /// Labels between single dots, at least two, none empty: no dot first, last or doubled.
    private static func isDomain(_ scalars: ArraySlice<Unicode.Scalar>) -> Bool {
        let labels = scalars.split(separator: ".", omittingEmptySubsequences: false)
        guard labels.count > 1, wireLength(of: scalars) <= AppConfig.Auth.emailDomainMaxLength else { return false }
        return labels.allSatisfy(isLabel)
    }

    /// Hyphens stand inside a label only.
    private static func isLabel(_ label: ArraySlice<Unicode.Scalar>) -> Bool {
        guard let first = label.first, let last = label.last, isAtomScalar(first), isAtomScalar(last) else { return false }
        guard wireLength(of: label) <= AppConfig.Auth.emailLabelMaxLength else { return false }
        return label.allSatisfy { $0 == "-" || isAtomScalar($0) }
    }

    private static func isAtomScalar(_ scalar: Unicode.Scalar) -> Bool {
        if scalar.isASCII {
            return scalar.properties.isAlphabetic || ("0"..."9").contains(scalar)
                || AppConfig.Auth.emailAtomMarks.unicodeScalars.contains(scalar)
        }
        return AppConfig.Auth.emailWideScalars.contains(scalar.value)
    }

    private static func wireLength(of scalars: ArraySlice<Unicode.Scalar>) -> Int {
        scalars.reduce(0) { $0 + UTF16.width($1) }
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
