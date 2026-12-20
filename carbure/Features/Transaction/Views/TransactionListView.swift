//
//  TransactionListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 29/10/2023.
//

import SwiftUI

struct TransactionListView: View {
    // MARK: - Properties
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Binding var pointedFilter: Bool
    let categoryId: Int
    /// Without the transactions of the sub-categories.
    var ownOnly = false
    /// Set when the list is the sidebar of a split view (iPad): rows then select the
    /// transaction shown in the detail column instead of pushing it.
    var selection: Binding<Int?>? = nil
    
    // MARK: - Constants
    private enum Strings {
        static let detailPlaceholder = NSLocalizedString("Select a transaction", comment: "Detail placeholder when no transaction selected")
        static let emptyState = NSLocalizedString("No transactions", comment: "Empty state when there are no transactions")
        static let noRecurringReceived = NSLocalizedString("No recurring transaction received this month", comment: "Recurring filter without any transaction")
        static let listLabel = NSLocalizedString("Transaction list", comment: "Transaction list accessibility label")
        static let openDetailsHint = NSLocalizedString("Tap to view details", comment: "Not pointed hint")
        static let pointedHint = NSLocalizedString("Transaction already pointed", comment: "Transaction pointed hint")
        static func openDetailsLabel(_ label: String) -> String {
            String(format: NSLocalizedString("Open details for %@", comment: "Open details accessibility format"), label)
        }
    }
    private enum Layout {
        static let listSpacing: CGFloat = 8
        static let listPadding: CGFloat = 12
        static let rowCornerRadius: CGFloat = 14
        static let emptyStateSpacing: CGFloat = 12
        static let emptyStateTopPadding: CGFloat = 32
        static let emptyLinePadding: CGFloat = 24
    }
    
    // MARK: - Computed Properties
    
    private var filteredTransactions: [Transaction] { transactionViewModel.filteredTransactions }
    private var hasRecurring: Bool { !transactionViewModel.recurringSeries.isEmpty }
    /// With recurring series, their bar stays, to leave the filter.
    private var isEmpty: Bool { filteredTransactions.isEmpty && !hasRecurring }
    
    // MARK: - Body
    
    var body: some View {
        masterContent
            .onAppear { transactionViewModel.select(categoryId: categoryId, ownOnly: ownOnly) }
            .onChange(of: categoryId) { _, newValue in transactionViewModel.select(categoryId: newValue, ownOnly: ownOnly) }
    }
    
    // MARK: - View Components
    
    @ViewBuilder private var masterContent: some View {
        if isEmpty {
            emptyStateView
        } else {
            transactionList
        }
    }
    
    private var transactionList: some View {
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                if hasRecurring {
                    RecurringBar()
                    if filteredTransactions.isEmpty { noTransactionLine }
                }
                ForEach(filteredTransactions, id: \.id) { tx in
                    transactionRow(for: tx)
                }
                if transactionViewModel.showsRecurringOnly && !transactionViewModel.expectedSeries.isEmpty {
                    ExpectedSeriesSection(series: transactionViewModel.expectedSeries, isPastMonth: transactionViewModel.isPastMonth)
                }
            }
            .padding(.horizontal, Layout.listPadding)
            .padding(.top, Layout.listSpacing)
        }
        .background(Color(.systemGroupedBackground))
        .accessibilityLabel(Strings.listLabel)
    }
    
    private var noTransactionLine: some View {
        Text(transactionViewModel.showsRecurringOnly ? Strings.noRecurringReceived : Strings.emptyState)
            .font(Typography.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.vertical, Layout.emptyLinePadding)
    }

    private var detailPlaceholder: some View {
        Text(Strings.detailPlaceholder)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.detailPlaceholder)
            .padding(.top)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: Layout.emptyStateSpacing) {
            Image(systemName: SystemImage.tray)
                .font(Typography.largeTitle)
                .foregroundColor(.secondary)
            Text(Strings.emptyState)
                .font(Typography.headline)
                .foregroundColor(.secondary)
                .accessibilityLabel(Strings.emptyState)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, Layout.emptyStateTopPadding)
    }
    
    @ViewBuilder private func transactionRow(for transaction: Transaction) -> some View {
        if let selection {
            Button { selection.wrappedValue = transaction.id } label: {
                rowLabel(for: transaction)
                    .selectionHighlight(selection.wrappedValue == transaction.id, cornerRadius: Layout.rowCornerRadius)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Strings.openDetailsLabel(transaction.label))
            .accessibilityHint(rowHint(for: transaction))
        } else {
            NavigationLink {
                TransactionDetailView(transaction: transaction)
                    .environmentObject(transactionViewModel)
                    .environmentObject(categoryViewModel)
            } label: {
                rowLabel(for: transaction)
            }
            .accessibilityLabel(Strings.openDetailsLabel(transaction.label))
            .accessibilityHint(rowHint(for: transaction))
        }
    }

    private func rowLabel(for transaction: Transaction) -> some View {
        TransactionRowView(transaction: transaction, isRecurring: transactionViewModel.isRecurring(transaction))
            .environmentObject(categoryViewModel)
            // Links and buttons center multi-line labels; a wrapped name stays left-aligned.
            .multilineTextAlignment(.leading)
    }

    /// Same hint as the row itself, which the link's own hint replaces.
    private func rowHint(for transaction: Transaction) -> String {
        transaction.isPointed ? Strings.pointedHint : Strings.openDetailsHint
    }
}

