//
//  InsightViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
@testable import carbure

@MainActor
final class InsightViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: InsightViewModel!
    
    // MARK: - Setup & Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        sut = InsightViewModel()
    }
    
    override func tearDown() async throws {
        sut = nil
        try await super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testInit_SetsDefaultValues() {
        // Then
        XCTAssertEqual(sut.insights.count, 0)
        XCTAssertFalse(sut.isLoading)
        XCTAssertNil(sut.error)
    }
    
    // MARK: - Computed Properties Tests
    
    func testTotalAmount_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.totalAmount, 0.0)
    }
    
    func testTotalIncome_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.totalIncome, 0.0)
    }
    
    func testTotalExpenses_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.totalExpenses, 0.0)
    }
    
    func testNetBalance_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.netBalance, 0.0)
    }
    
    func testHasInsights_WithEmptyInsights_ReturnsFalse() {
        // When/Then
        XCTAssertFalse(sut.hasInsights)
    }
    
    func testIncomeCount_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.incomeCount, 0)
    }
    
    func testExpenseCount_WithEmptyInsights_ReturnsZero() {
        // When/Then
        XCTAssertEqual(sut.expenseCount, 0)
    }
    
    func testIncomeInsights_WithEmptyInsights_ReturnsEmpty() {
        // When/Then
        XCTAssertEqual(sut.incomeInsights.count, 0)
    }
    
    func testExpenseInsights_WithEmptyInsights_ReturnsEmpty() {
        // When/Then
        XCTAssertEqual(sut.expenseInsights.count, 0)
    }
    
    func testSortedByAmount_WithEmptyInsights_ReturnsEmpty() {
        // When/Then
        XCTAssertEqual(sut.sortedByAmount.count, 0)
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
    
    // MARK: - Insight Lookup Tests
    
    func testInsightForId_WithNoInsights_ReturnsNil() {
        // When
        let insight = sut.insight(for: 1)
        
        // Then
        XCTAssertNil(insight)
    }
}

// MARK: - Insight Model Tests

final class InsightModelTests: XCTestCase {
    
    func testInsightCreation() {
        // Given/When
        let insight = Insight(
            id: 1,
            name: "Food",
            amount: 150.50,
            color: "#FF5733"
        )
        
        // Then
        XCTAssertEqual(insight.id, 1)
        XCTAssertEqual(insight.name, "Food")
        XCTAssertEqual(insight.amount, 150.50)
        XCTAssertEqual(insight.color, "#FF5733")
    }
    
    func testIsPositive_WithPositiveAmount_ReturnsTrue() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Income",
            amount: 150.50,
            color: "#00FF00"
        )
        
        // When/Then
        XCTAssertTrue(insight.isPositive)
    }
    
    func testIsPositive_WithNegativeAmount_ReturnsFalse() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Expense",
            amount: -150.50,
            color: "#FF0000"
        )
        
        // When/Then
        XCTAssertFalse(insight.isPositive)
    }
    
    func testIsPositive_WithZeroAmount_ReturnsFalse() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Zero",
            amount: 0.0,
            color: "#CCCCCC"
        )
        
        // When/Then
        XCTAssertFalse(insight.isPositive)
    }
    
    func testIsNegative_WithNegativeAmount_ReturnsTrue() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Expense",
            amount: -150.50,
            color: "#FF0000"
        )
        
        // When/Then
        XCTAssertTrue(insight.isNegative)
    }
    
    func testIsNegative_WithPositiveAmount_ReturnsFalse() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Income",
            amount: 150.50,
            color: "#00FF00"
        )
        
        // When/Then
        XCTAssertFalse(insight.isNegative)
    }
    
    func testAbsoluteAmount_WithNegativeAmount_ReturnsPositive() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Expense",
            amount: -150.50,
            color: "#FF0000"
        )
        
        // When/Then
        XCTAssertEqual(insight.absoluteAmount, 150.50)
    }
    
    func testAbsoluteAmount_WithPositiveAmount_ReturnsSame() {
        // Given
        let insight = Insight(
            id: 1,
            name: "Income",
            amount: 150.50,
            color: "#00FF00"
        )
        
        // When/Then
        XCTAssertEqual(insight.absoluteAmount, 150.50)
    }
    
    func testInsightEquality_WithSameValues_ReturnsTrue() {
        // Given
        let insight1 = Insight(id: 1, name: "Test", amount: 100.0, color: "#FF0000")
        let insight2 = Insight(id: 1, name: "Test", amount: 100.0, color: "#FF0000")
        
        // When/Then
        XCTAssertEqual(insight1, insight2)
    }
    
    func testInsightEquality_WithDifferentId_ReturnsFalse() {
        // Given
        let insight1 = Insight(id: 1, name: "Test", amount: 100.0, color: "#FF0000")
        let insight2 = Insight(id: 2, name: "Test", amount: 100.0, color: "#FF0000")
        
        // When/Then
        XCTAssertNotEqual(insight1, insight2)
    }
    
    func testInsightHashable_CanBeUsedInSet() {
        // Given
        let insight1 = Insight(id: 1, name: "Test1", amount: 100.0, color: "#FF0000")
        let insight2 = Insight(id: 2, name: "Test2", amount: 200.0, color: "#00FF00")
        
        // When
        var set = Set<Insight>()
        set.insert(insight1)
        set.insert(insight2)
        
        // Then
        XCTAssertEqual(set.count, 2)
    }
    
    func testInsightCodable_CanBeEncoded() throws {
        // Given
        let insight = Insight(id: 1, name: "Test", amount: 100.0, color: "#FF0000")
        
        // When
        let encoder = JSONEncoder()
        let data = try encoder.encode(insight)
        
        // Then
        XCTAssertGreaterThan(data.count, 0)
    }
    
    func testInsightCodable_CanBeDecoded() throws {
        // Given
        let json = """
        {
            "id": 1,
            "name": "Test",
            "amount": 100.50,
            "color": "#FF0000"
        }
        """
        let data = json.data(using: .utf8)!
        
        // When
        let decoder = JSONDecoder()
        let insight = try decoder.decode(Insight.self, from: data)
        
        // Then
        XCTAssertEqual(insight.id, 1)
        XCTAssertEqual(insight.name, "Test")
        XCTAssertEqual(insight.amount, 100.50)
        XCTAssertEqual(insight.color, "#FF0000")
    }
}
