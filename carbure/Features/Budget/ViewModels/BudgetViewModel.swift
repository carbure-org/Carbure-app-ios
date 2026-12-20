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
        dataManager.$subBudgets
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    // MARK: - Computed Properties

    /// Budgets of the top-level categories for the month.
    var budgets: [Budget] { dataManager.budgets }
    /// Budgets of the sub-categories of the category last passed to `loadSubBudgets(for:category:)`.
    var subBudgets: [Budget] { dataManager.subBudgets }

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

    /// Set the budget of a category for the month of `date`; the month's budgets are
    /// then reloaded.
    /// - Throws: The refusal of the server, to show to the user.
    func createBudget(categoryId: Int, amount: Double, date: Date) async throws {
        try await dataManager.createBudget(categoryId: categoryId, amount: amount, date: date)
    }

    // MARK: - Lookups

    /// The budget of a category, from the month list or the loaded sub-budgets.
    func budget(for categoryId: Int) -> Budget? {
        budgets.first { $0.id == categoryId } ?? subBudgets.first { $0.id == categoryId }
    }

    // MARK: - Formatting

    func formattedBudget(for budget: Budget) -> String { AmountFormatter.currency(budget.budget) }
    func formattedConsumed(for budget: Budget) -> String { AmountFormatter.currency(budget.consummed) }
    func formattedProgress(for budget: Budget) -> String { AmountFormatter.percent(budget.progress) }

    /// Colour of the consumption of a budget: red once exceeded, orange near its limit,
    /// else `healthy`. Without a budget there is nothing to judge: `healthy` too.
    static func progressColor(for budget: Budget, healthy: Color) -> Color {
        if budget.isExceeded {
            return .red
        } else if budget.isWarning {
            return .orange
        }
        return healthy
    }

    /// Colour of the consumption of a budget, green while within its limit.
    func progressColor(for budget: Budget) -> Color {
        guard budget.budget > 0 else { return categoryColor(for: budget) }
        return Self.progressColor(for: budget, healthy: .green)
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
