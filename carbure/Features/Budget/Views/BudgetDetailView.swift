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
    @Binding var transactions: [Transaction]
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    
    @StateObject private var budgetViewModel = BudgetViewModel()
    @StateObject private var transactionViewModel = TransactionViewModel()
    @StateObject private var categoryViewModel = CategoryViewModel()
    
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
        static let backLabel = "Back"
        static let backHint = "Returns to previous screen"
        static let editLabel = "Edit budget"
        static func editHint(_ categoryName: String) -> String {
            "Opens the budget editor for \(categoryName)"
        }
        static let hideGraphLabel = "Hide budget graph"
        static let showGraphLabel = "Show budget graph"
        static let hideGraphHint = "Collapses the budget chart to show more transactions"
        static let showGraphHint = "Expands the budget chart"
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
        categoryViewModel.categories.contains { $0.parent_category == category.id }
    }
    
    private var subBudgets: [Budget] {
        budgetViewModel.budgets.filter { subBudget in
            categoryViewModel.categories.contains { cat in
                cat.id == subBudget.id && cat.parent_category == category.id
            }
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
            Image(systemName: "chevron.left")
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
            Image(systemName: "gearshape")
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
            Image(systemName: "chevron.down.circle.fill")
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
            Image(systemName: "chevron.up.circle.fill")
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
        TransactionView(
            transactions: $transactions,
            pointedFilter: $pointedFilter,
            categoryId: budget.id
        )
    }
    
    private var subBudgetsView: some View {
        BudgetListView(
            budgets: Binding(
                get: { subBudgets },
                set: { _ in }  // Read-only, changes handled by budgetViewModel
            ),
            transactions: $transactions,
            pointedFilter: $pointedFilter,
            date: $date
        )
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
        
        // Load budgets if category has subcategories
        if hasSubcategories {
            await budgetViewModel.loadBudgets(for: date, category: category.id)
        }
    }
}

// MARK: - Preview

#Preview("Default State") {
    @Previewable @State var budget = Budget(
        id: 1,
        name: "Groceries",
        budget: 500,
        consummed: 350,
        progress: 0.7
    )
    @Previewable @State var transactions = [
        Transaction(
            id: 1,
            date: "2025-11-14",
            rdate: "2025-11-14",
            type: 0,
            label: "Supermarket",
            category: 1,
            amount: -50.0,
            card: "Visa",
            pointed: 0
        )
    ]
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    
    BudgetDetailView(
        budget: $budget,
        transactions: $transactions,
        pointedFilter: $pointedFilter,
        date: $date
    )
}

#Preview("Exceeded Budget") {
    @Previewable @State var budget = Budget(
        id: 2,
        name: "Entertainment",
        budget: 200,
        consummed: 250,
        progress: 1.25
    )
    @Previewable @State var transactions: [Transaction] = []
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    
    BudgetDetailView(
        budget: $budget,
        transactions: $transactions,
        pointedFilter: $pointedFilter,
        date: $date
    )
}
