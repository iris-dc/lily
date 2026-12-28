import Foundation

/// `APIClient` over `URLSession`. Knows the base URL, the JSON conventions, the two identity headers and the app
/// version header, nothing else. Which token a request carries, and the one renewal a refused token gets, are in
/// `URLSessionAPIClient+Token.swift`.
final class URLSessionAPIClient: APIClient {
    private let session: URLSession
    private let baseURL: URL
    /// Internal, with the token provider, the renewal and the logger, for the token's file.
    let identity: any IdentityProvider
    let tokenProvider: (any AuthTokenProvider)?
    private let sendsLocalUserHeader: Bool
    private let appVersion: String
    let logger: any Logging
    private let sleep: Sleep
    private let decoder = APIJSONCoding.makeDecoder()
    private let encoder = APIJSONCoding.makeEncoder()
    /// The renewal of the token the backend last refused, which every request refused with that token shares.
    var renewal: (refused: String, task: Task<AccessToken, Never>)?

    /// `+`, `&` and `=` are percent-encoded along with everything `urlQueryAllowed` refuses: `URL.append(queryItems:)`
    /// leaves `+` bare, which the backend's servlet layer reads as a space, so a `+` typed into a search would never
    /// reach Laurel.
    private static let queryAllowed = CharacterSet.urlQueryAllowed.subtracting(CharacterSet(charactersIn: "+&="))

    /// `tokenProvider` is `nil` when auth is mocked: no token exists, and none is sent.
    init(session: URLSession = URLSessionAPIClient.makeSession(),
         baseURL: URL = AppConfig.API.baseURL,
         identity: any IdentityProvider,
         tokenProvider: (any AuthTokenProvider)? = nil,
         sendsLocalUserHeader: Bool = AppConfig.API.sendsLocalUserHeader,
         appVersion: AppVersion = .current(),
         logger: any Logging,
         sleep: @escaping Sleep = systemSleep) {
        self.sleep = sleep
        self.session = session
        self.baseURL = baseURL
        self.identity = identity
        self.tokenProvider = tokenProvider
        self.sendsLocalUserHeader = sendsLocalUserHeader
        self.appVersion = appVersion.headerValue
        self.logger = logger
    }

    /// One session for the app's lifetime with the configured timeout. No delegate, so there is nothing to invalidate.
    /// No URL cache: an account's answers are kept off the disk by the session itself, not by the header the
    /// backend happens to send with them.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = AppConfig.API.requestTimeout
        return URLSession(configuration: configuration)
    }

    /// A read the backend asks to be made again (`409 TRY_AGAIN`: a listing turned away at once while the backend
    /// is flooded, a row held by a write) is made once more after the wait it names, or after the usual pause
    /// where it names none; a wait longer than `AppConfig.API.tryAgainLaterMaxWait` is not sat out. A read changes
    /// nothing, so its repeat is safe wherever it is asked from; a write's one repeat stays its screen's (`LostRace`).
    func send<Response: Decodable>(_ request: APIRequest<Response>) async throws -> Response {
        do {
            return try await sendOnce(request)
        } catch let busy as APIError where request.method == .get {
            guard let pause = busy.pauseBeforeReadingAgain else { throw busy }
            logger.info(.network, "GET \(request.logPath ?? request.path) asked to be read again; once more")
            try await sleep(pause)
            return try await sendOnce(request)
        }
    }

    /// Log lines name the endpoint by `logPath` when the request has one, so a path carrying a value the log must not
    /// hold (the device token) is logged redacted. A request the backend refuses for its token is repeated once
    /// with a token renewed at the pool; a refusal of that one too is reported as the session's end. The backend
    /// refuses a token before it does anything, so the repeat never writes twice.
    private func sendOnce<Response: Decodable>(_ request: APIRequest<Response>) async throws -> Response {
        let endpoint = "\(request.method.rawValue) \(request.logPath ?? request.path)"
        logger.debug(.network, "Sending \(endpoint)")
        let caller = identity.currentUserID
        let token = try await token(for: caller, endpoint: endpoint)
        do {
            return try await answer(to: request, from: caller, bearing: token, endpoint: endpoint)
        } catch let refusal as APIError where refusal.isUnauthorized {
            let renewed = try await renewedToken(insteadOf: token, for: caller, after: refusal, endpoint: endpoint)
            do {
                return try await answer(to: request, from: caller, bearing: renewed, endpoint: endpoint)
            } catch let second as APIError where second.isUnauthorized {
                tokenProvider?.reportTokenRefusedByBackend()
                throw second
            }
        }
    }

    private func answer<Response: Decodable>(to request: APIRequest<Response>,
                                             from caller: String?,
                                             bearing token: String?,
                                             endpoint: String) async throws -> Response {
        let urlRequest = try makeURLRequest(request, caller: caller, token: token)
        let (data, response) = try await perform(urlRequest, endpoint: endpoint)
        guard let http = response as? HTTPURLResponse else {
            logger.error(.network, "\(endpoint) returned a non-HTTP response")
            throw APIError.notHTTPResponse
        }
        guard AppConfig.API.successStatuses.contains(http.statusCode) else {
            throw failure(http, data: data, endpoint: endpoint)
        }
        return try decode(Response.self, from: data, endpoint: endpoint)
    }

    /// `caller` is the app's signed-in user when the request was made and `token` the one read for them
    /// (`token(for:endpoint:)`); neither is ever logged.
    private func makeURLRequest<Response>(_ request: APIRequest<Response>, caller: String?, token: String?) throws -> URLRequest {
        var urlRequest = URLRequest(url: Self.url(baseURL, path: request.path, query: request.queryItems))
        urlRequest.httpMethod = request.method.rawValue
        urlRequest.setValue(AppConfig.API.Headers.json, forHTTPHeaderField: AppConfig.API.Headers.accept)
        urlRequest.setValue(appVersion, forHTTPHeaderField: AppConfig.API.Headers.appVersion)
        if let body = request.body {
            urlRequest.httpBody = try encoder.encode(body)
            urlRequest.setValue(AppConfig.API.Headers.json, forHTTPHeaderField: AppConfig.API.Headers.contentType)
        }
        if sendsLocalUserHeader, let caller {
            urlRequest.setValue(caller, forHTTPHeaderField: AppConfig.API.Headers.localUserID)
        }
        if let token {
            let headers = AppConfig.API.Headers.self
            urlRequest.setValue(headers.bearerPrefix + token, forHTTPHeaderField: headers.authorization)
        }
        return urlRequest
    }

    private static func url(_ base: URL, path: String, query: [URLQueryItem]) -> URL {
        let url = base.appending(path: path)
        guard !query.isEmpty, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return url }
        components.percentEncodedQuery = query.map { item in
            let name = item.name.addingPercentEncoding(withAllowedCharacters: queryAllowed) ?? item.name
            guard let value = item.value else { return name }
            return "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: queryAllowed) ?? value)"
        }.joined(separator: "&")
        return components.url ?? url
    }

    /// Transport failures are logged and rethrown as they are, so callers can still recognise a cancellation.
    private func perform(_ urlRequest: URLRequest, endpoint: String) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: urlRequest)
        } catch {
            if AppError.isCancellation(error) {
                logger.debug(.network, "\(endpoint) cancelled")
            } else {
                logger.warning(.network, "\(endpoint) failed before a response: \(error.localizedDescription)")
            }
            throw error
        }
    }

    /// Reads the backend's `{code, message}` when there is one, and `Retry-After` in whole seconds (the only form
    /// the backend sends; anything else is no header: `APIError.retryAfterSeconds`); the log carries the code,
    /// never the body. A refusal the product expects (a known code on a 4xx, a rejected token, a throttle) is a
    /// warning, since the view model logs its own line; a fault (a 5xx, an unreadable body, an unknown code such
    /// as `VALIDATION_FAILED` or a 413 `REQUEST_TOO_LARGE`, both meaning client validation drifted) is an error.
    private func failure(_ response: HTTPURLResponse, data: Data, endpoint: String) -> APIError {
        let status = response.statusCode
        let body = try? decoder.decode(APIErrorBody.self, from: data)
        let code = body.map { " (\($0.code))" } ?? ""
        let level: LogLevel = Self.isRefusal(status: status, body: body) ? .warning : .error
        logger.log(level, .network, "\(endpoint) failed with status \(status)\(code)")
        let retryAfter = APIError.retryAfterSeconds(response.value(forHTTPHeaderField: AppConfig.API.Headers.retryAfter))
        return .http(status: status, body: body, retryAfter: retryAfter)
    }

    private static func isRefusal(status: Int, body: APIErrorBody?) -> Bool {
        guard AppConfig.API.clientErrorStatuses.contains(status), status != AppConfig.API.contentTooLargeStatus else {
            return false
        }
        let isKnownCode = body.map { BackendErrorCode(rawValue: $0.code) != nil } ?? false
        return isKnownCode || status == AppConfig.API.unauthorizedStatus || status == AppConfig.API.rateLimitedStatus
    }

    /// An empty body (`204`) is an answer for the types that allow one (`EmptyDecodable`); every other type needs JSON.
    /// A list is read row by row: a row that does not decode is left out of the answer and named in the log by its
    /// place, the list's kind and its id, never by what it holds; a list that keeps none of its rows fails the
    /// answer under one line with its kind and their number.
    private func decode<Response: Decodable>(_ type: Response.Type, from data: Data, endpoint: String) throws -> Response {
        if data.isEmpty, let empty = (type as? any EmptyDecodable.Type)?.empty as? Response {
            return empty
        }
        do {
            let answer = try APIJSONCoding.decodeResponse(type, from: data)
            for row in answer.dropped {
                let id = row.id.map { " (id \($0))" } ?? ""
                logger.warning(.network, "\(endpoint) row \(row.index) of the \(row.kind) list left out\(id): it does not decode")
            }
            return answer.value
        } catch let list as UnreadableList {
            logger.error(.network, "\(endpoint) returned a \(list.kind) list of \(list.count) rows, none of which decodes")
            throw APIError.decodingFailed
        } catch {
            logger.error(.network, "\(endpoint) returned a body that does not decode as \(type): \(error)")
            throw APIError.decodingFailed
        }
    }
}
