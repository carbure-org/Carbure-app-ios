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

    /// Lock for thread-safe token access.
    private let tokenLock = NSLock()

    // MARK: - Constants

    private enum Configuration {
        /// Valid HTTP status codes for successful responses.
        static let validStatusCodes = 200..<300
    }

    /// The base URL for API requests, normalized with a trailing slash.
    private var baseURL: String {
        ServerConfiguration.baseURL
    }

    private enum Endpoints {
        static let login = "user/login"
        static let transactions = "transaction"
        static let categories = "category"
        static let budgets = "budget"
        static let insights = "budget/insights"
        static let pointTransaction = "transaction/pointed"
        static let updateCategory = "transaction/category"
        static let testPush = "device/push"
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
    private init() {}

    // MARK: - Authentication

    /// Response model for login API.
    struct LoginResponse: Codable {
        let token: String
    }

    /// Request body for login API.
    ///
    /// Sent as a JSON body: credentials plus the device info object (for push notifications).
    private struct LoginRequest: Encodable {
        let username: String
        let password: String
        let device: DeviceInfo

        struct DeviceInfo: Encodable {
            let name: String
            let token: String
        }
    }

    /// Authenticate user with username and password.
    ///
    /// - Parameters:
    ///   - username: The user's username.
    ///   - password: The user's password.
    /// - Returns: The authentication token.
    /// - Throws: Network or authentication errors.
    @MainActor
    func login(username: String, password: String) async throws -> String {
        Logger.viewCycle.info("Attempting login for user: \(username)")

        let deviceService = DeviceService.shared
        let loginRequest = LoginRequest(
            username: username,
            password: password,
            device: LoginRequest.DeviceInfo(
                name: deviceService.deviceModelIdentifier,
                token: deviceService.deviceToken ?? ""
            )
        )

        Logger.viewCycle.info("Device info - name: \(deviceService.deviceModelIdentifier), token: \(deviceService.deviceToken ?? "none")")

        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                baseURL + Endpoints.login,
                method: .post,
                parameters: loginRequest,
                encoder: JSONParameterEncoder.default
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .responseDecodable(of: LoginResponse.self) { response in
                switch response.result {
                case .success(let loginResponse):
                    Logger.viewCycle.info("Login successful")
                    // Store token in memory for session
                    self.authToken = loginResponse.token
                    continuation.resume(returning: loginResponse.token)
                case .failure(let error):
                    Logger.viewCycle.error("Login failed: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Clear the session token.
    func logout() {
        authToken = nil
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
        authToken = token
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
            AF.request(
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
            AF.request(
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
            AF.request(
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
    
    /// Fetch insights for a given date.
    ///
    /// - Parameter date: Reference date used to scope insight results.
    /// - Returns: Array of `Insight` items.
    /// - Throws: Networking or decoding errors.
    func fetchInsights(for date: Date) async throws -> [Insight] {
        let parameters = dateParameters(from: date)
        
        Logger.viewCycle.info("Fetching insights from server")
        
        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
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
            AF.request(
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
                    continuation.resume(throwing: error)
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
            AF.request(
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
                    continuation.resume(throwing: error)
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
            AF.request(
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
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    /// Ask the server to send a test push notification to this device.
    ///
    /// - Throws: Networking errors reported by Alamofire.
    func sendTestPushNotification() async throws {
        Logger.viewCycle.info("Requesting a test push notification")

        return try await withCheckedThrowingContinuation { continuation in
            AF.request(
                baseURL + Endpoints.testPush,
                method: .post,
                headers: authHeaders
            )
            .validate(statusCode: Configuration.validStatusCodes)
            .response { response in
                switch response.result {
                case .success:
                    Logger.viewCycle.info("Test push notification requested successfully")
                    continuation.resume()
                case .failure(let error):
                    Logger.viewCycle.error("Error requesting a test push notification: \(error.localizedDescription)")
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    // MARK: - Helper Methods
    
    /// Build query parameters for month/year from a Date.
    private func dateParameters(from date: Date) -> Parameters {
        let components = Calendar.current.dateComponents([.month, .year], from: date)
        return [
            "month": components.month ?? 1,
            "year": components.year ?? Calendar.current.component(.year, from: Date())
        ]
    }
}
