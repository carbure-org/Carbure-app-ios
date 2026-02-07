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

    /// Gradient color based on progress: gray -> red (red starts at 80%)
    private var progressGradient: LinearGradient {
        let progress = budget.progress / 100.0

        if budget.progress > 100 {
            // Over budget: solid red
            return LinearGradient(
                colors: [.red, .red],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else if budget.progress >= 80 {
            // 80-100%: Gray to red gradient, red intensity increases
            let redIntensity = (budget.progress - 80) / 20.0 // 0 at 80%, 1 at 100%
            return LinearGradient(
                colors: [Color.gray.opacity(0.5), Color.red.opacity(0.5 + redIntensity * 0.5)],
                startPoint: .leading,
                endPoint: .trailing
            )
        } else {
            // 0-80%: Gray only
            return LinearGradient(
                colors: [Color.gray.opacity(0.4), Color.gray.opacity(0.6)],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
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
        Strings.labelWithAmount(category.name, consummedAmount)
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
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }
    
    // MARK: - View Components
    
    private var progressRatio: Double {
        min(budget.consummed / budget.budget, 1.0)
    }

    private var budgetGaugeView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                gaugeLabel
                Spacer()
                Text(String(format: NSLocalizedString("AMOUNT_EURO", comment: "Amount in euros format"), budgetAmount))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background bar
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 10)

                    // Progress bar with gradient
                    RoundedRectangle(cornerRadius: 6)
                        .fill(progressGradient)
                        .frame(width: geometry.size.width * progressRatio, height: 10)
                }
            }
            .frame(height: 10)
        }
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
