import Foundation
import Testing
@testable import lily

/// A coach's share link: the one shape that opens a coach's page, on the site's host and on the API's, where
/// links are in people's hands, and what the app hands out for a coach, on the site's host alone.
struct CoachShareLinkTests {
    private static let subject = "3f2b8c1e-9d4a-4e6b-8a57-0c1d2e3f4a5b"
    /// The host the app writes on, then the one whose links it still opens.
    private static let hosts = ["iskra.red", "api.iskra.red"]

    /// The id is the last segment as written; a scheme and a host name no case, a query and a fragment are not read.
    private static let accepted: [(String, String)] = hosts.flatMap { host -> [(String, String)] in
        [("https://\(host)/coach/mock-coach-marta", "mock-coach-marta"),
         ("HTTPS://\(host.uppercased())/coach/mock-coach-marta", "mock-coach-marta"),
         ("https://\(host)/coach/mock-coach-marta?utm_source=club", "mock-coach-marta"),
         ("https://\(host)/coach/mock-coach-marta#about", "mock-coach-marta"),
         ("https://\(host)/coach/mock-coach-marta?id=A_b-9#A_b-9", "mock-coach-marta"),
         ("https://\(host)/coach/A_b-9", "A_b-9")]
    }

    /// On either host: another scheme, port or path, credentials, more or fewer segments, or an id spelled with
    /// anything but an id's characters.
    private static let misshapen: [String] = hosts.flatMap { host -> [String] in
        ["http://\(host)/coach/mock-coach-marta",
         "iskra://\(host)/coach/mock-coach-marta",
         "https://\(host).evil.example/coach/mock-coach-marta",
         "https://\(host):8443/coach/mock-coach-marta",
         "https://user@\(host)/coach/mock-coach-marta",
         "https://user:secret@\(host)/coach/mock-coach-marta",
         "https://\(host)/coach",
         "https://\(host)/coach/",
         "https://\(host)/coach/mock-coach-marta/",
         "https://\(host)/coach/mock-coach-marta/reviews",
         "https://\(host)/Coach/mock-coach-marta",
         "https://\(host)/coaches/mock-coach-marta",
         "https://\(host)/api/coach/mock-coach-marta",
         "https://\(host)/api/coaches/mock-coach-marta",
         "https://\(host)/coach/..",
         "https://\(host)/coach/%2E%2E",
         "https://\(host)/coach/mock%2Dcoach",
         "https://\(host)/coach/a%20b",
         "https://\(host)/coach/a%2Fb",
         "https://\(host)/join#abcdefghijklmnopqrstuv",
         "https://\(host)/"]
    }

    /// A host the app is not associated with, however close its name.
    private static let elsewhere: [String] = ["https://www.iskra.red/coach/mock-coach-marta",
                                              "https://app.iskra.red/coach/mock-coach-marta",
                                              "https://evil-iskra.red/coach/mock-coach-marta",
                                              "https://iskra.red.co/coach/mock-coach-marta",
                                              "https://iskra%2Ered/coach/mock-coach-marta",
                                              "https://example.com/coach/mock-coach-marta",
                                              "https://example.com/pitch?id=7"]
    private static let rejected: [String] = misshapen + elsewhere

    private func parse(_ text: String) throws -> CoachShareLink? {
        CoachShareLink(url: try #require(URL(string: text)))
    }

    @Test func theLinkOfACoachIsTheHostsCoachPathAndTheirId() throws {
        let link = CoachShareLink(coachID: Self.subject)
        let url = try #require(link.url)

        #expect(url.absoluteString == "https://iskra.red/coach/\(Self.subject)")
        #expect(CoachShareLink(url: url) == link, "what the app hands out, it opens")
        #expect(url.host() == AppConfig.AssociatedLinks.host && url.scheme == AppConfig.AssociatedLinks.scheme)
        #expect(url.host() != AppConfig.API.productionBaseURL.host(), "the link never leads to the API")
        #expect(CoachShareLink(coachID: MockCoachFixtures.martaID).url?.path() == "/coach/mock-coach-marta")
    }

    /// A link handed out on the API's host names the same coach as the one the app writes now.
    @Test func aLinkOnTheFormerHostIsTheSameCoachsLink() throws {
        let former = try parse("https://api.iskra.red/coach/\(Self.subject)")
        let written = try parse("https://iskra.red/coach/\(Self.subject)")

        #expect(former == CoachShareLink(coachID: Self.subject) && former == written)
        #expect(former?.url?.absoluteString == "https://iskra.red/coach/\(Self.subject)", "passed on, it is the site's")
    }

    /// An id that could not stand in a path as written gets no link, so nothing the app would refuse is shared.
    @Test(arguments: ["", "a/b", "a b", "ä", "a?b", "..", String(repeating: "a", count: 129)])
    func anIdNoLinkCanCarryHasNoLink(id: String) {
        #expect(CoachShareLink(coachID: id).url == nil && !CoachShareLink.isCoachID(id))
    }

    @Test(arguments: accepted)
    func theOneShapeIsAcceptedAndGivesItsId(text: String, coachID: String) throws {
        let link = try parse(text)
        #expect(link?.coachID == coachID, "\(text)")
    }

    @Test(arguments: rejected)
    func anythingElseIsNoCoachLink(text: String) throws {
        let parsed = try parse(text)
        #expect(parsed == nil, "\(text)")
    }

    /// The whole of the last segment must be an id: a line break after it is no part of one.
    @Test func aTrailingLineBreakIsNoPartOfAnId() {
        #expect(CoachShareLink.isCoachID("mock-coach-marta") && !CoachShareLink.isCoachID("mock-coach-marta\n"))
        #expect(CoachShareLink.isCoachID(String(repeating: "a", count: 128)))
    }
}
