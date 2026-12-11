import Foundation

nonisolated extension AppBranding {
    /// What VoiceOver reads where content is still on its way (`LoadingSpace`); nothing on screen says it.
    static var loading: String { localized("Loading") }
}
