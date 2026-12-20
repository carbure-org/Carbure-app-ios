//
//  CarbureNetworkServiceTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import Foundation
import Testing
@testable import carbure

/// What the app sends to the Carbure API and how it reads the answers, against a
/// stubbed server.
@MainActor
@Suite("Network service")
struct CarbureNetworkServiceTests {

    // MARK: - Properties

    private let server = StubServer()
    private let service: CarbureNetworkService

    private typealias Path = ApiFixtures.Path

    // MARK: - Constants

    private enum Fixtures {
        static let username = "alice"
        static let password = "s3cret"
        static let mfaCode = "123456"
        static let transactionId = 42
        static let categoryId = 11
        static let budgetAmount = 600.0
        /// 15 March 2026: requests scoped to a month send `month=3&year=2026`.
        static let date = DateComponents(calendar: .current, year: 2026, month: 3, day: 15).date ?? Date()
    }

    // MARK: - Initialization

    init() {
        service = CarbureNetworkService(session: server.session)
    }

    // MARK: - Helpers

    /// Signs in so the following requests carry the session token.
    private func signIn() async throws {
        server.on("POST", Path.login, json: ApiFixtures.session)
        _ = try await service.login(username: Fixtures.username, password: Fixtures.password)
    }

    // MARK: - Login

    @Test("Login with a session stores the token")
    func loginWithSession() async throws {
        server.on("POST", Path.login, json: ApiFixtures.session)

        let result = try await service.login(username: Fixtures.username, password: Fixtures.password)

        #expect(result == .session(token: ApiFixtures.token))
        #expect(service.isAuthenticated)
        #expect(service.currentToken == ApiFixtures.token)
    }

    @Test("Login sends the credentials, the device and the MFA capability as JSON")
    func loginBody() async throws {
        try await signIn()

        let body = try #require(server.requests(to: Path.login).first?.jsonBody)
        #expect(body["username"] as? String == Fixtures.username)
        #expect(body["password"] as? String == Fixtures.password)
        #expect(body["mfa"] as? Bool == true)
        let device = try #require(body["device"] as? [String: Any])
        #expect(device["platform"] as? String == "ios")
    }

    @Test("Login posts JSON, without the token of a previous session")
    func loginHeaders() async throws {
        try await signIn()
        try await signIn()

        let request = try #require(server.requests(to: Path.login).last)
        // The server reads a body of another type as a form
        #expect(request.headers["Content-Type"] == "application/json")
        #expect(request.headers["Authorization"] == nil)
    }

    @Test("The session of the app keeps no cookie and no HTTP cache")
    func ephemeralSession() {
        let configuration = CarbureNetworkService.makeSession().configuration

        #expect(configuration.httpCookieStorage == nil)
        #expect(!configuration.httpShouldSetCookies)
        #expect(configuration.urlCache == nil)
    }

    @Test("Login asking for a second factor returns the challenge without opening the session")
    func loginWithChallenge() async throws {
        server.on("POST", Path.login, json: ApiFixtures.verifyChallenge)

        let result = try await service.login(username: Fixtures.username, password: Fixtures.password)

        #expect(result == .challenge(MfaChallenge(kind: .verify, token: "challenge-token", secret: nil, otpauthURL: nil)))
        #expect(!service.isAuthenticated)
    }

    @Test("Answering the challenge opens the session and returns the recovery codes")
    func verifyMfa() async throws {
        server.on("POST", Path.loginMfa, json: ApiFixtures.mfaSession)
        let challenge = MfaChallenge(kind: .enroll, token: "challenge-token", secret: "JBSWY3DP", otpauthURL: nil)

        let codes = try await service.verifyMfa(challenge: challenge, code: Fixtures.mfaCode)

        #expect(codes == ["abcde-fghij", "klmno-pqrst"])
        #expect(service.currentToken == ApiFixtures.token)
        let body = try #require(server.requests(to: Path.loginMfa).first?.jsonBody)
        #expect(body["mfa_token"] as? String == "challenge-token")
        #expect(body["code"] as? String == Fixtures.mfaCode)
    }

    @Test("Wrong credentials throw the server's message and keep the app signed out")
    func loginRejected() async throws {
        server.on("POST", Path.login, status: 401, json: ApiFixtures.unauthorized)

        let error = await #expect(throws: ServerError.self) {
            try await service.login(username: Fixtures.username, password: Fixtures.password)
        }

        #expect(error == ServerError(statusCode: 401, message: "Invalid credentials"))
        #expect(!service.isAuthenticated)
    }

    @Test("A wrong MFA code throws and keeps the app signed out")
    func verifyMfaRejected() async throws {
        server.on("POST", Path.loginMfa, status: 401, json: ApiFixtures.unauthorized)
        let challenge = MfaChallenge(kind: .verify, token: "challenge-token", secret: nil, otpauthURL: nil)

        await #expect(throws: ServerError.self) {
            try await service.verifyMfa(challenge: challenge, code: Fixtures.mfaCode)
        }
        #expect(!service.isAuthenticated)
    }

    @Test("Logout clears the token: later requests are sent without it")
    func logout() async throws {
        try await signIn()
        server.on("GET", Path.categories, json: "[]")

        service.logout()
        _ = try await service.fetchCategories()

        #expect(!service.isAuthenticated)
        #expect(server.requests(to: Path.categories).first?.headers["Authorization"] == nil)
    }

    // MARK: - Authenticated Reads

    @Test("Data requests carry the bearer token and the month")
    func fetchTransactions() async throws {
        try await signIn()
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)

        let transactions = try await service.fetchTransactions(for: Fixtures.date)

        #expect(transactions.map(\.id) == [1, 2])
        #expect(transactions.first?.amount == -60.99)
        let request = try #require(server.requests(to: Path.transactions).first)
        #expect(request.headers["Authorization"] == "Bearer \(ApiFixtures.token)")
        #expect(request.query == ["month": "3", "year": "2026"])
    }

    @Test("Budgets of the month are requested without a category, sub-budgets with their parent")
    func fetchBudgets() async throws {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)

        let budgets = try await service.fetchBudgets(for: Fixtures.date, category: nil)
        _ = try await service.fetchBudgets(for: Fixtures.date, category: 10)

        #expect(budgets.map(\.id) == [10, 20])
        let requests = server.requests(to: Path.budgets)
        #expect(requests.count == 2)
        #expect(requests.first?.query["category"] == nil)
        #expect(requests.last?.query["category"] == "10")
    }

    @Test("Categories, insights and trends decode")
    func fetchReferenceData() async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.insights, json: ApiFixtures.insights)
        server.on("GET", Path.trends, json: ApiFixtures.trends)

        let categories = try await service.fetchCategories()
        let insights = try await service.fetchInsights(for: Fixtures.date)
        let trends = try await service.fetchTrends(months: 2, offset: 1)

        #expect(categories.count == 3)
        #expect(categories.first { $0.id == 11 }?.parent_category == 10)
        #expect(insights.first?.amount == -1234.5)
        #expect(trends.map(\.month) == ["2026-11", "2026-12"])
        #expect(server.requests(to: Path.trends).first?.query == ["months": "2", "offset": "1"])
    }

    @Test("A server error is thrown, not turned into empty data")
    func fetchFailure() async throws {
        server.on("GET", Path.transactions, status: 500, json: ApiFixtures.serverFailure)

        let error = await #expect(throws: ServerError.self) {
            try await service.fetchTransactions(for: Fixtures.date)
        }
        #expect(error?.statusCode == 500)
    }

    @Test("An unreachable server throws the error of the connection")
    func unreachableServer() async throws {
        server.goOffline()

        await #expect(throws: URLError.self) {
            try await service.fetchTransactions(for: Fixtures.date)
        }
    }

    @Test("An unexpected body is a decoding error")
    func malformedBody() async throws {
        server.on("GET", Path.transactions, json: #"{"unexpected":true}"#)

        await #expect(throws: NetworkError.unexpectedResponse) {
            try await service.fetchTransactions(for: Fixtures.date)
        }
    }

    // MARK: - Writes

    @Test("Pointing a transaction sends its id with PUT")
    func pointTransaction() async throws {
        try await signIn()
        server.on("PUT", Path.pointTransaction)

        try await service.pointTransaction(id: Fixtures.transactionId)

        let request = try #require(server.requests(to: Path.pointTransaction).first)
        #expect(request.method == "PUT")
        #expect(request.query == ["id": "42"])
        #expect(request.headers["Authorization"] == "Bearer \(ApiFixtures.token)")
    }

    @Test("Recategorizing a transaction sends its id and the new category")
    func updateCategory() async throws {
        server.on("PUT", Path.updateCategory)

        try await service.updateTransactionCategory(id: Fixtures.transactionId, categoryId: Fixtures.categoryId)

        #expect(server.requests(to: Path.updateCategory).first?.query == ["id": "42", "category": "11"])
    }

    @Test("Creating a budget sends the month, the year, the amount and the category")
    func createBudget() async throws {
        server.on("POST", Path.budgets)

        try await service.createBudget(categoryId: 10, amount: Fixtures.budgetAmount, date: Fixtures.date)

        let request = try #require(server.requests(to: Path.budgets).first)
        #expect(request.method == "POST")
        #expect(request.query["month"] == "3")
        #expect(request.query["year"] == "2026")
        #expect(request.query["category"] == "10")
        #expect(Double(request.query["amount"] ?? "") == Fixtures.budgetAmount)
        #expect(request.query["note"] == nil, "The current note is kept")
    }

    @Test("A refused write throws", arguments: [401, 403, 500])
    func writeRefused(status: Int) async throws {
        server.on("PUT", Path.pointTransaction, status: status, json: ApiFixtures.serverFailure)

        await #expect(throws: (any Error).self) {
            try await service.pointTransaction(id: Fixtures.transactionId)
        }
    }

    // MARK: - Other Routes

    @Test("The health of a server typed on the login screen is read from that server")
    func healthOfAnotherServer() async throws {
        server.on("GET", Path.health, json: #"{"status":"ok","version":"1.5.0","min_mobile_version":"1.2"}"#)

        let health = try await service.fetchHealth(of: "https://other.example.com/api")

        #expect(health.version == "1.5.0")
        #expect(health.requiresUpdate(of: "1.1"))
        #expect(server.requests(to: Path.health).first?.path == "/api/health")
    }

    @Test("A test push without any registered device returns no result")
    func testPushWithoutDevice() async throws {
        server.on("POST", Path.testPush, json: "[]")

        let results = try await service.sendTestPushNotification()

        #expect(results.isEmpty)
    }
}
