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
    let categoryId: Int
    /// Without the transactions of the sub-categories.
    var ownOnly = false
    /// Set when the list is the sidebar of a split view (iPad): see `TransactionListView`.
    var selection: Binding<Int?>? = nil
    
    // MARK: - Constants
    
    private enum Layout {
        static let spacing: CGFloat = 0
        static let emptyStateTopPadding: CGFloat = 40
    }
    
    private enum Strings {
        static let emptyMessage = NSLocalizedString("No transactions", comment: "Empty state when there are no transactions")
    }
    
    // MARK: - Computed Properties
    
    private var hasTransactions: Bool {
        // With recurring series, their bar stays, to leave the filter
        !transactionViewModel.filteredTransactions.isEmpty || !transactionViewModel.recurringSeries.isEmpty
    }
    
    // MARK: - Body

    var body: some View {
        content
            .onAppear {
                transactionViewModel.select(categoryId: categoryId, ownOnly: ownOnly)
            }
            .onChange(of: pointedFilter) { _, value in
                transactionViewModel.filterPointed = value
            }
            .onChange(of: categoryId) { _, newValue in
                transactionViewModel.select(categoryId: newValue, ownOnly: ownOnly)
            }
    }
    
    // MARK: - View Components

    private var content: some View {
        VStack(spacing: Layout.spacing) {
            if hasTransactions {
                transactionListView
            } else {
                emptyStateView
            }
            // No minimum length: the default 8 pt kept the list off the bottom edge,
            // so its grey background stopped short and left a band behind the tab bar.
            Spacer(minLength: 0)
        }
    }
    
    private var transactionListView: some View {
        TransactionListView(
            pointedFilter: $pointedFilter,
            categoryId: categoryId,
            ownOnly: ownOnly,
            selection: selection
        )
        .environmentObject(transactionViewModel)
    }
    
    private var emptyStateView: some View {
        Text(Strings.emptyMessage)
            .font(Typography.emptyMessage)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.emptyMessage)
            .padding(.top, Layout.emptyStateTopPadding)
    }
}

// MARK: - Preview
