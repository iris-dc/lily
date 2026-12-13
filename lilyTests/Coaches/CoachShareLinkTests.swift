import Foundation
import Testing
@testable import lily

/// A coach's share link: the one shape that opens a coach's page, and what the app hands out for a coach.
struct CoachShareLinkTests {
    private static let subject = "3f2b8c1e-9d4a-4e6b-8a57-0c1d2e3f4a5b"

    private func parse(_ text: String) throws -> CoachShareLink? {
        CoachShareLink(url: try #require(URL(string: text)))
    }

    @Test func theLinkOfACoachIsTheHostsCoachPathAndTheirId() throws {
        let link = CoachShareLink(coachID: Self.subject)
        let url = try #require(link.url)

        #expect(url.absoluteString == "https://api.iskra.red/coach/\(Self.subject)")
        #expect(CoachShareLink(url: url) == link, "what the app hands out, it opens")
        #expect(url.host() == AppConfig.AssociatedLinks.host && url.scheme == AppConfig.AssociatedLinks.scheme)
        #expect(CoachShareLink(coachID: MockCoachFixtures.martaID).url?.path() == "/coach/mock-coach-marta")
    }

    /// An id that could not stand in a path as written gets no link, so nothing the app would refuse is shared.
    @Test(arguments: ["", "a/b", "a b", "ä", "a?b", "..", String(repeating: "a", count: 129)])
    func anIdNoLinkCanCarryHasNoLink(id: String) {
        #expect(CoachShareLink(coachID: id).url == nil && !CoachShareLink.isCoachID(id))
    }

    /// The id is the last segment as written; a scheme and a host name no case, a query and a fragment are not read.
    @Test(arguments: [("https://api.iskra.red/coach/mock-coach-marta", "mock-coach-marta"),
                      ("HTTPS://API.ISKRA.RED/coach/mock-coach-marta", "mock-coach-marta"),
                      ("https://api.iskra.red/coach/mock-coach-marta?utm_source=club", "mock-coach-marta"),
                      ("https://api.iskra.red/coach/mock-coach-marta#about", "mock-coach-marta"),
                      ("https://api.iskra.red/coach/mock-coach-marta?id=A_b-9#A_b-9", "mock-coach-marta"),
                      ("https://api.iskra.red/coach/A_b-9", "A_b-9")])
    func theOneShapeIsAcceptedAndGivesItsId(text: String, coachID: String) throws {
        let link = try parse(text)
        #expect(link?.coachID == coachID, "\(text)")
    }

    /// Another scheme, host, port or path, credentials, more or fewer segments, or an id spelled with anything
    /// but an id's characters: none is a coach link.
    @Test(arguments: ["http://api.iskra.red/coach/mock-coach-marta",
                      "iskra://api.iskra.red/coach/mock-coach-marta",
                      "https://iskra.red/coach/mock-coach-marta",
                      "https://api.iskra.red.evil.example/coach/mock-coach-marta",
                      "https://api.iskra.red:8443/coach/mock-coach-marta",
                      "https://user@api.iskra.red/coach/mock-coach-marta",
                      "https://user:secret@api.iskra.red/coach/mock-coach-marta",
                      "https://api.iskra.red/coach",
                      "https://api.iskra.red/coach/",
                      "https://api.iskra.red/coach/mock-coach-marta/",
                      "https://api.iskra.red/coach/mock-coach-marta/reviews",
                      "https://api.iskra.red/Coach/mock-coach-marta",
                      "https://api.iskra.red/coaches/mock-coach-marta",
                      "https://api.iskra.red/api/coach/mock-coach-marta",
                      "https://api.iskra.red/coach/..",
                      "https://api.iskra.red/coach/%2E%2E",
                      "https://api.iskra.red/coach/mock%2Dcoach",
                      "https://api.iskra.red/coach/a%20b",
                      "https://api.iskra.red/coach/a%2Fb",
                      "https://api.iskra.red/join#abcdefghijklmnopqrstuv",
                      "https://example.com/pitch?id=7"])
    func anythingElseIsNoCoachLink(text: String) throws {
        let parsed = try parse(text)
        #expect(parsed == nil)
    }

    /// The whole of the last segment must be an id: a line break after it is no part of one.
    @Test func aTrailingLineBreakIsNoPartOfAnId() {
        #expect(CoachShareLink.isCoachID("mock-coach-marta") && !CoachShareLink.isCoachID("mock-coach-marta\n"))
        #expect(CoachShareLink.isCoachID(String(repeating: "a", count: 128)))
    }
}
