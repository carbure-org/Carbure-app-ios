//
//  TrendViewModelTests.swift
//  carbureTests
//
//  Created by Ludovic Toinel on September 2026.
//

import XCTest
import SwiftUI
@testable import carbure

@MainActor
final class TrendViewModelTests: XCTestCase {

    // MARK: - Properties

    var sut: TrendViewModel!

    // MARK: - Setup & Teardown

    override func setUp() async throws {
        try await super.setUp()
        sut = TrendViewModel()
    }

    override func tearDown() async throws {
        sut.setPreviewTrends([])
        sut = nil
        try await super.tearDown()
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
        sut.toggle(.debit)
        sut.toggle(.balance)

        // The last one must stay: an empty chart is not a useful state.
        XCTAssertEqual(sut.visibleSeries, [.balance])
    }

    func testPlottedSeries_KeepsDeclarationOrder() {
        XCTAssertEqual(sut.plottedSeries, [.credit, .debit, .balance])

        sut.toggle(.debit)

        XCTAssertEqual(sut.plottedSeries, [.credit, .balance])
    }

    // MARK: - Series Value Tests

    func testSeriesValue_ReadsTheMatchingFigure() {
        let trend = MonthlyTrend(month: Date(), credit: 3000, plannedBudget: 2000, debit: 1500)

        XCTAssertEqual(TrendSeries.credit.value(in: trend), 3000)
        XCTAssertEqual(TrendSeries.debit.value(in: trend), 1500)
        XCTAssertEqual(TrendSeries.balance.value(in: trend), 1500)
    }

    func testPlottedValue_MirrorsSpendingBelowTheAxis() {
        let trend = MonthlyTrend(month: Date(), credit: 3000, plannedBudget: 2000, debit: 1500)

        XCTAssertEqual(TrendSeries.credit.plottedValue(in: trend), 3000)
        XCTAssertEqual(TrendSeries.debit.plottedValue(in: trend), -1500)
        XCTAssertEqual(TrendSeries.balance.plottedValue(in: trend), 1500)
    }

    func testPlottedValue_ForBalance_IsNegativeWhenOverspent() {
        let trend = MonthlyTrend(month: Date(), credit: 1000, plannedBudget: 2000, debit: 1600)

        XCTAssertEqual(TrendSeries.balance.plottedValue(in: trend), -600)
    }

    // MARK: - Series Colour Tests

    func testLegendColors_AreDistinctPerSeries() {
        XCTAssertEqual(TrendSeries.credit.color, .green)
        XCTAssertEqual(TrendSeries.debit.color, .red)
        // The balance has two fills, the legend shows its gain colour.
        XCTAssertEqual(TrendSeries.balance.color, TrendSeries.gainColor)
    }

    func testGainAndLossColors_AreDistinctFromTheAreas() {
        XCTAssertNotEqual(TrendSeries.gainColor, TrendSeries.lossColor)
        XCTAssertNotEqual(TrendSeries.gainColor, TrendSeries.credit.color)
        XCTAssertNotEqual(TrendSeries.lossColor, TrendSeries.debit.color)
    }

    // MARK: - Plotted Range Tests

    func testPlottedValueRange_SpansBothAreas() {
        sut.setPreviewTrends(mockTrends(debits: [1500], credit: 5000))

        let range = sut.plottedValueRange

        XCTAssertLessThan(range.lowerBound, -1500)
        XCTAssertGreaterThan(range.upperBound, 5000)
    }

    func testPlottedValueRange_AlwaysIncludesZero() {
        // The two areas face each other across zero, so it must stay inside the domain.
        sut.setPreviewTrends(mockTrends(debits: [1500], credit: 5000))

        XCTAssertTrue(sut.plottedValueRange.contains(0))
    }

    func testPlottedValueRange_ShrinksWhenTheIncomeAreaIsHidden() {
        sut.setPreviewTrends(mockTrends(debits: [1500], credit: 5000))
        sut.toggle(.credit)

        // Income reached 5000; without it the top is the balance, far lower.
        XCTAssertLessThan(sut.plottedValueRange.upperBound, 5000)
    }

    func testPlottedValueRange_WithNoData_ReturnsANonEmptyRange() {
        sut.setPreviewTrends([])

        XCTAssertFalse(sut.plottedValueRange.isEmpty)
    }

    // MARK: - Focused Month Tests

    func testLatestTrend_ReturnsTheMostRecentPopulatedMonth() {
        let trends = mockTrends(debits: [1, 2, 3])
        sut.setPreviewTrends(trends)

        XCTAssertEqual(sut.latestTrend, trends.last)
    }

    func testLatestTrend_WithNoData_ReturnsNil() {
        sut.setPreviewTrends([])

        XCTAssertNil(sut.latestTrend)
    }

    func testTrendNearest_ResolvesAScrubToTheClosestMonth() {
        let trends = mockTrends(debits: [1, 2, 3])
        sut.setPreviewTrends(trends)

        // A few days past the second month still resolves to it.
        let scrub = trends[1].month.addingTimeInterval(60 * 60 * 24 * 3)

        XCTAssertEqual(sut.trend(nearest: scrub), trends[1])
    }

    func testTrendNearest_WithNoData_ReturnsNil() {
        sut.setPreviewTrends([])

        XCTAssertNil(sut.trend(nearest: Date()))
    }

    // MARK: - Balance Curve Tests

    func testBalancePoints_WithoutCrossing_KeepsOnePointPerMonth() {
        let trends = mockTrends(debits: [1000, 1500, 2000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)

        XCTAssertEqual(points.count, trends.count)
        XCTAssertEqual(points.map(\.value), [2000, 1500, 1000])
    }

    func testBalancePoints_InsertsAZeroSampleWhenTheCurveCrosses() {
        // +1000 then -1000: the curve meets the axis between the two months.
        let trends = mockTrends(debits: [2000, 4000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)

        XCTAssertEqual(points.count, 3)
        XCTAssertEqual(points[1].value, 0)
        XCTAssertGreaterThan(points[1].date, points[0].date)
        XCTAssertLessThan(points[1].date, points[2].date)
    }

    func testBalancePoints_PlacesTheCrossingByInterpolation() {
        // +1000 then -3000: the axis is met a quarter of the way across.
        let trends = mockTrends(debits: [2000, 6000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)
        let span = points[2].date.timeIntervalSince(points[0].date)
        let offset = points[1].date.timeIntervalSince(points[0].date)

        XCTAssertEqual(offset / span, 0.25, accuracy: 0.001)
    }

    func testBalancePoints_HandlesSeveralCrossings() {
        // +, -, +: two crossings, so two extra samples.
        let trends = mockTrends(debits: [2000, 4000, 2000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)

        XCTAssertEqual(points.count, 5)
        XCTAssertEqual(points.filter { $0.value == 0 }.count, 2)
    }

    func testBalancePoints_WithAMonthExactlyAtZero_InsertsNothing() {
        // The curve already touches the axis, there is nothing to interpolate.
        let trends = mockTrends(debits: [3000, 4000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)

        XCTAssertEqual(points.count, trends.count)
    }

    func testBalancePoints_WithNoData_ReturnsEmpty() {
        XCTAssertTrue(TrendViewModel.balancePoints(for: []).isEmpty)
    }

    func testBalancePoints_AreUniquelyIdentified() {
        // The chart keys marks by id; a collision would drop samples.
        let trends = mockTrends(debits: [2000, 4000, 2000], credit: 3000)

        let points = TrendViewModel.balancePoints(for: trends)

        XCTAssertEqual(Set(points.map(\.id)).count, points.count)
    }
}
