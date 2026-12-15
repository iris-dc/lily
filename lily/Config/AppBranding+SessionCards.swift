import Foundation

nonisolated extension AppBranding.Coaches.Sessions {
    /// The question before a request that still waits is withdrawn, from its card or from its own page; its
    /// message is the one a confirmed session's cancel has, and its answers name the request.
    static var cancelRequestTitle: String { localized("Cancel this request?") }
    static var keepRequest: String { AppBranding.Coaches.Dashboard.keepRequest }
}
