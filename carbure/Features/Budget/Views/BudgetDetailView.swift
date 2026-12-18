//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI

struct BudgetDetailView: View {
    // MARK: - Properties

    /// Budget handed over by the presenting list: identifies which budget to show.
    let selectedBudget: Budget
    @Binding var pointedFilter: Bool
    @Binding var date: Date
    /// Hidden at the root of the iPad split view's detail column, where `dismiss`
    /// has nothing to pop.
    var showsBackButton: Bool = true

    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var transactionViewModel: TransactionViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel

    @State private var showPopup = false
    @State private var graphExpanded = true
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var userAccess = UserAccess.shared

    // MARK: - Constants

    private enum Layout {
        static let buttonSize: CGFloat = 18
        static let buttonContainerSize: CGFloat = 36
        static let buttonCornerRadius: CGFloat = 12
        static let backgroundOpacity: Double = 0.15
        static let chevronSize: CGFloat = 20
        static let chevronSpacingTop: CGFloat = 8
        static let headerPadding: CGFloat = 12
        static let listSpacing: CGFloat = 10
        static let listPadding: CGFloat = 12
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

    /// Live value for `selectedBudget`, refreshed on every reload.
    /// Falls back to the value we were handed while a reload is in flight.
    private var budget: Budget {
        budgetViewModel.budget(for: selectedBudget.id) ?? selectedBudget
    }

    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }

    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }

    private var hasSubcategories: Bool {
        guard budget.id != 0 else { return false }
        return categoryViewModel.categories.contains { $0.parent_category == category.id }
    }

    private var subBudgets: [Budget] {
        budgetViewModel.subBudgets.filter { sub in
            categoryViewModel.category(for: sub.id).parent_category == selectedBudget.id
        }
    }

    private var sortedSubBudgets: [Budget] {
        subBudgets.sorted { lhs, rhs in
            if lhs.budget == 0 && rhs.budget != 0 { return false }
            if lhs.budget != 0 && rhs.budget == 0 { return true }
            return lhs.budget > rhs.budget
        }
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    categoryColor.opacity(Layout.backgroundOpacity),
                    Color(.systemGroupedBackground)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                headerView
                contentView
            }
        }
        .navigationBarBackButtonHidden(true)
        // Again for each month: the sub-budgets are those of the displayed month
        .task(id: date) {
            await loadData()
        }
    }

    // MARK: - Header View

    private var headerView: some View {
        HStack(alignment: .center) {
            if showsBackButton {
                backButton
            } else {
                // Keeps its room so the chevron stays centered.
                backButton.hidden()
            }
            Spacer()
            if !graphExpanded {
                toggleChevronInline
            }
            Spacer()
            if userAccess.isReadOnly {
                // Keeps the chevron centred without the editor of a read-only member
                Color.clear.frame(width: Layout.buttonContainerSize, height: Layout.buttonContainerSize)
            } else {
                gearButton
            }
        }
        .padding(Layout.headerPadding)
        .onChange(of: userAccess.isReadOnly) { _, readOnly in
            if readOnly { showPopup = false }
        }
    }

    private var backButton: some View {
        Button(action: { dismiss() }) {
            glassIconButton(systemName: SystemImage.chevronLeft)
        }
        .accessibilityLabel(Strings.backLabel)
        .accessibilityHint(Strings.backHint)
        .accessibilityAddTraits(.isButton)
    }

    private var gearButton: some View {
        Button(action: { withAnimation(.easeInOut) { showPopup.toggle() } }) {
            glassIconButton(systemName: SystemImage.gear)
        }
        .accessibilityLabel(Strings.editLabel)
        .accessibilityHint(Strings.editHint(category.name))
        .accessibilityAddTraits(.isButton)
    }

    private func glassIconButton(systemName: String) -> some View {
        ZStack {
            // Glass background
            RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                .fill(.ultraThinMaterial)

            // Glass highlight
            RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.4),
                            Color.white.opacity(0.1),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            // Glass border
            RoundedRectangle(cornerRadius: Layout.buttonCornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.5),
                            Color.white.opacity(0.1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
                )

            // Icon
            Image(systemName: systemName)
                .font(.system(size: Layout.buttonSize, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: Layout.buttonContainerSize, height: Layout.buttonContainerSize)
        .shadow(color: Color.black.opacity(0.1), radius: 4, x: 0, y: 2)
    }

    // MARK: - Chevron Toggle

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

    // MARK: - Content View

    private var contentView: some View {
        VStack(spacing: 0) {
            budgetContentView

            if hasSubcategories {
                subBudgetsView
            } else {
                transactionView
            }
        }
    }

    @ViewBuilder
    private var budgetContentView: some View {
        if showPopup {
            BudgetEditView(
                showPopup: $showPopup,
                budget: budget,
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
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                ForEach(sortedSubBudgets) { subBudget in
                    NavigationLink {
                        BudgetDetailView(
                            selectedBudget: subBudget,
                            pointedFilter: $pointedFilter,
                            date: $date
                        )
                        .environmentObject(budgetViewModel)
                        .environmentObject(categoryViewModel)
                    } label: {
                        BudgetRowView(budget: subBudget)
                            .environmentObject(categoryViewModel)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, Layout.listPadding)
            .padding(.top, Layout.listSpacing)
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
        if hasSubcategories {
            await budgetViewModel.loadSubBudgets(for: date, category: selectedBudget.id)
        }
    }
}

// MARK: - Preview

#Preview("Default State") {
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    let budget = Budget(id: 1, name: "Groceries", budget: 500, consummed: 350, progress: 70)
    BudgetDetailView(selectedBudget: budget, pointedFilter: $pointedFilter, date: $date)
        .environmentObject(BudgetViewModel())
        .environmentObject(TransactionViewModel())
        .environmentObject(CategoryViewModel())
}

#Preview("Exceeded Budget") {
    @Previewable @State var pointedFilter = false
    @Previewable @State var date = Date()
    let budget = Budget(id: 2, name: "Entertainment", budget: 200, consummed: 250, progress: 125)
    BudgetDetailView(selectedBudget: budget, pointedFilter: $pointedFilter, date: $date)
        .environmentObject(BudgetViewModel())
        .environmentObject(TransactionViewModel())
        .environmentObject(CategoryViewModel())
}
