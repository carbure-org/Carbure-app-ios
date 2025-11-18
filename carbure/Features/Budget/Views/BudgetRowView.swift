//
//  BudgetRowView.swift
//  carbure
//
//  Created by Ludovic Toinel on 04/11/2023.
//  Refactored to MVVM: November 15, 2025
//

import SwiftUI

/// Ligne représentant un budget dans une liste (label + gauge).
///
/// Responsibilities:
/// - Résumer l'information principale du budget (consommé, total, %).
/// - Fournir des informations d'accessibilité complètes.
struct BudgetRowView: View {
    // MARK: - Properties
    let budget: Budget
    @EnvironmentObject private var categoryViewModel: CategoryViewModel
    
    // MARK: - Constants

    
    private enum Layout {
        static let minValue: Double = 0.0
        static let spacing: CGFloat = 16
    }
    
    private enum Strings {
        static func labelWithProgress(_ name: String, _ progress: String) -> String {
            let format = NSLocalizedString("BUDGET_LABEL_WITH_PROGRESS", comment: "Format: name : progress%")
            return String(format: format, name, progress)
        }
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
            let format = NSLocalizedString("BUDGET_ACCESSIBILITY_WITH_BUDGET", comment: "Accessibility format: name, consumed euros spent out of budget euros, progress percent used")
            return String(format: format, name, consumed, budget, progress)
        }
        static func accessibilityWithoutBudget(_ name: String, _ consumed: String) -> String {
            let format = NSLocalizedString("BUDGET_ACCESSIBILITY_WITHOUT_BUDGET", comment: "Accessibility format: name, consumed euros spent, no budget set")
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
    
    private var progressPercentage: String {
        String(Int(budget.progress))
    }
    
    private var consummedAmount: String {
        String(Int(budget.consummed))
    }
    
    private var budgetAmount: String {
        String(Int(budget.budget))
    }
    
    private var labelText: String {
        if hasBudget {
            return Strings.labelWithProgress(category.name, progressPercentage)
        } else {
            return Strings.labelWithAmount(category.name, consummedAmount)
        }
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
    
    // MARK: - Body
    
    var body: some View {
        HStack {
            if hasBudget {
                budgetGaugeView
            } else {
                noBudgetView
            }
        }
        .task {
            await categoryViewModel.loadCategories()
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }
    
    // MARK: - View Components
    
    private var budgetGaugeView: some View {
        Gauge(value: budget.consummed, in: Layout.minValue...budget.budget) {
            gaugeLabel
        } currentValueLabel: {
            Text(String(format: NSLocalizedString("AMOUNT_EURO", comment: "Amount in euros format"), consummedAmount))
                .frame(maxWidth: .infinity, alignment: .center)
        } minimumValueLabel: {
            Text("")
        } maximumValueLabel: {
            Text(String(format: NSLocalizedString("AMOUNT_EURO", comment: "Amount in euros format"), budgetAmount))
                .font(.caption)
        }
        .gaugeStyle(.accessoryLinearCapacity)
        .tint(categoryColor)
    }
    
    private var gaugeLabel: some View {
        Label(labelText, systemImage: categoryIcon)
            .font(Typography.labelBold)
            .foregroundColor(categoryColor)
    }
    
    private var noBudgetView: some View {
        Label(labelText, systemImage: categoryIcon)
            .font(Typography.labelBold)
            .foregroundColor(categoryColor)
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
            progress: 0.70
        )
    )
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
    .padding()
}

#Preview("Budget Exceeded") {
    BudgetRowView(
        budget: Budget(
            id: 3,
            name: "Entertainment",
            budget: 200,
            consummed: 250,
            progress: 1.25
        )
    )
    .padding()
}

#Preview("List of Budgets") {
    VStack(spacing: 16) {
        BudgetRowView(
            budget: Budget(
                id: 1,
                name: "Groceries",
                budget: 500,
                consummed: 350,
                progress: 0.70
            )
        )
        
        BudgetRowView(
            budget: Budget(
                id: 2,
                name: "Shopping",
                budget: 0,
                consummed: 120,
                progress: 0
            )
        )
        
        BudgetRowView(
            budget: Budget(
                id: 3,
                name: "Entertainment",
                budget: 200,
                consummed: 250,
                progress: 1.25
            )
        )
    }
    .padding()
}
