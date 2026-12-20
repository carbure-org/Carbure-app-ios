//
//  ServerCompatibilityTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import Foundation
import Testing
@testable import carbure

/// The app against a real Carbure server: every request the app sends is accepted, and
/// every answer is read as the screens need it. Run before a release with `e2e/run.sh`,
/// against the server version to support (see `e2e/README.md`); skipped otherwise.
///
/// The tests go through the app's own `CarbureNetworkService` and `CarbureDataManager`,
/// on the server's data set, recreated before each test (one database: run serially).
@MainActor
@Suite(
    "Server compatibility",
    .serialized,
    .enabled(if: TestServer.isConfigured, "Set CARBURE_E2E_SERVER, see e2e/README.md")
)
struct ServerCompatibilityTests {

    // MARK: - Properties

    private let service: CarbureNetworkService
    private let manager: CarbureDataManager

    // MARK: - Constants

    /// The server's data set (`tests/e2e/server/seed.php` of the server repository).
    private enum DataSet {
        static let categoryCount = 8
        static let transactionsThisMonth = 6
        static let food = 1
        static let supermarket = 2
        static let restaurant = 3
        static let housing = 4
        static let supermarketBudget = 300.0
        static let restaurantBudget = 100.0
        static let housingBudget = 1000.0
        static let unpointedLabel = "CB SUPERMARCHE CASINO"
        static let uncategorizedLabel = "CB BOULANGERIE PAUL"
        static let uncategorized = 0
        /// Found every month of the data set, the only recurring series.
        static let recurringLabels: Set = ["PRLV LOYER AGENCE", "VIR SALAIRE ACME"]
    }

    private enum Values {
        static let newBudget = 150.0
        static let trendMonths = 3
        static let viewerRole = "viewer"
        static let memberRole = "member"
    }

    // MARK: - Initialization

    init() async throws {
        try await TestServer.reset()
        service = CarbureNetworkService(baseURL: TestServer.baseURL)
        manager = CarbureDataManager(networkService: service)
    }

    // MARK: - Helpers

    private func signIn(_ user: TestServer.User = .marie) async throws {
        let result = try await service.login(username: user.rawValue, password: user.password)
        #expect(result == .session(token: try #require(service.currentToken)))
    }

    private func transaction(labeled label: String) throws -> Transaction {
        try #require(manager.transactions.first { $0.label == label }, "No transaction \(label)")
    }

    // MARK: - Server

    @Test("The server accepts this version of the app")
    func serverAcceptsThisApp() async throws {
        let health = try await service.fetchHealth()

        let appVersion = AppData.version()
        #expect(!health.requiresUpdate(of: appVersion),
                "The server needs the app \(health.minimumAppVersion ?? "?"), this is \(appVersion)")
        #expect(!health.isTooOld, "The app needs a server \(ServerHealth.minimumServerVersion) or later")
    }

    // MARK: - Login

    @Test("A member signs in, and reads his profile")
    func signInAndProfile() async throws {
        try await signIn()

        let profile = try await service.fetchProfile()
        // No role before server 1.14.0: the app then gives full access
        #expect(profile.role == nil || profile.role == Values.memberRole)
        #expect(!UserAccess.isReadOnly(role: profile.role))
        #expect(profile.theme != nil)
    }

    @Test("A wrong password is refused with a message to show")
    func wrongPassword() async throws {
        let error = await #expect(throws: ServerError.self) {
            try await service.login(username: TestServer.User.marie.rawValue, password: "wrong")
        }

        #expect(error?.statusCode == 401)
        #expect(error?.message?.isEmpty == false)
        #expect(!service.isAuthenticated)
    }

    @Test("When the server requires it, a member registers an authenticator, then signs in with a code")
    func twoFactorLogin() async throws {
        try await TestServer.requireMfa()
        let user = TestServer.User.marie

        let enrollment = try await service.login(username: user.rawValue, password: user.password)
        guard case .challenge(let challenge) = enrollment else {
            Issue.record("Expected a two-factor enrollment, got \(enrollment)")
            return
        }
        #expect(challenge.kind == .enroll)
        let secret = try #require(challenge.secret)
        let recoveryCodes = try await service.verifyMfa(challenge: challenge, code: try TestServer.totp(secret: secret))
        #expect(service.isAuthenticated)
        #expect(!recoveryCodes.isEmpty)

        service.logout()
        let nextLogin = try await service.login(username: user.rawValue, password: user.password)
        switch nextLogin {
        case .session:
            // The server skips the code for a device it knows: the push token sent at login
            #expect(DeviceService.shared.deviceToken?.isEmpty == false,
                    "Signed in without a code, from a device the server cannot know")
        case .challenge(let next):
            #expect(next.kind == .verify)
            // A recovery code: the authenticator code of this 30 s window was just used
            _ = try await service.verifyMfa(challenge: next, code: try #require(recoveryCodes.first))
            #expect(service.isAuthenticated)
        }
    }

    // MARK: - Reading

    /// What the app loads for a month: its categories, budgets, transactions and insights.
    private func loadMonth() async throws {
        try await manager.loadCategories()
        try await manager.loadBudgets(for: Date())
        try await manager.loadTransactions(for: Date())
        try await manager.loadInsights(for: Date())
    }

    @Test("Every screen's data of the month is read")
    func monthData() async throws {
        try await signIn()

        try await loadMonth()

        #expect(manager.categories.count == DataSet.categoryCount)
        #expect(manager.transactions.count == DataSet.transactionsThisMonth)
        #expect(manager.budgets.first { $0.id == DataSet.housing }?.budget == DataSet.housingBudget)
        #expect(!manager.insights.isEmpty)
    }

    @Test("The rent and the salary are the recurring transactions of the month")
    func recurringTransactions() async throws {
        try await signIn()

        try await manager.loadTransactions(for: Date())

        let recurring = manager.transactions.filter { manager.recurringTransactionIds.contains($0.id) }
        #expect(Set(recurring.map(\.label)) == DataSet.recurringLabels)
    }

    @Test("The budgets of a category's sub-categories are read")
    func subBudgets() async throws {
        try await signIn()

        try await manager.loadSubBudgets(for: Date(), category: DataSet.food)

        let amounts = Dictionary(uniqueKeysWithValues: manager.subBudgets.map { ($0.id, $0.budget) })
        #expect(amounts[DataSet.supermarket] == DataSet.supermarketBudget)
        #expect(amounts[DataSet.restaurant] == DataSet.restaurantBudget)
    }

    @Test("The trends of the last months are read")
    func trends() async throws {
        try await signIn()

        try await manager.loadMonthlyTrends(monthCount: Values.trendMonths, endingAt: Date())

        #expect(manager.monthlyTrends.count == Values.trendMonths)
    }

    // MARK: - Writing

    @Test("A pointed transaction stays pointed on the server")
    func pointTransaction() async throws {
        try await signIn()
        try await manager.loadTransactions(for: Date())
        let unpointed = try transaction(labeled: DataSet.unpointedLabel)
        #expect(!unpointed.isPointed)

        try await manager.pointTransaction(unpointed)

        try await manager.loadTransactions(for: Date())
        #expect(try transaction(labeled: DataSet.unpointedLabel).isPointed)
    }

    @Test("A recategorized transaction keeps its new category on the server, and is pointed")
    func recategorize() async throws {
        try await signIn()
        try await manager.loadTransactions(for: Date())
        let uncategorized = try transaction(labeled: DataSet.uncategorizedLabel)
        #expect(uncategorized.category == DataSet.uncategorized)

        try await manager.updateTransactionCategory(uncategorized, categoryId: DataSet.supermarket)

        try await manager.loadTransactions(for: Date())
        let updated = try transaction(labeled: DataSet.uncategorizedLabel)
        #expect(updated.category == DataSet.supermarket)
        #expect(updated.isPointed)
    }

    @Test("A budget set in the app is the budget of the month")
    func setBudget() async throws {
        try await signIn()

        try await manager.createBudget(categoryId: DataSet.restaurant, amount: Values.newBudget, date: Date())

        try await manager.loadSubBudgets(for: Date(), category: DataSet.food)
        #expect(manager.subBudgets.first { $0.id == DataSet.restaurant }?.budget == Values.newBudget)
    }

    @Test("Every response tells the versions of the data, and a write the kinds it bumped")
    func dataChanges() async throws {
        let reports = ReportRecorder()
        let observed = CarbureNetworkService(baseURL: TestServer.baseURL)
        _ = try await observed.login(username: TestServer.User.marie.rawValue, password: TestServer.User.marie.password)
        observed.observeDataChanges { reports.append($0) }

        let before = try await observed.fetchChanges()
        _ = try await observed.fetchCategories()
        try await observed.createBudget(categoryId: DataSet.restaurant, amount: Values.newBudget, date: Date())
        let after = try await observed.fetchChanges()

        let read = try #require(reports.all.dropFirst().first, "No X-Carbure-Changes on a read")
        #expect(Set(before.versions.keys).isSuperset(of: [.transactions, .budgets, .categories, .insights]))
        #expect(read.versions == before.versions)
        let write = try #require(reports.all.dropFirst(2).first)
        #expect(write.changed.contains(.budgets))
        #expect(after.versions[.budgets] == (before.versions[.budgets] ?? 0) + 1)
    }

    @Test("The theme chosen in the app is saved in the profile")
    func saveTheme() async throws {
        try await signIn()
        let profile = try await service.fetchProfile()

        try await service.updateTheme(.dark, userId: profile.id)

        #expect(try await service.fetchProfile().theme == .dark)
    }

    // MARK: - Read-Only Member

    @Test("A read-only member reads the month, and his writes are refused as read-only")
    func readOnlyMember() async throws {
        try await signIn()
        // Roles came with server 1.14.0: before, every member can write (see signInAndProfile)
        guard try await service.fetchProfile().role != nil else { return }
        try await TestServer.setRole(Values.viewerRole, of: .marie)

        #expect(UserAccess.isReadOnly(role: try await service.fetchProfile().role))
        try await loadMonth()
        #expect(manager.transactions.count == DataSet.transactionsThisMonth)

        let unpointed = try transaction(labeled: DataSet.unpointedLabel)
        let error = await #expect(throws: ServerError.self) {
            try await service.pointTransaction(id: unpointed.id)
        }
        #expect(error?.isReadOnly == true)
    }
}

// MARK: - Report Recorder

/// Change markers received by a service, from the threads of its responses.
private final class ReportRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var reports: [DataChangeReport] = []

    var all: [DataChangeReport] { lock.withLock { reports } }

    func append(_ report: DataChangeReport) {
        lock.withLock { reports.append(report) }
    }
}
