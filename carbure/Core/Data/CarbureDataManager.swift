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
@MainActor
final class CarbureDataManager: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var categories: [Category] = []
    @Published private(set) var budgets: [Budget] = []
    @Published private(set) var transactions: [Transaction] = []
    @Published private(set) var insights: [Insight] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?
    @Published private(set) var loadingProgress: Double = 0.0
    @Published private(set) var loadingMessage: String = ""
    
    // MARK: - Properties
    
    static let shared = CarbureDataManager()
    private let networkService = CarbureNetworkService.shared
    
    // Category lookup cache
    private var categoryLookup: [Int: Category] = [:]
    
    // MARK: - Initialization
    
    private init() {}
    
    // MARK: - Public Methods
    
    /// Load all data for a given date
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
    
    /// Load categories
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
    
    /// Load budgets for date
    /// - Parameters:
    ///   - date: The date to load budgets for
    ///   - category: Optional category ID to filter budgets
    func loadBudgets(for date: Date, category: Int? = nil) async {
        do {
            budgets = try await networkService.fetchBudgets(for: date, category: category)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load budgets: \(error.localizedDescription)")
        }
    }
    
    /// Load transactions for date
    func loadTransactions(for date: Date) async {
        do {
            transactions = try await networkService.fetchTransactions(for: date)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load transactions: \(error.localizedDescription)")
        }
    }
    
    /// Load insights for date
    func loadInsights(for date: Date) async {
        do {
            insights = try await networkService.fetchInsights(for: date)
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to load insights: \(error.localizedDescription)")
        }
    }
    
    /// Point a transaction
    func pointTransaction(_ transaction: Transaction) async {
        do {
            try await networkService.pointTransaction(id: transaction.id)
            
            // Update local cache
            if let index = transactions.firstIndex(where: { $0.id == transaction.id }) {
                var updatedTransaction = transactions[index]
                updatedTransaction.setPointed()
                transactions[index] = updatedTransaction
            }
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to point transaction: \(error.localizedDescription)")
        }
    }
    
    /// Update transaction category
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
            }
        } catch {
            self.error = error
            Logger.viewCycle.error("Failed to update category: \(error.localizedDescription)")
        }
    }
    
    /// Create a budget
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
    
    /// Get category by ID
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
    
    /// Get transactions for a specific category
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
    
    /// Get budget for a category
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId }
    }
}
