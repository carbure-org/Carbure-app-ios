//
//  CarbureDataManagerTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on December 2026.
//

import Foundation
import Testing
@testable import carbure

/// The app's data cache: what it loads, and how pointing, recategorizing and budget
/// changes update it, against a stubbed server.
@MainActor
@Suite("Data manager")
struct CarbureDataManagerTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager
    /// Currency saved in a suite of this test, not in the app's settings.
    private let currency = ServerCurrency(defaults: UserDefaults(suiteName: "CarbureDataManagerTests.\(UUID())") ?? .standard)

    private typealias Path = ApiFixtures.Path

    // MARK: - Constants

    private enum Fixtures {
        static let unpointedId = 1
        static let pointedId = 2
        static let newCategoryId = 20
        static let date = DateComponents(calendar: .gregorian, year: 2026, month: 3, day: 15).date ?? Date()
    }

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session), currency: currency)
    }

    // MARK: - Helpers

    private func stubMonth() {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        server.on("GET", Path.insights, json: ApiFixtures.insights)
        server.on("GET", Path.trends, json: ApiFixtures.trends)
    }

    private func loadTransactions() async throws {
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        try await manager.loadTransactions(for: Fixtures.date)
    }

    private func loaded(_ id: Int) -> Transaction? {
        manager.transactions.first { $0.id == id }
    }

    // MARK: - Loading

    @Test("Loading a month fills every dataset")
    func loadMonth() async throws {
        stubMonth()

        try await manager.loadCategories()
        try await manager.loadBudgets(for: Fixtures.date)
        try await loadTransactions()
        try await manager.loadInsights(for: Fixtures.date)

        #expect(manager.categories.count == 3)
        #expect(manager.budgets.map(\.id) == [10, 20])
        #expect(manager.transactions.map(\.id) == [1, 2])
        #expect(manager.insights.count == 1)
    }

    @Test("Loading the categories applies the currency of the server")
    func loadCurrency() async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.health, json: #"{"status":"ok","version":"1.15.0","min_mobile_version":"1.0","currency":"CHF"}"#)

        try await manager.loadCategories()

        #expect(currency.code == "CHF")
    }

    @Test("A server without currency means the euro; a failed check keeps the saved one")
    func currencyOfOlderOrUnreachableServer() async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        currency.update(to: "USD")
        server.on("GET", Path.health, status: 500)
        try await manager.loadCategories()
        #expect(currency.code == "USD")

        server.on("GET", Path.health, json: ApiFixtures.health)
        try await manager.loadCategories()
        #expect(currency.code == ServerCurrency.defaultCode)
    }

    @Test("Ending the session forgets every dataset")
    func reset() async throws {
        stubMonth()
        server.on("GET", Path.recurringTransactions, json: ApiFixtures.recurringSeries)
        try await manager.loadCategories()
        try await loadTransactions()
        try await manager.loadMonthlyTrends(monthCount: 2)
        #expect(manager.recurringTransactionIds == [2])

        manager.reset()

        #expect(manager.categories.isEmpty)
        #expect(manager.transactions.isEmpty)
        #expect(manager.recurringTransactionIds.isEmpty)
        #expect(manager.monthlyTrends.isEmpty)
        #expect(manager.category(for: 11).id == 0)
    }

    @Test("A load whose task was cancelled changes nothing")
    func cancelledLoad() async throws {
        try await loadTransactions()
        server.on("GET", Path.transactions, json: "[]")

        let load = Task { try await manager.loadTransactions(for: Fixtures.date) }
        load.cancel()

        await #expect(throws: CancellationError.self) { try await load.value }
        #expect(manager.transactions.map(\.id) == [1, 2])
    }

    @Test("Categories are looked up by id, with a placeholder for an unknown one")
    func categoryLookup() async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)

        try await manager.loadCategories()

        #expect(manager.category(for: 11).name == "Supermarché")
        // The placeholder: id 0, and a localized name
        let unknown = manager.category(for: 999)
        #expect(unknown.id == 0)
        #expect(unknown.name == NSLocalizedString("Unknown category", comment: ""))
    }

    @Test("Sub-budgets are kept apart from the month's budgets")
    func subBudgets() async throws {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        try await manager.loadBudgets(for: Fixtures.date)
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)

        try await manager.loadSubBudgets(for: Fixtures.date, category: 10)

        #expect(manager.budgets.map(\.id) == [10, 20])
        #expect(manager.subBudgets.map(\.id) == [11])
        #expect(server.requests(to: Path.budgets).last?.query["category"] == "10")
    }

    @Test("A failed load throws and keeps the data already shown")
    func loadFailureKeepsData() async throws {
        try await loadTransactions()
        server.on("GET", Path.transactions, status: 500, json: ApiFixtures.serverFailure)

        await #expect(throws: ServerError.self) { try await manager.loadTransactions(for: Fixtures.date) }

        #expect(manager.transactions.map(\.id) == [1, 2])
    }

    @Test("Monthly trends are read oldest first")
    func monthlyTrends() async throws {
        server.on("GET", Path.trends, json: ApiFixtures.trends)

        try await manager.loadMonthlyTrends(monthCount: 2, endingAt: Date())

        #expect(manager.monthlyTrends.count == 2)
        #expect(manager.monthlyTrends.first?.debit == 1800)
    }

    // MARK: - Pointing

    @Test("Pointing a transaction marks it pointed once the server accepts")
    func pointTransaction() async throws {
        try await loadTransactions()
        server.on("PUT", Path.pointTransaction)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        try await manager.pointTransaction(transaction)

        #expect(loaded(Fixtures.unpointedId)?.isPointed == true)
    }

    @Test("A refused pointing leaves the transaction unpointed and throws")
    func pointTransactionRefused() async throws {
        try await loadTransactions()
        server.on("PUT", Path.pointTransaction, status: 500, json: ApiFixtures.serverFailure)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await #expect(throws: ServerError.self) { try await manager.pointTransaction(transaction) }

        #expect(loaded(Fixtures.unpointedId)?.isPointed == false)
    }

    // MARK: - Recategorizing

    @Test("Recategorizing a transaction moves it and points it")
    func updateCategory() async throws {
        try await loadTransactions()
        server.on("PUT", Path.updateCategory)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        try await manager.updateTransactionCategory(transaction, categoryId: Fixtures.newCategoryId)

        let updated = try #require(loaded(Fixtures.unpointedId))
        #expect(updated.category == Fixtures.newCategoryId)
        #expect(updated.isPointed)
        #expect(server.requests(to: Path.updateCategory).first?.query == ["id": "1", "category": "20"])
    }

    @Test("A refused recategorization leaves the transaction unchanged")
    func updateCategoryRefused() async throws {
        try await loadTransactions()
        server.on("PUT", Path.updateCategory, status: 403, json: ApiFixtures.unauthorized)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await #expect(throws: ServerError.self) {
            try await manager.updateTransactionCategory(transaction, categoryId: Fixtures.newCategoryId)
        }

        let unchanged = try #require(loaded(Fixtures.unpointedId))
        #expect(unchanged.category == 11)
        #expect(!unchanged.isPointed)
    }

    // MARK: - Budgets

    @Test("Creating a budget reloads the month's budgets")
    func createBudget() async throws {
        server.on("POST", Path.budgets)
        server.on("GET", Path.budgets, json: ApiFixtures.budgetsAfterCreation)

        try await manager.createBudget(categoryId: 10, amount: 600, date: Fixtures.date)

        #expect(manager.budgets.first { $0.id == 10 }?.budget == 600)
        #expect(server.requests(to: Path.budgets).map(\.method) == ["POST", "GET"])
    }

    @Test("The budget of a sub-category reloads the sub-budgets too, and sends its note")
    func createSubBudget() async throws {
        server.on("POST", Path.budgets)
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)
        try await manager.loadSubBudgets(for: Fixtures.date, category: 10)

        try await manager.createBudget(categoryId: 11, amount: 0, note: "canteen", date: Fixtures.date)

        let requests = server.requests(to: Path.budgets)
        #expect(requests.map(\.method) == ["GET", "POST", "GET", "GET"])
        #expect(requests[1].query["note"] == "canteen")
        #expect(requests.last?.query["category"] == "10")
    }

    @Test("The copy of the previous month is offered only for a month without any budget")
    func copyableMonth() async throws {
        let noBudget = #"[{"id":10,"name":"Courses","budget":0,"consummed":0,"progress":0}]"#
        server.on("GET", Path.budgetCopy, json: #"{"copyable":true}"#)
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        try await manager.loadBudgets(for: Fixtures.date)
        #expect(manager.copyableMonth == nil)
        #expect(server.requests(to: Path.budgetCopy).isEmpty)

        server.on("GET", Path.budgets, json: noBudget)
        try await manager.loadBudgets(for: Fixtures.date)
        #expect(manager.copyableMonth == Fixtures.date)

        // A server without the copy
        server.on("GET", Path.budgetCopy, status: 404, json: ApiFixtures.serverFailure)
        try await manager.loadBudgets(for: Fixtures.date)
        #expect(manager.copyableMonth == nil)
        #expect(manager.budgets.map(\.id) == [10])
    }

    @Test("The copied budgets are loaded")
    func copyBudgets() async throws {
        server.on("POST", Path.budgetCopy)
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)

        try await manager.copyBudgets(to: Fixtures.date, overwrite: true)

        let request = try #require(server.requests(to: Path.budgetCopy).first)
        #expect(request.method == "POST")
        #expect(request.query["overwrite"] == "true")
        #expect(manager.budgets.map(\.id) == [10, 20])
    }

    @Test("The transactions put on a parent itself are asked to a server that has them", arguments: [
        ("1.12.3", nil), ("1.13.0", "true")
    ] as [(String, String?)])
    func ownTransactions(version: String, own: String?) async throws {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.health, json: #"{"version": "\#(version)"}"#)
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)
        try await manager.loadCategories()

        try await manager.loadSubBudgets(for: Fixtures.date, category: 10)

        #expect(server.requests(to: Path.budgets).last?.query["own"] == own)
    }

    @Test("A refused budget throws and nothing is reloaded")
    func createBudgetRefused() async {
        server.on("POST", Path.budgets, status: 500, json: ApiFixtures.serverFailure)

        await #expect(throws: ServerError.self) {
            try await manager.createBudget(categoryId: 10, amount: 600, date: Fixtures.date)
        }

        #expect(server.requests(to: Path.budgets).map(\.method) == ["POST"])
    }

    // MARK: - Months

    @Test("Months before now count back across years, and are negative in the future")
    func monthsBeforeNow() {
        let calendar = Calendar(identifier: .gregorian)
        let now = DateComponents(calendar: calendar, year: 2026, month: 2, day: 10).date ?? Date()
        let november = DateComponents(calendar: calendar, year: 2025, month: 11, day: 30).date ?? Date()
        let april = DateComponents(calendar: calendar, year: 2026, month: 4, day: 1).date ?? Date()

        #expect(CarbureDataManager.monthsBeforeNow(november, now: now, calendar: calendar) == 3)
        #expect(CarbureDataManager.monthsBeforeNow(now, now: now, calendar: calendar) == 0)
        #expect(CarbureDataManager.monthsBeforeNow(april, now: now, calendar: calendar) == -2)
    }
}
