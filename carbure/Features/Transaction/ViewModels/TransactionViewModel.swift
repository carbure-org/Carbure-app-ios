//
//  TransactionViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI

// MARK: - Transaction ViewModel

/// ViewModel for Transaction-related operations
@MainActor
final class TransactionViewModel: ObservableObject {
    
    // MARK: - Published Properties
    
    @Published private(set) var transactions: [Transaction] = []
    @Published var filterPointed: Bool = false {
        didSet { applyFilters() }
    }
    @Published var selectedCategoryId: Int = -1 {
        didSet { applyFilters() }
    }
    @Published private(set) var filteredTransactions: [Transaction] = []
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?
    
    // MARK: - Properties
    
    private let dataManager = CarbureDataManager.shared
    private let categoryViewModel = CategoryViewModel()
    
    // Date formatter for display
    private let displayDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter
    }()
    
    // Date formatter for parsing
    private let parseDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    // MARK: - Computed Properties
    
    /// Total amount of filtered transactions
    var totalAmount: Double {
        filteredTransactions.reduce(0) { $0 + $1.amount }
    }
    
    /// Count of filtered transactions
    var transactionCount: Int {
        filteredTransactions.count
    }
    
    /// Debit transactions only
    var debitTransactions: [Transaction] {
        filteredTransactions.filter { $0.amount < 0 }
    }
    
    /// Credit transactions only
    var creditTransactions: [Transaction] {
        filteredTransactions.filter { $0.amount > 0 }
    }
    
    // MARK: - Initialization
    
    init() {
        setupObservers()
    }
    
    // MARK: - Public Methods
    
    /// Load transactions from server
    func loadTransactions(for date: Date = Date()) async {
        isLoading = true
        await dataManager.loadTransactions(for: date)
        transactions = dataManager.transactions
        applyFilters()
        isLoading = false
    }
    
    /// Point a transaction
    func pointTransaction(_ transaction: Transaction) async {
        await dataManager.pointTransaction(transaction)
        // Reload to get updated data
        transactions = dataManager.transactions
        applyFilters()
    }
    
    /// Update transaction category
    func updateCategory(for transaction: Transaction, categoryId: Int) async {
        await dataManager.updateTransactionCategory(transaction, categoryId: categoryId)
        // Reload to get updated data
        transactions = dataManager.transactions
        applyFilters()
    }
    
    // MARK: - Formatting Methods
    
    /// Format transaction date for display
    func formattedDate(for transaction: Transaction) -> String {
        guard let date = realDate(for: transaction) else {
            return transaction.rdate
        }
        return displayDateFormatter.string(from: date)
    }
    
    /// Get real date from transaction
    func realDate(for transaction: Transaction) -> Date? {
        parseDateFormatter.date(from: transaction.rdate)
    }
    
    /// Format transaction amount
    func formattedAmount(for transaction: Transaction) -> String {
        String(format: "%.2f€", transaction.amount)
    }
    
    /// Get color for transaction
    func color(for transaction: Transaction) -> UIColor {
        transaction.amount < 0 ? UIColor.darkGray : UIColor.systemGreen
    }
    
    /// Get SwiftUI color for transaction
    func swiftUIColor(for transaction: Transaction) -> Color {
        Color(uiColor: color(for: transaction))
    }
    
    // MARK: - Filter Methods
    
    /// Apply current filters to transactions
    private func applyFilters() {
        filteredTransactions = transactions.filter { transaction in
            let matchesPointed = !filterPointed || !transaction.isPointed
            let matchesCategory = matchesCategory(transaction)
            return matchesPointed && matchesCategory
        }
    }
    
    /// Check if transaction matches category filter
    private func matchesCategory(_ transaction: Transaction) -> Bool {
        if selectedCategoryId == -1 {
            return true // Show all
        }
        
        // Direct match
        if transaction.category == selectedCategoryId {
            return true
        }
        
        // Check parent category match
        let category = categoryViewModel.category(for: transaction.category)
        return category.parent_category == selectedCategoryId
    }
    
    /// Get transactions for a specific category
    func transactions(for categoryId: Int, includeSubcategories: Bool = true) -> [Transaction] {
        transactions.filter { transaction in
            if transaction.category == categoryId {
                return true
            }
            
            if includeSubcategories {
                let category = categoryViewModel.category(for: transaction.category)
                return category.parent_category == categoryId
            }
            
            return false
        }
    }
    
    /// Get transactions sorted by date (most recent first)
    func sortedTransactions() -> [Transaction] {
        transactions.sorted { transaction1, transaction2 in
            guard let date1 = realDate(for: transaction1),
                  let date2 = realDate(for: transaction2) else {
                return false
            }
            return date1 > date2
        }
    }
    
    // MARK: - Private Methods
    
    private func setupObservers() {
        // Sync with data manager
        transactions = dataManager.transactions
        applyFilters()
    }
}
