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

    /// Laurel's `@Email` measures the local part as Java's `String.length()` does, in UTF-16 units: a character
    /// outside ASCII that it takes is one.
    @Test func aLocalPartIsCappedAtSixtyFourUnitsAsTheBackendCountsThem() {
        let cap = AppConfig.Auth.emailLocalPartMaxLength
        #expect(!CredentialsValidator.isValidEmail(String(repeating: "a", count: cap + 1) + "@example.com"))
        #expect(CredentialsValidator.isValidEmail(String(repeating: "a", count: cap - 1) + "é@example.com"))
        #expect(!CredentialsValidator.isValidEmail(String(repeating: "a", count: cap) + "é@example.com"))
    }

    /// What Hibernate Validator 9.1.3, the library behind Laurel's `@Email`, refuses: each address here was put
    /// to its `AbstractEmailValidator` and came back refused. Every one of them passed the app's check before
    /// and earned the contact form a 400 with no hint at the field.
    @Test(arguments: ["jane@gmail.com.", "jane@gmail..com", "jane..doe@gmail.com", ".jane@gmail.com", "jane.@gmail.com",
                      "jane,doe@gmail.com", "jane;doe@gmail.com", "jane(doe)@gmail.com", "jane<doe>@gmail.com",
                      "jane\"doe@gmail.com", "jane:doe@gmail.com", "jane[doe]@gmail.com", "jane\\doe@gmail.com",
                      "jane@-example.com", "jane@example-.com", "jane@example.com-", "jane@example.-com",
                      "jane@example,com", "jane@example.com,", "jane@example.com;", "jane@(example).com",
                      "jane@exam:ple.com", "jane@exam<ple.com", "jane@exam\\ple.com", "jane@exam\"ple.com",
                      "jane@exam[ple.com", "jane@a.b.", "😀@example.com", "jane😀@example.com", "jane@😀.com",
                      "jane@exa😀mple.com", "jane@" + String(repeating: "b", count: 64) + ".com"])
    func refusesWhatTheBackendsValidatorRefuses(email: String) {
        #expect(!CredentialsValidator.isValidEmail(email))
    }

    /// What the same validator takes, and so does the app: the marks an atom may hold, a hyphen at an atom's
    /// either end and inside a label, one letter after the last dot, letters outside ASCII in both halves.
    @Test(arguments: ["jane+tag@gmail.com", "jane_doe@gmail.com", "-jane@gmail.com", "jane-@gmail.com",
                      "jane!#$%&'*+/=?^_`{|}~x@gmail.com", "JANE@EXAMPLE.COM", "jane@exa_mple.com", "jane@exa--mple.com",
                      "jane@example.c", "jane@123.45.67.89", "jane@exam!ple.com", "jane%doe@example.com",
                      "jane@example.com/", "jane@example.com?x=1", "jane@münchen.de", "имя@почта.рф", "jäne@example.com",
                      "jane@例え.jp", "jane@xn--mnchen-3ya.de", "jane@sub.example.co.uk",
                      "jane@" + String(repeating: "b", count: 63) + ".com"])
    func acceptsWhatTheBackendsValidatorTakes(email: String) {
        #expect(CredentialsValidator.isValidEmail(email))
    }

    /// The backend's validator takes these; the app refuses them on purpose, as nothing a person types for an
    /// address they can be reached at.
    @Test(arguments: ["jane@gmail", "jane@localhost", "\"jane\"@gmail.com", "jane@[123.45.67.89]", "jane@[IPv6:2001:db8::1]"])
    func refusesWhatOnlyAMailServerWouldWrite(email: String) {
        #expect(!CredentialsValidator.isValidEmail(email))
    }

    @Test func aDomainIsCappedAsTheBackendCapsIt() {
        let label = String(repeating: "b", count: 63)
        let fits = "jane@" + Array(repeating: label, count: 3).joined(separator: ".") + "." + String(repeating: "c", count: 63)
        #expect(fits.count - 5 == 255 && CredentialsValidator.isValidEmail(fits))
        #expect(!CredentialsValidator.isValidEmail(fits + "c"), "a last label of 64")
        #expect(!CredentialsValidator.isValidEmail("jane@a." + fits.dropFirst(5)), "257 units of domain")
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
