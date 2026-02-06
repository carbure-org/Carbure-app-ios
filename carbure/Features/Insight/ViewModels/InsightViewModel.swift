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
