//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

struct BudgetDetailView: View {
    // MARK: - Properties
    
    @Binding var budget: Budget
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    
    @State private var showPopup = false
    @State private var graphExpanded = true
    @Environment(\.dismiss) private var dismiss
    
    // MARK: - Constants
    
    private enum Layout {
        static let buttonSize: CGFloat = 20
        static let buttonPadding: CGFloat = 10
        static let backgroundOpacity: Double = 0.2
        static let chevronSize: CGFloat = 20
        static let chevronSpacingTop: CGFloat = 6
        static let headerPadding: CGFloat = 12
        static let iconPadding: CGFloat = 8
        static let iconShadowRadius: CGFloat = 3
        static let iconShadowYOffset: CGFloat = 1
        static let chevronSpringResponse: CGFloat = 0.35
        static let chevronSpringDamping: CGFloat = 0.85
    }
    
    private enum Strings {
        static let backLabel = NSLocalizedString("Back", comment: "Back button label")
        static let backHint = NSLocalizedString("Returns to previous screen", comment: "Back button accessibility hint")
        static let editLabel = NSLocalizedString("Edit budget", comment: "Edit button label")
        static func editHint(_ categoryName: String) -> String {
            String(format: NSLocalizedString("Budget editor for %@", comment: "Hint for opening budget editor for a category"), categoryName)
        }
        static let hideGraphLabel = NSLocalizedString("Hide budget graph", comment: "Hide graph accessibility label")
        static let showGraphLabel = NSLocalizedString("Show budget graph", comment: "Show graph accessibility label")
        static let hideGraphHint = NSLocalizedString("Collapses the budget chart to show more transactions", comment: "Hint when hiding budget chart")
        static let showGraphHint = NSLocalizedString("Expands the budget chart", comment: "Hint when showing budget chart")
    }
    
    // MARK: - Computed Properties
    
    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }
    
    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }
    
    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [.white, categoryColor],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    private var hasSubcategories: Bool {
        // Budget id=0 is for uncategorized transactions, it has no subcategories
        guard budget.id != 0 else { return false }
        return categoryViewModel.categories.contains { $0.parent_category == category.id }
    }
    
    private var subBudgets: [Budget] {
        budgetViewModel.budgets.filter { sub in
            categoryViewModel.category(for: sub.id).parent_category == budget.id
        }
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack(spacing: 0) {
            headerView
            contentView
        }
        .navigationBarBackButtonHidden(true)
        .task {
            await loadData()
        }
    }
    
    // MARK: - View Components - Header
    
    private var headerView: some View {
        HStack(alignment: .center) {
            backButton
            Spacer()
            if !graphExpanded {
                toggleChevronInline
            }
            Spacer()
            gearButton
        }
        .padding(Layout.headerPadding)
    }
    
    private var backButton: some View {
        Button(action: { dismiss() }) {
            Image(systemName: SystemImage.chevronLeft)
                .font(.system(size: Layout.buttonSize, weight: .semibold))
                .foregroundColor(.primary)
                .padding(Layout.iconPadding)
                .background(Circle().fill(Color.white))
                .shadow(
                    color: Color.black.opacity(0.15),
                    radius: Layout.iconShadowRadius,
                    y: Layout.iconShadowYOffset
                )
                .contentShape(Circle())
        }
        .accessibilityLabel(Strings.backLabel)
        .accessibilityHint(Strings.backHint)
        .accessibilityAddTraits(.isButton)
    }
    
    private var gearButton: some View {
        Button(action: { withAnimation(.easeInOut) { showPopup.toggle() } }) {
            Image(systemName: SystemImage.gear)
                .font(.system(size: Layout.buttonSize))
                .foregroundColor(.primary)
                .padding(Layout.iconPadding)
                .background(Circle().fill(Color.white))
                .shadow(
                    color: Color.black.opacity(0.15),
                    radius: Layout.iconShadowRadius,
                    y: Layout.iconShadowYOffset
                )
                .contentShape(Circle())
        }
        .accessibilityLabel(Strings.editLabel)
        .accessibilityHint(Strings.editHint(category.name))
        .accessibilityAddTraits(.isButton)
    }
    
    // MARK: - View Components - Chevron Toggle
    
    private var toggleChevronBelowGraph: some View {
        Button(action: toggleGraphVisibility) {
            Image(systemName: SystemImage.chevronDownCircleFill)
                .rotationEffect(.degrees(graphExpanded ? 0 : 180))
                .font(.system(size: Layout.chevronSize))
                .foregroundColor(.gray)
                .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .padding(.top, Layout.chevronSpacingTop)
        .accessibilityLabel(graphExpanded ? Strings.hideGraphLabel : Strings.showGraphLabel)
        .accessibilityHint(graphExpanded ? Strings.hideGraphHint : Strings.showGraphHint)
    }
    
    private var toggleChevronInline: some View {
        Button(action: toggleGraphVisibility) {
            Image(systemName: SystemImage.chevronUpCircleFill)
                .font(.system(size: Layout.chevronSize))
                .foregroundColor(.gray)
                .shadow(color: Color.black.opacity(0.12), radius: 2, y: 1)
                .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Strings.showGraphLabel)
        .accessibilityHint(Strings.showGraphHint)
    }
    
    // MARK: - View Components - Content
    
    private var contentView: some View {
        ZStack {
            backgroundGradient
                .opacity(Layout.backgroundOpacity)

            VStack(spacing: 0) {
                budgetContentView
                
                if hasSubcategories {
                    subBudgetsView
                } else {
                    transactionView
                }
            }
        }
    }
    
    @ViewBuilder
    private var budgetContentView: some View {
        if showPopup {
            BudgetEditView(
                showPopup: $showPopup,
                budget: $budget,
                date: $date
            )
            .transition(.opacity.combined(with: .scale))
        } else {
            if graphExpanded {
                VStack(spacing: 0) {
                    BudgetGraphView(budget: budget)
                        .transition(.opacity.combined(with: .slide))
                    toggleChevronBelowGraph
                }
                .animation(.easeInOut, value: graphExpanded)
            }
        }
    }
    
    private var transactionView: some View {
        TransactionView(pointedFilter: $pointedFilter, categoryId: budget.id)
            .environmentObject(transactionViewModel)
    }
    
    private var subBudgetsView: some View {
        List(sortedSubBudgets) { subBudget in
            NavigationLink {
                BudgetDetailView(
                    budget: .constant(subBudget),
                    pointedFilter: $pointedFilter,
                    date: $date
                )
            } label: {
                BudgetRowView(budget: subBudget)
            }
        }
        .listStyle(.plain)
    }

    /// Sub-budgets sorted by amount descending, undefined budgets at bottom.
    private var sortedSubBudgets: [Budget] {
        subBudgets.sorted { lhs, rhs in
            if lhs.budget == 0 && rhs.budget != 0 { return false }
            if lhs.budget != 0 && rhs.budget == 0 { return true }
            return lhs.budget > rhs.budget
        }
    }
    
    // MARK: - Actions
    
    private func toggleGraphVisibility() {
        withAnimation(
            .spring(
                response: Layout.chevronSpringResponse,
                dampingFraction: Layout.chevronSpringDamping
            )
        ) {
            graphExpanded.toggle()
        }
    }
    
    private func loadData() async {
        await categoryViewModel.loadCategories()

        // Load sub-budgets if this category has subcategories
        if hasSubcategories {
            await budgetViewModel.loadBudgets(for: date, category: budget.id)
        }
    }
}

// MARK: - Preview

#Preview("Default State") {
    @Previewable @State var budget = Budget(id: 1, name: "Groceries", budget: 500, consummed: 350, progress: 0.7)
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    BudgetDetailView(budget: $budget, pointedFilter: $pointedFilter, date: $date)
        .environmentObject(BudgetViewModel())
        .environmentObject(TransactionViewModel())
        .environmentObject(CategoryViewModel())
}

#Preview("Exceeded Budget") {
    @Previewable @State var budget = Budget(id: 2, name: "Entertainment", budget: 200, consummed: 250, progress: 1.25)
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    BudgetDetailView(budget: $budget, pointedFilter: $pointedFilter, date: $date)
        .environmentObject(BudgetViewModel())
        .environmentObject(TransactionViewModel())
        .environmentObject(CategoryViewModel())
}
