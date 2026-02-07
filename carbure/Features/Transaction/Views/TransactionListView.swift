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
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Binding var pointedFilter: Bool
    let categoryId: Int
    
    // MARK: - Constants
    private enum Strings {
        static let detailPlaceholder = NSLocalizedString("Select a transaction", comment: "Detail placeholder when no transaction selected")
        static let emptyState = NSLocalizedString("No transactions", comment: "Empty state when there are no transactions")
    }
    private enum Layout {
        static let listSpacing: CGFloat = 8
        static let listPadding: CGFloat = 12
    }
    
    // MARK: - Computed
    
    private var filteredTransactions: [Transaction] { transactionViewModel.filteredTransactions }
    private var isEmpty: Bool { filteredTransactions.isEmpty }
    
    // MARK: - Body
    
    var body: some View {
        masterContent
            .onAppear { transactionViewModel.selectedCategoryId = categoryId }
            .onChange(of: categoryId) { _, newValue in transactionViewModel.selectedCategoryId = newValue }
    }
    
    // MARK: - Master Content
    
    @ViewBuilder private var masterContent: some View {
        if isEmpty {
            emptyStateView
        } else {
            transactionList
        }
    }
    
    // MARK: - Components
    
    private var transactionList: some View {
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                ForEach(filteredTransactions, id: \.id) { tx in
                    transactionRow(for: tx)
                }
            }
            .padding(.horizontal, Layout.listPadding)
            .padding(.top, Layout.listSpacing)
        }
        .background(Color(.systemGroupedBackground))
        .accessibilityLabel(NSLocalizedString("Transaction list", comment: "Transaction list accessibility label"))
    }
    
    private var detailPlaceholder: some View {
        Text(Strings.detailPlaceholder)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.detailPlaceholder)
            .padding(.top)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: SystemImage.tray)
                .font(.largeTitle)
                .foregroundColor(.secondary)
            Text(Strings.emptyState)
                .font(.headline)
                .foregroundColor(.secondary)
                .accessibilityLabel(Strings.emptyState)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 32)
    }
    
    @ViewBuilder private func transactionRow(for transaction: Transaction) -> some View {
        NavigationLink {
            TransactionDetailView(transaction: transaction)
                .environmentObject(transactionViewModel)
                .environmentObject(categoryViewModel)
        } label: {
            TransactionRowView(transaction: transaction)
                .environmentObject(categoryViewModel)
        }
        .accessibilityLabel(String(format: NSLocalizedString("Open details for %@", comment: "Open details accessibility format"), transaction.label))
    }
}

