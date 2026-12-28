import Foundation
import Testing
@testable import lily

/// The export-compliance answer as the build shipped it (the tests run hosted in lily.app): the app says itself
/// that it uses no encryption beyond the exempt kind, so an upload does not wait for the answer to be typed.
/// This reads the Debug build; `ci.sh lint` holds the other configurations to the same setting.
struct ExportComplianceTests {
    private static let key = "ITSAppUsesNonExemptEncryption"

    @Test func theBuildDeclaresThatItUsesNoNonExemptEncryption() throws {
        let declared = try #require(Bundle.main.object(forInfoDictionaryKey: Self.key) as? Bool,
                                    "the key is missing from the generated Info.plist")
        #expect(!declared)
    }
}
