//
//  TransactionView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct TransactionView: View {
    // MARK: - Environment
    
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    
    // MARK: - Properties
    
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
        static let emptyMessage = NSLocalizedString("No transactions found", comment: "Empty message when there are no transactions")
    }
    
    // MARK: - Computed Properties
    
    private var hasTransactions: Bool {
        !transactionViewModel.filteredTransactions.isEmpty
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
        .onChange(of: pointedFilter) { _, value in
            transactionViewModel.filterPointed = value
        }
    }
    
    // MARK: - View Components
    
    private var transactionListView: some View {
        TransactionListView(
            pointedFilter: $pointedFilter,
            categoryId: categoryId
        )
        .environmentObject(transactionViewModel)
    }
    
    private var emptyStateView: some View {
        Text(Strings.emptyMessage)
            .font(Typography.emptyMessage)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.emptyMessage)
    }
}

// MARK: - Preview
