//
//  TrendViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on September 2026.
//

import XCTest
@testable import carbure

@MainActor
final class TrendViewModelTests: XCTestCase {

    // MARK: - Properties

    var sut: TrendViewModel!

    // MARK: - Setup & Teardown

    override func setUp() {
        super.setUp()
        sut = TrendViewModel()
    }

    override func tearDown() {
        sut.setPreviewTrends([])
        sut = nil
        super.tearDown()
    }

    // MARK: - Mock Data

    /// Builds consecutive months, oldest first, from the given `debit` values.
    private func mockTrends(
        debits: [Double],
        credit: Double = 3000,
        plannedBudget: Double = 2000
    ) -> [MonthlyTrend] {
        let calendar = Calendar.current
        let reference = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? Date()

        return debits.enumerated().compactMap { index, debit in
            guard let month = calendar.date(byAdding: .month, value: index, to: reference) else { return nil }
            return MonthlyTrend(month: month, credit: credit, plannedBudget: plannedBudget, debit: debit)
        }
    }

    // MARK: - Populated Trends Tests

    func testPopulatedTrends_DropsEmptyMonths() {
        let calendar = Calendar.current
        let month = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? Date()
        let empty = MonthlyTrend(month: month, credit: 0, plannedBudget: 0, debit: 0)

        sut.setPreviewTrends([empty] + mockTrends(debits: [1000, 2000]))

        XCTAssertEqual(sut.populatedTrends.count, 2)
        XCTAssertTrue(sut.hasData)
    }

    func testHasData_WithOnlyEmptyMonths_ReturnsFalse() {
        let calendar = Calendar.current
        let month = calendar.date(from: DateComponents(year: 2026, month: 1, day: 1)) ?? Date()

        sut.setPreviewTrends([MonthlyTrend(month: month, credit: 0, plannedBudget: 0, debit: 0)])

        XCTAssertFalse(sut.hasData)
    }

    // MARK: - Average Tests

    func testAverageSpending_IgnoresEmptyMonths() {
        let calendar = Calendar.current
        let month = calendar.date(from: DateComponents(year: 2025, month: 12, day: 1)) ?? Date()
        let empty = MonthlyTrend(month: month, credit: 0, plannedBudget: 0, debit: 0)

        sut.setPreviewTrends([empty] + mockTrends(debits: [1000, 2000]))

        // 1500, not 1000: the empty month must not drag the average down.
        XCTAssertEqual(sut.averageSpending, 1500)
    }

    func testAverageIncome_ReturnsMean() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 2000], credit: 4000))

        XCTAssertEqual(sut.averageIncome, 4000)
    }

    func testAverageSpending_WithNoData_ReturnsZero() {
        sut.setPreviewTrends([])

        XCTAssertEqual(sut.averageSpending, 0)
    }

    // MARK: - Summary Tests

    func testTotalBalance_SumsMonthlyBalances() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 2000], credit: 3000))

        // (3000 - 1000) + (3000 - 2000)
        XCTAssertEqual(sut.totalBalance, 3000)
    }

    func testOverBudgetCount_CountsMonthsPastThePlan() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 2500, 3000], plannedBudget: 2000))

        XCTAssertEqual(sut.overBudgetCount, 2)
    }

    func testHighestAndLowestSpendingMonths() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 3000, 2000]))

        XCTAssertEqual(sut.highestSpendingMonth?.debit, 3000)
        XCTAssertEqual(sut.lowestSpendingMonth?.debit, 1000)
    }

    func testHighestSpendingMonth_WithNoData_ReturnsNil() {
        sut.setPreviewTrends([])

        XCTAssertNil(sut.highestSpendingMonth)
    }

    // MARK: - Spending Drift Tests

    func testSpendingDrift_WithRisingSpending_ReturnsPositive() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 1000, 2000, 2000]))

        XCTAssertEqual(sut.spendingDrift ?? 0, 1000, accuracy: 0.0001)
    }

    func testSpendingDrift_WithFallingSpending_ReturnsNegative() {
        sut.setPreviewTrends(mockTrends(debits: [2000, 2000, 1000, 1000]))

        XCTAssertEqual(sut.spendingDrift ?? 0, -1000, accuracy: 0.0001)
    }

    func testSpendingDrift_WithTooFewMonths_ReturnsNil() {
        sut.setPreviewTrends(mockTrends(debits: [1000, 2000, 3000]))

        XCTAssertNil(sut.spendingDrift)
    }

    // MARK: - Series Visibility Tests

    func testVisibleSeries_DefaultsToEverySeries() {
        XCTAssertEqual(sut.visibleSeries.count, TrendSeries.allCases.count)
        XCTAssertEqual(sut.plottedSeries, TrendSeries.allCases)
    }

    func testToggle_HidesThenShowsASeries() {
        sut.toggle(.debit)
        XCTAssertFalse(sut.visibleSeries.contains(.debit))

        sut.toggle(.debit)
        XCTAssertTrue(sut.visibleSeries.contains(.debit))
    }

    func testToggle_KeepsAtLeastOneSeriesVisible() {
        sut.toggle(.credit)
        sut.toggle(.plannedBudget)
        sut.toggle(.debit)

        // The last one must stay: an empty chart is not a useful state.
        XCTAssertEqual(sut.visibleSeries, [.debit])
    }

    func testPlottedSeries_KeepsDeclarationOrder() {
        sut.toggle(.plannedBudget)

        XCTAssertEqual(sut.plottedSeries, [.credit, .debit])
    }

    // MARK: - Series Value Tests

    func testSeriesValue_ReadsTheMatchingFigure() {
        let trend = MonthlyTrend(month: Date(), credit: 3000, plannedBudget: 2000, debit: 1500)

        XCTAssertEqual(TrendSeries.credit.value(in: trend), 3000)
        XCTAssertEqual(TrendSeries.plannedBudget.value(in: trend), 2000)
        XCTAssertEqual(TrendSeries.debit.value(in: trend), 1500)
    }

    // MARK: - Maximum Value Tests

    func testMaximumPlottedValue_OnlyConsidersVisibleSeries() {
        sut.setPreviewTrends(mockTrends(debits: [1500], credit: 5000, plannedBudget: 2000))

        XCTAssertEqual(sut.maximumPlottedValue, 5000)

        sut.toggle(.credit)

        XCTAssertEqual(sut.maximumPlottedValue, 2000)
    }
}
