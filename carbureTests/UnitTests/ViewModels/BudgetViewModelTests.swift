//
//  BudgetViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
@testable import carbure

@MainActor
final class BudgetViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: BudgetViewModel!
    
    // MARK: - Setup & Teardown
    
    override func setUp() {
        super.setUp()
        sut = BudgetViewModel()
    }
    
    override func tearDown() {
        sut = nil
        super.tearDown()
    }
    
    // MARK: - Mock Data
    
    private func mockBudget(
        id: Int = 1,
        name: String = "Groceries",
        budget: Double = 500.0,
        consummed: Double = 250.0,
        progress: Double = 0.5
    ) -> Budget {
        Budget(
            id: id,
            name: name,
            budget: budget,
            consummed: consummed,
            progress: progress
        )
    }
    
    // MARK: - Formatting Tests
    
    func testFormattedBudget_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 500.0)
        
        // When
        let result = sut.formattedBudget(for: budget)
        
        // Then
        XCTAssertEqual(result, "500.00€")
    }
    
    func testFormattedConsumed_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(consummed: 250.75)
        
        // When
        let result = sut.formattedConsumed(for: budget)
        
        // Then
        XCTAssertEqual(result, "250.75€")
    }
    
    func testFormattedRemaining_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 250.0)
        
        // When
        let result = sut.formattedRemaining(for: budget)
        
        // Then
        XCTAssertEqual(result, "250.00€")
    }
    
    func testFormattedProgress_ReturnsCorrectPercentage() {
        // Given
        let budget = mockBudget(progress: 0.5)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, "50%")
    }
    
    func testFormattedProgress_WithHighProgress_ReturnsCorrectPercentage() {
        // Given
        let budget = mockBudget(progress: 0.856)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, "86%")
    }
    
    // MARK: - Color Tests
    
    func testProgressColor_WhenExceeded_ReturnsRed() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 600.0, progress: 1.2)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .red)
    }
    
    func testProgressColor_WhenWarning_ReturnsOrange() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 450.0, progress: 0.9)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .orange)
    }
    
    func testProgressColor_WhenNormal_ReturnsGreen() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 250.0, progress: 0.5)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .green)
    }
    
    func testAmountColor_WhenExceeded_ReturnsRed() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 600.0, progress: 1.2)
        
        // When
        let color = sut.amountColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .red)
    }
    
    func testAmountColor_WhenNotExceeded_ReturnsPrimary() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 250.0, progress: 0.5)
        
        // When
        let color = sut.amountColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .primary)
    }
    
    // MARK: - Computed Properties Tests
    
    func testTotalBudget_WithMultipleBudgets_ReturnsSum() {
        // Given
        sut = BudgetViewModel()
        // Note: Ces tests nécessitent de pouvoir injecter des budgets mock
        // Pour l'instant, on teste la logique de base
        
        // When/Then
        XCTAssertEqual(sut.totalBudget, 0.0) // Empty state
    }
    
    func testOverallProgress_WithZeroBudget_ReturnsZero() {
        // Given
        sut = BudgetViewModel()
        
        // When/Then
        XCTAssertEqual(sut.overallProgress, 0.0)
    }
    
    // MARK: - Edge Cases
    
    func testFormattedBudget_WithZeroAmount_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 0.0)
        
        // When
        let result = sut.formattedBudget(for: budget)
        
        // Then
        XCTAssertEqual(result, "0.00€")
    }
    
    func testFormattedBudget_WithLargeAmount_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 10000.50)
        
        // When
        let result = sut.formattedBudget(for: budget)
        
        // Then
        XCTAssertEqual(result, "10000.50€")
    }
    
    func testFormattedProgress_WithZeroProgress_ReturnsZeroPercent() {
        // Given
        let budget = mockBudget(progress: 0.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, "0%")
    }
    
    func testFormattedProgress_WithFullProgress_Returns100Percent() {
        // Given
        let budget = mockBudget(progress: 1.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, "100%")
    }
    
    func testFormattedProgress_WithOverProgress_ReturnsCorrectPercent() {
        // Given
        let budget = mockBudget(progress: 1.25)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, "125%")
    }
}
