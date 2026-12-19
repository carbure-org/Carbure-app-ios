//
//  CarbureNetworkService.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import OSLog
import Alamofire

// MARK: - Network Service

/// Typed async access to the Carbure API.
///
/// - Every request goes through `get`, `write` or `post`, which validate the status, decode
///   the answer and turn a refusal of the server into a `ServerError`.
/// - Requests are cancelled with the task awaiting them (Alamofire's async API), which then
///   throws `CancellationError`.
/// - The JWT is kept in memory only, for the duration of the session.
final class CarbureNetworkService: @unchecked Sendable {

    // MARK: - Properties

    /// Shared singleton instance for application-wide use.
    static let shared = CarbureNetworkService()

    /// Alamofire session sending the requests: `AF` in the app, one answered by a
    /// stubbed server in the tests.
    private let session: Session

    /// Server used instead of the configured one: the server compatibility tests point
    /// the service at a test server without touching the user's settings.
    private let fixedBaseURL: String?

    /// Guards `sessionToken` and `demoSession`, read from any thread by the requests.
    private let stateLock = NSLock()
    /// JWT of the session; intentionally never persisted.
    private var sessionToken: String?
    /// Whether the session runs on the public demo server instead of the configured one.
    private var demoSession = false

    // MARK: - Constants

    private enum Configuration {
        static let validStatusCodes = 200..<300
        /// Answers of the writes, which may have no body.
        static let emptyResponseCodes: Set<Int> = [200, 201, 204]
        /// Seconds before a health check gives up: it runs before each login, so an
        /// unreachable server is reported quickly.
        static let healthCheckTimeout: TimeInterval = 10
    }

    private enum Endpoints {
        static let login = "user/login"
        static let loginMfa = "user/login/mfa"
        static let health = "health"
        static let trends = "budget/trends"
        static let transactions = "transaction"
        static let recurringTransactions = "transaction/recurring"
        static let categories = "category"
        static let budgets = "budget"
        static let insights = "budget/insights"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
        static let testPush = "device/push"
        static let user = "user"
        static let profile = "user/me"
    }

    // MARK: - Initialization

    /// - Parameters:
    ///   - session: Session sending the requests; the app uses the shared instance.
    ///   - baseURL: Server to use instead of the configured one (`nil` in the app).
    init(session: Session = AF, baseURL: String? = nil) {
        self.session = session
        self.fixedBaseURL = baseURL.map(ServerConfiguration.normalized)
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

    private var authHeaders: HTTPHeaders {
        guard let token = currentToken else { return [] }
        return [.authorization(bearerToken: token)]
    }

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
        let request = session.request(base + Endpoints.health, method: .get) { request in
            request.timeoutInterval = Configuration.healthCheckTimeout
        }
        return try await decode(request, endpoint: Endpoints.health)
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
    func fetchBudgets(for date: Date, category: Int? = nil) async throws -> [Budget] {
        var parameters = Self.monthParameters(of: date)
        parameters["category"] = category
        return try await get(Endpoints.budgets, parameters: parameters)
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

    /// Set the budget of a category for the month of `date`.
    func createBudget(categoryId: Int, amount: Double, date: Date) async throws {
        var parameters = Self.monthParameters(of: date)
        parameters["amount"] = amount
        parameters["category"] = categoryId
        try await write(Endpoints.budgets, method: .post, parameters: parameters)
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
        let request = session.request(baseURL + Endpoints.testPush, method: .post, headers: authHeaders)
        let data = try Self.value(
            of: await request.validate(statusCode: Configuration.validStatusCodes)
                .serializingData(emptyResponseCodes: Configuration.emptyResponseCodes).response,
            endpoint: Endpoints.testPush
        )
        // Results by device token; the PHP server encodes "no device" as an empty list
        if data.isEmpty || (try? JSONDecoder().decode([PushDeviceResult].self, from: data))?.isEmpty == true {
            return []
        }
        return Array(try JSONDecoder().decode([String: PushDeviceResult].self, from: data).values)
    }

    // MARK: - Requests

    /// GET an authenticated route and decode its answer.
    private func get<Response: Decodable & Sendable>(_ endpoint: String, parameters: Parameters? = nil) async throws -> Response {
        let request = session.request(
            baseURL + endpoint,
            method: .get,
            parameters: parameters,
            encoding: URLEncoding.queryString,
            headers: authHeaders
        )
        return try await decode(request, endpoint: endpoint)
    }

    /// Send a write to an authenticated route, its parameters in the query string as the API expects.
    private func write(_ endpoint: String, method: HTTPMethod, parameters: Parameters) async throws {
        let request = session.request(
            baseURL + endpoint,
            method: method,
            parameters: parameters,
            encoding: URLEncoding.queryString,
            headers: authHeaders
        )
        _ = try Self.value(
            of: await request.validate(statusCode: Configuration.validStatusCodes)
                .serializingData(emptyResponseCodes: Configuration.emptyResponseCodes).response,
            endpoint: endpoint
        )
    }

    /// POST a JSON body to a public route (login) and decode the answer.
    private func post<Body: Encodable & Sendable, Response: Decodable & Sendable>(_ endpoint: String, body: Body) async throws -> Response {
        let request = session.request(
            baseURL + endpoint,
            method: .post,
            parameters: body,
            encoder: JSONParameterEncoder.default
        )
        return try await decode(request, endpoint: endpoint)
    }

    private func decode<Response: Decodable & Sendable>(_ request: DataRequest, endpoint: String) async throws -> Response {
        try Self.value(
            of: await request.validate(statusCode: Configuration.validStatusCodes)
                .serializingDecodable(Response.self).response,
            endpoint: endpoint
        )
    }

    /// The value of a response, or the error to throw: `CancellationError` when the task
    /// was cancelled, the server's `ServerError` when it refused, else Alamofire's error.
    private static func value<Value>(of response: DataResponse<Value, AFError>, endpoint: String) throws -> Value {
        switch response.result {
        case .success(let value):
            return value
        case .failure(let error):
            if error.isExplicitlyCancelledError { throw CancellationError() }
            Logger.network.error("\(endpoint) failed: \(error.localizedDescription)")
            throw ServerError(response: response.response, data: response.data) ?? error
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
