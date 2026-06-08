//
//  BudgetListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI

struct BudgetListView: View {
    // MARK: - Environment
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Binding var pointedFilter: Bool
    @Binding var date: Date

    // MARK: - Constants

    private enum Layout {
        static let listSpacing: CGFloat = 10
        static let listPadding: CGFloat = 12
    }

    private enum Strings {
        static let emptyState = NSLocalizedString("Select a budget line", comment: "Empty state")
    }

    // MARK: - Computed Properties

    /// All budgets for the month, including the "hors budget" category.
    /// Budgets with no allocated amount are pushed to the bottom of the list.
    private var sortedBudgets: [Budget] {
        budgetViewModel.budgets
            .sorted { lhs, rhs in
                if lhs.budget == 0 && rhs.budget != 0 {
                    return false
                }
                if lhs.budget != 0 && rhs.budget == 0 {
                    return true
                }
                return lhs.budget > rhs.budget
            }
    }

    // MARK: - Body

    var body: some View {
        NavigationSplitView {
            budgetList
                .background(Color(.systemGroupedBackground))
                .task {
                    await loadData()
                }
        } detail: {
            emptyStateView
                .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    // MARK: - View Components

    private var budgetList: some View {
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                ForEach(sortedBudgets) { budget in
                    NavigationLink {
                        BudgetDetailView(budget: .constant(budget), pointedFilter: $pointedFilter, date: $date)
                            .environmentObject(budgetViewModel)
                            .environmentObject(categoryViewModel)
                    } label: {
                        BudgetRowView(budget: budget)
                            .environmentObject(categoryViewModel)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, Layout.listPadding)
            .padding(.top, Layout.listSpacing)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "chart.pie")
                .font(.system(size: 50))
                .foregroundColor(.secondary)
            Text(Strings.emptyState)
                .font(.headline)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel(Strings.emptyState)
    }

    // MARK: - Actions

    private func loadData() async {
        await categoryViewModel.loadCategories()
        await budgetViewModel.loadBudgets(for: date)
    }
}

// MARK: - Preview

#Preview {
    BudgetListView(pointedFilter: .constant(false), date: .constant(Date()))
        .environmentObject(BudgetViewModel())
        .environmentObject(CategoryViewModel())
}
