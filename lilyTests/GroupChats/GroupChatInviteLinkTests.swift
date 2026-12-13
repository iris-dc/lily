import Foundation
import Testing
@testable import lily

/// A link is `https://api.iskra.red/join#<22 base64url characters>`, with or without a query that is never read, and
/// nothing else; the preview and the two answers decode Laurel's samples.
struct GroupChatInviteLinkTests {
    private static let token = GroupChatInviteLink.fixtureToken

    private static let rejected: [String] = [
        "http://api.iskra.red/join#\(token)",
        "iskra://api.iskra.red/join#\(token)",
        "https://iskra.red/join#\(token)",
        "https://api.iskra.red.evil.example/join#\(token)",
        "https://evil.example/api.iskra.red/join#\(token)",
        "https://api.iskra.red@evil.example/join#\(token)",
        "https://user:secret@api.iskra.red/join#\(token)",
        "https://api.iskra.red:8443/join#\(token)",
        "https://api%2Eiskra.red/join#\(token)",
        "https://api.iskra%2Ered/join#\(token)",
        "https://%61pi.iskra.red/join#\(token)",
        "https://api.iskra.red/#\(token)",
        "https://api.iskra.red/join/#\(token)",
        "https://api.iskra.red/join/more#\(token)",
        "https://api.iskra.red/Join#\(token)",
        "https://api.iskra.red/%6Aoin#\(token)",
        "https://api.iskra.red/api/join#\(token)",
        "https://api.iskra.red/join?token=\(token)",
        "https://api.iskra.red/join?token=\(token)#",
        "https://api.iskra.red/join?token=\(token)#\(token.dropLast())",
        "https://api.iskra.red/join?\(token)",
        "https://api.iskra.red/join",
        "https://api.iskra.red/join#",
        "https://api.iskra.red/join#\(token.dropLast())",
        "https://api.iskra.red/join#\(token)A",
        "https://api.iskra.red/join#\(token.dropLast())+",
        "https://api.iskra.red/join#\(token.dropLast())%41",
        "https://api.iskra.red/join#\(token.dropLast(3))%41",
        "https://api.iskra.red/join#\(token)%0A",
        "https://api.iskra.red/join/\(token)",
        "file:///join#\(token)",
    ]

    @Test func theOneShapeIsALinkAndItsFragmentIsTheToken() throws {
        let url = try #require(URL(string: "https://api.iskra.red/join#\(Self.token)"))

        #expect(GroupChatInviteLink(url: url)?.token == Self.token)
        #expect(GroupChatInviteLink.url(carrying: Self.token) == url, "what the mock answers is what the app opens")
        let everyCharacter = "AZaz09_-AZaz09_-AZaz09"
        let spelled = try #require(URL(string: "https://api.iskra.red/join#\(everyCharacter)"))
        #expect(GroupChatInviteLink(url: spelled)?.token == everyCharacter)
        // A scheme and a host name no case; the path and the token do.
        let shouted = try #require(URL(string: "HTTPS://API.ISKRA.RED/join#\(Self.token)"))
        #expect(GroupChatInviteLink(url: shouted)?.token == Self.token)
    }

    /// The association file matches `/join` whatever query follows, so a link something decorated on its way still
    /// reaches the app: it is a link all the same, and its token is the fragment's, never anything the query holds.
    @Test func aQueryIsLetThroughAndNeverRead() throws {
        let other = "AZaz09_-AZaz09_-AZaz09"
        let decorated = [
            "https://api.iskra.red/join?utm_source=share&utm_medium=chat#\(Self.token)",
            "https://api.iskra.red/join?token=\(other)#\(Self.token)",
            "https://api.iskra.red/join?token=\(Self.token)#\(Self.token)",
            "https://api.iskra.red/join?#\(Self.token)",
        ]

        for text in decorated {
            let url = try #require(URL(string: text))
            #expect(GroupChatInviteLink(url: url)?.token == Self.token, "\(text)")
        }
        let queryOnly = try #require(URL(string: "https://api.iskra.red/join?token=\(Self.token)"))
        #expect(GroupChatInviteLink(url: queryOnly) == nil, "a token in the query alone is no link")
    }

    @Test(arguments: rejected)
    func anythingElseIsNoLink(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(GroupChatInviteLink(url: url) == nil, "\(text)")
    }

    /// The host is the API's, the one the entitlement associates the app with.
    @Test func theHostIsTheProductionAPIs() {
        #expect(AppConfig.AssociatedLinks.host == AppConfig.API.productionBaseURL.host())
        #expect(AppConfig.AssociatedLinks.host == "api.iskra.red" && AppConfig.InviteLinks.path == "/join")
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

        let joined = try decoder.decode(SportGroup.self, from: Data(ContractSamples.groupChatJoined.utf8))
        #expect(joined.isGroupChat && joined.role == .member && joined.memberCount == 4 && joined.ownerName == "Noor")
    }
}
