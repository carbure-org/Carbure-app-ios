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

    private typealias Path = ApiFixtures.Path

    // MARK: - Constants

    private enum Fixtures {
        static let unpointedId = 1
        static let pointedId = 2
        static let newCategoryId = 20
        static let date = DateComponents(calendar: .current, year: 2026, month: 3, day: 15).date ?? Date()
    }

    // MARK: - Initialization

    init() {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
    }

    // MARK: - Helpers

    private func stubMonth() {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        server.on("GET", Path.insights, json: ApiFixtures.insights)
        server.on("GET", Path.trends, json: ApiFixtures.trends)
    }

    private func loadTransactions() async {
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        await manager.loadTransactions(for: Fixtures.date)
    }

    private func loaded(_ id: Int) -> Transaction? {
        manager.transactions.first { $0.id == id }
    }

    // MARK: - Loading

    @Test("Loading a month fills every dataset and ends the progress")
    func loadAllData() async {
        stubMonth()

        await manager.loadAllData(for: Fixtures.date)

        #expect(manager.categories.count == 3)
        #expect(manager.budgets.map(\.id) == [10, 20])
        #expect(manager.transactions.map(\.id) == [1, 2])
        #expect(manager.insights.count == 1)
        #expect(manager.loadingProgress == 1)
        #expect(!manager.isLoading)
        #expect(manager.error == nil)
    }

    @Test("Categories are looked up by id, with a placeholder for an unknown one")
    func categoryLookup() async {
        server.on("GET", Path.categories, json: ApiFixtures.categories)

        await manager.loadCategories()

        #expect(manager.category(for: 11).name == "Supermarché")
        // The placeholder: id 0, and a localized name
        let unknown = manager.category(for: 999)
        #expect(unknown.id == 0)
        #expect(unknown.name == NSLocalizedString("Unknown category", comment: ""))
    }

    @Test("Transactions of a category include those of its sub-categories on demand")
    func transactionsOfCategory() async {
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        await manager.loadCategories()
        await loadTransactions()

        #expect(manager.transactions(for: 10).map(\.id) == [Fixtures.unpointedId])
        #expect(manager.transactions(for: 10, includeSubcategories: false).isEmpty)
        #expect(manager.transactions(for: 20).map(\.id) == [Fixtures.pointedId])
    }

    @Test("Sub-budgets are kept apart from the month's budgets")
    func subBudgets() async {
        server.on("GET", Path.budgets, json: ApiFixtures.budgets)
        await manager.loadBudgets(for: Fixtures.date)
        server.on("GET", Path.budgets, json: ApiFixtures.subBudgets)

        await manager.loadSubBudgets(for: Fixtures.date, category: 10)

        #expect(manager.budgets.map(\.id) == [10, 20])
        #expect(manager.subBudgets.map(\.id) == [11])
        #expect(manager.budget(for: 10)?.budget == 500)
    }

    @Test("A failed load reports the error and keeps the data already shown")
    func loadFailureKeepsData() async {
        await loadTransactions()
        server.on("GET", Path.transactions, status: 500, json: ApiFixtures.serverFailure)

        await manager.loadTransactions(for: Fixtures.date)

        #expect(manager.error != nil)
        #expect(manager.transactions.map(\.id) == [1, 2])
    }

    @Test("Monthly trends are read oldest first, and cleared when the request fails")
    func monthlyTrends() async {
        server.on("GET", Path.trends, json: ApiFixtures.trends)
        await manager.loadMonthlyTrends(monthCount: 2, endingAt: Date())
        #expect(manager.monthlyTrends.count == 2)
        #expect(manager.monthlyTrends.first?.debit == 1800)

        server.on("GET", Path.trends, status: 500, json: ApiFixtures.serverFailure)
        await manager.loadMonthlyTrends(monthCount: 2, endingAt: Date())

        #expect(manager.monthlyTrends.isEmpty)
        #expect(manager.error != nil)
        #expect(!manager.isLoading)
    }

    // MARK: - Pointing

    @Test("Pointing a transaction marks it pointed once the server accepts")
    func pointTransaction() async throws {
        await loadTransactions()
        server.on("PUT", Path.pointTransaction)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await manager.pointTransaction(transaction)

        #expect(loaded(Fixtures.unpointedId)?.isPointed == true)
        #expect(manager.error == nil)
    }

    @Test("A refused pointing leaves the transaction unpointed and reports the error")
    func pointTransactionRefused() async throws {
        await loadTransactions()
        server.on("PUT", Path.pointTransaction, status: 500, json: ApiFixtures.serverFailure)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await manager.pointTransaction(transaction)

        #expect(loaded(Fixtures.unpointedId)?.isPointed == false)
        #expect(manager.error != nil)
    }

    // MARK: - Recategorizing

    @Test("Recategorizing a transaction moves it and points it")
    func updateCategory() async throws {
        await loadTransactions()
        server.on("PUT", Path.updateCategory)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await manager.updateTransactionCategory(transaction, categoryId: Fixtures.newCategoryId)

        let updated = try #require(loaded(Fixtures.unpointedId))
        #expect(updated.category == Fixtures.newCategoryId)
        #expect(updated.isPointed)
        #expect(server.requests(to: Path.updateCategory).first?.query == ["id": "1", "category": "20"])
    }

    @Test("A refused recategorization leaves the transaction unchanged")
    func updateCategoryRefused() async throws {
        await loadTransactions()
        server.on("PUT", Path.updateCategory, status: 403, json: ApiFixtures.unauthorized)
        let transaction = try #require(loaded(Fixtures.unpointedId))

        await manager.updateTransactionCategory(transaction, categoryId: Fixtures.newCategoryId)

        let unchanged = try #require(loaded(Fixtures.unpointedId))
        #expect(unchanged.category == 11)
        #expect(!unchanged.isPointed)
        #expect(manager.error != nil)
    }

    // MARK: - Budgets

    @Test("Creating a budget reloads the month's budgets")
    func createBudget() async {
        server.on("POST", Path.budgets)
        server.on("GET", Path.budgets, json: ApiFixtures.budgetsAfterCreation)

        await manager.createBudget(categoryId: 10, amount: 600, date: Fixtures.date)

        #expect(manager.budget(for: 10)?.budget == 600)
        #expect(server.requests(to: Path.budgets).map(\.method) == ["POST", "GET"])
    }

    @Test("A refused budget is reported and nothing is reloaded")
    func createBudgetRefused() async {
        server.on("POST", Path.budgets, status: 500, json: ApiFixtures.serverFailure)

        await manager.createBudget(categoryId: 10, amount: 600, date: Fixtures.date)

        #expect(manager.error != nil)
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
