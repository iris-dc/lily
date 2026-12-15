import Foundation
import Testing
@testable import lily

/// One of the app's own links is `https` on an associated host, with no port and no credentials; what follows the
/// host is each kind of link's own to judge. The app writes its links on the site's host and takes the API's too,
/// where links are in people's hands.
struct AssociatedLinkTests {
    /// The host the app writes on, then the one whose links it still opens.
    private static let hosts = ["iskra.red", "api.iskra.red"]

    /// On either host: another scheme, the host as a part of another address, a trailing dot, a port, even the
    /// scheme's own, and credentials.
    private static let offTheGround: [String] = hosts.flatMap { host -> [String] in
        ["http://\(host)/join",
         "iskra://\(host)/join",
         "https://\(host).evil.example/join",
         "https://evil.example/\(host)/join",
         "https://\(host)@evil.example/join",
         "https://\(host)./join",
         "https://\(host):8443/join",
         "https://\(host):443/join",
         "https://user@\(host)/join",
         "https://user:secret@\(host)/join"]
    }

    /// No host at all, a subdomain the app is not associated with, a host that only looks like one of the two,
    /// and a percent-encoded spelling of either.
    private static let lookAlikes: [String] = ["file:///join",
                                               "/join",
                                               "https://www.iskra.red/join",
                                               "https://app.iskra.red/join",
                                               "https://api.api.iskra.red/join",
                                               "https://evil-iskra.red/join",
                                               "https://xiskra.red/join",
                                               "https://iskra.red.co/join",
                                               "https://iskra.re/join",
                                               "https://iskra%2Ered/join",
                                               "https://%69skra.red/join",
                                               "https://api%2Eiskra.red/join",
                                               "https://%61pi.iskra.red/join"]
    private static let rejected: [String] = offTheGround + lookAlikes

    @Test(arguments: ["https://iskra.red/join#abc",
                      "https://iskra.red/coach/someone?utm_source=club",
                      "HTTPS://ISKRA.RED/anything/at/all",
                      "https://iskra.red",
                      "https://api.iskra.red/join#abc",
                      "https://api.iskra.red/coach/someone?utm_source=club",
                      "HTTPS://API.ISKRA.RED/anything/at/all",
                      "https://api.iskra.red"])
    func anHttpsURLOnAnAssociatedHostIsOneOfTheAppsLinks(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(AssociatedLink.parts(of: url) != nil, "\(text)")
    }

    @Test(arguments: rejected)
    func anythingElseIsNoLinkOfTheApps(text: String) throws {
        let url = try #require(URL(string: text))

        #expect(AssociatedLink.parts(of: url) == nil, "\(text)")
    }

    /// The path, the query and the fragment are handed over as written, percent-encoding and all, so each kind
    /// of link refuses a spelling of its own shape that is not the shape itself, on either host.
    @Test(arguments: hosts)
    func whatFollowsTheHostIsHandedOverAsWritten(host: String) throws {
        let url = try #require(URL(string: "https://\(host)/%6Aoin?x=%31#%41"))
        let parts = try #require(AssociatedLink.parts(of: url))

        #expect(parts.percentEncodedPath == "/%6Aoin" && parts.percentEncodedQuery == "x=%31")
        #expect(parts.percentEncodedFragment == "%41")
    }

    /// Every link the app spells stands on the site's host, never on the API's, and is one it takes.
    @Test func aLinkIsSpelledOnTheSitesHostAndTakenBack() throws {
        let plain = try #require(AssociatedLink.url(path: "/coach/someone"))
        let carrying = try #require(AssociatedLink.url(path: "/join", fragment: "abc"))

        #expect(plain.absoluteString == "https://iskra.red/coach/someone" && plain.fragment == nil)
        #expect(carrying.absoluteString == "https://iskra.red/join#abc")
        #expect(AssociatedLink.parts(of: plain)?.percentEncodedPath == "/coach/someone")
        #expect(AssociatedLink.parts(of: carrying)?.percentEncodedFragment == "abc", "what the app spells, it takes")
    }

    /// One host is written, two are taken: the site's, and the API's for the links handed out on it. The API's
    /// base URL is no link host of the app's writing and stays where it was.
    @Test func theAppWritesOnTheSiteAndTakesTheAPIsHostToo() {
        let links = AppConfig.AssociatedLinks.self

        #expect(links.scheme == "https" && links.host == "iskra.red" && links.formerHost == "api.iskra.red")
        #expect(links.acceptedHosts == Self.hosts, "the hosts of the entitlement's associated domains")
        #expect(links.acceptedHosts.contains(links.host), "what the app writes, it takes")
        #expect(AppConfig.API.productionBaseURL.absoluteString == "https://api.iskra.red")
        #expect(links.host != AppConfig.API.productionBaseURL.host(), "a link never leads to the API")
        #expect(links.formerHost == AppConfig.API.productionBaseURL.host())
    }
}
