//
//  BudgetViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI
import Combine

// MARK: - Budget ViewModel

/// ViewModel for Budget-related operations.
///
/// Responsibilities:
/// - Expose budget collections and aggregated metrics used by Budget views.
/// - Bridge interactions between Views and the `CarbureDataManager`.
/// - Provide formatting helpers and color selection logic for UI rendering.
@MainActor
final class BudgetViewModel: ObservableObject {
    
    // MARK: - Dependencies
    /// Shared data manager used to read budgets/transactions/categories.
    private let dataManager = CarbureDataManager.shared
    /// Local helper ViewModel to resolve category details for budgets.
    private let categoryViewModel = CategoryViewModel()
    /// Holds the subscription relaying data manager updates to observing views.
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    /// `budgets` is a computed proxy over the shared data manager, which is a separate
    /// `ObservableObject`: without this relay, views observing this ViewModel are never
    /// notified when the budget list changes outside of `loadBudgets(for:)`.
    init() {
        dataManager.$budgets
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        dataManager.$subBudgets
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Published UI State
    /// Loading indicator for operations initiated by this ViewModel.
    @Published private(set) var isLoading = false
    /// Last error occurred while performing ViewModel operations.
    @Published private(set) var error: Error?
    
    // MARK: - Computed Data (reactive via dataManager)
    /// Current budgets published by the shared data manager.
    var budgets: [Budget] { dataManager.budgets }
    /// Budgets of the sub-categories of the category last passed to `loadSubBudgets(for:category:)`.
    var subBudgets: [Budget] { dataManager.subBudgets }
    
    // MARK: - Aggregate Metrics
    /// Total budget sum (euros)
    var totalBudget: Double { budgets.reduce(0) { $0 + $1.budget } }
    /// Total consumed amount across budgets (euros)
    var totalConsumed: Double { budgets.reduce(0) { $0 + $1.consummed } }
    /// Remaining amount across all budgets (euros)
    var totalRemaining: Double { totalBudget - totalConsumed }
    /// Overall progress ratio in range 0.0...1.0
    var overallProgress: Double { totalBudget > 0 ? min(totalConsumed / totalBudget, 1.0) : 0.0 }
    /// Budgets that exceeded their allocated amount
    var exceededBudgets: [Budget] { budgets.filter { $0.isExceeded } }
    /// Budgets approaching their warning threshold
    var warningBudgets: [Budget] { budgets.filter { $0.isWarning } }
    /// Budgets sorted by consumption ratio (descending)
    var sortedByConsumption: [Budget] { budgets.sorted { $0.progress > $1.progress } }
    /// Budgets sorted by amount (descending)
    var sortedByAmount: [Budget] { budgets.sorted { $0.budget > $1.budget } }
    /// Count of exceeded budgets
    var exceededCount: Int { exceededBudgets.count }
    /// Count of budgets in warning state
    var warningCount: Int { warningBudgets.count }
    /// Number of healthy budgets
    var healthyCount: Int { budgets.count - exceededCount - warningCount }
    /// Average consumption ratio across budgets (0.0...1.0)
    var averageConsumption: Double { budgets.isEmpty ? 0.0 : budgets.reduce(0.0) { $0 + $1.progress } / Double(budgets.count) }
    /// Whether any budget is exceeded
    var hasExceededBudgets: Bool { !exceededBudgets.isEmpty }
    /// Whether any budget is in a warning state
    var hasWarningBudgets: Bool { !warningBudgets.isEmpty }
    
    // MARK: - Loading
    /// Request the month's budgets and update ViewModel state.
    /// - Parameter date: reference date (defaults to now)
    func loadBudgets(for date: Date = Date()) async {
        isLoading = true
        error = nil
        await dataManager.loadBudgets(for: date)
        error = dataManager.error
        isLoading = false
    }

    /// Request the budgets of a parent category's sub-categories.
    ///
    /// These land in `subBudgets`, leaving the month list in `budgets` untouched.
    /// - Parameters:
    ///   - date: reference date (defaults to now)
    ///   - category: parent category id
    func loadSubBudgets(for date: Date = Date(), category: Int) async {
        isLoading = true
        error = nil
        await dataManager.loadSubBudgets(for: date, category: category)
        error = dataManager.error
        isLoading = false
    }
    
    /// Create a budget and refresh local budgets list.
    /// - Parameters:
    ///   - categoryId: category identifier
    ///   - amount: budget amount in euros
    ///   - date: reference date (defaults to now)
    func createBudget(categoryId: Int, amount: Double, date: Date = Date()) async {
        isLoading = true
        error = nil
        // `CarbureDataManager.createBudget` already reloads the full month list on success.
        await dataManager.createBudget(categoryId: categoryId, amount: amount, date: date)
        error = dataManager.error
        isLoading = false
    }
    
    // MARK: - Accessors
    /// Return the budget for a given category id, from the month list or the loaded sub-budgets.
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId } ?? subBudgets.first { $0.id == categoryId }
    }
    /// Filter budgets by category type resolved via `CategoryViewModel`.
    func budgets(ofType type: String) -> [Budget] {
        budgets.filter { b in categoryViewModel.category(for: b.id).type == type }
    }
    
    // MARK: - Formatting Helpers
    /// Format a double as a localized euro amount with 2 decimals (example: "12,34 €").
    func formattedBudget(_ value: Double) -> String { AmountFormatter.currency(value) }
    func formattedBudget(for budget: Budget) -> String { formattedBudget(budget.budget) }
    func formattedConsumed(for budget: Budget) -> String { formattedBudget(budget.consummed) }
    func formattedRemaining(for budget: Budget) -> String { formattedBudget(budget.remaining) }
    func formattedProgress(for budget: Budget) -> String { AmountFormatter.percent(budget.progress) }
    
    /// Choose a color for UI based on budget progress.
    func progressColor(for budget: Budget) -> Color {
        if budget.budget <= 0 {
            // Without a budget, nothing to judge: the color of the category
            return categoryColor(for: budget)
        } else if budget.isExceeded {
            return .red
        } else if budget.isWarning {
            return .orange
        } else {
            return .green
        }
    }
    
    // MARK: - Category Helpers
    /// Resolve the `Category` model for a given budget.
    func category(for budget: Budget) -> Category { categoryViewModel.category(for: budget.id) }
    func categoryName(for budget: Budget) -> String { category(for: budget).name }
    func categoryIcon(for budget: Budget) -> String { category(for: budget).displayIcon }
    func categoryColor(for budget: Budget) -> Color { categoryViewModel.swiftUIColor(for: category(for: budget)) }
    
    // MARK: - Alert Message
    /// Provide a user-facing alert message when budgets are in warning/exceeded states.
    var alertMessage: String? {
        if hasExceededBudgets {
            return NSLocalizedString("Some budgets are exceeded", comment: "Budget alert message")
        }
        if hasWarningBudgets {
            return NSLocalizedString("Budgets nearing limit", comment: "Budget warning message")
        }
        return nil
    }
}
