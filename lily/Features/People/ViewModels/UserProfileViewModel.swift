import Foundation
import Observation

/// Another person's profile and the one action on it: opening the direct conversation, which lands in Mine at once and
/// whose chat is pushed on the stack the profile is on, so Back returns here. The caller's own profile shows no button.
@Observable
final class UserProfileViewModel {
    enum State: Equatable {
        case loading
        case loaded(UserProfile)
        /// The popup said what went wrong; the screen offers to try again.
        case failed
    }

    let destination: UserProfileDestination
    private(set) var state: State = .loading
    /// The conversation whose chat the view pushes; SwiftUI clears it when the reader comes back.
    var openedConversation: SportGroup?

    private let repository: any UserRepository
    private let identity: any IdentityProvider
    private let conversations: any ConversationStarting
    private let errorCenter: ErrorCenter
    private let logger: any Logging
    private var hasLoggedOpen = false

    init(destination: UserProfileDestination,
         repository: any UserRepository,
         identity: any IdentityProvider,
         conversations: any ConversationStarting,
         errorCenter: ErrorCenter,
         logger: any Logging) {
        self.destination = destination
        self.repository = repository
        self.identity = identity
        self.conversations = conversations
        self.errorCenter = errorCenter
        self.logger = logger
    }

    var userID: String { destination.userId }

    /// The name the row that opened the profile carried, until the profile answers with the current one.
    var displayName: String { profile?.displayName ?? destination.displayName }
    /// Their photo once the profile answered; the circle holds their initials until then.
    var avatar: RemotePhoto? { profile?.avatar }

    var profile: UserProfile? {
        if case .loaded(let profile) = state { return profile }
        return nil
    }

    /// The state without its profile: what the screen's fade runs on, so a profile reloaded in place is no new
    /// phase and its rows stay as they are.
    var phase: LoadPhase {
        switch state {
        case .loading: .waiting
        case .loaded: .arrived
        case .failed: .failed
        }
    }

    var isSelf: Bool { identity.currentUserID == userID }

    /// Anyone signed in may write to anyone but themselves, except from the conversation with them: that chat is one
    /// Back away and "Message" would only push it again (the group detail hides "Open chat" from its chat the same way).
    /// Without the chat feature there is no conversation to open, so the button is not offered.
    var canMessage: Bool {
        AppConfig.FeatureFlags.chat && identity.currentUserID != nil && !isSelf && destination.context == .standalone
    }

    /// A profile photo may be reported by anyone signed in but the person it shows, while there is one.
    var canReportPhoto: Bool { identity.currentUserID != nil && !isSelf && avatar != nil }

    var photoReportTarget: ReportTarget { .avatar(of: userID) }

    /// Loads the profile, or reloads it when the view's task restarts on the way back from a pushed group; a profile
    /// already on screen stays while the request runs and when it fails, as the event detail keeps its participants.
    func load() async {
        logOpenOnce()
        if profile == nil { state = .loading }
        do {
            state = .loaded(try await repository.profile(userID: userID))
        } catch {
            guard !AppError.isCancellation(error) else { return }
            logger.error(.groups, "Loading profile \(userID) failed: \(error)")
            if profile == nil { state = .failed }
            errorCenter.report(error)
        }
    }

    /// The conversation goes into Mine before its chat opens (`ConversationStarting`), and the chat is pushed on this
    /// stack, so Back returns to the profile rather than to the Chats list. The starter opens one at a time, so a
    /// second tap while one is opening is dropped there.
    func message() async {
        guard canMessage else { return }
        if let conversation = await conversations.start(with: userID) { openedConversation = conversation }
    }

    /// One line per screen instance, however often the view's task restarts.
    private func logOpenOnce() {
        guard !hasLoggedOpen else { return }
        hasLoggedOpen = true
        logger.info(.groups, "Profile \(userID) opened")
    }
}
