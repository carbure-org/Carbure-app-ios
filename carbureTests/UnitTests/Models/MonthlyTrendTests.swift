//
//  MonthlyTrendTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on September 2026.
//

import XCTest
@testable import carbure

final class MonthlyTrendTests: XCTestCase {

    // MARK: - Mock Data

    private func mockTrend(
        credit: Double = 3000,
        plannedBudget: Double = 2000,
        debit: Double = 1500
    ) -> MonthlyTrend {
        MonthlyTrend(month: Date(), credit: credit, plannedBudget: plannedBudget, debit: debit)
    }

    // MARK: - Balance Tests

    func testBalance_WithMoreIncomeThanSpending_ReturnsPositive() {
        let trend = mockTrend(credit: 3000, debit: 1500)

        XCTAssertEqual(trend.balance, 1500)
    }

    func testBalance_WithMoreSpendingThanIncome_ReturnsNegative() {
        let trend = mockTrend(credit: 1000, debit: 1500)

        XCTAssertEqual(trend.balance, -500)
    }

    // MARK: - Budget Usage Tests

    func testBudgetUsage_WithPlannedBudget_ReturnsRatio() {
        let trend = mockTrend(plannedBudget: 2000, debit: 1500)

        XCTAssertEqual(trend.budgetUsage ?? 0, 0.75, accuracy: 0.0001)
    }

    func testBudgetUsage_WithoutPlannedBudget_ReturnsNil() {
        let trend = mockTrend(plannedBudget: 0, debit: 1500)

        XCTAssertNil(trend.budgetUsage)
    }

    // MARK: - IsOverBudget Tests

    func testIsOverBudget_WhenSpendingExceedsPlan_ReturnsTrue() {
        let trend = mockTrend(plannedBudget: 2000, debit: 2500)

        XCTAssertTrue(trend.isOverBudget)
    }

    func testIsOverBudget_WhenSpendingUnderPlan_ReturnsFalse() {
        let trend = mockTrend(plannedBudget: 2000, debit: 1500)

        XCTAssertFalse(trend.isOverBudget)
    }

    func testIsOverBudget_WithoutPlannedBudget_ReturnsFalse() {
        // No plan means nothing to exceed, whatever was spent.
        let trend = mockTrend(plannedBudget: 0, debit: 2500)

        XCTAssertFalse(trend.isOverBudget)
    }

    // MARK: - IsEmpty Tests

    func testIsEmpty_WithAllZeroFigures_ReturnsTrue() {
        let trend = mockTrend(credit: 0, plannedBudget: 0, debit: 0)

        XCTAssertTrue(trend.isEmpty)
    }

    func testIsEmpty_WithAnyFigure_ReturnsFalse() {
        let trend = mockTrend(credit: 0, plannedBudget: 0, debit: 10)

        XCTAssertFalse(trend.isEmpty)
    }

    // MARK: - Insight Mapping Tests

    func testInit_FromInsights_ReadsAggregateRows() {
        let insights = [
            Insight(id: 1, name: Insight.AggregateName.credit, amount: 3200, color: "green"),
            Insight(id: 2, name: Insight.AggregateName.plannedBudget, amount: 2400, color: "blue"),
            Insight(id: 3, name: Insight.AggregateName.debit, amount: -1800, color: "red"),
            Insight(id: 4, name: "Groceries", amount: -400, color: "orange")
        ]

        let trend = MonthlyTrend(month: Date(), insights: insights)

        XCTAssertEqual(trend.credit, 3200)
        XCTAssertEqual(trend.plannedBudget, 2400)
        // Aggregates are read as absolute values: DEBIT comes back negative.
        XCTAssertEqual(trend.debit, 1800)
    }

    func testInit_FromEmptyInsights_ReturnsEmptyMonth() {
        let trend = MonthlyTrend(month: Date(), insights: [])

        XCTAssertTrue(trend.isEmpty)
    }

    func testInit_FromInsightsMissingAggregates_DefaultsToZero() {
        let insights = [Insight(id: 4, name: "Groceries", amount: -400, color: "orange")]

        let trend = MonthlyTrend(month: Date(), insights: insights)

        XCTAssertEqual(trend.credit, 0)
        XCTAssertEqual(trend.plannedBudget, 0)
        XCTAssertEqual(trend.debit, 0)
    }
}
