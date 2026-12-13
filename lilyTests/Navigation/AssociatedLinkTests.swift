import Foundation
import Testing
@testable import lily

/// One of the app's own links is `https` on the associated host, with no port and no credentials; what follows
/// the host is each kind of link's own to judge.
struct AssociatedLinkTests {
    @Test(arguments: ["https://api.iskra.red/join#abc",
                      "https://api.iskra.red/coach/someone?utm_source=club",
                      "HTTPS://API.ISKRA.RED/anything/at/all",
                      "https://api.iskra.red"])
    func anHttpsURLOnTheAssociatedHostIsOneOfTheAppsLinks(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(AssociatedLink.parts(of: url) != nil, "\(text)")
    }

    /// Another scheme or host, a host spelled percent-encoded or with a trailing dot, a port, even the scheme's
    /// own, and credentials: none stands on the app's ground.
    @Test(arguments: ["http://api.iskra.red/join",
                      "iskra://api.iskra.red/join",
                      "file:///join",
                      "/join",
                      "https://iskra.red/join",
                      "https://api.iskra.red.evil.example/join",
                      "https://evil.example/api.iskra.red/join",
                      "https://api.iskra.red@evil.example/join",
                      "https://api.iskra.red./join",
                      "https://api%2Eiskra.red/join",
                      "https://%61pi.iskra.red/join",
                      "https://api.iskra.red:8443/join",
                      "https://api.iskra.red:443/join",
                      "https://user@api.iskra.red/join",
                      "https://user:secret@api.iskra.red/join"])
    func anythingElseIsNoLinkOfTheApps(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(AssociatedLink.parts(of: url) == nil, "\(text)")
    }

    /// The path, the query and the fragment are handed over as written, percent-encoding and all, so each kind
    /// of link refuses a spelling of its own shape that is not the shape itself.
    @Test func whatFollowsTheHostIsHandedOverAsWritten() throws {
        let url = try #require(URL(string: "https://api.iskra.red/%6Aoin?x=%31#%41"))
        let parts = try #require(AssociatedLink.parts(of: url))

        #expect(parts.percentEncodedPath == "/%6Aoin" && parts.percentEncodedQuery == "x=%31")
        #expect(parts.percentEncodedFragment == "%41")
    }

    @Test func aLinkIsSpelledOnTheAssociatedHostAndTakenBack() throws {
        let plain = try #require(AssociatedLink.url(path: "/coach/someone"))
        let carrying = try #require(AssociatedLink.url(path: "/join", fragment: "abc"))

        #expect(plain.absoluteString == "https://api.iskra.red/coach/someone" && plain.fragment == nil)
        #expect(carrying.absoluteString == "https://api.iskra.red/join#abc")
        #expect(AssociatedLink.parts(of: plain)?.percentEncodedPath == "/coach/someone")
        #expect(AssociatedLink.parts(of: carrying)?.percentEncodedFragment == "abc", "what the app spells, it takes")
        #expect(AppConfig.AssociatedLinks.scheme == "https" && AppConfig.AssociatedLinks.host == "api.iskra.red")
    }
}
