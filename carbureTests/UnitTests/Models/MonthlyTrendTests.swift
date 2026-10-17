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

    // MARK: - API Mapping Tests

    func testInit_FromTrendRow_ReadsTheTotals() throws {
        let row = TrendRow(month: "2026-09", debit: 1800, credit: 3200, offBudget: -500, planned: 2400, savings: 500)

        let trend = try XCTUnwrap(MonthlyTrend(row: row, calendar: Calendar(identifier: .gregorian)))

        XCTAssertEqual(Calendar(identifier: .gregorian).dateComponents([.year, .month], from: trend.month), DateComponents(year: 2026, month: 9))
        XCTAssertEqual(trend.credit, 3200)
        XCTAssertEqual(trend.plannedBudget, 2400)
        XCTAssertEqual(trend.debit, 1800)
    }

    func testInit_FromTrendRowWithInvalidMonth_ReturnsNil() {
        XCTAssertNil(MonthlyTrend(row: TrendRow(month: "september", debit: 0, credit: 0, planned: 0)))
    }

    func testTrendRow_DecodesTheApiResponse() throws {
        let json = #"[{"month":"2025-05","debit":2130.37,"credit":5114,"offBudget":-500,"planned":2330,"savings":2983.63}]"#
        let rows = try JSONDecoder().decode([TrendRow].self, from: Data(json.utf8))

        XCTAssertEqual(rows, [TrendRow(month: "2025-05", debit: 2130.37, credit: 5114, offBudget: -500, planned: 2330, savings: 2983.63)])
    }
}
