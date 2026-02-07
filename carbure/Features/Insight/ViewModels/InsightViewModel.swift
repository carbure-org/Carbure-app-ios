//
//  InsightViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 02/12/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI
import Combine

/// ViewModel exposing insights metrics used by the Insight views.
///
// MARK: - Insight ViewModel

/// ViewModel for Insight-related operations
@MainActor
final class InsightViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var insights: [Insight] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager = CarbureDataManager.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    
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

    /// Total planned budget (sum of all budget amounts)
    var totalPlannedBudget: Double {
        dataManager.budgets.reduce(0) { $0 + $1.budget }
    }

    /// Ratio of planned budget to total income (0.0 to 1.0)
    var plannedBudgetRatio: Double {
        guard totalIncome > 0 else { return 0 }
        return min(totalPlannedBudget / totalIncome, 1.0)
    }

    /// Ratio of actual debit to total income (0.0 to 1.0)
    var debitRatio: Double {
        guard totalIncome > 0 else { return 0 }
        return min(totalExpenses / totalIncome, 1.0)
    }

    /// Ratio of actual debit to planned budget (0.0 to 1.0+)
    var debitToBudgetRatio: Double {
        guard totalPlannedBudget > 0 else { return 0 }
        return totalExpenses / totalPlannedBudget
    }

    // MARK: - Initialization
    
    init() {
        setupObservers()
    }
    
    // MARK: - Public Methods
    
    /// Load insights from server
    func loadInsights(for date: Date = Date()) async {
        isLoading = true
        await dataManager.loadInsights(for: date)
        insights = dataManager.insights
        isLoading = false
    }
    
    /// Get insight by ID
    func insight(for id: Int) -> Insight? {
        insights.first { $0.id == id }
    }
    
    // MARK: - Formatting Methods
    
    /// Format insight amount
    func formattedAmount(for insight: Insight) -> String {
        String(format: "%.2f€", insight.amount)
    }
    
    /// Format insight amount with sign
    func formattedAmountWithSign(for insight: Insight) -> String {
        let sign = insight.amount >= 0 ? "+" : ""
        return String(format: "%@%.2f€", sign, insight.amount)
    }
    
    /// Format absolute amount
    func formattedAbsoluteAmount(for insight: Insight) -> String {
        String(format: "%.2f€", insight.absoluteAmount)
    }
    
    /// Format total amount
    var formattedTotal: String {
        String(format: "%.2f€", totalAmount)
    }
    
    /// Format total income
    var formattedIncome: String {
        String(format: "%.2f€", totalIncome)
    }
    
    /// Format total expenses
    var formattedExpenses: String {
        String(format: "%.2f€", totalExpenses)
    }
    
    /// Format net balance
    var formattedBalance: String {
        let sign = netBalance >= 0 ? "+" : ""
        return String(format: "%@%.2f€", sign, netBalance)
    }
    
    // MARK: - Color Methods
    
    /// Get color for insight
    func color(for insight: Insight) -> Color {
        Color(uiColor: UIColor.getCustomColor(color: insight.color))
    }
    
    /// Get UIColor for insight
    func uiColor(for insight: Insight) -> UIColor {
        UIColor.getCustomColor(color: insight.color)
    }
    
    /// Get color based on amount (red for negative, green for positive)
    func amountColor(for insight: Insight) -> Color {
        insight.isPositive ? .green : .red
    }
    
    /// Get color for total balance
    var balanceColor: Color {
        netBalance >= 0 ? .green : .red
    }
    
    // MARK: - Chart Data Methods

    /// Get percentage of total for an insight
    func percentage(for insight: Insight) -> Double {
        guard totalAmount != 0 else { return 0 }
        return abs(insight.amount) / abs(totalAmount)
    }

    /// Get formatted percentage
    func formattedPercentage(for insight: Insight) -> String {
        let percent = percentage(for: insight) * 100
        return String(format: "%.1f%%", percent)
    }

    /// Get percentage of expense total for an insight (for debit breakdown)
    func expensePercentage(for insight: Insight) -> String {
        guard totalExpenses != 0 else { return "0%" }
        let percent = (insight.absoluteAmount / totalExpenses) * 100
        return String(format: "%.0f%%", percent)
    }

    /// Get ratio of expense for progress bars (0.0 to 1.0)
    func expenseRatio(for insight: Insight) -> Double {
        guard totalExpenses != 0 else { return 0 }
        return insight.absoluteAmount / totalExpenses
    }
    
    /// Get chart data for pie/donut charts
    var chartData: [(name: String, value: Double, color: Color)] {
        insights.map { insight in
            (
                name: insight.name,
                value: insight.absoluteAmount,
                color: color(for: insight)
            )
        }
    }
    
    // MARK: - Statistics Methods
    
    /// Average amount per insight
    var averageAmount: Double {
        guard !insights.isEmpty else { return 0 }
        return totalAmount / Double(insights.count)
    }
    
    /// Largest insight (by absolute value)
    var largestInsight: Insight? {
        insights.max { abs($0.amount) < abs($1.amount) }
    }
    
    /// Smallest insight (by absolute value)
    var smallestInsight: Insight? {
        insights.min { abs($0.amount) < abs($1.amount) }
    }
    
    /// Get insights by type
    func insights(ofType type: InsightType) -> [Insight] {
        switch type {
        case .all:
            return insights
        case .income:
            return incomeInsights
        case .expenses:
            return expenseInsights
        }
    }
    
    // MARK: - Summary Methods
    
    /// Get summary message
    var summaryMessage: String {
        if netBalance > 0 {
            return "You saved \(formattedBalance) this month! 💰"
        } else if netBalance < 0 {
            return "You overspent by \(formattedAbsoluteAmount(for: Insight(id: 0, name: "", amount: netBalance, color: ""))) this month"
        } else {
            return "Balanced budget this month"
        }
    }
    
    /// Check if budget is healthy (positive balance)
    var isHealthy: Bool {
        netBalance >= 0
    }

    // MARK: - Analysis Methods

    /// Generate intelligent analysis points based on financial data
    var analysisPoints: [AnalysisPoint] {
        var points: [AnalysisPoint] = []

        // Balance analysis
        if netBalance > 0 {
            let savingsRate = (netBalance / totalIncome) * 100
            let message = String(
                format: NSLocalizedString("You saved %.0f%% of your income this month", comment: "Savings rate message"),
                savingsRate
            )
            points.append(AnalysisPoint(message: message, icon: "arrow.up.circle.fill", color: .green))
        } else if netBalance < 0 {
            let overspendAmount = abs(netBalance)
            let message = String(
                format: NSLocalizedString("You overspent by %.2f€ this month", comment: "Overspend message"),
                overspendAmount
            )
            points.append(AnalysisPoint(message: message, icon: "exclamationmark.triangle.fill", color: .red))
        } else {
            points.append(AnalysisPoint(
                message: NSLocalizedString("Your budget is perfectly balanced", comment: "Balanced budget message"),
                icon: "checkmark.circle.fill",
                color: .blue
            ))
        }

        // Top expense analysis
        if let topExpense = expenseInsights.first {
            let expensePercent = (topExpense.absoluteAmount / totalExpenses) * 100
            let message = String(
                format: NSLocalizedString("%@ is your largest expense (%.0f%% of total)", comment: "Top expense message"),
                topExpense.name,
                expensePercent
            )
            points.append(AnalysisPoint(message: message, icon: "chart.bar.fill", color: .orange))
        }

        // Expense distribution analysis
        let expenseCount = expenseInsights.count
        if expenseCount > 0 {
            if let topExpense = expenseInsights.first {
                let topExpenseRatio = topExpense.absoluteAmount / totalExpenses
                if topExpenseRatio > 0.5 {
                    let message = String(
                        format: NSLocalizedString("%@ represents more than half of your expenses", comment: "Concentrated expense message"),
                        topExpense.name
                    )
                    points.append(AnalysisPoint(message: message, icon: "exclamationmark.circle.fill", color: .yellow))
                } else if expenseCount >= 3 {
                    points.append(AnalysisPoint(
                        message: NSLocalizedString("Your expenses are well distributed across categories", comment: "Distributed expenses message"),
                        icon: "checkmark.seal.fill",
                        color: .green
                    ))
                }
            }
        }

        // Income analysis
        if incomeInsights.count == 1 {
            points.append(AnalysisPoint(
                message: NSLocalizedString("You have a single income source", comment: "Single income message"),
                icon: "person.fill",
                color: .blue
            ))
        } else if incomeInsights.count > 1 {
            let message = String(
                format: NSLocalizedString("You have %d income sources", comment: "Multiple income sources message"),
                incomeInsights.count
            )
            points.append(AnalysisPoint(message: message, icon: "person.2.fill", color: .green))
        }

        return points
    }

    /// Generate analysis points based on transactions
    var transactionAnalysisPoints: [AnalysisPoint] {
        var points: [AnalysisPoint] = []
        let transactions = dataManager.transactions

        // Transaction count analysis
        let debitCount = transactions.filter { $0.amount < 0 }.count
        let creditCount = transactions.filter { $0.amount >= 0 }.count
        let totalCount = transactions.count

        if totalCount > 0 {
            let message = String(
                format: NSLocalizedString("%d transactions this month (%d debits, %d credits)", comment: "Transaction count message"),
                totalCount, debitCount, creditCount
            )
            points.append(AnalysisPoint(message: message, icon: "list.bullet.rectangle", color: .blue))
        }

        // Balance analysis
        if netBalance > 0 && totalIncome > 0 {
            let savingsRate = (netBalance / totalIncome) * 100
            let message = String(
                format: NSLocalizedString("Savings rate: %.0f%% of income", comment: "Savings rate message"),
                savingsRate
            )
            points.append(AnalysisPoint(message: message, icon: "arrow.up.circle.fill", color: .green))
        } else if netBalance < 0 {
            let overspendAmount = abs(netBalance)
            let message = String(
                format: NSLocalizedString("Deficit: %.2f€ more spent than earned", comment: "Deficit message"),
                overspendAmount
            )
            points.append(AnalysisPoint(message: message, icon: "exclamationmark.triangle.fill", color: .red))
        } else if netBalance == 0 && totalCount > 0 {
            points.append(AnalysisPoint(
                message: NSLocalizedString("Budget perfectly balanced this month", comment: "Balanced budget message"),
                icon: "checkmark.circle.fill",
                color: .green
            ))
        }

        // Top expense category analysis
        if let topExpense = expenseInsights.first, totalExpenses > 0 {
            let expensePercent = (topExpense.absoluteAmount / totalExpenses) * 100
            let message = String(
                format: NSLocalizedString("Largest expense: %@ (%.0f%% of debits)", comment: "Top expense category message"),
                topExpense.name,
                expensePercent
            )
            points.append(AnalysisPoint(message: message, icon: "chart.bar.fill", color: .orange))
        }

        // Average transaction analysis
        if debitCount > 0 {
            let avgDebit = totalExpenses / Double(debitCount)
            let message = String(
                format: NSLocalizedString("Average debit: %.2f€ per transaction", comment: "Average debit message"),
                avgDebit
            )
            points.append(AnalysisPoint(message: message, icon: "minus.circle", color: .red))
        }

        // Expense concentration warning
        if let topExpense = expenseInsights.first, totalExpenses > 0 {
            let topExpenseRatio = topExpense.absoluteAmount / totalExpenses
            if topExpenseRatio > 0.5 {
                let message = String(
                    format: NSLocalizedString("%@ represents %.0f%% of your total debits", comment: "Concentrated expense warning"),
                    topExpense.name,
                    topExpenseRatio * 100
                )
                points.append(AnalysisPoint(message: message, icon: "exclamationmark.circle.fill", color: .yellow))
            }
        }

        return points
    }

    // MARK: - Private Methods

    private func setupObservers() {
        // Initial sync with data manager
        insights = dataManager.insights

        // Subscribe to dataManager changes
        dataManager.$insights
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newInsights in
                self?.insights = newInsights
            }
            .store(in: &cancellables)
    }
}

// MARK: - Insight Type Enum

enum InsightType {
    case all
    case income
    case expenses
}

// MARK: - Analysis Point

/// Represents an analysis insight for the financial summary
struct AnalysisPoint: Hashable {
    let message: String
    let icon: String
    let color: Color
}
