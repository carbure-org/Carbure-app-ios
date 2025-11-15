//
//  TransactionListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct TransactionListView: View {
    
    // MARK: - Properties
    
    @Binding var transactions: [Transaction]
    @Binding var pointedFilter: Bool
    @State var categoryId: Int = -1
    
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    
    // MARK: - Constants
    
    private enum Strings {
        static let detailPlaceholder = "Select a transaction"
    }
    
    // MARK: - Computed Properties
    
    private var showAllCategories: Bool {
        categoryId == -1
    }
    
    private var filteredTransactions: [Binding<Transaction>] {
        $transactions.filter { transaction in
            shouldShowTransaction(transaction.wrappedValue)
        }
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationSplitView {
            transactionList
                .task {
                    await categoryViewModel.loadCategories()
                }
        } detail: {
            detailPlaceholder
                .frame(maxHeight: .infinity, alignment: .top)
            
        }
    }
    
    // MARK: - View Components
    
    private var transactionList: some View {
        List(filteredTransactions, id: \.id) { $transaction in
            transactionRow(for: $transaction)
        }
    }
    
    private var detailPlaceholder: some View {
        Text(Strings.detailPlaceholder)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.detailPlaceholder)
    }
    
    @ViewBuilder
    private func transactionRow(for transaction: Binding<Transaction>) -> some View {
        if showAllCategories {
            NavigationLink {
                TransactionDetailView(transaction: transaction)
            } label: {
                TransactionRowView(transaction: transaction)
            }
        } else {
            TransactionRowView(transaction: transaction)
        }
    }
    
    // MARK: - Helper Methods
    
    private func shouldShowTransaction(_ transaction: Transaction) -> Bool {
        let matchesPointedFilter = !pointedFilter || !transaction.isPointed
        let matchesCategory = shouldShowForCategory(transaction)
        return matchesPointedFilter && matchesCategory
    }
    
    private func shouldShowForCategory(_ transaction: Transaction) -> Bool {
        if categoryId == -1 {
            return true
        }
        
        // Direct match
        if transaction.category == categoryId {
            return true
        }
        
        // Parent category match
        let category = categoryViewModel.category(for: transaction.category)
        return category.parent_category == categoryId
    }
}

// MARK: - Preview

#Preview("All Transactions") {
    @Previewable @State var transactions = [
        Transaction(id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Supermarket", category: 1, amount: -50.0, card: "Visa", pointed: 0),
        Transaction(id: 2, date: "2025-11-13", rdate: "2025-11-13", type: 0, label: "Restaurant", category: 2, amount: -30.0, card: "Mastercard", pointed: 1),
        Transaction(id: 3, date: "2025-11-12", rdate: "2025-11-12", type: 1, label: "Salary", category: 10, amount: 2500.0, card: "Transfer", pointed: 0)
    ]
    @Previewable @State var pointedFilter = false
    
    TransactionListView(transactions: $transactions, pointedFilter: $pointedFilter)
}

#Preview("Filtered by Category") {
    @Previewable @State var transactions = [
        Transaction(id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Supermarket", category: 1, amount: -50.0, card: "Visa", pointed: 0),
        Transaction(id: 2, date: "2025-11-13", rdate: "2025-11-13", type: 0, label: "Restaurant", category: 2, amount: -30.0, card: "Mastercard", pointed: 1)
    ]
    @Previewable @State var pointedFilter = false
    
    TransactionListView(transactions: $transactions, pointedFilter: $pointedFilter, categoryId: 1)
}
