import Foundation
import Testing
@testable import lily

/// The invite link the app was opened with: kept until its sheet is done, behind the sign-in for anyone not signed in.
@MainActor
struct InviteLinkRouterTests {
    private let navigation = AppNavigation()
    private let logger = SpyLogger()
    private let router: InviteLinkRouter
    private let signedIn = SessionState.signedIn(TestFixtures.user)
    private let token = GroupChatInviteLink.fixtureToken
    private let otherToken = "AZaz09_-AZaz09_-AZaz09"

    /// Taking links whatever the build's flags say; the flag gate has a test of its own.
    init() {
        router = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: true)
    }

    private func url(_ token: String) throws -> URL {
        try #require(GroupChatInviteLink.url(carrying: token))
    }

    @Test func nothingWaitsUntilALinkArrives() {
        #expect(router.pending == nil)
        #expect(!router.needsSignIn(in: .signedOut) && !router.needsSignIn(in: .guest))
        #expect(router.joinable(in: signedIn) == nil)
    }

    /// A signed-in caller gets the join sheet for the link; the profile sheet yields to it.
    @Test func aLinkWaitsForTheJoinSheetOfASignedInCaller() throws {
        navigation.isProfilePresented = true
        let link = try url(token)

        #expect(router.receive(link))

        #expect(router.joinable(in: signedIn)?.link.token == token && !router.needsSignIn(in: signedIn))
        #expect(!navigation.isProfilePresented, "the root cannot present over the profile sheet")
    }

    @Test(arguments: ["https://iskra.red/", "https://example.com/join#Zm9yLXRlc3RzLW9ubHktMQ", "iskra://join",
                      "https://iskra.red/join?token=Zm9yLXRlc3RzLW9ubHktMQ", "https://iskra.red/legal/terms",
                      "https://api.iskra.red/", "https://api.iskra.red/join?token=Zm9yLXRlc3RzLW9ubHktMQ",
                      "https://www.iskra.red/join#Zm9yLXRlc3RzLW9ubHktMQ", "http://iskra.red/join#Zm9yLXRlc3RzLW9ubHktMQ"])
    func anyOtherURLIsIgnored(text: String) throws {
        navigation.isProfilePresented = true
        let other = try #require(URL(string: text))

        #expect(!router.receive(other))

        #expect(router.pending == nil && navigation.isProfilePresented)
    }

    /// A guest and a signed-out visitor sign in first; the link is kept for whoever then signs in.
    @Test(arguments: [SessionState.guest, .signedOut])
    func anyoneElseSignsInFirstAndTheLinkIsKept(state: SessionState) throws {
        router.receive(try url(token))
        #expect(router.needsSignIn(in: state) && router.joinable(in: state) == nil)

        // The sign-in sheet closes itself once a user is in: the state is signed in by then.
        router.signInDismissed(in: signedIn)

        #expect(router.joinable(in: signedIn)?.link.token == token && !router.needsSignIn(in: signedIn))
    }

    @Test(arguments: [SessionState.guest, .signedOut])
    func closingTheSignInDropsTheLink(state: SessionState) throws {
        router.receive(try url(token))

        router.signInDismissed(in: state)

        #expect(router.pending == nil && !router.needsSignIn(in: state))
    }

    /// Another link replaces the waiting one as a new presentation; the waiting link handed over again (the system
    /// may deliver one universal link both as a URL and as a user activity) keeps its sheet.
    @Test func aSecondLinkReplacesTheFirstAndTheSameLinkAgainChangesNothing() throws {
        router.receive(try url(token))
        let first = try #require(router.joinable(in: signedIn))
        let repeated = try url(token)
        #expect(router.receive(repeated) && router.joinable(in: signedIn) == first)

        router.receive(try url(otherToken))
        let second = try #require(router.joinable(in: signedIn))
        #expect(second.link.token == otherToken && second.id != first.id)
        #expect(!"\(second.id)\(first.id)".contains(token), "a presentation's identity is a count, never the token")

        router.drop()
        router.receive(try url(otherToken))
        #expect(router.joinable(in: signedIn)?.id != second.id, "a link opened again after its sheet closed asks again")
    }

    @Test func aLinkIsDroppedOnceItsSheetIsDoneAndWhenTheSessionEnds() throws {
        router.receive(try url(token))
        router.drop()
        #expect(router.pending == nil)

        router.receive(try url(token))
        router.sessionDidEnd()
        #expect(router.pending == nil && router.joinable(in: signedIn) == nil)
    }

    /// A group chat needs the groups and the chat: a build with either switched off has no screen to join into, so
    /// it takes no link, as it shows no Chats tab.
    @Test func aBuildWithoutGroupChatsIgnoresTheLink() throws {
        let off = InviteLinkRouter(navigation: navigation, logger: logger, takesLinks: false)
        navigation.isProfilePresented = true
        let link = try url(token)

        #expect(!off.receive(link))

        #expect(off.pending == nil && !off.needsSignIn(in: .guest) && off.joinable(in: signedIn) == nil)
        #expect(navigation.isProfilePresented, "nothing yields to a link that is not taken")
        #expect(logger.hasLine(in: .groups, at: .info, mentioning: "switched off"))
        #expect(!logger.entries.contains { $0.message.contains(token) })
        let byDefault = InviteLinkRouter(navigation: navigation, logger: logger)
        let flags = AppConfig.FeatureFlags.groups && AppConfig.FeatureFlags.chat
        #expect(byDefault.receive(link) == flags, "the default follows the two flags")
    }

    /// The router logs that a link came, never the link.
    @Test func noLineNamesTheLink() throws {
        router.receive(try url(token))
        router.receive(try url(token))
        router.receive(try #require(URL(string: "https://iskra.red/join?token=\(token)")))
        router.signInDismissed(in: .guest)

        #expect(logger.entries.count == 4)
        #expect(logger.entries.allSatisfy { !$0.message.contains(token) && !$0.message.contains("iskra.red") })
    }
}
