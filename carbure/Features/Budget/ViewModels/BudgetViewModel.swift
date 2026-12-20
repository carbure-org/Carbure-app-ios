//
//  BudgetViewModel.swift
//  carbure
//
//  Created by Ludovic Toinel on 30/10/2023.
//

import SwiftUI
import Combine

// MARK: - Budget ViewModel

/// Budgets of the month for the budget screens: their loading, editing and colours.
@MainActor
final class BudgetViewModel: ObservableObject {

    // MARK: - Published Properties

    @Published private(set) var isLoading = false
    /// Error of the last load.
    @Published private(set) var error: Error?

    // MARK: - Properties

    private let dataManager: CarbureDataManager
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Initialization

    /// - Parameter dataManager: The shared data in the app, another one in the tests.
    init(dataManager: CarbureDataManager = .shared) {
        self.dataManager = dataManager
        // The budgets live in the data manager: relay their changes to the views.
        dataManager.$budgets
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        dataManager.$copyableMonth
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
        dataManager.$subBudgets
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Computed Properties

    /// Budgets of the top-level categories for the month.
    var budgets: [Budget] { dataManager.budgets }
    /// Budgets of the sub-categories of the category last passed to `loadSubBudgets(for:category:)`.
    var subBudgets: [Budget] { dataManager.subBudgets }

    /// Whether the server has the note of the budgets, which the editor then offers.
    var hasNotes: Bool { dataManager.server?.hasBudgetNotes == true }

    /// Whether the budgets of the previous month can be copied to the month of `date`.
    func canCopyPreviousMonth(to date: Date) -> Bool {
        guard let month = dataManager.copyableMonth else { return false }
        return Calendar.gregorian.isDate(month, equalTo: date, toGranularity: .month)
    }

    // MARK: - Loading

    func loadBudgets(for date: Date) async {
        await load { try await self.dataManager.loadBudgets(for: date) }
    }

    /// Load the budgets of the sub-categories of `category` into `subBudgets`,
    /// leaving the month list in `budgets` untouched.
    func loadSubBudgets(for date: Date, category: Int) async {
        await load { try await self.dataManager.loadSubBudgets(for: date, category: category) }
    }

    /// Load the last sub-budgets again, those of the open budget, if any were loaded.
    func reloadSubBudgets() async {
        await load { try await self.dataManager.reloadSubBudgets() }
    }

    // MARK: - Actions

    /// Set the budget of a category for the month of `date`, 0 for none of its own; the
    /// month's budgets are then reloaded. A nil `note` keeps the current one.
    /// - Throws: The refusal of the server, to show to the user.
    func createBudget(categoryId: Int, amount: Double, note: String? = nil, date: Date) async throws {
        try await dataManager.createBudget(categoryId: categoryId, amount: amount, note: note, date: date)
    }

    /// Copy the budgets of the previous month to the month of `date`, over those already set
    /// with `overwrite`.
    /// - Throws: The refusal of the server, to show to the user.
    func copyPreviousMonth(to date: Date, overwrite: Bool) async throws {
        try await dataManager.copyBudgets(to: date, overwrite: overwrite)
    }

    // MARK: - Lookups

    /// The budget of a category, from the month list or the loaded sub-budgets.
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId } ?? subBudgets.first { $0.id == categoryId && !$0.isOwn }
    }

    /// The up-to-date value of `budget`, nil while it is not loaded.
    func current(_ budget: Budget) -> Budget? {
        guard budget.isOwn else { return self.budget(for: budget.id) }
        // The server sends no item when nothing was spent on the parent itself
        return subBudgets.first { $0.id == budget.id && $0.isOwn } ?? .emptyOwn(of: budget)
    }

    /// Sub-budgets of the category `parentId` and its own transactions, largest budget first
    /// and those without a budget last.
    func sortedSubBudgets(of parentId: Int) -> [Budget] {
        subBudgets
            .filter { $0.isOwn ? $0.id == parentId : dataManager.category(for: $0.id).parent_category == parentId }
            .sorted { lhs, rhs in
                if lhs.budget == 0 && rhs.budget != 0 { return false }
                if lhs.budget != 0 && rhs.budget == 0 { return true }
                return lhs.budget > rhs.budget
            }
    }

    // MARK: - Formatting

    /// Name of the budget: the one of its category, with a mention for the transactions put
    /// on a parent category itself.
    static func displayedName(of budget: Budget, category: Category) -> String {
        guard budget.isOwn else { return category.name }
        return String(format: NSLocalizedString("%@ (no sub-category)", comment: "Transactions put on a parent category itself"), category.name)
    }

    func formattedBudget(for budget: Budget) -> String { Self.displayedAmount(of: budget) { AmountFormatter.currency($0) } }
    func formattedConsumed(for budget: Budget) -> String { AmountFormatter.signedCurrency(budget.signedConsumed) }
    func formattedProgress(for budget: Budget) -> String { AmountFormatter.percent(budget.progress) }

    /// The amount of the budget in `format`, marked as the sum of those of the
    /// sub-categories when it is one.
    static func displayedAmount(of budget: Budget, _ format: (Double) -> String) -> String {
        budget.isSumOfChildren ? "Σ \(format(budget.budget))" : format(budget.budget)
    }

    /// Colour of the progress bar of the row and of the ring of the detail: green within the
    /// budget, orange for a small overrun, red beyond; `categoryColor` without a budget.
    static func progressColor(for budget: Budget, categoryColor: Color) -> Color {
        switch budget.status {
        case .within: return .green
        case .slightlyOver: return .orange
        case .over: return .red
        case nil: return categoryColor
        }
    }

    /// `progressColor` for the texts: darker shades on a light background, to stay readable
    /// (WCAG AA).
    static func amountColor(for budget: Budget, categoryColor: Color) -> Color {
        switch budget.status {
        case .within: return Color(uiColor: .readableGreen)
        case .slightlyOver: return Color(uiColor: .readableOrange)
        case .over: return Color(uiColor: .readableRed)
        case nil: return categoryColor
        }
    }

    func categoryColor(for budget: Budget) -> Color {
        let category = dataManager.category(for: budget.id)
        let colorName = category.isRoot ? category.color : dataManager.category(for: category.parent_category).color
        return Color(uiColor: UIColor.getCustomColor(color: colorName))
    }

    // MARK: - Private Methods

    private func load(_ request: () async throws -> Void) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await request()
            error = nil
        } catch where !error.isCancellation {
            self.error = error
        } catch {}
    }
}
