//
//  BudgetListView.swift
//  carbure
//
//  Created by Ludovic Toinel on 28/10/2023.
//

import SwiftUI

struct BudgetListView: View {
    // MARK: - Environment
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    /// Budget line shown next to the list on iPad (regular width only).
    @Binding var selectedBudgetId: Int?
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @ObservedObject private var userAccess = UserAccess.shared

    // MARK: - Constants

    private enum Layout {
        static let listSpacing: CGFloat = 10
        static let emptyIconSize: CGFloat = 50
        static let emptySpacing: CGFloat = 16
        static let listPadding: CGFloat = 12
        static let rowCornerRadius: CGFloat = 14
    }

    private enum Strings {
        static let emptyState = NSLocalizedString("Select a budget line", comment: "Empty state")
        static let openDetailsHint = NSLocalizedString("Tap to view details", comment: "Not pointed hint")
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

    private var isSideBySide: Bool {
        horizontalSizeClass == .regular
    }

    /// `nil` once the selected line is gone, e.g. after changing month.
    private var selectedBudget: Budget? {
        budgetViewModel.budgets.first { $0.id == selectedBudgetId }
    }

    // MARK: - Body

    /// A stack rather than a split view on iPhone: a collapsed split view made a
    /// sub-category's back button close the whole column, skipping the parent budget;
    /// a stack pops one level at a time.
    var body: some View {
        if isSideBySide {
            NavigationSplitView {
                budgetListContent
            } detail: {
                detailColumn
            }
        } else {
            NavigationStack {
                budgetListContent
            }
        }
    }

    // MARK: - View Components

    private var budgetListContent: some View {
        budgetList
            .background(Color(.systemGroupedBackground))
    }

    private var budgetList: some View {
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                if budgetViewModel.canCopyPreviousMonth(to: date) && !userAccess.isReadOnly {
                    BudgetCopyButton(date: date)
                }
                ForEach(sortedBudgets) { budget in
                    budgetRow(for: budget)
                }
            }
            .padding(.horizontal, Layout.listPadding)
            .padding(.top, Layout.listSpacing)
        }
    }

    /// iPad: rows select the line shown in the detail column. iPhone: rows push it.
    @ViewBuilder private func budgetRow(for budget: Budget) -> some View {
        if isSideBySide {
            Button { selectedBudgetId = budget.id } label: {
                BudgetRowView(budget: budget)
                    .environmentObject(categoryViewModel)
                    .selectionHighlight(selectedBudgetId == budget.id, cornerRadius: Layout.rowCornerRadius)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityHint(Strings.openDetailsHint)
        } else {
            NavigationLink {
                budgetDetail(for: budget)
            } label: {
                BudgetRowView(budget: budget)
                    .environmentObject(categoryViewModel)
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityHint(Strings.openDetailsHint)
        }
    }

    @ViewBuilder private var detailColumn: some View {
        if let budget = selectedBudget {
            // Own stack so sub-categories push inside the detail column and their back
            // button returns here; the identity resets it when another line is selected.
            NavigationStack {
                budgetDetail(for: budget)
            }
            .id(budget.id)
        } else {
            emptyStateView
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func budgetDetail(for budget: Budget) -> some View {
        // Side by side with the list there is nothing to go back to.
        BudgetDetailView(
            selectedBudget: budget,
            pointedFilter: $pointedFilter,
            date: $date,
            showsBackButton: !isSideBySide
        )
        .environmentObject(budgetViewModel)
        .environmentObject(categoryViewModel)
    }

    private var emptyStateView: some View {
        VStack(spacing: Layout.emptySpacing) {
            Image(systemName: "chart.pie")
                .font(.system(size: Layout.emptyIconSize))
                .foregroundColor(.secondary)
            Text(Strings.emptyState)
                .font(Typography.headline)
                .foregroundColor(.secondary)
        }
        .accessibilityLabel(Strings.emptyState)
    }
}

// MARK: - Preview

#Preview {
    BudgetListView(pointedFilter: .constant(false), date: .constant(Date()), selectedBudgetId: .constant(nil))
        .environmentObject(BudgetViewModel())
        .environmentObject(CategoryViewModel())
}
