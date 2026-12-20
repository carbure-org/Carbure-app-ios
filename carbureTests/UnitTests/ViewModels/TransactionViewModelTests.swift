//
//  TransactionViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import Foundation
import Testing
@testable import carbure

/// Filtering, counting and writes of the transaction screens, against a stubbed server.
@MainActor
@Suite("Transaction ViewModel")
struct TransactionViewModelTests {

    // MARK: - Properties

    private let server = StubServer()
    private let manager: CarbureDataManager
    private let viewModel: TransactionViewModel

    private typealias Path = ApiFixtures.Path

    // MARK: - Initialization

    init() async throws {
        manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
        viewModel = TransactionViewModel(dataManager: manager)
        server.on("GET", Path.categories, json: ApiFixtures.categories)
        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        try await manager.loadCategories()
        await viewModel.loadTransactions(for: Date())
    }

    // MARK: - Filtering

    @Test("A category shows its transactions and those of its sub-categories")
    func categoryFilter() {
        viewModel.selectedCategoryId = 10
        #expect(viewModel.filteredTransactions.map(\.id) == [1])

        viewModel.selectedCategoryId = 20
        #expect(viewModel.filteredTransactions.map(\.id) == [2])

        viewModel.selectedCategoryId = TransactionViewModel.allCategories
        #expect(viewModel.filteredTransactions.map(\.id) == [1, 2])
    }

    @Test("The transactions of a category itself leave out those of its sub-categories")
    func ownFilter() {
        viewModel.select(categoryId: 10, ownOnly: true)
        #expect(viewModel.filteredTransactions.isEmpty)

        viewModel.select(categoryId: viewModel.transactions[0].category, ownOnly: true)
        #expect(viewModel.filteredTransactions.map(\.id) == [1])

        viewModel.select(categoryId: TransactionViewModel.allCategories, ownOnly: false)
        #expect(viewModel.filteredTransactions.map(\.id) == [1, 2])
    }

    @Test("The pointed filter hides the pointed transactions")
    func pointedFilter() {
        viewModel.filterPointed = true
        #expect(viewModel.filteredTransactions.map(\.id) == [1])
    }

    @Test("The tab counts the whole month, whatever the category of a budget detail")
    func monthTransactionCount() {
        viewModel.selectedCategoryId = 999

        #expect(viewModel.transactionCount == 0)
        #expect(viewModel.monthTransactionCount == 2)
        viewModel.filterPointed = true
        #expect(viewModel.monthTransactionCount == 1)
    }

    // MARK: - Loading

    @Test("A failed load is kept by the ViewModel, and cleared by the next success")
    func loadError() async {
        server.on("GET", Path.transactions, status: 500, json: ApiFixtures.serverFailure)
        await viewModel.loadTransactions(for: Date())
        #expect(viewModel.error is ServerError)
        #expect(viewModel.transactions.count == 2)

        server.on("GET", Path.transactions, json: ApiFixtures.transactions)
        await viewModel.loadTransactions(for: Date())
        #expect(viewModel.error == nil)
        #expect(!viewModel.isLoading)
    }

    // MARK: - Recurring

    @Test("The transactions of a recurring series of the month are recurring")
    func recurringTransactions() async throws {
        server.on("GET", Path.recurringTransactions, json: ApiFixtures.recurringSeries)
        await viewModel.loadTransactions(for: Date())

        let salary = try #require(viewModel.transactions.first { $0.id == 2 })
        let groceries = try #require(viewModel.transactions.first { $0.id == 1 })
        #expect(viewModel.isRecurring(salary))
        #expect(!viewModel.isRecurring(groceries))
        #expect(server.requests(to: Path.recurringTransactions).last?.query["month"] != nil)
    }

    @Test("A server without the recurring series still shows the transactions, unbadged")
    func recurringUnavailable() async {
        server.on("GET", Path.recurringTransactions, status: 404, json: ApiFixtures.serverFailure)
        await viewModel.loadTransactions(for: Date())

        #expect(viewModel.error == nil)
        #expect(viewModel.transactions.count == 2)
        #expect(!viewModel.transactions.contains { viewModel.isRecurring($0) })
    }

    // MARK: - Writes

    @Test("A refused pointing is thrown to the screen, which then stays open")
    func pointingRefused() async throws {
        server.on("PUT", Path.pointTransaction, status: 500, json: ApiFixtures.serverFailure)
        let transaction = try #require(viewModel.transactions.first)

        await #expect(throws: ServerError.self) {
            try await viewModel.pointTransaction(transaction)
        }
        #expect(viewModel.transactions.first?.isPointed == false)
    }
}

// MARK: - Transaction Model Tests

@Suite("Transaction model")
struct TransactionModelTests {

    private func transaction(amount: Double = -50, pointed: Int = 0) -> Transaction {
        Transaction(id: 1, date: "2025-11-15", rdate: "2025-11-15", type: 0, label: "Test",
                    category: 1, amount: amount, card: "VISA", pointed: pointed)
    }

    @Test("A negative or zero amount is a debit, a positive one a credit")
    func transactionType() {
        #expect(transaction(amount: -50).transactionType == "DEBIT")
        #expect(transaction(amount: 0).transactionType == "DEBIT")
        #expect(transaction(amount: 50).transactionType == "CREDIT")
    }

    @Test("Pointing and recategorizing update the transaction")
    func mutations() {
        var updated = transaction()
        #expect(!updated.isPointed)

        updated.setPointed()
        updated.setCategory(categoryId: 5)

        #expect(updated.isPointed)
        #expect(updated.category == 5)
    }
}
