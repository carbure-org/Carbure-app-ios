//
//  BudgetListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct BudgetListView: View {
    
    // MARK: - Properties
    
    @Binding var budgets: [Budget]
    @Binding var transactions: [Transaction]
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    
    // MARK: - Constants
    
    private enum Strings {
        static let emptyState = "Select a budget line"
    }
    
    // MARK: - Computed Properties
    
    private var debitBudgets: [Budget] {
        budgets.filter { budget in
            let category = categoryViewModel.category(for: budget.id)
            return category.type == "DEBIT"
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
                BudgetDetailView(
                    budget: Binding(
                        get: { budget },
                        set: { newValue in
                            if let index = budgets.firstIndex(where: { $0.id == budget.id }) {
                                budgets[index] = newValue
                            }
                        }
                    ),
                    transactions: $transactions,
                    pointedFilter: $pointedFilter,
                    date: $date
                )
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
    }
}

// MARK: - Preview

#Preview("With Budgets") {
    @Previewable @State var budgets = [
        Budget(id: 1, name: "Groceries", budget: 500, consummed: 350, progress: 0.70),
        Budget(id: 2, name: "Transport", budget: 200, consummed: 180, progress: 0.90),
        Budget(id: 3, name: "Entertainment", budget: 150, consummed: 200, progress: 1.33)
    ]
    @Previewable @State var transactions: [Transaction] = []
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    
    BudgetListView(
        budgets: $budgets,
        transactions: $transactions,
        pointedFilter: $pointedFilter,
        date: $date
    )
}

#Preview("Empty State") {
    @Previewable @State var budgets: [Budget] = []
    @Previewable @State var transactions: [Transaction] = []
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    
    BudgetListView(
        budgets: $budgets,
        transactions: $transactions,
        pointedFilter: $pointedFilter,
        date: $date
    )
}
