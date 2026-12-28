import Foundation

/// One PUT of a file to a presigned target, with exactly the headers the target names (the signature covers them).
/// A 2xx is the only success; the bucket's XML error body is never read, so no signed URL ever reaches a log, and
/// the caller words and logs the failure in its own terms.
nonisolated enum PresignedPut {
    enum Failure: Error, Equatable, Sendable {
        /// The bucket answered, and not with a 2xx.
        case refused(status: Int)
        /// No answer came: the connection was lost or never made. Its description names no URL.
        case connection(String)
    }

    /// Cancellation passes through as the session throws it.
    static func send(_ fileURL: URL,
                     to target: UploadTarget,
                     over session: URLSession,
                     onBytesSent: @escaping @Sendable (Int64) -> Void) async throws {
        var request = URLRequest(url: target.url)
        request.httpMethod = HTTPMethod.put.rawValue
        for (name, value) in target.headers {
            request.setValue(value, forHTTPHeaderField: name)
        }
        let response: URLResponse
        do {
            let delegate = UploadProgressDelegate(onBytesSent)
            (_, response) = try await session.upload(for: request, fromFile: fileURL, delegate: delegate)
        } catch let error as URLError where error.code != .cancelled {
            throw Failure.connection(error.localizedDescription)
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard AppConfig.API.successStatuses.contains(status) else { throw Failure.refused(status: status) }
    }

    /// A session of its own for uploads: longer timeouts than the API client's, since a file is bigger than
    /// any JSON body, and `waitsForConnectivity` where the upload may wait for one behind a bubble that says so.
    /// Foreground only: an upload the app is backgrounded through fails.
    /// `stall` is how long no byte may move before an upload under way is given up; the whole upload, its wait
    /// for a connection included, has `timeout`, which is sized for the largest file the caller sends.
    /// No URL cache, like every session the app builds: nothing a bucket answers is kept.
    static func makeSession(waitsForConnectivity: Bool = true,
                            timeout: TimeInterval = AppConfig.Chat.Attachments.uploadTimeout,
                            stall: TimeInterval = AppConfig.Chat.Attachments.uploadStallTimeout) -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.waitsForConnectivity = waitsForConnectivity
        configuration.timeoutIntervalForRequest = stall
        configuration.timeoutIntervalForResource = timeout
        return URLSession(configuration: configuration)
    }
}

/// Relays the bytes sent so far; `URLSession` calls it on its own queue.
nonisolated private final class UploadProgressDelegate: NSObject, URLSessionTaskDelegate, Sendable {
    private let onBytesSent: @Sendable (Int64) -> Void

    init(_ onBytesSent: @escaping @Sendable (Int64) -> Void) {
        self.onBytesSent = onBytesSent
    }

    func urlSession(_ session: URLSession,
                    task: URLSessionTask,
                    didSendBodyData bytesSent: Int64,
                    totalBytesSent: Int64,
                    totalBytesExpectedToSend: Int64) {
        onBytesSent(totalBytesSent)
    }
}
