//
//  InsightViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/12/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import Combine

// MARK: - Insight ViewModel

/// ViewModel exposing insights metrics used by the Insight views.
@MainActor
final class InsightViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var insights: [Insight] = []
    /// Income, planned budget and spending of the month, drawn by the squares chart.
    @Published private(set) var monthSummary: MonthlyTrend?
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager = CarbureDataManager.shared
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Computed Properties

    /// Income of the month.
    var totalCredit: Double {
        monthSummary?.credit ?? 0
    }

    /// Sum of the budgets of the month.
    var totalPlannedBudget: Double {
        monthSummary?.plannedBudget ?? 0
    }

    /// Spending of the month.
    var totalDebit: Double {
        monthSummary?.debit ?? 0
    }

    /// Total of all insights
    var totalAmount: Double {
        insights.reduce(0) { $0 + $1.amount }
    }

    /// Total of positive insights (income)
    var totalIncome: Double {
        insights.filter { $0.isPositive }.reduce(0) { $0 + $1.amount }
    }

    /// Total of negative insights (expenses)
    var totalExpenses: Double {
        abs(insights.filter { $0.isNegative }.reduce(0) { $0 + $1.amount })
    }

    /// Net balance (income - expenses)
    var netBalance: Double {
        totalIncome - totalExpenses
    }

    /// Positive insights only
    var incomeInsights: [Insight] {
        insights.filter { $0.isPositive }.sorted { $0.amount > $1.amount }
    }

    /// Negative insights only
    var expenseInsights: [Insight] {
        insights.filter { $0.isNegative }.sorted { $0.amount < $1.amount }
    }

    /// Insights sorted by absolute amount (largest first)
    var sortedByAmount: [Insight] {
        insights.sorted { abs($0.amount) > abs($1.amount) }
    }

    /// Check if there are any insights
    var hasInsights: Bool {
        !insights.isEmpty
    }

    /// Count of income insights
    var incomeCount: Int {
        incomeInsights.count
    }

    /// Count of expense insights
    var expenseCount: Int {
        expenseInsights.count
    }

    // MARK: - Initialization

    init() {
        setupObservers()
    }

    // MARK: - Public Methods

    /// Load insights from server
    func loadInsights(for date: Date = Date()) async {
        isLoading = true
        error = nil
        await dataManager.loadInsights(for: date)
        insights = dataManager.insights
        monthSummary = dataManager.monthSummary
        error = dataManager.error
        isLoading = false
    }

    /// Get insight by ID
    func insight(for id: Int) -> Insight? {
        insights.first { $0.id == id }
    }

    // MARK: - Private Methods

    private func setupObservers() {
        // Initial sync with data manager
        insights = dataManager.insights

        // Subscribe to dataManager changes
        dataManager.$insights
            .sink { [weak self] newInsights in
                self?.insights = newInsights
            }
            .store(in: &cancellables)

        monthSummary = dataManager.monthSummary
        dataManager.$monthSummary
            .sink { [weak self] summary in
                self?.monthSummary = summary
            }
            .store(in: &cancellables)
    }
}
