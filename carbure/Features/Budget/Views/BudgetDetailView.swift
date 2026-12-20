//
//  BudgetDetailView.swift
//  carbure
//
//  Created by Ludovic Toinel on 05/11/2023.
//

import SwiftUI

struct BudgetDetailView: View {
    // MARK: - Properties

    /// Budget handed over by the presenting list: identifies which budget to show, or the
    /// transactions put on a parent category itself, which have no budget to edit.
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
    /// Month of the last `loadData()`.
    @State private var loadedDate: Date?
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
        static let chevronCollapsedRotation: Double = 180
        static let chevronShadowOpacity: Double = 0.12
        static let chevronShadowRadius: CGFloat = 2
        static let chevronShadowYOffset: CGFloat = 1
        static let buttonHighlightStrongOpacity: Double = 0.4
        static let buttonHighlightSoftOpacity: Double = 0.1
        static let buttonBorderStrongOpacity: Double = 0.5
        static let buttonBorderSoftOpacity: Double = 0.1
        static let buttonBorderWidth: CGFloat = 0.5
        static let buttonShadowOpacity: Double = 0.1
        static let buttonShadowRadius: CGFloat = 4
        static let buttonShadowYOffset: CGFloat = 2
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
        static let openDetailsHint = NSLocalizedString("Tap to view details", comment: "Not pointed hint")
    }

    // MARK: - Computed Properties

    /// Live value for `selectedBudget`, refreshed on every reload.
    /// Falls back to the value we were handed while a reload is in flight.
    private var budget: Budget {
        budgetViewModel.current(selectedBudget) ?? selectedBudget
    }

    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }

    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }

    private var hasSubcategories: Bool {
        guard budget.id != 0, !selectedBudget.isOwn else { return false }
        return categoryViewModel.categories.contains { $0.parent_category == category.id }
    }

    /// Whether the budget can be changed: not by a read-only member, and own transactions have none.
    private var canEdit: Bool {
        !userAccess.isReadOnly && !selectedBudget.isOwn
    }

    // MARK: - Body

    var body: some View {
        ZStack {
            backgroundGradient
            VStack(spacing: 0) {
                headerView
                contentView
            }
        }
        .navigationBarBackButtonHidden(true)
        // Side by side with the list the bar is empty: without it the ⚙ sits at the top right
        .toolbar(showsBackButton ? .automatic : .hidden, for: .navigationBar)
        // Again for each month: the sub-budgets are those of the displayed month
        .task(id: date) {
            await loadData()
        }
    }

    // MARK: - View Components

    /// Tinted with the colour of the category, fading into the grouped background.
    private var backgroundGradient: some View {
        LinearGradient(
            colors: [
                categoryColor.opacity(Layout.backgroundOpacity),
                Color(.systemGroupedBackground)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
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
            if canEdit {
                gearButton
            } else {
                // Keeps the chevron centred without the editor
                Color.clear.frame(width: Layout.buttonContainerSize, height: Layout.buttonContainerSize)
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

    /// Drawn here rather than with `GlassPanel`: it sits on a material, with an untinted
    /// thin border, which the tinted base and border of the panel cannot reproduce.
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
                            Color.white.opacity(Layout.buttonHighlightStrongOpacity),
                            Color.white.opacity(Layout.buttonHighlightSoftOpacity),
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
                            Color.white.opacity(Layout.buttonBorderStrongOpacity),
                            Color.white.opacity(Layout.buttonBorderSoftOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: Layout.buttonBorderWidth
                )

            // Icon
            Image(systemName: systemName)
                .font(.system(size: Layout.buttonSize, weight: .semibold))
                .foregroundColor(.primary)
        }
        .frame(width: Layout.buttonContainerSize, height: Layout.buttonContainerSize)
        .shadow(color: Color.black.opacity(Layout.buttonShadowOpacity), radius: Layout.buttonShadowRadius, x: 0, y: Layout.buttonShadowYOffset)
    }

    // MARK: - Chevron Toggle

    private var toggleChevronBelowGraph: some View {
        Button(action: toggleGraphVisibility) {
            Image(systemName: SystemImage.chevronDownCircleFill)
                .rotationEffect(.degrees(graphExpanded ? 0 : Layout.chevronCollapsedRotation))
                .font(.system(size: Layout.chevronSize))
                .foregroundColor(.gray)
                .shadow(color: Color.black.opacity(Layout.chevronShadowOpacity), radius: Layout.chevronShadowRadius, y: Layout.chevronShadowYOffset)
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
                .shadow(color: Color.black.opacity(Layout.chevronShadowOpacity), radius: Layout.chevronShadowRadius, y: Layout.chevronShadowYOffset)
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
            // All the height it needs, before the list under it
            .layoutPriority(1)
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
        TransactionView(pointedFilter: $pointedFilter, categoryId: budget.id, ownOnly: selectedBudget.isOwn)
            .environmentObject(transactionViewModel)
    }

    private var subBudgetsView: some View {
        ScrollView {
            LazyVStack(spacing: Layout.listSpacing) {
                ForEach(budgetViewModel.sortedSubBudgets(of: selectedBudget.id)) { subBudget in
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
                    .accessibilityHint(Strings.openDetailsHint)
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

    /// Load the sub-budgets listed. The detail of one of them shows those already loaded, and
    /// only loads them again once the month changed.
    private func loadData() async {
        defer { loadedDate = date }
        let parent = category.parent_category
        if hasSubcategories {
            await budgetViewModel.loadSubBudgets(for: date, category: selectedBudget.id)
        } else if let loadedDate, loadedDate != date, selectedBudget.isOwn || parent != 0 {
            await budgetViewModel.loadSubBudgets(for: date, category: selectedBudget.isOwn ? selectedBudget.id : parent)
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
