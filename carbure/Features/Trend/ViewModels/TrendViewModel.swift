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

/// What the trend chart plots.
///
/// Income and spending are the two mirrored areas facing each other across the axis;
/// the balance is the curve running between them, filled blue when the month was kept
/// and orange when it was overspent.
enum TrendSeries: String, CaseIterable, Identifiable {
    case credit
    case debit
    case balance

    // MARK: - Constants

    /// Fill of the balance curve above the axis, i.e. money kept.
    static let gainColor = Color.blue
    /// Fill of the balance curve below the axis, i.e. money spent beyond income.
    static let lossColor = Color.orange

    var id: String { rawValue }

    var title: String {
        switch self {
        case .credit: return NSLocalizedString("Income", comment: "Trend series name")
        case .debit: return NSLocalizedString("Spending", comment: "Trend series name")
        case .balance: return NSLocalizedString("Balance", comment: "Trend series name")
        }
    }

    /// Colour standing for the series where no particular month is in context,
    /// i.e. in the legend. The balance has two, so it shows its gain colour.
    var color: Color {
        switch self {
        case .credit: return .green
        case .debit: return .red
        case .balance: return Self.gainColor
        }
    }

    /// Raw figure for a month. Income and spending are positive; the balance is signed.
    func value(in trend: MonthlyTrend) -> Double {
        switch self {
        case .credit: return trend.credit
        case .debit: return trend.debit
        case .balance: return trend.balance
        }
    }

    /// Figure as plotted: income rises above the axis, spending is mirrored below it,
    /// and the balance runs between the two.
    func plottedValue(in trend: MonthlyTrend) -> Double {
        switch self {
        case .credit: return trend.credit
        case .debit: return -trend.debit
        case .balance: return trend.balance
        }
    }
}

// MARK: - Balance Point

/// One sample of the balance curve.
///
/// Not simply one per month: an extra sample sits wherever the curve crosses zero, so
/// the gain and loss fills meet exactly on the axis. Clamping month values alone made
/// each fill bleed past the axis between a positive month and a negative one.
struct BalancePoint: Identifiable, Hashable {
    let date: Date
    let value: Double

    var id: Date { date }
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

    /// Share of the value range left as breathing room above and below the bars.
    private static let rangePadding = 0.1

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

    /// Balance curve samples, with the zero crossings inserted.
    var balancePoints: [BalancePoint] {
        Self.balancePoints(for: populatedTrends)
    }

    /// Builds the balance curve, inserting a zero sample wherever consecutive months sit
    /// on opposite sides of the axis. The crossing is placed by linear interpolation
    /// between the two months, which is where the drawn line actually meets zero.
    static func balancePoints(for trends: [MonthlyTrend]) -> [BalancePoint] {
        var points: [BalancePoint] = []

        for (index, trend) in trends.enumerated() {
            if index > 0 {
                let previous = trends[index - 1]
                let crossesAxis = (previous.balance < 0) != (trend.balance < 0)

                if crossesAxis, previous.balance != 0, trend.balance != 0 {
                    let span = trend.balance - previous.balance
                    let ratio = -previous.balance / span
                    let interval = trend.month.timeIntervalSince(previous.month)
                    let crossing = previous.month.addingTimeInterval(interval * ratio)
                    points.append(BalancePoint(date: crossing, value: 0))
                }
            }

            points.append(BalancePoint(date: trend.month, value: trend.balance))
        }

        return points
    }

    /// Month closest to a date, used to resolve a scrub on the chart to a data point.
    func trend(nearest date: Date) -> MonthlyTrend? {
        populatedTrends.min {
            abs($0.month.timeIntervalSince(date)) < abs($1.month.timeIntervalSince(date))
        }
    }

    /// Most recent month carrying figures, shown at the centre until the reader scrubs.
    var latestTrend: MonthlyTrend? {
        populatedTrends.last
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

    /// Range covered by the plotted bars, padded, and always including zero so the
    /// balance bars read against the zero line.
    ///
    /// The chart scrolls horizontally, so this is pinned rather than left to auto-scale:
    /// a domain that changed while scrolling would make months look incomparable.
    var plottedValueRange: ClosedRange<Double> {
        let values = populatedTrends.flatMap { trend in
            plottedSeries.map { $0.plottedValue(in: trend) }
        }
        guard !values.isEmpty else { return -1...1 }

        let lowest = min(values.min() ?? 0, 0)
        let highest = max(values.max() ?? 0, 0)
        let padding = max((highest - lowest) * Self.rangePadding, 1)
        return (lowest - padding)...(highest + padding)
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
