import Foundation
import Testing
@testable import lily

/// A link is `https://iskra.red/join#<22 base64url characters>`, or the same on `api.iskra.red`, where links are in
/// people's hands, with or without a query that is never read, and nothing else; the preview and the two answers
/// decode Laurel's samples.
struct GroupChatInviteLinkTests {
    private static let token = GroupChatInviteLink.fixtureToken
    /// The host the app writes on, then the one whose links it still opens.
    private static let hosts = ["iskra.red", "api.iskra.red"]

    /// On either host: another scheme, port, path or fragment, credentials, and a token anywhere but the fragment.
    private static let misshapen: [String] = hosts.flatMap { host -> [String] in
        ["http://\(host)/join#\(token)",
         "iskra://\(host)/join#\(token)",
         "https://\(host).evil.example/join#\(token)",
         "https://evil.example/\(host)/join#\(token)",
         "https://\(host)@evil.example/join#\(token)",
         "https://user:secret@\(host)/join#\(token)",
         "https://\(host):8443/join#\(token)",
         "https://\(host)/#\(token)",
         "https://\(host)/join/#\(token)",
         "https://\(host)/join/more#\(token)",
         "https://\(host)/Join#\(token)",
         "https://\(host)/%6Aoin#\(token)",
         "https://\(host)/api/join#\(token)",
         "https://\(host)/join?token=\(token)",
         "https://\(host)/join?token=\(token)#",
         "https://\(host)/join?token=\(token)#\(token.dropLast())",
         "https://\(host)/join?\(token)",
         "https://\(host)/join",
         "https://\(host)/join#",
         "https://\(host)/join#\(token.dropLast())",
         "https://\(host)/join#\(token)A",
         "https://\(host)/join#\(token.dropLast())+",
         "https://\(host)/join#\(token.dropLast())%41",
         "https://\(host)/join#\(token.dropLast(3))%41",
         "https://\(host)/join#\(token)%0A",
         "https://\(host)/join/\(token)",
         "https://\(host)/coach/\(token)"]
    }

    /// No host, a host the app is not associated with, however close its name, and a percent-encoded spelling.
    private static let elsewhere: [String] = ["file:///join#\(token)",
                                              "https://www.iskra.red/join#\(token)",
                                              "https://app.iskra.red/join#\(token)",
                                              "https://evil-iskra.red/join#\(token)",
                                              "https://iskra.red.co/join#\(token)",
                                              "https://example.com/join#\(token)",
                                              "https://iskra%2Ered/join#\(token)",
                                              "https://%69skra.red/join#\(token)",
                                              "https://api%2Eiskra.red/join#\(token)",
                                              "https://api.iskra%2Ered/join#\(token)",
                                              "https://%61pi.iskra.red/join#\(token)"]
    private static let rejected: [String] = misshapen + elsewhere

    /// The one shape on either host; a scheme and a host name no case, the path and the token do.
    @Test(arguments: hosts)
    func theOneShapeIsALinkAndItsFragmentIsTheToken(host: String) throws {
        let url = try #require(URL(string: "https://\(host)/join#\(Self.token)"))
        #expect(GroupChatInviteLink(url: url)?.token == Self.token)

        let everyCharacter = "AZaz09_-AZaz09_-AZaz09"
        let spelled = try #require(URL(string: "https://\(host)/join#\(everyCharacter)"))
        #expect(GroupChatInviteLink(url: spelled)?.token == everyCharacter)

        let shouted = try #require(URL(string: "HTTPS://\(host.uppercased())/join#\(Self.token)"))
        #expect(GroupChatInviteLink(url: shouted)?.token == Self.token)
    }

    /// The link the app spells for a token stands on the site's host, and the same token on the API's host is the
    /// same link: the token is all a link is.
    @Test func theAppSpellsALinkOnTheSitesHostAndOneTokenIsOneLink() throws {
        let written = try #require(URL(string: "https://iskra.red/join#\(Self.token)"))
        let former = try #require(URL(string: "https://api.iskra.red/join#\(Self.token)"))

        #expect(GroupChatInviteLink.url(carrying: Self.token) == written, "what the mock answers is what the app opens")
        #expect(GroupChatInviteLink(url: written) == GroupChatInviteLink(url: former))
        #expect(GroupChatInviteLink(url: former) == GroupChatInviteLink.fixture(token: Self.token))
    }

    /// The association file matches `/join` whatever query follows, so a link something decorated on its way still
    /// reaches the app: it is a link all the same, and its token is the fragment's, never anything the query holds.
    @Test(arguments: hosts)
    func aQueryIsLetThroughAndNeverRead(host: String) throws {
        let other = "AZaz09_-AZaz09_-AZaz09"
        let decorated = [
            "https://\(host)/join?utm_source=share&utm_medium=chat#\(Self.token)",
            "https://\(host)/join?token=\(other)#\(Self.token)",
            "https://\(host)/join?token=\(Self.token)#\(Self.token)",
            "https://\(host)/join?#\(Self.token)",
        ]

        for text in decorated {
            let url = try #require(URL(string: text))
            #expect(GroupChatInviteLink(url: url)?.token == Self.token, "\(text)")
        }
        let queryOnly = try #require(URL(string: "https://\(host)/join?token=\(Self.token)"))
        #expect(GroupChatInviteLink(url: queryOnly) == nil, "a token in the query alone is no link")
    }

    @Test(arguments: rejected)
    func anythingElseIsNoLink(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(GroupChatInviteLink(url: url) == nil, "\(text)")
    }

    /// Links are written on the site's host, never on the API's, which still opens the ones handed out on it.
    @Test func theLinksAreWrittenOnTheSiteAndTheAPIsHostIsStillOpened() {
        let links = AppConfig.AssociatedLinks.self

        #expect(links.host == "iskra.red" && AppConfig.InviteLinks.path == "/join")
        #expect(links.host != AppConfig.API.productionBaseURL.host(), "a link never leads to the API")
        #expect(links.acceptedHosts == Self.hosts && links.formerHost == AppConfig.API.productionBaseURL.host())
    }

    @Test func aTokenIsTwentyTwoBase64URLCharactersAndNothingMore() {
        #expect(GroupChatInviteLink.isToken(Self.token))
        #expect(!GroupChatInviteLink.isToken(""))
        #expect(!GroupChatInviteLink.isToken(Self.token + "\n"), "a trailing line break is no part of a token")
        #expect(!GroupChatInviteLink.isToken(" " + Self.token.dropLast()))
        #expect(!GroupChatInviteLink.isToken(Self.token + Self.token))
    }

    /// A link or its request body interpolated by mistake prints without the token.
    @Test func aLinkAndItsBodyPrintWithoutTheToken() throws {
        let link = GroupChatInviteLink.fixture()
        let body = GroupChatInviteTokenPayload(token: link.token)

        for printed in ["\(link)", String(describing: link), String(reflecting: link), "\(body)", String(describing: body)] {
            #expect(!printed.contains(Self.token) && printed.contains(AppConfig.InviteLinks.redacted), "\(printed)")
        }
        let sent = try #require(String(data: try JSONEncoder().encode(body), encoding: .utf8))
        #expect(sent == #"{"token":"\#(Self.token)"}"#, "the body itself carries it")
    }

    @Test func thePreviewAndTheLinkDecodeLaurelsSamples() throws {
        let decoder = APIJSONCoding.makeDecoder()
        let preview = try decoder.decode(GroupChatInvitePreview.self, from: Data(ContractSamples.groupChatInvitePreview.utf8))
        #expect(preview == .fixture(chatId: "7c9e6679-7425-40de-944b-e07fc1f90ae7", name: "Friday padel", memberCount: 3))
        #expect(!preview.isFull && !preview.isMember && preview.caption == "Group chat · 3 members")
        #expect(GroupChatInvitePreview.fixture(memberCount: 50).isFull)

        let answer = try decoder.decode(GroupChatInviteLinkAnswer.self, from: Data(ContractSamples.groupChatInviteLink.utf8))
        #expect(GroupChatInviteLink(url: answer.url)?.token == Self.token, "the link Laurel answers is one the app opens")
        #expect(GroupChatInviteLink.handedOut(answer.url).host() == AppConfig.AssociatedLinks.host,
                "and hands out where it writes its own")
        let moved = try decoder.decode(GroupChatInviteLinkAnswer.self,
                                       from: Data(ContractSamples.groupChatInviteLinkOnTheSite.utf8))
        #expect(GroupChatInviteLink(url: moved.url)?.token == Self.token, "a backend that writes on the site's host is opened")
        #expect(GroupChatInviteLink.handedOut(moved.url) == moved.url, "and its link is handed out as it came")

        let joined = try decoder.decode(SportGroup.self, from: Data(ContractSamples.groupChatJoined.utf8))
        #expect(joined.isGroupChat && joined.role == .member && joined.memberCount == 4 && joined.ownerName == "Noor")
    }
}
