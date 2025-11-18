//  TransactionViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import Foundation
import SwiftUI

/// ViewModel managing transactions list, filtering and mutation actions.
@MainActor
final class TransactionViewModel: ObservableObject {
    private let categoryViewModel = CategoryViewModel()
    @ObservedObject private var dataManager = CarbureDataManager.shared
    @Published var filterPointed: Bool = false
    @Published var selectedCategoryId: Int = -1
    @Published var selectedTransaction: Transaction?
    @Published private(set) var isLoading = false
    @Published private(set) var error: Error?
    var transactions: [Transaction] { dataManager.transactions }
    var filteredTransactions: [Transaction] {
        transactions.filter { tx in
            let pointedOK = !filterPointed || !tx.isPointed
            if selectedCategoryId == -1 { return pointedOK }
            if tx.category == selectedCategoryId { return pointedOK }
            let cat = categoryViewModel.category(for: tx.category)
            return pointedOK && cat.parent_category == selectedCategoryId
        }
    }
    var transactionCount: Int { filteredTransactions.count }
    var totalAmount: Double { transactions.reduce(0) { $0 + $1.amount } }
    var debitTransactions: [Transaction] { transactions.filter { $0.amount < 0 } }
    var creditTransactions: [Transaction] { transactions.filter { $0.amount >= 0 } }

    func loadTransactions(for date: Date = Date()) async {
        isLoading = true
        await dataManager.loadTransactions(for: date)
        isLoading = false
    }
    func pointTransaction(_ transaction: Transaction) async {
        await dataManager.pointTransaction(transaction)
        refreshSelectionIfNeeded(id: transaction.id)
    }
    func updateCategory(for transaction: Transaction, categoryId: Int) async {
        await dataManager.updateTransactionCategory(transaction, categoryId: categoryId)
        refreshSelectionIfNeeded(id: transaction.id)
    }
    private func refreshSelectionIfNeeded(id: Int) {
        if let sel = selectedTransaction, sel.id == id {
            selectedTransaction = dataManager.transactions.first(where: { $0.id == id })
        }
    }
    func formattedAmount(for transaction: Transaction) -> String { String(format: "%.2f €", abs(transaction.amount)) }
    func formattedDate(for transaction: Transaction) -> String { transaction.date }
}
