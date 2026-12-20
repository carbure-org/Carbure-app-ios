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
        static let currency = "EUR"
        /// Accounts synchronized by the fake woob of the server: one succeeds, one fails.
        static let syncedAccount = "DEMO0000001@bnp"
        static let failingAccount = "fail@bank"
    }

    private enum Values {
        static let newBudget = 150.0
        static let trendMonths = 3
        static let viewerRole = "viewer"
        static let memberRole = "member"
        static let newPassword = "marie-new-password"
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

    @Test("The server gives the currency of its amounts")
    func currency() async throws {
        let health = try await service.fetchHealth()

        // Since server 1.14.0; the app shows euros without it
        guard let currency = health.currency else { return }
        #expect(currency == DataSet.currency)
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

    @Test("A wrong code of the second factor is refused, and the challenge can be answered again")
    func wrongTwoFactorCode() async throws {
        try await TestServer.requireMfa()
        let user = TestServer.User.marie
        guard case .challenge(let challenge) = try await service.login(username: user.rawValue, password: user.password) else {
            Issue.record("Expected a two-factor enrollment")
            return
        }
        let secret = try #require(challenge.secret)

        let error = await #expect(throws: ServerError.self) {
            try await service.verifyMfa(challenge: challenge, code: "000000")
        }
        #expect(error?.statusCode == ServerError.Status.unauthorized)
        #expect(!service.isAuthenticated)

        _ = try await service.verifyMfa(challenge: challenge, code: try TestServer.totp(secret: secret))
        #expect(service.isAuthenticated)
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
        #expect(Set(manager.recurringSeries.map(\.label)) == DataSet.recurringLabels)
        #expect(manager.recurringSeries.allSatisfy { (1...31).contains($0.day) })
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

    @Test("A parent category has its own budget, or the sum of those of its sub-categories")
    func ownBudgetOrSum() async throws {
        try await signIn()

        try await manager.createBudget(categoryId: DataSet.food, amount: 0, date: Date())
        let sum = try #require(manager.budgets.first { $0.id == DataSet.food })
        #expect(sum.isSumOfChildren)
        #expect(sum.budget == sum.children_budget)

        try await manager.createBudget(categoryId: DataSet.food, amount: Values.newBudget, date: Date())
        let own = try #require(manager.budgets.first { $0.id == DataSet.food })
        #expect(!own.isSumOfChildren)
        #expect(own.budget == Values.newBudget)
    }

    @Test("The budgets of a month are copied to the next one")
    func copyBudgets() async throws {
        try await signIn()
        let nextMonth = try #require(Calendar.gregorian.date(byAdding: .month, value: 1, to: Date()))
        try await manager.createBudget(categoryId: DataSet.restaurant, amount: Values.newBudget, date: Date())
        try await manager.loadBudgets(for: nextMonth)
        #expect(manager.copyableMonth == nextMonth)

        try await manager.copyBudgets(to: nextMonth, overwrite: false)

        #expect(manager.copyableMonth == nil)
        try await manager.loadSubBudgets(for: nextMonth, category: DataSet.food)
        #expect(manager.subBudgets.first { $0.id == DataSet.restaurant }?.budget == Values.newBudget)
    }

    @Test("The transactions put on a parent category itself are listed with its sub-budgets")
    func ownTransactions() async throws {
        try await signIn()
        try await manager.loadCategories()
        guard manager.server?.hasOwnTransactions == true else { return }
        try await manager.loadTransactions(for: Date())
        let moved = try transaction(labeled: DataSet.uncategorizedLabel)
        try await manager.updateTransactionCategory(moved, categoryId: DataSet.food)

        try await manager.loadSubBudgets(for: Date(), category: DataSet.food)

        let own = try #require(manager.subBudgets.first { $0.isOwn })
        #expect(own.id == DataSet.food)
        #expect(own.consummed > 0)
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

    // MARK: - My Profile

    @Test("A member changes their profile, then their password without losing the session")
    func saveProfile() async throws {
        try await signIn()
        let keychain = KeychainService(service: "com.carbure.tests.e2e.profile")
        defer { keychain.deleteCredentials() }
        keychain.saveCredentials(username: "marie", password: TestServer.User.marie.password, server: "server")
        let store = ProfileStore(networkService: service, keychain: keychain)
        let before = try await store.refresh()

        let saved = try await store.save(ProfileUpdate(firstname: "Maria", language: "en"))
        #expect(saved.firstname == "Maria")
        #expect(try await service.fetchProfile().language == "en")
        #expect(saved.email == before.email)

        do {
            _ = try await store.save(ProfileUpdate(password: Values.newPassword))
            Issue.record("The current password is asked")
        } catch {
            #expect((error as? ServerError)?.code == "current_password_required")
        }

        _ = try await store.save(ProfileUpdate(password: Values.newPassword, currentPassword: TestServer.User.marie.password))
        #expect(try await service.fetchProfile().username == "marie", "the session goes on with its new token")
        #expect(keychain.getCredentials()?.password == Values.newPassword)
        service.logout()
        let result = try await service.login(username: "marie", password: Values.newPassword)
        #expect(result == .session(token: try #require(service.currentToken)))
    }

    @Test("The notifications of a member are read, and saved setting by setting")
    func saveNotifications() async throws {
        try await signIn()
        let settings = try await service.fetchNotificationSettings()
        #expect(Set(settings.kinds).isSuperset(of: ["sync", "expense", "budget"]))

        let saved = try await service.updateNotificationSettings(
            NotificationsUpdate(preferences: ["sync": ["push": false]], budgetThreshold: 90, alertThreshold: "150.5")
        )
        #expect(saved.preferences["sync"]?.push == false)
        #expect(saved.budgetThreshold == 90)
        #expect(saved.alertThreshold == 150.5)
        #expect(try await service.updateNotificationSettings(NotificationsUpdate(alertThreshold: "")).alertThreshold == nil)

        do {
            _ = try await service.updateNotificationSettings(NotificationsUpdate(budgetThreshold: 300))
            Issue.record("A threshold out of range is refused")
        } catch {
            #expect((error as? ServerError)?.statusCode == 400)
        }
        #expect(try await service.fetchNotificationSettings().budgetThreshold == 90)

        if settings.hasCategoryThresholds, let budget = settings.budgets.first {
            let thresholds = [CategoryThreshold(category: budget.id, threshold: 80)]
            let withCategory = try await service.updateNotificationSettings(NotificationsUpdate(budgetAll: false, budgetThresholds: thresholds))
            #expect(withCategory.budgetAll == false)
            #expect(withCategory.budgetThresholds == thresholds)
        }
    }

    @Test("A member sets up two-factor authentication from their profile, then disables it")
    func profileMfa() async throws {
        try await signIn()
        let status = try await service.fetchMfaStatus()
        try #require(status.available, "No two-factor authentication on this server")
        #expect(!status.enabled)

        let setup = try await service.setupMfa()
        let codes = try await service.enableMfa(code: TestServer.totp(secret: setup.secret))
        #expect(!codes.isEmpty)
        #expect(try await service.fetchMfaStatus().enabled)

        do {
            try await service.disableMfa(code: "000000")
            Issue.record("A wrong code is refused")
        } catch {
            #expect(ProfileErrors.message(error) == NSLocalizedString(
                "Invalid code. Please try again", bundle: Bundle(for: ProfileStore.self), comment: ""
            ))
        }
        try await service.disableMfa(code: try #require(codes.first))
        #expect(try await !service.fetchMfaStatus().enabled)
    }

    @Test("The devices of a member are listed, and removed")
    func devices() async throws {
        try await signIn()
        let device = try #require(try await service.fetchDevices().first { $0.platform == "ios" }, "the device of the login is listed")
        // Before their migration, the browsers answer 404 or an empty list
        if let browsers = try? await service.fetchBrowsers() { #expect(browsers.isEmpty) }

        try await service.deleteDevice(id: device.id)
        #expect(try await service.fetchDevices().allSatisfy { $0.id != device.id })
        do {
            try await service.deleteDevice(id: device.id)
            Issue.record("A removed device is no longer found")
        } catch {
            #expect((error as? ServerError)?.statusCode == 404)
        }
    }

    // MARK: - Bank Synchronization

    @Test("The bank synchronization streams each account, and reports the one in error")
    func bankSync() async throws {
        try await signIn()
        let sut = BankSyncViewModel(networkService: service, session: .shared)

        await sut.startSync()

        let lines = sut.logLines
        #expect(lines.contains { $0.message.hasPrefix("Done \(DataSet.syncedAccount)") && $0.type == .success })
        #expect(lines.contains { $0.message.hasPrefix("Error syncing \(DataSet.failingAccount)") && $0.type == .error })
        #expect(lines.contains { $0.message == "Synchronization complete" })
        #expect(sut.syncState == .failed, "An account failed")
    }

    @Test("The bank synchronization is refused to a read-only member")
    func bankSyncReadOnly() async throws {
        try await signIn()
        guard try await service.fetchProfile().role != nil else { return }
        try await TestServer.setRole(Values.viewerRole, of: .marie)
        let sut = BankSyncViewModel(networkService: service, session: .shared)

        await sut.startSync()

        #expect(sut.syncState == .failed)
        #expect(sut.logLines.last?.message.contains(BankSyncError.readOnly.localizedDescription) == true)
    }

    // MARK: - Push Notifications

    @Test("The test push reports the answer of the push service for each device")
    func testPush() async throws {
        // The administrator has a device with a push token in the data set, besides the
        // one of this login; the test server has no key of the push service, so nothing
        // leaves it and every device is refused
        try await signIn(.admin)

        let results = try await service.sendTestPushNotification()

        #expect(!results.isEmpty)
        #expect(results.allSatisfy { !$0.success })
        guard case .failure(let reason) = SettingViewModel.outcome(of: results) else {
            Issue.record("Expected a refusal")
            return
        }
        #expect(!reason.isEmpty)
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
