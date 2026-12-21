//
//  CarbureNetworkService.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import OSLog

// MARK: - Network Service

/// Typed async access to the Carbure API.
///
/// - Every request goes through `get`, `write` or `post`, which validate the status, decode
///   the answer and turn a refusal of the server into a `ServerError`.
/// - Requests are cancelled with the task awaiting them (`URLSession`'s async API), which
///   then throws `CancellationError`.
/// - The JWT is kept in memory only, for the duration of the session.
final class CarbureNetworkService: @unchecked Sendable {

    // MARK: - Properties

    /// Shared singleton instance for application-wide use.
    static let shared = CarbureNetworkService()

    /// Session sending the requests: `makeSession()` in the app, one answered by a stubbed
    /// server in the tests.
    private let session: URLSession

    /// Server used instead of the configured one: the server compatibility tests point
    /// the service at a test server without touching the user's settings.
    private let fixedBaseURL: String?

    /// Guards `sessionToken`, `demoSession` and `changeHandler`, read from any thread by
    /// the requests.
    private let stateLock = NSLock()
    /// JWT of the session; intentionally never persisted.
    private var sessionToken: String?
    /// Whether the session runs on the public demo server instead of the configured one.
    private var demoSession = false
    /// Receives the change markers of every response that carries them.
    private var changeHandler: (@Sendable (DataChangeReport) -> Void)?

    // MARK: - Constants

    private enum Configuration {
        static let validStatusCodes = 200..<300
        /// Seconds before a health check gives up: it runs before each login, so an
        /// unreachable server is reported quickly.
        static let healthCheckTimeout: TimeInterval = 10
        static let jsonContentType = "application/json"
    }

    /// HTTP methods of the API.
    enum Method: String {
        case get = "GET"
        case post = "POST"
        case put = "PUT"
        case delete = "DELETE"
    }

    /// Parameters of the query string: numbers and texts, written with `description`.
    typealias Parameters = [String: any CustomStringConvertible & Sendable]

    private enum Endpoints {
        static let login = "user/login"
        static let loginMfa = "user/login/mfa"
        static let health = "health"
        static let trends = "budget/trends"
        static let transactions = "transaction"
        static let recurringTransactions = "transaction/recurring"
        static let categories = "category"
        static let budgets = "budget"
        static let budgetCopy = "budget/copy"
        static let insights = "budget/insights"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
        static let testPush = "device/push"
        static let user = "user"
        static let profile = "user/me"
        static let changes = "changes"
    }

    // MARK: - Initialization

    /// - Parameters:
    ///   - session: Session sending the requests; the app uses `makeSession()`.
    ///   - baseURL: Server to use instead of the configured one (`nil` in the app).
    init(session: URLSession = makeSession(), baseURL: String? = nil) {
        self.session = session
        self.fixedBaseURL = baseURL.map(ServerConfiguration.normalized)
    }

    /// Session of the app: ephemeral, without cookies or HTTP cache, so that no financial
    /// data and no session of the portal is kept on the device. The API is authenticated by
    /// the `Authorization` header only.
    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }

    // MARK: - Session State

    /// The base URL for API requests, normalized with a trailing slash: the demo server
    /// during a demo session, so the configured server is left untouched.
    var baseURL: String {
        if let fixedBaseURL { return fixedBaseURL }
        return isDemoMode ? ServerConfiguration.Demo.baseURL : ServerConfiguration.baseURL
    }

    /// Whether requests are answered by the demo backend.
    private(set) var isDemoMode: Bool {
        get { stateLock.withLock { demoSession } }
        set { stateLock.withLock { demoSession = newValue } }
    }

    /// The JWT of the session, for the streaming request of the bank sync.
    private(set) var currentToken: String? {
        get { stateLock.withLock { sessionToken } }
        set { stateLock.withLock { sessionToken = newValue } }
    }

    var isAuthenticated: Bool { currentToken?.isEmpty == false }

    /// Open the session with a token kept from a previous login (biometric login).
    func setSessionToken(_ token: String) {
        isDemoMode = false
        currentToken = token
    }

    /// End the session: the token is forgotten.
    func logout() {
        currentToken = nil
        isDemoMode = false
        Logger.network.info("Session ended")
    }

    // MARK: - Authentication

    /// Body of `POST /user/login`: the credentials, the device (for the push notifications)
    /// and `mfa`, telling the server that the app can answer a two-factor challenge.
    private struct LoginRequest: Encodable {
        let username: String
        let password: String
        let device: DeviceInfo
        let mfa = true
    }

    /// Body of `POST /user/login/mfa`.
    private struct MfaLoginRequest: Encodable {
        let mfaToken: String
        let code: String
        let device: DeviceInfo

        private enum CodingKeys: String, CodingKey {
            case mfaToken = "mfa_token"
            case code, device
        }
    }

    /// Device registered at login for the push notifications.
    private struct DeviceInfo: Encodable {
        let name: String
        let token: String
        let platform = "ios"
    }

    /// Device of this app, sent with each login. Its push token is not given to the public
    /// demo server, whose account is shared by every visitor.
    @MainActor
    private var currentDevice: DeviceInfo {
        let deviceService = DeviceService.shared
        let token = isDemoMode ? "" : deviceService.deviceToken ?? ""
        return DeviceInfo(name: deviceService.deviceModelIdentifier, token: token)
    }

    /// Sign in with a username and a password.
    ///
    /// - Returns: The session, or the challenge of the second factor to answer with `verifyMfa`.
    /// - Throws: `ServerError` when the server refuses (401 wrong credentials, 423 locked).
    @MainActor
    func login(username: String, password: String) async throws -> LoginResult {
        Logger.network.info("Signing in \(username, privacy: .private)")
        let response: LoginResponse = try await post(
            Endpoints.login,
            body: LoginRequest(username: username, password: password, device: currentDevice)
        )
        guard let result = response.result else { throw NetworkError.unexpectedResponse }
        if case .session(let token) = result {
            currentToken = token
        }
        return result
    }

    /// Second step of a two-factor login: the code of the authenticator app, or a recovery code.
    ///
    /// - Parameters:
    ///   - challenge: The challenge returned by `login`.
    ///   - code: The 6-digit code, or a recovery code (`xxxxx-xxxxx`).
    /// - Returns: The recovery codes to show once when the authenticator was just registered.
    /// - Throws: `ServerError` (401 wrong code, 403 expired, 423 locked).
    @MainActor
    func verifyMfa(challenge: MfaChallenge, code: String) async throws -> [String] {
        let response: LoginResponse = try await post(
            Endpoints.loginMfa,
            body: MfaLoginRequest(mfaToken: challenge.token, code: code, device: currentDevice)
        )
        guard case .session(let token) = response.result else { throw NetworkError.unexpectedResponse }
        currentToken = token
        return response.recoveryCodes ?? []
    }

    /// Open a demo session: sign in to the public demo server with its shared account.
    /// - Throws: Network or authentication errors; the app then stays signed out.
    @MainActor
    func startDemoSession() async throws {
        isDemoMode = true
        do {
            let result = try await login(username: ServerConfiguration.Demo.username, password: ServerConfiguration.Demo.password)
            guard case .session = result else { throw NetworkError.unexpectedResponse }
        } catch {
            logout()
            throw error
        }
    }

    /// Health of the server, read before logging in (public route).
    /// - Parameter server: A server URL to check instead of the configured one, e.g. typed
    ///   on the login screen before being saved.
    func fetchHealth(of server: String? = nil) async throws -> ServerHealth {
        let base = server.map(ServerConfiguration.normalized) ?? baseURL
        var request = try makeRequest(Endpoints.health, method: .get, base: base, authenticated: false)
        request.timeoutInterval = Configuration.healthCheckTimeout
        return try Self.decode(await send(request, endpoint: Endpoints.health), endpoint: Endpoints.health)
    }

    // MARK: - Household Data

    func fetchTransactions(for date: Date) async throws -> [Transaction] {
        try await get(Endpoints.transactions, parameters: Self.monthParameters(of: date))
    }

    /// Recurring series of the month (since the server of October 2026).
    func fetchRecurringSeries(for date: Date) async throws -> [RecurringSeries] {
        try await get(Endpoints.recurringTransactions, parameters: Self.monthParameters(of: date))
    }

    func fetchCategories() async throws -> [Category] {
        try await get(Endpoints.categories)
    }

    /// Budgets of the month: of the top-level categories, or of the children of `category`.
    /// With `own`, also an item for the transactions put on `category` itself, if any.
    func fetchBudgets(for date: Date, category: Int? = nil, own: Bool = false) async throws -> [Budget] {
        var parameters = Self.monthParameters(of: date)
        parameters["category"] = category
        if own { parameters["own"] = true }
        return try await get(Endpoints.budgets, parameters: parameters)
    }

    /// Whether the budgets of the previous month can be copied to the month of `date`
    /// (Carbure ≥ 1.12).
    func canCopyBudgets(to date: Date) async throws -> Bool {
        let status: BudgetCopyStatus = try await get(Endpoints.budgetCopy, parameters: Self.monthParameters(of: date))
        return status.copyable
    }

    /// Answer of `GET /budget/copy`.
    private struct BudgetCopyStatus: Decodable {
        let copyable: Bool
    }

    /// Copy the budgets of the previous month to the month of `date`; with `overwrite`,
    /// over those already set.
    func copyBudgets(to date: Date, overwrite: Bool) async throws {
        var parameters = Self.monthParameters(of: date)
        parameters["overwrite"] = overwrite
        try await write(Endpoints.budgetCopy, method: .post, parameters: parameters)
    }

    /// Monthly totals of `months` months, the last one `offset` months before the current one.
    /// - Returns: One row per month, oldest first, empty months included.
    func fetchTrends(months: Int, offset: Int = 0) async throws -> [TrendRow] {
        try await get(Endpoints.trends, parameters: ["months": months, "offset": offset])
    }

    func fetchInsights(for date: Date) async throws -> [Insight] {
        try await get(Endpoints.insights, parameters: Self.monthParameters(of: date))
    }

    func pointTransaction(id: Int) async throws {
        try await write(Endpoints.pointTransaction, method: .put, parameters: ["id": id])
    }

    /// Recategorize a transaction; the server also marks it pointed.
    func updateTransactionCategory(id: Int, categoryId: Int) async throws {
        try await write(Endpoints.updateCategory, method: .put, parameters: ["id": id, "category": categoryId])
    }

    /// Set the budget of a category for the month of `date`; a nil `note` is not sent.
    func createBudget(categoryId: Int, amount: Double, note: String? = nil, date: Date) async throws {
        var parameters = Self.monthParameters(of: date)
        parameters["amount"] = amount
        parameters["category"] = categoryId
        parameters["note"] = note
        try await write(Endpoints.budgets, method: .post, parameters: parameters)
    }

    // MARK: - Data Changes

    /// Pass the change markers of every response (`X-Carbure-Changes`) to `handler`, called
    /// on the thread of the response.
    func observeDataChanges(_ handler: @escaping @Sendable (DataChangeReport) -> Void) {
        stateLock.withLock { changeHandler = handler }
    }

    /// Versions of every kind of data (`GET /changes`, Carbure ≥ 1.11).
    /// - Throws: `ServerError` 404 on an older server.
    func fetchChanges() async throws -> DataChangeReport {
        let markers: [String: ChangeMarker] = try await get(Endpoints.changes)
        let versions = markers.reduce(into: [DataKind: Int]()) { versions, marker in
            if let kind = DataKind(rawValue: marker.key) { versions[kind] = marker.value.version }
        }
        return DataChangeReport(versions: versions)
    }

    /// A kind of `GET /changes`: `{"version": 97, "updated_at": "…"}`.
    private struct ChangeMarker: Decodable {
        let version: Int
    }

    // MARK: - Profile and Devices

    /// Profile of the signed-in user, with the display theme chosen in the app or the portal.
    func fetchProfile() async throws -> UserProfile {
        try await get(Endpoints.profile)
    }

    /// Save the display theme of the user on the server (409 until its migration is applied).
    func updateTheme(_ theme: AppTheme, userId: Int) async throws {
        try await write(Endpoints.user, method: .put, parameters: ["id": userId, "theme": theme.rawValue])
    }

    /// Ask the server to send a test push notification to the devices of the user.
    /// - Returns: The result of each device; none when no device is registered.
    func sendTestPushNotification() async throws -> [PushDeviceResult] {
        let data = try await send(makeRequest(Endpoints.testPush, method: .post), endpoint: Endpoints.testPush)
        // Results by device token; the PHP server encodes "no device" as an empty list
        if data.isEmpty || (try? JSONDecoder().decode([PushDeviceResult].self, from: data))?.isEmpty == true {
            return []
        }
        return Array(try JSONDecoder().decode([String: PushDeviceResult].self, from: data).values)
    }

    // MARK: - Requests

    /// GET an authenticated route and decode its answer.
    func get<Response: Decodable>(_ endpoint: String, parameters: Parameters? = nil) async throws -> Response {
        let request = try makeRequest(endpoint, method: .get, parameters: parameters)
        return try Self.decode(await send(request, endpoint: endpoint), endpoint: endpoint)
    }

    /// Send a write to an authenticated route, its parameters in the query string as the
    /// API expects. Its answer, possibly empty, is not read.
    func write(_ endpoint: String, method: Method, parameters: Parameters) async throws {
        _ = try await send(makeRequest(endpoint, method: method, parameters: parameters), endpoint: endpoint)
    }

    /// POST a JSON body to a public route (login) and decode the answer.
    private func post<Body: Encodable, Response: Decodable>(_ endpoint: String, body: Body) async throws -> Response {
        var request = try makeRequest(endpoint, method: .post, authenticated: false)
        // Without it the server would read a form (`application/x-www-form-urlencoded`,
        // the default of URLSession for a body)
        request.setValue(Configuration.jsonContentType, forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try Self.decode(await send(request, endpoint: endpoint), endpoint: endpoint)
    }

    /// Send `body` as JSON to an authenticated route, with `parameters` in the query string,
    /// and return the body of the answer: the routes of the account, whose passwords and codes
    /// must not appear in an address.
    func sendJSON<Body: Encodable>(
        _ endpoint: String,
        method: Method,
        parameters: Parameters? = nil,
        body: Body
    ) async throws -> Data {
        var request = try makeRequest(endpoint, method: method, parameters: parameters)
        request.setValue(Configuration.jsonContentType, forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        return try await send(request, endpoint: endpoint)
    }

    /// The request of `endpoint` on `base` (the current server by default), its parameters
    /// in the query string in a stable order, with the session token when `authenticated`.
    func makeRequest(
        _ endpoint: String,
        method: Method,
        parameters: Parameters? = nil,
        base: String? = nil,
        authenticated: Bool = true
    ) throws -> URLRequest {
        guard var components = URLComponents(string: (base ?? baseURL) + endpoint) else { throw URLError(.badURL) }
        if let parameters, !parameters.isEmpty {
            components.queryItems = parameters.keys.sorted().map { URLQueryItem(name: $0, value: parameters[$0]?.description) }
        }
        guard let url = components.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.setValue(Configuration.jsonContentType, forHTTPHeaderField: "Accept")
        if authenticated, let token = currentToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    /// Send `request` and return the body of its answer.
    /// - Throws: `CancellationError` when the task was cancelled, the server's `ServerError`
    ///   when it refused (status outside 2xx), else the `URLError` of the connection.
    func send(_ request: URLRequest, endpoint: String) async throws -> Data {
        try Task.checkCancellation()
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if error.isCancellation || Task.isCancelled { throw CancellationError() }
            Logger.network.error("\(endpoint) failed: \(error.localizedDescription)")
            throw error
        }
        guard let httpResponse = response as? HTTPURLResponse else { throw NetworkError.unexpectedResponse }
        if let report = DataChangeReport(response: httpResponse) {
            stateLock.withLock { changeHandler }?(report)
        }
        guard Configuration.validStatusCodes.contains(httpResponse.statusCode) else {
            Logger.network.error("\(endpoint) failed: HTTP \(httpResponse.statusCode)")
            throw ServerError(response: httpResponse, data: data) ?? ServerError(statusCode: httpResponse.statusCode)
        }
        return data
    }

    /// The JSON answer of `endpoint` decoded, or `NetworkError.unexpectedResponse`.
    static func decode<Response: Decodable>(_ data: Data, endpoint: String) throws -> Response {
        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            Logger.network.error("\(endpoint) answered an unexpected body: \(error.localizedDescription)")
            throw NetworkError.unexpectedResponse
        }
    }

    /// `month` and `year` of `date` for the API, in the Gregorian calendar whatever the
    /// calendar of the device (a Buddhist year would be 2569).
    static func monthParameters(of date: Date) -> Parameters {
        let components = Calendar.gregorian.dateComponents([.month, .year], from: date)
        return ["month": components.month ?? 1, "year": components.year ?? 1970]
    }
}

// MARK: - Errors

/// Failures of the app's side of an exchange with the server.
enum NetworkError: LocalizedError {
    /// The server answered with a body the app does not understand.
    case unexpectedResponse

    var errorDescription: String? {
        NSLocalizedString("The server sent an unexpected answer", comment: "Error: unknown response format")
    }
}

// MARK: - Calendar

extension Calendar {
    /// The calendar of the API's dates and months, in the user's time zone.
    static var gregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }
}
