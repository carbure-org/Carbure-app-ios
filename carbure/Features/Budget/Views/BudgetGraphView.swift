//
//  BudgetGraphView.swift
//  carbure
//
//  Created by Ludovic Toinel on 31/10/2023.
//

import SwiftUI

/// Ring showing how much of a budget is spent, in its alert colour, with its figures.
struct BudgetGraphView: View {
    // MARK: - Properties
    let budget: Budget
    @EnvironmentObject private var budgetViewModel: BudgetViewModel
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    
    // MARK: - Constants
    
    private enum GraphMetrics {
        static let circleLineWidth: CGFloat = 30.0
        static let backgroundOpacity: Double = 0.5
        static let backgroundLightOpacity: Double = 0.4
        static let rotationDegrees: Double = 270.0
        static let padding: CGFloat = 20
        static let iconSize: CGFloat = 40
        static let iconPadding: CGFloat = 8
        static let progressPadding: CGFloat = 10
        static let labelSpacing: CGFloat = 4
    }
    
    // Typography tokens are centralized in `Shared/Components/Typography.swift`
    // Local Typography enum removed to prevent shadowing the global `Typography`.
    
    private enum Strings {
        static var consumed: String { NSLocalizedString("Consumed", comment: "Label for consumed amount in budget view") }
        static var budget: String { NSLocalizedString("Budget", comment: "Label for budget amount in budget view") }
        static var note: String { NSLocalizedString("Note", comment: "Label of the note of a budget") }
        static var sumOfChildren: String { NSLocalizedString("Sum of the budgets of the sub-categories", comment: "Budget computed from its sub-categories, read by VoiceOver") }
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
    
    private var progressRatio: CGFloat {
        CGFloat(min(budget.progress / 100.0, 1.0))
    }
    
    private var progressColor: Color {
        BudgetViewModel.progressColor(for: budget, categoryColor: categoryColor)
    }

    private var amountColor: Color {
        BudgetViewModel.amountColor(for: budget, categoryColor: categoryColor)
    }
    
    private var formattedProgress: String {
        budgetViewModel.formattedProgress(for: budget)
    }
    
    private var formattedConsumed: String {
        budgetViewModel.formattedConsumed(for: budget)
    }
    
    private var formattedBudget: String {
        budgetViewModel.formattedBudget(for: budget)
    }
    
    // MARK: - Body
    
    var body: some View {
        VStack {
            progressCircle
            
            amountInfo

            if let note = budget.note {
                noteInfo(note)
            }
        }
        .padding(GraphMetrics.padding)
    }
    
    // MARK: - View Components
    
    private var progressCircle: some View {
        ZStack {
            backgroundCircle
            progressArc
            categoryInfo
        }
    }
    
    private var backgroundCircle: some View {
        Circle()
            .stroke(
                categoryColor.opacity(GraphMetrics.backgroundOpacity),
                lineWidth: GraphMetrics.circleLineWidth
            )
    }
    
    private var progressArc: some View {
        Circle()
            .trim(from: 0, to: progressRatio)
            .stroke(
                progressColor,
                style: StrokeStyle(
                    lineWidth: GraphMetrics.circleLineWidth,
                    lineCap: .round
                )
            )
            .overlay(
                Circle()
                    .trim(from: 0, to: progressRatio)
                    .stroke(
                        Color.white.opacity(GraphMetrics.backgroundLightOpacity),
                        style: StrokeStyle(
                            lineWidth: 4,
                            lineCap: .round,

                        )
                    )
            )
            .rotationEffect(.degrees(GraphMetrics.rotationDegrees))
            .animation(.easeInOut, value: progressRatio)
    }
    
    private var centerIcon: some View {
        Image(systemName: categoryIcon)
            .resizable()
            .scaledToFit()
            .frame(width: GraphMetrics.iconSize, height: GraphMetrics.iconSize)
            .foregroundColor(categoryColor)
            .padding(GraphMetrics.iconPadding)
    }
    
    private var categoryInfo: some View {
        VStack {

            centerIcon

            Text(BudgetViewModel.displayedName(of: budget, category: category))
                .font(Typography.categoryName)
                .foregroundColor(categoryColor)

            if hasBudget {
                Text(formattedProgress)
                    .font(Typography.progressBold)
                    .foregroundColor(amountColor)
            } else {
                Text(formattedConsumed)
                    .font(Typography.progressBold)
                    .foregroundColor(categoryColor)
            }
        }
        .padding(.horizontal, GraphMetrics.progressPadding)
    }
    
    private var hasBudget: Bool {
        budget.budget > 0
    }

    private var amountInfo: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(Strings.consumed)
                    .font(Typography.amountRegular)
                    .foregroundColor(.secondary)

                Text(formattedConsumed)
                    .font(Typography.amountBold)
                    .foregroundColor(amountColor)
            }

            Spacer()

            if hasBudget {
                VStack(alignment: .trailing, spacing: 4) {
                    Text(Strings.budget)
                        .font(Typography.amountRegular)
                        .foregroundColor(.secondary)

                    Text(formattedBudget)
                        .font(Typography.amountBold)
                        .foregroundColor(categoryColor)
                        // VoiceOver says in words that it is a sum
                        .accessibilityLabel(AmountFormatter.currency(budget.budget))
                        .accessibilityValue(budget.isSumOfChildren ? Strings.sumOfChildren : "")
                }
            }
        }
        .padding(.horizontal, GraphMetrics.progressPadding)
    }

    /// The reminder of what the budget covers.
    private func noteInfo(_ note: String) -> some View {
        VStack(alignment: .leading, spacing: GraphMetrics.labelSpacing) {
            Text(Strings.note)
                .font(Typography.amountRegular)
                .foregroundColor(.secondary)

            Text(note)
                .font(Typography.label)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, GraphMetrics.progressPadding)
        .padding(.top, GraphMetrics.labelSpacing)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Preview

#Preview("Normal Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 1,
            name: "Groceries",
            budget: 500,
            consummed: 350,
            progress: 0.70
        )
    )
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
}

#Preview("Warning Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 2,
            name: "Transport",
            budget: 200,
            consummed: 185,
            progress: 0.925
        )
    )
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
}

#Preview("Exceeded Budget") {
    BudgetGraphView(
        budget: Budget(
            id: 3,
            name: "Entertainment",
            budget: 150,
            consummed: 200,
            progress: 1.33
        )
    )
    .environmentObject(BudgetViewModel())
    .environmentObject(CategoryViewModel())
}
