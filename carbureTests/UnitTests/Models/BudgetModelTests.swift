//
//  BudgetModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
@testable import carbure

final class BudgetModelTests: XCTestCase {
    
    // MARK: - Creation Tests
    
    func testBudgetCreation() {
        // Given/When
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 250.0,
            progress: 50.0
        )
        
        // Then
        XCTAssertEqual(budget.id, 1)
        XCTAssertEqual(budget.name, "Groceries")
        XCTAssertEqual(budget.budget, 500.0)
        XCTAssertEqual(budget.consummed, 250.0)
        XCTAssertEqual(budget.progress, 50.0)
        XCTAssertNil(budget.net)
    }

    func testBudgetCodable_DecodesTheNetAndTheType() throws {
        let json = #"{"id": 1, "name": "Health", "budget": 50, "consummed": 0, "progress": 0, "net": 20.5, "type": "DEBIT"}"#

        let budget = try JSONDecoder().decode(Budget.self, from: Data(json.utf8))

        XCTAssertEqual(budget.net, 20.5)
        XCTAssertEqual(budget.type, "DEBIT")
    }
    
    // MARK: - Computed Properties Tests
    
    func testRemaining_WithHalfConsumed_ReturnsCorrectValue() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 250.0,
            progress: 50.0
        )
        
        // When/Then
        XCTAssertEqual(budget.remaining, 250.0)
    }
    
    func testRemaining_WithFullyConsumed_ReturnsZero() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 500.0,
            progress: 100.0
        )
        
        // When/Then
        XCTAssertEqual(budget.remaining, 0.0)
    }
    
    func testRemaining_WithExceeded_ReturnsNegative() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 600.0,
            progress: 120.0
        )
        
        // When/Then
        XCTAssertEqual(budget.remaining, -100.0)
    }
    
    func testRemaining_WithNotConsumed_ReturnsBudget() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 0.0,
            progress: 0.0
        )
        
        // When/Then
        XCTAssertEqual(budget.remaining, 500.0)
    }
    
    // MARK: - IsExceeded Tests
    
    func testIsExceeded_WhenConsumedMoreThanBudget_ReturnsTrue() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 600.0,
            progress: 120.0
        )
        
        // When/Then
        XCTAssertTrue(budget.isExceeded)
    }
    
    func testIsExceeded_WithoutBudget_ReturnsFalse() {
        // Given: no budget defined for the category (carbure-org/Carbure#612)
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 0.0,
            consummed: 45.0,
            progress: 0.0
        )

        // When/Then
        XCTAssertFalse(budget.isExceeded)
        XCTAssertNil(budget.status)
    }

    func testIsExceeded_WhenConsumedLessThanBudget_ReturnsFalse() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 250.0,
            progress: 50.0
        )
        
        // When/Then
        XCTAssertFalse(budget.isExceeded)
    }
    
    func testIsExceeded_WhenConsumedEqualsBudget_ReturnsFalse() {
        // Given
        let budget = Budget(
            id: 1,
            name: "Groceries",
            budget: 500.0,
            consummed: 500.0,
            progress: 100.0
        )
        
        // When/Then
        XCTAssertFalse(budget.isExceeded)
    }
    
    // MARK: - Status Tests

    func testStatus_OverrunIsSmallUpTo5PercentOfTheBudget() {
        func status(_ consumed: Double) -> BudgetStatus? {
            Budget(id: 1, name: "Groceries", budget: 100, consummed: consumed, progress: consumed).status
        }

        XCTAssertEqual(status(95), .within, "No warning near the limit")
        XCTAssertEqual(status(100), .within)
        XCTAssertEqual(status(100.01), .slightlyOver)
        XCTAssertEqual(status(105), .slightlyOver)
        XCTAssertEqual(status(105.01), .over)
    }

    // MARK: - Signed Amount Tests

    func testSignedConsumed_FollowsTheNetOfTheMonth() {
        XCTAssertEqual(Budget(id: 1, name: "", budget: 0, consummed: 350, progress: 0, net: -350).signedConsumed, -350)
        XCTAssertEqual(Budget(id: 1, name: "", budget: 0, consummed: 0, progress: 0, net: 20).signedConsumed, 20)
        XCTAssertEqual(Budget(id: 1, name: "", budget: 0, consummed: 0, progress: 0, net: 0).signedConsumed, 0)
    }

    func testSignedConsumed_OlderServerWithoutNet_FollowsTheTypeOfTheCategory() {
        XCTAssertEqual(Budget(id: 1, name: "", budget: 0, consummed: 350, progress: 0).signedConsumed, -350)
        XCTAssertEqual(Budget(id: 1, name: "", budget: 0, consummed: 2000, progress: 0, type: "CREDIT").signedConsumed, 2000)
    }

    // MARK: - Equality Tests
    
    func testBudgetEquality_WithSameValues_ReturnsTrue() {
        // Given
        let budget1 = Budget(id: 1, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        let budget2 = Budget(id: 1, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        
        // When/Then
        XCTAssertEqual(budget1, budget2)
    }
    
    func testBudgetEquality_WithDifferentId_ReturnsFalse() {
        // Given
        let budget1 = Budget(id: 1, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        let budget2 = Budget(id: 2, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        
        // When/Then
        XCTAssertNotEqual(budget1, budget2)
    }
    
    // MARK: - Hashable Tests
    
    func testBudgetHashable_DuplicatesNotAdded() {
        // Given
        let budget1 = Budget(id: 1, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        let budget2 = Budget(id: 1, name: "Groceries", budget: 500.0, consummed: 250.0, progress: 50.0)
        
        // When
        var set = Set<Budget>()
        set.insert(budget1)
        set.insert(budget2)
        
        // Then
        XCTAssertEqual(set.count, 1)
    }
    
    // MARK: - Codable Tests
    
    func testBudgetCodable_CanBeDecoded() throws {
        // Given
        let json = """
        {
            "id": 1,
            "name": "Groceries",
            "budget": 500.0,
            "consummed": 250.0,
            "progress": 50.0
        }
        """
        let data = json.data(using: .utf8)!
        
        // When
        let decoder = JSONDecoder()
        let budget = try decoder.decode(Budget.self, from: data)
        
        // Then
        XCTAssertEqual(budget.id, 1)
        XCTAssertEqual(budget.name, "Groceries")
        XCTAssertEqual(budget.budget, 500.0)
        XCTAssertEqual(budget.consummed, 250.0)
        XCTAssertEqual(budget.progress, 50.0)
    }
    
    // MARK: - Edge Cases
    
    func testBudget_WithZeroValues_IsValid() {
        // Given/When
        let budget = Budget(id: 0, name: "", budget: 0.0, consummed: 0.0, progress: 0.0)
        
        // Then
        XCTAssertEqual(budget.id, 0)
        XCTAssertEqual(budget.budget, 0.0)
        XCTAssertEqual(budget.remaining, 0.0)
        XCTAssertFalse(budget.isExceeded)
    }
    
    func testBudget_WithNegativeConsumed_IsValid() {
        // Given/When
        let budget = Budget(id: 1, name: "Test", budget: 500.0, consummed: -100.0, progress: -0.2)
        
        // Then
        XCTAssertEqual(budget.consummed, -100.0)
        XCTAssertEqual(budget.remaining, 600.0)
        XCTAssertFalse(budget.isExceeded)
    }
    
    func testBudget_WithLargeValues_IsValid() {
        // Given/When
        let budget = Budget(
            id: 999999,
            name: "Large Budget",
            budget: 1000000.0,
            consummed: 500000.0,
            progress: 50.0
        )
        
        // Then
        XCTAssertEqual(budget.remaining, 500000.0)
        XCTAssertFalse(budget.isExceeded)
    }
}
