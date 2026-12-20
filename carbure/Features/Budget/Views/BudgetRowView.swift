//
//  BudgetRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 04/11/2023.
//

import SwiftUI

/// Row of a budget in the budget list, on a glass background.
struct BudgetRowView: View {
    // MARK: - Properties
    let budget: Budget
    @EnvironmentObject private var categoryViewModel: CategoryViewModel

    // MARK: - Constants

    private enum Layout {
        static let cardPadding: CGFloat = 14
        static let cardCornerRadius: CGFloat = 14
        static let iconSize: CGFloat = 18
        static let iconContainerSize: CGFloat = 36
        static let iconCornerRadius: CGFloat = 10
        static let progressHeight: CGFloat = 8
        static let progressCornerRadius: CGFloat = 4
        static let spacing: CGFloat = 12
        static let contentSpacing: CGFloat = 6
        static let progressSpacing: CGFloat = 4
        static let progressTrackOpacity: Double = 0.2
        static let progressTopOpacity: Double = 0.9
        static let progressBottomOpacity: Double = 0.7
        static let progressShineStrongOpacity: Double = 0.4
        static let progressShineSoftOpacity: Double = 0.1
        static let backgroundTopOpacity: Double = 0.9
        static let backgroundBottomOpacity: Double = 0.7
        static let highlightStrongOpacity: Double = 0.3
        static let highlightSoftOpacity: Double = 0.05
        static let borderStrongOpacity: Double = 0.5
        static let borderSoftOpacity: Double = 0.1
        static let borderTintOpacity: Double = 0.2
        static let borderWidth: CGFloat = 0.5
        static let shadowOpacity: Double = 0.1
        static let shadowRadius: CGFloat = 4
        static let shadowYOffset: CGFloat = 2
    }

    private enum Strings {
        static let sumOfChildren = NSLocalizedString("Sum of the budgets of the sub-categories", comment: "Budget computed from its sub-categories, read by VoiceOver")
        static func labelWithAmount(_ name: String, _ amount: String) -> String {
            let format = NSLocalizedString("BUDGET_LABEL_WITH_AMOUNT", comment: "Format: name : amount€")
            return String(format: format, name, amount)
        }
        static func accessibilityWithBudget(
            _ name: String,
            _ consumed: String,
            _ budget: String,
            _ progress: String
        ) -> String {
            let format = NSLocalizedString("BUDGET_ACCESSIBILITY_WITH_BUDGET", comment: "Accessibility format")
            return String(format: format, name, consumed, budget, progress)
        }
        static func accessibilityWithoutBudget(_ name: String, _ consumed: String) -> String {
            let format = NSLocalizedString("BUDGET_ACCESSIBILITY_WITHOUT_BUDGET", comment: "Accessibility format")
            return String(format: format, name, consumed)
        }
    }

    // MARK: - Computed Properties

    private var category: Category {
        categoryViewModel.category(for: budget.id)
    }

    private var name: String {
        BudgetViewModel.displayedName(of: budget, category: category)
    }

    private var categoryColor: Color {
        categoryViewModel.swiftUIColor(for: category)
    }

    private var categoryIcon: String {
        category.displayIcon
    }

    private var hasBudget: Bool {
        budget.budget != 0
    }

    private var progressRatio: Double {
        guard budget.budget > 0 else { return 0 }
        return min(budget.consummed / budget.budget, 1.0)
    }

    /// Whole-number rendering: rounds instead of truncating, which displayed 99 for 99.99.
    private func wholeNumber(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    private var progressPercentage: String {
        wholeNumber(budget.progress)
    }

    /// Amounts read by VoiceOver with the currency of the server, e.g. "500 francs suisses".
    private var consummedAmount: String {
        AmountFormatter.signedWholeCurrency(budget.signedConsumed)
    }

    private var budgetAmount: String {
        AmountFormatter.wholeCurrency(budget.budget)
    }

    private var accessibilityLabel: String {
        if hasBudget {
            return Strings.accessibilityWithBudget(
                name,
                consummedAmount,
                budgetAmount,
                progressPercentage
            )
        } else {
            return Strings.accessibilityWithoutBudget(name, consummedAmount)
        }
    }

    /// Colours of the progress bar and of the texts: the rule of every budget screen.
    private var progressColor: Color {
        BudgetViewModel.progressColor(for: budget, categoryColor: categoryColor)
    }

    private var amountColor: Color {
        BudgetViewModel.amountColor(for: budget, categoryColor: categoryColor)
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: Layout.spacing) {
            categoryIconView
            contentView
        }
        .padding(Layout.cardPadding)
        .background(glassBackground)
        .shadow(color: categoryColor.opacity(Layout.shadowOpacity), radius: Layout.shadowRadius, x: 0, y: Layout.shadowYOffset)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(hasBudget && budget.isSumOfChildren ? Strings.sumOfChildren : "")
    }

    // MARK: - View Components

    // MARK: - Category Icon

    private var categoryIconView: some View {
        CategoryIconTile(
            icon: categoryIcon,
            color: categoryColor,
            size: Layout.iconContainerSize,
            iconSize: Layout.iconSize,
            cornerRadius: Layout.iconCornerRadius
        )
    }

    // MARK: - Content View

    private var contentView: some View {
        VStack(alignment: .leading, spacing: Layout.contentSpacing) {
            HStack {
                Text(name)
                    .font(Typography.budgetRowName)
                    .foregroundColor(.primary)

                Spacer()

                Text(consummedAmount)
                    .font(Typography.budgetRowAmount)
                    .foregroundColor(amountColor)
            }

            if hasBudget {
                progressBarView
            }
        }
    }

    // MARK: - Progress Bar

    private var progressBarView: some View {
        VStack(spacing: Layout.progressSpacing) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: Layout.progressCornerRadius)
                        .fill(Color.gray.opacity(Layout.progressTrackOpacity))

                    // Progress with glass effect
                    ZStack {
                        RoundedRectangle(cornerRadius: Layout.progressCornerRadius)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        progressColor.opacity(Layout.progressTopOpacity),
                                        progressColor.opacity(Layout.progressBottomOpacity)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )

                        // Glass shine on progress
                        RoundedRectangle(cornerRadius: Layout.progressCornerRadius)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(Layout.progressShineStrongOpacity),
                                        Color.white.opacity(Layout.progressShineSoftOpacity),
                                        Color.clear
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                    .frame(width: geometry.size.width * progressRatio)
                }
            }
            .frame(height: Layout.progressHeight)

            HStack {
                Text(AmountFormatter.percent(budget.progress))
                    .font(Typography.caption2)
                    .foregroundColor(amountColor)

                Spacer()

                Text(BudgetViewModel.displayedAmount(of: budget) { AmountFormatter.wholeCurrency($0) })
                    .font(Typography.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }

    // MARK: - Glass Background

    private var glassBackground: some View {
        ZStack {
            // Base glass
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(.systemBackground).opacity(Layout.backgroundTopOpacity),
                            Color(.systemBackground).opacity(Layout.backgroundBottomOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glass highlight
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.highlightStrongOpacity),
                            Color.white.opacity(Layout.highlightSoftOpacity),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )

            // Glass border
            RoundedRectangle(cornerRadius: Layout.cardCornerRadius)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(Layout.borderStrongOpacity),
                            Color.white.opacity(Layout.borderSoftOpacity),
                            categoryColor.opacity(Layout.borderTintOpacity)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: Layout.borderWidth
                )
        }
    }
}

// MARK: - Preview

#Preview("With Budget") {
    BudgetRowView(
        budget: Budget(
            id: 1,
            name: "Groceries",
            budget: 500,
            consummed: 350,
            progress: 70
        )
    )
    .environmentObject(CategoryViewModel())
    .padding()
}

#Preview("Without Budget") {
    BudgetRowView(
        budget: Budget(
            id: 2,
            name: "Shopping",
            budget: 0,
            consummed: 120,
            progress: 0
        )
    )
    .environmentObject(CategoryViewModel())
    .padding()
}

#Preview("Budget Exceeded") {
    BudgetRowView(
        budget: Budget(
            id: 3,
            name: "Entertainment",
            budget: 200,
            consummed: 250,
            progress: 125
        )
    )
    .environmentObject(CategoryViewModel())
    .padding()
}
