//
//  BudgetRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 04/11/2023.
//  Refactored to MVVM: November 15, 2025
//  Modernized: February 2026
//

import SwiftUI

/// Ligne représentant un budget dans une liste avec effet liquid glass.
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
    }

    private enum Strings {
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

    /// Whole-euro rendering: rounds instead of truncating, which displayed 99 for 99.99.
    private func wholeNumber(_ value: Double) -> String {
        String(Int(value.rounded()))
    }

    private var progressPercentage: String {
        wholeNumber(budget.progress)
    }

    private var consummedAmount: String {
        wholeNumber(budget.consummed)
    }

    private var budgetAmount: String {
        wholeNumber(budget.budget)
    }

    private var accessibilityLabel: String {
        if hasBudget {
            return Strings.accessibilityWithBudget(
                category.name,
                consummedAmount,
                budgetAmount,
                progressPercentage
            )
        } else {
            return Strings.accessibilityWithoutBudget(category.name, consummedAmount)
        }
    }

    /// Progress bar color based on consumption level
    private var progressColor: Color {
        if budget.progress > 100 {
            return .red
        } else if budget.progress >= 80 {
            return .orange
        } else {
            return categoryColor
        }
    }

    // MARK: - Body

    var body: some View {
        HStack(spacing: Layout.spacing) {
            categoryIconView
            contentView
        }
        .padding(Layout.cardPadding)
        .background(glassBackground)
        .shadow(color: categoryColor.opacity(0.1), radius: 4, x: 0, y: 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    // MARK: - Category Icon

    private var categoryIconView: some View {
        ZStack {
            // Glass background
            RoundedRectangle(cornerRadius: Layout.iconCornerRadius)
                .fill(
                    LinearGradient(
                        colors: [
                            categoryColor.opacity(0.8),
                            categoryColor.opacity(0.6)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Glass highlight
            RoundedRectangle(cornerRadius: Layout.iconCornerRadius)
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

            // Icon
            Image(systemName: categoryIcon)
                .font(.system(size: Layout.iconSize, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: Layout.iconContainerSize, height: Layout.iconContainerSize)
    }

    // MARK: - Content View

    private var contentView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(category.name)
                    .font(Typography.budgetRowName)
                    .foregroundColor(.primary)

                Spacer()

                Text(AmountFormatter.wholeCurrency(budget.consummed))
                    .font(Typography.budgetRowAmount)
                    .foregroundColor(categoryColor)
            }

            if hasBudget {
                progressBarView
            }
        }
    }

    // MARK: - Progress Bar

    private var progressBarView: some View {
        VStack(spacing: 4) {
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: Layout.progressCornerRadius)
                        .fill(Color.gray.opacity(0.2))

                    // Progress with glass effect
                    ZStack {
                        RoundedRectangle(cornerRadius: Layout.progressCornerRadius)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        progressColor.opacity(0.9),
                                        progressColor.opacity(0.7)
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
                                        Color.white.opacity(0.4),
                                        Color.white.opacity(0.1),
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
                    .font(.caption2)
                    .foregroundColor(progressColor)

                Spacer()

                Text(AmountFormatter.wholeCurrency(budget.budget))
                    .font(.caption2)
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
                            Color(.systemBackground).opacity(0.9),
                            Color(.systemBackground).opacity(0.7)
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
                            Color.white.opacity(0.3),
                            Color.white.opacity(0.05),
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
                            Color.white.opacity(0.5),
                            Color.white.opacity(0.1),
                            categoryColor.opacity(0.2)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 0.5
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
