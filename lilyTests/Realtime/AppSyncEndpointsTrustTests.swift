import Foundation
import Testing
@testable import lily

/// Where the backend may send the socket, and the access token with it: an AppSync Events host of AWS, or a host
/// of the app's own domain, over a secure scheme. Nothing else, however an answer spells it.
struct AppSyncEndpointsTrustTests {
    @Test(arguments: [
        "https://abc.appsync-api.eu-central-1.amazonaws.com/event",
        "https://abc.appsync-realtime-api.eu-central-1.amazonaws.com/event",
        "wss://abc.appsync-realtime-api.eu-central-1.amazonaws.com/event/realtime",
        "https://ABC.AppSync-API.eu-central-1.AmazonAWS.com/event",
        "https://events.iskra.red/event",
    ])
    func anEventsHostIsFollowed(address: String) throws {
        #expect(AppSyncEndpoints.isTrusted(try #require(URL(string: address))))
    }

    @Test(arguments: [
        "https://example.org/event",
        "http://abc.appsync-api.eu-central-1.amazonaws.com/event",
        "ws://abc.appsync-realtime-api.eu-central-1.amazonaws.com/event",
        "https://abc.appsync-api.eu-central-1.amazonaws.com.example.org/event",
        "https://appsync-api.eu-central-1.amazonaws.com/event",
        "https://abc.s3.eu-central-1.amazonaws.com/event",
        "https://a.b.appsync-api.eu-central-1.amazonaws.com/event",
        "https://abc.appsync-api..amazonaws.com/event",
        "https://iskra.red.example.org/event",
        "https://notiskra.red/event",
        "https://user@abc.appsync-api.eu-central-1.amazonaws.com/event",
        "https://evil.example.org/abc.appsync-api.eu-central-1.amazonaws.com",
        "mock://realtime",
        "/event",
    ])
    func anyOtherAddressIsNot(address: String) throws {
        #expect(!AppSyncEndpoints.isTrusted(try #require(URL(string: address))))
    }
}
