import SwiftUI

/// The root's side of a group chat invite link: the two ways a universal link reaches the app, and the sheet the
/// waiting link asks for (`InviteLinkRouter`), the sign-in for a caller who is not signed in and the join sheet once
/// one is, presented over whatever the shell or the landing shows. A sheet or cover a screen already has up gives
/// way: the system takes it down for the one here. A link that is no invite link is offered to the coach links,
/// which present nothing here: a coach's page is shown on its tab. Either is opened once the launch's session
/// check has settled (`AppDependencies.openLink(_:)`).
private struct InviteLinkPresenter: ViewModifier {
    let dependencies: AppDependencies

    private var router: InviteLinkRouter { dependencies.inviteLinks }
    private var session: SessionController { dependencies.sessionController }

    func body(content: Content) -> some View {
        // Read here, so the body follows the link and the session; the bindings below only hand the values on.
        let needsSignIn = router.needsSignIn(in: session.state)
        let joinable = router.joinable(in: session.state)
        return content
            .onOpenURL { dependencies.receiveLink($0) }
            .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { activity in
                if let url = activity.webpageURL { dependencies.receiveLink(url) }
            }
            // The sheet closes itself once a user is signed in; the state is read then, so that close keeps the link.
            .sheet(isPresented: Binding(get: { needsSignIn },
                                        set: { if !$0 { router.signInDismissed(in: session.state) } })) {
                SignInSheet(session: session,
                            errorCenter: dependencies.errorCenter,
                            language: dependencies.language.language)
            }
            .sheet(item: Binding(get: { joinable }, set: { if $0 == nil { router.drop() } })) { pending in
                JoinGroupChatSheet(viewModel: dependencies.makeJoinGroupChatViewModel(for: pending.link) { chat in
                    dependencies.navigation.open(chat: chat)
                }, errorCenter: dependencies.errorCenter)
                    // The sheet keeps its view model in state: another link while it is up must start a new one, or
                    // the sheet would go on showing, and joining, the first link's chat.
                    .id(pending.id)
            }
    }
}

extension View {
    /// On the root: takes the links the app is opened with and presents an invite link's sheets. What makes a
    /// coach's share sheet is handed down from here too (`coachSharing(dependencies:)`): this is the one place
    /// over every screen that is given the root's dependencies.
    func inviteLinkSheets(dependencies: AppDependencies) -> some View {
        modifier(InviteLinkPresenter(dependencies: dependencies))
            .coachSharing(dependencies: dependencies)
    }
}
