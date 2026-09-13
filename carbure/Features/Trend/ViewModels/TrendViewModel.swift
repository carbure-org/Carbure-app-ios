//
//  TrendViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on September 2026.
//

import Foundation
import SwiftUI
import Combine

// MARK: - Trend Series

/// The three figures plotted on the trend chart.
enum TrendSeries: String, CaseIterable, Identifiable {
    case credit
    case plannedBudget
    case debit

    var id: String { rawValue }

    var title: String {
        switch self {
        case .credit: return NSLocalizedString("Income", comment: "Trend series name")
        case .plannedBudget: return NSLocalizedString("Planned budget", comment: "Trend series name")
        case .debit: return NSLocalizedString("Spending", comment: "Trend series name")
        }
    }

    /// Colours match the credit chart on the Insights tab.
    var color: Color {
        switch self {
        case .credit: return .green
        case .plannedBudget: return .blue
        case .debit: return .red
        }
    }

    func value(in trend: MonthlyTrend) -> Double {
        switch self {
        case .credit: return trend.credit
        case .plannedBudget: return trend.plannedBudget
        case .debit: return trend.debit
        }
    }
}

// MARK: - Trend ViewModel

/// ViewModel backing the trend screen.
///
/// Responsibilities:
/// - Ask the data manager for the month-by-month aggregates.
/// - Expose the series shown on the chart and the summary figures below it.
@MainActor
final class TrendViewModel: ObservableObject {

    // MARK: - Constants

    /// Number of months covered by the screen.
    static let monthCount = 24

    // MARK: - Published Properties

    @Published private(set) var trends: [MonthlyTrend] = []
    @Published private(set) var isLoading = false
    @Published private(set) var progress: Double = 0
    @Published private(set) var error: Error?
    /// Series currently plotted. All of them by default.
    @Published var visibleSeries: Set<TrendSeries> = Set(TrendSeries.allCases)

    // MARK: - Properties

    private let dataManager = CarbureDataManager.shared
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed Properties

    /// Months that actually carry figures, e.g. excluding months before the first import.
    var populatedTrends: [MonthlyTrend] {
        trends.filter { !$0.isEmpty }
    }

    var hasData: Bool {
        !populatedTrends.isEmpty
    }

    /// Series in a stable order, restricted to the ones the reader kept visible.
    var plottedSeries: [TrendSeries] {
        TrendSeries.allCases.filter { visibleSeries.contains($0) }
    }

    /// Average monthly spending across the months that carry figures.
    var averageSpending: Double {
        average(\.debit)
    }

    /// Average monthly income across the months that carry figures.
    var averageIncome: Double {
        average(\.credit)
    }

    /// Sum of every monthly balance over the period.
    var totalBalance: Double {
        populatedTrends.reduce(0) { $0 + $1.balance }
    }

    /// Number of months where spending went past the planned budget.
    var overBudgetCount: Int {
        populatedTrends.filter(\.isOverBudget).count
    }

    /// Month with the highest spending.
    var highestSpendingMonth: MonthlyTrend? {
        populatedTrends.max { $0.debit < $1.debit }
    }

    /// Month with the lowest spending.
    var lowestSpendingMonth: MonthlyTrend? {
        populatedTrends.min { $0.debit < $1.debit }
    }

    /// Difference between the average spending of the recent half of the period and the
    /// older half, i.e. whether spending is drifting up or down. `nil` when too short.
    var spendingDrift: Double? {
        let months = populatedTrends
        guard months.count >= 4 else { return nil }

        let midpoint = months.count / 2
        let older = months.prefix(midpoint)
        let recent = months.suffix(months.count - midpoint)
        let olderAverage = older.reduce(0) { $0 + $1.debit } / Double(older.count)
        let recentAverage = recent.reduce(0) { $0 + $1.debit } / Double(recent.count)
        return recentAverage - olderAverage
    }

    /// Highest value plotted, used to give the chart a sensible upper bound.
    var maximumPlottedValue: Double {
        let values = populatedTrends.flatMap { trend in
            plottedSeries.map { $0.value(in: trend) }
        }
        return values.max() ?? 0
    }

    // MARK: - Initialization

    init() {
        setupObservers()
    }

    // MARK: - Public Methods

    /// Load the period, unless it is already in memory.
    ///
    /// This costs one request per month, so it is not repeated every time the screen
    /// appears; use `refresh()` to force a reload.
    func loadIfNeeded() async {
        guard trends.isEmpty, !isLoading else { return }
        await refresh()
    }

    /// Reload every month of the period.
    func refresh() async {
        isLoading = true
        error = nil
        await dataManager.loadMonthlyTrends(monthCount: Self.monthCount)
        trends = dataManager.monthlyTrends
        error = dataManager.error
        isLoading = false
    }

    /// Show or hide a series on the chart, keeping at least one visible.
    func toggle(_ series: TrendSeries) {
        if visibleSeries.contains(series) {
            guard visibleSeries.count > 1 else { return }
            visibleSeries.remove(series)
        } else {
            visibleSeries.insert(series)
        }
    }

    #if DEBUG
    /// Feed the ViewModel without hitting the network (previews and tests).
    func setPreviewTrends(_ sample: [MonthlyTrend]) {
        dataManager.setPreviewMonthlyTrends(sample)
        trends = sample
    }
    #endif

    // MARK: - Private Methods

    private func average(_ keyPath: KeyPath<MonthlyTrend, Double>) -> Double {
        let months = populatedTrends
        guard !months.isEmpty else { return 0 }
        return months.reduce(0) { $0 + $1[keyPath: keyPath] } / Double(months.count)
    }

    private func setupObservers() {
        trends = dataManager.monthlyTrends

        dataManager.$monthlyTrends
            .sink { [weak self] newTrends in
                self?.trends = newTrends
            }
            .store(in: &cancellables)

        dataManager.$trendProgress
            .sink { [weak self] newProgress in
                self?.progress = newProgress
            }
            .store(in: &cancellables)
    }
}
