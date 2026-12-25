import Testing
@testable import lily

struct CredentialsValidatorTests {
    @Test(arguments: ["a@b.co", "jane.doe@example.com", "  x@y.io  ",
                      String(repeating: "a", count: AppConfig.Auth.emailLocalPartMaxLength) + "@example.com"])
    func acceptsPlausibleEmails(email: String) {
        #expect(CredentialsValidator.isValidEmail(email))
    }

    @Test(arguments: ["", "plain", "@nouser.com", "user@", "user@nodot", "user@.com", "user@dot.",
                      "ja ne@example.com", "jane@exam ple.com", "jane@\nexample.com",
                      "jane@@example.com", "jane@doe@example.com"])
    func rejectsMalformedEmails(email: String) {
        #expect(!CredentialsValidator.isValidEmail(email))
    }

    /// Laurel's `@Email` measures the local part as Java's `String.length()` does, in UTF-16 units: an emoji is two.
    @Test func aLocalPartIsCappedAtSixtyFourUnitsAsTheBackendCountsThem() {
        let cap = AppConfig.Auth.emailLocalPartMaxLength
        #expect(!CredentialsValidator.isValidEmail(String(repeating: "a", count: cap + 1) + "@example.com"))
        #expect(CredentialsValidator.isValidEmail(String(repeating: "a", count: cap - 2) + "😀@example.com"),
                "62 letters and an emoji are 64 units")
        #expect(!CredentialsValidator.isValidEmail(String(repeating: "a", count: cap - 1) + "😀@example.com"),
                "63 letters and an emoji are 64 characters by `count` but 65 units: the backend's measure decides")
    }

    @Test func passwordLengthFollowsConfig() {
        let minimum = AppConfig.Auth.minimumPasswordLength
        #expect(CredentialsValidator.isValidPassword(String(repeating: "x", count: minimum)))
        #expect(!CredentialsValidator.isValidPassword(String(repeating: "x", count: minimum - 1)))
    }

    /// What the pool refuses whatever its policy: white space at either end (inside is fine) and more than its
    /// longest password, counted in UTF-16 units.
    @Test func aPasswordThePoolWouldRefuseUnseenIsRefusedHere() {
        let longest = AppConfig.Auth.maximumPasswordLength
        #expect(CredentialsValidator.isValidPassword("with a space inside"))
        #expect(CredentialsValidator.passwordFault(in: "trailing-space ") == .edgeWhitespace)
        #expect(CredentialsValidator.passwordFault(in: " leading-space") == .edgeWhitespace)
        #expect(CredentialsValidator.passwordFault(in: "a-tab-at-the-end\t") == .edgeWhitespace)
        #expect(CredentialsValidator.passwordFault(in: "a-line-end-at-the-end\r\n") == .edgeWhitespace)
        #expect(CredentialsValidator.passwordFault(in: "\u{0B}a-vertical-tab-first") == .edgeWhitespace)
        // The pool reads white space the ASCII way: any other character may begin or end a password.
        #expect(CredentialsValidator.passwordFault(in: "a-no-break-space-last\u{00A0}") == nil)
        #expect(CredentialsValidator.passwordFault(in: "\u{2003}an-em-space-first") == nil)
        #expect(CredentialsValidator.isValidPassword(String(repeating: "x", count: longest)))
        #expect(CredentialsValidator.passwordFault(in: String(repeating: "x", count: longest + 1)) == .tooLong)
        #expect(CredentialsValidator.passwordFault(in: String(repeating: "😀", count: longest / 2 + 1)) == .tooLong,
                "an emoji is two units on the wire")
        #expect(CredentialsValidator.passwordFault(in: "") == .tooShort)
        #expect(CredentialsValidator.passwordFault(in: "short") == .tooShort)
    }
}
