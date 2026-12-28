import SwiftUI

extension EmptyStateView {
    /// The failed state of a screen of the feature: the route's fallback title, whatever cause the popup named,
    /// over the line that says how to try again here, and the retry.
    static func loadFailed(for fallback: AppError, retry: @escaping () async -> Void) -> EmptyStateView {
        loadFailed(titled: ErrorMessageMapper.message(for: fallback).title, retry: retry)
    }

    /// The same under a title of the screen's own.
    static func loadFailed(titled title: String, retry: @escaping () async -> Void) -> EmptyStateView {
        .loadFailed(title: title, message: AppBranding.Groups.loadFailedMessage, actionTitle: AppBranding.Groups.tryAgain) {
            Task { await retry() }
        }
    }
}
