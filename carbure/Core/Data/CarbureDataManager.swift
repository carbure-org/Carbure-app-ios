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
/// - A cancelled load changes nothing, and neither does a load superseded by a newer one
///   of the same data (e.g. after a month change).
/// - Only the data changed on the server is reloaded: every response tells the versions
///   of the household data (`DataChangeReport`), and the loads of the data that moved
///   are run again, without polling.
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
    /// Month without any budget, to which those of the previous month can be copied.
    @Published private(set) var copyableMonth: Date?
    /// What the server says of itself, nil until it answered.
    @Published private(set) var server: ServerHealth?
    @Published private(set) var transactions: [Transaction] = []
    /// Recurring series of the month, received or expected; none on a server without them.
    @Published private(set) var recurringSeries: [RecurringSeries] = [] {
        didSet { recurringTransactionIds = Set(recurringSeries.flatMap(\.ids)) }
    }
    /// Transactions of the month belonging to a recurring series, badged in the list.
    private(set) var recurringTransactionIds: Set<Int> = []
    /// Whether the month of `transactions` is over.
    @Published private(set) var isPastMonth = false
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

    /// Versions of the data loaded, from the responses of the server.
    private var versions = DataVersions()
    /// Markers of the responses, received on their threads and taken in their order.
    private let reports = ReportQueue()
    /// The last load of each dataset, run again when its data changes on the server.
    private var lastLoads: [Dataset: @MainActor () async throws -> Void] = [:]
    /// Number of the latest load of each dataset: an older one is not applied.
    private var loadNumbers: [Dataset: Int] = [:]
    /// Kinds that moved, reloaded once the responses of a loading in progress are in.
    private var pendingKinds = Set<DataKind>()
    /// The latest reload of the kinds that moved, waiting or running.
    private var pendingReload: Task<Void, Never>?
    /// Whether `pendingReload` still waits: a newer change then replaces it.
    private var isReloadWaiting = false
    /// Wait before reloading the kinds that moved.
    private let reloadDelay: Duration

    /// Wait of the app before reloading the data changed on the server.
    static let defaultReloadDelay: Duration = .milliseconds(300)

    // MARK: - Initialization

    /// - Parameters:
    ///   - networkService: Service performing the API calls; the app uses the shared
    ///     instance, the tests one talking to a stubbed server.
    ///   - currency: Where the currency of the server is kept for the amounts.
    ///   - reloadDelay: Wait before reloading the data changed on the server.
    init(
        networkService: CarbureNetworkService = .shared,
        currency: ServerCurrency = .shared,
        reloadDelay: Duration = defaultReloadDelay
    ) {
        self.networkService = networkService
        self.currency = currency
        self.reloadDelay = reloadDelay
        // Taken when the load or the write that received them ends, so in the order of
        // the responses; the task only catches those of a request ending otherwise.
        networkService.observeDataChanges { [reports, weak self] report in
            reports.append(report)
            Task { @MainActor in self?.receivePendingReports() }
        }
    }

    // MARK: - Loading

    /// Load the categories, and the currency of the server with them: they are the first
    /// data loaded, before any amount is shown.
    func loadCategories() async throws {
        lastLoads[.categories] = { [weak self] in try await self?.loadCategories() }
        async let currencyRefresh: Void = refreshCurrency()
        let fetched = try await load(.categories) { try await networkService.fetchCategories() }
        await currencyRefresh
        categories = fetched
        categoryLookup = Dictionary(fetched.map { ($0.id, $0) }) { first, _ in first }
    }

    func loadBudgets(for date: Date) async throws {
        lastLoads[.budgets] = { [weak self] in try await self?.loadBudgets(for: date) }
        let (monthBudgets, canCopy) = try await load(.budgets) {
            let fetched = try await networkService.fetchBudgets(for: date)
            // The server only offers it for a month without any budget
            let hasNone = !fetched.isEmpty && fetched.allSatisfy { $0.budget == 0 }
            return (fetched, hasNone ? await canCopyBudgets(to: date) : false)
        }
        budgets = monthBudgets
        copyableMonth = canCopy ? date : nil
    }

    /// False when the check failed, as on a server without the copy.
    private func canCopyBudgets(to date: Date) async -> Bool {
        do {
            return try await networkService.canCopyBudgets(to: date)
        } catch {
            if !error.isCancellation {
                Logger.data.notice("Copy of the budgets not checked: \(error.localizedDescription)")
            }
            return false
        }
    }

    /// Load the budgets of the sub-categories of `category` into `subBudgets`, with the item
    /// of the transactions put on `category` itself when the server has it.
    func loadSubBudgets(for date: Date, category: Int) async throws {
        lastLoads[.subBudgets] = { [weak self] in try await self?.loadSubBudgets(for: date, category: category) }
        let own = server?.hasOwnTransactions == true
        subBudgets = try await load(.subBudgets) {
            try await networkService.fetchBudgets(for: date, category: category, own: own)
        }
    }

    /// Load the transactions of the month and which of them are recurring.
    func loadTransactions(for date: Date) async throws {
        lastLoads[.transactions] = { [weak self] in try await self?.loadTransactions(for: date) }
        let (monthTransactions, series) = try await load(.transactions) {
            async let series = fetchRecurringSeries(for: date)
            return try await (networkService.fetchTransactions(for: date), series)
        }
        transactions = monthTransactions
        recurringSeries = series
        isPastMonth = Self.monthsBeforeNow(date) > 0
    }

    /// Load the insights of the month and its totals.
    func loadInsights(for date: Date) async throws {
        lastLoads[.insights] = { [weak self] in try await self?.loadInsights(for: date) }
        let (monthInsights, summary) = try await load(.insights) {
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
        lastLoads[.trends] = { [weak self] in try await self?.loadMonthlyTrends(monthCount: monthCount, endingAt: date) }
        let offset = max(0, Self.monthsBeforeNow(date))
        let rows = try await load(.trends) { try await networkService.fetchTrends(months: monthCount, offset: offset) }
        monthlyTrends = rows.compactMap { MonthlyTrend(row: $0) }
    }

    /// Load the last sub-budgets again, if any were loaded.
    func reloadSubBudgets() async throws {
        try await lastLoads[.subBudgets]?()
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

    /// Set the budget of a category for the month of `date`, then reload the budgets it
    /// changes. With the `amount` 0, the budget is the sum of those of the sub-categories, if
    /// any, else there is none. A nil `note` keeps the current one, an empty one removes it.
    func createBudget(categoryId: Int, amount: Double, note: String? = nil, date: Date) async throws {
        try await write("create budget") {
            try await networkService.createBudget(categoryId: categoryId, amount: amount, note: note, date: date)
        }
        try await loadBudgets(for: date)
        if subBudgets.contains(where: { $0.id == categoryId && !$0.isOwn }) {
            try await lastLoads[.subBudgets]?()
        }
    }

    /// Copy the budgets of the previous month to the month of `date`, over those already set
    /// with `overwrite`, then reload the budgets.
    func copyBudgets(to date: Date, overwrite: Bool) async throws {
        try await write("copy budgets") { try await networkService.copyBudgets(to: date, overwrite: overwrite) }
        try await loadBudgets(for: date)
    }

    // MARK: - Changes on the Server

    /// On a return to the foreground: reload the data changed meanwhile on the server
    /// (`GET /changes`), or all of it when the server is older than the change markers.
    func reloadChangedData() async {
        defer { receivePendingReports() }
        do {
            receive(try await networkService.fetchChanges())
            Logger.data.info("Changes checked on the server")
        } catch let error as ServerError where error.statusCode == ServerError.Status.notFound {
            Logger.data.info("No change markers on the server: everything is reloaded")
            await reload(Dataset.allCases)
        } catch {
            if !error.isCancellation {
                Logger.data.notice("Changes not checked: \(error.localizedDescription)")
            }
        }
    }

    /// Take the change markers of a response: the data changed by someone else is reloaded
    /// a moment later, so that the responses of a loading in progress are handled first.
    func receive(_ report: DataChangeReport) {
        let moved = versions.receive(report)
        guard !moved.isEmpty else { return }
        pendingKinds.formUnion(moved)
        let previous = pendingReload
        if isReloadWaiting { previous?.cancel() }
        isReloadWaiting = true
        pendingReload = Task { [weak self, reloadDelay] in
            try? await Task.sleep(for: reloadDelay)
            guard !Task.isCancelled else { return }
            // One reload at a time: the one in progress ends first
            await previous?.value
            guard !Task.isCancelled, let self else { return }
            self.isReloadWaiting = false
            let kinds = self.pendingKinds
            self.pendingKinds = []
            await self.reload(Dataset.affected(by: kinds))
        }
    }

    /// Take the markers of the responses received so far.
    private func receivePendingReports() {
        for report in reports.takeAll() { receive(report) }
    }

    /// Wait for the reload of the data changed on the server, if one is due (tests).
    func waitForPendingReload() async {
        var awaited: Task<Void, Never>?
        while let pending = pendingReload, pending != awaited {
            awaited = pending
            await pending.value
        }
    }

    // MARK: - Session

    /// Forget the data of the ended session, so the next one never shows it.
    func reset() {
        _ = reports.takeAll()
        versions.reset()
        lastLoads = [:]
        pendingReload?.cancel()
        pendingReload = nil
        isReloadWaiting = false
        pendingKinds = []
        // The loads still running belong to the ended session: never apply them
        for dataset in loadNumbers.keys { loadNumbers[dataset, default: 0] += 1 }
        server = nil
        categories = []
        categoryLookup = [:]
        budgets = []
        copyableMonth = nil
        subBudgets = []
        transactions = []
        recurringSeries = []
        isPastMonth = false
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

    /// Run a load, and throw `CancellationError` if its task was cancelled meanwhile or a
    /// newer load of the same data started, so that a superseded answer is never applied.
    private func load<Value>(_ dataset: Dataset, _ request: () async throws -> Value) async throws -> Value {
        let number = loadNumbers[dataset, default: 0] + 1
        loadNumbers[dataset] = number
        defer { receivePendingReports() }
        do {
            let value = try await request()
            try Task.checkCancellation()
            guard loadNumbers[dataset] == number else { throw CancellationError() }
            return value
        } catch {
            if !(error is CancellationError) {
                Logger.data.error("Failed to load the \(dataset.rawValue): \(error.localizedDescription)")
            }
            throw error
        }
    }

    /// Run again the last load of each of `datasets` that was loaded. A failure keeps the
    /// data shown; it is logged by `load`.
    private func reload(_ datasets: [Dataset]) async {
        for dataset in datasets {
            guard let lastLoad = lastLoads[dataset] else { continue }
            Logger.data.info("Reloading the \(dataset.rawValue), changed on the server")
            try? await lastLoad()
        }
    }

    /// Apply the currency of the server (`GET /health`) and keep what it says of itself. A
    /// failed check keeps the saved currency: the amounts still show, in the one of the last answer.
    private func refreshCurrency() async {
        do {
            let health = try await networkService.fetchHealth()
            currency.update(to: health.currency)
            server = health
        } catch where !error.isCancellation {
            Logger.data.notice("Server currency not loaded: \(error.localizedDescription)")
        } catch {}
    }

    /// Recurring series of the month. Only their badge and filter depend on them: a failure,
    /// or a server older than this API, leaves the transactions without them.
    private func fetchRecurringSeries(for date: Date) async -> [RecurringSeries] {
        do {
            return try await networkService.fetchRecurringSeries(for: date)
        } catch {
            if !error.isCancellation {
                Logger.data.notice("Recurring transactions unavailable: \(error.localizedDescription)")
            }
            return []
        }
    }

    /// Run a write; a `403 read_only` refusal turns the app read-only.
    private func write(_ action: String, _ request: () async throws -> Void) async throws {
        defer { receivePendingReports() }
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

// MARK: - Report Queue

/// Change markers handed over by the requests, from any thread.
private final class ReportQueue: @unchecked Sendable {

    private let lock = NSLock()
    /// Guarded by `lock`.
    private var reports: [DataChangeReport] = []

    func append(_ report: DataChangeReport) {
        lock.withLock { reports.append(report) }
    }

    func takeAll() -> [DataChangeReport] {
        lock.withLock {
            defer { reports = [] }
            return reports
        }
    }
}
