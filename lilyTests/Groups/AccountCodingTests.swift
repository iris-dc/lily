import Foundation
import Testing
@testable import lily

/// `GET /api/me` with and without `attachmentsEnabled`: present on a current backend, read as off when an older one
/// leaves it out.
struct AccountCodingTests {
    @Test func attachmentsEnabledIsReadAndDefaultsToOff() throws {
        let current = try ContractSamples.decode(Account.self, from: ContractSamples.me)
        #expect(current.attachmentsEnabled)

        let older = try ContractSamples.decode(Account.self, from: ContractSamples.minimalMe)
        #expect(!older.attachmentsEnabled && !older.isOperator && older.termsVersion == 1)
    }

    /// The terms fields are read where a backend still sends them and missed nowhere: an answer without them is
    /// an account, not a failed read of `GET /api/me`.
    @Test func anAccountWithoutTheTermsFieldsDecodes() throws {
        let account = try ContractSamples.decode(Account.self, from: ContractSamples.meWithoutTerms)

        #expect(account.userId == "u-1" && account.attachmentsEnabled)
        #expect(account.termsVersion == nil && account.acceptedTermsVersion == nil)
    }

    /// Nothing in the app reads `isOperator`: a backend that stops sending it still answers an account.
    @Test func anAccountWithoutTheIgnoredFieldsDecodes() throws {
        let account = try ContractSamples.decode(Account.self, from: ContractSamples.meWithoutIgnoredFields)

        #expect(account.userId == "u-1" && account.attachmentsEnabled && account.photosEnabled)
        #expect(!account.isOperator && account.termsVersion == nil && account.acceptedTermsVersion == nil)
    }

    @Test func theFlagSurvivesARoundTrip() throws {
        let account = Account.fixture(attachmentsEnabled: true)
        let decoded = try APIJSONCoding.makeDecoder().decode(Account.self, from: APIJSONCoding.makeEncoder().encode(account))

        #expect(decoded == account)
        #expect(!Account.fixture().attachmentsEnabled, "the fixture's default is off, like an older backend")
    }
}
