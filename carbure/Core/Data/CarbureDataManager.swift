//
//  CarbureDataManager.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import Foundation
import OSLog

// MARK: - Data Manager

/// The household data of the session, shared by the ViewModels.
///
/// - Loads and writes throw: each ViewModel keeps the error of its own requests, so the
///   failure of one never shows up on another screen.
/// - A cancelled load changes nothing, so a load superseded by a newer one (e.g. after a
///   month change) cannot overwrite it.
/// - `reset()` forgets everything when the session ends.
@MainActor
final class CarbureDataManager: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var categories: [Category] = []
    /// Budgets of the top-level categories for the month.
    @Published private(set) var budgets: [Budget] = []
    /// Budgets of the sub-categories of a single parent category.
    /// Kept apart from `budgets` so browsing a category never truncates the month list.
    @Published private(set) var subBudgets: [Budget] = []
    @Published private(set) var transactions: [Transaction] = []
    /// Transactions of the month belonging to a recurring series, badged in the list.
    @Published private(set) var recurringTransactionIds: Set<Int> = []
    @Published private(set) var insights: [Insight] = []
    /// Totals of the month loaded by `loadInsights(for:)` (income, planned budget, spending).
    @Published private(set) var monthSummary: MonthlyTrend?
    /// Month-by-month aggregates, oldest first.
    @Published private(set) var monthlyTrends: [MonthlyTrend] = []

    // MARK: - Properties

    static let shared = CarbureDataManager()

    private let networkService: CarbureNetworkService
    private let currency: ServerCurrency

    /// Categories by id, for the lookups of every row.
    private var categoryLookup: [Int: Category] = [:]

    // MARK: - Initialization

    /// - Parameters:
    ///   - networkService: Service performing the API calls; the app uses the shared
    ///     instance, the tests one talking to a stubbed server.
    ///   - currency: Where the currency of the server is kept for the amounts.
    init(networkService: CarbureNetworkService = .shared, currency: ServerCurrency = .shared) {
        self.networkService = networkService
        self.currency = currency
    }

    // MARK: - Loading

    /// Load the categories, and the currency of the server with them: they are the first
    /// data loaded, before any amount is shown.
    func loadCategories() async throws {
        async let currencyRefresh: Void = refreshCurrency()
        let fetched = try await load("categories") { try await networkService.fetchCategories() }
        await currencyRefresh
        categories = fetched
        categoryLookup = Dictionary(fetched.map { ($0.id, $0) }) { first, _ in first }
    }

    func loadBudgets(for date: Date) async throws {
        budgets = try await load("budgets") { try await networkService.fetchBudgets(for: date) }
    }

    /// Load the budgets of the sub-categories of `category` into `subBudgets`.
    func loadSubBudgets(for date: Date, category: Int) async throws {
        subBudgets = try await load("sub-budgets") { try await networkService.fetchBudgets(for: date, category: category) }
    }

    /// Load the transactions of the month and which of them are recurring.
    func loadTransactions(for date: Date) async throws {
        let (monthTransactions, recurringIds) = try await load("transactions") {
            async let recurringIds = fetchRecurringTransactionIds(for: date)
            return try await (networkService.fetchTransactions(for: date), recurringIds)
        }
        transactions = monthTransactions
        recurringTransactionIds = recurringIds
    }

    /// Load the insights of the month and its totals.
    func loadInsights(for date: Date) async throws {
        let (monthInsights, summary) = try await load("insights") {
            async let monthInsights = networkService.fetchInsights(for: date)
            async let summary = fetchMonthSummary(for: date)
            return try await (monthInsights, summary)
        }
        insights = monthInsights
        monthSummary = summary
    }

    /// Load month-by-month aggregates for the trend screen, in one `budget/trends` request.
    ///
    /// - Parameters:
    ///   - monthCount: Number of months to fetch, ending with the month of `date`.
    ///   - date: Most recent month to include.
    func loadMonthlyTrends(monthCount: Int, endingAt date: Date = Date()) async throws {
        guard monthCount > 0 else { return }
        let offset = max(0, Self.monthsBeforeNow(date))
        let rows = try await load("trends") { try await networkService.fetchTrends(months: monthCount, offset: offset) }
        monthlyTrends = rows.compactMap { MonthlyTrend(row: $0) }
    }

    // MARK: - Writes

    /// Mark a transaction pointed on the server, then in the loaded list.
    func pointTransaction(_ transaction: Transaction) async throws {
        try await write("point transaction") { try await networkService.pointTransaction(id: transaction.id) }
        updateTransaction(id: transaction.id) { $0.setPointed() }
    }

    /// Move a transaction to another category. The server also marks it pointed, and so
    /// does the loaded list.
    func updateTransactionCategory(_ transaction: Transaction, categoryId: Int) async throws {
        try await write("update category") {
            try await networkService.updateTransactionCategory(id: transaction.id, categoryId: categoryId)
        }
        updateTransaction(id: transaction.id) {
            $0.setCategory(categoryId: categoryId)
            $0.setPointed()
        }
    }

    /// Set the budget of a category for the month of `date`, then reload the month's budgets.
    func createBudget(categoryId: Int, amount: Double, date: Date) async throws {
        try await write("create budget") {
            try await networkService.createBudget(categoryId: categoryId, amount: amount, date: date)
        }
        try await loadBudgets(for: date)
    }

    // MARK: - Session

    /// Forget the data of the ended session, so the next one never shows it.
    func reset() {
        categories = []
        categoryLookup = [:]
        budgets = []
        subBudgets = []
        transactions = []
        recurringTransactionIds = []
        insights = []
        monthSummary = nil
        monthlyTrends = []
    }

    // MARK: - Lookups

    /// The category of `id`, or a placeholder for one the app does not know.
    func category(for id: Int) -> Category {
        categoryLookup[id] ?? Category(
            id: 0,
            name: NSLocalizedString("Unknown category", comment: "Name of a category the app does not know"),
            parent_category: 0,
            type: "DEBIT",
            icon: "star",
            color: "gray"
        )
    }

    /// Number of months between the month of `date` and the current month (negative in the future).
    static func monthsBeforeNow(_ date: Date, now: Date = Date(), calendar: Calendar = .gregorian) -> Int {
        let target = calendar.dateComponents([.year, .month], from: date)
        let current = calendar.dateComponents([.year, .month], from: now)
        return ((current.year ?? 0) - (target.year ?? 0)) * 12 + (current.month ?? 0) - (target.month ?? 0)
    }

    // MARK: - Private Methods

    /// Run a load, and throw `CancellationError` if its task was cancelled meanwhile so
    /// that a superseded answer is never applied.
    private func load<Value>(_ dataset: String, _ request: () async throws -> Value) async throws -> Value {
        do {
            let value = try await request()
            try Task.checkCancellation()
            return value
        } catch {
            if !(error is CancellationError) {
                Logger.data.error("Failed to load the \(dataset): \(error.localizedDescription)")
            }
            throw error
        }
    }

    /// Apply the currency of the server (`GET /health`). A failed check keeps the saved one:
    /// the amounts still show, in the currency of the last answer.
    private func refreshCurrency() async {
        do {
            currency.update(to: try await networkService.fetchHealth().currency)
        } catch {
            Logger.data.notice("Server currency not loaded: \(error.localizedDescription)")
        }
    }

    /// Transactions of the recurring series of the month. Only a badge depends on them:
    /// a failure, or a server older than this API, leaves the transactions unbadged.
    private func fetchRecurringTransactionIds(for date: Date) async -> Set<Int> {
        do {
            let series = try await networkService.fetchRecurringSeries(for: date)
            return Set(series.flatMap(\.ids))
        } catch {
            if !error.isCancellation {
                Logger.data.notice("Recurring transactions unavailable: \(error.localizedDescription)")
            }
            return []
        }
    }

    /// Run a write; a `403 read_only` refusal turns the app read-only.
    private func write(_ action: String, _ request: () async throws -> Void) async throws {
        do {
            try await request()
        } catch {
            Logger.data.error("Failed to \(action): \(error.localizedDescription)")
            UserAccess.report(error)
            throw error
        }
    }

    private func updateTransaction(id: Int, _ change: (inout Transaction) -> Void) {
        guard let index = transactions.firstIndex(where: { $0.id == id }) else { return }
        change(&transactions[index])
    }

    /// Totals of the month of `date`; `nil` for a month after the current one, which
    /// `budget/trends` (counted back from the current month) cannot return.
    private func fetchMonthSummary(for date: Date) async throws -> MonthlyTrend? {
        let offset = Self.monthsBeforeNow(date)
        guard offset >= 0 else { return nil }
        return try await networkService.fetchTrends(months: 1, offset: offset).first.flatMap { MonthlyTrend(row: $0) }
    }

    #if DEBUG
    // MARK: - Preview Helpers

    func setPreviewTransactions(_ sample: [Transaction]) { transactions = sample }
    func setPreviewInsights(_ sample: [Insight]) { insights = sample }
    func setPreviewBudgets(_ sample: [Budget]) { budgets = sample }
    func setPreviewMonthlyTrends(_ sample: [MonthlyTrend]) { monthlyTrends = sample }
    func setPreviewMonthSummary(_ sample: MonthlyTrend?) { monthSummary = sample }
    func setPreviewCategories(_ sample: [Category]) {
        categories = sample
        categoryLookup = Dictionary(sample.map { ($0.id, $0) }) { first, _ in first }
    }
    #endif
}
