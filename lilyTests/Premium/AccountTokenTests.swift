import Foundation
import Testing
@testable import lily

/// The token is a contract with Laurel, which derives the same before it grants a purchase: the vectors here are
/// pinned in its tests too.
struct AccountTokenTests {
    @Test func aUserIDThatIsAUUIDIsItsOwnToken() throws {
        let id = "5E2F8A10-3C4B-4D6E-9F70-1A2B3C4D5E6F"
        let token = try #require(UUID(uuidString: id))

        #expect(AccountToken.token(for: id) == token)
        #expect(AccountToken.token(for: id.lowercased()) == token)
    }

    @Test(arguments: [("apple-tester", "d9015b80-d9ca-3b8b-8cb5-61350949f7be"),
                      ("local-dev", "29ad1dc8-6853-37ac-9e7e-9e1b0d1f661c")])
    func anyOtherIDGetsItsNameBasedUUID(id: String, expected: String) {
        #expect(AccountToken.token(for: id).uuidString.lowercased() == expected)
    }

    @Test func twoAccountsNeverShareAToken() {
        #expect(AccountToken.token(for: "apple-tester") != AccountToken.token(for: "apple-tester-2"))
    }
}
