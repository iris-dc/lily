import Foundation
import Synchronization
import Testing
@testable import lily

/// One request as a repository handed it to the client, without the generic response type.
struct RecordedRequest {
    let method: HTTPMethod
    let path: String
    let queryItems: [URLQueryItem]
    let body: (any Encodable & Sendable)?
}

/// Scripted `APIClient`: records every request and answers from a queue of responses, or throws `error`; while it
/// `holdsRequests`, a recorded request is parked until `releaseRequests()`. A cancelled task gets `CancellationError`
/// before anything is recorded, as it would from `URLSession`; a parked one cancelled meanwhile gets it once released.
@MainActor
final class FakeAPIClient: APIClient, HoldsRequests {
    /// Dequeued one per `send`; each must have the request's `Response` type.
    var responses: [Any] = []
    var error: (any Error)?
    let hold = RequestHold()
    private(set) var requests: [RecordedRequest] = []

    func send<Response: Decodable>(_ request: APIRequest<Response>) async throws -> Response {
        try Task.checkCancellation()
        requests.append(RecordedRequest(method: request.method,
                                        path: request.path,
                                        queryItems: request.queryItems,
                                        body: request.body))
        try await hold.waitOrThrow()
        if let error { throw error }
        guard !responses.isEmpty, let response = responses.removeFirst() as? Response else {
            Issue.record("No \(Response.self) queued for \(request.method.rawValue) \(request.path)")
            throw APIError.decodingFailed
        }
        return response
    }
}

/// `URLProtocol` answering from per-host handlers, so tests running in parallel each stub their own backend.
final class StubURLProtocol: URLProtocol {
    struct Response: Sendable {
        let status: Int
        let body: Data
        let headers: [String: String]

        init(status: Int, json: String = "", headers: [String: String] = [:]) {
            self.status = status
            self.body = Data(json.utf8)
            self.headers = headers
        }
    }

    typealias Handler = @Sendable (URLRequest) -> Result<Response, URLError>
    private static let handlers = Mutex<[String: Handler]>([:])

    static func register(host: String, handler: @escaping Handler) {
        handlers.withLock { $0[host] = handler }
    }

    static func unregister(host: String) {
        handlers.withLock { $0[host] = nil }
    }

    /// An ephemeral session routing every request through this protocol: a registered host answers, any other fails
    /// with `URLError(.unsupportedURL)`.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return URLSession(configuration: configuration)
    }

    override static func canInit(with request: URLRequest) -> Bool { true }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url, let host = url.host(), let handler = Self.handlers.withLock({ $0[host] }) else {
            client?.urlProtocol(self, didFailWithError: URLError(.unsupportedURL))
            return
        }
        switch handler(request) {
        case .success(let response):
            let http = HTTPURLResponse(url: url, statusCode: response.status, httpVersion: nil, headerFields: response.headers)!
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: response.body)
            client?.urlProtocolDidFinishLoading(self)
        case .failure(let error):
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

/// A stubbed backend on a host of its own. Records what it received, with the body materialised into `httpBody`.
/// `deinit` unregisters the host, so a run's backends do not pile up in the process-wide handler registry.
final class StubBackend: Sendable {
    let host: String
    let baseURL: URL
    private let recorded = Mutex<[URLRequest]>([])

    var requests: [URLRequest] { recorded.withLock { $0 } }

    init(respond: @escaping @Sendable (URLRequest) -> Result<StubURLProtocol.Response, URLError>) {
        host = "laurel-\(UUID().uuidString.lowercased()).test"
        baseURL = URL(string: "http://\(host)")!
        StubURLProtocol.register(host: host) { [weak self] request in
            var received = request
            received.httpBody = request.bodyData
            if let self { self.recorded.withLock { $0.append(received) } }
            return respond(request)
        }
    }

    deinit {
        StubURLProtocol.unregister(host: host)
    }

    /// Answers every request with the same status, body and headers.
    convenience init(status: Int = 200, json: String = "", headers: [String: String] = [:]) {
        self.init { _ in .success(StubURLProtocol.Response(status: status, json: json, headers: headers)) }
    }

    /// Answers `json` to a request bearing `token` and a bare 401 to every other credential, a missing one
    /// included, as the backend refuses a token it does not accept before anything else.
    convenience init(acceptingBearer token: String, json: String) {
        self.init { request in
            let sent = request.value(forHTTPHeaderField: AppConfig.API.Headers.authorization)
            let accepted = sent == AppConfig.API.Headers.bearerPrefix + token
            return .success(StubURLProtocol.Response(status: accepted ? 200 : 401, json: accepted ? json : ""))
        }
    }

    /// The `Authorization` header of each request received, in order.
    var credentials: [String?] {
        requests.map { $0.value(forHTTPHeaderField: AppConfig.API.Headers.authorization) }
    }

    func makeSession() -> URLSession {
        StubURLProtocol.makeSession()
    }
}

private extension URLRequest {
    /// `URLSession` hands protocols the body as a stream, never as `httpBody`.
    var bodyData: Data? {
        if let httpBody { return httpBody }
        guard let stream = httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let capacity = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: capacity)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let count = stream.read(buffer, maxLength: capacity)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

/// JSON exactly as the contract shows it, with fields the app does not read yet left in on purpose.
enum ContractSamples {
    static let event = """
    {"id":"evt_01J","title":"Sunset 5-a-side","type":"football","startsAt":"2026-09-13T17:00:00Z",\
    "location":{"name":"Riverside Pitch 2","coordinate":{"latitude":52.529,"longitude":13.387}},\
    "capacity":10,"allowsExtraParticipants":false,"participantCount":6,"hostUserId":"seed-marta","hostName":"Marta",\
    "isJoined":false,"description":"Bring both colours","skillLevel":"intermediate","price":{"amount":7.5,"currencyCode":"EUR"}}
    """
    static let eventList = "[\(event)]"
    /// A game without a limit: the backend omits `capacity` altogether.
    static let unlimitedEvent = minimalEvent.replacingOccurrences(of: #""capacity":2,"#, with: "")
    static let minimalEvent = """
    {"id":"evt_02","title":"Anything goes","type":"other","startsAt":"2026-09-13T17:00:00Z",\
    "location":{"name":"Park","coordinate":{"latitude":52.5,"longitude":13.4}},"capacity":2,"participantCount":1,"hostName":"Dev"}
    """

    /// `interests` is the JSON array as the wire shows it (`["padel"]`), absent for an account never asked.
    static func profile(createdAt: String = "2026-09-11T10:00:00Z", bio: String? = nil, interests: String? = nil) -> String {
        let written = bio.map { #","bio":"\#($0)""# } ?? ""
        let chosen = interests.map { #","interests":\#($0)"# } ?? ""
        return #"{"userId":"u-1","displayName":"Apple Tester","createdAt":"\#(createdAt)"\#(written)\#(chosen)}"#
    }

    static func decode<T: Decodable>(_ type: T.Type, from json: String) throws -> T {
        try APIJSONCoding.makeDecoder().decode(type, from: Data(json.utf8))
    }

    /// A payload encoded with the app's conventions and read back as plain JSON, so the keys are checked as the wire
    /// shows them; `Value` narrows a body whose values share one type. A failure is reported at the caller's line.
    static func jsonObject<Value>(of payload: some Encodable,
                                  as _: Value.Type,
                                  sourceLocation: SourceLocation = #_sourceLocation) throws -> [String: Value] {
        let data = try APIJSONCoding.makeEncoder().encode(payload)
        return try #require(try JSONSerialization.jsonObject(with: data) as? [String: Value], sourceLocation: sourceLocation)
    }

    static func jsonObject(of payload: some Encodable,
                           sourceLocation: SourceLocation = #_sourceLocation) throws -> [String: Any] {
        try jsonObject(of: payload, as: Any.self, sourceLocation: sourceLocation)
    }
}
