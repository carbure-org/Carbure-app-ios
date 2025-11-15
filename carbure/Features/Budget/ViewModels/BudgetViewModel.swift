//
//  BudgetViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI

// MARK: - Budget ViewModel

/// ViewModel for Budget-related operations
@MainActor
final class BudgetViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var budgets: [Budget] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?
    
    // MARK: - Properties
    
    private let dataManager = CarbureDataManager.shared
    private let categoryViewModel = CategoryViewModel()
    
    // MARK: - Computed Properties
    
    /// Total budget amount
    var totalBudget: Double {
        budgets.reduce(0) { $0 + $1.budget }
    }
    
    /// Total consumed amount
    var totalConsumed: Double {
        budgets.reduce(0) { $0 + $1.consummed }
    }
    
    /// Total remaining amount
    var totalRemaining: Double {
        totalBudget - totalConsumed
    }
    
    /// Overall progress (0.0 to 1.0)
    var overallProgress: Double {
        guard totalBudget > 0 else { return 0.0 }
        return min(totalConsumed / totalBudget, 1.0)
    }
    
    /// Budgets that are exceeded
    var exceededBudgets: [Budget] {
        budgets.filter { $0.isExceeded }
    }
    
    /// Budgets in warning state (>80%)
    var warningBudgets: [Budget] {
        budgets.filter { $0.isWarning }
    }
    
    /// Budgets sorted by consumption percentage (highest first)
    var sortedByConsumption: [Budget] {
        budgets.sorted { $0.progress > $1.progress }
    }
    
    /// Budgets sorted by amount (highest first)
    var sortedByAmount: [Budget] {
        budgets.sorted { $0.budget > $1.budget }
    }
    
    // MARK: - Initialization
    
    init() {
        setupObservers()
    }
    
    // MARK: - Public Methods
    
    /// Load budgets from server
    /// - Parameters:
    ///   - date: The date to load budgets for
    ///   - category: Optional category ID to filter budgets
    func loadBudgets(for date: Date = Date(), category: Int? = nil) async {
        isLoading = true
        await dataManager.loadBudgets(for: date, category: category)
        budgets = dataManager.budgets
        isLoading = false
    }
    
    /// Create a new budget
    func createBudget(categoryId: Int, amount: Double, date: Date = Date()) async {
        await dataManager.createBudget(categoryId: categoryId, amount: amount, date: date)
        // Reload to get updated data
        await loadBudgets(for: date)
    }
    
    /// Get budget for a specific category
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId }
    }
    
    // MARK: - Formatting Methods
    
    /// Format budget amount
    func formattedBudget(for budget: Budget) -> String {
        String(format: "%.2f€", budget.budget)
    }
    
    /// Format consumed amount
    func formattedConsumed(for budget: Budget) -> String {
        String(format: "%.2f€", budget.consummed)
    }
    
    /// Format remaining amount
    func formattedRemaining(for budget: Budget) -> String {
        String(format: "%.2f€", budget.remaining)
    }
    
    /// Format progress percentage
    func formattedProgress(for budget: Budget) -> String {
        String(format: "%.0f%%", budget.progress)
    }
    
    // MARK: - Color Methods
    
    /// Get color for budget progress bar
    func progressColor(for budget: Budget) -> Color {
        if budget.isExceeded {
            return .red
        } else if budget.isWarning {
            return .orange
        } else {
            return .green
        }
    }
    
    /// Get color for budget amount
    func amountColor(for budget: Budget) -> Color {
        budget.isExceeded ? .red : .primary
    }
    
    /// Get UIColor for budget progress
    func uiProgressColor(for budget: Budget) -> UIColor {
        if budget.isExceeded {
            return .systemRed
        } else if budget.isWarning {
            return .systemOrange
        } else {
            return .systemGreen
        }
    }
    
    // MARK: - Category Integration
    
    /// Get category for a budget
    func category(for budget: Budget) -> Category {
        categoryViewModel.category(for: budget.id)
    }
    
    /// Get category name
    func categoryName(for budget: Budget) -> String {
        category(for: budget).name
    }
    
    /// Get category icon
    func categoryIcon(for budget: Budget) -> String {
        category(for: budget).displayIcon
    }
    
    /// Get category color
    func categoryColor(for budget: Budget) -> Color {
        categoryViewModel.swiftUIColor(for: category(for: budget))
    }
    
    // MARK: - Statistics Methods
    
    /// Get budgets by type (DEBIT/CREDIT)
    func budgets(ofType type: String) -> [Budget] {
        budgets.filter { budget in
            let category = self.category(for: budget)
            return category.type == type
        }
    }
    
    /// Count of exceeded budgets
    var exceededCount: Int {
        exceededBudgets.count
    }
    
    /// Count of warning budgets
    var warningCount: Int {
        warningBudgets.count
    }
    
    /// Count of healthy budgets
    var healthyCount: Int {
        budgets.count - exceededCount - warningCount
    }
    
    /// Average budget consumption percentage
    var averageConsumption: Double {
        guard !budgets.isEmpty else { return 0.0 }
        let totalProgress = budgets.reduce(0.0) { $0 + $1.progress }
        return totalProgress / Double(budgets.count)
    }
    
    // MARK: - Helper Methods
    
    /// Check if any budget is exceeded
    var hasExceededBudgets: Bool {
        !exceededBudgets.isEmpty
    }
    
    /// Check if any budget is in warning
    var hasWarningBudgets: Bool {
        !warningBudgets.isEmpty
    }
    
    /// Get alert message if there are issues
    var alertMessage: String? {
        if hasExceededBudgets {
            return "\(exceededCount) budget(s) exceeded!"
        } else if hasWarningBudgets {
            return "\(warningCount) budget(s) near limit (>80%)"
        }
        return nil
    }
    
    // MARK: - Private Methods
    
    private func setupObservers() {
        // Sync with data manager
        budgets = dataManager.budgets
    }
}
