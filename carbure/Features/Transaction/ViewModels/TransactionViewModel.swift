//
//  TransactionViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import Combine

/// Transactions of the month for the transaction screens: their filtering, loading,
/// pointing and recategorizing.
@MainActor
final class TransactionViewModel: ObservableObject {

    // MARK: - Published Properties

    /// When `true`, only the transactions not pointed yet are shown.
    @Published var filterPointed = false
    /// Category whose transactions are shown, sub-categories included; `allCategories` for all.
    @Published var selectedCategoryId = TransactionViewModel.allCategories
    /// With `selectedCategoryId`, not the transactions of its sub-categories.
    @Published var ownOnly = false
    /// When `true`, the list of the month shows only the recurring transactions.
    @Published var recurringOnly = false
    @Published private(set) var isLoading = false
    /// Error of the last load.
    @Published private(set) var error: Error?

    // MARK: - Properties

    /// Value of `selectedCategoryId` showing every category.
    static let allCategories = -1

    private let dataManager: CarbureDataManager
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    /// - Parameter dataManager: The shared data in the app, another one in the tests.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
        // The transactions live in the data manager: relay its changes to the views.
        dataManager.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Computed Properties

    var transactions: [Transaction] { dataManager.transactions }

    /// Recurring series of the month, offered with the transactions of every category only.
    var recurringSeries: [RecurringSeries] {
        selectedCategoryId == Self.allCategories ? dataManager.recurringSeries : []
    }

    /// Recurring series not seen in the month.
    var expectedSeries: [RecurringSeries] { recurringSeries.filter(\.isExpected) }

    /// Whether the filter applies: it is ignored in a month without any recurring series,
    /// where it is not offered.
    var showsRecurringOnly: Bool { recurringOnly && !recurringSeries.isEmpty }

    /// The month shown is over: a series not seen is missing, no longer expected.
    var isPastMonth: Bool { dataManager.isPastMonth }

    /// Transactions of the selected category (and its sub-categories unless `ownOnly`),
    /// without the pointed ones when `filterPointed` is set, and only the recurring ones of
    /// the month when `recurringOnly` is.
    var filteredTransactions: [Transaction] {
        let recurringOnly = showsRecurringOnly
        return transactions.filter { transaction in
            guard !filterPointed || !transaction.isPointed else { return false }
            guard !recurringOnly || isRecurring(transaction) else { return false }
            guard selectedCategoryId != Self.allCategories,
                  transaction.category != selectedCategoryId else { return true }
            return !ownOnly && dataManager.category(for: transaction.category).parent_category == selectedCategoryId
        }
    }

    var transactionCount: Int { filteredTransactions.count }

    /// Number of transactions counted by the Transactions tab: only the pointed filter
    /// applies, as `selectedCategoryId` is also set by the detail of a budget.
    var monthTransactionCount: Int {
        transactions.filter { !filterPointed || !$0.isPointed }.count
    }

    /// Whether the transaction belongs to a recurring series of the month.
    func isRecurring(_ transaction: Transaction) -> Bool {
        dataManager.recurringTransactionIds.contains(transaction.id)
    }

    /// Show the transactions of `categoryId`, those of its sub-categories too unless `ownOnly`.
    func select(categoryId: Int, ownOnly: Bool) {
        selectedCategoryId = categoryId
        self.ownOnly = ownOnly
    }

    // MARK: - Loading

    func loadTransactions(for date: Date) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await dataManager.loadTransactions(for: date)
            error = nil
        } catch where !error.isCancellation {
            self.error = error
        } catch {}
    }

    // MARK: - Actions

    /// - Throws: The refusal of the server, to show to the user.
    func pointTransaction(_ transaction: Transaction) async throws {
        try await dataManager.pointTransaction(transaction)
    }

    /// Move a transaction to another category; the server also marks it pointed.
    /// - Throws: The refusal of the server, to show to the user.
    func updateCategory(for transaction: Transaction, categoryId: Int) async throws {
        try await dataManager.updateTransactionCategory(transaction, categoryId: categoryId)
    }

    // MARK: - Formatting

    /// The amount without its sign, the colour telling a debit from a credit.
    func formattedAmount(for transaction: Transaction) -> String {
        AmountFormatter.currency(abs(transaction.amount))
    }
}
