//
//  CarbureDataManager.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import OSLog

// MARK: - Data Manager

/// Centralized data manager using Combine and async/await
///
/// Responsibilities:
/// - Expose application-wide read-only models as `@Published` properties.
/// - Coordinate network calls via `CarbureNetworkService`.
/// - Provide helper lookups and filtering helpers used by ViewModels and Views.
///
/// Notes:
/// - This is a singleton intended for read-mostly access from Views/ViewModels.
/// - All mutations are performed on the main actor to simplify UI updates.
@MainActor
final class CarbureDataManager: ObservableObject {
    
    // MARK: - Published Properties
    
    /// Loaded categories. Updated after `loadCategories()` completes.
    @Published private(set) var categories: [Category] = []
    /// Loaded budgets. Updated after `loadBudgets(for:)` completes.
    @Published private(set) var budgets: [Budget] = []
    /// Loaded transactions. Updated after `loadTransactions(for:)` completes.
    @Published private(set) var transactions: [Transaction] = []
    /// Loaded insights. Updated after `loadInsights(for:)` completes.
    @Published private(set) var insights: [Insight] = []
    /// Flag indicating a global loading state (used by UI spinners).
    @Published private(set) var isLoading = false
    /// Last occurred error while fetching data (if any).
    @Published private(set) var error: Error?
    /// Global loading progress in range 0.0...1.0 (UI-friendly).
    @Published private(set) var loadingProgress: Double = 0.0
    /// Human readable loading message for the current step.
    @Published private(set) var loadingMessage: String = ""
    
    // MARK: - Properties
    
    /// Shared singleton instance used across the app.
    static let shared = CarbureDataManager()
    /// Network abstraction used to perform API calls. Do not call CarbureServer directly.
    private let networkService = CarbureNetworkService.shared
    
    /// In-memory lookup cache for Category by id to avoid repeated scans.
    private var categoryLookup: [Int: Category] = [:]
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Public Methods
    
    /// Load all primary datasets for a given date in a sequential manner.
    ///
    /// This helper updates `isLoading`, `loadingProgress` and `loadingMessage` to
    /// provide feedback for the UI. It wraps `loadCategories`, `loadBudgets`,
    /// `loadTransactions` and `loadInsights` and is safe to call from a Task.
    ///
    /// - Parameter date: the reference date used to fetch time-based data (budgets, transactions, insights). Defaults to now.
    func loadAllData(for date: Date = Date()) async {
        isLoading = true
        error = nil
        loadingProgress = 0.0
        
        // Load data sequentially to track progress (4 tasks total)
        let totalTasks = 4.0
        
        loadingMessage = "Loading categories..."
        await loadCategories()
        loadingProgress = 1.0 / totalTasks
        
        loadingMessage = "Loading budgets..."
        await loadBudgets(for: date)
        loadingProgress = 2.0 / totalTasks
        
        loadingMessage = "Loading transactions..."
        await loadTransactions(for: date)
        loadingProgress = 3.0 / totalTasks
        
        loadingMessage = "Loading insights..."
        await loadInsights(for: date)
        loadingProgress = 4.0 / totalTasks
        
        loadingMessage = "Ready!"
        isLoading = false
    }
    
    /// Load categories from the network and populate the local cache.
    ///
    /// - Note: Errors are captured in `self.error` and logged; callers do not receive thrown errors.
    func loadCategories() async {
        do {
            let fetchedCategories = try await networkService.fetchCategories()
            categories = fetchedCategories
            categoryLookup = fetchedCategories.reduce(into: [:]) { $0[$1.id] = $1 }
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load categories: \(error.localizedDescription)")
        }
    }
    
    /// Load budgets for a date. Optionally filter by category.
    ///
    /// - Parameters:
    ///   - date: Date used to scope budgets (month/year semantics come from the API).
    ///   - category: Optional category Id to filter budgets server-side.
    func loadBudgets(for date: Date, category: Int? = nil) async {
        do {
            budgets = try await networkService.fetchBudgets(for: date, category: category)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load budgets: \(error.localizedDescription)")
        }
    }
    
    /// Load transactions for a reference date.
    ///
    /// - Parameter date: Date used to request transactions (month scoping applied by the API).
    func loadTransactions(for date: Date) async {
        do {
            transactions = try await networkService.fetchTransactions(for: date)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load transactions: \(error.localizedDescription)")
        }
    }
    
    /// Load insights for a reference date.
    ///
    /// - Parameter date: Date used to scope insights (usually the current month).
    func loadInsights(for date: Date) async {
        do {
            insights = try await networkService.fetchInsights(for: date)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load insights: \(error.localizedDescription)")
        }
    }
    
    /// Mark a transaction as pointed on the server and update the local cache.
    ///
    /// This method performs a network call and then applies the change to the local `transactions` array.
    /// It also forces a `@Published` update by reassigning the array to trigger UI refreshes.
    ///
    /// - Parameter transaction: the transaction to point.
    func pointTransaction(_ transaction: Transaction) async {
        do {
            try await networkService.pointTransaction(id: transaction.id)
            
            // Update local cache
            if let index = transactions.firstIndex(where: { $0.id == transaction.id }) {
                var updatedTransaction = transactions[index]
                updatedTransaction.setPointed()
                transactions[index] = updatedTransaction
                
                // Force @Published update by reassigning the array
                transactions = transactions
            }
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to point transaction: \(error.localizedDescription)")
        }
    }
    
    /// Update the category of a transaction on the server and update the local cache.
    ///
    /// - Parameters:
    ///   - transaction: transaction object to update.
    ///   - categoryId: new category identifier to assign.
    func updateTransactionCategory(_ transaction: Transaction, categoryId: Int) async {
        do {
            try await networkService.updateTransactionCategory(
                id: transaction.id,
                categoryId: categoryId
            )
            
            // Update local cache
            if let index = transactions.firstIndex(where: { $0.id == transaction.id }) {
                var updatedTransaction = transactions[index]
                updatedTransaction.setCategory(categoryId: categoryId)
                updatedTransaction.pointed = 1
                transactions[index] = updatedTransaction
                
                // Force @Published update by reassigning the array
                transactions = transactions
            }
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to update category: \(error.localizedDescription)")
        }
    }
    
    /// Create a budget on the server for a category and reload budgets.
    ///
    /// - Parameters:
    ///   - categoryId: category identifier for the new budget.
    ///   - amount: budget amount in euros.
    ///   - date: reference date for the budget (defaults to now).
    func createBudget(categoryId: Int, amount: Double, date: Date = Date()) async {
        do {
            try await networkService.createBudget(
                categoryId: categoryId,
                amount: amount,
                date: date
            )
            
            // Reload budgets to get updated data
            await loadBudgets(for: date)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to create budget: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Helper Methods
    
    /// Retrieve a `Category` for a given id. Returns a fallback `Category` when not found.
    ///
    /// - Parameter id: category identifier to lookup.
    /// - Returns: the matching `Category` or a fallback placeholder.
    func category(for id: Int) -> Category {
        categoryLookup[id] ?? Category(
            id: 0,
            name: "Unknown",
            parent_category: 0,
            type: "DEBIT",
            icon: "star",
            color: "gray"
        )
    }
    
    /// Filter transactions for a category optionally including subcategories.
    ///
    /// - Parameters:
    ///   - categoryId: id of the category to filter by.
    ///   - includeSubcategories: whether to include transactions whose category has `parent_category == categoryId`.
    /// - Returns: filtered transactions matching the requested category scope.
    func transactions(for categoryId: Int, includeSubcategories: Bool = true) -> [Transaction] {
        transactions.filter { transaction in
            if transaction.category == categoryId {
                return true
            }
            
            if includeSubcategories {
                let category = self.category(for: transaction.category)
                return category.parent_category == categoryId
            }
            
            return false
        }
    }
    
    /// Get budget associated to a category id if any.
    ///
    /// - Parameter categoryId: identifier of the category.
    /// - Returns: `Budget?` for the category.
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId }
    }
    
    #if DEBUG
    // MARK: - Preview Helpers
    /// Inject sample transactions for SwiftUI previews (non-production)
    func setPreviewTransactions(_ sample: [Transaction]) { transactions = sample }
    /// Inject sample insights for SwiftUI previews (non-production)
    func setPreviewInsights(_ sample: [Insight]) { insights = sample }
    /// Inject sample budgets for previews
    func setPreviewBudgets(_ sample: [Budget]) { budgets = sample }
    /// Inject sample categories for previews
    func setPreviewCategories(_ sample: [Category]) {
        categories = sample
        categoryLookup = sample.reduce(into: [:]) { $0[$1.id] = $1 }
    }
    /// Simulate pointing a transaction locally (no network)
    func simulatePointTransaction(id: Int) {
        if let idx = transactions.firstIndex(where: { $0.id == id }) {
            var tx = transactions[idx]; tx.setPointed(); transactions[idx] = tx; transactions = transactions
        }
    }
    /// Simulate updating a transaction category locally (no network)
    func simulateUpdateTransactionCategory(id: Int, categoryId: Int) {
        if let idx = transactions.firstIndex(where: { $0.id == id }) {
            var tx = transactions[idx]; tx.setCategory(categoryId: categoryId); transactions[idx] = tx; transactions = transactions
        }
    }
    #endif
}
