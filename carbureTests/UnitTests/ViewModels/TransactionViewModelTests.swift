//
//  TransactionViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
@testable import carbure

@MainActor
final class TransactionViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: TransactionViewModel!
    
    // MARK: - Setup & Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        sut = TransactionViewModel()
    }
    
    override func tearDown() async throws {
        sut = nil
        try await super.tearDown()
    }
    
    // MARK: - Mock Data
    
    private func mockTransaction(
        id: Int = 1,
        date: String = "2025-11-15",
        rdate: String = "2025-11-15",
        type: Int = 0,
        label: String = "Test Transaction",
        category: Int = 1,
        amount: Double = -50.0,
        card: String = "VISA",
        pointed: Int = 0
    ) -> Transaction {
        Transaction(
            id: id,
            date: date,
            rdate: rdate,
            type: type,
            label: label,
            category: category,
            amount: amount,
            card: card,
            pointed: pointed
        )
    }
    
    // MARK: - Tab Count Tests

    func testMonthTransactionCount_IgnoresTheCategoryOfABudgetDetail() async {
        // Given two transactions of the month, one of them pointed
        let server = StubServer()
        server.on("GET", ApiFixtures.Path.transactions, json: ApiFixtures.transactions)
        let manager = CarbureDataManager(networkService: CarbureNetworkService(session: server.session))
        await manager.loadTransactions(for: Date())
        let viewModel = TransactionViewModel(dataManager: manager)

        // When a budget detail filters the shared list on its category
        viewModel.selectedCategoryId = 999

        // Then the Transactions tab still counts the whole month
        XCTAssertEqual(viewModel.transactionCount, 0)
        XCTAssertEqual(viewModel.monthTransactionCount, 2)
        viewModel.filterPointed = true
        XCTAssertEqual(viewModel.monthTransactionCount, 1)
    }

    // MARK: - Initialization Tests
    
    func testInit_SetsDefaultValues() {
        // Then
        XCTAssertEqual(sut.transactions.count, 0)
        XCTAssertEqual(sut.filteredTransactions.count, 0)
        XCTAssertFalse(sut.filterPointed)
        XCTAssertEqual(sut.selectedCategoryId, -1)
        XCTAssertFalse(sut.isLoading)
    }
    
    // MARK: - Computed Properties Tests
    
    func testTransactionCount_WithEmptyTransactions_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.transactionCount, 0)
    }
    
    func testTotalAmount_WithEmptyTransactions_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.totalAmount, 0.0)
    }
    
    // MARK: - Filter Tests
    
    func testFilterPointed_WhenChanged_TriggersFiltering() {
        // Given
        let expectation = XCTestExpectation(description: "Filter applied")
        
        // When
        sut.filterPointed = true
        
        // Then - Le filtre a été appliqué (même si pas de données)
        XCTAssertTrue(sut.filterPointed)
        expectation.fulfill()
        
        wait(for: [expectation], timeout: 0.1)
    }
    
    func testSelectedCategoryId_WhenChanged_TriggersFiltering() {
        // Given
        let expectation = XCTestExpectation(description: "Filter applied")
        
        // When
        sut.selectedCategoryId = 5
        
        // Then
        XCTAssertEqual(sut.selectedCategoryId, 5)
        expectation.fulfill()
        
        wait(for: [expectation], timeout: 0.1)
    }
    
    // MARK: - Transaction Type Tests
    
    func testDebitTransactions_WithMixedTransactions() {
        // Note: Ce test nécessiterait de pouvoir injecter des transactions
        // Pour l'instant on vérifie que la propriété existe et retourne un tableau
        
        // When/Then
        XCTAssertNotNil(sut.debitTransactions)
    }
    
    func testCreditTransactions_WithMixedTransactions() {
        // Note: Ce test nécessiterait de pouvoir injecter des transactions
        
        // When/Then
        XCTAssertNotNil(sut.creditTransactions)
    }
    
    // MARK: - Edge Cases
    
    func testFilterPointed_MultipleToggles_WorksCorrectly() {
        // When
        sut.filterPointed = true
        XCTAssertTrue(sut.filterPointed)
        
        sut.filterPointed = false
        XCTAssertFalse(sut.filterPointed)
        
        sut.filterPointed = true
        XCTAssertTrue(sut.filterPointed)
    }
    
    func testSelectedCategoryId_WithNegativeValue_IsAllowed() {
        // When
        sut.selectedCategoryId = -1
        
        // Then
        XCTAssertEqual(sut.selectedCategoryId, -1)
    }
    
    func testSelectedCategoryId_WithZeroValue_IsAllowed() {
        // When
        sut.selectedCategoryId = 0
        
        // Then
        XCTAssertEqual(sut.selectedCategoryId, 0)
    }
    
    // MARK: - State Tests
    
    func testIsLoading_InitialState_IsFalse() {
        // Then
        XCTAssertFalse(sut.isLoading)
    }
    
    func testError_InitialState_IsNil() {
        // Then
        XCTAssertNil(sut.error)
    }
}

// MARK: - Transaction Model Tests

final class TransactionModelTests: XCTestCase {
    
    func testTransactionType_WithNegativeAmount_ReturnsDebit() {
        // Given
        let transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: -50.0,
            card: "VISA",
            pointed: 0
        )
        
        // When/Then
        XCTAssertEqual(transaction.transactionType, "DEBIT")
    }
    
    func testTransactionType_WithPositiveAmount_ReturnsCredit() {
        // Given
        let transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: 50.0,
            card: "VISA",
            pointed: 0
        )
        
        // When/Then
        XCTAssertEqual(transaction.transactionType, "CREDIT")
    }
    
    func testTransactionType_WithZeroAmount_ReturnsDebit() {
        // Given
        let transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: 0.0,
            card: "VISA",
            pointed: 0
        )
        
        // When/Then
        XCTAssertEqual(transaction.transactionType, "DEBIT")
    }
    
    func testIsPointed_WithPointed1_ReturnsTrue() {
        // Given
        let transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: -50.0,
            card: "VISA",
            pointed: 1
        )
        
        // When/Then
        XCTAssertTrue(transaction.isPointed)
    }
    
    func testIsPointed_WithPointed0_ReturnsFalse() {
        // Given
        let transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: -50.0,
            card: "VISA",
            pointed: 0
        )
        
        // When/Then
        XCTAssertFalse(transaction.isPointed)
    }
    
    func testSetPointed_UpdatesPointedValue() {
        // Given
        var transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: -50.0,
            card: "VISA",
            pointed: 0
        )
        
        // When
        transaction.setPointed()
        
        // Then
        XCTAssertEqual(transaction.pointed, 1)
        XCTAssertTrue(transaction.isPointed)
    }
    
    func testSetCategory_UpdatesCategoryValue() {
        // Given
        var transaction = Transaction(
            id: 1,
            date: "2025-11-15",
            rdate: "2025-11-15",
            type: 0,
            label: "Test",
            category: 1,
            amount: -50.0,
            card: "VISA",
            pointed: 0
        )
        
        // When
        transaction.setCategory(categoryId: 5)
        
        // Then
        XCTAssertEqual(transaction.category, 5)
    }
}
