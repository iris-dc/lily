import SwiftUI

extension EmptyStateView {
    /// What both invite link sheets draw when the link could not be read: the routes' fallback words over the retry.
    static func inviteLinkFailed(retry: @escaping () async -> Void) -> EmptyStateView {
        let failure = ErrorMessageMapper.message(for: .inviteLinkUnavailable)
        return .loadFailed(title: failure.title, message: failure.body, actionTitle: AppBranding.Groups.tryAgain) {
            Task { await retry() }
        }
    }
}
