//
//  BudgetViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on 15/11/2025.
//

import XCTest
import SwiftUI
@testable import carbure

@MainActor
final class BudgetViewModelTests: XCTestCase {
    
    // MARK: - Properties
    
    var sut: BudgetViewModel!
    
    // MARK: - Setup & Teardown
    
    override func setUp() async throws {
        try await super.setUp()
        sut = BudgetViewModel()
    }
    
    override func tearDown() async throws {
        sut = nil
        try await super.tearDown()
    }
    
    // MARK: - Expected Values

    /// Expected currency rendering, locale-independent: hard-coding "500.00€" made
    /// these tests assert a format that is wrong outside a handful of locales.
    private func expectedCurrency(_ value: Double) -> String {
        value.formatted(.currency(code: "EUR"))
    }

    /// Expected percentage rendering for a value on a 0...100 scale.
    private func expectedPercent(_ value: Double) -> String {
        (value / 100).formatted(.percent.precision(.fractionLength(0)))
    }

    // MARK: - Mock Data
    
    private func mockBudget(
        id: Int = 1,
        name: String = "Groceries",
        budget: Double = 500.0,
        consummed: Double = 250.0,
        progress: Double = 50.0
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
        XCTAssertEqual(result, expectedCurrency(500.0))
    }
    
    func testFormattedConsumed_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(consummed: 250.75)
        
        // When
        let result = sut.formattedConsumed(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedCurrency(250.75))
    }
    
    func testFormattedRemaining_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 250.0)
        
        // When
        let result = sut.formattedRemaining(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedCurrency(250.0))
    }
    
    func testFormattedProgress_ReturnsCorrectPercentage() {
        // Given
        let budget = mockBudget(progress: 50.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedPercent(50.0))
    }
    
    func testFormattedProgress_WithHighProgress_ReturnsCorrectPercentage() {
        // Given
        let budget = mockBudget(progress: 85.6)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedPercent(85.6))
    }
    
    // MARK: - Color Tests
    
    func testProgressColor_WhenExceeded_ReturnsRed() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 600.0, progress: 120.0)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .red)
    }
    
    func testProgressColor_WhenWarning_ReturnsOrange() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 450.0, progress: 90.0)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .orange)
    }
    
    func testProgressColor_WhenNormal_ReturnsGreen() {
        // Given
        let budget = mockBudget(budget: 500.0, consummed: 250.0, progress: 50.0)
        
        // When
        let color = sut.progressColor(for: budget)
        
        // Then
        XCTAssertEqual(color, .green)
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
        XCTAssertEqual(result, expectedCurrency(0.0))
    }
    
    func testFormattedBudget_WithLargeAmount_ReturnsCorrectFormat() {
        // Given
        let budget = mockBudget(budget: 10000.50)
        
        // When
        let result = sut.formattedBudget(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedCurrency(10000.50))
    }
    
    func testFormattedProgress_WithZeroProgress_ReturnsZeroPercent() {
        // Given
        let budget = mockBudget(progress: 0.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedPercent(0.0))
    }
    
    func testFormattedProgress_WithFullProgress_Returns100Percent() {
        // Given
        let budget = mockBudget(progress: 100.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedPercent(100.0))
    }
    
    func testFormattedProgress_WithOverProgress_ReturnsCorrectPercent() {
        // Given
        let budget = mockBudget(progress: 125.0)
        
        // When
        let result = sut.formattedProgress(for: budget)
        
        // Then
        XCTAssertEqual(result, expectedPercent(125.0))
    }
}
