import Foundation
@testable import lily

extension ShellPlaceKeeper {
    /// The shell's place check over `navigation`, as the composition root builds it, for a suite whose caller
    /// is the fixture user unless it hands in the identity it moves.
    @MainActor
    convenience init(over navigation: AppNavigation,
                     identity: (any IdentityProvider)? = nil,
                     logger: any Logging) {
        self.init(identity: identity ?? FakeIdentityProvider(currentUserID: TestFixtures.user.id),
                  navigation: navigation,
                  logger: logger)
    }
}
