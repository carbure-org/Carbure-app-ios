//
//  CarbureNetworkService.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import OSLog
import Alamofire

// MARK: - Network Service

/// Centralized network service for API communication.
///
/// Responsibilities:
/// - Provide typed async APIs for fetching and mutating remote resources used by the app.
/// - Centralize endpoint strings and status-code validation.
///
/// Implementation notes:
/// - Uses Alamofire underneath and bridges callbacks to Swift concurrency using continuations.
/// - Exposes throwing async methods so callers can handle errors explicitly.
/// - The base URL is configurable via UserDefaults (key: "serverURL").
/// - JWT token is stored in memory only for the session duration.
final class CarbureNetworkService: @unchecked Sendable {

    // MARK: - Properties

    /// Shared singleton instance for application-wide use.
    static let shared = CarbureNetworkService()

    /// JWT token stored in memory for the current session.
    /// This is intentionally NOT persisted for security reasons.
    private var sessionToken: String?

    /// Whether the session runs on the public demo server instead of the configured one.
    private var demoSession = false

    /// Lock for thread-safe token access.
    private let tokenLock = NSLock()

    /// Alamofire session sending the requests: `AF` in the app, one answered by a
    /// stubbed server in the tests.
    private let session: Session

    /// Server used instead of the configured one: the server compatibility tests point
    /// the service at a test server without touching the user's settings.
    private let fixedBaseURL: String?

    // MARK: - Constants

    private enum Configuration {
        /// Valid HTTP status codes for successful responses.
        static let validStatusCodes = 200..<300
        /// Seconds before the user's test of a server gives up.
        static let healthCheckTimeout: TimeInterval = 10
    }

    /// The base URL for API requests, normalized with a trailing slash: the demo server
    /// during a demo session, so the configured server is left untouched.
    var baseURL: String {
        if let fixedBaseURL { return fixedBaseURL }
        return isDemoMode ? ServerConfiguration.Demo.baseURL : ServerConfiguration.baseURL
    }

    private enum Endpoints {
        static let login = "user/login"
        static let loginMfa = "user/login/mfa"
        static let health = "health"
        static let trends = "budget/trends"
        static let transactions = "transaction"
        static let categories = "category"
        static let budgets = "budget"
        static let insights = "budget/insights"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
        static let testPush = "device/push"
        static let user = "user"
        static let profile = "user/me"
    }

    /// The authentication token for API requests (thread-safe access).
    private var authToken: String? {
        get {
            tokenLock.lock()
            defer { tokenLock.unlock() }
            return sessionToken
        }
        set {
            tokenLock.lock()
            defer { tokenLock.unlock() }
            sessionToken = newValue
        }
    }

    /// Authorization headers for authenticated requests.
    private var authHeaders: HTTPHeaders {
        var headers: HTTPHeaders = []
        if let token = authToken {
            headers.add(.authorization(bearerToken: token))
        }
        return headers
    }
    
    // MARK: - Type Aliases
    private typealias TransactionsResponse = [Transaction]
    private typealias CategoriesResponse = [Category]
    private typealias BudgetsResponse = [Budget]
    private typealias InsightsResponse = [Insight]
    
    // MARK: - Initialization

    /// - Parameters:
    ///   - session: Session sending the requests; the app uses the shared instance.
    ///   - baseURL: Server to use instead of the configured one (`nil` in the app).
    init(session: Session = AF, baseURL: String? = nil) {
        self.session = session
        self.fixedBaseURL = baseURL.map(ServerConfiguration.normalized)
    }

    // MARK: - Authentication

    /// Request body for login API.
    ///
    /// Sent as a JSON body: credentials, the device info object (for push notifications) and
    /// `mfa`, telling the server that the app can answer a two-factor challenge.
    private struct LoginRequest: Encodable {
        let username: String
        let password: String
        let device: DeviceInfo
        let mfa = true
    }

    /// Request body of the second step of a two-factor login.
    private struct MfaLoginRequest: Encodable {
        let mfa_token: String
        let code: String
        let device: DeviceInfo
    }

    /// Device registered at login for the push notifications.
    private struct DeviceInfo: Encodable {
        let name: String
        let token: String
        let platform = "ios"
    }

    /// Device of this app, sent with each login.
    @MainActor
    private var currentDevice: DeviceInfo {
        let deviceService = DeviceService.shared
        return DeviceInfo(name: deviceService.deviceModelIdentifier, token: deviceService.deviceToken ?? "")
    }

    /// Authenticate user with username and password.
    ///
    /// - Parameters:
    ///   - username: The user's username.
    ///   - password: The user's password.
    /// - Returns: The session, or the challenge of the second factor to answer with `verifyMfa`.
    /// - Throws: Network or authentication errors.
    @MainActor
    func login(username: String, password: String) async throws -> LoginResult {
        Logger.viewCycle.info("Attempting login for user: \(username)")
        let request = LoginRequest(username: username, password: password, device: currentDevice)
        return try await authenticate(Endpoints.login, body: request)
    }

    /// Second step of a two-factor login: the code of the authenticator app, or a recovery code.
    ///
    /// - Parameters:
    ///   - challenge: The challenge returned by `login`.
    ///   - code: The 6-digit code, or a recovery code (`xxxxx-xxxxx`).
    /// - Returns: The recovery codes to show once when the authenticator was just registered.
    /// - Throws: Network or authentication errors (401 wrong code, 403 expired, 423 locked).
    @MainActor
    func verifyMfa(challenge: MfaChallenge, code: String) async throws -> [String] {
        let request = MfaLoginRequest(mfa_token: challenge.token, code: code, device: currentDevice)
        let response: LoginResponse = try await post(Endpoints.loginMfa, body: request)
        guard case .session(let token) = response.result else {
            throw AFError.responseValidationFailed(reason: .dataFileNil)
        }
        authToken = token
        return response.recoveryCodes ?? []
    }

    /// Health of the server, read before logging in (public route).
    /// - Parameter server: A server URL to check instead of the configured one, e.g. typed
    ///   on the login screen before being saved.
    func fetchHealth(of server: String? = nil) async throws -> ServerHealth {
        let base = server.map(ServerConfiguration.normalized) ?? baseURL
        return try await withCheckedThrowingContinuation { continuation in
            session.request(base + Endpoints.health, method: .get) { request in
                if server != nil { request.timeoutInterval = Configuration.healthCheckTimeout }
            }
                .validate(statusCode: Configuration.validStatusCodes)
                .responseDecodable(of: ServerHealth.self) { response in
                    continuation.resume(with: response.result.mapError { $0 as Error })
                }
        }
    }

    /// Post a login body and open the session when the server returns one.
    @MainActor
    private func authenticate<Body: Encodable & Sendable>(_ endpoint: String, body: Body) async throws -> LoginResult {
        let response: LoginResponse = try await post(endpoint, body: body)
        guard let result = response.result else {
            Logger.viewCycle.error("Login failed: unexpected response")
            throw AFError.responseValidationFailed(reason: .dataFileNil)
        }
        if case .session(let token) = result {
            Logger.viewCycle.info("Login successful")
            authToken = token
        } else {
            Logger.viewCycle.info("Login needs a second factor")
        }
        return result
    }

    /// POST a JSON body to a public route and decode the answer.
    private func post<Body: Encodable & Sendable, Response: Decodable & Sendable>(_ endpoint: String, body: Body) async throws -> Response {
        try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + endpoint,
                method: .post,
                parameters: body,
                encoder: JSONParameterEncoder.default
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: Response.self) { response in
                if case .failure(let error) = response.result {
                    Logger.viewCycle.error("Request \(endpoint) failed: \(error.localizedDescription)")
                    continuation.resume(throwing: ServerError(response: response.response, data: response.data) ?? error)
                    return
                }
                continuation.resume(with: response.result.mapError { $0 as Error })
            }
        }
    }

    /// Clear the session token.
    func logout() {
        authToken = nil
        isDemoMode = false
        Logger.viewCycle.info("User logged out, session token cleared")
    }

    /// Check if user has a valid session token.
    var isAuthenticated: Bool {
        guard let token = authToken else { return false }
        return !token.isEmpty
    }

    /// Get the current session token for external use (e.g., streaming requests).
    var currentToken: String? {
        authToken
    }

    /// Set the session token (used for biometric login).
    func setSessionToken(_ token: String) {
        isDemoMode = false
        authToken = token
    }

    // MARK: - Demo Mode

    /// Whether requests are answered by the demo backend (thread-safe access).
    private(set) var isDemoMode: Bool {
        get {
            tokenLock.lock()
            defer { tokenLock.unlock() }
            return demoSession
        }
        set {
            tokenLock.lock()
            defer { tokenLock.unlock() }
            demoSession = newValue
        }
    }

    /// Open a demo session: sign in to the public demo server with its shared account.
    /// - Throws: Network or authentication errors; the app then stays signed out.
    @MainActor
    func startDemoSession() async throws {
        isDemoMode = true
        do {
            let result = try await login(username: ServerConfiguration.Demo.username, password: ServerConfiguration.Demo.password)
            guard case .session = result else { throw AFError.responseValidationFailed(reason: .dataFileNil) }
            Logger.viewCycle.info("Demo session started")
        } catch {
            logout()
            throw error
        }
    }
    
    // MARK: - Public API Methods
    
    /// Fetch transactions for a given date.
    ///
    /// - Parameter date: Reference date used to scope transactions (usually month/year semantics).
    /// - Returns: An array of `Transaction` objects from the server.
    /// - Throws: Rethrows networking/parsing errors generated by Alamofire.
    func fetchTransactions(for date: Date) async throws -> [Transaction] {
        let parameters = dateParameters(from: date)
        Logger.viewCycle.info("Fetching transactions from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.transactions,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: TransactionsResponse.self) { response in
                switch response.result {
                case .success(let transactions):
                    continuation.resume(returning: transactions)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching transactions: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch all categories.
    ///
    /// - Returns: List of categories from the server.
    /// - Throws: Network or decoding errors.
    func fetchCategories() async throws -> [Category] {
        Logger.viewCycle.info("Fetching categories from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.categories,
                method: .get,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: CategoriesResponse.self) { response in
                switch response.result {
                case .success(let categories):
                    continuation.resume(returning: categories)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching categories: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch budgets for a given date with optional category filtering.
    ///
    /// - Parameters:
    ///   - date: Reference date (month/year) used by the API.
    ///   - category: Optional category id to restrict the budgets returned.
    /// - Returns: Array of `Budget` objects.
    /// - Throws: Networking or decoding errors.
    func fetchBudgets(for date: Date, category: Int? = 0) async throws -> [Budget] {
        var parameters = dateParameters(from: date)
        
        if let categoryId = category {
            parameters["category"] = categoryId
        }
        
        if let categoryId = category {
            Logger.viewCycle.info("Fetching budgets from server for category \(categoryId)")
        } else {
            Logger.viewCycle.info("Fetching budgets from server")
        }
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.budgets,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: BudgetsResponse.self) { response in
                switch response.result {
                case .success(let budgets):
                    continuation.resume(returning: budgets)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching budgets: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Fetch the monthly totals of `months` months, the last one `offset` months before the current one.
    ///
    /// - Returns: One row per month, oldest first, empty months included.
    func fetchTrends(months: Int, offset: Int = 0) async throws -> [TrendRow] {
        let parameters: Parameters = ["months": months, "offset": offset]

        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.trends,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: [TrendRow].self) { response in
                if case .failure(let error) = response.result {
                    Logger.viewCycle.error("Error fetching trends: \(error.localizedDescription)")
                }
                continuation.resume(with: response.result.mapError { $0 as Error })
            }
        }
    }

    /// Fetch insights for a given date.
    ///
    /// - Parameter date: Reference date used to scope insight results.
    /// - Returns: Array of `Insight` items.
    /// - Throws: Networking or decoding errors.
    func fetchInsights(for date: Date) async throws -> [Insight] {
        let parameters = dateParameters(from: date)
        
        Logger.viewCycle.info("Fetching insights from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.insights,
                method: .get,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: InsightsResponse.self) { response in
                switch response.result {
                case .success(let insights):
                    continuation.resume(returning: insights)
                case .failure(let error):
                    Logger.viewCycle.error("Error fetching insights: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }
    
    /// Point a transaction on the server by id.
    ///
    /// - Parameter id: Transaction identifier to point.
    /// - Throws: Networking errors reported by Alamofire.
    func pointTransaction(id: Int) async throws {
        Logger.viewCycle.info("Pointing transaction on server")
        
        let parameters: Parameters = ["id": id]
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.pointTransaction,
                method: .put,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Transaction pointed successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error pointing transaction: \(error.localizedDescription)")
                    continuation.resume(throwing: Self.writeFailure(response.response, response.data, error))
                }
            }
        }
    }
    
    /// Update a transaction's category on the server.
    ///
    /// - Parameters:
    ///   - id: Transaction identifier.
    ///   - categoryId: New category identifier to assign.
    /// - Throws: Networking errors.
    func updateTransactionCategory(id: Int, categoryId: Int) async throws {
        Logger.viewCycle.info("Updating transaction category on server")
        
        let parameters: Parameters = [
            "id": id,
            "category": categoryId
        ]
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.updateCategory,
                method: .put,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Category updated successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error updating category: \(error.localizedDescription)")
                    continuation.resume(throwing: Self.writeFailure(response.response, response.data, error))
                }
            }
        }
    }
    
    /// Create a new budget on server.
    ///
    /// - Parameters:
    ///   - categoryId: Category id for the new budget.
    ///   - amount: Budget amount in euros.
    ///   - date: Reference date used to compute month/year payload.
    /// - Throws: Networking errors.
    func createBudget(categoryId: Int, amount: Double, date: Date) async throws {
        Logger.viewCycle.info("Creating budget on server")
        
        let dateComponents = Calendar.current.dateComponents([.month, .year], from: date)

        let parameters: Parameters = [
            "month": dateComponents.month ?? 1,
            "year": dateComponents.year ?? Calendar.current.component(.year, from: Date()),
            "amount": amount,
            "category": categoryId
        ]
        
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.budgets,
                method: .post,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Budget created successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error creating budget: \(error.localizedDescription)")
                    continuation.resume(throwing: Self.writeFailure(response.response, response.data, error))
                }
            }
        }
    }

    /// Ask the server to send a test push notification to the devices of the user.
    ///
    /// - Returns: The result of each device (none when no device is registered).
    /// - Throws: Networking errors reported by Alamofire.
    func sendTestPushNotification() async throws -> [PushDeviceResult] {
        Logger.viewCycle.info("Requesting a test push notification")

        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.testPush,
                method: .post,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseData(emptyResponseCodes: [200, 204]) { response in
                switch response.result {
                case .success(let data):
                    Logger.viewCycle.info("Test push notification requested successfully")
                    // By device token; an empty PHP array (no device) is encoded as a JSON list
                    let results = (try? JSONDecoder().decode([String: PushDeviceResult].self, from: data)) ?? [:]
                    continuation.resume(returning: Array(results.values))
                case .failure(let error):
                    Logger.viewCycle.error("Error requesting a test push notification: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - Profile

    /// Profile of the signed-in user, with the display theme chosen in the app or the portal.
    func fetchProfile() async throws -> UserProfile {
        try await withCheckedThrowingContinuation { continuation in
            session.request(baseURL + Endpoints.profile, method: .get, headers: authHeaders)
                .validate(statusCode: Configuration.validStatusCodes)
                .responseDecodable(of: UserProfile.self) { response in
                    if case .failure(let error) = response.result {
                        Logger.viewCycle.error("Error fetching the profile: \(error.localizedDescription)")
                        continuation.resume(throwing: ServerError(response: response.response, data: response.data) ?? error)
                        return
                    }
                    continuation.resume(with: response.result.mapError { $0 as Error })
                }
        }
    }

    /// Save the display theme of the user on the server (409 until its migration is applied).
    func updateTheme(_ theme: AppTheme, userId: Int) async throws {
        let parameters: Parameters = ["id": userId, "theme": theme.rawValue]
        return try await withCheckedThrowingContinuation { continuation in
            session.request(
                baseURL + Endpoints.user,
                method: .put,
                parameters: parameters,
                encoding: URLEncoding.queryString,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                if case .failure(let error) = response.result {
                    Logger.viewCycle.error("Error saving the theme: \(error.localizedDescription)")
                    continuation.resume(throwing: ServerError(response: response.response, data: response.data) ?? error)
                    return
                }
                continuation.resume()
            }
        }
    }

    // MARK: - Helper Methods

    /// The error of a refused write: the server's when it answered, which turns the app
    /// read-only on a `403 read_only`.
    private static func writeFailure(_ response: HTTPURLResponse?, _ data: Data?, _ error: Error) -> Error {
        let failure = ServerError(response: response, data: data) ?? error
        UserAccess.report(failure)
        return failure
    }
    
    /// Build query parameters for month/year from a Date.
    private func dateParameters(from date: Date) -> Parameters {
        let components = Calendar.current.dateComponents([.month, .year], from: date)
        return [
            "month": components.month ?? 1,
            "year": components.year ?? Calendar.current.component(.year, from: Date())
        ]
    }
}
