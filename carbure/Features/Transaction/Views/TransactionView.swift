//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    
    // MARK: - Properties
    
    @Binding var transactions: [Transaction]
    @Binding var pointedFilter: Bool
    @State var categoryId: Int = -1
    
    // MARK: - Constants
    
    private enum Layout {
        static let spacing: CGFloat = 0
    }
    
    private enum Typography {
        static let emptyMessage = Font.system(size: 16, weight: .medium)
    }
    
    private enum Strings {
        static let emptyMessage = "No transactions found"
    }
    
    // MARK: - Computed Properties
    
    private var hasTransactions: Bool {
        !transactions.isEmpty
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: Layout.spacing) {
            if hasTransactions {
                transactionListView
            } else {
                emptyStateView
            }
            Spacer()
        }
        .contentMargins(0)
    }
    
    // MARK: - View Components
    
    private var transactionListView: some View {
        TransactionListView(
            transactions: $transactions,
            pointedFilter: $pointedFilter,
            categoryId: categoryId
        )
    }
    
    private var emptyStateView: some View {
        Text(Strings.emptyMessage)
            .font(Typography.emptyMessage)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.emptyMessage)
    }
}

// MARK: - Preview

#Preview("With Transactions") {
    @Previewable @State var transactions = [
        Transaction(id: 1, date: "2025-11-14", rdate: "2025-11-14", type: 0, label: "Supermarket", category: 1, amount: -50.0, card: "Visa", pointed: 0),
        Transaction(id: 2, date: "2025-11-13", rdate: "2025-11-13", type: 0, label: "Restaurant", category: 2, amount: -30.0, card: "Mastercard", pointed: 1)
    ]
    @Previewable @State var pointedFilter = false
    
    TransactionView(transactions: $transactions, pointedFilter: $pointedFilter)
}

#Preview("Empty State") {
    @Previewable @State var transactions: [Transaction] = []
    @Previewable @State var pointedFilter = false
    
    TransactionView(transactions: $transactions, pointedFilter: $pointedFilter)
}

