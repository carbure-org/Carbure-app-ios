//
//  StubServer.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import Foundation
@testable import carbure

/// A fake Carbure API answering the requests of one test, without any network.
///
/// Each server owns a `URLSession` whose requests carry its identifier (a header of the
/// session), so tests running in parallel (Swift Testing's default) never see each other's
/// routes.
final class StubServer: @unchecked Sendable {

    // MARK: - Types

    /// A request received by the server, as the app sent it.
    struct Request {
        let method: String
        let path: String
        let query: [String: String]
        let headers: [String: String]
        let body: Data?

        /// The JSON body decoded as a dictionary, `nil` when there is none.
        var jsonBody: [String: Any]? {
            body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        }
    }

    struct Reply {
        let status: Int
        let body: Data
        var headers: [String: String] = [:]
    }

    private struct Route {
        let method: String
        let path: String
        let reply: Reply
    }

    // MARK: - Constants

    private enum Defaults {
        static let notFound = Reply(status: 404, body: Data(#"{"error":"No route stubbed","code":404}"#.utf8))
    }

    // MARK: - Properties

    let id = UUID().uuidString
    /// Session to hand to `CarbureNetworkService(session:)`.
    let session: URLSession

    private let lock = NSLock()
    private var routes: [Route] = []
    private var received: [Request] = []
    /// Whether the server cannot be reached: every request fails with `URLError`.
    private var unreachable = false

    // MARK: - Initialization

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        configuration.httpAdditionalHeaders = [StubURLProtocol.serverHeader: id]
        session = URLSession(configuration: configuration)
        StubURLProtocol.register(self)
    }

    deinit {
        StubURLProtocol.unregister(id)
    }

    // MARK: - Routes

    /// Answers `method` requests to the endpoint `path` (e.g. `"transaction/pointed"`),
    /// with `headers` added to the response (e.g. `X-Carbure-Changes`).
    /// The latest route registered for an endpoint wins.
    func on(_ method: String, _ path: String, status: Int = 200, json: String = "{}", headers: [String: String] = [:]) {
        lock.withLock {
            routes.append(Route(method: method, path: path, reply: Reply(status: status, body: Data(json.utf8), headers: headers)))
        }
    }

    /// Make the server unreachable: the requests fail like without a network.
    func goOffline() {
        lock.withLock { unreachable = true }
    }

    fileprivate var isUnreachable: Bool {
        lock.withLock { unreachable }
    }

    /// Requests received so far, optionally only those sent to the endpoint `path`.
    func requests(to path: String? = nil) -> [Request] {
        lock.withLock {
            guard let path else { return received }
            return received.filter { Self.path($0.path, matches: path) }
        }
    }

    // MARK: - Handling

    fileprivate func reply(to urlRequest: URLRequest) -> Reply {
        let request = Self.record(urlRequest)
        return lock.withLock {
            received.append(request)
            let route = routes.last { $0.method == request.method && Self.path(request.path, matches: $0.path) }
            return route?.reply ?? Defaults.notFound
        }
    }

    /// `"/api/transaction/pointed"` matches `"transaction/pointed"` but not `"transaction"`.
    private static func path(_ path: String, matches endpoint: String) -> Bool {
        path.hasSuffix("/" + endpoint)
    }

    private static func record(_ request: URLRequest) -> Request {
        let components = request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) }
        let query = (components?.queryItems ?? []).reduce(into: [String: String]()) { $0[$1.name] = $1.value ?? "" }
        return Request(
            method: request.httpMethod ?? "GET",
            path: components?.path ?? "",
            query: query,
            headers: request.allHTTPHeaderFields ?? [:],
            body: request.httpBody ?? request.httpBodyStream.map(readAll)
        )
    }

    /// URL loading hands the body of a `URLProtocol` request over as a stream.
    private static func readAll(_ stream: InputStream) -> Data {
        let bufferSize = 4096
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: bufferSize)
        stream.open()
        defer { stream.close() }
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: bufferSize)
            guard count > 0 else { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

// MARK: - URL Protocol

/// Routes the requests tagged by a `StubServer` to it.
final class StubURLProtocol: URLProtocol {

    static let serverHeader = "X-Stub-Server"

    private static let lock = NSLock()
    /// Guarded by `lock`.
    nonisolated(unsafe) private static var servers: [String: StubServer] = [:]

    static func register(_ server: StubServer) {
        lock.withLock { servers[server.id] = server }
    }

    static func unregister(_ id: String) {
        lock.withLock { servers[id] = nil }
    }

    private static func server(for request: URLRequest) -> StubServer? {
        guard let id = request.value(forHTTPHeaderField: serverHeader) else { return nil }
        return lock.withLock { servers[id] }
    }

    override class func canInit(with request: URLRequest) -> Bool {
        request.value(forHTTPHeaderField: serverHeader) != nil
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let server = Self.server(for: request),
              !server.isUnreachable,
              let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotConnectToHost))
            return
        }
        let reply = server.reply(to: request)
        guard let response = HTTPURLResponse(
            url: url,
            statusCode: reply.status,
            httpVersion: "HTTP/1.1",
            headerFields: reply.headers.merging(["Content-Type": "application/json"]) { own, _ in own }
        ) else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: reply.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
