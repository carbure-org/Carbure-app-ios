//
//  BudgetListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct BudgetListView: View {
    // MARK: - Environment
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    
    // MARK: - Constants
    
    private enum Strings {
        static let emptyState = NSLocalizedString("Select a budget line", comment: "Empty state shown when there are no budget lines")
    }
    
    // MARK: - Computed Properties

    /// Budgets filtered to DEBIT type, sorted by budget amount descending.
    /// Budgets without a defined amount (budget = 0) are placed at the bottom.
    private var debitBudgets: [Budget] {
        budgetViewModel.budgets
            .filter { categoryViewModel.category(for: $0.id).type == "DEBIT" }
            .sorted { lhs, rhs in
                // Budgets with amount 0 go to the bottom
                if lhs.budget == 0 && rhs.budget != 0 {
                    return false
                }
                if lhs.budget != 0 && rhs.budget == 0 {
                    return true
                }
                // Both have budget defined (or both are 0): sort by budget descending
                return lhs.budget > rhs.budget
            }
    }
    
    // MARK: - Body
    
    var body: some View {
        NavigationSplitView {
            budgetList
                .task {
                    await loadData()
                }
        } detail: {
            emptyStateView
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .listStyle(.plain)
    }
    
    // MARK: - View Components
    
    private var budgetList: some View {
        List(debitBudgets) { budget in
            NavigationLink {
                BudgetDetailView(budget: .constant(budget), pointedFilter: $pointedFilter, date: $date)
                    .environmentObject(budgetViewModel)
                    .environmentObject(categoryViewModel)
            } label: {
                BudgetRowView(budget: budget)
            }
        }
    }
    
    private var emptyStateView: some View {
        Text(Strings.emptyState)
            .foregroundColor(.secondary)
            .accessibilityLabel(Strings.emptyState)
    }
    
    // MARK: - Actions
    
    private func loadData() async {
        await categoryViewModel.loadCategories()
        await budgetViewModel.loadBudgets(for: date)
    }
}

// MARK: - Preview
